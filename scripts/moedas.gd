class_name Moedas
extends MultiMeshInstance3D
## Moedinhas de ouro que saltam de quem morre pela Pistola RD de ouro: sobem, quicam no chão,
## rodopiam e somem. Só enfeite (os pontos são da Progressao). Todas num desenho só; passando do
## limite, as mais velhas dão lugar às novas.

const LIMITE := 72
const POR_MORTE := 8
const DURACAO := 1.5
const GRAVIDADE := 13.0
const RAIO := 0.080
const ESPESSURA := 0.040
const MASCARA_CHAO := 1
const QUIQUE := 0.48

const SHADER := """shader_type spatial;
render_mode unshaded, cull_back;
varying vec3 nm;
void vertex() { nm = NORMAL; }
void fragment() {
	// três tons de ouro, com um risco claro que passa quando a moeda gira
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(normalize(NORMAL), 0.0)).xyz);
	bool face = abs(nm.y) > 0.7;
	vec2 c = UV;
	float d = length(c);
	vec3 cor = face ? vec3(1.0, 0.87, 0.32) : vec3(1.0, 0.72, 0.20);
	if (face && d > 0.70) cor = vec3(1.0, 0.96, 0.66);
	if (face && abs(c.x) < 0.15 && abs(c.y) < 0.38) cor = vec3(0.86, 0.56, 0.14);
	if (face && step(0.80, fract(c.x * 0.5 + c.y * 0.3 + n.x * 1.3 + n.z)) > 0.0) cor = vec3(1.0, 0.98, 0.85);
	ALBEDO = pow(cor, vec3(2.2));
}
"""

static var _malha: ArrayMesh
static var _ouro: ShaderMaterial

var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _chao := PackedFloat32Array()
var _resta := PackedFloat32Array()
var _giro := PackedVector3Array()  # x, y = ângulos de agora; z = velocidade
var _proxima := 0


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# as moedas voam longe da origem: sem isto a câmera deixaria de desenhar
	custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	_preparar()
	material_override = _ouro
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _malha
	multimesh.instance_count = LIMITE
	_pos.resize(LIMITE)
	_vel.resize(LIMITE)
	_chao.resize(LIMITE)
	_resta.resize(LIMITE)
	_giro.resize(LIMITE)
	for i in LIMITE:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	visible = false
	set_process(false)


static func _preparar() -> void:
	if _malha == null:
		_malha = _fazer_malha()
		_ouro = ShaderMaterial.new()
		_ouro.shader = Shader.new()
		_ouro.shader.code = SHADER


## Uma moeda parada, para a placa de vídeo já conhecer a pintura (VisualTurbo.aquecer).
static func amostra() -> MultiMeshInstance3D:
	_preparar()
	var m := MultiMeshInstance3D.new()
	m.material_override = _ouro
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.mesh = _malha
	m.multimesh.instance_count = 1
	m.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	return m


func soltar(ponto: Vector3) -> void:
	var q := PhysicsRayQueryParameters3D.create(ponto + Vector3.UP * 0.1, ponto + Vector3.DOWN * 4.0, MASCARA_CHAO)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	var chao: float = r["position"].y if not r.is_empty() else ponto.y - 1.0
	var inicio := randf() * TAU
	for k in POR_MORTE:
		var i := _proxima
		_proxima = (_proxima + 1) % LIMITE
		# em leque, para não saírem empilhadas
		var lado := Vector3.RIGHT.rotated(Vector3.UP, inicio + TAU * (k + randf_range(-0.3, 0.3)) / POR_MORTE)
		_pos[i] = ponto + lado * 0.12
		_vel[i] = lado * randf_range(0.7, 1.7) + Vector3.UP * randf_range(3.6, 5.6)
		_chao[i] = chao + RAIO
		_resta[i] = DURACAO + randf_range(-0.2, 0.15)
		_giro[i] = Vector3(randf() * TAU, randf() * TAU, randf_range(11.0, 19.0))
	visible = true
	set_process(true)


func _process(dt: float) -> void:
	var viva := false
	for i in LIMITE:
		if _resta[i] <= 0.0:
			continue
		_resta[i] -= dt
		var tam := smoothstep(0.0, 0.18, _resta[i])
		if _resta[i] > 0.0:
			viva = true
			var v := _vel[i]
			v.y -= GRAVIDADE * dt
			var p := _pos[i] + v * dt
			var g := _giro[i]
			if p.y < _chao[i] and v.y < 0.0:
				p.y = _chao[i]
				v = Vector3(v.x * 0.6, -v.y * QUIQUE if v.y < -1.0 else 0.0, v.z * 0.6)
				g.z *= 0.75
			g.x += g.z * dt
			_pos[i] = p
			_vel[i] = v
			_giro[i] = g
		var base := Basis(Vector3.UP, _giro[i].y) * Basis(Vector3.RIGHT, _giro[i].x)
		multimesh.set_instance_transform(i, Transform3D(base.scaled(Vector3.ONE * tam), _pos[i]))
	visible = viva  # sem moeda no ar não se desenha nada
	set_process(viva)


## Disco de 12 lados com beirada. UV = lugar na face, de -1 a 1.
static func _fazer_malha() -> ArrayMesh:
	const LADOS := 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ponto := func(k: int, y: float, n: Vector3) -> void:
		var a := TAU * k / LADOS
		st.set_normal(n if n != Vector3.ZERO else Vector3(cos(a), 0, sin(a)))
		st.set_uv(Vector2(cos(a), sin(a)))
		st.add_vertex(Vector3(cos(a) * RAIO, y, sin(a) * RAIO))
	const M := ESPESSURA * 0.5
	for k in LADOS:
		for lado in [1.0, -1.0]:
			st.set_normal(Vector3.UP * lado)
			st.set_uv(Vector2.ZERO)
			st.add_vertex(Vector3.UP * lado * M)
			ponto.call(k if lado > 0.0 else k + 1, lado * M, Vector3.UP * lado)
			ponto.call(k + 1 if lado > 0.0 else k, lado * M, Vector3.UP * lado)
		for q: Array in [[k, M], [k, -M], [k + 1, -M], [k, M], [k + 1, -M], [k + 1, M]]:
			ponto.call(q[0], q[1], Vector3.ZERO)
	return st.commit()
