class_name HudVida
extends "res://scripts/hud_combate.gd"
## Vida, dano recente e recuperação automática do jogador.

const SAUDAVEL := Color("#B4E88F")
const FERIDO := Color("#F7D154")
const CRITICO := Color("#FF8E97")
const COR_RASTRO := Color("#AF666E")
const IMPACTO := 0.24
const LIMITE_CRITICO := 0.25

var horda: Node
var _rastro := 1.0
var _antes := 1.0
var _impacto := 0.0
var _cura := 0.0
var _status := ""


func _process(delta: float) -> void:
	if not is_instance_valid(horda):
		return
	var f := _fracao()
	if f < _antes:
		_impacto = IMPACTO
	elif f > _antes + 0.04:
		_cura = 0.45
	var status := _status_regeneracao(f)
	if f != _antes or _rastro > f or _impacto > 0.0 or _cura > 0.0 or status != _status:
		queue_redraw()
	_antes = f
	_status = status
	if f > _rastro:
		_rastro = f
	elif _impacto <= 0.0:
		_rastro = move_toward(_rastro, f, delta * 1.15)
	_impacto = maxf(_impacto - delta, 0.0)
	_cura = maxf(_cura - delta, 0.0)


func _fracao() -> float:
	return clampf(float(horda.vida_jogador) / float(horda.VIDA_JOGADOR), 0.0, 1.0)


func _status_regeneracao(f: float) -> String:
	if f <= 0.0 or horda.vida_jogador >= horda.REGEN_ATE:
		return ""
	var espera: float = horda.tempo_para_regenerar()
	if espera > 0.0:
		return "Regen. em %ds" % ceili(espera)
	return "Regenerando"


func _draw() -> void:
	if not is_instance_valid(horda):
		return
	var f := _fracao()
	var cor := SAUDAVEL
	if f <= LIMITE_CRITICO:
		cor = CRITICO
	elif horda.vida_jogador < horda.REGEN_ATE:
		cor = FERIDO

	var base := Vector2(MARGEM, size.y - MARGEM).round()
	var atual := ceili(clampf(horda.vida_jogador, 0.0, horda.VIDA_JOGADOR))
	_texto("+", base + Vector2(0, -15), 21, cor)
	_texto(str(atual), base + Vector2(21, -12), 32, cor if f <= LIMITE_CRITICO else BRANCO_HUD)
	if not _status.is_empty():
		_texto(_status, base + Vector2(0, -42), 14, SECUNDARIO)

	var r := Rect2(base - Vector2(0, 5), Vector2(144, 5))
	_trilho(r)
	if _rastro > f:
		draw_rect(Rect2(r.position, Vector2(r.size.x * _rastro, r.size.y)), COR_RASTRO)
	if f > 0.0:
		draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), cor.lerp(BRANCO_HUD, _cura))

	# Mostra o teto da regeneração apenas quando ela pode entrar em ação.
	if not _status.is_empty():
		var limite := float(horda.REGEN_ATE) / float(horda.VIDA_JOGADOR)
		var x := roundf(r.position.x + r.size.x * limite)
		draw_rect(Rect2(x - 1, r.position.y - 1, 3, r.size.y + 2), CONTORNO)
		draw_rect(Rect2(x, r.position.y, 1, r.size.y), BRANCO_HUD)
