extends MeshInstance3D
## Arcos em degraus e fagulhas quadradas, atualizados a 12 quadros por segundo.

const PIXEL := 0.005
const VERDE_CLARO := Color("#A8FF6E")
const VERDE_FORTE := Color("#65FF24")

var _malha := ImmediateMesh.new()
var _sorteio := RandomNumberGenerator.new()
var _espera := 0.0
var _fase := 0.0
var _pulso := 0.0


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _malha
	_sorteio.seed = 73125


func disparar() -> void:
	_pulso = 0.24
	_espera = 0.0


func _process(delta: float) -> void:
	var dt := delta / maxf(Engine.time_scale, 0.001)
	_pulso = maxf(0.0, _pulso - dt)
	_espera -= dt
	if _espera > 0.0:
		return
	_espera = 1.0 / 12.0
	_fase += 0.22
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var olho := to_local(camera.global_position)
	var cima := global_basis.inverse() * camera.global_basis.y
	var lado := global_basis.inverse() * camera.global_basis.x
	_malha.clear_surfaces()
	_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var pontos := _arco(i)
		for j in range(1, pontos.size()):
			var a := pontos[j - 1]
			var b := pontos[j]
			var normal := (b - a).cross(olho - (a + b) * 0.5).normalized()
			var espessura := PIXEL * (0.58 if _pulso > 0.0 else 0.38)
			_fita(a, b, normal * espessura * 3.0, Color(0.24, 1.0, 0.08, 0.18))
			_fita(a, b, normal * espessura, VERDE_CLARO if j % 4 == 0 else VERDE_FORTE)
		for j in range(3, pontos.size(), 6):
			var offset := Vector3(_sorteio.randf_range(-0.021, 0.021), 0.017, -0.008)
			var ponto := (pontos[j] + offset).snapped(Vector3.ONE * PIXEL)
			var meio := cima.normalized() * PIXEL * 0.44
			_fita(ponto - meio, ponto + meio, lado.normalized() * PIXEL * 0.44, VERDE_CLARO)
	_malha.surface_end()


func _arco(i: int) -> PackedVector3Array:
	var pontos := PackedVector3Array()
	var angulo := _fase + TAU * i / 3.0
	var z := -0.48 + 0.16 * i
	for j in 20:
		var t := j / 19.0
		var raio := 0.155 - 0.022 * i + 0.018 * sin(t * PI) + _sorteio.randf_range(-0.012, 0.014)
		var theta := angulo + t * 1.75
		var p := Vector3(cos(theta) * raio, 0.025 + sin(theta) * raio, z + 0.25 * t)
		pontos.append(p.snapped(Vector3.ONE * PIXEL))
	return pontos


func _fita(a: Vector3, b: Vector3, margem: Vector3, cor: Color) -> void:
	_malha.surface_set_color(cor)
	for p in [a - margem, a + margem, b + margem, a - margem, b + margem, b - margem]:
		_malha.surface_add_vertex(p)
