extends SceneTree
## Filma a Xícara Escaldante no estande (não é teste): jogar, escorregar, beber, strike e Onda de Café.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x540 --write-movie /tmp/cafe.avi --fixed-fps 30 -s tests/_filme_cafe.gd -- [base|turbo]

var main: Node
var h: Horda
var j: Jogador
var at: Atirador


func _s(t: float) -> void:
	await create_timer(t).timeout


func _bando(lugares: Array, vida: float) -> void:
	for z in h.vivos.duplicate():
		z.queue_free()
	h.vivos.clear()
	for p: Vector2 in lugares:
		var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(p.x - 2.6, 0.05, p.y), PI)
		z._nascendo = 0.0
		z._visual.position.y = 0.0
		z.vida_max = vida
		z.vida = vida


func _mira(p: Vector3, t := 0.25) -> void:
	var de := j.camera.global_position - j.camera.global_basis.z * 8.0
	for k in int(t * 30.0):
		j.olhar_para(de.lerp(p, smoothstep(0.0, 1.0, (k + 1) / (t * 30.0))))
		await process_frame


func _meio() -> Vector3:
	var s := Vector3.ZERO
	var n := 0
	for z: Zumbi in h.vivos:
		if not z.morto:
			s += z.centro()
			n += 1
	return s / maxi(n, 1)


func _initialize() -> void:
	var turbo := OS.get_cmdline_user_args().has("turbo")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.abrir_estande()
	await process_frame
	main._entrar_no_teste()
	h = main.horda
	h.ligada = false
	h.vida_jogador = 1e9
	j = main.jogador
	at = main.atirador
	await _s(0.5)
	at.tem_drone = false
	at.cancelar_drone()
	j.set_physics_process(false)
	j.global_position = Vector3(-2.6, 0.05, 1.5)
	j.olhar_para(Vector3(-2.6, 0.5, -8))
	var i := at.indice_de(Atirador.ID_CAFE)
	var grupo := [Vector2(-0.7, -4.0), Vector2(0.6, -4.4), Vector2(-1.7, -5.2), Vector2(1.7, -5.4), Vector2(0.0, -5.8)]
	if turbo:
		while Turbo.subir(at.armas[i]):
			pass
	at.trocar_para(i)
	at.vestir_turbo()
	_bando(grupo, 400.0)
	await _s(1.0)
	await _mira(_meio())
	at._disparar()
	if not turbo:
		await _s(1.4)
		at.trocar_para(at.indice_de("pistola"))
		await _s(0.45)
		for k in 7:
			for z: Zumbi in h.vivos:
				if not z.morto and z.caido():
					await _mira(z.centro(), 0.1)
					break
			at._cooldown = 0.0
			at._disparar()
			await _s(0.12)
		await _s(0.4)
		_bando([Vector2(0, -5), Vector2(1, -7)], 400.0)
		at.trocar_para(i)
		await _s(0.7)
		at._gole = 0.0
		at._tocar("perk_gole", 1.05, -4.0)
		await _s(2.2)
	else:
		await _s(2.4)
		_bando([Vector2(-1.6, -4), Vector2(0.2, -4.6), Vector2(1.6, -4.2), Vector2(-0.8, -6.5), Vector2(1.0, -7), Vector2(0, -9)], 900.0)
		await _mira(Vector3(-2.6, 0.5, -8))
		await _s(0.3)
		at.especiais.usar()
		await _s(3.4)
	quit()
