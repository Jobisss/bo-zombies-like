class_name MenuPausa
extends CanvasLayer
## Esc no jogo aberto pelo menu. Na história o jogo para; no multiplayer ele continua (os amigos não
## esperam) e só o meu jogador fica parado.

signal continuar
signal sair

var texto_sair := "Voltar ao menu"
var aviso := ""


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	var f := EstiloHq.fundo(0.6)
	add_child(f)
	var v := EstiloHq.painel(f, 420)
	v.add_child(EstiloHq.titulo("PAUSA", 40))
	if aviso != "":
		v.add_child(EstiloHq.texto(aviso, 16))
	var b := EstiloHq.botao("Continuar", continuar.emit)
	v.add_child(b)
	v.add_child(EstiloHq.botao(texto_sair, sair.emit, EstiloHq.LILAS))
	b.grab_focus()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		continuar.emit()
