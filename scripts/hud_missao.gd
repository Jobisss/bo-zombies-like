class_name HudMissao
extends "res://scripts/hud_combate.gd"
## Adesivo do objetivo (embaixo do adesivo da onda), contagem da defesa/elevador,
## barra de vida do chefe no alto e o cartaz de vitória.

const AMARELO := Color("#F7D154")
const ROSA := Color("#E8A0A8")
const Y := 118.0
## Largura máxima da frase do objetivo (fração da tela).
const LARGURA_MAX := 0.24
const ALTURA_LINHA := 19.0

var missao: Node
var _passo_antes := -1
var _pop := 0.0
var _objetivo := ""
var _segundos := -1
var _dinamico := false
var _ativa := false


func _process(delta: float) -> void:
	if not is_instance_valid(missao):
		return
	var segundos := ceili(missao.contagem) if missao.contagem >= 0.0 else -1
	var dinamico: bool = missao.vitoria or missao.vida_chefe() >= 0.0
	if missao.passo != _passo_antes:
		_pop = 1.0
		_passo_antes = missao.passo
	elif _pop <= 0.0 and not dinamico and not _dinamico and _segundos == segundos \
			and _objetivo == missao.objetivo and _ativa == missao.ativa:
		return
	_ativa = missao.ativa
	_dinamico = dinamico
	_segundos = segundos
	_objetivo = missao.objetivo
	_pop = maxf(_pop - delta * 2.5, 0.0)
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(missao) or not missao.ativa:
		return
	var x_direita := roundf(size.x - MARGEM)
	var titulo := "OBJETIVO %d/%d" % [mini(missao.passo, 8), 8]
	if missao.vitoria:
		titulo = "MISSÃO CUMPRIDA"
	var texto: String = missao.objetivo
	# frase comprida quebra em linhas: o adesivo cresce para baixo e não invade o meio da tela
	var linhas := _linhas(texto, 16, clampf(size.x * LARGURA_MAX, 180.0, 380.0))
	var larg := _largura_texto(titulo, 11)
	for l in linhas:
		larg = maxf(larg, _largura_texto(l, 16))
	larg += 26.0
	var alt := 44.0 + ALTURA_LINHA * (linhas.size() - 1)
	var c := Vector2(x_direita - larg * 0.5 - 4, Y - 22.0 + alt * 0.5)
	var esc := 1.0 + 0.1 * _pop
	_caixa_adesivo(c, Vector2(larg, alt) * esc, 0.03, AMARELO if not missao.vitoria else Color("#B4E88F"))
	draw_set_transform(c, 0.03)
	var topo := -alt * 0.5
	draw_string(_fonte, Vector2(-larg * 0.5 + 10, topo + 16), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, TINTA)
	for i in linhas.size():
		draw_string(_fonte, Vector2(-larg * 0.5 + 10, topo + 35 + ALTURA_LINHA * i), linhas[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TINTA)
	draw_set_transform(Vector2.ZERO, 0.0)
	# contagem (gerador / elevador)
	if missao.contagem >= 0.0:
		var seg := ceili(missao.contagem)
		var txt := "%d:%02d" % [seg / 60, seg % 60]
		var w := _largura_texto(txt, 22) + 30.0
		_adesivo(Vector2(x_direita - w * 0.5 - 4, Y + alt), Vector2(w + 40, 32), -0.04, ROSA, "FALTA", txt)
	# vida do chefe no alto, no meio
	var v: float = missao.vida_chefe()
	if v >= 0.0:
		var largura := minf(size.x * 0.4, 520.0)
		var r := Rect2(size.x * 0.5 - largura * 0.5, 34, largura, 16)
		_caixa_adesivo(r.get_center() + Vector2(0, -4), r.size + Vector2(24, 40), -0.01, Color("#3A2F45"))
		var nome: String = missao.nome_chefe()
		draw_string(_fonte, Vector2(r.position.x, r.position.y - 6), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, BRANCO_HUD)
		_trilho(r)
		draw_rect(Rect2(r.position, Vector2(r.size.x * v, r.size.y)), ROSA)
		# onde a fase muda
		for m in missao.marcas_chefe():
			var x: float = r.position.x + r.size.x * float(m)
			draw_rect(Rect2(x - 2, r.position.y - 3, 4, r.size.y + 6), Color("#211C2B"))
	if missao.vitoria and not missao.na_cutscene:
		var t := "VOCÊ ESCAPOU!"
		var sub := "O Ping e a Pong estão a salvo. Onda %d." % int(missao.horda.onda)
		var w2 := maxf(_largura_texto(t, 44), _largura_texto(sub, 18)) + 60.0
		var cc := size * 0.5 + Vector2(0, -40)
		_caixa_adesivo(cc, Vector2(w2, 120), -0.03, Color("#B4E88F"), 4)
		draw_set_transform(cc, -0.03)
		draw_string(_fonte, Vector2(-_largura_texto(t, 44) * 0.5, -6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, TINTA)
		draw_string(_fonte, Vector2(-_largura_texto(sub, 18) * 0.5, 30), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, TINTA)
		draw_set_transform(Vector2.ZERO, 0.0)
