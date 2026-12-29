extends Control
## Tipografia e contraste dos indicadores de combate.

const MARGEM := 28.0
const CONTORNO := Color("#211C2B")
const BRANCO_HUD := Color("#FFF5E4")
const SECUNDARIO := Color("#DDD5E5")
const TRILHO := Color("#413B50")
## Cor de nanquim do texto dentro dos adesivos.
const TINTA := Color("#2A1B2E")

var _fonte := SystemFont.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 700


func _texto(texto: String, pos: Vector2, tamanho: int, cor := BRANCO_HUD) -> void:
	draw_string_outline(_fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 4, Color(CONTORNO, cor.a))
	draw_string(_fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)


func _largura_texto(texto: String, tamanho: int) -> float:
	return _fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x


## Quebra o texto em linhas que cabem em "larg" (sem cortar palavra, a não ser que ela sozinha não caiba).
func _linhas(texto: String, tamanho: int, larg: float) -> PackedStringArray:
	var linhas := PackedStringArray()
	var atual := ""
	for palavra in texto.split(" ", false):
		var junto := palavra if atual.is_empty() else atual + " " + palavra
		if atual.is_empty() or _largura_texto(junto, tamanho) <= larg:
			atual = junto
		else:
			linhas.append(atual)
			atual = palavra
	linhas.append(atual)
	for i in linhas.size():
		linhas[i] = _cabe(linhas[i], tamanho, larg)
	return linhas


## O texto, encurtado com reticências se não couber em "larg".
func _cabe(texto: String, tamanho: int, larg: float) -> String:
	if _largura_texto(texto, tamanho) <= larg:
		return texto
	while texto.length() > 1 and _largura_texto(texto + "…", tamanho) > larg:
		texto = texto.left(-1)
	return texto.strip_edges() + "…"


## 28410 -> 28.410
static func _milhar(n: int) -> String:
	var t := str(n)
	for i in range(t.length() - 3, 0, -3):
		t = t.insert(i, ".")
	return t


func _trilho(r: Rect2) -> void:
	draw_rect(r.grow(1.0), CONTORNO)
	draw_rect(r, TRILHO)


## Adesivo inclinado (estilo HQ): fundo colorido, borda de nanquim, título pequeno e número.
func _adesivo(centro: Vector2, tam: Vector2, giro: float, fundo: Color, titulo: String, valor: String, cor_valor := TINTA) -> void:
	draw_set_transform(centro, giro)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = fundo
	caixa.border_color = CONTORNO
	caixa.set_border_width_all(3)
	caixa.set_corner_radius_all(4)
	caixa.skew = Vector2(minf(0.16, 6.0 / tam.y), 0)
	caixa.shadow_color = Color(CONTORNO, 0.85 * fundo.a)
	caixa.shadow_offset = Vector2(3, 4)
	caixa.shadow_size = 1
	draw_style_box(caixa, Rect2(-tam * 0.5, tam))
	# brilhinho de adesivo no canto
	draw_line(Vector2(-tam.x * 0.5 + 8, -tam.y * 0.5 + 5), Vector2(-tam.x * 0.5 + 18, -tam.y * 0.5 + 5), Color(1, 1, 1, 0.55), 2.0)
	draw_string(_fonte, Vector2(-tam.x * 0.5 + 8, 5), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, TINTA)
	var w := _largura_texto(valor, 22)
	draw_string(_fonte, Vector2(tam.x * 0.5 - 8 - w, 8), valor, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, cor_valor)
	draw_set_transform(Vector2.ZERO, 0.0)


## Caixa de adesivo sem texto (para quem desenha o miolo por conta própria).
func _caixa_adesivo(centro: Vector2, tam: Vector2, giro: float, fundo: Color, borda := 3) -> void:
	draw_set_transform(centro, giro)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = fundo
	caixa.border_color = CONTORNO
	caixa.set_border_width_all(borda)
	caixa.set_corner_radius_all(4)
	caixa.skew = Vector2(minf(0.16, 6.0 / tam.y), 0)
	caixa.shadow_color = Color(CONTORNO, 0.85 * fundo.a)
	caixa.shadow_offset = Vector2(3, 4)
	caixa.shadow_size = 1
	draw_style_box(caixa, Rect2(-tam * 0.5, tam))
	draw_line(Vector2(-tam.x * 0.5 + 8, -tam.y * 0.5 + 5), Vector2(-tam.x * 0.5 + 18, -tam.y * 0.5 + 5), Color(1, 1, 1, 0.55), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0)


## Coraçãozinho de HQ (contorno de nanquim), centro e raio.
func _coracao(c: Vector2, r: float, cor: Color) -> void:
	for camada in [[r + 3.0, CONTORNO], [r, cor]]:
		var rr: float = camada[0]
		var k: Color = camada[1]
		draw_circle(c + Vector2(-rr * 0.48, -rr * 0.2), rr * 0.55, k)
		draw_circle(c + Vector2(rr * 0.48, -rr * 0.2), rr * 0.55, k)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-rr * 1.02, -rr * 0.05), c + Vector2(rr * 1.02, -rr * 0.05), c + Vector2(0, rr * 0.95)]), k)
	draw_circle(c + Vector2(-r * 0.5, -r * 0.32), r * 0.16, Color(1, 1, 1, 0.6))


## Moedinha (ponto) de HQ.
func _moeda(c: Vector2, r: float) -> void:
	draw_circle(c, r + 2.5, CONTORNO)
	draw_circle(c, r, Color("#F7D154"))
	draw_arc(c, r * 0.62, 0, TAU, 20, Color("#C9952F"), 2.0, true)
	draw_circle(c + Vector2(-r * 0.35, -r * 0.35), r * 0.18, Color(1, 1, 1, 0.7))
