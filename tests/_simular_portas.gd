extends SceneTree
## Passa criaturas por CADA porta paga, nos dois sentidos, saindo de vários pontos da largura (não é teste).
## godot --headless --path . -s tests/_simular_portas.gd -- [mapa] [paletes]
## "paletes": antes, solta paletes como na luta do Encarregado (a malha é refeita várias vezes).
const LIMITE := 14.0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var mapa: String = a[0] if a.size() > 0 else "terreo_expandido"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar(mapa)
	await process_frame
	main._entrar_no_teste()
	var h: Horda = main.horda
	h.ligada = false
	h.set_process(true)
	var p: Progressao = main.progressao
	var j: Jogador = main.jogador
	j.travado = true
	if main.missao:
		main.missao.set_process(false)
	while not h.nav_pronta: await physics_frame
	if a.has("paletes"):
		var z := h.nascer(ModeloZumbi.Tipo.PESADO, false, Vector3(52, 0, 24), 0.0)
		var ch := Chefes.vestir(z, "encarregado", h)
		ch.acordado = false
		z.fixo = true
		for k in 3:
			ch.soltar_palete(Vector3(44 + k * 5, 0, 17))
			for q in 200: await physics_frame
		z.queue_free()
		h.vivos.erase(z)
	for porta in p.portas:
		if not porta["aberta"]:
			p._abrir(porta)
	for k in 90: await physics_frame
	while h._assando: await physics_frame
	for k in 20: await physics_frame
	print("regioes: ", NavigationServer3D.map_get_regions(main.get_world_3d().navigation_map).size())
	Engine.time_scale = 1.0
	var ruins := 0
	for porta in p.portas:
		var no: Node3D = porta["no"]
		var d: Dictionary = main.construtor.pecas[int(porta["i"])]
		var c := Vector3(d["x"], 0, d["z"])
		var b := Basis(Vector3.UP, deg_to_rad(float(d["giro"])))
		for lado in [1.0, -1.0]:
			var zs: Array = []
			j.global_position = c + b * Vector3(0, 0.1, -4.0 * lado)
			for dx in [-3.0, -1.9, -0.8, 0.8, 1.9, 3.0]:
				for dz in [0.6, 2.5]:
					var z := h.nascer(ModeloZumbi.Tipo.ERRANTE if absf(dx) < 2.5 else ModeloZumbi.Tipo.PESADO, false, c + b * Vector3(dx, 0, dz * lado), 0.0)
					z._nascendo = 0.0
					zs.append([z, dx, dz, -1.0])
			var t := 0.0
			while t < LIMITE:
				await physics_frame
				t += 1.0 / 60.0
				h.vida_jogador = 1000.0
				for q in zs:
					if q[3] < 0.0 and is_instance_valid(q[0]):
						var l: Vector3 = b.inverse() * (q[0].global_position - c)
						if l.z * lado < -0.6 and absf(l.x) < 2.6: q[3] = t
			var falha: Array = []
			var pior := 0.0
			for q in zs:
				if q[3] < 0.0:
					falha.append("(%.1f,%.1f)->%s" % [q[1], q[2], str(b.inverse() * (q[0].global_position - c)) if is_instance_valid(q[0]) else "sumiu"])
				pior = maxf(pior, q[3])
				if is_instance_valid(q[0]):
					h.vivos.erase(q[0])
					q[0].queue_free()
			ruins += falha.size()
			print("PORTA %s (%.0f,%.0f) lado %+d: %d/12 passaram, pior %.1fs %s" % [porta["area"], c.x, c.z, int(lado), 12 - falha.size(), pior, falha])
			for k in 5: await physics_frame
	print("TOTAL sem passar: ", ruins)
	quit()
