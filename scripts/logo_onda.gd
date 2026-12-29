class_name LogoOnda
extends Control
## O nome do jogo como dois recortes tortos em cima de um estouro de HQ. Entra batendo e depois respira.

const TAM := Vector2(500, 236)
var _t := 0.0


func _init() -> void:
	custom_minimum_size = TAM
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var entra := 1.0 - pow(1.0 - clampf(_t / 0.28, 0.0, 1.0), 3.0)
	var c := Vector2(262, 124)
	var r := 1.0 + 0.012 * sin(_t * 2.2)
	draw_set_transform(c, 0.05 * sin(_t * 0.7), Vector2.ONE * entra * r)
	for camada: Array in [[1.0, EstiloHq.NANQUIM], [0.93, EstiloHq.ROSA], [0.72, Color("#FFA6CB")]]:
		var pts := PackedVector2Array()
		for i in 32:
			var raio := 1.0 if i % 2 == 0 else (0.8 if i % 4 == 1 else 0.7)
			pts.append(Vector2.from_angle(TAU * i / 32.0) * raio * camada[0] * Vector2(248, 122))
		draw_colored_polygon(pts, camada[1])
	_palavra("ONDA", c + Vector2(-46 - 260 * (1.0 - entra), -38), 92, -0.07, EstiloHq.CREME)
	_palavra("FINAL", c + Vector2(44 + 260 * (1.0 - entra), 46), 92, -0.035, EstiloHq.AMARELO)
	draw_set_transform(Vector2.ZERO)


func _palavra(texto: String, onde: Vector2, tam: int, giro: float, cor: Color) -> void:
	var f := EstiloHq.fonte(900)
	var w := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_set_transform(onde, giro)
	var s := EstiloHq.adesivo(cor, 6, 5)
	s.skew = Vector2(0.14, 0)
	s.shadow_color = EstiloHq.NANQUIM
	s.shadow_offset = Vector2(7, 8)
	draw_style_box(s, Rect2(-w * 0.5 - 20, -43, w + 40, 86))
	draw_string(f, Vector2(-w * 0.5, tam * 0.36), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, EstiloHq.TINTA)
