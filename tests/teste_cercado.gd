extends SceneTree
## O jogador cercado por um bando não pode subir nas criaturas nem sair do mapa.
## godot --headless --fixed-fps 60 --path . -s tests/teste_cercado.gd -- [segundos por lugar]
const N := 24
## Lugares apertados do térreo: canto de parede, janela, carro, grade da Arena.
const LUGARES := [Vector3(14.7, 0, 12.7), Vector3(27, 0, 22), Vector3(0.7, 0, 55.3), Vector3(20, 0, 55.3), Vector3(32, 0, 44),
	Vector3(63.3, 0, 50), Vector3(87.3, 0, 27), Vector3(76, 0, 12.8), Vector3(87.3, 0, 55.3), Vector3(48, 0, 11.3)]
var falhas := 0
var main: Node


func ok(c: bool, m: String) -> void:
	print(("  ok  " if c else "  FALHOU  ") + m)
	if not c:
		falhas += 1


func tecla(k: Key, sim: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = sim
	Input.parse_input_event(e)


func _initialize() -> void:
	seed(11)
	var args := OS.get_cmdline_user_args()
	var seg := float(args[0]) if args.size() > 0 else 6.0
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar("terreo_expandido")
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
	var j: Jogador = main.jogador
	var mapa: RID = root.world_3d.navigation_map
	for andando: bool in [false, true]:
		for p: Vector3 in LUGARES:
			for z in h.vivos.duplicate():
				z.queue_free()
			h.vivos.clear()
			j.esquecer_seguro()
			j.velocity = Vector3.ZERO
			j.global_position = NavigationServer3D.map_get_closest_point(mapa, p) + Vector3(0, 0.05, 0)
			for k in 20:
				await physics_frame
			var chao := j.global_position.y
			var ini := j.global_position
			for k in N:
				var ang := TAU * k / N
				var c := NavigationServer3D.map_get_closest_point(mapa, j.global_position + Vector3(cos(ang), 0, sin(ang)) * (1.2 + (k % 3)))
				h.nascer([0, 1, 2, 3, 5][k % 5], false, c)
			var topo := 0.0
			var fora := 0
			var em_cima := 0
			for k in int(seg * 60):
				h.vida_jogador = 1e9
				if andando:
					if k % 45 == 0:
						j.rotation.y = randf() * TAU
					tecla(KEY_W, true)
					tecla(KEY_SPACE, k % 40 < 4)
				await physics_frame
				topo = maxf(topo, j.global_position.y - chao)
				if not pr.dentro_do_mapa(j.global_position):
					fora += 1
				for c in j.get_slide_collision_count():
					var col := j.get_slide_collision(c)
					var o := col.get_collider()
					if is_instance_valid(o) and o.has_meta("boneco") and col.get_normal().y > 0.5:
						em_cima += 1
						break
			tecla(KEY_W, false)
			tecla(KEY_SPACE, false)
			ok(fora == 0 and em_cima < 6, "%s %s subiu %.2f m, %d quadros em cima, %d fora, foi a %s" % ["andando" if andando else "parado ", p, topo, em_cima, fora, j.global_position.snapped(Vector3.ONE * 0.1)])
	print("TESTE CERCADO: ", "PASSOU" if falhas == 0 else "FALHOU (%d)" % falhas)
	quit(0 if falhas == 0 else 1)
