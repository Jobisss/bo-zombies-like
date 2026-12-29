class_name AvisoAcao
extends "res://scripts/hud_combate.gd"
## "E: comprar X  (1500 pts)" como adesivo: a tecla num botão, a ação e o preço com a moeda. Quem usa
## só escreve em "text" (o mesmo texto de sempre) e diz se dá para fazer agora em "pode".
## Vários ao mesmo tempo (porta, loja, janela...) se empilham embaixo da mira, sem se cobrir.

const GRUPO := "avisos_de_acao"
const Y := 56.0  # abaixo do meio da tela
const TOPO := 74.0
const RUIM := Color("#C8283C")
const DESLIGADO := Color("#CFC7D9")
const CREME := Color("#FFF0CF")
const TAM := 19
const TAM_SUB := 14
## Entre "segure" e a tecla: a orelha amarela passa 14 px para a esquerda da linha.
const FOLGA_TECLA := 24.0

var text := "":
	set(v):
		if v != text:
			text = v
			_partes = ler(v)
			queue_redraw()
var pode := true:
	set(v):
		if v != pode:
			pode = v
			queue_redraw()
## Recado no alto da tela (sem tecla), em vez de embaixo da mira.
var no_alto := false
var cor := CREME
var _partes := {}
var _y := Y
var _entra := 1.0
var _nega := 0.0
static var _preco: RegEx


func _init(nome := "AvisoAcao") -> void:
	name = nome
	visible = false


func _ready() -> void:
	super()
	add_to_group(GRUPO)
	visibility_changed.connect(func() -> void:
		if visible:
			_entra = 0.0)


## Apertou E sem poder: o adesivo balança "não".
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E \
			and not pode and not no_alto and is_visible_in_tree():
		_nega = 1.0


## Separa o texto: {"tecla", "segura", "titulo", "preco" (-1 = sem), "falta": bool, "sub": linhas}.
static func ler(t: String) -> Dictionary:
	if _preco == null:
		_preco = RegEx.create_from_string("\\s*\\((\\d+) pts\\)|:? ?precisa de (\\d+) pts")
	var linhas := t.split("\n")
	var titulo := linhas[0]
	var p := {"tecla": "", "segura": false, "preco": -1, "falta": false, "sub": Array(linhas.slice(1))}
	if titulo.begins_with("Segure E: "):
		p["segura"] = true
		titulo = titulo.trim_prefix("Segure ")
	if titulo.begins_with("E: "):
		p["tecla"] = "E"
		titulo = titulo.trim_prefix("E: ")
	var achou := _preco.search(titulo)
	if achou:
		p["falta"] = achou.get_string(2) != ""
		p["preco"] = int(achou.get_string(2) if p["falta"] else achou.get_string(1))
		var resto := titulo.substr(achou.get_end()).strip_edges().trim_prefix("•").strip_edges()
		if resto != "":
			(p["sub"] as Array).push_front(resto)
		titulo = titulo.left(achou.get_start())
	titulo = titulo.strip_edges() + (": precisa de" if p["falta"] else "")
	p["titulo"] = titulo.left(1).to_upper() + titulo.substr(1)
	return p


func altura() -> float:
	return 44.0 + 19.0 * (_partes.get("sub", []) as Array).size()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _entra < 1.0 or _nega > 0.0:
		_entra = minf(_entra + delta / 0.14, 1.0)
		_nega = maxf(_nega - delta / 0.35, 0.0)
		queue_redraw()
	var y := TOPO
	if not no_alto:
		y = Y
		for o: AvisoAcao in get_tree().get_nodes_in_group(GRUPO):
			if o == self:
				break
			if o.is_visible_in_tree() and not o.no_alto and o.text != "":
				y += o.altura() + 8.0
	if y != _y:
		_y = y
		queue_redraw()


func _draw() -> void:
	if text.is_empty():
		return
	var titulo: String = _partes["titulo"]
	var sub: Array = _partes["sub"]
	var preco: int = _partes["preco"]
	var tecla: String = _partes["tecla"]
	var antes := 0.0
	if tecla != "":
		antes = 46.0 + (_largura_texto("segure", TAM_SUB) + FOLGA_TECLA if _partes["segura"] else 0.0)
	var numero := _milhar(preco) if preco >= 0 else ""
	var depois := _largura_texto(numero, TAM) + 42.0 if preco >= 0 else 0.0
	var linha := antes + _largura_texto(titulo, TAM) + depois
	var larg := linha
	for s: String in sub:
		larg = maxf(larg, _largura_texto(s, TAM_SUB))
	larg = roundf(larg + 32.0)
	var alt := altura()
	var topo := _y if no_alto else size.y * 0.5 + _y
	var c := Vector2(size.x * 0.5, topo + alt * 0.5).round()
	var esc := 1.0 + 0.16 * pow(1.0 - _entra, 2.0)
	c.x += sin(_nega * 26.0) * 9.0 * _nega
	_caixa_adesivo(c, Vector2(larg, alt) * esc, 0.0, cor if pode else DESLIGADO)
	var x := roundf(c.x - linha * 0.5)
	var meio := c.y - alt * 0.5 + 21.0
	if tecla != "":
		if _partes["segura"]:
			draw_string(_fonte, Vector2(x, meio + 5), "segure", HORIZONTAL_ALIGNMENT_LEFT, -1, TAM_SUB, Color(TINTA, 0.8))
			x += _largura_texto("segure", TAM_SUB) + FOLGA_TECLA
		# orelha com a tecla, maior que o adesivo
		_caixa_adesivo(Vector2(x + 7, meio), Vector2(42, 50) * esc, -0.06, Color("#F7D154"))
		draw_string(_fonte, Vector2(x + 7 - _largura_texto(tecla, 26) * 0.5, meio + 9), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, TINTA)
		x += 46.0
	draw_string(_fonte, Vector2(x, meio + 7), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM, TINTA)
	x += _largura_texto(titulo, TAM)
	if preco >= 0:
		_moeda(Vector2(x + 25, meio), 8.0)
		draw_string(_fonte, Vector2(x + 42, meio + 7), numero, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM, RUIM if _partes["falta"] else TINTA)
	for i in sub.size():
		var s: String = sub[i]
		draw_string(_fonte, Vector2(c.x - _largura_texto(s, TAM_SUB) * 0.5, meio + 30.0 + 19.0 * i), s, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM_SUB, Color(TINTA, 0.85))
