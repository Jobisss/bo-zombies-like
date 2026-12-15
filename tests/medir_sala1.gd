extends SceneTree
## Executar com janela, sem VSync, para medir o caminho 3D real a 1280 × 720.

const VISTAS := [
	["estacoes", Vector3(-33.0, 9.05, 8.85), Vector3(-20.0, 10.35, 5.7)],
	["fachada", Vector3(-25.75, 9.05, 6.75), Vector3(-25.75, 10.8, -1.0)],
	["galeria", Vector3(-15.0, 8.05, 9.15), Vector3(-3.0, 9.8, 5.8)],
	["copa", Vector3(-4.8, 8.05, 7.6), Vector3(-0.4, 9.35, 4.0)],
	["patamar", Vector3(-7.0, 3.1, 19.0), Vector3(-8.8, 5.1, 11.8)],
	["banheiro", Vector3(-32.0, 9.05, 11.05), Vector3(-30.2, 10.2, 14.9)],
	["modelos", Vector3(-32.0, 9.05, 8.71), Vector3(-32.25, 10.0, 7.15)],
	["vao_alto", Vector3(-3.7, 8.05, 9.15), Vector3(-0.4, 11.8, 9.85)],
]
const AQUECIMENTO := 1_100_000
const TEMPO_AMOSTRA := 2_500_000


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var nomes := Array(args).filter(func(arg: String) -> bool: return not arg.begins_with("--"))
	if nomes.is_empty():
		nomes = ["sala1_referencia_otimizada"]
	if DisplayServer.get_name() == "headless":
		push_error("Este teste precisa de GPU e janela.")
		quit(1)
		return
	var cena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for nome in nomes:
		if not cena.listar_mapas().has(nome):
			push_error("Mapa inexistente: " + nome)
			quit(1)
			return
		await _medir_mapa(cena, nome, args.has("--capturas"))
	quit()


func _medir_mapa(cena: Node, nome: String, capturas: bool) -> void:
	cena.carregar(nome)
	cena.aplicar_luz(false, 0, true)
	cena.aplicar_sombras(true, true)
	cena.alternar_teste()
	var jogador: Jogador = cena.jogador
	jogador.travado = true
	jogador.alternar_voo()
	print("MAPA %s GPU %s RESOLUCAO %s PECAS %d LOTES %d" % [nome,
		RenderingServer.get_video_adapter_name(), root.size,
		cena.construtor.pecas.size(), cena.construtor.qtd_lotes()])
	for vista in VISTAS:
		jogador.position = vista[1]
		jogador.olhar_para(vista[2])
		await _medir(vista[0])
		if capturas:
			await RenderingServer.frame_post_draw
			var caminho := "res://.godot/%s_%s.png" % [nome, vista[0]]
			root.get_texture().get_image().save_png(caminho)
	cena.alternar_teste()
	await process_frame


func _medir(nome: String) -> void:
	var inicio := Time.get_ticks_usec()
	while Time.get_ticks_usec() - inicio < AQUECIMENTO:
		await process_frame
	var amostras: Array[float] = []
	var chamadas: int = 0
	var triangulos: int = 0
	inicio = Time.get_ticks_usec()
	var anterior := inicio
	while anterior - inicio < TEMPO_AMOSTRA:
		await process_frame
		var agora := Time.get_ticks_usec()
		amostras.append((agora - anterior) / 1000.0)
		anterior = agora
		chamadas = maxi(chamadas, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		triangulos = maxi(triangulos, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	amostras.sort()
	var p95 := amostras[ceili(amostras.size() * 0.95) - 1]
	print("%s fps=%.1f p95_ms=%.2f draw_calls=%d triangulos=%d" % [nome,
		amostras.size() * 1_000_000.0 / (anterior - inicio), p95, chamadas, triangulos])
