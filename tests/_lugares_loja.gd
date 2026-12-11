extends SceneTree
## Procura lugares para as armas na parede, caixas de munição e kits médicos em cada área (não é teste).
## godot --headless --path . -s tests/_lugares_loja.gd -- <mapa> <saida.json>
## Faz a BFS do jogador (como _alcance.gd) liberando as áreas em ordem; as células novas são da área.
const PASSO := 0.5
const SUBIDA := 0.45
const QUEDA := 0.7
const MASCARA := 1 | 2 | 4

var espaco: PhysicsDirectSpaceState3D
var q: PhysicsShapeQueryParameters3D
var excluir: Array[RID] = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar(a[0])
	await process_frame
	main._entrar_no_teste()
	main.horda.alternar()
	for k in 60: await physics_frame
	var c: Construtor = main.construtor
	espaco = (main as Node3D).get_world_3d().direct_space_state
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(0, -100, 0)
	excluir = [j.get_rid()]
	await physics_frame
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.5
	q = PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	var evitar: Array = []  # pontos de nascimento, portas pagas, início
	for d in c.pecas:
		if d["id"] in ["ponto_nascimento", "porta_paga", "spawn_jogador", "arma_parede", "caixa_municao", "kit_medico"]:
			evitar.append(Vector3(d["x"], d["y"], d["z"]))
	var areas := ["Início", "Recepção", "1º andar", "Térreo"]
	var vistos := {}
	var resultado := {}
	var inicio: Vector3 = c.posicao_inicio()
	var semente := [Vector3(inicio.x, _chao(inicio.x, inicio.z, inicio.y + 0.2), inicio.z)]
	var todas: Array = []
	for area in areas:
		if area != "Início":
			main.progressao.liberar(area)
			for k in 90: await physics_frame
		var novas := _bfs(semente + todas, vistos)
		todas.append_array(novas)
		print("AREA ", area, " celulas ", novas.size())
		var paredes := _paredes(novas, evitar)
		var chao := _chaos(novas, evitar)
		print("  paredes ", paredes.size(), " chão ", chao.size())
		resultado[area] = {"paredes": paredes, "chao": chao,
			"centro": _centro(novas)}
	FileAccess.open(a[1], FileAccess.WRITE).store_string(JSON.stringify(resultado, "\t"))
	quit()


func _chao(x: float, z: float, y_ref: float) -> float:
	var r := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y_ref + SUBIDA + 0.05, z), Vector3(x, y_ref - QUEDA, z), 1, excluir))
	if r.is_empty() or (r["normal"] as Vector3).y < 0.55:
		return NAN
	return (r["position"] as Vector3).y


func _cabe(p: Vector3) -> bool:
	q.transform = Transform3D(Basis(), p + Vector3(0, 0.05 + 0.3 + 0.75 + 0.05, 0))
	return espaco.intersect_shape(q, 1).is_empty()


func _chave(p: Vector3) -> String:
	return "%d_%d_%d" % [roundi(p.x / PASSO), roundi(p.z / PASSO), roundi(p.y / 0.5)]


func _bfs(sementes: Array, vistos: Dictionary) -> Array:
	var fila: Array = sementes.duplicate()
	var novas: Array = []
	for s in sementes:
		vistos[_chave(s)] = true
	while not fila.is_empty():
		var p: Vector3 = fila.pop_front()
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var nx: float = p.x + d.x * PASSO
			var nz: float = p.z + d.y * PASSO
			var ny: float = _chao(nx, nz, p.y)
			if is_nan(ny):
				continue
			var n := Vector3(nx, ny, nz)
			var k := _chave(n)
			if vistos.has(k) or not _cabe(n):
				continue
			var meio := (p + n) * 0.5
			meio.y = maxf(p.y, n.y)
			if not _cabe(meio):
				continue
			vistos[k] = true
			fila.append(n)
			novas.append(n)
	return novas


func _centro(cel: Array) -> Array:
	var s := Vector3.ZERO
	for p in cel:
		s += p
	s /= maxf(cel.size(), 1)
	return [s.x, s.y, s.z]


func _raio(de: Vector3, ate: Vector3) -> Dictionary:
	return espaco.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate, MASCARA, excluir))


func _longe(p: Vector3, evitar: Array, d: float) -> bool:
	for e: Vector3 in evitar:
		if absf(e.y - p.y) < 2.0 and Vector2(e.x - p.x, e.z - p.z).length() < d:
			return false
	return true


## Pedaços de parede lisa de 1,2 m (0,8 a 1,8 m de altura) na frente de uma célula.
func _paredes(cel: Array, evitar: Array) -> Array:
	var achados: Array = []
	var ja := {}
	for p: Vector3 in cel:
		for d in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
			var o := p + Vector3(0, 1.3, 0)
			var r := _raio(o, o + d * 0.9)
			if r.is_empty():
				continue
			var n: Vector3 = r["normal"]
			if n.dot(-d) < 0.97 or not (r["collider"] is StaticBody3D):
				continue
			var tang := n.cross(Vector3.UP).normalized()
			var plano: Vector3 = r["position"]
			var ok := true
			for t in [-0.62, -0.31, 0.0, 0.31, 0.62]:
				for h in [0.8, 1.3, 1.8]:
					var s: Vector3 = Vector3(plano.x, p.y + h, plano.z) + tang * t + n * 0.4
					var rr := _raio(s, s - n * 0.6)
					if rr.is_empty() or absf((rr["position"] as Vector3).distance_to(s) - 0.4) > 0.03 \
							or (rr["normal"] as Vector3).dot(n) < 0.97 or not (rr["collider"] is StaticBody3D):
						ok = false
						break
					# nada na frente da placa (até 0,5 m)
					var livre := _raio(s - n * 0.38, s + n * 0.15)
					if not livre.is_empty():
						ok = false
						break
				if not ok:
					break
			if not ok or not _longe(plano, evitar, 2.0):
				continue
			var pos := Vector3(plano.x, p.y, plano.z) + n * 0.025
			var k := "%d_%d_%d" % [roundi(pos.x * 2), roundi(pos.z * 2), roundi(pos.y)]
			if ja.has(k):
				continue
			ja[k] = true
			achados.append({"x": snappedf(pos.x, 0.01), "y": snappedf(p.y, 0.01), "z": snappedf(pos.z, 0.01),
				"giro": snappedf(rad_to_deg(atan2(n.x, n.z)), 0.1)})
	return achados


## Lugar no chão encostado na parede para uma caixa de 0,66 × 0,38 (de costas para a parede).
func _chaos(cel: Array, evitar: Array) -> Array:
	var achados: Array = []
	var ja := {}
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(0.7, 0.4, 0.42)
	var qc := PhysicsShapeQueryParameters3D.new()
	qc.shape = caixa
	qc.collision_mask = MASCARA
	qc.exclude = excluir
	for p: Vector3 in cel:
		for d in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
			var o := p + Vector3(0, 0.25, 0)
			var r := _raio(o, o + d * 0.9)
			if r.is_empty():
				continue
			var n: Vector3 = r["normal"]
			if n.dot(-d) < 0.97 or not (r["collider"] is StaticBody3D):
				continue
			var plano: Vector3 = r["position"]
			var pos := Vector3(plano.x, p.y, plano.z) + n * 0.24
			var b := Basis(Vector3.UP, atan2(n.x, n.z))
			qc.transform = Transform3D(b, pos + Vector3(0, 0.23, 0))
			if not espaco.intersect_shape(qc, 1).is_empty():
				continue
			# chão firme debaixo dos 4 cantos
			var firme := true
			for cx in [-0.3, 0.3]:
				for cz in [-0.16, 0.16]:
					var cp: Vector3 = pos + b * Vector3(cx, 0, cz)
					var y := _chao(cp.x, cp.z, p.y)
					if is_nan(y) or absf(y - p.y) > 0.04:
						firme = false
			# e espaço para passar na frente (1,2 m livre)
			var frente := pos + n * 0.9
			if not firme or not _cabe(Vector3(frente.x, p.y, frente.z)) or not _longe(pos, evitar, 2.2):
				continue
			var k := "%d_%d_%d" % [roundi(pos.x * 2), roundi(pos.z * 2), roundi(pos.y)]
			if ja.has(k):
				continue
			ja[k] = true
			achados.append({"x": snappedf(pos.x, 0.01), "y": snappedf(p.y, 0.01), "z": snappedf(pos.z, 0.01),
				"giro": snappedf(rad_to_deg(atan2(n.x, n.z)), 0.1)})
	return achados
