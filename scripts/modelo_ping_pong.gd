class_name ModeloPingPong
extends RefCounted
## Modelo das Ping & Pong: duas pistolas de silhueta "Beretta" cartunesca, uma menta (Ping)
## e outra lilás (Pong), com o símbolo de sinal espelhado na lateral, cabo xadrez creme,
## listras creme na frente e atrás, miras creme e uma luzinha de status.
## Malha única por pistola com 5 superfícies (cor, cor escura, creme, metal, luzinha) =
## 5 draw calls cada, ~900 triângulos. Feita com os perfis do ModeloEscopta.
## Frente = -Z. Medidas em metros, antes da escala da mão (Atirador.ESCALA_MAO).

const PING := {
	"nome": "Ping", "cor": Color("#74D4AA"), "escura": Color("#24443F"),
	"luz": Color("#F08A6C"), "espelho": false,
}
const PONG := {
	"nome": "Pong", "cor": Color("#C8A2EA"), "escura": Color("#3F2A55"),
	"luz": Color("#7FE0B4"), "espelho": true,
}
const CREME := Color("#F4E4C1")
const METAL := Color("#3A3340")
## Onde sai o tiro (ponta do cano).
const BOCA := Vector3(0, 0.021, -0.292)
## Centro do cabo (onde a mão segura), no mesmo espaço.
const CABO := Vector3(0, -0.078, 0.03)

enum { S_COR, S_ESCURA, S_CREME, S_METAL, S_LUZ }

static var _malhas: Dictionary = {}


## Pistola pronta: Node3D com a malha e o Marker3D "Boca".
static func criar(qual: Dictionary) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = String(qual["nome"])
	var mi := MeshInstance3D.new()
	mi.name = "Malha"
	mi.mesh = malha(qual)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi)
	var boca := Marker3D.new()
	boca.name = "Boca"
	boca.position = BOCA
	raiz.add_child(boca)
	return raiz


static func malha(qual: Dictionary) -> ArrayMesh:
	var chave := String(qual["nome"])
	if _malhas.has(chave):
		return _malhas[chave]
	var sts: Array[SurfaceTool] = []
	for i in 5:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts.append(st)
	var cor := sts[S_COR]
	var esc := sts[S_ESCURA]
	var cr := sts[S_CREME]
	var mt := sts[S_METAL]
	var lz := sts[S_LUZ]
	var P := ModeloEscopta

	# ferrolho (em cima): bloco gordinho com a frente chanfrada
	P._perfil(cor, [
		Vector2(-0.272, 0.002), Vector2(-0.272, 0.03), Vector2(-0.258, 0.046), Vector2(0.06, 0.046),
		Vector2(0.072, 0.036), Vector2(0.072, 0.002),
	], 0.026, 0.006)
	# faixa escura na lateral do ferrolho (fundo do símbolo)
	P._perfil(esc, [
		Vector2(-0.215, 0.008), Vector2(-0.2, 0.038), Vector2(-0.02, 0.038), Vector2(-0.035, 0.008),
	], 0.0268, 0.0)
	# armação (embaixo do ferrolho) com o guarda-mato
	P._perfil(esc, [
		Vector2(-0.25, 0.003), Vector2(-0.25, -0.03), Vector2(-0.23, -0.038), Vector2(0.075, -0.038),
		Vector2(0.075, 0.003),
	], 0.023, 0.005)
	P._perfil(esc, [
		Vector2(-0.10, -0.036), Vector2(-0.10, -0.065), Vector2(-0.085, -0.082), Vector2(-0.02, -0.082),
		Vector2(-0.005, -0.06), Vector2(-0.005, -0.036), Vector2(-0.02, -0.036), Vector2(-0.024, -0.058),
		Vector2(-0.032, -0.068), Vector2(-0.077, -0.068), Vector2(-0.086, -0.058), Vector2(-0.086, -0.036),
	], 0.011, 0.003)
	# gatilho na cor da pistola
	P._perfil(cor, [
		Vector2(-0.046, -0.036), Vector2(-0.036, -0.036), Vector2(-0.034, -0.052), Vector2(-0.044, -0.063),
		Vector2(-0.05, -0.06), Vector2(-0.043, -0.05),
	], 0.006, 0.0015)
	# cabo inclinado com a base colorida
	var cabo := [
		Vector2(-0.008, -0.036), Vector2(0.075, -0.036), Vector2(0.11, -0.14), Vector2(0.112, -0.158),
		Vector2(0.03, -0.158), Vector2(0.026, -0.14),
	]
	P._perfil(esc, cabo, 0.022, 0.006)
	P._perfil(cor, [
		Vector2(0.024, -0.146), Vector2(0.112, -0.146), Vector2(0.116, -0.17), Vector2(0.024, -0.17),
	], 0.024, 0.005)
	# painel xadrez creme e quadradinhos escuros (dos dois lados)
	var painel := [
		Vector2(0.012, -0.05), Vector2(0.07, -0.05), Vector2(0.097, -0.135), Vector2(0.038, -0.135),
	]
	P._perfil(cr, painel, 0.0232, 0.0)
	for lin in 5:
		for col in 3:
			if (lin + col) % 2 == 1:
				continue
			var y0 := -0.052 - lin * 0.0166
			var y1 := y0 - 0.0166
			var inclina := 0.316  # o cabo inclina para trás descendo
			var z0 := 0.013 + col * 0.0195 + (-0.052 - y0) * inclina
			var z1 := z0 + 0.0195
			var dz := (y0 - y1) * inclina
			P._perfil(mt, [
				Vector2(z0, y0), Vector2(z1, y0), Vector2(z1 + dz, y1), Vector2(z0 + dz, y1),
			], 0.0236, 0.0)
	# listras creme: na frente da armação (inclinadas) e atrás no ferrolho
	for k in 3:
		var z := -0.236 + k * 0.022
		P._perfil(cr, [
			Vector2(z, -0.006), Vector2(z + 0.012, -0.006), Vector2(z + 0.003, -0.03), Vector2(z - 0.009, -0.03),
		], 0.0234, 0.0)
	for k in 3:
		var z := 0.008 + k * 0.016
		P._perfil(cr, [
			Vector2(z, 0.038), Vector2(z + 0.008, 0.038), Vector2(z + 0.002, 0.01), Vector2(z - 0.006, 0.01),
		], 0.0268, 0.0)
	# miras creme
	P._perfil(cr, [Vector2(-0.25, 0.046), Vector2(-0.232, 0.046), Vector2(-0.236, 0.06), Vector2(-0.246, 0.06)], 0.006, 0.002)
	P._perfil(cr, [Vector2(0.03, 0.046), Vector2(0.058, 0.046), Vector2(0.058, 0.062), Vector2(0.034, 0.062)], 0.014, 0.003)
	# cano redondo saindo da frente
	P._torno(mt, Vector2(0, 0.021), [
		Vector2(-0.25, 0.0), Vector2(-0.25, 0.017), Vector2(-0.286, 0.017), Vector2(-0.292, 0.013),
		Vector2(-0.292, 0.0)], 10)
	# símbolo de sinal: bolinha + 2 arcos; Ping abre para trás, Pong abre para a frente (espelhados)
	var lado_arco := 1.0 if not qual["espelho"] else -1.0
	var centro := Vector2(-0.118 - 0.022 * lado_arco, 0.023)
	P._perfil(cr, _circulo(centro, 0.0045, 8), 0.0275, 0.0)
	for k in 2:
		var r0 := 0.0085 + k * 0.0075
		P._perfil(cr, _arco(centro, r0, r0 + 0.0042, lado_arco), 0.0275, 0.0)
	# luzinha de status atrás do símbolo
	P._perfil(lz, _circulo(Vector2(-0.03 if not qual["espelho"] else -0.205, 0.028), 0.0055, 8), 0.0275, 0.0)

	var mesh := ArrayMesh.new()
	var cores := [qual["cor"], qual["escura"], CREME, METAL, qual["luz"]]
	for i in 5:
		sts[i].commit(mesh)
		mesh.surface_set_material(i, Catalogo.material(cores[i], i == S_LUZ))
	_malhas[chave] = mesh
	return mesh


static func _circulo(c: Vector2, r: float, lados: int) -> Array:
	var p := []
	for i in lados:
		var a := TAU * i / lados
		p.append(c + Vector2(cos(a), sin(a)) * r)
	return p


## Arco (pedaço de anel) aberto para +Z (lado 1) ou -Z (lado -1), de -55° a 55°.
static func _arco(c: Vector2, r0: float, r1: float, lado: float) -> Array:
	var p := []
	var n := 6
	for i in n + 1:
		var a := deg_to_rad(-55.0 + 110.0 * i / n)
		p.append(c + Vector2(cos(a) * lado, sin(a)) * r1)
	for i in range(n, -1, -1):
		var a := deg_to_rad(-55.0 + 110.0 * i / n)
		p.append(c + Vector2(cos(a) * lado, sin(a)) * r0)
	return p


static func contar_triangulos(m: ArrayMesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		n += (m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n
