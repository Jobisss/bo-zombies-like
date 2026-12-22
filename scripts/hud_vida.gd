class_name HudVida
extends "res://scripts/hud_combate.gd"
## Vida, dano recente e recuperação automática do jogador.

const SAUDAVEL := Color("#B4E88F")
const FERIDO := Color("#F7D154")
const CRITICO := Color("#FF8E97")
const COR_RASTRO := Color("#AF666E")
const VERMELHO_VIDA := Color("#C8283C")
const IMPACTO := 0.24
const LIMITE_CRITICO := 0.25

var horda: Node
var _rastro := 1.0
var _antes := 1.0
var _impacto := 0.0
var _cura := 0.0
var _status := ""
const DURACAO_DIRECAO := 0.75
var _direcao := Vector3.ZERO
var _alerta := 0.0


func indicar_ataque(quem: Node3D) -> void:
	_alerta = 0.0
	if is_instance_valid(quem):
		_direcao = quem.global_position - horda.jogador.global_position
		_direcao.y = 0.0
		if _direcao.length_squared() > 0.0001:
			_alerta = DURACAO_DIRECAO
	queue_redraw()


func _angulo_ataque() -> float:
	var local: Vector3 = horda.jogador.global_basis.inverse() * _direcao
	return atan2(local.z, local.x)


func _desenhar_alerta() -> void:
	# Arco no sentido de onde veio o golpe. Acompanha a virada do jogador.
	var a := smoothstep(0.0, 0.32, _alerta)
	var pulso := smoothstep(0.56, DURACAO_DIRECAO, _alerta)
	var raio := clampf(size.y * 0.155, 56.0, 165.0) + pulso * 12.0
	draw_set_transform(size * 0.5, _angulo_ataque())
	draw_arc(Vector2.ZERO, raio, -0.32, 0.32, 18, Color(CONTORNO, 0.9 * a), 10.0, true)
	draw_arc(Vector2.ZERO, raio, -0.31, 0.31, 18, Color("#F05A6E", a), 5.5, true)
	var seta := PackedVector2Array([Vector2(raio + 17, 0), Vector2(raio - 2, -10), Vector2(raio - 2, 10)])
	draw_colored_polygon(seta, Color(CONTORNO, a))
	draw_colored_polygon(PackedVector2Array([Vector2(raio + 12, 0), Vector2(raio + 1, -6), Vector2(raio + 1, 6)]), Color(BRANCO_HUD, a))
	draw_set_transform(Vector2.ZERO, 0.0)


func _process(delta: float) -> void:
	if not is_instance_valid(horda):
		return
	if _alerta > 0.0:
		_alerta = maxf(0.0, _alerta - delta)
		queue_redraw()
	var f := _fracao()
	if f < _antes:
		_impacto = IMPACTO
	elif f > _antes + 0.04:
		_cura = 0.45
	var status := _status_regeneracao(f)
	if f != _antes or _rastro > f or _impacto > 0.0 or _cura > 0.0 or status != _status or f <= LIMITE_CRITICO:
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
	return clampf(float(horda.vida_jogador) / float(horda.vida_max), 0.0, 1.0)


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
	if _alerta > 0.0 and f > 0.0:
		_desenhar_alerta()
	if f <= LIMITE_CRITICO:
		cor = CRITICO
	elif horda.vida_jogador < horda.REGEN_ATE:
		cor = FERIDO
	var ms := Time.get_ticks_msec()
	var base := Vector2(MARGEM, size.y - MARGEM).round()
	# levou dano: tudo dá um tranco; vida crítica: o coração bate
	var tranco := Vector2(sin(ms * 0.09), cos(ms * 0.11)) * 4.0 * (_impacto / IMPACTO)
	base += tranco
	var atual := ceili(clampf(horda.vida_jogador, 0.0, horda.vida_max))
	var batida := 1.0
	if f <= LIMITE_CRITICO and f > 0.0:
		batida = 1.0 + 0.14 * maxf(sin(ms * 0.012), 0.0)
	var cor_coracao := Color("#F0607A").lerp(BRANCO_HUD, _cura)
	_adesivo(base + Vector2(104, -22), Vector2(108, 36) * (1.0 + 0.08 * (_impacto / IMPACTO)), -0.05, cor.lerp(BRANCO_HUD, _cura), "VIDA", str(atual), TINTA if f > LIMITE_CRITICO else VERMELHO_VIDA)
	_coracao(base + Vector2(24, -22), 17.0 * batida, cor_coracao)

	# fita com a barra: rastro do dano e o teto da regeneração
	var c := base + Vector2(86, -54)
	var larg := 168.0
	draw_set_transform(c, 0.03)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = cor.lightened(0.5)
	caixa.border_color = CONTORNO
	caixa.set_border_width_all(2)
	caixa.set_corner_radius_all(5)
	draw_style_box(caixa, Rect2(Vector2(-larg, -18) * 0.5, Vector2(larg, 18)))
	var r := Rect2(Vector2(-larg * 0.5 + 7, -4), Vector2(larg - 14, 8))
	draw_rect(r, Color(TINTA, 0.25))
	if _rastro > f:
		draw_rect(Rect2(r.position, Vector2(r.size.x * _rastro, r.size.y)), COR_RASTRO)
	if f > 0.0:
		draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), cor.darkened(0.25).lerp(BRANCO_HUD, _cura))
		draw_line(r.position + Vector2(2, 2), r.position + Vector2(maxf(r.size.x * f - 2, 2), 2), Color(1, 1, 1, 0.45), 1.5)
	if not _status.is_empty():
		var limite := float(horda.REGEN_ATE) / float(horda.vida_max)
		var x := roundf(r.position.x + r.size.x * limite)
		draw_rect(Rect2(x - 1.5, r.position.y - 3, 3, r.size.y + 6), CONTORNO)
	draw_set_transform(Vector2.ZERO, 0.0)
	if not _status.is_empty():
		_texto(_status, base + Vector2(0, -72), 14, SECUNDARIO)
