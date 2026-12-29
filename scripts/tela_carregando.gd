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
	_fundo = EstiloHq.raios(Color("#2E2547"), Color("#382D57"))
	add_child(_fundo)
	var lugar := CenterContainer.new()
	lugar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lugar.offset_bottom = -150
	add_child(lugar)
	var faixa := EstiloHq.faixa("ACENDENDO AS LUZES", 48, EstiloHq.ROSA, 0.0)
	var p: Control = faixa.get_child(0)
	p.position.x = 0
	p.resized.connect(func() -> void: faixa.custom_minimum_size.x = p.size.x)
	lugar.add_child(faixa)
	_dica = _linha("", 20, 66, EstiloHq.CREME)
	_mostrar_dica()
	_barra = ProgressBar.new()
	_barra.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_barra.offset_left = -270
	_barra.offset_right = 270
	_barra.offset_top = 8
	_barra.offset_bottom = 40
	_barra.max_value = 1.0
	_barra.show_percentage = false
	var cheio := EstiloHq.recorte(EstiloHq.AMARELO, 0.3, 4, 0)
	cheio.shadow_size = 0
	var vazio := EstiloHq.recorte(Color("#4A3F5C"), 0.3, 4, 0)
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
