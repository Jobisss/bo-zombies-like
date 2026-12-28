extends SceneTree
## Fibra Laser no mapa de verdade: o feixe na parede e na pele, e o Corte Real em criaturas e objetos (não é teste).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 \
##   -s tests/_foto_fibra.gd -- <mapa> <pasta> <normal|corte|objetos> [objeto]

var _pasta := ""
var main: Node
var h: Horda
var j: Jogador
var at: Atirador


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_pasta = a[1]
	DirAccess.make_dir_recursive_absolute(_pasta)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("assada", 0.42)
	main.carregar(a[0])
	await process_frame
	var t0 := Time.get_ticks_msec()
	RenderingServer.render_loop_enabled = false  # sem desenhar enquanto carrega: bem mais rápido
	main._entrar_no_teste()
	h = main.horda
	while (not h.nav_pronta or main.luz_assada.assando()) and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	h.ligada = false
	h.vida_jogador = 1e9
	while h._caido > 0.0:  # caiu enquanto o mapa carregava
		await process_frame
	await _quadros(150)  # e o aviso some
	h.vida_jogador = 1e9
	j = main.jogador
	j.set_physics_process(false)
	at = main.atirador
	var arma := at.indice_de(Atirador.ID_LASER)
	at.possui[arma] = true
	at.trocar_para(arma)
	await _quadros(60)
	for z in h.vivos.duplicate():
		h.vivos.erase(z)
		z.queue_free()
	if a[2] != "normal":
		for n in 2:
			Turbo.subir(at.armas[arma])
		at.vestir_turbo()
	await _quadros(50)
	at.set_process(false)
	match a[2]:
		"normal": await _normal()
		"corte": await _corte()
		"objetos": await _objetos(a[3] if a.size() > 3 else "")
	quit()


func _normal() -> void:
	_ficar(Vector3(16.0, 0.0, 23.0), Vector3(26, 1.3, 23))
	_criaturas(4, 3.0)
	RenderingServer.render_loop_enabled = true
	var lado := j.global_basis.x
	var base := j.camera.global_position - j.global_basis.z * 3.0
	for q in 110:
		j.olhar_para(base + lado * (-1.5 + q * 0.027) + Vector3.UP * (0.12 * sin(q * 0.10) - 0.15))
		_quadro(true)
		await process_frame
		if q in [30, 70, 109]:
			await _foto("normal_%d" % q)


func _corte() -> void:
	_ficar(Vector3(16.0, 0.0, 23.0), Vector3(26, 1.3, 23))
	_criaturas(6, 3.2)
	at.especiais.usar()
	RenderingServer.render_loop_enabled = true
	var lado := j.global_basis.x
	var base := j.camera.global_position - j.global_basis.z * 3.0
	for q in 90:
		var k := clampf((q - 10) / 22.0, 0.0, 1.0)
		j.olhar_para(base + lado * lerpf(-2.4, 2.4, k) + Vector3.UP * lerpf(-0.75, 0.1, k))
		_quadro(true)
		await process_frame
		if q in [12, 20, 26, 32, 38, 46, 60, 88]:
			await _foto("corte_%d" % q)


func _objetos(qual: String) -> void:
	var inter: Interativos = main.interativos
	var tipos := {}
	var onde := Vector3.INF
	for o in inter._objetos:
		var id: String = inter.construtor.pecas[o["i"]]["id"]
		tipos[id] = int(tipos.get(id, 0)) + 1
		if id == qual and onde == Vector3.INF:
			onde = (o["corpo"] as Node3D).global_transform * (o["centro"] as Vector3)
	for r in inter.reacoes._todas:
		tipos[r["id"]] = int(tipos.get(r["id"], 0)) + 1
		if r["id"] == qual and onde == Vector3.INF:
			onde = r["centro"]
	if onde == Vector3.INF:
		print(tipos)
		return
	# de onde se vê o objeto sem parede no meio
	var ponto := Vector3.INF
	for g in 24:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * g / 24.0)
		var olho := Vector3(onde.x, 1.6, onde.z) + d * 2.6
		if j.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(olho, onde + d * 0.8, 3)).is_empty() \
				and not j.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(olho, olho + Vector3.DOWN * 1.65, 1)).is_empty():
			ponto = olho - Vector3.UP * 1.6
			break
	print(qual, " em ", onde, " vista de ", ponto)
	_ficar(ponto, onde)
	at.especiais.set_process(false)
	at.especiais.usar()
	await _quadros(5)
	RenderingServer.render_loop_enabled = true
	var lado := j.global_basis.x
	await _foto("%s_antes" % qual)
	for q in 130:
		if q == 45:
			at.especiais.modo_t = 1.2
		var k := clampf((q - 5) / 20.0, 0.0, 1.0)
		var m := clampf((q - 50) / 16.0, 0.0, 1.0)
		var alvo := onde + lado * lerpf(-1.4, 1.4, k) + Vector3.UP * lerpf(-0.22, 0.30, k)
		if q > 45:
			alvo = onde + lado * lerpf(0.5, -0.4, m) + Vector3.UP * lerpf(1.1, -1.0, m)
		j.olhar_para(alvo)
		_quadro(q < 120)
		await process_frame
		if q in [18, 32, 44, 62, 80, 129]:
			await _foto("%s_%03d" % [qual, q])
	print("pedaços ", inter.corte._pedacos.size(), " cortes ", inter.corte._fatiados)


func _quadro(gatilho: bool) -> void:
	at.especiais._process(1.0 / 60.0)
	at._processar_fibra(1.0 / 60.0, gatilho)
	at.calor_fibra = minf(at.calor_fibra, 0.6)
	at._animar_modelo(1.0 / 60.0, 0.0)


func _ficar(onde: Vector3, olhando: Vector3) -> void:
	j.global_position = onde
	j.olhar_para(olhando)
	j.force_update_transform()


func _criaturas(n: int, longe: float) -> void:
	var frente := -j.global_basis.z
	for i in n:
		var z := h.nascer([0, 2, 0, 1, 0, 2][i % 6], false, j.global_position + frente * (longe + 0.5 * (i % 2)) + j.global_basis.x * (i - (n - 1) * 0.5) * 0.85 + Vector3.UP * 0.05)
		z._nascendo = 0.01
		z.vida = minf(z.vida, 200.0) if n > 4 else 5000.0
		z.look_at(j.global_position)
		z._visual.position.y = 0.0
		z.set_physics_process(false)


func _quadros(n: int) -> void:
	for q in n:
		await process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_pasta, nome])
