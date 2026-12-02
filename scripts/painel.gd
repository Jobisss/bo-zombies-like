class_name Painel
extends CanvasLayer
## Painel lateral do Montador de Mapa: ferramentas, catálogo com busca,
## propriedades do pincel ou da seleção (variante, cor, tamanho, giro, preço, rótulo)
## e salvar / abrir / testar.

signal pediu_salvar(nome: String)
signal pediu_carregar(nome: String)
signal pediu_limpar
signal pediu_testar
signal pediu_tela_cheia
signal pediu_estande
signal pediu_andar(delta: int)
signal pediu_vista
## Liga/desliga as sombras falsas: contato = mancha embaixo das peças, sol = sombra esticada na direção do sol.
signal pediu_sombras(contato: bool, sol: bool)
signal pediu_luz(por_pixel: bool, reais: int, circulos: bool)

const LARGURA := 300.0
const AJUDA := """FERRAMENTAS
1 Colocar · 2 Selecionar · 3 Sala

COLOCAR
Esq: coloca (arraste para repetir)
Shift+arrastar: preenche área / fila de paredes
Dir: apaga (arraste para apagar vários)
R: gira (passo escolhido no painel) · Shift+R: gira para o outro lado
Shift+roda: gira 15° · Ctrl+roda: gira 1°
T: troca variante · P: conta-gotas (copia a peça sob o mouse)

SELECIONAR
Esq: escolhe · Shift+Esq: soma à seleção
Arrastar a peça: move · arrastar no vazio: caixa de seleção
R / Shift+R: gira · Q / E: sobe / desce
Del ou X: apaga · Ctrl+A: tudo do andar
Ctrl+C ou Ctrl+D: copia e vira CARIMBO (cada clique
coloca o grupo de novo; R e Shift+roda giram; Esc sai)
Ctrl+V: carimba uma vez onde está o mouse

TEXTURA E GRAFITE
Selecione paredes (ou pisos) e escolha a Textura no painel.
Grafite: selecione uma ou várias paredes em fila e escolha
o Grafite; o tamanho Preencher estica por todas elas.
Depois, Mover (Shift = 50 cm) e Largura ajustam o grafite livre.
Imagens novas: ponha .png em dados/texturas ou dados/grafites.

TETO: a laje tem "Cor do teto" (a parte de baixo dela).

LUZ: aba Iluminação. No andar da luz, aponte para o teto: ela
gruda embaixo da laje de cima (grade azul). Trilho: campo Spots.
Luminária selecionada: Q / E sobe e desce.

PEÇAS DE PAREDE (ar-condicionado, cortina, mapa...)
Passe o mouse na parede: aparece uma grade nela e a peça
gruda na face, virada para fora. Grade de até 25 cm.
Selecionada, Q / E sobe e desce na parede.

SALA
Arraste um retângulo: piso + paredes em volta

GERAL
Ctrl+Z: desfazer · Ctrl+Y: refazer · Ctrl+S: salvar
Shift+Q / Shift+E: desce / sobe de andar
M: câmera livre (voa dentro das salas: meio olha,
   WASD anda, Z/C desce/sobe, roda vai para a frente)
K: paredes na frente da câmera transparentes
Q / E: ajuste fino da altura (0,25 m)
G: grade (1 m · 50 · 25 · 10 · 5 cm · livre · 2 m)
H: liga/desliga pousar em cima de outras peças
U: andar de cima escondido / fantasma fraco / forte
V: vista 3D / de cima · F: centralizar
Botão do meio ou Alt+Esq: gira a câmera
Shift+meio: arrasta · Z / C: gira 45° · roda: zoom
WASD: anda com a vista (Shift: rápido)
F1: entrar no mapa · F11: tela cheia"""

var construtor: Construtor

var _caixa: PanelContainer
var _abas: TabContainer
var _listas: Dictionary = {}
var _busca: LineEdit
var _botoes_ferramenta: Array[Button] = []
var _opt_grade: OptionButton
var _empilhar: CheckBox
var _sombra_contato: CheckBox
var _luz_pixel: CheckBox
var _luz_circulos: CheckBox
var _opt_luz_reais: OptionButton
const OPCOES_LUZ_REAIS: Array[int] = [0, 2, 4, 8]
var _sombra_sol: CheckBox
var _desfazer: Button
var _refazer: Button
var _titulo_props: Label
var _linha_variante: HBoxContainer
var _opt_variante: OptionButton
var _cor: ColorPickerButton
var _cor_normal: Button
var _linha_teto: HBoxContainer
var _cor_teto: ColorPickerButton
var _teto_igual: Button
var _spins_tam: Array[SpinBox] = []
var _linha_tam: VBoxContainer
var _spin_giro: SpinBox
var _linha_preco: HBoxContainer
var _spin_preco: SpinBox
var _linha_rotulo: HBoxContainer
var _edit_rotulo: LineEdit
var _linha_selecao: HBoxContainer
var _linha_carimbo: HBoxContainer
var _linha_cor: HBoxContainer
var _linha_textura: HBoxContainer
var _opt_textura: OptionButton
var _caixa_grafite: VBoxContainer
var _opt_grafite: OptionButton
var _opt_tam_grafite: OptionButton
var _caixa_ajuste_grafite: VBoxContainer
var _spin_larg_grafite: SpinBox
var _opt_andar_cima: OptionButton
var _linha_degraus: HBoxContainer
var _spin_degraus: SpinBox
var _txt_degrau: Label
var _cache_imagens: Dictionary = {}
var _botao_livre: Button
var _corte: CheckBox
var _opt_passo_giro: OptionButton
var _edit_nome: LineEdit
var _lista_mapas: OptionButton
## Preenchido pelo main: devolve os nomes dos mapas salvos (sem .json).
var listar_mapas: Callable = func() -> Array: return []
var _rotulo_andar: Label
var _botao_vista: Button
var _aviso: Label
var _ajuda: Label
var _estado: Label
var _atualizando := false


func _ready() -> void:
	_caixa = PanelContainer.new()
	_caixa.anchor_bottom = 1.0
	_caixa.offset_right = LARGURA
	add_child(_caixa)

	var margem := MarginContainer.new()
	for lado in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 8)
	_caixa.add_child(margem)

	var rolar := ScrollContainer.new()
	rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margem.add_child(rolar)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 5)
	rolar.add_child(col)

	var titulo := Label.new()
	titulo.text = "Montador de Mapa"
	titulo.add_theme_font_size_override("font_size", 18)
	col.add_child(titulo)

	# ------------------------------------------------ ferramentas e desfazer
	var grupo := ButtonGroup.new()
	var linha_f := HBoxContainer.new()
	var nomes := ["1 Colocar", "2 Selecionar", "3 Sala"]
	for i in nomes.size():
		var b := _botao(nomes[i], func() -> void: construtor.set_ferramenta(i))
		b.toggle_mode = true
		b.button_group = grupo
		b.tooltip_text = ["Coloca a peça escolhida no catálogo", "Escolhe, move, gira, copia e apaga peças já colocadas", "Arraste um retângulo para criar piso e paredes"][i]
		_botoes_ferramenta.append(b)
		linha_f.add_child(b)
	col.add_child(linha_f)
	_opt_grade = OptionButton.new()
	for p in Construtor.PASSOS:
		_opt_grade.add_item("Livre (sem grade)" if p == 0.0 else ("%d cm" % roundi(p * 100) if p < 1.0 else "%d m" % roundi(p)))
	_opt_grade.tooltip_text = "Tamanho do encaixe ao colocar e mover (tecla G)"
	_opt_grade.item_selected.connect(func(i: int) -> void:
		if not _atualizando:
			construtor.set_passo(Construtor.PASSOS[i]))
	col.add_child(_linha("Grade", _opt_grade))
	_empilhar = CheckBox.new()
	_empilhar.text = "Pousar em cima de outras peças (H)"
	_empilhar.tooltip_text = "Com o mouse sobre uma mesa, a peça vai para cima do tampo"
	_empilhar.focus_mode = Control.FOCUS_NONE
	_empilhar.toggled.connect(func(v: bool) -> void:
		if not _atualizando:
			construtor.empilhar = v)
	col.add_child(_empilhar)
	var linha_h := HBoxContainer.new()
	_desfazer = _botao("↶ Desfazer", func() -> void: construtor.desfazer())
	_refazer = _botao("↷ Refazer", func() -> void: construtor.refazer())
	linha_h.add_child(_desfazer)
	linha_h.add_child(_refazer)
	col.add_child(linha_h)

	# ------------------------------------------------ catálogo
	_busca = LineEdit.new()
	_busca.placeholder_text = "Buscar peça..."
	_busca.clear_button_enabled = true
	_busca.text_changed.connect(func(_t: String) -> void: _preencher_catalogo())
	_busca.text_submitted.connect(func(_t: String) -> void: _busca.release_focus())
	col.add_child(_busca)
	_abas = TabContainer.new()
	_abas.custom_minimum_size = Vector2(0, 190)
	col.add_child(_abas)
	for cat in Catalogo.CATEGORIAS:
		var lista := ItemList.new()
		lista.name = cat
		lista.item_selected.connect(func(i: int) -> void: construtor.escolher_peca(lista.get_item_metadata(i)))
		_abas.add_child(lista)
		_listas[cat] = lista
	_preencher_catalogo()

	# ------------------------------------------------ propriedades
	col.add_child(HSeparator.new())
	_titulo_props = Label.new()
	_titulo_props.add_theme_color_override("font_color", Color("#F7D154"))
	_titulo_props.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_titulo_props.custom_minimum_size = Vector2(LARGURA - 30, 0)
	col.add_child(_titulo_props)

	_opt_variante = OptionButton.new()
	_opt_variante.item_selected.connect(func(i: int) -> void: _mudou("variante", i))
	_linha_variante = _linha("Variante", _opt_variante)
	col.add_child(_linha_variante)

	_cor = ColorPickerButton.new()
	_cor.edit_alpha = false
	_cor.custom_minimum_size = Vector2(0, 26)
	_cor.color_changed.connect(func(c: Color) -> void: _mudou("cor", c.to_html(false)))
	_cor_normal = Button.new()
	_cor_normal.text = "Normal"
	_cor_normal.tooltip_text = "Volta para a cor normal da peça"
	_cor_normal.focus_mode = Control.FOCUS_NONE
	_cor_normal.pressed.connect(func() -> void: _mudou("cor", ""))
	_linha_cor = _linha("Cor", _cor)
	_linha_cor.add_child(_cor_normal)
	col.add_child(_linha_cor)

	_cor_teto = ColorPickerButton.new()
	_cor_teto.edit_alpha = false
	_cor_teto.custom_minimum_size = Vector2(0, 26)
	_cor_teto.tooltip_text = "Cor da parte de baixo da laje: o teto de quem está no andar de baixo"
	_cor_teto.get_picker().add_preset(Color("#A8E6C3"))
	_cor_teto.get_picker().add_preset(Color("#7CCB7A"))
	_cor_teto.get_picker().add_preset(Color("#F4F4F4"))
	_cor_teto.get_picker().add_preset(Color("#2B2D31"))
	_cor_teto.color_changed.connect(func(c: Color) -> void: _mudou("cor_teto", c.to_html(false)))
	_teto_igual = Button.new()
	_teto_igual.text = "Igual"
	_teto_igual.tooltip_text = "O teto volta a ter a mesma cor da laje"
	_teto_igual.focus_mode = Control.FOCUS_NONE
	_teto_igual.pressed.connect(func() -> void: _mudou("cor_teto", ""))
	_linha_teto = _linha("Cor do teto", _cor_teto)
	_linha_teto.add_child(_teto_igual)
	col.add_child(_linha_teto)

	_opt_textura = OptionButton.new()
	_opt_textura.tooltip_text = "Textura que cobre a peça inteira (some .png em dados/texturas para ter mais)"
	_opt_textura.focus_mode = Control.FOCUS_NONE
	_opt_textura.button_down.connect(func() -> void: _encher_imagens(_opt_textura, Catalogo.PASTA_TEXTURAS, "Lisa (sem textura)"))
	_opt_textura.item_selected.connect(func(i: int) -> void: _mudou("textura", _opt_textura.get_item_metadata(i)))
	_linha_textura = _linha("Textura", _opt_textura)
	col.add_child(_linha_textura)

	_caixa_grafite = VBoxContainer.new()
	_opt_grafite = OptionButton.new()
	_opt_grafite.tooltip_text = "Grafite por cima das paredes selecionadas. Paredes em fila dividem um grafite só."
	_opt_grafite.focus_mode = Control.FOCUS_NONE
	_opt_grafite.button_down.connect(func() -> void: _encher_imagens(_opt_grafite, Catalogo.PASTA_GRAFITES, "Nenhum"))
	_opt_grafite.item_selected.connect(func(_i: int) -> void: _mudou_grafite())
	_caixa_grafite.add_child(_linha("Grafite", _opt_grafite))
	var linha_gr := HBoxContainer.new()
	_opt_tam_grafite = OptionButton.new()
	for t in Construtor.TAMANHOS_GRAFITE:
		_opt_tam_grafite.add_item(t)
	_opt_tam_grafite.select(1)
	_opt_tam_grafite.tooltip_text = "Preencher: estica o grafite em todas as paredes selecionadas"
	_opt_tam_grafite.focus_mode = Control.FOCUS_NONE
	_opt_tam_grafite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_opt_tam_grafite.item_selected.connect(func(_i: int) -> void: _mudou_grafite())
	linha_gr.add_child(_opt_tam_grafite)
	var b_virar := _botao("Virar lado", func() -> void: construtor.virar_grafite())
	b_virar.tooltip_text = "Passa o grafite para o outro lado da parede"
	linha_gr.add_child(b_virar)
	_caixa_grafite.add_child(linha_gr)
	# ajuste fino: mover e largura exata (Shift = passo maior)
	_caixa_ajuste_grafite = VBoxContainer.new()
	var linha_mover := HBoxContainer.new()
	var passo := func() -> float: return 0.5 if Input.is_key_pressed(KEY_SHIFT) else 0.1
	for b in [["Esq", -1, 0], ["Dir", 1, 0], ["Sobe", 0, 1], ["Desce", 0, -1]]:
		var bt := _botao(b[0], func() -> void:
			var pa: float = passo.call()
			construtor.ajustar_grafite(b[1] * pa, b[2] * pa))
		bt.tooltip_text = "Move o grafite 10 cm (com Shift: 50 cm)"
		linha_mover.add_child(bt)
	_caixa_ajuste_grafite.add_child(_linha("Mover", linha_mover))
	_spin_larg_grafite = SpinBox.new()
	_spin_larg_grafite.min_value = 0.1
	_spin_larg_grafite.max_value = 100
	_spin_larg_grafite.step = 0.05
	_spin_larg_grafite.suffix = "m"
	_spin_larg_grafite.select_all_on_focus = true
	_spin_larg_grafite.tooltip_text = "Largura do grafite em metros; a altura acompanha sem esticar"
	_spin_larg_grafite.value_changed.connect(func(v: float) -> void:
		if not _atualizando:
			construtor.definir_largura_grafite(v))
	_caixa_ajuste_grafite.add_child(_linha("Largura", _spin_larg_grafite))
	_caixa_grafite.add_child(_caixa_ajuste_grafite)
	col.add_child(_caixa_grafite)

	_linha_tam = VBoxContainer.new()
	var rot_tam := HBoxContainer.new()
	var lt := Label.new()
	lt.text = "Tamanho (m): largura · altura · fundo"
	lt.add_theme_font_size_override("font_size", 13)
	lt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rot_tam.add_child(lt)
	var reset := Button.new()
	reset.text = "1:1"
	reset.tooltip_text = "Volta ao tamanho original"
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(func() -> void: _mudou("escala", Vector3.ONE))
	rot_tam.add_child(reset)
	_linha_tam.add_child(rot_tam)
	var spins := HBoxContainer.new()
	for k in 3:
		var s := SpinBox.new()
		s.min_value = 0.01
		s.max_value = 100.0
		s.step = 0.01
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.select_all_on_focus = true
		s.value_changed.connect(func(_v: float) -> void: _mudou_tamanho())
		_spins_tam.append(s)
		spins.add_child(s)
	_linha_tam.add_child(spins)
	col.add_child(_linha_tam)

	_spin_degraus = SpinBox.new()
	_spin_degraus.min_value = 1
	_spin_degraus.max_value = 60
	_spin_degraus.step = 1
	_spin_degraus.select_all_on_focus = true
	_spin_degraus.tooltip_text = "Quantos degraus a escada tem, no tamanho que ela estiver"
	_spin_degraus.value_changed.connect(func(v: float) -> void: _mudou("degraus", int(v)))
	_linha_degraus = _linha("Degraus", _spin_degraus)
	_txt_degrau = Label.new()
	_txt_degrau.add_theme_font_size_override("font_size", 12)
	_linha_degraus.add_child(_txt_degrau)
	col.add_child(_linha_degraus)

	_spin_giro = SpinBox.new()
	_spin_giro.min_value = -360
	_spin_giro.max_value = 360
	_spin_giro.step = 1
	_spin_giro.suffix = "°"
	_spin_giro.value_changed.connect(func(v: float) -> void: _mudou("giro", v))
	col.add_child(_linha("Giro", _spin_giro))
	var linha_g := HBoxContainer.new()
	linha_g.add_child(_botao("⟲", func() -> void: _girar(-1.0)))
	_opt_passo_giro = OptionButton.new()
	for g in Construtor.PASSOS_GIRO:
		_opt_passo_giro.add_item("de %d° em %d°" % [roundi(g), roundi(g)])
	_opt_passo_giro.tooltip_text = "Quanto a tecla R e os botões giram"
	_opt_passo_giro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_opt_passo_giro.item_selected.connect(func(i: int) -> void:
		if not _atualizando:
			construtor.passo_giro = Construtor.PASSOS_GIRO[i]
			construtor.estado_mudou.emit())
	linha_g.add_child(_opt_passo_giro)
	linha_g.add_child(_botao("⟳", func() -> void: _girar(1.0)))
	col.add_child(linha_g)

	_spin_preco = SpinBox.new()
	_spin_preco.min_value = 0
	_spin_preco.max_value = 99999
	_spin_preco.step = 50
	_spin_preco.value_changed.connect(func(v: float) -> void: _mudou("preco", int(v)))
	_linha_preco = _linha("Preço", _spin_preco)
	col.add_child(_linha_preco)

	_edit_rotulo = LineEdit.new()
	_edit_rotulo.text_changed.connect(func(t: String) -> void: _mudou("rotulo", t))
	_edit_rotulo.text_submitted.connect(func(_t: String) -> void: _edit_rotulo.release_focus())
	_linha_rotulo = _linha("Rótulo", _edit_rotulo)
	col.add_child(_linha_rotulo)

	_linha_selecao = HBoxContainer.new()
	var b_copiar := _botao("Copiar (carimbo)", func() -> void: construtor.copiar())
	b_copiar.tooltip_text = "Ctrl+C: o grupo selecionado vira o pincel; cada clique coloca ele de novo"
	_linha_selecao.add_child(b_copiar)
	_linha_selecao.add_child(_botao("Apagar", func() -> void: construtor.apagar_selecao()))
	col.add_child(_linha_selecao)
	_linha_carimbo = HBoxContainer.new()
	_linha_carimbo.add_child(_botao("Sair do carimbo (Esc)", func() -> void: construtor.sair_do_carimbo()))
	col.add_child(_linha_carimbo)

	# ------------------------------------------------ mapa
	col.add_child(HSeparator.new())
	_edit_nome = LineEdit.new()
	_edit_nome.text = "mapa_01"
	_edit_nome.text_submitted.connect(func(_t: String) -> void: _edit_nome.release_focus())
	col.add_child(_linha("Mapa", _edit_nome))
	_lista_mapas = OptionButton.new()
	_lista_mapas.focus_mode = Control.FOCUS_NONE
	_lista_mapas.tooltip_text = "Escolha um mapa salvo para abrir"
	_lista_mapas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# atualiza a lista na hora de abrir (pega mapas salvos agora há pouco)
	_lista_mapas.button_down.connect(atualizar_lista_mapas)
	_lista_mapas.item_selected.connect(_escolheu_mapa)
	col.add_child(_linha("Abrir", _lista_mapas))

	var linha1 := HBoxContainer.new()
	linha1.add_child(_botao("Salvar", func() -> void: pediu_salvar.emit(nome_mapa())))
	linha1.add_child(_botao("Abrir", func() -> void: pediu_carregar.emit(nome_mapa())))
	col.add_child(linha1)
	var linha2 := HBoxContainer.new()
	linha2.add_child(_botao("Limpar tudo", func() -> void: pediu_limpar.emit()))
	linha2.add_child(_botao("Testar (F1)", func() -> void: pediu_testar.emit()))
	col.add_child(linha2)
	var linha_andar := HBoxContainer.new()
	linha_andar.add_child(_botao("▼ Andar", func() -> void: pediu_andar.emit(-1)))
	_rotulo_andar = Label.new()
	_rotulo_andar.text = "Térreo"
	_rotulo_andar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_andar.custom_minimum_size = Vector2(70, 0)
	linha_andar.add_child(_rotulo_andar)
	linha_andar.add_child(_botao("▲ Andar", func() -> void: pediu_andar.emit(1)))
	col.add_child(linha_andar)
	_opt_andar_cima = OptionButton.new()
	for t in ["Escondido", "Fantasma fraco", "Fantasma forte"]:
		_opt_andar_cima.add_item(t)
	_opt_andar_cima.tooltip_text = "Como o andar de cima aparece quando você está num andar de baixo (tecla U)"
	_opt_andar_cima.focus_mode = Control.FOCUS_NONE
	_opt_andar_cima.item_selected.connect(func(i: int) -> void:
		if not _atualizando:
			construtor.definir_andar_cima(i))
	col.add_child(_linha("Andar de cima", _opt_andar_cima))
	_botao_vista = _botao("Vista de cima (V)", func() -> void: pediu_vista.emit())
	col.add_child(_botao_vista)
	_botao_livre = _botao("Câmera livre (M)", func() -> void: construtor.alternar_camera_livre())
	_botao_livre.tooltip_text = "Voa por dentro das salas: botão do meio olha, WASD anda, Z/C desce/sobe, roda vai para a frente"
	col.add_child(_botao_livre)
	_corte = CheckBox.new()
	_corte.text = "Paredes na frente ficam transparentes (K)"
	_corte.tooltip_text = "Paredes entre a câmera e o centro da vista ficam transparentes e o clique passa por elas"
	_corte.focus_mode = Control.FOCUS_NONE
	_corte.button_pressed = true
	_corte.toggled.connect(func(v: bool) -> void:
		if not _atualizando and construtor.cortar_paredes != v:
			construtor.alternar_corte())
	col.add_child(_corte)
	var linha3 := HBoxContainer.new()
	linha3.add_child(_botao("Estande de tiro", func() -> void: pediu_estande.emit()))
	linha3.add_child(_botao("Tela cheia (F11)", func() -> void: pediu_tela_cheia.emit()))
	col.add_child(linha3)
	_sombra_contato = CheckBox.new()
	_sombra_contato.text = "Sombra embaixo das peças"
	_sombra_contato.tooltip_text = "Mancha suave embaixo de cada peça (as duas sombras juntas custam 1 draw call)"
	_sombra_contato.focus_mode = Control.FOCUS_NONE
	_sombra_contato.button_pressed = true
	_sombra_contato.toggled.connect(func(_v: bool) -> void: _emitir_sombras())
	col.add_child(_sombra_contato)
	_sombra_sol = CheckBox.new()
	_sombra_sol.text = "Sombra do sol"
	_sombra_sol.tooltip_text = "Sombra falsa esticada na direção do sol, no chão embaixo de cada peça (leve, 1 draw call)"
	_sombra_sol.focus_mode = Control.FOCUS_NONE
	_sombra_sol.toggled.connect(func(_v: bool) -> void: _emitir_sombras())
	col.add_child(_sombra_sol)
	_luz_pixel = CheckBox.new()
	_luz_pixel.text = "Luz melhor (por pixel)"
	_luz_pixel.tooltip_text = "Luz calculada em cada pixel: aparecem os círculos de luz das luminárias nas paredes e no chão. Desligado: mais leve"
	_luz_pixel.focus_mode = Control.FOCUS_NONE
	_luz_pixel.button_pressed = false
	_luz_pixel.toggled.connect(func(_v: bool) -> void: _emitir_luz())
	col.add_child(_luz_pixel)
	_luz_circulos = CheckBox.new()
	_luz_circulos.text = "Brilho no chão das luminárias"
	_luz_circulos.tooltip_text = "Círculo de luz suave no chão embaixo de cada luminária (todas juntas: 1 draw call)"
	_luz_circulos.focus_mode = Control.FOCUS_NONE
	_luz_circulos.button_pressed = true
	_luz_circulos.toggled.connect(func(_v: bool) -> void: _emitir_luz())
	col.add_child(_luz_circulos)
	_opt_luz_reais = OptionButton.new()
	for n in OPCOES_LUZ_REAIS:
		_opt_luz_reais.add_item("%d mais perto" % n if n > 0 else "nenhuma")
	_opt_luz_reais.select(0)
	_opt_luz_reais.tooltip_text = "Quantas luminárias perto da câmera acendem luz de verdade (sem sombra). Mais = mais bonito e mais pesado"
	_opt_luz_reais.focus_mode = Control.FOCUS_NONE
	_opt_luz_reais.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_opt_luz_reais.item_selected.connect(func(_i: int) -> void: _emitir_luz())
	col.add_child(_linha("Luzes acesas", _opt_luz_reais))

	_aviso = Label.new()
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso.custom_minimum_size = Vector2(LARGURA - 30, 0)
	_aviso.add_theme_color_override("font_color", Color(0.4, 0.9, 0.5))
	col.add_child(_aviso)

	var botao_ajuda := _botao("Atalhos ▸", func() -> void: pass)
	botao_ajuda.pressed.connect(func() -> void:
		_ajuda.visible = not _ajuda.visible
		botao_ajuda.text = "Atalhos ▾" if _ajuda.visible else "Atalhos ▸")
	col.add_child(botao_ajuda)
	_ajuda = Label.new()
	_ajuda.text = AJUDA
	_ajuda.visible = false
	_ajuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ajuda.custom_minimum_size = Vector2(LARGURA - 30, 0)
	_ajuda.add_theme_font_size_override("font_size", 12)
	_ajuda.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))
	col.add_child(_ajuda)

	_estado = Label.new()
	_estado.anchor_top = 1.0
	_estado.anchor_bottom = 1.0
	_estado.offset_left = LARGURA + 12
	_estado.offset_top = -34
	_estado.add_theme_color_override("font_color", Color(0.15, 0.17, 0.22))
	add_child(_estado)


func _linha(texto: String, controle: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = texto
	l.custom_minimum_size = Vector2(60, 0)
	h.add_child(l)
	controle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(controle)
	return h


func _botao(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(acao)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _preencher_catalogo() -> void:
	var filtro := _busca.text.strip_edges().to_lower() if _busca else ""
	var defs := Catalogo.pecas()
	var primeira_aba := -1
	for cat in _listas:
		(_listas[cat] as ItemList).clear()
	for id in defs:
		var nome: String = defs[id]["nome"]
		if filtro != "" and not (filtro in nome.to_lower() or filtro in String(id)):
			continue
		var lista: ItemList = _listas[defs[id]["cat"]]
		var idx := lista.add_item(nome)
		lista.set_item_metadata(idx, id)
		if primeira_aba == -1:
			primeira_aba = Catalogo.CATEGORIAS.find(defs[id]["cat"])
	if filtro != "" and primeira_aba >= 0:
		_abas.current_tab = primeira_aba


# ------------------------------------------------------------ propriedades
func _girar(lado: float) -> void:
	construtor.girar(construtor.passo_giro * lado)
	construtor.estado_mudou.emit()


func _mudou(chave: String, valor: Variant) -> void:
	if _atualizando or construtor == null:
		return
	construtor.aplicar_prop(chave, valor)
	if chave in ["escala", "cor", "variante", "degraus", "cor_teto"]:
		atualizar()


## Enche a lista com as imagens da pasta (lida na hora: pega .png que você acabou de pôr lá).
func _encher_imagens(opt: OptionButton, pasta: String, vazio: String, atual: String = "\n") -> void:
	var ler_disco := atual == "\n"
	if ler_disco or not _cache_imagens.has(pasta):
		_cache_imagens[pasta] = Catalogo.listar_imagens(pasta)
	if ler_disco:
		atual = String(opt.get_item_metadata(opt.selected)) if opt.selected >= 0 else ""
	var nomes: Array = _cache_imagens[pasta]
	if not ler_disco and opt.item_count == nomes.size() + 1 and opt.has_meta("pasta"):
		# a lista já está certa: só marca o atual (o painel atualiza muitas vezes)
		for i in opt.item_count:
			if opt.get_item_metadata(i) == atual:
				opt.select(i)
				return
		opt.select(0)
		return
	opt.set_meta("pasta", pasta)
	opt.clear()
	opt.add_item(vazio)
	opt.set_item_metadata(0, "")
	for nome in nomes:
		opt.add_item(_nome_bonito(nome))
		opt.set_item_metadata(opt.item_count - 1, nome)
	opt.select(0)
	for i in opt.item_count:
		if opt.get_item_metadata(i) == atual:
			opt.select(i)


## "01_tijolo_cinza" vira "Tijolo Cinza" (o número no começo só serve para pôr em ordem).
static func _nome_bonito(nome: String) -> String:
	var re := RegEx.create_from_string("^[0-9]+[_ -]*")
	return re.sub(nome, "").replace("_", " ").capitalize()


func _mudou_grafite() -> void:
	if _atualizando or construtor == null or _opt_grafite.selected < 0:
		return
	construtor.aplicar_grafite(String(_opt_grafite.get_item_metadata(_opt_grafite.selected)), _opt_tam_grafite.selected)


func _mudou_tamanho() -> void:
	if _atualizando or construtor == null:
		return
	var p := construtor.props_alvo()
	if p["id"] == "":
		return
	var base := Catalogo.aabb(p["id"]).size
	var e := Vector3(
		_spins_tam[0].value / maxf(base.x, 0.01),
		_spins_tam[1].value / maxf(base.y, 0.01),
		_spins_tam[2].value / maxf(base.z, 0.01))
	construtor.aplicar_prop("escala", e)


## Lê do Montador o que está sendo editado e atualiza o painel.
func _emitir_sombras() -> void:
	pediu_sombras.emit(_sombra_contato.button_pressed, _sombra_sol.button_pressed)


func _emitir_luz() -> void:
	pediu_luz.emit(_luz_pixel.button_pressed, OPCOES_LUZ_REAIS[maxi(_opt_luz_reais.selected, 0)], _luz_circulos.button_pressed)


func definir_luz(por_pixel: bool, reais: int, circulos: bool) -> void:
	_luz_pixel.set_pressed_no_signal(por_pixel)
	_luz_circulos.set_pressed_no_signal(circulos)
	var k := OPCOES_LUZ_REAIS.find(reais)
	_opt_luz_reais.select(k if k >= 0 else 0)


## Mostra o estado das sombras sem disparar o sinal (usado ao abrir o jogo).
func definir_sombras(contato: bool, sol: bool) -> void:
	_sombra_contato.set_pressed_no_signal(contato)
	_sombra_sol.set_pressed_no_signal(sol)


func atualizar() -> void:
	if construtor == null:
		return
	_atualizando = true
	for i in _botoes_ferramenta.size():
		_botoes_ferramenta[i].set_pressed_no_signal(construtor.ferramenta == i)
	_opt_grade.select(maxi(Construtor.PASSOS.find(construtor.passo), 0))
	_empilhar.set_pressed_no_signal(construtor.empilhar)
	_desfazer.disabled = not construtor.pode_desfazer()
	_refazer.disabled = not construtor.pode_refazer()

	var p := construtor.props_alvo()
	var id: String = p["id"]
	var def: Dictionary = Catalogo.pecas().get(id, {})
	if p["tipo"] == "grupo":
		_titulo_props.text = "Carimbo: %d peças copiadas. Clique no mapa para colocar o grupo de novo." % p["qtd"]
	elif p["tipo"] == "pincel":
		_titulo_props.text = "Pincel: %s" % def.get("nome", id)
	elif id != "":
		_titulo_props.text = "Seleção: %d × %s" % [p["qtd"], def.get("nome", id)]
	else:
		_titulo_props.text = "Seleção: %d peças diferentes (cor, giro, preço e rótulo valem para todas)" % p["qtd"]
	_linha_selecao.visible = p["tipo"] == "selecao"
	_linha_carimbo.visible = p["tipo"] == "grupo"
	_opt_passo_giro.select(maxi(Construtor.PASSOS_GIRO.find(construtor.passo_giro), 0))

	_opt_variante.clear()
	_linha_variante.visible = def.has("variantes")
	if def.has("variantes"):
		for v in def["variantes"]:
			_opt_variante.add_item(v["nome"])
		_opt_variante.select(clampi(p["variante"], 0, def["variantes"].size() - 1))

	if id != "":
		var c: String = p["cor"]
		_cor.color = Color(c) if c != "" else Catalogo.cor_principal(id, p["variante"])
	_cor_normal.disabled = p["cor"] == ""
	_linha_teto.visible = bool(p.get("pode_teto", false))
	if _linha_teto.visible:
		var ct := String(p.get("cor_teto", ""))
		if ct != "":
			_cor_teto.color = Color(ct)
		elif Catalogo.pecas().has(id):
			_cor_teto.color = Catalogo.cor_principal(id, p["variante"])
		_teto_igual.disabled = ct == ""

	_linha_tam.visible = id != "" and def.get("especial", "") == ""
	if _linha_tam.visible:
		var base := Catalogo.aabb(id).size
		var e: Vector3 = p["escala"]
		for k in 3:
			_spins_tam[k].value = snappedf(base[k] * e[k], 0.01)

	_linha_textura.visible = bool(p.get("pode_textura", false))
	if _linha_textura.visible:
		_encher_imagens(_opt_textura, Catalogo.PASTA_TEXTURAS, "Lisa (sem textura)", String(p.get("textura", "")))
	_caixa_grafite.visible = bool(p.get("pode_grafite", false))
	if _caixa_grafite.visible:
		_encher_imagens(_opt_grafite, Catalogo.PASTA_GRAFITES, "Nenhum", String(p.get("grafite", "")))
		_caixa_ajuste_grafite.visible = String(p.get("grafite", "")) != ""
		if _caixa_ajuste_grafite.visible:
			_spin_larg_grafite.set_value_no_signal(snappedf(float(p.get("g_w", 1.0)), 0.01))
	_opt_andar_cima.select(construtor.ver_andar_cima)
	_botao_livre.text = "Sair da câmera livre (M)" if construtor.camera_livre else "Câmera livre (M)"
	_corte.set_pressed_no_signal(construtor.cortar_paredes)

	var qtd: Dictionary = def.get("qtd", {})
	_linha_degraus.visible = id == "escada" or not qtd.is_empty()
	if _linha_degraus.visible:
		var n: int = p.get("degraus", 12)
		(_linha_degraus.get_child(0) as Label).text = String(qtd.get("rotulo", "Degraus"))
		_spin_degraus.max_value = int(qtd.get("max", 60))
		_spin_degraus.tooltip_text = "Quantos spots no trilho (ele fica mais comprido com a largura)" if not qtd.is_empty() \
				else "Quantos degraus a escada tem, no tamanho que ela estiver"
		_spin_degraus.value = n
		if qtd.is_empty():
			var alt: float = Catalogo.aabb("escada").size.y * (p["escala"] as Vector3).y
			_txt_degrau.text = "%d cm cada" % roundi(alt / n * 100.0)
		else:
			_txt_degrau.text = "em %.1f m" % (Catalogo.aabb(id).size.x * (p["escala"] as Vector3).x)

	_spin_giro.value = p["giro"]
	_linha_preco.visible = def.has("preco_padrao") or (id == "" and p["preco"] > 0)
	_spin_preco.value = p["preco"]
	_linha_rotulo.visible = def.has("rotulo_padrao") or id == ""
	if _edit_rotulo.text != p["rotulo"] and not _edit_rotulo.has_focus():
		_edit_rotulo.text = p["rotulo"]
	if p["tipo"] == "grupo":
		for linha in [_linha_variante, _linha_cor, _linha_teto, _linha_tam, _linha_preco, _linha_rotulo, _linha_textura, _caixa_grafite, _linha_degraus]:
			linha.visible = false
	_atualizando = false


func atualizar_estado(texto: String) -> void:
	_estado.text = texto


func atualizar_andar(n: int, vista_3d: bool) -> void:
	if n == 0:
		_rotulo_andar.text = "Térreo"
	elif n < 0:
		_rotulo_andar.text = "Subsolo %d" % -n
	else:
		_rotulo_andar.text = "%dº andar" % n
	_botao_vista.text = "Vista de cima (V)" if vista_3d else "Vista 3D (V)"


func mostrar_aviso(texto: String) -> void:
	_aviso.text = texto
	get_tree().create_timer(5.0).timeout.connect(func() -> void:
		if _aviso and _aviso.text == texto:
			_aviso.text = "")


func atualizar_lista_mapas() -> void:
	if _lista_mapas == null:
		return
	_lista_mapas.clear()
	var nomes: Array = listar_mapas.call()
	_lista_mapas.add_item("Mapas salvos (%d)..." % nomes.size())
	for n in nomes:
		var txt: String = n
		if txt == "_autosave":
			txt = "_autosave (cópia automática)"
		elif txt.begins_with("_antes"):
			txt = "%s (cópia de segurança)" % txt
		_lista_mapas.add_item(txt)
		_lista_mapas.set_item_metadata(_lista_mapas.item_count - 1, n)
	_lista_mapas.select(0)


func _escolheu_mapa(i: int) -> void:
	if i <= 0:
		return
	var n: String = _lista_mapas.get_item_metadata(i)
	_lista_mapas.select(0)
	definir_nome(n)
	pediu_carregar.emit(n)


func definir_nome(n: String) -> void:
	_edit_nome.text = n


func nome_mapa() -> String:
	var n := _edit_nome.text.strip_edges().validate_filename()
	return n if n != "" else "mapa_01"


func mouse_sobre() -> bool:
	return visible and _caixa.get_global_rect().has_point(_caixa.get_viewport().get_mouse_position())
