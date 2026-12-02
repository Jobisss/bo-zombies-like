class_name HudTiro
extends Control
## HUD do tiro: mira que abre com a dispersão, hitmarker, munição e ajuda.

const BRANCO := Color(1, 1, 1, 0.95)
const AMARELO := Color("#F7D154")
const VERMELHO := Color("#E8505B")

var atirador: Atirador
var _marca_t := 0.0
var _marca_cor := BRANCO
var _marca_grande := false
var _info: Label
var _ajuda: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info = Label.new()
	_info.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_info.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_info.position = Vector2(-20, -20)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_info.add_theme_font_size_override("font_size", 22)
	_info.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.12))
	_info.add_theme_constant_override("outline_size", 6)
	add_child(_info)
	_ajuda = Label.new()
	_ajuda.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_ajuda.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ajuda.position = Vector2(14, -14)
	_ajuda.add_theme_font_size_override("font_size", 14)
	_ajuda.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.12))
	_ajuda.add_theme_constant_override("outline_size", 4)
	_ajuda.text = "Esq: atirar | Dir: mirar | R: recarregar | F: faca | 1-5 ou roda: trocar arma\nF2: ajustar armas | N: voo livre (Espaço sobe, Ctrl desce) | Esc ou F1: voltar ao Montador"
	add_child(_ajuda)


func ligar(p: Atirador) -> void:
	atirador = p
	atirador.acertou.connect(_ao_acertar)
	visible = true


func desligar() -> void:
	atirador = null
	visible = false


func _ao_acertar(tipo: String, _dano: int) -> void:
	_marca_t = 0.22 if tipo == "morte" else 0.16
	_marca_grande = tipo == "morte"
	_marca_cor = VERMELHO if tipo == "morte" else (AMARELO if tipo == "cabeca" else BRANCO)


func _process(delta: float) -> void:
	if atirador == null or not is_instance_valid(atirador):
		return
	var tela := get_viewport_rect().size
	if size != tela:
		position = Vector2.ZERO
		size = tela
	_marca_t = maxf(_marca_t - delta, 0.0)
	var a := atirador.arma()
	var txt := "%s\n%d / %s" % [a["nome"], atirador.pente(), "∞" if atirador.municao_infinita else str(atirador.reserva())]
	if atirador.recarregando:
		txt += "\nrecarregando..."
	elif atirador.pente() == 0:
		txt += "\nR para recarregar"
	var voo := "  |  VOO LIVRE" if atirador.jogador and atirador.jogador.voando else ""
	txt = "Abates: %d  |  último dano: %d%s%s\n" % [atirador.abates, atirador.ultimo_dano, " (cabeça)" if atirador.ultimo_cabeca else "", voo] + txt
	_info.text = txt
	_info.position = Vector2(size.x - _info.size.x - 20, size.y - _info.size.y - 20)
	_ajuda.position = Vector2(14, size.y - _ajuda.size.y - 14)
	queue_redraw()


func _draw() -> void:
	if atirador == null or not is_instance_valid(atirador) or atirador.jogador == null:
		return
	var c := size * 0.5
	var cam := atirador.jogador.camera
	var fov := deg_to_rad(cam.fov)
	var abre := tan(deg_to_rad(atirador.dispersao())) / tan(fov * 0.5) * size.y * 0.5
	var gap := maxf(abre, 4.0)
	var alfa := 1.0 - smoothstep(0.4, 0.9, atirador.mira_t)
	if alfa > 0.01:
		var cor := Color(1, 1, 1, 0.9 * alfa)
		var sombra := Color(0, 0, 0, 0.5 * alfa)
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			var a: Vector2 = c + d * gap
			var b: Vector2 = c + d * (gap + 10.0)
			draw_line(a, b, sombra, 4.0)
			draw_line(a, b, cor, 2.0)
	else:
		draw_circle(c, 2.5, Color(0, 0, 0, 0.5))
	if atirador.mira_t > 0.6:
		draw_circle(c, 1.8, Color(1, 1, 1, 0.9))
	if _marca_t > 0.0:
		var t := 9.0 if not _marca_grande else 14.0
		var i := 5.0
		var cor := _marca_cor
		cor.a = clampf(_marca_t / 0.1, 0.0, 1.0)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var dn: Vector2 = d.normalized()
			draw_line(c + dn * i, c + dn * (i + t), Color(0, 0, 0, cor.a * 0.6), 5.0)
			draw_line(c + dn * i, c + dn * (i + t), cor, 2.5)
