class_name MenuPausa
extends CanvasLayer
## Esc no jogo aberto pelo menu. Na história o jogo para; no multiplayer ele continua (os amigos não
## esperam) e só o meu jogador fica parado. Sair pede confirmação: a partida não fica guardada.

signal continuar
signal sair
## Uma opção mudou com o jogo aberto (ver Opcoes): o main aplica o que depende da cena.
signal opcao_mudou(chave: String)

var texto_sair := "Voltar ao menu"
var aviso := ""
## O que se perde ao sair (aparece na confirmação).
var perde := "O progresso desta partida será perdido."
var objetivo := ""
## [[nome, valor]] e as armas do jogador (dicionários do Atirador), para o cartão da partida.
var resumo: Array = []
var armas: Array = []
var arma_atual := -1
var _fundo: Control
var _cartao: Control
var _caixa: Control
var _por_cima: Control


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fundo = FundoPausa.new()
	add_child(_fundo)
	_cartao = _montar_cartao()
	_fundo.add_child(_cartao)
	_inicio()


func _nova_caixa() -> VBoxContainer:
	if is_instance_valid(_caixa):
		_fundo.remove_child(_caixa)
		_caixa.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.offset_left = 74
	v.offset_right = 74 + 370
	_fundo.add_child(v)
	_caixa = v
	return v


## À direita: como está a partida.
func _montar_cartao() -> Control:
	var lugar := Control.new()
	lugar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lugar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if resumo.is_empty() and objetivo == "":
		return lugar
	var p := PanelContainer.new()
	var s := EstiloHq.recorte(EstiloHq.CREME, -0.03, 6, 24)
	s.shadow_offset = Vector2(8, 10)
	p.add_theme_stylebox_override("panel", s)
	p.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.offset_left = -500
	p.offset_right = -80
	p.rotation = 0.025
	lugar.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(EstiloHq.faixa("SUA PARTIDA", 28, EstiloHq.MENTA, 48.0))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 34)
	v.add_child(linha)
	for r: Array in resumo:
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", -6)
		c.add_child(EstiloHq.texto(r[0], 16, EstiloHq.VINHO, false))
		c.add_child(EstiloHq.texto(r[1], 46, EstiloHq.TINTA, false))
		linha.add_child(c)
	if objetivo != "":
		v.add_child(EstiloHq.secao("Objetivo", EstiloHq.AMARELO))
		var o := EstiloHq.texto(objetivo, 20, EstiloHq.TINTA, false)
		o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(o)
	if not armas.is_empty():
		v.add_child(EstiloHq.secao("Armas"))
		var g := GridContainer.new()
		g.columns = 4
		g.add_theme_constant_override("h_separation", 10)
		g.add_theme_constant_override("v_separation", 10)
		v.add_child(g)
		for k in mini(armas.size(), 8):
			var q := PanelContainer.new()
			q.add_theme_stylebox_override("panel", EstiloHq.recorte(EstiloHq.AMARELO if k == arma_atual else Color("#FFFAF0"), 0.16, 3, 7))
			q.custom_minimum_size = Vector2(82, 44)
			var icone: Texture2D = HudArmas.icone(armas[k])
			if icone:
				var t := TextureRect.new()
				t.texture = icone
				t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				q.add_child(t)
			else:
				var n := EstiloHq.texto(armas[k]["nome"], 11)
				n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				q.add_child(n)
			g.add_child(q)
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_interval(0.1)
	tw.tween_property(p, "modulate:a", 1.0, 0.12)
	return lugar


func _inicio(foco := 0) -> void:
	var v := _nova_caixa()
	v.add_child(EstiloHq.faixa("PAUSA", 76, EstiloHq.ROSA, 24.0))
	if aviso != "":
		var l := EstiloHq.texto(aviso, 18, EstiloHq.CREME, false)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var botoes: Array[Button] = [
		EstiloHq.botao("Continuar", continuar.emit, EstiloHq.AMARELO, 28),
		EstiloHq.botao("Opções", _abrir.bind(1), EstiloHq.MENTA),
		EstiloHq.botao("Controles", _abrir.bind(2), EstiloHq.MENTA),
		EstiloHq.botao(texto_sair, _confirmar, EstiloHq.CINZA),
	]
	for b in botoes:
		v.add_child(b)
	botoes[foco].grab_focus()


func _abrir(qual: int) -> void:
	_caixa.hide()
	_cartao.hide()
	if qual == 1:
		var t := TelaOpcoes.new()
		t.mudou.connect(opcao_mudou.emit)
		_por_cima = t
	else:
		_por_cima = TelaControles.new()
	_por_cima.connect("voltar", func() -> void:
		_por_cima = null
		_cartao.show()
		_inicio(qual))
	add_child(_por_cima)


func _confirmar() -> void:
	var v := _nova_caixa()
	v.add_child(EstiloHq.faixa("SAIR AGORA?", 46, EstiloHq.ROSA, 20.0))
	var l := EstiloHq.texto(perde, 19, EstiloHq.CREME, false)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var fica := EstiloHq.botao("Ficar no jogo", _inicio.bind(3))
	v.add_child(fica)
	v.add_child(EstiloHq.botao("Sair", sair.emit, EstiloHq.CINZA))
	fica.grab_focus()


func _input(event: InputEvent) -> void:
	# com Opções ou Controles abertos, o Esc é deles
	if is_instance_valid(_por_cima) or not EstiloHq.apertou_esc(event):
		return
	get_viewport().set_input_as_handled()
	continuar.emit()
