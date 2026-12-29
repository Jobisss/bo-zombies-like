class_name TelaControles
extends ColorRect
## Todas as teclas do jogo numa tela só (menu principal e pausa).

signal voltar

const COLUNAS := [
	["Andar", [
		[["W", "A", "S", "D"], "Andar"],
		[["Shift"], "Correr"],
		[["Espaço"], "Pular"],
		[["Ctrl"], "Agachar"],
	], "Usar", [
		[["E"], "Comprar, abrir, falar"],
		[["E"], "Segurar: consertar janela"],
		[["Esc"], "Pausar"],
		[["F11"], "Tela cheia"],
	]],
	["Armas", [
		[["Botão esquerdo"], "Atirar"],
		[["Botão direito"], "Mirar"],
		[["R"], "Recarregar"],
		[["F"], "Facada"],
		[["G"], "Especial (2º turbo)"],
	], "Trocar de arma", [
		[["1", "a", "5"], "Escolher pelo número"],
		[["Roda do mouse"], "Próxima ou anterior"],
		[["Q", "ou", "Tab"], "Segurar: roda de armas"],
	]],
]


func _ready() -> void:
	color = Color(EstiloHq.NANQUIM, 0.6)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := EstiloHq.painel(self, 900)
	v.add_child(EstiloHq.faixa("CONTROLES"))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 40)
	v.add_child(h)
	for c: Array in COLUNAS:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 9)
		h.add_child(col)
		for k in range(0, c.size(), 2):
			col.add_child(EstiloHq.secao(c[k], [EstiloHq.LILAS, EstiloHq.MENTA, EstiloHq.ROSA, EstiloHq.AMARELO][h.get_child_count() * 2 - 2 + k / 2]))
			for l: Array in c[k + 1]:
				col.add_child(_linha(l[0], l[1]))
	var ok := EstiloHq.botao("Pronto", _fechar, EstiloHq.AMARELO, 20)
	v.add_child(ok)
	ok.grab_focus()


func _linha(teclas: Array, faz: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var t := HBoxContainer.new()
	t.custom_minimum_size.x = 160
	t.add_theme_constant_override("separation", 5)
	for nome: String in teclas:
		t.add_child(EstiloHq.texto(nome, 15) if nome in ["a", "ou"] else EstiloHq.tecla(nome))
	h.add_child(t)
	h.add_child(EstiloHq.texto(faz, 17, EstiloHq.TINTA, false))
	return h


func _fechar() -> void:
	voltar.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if EstiloHq.apertou_esc(event):
		get_viewport().set_input_as_handled()
		_fechar()
