class_name EspiralMira
extends Control
## Espiral de "carregando" em volta da mira: enche enquanto a arma recarrega e, com o Curto na cara
## (CurtoNaCara), enche a cada E apertado. Fica dentro do HudTiro e lê o Atirador dele.

const FUNDO := Color("#211C2B")
const MARFIM := Color("#FFF0CF")
const AZUL := Color("#8DC9F2")
const VERDE := Color("#9BE08A")
const AMARELO := Color("#F7D154")
const VERMELHO := Color("#FF5A6A")
const CIANO := Color("#3EF6FF")
const PONTOS := 56
const T_PRONTO := 0.16

var _fonte := SystemFont.new()
var _t := 0.0
var _pronto := 0.0
var _recarregava := false
var _ultimo := 0.0


func _init() -> void:
	name = "EspiralMira"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 800


func _process(delta: float) -> void:
	_t += delta
	_pronto = maxf(_pronto - delta, 0.0)
	var a := _atirador()
	var recarrega := a != null and a.recarregando
	if recarrega:
		_ultimo = a.progresso_recarga()
	elif _recarregava and _ultimo > 0.9:
		_pronto = T_PRONTO  # terminou (não foi interrompida): um piscar verde
	_recarregava = recarrega
	var mostra := recarrega or _pronto > 0.0 or is_instance_valid(CurtoNaCara.meu)
	if mostra or visible:
		queue_redraw()
	visible = mostra


func _atirador() -> Atirador:
	var h := get_parent() as HudTiro
	return h.atirador if h and is_instance_valid(h.atirador) else null


func _draw() -> void:
	# desenhada para uma tela de 720 de altura; nas maiores cresce junto
	var e := maxf(size.y / 720.0, 0.75)
	draw_set_transform((size * 0.5).round(), 0.0, Vector2(e, e))
	var c := Vector2.ZERO
	if is_instance_valid(CurtoNaCara.meu):
		_na_cara(c, CurtoNaCara.meu)
	elif _recarregava:
		espiral(c, Vector2(13, 30), 1.75, _t * 3.0, _ultimo, 4.5, AZUL)
	elif _pronto > 0.0:
		var k := _pronto / T_PRONTO
		espiral(c, Vector2(13, 30 + 6.0 * (1.0 - k)), 1.75, _t * 3.0, 1.0, 4.5, Color(VERDE, k))


## De dentro para fora, "voltas" voltas; o caminho todo aparece apagado e a parte cheia, na cor.
func espiral(c: Vector2, raios: Vector2, voltas: float, giro: float, cheio: float, grossura: float, cor: Color) -> void:
	var todos := PackedVector2Array()
	for i in PONTOS:
		var k := i / (PONTOS - 1.0)
		todos.append(c + Vector2.from_angle(giro + TAU * voltas * k) * lerpf(raios.x, raios.y, k))
	draw_polyline(todos, Color(FUNDO, 0.75 * cor.a), grossura + 3.0, true)
	draw_polyline(todos, Color(MARFIM, 0.22 * cor.a), grossura * 0.6, true)
	var n := clampi(ceili(cheio * PONTOS), 0, PONTOS)
	if n >= 2:
		draw_polyline(todos.slice(0, n), cor, grossura, true)
		draw_circle(todos[n - 1], grossura * 0.95, cor.lightened(0.35))


## O anel de fora é o tempo que resta, como no agarrão do Encarregado.
func _na_cara(c: Vector2, cara: CurtoNaCara) -> void:
	var resta := cara.resta()
	draw_arc(c, 92.0, 0, TAU, 64, Color(FUNDO, 0.9), 11.0, true)
	var cor_tempo := VERDE if resta > 0.5 else (AMARELO if resta > 0.25 else VERMELHO)
	draw_arc(c, 92.0, -PI * 0.5, -PI * 0.5 + TAU * resta, 64, cor_tempo, 6.0, true)
	espiral(c, Vector2(38, 78), 1.75, _t * 1.6, cara.progresso(), 9.0, CIANO)
	var meio := 25.0 * (1.0 + 0.2 * cara._puxada)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = MARFIM
	caixa.border_color = FUNDO
	caixa.set_border_width_all(4)
	caixa.set_corner_radius_all(9)
	draw_style_box(caixa, Rect2(c - Vector2(meio, meio), Vector2(meio, meio) * 2.0))
	_texto(c + Vector2(0, meio * 0.5), "E", int(meio * 1.4), FUNDO, false)
	_texto(c + Vector2(0, 132), "APERTE E PARA ARRANCAR!", 24, MARFIM, true)


func _texto(p: Vector2, t: String, tam: int, cor: Color, borda: bool) -> void:
	var onde := p - Vector2(_fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x * 0.5, 0)
	if borda:
		draw_string_outline(_fonte, onde, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 9, FUNDO)
	draw_string(_fonte, onde, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
