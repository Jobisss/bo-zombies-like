class_name RadialArmas
extends Control
## Menu radial de armas: segura Q, o tempo fica lento (TEMPO_LENTO), mexe o mouse para o lado da
## arma e solta Q para trocar. Soltar sem mexer o mouse fica com a arma atual. Clique esquerdo
## também escolhe. Só aparece com 2 ou mais armas. Cada fatia tem a cor e o apelido do adesivo da
## arma (HudTiro.TEMAS).

const TECLA := KEY_Q
const TEMPO_LENTO := 0.3
const RAIO := 190.0
const RAIO_MEIO := 62.0
const ZONA_MORTA := 28.0  # px de mouse antes de escolher alguma fatia
const TINTA := Color("#2A1B2E")
const CREME := Color("#FFF0CF")

var atirador: Atirador
var jogador: Jogador
var aberto := false
var escolha := -1  # índice na lista de armas (atirador.armas)
var _lista: Array[int] = []
var _mouse := Vector2.ZERO
var _abrir := 0.0
var _fonte := SystemFont.new()
var _tempo_antes := 1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 800
	visible = false


func _input(event: InputEvent) -> void:
	if atirador == null or jogador == null:
		return
	if event is InputEventKey and event.keycode == TECLA and not event.echo:
		if event.pressed and not aberto:
			abrir()
		elif not event.pressed and aberto:
			fechar(true)
		get_viewport().set_input_as_handled()
	elif aberto and event is InputEventMouseMotion:
		_mouse += event.relative
		if _mouse.length() > RAIO:
			_mouse = _mouse.normalized() * RAIO
		_atualizar_escolha()
		get_viewport().set_input_as_handled()  # a câmera não gira com o menu aberto
	elif aberto and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			fechar(true)
		get_viewport().set_input_as_handled()


func abrir() -> void:
	if jogador.travado or atirador.bloqueado:
		return
	_lista = atirador.donas()
	if _lista.size() < 2:
		return
	aberto = true
	visible = true
	_mouse = Vector2.ZERO
	escolha = atirador.indice
	_abrir = 0.0
	_tempo_antes = Engine.time_scale
	Engine.time_scale = minf(_tempo_antes, TEMPO_LENTO)
	queue_redraw()


## troca: true = troca para a fatia escolhida.
func fechar(troca: bool) -> void:
	if not aberto:
		return
	aberto = false
	visible = false
	Engine.time_scale = _tempo_antes
	if troca and escolha >= 0 and escolha != atirador.indice:
		atirador.trocar_para(escolha)


## Fatia do mouse: a 1ª arma fica em cima e as outras seguem no sentido do relógio.
func fatia_do(dir: Vector2) -> int:
	if _lista.is_empty() or dir.length() < ZONA_MORTA:
		return -1
	var passo := TAU / float(_lista.size())
	var ang := fposmod(atan2(dir.x, -dir.y) + passo * 0.5, TAU)
	return _lista[int(ang / passo) % _lista.size()]


func _atualizar_escolha() -> void:
	var f := fatia_do(_mouse)
	if f >= 0:
		escolha = f
	queue_redraw()


func _process(delta: float) -> void:
	if not aberto:
		return
	if jogador.travado:
		fechar(false)
		return
	# o tempo está lento: a animação usa o tempo de verdade
	_abrir = minf(_abrir + delta / maxf(Engine.time_scale, 0.01) * 7.0, 1.0)
	queue_redraw()


func _draw() -> void:
	if not aberto or _lista.is_empty():
		return
	var c := size * 0.5
	var k := ease(_abrir, 0.4)
	var r := RAIO * (0.6 + 0.4 * k)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.05, 0.12, 0.35 * k))
	var n := _lista.size()
	var passo := TAU / float(n)
	for j in n:
		var i: int = _lista[j]
		var id := String(atirador.armas[i]["id"])
		var tema: Dictionary = HudTiro.TEMAS.get(id, HudTiro.TEMA_PADRAO)
		var a0 := -PI * 0.5 - passo * 0.5 + passo * j
		var sel := i == escolha
		var rr := r * (1.08 if sel else 1.0)
		var pts := PackedVector2Array()
		var segs := maxi(int(24.0 / n), 4)
		for s in segs + 1:
			var a := a0 + passo * float(s) / segs
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		for s in range(segs, -1, -1):
			var a := a0 + passo * float(s) / segs
			pts.append(c + Vector2(cos(a), sin(a)) * RAIO_MEIO)
		var cor: Color = tema["fundo"]
		if not sel:
			cor = cor.darkened(0.25)
		draw_colored_polygon(pts, Color(cor, 0.95 * k))
		pts.append(pts[0])
		draw_polyline(pts, TINTA, 4.0 if sel else 3.0, true)
		# nome da arma no meio da fatia
		var am := a0 + passo * 0.5
		var p := c + Vector2(cos(am), sin(am)) * (RAIO_MEIO + rr) * 0.5
		var titulo := String(tema["titulo"])
		if titulo == "":
			titulo = String(atirador.armas[i]["nome"]).to_upper()
		var tam := 26 if sel else 21
		var largura := _fonte.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		draw_string_outline(_fonte, p + Vector2(-largura * 0.5, tam * 0.35), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, CREME)
		draw_string(_fonte, p + Vector2(-largura * 0.5, tam * 0.35), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, TINTA)
		# tecla (1..9) pequenininha
		var tecla := str(j + 1)
		var pt := c + Vector2(cos(am), sin(am)) * (rr - 16.0)
		draw_string(_fonte, pt + Vector2(-5, 6), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(TINTA, 0.7))
	# miolo: nome inteiro da escolhida
	draw_circle(c, RAIO_MEIO - 6.0, Color(CREME, k))
	draw_arc(c, RAIO_MEIO - 6.0, 0.0, TAU, 40, TINTA, 3.0, true)
	if escolha >= 0 and escolha < atirador.armas.size():
		var nome := String(atirador.armas[escolha]["nome"])
		var tam2 := 15
		var w := _fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam2).x
		if w > (RAIO_MEIO - 12.0) * 2.0:
			tam2 = 12
			w = _fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam2).x
		draw_string(_fonte, c + Vector2(-w * 0.5, 5), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam2, TINTA)
	# setinha para onde o mouse está
	if _mouse.length() >= ZONA_MORTA:
		var d := _mouse.normalized()
		draw_line(c + d * (RAIO_MEIO - 4.0), c + d * (RAIO_MEIO + 14.0), TINTA, 5.0, true)
