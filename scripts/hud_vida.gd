class_name HudVida
extends Control
## Barra de vida do jogador (embaixo à esquerda): coração, barra com rastro do dano,
## risquinho de até onde a vida volta sozinha e o número.

const CONTORNO := Color("#211C2B")
const FUNDO := Color("#3A2E3F")
const CHEIA := Color("#9BE3A0")
const MEIA := Color("#F7D154")
const BAIXA := Color("#F27A7D")
const RASTRO := Color("#FFF0CF")
const MARFIM := Color("#FFF0CF")
const LARGURA := 250.0
const ALTURA := 20.0

var horda: Node
var _rastro := 1.0
var _antes := 1.0
var _tremor := 0.0
var _cura := 0.0
var _fonte := SystemFont.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 800


func _process(delta: float) -> void:
	if not is_instance_valid(horda):
		return
	var f := fracao()
	if f < _antes - 0.001:
		_tremor = 0.35
	elif f > _antes + 0.05:
		_cura = 0.6
	_antes = f
	# o rastro claro espera um pouco e desce atrás da barra
	_rastro = f if f > _rastro else move_toward(_rastro, f, delta * (0.25 if _tremor > 0.1 else 0.9))
	_tremor = maxf(_tremor - delta, 0.0)
	_cura = maxf(_cura - delta, 0.0)
	queue_redraw()


func fracao() -> float:
	return clampf(float(horda.vida_jogador) / float(horda.VIDA_JOGADOR), 0.0, 1.0)


func cor_barra(f: float) -> Color:
	return BAIXA.lerp(MEIA, clampf(f / 0.5, 0.0, 1.0)) if f < 0.5 else MEIA.lerp(CHEIA, clampf((f - 0.5) / 0.4, 0.0, 1.0))


func _draw() -> void:
	if not is_instance_valid(horda):
		return
	var f := fracao()
	var base := Vector2(32, size.y - 52)
	if _tremor > 0.0:
		base += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 4.0 * _tremor
	# coração
	var c := base + Vector2(12, ALTURA * 0.5)
	var pulso := 1.0 + (0.12 * sin(Time.get_ticks_msec() * 0.012) if f < 0.35 else 0.0) + _cura * 0.25
	_coracao(c, 13.0 * pulso + 3.0, CONTORNO)
	_coracao(c, 13.0 * pulso, BAIXA if f < 0.35 else Color("#F2A3A6"))
	# barra
	var x0 := base.x + 32.0
	var r := Rect2(Vector2(x0, base.y), Vector2(LARGURA, ALTURA))
	draw_rect(r.grow(3.0), CONTORNO)
	draw_rect(r, FUNDO)
	if _rastro > f:
		draw_rect(Rect2(r.position, Vector2(LARGURA * _rastro, ALTURA)), Color(RASTRO, 0.85))
	var cor := cor_barra(f)
	if _cura > 0.0:
		cor = cor.lerp(Color.WHITE, _cura * 0.6)
	draw_rect(Rect2(r.position, Vector2(LARGURA * f, ALTURA)), cor)
	draw_rect(Rect2(r.position, Vector2(LARGURA * f, 4.0)), Color(1, 1, 1, 0.28))
	# até onde a vida volta sozinha
	var lim := float(horda.REGEN_ATE) / float(horda.VIDA_JOGADOR)
	var xl := x0 + LARGURA * lim
	draw_line(Vector2(xl, r.position.y - 3), Vector2(xl, r.end.y + 3), CONTORNO, 3.0)
	draw_line(Vector2(xl, r.position.y), Vector2(xl, r.end.y), Color(MARFIM, 0.7), 1.0)
	# número
	var txt := "%d" % ceili(horda.vida_jogador)
	var p := Vector2(r.end.x + 12.0, base.y + ALTURA - 2.0)
	draw_string_outline(_fonte, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 7, CONTORNO)
	draw_string(_fonte, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, MARFIM)


func _coracao(c: Vector2, t: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		# curva do coração (ponta para baixo)
		var x := 16.0 * pow(sin(a), 3)
		var y := 13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a)
		pts.append(c + Vector2(x, -y - 2.0) * (t / 17.0))
	draw_colored_polygon(pts, cor)
