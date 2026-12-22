class_name HudPartida
extends "res://scripts/hud_combate.gd"
## Tela do multiplayer: os amigos no canto de cima à esquerda (vida e se caiu), avisos, a ajuda para
## levantar alguém, o que fazer quando eu caio e o placar do fim. Mesmos adesivos do resto do HUD.

const TEMPO_AVISO := 3.5
const RETRATO := 46.0
const ALTO_CARTAO := 54.0
const GIRO_CARTAO := -0.015
const LARGO_NOME := 190.0
const VERDE := Color("#B4E88F")
const VERMELHO := Color("#FF8E97")
const CINZA := Color("#CFC7D9")
const CREME := Color("#FFF0CF")

var partida: Partida
var _avisos: Array = []  # [[texto, tempo]]
var _fim: Control
var _fotos := {}


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func avisar(texto: String) -> void:
	_avisos.append([texto, TEMPO_AVISO])
	if _avisos.size() > 4:
		_avisos.pop_front()


func _process(delta: float) -> void:
	for a in _avisos:
		a[1] -= delta
	_avisos = _avisos.filter(func(a: Array) -> bool: return a[1] > 0.0)
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(partida) or not is_instance_valid(partida.horda) or partida.acabou:
		return
	var y := 46.0
	for r: JogadorRemoto in partida.remotos.values():
		_amigo(r, y)
		y += 64.0
	for a in _avisos:
		_texto(a[0], Vector2(MARGEM, y + 12), 16, Color(CREME, clampf(a[1], 0.0, 1.0)))
		y += 22.0
	var h := partida.horda
	var meio := size * 0.5
	if not partida.valendo:
		var falta := partida.faltando()
		_faixa(Vector2(meio.x, 210), "Esperando todo mundo carregar..." if not partida.dono() or falta == 0
			else "Esperando %d carregar..." % falta, CREME, 20)
	elif h.estado == HordaRede.Estado.CAIDO:
		_faixa(meio + Vector2(0, 110), "VOCÊ CAIU  ·  um amigo pode te levantar", VERMELHO, 22)
		_barra(meio + Vector2(0, 146), h.sangrando / HordaRede.TEMPO_SANGRANDO, VERMELHO)
	elif h.estado == HordaRede.Estado.MORTO:
		var quem := h.assistido()
		_faixa(Vector2(meio.x, size.y - 120), "Assistindo %s  ·  clique: trocar  ·  você volta na próxima onda"
			% (quem.nome if quem else "..."), CREME, 18)
	elif is_instance_valid(partida.levantando):
		_faixa(meio + Vector2(0, 110), "Segure E: levantar %s" % partida.levantando.nome, VERDE, 20)
		if partida.levantado > 0.0:
			_barra(meio + Vector2(0, 144), partida.levantado, VERDE)


## Cartão de um amigo: retrato do personagem dele, nome, pontos (ou o que houve com ele) e vida. O
## cartão alarga com o texto; só um nome maior que LARGO_NOME ganha reticências.
func _amigo(r: JogadorRemoto, y: float) -> void:
	var estado := ""
	var humor := ""
	var fundo := r.cor.lightened(0.35)
	if not r.chegou:
		estado = "carregando"
		fundo = CINZA
	elif r.caido():
		estado = "CAÍDO"
		humor = "_assustado"
		fundo = VERMELHO
	elif not r.vivo():
		estado = "fantasma"
		humor = "_triste"
		fundo = CINZA
	elif r.vida < 0.35:
		humor = "_preocupado"
	var nome := _cabe(r.nome, 16, LARGO_NOME)
	var direita := estado if estado != "" else _milhar(r.pontos)
	var texto := maxf(_largura_texto(nome, 16) + 16.0 + _largura_texto(direita, 14), 132.0)
	var larg := RETRATO + 16.0 + texto + 12.0
	var c := Vector2(MARGEM + larg * 0.5, y)
	_caixa_adesivo(c, Vector2(larg, ALTO_CARTAO), GIRO_CARTAO, fundo)
	draw_set_transform(c, GIRO_CARTAO)
	var canto := Vector2(-larg, -ALTO_CARTAO) * 0.5
	# retrato: quadro escuro, e a cabeça passa um pouco por cima da borda do cartão
	var quadro := Rect2(canto + Vector2(6, 6), Vector2(RETRATO, ALTO_CARTAO - 12))
	draw_rect(quadro, CONTORNO)
	draw_rect(quadro.grow(-2), r.cor.darkened(0.12) if estado == "" else fundo.darkened(0.2))
	var foto := _retrato(r.pers, humor)
	if foto:
		var lado := RETRATO + 6.0
		var onde := Rect2(quadro.position.x - 3.0, quadro.end.y - 2.0 - lado, lado, lado)
		draw_texture_rect(foto, onde, false, Color(1, 1, 1, 0.55) if estado == "fantasma" else Color.WHITE)
	var x := quadro.end.x + 10.0
	var fim := larg * 0.5 - 12.0
	draw_string(_fonte, Vector2(x, -4), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TINTA)
	draw_string(_fonte, Vector2(fim - _largura_texto(direita, 14), -4), direita, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TINTA)
	var barra := Rect2(x, 6, fim - x, 8)
	draw_rect(barra.grow(2), CONTORNO)
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * r.vida, barra.size.y)), VERDE if r.vida > 0.35 else VERMELHO)
	draw_set_transform(Vector2.ZERO, 0.0)


func _retrato(pers: String, humor: String) -> Texture2D:
	var nome := pers + humor
	if not _fotos.has(nome):
		var caminho := "%s/%s.png" % [Cenas.RETRATOS, nome]
		if ResourceLoader.exists(caminho):
			# com mipmaps: 256 px reduzido para 50 fica serrilhado sem eles
			var img := (load(caminho) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.resize(128, 128, Image.INTERPOLATE_LANCZOS)
			img.generate_mipmaps()
			_fotos[nome] = ImageTexture.create_from_image(img)
		else:
			_fotos[nome] = null if humor == "" else _retrato(pers, "")
	return _fotos[nome]


func _faixa(centro: Vector2, texto: String, fundo: Color, tam: int) -> void:
	var w := _largura_texto(texto, tam) + 40.0
	_caixa_adesivo(centro, Vector2(w, tam + 20), 0.0, fundo)
	draw_string(_fonte, centro + Vector2(-w * 0.5 + 20, tam * 0.36), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, TINTA)


func _barra(centro: Vector2, k: float, cor: Color) -> void:
	var r := Rect2(centro - Vector2(120, 6), Vector2(240, 12))
	draw_rect(r.grow(3), CONTORNO)
	draw_rect(r, TRILHO)
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0.0, 1.0), r.size.y)), cor)


# ------------------------------------------------------------------ fim de jogo
func mostrar_fim() -> void:
	if is_instance_valid(_fim):
		return
	_fim = EstiloHq.fundo(0.72)
	add_child(_fim)
	var caixa := EstiloHq.painel(_fim, 620)
	caixa.add_child(EstiloHq.titulo("FIM DE JOGO", 46))
	var onda := partida.horda.onda
	caixa.add_child(EstiloHq.texto("Vocês chegaram na onda %d" % onda if partida.placar.size() > 1 else "Você chegou na onda %d" % onda, 22))
	var tabela := GridContainer.new()
	tabela.columns = 3
	tabela.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tabela.add_theme_constant_override("h_separation", 48)
	tabela.add_theme_constant_override("v_separation", 8)
	for t in ["Jogador", "Abates", "Pontos"]:
		tabela.add_child(EstiloHq.texto(t, 15))
	for l: Dictionary in partida.placar:
		for t in [String(l["nome"]), str(l["abates"]), str(l["pontos"])]:
			tabela.add_child(EstiloHq.texto(t, 21))
	caixa.add_child(tabela)
	if partida.dono():
		caixa.add_child(EstiloHq.botao("Voltar para a sala", partida.rede.voltar_para_sala))
	else:
		caixa.add_child(EstiloHq.texto("Esperando o dono voltar para a sala...", 17))
	caixa.add_child(EstiloHq.botao("Sair", partida.rede.sair, EstiloHq.LILAS))
