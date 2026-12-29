class_name FundoPausa
extends Control
## Fundo da pausa: o jogo escurece e uma faixa grossa em diagonal entra pela esquerda, com duas tiras
## de cor na beirada. Os botões ficam em cima dela.

const ENTRADA := 0.22
## Beirada da faixa: x no alto e embaixo da tela (tela de 720 de altura).
const ALTO := 640.0
const BAIXO := 470.0
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	if _t < 1.0:
		_t = minf(_t + delta / ENTRADA, 1.0)
		queue_redraw()


func _draw() -> void:
	var k := 1.0 - pow(1.0 - _t, 3.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(EstiloHq.NANQUIM, 0.5 * k))
	# cada tira chega um pouco depois da outra
	for tira: Array in [[74.0, EstiloHq.NANQUIM, 260.0], [66.0, EstiloHq.AMARELO, 260.0], [42.0, EstiloHq.NANQUIM, 130.0],
			[34.0, EstiloHq.ROSA, 130.0], [10.0, EstiloHq.NANQUIM, 0.0], [0.0, Color("#4C3F78"), 0.0]]:
		var x: float = tira[0] - (ALTO + tira[2]) * (1.0 - k)
		draw_colored_polygon(PackedVector2Array([Vector2(-900, 0), Vector2(ALTO + x, 0), Vector2(BAIXO + x, size.y), Vector2(-900, size.y)]), tira[1])
	# raios largos dentro da faixa, saindo do canto de baixo
	var canto := Vector2(-40, size.y + 40)
	var some := ALTO * (1.0 - k)
	for i in 5:
		var a := -PI * 0.5 + 0.13 + i * 0.27
		var pts := PackedVector2Array([canto])
		for b: float in [a, a + 0.12]:
			pts.append(canto + Vector2.from_angle(b) * _ate_a_beirada(canto, Vector2.from_angle(b)))
		draw_colored_polygon(pts * Transform2D(0.0, Vector2(some, 0)), Color("#5A4B8C"))


## Quanto o raio anda até a beirada da faixa ou o alto da tela.
func _ate_a_beirada(de: Vector2, d: Vector2) -> float:
	var alto := -de.y / d.y if d.y < 0.0 else INF
	var p: Variant = Geometry2D.line_intersects_line(de, d, Vector2(ALTO, 0), Vector2(BAIXO - ALTO, size.y))
	return minf(alto, (p as Vector2).distance_to(de)) if p != null else alto
