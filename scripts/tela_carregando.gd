class_name TelaCarregando
extends CanvasLayer
## Tela de carregamento ao entrar no jogo (F1): o jogo fica pausado até a luz assada das áreas onde o
## jogador pode estar ficar pronta. Antes o jogo começava "chapado" (sem luz) e a luz aparecia depois.
## Com zonas (térreo expandido) só entram aqui as áreas já liberadas: as outras são assadas depois,
## aos poucos, enquanto se joga (main._atualizar_zonas).

## Nunca prende o jogador para sempre: passou disso, começa mesmo sem a luz.
const LIMITE := 60.0
## Cada dica fica este tempo na tela.
const TROCA := 5.0
const DICAS := [
	"Segure Q ou Tab para abrir a roda de armas.",
	"Conserte as janelas segurando E: cada tábua dá pontos.",
	"Tiro na cabeça vale a pena: causa mais dano.",
	"Aperte F para a facada quando a munição acabar.",
	"Perto de cair? Fuja: parte da vida volta sozinha.",
	"A Caixa da Bitonet muda de lugar: siga a luz.",
	"No 2º turbo, o G solta o ataque especial da arma.",
	"Mira rápida ou lenta demais? Ajuste em Esc > Opções.",
	"Jogo pesado? Baixe a nitidez em Esc > Opções.",
	"Os números de 1 a 5 trocam de arma na hora.",
]

var luz: LuzAssada
var zonas: Array = []
var _t := 0.0
var _rotulo: Label
var _barra: ProgressBar
var _fundo: ColorRect
var _dica: Label
var _t_dica := 0.0
var _qual := randi()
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
	_rotulo = _linha("Acendendo as luzes...", 26, -50, EstiloHq.CREME)
	_dica = _linha("", 18, 56, EstiloHq.CINZA)
	_mostrar_dica()
	_barra = ProgressBar.new()
	_barra.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_barra.offset_left = -220
	_barra.offset_right = 220
	_barra.offset_top = 10
	_barra.offset_bottom = 28
	_barra.max_value = 1.0
	_barra.show_percentage = false
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = EstiloHq.AMARELO
	cheio.set_corner_radius_all(6)
	var vazio := StyleBoxFlat.new()
	vazio.bg_color = Color("#4A3F5C")
	vazio.set_corner_radius_all(6)
	_barra.add_theme_stylebox_override("fill", cheio)
	_barra.add_theme_stylebox_override("background", vazio)
	add_child(_barra)
	get_tree().paused = true


func _linha(texto: String, tam: int, y: float, cor: Color) -> Label:
	var l := EstiloHq.texto(texto, tam, cor)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	l.offset_left = -500
	l.offset_right = 500
	l.offset_top = y
	l.offset_bottom = y + 40
	add_child(l)
	return l


func _mostrar_dica() -> void:
	_dica.text = "Dica: " + DICAS[posmod(_qual, DICAS.size())]
	_qual += 1
	_t_dica = TROCA


func _process(delta: float) -> void:
	_t += delta
	_t_dica -= delta
	if _t_dica <= 0.0:
		_mostrar_dica()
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
