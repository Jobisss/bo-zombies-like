extends SceneTree
## Onde o jogador consegue andar (BFS em grade de 0,5 m com a cápsula do jogador). Não é teste.
## godot --headless --path . -s tests/_alcance.gd -- <mapa> <saida.json> [x0,x1,z0,z1] [áreas,liberadas]
const PASSO := 0.5
const SUBIDA := 0.45
const QUEDA := 0.7

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar(a[0])
	await process_frame
	main._entrar_no_teste()
	# 4º argumento: áreas da progressão já compradas, separadas por vírgula
	if a.size() > 3 and main.progressao:
		for area in a[3].split(","):
			main.progressao.liberar(area)
	for k in 60: await physics_frame
	var c: Construtor = main.construtor
	var espaco: PhysicsDirectSpaceState3D = (main as Node3D).get_world_3d().direct_space_state
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(0, -100, 0)
	await physics_frame
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	var inicio: Vector3 = c.posicao_inicio()
	var chao := func(x: float, z: float, y_ref: float) -> float:
		var r: Dictionary = espaco.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y_ref + SUBIDA + 0.05, z), Vector3(x, y_ref - QUEDA, z), 1))
		if r.is_empty() or (r["normal"] as Vector3).y < 0.55:
			return NAN
		return (r["position"] as Vector3).y
	var cabe := func(p: Vector3) -> bool:
		q.transform = Transform3D(Basis(), p + Vector3(0, 0.05 + 0.3 + 0.75 + 0.05, 0))
		return espaco.intersect_shape(q, 1).is_empty()
	var y0: float = chao.call(inicio.x, inicio.z, inicio.y + 0.2)
	var fila: Array = [Vector3(inicio.x, y0, inicio.z)]
	var pai := {}
	var fora := 0
	var limite: Array = []
	if a.size() > 2 and a[2] != "":
		for v in a[2].split(","): limite.append(float(v))
	var vistos := {}
	var celulas: Array = []
	var chave := func(p: Vector3) -> String: return "%d_%d_%d" % [roundi(p.x / PASSO), roundi(p.z / PASSO), roundi(p.y / 0.5)]
	vistos[chave.call(fila[0])] = true
	while not fila.is_empty() and celulas.size() < 60000:
		var p: Vector3 = fila.pop_front()
		celulas.append([p.x, p.y, p.z])
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var nx: float = p.x + d.x * PASSO
			var nz: float = p.z + d.y * PASSO
			var ny: float = chao.call(nx, nz, p.y)
			if is_nan(ny):
				continue
			var n := Vector3(nx, ny, nz)
			if limite.size() == 4 and (nx < limite[0] or nx > limite[1] or nz < limite[2] or nz > limite[3]):
				fora += 1
				continue
			var k: String = chave.call(n)
			if vistos.has(k):
				continue
			if not cabe.call(n):
				continue
			# o caminho entre as duas células (na meia altura) também precisa estar livre
			var meio := (p + n) * 0.5
			meio.y = maxf(p.y, n.y)
			if not cabe.call(meio):
				continue
			vistos[k] = true
			pai[n] = p
			fila.append(n)
			if n.y < 0.5 and p.y >= 0.5 and not pai.has(Vector3(INF, 0, 0)):
				pai[Vector3(INF, 0, 0)] = true
				var cadeia: Array = []
				var cur := n
				while pai.has(cur) and cadeia.size() < 400:
					cadeia.append("(%.1f,%.2f,%.1f)" % [cur.x, cur.y, cur.z])
					cur = pai[cur]
				print("CHEGOU AO CHAO 0: ", " <- ".join(cadeia.slice(0, 400)))
	FileAccess.open(a[1], FileAccess.WRITE).store_string(JSON.stringify(celulas))
	print("CELULAS ", celulas.size(), " tentativas de sair do limite: ", fora)
	quit()
