class_name ModeloFibraLaser
extends Node3D
## A mesma ponteira e o mesmo carretel aparecem na mão e na vitrine.

const PEGA := Vector3(0, -0.022, -0.015)
const PONTA := Vector3(0, 0.009, -0.252)
const CONECTOR := Vector3(0, 0.009, 0.055)
const SAIDA_CABO := Vector3(-0.028, 0.049, 0.081)
const AMARELO := Color("#F9DB83")
const CORTE := Color("#FF62AD")
const ROSA := Color("#FF3297")
const LUZ := Color("#FFD6F1")
const GUIAS := 10

static var _malha_punho: ArrayMesh
static var _malha_caneta: ArrayMesh
static var _malha_fio: CylinderMesh
static var _mat_oficina: StandardMaterial3D
static var _mat_luz: StandardMaterial3D
static var _mat_rosa: StandardMaterial3D
static var _mat_fibra: StandardMaterial3D
static var _mat_pulso: StandardMaterial3D
static var _mat_apagado: StandardMaterial3D

var punho: Node3D
var rotor: Node3D
var _visor: MeshInstance3D
var _mat_amarelo: StandardMaterial3D
var _cabos: Array[MeshInstance3D] = []
var _feixe: Node3D
var _nucleo: MeshInstance3D
var _aura: MeshInstance3D
var _faixas: Array[MeshInstance3D] = []
var _fumaca: CPUParticles3D
var _fase := 0.0


static func criar(equipada := false) -> ModeloFibraLaser:
	var modelo := ModeloFibraLaser.new()
	modelo._montar(equipada)
	return modelo


func _montar(equipada: bool) -> void:
	_preparar_malhas()
	_pintar("Ponteira", _malha_caneta, Vector3.ZERO, _mat_oficina, self)
	_visor = _pintar("Lente", _disco(0.012, 0.007, 10), PONTA, _mat_rosa, self)
	_visor.rotation.x = PI * 0.5
	punho = Node3D.new()
	punho.name = "Bracelete"
	add_child(punho)
	_mat_amarelo = _pintura(AMARELO)
	_pintar("Carcaca", _malha_punho, Vector3.ZERO, _mat_amarelo, punho)
	var base := _pintar("Base", _disco(0.096, 0.023, 16), Vector3(0, 0, 0.056), _pintura(Color("#B98548")), punho)
	base.rotation.x = PI * 0.5
	rotor = Node3D.new()
	rotor.name = "Carretel"
	rotor.position.z = 0.073
	punho.add_child(rotor)
	for i in 3:
		var volta := _pintar("VoltaDaFibra", _disco(0.085, 0.007, 16), Vector3(0, 0, 0.003 + i * 0.009), _mat_rosa, rotor)
		volta.rotation.x = PI * 0.5
	var tampa := _pintar("Tampa", _disco(0.101, 0.019, 16, 0.088), Vector3(0, 0, 0.036), _mat_amarelo, rotor)
	tampa.rotation.x = PI * 0.5
	var miolo := _pintar("Miolo", _disco(0.024, 0.007, 10), Vector3(0, 0, 0.050), _pintura(Color("#FFF1AF")), rotor)
	miolo.rotation.x = PI * 0.5
	for i in 4:
		var ang := i * TAU / 4.0 + 0.28
		var fenda := _pintar("JanelaDaFibra", _bloco(Vector3(0.043, 0.013, 0.003)),
			Vector3(cos(ang), sin(ang), 0) * 0.056 + Vector3(0, 0, 0.046), _mat_rosa, rotor)
		fenda.rotation.z = ang
	_pintar("SaidaDaFibra", _bloco(Vector3(0.027, 0.035, 0.027)), SAIDA_CABO, _pintura(Color("#967044")), punho)
	for i in GUIAS:
		_cabos.append(_pintar("Fibra", _malha_fio, Vector3.ZERO, _mat_fibra, self))
	ajustar_punho(Transform3D(Basis(Vector3.RIGHT, -1.13), Vector3(0.072, -0.026, 0.165)))
	if equipada:
		_montar_efeitos()


func ajustar_punho(montagem: Transform3D) -> void:
	punho.transform = montagem
	var inicio := montagem * SAIDA_CABO
	var meio_a := inicio + montagem.basis.z * 0.10 + montagem.basis.y * 0.020
	var meio_b := CONECTOR + Vector3(-0.026, 0.073, 0.091)
	var anterior := inicio
	for i in GUIAS:
		var t := float(i + 1) / GUIAS
		var p := inicio.bezier_interpolate(meio_a, meio_b, CONECTOR, t)
		_linha(_cabos[i], anterior.lerp(p, -0.11), p.lerp(anterior, -0.11), 0.0058)
		anterior = p


func atualizar(delta: float, calor: float, travado: bool, ligado: bool) -> void:
	_mat_amarelo.albedo_color = AMARELO.lerp(Color("#FF684F"), smoothstep(0.28, 1.0, calor))
	rotor.rotation.z += delta * (22.0 if travado else (3.0 if ligado else 0.0))
	_visor.material_override = _mat_apagado if travado else (_mat_luz if ligado else _mat_rosa)
	_fumaca.emitting = calor > 0.76
	_fase = fposmod(_fase + delta * 22.0, 128.0)
	_feixe.visible = ligado


func mostrar_feixe(fim: Vector3) -> void:
	_feixe.global_transform = Transform3D.IDENTITY
	var inicio := to_global(PONTA)
	var distancia := inicio.distance_to(fim)
	_linha(_nucleo, inicio, fim, 0.005)
	_linha(_aura, inicio, fim, 0.017)
	for i in _faixas.size():
		var trecho := fposmod(_fase + distancia * i / _faixas.size(), maxf(0.001, distancia))
		_linha(_faixas[i], inicio.move_toward(fim, trecho), inicio.move_toward(fim, trecho + 0.12), 0.011)


func _montar_efeitos() -> void:
	_feixe = Node3D.new()
	_feixe.name = "Feixe"
	_feixe.top_level = true
	add_child(_feixe)
	_feixe.hide()
	_nucleo = _pintar("Nucleo", _malha_fio, Vector3.ZERO, _mat_fibra, _feixe)
	_aura = _pintar("Halo", _malha_fio, Vector3.ZERO, _pintura(Color(1.0, 0.13, 0.53, 0.26), true), _feixe)
	for i in 7:
		_faixas.append(_pintar("PulsoDeLuz", _malha_fio, Vector3.ZERO, _mat_pulso, _feixe))
	_fumaca = CPUParticles3D.new()
	_fumaca.name = "Fumaca"
	_fumaca.emitting = false
	_fumaca.local_coords = true
	_fumaca.amount = 9
	_fumaca.lifetime = 0.67
	_fumaca.direction = Vector3(0, 0.3, 1).normalized()
	_fumaca.gravity = Vector3(0, 0, 0.20)
	_fumaca.spread = 24.0
	_fumaca.initial_velocity_min = 0.10
	_fumaca.initial_velocity_max = 0.23
	_fumaca.scale_amount_min = 0.50
	_fumaca.scale_amount_max = 1.35
	var tons := Gradient.new()
	tons.colors = PackedColorArray([Color(0.61, 0.50, 0.58, 0.77), Color(0.66, 0.56, 0.64, 0)])
	_fumaca.color_ramp = tons
	var gomo := SphereMesh.new()
	gomo.radius = 0.022
	gomo.height = 0.044
	gomo.radial_segments = 6
	gomo.rings = 3
	var mat := _pintura(Color(1, 1, 1, 0.6), true)
	mat.vertex_color_use_as_albedo = true
	gomo.material = mat
	_fumaca.mesh = gomo
	_fumaca.position = Vector3(0.009, 0.039, 0.097)
	_fumaca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	punho.add_child(_fumaca)


static func _linha(mi: MeshInstance3D, de: Vector3, ate: Vector3, raio: float) -> void:
	var desloc := ate - de
	var eixo := desloc.normalized() if desloc.length_squared() > 1e-12 else Vector3.UP
	var ref := Vector3.RIGHT if absf(eixo.x) < 0.9 else Vector3.FORWARD
	var lateral := eixo.cross(ref).normalized()
	mi.transform = Transform3D(Basis(lateral * raio, eixo * maxf(0.0001, desloc.length()),
		lateral.cross(eixo) * raio), (de + ate) * 0.5)


static func _pintar(nome: String, mesh: Mesh, pos: Vector3, mat: Material, pai: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


static func _pintura(cor: Color, luz := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.84
	if luz:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if cor.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat


static func _disco(raio: float, altura: float, lados: int, superior := -1.0) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = raio if superior < 0.0 else superior
	mesh.bottom_radius = raio
	mesh.height = altura
	mesh.radial_segments = lados
	mesh.rings = 0
	return mesh


static func _bloco(tam: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = tam
	return mesh


static func _preparar_malhas() -> void:
	if _malha_caneta:
		return
	_mat_oficina = _pintura(Color.WHITE)
	_mat_oficina.vertex_color_use_as_albedo = true
	_mat_luz = _pintura(LUZ, true)
	_mat_rosa = _pintura(ROSA, true)
	# O brilho da fibra passa sem a borda escura do contorno de profundidade.
	_mat_fibra = _pintura(Color(ROSA, 0.97), true)
	_mat_fibra.render_priority = 1
	_mat_pulso = _pintura(Color(LUZ, 0.95), true)
	_mat_pulso.render_priority = 2
	_mat_apagado = _pintura(Color("#633253"))
	_malha_fio = _disco(1.0, 1.0, 6)
	_malha_fio.cap_top = false
	_malha_fio.cap_bottom = false

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color("#B999E9"))
	ModeloEscopta._torno(st, Vector2(0, 0.009), [Vector2(0.031, 0), Vector2(0.031, 0.025),
		Vector2(0.017, 0.038), Vector2(-0.161, 0.038), Vector2(-0.192, 0.030),
		Vector2(-0.223, 0.028)], 12)
	st.set_color(AMARELO)
	ModeloEscopta._torno(st, Vector2(0, 0.009), [Vector2(-0.205, 0.028), Vector2(-0.205, 0.033),
		Vector2(-0.230, 0.033), Vector2(-0.250, 0.023), Vector2(-0.250, 0.011)], 12)
	st.set_color(Color("#694590"))
	ModeloEscopta._cilindro(st, 0.019, CONECTOR + Vector3(0, 0, -0.026), CONECTOR, 10)
	ModeloEscopta._caixa(st, Vector3(0.024, 0.012, 0.112), Vector3(-0.007, 0.050, -0.099), -0.04)
	st.set_color(Color("#F6E5FF"))
	ModeloEscopta._caixa(st, Vector3(0.013, 0.008, 0.048), Vector3(-0.007, 0.057, -0.13))
	_malha_caneta = st.commit()

	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passos := 16
	for i in passos:
		var a := deg_to_rad(lerpf(-143.0, 143.0, float(i) / passos))
		var b := deg_to_rad(lerpf(-143.0, 143.0, float(i + 1) / passos))
		var da := Vector3(sin(a), 0, cos(a))
		var db := Vector3(sin(b), 0, cos(b))
		var anel := [da * 0.078, db * 0.078, db * 0.058, da * 0.058]
		var meio := (da + db) * 0.034
		for j in 4:
			if (j == 1 and i < passos - 1) or (j == 3 and i > 0):
				continue
			var k := (j + 1) % 4
			ModeloEscopta._quad(st, anel[j] + Vector3.UP * 0.062, anel[k] + Vector3.UP * 0.062,
				anel[k] - Vector3.UP * 0.062, anel[j] - Vector3.UP * 0.062, meio)
		ModeloEscopta._quad(st, anel[0] + Vector3.UP * 0.062, anel[1] + Vector3.UP * 0.062,
			anel[2] + Vector3.UP * 0.062, anel[3] + Vector3.UP * 0.062, meio)
		ModeloEscopta._quad(st, anel[0] - Vector3.UP * 0.062, anel[1] - Vector3.UP * 0.062,
			anel[2] - Vector3.UP * 0.062, anel[3] - Vector3.UP * 0.062, meio)
	_malha_punho = st.commit()
