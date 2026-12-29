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


## Anúncio: o Label da Horda continua guardando texto e fade; aqui ele vira uma faixa que corta o alto
## da tela em diagonal. Onda nova: o número estoura numa estrela.
func _desenhar_anuncio() -> void:
	var l: Label = horda._anuncio
	if not is_instance_valid(l) or l.modulate.a <= 0.01 or l.text.is_empty():
		return
	var a := l.modulate.a
	var texto := l.text.to_upper()
	var numero := ""
	if l.text.begins_with("Onda ") and l.text.trim_prefix("Onda ").is_valid_int():
		numero = l.text.trim_prefix("Onda ")
		texto = "ONDA"
	# frase comprida diminui a letra: a faixa não passa por cima do objetivo, à direita
	var tam := 52 if numero != "" else 38
	while tam > 18 and _largura_texto(texto, tam) > size.x * 0.4:
		tam -= 2
	var w := _largura_texto(texto, tam)
	var extra := 128.0 if numero != "" else 0.0
	var meia := (w + extra) * 0.5 + 46.0
	var alto := tam * 0.5 + 15.0
	var c := Vector2(size.x * 0.5, 146)
	var giro := -0.045
	var abre := smoothstep(0.0, 0.8, a)
	# três tiras: cada uma sai para um lado e a do meio leva o texto
	draw_set_transform(c, giro)
	_tira(Vector2(-26, alto - 6), meia * abre, 13.0, Color(ROSA_ANUNCIO, a))
	_tira(Vector2(26, -alto + 6), meia * abre, 13.0, Color(ROXO_ANUNCIO, a))
	_tira(Vector2.ZERO, meia * abre, alto, Color(MARFIM_ANUNCIO, a))
	draw_string(_fonte, Vector2(-(w + extra) * 0.5, tam * 0.36), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(TINTA, a))
	if numero == "":
		draw_set_transform(Vector2.ZERO, 0.0)
		return
	var bate := 1.0 + 0.7 * pow(1.0 - a, 2.0)
	draw_set_transform(c + Vector2(meia - 76.0, 0).rotated(giro), giro + 0.12, Vector2.ONE * bate)
	for camada: Array in [[74.0, CONTORNO], [66.0, ROSA_ANUNCIO], [50.0, ROSA_ANUNCIO.lightened(0.35)]]:
		var pts := PackedVector2Array()
		for i in 22:
			pts.append(Vector2.from_angle(TAU * i / 22.0) * camada[0] * (1.0 if i % 2 == 0 else 0.76))
		draw_colored_polygon(pts, Color(camada[1], a))
	var tn := 58 if numero.length() < 3 else 42
	var p := Vector2(-_largura_texto(numero, tn) * 0.5, tn * 0.36)
	draw_string_outline(_fonte, p, numero, HORIZONTAL_ALIGNMENT_LEFT, -1, tn, 14, Color(CONTORNO, a))
	draw_string(_fonte, p, numero, HORIZONTAL_ALIGNMENT_LEFT, -1, tn, Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO, 0.0)


## Tira de papel com as pontas em bico.
func _tira(o: Vector2, meia: float, alto: float, cor: Color) -> void:
	for camada: Array in [[5.0, Color(CONTORNO, cor.a)], [0.0, cor]]:
		var m: float = meia + camada[0]
		var h: float = alto + camada[0]
		draw_colored_polygon(PackedVector2Array([o + Vector2(-m - h * 0.7, -h), o + Vector2(m, -h), o + Vector2(m + h * 0.7, 0),
			o + Vector2(m - h * 0.1, h), o + Vector2(-m, h), o + Vector2(-m + h * 0.35, 0)]), camada[1])


const MARFIM_ANUNCIO := Color("#FFE58A")
const ROSA_ANUNCIO := Color("#F27BAE")
const ROXO_ANUNCIO := Color("#8D6FD1")
