class_name Menu
extends Node3D
## Menu principal: História, Multiplayer Endless (criar sala ou entrar numa) e a tela da sala, com
## os personagens de quem está nela em pé no palco. Atrás, criaturas da Estase em silhueta.
## O jogo em si é o main.tscn (ver ModoJogo); o main.tscn aberto direto continua caindo no Montador.

const OPCOES := "user://opcoes.cfg"
const COR_FUNDO := Color("#6A5A9E")
const COR_CHAO := Color("#4C3F78")
const COR_SILHUETA := Vector3(0.24, 0.17, 0.38)
## Onde ficam os personagens (x, z). No menu são 4; na sala, um por jogador.
const VAGAS := [Vector2(1.0, 0.0), Vector2(2.2, -0.35), Vector2(-0.1, -0.5), Vector2(3.3, -0.8)]
const VITRINE := [["bia", "smg"], ["coronel", "escopta"], ["renatinho", "pistola"], ["gabi", "katana"]]
const CORES_VAGA := JogadorRemoto.CORES

var rede: Rede
var _ui: CanvasLayer
var _tela: Control
var _nome := ""
var _aviso: Label
var _palco: Array[AvatarPessoa] = []
var _palco_de: Array = []  # o que cada vaga está mostrando agora
var _placas: Array[Label3D] = []
var _loja := Loja.new()  # só pelos modelos das armas
var _lista_salas: VBoxContainer
var _codigo: LineEdit
var _botoes: Dictionary = {}
var _quem: VBoxContainer
var _principal: Button
var _dica: Label
## O que o Esc faz na tela atual (vazio = nada: ninguém sai da sala sem querer).
var _voltar := Callable()


func _ready() -> void:
	ModoJogo.atual = ""
	Opcoes.aplicar_tudo()
	rede = Rede.pegar(get_tree()) if get_tree().root.is_node_ready() else null
	var cfg := ConfigFile.new()
	cfg.load(OPCOES)
	_nome = String(cfg.get_value("rede", "nome", ""))
	_montar_palco()
	_ui = CanvasLayer.new()
	add_child(_ui)
	if rede == null:
		# no 1º quadro do jogo a raiz ainda está montando os filhos: a Rede entra no próximo
		await get_tree().process_frame
		rede = Rede.pegar(get_tree())
	rede.sala_mudou.connect(_atualizar_sala)
	rede.entrei.connect(_tela_sala)
	rede.erro.connect(_ao_errar)
	rede.fechou.connect(func(texto: String) -> void:
		_tela_multiplayer()
		_avisar(texto))
	rede.procura.mudou.connect(_atualizar_lista)
	if rede.na_sala():
		_tela_sala()
	elif ModoJogo.recado != "":
		_tela_multiplayer()
		_avisar(ModoJogo.recado)
	else:
		_tela_inicio()
	ModoJogo.recado = ""


func _exit_tree() -> void:
	_loja.free()
	if is_instance_valid(rede):
		rede.procura.procurar(false)


## Esc = Voltar. Aqui e não no _unhandled_input: o campo de texto com o cursor engoliria o primeiro Esc.
func _input(event: InputEvent) -> void:
	if EstiloHq.apertou_esc(event) and _voltar.is_valid():
		get_viewport().set_input_as_handled()
		_voltar.call()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
		Opcoes.alternar_tela()


# ------------------------------------------------------------------ palco (3D)
func _montar_palco() -> void:
	Catalogo.registrar_globais_luz()
	RenderingServer.global_shader_parameter_set("cel", 1.0)
	var amb := Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = COR_FUNDO
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color.WHITE
	amb.ambient_light_energy = 0.75
	var we := WorldEnvironment.new()
	we.environment = amb
	add_child(we)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-40, 30, 0)
	luz.light_energy = 0.7
	add_child(luz)
	var cam := Camera3D.new()
	cam.fov = 36.0
	# o grupo fica na metade direita da tela: a esquerda é do painel
	cam.position = Vector3(-0.3, 1.35, 6.4)
	add_child(cam)
	cam.look_at(Vector3(-0.3, 1.05, 0))
	add_child(Contorno.new())
	Contorno.ajustar_altura(float(get_window().size.y))
	_disco(Vector3(1.6, -0.02, -0.4), 3.3, COR_CHAO)
	# lua cheia de HQ atrás do grupo
	var lua := MeshInstance3D.new()
	var q := SphereMesh.new()
	q.radius = 3.1
	q.height = 6.2
	lua.mesh = q
	lua.scale.z = 0.02
	lua.position = Vector3(2.0, 2.2, -12)
	lua.material_override = _chapado(Color("#F0D9A0"))
	add_child(lua)
	_raios(Vector3(2.0, 2.2, -13))
	var acaso := RandomNumberGenerator.new()
	acaso.seed = 7
	for k in 9:
		var z := Zumbi.new(k % 4)
		z.so_visual = true
		z.set_physics_process(false)
		add_child(z)
		z.position = Vector3(-4.2 + k * 1.35 + acaso.randf_range(-0.2, 0.2), 0, acaso.randf_range(-4.6, -3.4))
		z.rotation.y = PI + acaso.randf_range(-0.3, 0.3)
		z._mat.set_shader_parameter("usa_pele", false)
		z._mat.set_shader_parameter("luz_amb", COR_SILHUETA)
		z._mat.set_shader_parameter("luz_cor", Vector3.ZERO)
	for k in VAGAS.size():
		var l := Label3D.new()
		l.font = EstiloHq.fonte()
		l.font_size = 48
		l.outline_size = 16
		l.pixel_size = 0.0028
		l.outline_modulate = EstiloHq.NANQUIM
		l.position = Vector3(VAGAS[k].x, 2.0, VAGAS[k].y)
		add_child(l)
		_placas.append(l)
		_palco.append(null)
		_palco_de.append("")


## Raios girando devagar atrás da lua.
func _raios(onde: Vector3) -> void:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 a : source_color;
uniform vec3 b : source_color;
void fragment() {
	vec2 p = UV - 0.5;
	float s = sin(atan(p.y, p.x) * 11.0 + TIME * 0.3);
	ALBEDO = mix(a, b, smoothstep(-0.02, 0.02, s));
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("a", COR_FUNDO)
	m.set_shader_parameter("b", Color("#8468BC"))
	var q := QuadMesh.new()
	q.size = Vector2(70, 70)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.position = onde
	add_child(mi)


func _chapado(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = cor
	return m


func _disco(onde: Vector3, raio: float, cor: Color) -> void:
	var c := CylinderMesh.new()
	c.top_radius = raio
	c.bottom_radius = raio
	c.height = 0.02
	c.radial_segments = 72
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = _chapado(cor)
	mi.position = onde
	add_child(mi)


## Põe (ou tira, com pers vazio) o personagem na vaga k.
func _por_no_palco(k: int, pers: String, arma := "", nome := "", pronto := false) -> void:
	if _palco_de[k] != pers + arma:
		_palco_de[k] = pers + arma
		if is_instance_valid(_palco[k]):
			_palco[k].queue_free()
		_palco[k] = null
		if pers != "":
			var a := AvatarPessoa.new(pers)
			add_child(a)
			a.position = Vector3(VAGAS[k].x, 0, VAGAS[k].y)
			a.rotation.y = PI + [-0.25, -0.45, 0.15, -0.6][k]
			a.material.set_shader_parameter("luz_amb", Vector3(0.78, 0.74, 0.86))
			a.material.set_shader_parameter("luz_cor", Vector3(0.34, 0.3, 0.2))
			if arma != "":
				var m := Node3D.new()
				m.add_child(_loja._modelo_arma(arma))
				var caixa := Loja._caixa_de(m)
				a.por_arma(m, caixa, caixa.size.z < 0.42)
				a.pose = AvatarPessoa.Pose.ARMADO
				a.mira = -0.12
			_palco[k] = a
	if is_instance_valid(_palco[k]):
		_palco[k].acenando = pronto and arma == ""
	_placas[k].text = nome
	_placas[k].modulate = CORES_VAGA[k]


func _vitrine() -> void:
	for k in VAGAS.size():
		_por_no_palco(k, VITRINE[k][0], VITRINE[k][1])


# ------------------------------------------------------------------ telas
## Tela nova: coluna de itens num adesivo do lado esquerdo.
func _nova_tela(largura: float, painel := true) -> VBoxContainer:
	if is_instance_valid(_tela):
		_tela.queue_free()
	_aviso = null
	_lista_salas = null
	_codigo = null
	_quem = null
	_voltar = Callable()
	_botoes.clear()
	_tela = Control.new()
	_tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_tela)
	var p := PanelContainer.new()
	var fundo: StyleBox = StyleBoxEmpty.new()
	if painel:
		fundo = EstiloHq.recorte(EstiloHq.CREME, 0.018, 6, 26)
		(fundo as StyleBoxFlat).shadow_offset = Vector2(8, 10)
	p.add_theme_stylebox_override("panel", fundo)
	p.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.offset_left = 48
	p.offset_right = 48 + largura
	_tela.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	return v


func _linha_aviso(v: VBoxContainer) -> void:
	_aviso = EstiloHq.texto("", 16, Color("#B0304A"))
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso.custom_minimum_size.x = 100
	_aviso.visible = false
	v.add_child(_aviso)


func _avisar(texto: String) -> void:
	if is_instance_valid(_aviso):
		_aviso.text = texto
		_aviso.visible = texto != ""


## Botões em escada (cada degrau começa um pouco mais à direita), chegando um depois do outro.
func _degrau(v: VBoxContainer, item: Control, k: int) -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 8 + 15 * k)
	m.add_theme_constant_override("margin_right", 74 - 15 * k)
	m.add_child(item)
	v.add_child(m)
	m.modulate.a = 0.0
	var tw := m.create_tween()
	tw.tween_interval(0.12 + 0.06 * k)
	tw.tween_property(m, "modulate:a", 1.0, 0.12)


func _tela_inicio() -> void:
	rede.procura.procurar(false)
	var v := _nova_tela(500, false)
	v.add_theme_constant_override("separation", 13)
	v.add_child(LogoOnda.new())
	var h := EstiloHq.botao("MODO HISTÓRIA", func() -> void: ModoJogo.abrir(get_tree(), ModoJogo.HISTORIA), EstiloHq.AMARELO, 28)
	_degrau(v, h, 0)
	_degrau(v, EstiloHq.botao("MULTIPLAYER ENDLESS", _tela_multiplayer, EstiloHq.MENTA, 25), 1)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	for b: Array in [["Opções", TelaOpcoes], ["Controles", TelaControles]]:
		var bt := EstiloHq.botao(b[0], Callable(), EstiloHq.LILAS, 20)
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bt.pressed.connect(_abrir_por_cima.bind(b[1], bt))
		linha.add_child(bt)
	_degrau(v, linha, 2)
	if OS.is_debug_build():
		_degrau(v, EstiloHq.botao("Montador de mapas", func() -> void: get_tree().change_scene_to_file(ModoJogo.JOGO), EstiloHq.CREME, 16), 3)
	_degrau(v, EstiloHq.botao("Sair", func() -> void: get_tree().quit(), EstiloHq.CINZA, 17), 4)
	h.grab_focus()
	_vitrine()


## Opções ou Controles por cima do menu; ao fechar, o foco volta para o botão que abriu.
func _abrir_por_cima(qual: GDScript, botao: Button) -> void:
	var t: Control = qual.new()
	_tela.hide()
	t.connect("voltar", func() -> void:
		_tela.show()
		botao.grab_focus())
	_ui.add_child(t)


func _tela_multiplayer() -> void:
	var v := _nova_tela(470)
	v.add_child(EstiloHq.faixa("MULTIPLAYER", 40, EstiloHq.ROSA, 50.0))
	var nome := EstiloHq.campo("Seu nome", Rede.TAM_NOME)
	nome.text = _nome
	nome.text_changed.connect(func(t: String) -> void: _nome = t)
	v.add_child(nome)
	v.add_child(HSeparator.new())
	v.add_child(EstiloHq.texto("Criar uma sala", 17, EstiloHq.TINTA, false))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	v.add_child(linha)
	for b: Array in [["Pela internet", false, EstiloHq.AMARELO], ["Na rede local", true, EstiloHq.LILAS]]:
		var bt := EstiloHq.botao(b[0], _criar.bind(b[1]), b[2], 18)
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(bt)
		_botoes[b[0]] = bt
	v.add_child(EstiloHq.texto("Entrar na sala de um amigo", 17, EstiloHq.TINTA, false))
	var linha2 := HBoxContainer.new()
	linha2.add_theme_constant_override("separation", 10)
	v.add_child(linha2)
	_codigo = EstiloHq.campo("Código da sala", 15)
	_codigo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_codigo.text_submitted.connect(func(_t: String) -> void: _entrar(_codigo.text))
	linha2.add_child(_codigo)
	var e := EstiloHq.botao("Entrar", func() -> void: _entrar(_codigo.text), EstiloHq.MENTA, 18)
	linha2.add_child(e)
	_botoes["entrar"] = e
	_lista_salas = VBoxContainer.new()
	_lista_salas.add_theme_constant_override("separation", 8)
	v.add_child(_lista_salas)
	_linha_aviso(v)
	_voltar = func() -> void:
		rede.sair()
		_tela_inicio()
	v.add_child(EstiloHq.botao("Voltar", _voltar, EstiloHq.CINZA, 17))
	(nome if _nome == "" else _codigo).grab_focus()
	rede.procura.procurar(true)
	_atualizar_lista()
	_vitrine()


func _atualizar_lista() -> void:
	if not is_instance_valid(_lista_salas):
		return
	for f in _lista_salas.get_children():
		f.queue_free()
	var salas := rede.procura.salas
	if salas.is_empty():
		return
	_lista_salas.add_child(EstiloHq.texto("Salas na sua rede", 15, EstiloHq.TINTA, false))
	for ip: String in salas:
		var s: Dictionary = salas[ip]
		_lista_salas.add_child(EstiloHq.botao("%s  ·  %s  ·  %d/%d" % [s["nome"], s["codigo"], s["quantos"], Rede.MAX_JOGADORES],
			_entrar.bind(ip), EstiloHq.LILAS, 16))


func _guardar_nome() -> bool:
	_nome = _nome.strip_edges()
	if _nome == "":
		_avisar("Escreva seu nome primeiro.")
		return false
	var cfg := ConfigFile.new()
	cfg.load(OPCOES)
	cfg.set_value("rede", "nome", _nome)
	cfg.save(OPCOES)
	return true


func _ocupar(sim: bool) -> void:
	for b: Button in _botoes.values():
		b.disabled = sim


## O servidor de salas pode estar dormindo: sem este aviso parece que travou.
func _avisar_demora() -> void:
	var tela := _tela
	await get_tree().create_timer(6.0).timeout
	if is_instance_valid(tela) and tela == _tela and _botoes["entrar"].disabled and not rede.local:
		_avisar("O servidor de salas está acordando. Pode levar até 1 minuto...")


func _criar(na_rede_local: bool) -> void:
	if _guardar_nome():
		_ocupar(true)
		_avisar("Abrindo a sala...")
		_avisar_demora()
		rede.criar(_nome, na_rede_local)


func _entrar(destino: String) -> void:
	if not _guardar_nome():
		return
	if destino.strip_edges() == "":
		_avisar("Escreva o código que seu amigo passou.")
		return
	_ocupar(true)
	_avisar("Entrando...")
	_avisar_demora()
	rede.entrar(_nome, destino)


func _ao_errar(texto: String) -> void:
	_ocupar(false)
	_avisar(texto)


# ------------------------------------------------------------------ a sala
func _tela_sala() -> void:
	rede.procura.procurar(false)
	var v := _nova_tela(500)
	v.add_child(EstiloHq.texto("Código da sala", 16))
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 16)
	v.add_child(linha)
	linha.add_child(EstiloHq.titulo(rede.codigo, 50))
	var copiar := EstiloHq.botao("Copiar", Callable(), EstiloHq.LILAS, 16)
	copiar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	copiar.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(rede.codigo)
		copiar.text = "Copiado!")
	linha.add_child(copiar)
	if rede.local and rede.sou_dono():
		var ip := ProcuraLocal.meu_ip()
		v.add_child(EstiloHq.texto("Só na rede local. Se o código não achar, use o IP %s" % ip if ip != "" else "Só na rede local.", 14))
	_quem = VBoxContainer.new()
	_quem.add_theme_constant_override("separation", 6)
	v.add_child(_quem)
	v.add_child(EstiloHq.texto("Seu personagem", 16, EstiloHq.TINTA, false))
	var grade := GridContainer.new()
	grade.columns = 4
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 8)
	v.add_child(grade)
	for p: String in Rede.PERSONAGENS:
		var b := EstiloHq.botao(Rede.NOMES[p], func() -> void: rede.pedir(p, _pronto()), EstiloHq.CINZA, 15)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grade.add_child(b)
		_botoes[p] = b
	_dica = EstiloHq.texto("", 15)
	v.add_child(_dica)
	if rede.sou_dono():
		_principal = EstiloHq.botao("Começar", rede.comecar)
	else:
		_principal = EstiloHq.botao("Estou pronto", func() -> void: rede.pedir(_ficha()["pers"], not _pronto()), EstiloHq.MENTA)
	v.add_child(_principal)
	v.add_child(EstiloHq.botao("Sair da sala", rede.sair, EstiloHq.CINZA, 16))
	_principal.grab_focus()
	_atualizar_sala()


func _ficha() -> Dictionary:
	return rede.jogadores.get(rede.meu_id(), {"pers": "bia", "pronto": false})


func _pronto() -> bool:
	return _ficha()["pronto"]


func _atualizar_sala() -> void:
	if not is_instance_valid(_quem) or not rede.na_sala():
		return
	for f in _quem.get_children():
		_quem.remove_child(f)
		f.queue_free()
	var ids: Array = rede.jogadores.keys()
	for k in Rede.MAX_JOGADORES:
		if k >= ids.size():
			_por_no_palco(k, "")
			continue
		var j: Dictionary = rede.jogadores[ids[k]]
		var pronto: bool = j["pronto"] or ids[k] == 1
		_por_no_palco(k, j["pers"], "", j["nome"], j["pronto"])
		var estado := "dono da sala" if ids[k] == 1 else ("pronto" if pronto else "escolhendo...")
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", EstiloHq.adesivo((CORES_VAGA[k] as Color).lightened(0.3), 3, 10, 7))
		var h := HBoxContainer.new()
		p.add_child(h)
		var n := EstiloHq.texto("%s  (%s)" % [j["nome"], Rede.NOMES[j["pers"]]], 17, EstiloHq.TINTA, false)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		h.add_child(EstiloHq.texto(estado, 15))
		_quem.add_child(p)
	for p: String in Rede.PERSONAGENS:
		var meu: bool = _ficha()["pers"] == p
		(_botoes[p] as Button).disabled = not meu and not rede._livre(p)
		EstiloHq.pintar(_botoes[p], EstiloHq.ROSA if meu else EstiloHq.CREME.darkened(0.06))
	if rede.sou_dono():
		_principal.disabled = not rede.pode_comecar()
		if ids.size() == 1:
			_dica.text = "Passe o código para até 3 amigos, ou comece sozinho."
		else:
			_dica.text = "Todos prontos!" if rede.pode_comecar() else "Esperando todos ficarem prontos..."
	else:
		_principal.text = "Não estou pronto" if _pronto() else "Estou pronto"
		_dica.text = "Esperando o dono começar..." if _pronto() else "Escolha o personagem e fique pronto."
