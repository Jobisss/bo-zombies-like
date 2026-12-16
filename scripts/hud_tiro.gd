class_name HudTiro
extends "res://scripts/hud_combate.gd"
## HUD compacto com imagem e nome da arma, munição, mira e feedback de acerto.

const BRANCO := Color(1, 1, 1, 0.95)
const AMARELO := Color("#F7D154")
const VERMELHO := Color("#E8505B")
const MARFIM := Color("#FFF0CF")
const AZUL := Color("#8DC9F2")
const VERDE := Color("#B4E88F")
const TAMANHO_ICONE := Vector2(70, 27)
const SEM_MUNICAO := Color("#FF8E97")
const ICONES := {
	"pistola": preload("res://dados/hud/pistola.png"),
	"smg": preload("res://dados/hud/smg.png"),
	"lutogun": preload("res://dados/hud/lutogun.png"),
	"biatrix": preload("res://dados/hud/biatrix.png"),
	"escopta": preload("res://dados/hud/escopta.png"),
	"pingpong": preload("res://dados/hud/pingpong.png"),
	"katana": preload("res://dados/hud/katana.png"),
}
## Adesivos das Ping & Pong (cor de cada pistola) e da katana.
const MENTA := Color("#74D4AA")
const LILAS := Color("#C8A2EA")
const TINTA := Color("#2A1B2E")

enum Reserva { PENTE, CARTUCHO, CARGA }

var atirador: Atirador
var _marca_t := 0.0
var _marca_cor := BRANCO
var _marca_grande := false


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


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
	if atirador.arma()["id"] == "escopta":
		_desenhar_mira_escopeta(c, abre)
	elif atirador.corpo_a_corpo():
		_desenhar_mira_katana(c)
	else:
		_desenhar_mira_padrao(c, abre)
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


func _desenhar_mira_padrao(c: Vector2, abertura: float) -> void:
	draw_rect(Rect2(c - Vector2(2, 2), Vector2(5, 5)), CONTORNO)
	draw_rect(Rect2(c - Vector2(1, 1), Vector2(3, 3)), MARFIM)
	var alfa := 1.0 - smoothstep(0.4, 0.9, atirador.mira_t)
	if alfa <= 0.01:
		return
	var gap := clampf(roundf(abertura * 0.54), 5.0, 14.0)
	for lado: float in [-1.0, 1.0]:
		var a := c + Vector2(lado * gap, 0)
		var b := c + Vector2(lado * (gap + 6.0), 0)
		draw_line(a, b, Color(CONTORNO, alfa), 4.0)
		draw_line(a, b, Color(MARFIM, alfa), 2.0)


func _desenhar_mira_escopeta(c: Vector2, abertura: float) -> void:
	var mira := atirador.mira_t
	var gap := clampf(abertura * lerpf(0.5, 0.30, mira), 8.0, 32.0)
	var altura := clampf(gap * 0.6, 8.0, 14.0)
	var curva := altura * 0.42
	var alfa := lerpf(1.0, 0.7, mira)
	for lado: float in [-1.0, 1.0]:
		var arco := PackedVector2Array()
		for i in range(-4, 5):
			var t := float(i) / 4.0
			arco.append(c + Vector2(lado * (gap - curva * t * t), t * altura))
		draw_polyline(arco, Color(CONTORNO, alfa), 4.0, true)
		draw_polyline(arco, Color(MARFIM, alfa), 2.0, true)


## Katana: pontinho e um arco que enche enquanto carrega o golpe.
func _desenhar_mira_katana(c: Vector2) -> void:
	draw_rect(Rect2(c - Vector2(2, 2), Vector2(5, 5)), CONTORNO)
	draw_rect(Rect2(c - Vector2(1, 1), Vector2(3, 3)), MARFIM)
	var k := atirador.progresso_carga()
	if k <= 0.0:
		return
	var cor := MENTA if k >= 1.0 else MARFIM
	var fim := -PI * 0.5 + TAU * k
	draw_arc(c, 15.0, -PI * 0.5, fim, 32, CONTORNO, 5.0, true)
	draw_arc(c, 15.0, -PI * 0.5, fim, 32, cor, 2.5, true)


## Adesivo inclinado (estilo HQ): fundo colorido, borda de nanquim, título pequeno e número.
func _adesivo(centro: Vector2, tam: Vector2, giro: float, fundo: Color, titulo: String, valor: String, cor_valor := TINTA) -> void:
	draw_set_transform(centro, giro)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = fundo
	caixa.border_color = CONTORNO
	caixa.set_border_width_all(3)
	caixa.set_corner_radius_all(9)
	caixa.shadow_color = Color(0, 0, 0, 0.35)
	caixa.shadow_offset = Vector2(2, 3)
	caixa.shadow_size = 1
	draw_style_box(caixa, Rect2(-tam * 0.5, tam))
	# brilhinho de adesivo no canto
	draw_line(Vector2(-tam.x * 0.5 + 8, -tam.y * 0.5 + 5), Vector2(-tam.x * 0.5 + 18, -tam.y * 0.5 + 5), Color(1, 1, 1, 0.55), 2.0)
	draw_string(_fonte, Vector2(-tam.x * 0.5 + 8, 5), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, TINTA)
	var w := _largura_texto(valor, 22)
	draw_string(_fonte, Vector2(tam.x * 0.5 - 8 - w, 8), valor, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, cor_valor)
	draw_set_transform(Vector2.ZERO, 0.0)


## Ping & Pong: um adesivo por pistola, na cor dela; o da vez fica maior.
func _desenhar_pingpong(arma: Dictionary) -> void:
	var base := (size - Vector2(MARGEM, MARGEM)).round()
	var balas := atirador.balas_pingpong()
	var vez := atirador.mao_da_vez()
	var tam := Vector2(84, 32)
	# Pong (esquerda) e Ping (direita), como nas mãos
	var lugares := [base + Vector2(-tam.x * 0.5, -18), base + Vector2(-tam.x * 1.5 - 8, -18)]
	var cores := [MENTA, LILAS]
	var titulos := ["PING", "PONG"]
	for i in [1, 0]:
		var b: int = balas[i]
		var fundo: Color = cores[i] if b > 0 else Color(cores[i], 1.0).darkened(0.45)
		var t := tam * (1.08 if i == vez and not atirador.recarregando else 1.0)
		_adesivo(lugares[i], t, (0.05 if i == 0 else -0.06), fundo, titulos[i], str(b), TINTA if b > 0 else VERMELHO)
	var reserva := "∞" if atirador.infinita() else "×%d" % atirador.reserva()
	var x_res := base.x - tam.x * 2.0 - 20.0 - _largura_texto(reserva, 16)
	_texto(reserva, Vector2(x_res, base.y - 12), 16, SECUNDARIO)
	var nome: String = arma["nome"]
	var pos_nome := base - Vector2(_largura_texto(nome, 15), 46)
	_texto(nome, pos_nome, 15)
	var icone: Texture2D = ICONES.get(arma["id"])
	if icone:
		draw_texture_rect(icone, Rect2(pos_nome - Vector2(TAMANHO_ICONE.x + 8, 20), TAMANHO_ICONE), false)
	var status := ""
	var cor := AMARELO
	if atirador.recarregando:
		status = "Recarregando"
		cor = AZUL
	elif atirador.pente() == 0:
		status = "R para recarregar" if atirador.infinita() or atirador.reserva() > 0 else "Sem munição"
		cor = AMARELO if status != "Sem munição" else SEM_MUNICAO
	if not status.is_empty():
		var pos_status := base - Vector2(_largura_texto(status, 13), -9)
		_texto(status, pos_status, 13, cor)
		if atirador.recarregando:
			var r := Rect2(pos_status - Vector2(57, 8), Vector2(48, 3))
			_trilho(r)
			draw_rect(Rect2(r.position, Vector2(r.size.x * atirador.progresso_recarga(), r.size.y)), cor)


## Katana: nome, ícone e a dica/barra do golpe carregado.
func _desenhar_katana(arma: Dictionary) -> void:
	var base := (size - Vector2(MARGEM, MARGEM)).round()
	var nome: String = arma["nome"]
	var pos_nome := base - Vector2(_largura_texto(nome, 15), 30)
	_texto(nome, pos_nome, 15)
	var icone: Texture2D = ICONES.get(arma["id"])
	if icone:
		draw_texture_rect(icone, Rect2(pos_nome - Vector2(TAMANHO_ICONE.x + 8, 20), TAMANHO_ICONE), false)
	var k := atirador.progresso_carga()
	var texto := "Clique: varrida  ·  Segure: golpe carregado"
	var cor := SECUNDARIO
	if k >= 1.0:
		texto = "Solte: golpe carregado!"
		cor = MENTA
	elif k > 0.0:
		texto = "Carregando..."
		cor = MARFIM
	var pos := base - Vector2(_largura_texto(texto, 13), 6)
	_texto(texto, pos, 13, cor)
	if k > 0.0:
		var r := Rect2(pos - Vector2(57, 8), Vector2(48, 3))
		_trilho(r)
		draw_rect(Rect2(r.position, Vector2(r.size.x * k, r.size.y)), cor)


func _desenhar_arma() -> void:
	var arma := atirador.arma()
	if arma["id"] == "pingpong":
		_desenhar_pingpong(arma)
		return
	if atirador.corpo_a_corpo():
		_desenhar_katana(arma)
		return
	var capacidade := maxi(1, int(arma["pente"]))
	var pente := atirador.pente()
	var tipo := _tipo_reserva(arma)
	var reserva := _texto_reserva(tipo, capacidade)
	var base := (size - Vector2(MARGEM, MARGEM)).round()

	var x_reserva := base.x - _largura_texto(reserva, 16)
	_texto(reserva, Vector2(x_reserva, base.y - 12), 16, SECUNDARIO)
	_desenhar_reserva(tipo, Vector2(x_reserva - 18, base.y - 26))

	var maximo := "/ %d" % capacidade
	var x_maximo := x_reserva - 26 - _largura_texto(maximo, 16)
	_texto(maximo, Vector2(x_maximo, base.y - 12), 16, SECUNDARIO)
	var atual := str(pente)
	var cor := AZUL
	var status := ""
	if atirador.recarregando:
		status = "Recarregando"
	elif pente == 0:
		if atirador.infinita() or atirador.reserva() > 0:
			cor = AMARELO
			status = "R para recarregar"
		else:
			cor = SEM_MUNICAO
			status = "Sem munição"
	var x_atual := x_maximo - 5 - _largura_texto(atual, 28)
	_texto(atual, Vector2(x_atual, base.y - 12), 28, cor if pente == 0 else BRANCO_HUD)

	var nome: String = arma["nome"]
	var pos_nome := base - Vector2(_largura_texto(nome, 15), 42)
	_texto(nome, pos_nome, 15)
	var icone: Texture2D = ICONES.get(arma["id"])
	if icone:
		var pos_icone := pos_nome - Vector2(TAMANHO_ICONE.x + 8, 20)
		draw_texture_rect(icone, Rect2(pos_icone, TAMANHO_ICONE), false)

	if not status.is_empty():
		var pos_status := base - Vector2(_largura_texto(status, 13), -5)
		_texto(status, pos_status, 13, cor)
		if atirador.recarregando:
			var r := Rect2(pos_status - Vector2(57, 8), Vector2(48, 3))
			_trilho(r)
			var progresso := atirador.progresso_recarga()
			draw_rect(Rect2(r.position, Vector2(r.size.x * progresso, r.size.y)), cor)


func _tipo_reserva(arma: Dictionary) -> Reserva:
	if arma["id"] == "biatrix":
		return Reserva.CARGA
	if arma["id"] == "escopta" or arma["por_cartucho"]:
		return Reserva.CARTUCHO
	return Reserva.PENTE


func _texto_reserva(tipo: Reserva, capacidade: int) -> String:
	if atirador.infinita():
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

