class_name TelaCarregando
extends CanvasLayer
## Tela de carregamento ao entrar no jogo (F1): o jogo fica pausado até a luz assada das áreas onde o
## jogador pode estar ficar pronta. Antes o jogo começava "chapado" (sem luz) e a luz aparecia depois.
## Com zonas (térreo expandido) só entram aqui as áreas já liberadas: as outras são assadas depois,
## aos poucos, enquanto se joga (main._atualizar_zonas).

## Nunca prende o jogador para sempre: passou disso, começa mesmo sem a luz.
const LIMITE := 60.0

var luz: LuzAssada
var zonas: Array = []
var _t := 0.0
var _rotulo: Label
var _barra: ProgressBar
var _fundo: ColorRect
var _pronta := 0  # quadros seguidos com a luz pronta (deixa a malha nova aparecer antes de soltar)


func _init(l: LuzAssada, nomes: Array) -> void:
	luz = l
	zonas = nomes
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_fundo = ColorRect.new()
	_fundo.color = Color("#211C2B")
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fundo)
	var fonte := SystemFont.new()
	fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	fonte.font_weight = 700
	_rotulo = Label.new()
	_rotulo.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_rotulo.offset_left = -400
	_rotulo.offset_right = 400
	_rotulo.offset_top = -50
	_rotulo.offset_bottom = -10
	_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo.add_theme_font_override("font", fonte)
	_rotulo.add_theme_font_size_override("font_size", 26)
	_rotulo.add_theme_color_override("font_color", Color("#FFF0CF"))
	_rotulo.text = "Acendendo as luzes..."
	add_child(_rotulo)
	_barra = ProgressBar.new()
	_barra.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_barra.offset_left = -220
	_barra.offset_right = 220
	_barra.offset_top = 10
	_barra.offset_bottom = 28
	_barra.max_value = 1.0
	_barra.show_percentage = false
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = Color("#F7D154")
	var vazio := StyleBoxFlat.new()
	vazio.bg_color = Color("#4A3F5C")
	_barra.add_theme_stylebox_override("fill", cheio)
	_barra.add_theme_stylebox_override("background", vazio)
	add_child(_barra)
	get_tree().paused = true


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(luz):
		_fim()
		return
	_barra.value = maxf(_barra.value, luz.progresso())
	if luz.zonas_prontas(zonas):
		_barra.value = 1.0
		_pronta += 1
		if _pronta >= 2:
			_fim()
	elif _t > LIMITE:
		push_warning("Luz demorou mais de %d s: o jogo começa sem esperar." % int(LIMITE))
		_fim()


func _fim() -> void:
	get_tree().paused = false
	if is_instance_valid(luz):
		luz.pressa = false
	queue_free()
