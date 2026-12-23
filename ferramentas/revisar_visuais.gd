extends SceneTree
## Captura as peças e os ambientes na versão atual, usando o mesmo enquadramento em cada rodada.
## godot --path . --resolution 1280x720 -s ferramentas/revisar_visuais.gd -- <pasta> [modelos|ambientes]

const TOUR = preload("res://tests/_tour.gd")
const NOVAS = preload("res://tests/_vistas_novas.gd")
const VISTA_MODELO := Vector2i(480, 360)
const NOMES_ZUMBIS := ["errante", "corredor", "pesado", "gotejador"]

var _pasta: String
var _visor: SubViewport
var _camera: Camera3D
var _plano: MeshInstance3D
var _modelos: Array[Dictionary] = []
var _ambientes: Array[Dictionary] = []
var _erros := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		push_error("Indique a pasta de saída e execute com renderização gráfica.")
		quit(1)
		return
	_pasta = args[0]
	var modo := args[1] if args.size() > 1 else ""
	await process_frame
	if modo != "ambientes":
		DirAccess.make_dir_recursive_absolute(_pasta.path_join("modelos"))
		await _capturar_modelos()
		_gravar_json("modelos.json", _modelos)
	if modo != "modelos":
		DirAccess.make_dir_recursive_absolute(_pasta.path_join("ambientes"))
		await _capturar_ambientes()
		_gravar_json("ambientes.json", _ambientes)
	print("CAPTURAS: %d modelos, %d vistas, %d erros" % [_modelos.size(), _ambientes.size(), _erros])
	quit(1 if _erros else 0)


func _capturar_modelos() -> void:
	Catalogo.definir_luz_assada(false)
	_visor = SubViewport.new()
	_visor.size = VISTA_MODELO
	_visor.own_world_3d = true
	_visor.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_visor)

	var ambiente := WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.background_mode = Environment.BG_COLOR
	ambiente.environment.background_color = Color("#635C6E")
	ambiente.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.environment.ambient_light_color = Color("#E6DEF4")
	ambiente.environment.ambient_light_energy = 0.50
	_visor.add_child(ambiente)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-46, 24, 0)
	luz.light_energy = 0.49
	luz.shadow_enabled = true
	_visor.add_child(luz)

	_plano = MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(50, 50)
	_plano.mesh = plano
	var cinza := StandardMaterial3D.new()
	cinza.albedo_color = Color("#827A89")
	cinza.roughness = 1.0
	_plano.material_override = cinza
	_visor.add_child(_plano)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.005
	_visor.add_child(_camera)
	_camera.make_current()

	for id: String in Catalogo.pecas():
		var def: Dictionary = Catalogo.pecas()[id]
		var no := Catalogo.criar_no(id, 0, false, Vector3.ONE, null, "", int(def.get("qtd", {}).get("padrao", 12)))
		await _modelo(id, def["nome"], def["cat"], no)
		if id == "luz_galpao":
			await _modelo("luz_galpao_detalhe", "Luminária de galpão · cúpula", def["cat"],
				Catalogo.criar_no(id, 0, false), Vector3(2, 0.4, 3), AABB(Vector3(-0.26, -0.52, -0.26), Vector3(0.52, 0.40, 0.52)))
	for variante in range(1, 4):
		await _modelo("escada_ferro_%d" % variante, Catalogo.pecas()["escada_ferro"]["variantes"][variante]["nome"],
			"Estrutura", Catalogo.criar_no("escada_ferro", variante, false))

	for id: String in Armas.carregar().map(func(a: Dictionary) -> String: return a["id"]):
		var no := ModeloEscopta.criar() if id == "escopta" else (Atirador.MODELOS[id] as PackedScene).instantiate() as Node3D
		var energia := no.get_node_or_null("Energia")
		if energia:
			energia.free()
		await _modelo("arma_" + id, id, "Armas", no, Vector3(3.0, 1.22, 1.15))
	for tipo in NOMES_ZUMBIS.size():
		var no := Zumbi.new(tipo)
		no.so_visual = true
		await _modelo("criatura_" + NOMES_ZUMBIS[tipo], NOMES_ZUMBIS[tipo], "Criaturas", no)
		var frente := Zumbi.new(tipo)
		frente.so_visual = true
		await _modelo("criatura_" + NOMES_ZUMBIS[tipo] + "_frente", NOMES_ZUMBIS[tipo] + " · frente",
			"Criaturas", frente, Vector3(2, 1.35, -3))

	for vazio: bool in [false, true]:
		var estado := "vazio" if vazio else "pronto"
		var municao := Node3D.new()
		_item(municao, "municao_corpo", true)
		var porta := _item(municao, "municao_porta", true)
		porta.position = ModeloPostos.TOPO_PORTA
		if not vazio:
			porta.scale.y = ModeloPostos.PORTA_ABERTA
			_item(municao, "municao_recheio", true)
		await _modelo("posto_municao_" + estado, "Posto de munição " + estado, "Itens", municao)
		var cura := Node3D.new()
		_item(cura, "cura_corpo", false)
		if not vazio:
			_item(cura, "cura_liquido", false).position = ModeloPostos.FUNDO_TUBOS
		await _modelo("posto_cura_" + estado, "Posto de cura " + estado, "Itens", cura)
	_visor.free()


func _item(pai: Node3D, id: String, de_municao: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ModeloPostos.malha(id)
	mi.material_override = ModeloPostos.material(de_municao)
	pai.add_child(mi)
	return mi


func _modelo(id: String, nome: String, categoria: String, no: Node3D, direcao := Vector3(2, 1.35, 3),
		recorte := AABB()) -> void:
	_visor.add_child(no)
	no.process_mode = Node.PROCESS_MODE_DISABLED
	var caixa := recorte if recorte.has_volume() else Loja._caixa_de(no)
	if not caixa.has_volume():
		push_error("Modelo sem limites: " + id)
		_erros += 1
		no.free()
		return
	var centro := caixa.get_center()
	var maior := maxf(caixa.size.y, maxf(caixa.size.x, caixa.size.z))
	_plano.position = Vector3(centro.x, caixa.position.y - maxf(0.002, maior * 0.005), centro.z)
	_camera.position = centro + direcao.normalized() * (maior * 1.8 + 0.4)
	_camera.look_at(centro)
	var largura := caixa.size.dot(_camera.basis.x.abs())
	var altura := caixa.size.dot(_camera.basis.y.abs())
	_camera.size = maxf(altura, largura * float(VISTA_MODELO.y) / VISTA_MODELO.x) * 1.19
	await process_frame
	await RenderingServer.frame_post_draw
	var arquivo := "modelos/" + id + ".png"
	_salvar(_visor.get_texture().get_image(), arquivo)
	_modelos.append({"id": id, "nome": nome, "categoria": categoria, "foto": arquivo})
	no.free()


func _capturar_ambientes() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("noite", 0.42)
	main.carregar("sala1_referencia_otimizada")
	main.TelaPS1.altura = 360
	await process_frame
	main._entrar_no_teste()
	var j: Jogador = main.jogador
	j.set_physics_process(false)
	j.travado = true
	main.horda.ligada = false
	main.atirador.visible = false
	(main.get_node("Hud") as CanvasLayer).hide()
	j.camera.fov = 80.0
	await _esperar_luz(main)
	var vistas: Array = TOUR.VISTAS + NOVAS.VISTAS
	for v: Array in vistas:
		await _vista(main, v[0], v[1], v[2])
	main._sair_do_teste()
	await process_frame
	main.carregar("estande")
	await process_frame
	main._entrar_no_teste()
	j = main.jogador
	j.set_physics_process(false)
	j.travado = true
	main.horda.ligada = false
	await _esperar_luz(main)
	var olho := j.camera.global_position
	var alvo := olho - j.camera.global_basis.z * 8.0
	await _vista(main, "estande", olho, alvo)
	for a: Dictionary in main.atirador.armas:
		main.atirador.dar_arma(main.atirador.indice_de(a["id"]))
		await create_timer(0.45).timeout
		await _vista(main, "primeira_pessoa_" + String(a["id"]), olho, alvo)
	main._sair_do_teste()
	await process_frame


func _esperar_luz(main: Node) -> void:
	await create_timer(0.8).timeout
	var inicio := Time.get_ticks_msec()
	while main.luz_assada.assando() and Time.get_ticks_msec() - inicio < 120000:
		await process_frame
	if main.luz_assada.assando():
		push_error("A luz da cena ainda não terminou.")
		_erros += 1


func _vista(main: Node, id: String, olho: Vector3, alvo: Vector3) -> void:
	var j: Jogador = main.jogador
	j.global_position = olho - Vector3.UP * j.camera.position.y
	j.olhar_para(alvo)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var arquivo := "ambientes/" + id + ".png"
	_salvar(img, arquivo)
	var teto: Array = []
	for deslocamento: Vector3 in [Vector3.ZERO, Vector3(0.55, 0, 0), Vector3(-0.55, 0, 0), Vector3(0, 0, 0.55), Vector3(0, 0, -0.55)]:
		teto.append(_altura_teto(main.construtor, olho + deslocamento))
	_ambientes.append({"id": id, "foto": arquivo, "teto_m": teto, "luz_imagem": _tons(img)})


func _altura_teto(c: Construtor, olho: Vector3) -> Variant:
	var distancia := INF
	for i in c.pecas.size():
		var d: Dictionary = c.pecas[i]
		if d["id"] not in ["chao", "laje"]:
			continue
		var no: Node3D = c._nos[i]
		var p := no.to_local(olho)
		var caixa := Catalogo.aabb(d["id"], c._esc(d))
		var acima := caixa.position.y - p.y
		if acima > 0.0 and acima < distancia and p.x >= caixa.position.x and p.x <= caixa.end.x \
				and p.z >= caixa.position.z and p.z <= caixa.end.z:
			distancia = acima
	return snappedf(distancia, 0.01) if distancia <= 7.5 else null


func _tons(img: Image) -> Dictionary:
	var escuros := 0
	var claros := 0
	var amostras := 0
	for y in range(0, img.get_height(), 8):
		for x in range(0, img.get_width(), 8):
			var tom := img.get_pixel(x, y).get_luminance()
			escuros += int(tom < 0.12)
			claros += int(tom > 0.92)
			amostras += 1
	return {"escuros_pct": snappedf(100.0 * escuros / amostras, 0.1), "estouro_pct": snappedf(100.0 * claros / amostras, 0.1)}


func _salvar(img: Image, arquivo: String) -> void:
	if img.save_png(_pasta.path_join(arquivo)) != OK:
		push_error("Erro ao salvar " + arquivo)
		_erros += 1


func _gravar_json(nome: String, dados: Array) -> void:
	var arq := FileAccess.open(_pasta.path_join(nome), FileAccess.WRITE)
	if arq == null:
		_erros += 1
		return
	arq.store_string(JSON.stringify(dados, "\t"))
