class_name ModeloCafeteiraTurbo
extends LoucaCafe
## Xícara Escaldante do 2º turbo: o gato da xícara, que morria de sono, está ligadão, e a cafeteira virou
## máquina de expresso real, com cúpula de vidro, relógio de pressão, canos e uma tampa coroada que
## pula com a fervura. A cada xícara servida ou jogada o ponteiro salta e a tampa dá um pulo; na Onda
## de Café (G) tudo ferve de uma vez.
## Como a Ping & Pong, são duas peças: na mão elas copiam o lugar das peças normais (segue).

const LUGAR_TAMPA := Vector3(0, 0.140, 0)
const LUGAR_RELOGIO := Vector3(0, -0.044, 0)

var xicara: Node3D
var moka: Node3D
## Peças normais que elas acompanham: [xícara, moka].
var segue: Array[Node3D] = []
var _tampa_no: MeshInstance3D
var _ponteiro_no: MeshInstance3D
var _pulo := 0.0
var _t := 0.0


func _init() -> void:
	nobre = true
	_preparar("CafeteiraTurbo")
	moka = Node3D.new()
	moka.name = "MokaNobre"
	add_child(moka)
	_parte("Moka", "Moka", moka)
	_tampa_no = _parte("Tampa", "Tampa", moka)
	_tampa_no.position = LUGAR_TAMPA
	var eixo := Node3D.new()
	eixo.transform = Transform3D(Basis(Vector3.UP, 0.38), LUGAR_RELOGIO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0955))
	moka.add_child(eixo)
	_ponteiro_no = _parte("Ponteiro", "Ponteiro", eixo)
	xicara = Node3D.new()
	xicara.name = "XicaraNobre"
	add_child(xicara)
	_parte("Xicara", "Xicara", xicara)
	var tampo := _parte("Tampo", "Cafe", xicara)
	tampo.scale = Vector3(0.068, 1, 0.068)
	tampo.position.y = 0.058
	# lado a lado e de frente para a esquerda, para placa, menu e ícone
	moka.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 0.05, -0.115))
	xicara.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-0.055, 0.012, 0.110))
	_mexer()


## Passa a acompanhar as peças da mão (ou da placa).
func seguir(copo: Node3D, chaleira: Node3D) -> void:
	segue = [copo, chaleira]
	xicara.get_node("Cafe").hide()  # o tampo que enche é o da xícara normal
	_acompanhar()


func boca() -> Vector3:
	return moka.position + moka.basis * ModeloCafeteira.PONTA_BICO


func disparar() -> void:
	_pulo = 1.0


func posar_tiro(ligada: bool) -> void:
	_pulo = 0.7 if ligada else 0.0
	_mexer()


func _process(dt: float) -> void:
	super(dt)
	_t += dt
	_pulo = maxf(_pulo - dt * 2.2, 0.0)
	_mexer()
	_acompanhar()


func _acompanhar() -> void:
	if segue.size() == 2 and is_instance_valid(segue[0]) and is_instance_valid(segue[1]):
		xicara.transform = segue[0].transform
		xicara.visible = segue[0].visible
		moka.transform = segue[1].transform


func _mexer() -> void:
	var forca := maxf(_pulo, _febre_agora)
	var bate := absf(sin(_t * 23.0))
	_tampa_no.position = LUGAR_TAMPA + Vector3.UP * (0.0015 * absf(sin(_t * 9.0)) + 0.022 * forca * bate)
	_tampa_no.rotation = Vector3(0.0, _t * 0.4, sin(_t * 23.0) * 0.16 * forca)
	_ponteiro_no.rotation.z = lerpf(0.9, -1.75, forca) + sin(_t * 17.0) * (0.05 + 0.12 * forca)
