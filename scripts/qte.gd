class_name Qte
extends Control
## Quick time event das lutas de chefe (pedido do Jobiss para o Encarregado). Dois jeitos:
##   - mash(tecla, vezes, tempo): apertar a mesma tecla várias vezes antes do tempo acabar
##     (agarrão: soltar-se do Encarregado).
##   - tecla(tecla, tempo, erradas): um aperto só (cada passo da cena final). Só as teclas de
##     "erradas" contam como erro (desviar para o lado do soco); as outras são ignoradas.
## Todo QTE começa com uma carência: o que o jogador já estava apertando para andar não conta, e o
## tempo só corre depois dela. trancar(true) segura os botões também entre um passo e outro.
## Enquanto está na tela o jogo fica lento (Engine.time_scale LENTO), mas o tempo do QTE conta
## em segundos de verdade. Ao terminar emite acabou(ok) e devolve o tempo normal.
## A Missao cria um por partida dentro do Hud.

signal acabou(ok: bool)

const LENTO := 0.25
const TINTA := Color("#2A1B2E")
const CREME := Color("#F6E7CC")
const ROSA := Color("#F27BAE")
const VERDE := Color("#9BE08A")
const VERMELHO := Color("#FF5A6A")
## O clique do mouse, tratado como uma tecla.
const TIRO := -1
const CARENCIA := 0.4
const CARENCIA_PASSO := 0.12
const NOMES := {KEY_W: "W", KEY_A: "A", KEY_S: "S", KEY_D: "D", KEY_E: "E", KEY_F: "F", KEY_SPACE: "ESPAÇO", TIRO: "CLIQUE"}

## Há um QTE na tela (o radial de armas não abre).
static var ativo := false

var modo := ""  # "", "mash", "tecla", "fim"
var trancado := false
var erradas: Array[int] = []
var carencia := 0.0
var titulo := ""
var teclas: Array[int] = []
var feitos := 0
var vezes := 0
var tempo := 0.0
var resta := 0.0
var _resultado := false
var _t_fim := 0.0
var _pulo := 0.0
var _ultimo_us := 0
var _fonte := SystemFont.new()


func _init() -> void:
	name = "Qte"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 800
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _exit_tree() -> void:
	if modo in ["mash", "tecla"]:
		_restaurar()


func mash(tecla: int, p_vezes: int, p_tempo: float, p_titulo: String) -> void:
	teclas = [tecla]
	vezes = p_vezes
	_comecar("mash", p_tempo, p_titulo)


func tecla(k: int, p_tempo: float, p_titulo: String, p_erradas: Array[int] = [], p_carencia := CARENCIA_PASSO) -> void:
	teclas = [k]
	erradas = p_erradas
	vezes = 1
	_comecar("tecla", p_tempo, p_titulo)
	carencia = p_carencia


## Segura teclas e cliques mesmo sem QTE na tela (entre os passos de uma cena).
func trancar(sim: bool) -> void:
	trancado = sim


func cancelar() -> void:
	trancado = false
	if modo in ["mash", "tecla"]:
		modo = ""
		_restaurar()
	visible = false


func em_andamento() -> bool:
	return modo in ["mash", "tecla"]


func _comecar(m: String, p_tempo: float, p_titulo: String) -> void:
	modo = m
	titulo = p_titulo
	tempo = p_tempo
	resta = p_tempo
	carencia = CARENCIA
	feitos = 0
	_pulo = 0.0
	_ultimo_us = Time.get_ticks_usec()
	visible = true
	ativo = true
	Engine.time_scale = LENTO
	queue_redraw()


func _restaurar() -> void:
	ativo = false
	Engine.time_scale = 1.0


func _terminar(ok: bool) -> void:
	var modo_de_antes := modo
	modo = "fim"
	_resultado = ok
	_t_fim = 0.7 if modo_de_antes == "mash" or not ok else 0.3
	_restaurar()
	acabou.emit(ok)


## Aperta uma tecla (também usado pelos testes).
func apertar(k: int) -> void:
	if not em_andamento() or carencia > 0.0:
		return
	if k == teclas[0]:
		feitos += 1
		_pulo = 1.0
		if feitos >= vezes:
			_terminar(true)
	elif modo == "tecla" and erradas.has(k):
		_terminar(false)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not em_andamento() and not trancado:
		return
	if event is InputEventKey and event.pressed:
		if not event.echo:
			apertar(event.keycode)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			apertar(TIRO)
		get_viewport().set_input_as_handled()  # sem tiro durante o QTE


func _process(_delta: float) -> void:
	var agora := Time.get_ticks_usec()
	var dt := (agora - _ultimo_us) / 1000000.0
	_ultimo_us = agora
	if em_andamento():
		if carencia > 0.0:
			carencia -= dt
		else:
			resta -= dt
		_pulo = maxf(_pulo - dt * 5.0, 0.0)
		if resta <= 0.0:
			resta = 0.0
			_terminar(false)
		queue_redraw()
	elif modo == "fim":
		_t_fim -= dt
		if _t_fim <= 0.0:
			modo = ""
			visible = false
		queue_redraw()


## Fica na parte de baixo da tela: o golpe acontece no meio e não pode ser tapado.
func _draw() -> void:
	if modo == "":
		return
	var c := Vector2(size.x * 0.5, size.y - 170.0)
	var fim := modo == "fim"
	draw_rect(Rect2(Vector2.ZERO, size), Color(TINTA, 0.14 if not fim else 0.06))
	if fim and _resultado and vezes == 1:
		return  # passo certo no meio da cena: a própria cena responde
	var t := titulo if not fim else ("BOA!" if _resultado else "FALHOU!")
	var tam := 34
	var w := _fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var cor_t := CREME if not fim else (VERDE if _resultado else VERMELHO)
	_caixa(Rect2(c + Vector2(-w * 0.5 - 20, -142), Vector2(w + 40, 50)), TINTA, cor_t)
	draw_string(_fonte, c + Vector2(-w * 0.5, -106), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor_t)
	if fim:
		return
	var frac := clampf(resta / maxf(tempo, 0.01), 0.0, 1.0)
	var k := teclas[0]
	var nome: String = NOMES.get(k, "?")
	_tecla(c, 48.0 * (1.0 + _pulo * 0.18), nome, ROSA)
	_anel(c, 74.0, frac)
	if modo == "mash":
		# barra de quantas faltam
		var r := Rect2(c + Vector2(-130, 88), Vector2(260, 16))
		_caixa(r.grow(4), TINTA, CREME)
		draw_rect(Rect2(r.position, Vector2(r.size.x * float(feitos) / float(vezes), r.size.y)), ROSA)
		_texto_meio(c + Vector2(0, 134), "Aperte %s rápido!" % nome, 18, CREME)
	elif not erradas.is_empty():
		_seta(c, -1.0 if k == KEY_A else 1.0)


## Seta grande para o lado de desviar, pulsando.
func _seta(c: Vector2, lado: float) -> void:
	var x := 112.0 + 10.0 * absf(sin(Time.get_ticks_msec() * 0.008))
	for m in [[9.0, TINTA], [0.0, VERDE]]:
		var g: float = m[0]
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(lado * (x + 74 + g * 1.6), 0),
			c + Vector2(lado * (x + 24 - g * 0.4), -46 - g * 1.6), c + Vector2(lado * (x + 24 - g * 0.4), -19 - g),
			c + Vector2(lado * (x - g), -19 - g), c + Vector2(lado * (x - g), 19 + g),
			c + Vector2(lado * (x + 24 - g * 0.4), 19 + g), c + Vector2(lado * (x + 24 - g * 0.4), 46 + g * 1.6)]), m[1])


func _tecla(c: Vector2, meio: float, nome: String, cor: Color) -> void:
	var r := Rect2(c - Vector2(meio, meio), Vector2(meio, meio) * 2.0)
	draw_rect(Rect2(r.position + Vector2(0, 6), r.size), TINTA)
	_caixa(r, cor, TINTA)
	var tam := int(meio * (0.95 if nome.length() == 1 else 0.44))
	_texto_meio(c + Vector2(0, tam * 0.36), nome, tam, TINTA)


func _anel(c: Vector2, raio: float, frac: float) -> void:
	draw_arc(c, raio, 0, TAU, 48, Color(TINTA, 0.8), 10.0)
	var cor := VERDE if frac > 0.5 else (Color("#F7D154") if frac > 0.25 else VERMELHO)
	draw_arc(c, raio, -PI * 0.5, -PI * 0.5 + TAU * frac, 48, cor, 7.0)


func _caixa(r: Rect2, fundo: Color, borda: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fundo
	sb.border_color = borda
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(12)
	draw_style_box(sb, r)


func _texto_meio(p: Vector2, t: String, tam: int, cor: Color) -> void:
	var w := _fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(_fonte, Vector2(p.x - w * 0.5, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
