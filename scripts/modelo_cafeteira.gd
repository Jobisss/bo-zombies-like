class_name ModeloCafeteira
extends Node3D
## Xícara Escaldante na mão: a xícara de gato na direita e a cafeteira italiana na esquerda (LoucaCafe).
## Os mesmos modelos são usados no ar, na placa e na Caixa da Bitonet.

const CAFE := Color("#753323")
const CREMA := Color("#D79A5C")
const LOUCA := Color("#FFF0D5")
const PONTA_BICO := Vector3(0.128, 0.126, 0.0)
const POS_CHALEIRA := Vector3(-0.565, -0.030, -0.025)
const PEGA_CHALEIRA := Vector3(-0.165, 0.030, 0.0)
const POS_COPO := Vector3(-0.045, 0.012, -0.012)
const GIRO_COPO := -0.46
const PEGA_COPO := Vector3(0.112, -0.030, 0.062)
const BOCA_COPO := Vector3(0, 0.075, 0)

static var _mat_gota: StandardMaterial3D

var chaleira: Node3D
var copo: Node3D
var _fio: MeshInstance3D
var _vapor: MultiMeshInstance3D


func _init() -> void:
	chaleira = criar_chaleira()
	chaleira.position = POS_CHALEIRA
	add_child(chaleira)
	copo = criar_copo()
	copo.position = POS_COPO
	copo.rotation.y = GIRO_COPO
	add_child(copo)
	_fio = MeshInstance3D.new()
	_fio.name = "CafeDaChaleira"
	_fio.mesh = cilindro(0.0065, 1.0, 6, CAFE)
	_fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fio.hide()
	add_child(_fio)
	_vapor = criar_particulas(6)
	add_child(_vapor)


## arremesso: 1 -> 0 depois de jogar. gole: 0 -> 1 bebendo (-1 = não está). lugar_copo: onde a mão está.
func animar(tempo: float, recarga: float, fracao: float, arremesso: float, lugar_copo: Transform3D) -> void:
	copo.transform = lugar_copo
	copo.visible = arremesso <= 0.24
	var boca := copo.transform * BOCA_COPO
	var servir := servindo(recarga)
	chaleira.rotation.z = -0.66 * servir
	chaleira.position = POS_CHALEIRA.lerp(boca + Vector3(-0.012, 0.050, 0)
		- chaleira.basis * PONTA_BICO, servir)
	localizar_liquido(copo, fracao)
	var bico := chaleira.transform * PONTA_BICO
	var fio_ativo := recarga > 0.34 and recarga < 0.78
	_fio.visible = fio_ativo
	if fio_ativo:
		var destino := boca - Vector3.UP * (0.015 + (1.0 - fracao) * 0.08)
		var eixo := bico - destino
		_fio.transform = Transform3D(Basis(Quaternion(Vector3.UP, eixo.normalized())) * Basis.from_scale(
			Vector3(1, eixo.length(), 1)), bico.lerp(destino, 0.5))
	# bolinhas de vapor, pequenas para não tapar a mira: 2 no bico e 3 na xícara cheia
	var n := 0
	for i in 5:
		if i >= 2 and (fracao < 0.6 or not copo.visible):
			break
		var fase := fposmod(tempo * 0.9 + i * 0.37, 1.0)
		var de := bico if i < 2 else copo.transform * Vector3((i - 3) * 0.030, 0.070, -0.01)
		var pos := de + Vector3(sin(tempo * 3.0 + i * 2.0) * 0.010, 0.010 + fase * 0.075, 0)
		particula(_vapor.multimesh, n, pos, Vector3.ONE * (0.0085 * sin(fase * PI)), Color("#FFF8F0"))
		n += 1
	_vapor.multimesh.visible_instance_count = n


## 0 a 1: o quanto a cafeteira está em cima da xícara nesta altura da recarga.
static func servindo(recarga: float) -> float:
	return smoothstep(0.05, 0.33, recarga) * (1.0 - smoothstep(0.77, 1.0, recarga))


static func criar() -> Node3D:
	return criar_mostra()


static func criar_mostra() -> Node3D:
	var no := Node3D.new()
	no.name = "MostraCafe"
	var cha := criar_chaleira()
	cha.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 0.05, -0.115))
	no.add_child(cha)
	var xicara := criar_copo()
	xicara.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-0.055, 0.012, 0.110))
	no.add_child(xicara)
	return no


static func criar_chaleira() -> Node3D:
	var no := Node3D.new()
	no.name = "Chaleira"
	no.add_child(LoucaCafe.peca("Moka"))
	return no


static func criar_copo(nobre := false) -> Node3D:
	var no := Node3D.new()
	no.name = "Copo"
	no.add_child(LoucaCafe.peca("Xicara", nobre))
	var liquido := LoucaCafe.peca("Tampo", nobre)
	liquido.name = "Liquido"
	no.add_child(liquido)
	localizar_liquido(no, 1.0)
	return no


static func localizar_liquido(no: Node3D, fracao: float) -> void:
	var liquido := no.get_node("Liquido") as MeshInstance3D
	liquido.visible = fracao > 0.01
	liquido.position.y = lerpf(-0.042, 0.058, fracao)
	var raio := lerpf(0.046, 0.0685, sqrt(fracao))
	liquido.scale = Vector3(raio, 1.0, raio)


static func cilindro(raio: float, altura: float, lados: int, cor: Color) -> CylinderMesh:
	var malha := CylinderMesh.new()
	malha.top_radius = raio
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = lados
	malha.rings = 0
	malha.material = Catalogo.material(cor)
	return malha


## Gotas, vapor e cacos: bolinhas opacas (o contorno do jogo desenha a borda delas).
static func criar_particulas(capacidade: int) -> MultiMeshInstance3D:
	if _mat_gota == null:
		_mat_gota = StandardMaterial3D.new()
		_mat_gota.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_gota.vertex_color_use_as_albedo = true
		_mat_gota.vertex_color_is_srgb = true
	var malha := SphereMesh.new()
	malha.radius = 1.0
	malha.height = 2.0
	malha.radial_segments = 7
	malha.rings = 3
	malha.material = _mat_gota
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = malha
	multi.instance_count = capacidade
	multi.visible_instance_count = 0
	var no := MultiMeshInstance3D.new()
	no.multimesh = multi
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return no


static func particula(multi: MultiMesh, i: int, pos: Vector3, esc: Vector3, cor: Color) -> void:
	multi.set_instance_transform(i, Transform3D(Basis.from_scale(esc), pos))
	multi.set_instance_color(i, cor)
