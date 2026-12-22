extends "res://scripts/hud_combate.gd"
## Anima o saldo e a última sequência de ganhos ou gastos.

const DOURADO := Color("#F7D154")
const GANHO := Color("#B4E88F")
const GASTO := Color("#FF9EA7")
const DURACAO := 0.8
const JANELA_SOMA := 0.24
const BASE_Y := 38.0
const TITULO := "          PONTOS"

var _total := 0
var _exibido := 0.0
var _variacao := 0
var _tempo := DURACAO
var _tween: Tween


func iniciar(total: int) -> void:
	_total = total
	_exibido = float(total)
	queue_redraw()


func atualizar(total: int) -> void:
	var delta := total - _total
	if delta == 0:
		return
	if _tempo < JANELA_SOMA and signi(delta) == signi(_variacao):
		_variacao += delta
	else:
		_variacao = delta
	_total = total
	_tempo = 0.0
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_ignore_time_scale(true)
	_tween.tween_method(_animar.bind(_exibido), 0.0, DURACAO, DURACAO)
	queue_redraw()


func _animar(tempo: float, inicio: float) -> void:
	_tempo = tempo
	_exibido = lerpf(inicio, float(_total), ease(minf(tempo / 0.28, 1.0), 0.3))
	queue_redraw()


func _draw() -> void:
	var x_direita := roundf(size.x - MARGEM)
	var cor := GANHO if _variacao > 0 else GASTO
	var pulso := 1.0 - smoothstep(0.05, 0.27, _tempo)
	# adesivo dourado com a moedinha; dá um pulinho a cada ganho/gasto
	var saldo := _milhar(roundi(_exibido))
	# título (com o lugar da moeda) e número lado a lado: cresce para a esquerda com o saldo
	var larg := maxf(150.0, _largura_texto(TITULO, 11) + _largura_texto(saldo, 22) + 30.0)
	var centro := Vector2(x_direita - larg * 0.5, BASE_Y - 10)
	var fundo := Color("#FBE29A").lerp(cor, pulso * 0.5)
	_adesivo(centro, Vector2(larg, 36) * (1.0 + 0.08 * pulso), 0.04, fundo, TITULO, saldo)
	_moeda(centro + Vector2(-larg * 0.5 + 6, -2).rotated(0.04), 13.0 * (1.0 + 0.15 * pulso))

	# +60 / -1000 num adesivinho que sobe e some ao lado
	if _tempo < DURACAO:
		var texto := ("+" if _variacao > 0 else "-") + _milhar(absi(_variacao))
		var opacidade := 1.0 - smoothstep(0.43, DURACAO, _tempo)
		var sobe := 10.0 * smoothstep(0.08, DURACAO, _tempo) * signi(_variacao)
		var w := _largura_texto(texto, 18) + 18.0
		var c := Vector2(centro.x - larg * 0.5 - 16 - w * 0.5, BASE_Y - 12 - sobe)
		_caixa_adesivo(c, Vector2(w, 26), -0.08, Color(cor, opacidade), 2)
		draw_set_transform(c, -0.08)
		draw_string(_fonte, Vector2(-w * 0.5 + 9, 7), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(TINTA, opacidade))
		draw_set_transform(Vector2.ZERO, 0.0)
