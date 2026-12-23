class_name HudPerks
extends "res://scripts/hud_combate.gd"
## Vantagens na tela, tudo em adesivo de HQ:
##   - a fileira do que o jogador tem, em cima da vida (cada adesivo chega colando com um tapa);
##   - o cartão da máquina que está perto (ícone, nome, o que faz e preço);
##   - a revelação da compra: o adesivo estoura no alto da tela e voa para a fileira;
##   - quem cai vê os adesivos descolarem e caírem.
## Só redesenha quando algo muda ou enquanto uma animação está rodando.

const TAM_ICONE := 56.0
const PASSO := 56.0
const T_REVELA := 1.45
const T_VOA := 0.32
const T_COLA := 0.28
const T_QUEDA := 1.0
const T_RISCOS := 0.38
const RUIM := Color("#C8283C")
const APAGADO := Color("#CFC7D9")

var perks: Node
var _cartao: Dictionary = {}
var _cartao_t := 0.0
var _revela := ""
var _revela_t := 0.0
## nome -> tempo desde que colou (só enquanto anima)
var _colando: Dictionary = {}
var _caindo: Array = []  # {"nome", "pos", "vel", "giro", "vgiro", "t"}


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## A vantagem acabou de ser instalada.
func revelar(nome: String) -> void:
	_pousar()
	_revela = nome
	_revela_t = 0.0
	queue_redraw()


## O jogador morreu: os adesivos descolam.
func descolar(nomes: Array) -> void:
	_revela = ""
	_colando.clear()
	for k in nomes.size():
		_caindo.append({"nome": nomes[k], "pos": _vaga(k), "vel": Vector2(randf_range(-50, 90), randf_range(-260, -150)),
			"giro": 0.0, "vgiro": randf_range(-5.0, 5.0), "t": -0.07 * k})
	queue_redraw()


## Dados do cartão (Perks._cartao); vazio esconde.
func mostrar_cartao(dados: Dictionary) -> void:
	if dados == _cartao:
		return
	if dados.get("nome", "") != _cartao.get("nome", ""):
		_cartao_t = 0.0
	_cartao = dados
	queue_redraw()


func _vaga(k: int) -> Vector2:
	return Vector2(MARGEM + 24 + k * PASSO, size.y - MARGEM - 112).round()


func _pousar() -> void:
	if _revela.is_empty():
		return
	_colando[_revela] = 0.0
	_revela = ""
	var s := SonsCenas.de(self)
	if s:
		s.tocar("perk_cola")


func _process(delta: float) -> void:
	var anima := false
	if not _cartao.is_empty() and _cartao_t < 0.2:
		_cartao_t += delta
		anima = true
	if not _revela.is_empty():
		_revela_t += delta
		anima = true
		if _revela_t >= T_REVELA + T_VOA:
			_pousar()
	for nome in _colando.keys():
		_colando[nome] += delta
		anima = true
		if _colando[nome] >= T_COLA:
			_colando.erase(nome)
	for k in range(_caindo.size() - 1, -1, -1):
		var c: Dictionary = _caindo[k]
		c["t"] += delta
		anima = true
		if c["t"] > 0.0:
			c["vel"].y += 1100.0 * delta
			c["pos"] += c["vel"] * delta
			c["giro"] += c["vgiro"] * delta
		if c["t"] >= T_QUEDA:
			_caindo.remove_at(k)
	if anima:
		queue_redraw()


func _icone(nome: String, c: Vector2, tam: float, giro := 0.0, cor := Color.WHITE) -> void:
	var tex := ItensPerk.icone(perks.LISTA[nome]["icone"])
	if tex == null:
		return
	draw_set_transform(c, giro)
	draw_texture_rect(tex, Rect2(Vector2(-tam, -tam) * 0.5, Vector2(tam, tam)), false, cor)
	draw_set_transform(Vector2.ZERO, 0.0)


func _draw() -> void:
	if not is_instance_valid(perks):
		return
	for k in perks.tem.size():
		var nome: String = perks.tem[k]
		if nome == _revela:
			continue
		var tam := TAM_ICONE
		var giro := -0.07 if k % 2 == 0 else 0.06
		if _colando.has(nome):
			var f: float = _colando[nome] / T_COLA
			tam *= 1.0 + 0.55 * pow(1.0 - f, 2.0)
			# tracinhos do tapa
			for r in 8:
				var d := Vector2.from_angle(TAU * r / 8.0 + 0.2)
				var c := _vaga(k)
				draw_line(c + d * (28 + 16 * f), c + d * (36 + 22 * f), Color(BRANCO_HUD, 1.0 - f), 3.0)
		_icone(nome, _vaga(k), tam, giro)
	for c in _caindo:
		_icone(c["nome"], c["pos"], TAM_ICONE, c["giro"], Color(1, 1, 1, clampf((T_QUEDA - c["t"]) * 3.0, 0.0, 1.0)))
	if not _cartao.is_empty():
		_desenhar_cartao()
	if not _revela.is_empty():
		_desenhar_revelacao()


# ------------------------------------------------------------------ cartão de compra
func _desenhar_cartao() -> void:
	var d := _cartao
	var ligado: bool = d["ligado"]
	var cor := Color(String(perks.LISTA[d["nome"]]["cor"]))
	var fundo := cor.lightened(0.62) if ligado else APAGADO
	var linha: String = d["linha"]
	var larg := maxf(330.0, maxf(_largura_texto(linha, 15), _largura_texto(d["nome"], 24)) + 118.0)
	var alt := 104.0 if d["preco"] > 0 else 78.0
	var entra := 1.0 - pow(1.0 - clampf(_cartao_t / 0.2, 0.0, 1.0), 3.0)
	var c := Vector2(size.x * 0.5, size.y * 0.5 + 172 + 24 * (1.0 - entra)).round()
	_caixa_adesivo(c, Vector2(larg, alt), 0.0, fundo)
	var e := c - Vector2(larg, alt) * 0.5
	draw_rect(Rect2(e + Vector2(3, 12), Vector2(8, alt - 24)), cor if ligado else APAGADO.darkened(0.25))
	_icone(d["nome"], e + Vector2(54, alt * 0.5 - 2), 100.0, -0.08, Color.WHITE if ligado else Color(0.62, 0.6, 0.68))
	var x := e.x + 104.0
	draw_string(_fonte, Vector2(x, e.y + 32), d["nome"], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, TINTA)
	draw_string(_fonte, Vector2(x, e.y + 54), linha, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(TINTA, 0.85))
	if d["preco"] <= 0:
		return
	var y := e.y + 80.0
	if d["progresso"] >= 0.0:
		var r := Rect2(x, y - 7, e.x + larg - 18 - x, 14)
		draw_rect(r, TINTA)
		draw_rect(Rect2(r.position + Vector2(3, 3), Vector2((r.size.x - 6) * d["progresso"], 8)), cor)
		return
	var falta: int = d["falta"]
	_moeda(Vector2(x + 10, y), 9.0)
	draw_string(_fonte, Vector2(x + 26, y + 8), str(d["preco"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, TINTA if falta <= 0 else RUIM)
	var fim := e.x + larg - 16.0
	if falta > 0:
		var txt := "faltam %d" % falta
		draw_string(_fonte, Vector2(fim - _largura_texto(txt, 15), y + 6), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, RUIM)
		return
	var w := _largura_texto("instalar", 16)
	draw_string(_fonte, Vector2(fim - w, y + 6), "instalar", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TINTA)
	var tecla := Rect2(fim - w - 36, y - 13, 27, 27)
	draw_rect(tecla, TINTA)
	draw_rect(tecla.grow(-3), BRANCO_HUD)
	draw_string(_fonte, tecla.position + Vector2(8, 20), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, TINTA)


# ------------------------------------------------------------------ revelação
func _desenhar_revelacao() -> void:
	var dados: Dictionary = perks.LISTA[_revela]
	var cor := Color(String(dados["cor"]))
	var meio := Vector2(size.x * 0.5, size.y * 0.2)
	if _revela_t < T_RISCOS:
		_riscos(cor.lightened(0.35), 1.0 - _revela_t / T_RISCOS)
	if _revela_t >= T_REVELA:
		var f := clampf((_revela_t - T_REVELA) / T_VOA, 0.0, 1.0)
		f = f * f
		var alvo := _vaga(maxi(perks.tem.find(_revela), 0))
		_icone(_revela, meio.lerp(alvo, f), lerpf(130.0, TAM_ICONE * 1.4, f), -TAU * f)
		return
	# estoura maior e assenta
	var k := clampf(_revela_t / 0.22, 0.0, 1.0)
	var esc := 1.0 + 1.70158 * pow(k - 1.0, 2.0) * (k - 1.0) * 1.6 + 1.70158 * pow(k - 1.0, 2.0) if k < 1.0 else 1.0
	esc = maxf(esc, 0.05)
	_estrela(meio, 90.0 * esc, cor)
	_icone(_revela, meio, 130.0 * esc, -0.06 + 0.03 * sin(_revela_t * 7.0))
	if _revela_t < 0.12:
		return
	var c := meio + Vector2(0, 100)
	var w := maxf(_largura_texto(_revela, 30), _largura_texto(dados["desc"], 17)) + 48.0
	_caixa_adesivo(c, Vector2(w, 70), -0.025, cor.lightened(0.62))
	draw_set_transform(c, -0.025)
	draw_string(_fonte, Vector2(-_largura_texto(_revela, 30) * 0.5, -2), _revela, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, TINTA)
	draw_string(_fonte, Vector2(-_largura_texto(dados["desc"], 17) * 0.5, 22), dados["desc"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(TINTA, 0.85))
	draw_set_transform(Vector2.ZERO, 0.0)


## Estrela de quadrinho ("POW") atrás do ícone.
func _estrela(c: Vector2, r: float, cor: Color) -> void:
	for camada in [[r + 7.0, CONTORNO], [r, cor], [r * 0.76, cor.lightened(0.45)]]:
		var pts := PackedVector2Array()
		for i in 24:
			var raio: float = camada[0] * (1.0 if i % 2 == 0 else 0.74)
			if i % 4 == 0:
				raio *= 1.1
			pts.append(c + Vector2.from_angle(TAU * i / 24.0 + 0.1) * raio)
		draw_colored_polygon(pts, camada[1])


## Riscos de velocidade saindo da borda da tela, na cor da vantagem.
func _riscos(cor: Color, forca: float) -> void:
	var c := size * 0.5
	var longe := size.length() * 0.55
	for i in 22:
		var a := TAU * i / 22.0 + 0.13 * sin(i * 7.3)
		var d := Vector2.from_angle(a)
		var lado := d.orthogonal() * (12.0 + 10.0 * absf(sin(i * 3.1)))
		var dentro := longe * (0.98 - (0.26 + 0.16 * absf(sin(i * 5.7))) * forca)
		draw_colored_polygon(PackedVector2Array([c + d * longe * 1.1 - lado, c + d * longe * 1.1 + lado, c + d * dentro]),
			Color(cor, 0.85 * forca))
