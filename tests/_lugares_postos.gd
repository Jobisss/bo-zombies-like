extends SceneTree
## Procura, perto de cada posto de munição/cura do mapa, o pedaço de parede livre mais próximo (não é teste).
## godot --headless --path . -s tests/_lugares_postos.gd -- <mapa> <saida.json>
## Exige: parede lisa atrás, nenhuma peça ocupando o lugar, porta e janela longe, espaço para o
## jogador em pé na frente e caminho sem parede entre o lugar antigo e o novo (mesma sala).
const RAIO := 6.0
const PASSO := 0.25
const MASCARA := 1 | 2 | 4
## Peças que não são obstáculo: marcadores e chão/teto (a parede é medida pelos raios).
const IGNORAR := ["marcador_zona", "ponto_nascimento", "objeto_cena", "chao", "laje", "spawn_jogador"]

var espaco: PhysicsDirectSpaceState3D
var excluir: Array[RID] = []
var paredes: Array[AABB] = []


func _raio(de: Vector3, ate: Vector3) -> Dictionary:
	return espaco.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate, MASCARA, excluir))


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar(a[0])
	main.construtor.modo_cena = false
	await process_frame
	main._entrar_no_teste()
	main.horda.alternar()
	for k in 30: await physics_frame
	var c: Construtor = main.construtor
	espaco = (main as Node3D).get_world_3d().direct_space_state
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(0, -100, 0)
	excluir = [j.get_rid()]
	await physics_frame
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	# caixas (no mundo) de tudo que ocupa lugar
	var caixas: Array = []
	var passagens: Array[Vector3] = []
	for i in c.pecas.size():
		var d: Dictionary = c.pecas[i]
		var id := String(d["id"])
		if id.begins_with("porta") or id.begins_with("portao") or id == "barricada" or id == "janela":
			passagens.append(Vector3(d["x"], d["y"], d["z"]))
		if id in IGNORAR or id.begins_with("luz") or id.begins_with("piso") or id.begins_with("ceu"):
			continue
		caixas.append([i, (c._transform(d) as Transform3D) * Catalogo._aabb_base(id, true)])
		if id == "parede":
			paredes.append(caixas.back()[1])
			caixas.pop_back()
	var saida: Array = []
	var usados: Array[Vector3] = []
	for i in c.pecas.size():
		var d: Dictionary = c.pecas[i]
		if not d["id"] in ["caixa_municao", "kit_medico"]:
			continue
		var base := Vector3(d["x"], d["y"], d["z"])
		var frente := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(float(d["giro"])))
		var olho := base + frente * 0.7 + Vector3(0, 1.2, 0)
		var melhor := {}
		var nota := INF
		for ix in range(int(-RAIO / PASSO), int(RAIO / PASSO) + 1):
			for iz in range(int(-RAIO / PASSO), int(RAIO / PASSO) + 1):
				var pe := base + Vector3(ix, 0, iz) * PASSO
				if pe.distance_to(base) > minf(RAIO, nota + 1.0):
					continue
				q.transform = Transform3D(Basis(), pe + Vector3(0, 1.15, 0))
				if not espaco.intersect_shape(q, 1).is_empty() or not _raio(olho, pe + Vector3(0, 1.2, 0)).is_empty():
					continue
				if _raio(pe + Vector3(0, 0.6, 0), pe - Vector3(0, 0.2, 0)).is_empty():
					continue
				for dir: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
					var r := _raio(pe + Vector3(0, 1.2, 0), pe + Vector3(0, 1.2, 0) + dir * 1.0)
					if r.is_empty() or (r["normal"] as Vector3).dot(-dir) < 0.99:
						continue
					var pos := Vector3(r["position"].x, base.y, r["position"].z)
					var na_parede := (r["position"] as Vector3) + dir * 0.02
					if not paredes.any(func(b: AABB) -> bool: return b.has_point(na_parede)):
						continue  # lado de móvel ou de veículo
					var dist := pos.distance_to(base)
					if dist >= nota or not _serve(pos, -dir, i, caixas, passagens, usados):
						continue
					nota = dist
					melhor = {"i": i, "id": d["id"], "de": [d["x"], d["z"], d["giro"]], "x": snappedf(pos.x - dir.x * 0.005, 0.01),
						"y": d["y"], "z": snappedf(pos.z - dir.z * 0.005, 0.01), "giro": fposmod(roundf(rad_to_deg(atan2(-dir.x, -dir.z))), 360.0), "dist": snappedf(dist, 0.01)}
		print(melhor if melhor else "SEM LUGAR: %s" % [d])
		if melhor:
			usados.append(Vector3(melhor["x"], melhor["y"], melhor["z"]))
			saida.append(melhor)
	FileAccess.open(a[1], FileAccess.WRITE).store_string(JSON.stringify(saida))
	quit()


func _serve(pos: Vector3, n: Vector3, eu: int, caixas: Array, passagens: Array[Vector3], usados: Array[Vector3]) -> bool:
	var tang := n.cross(Vector3.UP)
	for t: float in [-0.52, -0.26, 0.0, 0.26, 0.52]:
		for h: float in [0.7, 1.1, 1.2, 1.5, 1.9]:  # em 1,1 m passa o friso, que salta uns 2 cm
			var s := pos + tang * t + Vector3(0, h, 0) + n * 0.4
			var r := _raio(s, s - n * 0.6)
			if r.is_empty() or absf((r["position"] as Vector3).distance_to(s) - 0.4) > 0.035:
				return false
	for p in passagens:
		if absf(p.y - pos.y) < 2.5 and Vector2(p.x - pos.x, p.z - pos.z).length() < 1.9:
			return false
	for p in usados:
		if p.distance_to(pos) < 2.0:
			return false
	var meio := pos + Vector3(0, 1.3, 0) + n * 0.16
	var tam := (tang.abs() * 1.1 + n.abs() * 0.28 + Vector3(0, 1.3, 0))
	var eu_caixa := AABB(meio - tam * 0.5, tam)
	for x: Array in caixas:
		if x[0] != eu and eu_caixa.intersects(x[1]):
			return false
	return true
