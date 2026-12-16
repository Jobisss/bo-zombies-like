class_name ModeloKatana
extends RefCounted
## Modelo da Katana Fibra: lâmina violeta levemente curva com um fio menta no meio e o gume
## claro, guarda dourada em leque, cabo roxo com losangos menta, ponteira dourada e um pingente
## de estrela pendurado. Malha única com 5 superfícies (violeta, violeta claro, menta, dourado,
## roxo) = 5 draw calls, ~700 triângulos. Feita com os perfis do ModeloEscopta.
## A lâmina vai para -Z, o cabo para +Z, o gume para baixo (-Y). Medidas antes da escala da mão.

const VIOLETA := Color("#6E72D8")
const VIOLETA_CLARO := Color("#A9B0F2")
const MENTA := Color("#7FE3B6")
const DOURADO := Color("#E9C47E")
const ROXO := Color("#3F2A55")
## Ponta da lâmina e onde o cabo é segurado (mão de cima e de baixo).
const PONTA := Vector3(0, 0.03, -0.86)
const MAO_CIMA := Vector3(0, 0, 0.065)
const MAO_BAIXO := Vector3(0, 0, 0.175)

enum { S_VIOLETA, S_CLARO, S_MENTA, S_DOURADO, S_ROXO }

static var _malha: ArrayMesh


static func criar() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "KatanaFibra"
	mi.mesh = malha()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func malha() -> ArrayMesh:
	if _malha:
		return _malha
	var sts: Array[SurfaceTool] = []
	for i in 5:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts.append(st)
	var P := ModeloEscopta

	# lâmina: costas curvas (sobem para a ponta) e gume embaixo, ponta em bisel
	var costas: Array = []
	var gume: Array = []
	var n := 10
	for i in n + 1:
		var t := float(i) / n
		var z := lerpf(-0.04, -0.80, t)
		var curva := 0.03 * t * t
		costas.append(Vector2(z, 0.016 + curva))
		gume.append(Vector2(z, -0.018 + curva))
	var lamina: Array = costas.duplicate()
	lamina.append(_ponta_2d())
	gume.reverse()
	lamina.append_array(gume)
	P._perfil(sts[S_VIOLETA], lamina, 0.0055, 0.0025)
	# gume claro (faixa de baixo) e fio menta no meio, um pouco para fora da lâmina
	var faixa: Array = []
	var fio_a: Array = []
	var fio_b: Array = []
	for i in n + 1:
		var t := float(i) / n
		var z := lerpf(-0.045, -0.78, t)
		var curva := 0.03 * t * t
		faixa.append(Vector2(z, -0.009 + curva))
		fio_a.append(Vector2(z, 0.004 + curva))
		fio_b.append(Vector2(z, 0.0 + curva))
	var gume_claro: Array = faixa.duplicate()
	gume_claro.append(Vector2(-0.835, 0.012))
	for i in range(n, -1, -1):
		var t := float(i) / n
		gume_claro.append(Vector2(lerpf(-0.045, -0.78, t), -0.0165 + 0.03 * t * t))
	P._perfil(sts[S_CLARO], gume_claro, 0.0058, 0.0)
	fio_b.reverse()
	var fio: Array = fio_a.duplicate()
	fio.append_array(fio_b)
	P._perfil(sts[S_MENTA], fio, 0.0061, 0.0)

	# colarinho dourado (habaki) e guarda em leque (deitada no plano XY)
	P._perfil(sts[S_DOURADO], [Vector2(-0.045, 0.02), Vector2(-0.01, 0.022), Vector2(-0.01, -0.022), Vector2(-0.045, -0.02)], 0.009, 0.002)
	var leque := SurfaceTool.new()
	leque.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = [Vector2(-0.02, -0.03)]
	for k in 9:
		var a := deg_to_rad(lerpf(200.0, -20.0, k / 8.0))
		var r := 0.072 if k % 2 == 0 else 0.062  # bordinha ondulada do leque
		pts.append(Vector2(cos(a) * r * 0.75, 0.012 + sin(a) * r))
	pts.append(Vector2(0.02, -0.03))
	P._perfil(leque, pts, 0.007, 0.002)  # perfil em (z, y): vira (x, y) girando 90° em Y
	sts[S_DOURADO].append_from(leque.commit(), 0, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0, -0.005)))

	# cabo roxo (8 lados, achatado) com losangos menta dos dois lados e ponteira dourada
	P._torno(sts[S_ROXO], Vector2(0, 0), [
		Vector2(0.0, 0.0), Vector2(0.0, 0.019), Vector2(0.235, 0.017), Vector2(0.235, 0.0)], 8)
	for k in 4:
		var z := 0.03 + k * 0.05
		P._perfil(sts[S_MENTA], [Vector2(z - 0.016, 0.0), Vector2(z, 0.011), Vector2(z + 0.016, 0.0), Vector2(z, -0.011)], 0.0185, 0.0)
	P._torno(sts[S_DOURADO], Vector2(0, 0), [
		Vector2(0.232, 0.0), Vector2(0.232, 0.021), Vector2(0.255, 0.019), Vector2(0.262, 0.0)], 8)
	# argolinha e pingente de estrela
	P._torno(sts[S_DOURADO], Vector2(0, -0.026), [
		Vector2(0.243, 0.0), Vector2(0.243, 0.004), Vector2(0.252, 0.004), Vector2(0.252, 0.0)], 6)
	var estrela := SurfaceTool.new()
	estrela.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pontas := P._pontas(0.02)
	var poly: Array = []
	for q in pontas:
		poly.append(Vector2(q.x, q.y))
	P._perfil(estrela, poly, 0.004, 0.0015)
	sts[S_DOURADO].append_from(estrela.commit(), 0, Transform3D(Basis(Vector3.UP, PI * 0.5).rotated(Vector3.UP, 0.3), Vector3(0, -0.055, 0.25)))

	var mesh := ArrayMesh.new()
	var cores := [VIOLETA, VIOLETA_CLARO, MENTA, DOURADO, ROXO]
	for i in 5:
		sts[i].commit(mesh)
		mesh.surface_set_material(i, Catalogo.material(cores[i], i == S_MENTA))
	_malha = mesh
	return mesh


## Camada de sangue por cima das duas faces da lâmina (UV: x ao longo da lâmina, y do gume às
## costas). O shader mostra manchas conforme "sujeira" (0 a 1): sujando, as manchas crescem;
## limpando, somem aos poucos. Sem transparência (descarta pixel): barato na GT 710.
static func malha_sangue() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	for lado in [-1.0, 1.0]:
		var x: float = 0.0068 * lado
		for i in n:
			var t0 := float(i) / n
			var t1 := float(i + 1) / n
			var pts: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			for t: float in [t0, t1]:
				var z := lerpf(-0.06, -0.80, t)
				var curva := 0.03 * t * t
				var largura := lerpf(1.0, 0.75, t)  # afina para a ponta
				pts.append(Vector3(x, -0.0175 + curva, z))
				pts.append(Vector3(x, -0.0175 + curva + 0.033 * largura, z))
				uvs.append(Vector2(t, 0.0))
				uvs.append(Vector2(t, 1.0))
			var ordem := [0, 1, 3, 0, 3, 2] if lado > 0.0 else [0, 3, 1, 0, 2, 3]
			for k in ordem:
				st.set_normal(Vector3(lado, 0, 0))
				st.set_uv(uvs[k])
				st.add_vertex(pts[k])
	return st.commit()


static func material_sangue() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float sujeira = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float n = ruido(UV * vec2(16.0, 3.0)) * 0.65 + ruido(UV * vec2(42.0, 7.0)) * 0.35;
	// mais sangue perto do gume e da ponta
	float perto = (1.0 - UV.y) * 0.45 + UV.x * 0.3;
	if (n * 0.7 + perto * 0.5 < 1.15 - sujeira) {
		discard;
	}
	ALBEDO = mix(vec3(0.55, 0.04, 0.1), vec3(0.91, 0.14, 0.23), smoothstep(0.3, 0.8, n));
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


static func _ponta_2d() -> Vector2:
	return Vector2(PONTA.z, PONTA.y)
