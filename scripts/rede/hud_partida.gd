class_name HudPartida
extends "res://scripts/hud_combate.gd"
## Tela do multiplayer: os amigos no canto de cima à esquerda (vida e se caiu), avisos, a ajuda para
## levantar alguém, o que fazer quando eu caio e o placar do fim. Mesmos adesivos do resto do HUD.

const TEMPO_AVISO := 3.5
const VERDE := Color("#B4E88F")
const VERMELHO := Color("#FF8E97")
const CINZA := Color("#CFC7D9")
const CREME := Color("#FFF0CF")

var partida: Partida
var _avisos: Array = []  # [[texto, tempo]]
var _fim: Control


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
	var y := 40.0
	for r: JogadorRemoto in partida.remotos.values():
		_amigo(r, y)
		y += 46.0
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


func _amigo(r: JogadorRemoto, y: float) -> void:
	var estado := ""
	var fundo := r.cor.lightened(0.35)
	if not r.chegou:
		estado = "carregando"
		fundo = CINZA
	elif r.caido():
		estado = "CAÍDO"
		fundo = VERMELHO
	elif not r.vivo():
		estado = "fora"
		fundo = CINZA
	var larg := 196.0
	var c := Vector2(MARGEM + larg * 0.5, y)
	_caixa_adesivo(c, Vector2(larg, 38), -0.015, fundo)
	draw_set_transform(c, -0.015)
	draw_string(_fonte, Vector2(-larg * 0.5 + 12, -1), r.nome, HORIZONTAL_ALIGNMENT_LEFT, 110, 15, TINTA)
	var direita := estado if estado != "" else str(r.pontos)
	draw_string(_fonte, Vector2(larg * 0.5 - 12 - _largura_texto(direita, 13), -1), direita, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, TINTA)
	var barra := Rect2(-larg * 0.5 + 12, 6, larg - 24, 6)
	draw_rect(barra.grow(1.5), CONTORNO)
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * r.vida, barra.size.y)), VERDE if r.vida > 0.35 else VERMELHO)
	draw_set_transform(Vector2.ZERO, 0.0)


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
