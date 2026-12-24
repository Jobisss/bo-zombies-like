extends SceneTree
## Fotos de perto das luminárias, dos vidros e dos objetos do térreo (não é teste), para comparar antes e depois.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_props.gd -- <saida> [só esta vista...]
## Vista: nome, pé do jogador, para onde olha. ENERGIA=0: antes do gerador.
const VISTAS := [
	["01_aquario", Vector3(28.6, 0, 24.6), Vector3(33.0, 1.3, 19.5)],
	["02_vidro_raspando", Vector3(30.0, 0, 23.0), Vector3(36.5, 1.5, 22.0)],
	["03_estudio_vidro", Vector3(25.0, 0, 9.5), Vector3(18.5, 1.4, 7.0)],
	["04_porta_vidro", Vector3(3.6, 0, 23.6), Vector3(0.1, 1.5, 21.8)],
	["05_luminaria", Vector3(20.5, 0, 24.6), Vector3(20.5, 2.9, 22.0)],
	["06_copa_mesa", Vector3(9.3, 0, 8.6), Vector3(4.6, 1.5, 6.0)],
	["07_copa_cozinha", Vector3(6.0, 0, 5.0), Vector3(11.0, 1.2, 1.0)],
	["08_poste", Vector3(12.0, 0, 41.5), Vector3(9.0, 2.6, 37.5)],
	["09_arandela", Vector3(84.5, 0, 27.5), Vector3(87.9, 1.6, 26.0)],
	["10_galpao", Vector3(55.5, 0, 26.0), Vector3(52.0, 3.4, 21.0)],
	["11_carros", Vector3(43.0, 0, 48.0), Vector3(36.0, 1.0, 43.0)],
	["12_noc", Vector3(58.5, 0, 6.5), Vector3(63.5, 1.5, 2.8)],
	["13_plantas", Vector3(36.6, 0, 27.6), Vector3(39.2, 0.8, 25.2)],
	["14_estacoes", Vector3(22.6, 0, 20.4), Vector3(18.0, 0.9, 17.0)],
	# daqui para baixo: reagindo (o 4º item diz o que acontece antes da foto)
	["21_lampada_quebra", Vector3(20.5, 0, 24.6), Vector3(20.5, 2.6, 21.5), ["luz_quadrada", Vector3(20.5, 0, 22), 0.12]],
	["22_lampada_depois", Vector3(20.5, 0, 25.6), Vector3(20.5, 1.9, 21.5), ["", Vector3.ZERO, 1.5]],
	["23_vidro_trinca", Vector3(28.6, 0, 24.6), Vector3(33.0, 1.3, 19.5), ["trinca", Vector3(31, 0, 22), 0.1]],
	["24_vidro_quebra", Vector3(28.6, 0, 24.6), Vector3(33.0, 1.3, 19.5), ["painel_vidro", Vector3(31, 0, 22), 0.22]],
	["25_vidro_depois", Vector3(28.6, 0, 24.6), Vector3(33.0, 1.0, 19.5), ["", Vector3.ZERO, 1.5]],
	["26_geladeira", Vector3(2.9, 0, 8.6), Vector3(0.6, 1.0, 9.8), ["geladeira_copa", Vector3(0.5, 0, 9.8), 0.8]],
	["31_geladeira_dentro", Vector3(1.75, 0, 9.55), Vector3(0.5, 1.05, 9.8), ["geladeira_copa", Vector3(0.5, 0, 9.8), 0.6]],
	["32_congelador", Vector3(1.45, 0, 9.75), Vector3(0.5, 1.6, 9.8), ["geladeira_copa", Vector3(0.5, 0, 9.8), 1.0]],
	["33_frigobar", Vector3.ZERO, Vector3.ZERO, ["frigobar_copa", Vector3(10, 0, 0), 0.7]],
	["27_carro", Vector3(16.6, 0, 47.6), Vector3(18.8, 0.5, 53.0), ["carro_hatch", Vector3(18.3, 0, 53.5), 0.3]],
	["29_cafe", Vector3.ZERO, Vector3.ZERO, ["maquina_cafe_copa", Vector3(12, 0, 0), 1.7]],
	["30_rack", Vector3.ZERO, Vector3.ZERO, ["rack_servidor_fileira", Vector3(60, 0, 8), 0.06]],
	["36_carpete", Vector3(27.5, 0, 24.2), Vector3(18.0, 0.0, 26.5)],
	["37_telas", Vector3(27.2, 0, 21.0), Vector3(25.8, 0.9, 18.7)],
	["34_vaso_quebra", Vector3(36.9, 0, 26.6), Vector3(39.2, 0.4, 25.2), ["vaso", Vector3(39.2, 0, 25.2), 0.16]],
	["35_vaso_depois", Vector3(36.9, 0, 26.6), Vector3(39.2, 0.4, 25.2), ["", Vector3.ZERO, 1.2]],
	["28_impressora", Vector3.ZERO, Vector3.ZERO, ["impressora_salao", Vector3(20, 0, 20), 0.6]],
]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("noite", 0.42)
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	main.horda.ligada = false
	var j: Jogador = main.jogador
	j.travado = true
	j.set_physics_process(false)
	for p in main.progressao.portas:
		if not p["aberta"]: main.progressao._abrir(p)
	if main.missao: main.missao.definir_energia(OS.get_environment("ENERGIA") != "0")
	var luz: LuzAssada = main.luz_assada
	luz.pressa = true
	var todas: Array = []
	for z in main.construtor.zonas_vis: todas.append(z["nome"])
	luz.pedir_zonas(todas)
	while not luz.zonas_prontas(todas) or is_instance_valid(main._tela_carregando) or luz.assando() or not luz._faltam().is_empty():
		await process_frame
	print("LUZ ms=%d luzes=%d vertices=%d" % [luz.ultimo_ms, luz.ultimo_luzes, luz.ultimo_vertices])
	main.atirador.visible = false
	if main.get("_hud_tiro"): main._hud_tiro.visible = false
	var rs := RenderingServer
	for v in VISTAS:
		if a.size() > 1 and not a.slice(1).has(String(v[0]).left(2)): continue
		var acao: Array = v[3] if v.size() > 3 else []
		var alvo: Dictionary = _perto(main, acao[0], acao[1]) if not acao.is_empty() and acao[0] != "" else {}
		if v[1] == Vector3.ZERO and not alvo.is_empty():
			var no: Node3D = alvo["no"]
			v = [v[0], no.global_position + no.global_basis.z.normalized() * 2.2 + no.global_basis.x.normalized() * 0.9, alvo["centro"]]
		j.global_position = v[1]
		j.olhar_para(v[2])
		main._atualizar_zonas(false)
		if main.salas_longe: main.salas_longe.terminar()
		for k in 12: await process_frame
		if not acao.is_empty():
			_agir(main, alvo, acao[0], v[1])
			await create_timer(acao[2]).timeout
			print("  luz refeita: %d ms" % luz.ultimo_ms)
		root.get_texture().get_image().save_png(a[0].path_join(v[0] + ".png"))
		print("VISTA %s draws=%d tris=%d" % [v[0], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()


func _perto(main: Node, id: String, p: Vector3) -> Dictionary:
	var melhor := {}
	for r in main.interativos.reacoes._todas:
		if r["id"] == ("painel_vidro" if id == "trinca" else id) and (melhor.is_empty() \
				or p.distance_to(r["centro"]) < p.distance_to(melhor["centro"])):
			melhor = r
	return melhor


func _agir(main: Node, r: Dictionary, id: String, de: Vector3) -> void:
	if id == "vaso":
		for o in main.interativos._objetos.duplicate():
			if o["def"].get("vaso", false) and de.distance_to((o["no"] as Node3D).global_position) < 4.0:
				main.interativos._quebrar_vaso(o, (o["no"] as Node3D).global_position - de)
		return
	if r.is_empty():
		return
	var re: Reacoes = main.interativos.reacoes
	var dir: Vector3 = ((r["centro"] as Vector3) - de).normalized()
	match id:
		"luz_quadrada": re.quebrar_lampada(r)
		"painel_vidro": re.quebrar_vidro(r, dir)
		"trinca":
			for o in [Vector3(0.2, 0.3, 0), Vector3(-0.4, -0.2, 0)]:
				re._trincar(r, (r["no"] as Node3D).to_global(Vector3(0, 1.5, 0) + o), dir)
		_:
			re.abalar(r["centro"], 1.0)
			re.reagir(r, r["centro"], dir)
