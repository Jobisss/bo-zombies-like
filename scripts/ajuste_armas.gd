class_name AjusteArmas
extends PanelContainer
## Painel F2 (no modo de teste): mexe nos números da arma ao vivo e salva em dados/armas.json.

signal fechou

const LARGURA := 380.0

var atirador: Atirador
var _escolha: OptionButton
var _modo: OptionButton
var _infinita: CheckBox
var _linhas: Dictionary = {}
var _aviso: Label
var _atualizando := false


func _ready() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = -LARGURA
	offset_top = 34
	visible = false
	var rolar := ScrollContainer.new()
	rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(rolar)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	rolar.add_child(col)

	var titulo := Label.new()
	titulo.text = "Ajuste das armas (F2)"
	col.add_child(titulo)
	var ajuda := Label.new()
	ajuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ajuda.text = "Clique esquerdo para atirar, direito para mirar, R para recarregar e F para usar a faca.\nUse os números ou a roda para trocar de arma. N ativa o voo livre. F3 alterna o medidor. Esc ou F1 volta ao Montador."
	ajuda.add_theme_font_size_override("font_size", 13)
	col.add_child(ajuda)
	_escolha = OptionButton.new()
	_escolha.item_selected.connect(func(i: int) -> void:
		if atirador:
			atirador.trocar_para(i))
	col.add_child(_escolha)
	_modo = OptionButton.new()
	_modo.add_item("Semi (1 tiro por clique)")
	_modo.add_item("Automática (segurar)")
	_modo.item_selected.connect(func(i: int) -> void:
		if atirador and not _atualizando:
			atirador.arma()["modo"] = "semi" if i == 0 else "auto")
	col.add_child(_modo)
	var cartucho := CheckBox.new()
	cartucho.text = "Recarrega 1 cartucho por vez"
	cartucho.toggled.connect(func(v: bool) -> void:
		if atirador and not _atualizando:
			atirador.arma()["por_cartucho"] = v)
	_linhas["por_cartucho"] = cartucho
	col.add_child(cartucho)
	_infinita = CheckBox.new()
	_infinita.text = "Munição de reserva infinita"
	_infinita.button_pressed = true
	_infinita.toggled.connect(func(v: bool) -> void:
		if atirador:
			atirador.municao_infinita = v)
	col.add_child(_infinita)
	_montar_sangue(col)

	for item in Armas.AJUSTAVEIS:
		var chave: String = item[0]
		var nome := Label.new()
		nome.add_theme_font_size_override("font_size", 13)
		col.add_child(nome)
		var s := HSlider.new()
		s.min_value = item[2]
		s.max_value = item[3]
		s.step = item[4]
		s.custom_minimum_size = Vector2(0, 18)
		s.value_changed.connect(func(v: float) -> void: _mudou(chave, v, nome, item[1]))
		col.add_child(s)
		_linhas[chave] = [s, nome, item[1]]

	var botoes := HBoxContainer.new()
	var salvar := Button.new()
	salvar.text = "Salvar armas"
	salvar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	salvar.pressed.connect(_salvar)
	botoes.add_child(salvar)
	var fechar := Button.new()
	fechar.text = "Fechar (F2)"
	fechar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fechar.pressed.connect(func() -> void: fechou.emit())
	botoes.add_child(fechar)
	col.add_child(botoes)
	_aviso = Label.new()
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso.custom_minimum_size = Vector2(LARGURA - 30, 0)
	_aviso.add_theme_color_override("font_color", Color(0.4, 0.9, 0.5))
	col.add_child(_aviso)


## Sangue: quantidade (0 = desligado, 200% = o dobro) e modo confete. Fica salvo no PC.
func _montar_sangue(col: VBoxContainer) -> void:
	Sangue.carregar_opcoes()
	var nome := Label.new()
	nome.add_theme_font_size_override("font_size", 13)
	col.add_child(nome)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 2.0
	s.step = 0.1
	s.custom_minimum_size = Vector2(0, 18)
	var rotulo := func(v: float) -> void:
		nome.text = "Sangue: %d%%%s" % [roundi(v * 100.0), " (desligado)" if v <= 0.0 else ""]
	s.value = Sangue.intensidade
	rotulo.call(s.value)
	s.value_changed.connect(func(v: float) -> void:
		Sangue.intensidade = v
		rotulo.call(v)
		Sangue.salvar_opcoes())
	col.add_child(s)
	var confete := CheckBox.new()
	confete.text = "Confete no lugar do sangue"
	confete.button_pressed = Sangue.confete
	confete.toggled.connect(func(v: bool) -> void:
		Sangue.confete = v
		Sangue.salvar_opcoes())
	col.add_child(confete)
	col.add_child(HSeparator.new())


func ligar(p: Atirador) -> void:
	atirador = p
	atirador.municao_infinita = _infinita.button_pressed
	atirador.arma_trocada.connect(atualizar)
	_escolha.clear()
	for a in atirador.armas:
		_escolha.add_item(a["nome"])
	atualizar()


func atualizar() -> void:
	if atirador == null:
		return
	_atualizando = true
	_infinita.set_pressed_no_signal(atirador.municao_infinita)
	var a := atirador.arma()
	_escolha.select(atirador.indice)
	_modo.select(0 if a["modo"] == "semi" else 1)
	(_linhas["por_cartucho"] as CheckBox).button_pressed = bool(a["por_cartucho"])
	for item in Armas.AJUSTAVEIS:
		var linha: Array = _linhas[item[0]]
		(linha[0] as HSlider).value = float(a[item[0]])
		_rotulo(linha[1], linha[2], float(a[item[0]]))
	_atualizando = false


func _mudou(chave: String, v: float, nome: Label, texto: String) -> void:
	_rotulo(nome, texto, v)
	if _atualizando or atirador == null:
		return
	var a := atirador.arma()
	a[chave] = int(v) if chave in ["pente", "bagos", "penetracao", "dano", "rpm", "alcance"] else v
	if chave == "pente":
		atirador.ajustar_municao()


func _rotulo(l: Label, texto: String, v: float) -> void:
	l.text = "%s: %s" % [texto, str(snappedf(v, 0.001))]


func _salvar() -> void:
	if atirador == null:
		return
	var caminho := Armas.salvar(atirador.armas)
	_aviso.text = ("Salvo em %s" % caminho) if caminho != "" else "Não consegui salvar."
