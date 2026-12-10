class_name HudTiro
extends Control
## HUD compacto com imagem e nome da arma, munição, mira e feedback de acerto.

const BRANCO := Color(1, 1, 1, 0.95)
const AMARELO := Color("#F7D154")
const VERMELHO := Color("#E8505B")
const MARFIM := Color("#FFF0CF")
const CONTORNO := Color("#211C2B")
const AZUL := Color("#8DC9F2")
const VERDE := Color("#B4E88F")
const TAMANHO_NOME := 17
const TAMANHO_MUNICAO := 18
const TAMANHO_ICONE := Vector2(88, 34)
const ICONES := {
	"pistola": preload("res://dados/hud/pistola.png"),
	"smg": preload("res://dados/hud/smg.png"),
	"lutogun": preload("res://dados/hud/lutogun.png"),
	"biatrix": preload("res://dados/hud/biatrix.png"),
	"escopta": preload("res://dados/hud/escopta.png"),
}

enum Reserva { PENTE, CARTUCHO, CARGA }

var atirador: Atirador
var _marca_t := 0.0
var _marca_cor := BRANCO
var _marca_grande := false
var _fonte := SystemFont.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 700


func ligar(p: Atirador) -> void:
	desligar()
	atirador = p
	atirador.acertou.connect(_ao_acertar)
	visible = true


func desligar() -> void:
	if is_instance_valid(atirador) and atirador.acertou.is_connected(_ao_acertar):
		atirador.acertou.disconnect(_ao_acertar)
	atirador = null
	_marca_t = 0.0
	visible = false


func _ao_acertar(tipo: String, _dano: int) -> void:
	_marca_t = 0.22 if tipo == "morte" else 0.16
	_marca_grande = tipo == "morte"
	_marca_cor = VERMELHO if tipo == "morte" else (AMARELO if tipo == "cabeca" else BRANCO)


func _process(delta: float) -> void:
	if not is_instance_valid(atirador):
		return
	_marca_t = maxf(_marca_t - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(atirador) or atirador.jogador == null:
		return
	var c := (size * 0.5).round()
	var fov := deg_to_rad(atirador.jogador.camera.fov)
	var abre := tan(deg_to_rad(atirador.dispersao())) / tan(fov * 0.5) * size.y * 0.5
	var gap := clampf(roundf(abre * 0.54), 5.0, 14.0)
	var alfa := 1.0 - smoothstep(0.4, 0.9, atirador.mira_t)
	draw_rect(Rect2(c - Vector2(2, 2), Vector2(5, 5)), CONTORNO)
	draw_rect(Rect2(c - Vector2(1, 1), Vector2(3, 3)), MARFIM)
	if alfa > 0.01:
		for lado: float in [-1.0, 1.0]:
			var a := c + Vector2(lado * gap, 0)
			var b := c + Vector2(lado * (gap + 6.0), 0)
			draw_line(a, b, Color(CONTORNO, alfa), 4.0)
			draw_line(a, b, Color(MARFIM, alfa), 2.0)
	if _marca_t > 0.0:
		var t := 9.0 if not _marca_grande else 14.0
		var i := 5.0
		var cor := _marca_cor
		cor.a = clampf(_marca_t / 0.1, 0.0, 1.0)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var dn: Vector2 = d.normalized()
			draw_line(c + dn * i, c + dn * (i + t), Color(0, 0, 0, cor.a * 0.6), 5.0)
			draw_line(c + dn * i, c + dn * (i + t), cor, 2.5)
	_desenhar_arma()


func _desenhar_arma() -> void:
	var arma := atirador.arma()
	var capacidade := maxi(1, int(arma["pente"]))
	var tipo := _tipo_reserva(arma)
	var pente := "%d/%d" % [atirador.pente(), capacidade]
	var reserva := _texto_reserva(tipo, capacidade)
	var linha := size - Vector2(32, 40)
	var largura_reserva := _fonte.get_string_size(reserva, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANHO_MUNICAO).x
	var largura_pente := _fonte.get_string_size(pente, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANHO_MUNICAO).x
	var separador := linha.x - largura_reserva - 16.0
	_texto(reserva, linha - Vector2(largura_reserva, 0), TAMANHO_MUNICAO)
	_desenhar_reserva(tipo, Vector2(separador, linha.y - 14))
	_texto(pente, Vector2(separador - 10.0 - largura_pente, linha.y), TAMANHO_MUNICAO)
	var nome: String = arma["nome"]
	var largura_nome := _fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANHO_NOME).x
	_texto(nome, linha - Vector2(largura_nome, 23), TAMANHO_NOME)
	var icone: Texture2D = ICONES.get(arma["id"])
	if icone:
		var pos := linha - Vector2(TAMANHO_ICONE.x, TAMANHO_ICONE.y + 39.0)
		draw_texture_rect(icone, Rect2(pos, TAMANHO_ICONE), false)


func _tipo_reserva(arma: Dictionary) -> Reserva:
	if arma["id"] == "biatrix":
		return Reserva.CARGA
	if arma["id"] == "escopta" or arma["por_cartucho"]:
		return Reserva.CARTUCHO
	return Reserva.PENTE


func _texto_reserva(tipo: Reserva, capacidade: int) -> String:
	if atirador.municao_infinita:
		return "∞"
	var balas := atirador.reserva()
	if tipo != Reserva.PENTE:
		return "×%d" % balas
	@warning_ignore("integer_division")
	var pentes := balas / capacidade
	var sobra := balas % capacidade
	return "×%d +%d" % [pentes, sobra] if sobra > 0 else "×%d" % pentes


func _desenhar_reserva(tipo: Reserva, pos: Vector2) -> void:
	match tipo:
		Reserva.PENTE:
			draw_colored_polygon(PackedVector2Array([pos + Vector2(4, -1), pos + Vector2(12, 0), pos + Vector2(9, 15), pos + Vector2(0, 14)]), CONTORNO)
			draw_colored_polygon(PackedVector2Array([pos + Vector2(5, 1), pos + Vector2(10, 2), pos + Vector2(8, 13), pos + Vector2(2, 12)]), AZUL)
			draw_line(pos + Vector2(5, 2), pos + Vector2(9, 3), MARFIM, 1.0)
		Reserva.CARTUCHO:
			draw_rect(Rect2(pos + Vector2(2, -1), Vector2(9, 16)), CONTORNO)
			draw_rect(Rect2(pos + Vector2(4, 1), Vector2(5, 10)), VERMELHO)
			draw_rect(Rect2(pos + Vector2(3, 11), Vector2(7, 2)), MARFIM)
		Reserva.CARGA:
			draw_rect(Rect2(pos + Vector2(2, 1), Vector2(10, 13)), CONTORNO)
			draw_rect(Rect2(pos + Vector2(5, -1), Vector2(4, 3)), CONTORNO)
			draw_rect(Rect2(pos + Vector2(4, 3), Vector2(6, 9)), VERDE)


func _texto(texto: String, pos: Vector2, tamanho: int) -> void:
	draw_string_outline(_fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 3, CONTORNO)
	draw_string(_fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, MARFIM)
