class_name ModeloGrampeador
extends RefCounted
## Grampeador Pneumático (arte do Jobiss, 2026-12-16): grampeador de mesa gigante com cabo de
## pistola azul, tampa creme que abre na dobradiça de trás, mangueira amarela em espiral e um
## tanquinho de ar rosa com manômetro preso no pulso.
## Duas malhas: o corpo (azul, metal, escuro, amarelo, rosa, creme) e a tampa (creme), que gira
## na dobradiça para o "tchac" do tiro e para abrir na recarga. ~1.400 triângulos, 7 draw calls.
## Frente = -Z. Medidas em metros, antes da escala da mão (Atirador.ESCALA_MAO).

const AZUL := Color("#86B4EC")
const CREME := Color("#F6E8C8")
const METAL := Color("#A7ACB8")
const ESCURO := Color("#3A3340")
const AMARELO := Color("#F7CB3A")
const ROSA := Color("#EF8FB8")
## Dobradiça da tampa (eixo X): a tampa é filha de um nó parado aqui.
const DOBRADICA := Vector3(0, 0.046, 0.074)
## Por onde o grampo sai (fenda na frente, embaixo da tampa).
const BOCA := Vector3(0, 0.012, -0.305)
## Centro do cabo (onde a mão direita segura).
const CABO := Vector3(0, -0.085, 0.05)
## Tanque de ar (eixo ao longo de Z), ao lado do pulso direito.
const TANQUE := Vector2(0.078, -0.072)

enum { S_AZUL, S_METAL, S_ESCURO, S_AMARELO, S_ROSA, S_CREME }

static var _corpo: ArrayMesh
static var _tampa: ArrayMesh
static var _grampo: ArrayMesh


## Grampeador pronto: Node3D com o corpo, o nó "Dobradica" (gire rotation.x: + abre) com a tampa
## dentro e o Marker3D "Boca".
static func criar() -> Node3D:
	_montar()
	var raiz := Node3D.new()
	raiz.name = "Grampeador"
	var corpo := MeshInstance3D.new()
	corpo.name = "Corpo"
	corpo.mesh = _corpo
	corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(corpo)
	var dob := Node3D.new()
	dob.name = "Dobradica"
	dob.position = DOBRADICA
	raiz.add_child(dob)
	var tampa := MeshInstance3D.new()
	tampa.name = "Tampa"
	tampa.mesh = _tampa
	tampa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dob.add_child(tampa)
	var boca := Marker3D.new()
	boca.name = "Boca"
	boca.position = BOCA
	raiz.add_child(boca)
	return raiz


## Um grampo (o que voa no tiro e fica cravado no chão): "U" de metal, 3 cm.
static func malha_grampo() -> ArrayMesh:
	if _grampo:
		return _grampo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var P := ModeloEscopta
	# perfil em U visto de lado (z, y), espessura em X
	P._perfil(st, [
		Vector2(-0.016, 0.0), Vector2(-0.016, -0.012), Vector2(-0.012, -0.012), Vector2(-0.012, -0.003),
		Vector2(0.012, -0.003), Vector2(0.012, -0.012), Vector2(0.016, -0.012), Vector2(0.016, 0.0),
	], 0.0025, 0.0)
	_grampo = st.commit()
	_grampo.surface_set_material(0, Catalogo.material(METAL.lightened(0.15)))
	return _grampo


## Barra de grampos (a "munição" que a mão esquerda põe na recarga).
static func malha_barra() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	ModeloEscopta._caixa(st, Vector3(0.022, 0.014, 0.16), Vector3.ZERO)
	var m := st.commit()
	m.surface_set_material(0, Catalogo.material(METAL.lightened(0.2)))
	return m


static func _montar() -> void:
	if _corpo:
		return
	var sts: Array[SurfaceTool] = []
	for i in 6:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts.append(st)
	var P := ModeloEscopta
	var az := sts[S_AZUL]
	var mt := sts[S_METAL]
	var es := sts[S_ESCURO]
	var am := sts[S_AMARELO]
	var ro := sts[S_ROSA]
	var cr := sts[S_CREME]

	# base azul: comprida e baixa, nariz redondo, sobe atrás para segurar a dobradiça
	P._perfil(az, [
		Vector2(-0.316, -0.004), Vector2(-0.312, -0.034), Vector2(-0.294, -0.05), Vector2(-0.24, -0.054),
		Vector2(0.02, -0.048), Vector2(0.086, -0.04), Vector2(0.104, -0.018), Vector2(0.104, 0.024), Vector2(0.09, 0.038),
		Vector2(0.06, 0.038), Vector2(0.045, 0.01), Vector2(-0.30, 0.006),
	], 0.033, 0.009)
	# cabo de pistola inclinado para trás, com os gomos dos dedos na frente
	P._perfil(az, [
		Vector2(0.004, -0.034), Vector2(0.078, -0.034), Vector2(0.09, -0.06), Vector2(0.112, -0.15),
		Vector2(0.106, -0.165), Vector2(0.05, -0.165), Vector2(0.04, -0.15), Vector2(0.036, -0.138),
		Vector2(0.026, -0.126), Vector2(0.03, -0.112), Vector2(0.018, -0.1), Vector2(0.022, -0.086),
		Vector2(0.01, -0.074), Vector2(0.014, -0.06), Vector2(0.004, -0.05),
	], 0.025, 0.008)
	# trilho de metal (o pente de grampos) aparecendo entre a base e a tampa, e a fenda escura
	P._perfil(mt, [
		Vector2(-0.296, 0.004), Vector2(0.046, 0.004), Vector2(0.046, 0.02), Vector2(-0.296, 0.02),
	], 0.027, 0.002)
	P._perfil(es, [
		Vector2(-0.306, 0.002), Vector2(-0.296, 0.002), Vector2(-0.296, 0.016), Vector2(-0.306, 0.016),
	], 0.022, 0.0)
	# dobradiça: rolo creme dos dois lados com o miolo de metal
	P._perfil(cr, _circulo(Vector2(DOBRADICA.z, DOBRADICA.y), 0.024, 12), 0.043, 0.004)
	P._perfil(mt, _circulo(Vector2(DOBRADICA.z, DOBRADICA.y), 0.011, 10), 0.046, 0.002)
	# bico de metal atrás da dobradiça, de onde sai a mangueira
	P._torno(mt, Vector2(0.0, DOBRADICA.y), [Vector2(0.118, 0.0), Vector2(0.118, 0.009), Vector2(0.09, 0.009), Vector2(0.09, 0.0)], 8)
	# mangueira amarela em espiral, do bico até o tanque
	var a := Vector3(0.0, DOBRADICA.y, 0.116)
	var d := Vector3(TANQUE.x, TANQUE.y, 0.118)
	var caminho := _bezier(a, a + Vector3(0, -0.02, 0.07), d + Vector3(-0.02, 0.04, -0.03), d, 40)
	_mola(am, caminho, 0.013, 5.5, 0.0045, 5)
	# tanque de ar rosa (cápsula ao longo de Z) com duas cintas e o bico da frente de metal
	P._torno(ro, TANQUE, [Vector2(0.25, 0.0), Vector2(0.25, 0.024), Vector2(0.238, 0.038), Vector2(0.226, 0.043), Vector2(0.142, 0.043), Vector2(0.13, 0.038), Vector2(0.118, 0.024), Vector2(0.118, 0.0)], 12)
	for z in [0.15, 0.214]:
		P._torno(mt, TANQUE, [Vector2(z + 0.007, 0.0), Vector2(z + 0.007, 0.047), Vector2(z - 0.007, 0.047), Vector2(z - 0.007, 0.0)], 12)
	P._torno(mt, TANQUE, [Vector2(0.122, 0.0), Vector2(0.122, 0.011), Vector2(0.108, 0.011), Vector2(0.108, 0.0)], 8)
	# manômetro em cima do tanque, virado para trás (para o jogador ver): pescoço, aro e mostrador
	var g := Vector2(TANQUE.x, TANQUE.y + 0.068)
	P._caixa(mt, Vector3(0.012, 0.03, 0.012), Vector3(TANQUE.x, TANQUE.y + 0.048, 0.205))
	P._torno(mt, g, [Vector2(0.214, 0.0), Vector2(0.214, 0.022), Vector2(0.21, 0.027), Vector2(0.192, 0.027), Vector2(0.192, 0.0)], 12)
	_disco_z(cr, g, 0.2145, 0.021, 12)
	# ponteiro e risquinhos do mostrador
	_quad_z(es, Vector3(g.x, g.y, 0.2152), Vector2(0.0025, 0.017), -0.7)
	for k in 5:
		var ang := deg_to_rad(-120.0 + 60.0 * k)
		var p := Vector3(g.x + sin(ang) * 0.016, g.y + cos(ang) * 0.016, 0.2152)
		_quad_z(es, p, Vector2(0.0015, 0.004), ang)
	_disco_z(es, g, 0.2156, 0.003, 6)

	_corpo = ArrayMesh.new()
	var cores := [AZUL, METAL, ESCURO, AMARELO, ROSA, CREME]
	for i in 6:
		sts[i].commit(_corpo)
		_corpo.surface_set_material(_corpo.get_surface_count() - 1, Catalogo.material(cores[i]))

	# tampa creme: gordinha, nariz arredondado, sobe para trás e abraça a dobradiça
	var tp := SurfaceTool.new()
	tp.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [
		Vector2(-0.318, 0.018), Vector2(-0.33, 0.036), Vector2(-0.328, 0.06), Vector2(-0.31, 0.078),
		Vector2(-0.27, 0.088), Vector2(-0.12, 0.1), Vector2(0.0, 0.11), Vector2(0.05, 0.11),
		Vector2(0.086, 0.098), Vector2(0.102, 0.074), Vector2(0.1, 0.05), Vector2(0.086, 0.032), Vector2(0.05, 0.022),
	]
	var rel: Array = []
	for p in pts:
		rel.append(p - Vector2(DOBRADICA.z, DOBRADICA.y))
	P._perfil(tp, rel, 0.04, 0.016)
	_tampa = tp.commit()
	_tampa.surface_set_material(0, Catalogo.material(CREME))


static func _circulo(c: Vector2, r: float, lados: int) -> Array:
	var p := []
	for i in lados:
		var ang := TAU * i / lados
		p.append(c + Vector2(cos(ang), sin(ang)) * r)
	return p


static func _bezier(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: int) -> Array[Vector3]:
	var l: Array[Vector3] = []
	for i in n + 1:
		var t := float(i) / n
		var u := 1.0 - t
		l.append(a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t)
	return l


## Mola: um tubo fino enrolado em volta de um caminho (a mangueira em espiral).
static func _mola(st: SurfaceTool, caminho: Array[Vector3], raio_mola: float, voltas: float,
		raio_tubo: float, lados: int) -> void:
	var n := caminho.size()
	var centros: Array[Vector3] = []
	var frentes: Array[Vector3] = []
	var ref := Vector3.RIGHT
	for i in n:
		var t: Vector3 = (caminho[mini(i + 1, n - 1)] - caminho[maxi(i - 1, 0)]).normalized()
		var x := (ref - t * ref.dot(t)).normalized()
		var y := t.cross(x)
		var ang := TAU * voltas * float(i) / (n - 1)
		var r := raio_mola * clampf(minf(i, n - 1 - i) / 3.0, 0.0, 1.0)  # pontas retas no bico e no tanque
		centros.append(caminho[i] + (x * cos(ang) + y * sin(ang)) * r)
	for i in n:
		frentes.append((centros[mini(i + 1, n - 1)] - centros[maxi(i - 1, 0)]).normalized())
	var aneis: Array = []
	for i in n:
		var t := frentes[i]
		var x := (Vector3.UP - t * Vector3.UP.dot(t))
		if x.length() < 0.01:
			x = Vector3.RIGHT - t * Vector3.RIGHT.dot(t)
		x = x.normalized()
		var y := t.cross(x)
		var anel: Array[Vector3] = []
		for k in lados:
			var ang := TAU * k / lados
			anel.append(x * cos(ang) + y * sin(ang))
		aneis.append(anel)
	for i in n - 1:
		var a0: Array[Vector3] = aneis[i]
		var a1: Array[Vector3] = aneis[i + 1]
		for k in lados:
			var j := (k + 1) % lados
			var v := [centros[i] + a0[k] * raio_tubo, centros[i] + a0[j] * raio_tubo,
				centros[i + 1] + a1[j] * raio_tubo, centros[i + 1] + a1[k] * raio_tubo]
			var nn := [a0[k], a0[j], a1[j], a1[k]]
			var fora := (a0[k] + a1[j]) * 0.5
			ModeloEscopta._tri_n(st, [v[0], v[1], v[2]], [nn[0], nn[1], nn[2]], fora)
			ModeloEscopta._tri_n(st, [v[0], v[2], v[3]], [nn[0], nn[2], nn[3]], fora)


## Disco virado para +Z (para trás, para o jogador).
static func _disco_z(st: SurfaceTool, c: Vector2, z: float, r: float, lados: int) -> void:
	var meio := Vector3(c.x, c.y, z)
	for i in lados:
		var a0 := TAU * i / lados
		var a1 := TAU * (i + 1) / lados
		var p0 := meio + Vector3(cos(a0), sin(a0), 0) * r
		var p1 := meio + Vector3(cos(a1), sin(a1), 0) * r
		ModeloEscopta._tri_n(st, [meio, p0, p1], [Vector3.BACK, Vector3.BACK, Vector3.BACK], Vector3.BACK)


## Retângulo fino virado para +Z, preso pela base em "p" e girado (ponteiro, risquinhos).
static func _quad_z(st: SurfaceTool, p: Vector3, tam: Vector2, giro: float) -> void:
	var b := Basis(Vector3.BACK, -giro)
	var v := [p + b * Vector3(-tam.x, 0, 0), p + b * Vector3(tam.x, 0, 0),
		p + b * Vector3(tam.x, tam.y, 0), p + b * Vector3(-tam.x, tam.y, 0)]
	var n := [Vector3.BACK, Vector3.BACK, Vector3.BACK]
	ModeloEscopta._tri_n(st, [v[0], v[1], v[2]], n, Vector3.BACK)
	ModeloEscopta._tri_n(st, [v[0], v[2], v[3]], n, Vector3.BACK)
