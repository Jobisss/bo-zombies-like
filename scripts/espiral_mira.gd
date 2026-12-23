class_name EspiralMira
extends Control
## Círculo de "carregando" em volta da mira: enche enquanto a arma recarrega e, com o Curto na cara
## (CurtoNaCara), a cada E apertado. Já foi uma espiral (daí o nome); o Jobiss pediu um círculo comum.
## Fica dentro do HudTiro e lê o Atirador dele.

const FUNDO := Color("#211C2B")
const MARFIM := Color("#FFF0CF")
const AZUL := Color("#8DC9F2")
const VERDE := Color("#9BE08A")
const AMARELO := Color("#F7D154")
const VERMELHO := Color("#FF5A6A")
const T_PRONTO := 0.16

var _fonte := SystemFont.new()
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
		circulo(c, 24.0, _ultimo, 5.0, AZUL)
	elif _pronto > 0.0:
		var k := _pronto / T_PRONTO
		circulo(c, 24.0, 1.0, 5.0, Color(VERDE, k))


## Aro escuro inteiro e, por cima, a parte cheia: começa em cima e anda no sentido do relógio.
func circulo(c: Vector2, raio: float, cheio: float, grossura: float, cor: Color) -> void:
	draw_arc(c, raio, 0, TAU, 48, Color(FUNDO, 0.75 * cor.a), grossura + 3.0, true)
	if cheio > 0.0:
		draw_arc(c, raio, -PI * 0.5, -PI * 0.5 + TAU * minf(cheio, 1.0), 48, cor, grossura, true)


## O círculo enche com os apertos; a cor avisa o tempo que resta.
func _na_cara(c: Vector2, cara: CurtoNaCara) -> void:
	var resta := cara.resta()
	circulo(c, 62.0, cara.progresso(), 10.0, VERDE if resta > 0.5 else (AMARELO if resta > 0.25 else VERMELHO))
	var meio := 25.0 * (1.0 + 0.2 * cara._puxada)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = MARFIM
	caixa.border_color = FUNDO
	caixa.set_border_width_all(4)
	caixa.set_corner_radius_all(9)
	draw_style_box(caixa, Rect2(c - Vector2(meio, meio), Vector2(meio, meio) * 2.0))
	_texto(c + Vector2(0, meio * 0.5), "E", int(meio * 1.4), FUNDO, false)
	_texto(c + Vector2(0, 104), "APERTE E PARA ARRANCAR!", 24, MARFIM, true)


func _texto(p: Vector2, t: String, tam: int, cor: Color, borda: bool) -> void:
	var onde := p - Vector2(_fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x * 0.5, 0)
	if borda:
		draw_string_outline(_fonte, onde, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 9, FUNDO)
	draw_string(_fonte, onde, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
