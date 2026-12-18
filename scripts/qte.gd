class_name Qte
extends Control
## Quick time event das lutas de chefe (pedido do Jobiss para o Encarregado). Dois jeitos:
##   - mash(tecla, vezes, tempo): apertar a mesma tecla várias vezes antes do tempo acabar
##     (agarrão: soltar-se do Encarregado).
##   - sequencia(teclas, tempo_cada): apertar as teclas na ordem; tecla errada ou tempo
##     esgotado = falhou (golpe final).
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
const NOMES := {KEY_W: "W", KEY_A: "A", KEY_S: "S", KEY_D: "D", KEY_E: "E", KEY_F: "F", KEY_SPACE: "ESPAÇO"}

## Há um QTE na tela (o radial de armas não abre).
static var ativo := false

var modo := ""  # "", "mash", "seq", "fim"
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
	if modo in ["mash", "seq"]:
		_restaurar()


func mash(tecla: int, p_vezes: int, p_tempo: float, p_titulo: String) -> void:
	teclas = [tecla]
	vezes = p_vezes
	_comecar("mash", p_tempo, p_titulo)


func sequencia(p_teclas: Array[int], tempo_cada: float, p_titulo: String) -> void:
	teclas = p_teclas.duplicate()
	vezes = teclas.size()
	_comecar("seq", tempo_cada, p_titulo)


## Sorteia n teclas para a sequência (sem repetir a mesma em seguida).
static func sortear(n: int) -> Array[int]:
	var opcoes: Array[int] = [KEY_W, KEY_A, KEY_S, KEY_D, KEY_E, KEY_F]
	var r: Array[int] = []
	while r.size() < n:
		var k: int = opcoes.pick_random()
		if r.is_empty() or r[-1] != k:
			r.append(k)
	return r


func cancelar() -> void:
	if modo in ["mash", "seq"]:
		modo = ""
		_restaurar()
	visible = false


func em_andamento() -> bool:
	return modo in ["mash", "seq"]


func _comecar(m: String, p_tempo: float, p_titulo: String) -> void:
	modo = m
	titulo = p_titulo
	tempo = p_tempo
	resta = p_tempo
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
	modo = "fim"
	_resultado = ok
	_t_fim = 0.7
	_restaurar()
	acabou.emit(ok)


## Aperta uma tecla (também usado pelos testes).
func apertar(tecla: int) -> void:
	if not em_andamento():
		return
	if modo == "mash":
		if tecla == teclas[0]:
			feitos += 1
			_pulo = 1.0
			if feitos >= vezes:
				_terminar(true)
	else:
		if tecla == teclas[feitos]:
			feitos += 1
			_pulo = 1.0
			resta = tempo  # cada tecla tem o seu tempo
			if feitos >= vezes:
				_terminar(true)
		elif NOMES.has(tecla):
			_terminar(false)  # tecla errada
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not em_andamento():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		apertar(event.keycode)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()  # sem tiro durante o QTE


func _process(_delta: float) -> void:
	var agora := Time.get_ticks_usec()
	var dt := (agora - _ultimo_us) / 1000000.0
	_ultimo_us = agora
	if em_andamento():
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


func _draw() -> void:
	if modo == "":
		return
	var c := size * 0.5 + Vector2(0, 40)
	var fim := modo == "fim"
	draw_rect(Rect2(Vector2.ZERO, size), Color(TINTA, 0.35 if not fim else 0.2))
	# título
	var t := titulo if not fim else ("BOA!" if _resultado else "FALHOU!")
	var tam := 40
	var w := _fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var cor_t := CREME if not fim else (VERDE if _resultado else VERMELHO)
	_caixa(Rect2(c + Vector2(-w * 0.5 - 22, -168), Vector2(w + 44, 58)), TINTA, cor_t)
	draw_string(_fonte, c + Vector2(-w * 0.5, -126), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor_t)
	if fim:
		return
	var frac := clampf(resta / maxf(tempo, 0.01), 0.0, 1.0)
	if modo == "mash":
		var k := teclas[0]
		var esc := 1.0 + _pulo * 0.18
		_tecla(c, 62.0 * esc, NOMES.get(k, "?"), ROSA)
		_anel(c, 78.0, frac)
		# barra de quantas faltam
		var r := Rect2(c + Vector2(-130, 92), Vector2(260, 18))
		_caixa(r.grow(4), TINTA, CREME)
		draw_rect(Rect2(r.position, Vector2(r.size.x * float(feitos) / float(vezes), r.size.y)), ROSA)
		_texto_meio(c + Vector2(0, 140), "Aperte %s rápido!" % NOMES.get(k, "?"), 18, CREME)
	else:
		var n := teclas.size()
		var passo := 84.0
		var x0 := c.x - passo * (n - 1) * 0.5
		for i in n:
			var p := Vector2(x0 + passo * i, c.y)
			var nome: String = NOMES.get(teclas[i], "?")
			if i < feitos:
				_tecla(p, 30.0, nome, VERDE)
			elif i == feitos:
				_tecla(p, 40.0 * (1.0 + _pulo * 0.15), nome, ROSA)
				_anel(p, 52.0, frac)
			else:
				_tecla(p, 30.0, nome, CREME.darkened(0.25))
		_texto_meio(c + Vector2(0, 100), "Aperte na ordem!", 18, CREME)


func _tecla(c: Vector2, meio: float, nome: String, cor: Color) -> void:
	var r := Rect2(c - Vector2(meio, meio), Vector2(meio, meio) * 2.0)
	draw_rect(Rect2(r.position + Vector2(0, 6), r.size), TINTA)
	_caixa(r, cor, TINTA)
	var tam := int(meio * (0.95 if nome.length() == 1 else 0.42))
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
