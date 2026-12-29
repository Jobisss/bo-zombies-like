class_name EstiloHq
extends RefCounted
## Peças de menu no estilo de adesivo do HUD (borda grossa de nanquim, cor chapada, sombra curta).

const NANQUIM := Color("#211C2B")
const TINTA := Color("#2A1B2E")
const CREME := Color("#FFF0CF")
const AMARELO := Color("#F7D154")
const MENTA := Color("#7FE0B4")
const LILAS := Color("#B79AE6")
const ROSA := Color("#F27BAE")
const VINHO := Color("#4C2139")
const CINZA := Color("#CFC7D9")

static var _fontes := {}


static func fonte(peso := 800) -> SystemFont:
	if not _fontes.has(peso):
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
		f.font_weight = peso
		_fontes[peso] = f
	return _fontes[peso]


static func adesivo(cor: Color, borda := 4, canto := 14, margem := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = NANQUIM
	s.set_border_width_all(borda)
	s.set_corner_radius_all(canto)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_offset = Vector2(3, 4)
	s.shadow_size = 1
	s.set_content_margin_all(margem)
	return s


static func texto(t: String, tam := 18, cor := TINTA, meio := true) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", fonte(700))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	if meio:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func titulo(t: String, tam := 40, cor := TINTA) -> Label:
	var l := texto(t, tam, cor)
	l.add_theme_font_override("font", fonte(800))
	return l


static func botao(t: String, acao: Callable, cor := AMARELO, tam := 22) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_override("font", fonte(800))
	b.add_theme_font_size_override("font_size", tam)
	b.custom_minimum_size.y = tam * 2.3
	pintar(b, cor)
	# antes da ação: ela pode trocar de tela e levar o botão embora
	b.pressed.connect(func() -> void: tocar(b, "mouse_clique", -10.0))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			tocar(b, "mouse_clique", -22.0, 1.5))
	if acao.is_valid():
		b.pressed.connect(acao)
	return b


## Som de menu. Fica na raiz: continua mesmo se a tela fechar, e toca com o jogo pausado.
static func tocar(quem: Node, nome: String, db: float, tom := 1.0) -> void:
	if not quem.is_inside_tree():
		return
	var s := AudioStreamPlayer.new()
	s.bus = Opcoes.EFEITOS
	s.stream = load("res://dados/sons/%s.wav" % nome)
	s.volume_db = db
	s.pitch_scale = tom
	s.process_mode = Node.PROCESS_MODE_ALWAYS
	s.finished.connect(s.queue_free)
	quem.get_tree().root.add_child(s)
	s.play()


static func apertou_esc(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE


## Nome de um grupo de linhas, com um risco embaixo.
static func secao(t: String) -> Label:
	var l := texto(t, 19, VINHO, false)
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = Color(VINHO, 0.35)
	s.border_width_bottom = 2
	s.content_margin_bottom = 3
	l.add_theme_stylebox_override("normal", s)
	return l


## Tecla do teclado desenhada.
static func tecla(t: String) -> PanelContainer:
	var p := PanelContainer.new()
	var s := adesivo(Color("#FFFAF0"), 3, 7, 3)
	s.border_width_bottom = 5
	s.shadow_size = 0
	s.shadow_offset = Vector2.ZERO
	s.content_margin_left = 9
	s.content_margin_right = 9
	p.add_theme_stylebox_override("panel", s)
	p.add_child(texto(t, 15))
	return p


## Controle deslizante: trilho de nanquim e bolinha amarela (branca com o foco do teclado).
static func deslizante(menor: float, maior: float, passo: float, valor: float) -> HSlider:
	var d := HSlider.new()
	d.min_value = menor
	d.max_value = maior
	d.step = passo
	d.value = valor
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.custom_minimum_size.y = 28
	for parte: Array in [["slider", CINZA], ["grabber_area", LILAS], ["grabber_area_highlight", LILAS.lightened(0.2)]]:
		var s := StyleBoxFlat.new()
		s.bg_color = parte[1]
		s.border_color = NANQUIM
		s.set_border_width_all(2)
		s.set_corner_radius_all(6)
		s.content_margin_top = 6
		s.content_margin_bottom = 6
		d.add_theme_stylebox_override(parte[0], s)
	d.add_theme_icon_override("grabber", _bolinha(AMARELO))
	d.add_theme_icon_override("grabber_highlight", _bolinha(Color.WHITE))
	return d


static var _bolinhas := {}


static func _bolinha(cor: Color) -> Texture2D:
	if not _bolinhas.has(cor):
		var img := Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)
		for y in 24:
			for x in 24:
				var r := Vector2(x - 11.5, y - 11.5).length()
				var c := cor.lerp(NANQUIM, smoothstep(7.5, 8.5, r))
				c.a = 1.0 - smoothstep(10.8, 11.8, r)
				img.set_pixel(x, y, c)
		_bolinhas[cor] = ImageTexture.create_from_image(img)
	return _bolinhas[cor]


## Cores do botão. Passar o mouse ou focar com o teclado clareia e "levanta" o adesivo.
static func pintar(b: BaseButton, cor: Color, lado := 20) -> void:
	for estado: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var s := adesivo(cor, 4, 12, 10)
		s.content_margin_left = lado
		s.content_margin_right = lado
		match estado:
			"hover":
				s.bg_color = cor.lightened(0.3)
				s.shadow_offset = Vector2(4, 6)
			"pressed":
				s.bg_color = cor.darkened(0.12)
				s.shadow_offset = Vector2(1, 1)
			"disabled":
				s.bg_color = cor.lerp(CINZA, 0.75)
				s.shadow_size = 0
				s.shadow_offset = Vector2.ZERO
			"focus":
				s.draw_center = false
				s.border_color = Color.WHITE
				s.set_border_width_all(2)
				s.set_expand_margin_all(3)
				s.shadow_size = 0
				s.shadow_offset = Vector2.ZERO
		b.add_theme_stylebox_override(estado, s)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, TINTA)
	b.add_theme_color_override("font_disabled_color", Color(TINTA, 0.5))


static func campo(dica: String, limite: int, tam := 22) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = dica
	e.max_length = limite
	e.add_theme_font_override("font", fonte(700))
	e.add_theme_font_size_override("font_size", tam)
	e.add_theme_color_override("font_color", TINTA)
	e.add_theme_color_override("font_placeholder_color", Color(TINTA, 0.45))
	e.add_theme_color_override("caret_color", TINTA)
	e.add_theme_color_override("selection_color", Color(LILAS, 0.7))
	for estado in ["normal", "focus"]:
		var s := adesivo(Color("#FFFAF0"), 3, 10, 8)
		s.shadow_size = 0
		s.shadow_offset = Vector2.ZERO
		s.content_margin_left = 14
		if estado == "focus":
			s.border_color = Color("#7E63B0")
		e.add_theme_stylebox_override(estado, s)
	return e


## Fundo escurecido que cobre a tela (o painel vai dentro).
static func fundo(opaco := 0.6) -> ColorRect:
	var f := ColorRect.new()
	f.color = Color(NANQUIM, opaco)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return f


## Adesivo grande no meio da tela; devolve a coluna onde vão os itens.
static func painel(pai: Control, largura: float, cor := CREME) -> VBoxContainer:
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(centro)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = largura
	p.add_theme_stylebox_override("panel", adesivo(cor, 5, 18, 28))
	centro.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	return v
