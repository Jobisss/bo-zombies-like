class_name HudGosma
extends Control
## Gosma nas bordas da tela enquanto o jogador está lento por causa de uma bola do Gotejador.

const DURACAO := GosmaGotejador.LENTO
const BORDA := Color("#5C8A22")

var _t := 0.0
## [x (0..1), y (0..1), raio (fração da altura)]
var _manchas: Array[Vector3] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = -1
	visible = false


func sujar() -> void:
	_t = DURACAO
	visible = true
	_manchas.clear()
	for k in 9:
		# em volta da tela, nunca no meio (a mira continua limpa)
		var a := TAU * (k + randf_range(-0.3, 0.3)) / 9.0
		var dir := Vector2(cos(a), sin(a))
		var p := Vector2(0.5, 0.5) + dir / maxf(absf(dir.x), absf(dir.y)) * randf_range(0.47, 0.51)
		_manchas.append(Vector3(p.x, p.y, randf_range(0.05, 0.12)))
	queue_redraw()


func limpar() -> void:
	_t = 0.0
	visible = false


func _process(delta: float) -> void:
	if _t <= 0.0:
		return
	_t -= delta
	visible = _t > 0.0
	queue_redraw()


func _draw() -> void:
	var some := clampf(_t / 0.7, 0.0, 1.0)
	var escorre := (DURACAO - _t) * size.y * 0.035
	for passada in 2:
		var cor := BORDA if passada == 0 else ModeloZumbi.GOSMA
		cor.a = some * 0.9
		var gordo := 4.0 if passada == 0 else 0.0
		for m in _manchas:
			var c := Vector2(m.x * size.x, m.y * size.y)
			var r := m.z * size.y
			draw_circle(c, r + gordo, cor)
			draw_circle(c + Vector2(r * 0.9, r * 0.35), r * 0.5 + gordo, cor)
			# pingo escorrendo
			draw_circle(c + Vector2(-r * 0.4, r * 0.7 + escorre), r * 0.35 + gordo, cor)
