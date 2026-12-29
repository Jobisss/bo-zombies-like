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


## Adesivo cortado torto: lados inclinados, quina quase viva e sombra dura.
static func recorte(cor: Color, inclina := 0.16, borda := 4, margem := 14) -> StyleBoxFlat:
	var s := adesivo(cor, borda, 4, margem)
	s.skew = Vector2(inclina, 0)
	s.shadow_color = NANQUIM
	s.shadow_offset = Vector2(4, 5)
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
	# passou o mouse ou o teclado: cresce e entorta
	for s: Signal in [b.mouse_entered, b.focus_entered]:
		s.connect(_animar_botao.bind(b, true))
	for s: Signal in [b.mouse_exited, b.focus_exited]:
		s.connect(_animar_botao.bind(b, false))
	if acao.is_valid():
		b.pressed.connect(acao)
	return b


static func _animar_botao(b: Button, vivo: bool) -> void:
	if not b.is_inside_tree() or b.disabled:
		return
	vivo = vivo or b.has_focus() or b.is_hovered()
	b.pivot_offset_ratio = Vector2(0.5, 0.5)  # segue o tamanho: o foco inicial vem antes do layout
	# botão largo cresce menos: a borda anda os mesmos pixels
	var k := 1.0 + minf(9.0 / maxf(b.size.x, 1.0), 0.06)
	var tw := b.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "scale", Vector2.ONE * (k if vivo else 1.0), 0.14)
	tw.tween_property(b, "rotation", -minf(3.5 / maxf(b.size.x, 300.0), 0.012) if vivo else 0.0, 0.14)


## Título numa faixa torta que passa por cima da borda do painel.
static func faixa(t: String, tam := 44, cor := ROSA, sobe := 46.0) -> Control:
	var lugar := Control.new()
	lugar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lugar.custom_minimum_size.y = maxf(tam * 1.75 - sobe, 0.0)
	var p := PanelContainer.new()
	var s := recorte(cor, 0.2, 5, 4)
	s.content_margin_left = 26
	s.content_margin_right = 30
	s.shadow_offset = Vector2(6, 7)
	p.add_theme_stylebox_override("panel", s)
	var l := titulo(t, tam, Color.WHITE)
	l.add_theme_color_override("font_outline_color", NANQUIM)
	l.add_theme_constant_override("outline_size", 14)
	p.add_child(l)
	p.position = Vector2(-44, -sobe)
	p.rotation = -0.035
	lugar.add_child(p)
	return lugar


## Raios de HQ girando devagar atrás de tudo (uma conta por pixel, sem textura).
static func raios(a: Color, b: Color, centro := Vector2(0.5, 0.5)) -> ColorRect:
	var f := ColorRect.new()
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform vec4 a : source_color;
uniform vec4 b : source_color;
uniform vec2 centro;
void fragment() {
	vec2 p = (UV - centro) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float s = sin(atan(p.y, p.x) * 12.0 + TIME * 0.35);
	COLOR = mix(a, b, smoothstep(-0.02, 0.02, s));
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("a", a)
	m.set_shader_parameter("b", b)
	m.set_shader_parameter("centro", centro)
	f.material = m
	return f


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


## Nome de um grupo de linhas: etiqueta torta e colorida.
static func secao(t: String, cor := LILAS) -> Label:
	var l := texto(t, 18, TINTA, false)
	var s := recorte(cor, 0.2, 3, 3)
	s.content_margin_left = 14
	s.content_margin_right = 16
	s.shadow_offset = Vector2(3, 3)
	l.add_theme_stylebox_override("normal", s)
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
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
		var s := recorte(cor, 0.16, 4, 10)
		s.content_margin_left = lado
		s.content_margin_right = lado
		match estado:
			"hover":
				s.bg_color = cor.lightened(0.3)
				s.shadow_offset = Vector2(6, 8)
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
				s.set_border_width_all(3)
				s.set_expand_margin_all(4)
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
	var s := recorte(cor, 0.018, 6, 30)
	s.shadow_offset = Vector2(8, 10)
	p.add_theme_stylebox_override("panel", s)
	centro.add_child(p)
	# entra com um tapa
	p.ready.connect(func() -> void:
		var tw := p.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(k: float) -> void:
			p.pivot_offset = p.size * 0.5
			p.scale = Vector2.ONE * k, 0.9, 1.0, 0.16), CONNECT_ONE_SHOT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	return v
