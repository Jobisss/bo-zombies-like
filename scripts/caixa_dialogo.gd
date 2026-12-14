class_name CaixaDialogo
extends Control
## Caixa de diálogo das cenas (estilo "visual novel"): caixa embaixo da tela, nome do personagem,
## texto aparecendo letra por letra com um "bip" de voz, retrato à esquerda ou à direita, escolhas,
## faixas pretas de cinema e escurecer/clarear a tela. Só Control e ColorRect: custo quase zero.
##
## Teclas: E, Espaço, Enter ou clique avançam (o 1º aperto mostra o texto todo).
## Escolhas: W/S ou setas (ou a rodinha) e E/Espaço/Enter, ou 1 a 4.
## Segurar Tab por 1 s pula a cena (pára nas escolhas).

signal avancou
signal escolheu(indice: int)

const PASTA_RETRATOS := "res://dados/retratos"
const LETRAS_POR_SEG := 42.0
const ALT_CAIXA := 168.0
const MARGEM := 28.0
const ALT_RETRATO := 250.0
const ALT_FAIXA := 74.0
const TEMPO_PULAR := 1.0

const COR_CAIXA := Color("#2A2340", 0.93)
const COR_BORDA := Color("#C9A2D8")
const COR_TEXTO := Color("#FBF6EE")

var pulando := false
## Quanto do Tab já foi segurado (0..1).
var segurando_pular := 0.0

var _fonte := SystemFont.new()
var _fonte_normal := SystemFont.new()
var _caixa: PanelContainer
var _etiqueta_nome: PanelContainer
var _nome: Label
var _texto: RichTextLabel
var _seta: Label
var _retratos: Dictionary = {}  # "esquerda"/"direita" -> TextureRect
var _quem_lado: Dictionary = {"esquerda": "", "direita": ""}
var _escolhas: VBoxContainer
var _opcoes: Array[Label] = []
var _escolha_sel := 0
var _faixa_cima: ColorRect
var _faixa_baixo: ColorRect
var _faixas_alvo := 0.0
var _faixas := 0.0
var _tela: ColorRect
## @efeito: "matrix" (chuva de letras verdes), "glitch" (quadradinhos piscando) ou "nenhum".
var _efeito := "nenhum"
var _camada_efeito: Control
var _colunas: Array = []  # [x, y, velocidade, texto]
var _t_efeito := 0.0
const LETRAS_MATRIX := "01<>/{}#$%&=+*ESTASEPINGBITONETBRCONNECT"
var _dica_pular: Label
var _voz: AudioStreamPlayer
var _tom_voz := 1.0

var _mostrando := false
var _escolhendo := false
var _letras := 0.0
var _total := 0
var _bip_conta := 0
var _cache_tex: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 700
	_fonte_normal.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])

	_faixa_cima = _retangulo(Color.BLACK)
	_faixa_cima.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_faixa_baixo = _retangulo(Color.BLACK)
	_faixa_baixo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)

	for lado in ["esquerda", "direita"]:
		var r := TextureRect.new()
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.size = Vector2(ALT_RETRATO, ALT_RETRATO)
		r.flip_h = lado == "esquerda"  # retratos olham para a esquerda: do lado esquerdo, viram para o meio
		r.visible = false
		add_child(r)
		_retratos[lado] = r

	_caixa = PanelContainer.new()
	_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COR_CAIXA
	estilo.border_color = COR_BORDA
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(16)
	estilo.content_margin_left = 26
	estilo.content_margin_right = 26
	estilo.content_margin_top = 22
	estilo.content_margin_bottom = 16
	_caixa.add_theme_stylebox_override("panel", estilo)
	add_child(_caixa)
	_texto = RichTextLabel.new()
	_texto.bbcode_enabled = true
	_texto.scroll_active = false
	_texto.fit_content = false
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto.add_theme_font_override("normal_font", _fonte_normal)
	_texto.add_theme_font_override("bold_font", _fonte)
	_texto.add_theme_font_size_override("normal_font_size", 22)
	_texto.add_theme_font_size_override("bold_font_size", 22)
	_texto.add_theme_color_override("default_color", COR_TEXTO)
	_texto.add_theme_constant_override("line_separation", 4)
	_caixa.add_child(_texto)

	_seta = Label.new()
	_seta.text = "▼"
	_seta.add_theme_font_override("font", _fonte)
	_seta.add_theme_font_size_override("font_size", 18)
	_seta.add_theme_color_override("font_color", Color("#F7D154"))
	_seta.visible = false
	add_child(_seta)

	_etiqueta_nome = PanelContainer.new()
	_etiqueta_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var est_nome := StyleBoxFlat.new()
	est_nome.bg_color = COR_BORDA
	est_nome.set_corner_radius_all(10)
	est_nome.content_margin_left = 16
	est_nome.content_margin_right = 16
	est_nome.content_margin_top = 4
	est_nome.content_margin_bottom = 4
	_etiqueta_nome.add_theme_stylebox_override("panel", est_nome)
	add_child(_etiqueta_nome)
	_nome = Label.new()
	_nome.add_theme_font_override("font", _fonte)
	_nome.add_theme_font_size_override("font_size", 21)
	_nome.add_theme_color_override("font_color", Color("#2A2340"))
	_etiqueta_nome.add_child(_nome)

	_escolhas = VBoxContainer.new()
	_escolhas.add_theme_constant_override("separation", 6)
	_escolhas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_escolhas)

	_camada_efeito = Control.new()
	_camada_efeito.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_camada_efeito.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada_efeito.visible = false
	_camada_efeito.draw.connect(_desenhar_efeito)
	add_child(_camada_efeito)
	move_child(_camada_efeito, 0)  # atrás da caixa e dos retratos
	_tela = _retangulo(Color(0, 0, 0, 0))
	_tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	move_child(_tela, 1)  # escurece o 3D, mas a caixa, os retratos e as faixas ficam por cima

	_dica_pular = Label.new()
	_dica_pular.text = "Segure Tab para pular"
	_dica_pular.add_theme_font_override("font", _fonte_normal)
	_dica_pular.add_theme_font_size_override("font_size", 15)
	_dica_pular.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	_dica_pular.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_dica_pular.add_theme_constant_override("outline_size", 4)
	_dica_pular.visible = false
	add_child(_dica_pular)

	_voz = AudioStreamPlayer.new()
	_voz.stream = _criar_bip()
	_voz.volume_db = -14.0
	add_child(_voz)
	esconder_caixa()


func _retangulo(cor: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = cor
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


## "Bip" de voz por sílaba (GDD: leve e combina com o tom). Onda quadrada curta, gerada aqui.
static func _criar_bip() -> AudioStreamWAV:
	var taxa := 22050
	var n := int(taxa * 0.045)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	for i in n:
		var t := float(i) / taxa
		var env := (1.0 - float(i) / n)
		env *= env
		var onda := 1.0 if fmod(t * 520.0, 1.0) < 0.5 else -1.0
		onda = onda * 0.6 + sin(t * TAU * 260.0) * 0.4
		dados.encode_s16(i * 2, int(clampf(onda * env * 0.5, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = taxa
	w.stereo = false
	w.data = dados
	return w


# ------------------------------------------------------------------ layout
func _layout() -> void:
	var tela := get_viewport_rect().size
	var largura := minf(tela.x - MARGEM * 2.0, 1100.0)
	var x := (tela.x - largura) * 0.5
	var y := tela.y - ALT_CAIXA - MARGEM - _faixas * ALT_FAIXA * 0.0
	_caixa.position = Vector2(x, y)
	_caixa.size = Vector2(largura, ALT_CAIXA)
	_seta.position = Vector2(x + largura - 34, y + ALT_CAIXA - 30)
	var esq := _retratos["esquerda"] as TextureRect
	var dir := _retratos["direita"] as TextureRect
	esq.position = Vector2(x + 6, y - ALT_RETRATO + 26)
	dir.position = Vector2(x + largura - ALT_RETRATO - 6, y - ALT_RETRATO + 26)
	# nome em cima da caixa, do lado de quem fala
	var nome_x := x + 24
	if _lado_falando == "direita":
		nome_x = x + largura - _etiqueta_nome.get_combined_minimum_size().x - 24
		if dir.visible:
			nome_x = dir.position.x - _etiqueta_nome.get_combined_minimum_size().x - 8
	elif esq.visible:
		nome_x = esq.position.x + ALT_RETRATO + 8
	_etiqueta_nome.position = Vector2(nome_x, y - 22)
	_etiqueta_nome.size = _etiqueta_nome.get_combined_minimum_size()
	var ew := minf(560.0, largura * 0.6)
	_escolhas.size = Vector2(ew, 0)
	_escolhas.position = Vector2((tela.x - ew) * 0.5, y - _escolhas.get_combined_minimum_size().y - 18)
	_faixa_cima.size = Vector2(tela.x, ALT_FAIXA * _faixas)
	_faixa_cima.position = Vector2.ZERO
	_faixa_baixo.size = Vector2(tela.x, ALT_FAIXA * _faixas)
	_faixa_baixo.position = Vector2(0, tela.y - ALT_FAIXA * _faixas)
	_dica_pular.position = Vector2(tela.x - _dica_pular.get_minimum_size().x - 18, 14 + ALT_FAIXA * _faixas)

var _lado_falando := "esquerda"


# ------------------------------------------------------------------ API
func esconder_caixa() -> void:
	_mostrando = false
	_escolhendo = false
	_caixa.visible = false
	_etiqueta_nome.visible = false
	_seta.visible = false
	_escolhas.visible = false
	for r in _retratos.values():
		(r as TextureRect).visible = false
	_quem_lado = {"esquerda": "", "direita": ""}


func em_cena(sim: bool) -> void:
	_dica_pular.visible = sim
	if not sim:
		pulando = false
		segurando_pular = 0.0
		esconder_caixa()


## Mostra uma fala. dados: {nome, lado, imagem, cor, voz} (de Roteiro.personagem) ou vazio = narração.
func falar(dados: Dictionary, expr: String, texto: String) -> void:
	_mostrando = true
	_escolhendo = false
	_escolhas.visible = false
	_caixa.visible = true
	var narracao := dados.is_empty()
	_etiqueta_nome.visible = not narracao
	_tom_voz = float(dados.get("voz", 1.0))
	if not narracao:
		_nome.text = String(dados["nome"])
		var est := _etiqueta_nome.get_theme_stylebox("panel") as StyleBoxFlat
		est.bg_color = dados.get("cor", COR_BORDA)
		var lado: String = dados.get("lado", "direita")
		_lado_falando = lado
		var tex := retrato(String(dados.get("imagem", "")), expr)
		var r := _retratos[lado] as TextureRect
		if tex:
			var novo: bool = not r.visible or _quem_lado[lado] != String(dados["nome"])
			r.texture = tex
			r.visible = true
			r.modulate = Color.WHITE
			_quem_lado[lado] = String(dados["nome"])
			if novo:
				_entrar_retrato(r, lado)
		else:
			r.visible = false
			_quem_lado[lado] = ""
		# quem não está falando fica apagadinho (estilo visual novel)
		var outro := "esquerda" if lado == "direita" else "direita"
		(_retratos[outro] as TextureRect).modulate = Color(0.55, 0.55, 0.62, 1.0)
	else:
		for r in _retratos.values():
			(r as TextureRect).modulate = Color(0.55, 0.55, 0.62, 1.0)
	_texto.text = ("[i]%s[/i]" % texto) if narracao else texto
	_total = _texto.get_total_character_count()
	_letras = 0.0
	_texto.visible_characters = 0
	_bip_conta = 0
	_seta.visible = false
	if pulando:
		_texto.visible_characters = -1
		_letras = _total
	_layout()


func _entrar_retrato(r: TextureRect, lado: String) -> void:
	var fim := r.position
	r.position.x += -60.0 if lado == "esquerda" else 60.0
	r.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(r, "position", fim, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(r, "modulate:a", 1.0, 0.18)


func retrato(imagem: String, expr: String) -> Texture2D:
	if imagem == "":
		return null
	var nomes: Array[String] = []
	if expr != "":
		nomes.append(imagem + "_" + Roteiro.normalizar(expr))
	nomes.append(imagem)
	for n in nomes:
		if not _cache_tex.has(n):
			_cache_tex[n] = Catalogo.imagem(PASTA_RETRATOS, n)
		if _cache_tex[n] != null:
			return _cache_tex[n]
	return null


func mostrar_escolhas(pergunta: String, opcoes: Array) -> void:
	_escolhendo = true
	_mostrando = false
	_seta.visible = false
	for f in _escolhas.get_children():
		f.queue_free()
	_opcoes.clear()
	if pergunta != "":
		_caixa.visible = true
		_texto.text = pergunta
		_texto.visible_characters = -1
	for i in opcoes.size():
		var l := Label.new()
		l.text = "%d  %s" % [i + 1, String(opcoes[i])]
		l.add_theme_font_override("font", _fonte)
		l.add_theme_font_size_override("font_size", 20)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var est := StyleBoxFlat.new()
		est.set_corner_radius_all(10)
		est.content_margin_left = 18
		est.content_margin_right = 18
		est.content_margin_top = 8
		est.content_margin_bottom = 8
		l.add_theme_stylebox_override("normal", est)
		_escolhas.add_child(l)
		_opcoes.append(l)
	_escolha_sel = 0
	_pintar_escolhas()
	_escolhas.visible = true
	_escolhas.reset_size()
	_layout()


func _pintar_escolhas() -> void:
	for i in _opcoes.size():
		var l := _opcoes[i]
		var est := l.get_theme_stylebox("normal") as StyleBoxFlat
		var sel := i == _escolha_sel
		est.bg_color = Color("#F7D154") if sel else Color("#2A2340", 0.9)
		est.border_color = COR_BORDA
		est.set_border_width_all(0 if sel else 2)
		l.add_theme_color_override("font_color", Color("#2A2340") if sel else COR_TEXTO)


func efeito(nome: String) -> void:
	_efeito = nome
	_camada_efeito.visible = nome != "nenhum"
	_colunas.clear()
	if nome == "matrix":
		var w := get_viewport_rect().size.x
		for k in int(w / 22.0):
			_colunas.append([k * 22.0 + 4.0, randf_range(-700.0, 0.0), randf_range(90.0, 260.0), _sorteio(randi_range(8, 22))])


func _sorteio(n: int) -> String:
	var t := ""
	for k in n:
		t += LETRAS_MATRIX[randi() % LETRAS_MATRIX.length()]
	return t


## Desenho barato: só texto e retângulos na interface (nada no 3D).
func _desenhar_efeito() -> void:
	var tela := get_viewport_rect().size
	if _efeito == "matrix":
		_camada_efeito.draw_rect(Rect2(Vector2.ZERO, tela), Color(0.02, 0.12, 0.05, 0.55))
		for c in _colunas:
			var texto: String = c[3]
			for k in texto.length():
				var y: float = c[1] - k * 20.0
				if y < -20.0 or y > tela.y + 20.0:
					continue
				var a := 1.0 - float(k) / texto.length()
				var cor := Color(0.75, 1.0, 0.8, a) if k == 0 else Color(0.25, 0.95, 0.45, a * 0.85)
				_camada_efeito.draw_string(_fonte_normal, Vector2(c[0], y), texto[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, cor)
	elif _efeito == "glitch":
		var rng := RandomNumberGenerator.new()
		rng.seed = int(_t_efeito * 12.0)
		for k in 14:
			var r := Rect2(rng.randf() * tela.x, rng.randf() * tela.y, rng.randf_range(20, 220), rng.randf_range(4, 40))
			var cores := [Color("#F2A3A6"), Color("#8FB8F0"), Color("#B9E3C6"), Color("#C9A2D8")]
			_camada_efeito.draw_rect(r, Color(cores[k % 4], 0.55))


func faixas(ligar: bool) -> void:
	_faixas_alvo = 1.0 if ligar else 0.0


## Escurece (preto/branco) ou clareia a tela em "seg" segundos. Devolve o tween (para esperar).
func tela(modo: String, seg: float) -> Tween:
	var alvo := Color(0, 0, 0, 1)
	match modo:
		"branco":
			alvo = Color(1, 1, 1, 1)
		"clarear":
			alvo = Color(_tela.color.r, _tela.color.g, _tela.color.b, 0.0)
		_:
			if _tela.color.a < 0.01:
				_tela.color = Color(0, 0, 0, 0)
	if modo == "branco" and _tela.color.a < 0.01:
		_tela.color = Color(1, 1, 1, 0)
	var tw := create_tween()
	tw.tween_property(_tela, "color", alvo, maxf(seg, 0.01) if not pulando else 0.01)
	return tw


func tela_limpa() -> bool:
	return _tela.color.a < 0.01


func limpar_tela() -> void:
	_tela.color = Color(0, 0, 0, 0)


func digitando() -> bool:
	return _mostrando and _letras < _total


# ------------------------------------------------------------------ quadro a quadro
func _process(delta: float) -> void:
	_faixas = move_toward(_faixas, _faixas_alvo, delta * 3.0)
	if _efeito != "nenhum":
		_t_efeito += delta
		var alt := get_viewport_rect().size.y
		for c in _colunas:
			c[1] += c[2] * delta
			if c[1] - String(c[3]).length() * 20.0 > alt:
				c[1] = randf_range(-200.0, 0.0)
				c[3] = _sorteio(randi_range(8, 22))
			elif randf() < delta * 3.0:
				var t: String = c[3]
				var i := randi() % t.length()
				c[3] = t.left(i) + LETRAS_MATRIX[randi() % LETRAS_MATRIX.length()] + t.substr(i + 1)
		_camada_efeito.queue_redraw()
	_faixa_cima.visible = _faixas > 0.001
	_faixa_baixo.visible = _faixas > 0.001
	if _dica_pular.visible:
		if Input.is_physical_key_pressed(KEY_TAB):
			segurando_pular = minf(segurando_pular + delta / TEMPO_PULAR, 1.0)
			if segurando_pular >= 1.0 and not pulando:
				pulando = true
				if _mostrando:
					_terminar_texto()
		else:
			segurando_pular = maxf(segurando_pular - delta * 3.0, 0.0)
		_dica_pular.text = "Pulando..." if pulando else ("Segure Tab para pular" + (" %d%%" % roundi(segurando_pular * 100.0) if segurando_pular > 0.0 else ""))
	if _mostrando and _letras < _total:
		var antes := int(_letras)
		_letras = minf(_letras + delta * LETRAS_POR_SEG, _total)
		_texto.visible_characters = int(_letras)
		if int(_letras) != antes:
			_bip(antes, int(_letras))
		if _letras >= _total:
			_seta.visible = true
	elif _mostrando:
		_seta.visible = true
		_seta.modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.008)
		if pulando:
			_mostrando = false
			avancou.emit()
	_layout()


## Um bip a cada 3 letras visíveis (não em espaço nem pontuação).
func _bip(de: int, ate: int) -> void:
	var t := _texto.get_parsed_text()
	for i in range(de, ate):
		if i >= t.length():
			break
		var ch := t[i]
		if ch == " " or ch in ".,!?…:;-\"'()":
			continue
		_bip_conta += 1
		if _bip_conta % 3 == 1:
			_voz.pitch_scale = _tom_voz * randf_range(0.92, 1.08)
			_voz.play()


func _terminar_texto() -> void:
	_letras = _total
	_texto.visible_characters = -1
	_seta.visible = true


func _input(event: InputEvent) -> void:
	if not (_mostrando or _escolhendo) or not is_visible_in_tree():
		return
	var confirmar := false
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			confirmar = true
		elif _escolhendo and k in [KEY_W, KEY_UP]:
			_mover_escolha(-1)
		elif _escolhendo and k in [KEY_S, KEY_DOWN]:
			_mover_escolha(1)
		elif _escolhendo and k >= KEY_1 and k <= KEY_9 and k - KEY_1 < _opcoes.size():
			_escolha_sel = k - KEY_1
			_pintar_escolhas()
			confirmar = true
		else:
			return
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			confirmar = true
		elif _escolhendo and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_mover_escolha(-1)
		elif _escolhendo and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_mover_escolha(1)
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()
	if not confirmar:
		return
	if _escolhendo:
		_escolhendo = false
		_escolhas.visible = false
		escolheu.emit(_escolha_sel)
	elif _letras < _total:
		_terminar_texto()
	else:
		_mostrando = false
		avancou.emit()


func _mover_escolha(d: int) -> void:
	_escolha_sel = wrapi(_escolha_sel + d, 0, _opcoes.size())
	_pintar_escolhas()
