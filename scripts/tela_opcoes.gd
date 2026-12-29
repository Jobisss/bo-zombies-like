class_name TelaOpcoes
extends ColorRect
## Opções do jogo: abre por cima do menu principal e da pausa. Cada mudança vale na hora; o arquivo
## só é gravado ao fechar.

signal mudou(chave: String)
signal voltar

const TelaPS1 = preload("res://scripts/tela_ps1.gd")
## [chave, nome, menor, maior, passo, jeito de escrever o valor]
const MOUSE := [
	["mouse/sensibilidade", "Sensibilidade", 0.1, 3.0, 0.05, "x"],
	["mouse/mirando", "Ao mirar", 0.2, 2.0, 0.05, "x"],
	["camera/campo", "Campo de visão", 65.0, 100.0, 1.0, "graus"],
	["camera/tremor", "Tremor da tela", 0.0, 1.0, 0.05, "%"],
]
const SOM := [
	["som/geral", "Geral", 0.0, 1.0, 0.05, "%"],
	["som/musica", "Música", 0.0, 1.0, 0.05, "%"],
	["som/efeitos", "Efeitos e vozes", 0.0, 1.0, 0.05, "%"],
]
const NOMES_NITIDEZ := {360: "Baixa", 540: "Média", 720: "Alta", 0: "Máxima"}

var linhas := {}  # chave -> controle (para quem quiser atualizar por fora)
var _colunas: HBoxContainer


func _ready() -> void:
	color = Color(EstiloHq.NANQUIM, 0.6)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := EstiloHq.painel(self, 900)
	v.add_child(EstiloHq.faixa("OPÇÕES"))
	_colunas = HBoxContainer.new()
	_colunas.add_theme_constant_override("separation", 40)
	v.add_child(_colunas)
	_montar()
	var pe := HBoxContainer.new()
	pe.add_theme_constant_override("separation", 26)
	v.add_child(pe)
	var padrao := EstiloHq.botao("Voltar ao padrão", _tudo_padrao, EstiloHq.CINZA, 17)
	pe.add_child(padrao)
	var ok := EstiloHq.botao("Pronto", _fechar, EstiloHq.AMARELO, 20)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pe.add_child(ok)
	ok.grab_focus()


func _montar() -> void:
	for f in _colunas.get_children():
		_colunas.remove_child(f)
		f.queue_free()
	linhas.clear()
	var a := _coluna()
	a.add_child(EstiloHq.secao("Mouse e câmera"))
	for l: Array in MOUSE:
		_deslizante(a, l)
	_chave(a, "mouse/inverter", "Inverter o eixo vertical")
	var b := _coluna()
	b.add_child(EstiloHq.secao("Som", EstiloHq.MENTA))
	for l: Array in SOM:
		_deslizante(b, l)
	b.add_child(EstiloHq.secao("Tela", EstiloHq.AMARELO))
	_chave(b, "tela/cheia", "Tela cheia")
	_chave(b, "tela/vsync", "Sincronizar com o monitor")
	_nitidez(b)


func _coluna() -> VBoxContainer:
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override("separation", 12)
	_colunas.add_child(c)
	return c


func _linha(pai: Control, nome: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = 34
	h.add_theme_constant_override("separation", 10)
	pai.add_child(h)
	var l := EstiloHq.texto(nome, 17, EstiloHq.TINTA, false)
	l.custom_minimum_size.x = 150
	h.add_child(l)
	return h


static func escrever(v: float, jeito: String) -> String:
	match jeito:
		"%":
			return "%d%%" % roundi(v * 100.0)
		"graus":
			return "%d°" % roundi(v)
	return ("%.2f" % v).replace(".", ",")


func _deslizante(pai: Control, l: Array) -> void:
	var h := _linha(pai, l[1])
	var s := EstiloHq.deslizante(l[2], l[3], l[4], Opcoes.pegar(l[0]))
	h.add_child(s)
	var valor := EstiloHq.texto(escrever(s.value, l[5]), 17, EstiloHq.TINTA, false)
	valor.custom_minimum_size.x = 52
	valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(valor)
	linhas[l[0]] = s
	s.value_changed.connect(func(v: float) -> void:
		valor.text = escrever(v, l[5])
		_mudar(l[0], v))


func _chave(pai: Control, chave: String, nome: String) -> void:
	var h := _linha(pai, nome)
	(h.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := EstiloHq.botao("", Callable(), EstiloHq.CINZA, 16)
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(84, 34)
	# a janela pode ter mudado por fora (F11)
	b.button_pressed = Opcoes.tela_cheia() if chave == "tela/cheia" else Opcoes.pegar(chave)
	var pintar := func(sim: bool) -> void:
		b.text = "Sim" if sim else "Não"
		EstiloHq.pintar(b, EstiloHq.MENTA if sim else EstiloHq.CINZA, 4)
	pintar.call(b.button_pressed)
	b.toggled.connect(func(sim: bool) -> void:
		pintar.call(sim)
		_mudar(chave, sim))
	h.add_child(b)
	linhas[chave] = b


## Quatro botões lado a lado: resolução em que o mundo é desenhado (menos = mais leve).
func _nitidez(pai: Control) -> void:
	var h := _linha(pai, "Nitidez")
	(h.get_child(0) as Control).custom_minimum_size.x = 66
	h.add_theme_constant_override("separation", 6)
	var botoes := {}
	var pintar := func() -> void:
		for a: int in botoes:
			EstiloHq.pintar(botoes[a], EstiloHq.MENTA if a == int(Opcoes.pegar("tela/altura")) else EstiloHq.CINZA, 4)
	for a: int in TelaPS1.ALTURAS:
		var b := EstiloHq.botao(NOMES_NITIDEZ[a], func() -> void:
			_mudar("tela/altura", a)
			pintar.call(), EstiloHq.CINZA, 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 34
		h.add_child(b)
		botoes[a] = b
	pintar.call()
	pai.add_child(EstiloHq.texto("Jogo pesado? Baixe a nitidez.", 14, Color(EstiloHq.TINTA, 0.75), false))
	linhas["tela/altura"] = botoes


func _mudar(chave: String, valor: Variant) -> void:
	Opcoes.mudar(chave, valor)
	mudou.emit(chave)


func _tudo_padrao() -> void:
	for chave: String in Opcoes.PADRAO:
		if Opcoes.pegar(chave) != Opcoes.PADRAO[chave]:
			_mudar(chave, Opcoes.PADRAO[chave])
	_montar()


func _fechar() -> void:
	Opcoes.salvar()
	voltar.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if EstiloHq.apertou_esc(event):
		get_viewport().set_input_as_handled()
		_fechar()
