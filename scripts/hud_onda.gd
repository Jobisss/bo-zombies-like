class_name HudOnda
extends "res://scripts/hud_combate.gd"
## Onda atual e anúncios no mesmo estilo de adesivo das armas: adesivo verde-zumbi com o número
## da onda e uma fita com quantas criaturas faltam; o anúncio ("Onda 3") vira um adesivão no alto.

const VERDE_ZUMBI := Color("#B4E88F")
const DESLIGADA := Color("#CFC7D9")
const Y := 74.0

var horda: Node
var _onda_antes := -1
var _pop := 0.0
var _restantes := -1
var _ligada := false
var _anunciando := false


func _process(delta: float) -> void:
	if not is_instance_valid(horda):
		return
	var total: int = horda.faltam + horda.vivos.size()
	var anuncio: bool = is_instance_valid(horda._anuncio) and horda._anuncio.modulate.a > 0.01
	if horda.onda != _onda_antes:
		_pop = 1.0
		_onda_antes = horda.onda
	elif _pop <= 0.0 and total == _restantes and _ligada == horda.ligada and not anuncio and not _anunciando:
		return
	_restantes = total
	_ligada = horda.ligada
	_anunciando = anuncio
	_pop = maxf(_pop - delta * 3.0, 0.0)
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(horda):
		return
	var x_direita := roundf(size.x - MARGEM)
	var titulo := "ONDA"
	var valor := str(horda.onda)
	var fundo := VERDE_ZUMBI
	var fita := ""
	if not horda.ligada:
		titulo = "ONDAS"
		valor = "OFF"
		fundo = DESLIGADA
		fita = "H liga"
	elif horda.onda == 0:
		valor = "—"
		fita = "Prepare-se..."
	else:
		fita = "faltam %d" % (horda.faltam + horda.vivos.size())
	var larg := maxf(96.0, _largura_texto(valor, 22) + 70.0)
	var c := Vector2(x_direita - larg * 0.5 - 4, Y)
	_adesivo(c, Vector2(larg, 34) * (1.0 + 0.12 * _pop), -0.05, fundo, titulo, valor)
	# fita ao lado: quantas faltam (com a carinha verde de criatura)
	var w := _largura_texto(fita, 14) + 40.0
	var cf := Vector2(c.x - larg * 0.5 - 6 - w * 0.5, Y + 2)
	_caixa_adesivo(cf, Vector2(w, 22), 0.04, fundo.lightened(0.45), 2)
	draw_set_transform(cf, 0.04)
	var olho := Vector2(-w * 0.5 + 15, 0)
	draw_circle(olho, 8.0, CONTORNO)
	draw_circle(olho, 6.0, Color("#7DBF5E"))
	draw_circle(olho + Vector2(-2, -1), 1.6, BRANCO_HUD)
	draw_circle(olho + Vector2(2.4, -1), 1.6, BRANCO_HUD)
	draw_string(_fonte, Vector2(-w * 0.5 + 28, 5), fita, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TINTA)
	draw_set_transform(Vector2.ZERO, 0.0)
	_desenhar_anuncio()


## Anúncio de onda: o Label da Horda continua guardando texto e fade; aqui ele vira adesivão.
func _desenhar_anuncio() -> void:
	var l: Label = horda._anuncio
	if not is_instance_valid(l) or l.modulate.a <= 0.01 or l.text.is_empty():
		return
	var a := l.modulate.a
	var tam := 40
	var w := _largura_texto(l.text, tam) + 56.0
	var c := Vector2(size.x * 0.5, 140)
	var escala := 1.0 + 0.25 * (1.0 - a)
	var fundo := Color(MARFIM_ANUNCIO, a)
	draw_set_transform(c, -0.04, Vector2(escala, escala))
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = fundo
	caixa.border_color = Color(CONTORNO, a)
	caixa.set_border_width_all(4)
	caixa.set_corner_radius_all(14)
	caixa.shadow_color = Color(0, 0, 0, 0.35 * a)
	caixa.shadow_offset = Vector2(3, 5)
	caixa.shadow_size = 1
	draw_style_box(caixa, Rect2(Vector2(-w * 0.5, -32), Vector2(w, 64)))
	draw_line(Vector2(-w * 0.5 + 12, -24), Vector2(-w * 0.5 + 32, -24), Color(1, 1, 1, 0.6 * a), 3.0)
	draw_string(_fonte, Vector2(-w * 0.5 + 28, 14), l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(TINTA, a))
	draw_set_transform(Vector2.ZERO, 0.0)


const MARFIM_ANUNCIO := Color("#FFE58A")
