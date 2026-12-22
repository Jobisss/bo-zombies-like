class_name Dialogo
extends Control
## Caixa de diálogo na parte de baixo da tela, estilo jogo antigo.
##   - Quem fala aparece com o retrato à ESQUERDA ou à DIREITA da caixa. O último que falou do
##     outro lado continua lá, mais apagado (dá para ver os dois conversando).
##     Sem moldura: só uma vinheta fraca atrás, e o retrato some aos poucos atrás da caixa.
##   - O texto vai aparecendo letra por letra. E, Espaço, Enter ou clique: completa o texto / passa.
##   - Fala com opções: ↑ ↓ (ou W S) escolhem, E/Enter confirmam, ou aperte o número da opção.
##   - Esc pula a cena inteira.
## Quem monta as falas é a Cenas (cenas.gd). Aqui é só a tela.
## Cada fala: {nome, cor: Color, lado: "esquerda"/"direita"/"" (narração), retrato: Texture2D ou null,
##             retrato_falando: Texture2D opcional, texto, opcoes: [{texto, vai}]}

## proxima = para onde a opção escolhida leva ("" = só acabou).
signal acabou(proxima: String)
## Para os sons e as animações (sons_cenas.gd, lugares_npc.gd).
signal fala_comecou(fala: Dictionary)
signal fala_completa(fala: Dictionary)
signal letra(fala: Dictionary, letra: String)
signal passou
signal escolheu
signal confirmou

const LETRAS_POR_SEG := 48.0
const TAM_RETRATO := 240.0
## Escuro atrás do retrato no ponto mais forte (0 a 1) e quanto ele passa do retrato.
const VINHETA := 0.3
const VINHETA_TAM := 1.55
const ALT_CAIXA := 168.0
const MARGEM := 48.0
const COR_FUNDO := Color(0.13, 0.11, 0.17, 0.94)
const COR_BORDA := Color("#FFF0CF")
const COR_TEXTO := Color("#FFF7E6")

var ativo := false

var _falas: Array = []
var _k := 0
var _letras := 0.0
var _escolha := 0
var _t := 0.0
var _avisou := true  # fala_completa já foi emitido nesta fala
var _fonte := SystemFont.new()
var _caixa: Panel
var _nome: Label
var _texto: Label
var _seta: Label
var _dica: Label
var _opcoes: VBoxContainer
## "esquerda"/"direita" -> {caixa: Control, img: TextureRect, inicial: Label, nome: String}
var _lados: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 600
	# retratos antes da caixa: a caixa fica por cima da beirada de baixo deles
	for lado in ["esquerda", "direita"]:
		_lados[lado] = _criar_retrato(lado)
	_caixa = Panel.new()
	_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caixa.anchor_left = 0.0
	_caixa.anchor_right = 1.0
	_caixa.anchor_top = 1.0
	_caixa.anchor_bottom = 1.0
	_caixa.offset_left = MARGEM
	_caixa.offset_right = -MARGEM
	_caixa.offset_top = -ALT_CAIXA - 24.0
	_caixa.offset_bottom = -24.0
	var est := StyleBoxFlat.new()
	est.bg_color = COR_FUNDO
	est.border_color = COR_BORDA
	est.set_border_width_all(3)
	est.set_corner_radius_all(6)
	_caixa.add_theme_stylebox_override("panel", est)
	add_child(_caixa)
	_nome = _rotulo(24, COR_BORDA)
	_nome.position = Vector2(26, 12)
	_caixa.add_child(_nome)
	_texto = _rotulo(22, COR_TEXTO)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.anchor_right = 1.0
	_texto.anchor_bottom = 1.0
	_texto.offset_left = 26
	_texto.offset_top = 48
	_texto.offset_right = -26
	_texto.offset_bottom = -26
	_caixa.add_child(_texto)
	_opcoes = VBoxContainer.new()
	_opcoes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_opcoes.anchor_right = 1.0
	_opcoes.offset_left = 44
	_opcoes.offset_right = -26
	_caixa.add_child(_opcoes)
	_seta = _rotulo(20, COR_BORDA)
	_seta.text = "▼"
	_seta.anchor_left = 1.0
	_seta.anchor_right = 1.0
	_seta.anchor_top = 1.0
	_seta.anchor_bottom = 1.0
	_seta.offset_left = -40
	_seta.offset_top = -34
	_caixa.add_child(_seta)
	_dica = _rotulo(13, Color(1, 0.94, 0.81, 0.45))
	_dica.text = "E / Espaço: continuar    Esc: pular"
	_dica.anchor_top = 1.0
	_dica.anchor_bottom = 1.0
	_dica.offset_left = 26
	_dica.offset_top = -24
	_caixa.add_child(_dica)
	visible = false


func _rotulo(tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", _fonte)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color("#211C2B"))
	l.add_theme_constant_override("outline_size", 6)
	return l


func _criar_retrato(lado: String) -> Dictionary:
	var p := Control.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	var base := ALT_CAIXA + 24.0 - 18.0  # afunda 18 px atrás da caixa
	p.offset_top = -base - TAM_RETRATO
	p.offset_bottom = -base
	if lado == "esquerda":
		p.anchor_left = 0.0
		p.anchor_right = 0.0
		p.offset_left = MARGEM + 18.0
		p.offset_right = MARGEM + 18.0 + TAM_RETRATO
	else:
		p.anchor_left = 1.0
		p.anchor_right = 1.0
		p.offset_left = -MARGEM - 18.0 - TAM_RETRATO
		p.offset_right = -MARGEM - 18.0
	p.pivot_offset = Vector2(TAM_RETRATO * 0.5, TAM_RETRATO)
	var vin := TextureRect.new()
	vin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vin.texture = _textura_vinheta()
	vin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var sobra := TAM_RETRATO * (VINHETA_TAM - 1.0) * 0.5
	vin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vin.offset_left = -sobra
	vin.offset_top = -sobra
	vin.offset_right = sobra
	vin.offset_bottom = sobra
	p.add_child(vin)
	var img := TextureRect.new()
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	img.material = _material_base()
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # pixel nítido, combina com o PS1
	p.add_child(img)
	var ini := _rotulo(110, COR_TEXTO)
	ini.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ini.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ini.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(ini)
	p.visible = false
	add_child(p)
	return {"caixa": p, "img": img, "inicial": ini, "nome": ""}


## Mancha escura redonda que some antes da borda (sem canto reto).
func _textura_vinheta() -> Texture2D:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(0.05, 0.04, 0.08, VINHETA), Color(0.05, 0.04, 0.08, VINHETA * 0.6), Color(0.05, 0.04, 0.08, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


## A base do retrato some aos poucos, para não parecer cortada na caixa.
func _material_base() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment() { COLOR.a *= 1.0 - smoothstep(0.80, 0.93, UV.y); }"
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


## Começa uma lista de falas (ver o formato no topo).
func tocar(falas: Array) -> void:
	_falas = falas
	_k = -1
	for lado in _lados:
		(_lados[lado]["caixa"] as Control).visible = false
		_lados[lado]["nome"] = ""
	ativo = true
	visible = true
	_proxima_fala()


func _proxima_fala() -> void:
	_k += 1
	if _k >= _falas.size():
		_fim("")
		return
	var f: Dictionary = _falas[_k]
	_letras = 0.0
	_escolha = 0
	var lado := String(f.get("lado", ""))
	var nome := String(f.get("nome", ""))
	var cor: Color = f.get("cor", COR_BORDA)
	_nome.text = nome
	_nome.add_theme_color_override("font_color", cor.lightened(0.35))
	_nome.visible = nome != ""
	_texto.offset_top = 48 if nome != "" else 22
	_texto.text = String(f.get("texto", ""))
	_texto.visible_characters = 0
	# narração: texto em itálico de mentira (cor mais clara), retratos apagados
	_texto.add_theme_color_override("font_color", COR_TEXTO if nome != "" else Color("#D9D2F0"))
	for l in _lados:
		var r: Dictionary = _lados[l]
		(r["caixa"] as Control).modulate = Color(1, 1, 1, 1) if l == lado else Color(0.45, 0.43, 0.52, 0.85)
		(r["caixa"] as Control).scale = Vector2.ONE
	if lado in _lados:
		_mostrar_retrato(_lados[lado], f, nome, cor)
	_montar_opcoes(f)
	_avisou = false
	fala_comecou.emit(f)


func _mostrar_retrato(r: Dictionary, f: Dictionary, nome: String, cor: Color) -> void:
	var tex: Texture2D = f.get("retrato", null)
	(r["img"] as TextureRect).texture = tex
	var ini: Label = r["inicial"]
	ini.visible = tex == null
	ini.text = nome.left(1).to_upper() if nome != "" else "?"
	ini.add_theme_color_override("font_color", cor.lightened(0.55))
	(r["caixa"] as Control).visible = true
	r["nome"] = nome


func _montar_opcoes(f: Dictionary) -> void:
	for c in _opcoes.get_children():
		c.queue_free()
	_opcoes.visible = false
	var ops: Array = f.get("opcoes", [])
	var altura := ALT_CAIXA + 34.0 * maxi(0, ops.size() - 2)
	_caixa.offset_top = -altura - 24.0
	for lado in _lados:
		var retrato: Control = _lados[lado]["caixa"]
		retrato.offset_top = _caixa.offset_top + 18.0 - TAM_RETRATO
		retrato.offset_bottom = _caixa.offset_top + 18.0
	for k in ops.size():
		var l := _rotulo(21, COR_TEXTO)
		l.text = "%d. %s" % [k + 1, String(ops[k]["texto"])]
		_opcoes.add_child(l)


func _tem_opcoes() -> bool:
	return _k >= 0 and _k < _falas.size() and not (_falas[_k].get("opcoes", []) as Array).is_empty()


func _texto_completo() -> bool:
	return _texto.visible_characters < 0 or _texto.visible_characters >= _texto.get_total_character_count()


func _process(delta: float) -> void:
	if not ativo:
		return
	_t += delta
	if not _texto_completo():
		_letras += delta * LETRAS_POR_SEG
		var tinha := _texto.visible_characters
		_texto.visible_characters = int(_letras)
		if int(_letras) > tinha and tinha < _texto.text.length():
			letra.emit(_falas[_k], _texto.text[tinha])
	var completo := _texto_completo()
	if completo and not _avisou:
		_avisou = true
		fala_completa.emit(_falas[_k])
	if _k >= 0 and _k < _falas.size():
		var fala: Dictionary = _falas[_k]
		var lado := String(fala.get("lado", ""))
		if lado in _lados:
			var falando: Texture2D = fala.get("retrato_falando")
			if falando != null:
				var boca_aberta := not completo and _texto.visible_characters > 0 and fmod(_letras, 10.0) < 5.5
				(_lados[lado]["img"] as TextureRect).texture = falando if boca_aberta else fala.get("retrato")
			else:
				var s := 1.0 + (0.018 * sin(_t * 18.0) if not completo else 0.0)
				(_lados[lado]["caixa"] as Control).scale = Vector2(s, s)
	var com_op := completo and _tem_opcoes()
	if com_op and not _opcoes.visible:
		_opcoes.visible = true
		# as opções ficam embaixo do texto
		_opcoes.offset_top = _texto.offset_top + _texto.get_line_count() * 28.0 + 6.0
	if com_op:
		for k in _opcoes.get_child_count():
			var l := _opcoes.get_child(k) as Label
			l.add_theme_color_override("font_color", Color("#F7D154") if k == _escolha else Color(1, 0.97, 0.9, 0.7))
	_seta.visible = completo and not com_op and fmod(_t, 0.8) < 0.5


func _input(event: InputEvent) -> void:
	if not ativo:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		avancar()
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey) or not event.pressed:
		return
	var tecla: Key = event.keycode
	var usei := true
	match tecla:
		KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			if not event.echo:
				avancar()
		KEY_ESCAPE:
			if not event.echo:
				pular()
		KEY_UP, KEY_W:
			_mover_escolha(-1)
		KEY_DOWN, KEY_S:
			_mover_escolha(1)
		_:
			usei = false
			if tecla >= KEY_1 and tecla <= KEY_9 and _tem_opcoes() and _texto_completo() and not event.echo:
				var n := int(tecla - KEY_1)
				if n < _opcoes.get_child_count():
					_escolha = n
					avancar()
				usei = true
	if usei:
		get_viewport().set_input_as_handled()


func _mover_escolha(d: int) -> void:
	if _tem_opcoes() and _texto_completo():
		var n := _opcoes.get_child_count()
		_escolha = (_escolha + d + n) % n
		escolheu.emit()


## E / Espaço / clique: completa o texto que está aparecendo, ou passa para a próxima fala.
func avancar() -> void:
	if not ativo:
		return
	if not _texto_completo():
		_texto.visible_characters = -1
		var fala: Dictionary = _falas[_k]
		var lado := String(fala.get("lado", ""))
		if lado in _lados and fala.get("retrato_falando") != null:
			(_lados[lado]["img"] as TextureRect).texture = fala.get("retrato")
		return
	if _tem_opcoes():
		confirmou.emit()
		var op: Dictionary = (_falas[_k]["opcoes"] as Array)[_escolha]
		var vai := String(op.get("vai", ""))
		if vai != "":
			_fim(vai)
			return
	else:
		passou.emit()
	_proxima_fala()


## Esc: pula a cena inteira.
func pular() -> void:
	if ativo:
		_fim("")


func _fim(proxima: String) -> void:
	ativo = false
	visible = false
	acabou.emit(proxima)
