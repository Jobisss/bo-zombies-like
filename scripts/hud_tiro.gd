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
## Armas que trocam de modelo no 2º turbo trocam também o ícone e o adesivo (TEMAS_TURBO).
const ICONES_TURBO := {
	"pistola": preload("res://dados/hud/pistola_ouro.png"),
	"smg": preload("res://dados/hud/metralhaping_turbo.png"),
	"lutogun": preload("res://dados/hud/lutogun_turbo.png"),
	"katana": preload("res://dados/hud/katana_turbo.png"),
	"biatrix": preload("res://dados/hud/biatrix_turbo.png"),
	"escopta": preload("res://dados/hud/escopta_turbo.png"),
	"pingpong": preload("res://dados/hud/pingpong_turbo.png"),
	"lanca_chamas": preload("res://dados/hud/lanca_chamas_turbo.png"),
	"cafeteira": preload("res://dados/hud/cafeteira_turbo.png"),
	"mouse_bumerangue": preload("res://dados/hud/mouse_bumerangue_turbo.png"),
	"latencia_zero": preload("res://dados/hud/latencia_zero_turbo.png"),
	"fibra_laser": preload("res://dados/hud/fibra_laser_turbo.png"),
}
const ICONES := {
	"pistola": preload("res://dados/hud/pistola.png"),
	"smg": preload("res://dados/hud/smg.png"),
	"lutogun": preload("res://dados/hud/lutogun.png"),
	"biatrix": preload("res://dados/hud/biatrix.png"),
	"escopta": preload("res://dados/hud/escopta.png"),
	"pingpong": preload("res://dados/hud/pingpong.png"),
	"katana": preload("res://dados/hud/katana.png"),
	"lanca_chamas": preload("res://dados/hud/lanca_chamas.png"),
	"cafeteira": preload("res://dados/hud/cafeteira.png"),
	"mouse_bumerangue": preload("res://dados/hud/mouse_bumerangue.png"),
	"latencia_zero": preload("res://dados/hud/latencia_zero.png"),
	"fibra_laser": preload("res://dados/hud/fibra_laser.png"),
}
## Adesivos das Ping & Pong (cor de cada pistola) e da katana.
const MENTA := Color("#74D4AA")
const LILAS := Color("#C8A2EA")
const RAIO_LUNETA := 0.372

enum Reserva { PENTE, CARTUCHO, CARGA, CAFE, TANQUE }

var atirador: Atirador
var _marca_t := 0.0
var _marca_cor := BRANCO
var _marca_grande := false
var _prioridade := 0
var _sequencia := 0
var _janela := 0.0
const JANELA_ABATES := 2.4
var _mascara_latencia: ColorRect


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mascara_latencia = ColorRect.new()
	_mascara_latencia.name = "MascaraLatencia"
	_mascara_latencia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mascara_latencia.show_behind_parent = true
	var sombreado := Shader.new()
	sombreado.code = """shader_type canvas_item;
render_mode unshaded;
uniform float opacidade = 0.0;
uniform float raio = 0.372;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float fora = smoothstep(raio - 0.004, raio + 0.007, length(p));
	COLOR = vec4(0.075, 0.052, 0.101, fora * opacidade * 0.97);
}
"""
	var material_mira := ShaderMaterial.new()
	material_mira.shader = sombreado
	material_mira.set_shader_parameter("raio", RAIO_LUNETA)
	_mascara_latencia.material = material_mira
	add_child(_mascara_latencia)
	_mascara_latencia.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mascara_latencia.hide()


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
	_janela = 0.0
	_sequencia = 0
	visible = false


func _ao_acertar(tipo: String, _dano: int) -> void:
	var prioridade := 3 if tipo == "morte" else (2 if tipo == "cabeca" else 1)
	if tipo == "morte":
		_sequencia += 1
		_janela = JANELA_ABATES
	# Um disparo pode atravessar vários alvos. Preserve a melhor confirmação.
	if _marca_t > 0.0 and prioridade < _prioridade:
		return
	_prioridade = prioridade
	_marca_t = 0.22 if tipo == "morte" else 0.16
	_marca_grande = tipo == "morte"
	_marca_cor = VERMELHO if tipo == "morte" else (AMARELO if tipo == "cabeca" else BRANCO)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_instance_valid(atirador):
		return
	_marca_t = maxf(_marca_t - delta, 0.0)
	_janela = maxf(_janela - delta, 0.0)
	if _janela <= 0.0:
		_sequencia = 0
	var opacidade := _alfa_luneta()
	_mascara_latencia.visible = opacidade > 0.0
	if _mascara_latencia.visible:
		(_mascara_latencia.material as ShaderMaterial).set_shader_parameter("opacidade", opacidade)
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
	elif _alfa_luneta() > 0.0:
		_desenhar_luneta_latencia(c, _alfa_luneta())
	elif atirador.arma()["id"] == "katana":
		_desenhar_mira_katana(c)
	else:
		_desenhar_mira_padrao(c, abre)
	if _marca_t > 0.0:
		var t := 9.0 if not _marca_grande else 14.0
		var pulso := pow(_marca_t / (0.22 if _marca_grande else 0.16), 3.0)
		var i := 5.0 + pulso * (9.0 if _marca_grande else 5.0)
		var cor := _marca_cor
		cor.a = clampf(_marca_t / 0.1, 0.0, 1.0)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var dn: Vector2 = d.normalized()
			draw_line(c + dn * i, c + dn * (i + t), Color(0, 0, 0, cor.a * 0.6), 5.0)
			draw_line(c + dn * i, c + dn * (i + t), cor, 2.5)
	if _sequencia >= 2:
		var alfa := smoothstep(0.0, 0.35, _janela)
		var texto := "%d EM SÉRIE" % _sequencia
		var w := _largura_texto(texto, 15) + 22.0
		var centro := _lugar_serie(w)
		var pop := 1.0 + 0.17 * smoothstep(JANELA_ABATES - 0.16, JANELA_ABATES, _janela)
		draw_set_transform(centro, -0.055, Vector2.ONE * pop)
		draw_rect(Rect2(-w * 0.5, -13, w, 26), Color(CONTORNO, alfa))
		draw_rect(Rect2(-w * 0.5 + 2, -11, w - 4, 22), Color(AMARELO, alfa))
		draw_rect(Rect2(-w * 0.5 + 2, 9, (w - 4) * _janela / JANELA_ABATES, 2), Color(VERMELHO, alfa))
		draw_string(_fonte, Vector2(-w * 0.5 + 11, 5), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(TINTA, alfa))
		draw_set_transform(Vector2.ZERO, 0.0)
	_desenhar_arma()
	_desenhar_especial()
	_desenhar_cafeina()
	if atirador.tem_drone:
		_desenhar_drone((size - Vector2(MARGEM, MARGEM)).round() - Vector2(0, 126))


## Centro da fita "EM SÉRIE": canto de baixo à direita, em cima da pilha da arma (especial e drone),
## para não tampar a mira nem os pontos do acerto.
func _lugar_serie(larg: float) -> Vector2:
	var sobe := 114.0
	if atirador.tem_drone:
		sobe = 210.0
	elif atirador.especiais.tem(atirador.arma()):
		sobe = 148.0
	return (size - Vector2(MARGEM + larg * 0.5, MARGEM + sobe)).round()


func _alfa_luneta() -> float:
	if atirador.arma()["id"] != Atirador.ID_LATENCIA:
		return 0.0
	return smoothstep(0.28, 0.91, atirador.mira_t)


func _desenhar_luneta_latencia(c: Vector2, alfa: float) -> void:
	var r := size.y * RAIO_LUNETA
	var espiao := atirador.ve_atraves()
	var detalhe := Color("#5FF7DC") if espiao else LILAS
	# aro: contorno grosso, lilás no meio e um fio claro por dentro
	draw_arc(c, r + 5.0, 0.0, TAU, 96, Color(CONTORNO, alfa), 24.0, true)
	draw_arc(c, r + 6.0, 0.0, TAU, 96, Color(LILAS.darkened(0.18), alfa), 14.0, true)
	draw_arc(c, r + 9.0, PI * 1.08, PI * 1.62, 48, Color(LILAS.lightened(0.45), alfa), 4.0, true)
	draw_arc(c, r - 9.0, 0.0, TAU, 96, Color(detalhe, 0.55 * alfa), 1.5, true)
	if espiao:  # ponteiro do radar correndo na beirada, com rastro
		var giro := Time.get_ticks_msec() * 0.0022
		for i in 5:
			draw_arc(c, r - 9.0, giro - 0.16 * (i + 1), giro - 0.16 * i, 6, Color(detalhe, alfa * (1.0 - i * 0.19)), 5.0, true)
	for eixo in [Vector2.RIGHT, Vector2.DOWN]:
		for sentido in [-1.0, 1.0]:
			var d: Vector2 = eixo * sentido
			var comeco := c + d * (r * 0.28)
			var fim := c + d * 9.0
			draw_line(comeco, fim, Color(CONTORNO, alfa), 4.0, true)
			draw_line(comeco, fim, Color(MARFIM, 0.92 * alfa), 1.75, true)
			for graduacao: float in [0.38, 0.53, 0.68]:
				var meio := c + d * r * graduacao
				var lado := Vector2(-d.y, d.x) * 5.0
				draw_line(meio - lado, meio + lado, Color(detalhe, alfa), 2.0, true)
	draw_circle(c, 2.6, Color(CONTORNO, alfa))
	draw_circle(c, 1.3, Color(MENTA, alfa))
	# o ping do visor: estoura no tiro e volta a zero quando dá para atirar de novo
	var ping := atirador.ping_latencia()
	var texto := "%d ms" % ping
	var pulso := 0.74 + 0.26 * sin(Time.get_ticks_msec() * 0.006) if ping == 0 else 1.0
	_texto(texto, c + Vector2(-_largura_texto(texto, 24) * 0.5, r * 0.76), 24, Color(MARFIM if ping == 0 else AMARELO, alfa * pulso))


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
	var gap := clampf(abertura * lerpf(0.6, 0.42, mira), 8.0, 90.0)
	var altura := clampf(gap * 0.5, 8.0, 26.0)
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
	var cores := [MENTA, LILAS] if not Turbo.no_maximo(arma) else [Color("#5CF2D0"), Color("#C79BFF")]  # a energia do núcleo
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
	var icone: Texture2D = _do_turbo(arma, ICONES_TURBO, ICONES.get(arma["id"]))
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
const TEMAS_TURBO := {
	"pistola": {"fundo": Color("#F7C948"), "titulo": "RD", "fita": "balas", "giro": -0.05},
	"smg": {"fundo": Color("#5B9BFF"), "titulo": "METRA", "fita": "risquinhos", "giro": 0.04},
	"lutogun": {"fundo": Color("#B48BF0"), "titulo": "LUTO", "fita": "risquinhos", "giro": -0.04},
	"katana": {"fundo": Color("#FF7F8E"), "titulo": "MORDE", "fita": "carga", "giro": 0.05},
	"biatrix": {"fundo": Color("#B79BFF"), "titulo": "SUGA", "fita": "bateria", "giro": 0.05},
	"escopta": {"fundo": Color("#FF6A5A"), "titulo": "GRITA", "fita": "cartuchos", "giro": -0.06},
	"lanca_chamas": {"fundo": Color("#FF8A4C"), "titulo": "BAFO", "fita": "tanque", "giro": 0.05},
	"cafeteira": {"fundo": Color("#FFB347"), "titulo": "ACORDA", "fita": "cafe", "giro": -0.04},
	"mouse_bumerangue": {"fundo": Color("#FF7DBB"), "titulo": "ROEDOR", "giro": -0.05},
	"latencia_zero": {"fundo": Color("#FFC94D"), "titulo": "ESPIÃO", "fita": "antenas", "giro": -0.044},
	"fibra_laser": {"fundo": Color("#FF5FA8"), "titulo": "SERRA", "giro": -0.043},
}
const TEMAS := {
	"pistola": {"fundo": Color("#9ED9B0"), "titulo": "RD", "fita": "balas", "giro": -0.05},
	"smg": {"fundo": Color("#8DB8F2"), "titulo": "METRA", "fita": "risquinhos", "giro": 0.04},
	"lutogun": {"fundo": Color("#CDBFE0"), "titulo": "LUTO", "fita": "risquinhos", "giro": -0.04},
	"biatrix": {"fundo": Color("#B4E88F"), "titulo": "BIA", "fita": "bateria", "giro": 0.05},
	"escopta": {"fundo": Color("#F59A9E"), "titulo": "PT", "fita": "cartuchos", "giro": -0.06},
	"katana": {"fundo": Color("#A9B0F2"), "titulo": "FIBRA", "fita": "carga", "giro": 0.05},
	"lanca_chamas": {"fundo": Color("#FFA65C"), "titulo": "BOTA", "fita": "tanque", "giro": 0.05},
	"mouse_bumerangue": {"fundo": Color("#C59BE8"), "titulo": "CLIQUE", "giro": -0.05},
	"cafeteira": {"fundo": Color("#DAB38A"), "titulo": "CAFÉ", "fita": "cafe", "giro": -0.04},
	"chicote_rede": {"fundo": Color("#91CFEB"), "titulo": "CONECTA", "fita": "sinal", "giro": 0.04},
	"latencia_zero": {"fundo": Color("#A7E3CC"), "titulo": "0 MS", "fita": "antenas", "giro": -0.044},
	"fibra_laser": {"fundo": Color("#FF9DCE"), "titulo": "LUZ", "giro": -0.043},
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
	var tema: Dictionary = _do_turbo(arma, TEMAS_TURBO, TEMAS["katana"])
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
	var icone: Texture2D = _do_turbo(arma, ICONES_TURBO, ICONES.get(arma["id"]))
	if icone:
		draw_texture_rect(icone, Rect2(pos_nome - Vector2(TAMANHO_ICONE.x + 8, 20), TAMANHO_ICONE), false)


## O valor da tabela do 2º turbo, se a arma chegou nele e tem um; senão o normal.
func _do_turbo(arma: Dictionary, tabela: Dictionary, normal: Variant) -> Variant:
	return tabela[arma["id"]] if tabela.has(arma["id"]) and Turbo.no_maximo(arma) else normal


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
			# pente muito grande: cada risquinho vale mais de uma bala, senão vira uma barra só
			var vale := ceili(total / 32.0)
			var riscos := ceili(float(total) / vale)
			var passo := util / riscos
			for i in riscos:
				var x := x0 + passo * (i + 0.5)
				var tem := i * vale < int(cheio)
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
		"tanque":
			# o gás do tanque: verde, amarelo e vermelho no fim, com a chama marcando onde está
			var f := clampf(cheio / total, 0.0, 1.0)
			var r := Rect2(Vector2(x0, -4), Vector2(util, 8))
			draw_rect(r, vazio)
			if f > 0.0:
				var cor := VERDE.darkened(0.15) if f > 0.5 else (AMARELO.darkened(0.1) if f > 0.22 else VERMELHO)
				draw_rect(Rect2(r.position, Vector2(util * f, 8)), cor)
				_chaminha(Vector2(x0 + util * f, 1), 1.0 + 0.12 * _pop)
		"cafe":
			_icone_copo(Vector2(-36, 0), cheio)
			var legenda := "Enchendo" if atirador.recarregando else ("Cheio" if cheio >= 1.0 else "Vazio")
			draw_string(_fonte, Vector2(-24, 4), legenda, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, TINTA)
		"sinal":
			for i in 4:
				var altura := 4.0 + 2.5 * i
				var x := -largura * 0.5 + 10.0 + i * 9.0
				var r := Rect2(Vector2(x, 6.0 - altura), Vector2(6.0, altura))
				var carga := clampf(cheio * 4.0 - i, 0.0, 1.0)
				draw_rect(r, vazio)
				if carga > 0.0:
					draw_rect(Rect2(Vector2(x, 6.0 - altura * carga), Vector2(r.size.x, altura * carga)),
						MENTA.darkened(0.35) if cheio >= 1.0 else TINTA)
			var legenda := "Pronto" if cheio >= 1.0 else "Recarregando"
			draw_string(_fonte, Vector2(-20, 4), legenda, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, TINTA)
		"antenas":
			var passo := util / float(total)
			var largura_antena := minf(passo * 0.24, 6.0)
			for i in total:
				var x := x0 + passo * (i + 0.5)
				var cor := TINTA if i < int(cheio) else vazio
				var n := Vector2(x, -4)
				draw_line(n, Vector2(x, 5), cor, 2.0, true)
				draw_line(Vector2(x - largura_antena, 5), Vector2(x + largura_antena, 5), cor, 1.5, true)
				draw_circle(n, 1.8, cor)
				draw_arc(n, largura_antena, -PI * 0.77, -PI * 0.23, 5, cor, 1.25, true)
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
	if arma["id"] == Atirador.ID_CHICOTE:
		_desenhar_chicote(arma)
		return
	if arma["id"] == Atirador.ID_LASER:
		_desenhar_fibra(arma)
		return
	if arma["id"] == Atirador.ID_TECLADO:
		_desenhar_teclado(arma)
		return
	if arma["id"] == Atirador.ID_CARIMBO:
		_desenhar_carimbo(arma)
		return
	if atirador.corpo_a_corpo():
		_desenhar_katana(arma)
		return
	if arma["id"] == Atirador.ID_MOUSE:
		_desenhar_mouse(arma)
		return
	var tema: Dictionary = _do_turbo(arma, TEMAS_TURBO, TEMAS.get(arma["id"], TEMA_PADRAO))
	var capacidade := maxi(1, int(arma["pente"]))
	var pente := atirador.pente()
	var tipo := _tipo_reserva(arma)
	var cafe := tipo == Reserva.CAFE
	var base := (size - Vector2(MARGEM, MARGEM)).round()
	var status := ""
	var cor_status := AZUL
	if atirador.recarregando:
		status = "Enchendo a xícara" if cafe else "Recarregando"
	elif pente == 0:
		if atirador.infinita() or atirador.reserva() > 0:
			cor_status = AMARELO
			status = "R para encher" if cafe else "R para recarregar"
		else:
			cor_status = SEM_MUNICAO
			status = "Sem café" if cafe else "Sem munição"
	elif cafe:
		cor_status = SECUNDARIO
		status = "Clique: jogar  ·  Botão direito: beber"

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
	if tema["fita"] == "bateria" or cafe:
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


## Cafeína da Xícara Escaldante: vale com qualquer arma, então o adesivo fica à esquerda, em cima das
## vantagens, e esvazia enquanto passa.
func _desenhar_cafeina() -> void:
	var m := atirador.mecanicas
	if m.cafeina <= 0.0:
		return
	var entra := clampf((m.cafeina_cheia - m.cafeina) / 0.18, 0.0, 1.0) * clampf(m.cafeina / 0.15, 0.0, 1.0)
	var treme := Vector2(sin(Time.get_ticks_msec() * 0.001 * 47.0), cos(Time.get_ticks_msec() * 0.001 * 41.0)) * 0.8
	var centro := Vector2(MARGEM + 74.0 - 170.0 * (1.0 - entra), size.y - MARGEM - 160.0).round() + treme
	var fundo := Color("#FFB347")
	_caixa_adesivo(centro, Vector2(148, 32), -0.03, fundo)
	draw_set_transform(centro, -0.03)
	draw_rect(Rect2(-71, -13, 142.0 * m.cafeina / m.cafeina_cheia, 26), Color("#FFD98A"))
	draw_set_transform(Vector2.ZERO, 0.0)
	_icone_copo(centro + Vector2(-56, 1), 1.0)
	draw_string(_fonte, centro + Vector2(-40, 6), "CAFEÍNA", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TINTA)
	var falta := "%d s" % ceili(m.cafeina)
	draw_string(_fonte, centro + Vector2(66 - _largura_texto(falta, 14), 5), falta, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TINTA)


func _desenhar_chicote(arma: Dictionary) -> void:
	var tema: Dictionary = TEMAS[Atirador.ID_CHICOTE]
	var fundo: Color = tema["fundo"]
	var base := (size - Vector2(MARGEM, MARGEM)).round()
	var titulo: String = tema["titulo"]
	_caixa_adesivo(base + Vector2(-65, -21), Vector2(126, 34), tema["giro"], fundo)
	draw_string(_fonte, base + Vector2(-65 - _largura_texto(titulo, 17) * 0.5, -15),
		titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, TINTA)
	_fita(base + Vector2(-77, -51), 150, -0.025, fundo, tema["fita"], atirador.carga_chicote(), 4)
	_vagas_chicote(base + Vector2(-148, -20))
	_nome_e_icone(arma, base, 70)


## Um capacetinho por vaga da equipe: aceso e com o tempo que falta, ou apagado se está livre.
func _vagas_chicote(canto: Vector2) -> void:
	var nivel := Turbo.nivel(atirador.arma())
	var equipe := atirador.equipe_chicote()
	var vagas := maxi(ServicoChicote.LIMITE[nivel], equipe.size())
	var larg := vagas * 27.0 + 10.0
	var centro := canto - Vector2(larg * 0.5, 0)
	_caixa_adesivo(centro, Vector2(larg, 32), -0.03, MARFIM)
	draw_set_transform(centro, -0.03)
	for i in vagas:
		var p := Vector2((i - (vagas - 1) * 0.5) * 27.0, 2)
		var cor := ServicoChicote.AMARELO if i < equipe.size() else Color("#C9BCA8")
		var casco := PackedVector2Array()
		for k in 9:
			casco.append(p + Vector2(-cos(PI * k / 8.0) * 8.5, -sin(PI * k / 8.0) * 9.0))
		draw_colored_polygon(casco, cor)
		draw_polyline(casco, TINTA, 1.5, true)
		draw_line(p + Vector2(-11, 0), p + Vector2(11, 0), TINTA, 4.5)
		draw_line(p + Vector2(-9.5, 0), p + Vector2(9.5, 0), cor, 2.0)
		if i < equipe.size():
			var s := equipe[i].servico
			var falta := clampf(s.resta / ServicoChicote.TEMPO[s.nivel], 0.0, 1.0)
			draw_line(p + Vector2(-9.5, 7), p + Vector2(9.5, 7), TINTA, 4.0)
			draw_line(p + Vector2(-9.0, 7), p + Vector2(-9.0 + 18.0 * falta, 7), VERDE if falta > 0.25 else VERMELHO, 2.5)
	draw_set_transform(Vector2.ZERO, 0.0)


func _desenhar_carimbo(arma: Dictionary) -> void:
	var base := (size - Vector2(MARGEM, MARGEM)).round()
	var centro := base + Vector2(-72, -22)
	_caixa_adesivo(centro, Vector2(140, 36), -0.03, ModeloCarimbo.VERMELHO)
	_texto("TCHAU", centro + Vector2(-55, 6), 17, ModeloCarimbo.LETRAS)
	var pad := centro + Vector2(36, 0)
	_caixa_adesivo(pad, Vector2(49, 27), 0.12, Color("#B082C6"))
	draw_set_transform(pad, 0.12)
	draw_rect(Rect2(-17, -7, 34, 14), Color("#533960"))
	draw_rect(Rect2(-17, -7, 34 * atirador.tinta_carimbo(), 14), Color("#8C44A8"))
	draw_line(Vector2(-15, -5), Vector2(-15 + 26 * atirador.tinta_carimbo(), -5), Color("#D28BE5"), 2.0)
	draw_set_transform(Vector2.ZERO, 0)
	_nome_e_icone(arma, base, 61)


## Ataque especial (2º turbo): adesivo com a tecla G que enche até ficar pronto; durante um especial
## com tempo (Flood, Último Adeus) ele vai esvaziando.
func _desenhar_especial() -> void:
	var arma := atirador.arma()
	var esp := atirador.especiais
	if not esp.tem(arma):
		return
	var id: String = arma["id"]
	var f := esp.ficha(id)
	var ligado := esp.ativo(id)
	var cheio := esp.carga(id)
	if ligado:
		cheio = esp.modo_t / float(EspeciaisArmas.DURACAO[id])
	var pronto := cheio >= 1.0 and not ligado
	var nome: String = f["nome"]
	var larg := _largura_texto(nome, 15) + 52.0
	var centro := (size - Vector2(MARGEM, MARGEM)).round() + Vector2(-larg * 0.5, -112)
	var cor: Color = f["cor"]
	var giro := 0.02
	_caixa_adesivo(centro, Vector2(larg, 30), giro, cor if pronto else cor.darkened(0.55))
	draw_set_transform(centro, giro)
	if not pronto:
		draw_rect(Rect2(-larg * 0.5 + 3, -12, (larg - 6) * cheio, 24), AMARELO if ligado else cor.darkened(0.12))
	var t := Vector2(-larg * 0.5 + 18, 0)
	var pulo := 1.0 + (0.08 * sin(Time.get_ticks_msec() * 0.008) if pronto else 0.0)
	draw_circle(t, 11.0 * pulo, TINTA)
	draw_circle(t, 8.5 * pulo, MARFIM if pronto else SECUNDARIO)
	draw_string(_fonte, t + Vector2(-_largura_texto("G", 14) * 0.5, 5), "G", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TINTA)
	draw_string(_fonte, Vector2(-larg * 0.5 + 36, 5), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TINTA if pronto or ligado else MARFIM)
	draw_set_transform(Vector2.ZERO, 0.0)


func _desenhar_drone(base: Vector2) -> void:
	var drone := atirador.drone
	var centro := base + Vector2(-89, -22)
	_caixa_adesivo(centro, Vector2(173, 36), -0.024, ModeloDroneEntrega.LARANJA)
	_texto("ENTREGA", centro + Vector2(-75, 6), 16, TINTA)
	var p := centro + Vector2(16, -9)
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(55, 21)), TINTA)
	draw_rect(Rect2(p + Vector2(53, 4), Vector2(5, 9)), TINTA)
	var bateria := drone.bateria() * 5.0
	for i in 5:
		var celula := p + Vector2(i * 10, 1)
		draw_rect(Rect2(celula, Vector2(8, 15)), Color("#604753"))
		var carga := clampf(bateria - i, 0.0, 1.0)
		if carga > 0.0:
			draw_rect(Rect2(celula, Vector2(8 * carga, 15)), ModeloDroneEntrega.VERDE)
	var estado := ""
	match drone.fase:
		DroneEntrega.Fase.CACANDO:
			estado = "Em voo  %d s" % ceili(drone.restante)
		DroneEntrega.Fase.VOLTANDO, DroneEntrega.Fase.POUSANDO:
			estado = "Voltando"
		DroneEntrega.Fase.RECARGA:
			estado = "Recarregando  %d s" % ceili(drone.restante)
	if not estado.is_empty():
		_texto(estado, centro + Vector2(-_largura_texto(estado, 14) * 0.5, -27), 14)


func _desenhar_teclado(arma: Dictionary) -> void:
	var base := (size - Vector2(MARGEM, MARGEM)).round()
	var centro := base + Vector2(-70, -23)
	var bonus := atirador.bonus_teclado()
	_caixa_adesivo(centro, Vector2(136, 36), -0.034, ModeloTecladoMecanico.COR)
	_texto("TECLA", centro + Vector2(-52, 6), 17, TINTA)
	for i in 3:
		var p := centro + Vector2(8 + 14 * i, 0)
		var linha := PackedVector2Array([p + Vector2(-3, -5), p + Vector2(3, 0), p + Vector2(-3, 5)])
		var cor := MENTA if i < bonus else Color("#8B779D")
		draw_polyline(linha, TINTA, 5.0, true)
		draw_polyline(linha, cor, 2.5, true)
	for i in 24:
		var p := base + Vector2(-119 + i * 4, -49)
		draw_rect(Rect2(p, Vector2(4, 3)), Color.from_hsv(fposmod(i / 24.0 - atirador._teclado.fase_rgb, 1.0), 0.55, 1.0))
	if bonus > 0:
		var texto := "+%d%%" % (10 * bonus)
		_texto(texto, base + Vector2(-_largura_texto(texto, 13), -53), 13, MENTA)
	_nome_e_icone(arma, base, 68)


func _desenhar_fibra(arma: Dictionary) -> void:
	var base := (size - Vector2(MARGEM, MARGEM)).round()
	var tema: Dictionary = _do_turbo(arma, TEMAS_TURBO, TEMAS[Atirador.ID_LASER])
	_caixa_adesivo(base + Vector2(-67, -21), Vector2(132, 34), tema["giro"], tema["fundo"])
	var estado: String = tema["titulo"]
	if atirador.resfriamento_fibra > 0.0:
		estado += "  •  %.1f s" % atirador.resfriamento_fibra
	_texto(estado, base + Vector2(-67 - _largura_texto(estado, 17) * 0.5, -15), 17, TINTA)
	_caixa_adesivo(base + Vector2(-69, -52), Vector2(132, 18), 0.0, Color("#F7D6E7"))
	var canto := base + Vector2(-129, -56)
	draw_rect(Rect2(canto, Vector2(120, 8)), Color("#684D63"))
	var calor := atirador.calor_fibra
	for i in 24:
		var fatia := clampf(calor * 24 - i, 0.0, 1.0)
		if fatia <= 0.0:
			break
		var t := i / 23.0
		var cor := MENTA.lerp(Color("#FFD783"), minf(t * 2.0, 1.0)).lerp(Color("#FF575C"), maxf(0.0, t * 2.0 - 1.0))
		draw_rect(Rect2(canto + Vector2(i * 5, 0), Vector2(5 * fatia, 8)), cor)
	var cursor := canto + Vector2(calor * 120, 0)
	draw_line(cursor, cursor + Vector2(0, 8), Color("#FDF7EF"), 2.0)
	_nome_e_icone(arma, base, 70)


func _desenhar_mouse(arma: Dictionary) -> void:
	var tema: Dictionary = _do_turbo(arma, TEMAS_TURBO, TEMAS[Atirador.ID_MOUSE])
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
	if arma["id"] == Atirador.ID_CAFE:
		return Reserva.CAFE
	if arma["id"] == "biatrix":
		return Reserva.CARGA
	if arma["id"] == Atirador.ID_FOGO:
		return Reserva.TANQUE
	if arma["id"] == "escopta" or arma["por_cartucho"]:
		return Reserva.CARTUCHO
	return Reserva.PENTE


func _texto_reserva(tipo: Reserva, capacidade: int) -> String:
	if atirador.infinita():
		return "∞"
	var balas := atirador.reserva()
	if tipo != Reserva.PENTE and tipo != Reserva.TANQUE:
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
		Reserva.CAFE:
			_icone_copo(pos + Vector2(7, 7), 1.0)
		Reserva.TANQUE:
			draw_rect(Rect2(pos + Vector2(4, -3), Vector2(5, 4)), CONTORNO)
			draw_rect(Rect2(pos + Vector2(1, 0), Vector2(11, 16)), CONTORNO)
			draw_rect(Rect2(pos + Vector2(3, 2), Vector2(7, 12)), VERMELHO)
			draw_rect(Rect2(pos + Vector2(3, 6), Vector2(7, 4)), MARFIM)


func _chaminha(p: Vector2, tam: float) -> void:
	for camada: Array in [[9.0, TINTA], [6.6, Color("#FF7A2E")], [3.6, Color("#FFE27A")]]:
		var r: float = camada[0] * tam
		var pontos := PackedVector2Array()
		for i in 9:
			var q := PI * i / 8.0
			pontos.append(p + Vector2(cos(q) * r * 0.72, sin(q) * r * 0.72))
		pontos.append(p + Vector2(-r * 0.30, -r * 0.62))
		pontos.append(p + Vector2(r * 0.10, -r * 1.25))
		draw_colored_polygon(pontos, camada[1])


## Xícara com orelhinhas de gato; nivel = quanto café tem.
func _icone_copo(p: Vector2, nivel: float) -> void:
	draw_arc(p + Vector2(6.5, 1), 3.2, -PI * 0.5, PI * 0.5, 8, TINTA, 2.2, true)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -9), p + Vector2(-2.5, -5.5), p + Vector2(2.5, -5.5),
		p + Vector2(7, -9), p + Vector2(7, 4), p + Vector2(4, 7.5), p + Vector2(-4, 7.5), p + Vector2(-7, 4)]), TINTA)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-5.4, -4), p + Vector2(5.4, -4),
		p + Vector2(5.4, 3.4), p + Vector2(3.4, 6), p + Vector2(-3.4, 6), p + Vector2(-5.4, 3.4)]), MARFIM)
	if nivel > 0.0:
		var y := lerpf(3.0, -3.0, nivel)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-5.4, y), p + Vector2(5.4, y),
			p + Vector2(5.4, 3.4), p + Vector2(3.4, 6), p + Vector2(-3.4, 6), p + Vector2(-5.4, 3.4)]), ModeloCafeteira.CAFE)
