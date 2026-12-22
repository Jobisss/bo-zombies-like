extends SceneTree
## Procura no mapa todo lugar alto onde o jogador consegue ficar (pulando de um para o outro) e mede
## quanto um bando demora para subir e acertar (não é teste):
## godot --headless --fixed-fps 60 --path . -s tests/_subida_bando.gd -- [mapa] [segundos] [x,y,z]
const PASSO := 0.4
const N := 8
var main: Node


func _cabe(p: Vector3) -> bool:
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	q.transform = Transform3D(Basis(), p + Vector3(0, 0.86, 0))
	return root.world_3d.direct_space_state.intersect_shape(q, 1).is_empty()


## Pisos altos alcançáveis: [{pos, n}] (um por móvel, o ponto mais perto do meio dele).
func _lugares() -> Array:
	var esp := root.world_3d.direct_space_state
	var alt := {}  # célula -> [alturas]
	for ix in range(-10, 240):
		for iz in range(-10, 160):
			var cel := []
			for topo: float in [3.4, 2.4, 1.5, 0.9]:
				var de := Vector3(ix * PASSO, topo, iz * PASSO)
				var r := esp.intersect_ray(PhysicsRayQueryParameters3D.create(de, de - Vector3(0, topo + 0.4, 0), 1))
				if r.is_empty() or r["normal"].y < 0.7 or r["position"].y > topo - 0.02:
					continue
				var y: float = r["position"].y
				if cel.any(func(o: float) -> bool: return absf(o - y) < 0.05) or not _cabe(r["position"]):
					continue
				cel.append(y)
			if not cel.is_empty():
				alt[Vector2i(ix, iz)] = cel
	var visto := {}
	var fila := []
	for c: Vector2i in alt:
		for y: float in alt[c]:
			if y < 0.3:
				visto[[c, y]] = true
				fila.append([c, y])
	while not fila.is_empty():
		var a: Array = fila.pop_back()
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				var c2: Vector2i = a[0] + Vector2i(dx, dz)
				for y: float in alt.get(c2, []):
					if y - float(a[1]) < 0.7 and not visto.has([c2, y]):
						visto[[c2, y]] = true
						fila.append([c2, y])
	# junta as células da mesma altura encostadas
	var saida := []
	var usado := {}
	for k: Array in visto:
		if float(k[1]) < 0.55 or usado.has(k):
			continue
		var grupo := [k]
		usado[k] = true
		var i := 0
		while i < grupo.size():
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				for y: float in alt.get(grupo[i][0] + d, []):
					var k2 := [grupo[i][0] + d, y]
					if absf(y - float(k[1])) < 0.1 and visto.has(k2) and not usado.has(k2):
						usado[k2] = true
						grupo.append(k2)
			i += 1
		var meio := Vector2.ZERO
		for g: Array in grupo:
			meio += Vector2(g[0])
		meio /= grupo.size()
		grupo.sort_custom(func(p: Array, q: Array) -> bool: return Vector2(p[0]).distance_to(meio) < Vector2(q[0]).distance_to(meio))
		saida.append({"pos": Vector3(grupo[0][0].x * PASSO, grupo[0][1], grupo[0][0].y * PASSO), "n": grupo.size()})
	return saida


func _initialize() -> void:
	seed(7)
	var args := OS.get_cmdline_user_args()
	var seg := float(args[1]) if args.size() > 1 else 10.0
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar(args[0] if args.size() > 0 else "terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	var h: Horda = main.horda
	var pr: Progressao = main.progressao
	for area in pr.areas():
		pr.liberar(area)
	for porta in pr.portas:
		pr.abrir_pela_missao(porta)
	h.alternar()
	await create_timer(3.0).timeout
	while not h.nav_pronta or h._assando:
		await process_frame
	var lugares := []
	if args.size() > 2:
		var v := args[2].split(",")
		lugares.append({"pos": Vector3(float(v[0]), float(v[1]), float(v[2])), "n": 0})
	else:
		lugares = _lugares()
	print("lugares altos: ", lugares.size())
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	var mapa: RID = root.world_3d.navigation_map
	var falhas := 0
	for l: Dictionary in lugares:
		var p: Vector3 = l["pos"]
		j.global_position = p + Vector3(0, 0.02, 0)
		for z in h.vivos.duplicate():
			z.queue_free()
		h.vivos.clear()
		await physics_frame
		for k in N:
			var ang := TAU * k / N
			var a := p + Vector3(cos(ang), 0, sin(ang)) * 4.5
			a.y = 0.0
			var c := NavigationServer3D.map_get_closest_point(mapa, a)
			if c.y < 0.5 and c.distance_to(a) < 4.0:
				h.nascer(0 if k % 4 else ModeloZumbi.Tipo.PESADO, false, c)
		var total := h.vivos.size()
		h.vida_jogador = 1e9
		var acerto := -1.0
		var em_cima := 0
		var max_cima := 0
		for k in int(seg * 60):
			await physics_frame
			if acerto < 0.0 and h.vida_jogador < 1e9 - 1.0:
				acerto = k / 60.0
			em_cima = 0
			for z in h.vivos:
				if z.global_position.y > p.y - 0.45 and z.global_position.distance_to(j.global_position) < 2.5:
					em_cima += 1
			max_cima = maxi(max_cima, em_cima)
		if acerto < 0.0:
			falhas += 1
		print("%s %s cel=%d acerto=%.1f em_cima=%d max=%d de %d" % ["ok  " if acerto >= 0.0 else "NAO ", p.snapped(Vector3.ONE * 0.01), l["n"], acerto, em_cima, max_cima, total])
	print("sem acerto: %d de %d" % [falhas, lugares.size()])
	quit()
