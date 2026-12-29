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
var _fundo: ColorRect
var _caixa: Control
var _por_cima: Control


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fundo = EstiloHq.fundo(0.6)
	add_child(_fundo)
	_inicio()


func _nova_caixa() -> VBoxContainer:
	if is_instance_valid(_caixa):
		_fundo.remove_child(_caixa)
		_caixa.queue_free()
	var v := EstiloHq.painel(_fundo, 420)
	_caixa = _fundo.get_child(-1)
	return v


func _inicio(foco := 0) -> void:
	var v := _nova_caixa()
	v.add_child(EstiloHq.titulo("PAUSA", 40))
	if aviso != "":
		var l := EstiloHq.texto(aviso, 16)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var botoes: Array[Button] = [
		EstiloHq.botao("Continuar", continuar.emit),
		EstiloHq.botao("Opções", _abrir.bind(1), EstiloHq.MENTA),
		EstiloHq.botao("Controles", _abrir.bind(2), EstiloHq.MENTA),
		EstiloHq.botao(texto_sair, _confirmar, EstiloHq.CINZA),
	]
	for b in botoes:
		v.add_child(b)
	botoes[foco].grab_focus()


func _abrir(qual: int) -> void:
	_caixa.hide()
	if qual == 1:
		var t := TelaOpcoes.new()
		t.mudou.connect(opcao_mudou.emit)
		_por_cima = t
	else:
		_por_cima = TelaControles.new()
	_por_cima.connect("voltar", func() -> void:
		_por_cima = null
		_inicio(qual))
	add_child(_por_cima)


func _confirmar() -> void:
	var v := _nova_caixa()
	v.add_child(EstiloHq.titulo("Sair agora?", 32))
	var l := EstiloHq.texto(perde, 17)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var fica := EstiloHq.botao("Ficar no jogo", _inicio.bind(3))
	v.add_child(fica)
	v.add_child(EstiloHq.botao("Sair", sair.emit, EstiloHq.ROSA))
	fica.grab_focus()


func _input(event: InputEvent) -> void:
	# com Opções ou Controles abertos, o Esc é deles
	if is_instance_valid(_por_cima) or not EstiloHq.apertou_esc(event):
		return
	get_viewport().set_input_as_handled()
	continuar.emit()
