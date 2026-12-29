class_name MaoCena
extends Node3D
## Mão de primeira pessoa que segura uma coisa por um instante, fora do inventário: a Pistola RD, o
## módulo e o cartão da cena final do Encarregado, e o cartão passando no leitor do portão.
## Mude "alvo" e "giro" e ela vai até lá em segundos de verdade (vale em câmera lenta).

const FORA := Vector3(0.24, -0.62, -0.30)
const POS_RD := Vector3(0.17, -0.135, -0.35)
const POS_ITEM := Vector3(0.10, -0.13, -0.42)
const TINTA := Color("#2A1B2E")
const LARANJA := Color("#F28C28")
const CREME := Color("#F6EBDD")

var alvo := FORA
var giro := Vector3.ZERO
var rapidez := 11.0
var boca: Marker3D
var item: Node3D
var _maos: Node3D
var _clarao: MeshInstance3D
var _t_clarao := 0.0


static func pistola(camera: Camera3D) -> MaoCena:
	var m := MaoCena.new()
	m.name = "MaoCena"
	m.scale = Vector3.ONE * Atirador.ESCALA_MAO
	m.item = (Atirador.MODELOS["pistola"] as PackedScene).instantiate()
	m.boca = m.item.get_node("Boca") as Marker3D
	m._montar(camera, "pistola")
	return m


## qual: "modulo" ou "cartao"
static func coisa(camera: Camera3D, qual: String) -> MaoCena:
	var m := MaoCena.new()
	m.name = "MaoCena"
	m.item = modulo() if qual == "modulo" else cartao()
	m.item.position = Vector3(-0.02, 0.10, -0.02) if qual == "modulo" else Vector3(-0.012, 0.075, -0.025)
	m._montar(camera, "vantagem")
	return m


func _montar(camera: Camera3D, perfil: String) -> void:
	position = FORA
	camera.add_child(self)
	add_child(item)
	_maos = Atirador.MaosArma.new()
	add_child(_maos)
	_maos.montar(perfil, null)


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	var k := 1.0 - exp(-rapidez * real)
	position = position.lerp(alvo, k)
	rotation = rotation.lerp(giro, k)
	_maos.atualizar(0.0, false, 0.0)
	if _clarao:
		_t_clarao -= real
		_clarao.visible = _t_clarao > 0.0


## O tranco e o clarão de um tiro.
func atirar(flash: MeshInstance3D) -> void:
	position += Vector3(0, 0.03, 0.11)
	rotation.x += 0.55
	if boca == null or flash == null:
		return
	_clarao = MeshInstance3D.new()
	_clarao.mesh = flash.mesh
	_clarao.material_override = flash.material_override
	_clarao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clarao.scale = Vector3.ONE * 1.8
	add_child(_clarao)
	_clarao.position = boca.position
	_t_clarao = 0.09


# ------------------------------------------------------------------ modelos
## Cartão de acesso do Encarregado: crachá deitado com faixa laranja, foto e tarja.
static func cartao() -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Chefes._caixa(st, Vector3.ZERO, Vector3(0.148, 0.098, 0.006), TINTA)
	Chefes._caixa(st, Vector3(0, 0, 0.002), Vector3(0.138, 0.088, 0.006), CREME)
	Chefes._caixa(st, Vector3(0, 0.032, 0.003), Vector3(0.138, 0.024, 0.0065), LARANJA)
	Chefes._caixa(st, Vector3(-0.042, -0.012, 0.003), Vector3(0.038, 0.046, 0.0065), Color("#B9A0D6"))
	Chefes._caixa(st, Vector3(-0.042, -0.008, 0.004), Vector3(0.020, 0.022, 0.0065), Color("#8FBF7A"))
	Chefes._caixa(st, Vector3(-0.042, 0.004, 0.0045), Vector3(0.024, 0.008, 0.0065), Color("#C04FB0"))
	for k in 3:
		Chefes._caixa(st, Vector3(0.026 - 0.006 * k, 0.004 - 0.016 * k, 0.003), Vector3(0.062 - 0.012 * k, 0.006, 0.0065), Color("#5B6B7A"))
	return _no(st, "Cartao")


## Módulo do portão (o mesmo desenho da peça 32), no tamanho da mão.
static func modulo() -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 0.42
	Chefes._caixa(st, Vector3(0, 0.0, 0) * k, Vector3(0.5, 0.3, 0.36) * k, Color("#423749"))
	Chefes._caixa(st, Vector3(0, -0.08, 0) * k, Vector3(0.52, 0.05, 0.38) * k, Color("#F2A65A"))
	Chefes._caixa(st, Vector3(0, 0.09, 0) * k, Vector3(0.52, 0.05, 0.38) * k, Color("#F2A65A"))
	Chefes._caixa(st, Vector3(0, 0.005, 0.185) * k, Vector3(0.22, 0.1, 0.01) * k, Color("#7FE0B0"))
	Chefes._caixa(st, Vector3(0, 0.21, 0) * k, Vector3(0.3, 0.04, 0.04) * k, CREME)
	for x: float in [-0.13, 0.13]:
		Chefes._caixa(st, Vector3(x, 0.17, 0) * k, Vector3(0.04, 0.08, 0.04) * k, CREME)
	return _no(st, "Modulo")


static func _no(st: SurfaceTool, nome: String) -> Node3D:
	return Chefes.malha_de(st, nome)
