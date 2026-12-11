extends Control
## Tipografia e contraste dos indicadores de combate.

const MARGEM := 28.0
const CONTORNO := Color("#211C2B")
const BRANCO_HUD := Color("#FFF5E4")
const SECUNDARIO := Color("#DDD5E5")
const TRILHO := Color("#413B50")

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


func _trilho(r: Rect2) -> void:
	draw_rect(r.grow(1.0), CONTORNO)
	draw_rect(r, TRILHO)
