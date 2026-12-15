extends "res://scripts/hud_combate.gd"
## Anima o saldo e a última sequência de ganhos ou gastos.

const DOURADO := Color("#F7D154")
const GANHO := Color("#B4E88F")
const GASTO := Color("#FF9EA7")
const DURACAO := 0.8
const JANELA_SOMA := 0.24
const BASE_Y := 38.0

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
	var tamanho := 26 + roundi(3.0 * pulso)
	var saldo := "%d pts" % roundi(_exibido)
	var x := x_direita - _largura_texto(saldo, tamanho)
	_texto(saldo, Vector2(x, BASE_Y), tamanho, DOURADO.lerp(cor, pulso * 0.35))

	if _tempo < DURACAO:
		var texto := "%+d" % _variacao
		var x_delta := x - 14 - _largura_texto(texto, 19)
		var sobe := 8.0 * smoothstep(0.08, DURACAO, _tempo)
		var y := BASE_Y - 2.0 - sobe * signi(_variacao)
		var opacidade := 1.0 - smoothstep(0.43, DURACAO, _tempo)
		_texto(texto, Vector2(x_delta, y), 19, Color(cor, opacidade))
