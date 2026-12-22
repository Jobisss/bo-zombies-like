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
	"grampeador": preload("res://dados/hud/grampeador.png"),
}
## Adesivos das Ping & Pong (cor de cada pistola) e da katana.
const MENTA := Color("#74D4AA")
const LILAS := Color("#C8A2EA")

enum Reserva { PENTE, CARTUCHO, CARGA, GRAMPOS }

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
	_atualizar_pop(delta)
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
	var larg_res := maxf(64.0, _largura_texto(reserva, 22) + 40.0)
	var c_res := base + Vector2(-tam.x * 2.0 - 18.0 - larg_res * 0.5, -18)
	_adesivo(c_res, Vector2(larg_res, 28), 0.05, MARFIM, "", reserva)
	_desenhar_reserva(Reserva.PENTE, c_res + Vector2(-larg_res * 0.5 + 8, -8))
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


## Adesivo de cada arma (mesma ideia das Ping & Pong, adaptada a cada uma): cor da arma,
## apelido, e uma fita embaixo que mostra o pente do jeito da arma.
const TEMAS := {
	"pistola": {"fundo": Color("#9ED9B0"), "titulo": "RD", "fita": "balas", "giro": -0.05},
	"smg": {"fundo": Color("#8DB8F2"), "titulo": "METRA", "fita": "risquinhos", "giro": 0.04},
	"lutogun": {"fundo": Color("#CDBFE0"), "titulo": "LUTO", "fita": "risquinhos", "giro": -0.04},
	"biatrix": {"fundo": Color("#B4E88F"), "titulo": "BIA", "fita": "bateria", "giro": 0.05},
	"escopta": {"fundo": Color("#F59A9E"), "titulo": "PT", "fita": "cartuchos", "giro": -0.06},
	"katana": {"fundo": Color("#A9B0F2"), "titulo": "FIBRA", "fita": "carga", "giro": 0.05},
	"grampeador": {"fundo": Color("#A6CCF4"), "titulo": "TCHAC", "fita": "grampos", "giro": -0.05},
	"mouse_bumerangue": {"fundo": Color("#C59BE8"), "titulo": "CLIQUE", "giro": -0.05},
}
const TEMA_PADRAO := {"fundo": Color("#F4E4C1"), "titulo": "", "fita": "risquinhos", "giro": 0.0}
const LATAO := Color("#E9C47E")

var _pop := 0.0
var _pente_antes := -1
var _arma_antes := ""


## Pulinho do adesivo quando o número muda (tiro, recarga, troca de arma).
func _atualizar_pop(delta: float) -> void:
	_pop = maxf(_pop - delta * 6.0, 0.0)
	var id: String = atirador.arma()["id"]
	var p := atirador.pente()
	if id == "pingpong":
		var b := atirador.balas_pingpong()
		p = b[0] * 1000 + b[1]
	elif id == Atirador.ID_MOUSE:
		p = int(atirador.mouse_na_mao())
	if p != _pente_antes or id != _arma_antes:
		_pop = 1.0
	_pente_antes = p
	_arma_antes = id


## Katana: adesivo violeta com a gota de sangue (some conforme a lâmina se limpa) e a fita de carga.
func _desenhar_katana(arma: Dictionary) -> void:
	var tema: Dictionary = TEMAS["katana"]
	var base := (size - Vector2(MARGEM, MARGEM)).round()
	var k := atirador.progresso_carga()
	var fundo: Color = tema["fundo"]
	if k >= 1.0:
		fundo = MENTA
	var centro := base + Vector2(-52, -22)
	var giro: float = tema["giro"] + (sin(Time.get_ticks_msec() * 0.03) * 0.04 if k >= 1.0 else 0.0)
	_adesivo(centro, Vector2(96, 36) * (1.0 + 0.1 * k), giro, fundo, tema["titulo"], "")
	# gota de sangue no adesivo: cheia logo depois do corte, some com a lâmina limpa
	var suj := clampf(atirador.sujeira_katana, 0.0, 1.0)
	draw_set_transform(centro, giro)
	var g := Vector2(26, 2)
	draw_colored_polygon(PackedVector2Array([g + Vector2(0, -13), g + Vector2(-8, 0), g + Vector2(8, 0)]), TINTA)
	draw_circle(g + Vector2(0, 2), 9.0, TINTA)
	var vermelho := Color(MARFIM).lerp(VERMELHO, suj)
	draw_colored_polygon(PackedVector2Array([g + Vector2(0, -10), g + Vector2(-6, 0), g + Vector2(6, 0)]), vermelho)
	draw_circle(g + Vector2(0, 2), 6.5, vermelho)
	draw_circle(g + Vector2(-2, 0), 1.8, Color(1, 1, 1, 0.6 * suj))
	draw_set_transform(Vector2.ZERO, 0.0)
	# fita: carregando = carga do dash; senão, o combo (5 cortes = golpe forte)
	var combo := float(atirador.combo_katana) / float(Atirador.KATANA_COMBO)
	if k > 0.0:
		_fita(base + Vector2(-86, -52), 156.0, -0.03, tema["fundo"], "carga", k, 1)
	else:
		var proximo_forte := atirador.combo_katana == Atirador.KATANA_COMBO - 1
		_fita(base + Vector2(-86, -52), 156.0, -0.03, MENTA if proximo_forte else tema["fundo"], "carga", combo, 1)
	_nome_e_icone(arma, base, 72)
	var texto := "Clique: corte (5º = forte)  ·  Segure: dash"
	var cor := SECUNDARIO
	if atirador.dash_recarga > 0.0:
		texto = "Dash em %.1f s" % atirador.dash_recarga
	if k >= 1.0:
		texto = "Solte: dash!"
		cor = MENTA
	elif k > 0.0:
		texto = "Carregando o dash..." if atirador.dash_recarga <= 0.0 else "Dash recarregando..."
		cor = MARFIM
	elif atirador.combo_katana == Atirador.KATANA_COMBO - 1:
		texto = "Próximo corte: golpe forte!"
		cor = MENTA
	_texto(texto, base - Vector2(_largura_texto(texto, 13), -9), 13, cor)


func _nome_e_icone(arma: Dictionary, base: Vector2, altura: float) -> void:
	var nome: String = arma["nome"]
	var pos_nome := base - Vector2(_largura_texto(nome, 15), altura)
	_texto(nome, pos_nome, 15)
	var icone: Texture2D = ICONES.get(arma["id"])
	if icone:
		draw_texture_rect(icone, Rect2(pos_nome - Vector2(TAMANHO_ICONE.x + 8, 20), TAMANHO_ICONE), false)


## Fita de detalhe embaixo do adesivo, no jeito de cada arma.
func _fita(centro: Vector2, largura: float, giro: float, fundo: Color, tipo: String, cheio: float, total: int) -> void:
	draw_set_transform(centro, giro)
	var alto := 18.0
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = fundo.lightened(0.45)
	caixa.border_color = CONTORNO
	caixa.set_border_width_all(2)
	caixa.set_corner_radius_all(5)
	draw_style_box(caixa, Rect2(Vector2(-largura, -alto) * 0.5, Vector2(largura, alto)))
	var x0 := -largura * 0.5 + 7.0
	var util := largura - 14.0
	var vazio := Color(TINTA, 0.25)
	var escuro := fundo.darkened(0.5)
	match tipo:
		"balas":
			var passo := util / total
			for i in total:
				var x := x0 + passo * (i + 0.5)
				var tem := i < int(cheio)
				var w := minf(passo * 0.5, 8.0)
				if tem:
					draw_rect(Rect2(Vector2(x - w * 0.5 - 1.5, -5), Vector2(w + 3, 12)), TINTA)
					draw_circle(Vector2(x, -5), w * 0.5 + 1.5, TINTA)
				draw_rect(Rect2(Vector2(x - w * 0.5, -4), Vector2(w, 10)), LATAO if tem else vazio)
				draw_circle(Vector2(x, -4), w * 0.5, Color("#C98B52") if tem else vazio)
		"risquinhos":
			var passo := util / total
			for i in total:
				var x := x0 + passo * (i + 0.5)
				var tem := i < int(cheio)
				draw_line(Vector2(x, -5), Vector2(x, 5), escuro if tem else vazio, maxf(passo * 0.55, 1.5))
		"cartuchos":
			var passo := util / total
			for i in total:
				var x := x0 + passo * (i + 0.5)
				var tem := i < int(cheio)
				var w := minf(passo * 0.6, 11.0)
				draw_rect(Rect2(Vector2(x - w * 0.5, -6), Vector2(w, 9)), VERMELHO if tem else vazio)
				draw_rect(Rect2(Vector2(x - w * 0.5, 3), Vector2(w, 3)), LATAO if tem else vazio)
				if tem:
					draw_line(Vector2(x - w * 0.5 + 2, -4), Vector2(x - w * 0.5 + 2, 1), Color(1, 1, 1, 0.5), 1.5)
		"grampos":
			# barra de grampos (como no adesivo da arte): uma fileira de "U" prateados que somem
			# de um em um; o lado vazio fica só com o trilho
			draw_rect(Rect2(Vector2(x0 - 2, 3), Vector2(util + 4, 3)), Color(TINTA, 0.35))
			var passo := util / total
			for i in total:
				var x := x0 + passo * (i + 0.5)
				var tem := i < int(cheio)
				var w := maxf(passo * 0.62, 1.0)
				if tem:
					draw_rect(Rect2(Vector2(x - w * 0.5, -6), Vector2(w, 11)), Color("#C9CED8"))
					draw_line(Vector2(x - w * 0.5, -6), Vector2(x - w * 0.5, 5), Color(TINTA, 0.6), 1.0)
				else:
					draw_rect(Rect2(Vector2(x - w * 0.5, 2), Vector2(w, 3)), vazio)
		"bateria", "carga":
			# 5 células acendendo; a ponta de bateria fica do lado direito
			if tipo == "bateria":
				draw_rect(Rect2(Vector2(largura * 0.5 - 1, -4), Vector2(4, 8)), CONTORNO)
			var cor := VERDE if tipo == "bateria" else (MENTA if cheio >= 1.0 else LILAS)
			for i in 5:
				var x := x0 + util / 5.0 * i
				var r := Rect2(Vector2(x + 1, -5), Vector2(util / 5.0 - 3, 10))
				var f := clampf(cheio * 5.0 - i, 0.0, 1.0)
				draw_rect(r, vazio)
				if f > 0.0:
					draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), cor)
	draw_set_transform(Vector2.ZERO, 0.0)


func _desenhar_arma() -> void:
	var arma := atirador.arma()
	if arma["id"] == "pingpong":
		_desenhar_pingpong(arma)
		return
	if atirador.corpo_a_corpo():
		_desenhar_katana(arma)
		return
	if arma["id"] == Atirador.ID_MOUSE:
		_desenhar_mouse(arma)
		return
	var tema: Dictionary = TEMAS.get(arma["id"], TEMA_PADRAO)
	var capacidade := maxi(1, int(arma["pente"]))
	var pente := atirador.pente()
	var tipo := _tipo_reserva(arma)
	var base := (size - Vector2(MARGEM, MARGEM)).round()
	var status := ""
	var cor_status := AZUL
	if atirador.recarregando:
		status = "Recarregando"
	elif pente == 0:
		if atirador.infinita() or atirador.reserva() > 0:
			cor_status = AMARELO
			status = "R para recarregar"
		else:
			cor_status = SEM_MUNICAO
			status = "Sem munição"

	# adesivo principal: cor da arma, apelido e o pente; vazio = escurece e treme
	var fundo: Color = tema["fundo"]
	var giro: float = tema["giro"]
	if pente == 0 and not atirador.recarregando:
		fundo = fundo.darkened(0.45)
		giro += sin(Time.get_ticks_msec() * 0.025) * 0.05
	var tam := Vector2(96, 36) * (1.0 + 0.1 * _pop)
	_adesivo(base + Vector2(-52, -22), tam, giro, fundo, tema["titulo"], str(pente), TINTA if pente > 0 else VERMELHO)
	# reserva num adesivo creme menor, com o símbolo da munição
	var reserva := _texto_reserva(tipo, capacidade)
	var larg_res := maxf(64.0, _largura_texto(reserva, 22) + 40.0)
	var c_res := base + Vector2(-108 - larg_res * 0.5, -20)
	_adesivo(c_res, Vector2(larg_res, 28), -giro * 0.8, MARFIM, "", reserva)
	_desenhar_reserva(tipo, c_res + Vector2(-larg_res * 0.5 + 8, -8))
	# fita: o pente do jeito da arma (balas, risquinhos, cartuchos, bateria)
	var cheio := float(pente)
	if tema["fita"] == "bateria":
		cheio = 1.0 if pente > 0 else (atirador.progresso_recarga() if atirador.recarregando else 0.0)
	_fita(base + Vector2(-86, -52), 156.0, -giro * 0.6, tema["fundo"], tema["fita"], cheio, capacidade)
	_nome_e_icone(arma, base, 72)

	if not status.is_empty():
		var pos_status := base - Vector2(_largura_texto(status, 13), -9)
		_texto(status, pos_status, 13, cor_status)
		if atirador.recarregando:
			var r := Rect2(pos_status - Vector2(57, 8), Vector2(48, 3))
			_trilho(r)
			draw_rect(Rect2(r.position, Vector2(r.size.x * atirador.progresso_recarga(), r.size.y)), cor_status)


func _desenhar_mouse(arma: Dictionary) -> void:
	var tema: Dictionary = TEMAS[Atirador.ID_MOUSE]
	var base := (size - Vector2(MARGEM, MARGEM)).round()
	var na_mao := atirador.mouse_na_mao()
	var fundo: Color = tema["fundo"]
	_caixa_adesivo(base + Vector2(-63, -22), Vector2(118, 36) * (1.0 + 0.08 * _pop), tema["giro"], fundo)
	var titulo: String = tema["titulo"]
	draw_string(_fonte, base + Vector2(-63 - _largura_texto(titulo, 17) * 0.5, -16),
		titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, TINTA)
	var c := base + Vector2(-63, -52)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = fundo.lightened(0.45)
	caixa.border_color = CONTORNO
	caixa.set_border_width_all(2)
	caixa.set_corner_radius_all(5)
	draw_style_box(caixa, Rect2(c - Vector2(58, 10), Vector2(116, 20)))
	var icon := c - Vector2(43, 0)
	draw_circle(icon, 6.5, CONTORNO, true, -1.0, true)
	draw_circle(icon, 5.0, fundo, true, -1.0, true)
	draw_line(icon - Vector2(0, 5), icon - Vector2(0, 1), MENTA, 2.0, true)
	if na_mao:
		draw_polyline(PackedVector2Array([icon + Vector2(-7, 3), icon + Vector2(-5, 7),
			icon + Vector2(6, 7), icon + Vector2(9, 3)]), CONTORNO, 1.5, true)
	else:
		var ponta := icon + Vector2(13, -3)
		draw_arc(icon + Vector2(8, 2), 7.0, -1.7, 0.85, 10, CONTORNO, 1.5, true)
		draw_colored_polygon(PackedVector2Array([ponta, ponta + Vector2(3, 5), ponta + Vector2(-4, 3)]), CONTORNO)
	draw_string(_fonte, c + Vector2(-17, 5), "Na mão" if na_mao else "Em voo",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, TINTA)
	_nome_e_icone(arma, base, 72)


func _tipo_reserva(arma: Dictionary) -> Reserva:
	if arma["id"] == "grampeador":
		return Reserva.GRAMPOS
	if arma["id"] == "biatrix":
		return Reserva.CARGA
	if arma["id"] == "escopta" or arma["por_cartucho"]:
		return Reserva.CARTUCHO
	return Reserva.PENTE


func _texto_reserva(tipo: Reserva, capacidade: int) -> String:
	if atirador.infinita():
		return "∞"
	var balas := atirador.reserva()
	if tipo != Reserva.PENTE and tipo != Reserva.GRAMPOS:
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
		Reserva.GRAMPOS:
			# barrinha de grampos em pé, com o "U" na ponta
			draw_rect(Rect2(pos + Vector2(1, 2), Vector2(12, 12)), CONTORNO)
			draw_rect(Rect2(pos + Vector2(3, 4), Vector2(8, 8)), Color("#C9CED8"))
			for k in 3:
				draw_line(pos + Vector2(4 + k * 2.5, 4), pos + Vector2(4 + k * 2.5, 12), Color(TINTA, 0.5), 1.0)
		Reserva.CARGA:
			draw_rect(Rect2(pos + Vector2(2, 1), Vector2(10, 13)), CONTORNO)
			draw_rect(Rect2(pos + Vector2(5, -1), Vector2(4, 3)), CONTORNO)
			draw_rect(Rect2(pos + Vector2(4, 3), Vector2(6, 9)), VERDE)

