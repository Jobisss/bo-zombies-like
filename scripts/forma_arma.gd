class_name FormaArma
extends RefCounted
## Ferramentas para montar em código a malha das armas do 2º turbo: peças gordas de borda redonda,
## tornos, tubos, medalhas. Cor do vértice: vermelho = material (tipo / 8), verde = fio claro da quina.
## Frente = -Z, medidas em metros.

const VAZIO := Vector2(0.98, 0.98)

## Pedaços da textura de gravuras: nome -> [z frente, z trás, y baixo, y cima, u0, v0, u1, v1].
var regioes := {}
## Posição e giro aplicados nas peças seguintes (para peças fora do meio ou inclinadas).
var mover := Transform3D.IDENTITY
var st := SurfaceTool.new()


func _init(pedacos := {}) -> void:
	regioes = pedacos
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


func fechar() -> ArrayMesh:
	st.index()
	st.optimize_indices_for_cache()
	return st.commit()


func vert(v: Vector3, n: Vector3, tipo: int, ponto := VAZIO, borda := 0.0) -> void:
	st.set_color(Color(tipo / 8.0, borda, 0))
	st.set_normal((mover.basis * n).normalized() if mover != Transform3D.IDENTITY else n)
	st.set_uv(ponto)
	st.add_vertex(mover * v)


## Triângulo com normais prontas; a ordem sai das normais.
func tri(v: Array, n: Array, tipo: int, pontos: Array = [VAZIO, VAZIO, VAZIO],
		borda: Array = [0.0, 0.0, 0.0]) -> void:
	var face: Vector3 = (v[1] - v[0]).cross(v[2] - v[0])
	if face.length_squared() < 1e-16:
		return
	# peça espelhada por "mover" troca o lado da face
	var frente := face.dot(n[0] + n[1] + n[2]) * mover.basis.determinant() > 0.0
	for k in ([0, 2, 1] if frente else [0, 1, 2]):
		vert(v[k], n[k], tipo, pontos[k], borda[k])


func quad(v: Array, n: Array, tipo: int, pontos: Array = [VAZIO, VAZIO, VAZIO, VAZIO],
		borda: Array = [0.0, 0.0, 0.0, 0.0]) -> void:
	tri([v[0], v[1], v[2]], [n[0], n[1], n[2]], tipo, [pontos[0], pontos[1], pontos[2]], [borda[0], borda[1], borda[2]])
	tri([v[0], v[2], v[3]], [n[0], n[2], n[3]], tipo, [pontos[0], pontos[2], pontos[3]], [borda[0], borda[2], borda[3]])


func face(v: Array[Vector3], n: Vector3, tipo: int) -> void:
	for i in range(1, v.size() - 1):
		tri([v[0], v[i], v[i + 1]], [n, n, n], tipo)


## Pedaço da textura para um ponto da lateral. "nome_d" = desenho próprio do lado direito.
func uv(regiao: String, z: float, y: float, lado := -1.0) -> Vector2:
	if regiao == "":
		return VAZIO
	var r: Array = regioes[regiao + "_d"] if lado > 0.0 and regioes.has(regiao + "_d") else regioes[regiao]
	return Vector2(lerpf(r[4], r[6], inverse_lerp(r[0], r[1], z)), lerpf(r[7], r[5], inverse_lerp(r[2], r[3], y)))


## Contorno visto de lado (z, y, raio do canto) encolhido em "dentro", com os cantos em arco.
## Devolve [pontos, normais], sempre com a mesma quantidade para o mesmo desenho.
static func contorno(cantos: Array, dentro: float) -> Array:
	var n := cantos.size()
	var area := 0.0
	for i in n:
		var a: Vector3 = cantos[i]
		var b: Vector3 = cantos[(i + 1) % n]
		area += a.x * b.y - b.x * a.y
	var sinal := signf(area)
	var pts := PackedVector2Array()
	var nor := PackedVector2Array()
	for i in n:
		var c := Vector2(cantos[i].x, cantos[i].y)
		var d0 := (c - Vector2(cantos[i - 1].x, cantos[i - 1].y)).normalized()
		var prox: Vector3 = cantos[(i + 1) % n]
		var d1 := (Vector2(prox.x, prox.y) - c).normalized()
		var n0 := Vector2(d0.y, -d0.x) * sinal
		var n1 := Vector2(d1.y, -d1.x) * sinal
		var m := (n0 + n1) / (1.0 + n0.dot(n1))  # canto do contorno encolhido
		var q := c - m * dentro
		var convexo := d0.cross(d1) * sinal > 0.0
		var raio: float = maxf(cantos[i].z - dentro, 0.0) if convexo else float(cantos[i].z) + dentro
		var centro := q - m * raio if convexo else q + m * raio
		var ang := n0.angle_to(n1)
		# pontos pelo quanto o canto dobra e pelo tamanho dele: mais que isto o olho não vê e a placa paga
		var raio_canto := float(cantos[i].z)
		var dobra := 90.0 if raio_canto <= 0.0 else (46.0 if raio_canto < 0.0065 else (34.0 if raio_canto < 0.02 else 20.0))
		var arco := clampi(ceili(absf(rad_to_deg(ang)) / dobra - 0.05), 1, 6)
		for k in arco + 1:
			var nn := n0.rotated(ang * k / arco)
			pts.append(centro + nn * raio if convexo else centro - nn * raio)
			nor.append(nn)
	return [pts, nor]


## Peça gorda: o contorno de lado com espessura 2 * meia em volta de x, e a borda arredondada.
## afina: quanto a peça estreita do meio para cima.
func macio(cantos: Array, x: float, meia: float, borda: float, tipo: int,
		regiao := "", passos := 2, afina := 0.0) -> void:
	var y1 := -INF
	for c: Vector3 in cantos:
		y1 = maxf(y1, c.y)
	var aneis: Array = []
	for j in passos + 1:
		var a := PI * 0.5 * j / passos
		var c := contorno(cantos, borda * (1.0 - cos(a)))
		aneis.append([c[0], c[1], meia - borda + borda * sin(a), a])
	var estreita := func(v: Vector3, n: Vector3) -> Array:
		if afina <= 0.0:
			return [v, n]
		var alto := clampf(v.y / y1, 0.0, 1.0)
		var f := 1.0 - afina * alto * alto
		return [Vector3(v.x * f, v.y, v.z), Vector3(n.x, n.y + absf(n.x) * 2.0 * afina * alto * meia / y1, n.z).normalized()]
	var faz := func(j: int, i: int, lado: float) -> Array:
		var anel: Array = aneis[j]
		var q: Vector2 = anel[0][i]
		var nn: Vector2 = anel[1][i]
		var cosseno := cos(float(anel[3]))
		var vn: Array = estreita.call(Vector3(lado * float(anel[2]), q.y, q.x), Vector3(lado * sin(float(anel[3])), nn.y * cosseno, nn.x * cosseno))
		return [vn[0] + Vector3(x, 0, 0), vn[1], uv(regiao, q.x, q.y, lado)]
	var total: int = (aneis[0][0] as PackedVector2Array).size()
	for i in total:
		var k := (i + 1) % total
		var a: Array = faz.call(0, i, -1.0)
		var b: Array = faz.call(0, k, -1.0)
		var c: Array = faz.call(0, k, 1.0)
		var d: Array = faz.call(0, i, 1.0)
		quad([a[0], b[0], c[0], d[0]], [a[1], b[1], c[1], d[1]], tipo)
		for lado in [-1.0, 1.0]:
			for j in passos:
				a = faz.call(j, i, lado)
				b = faz.call(j, k, lado)
				c = faz.call(j + 1, k, lado)
				d = faz.call(j + 1, i, lado)
				var claro0 := 1.0 if j == passos / 2 else 0.0
				var claro1 := 1.0 if j + 1 == passos / 2 else 0.0
				quad([a[0], b[0], c[0], d[0]], [a[1], b[1], c[1], d[1]], tipo, [a[2], b[2], c[2], d[2]], [claro0, claro0, claro1, claro1])
	# tampa: pontos repetidos (canto sem raio) atrapalham a triangulação
	var limpos := PackedVector2Array()
	var idx: Array[int] = []
	for i in total:
		var q: Vector2 = aneis[passos][0][i]
		if limpos.is_empty() or (q.distance_to(limpos[-1]) > 1e-5 and (i < total - 1 or q.distance_to(limpos[0]) > 1e-5)):
			limpos.append(q)
			idx.append(i)
	var tris := Geometry2D.triangulate_polygon(limpos)
	for lado in [-1.0, 1.0]:
		for t in range(0, tris.size(), 3):
			var v: Array = [faz.call(passos, idx[tris[t]], lado), faz.call(passos, idx[tris[t + 1]], lado), faz.call(passos, idx[tris[t + 2]], lado)]
			tri([v[0][0], v[1][0], v[2][0]], [v[0][1], v[1][1], v[2][1]], tipo, [v[0][2], v[1][2], v[2][2]])


## Peça de torno em volta de Z na altura y: [[z, raio], ...] da parte de fora para dentro.
func torno(y: float, perfil: Array, tipo: int, lados: int) -> void:
	for s in perfil.size() - 1:
		var a := Vector2(perfil[s][0], perfil[s][1])
		var b := Vector2(perfil[s + 1][0], perfil[s + 1][1])
		var d := (b - a).normalized()
		var nr := -d.x
		var nz := d.y
		for i in lados:
			var v: Array = []
			var n: Array = []
			for q: Array in [[a, i], [a, i + 1], [b, i + 1], [b, i]]:
				var ang := TAU * float(q[1]) / lados
				var raio := Vector3(cos(ang), sin(ang), 0)
				v.append(Vector3(0, y, 0) + raio * (q[0] as Vector2).y + Vector3(0, 0, (q[0] as Vector2).x))
				n.append((raio * nr + Vector3(0, 0, nz)).normalized())
			quad(v, n, tipo)


## Como o torno, mas com lados retos e um lado deitado em cima (cano de oito faces, por exemplo).
func prisma(y: float, perfil: Array, tipo: int, lados: int) -> void:
	var meia := PI / lados
	for s in perfil.size() - 1:
		var a := Vector2(perfil[s][0], perfil[s][1])
		var b := Vector2(perfil[s + 1][0], perfil[s + 1][1])
		var d := (b - a).normalized()
		for i in lados:
			var ang := PI * 0.5 + TAU * i / lados
			var n := (Vector3(cos(ang), sin(ang), 0) * -d.x + Vector3(0, 0, d.y)).normalized()
			var v: Array = []
			for q: Array in [[a, -meia], [a, meia], [b, meia], [b, -meia]]:
				var c: float = ang + q[1]
				v.append(Vector3(0, y, 0) + Vector3(cos(c), sin(c), 0) * (q[0] as Vector2).y / cos(meia) + Vector3(0, 0, (q[0] as Vector2).x))
			quad(v, [n, n, n, n], tipo)


## Tubo redondo por pontos soltos no espaço. cima = direção que nunca fica ao longo do caminho;
## afina = grossura da ponta em relação ao começo.
func cordao(pts: Array, cima: Vector3, raio: float, tipo: int, afina := 1.0) -> void:
	const LADOS := 5
	var aneis: Array = []
	for i in pts.size():
		var rumo: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		var y := rumo.cross(cima).normalized()
		var x := y.cross(rumo)
		var r := raio * lerpf(1.0, afina, float(i) / (pts.size() - 1))
		var v: Array = []
		var n: Array = []
		for k in LADOS + 1:
			var a := TAU * k / LADOS
			var fora := x * cos(a) + y * sin(a)
			v.append((pts[i] as Vector3) + fora * r)
			n.append(fora)
		aneis.append([v, n])
	for i in pts.size() - 1:
		for k in LADOS:
			var a: Array = aneis[i]
			var b: Array = aneis[i + 1]
			quad([a[0][k], a[0][k + 1], b[0][k + 1], b[0][k]], [a[1][k], a[1][k + 1], b[1][k + 1], b[1][k]], tipo)
	for k in range(1, LADOS - 1):  # tampa da ponta grossa
		var fora: Vector3 = ((pts[0] as Vector3) - pts[1]).normalized()
		tri([aneis[0][0][0], aneis[0][0][k], aneis[0][0][k + 1]], [fora, fora, fora], tipo)


## Tubo achatado que segue um caminho visto de lado (z, y). rx = meia largura, ry = meia espessura.
func tubo(pts: Array, rx: float, ry: float, tipo: int) -> void:
	const LADOS := 6
	var fechado: bool = (pts[0] as Vector2).distance_to(pts[-1]) < 1e-4
	var caminho := Curve2D.new()
	for i in pts.size():
		var antes: Vector2 = pts[i - 1] if i > 0 else (pts[-2] if fechado else pts[0])
		var depois: Vector2 = pts[i + 1] if i < pts.size() - 1 else (pts[1] if fechado else pts[-1])
		var tan := (depois - antes) / 6.0
		caminho.add_point(pts[i], -tan, tan)
	var passos := (pts.size() - 1) * 2
	var aneis: Array = []
	for s in passos + 1:
		var u := float(s) / passos * (pts.size() - 1)
		var i := mini(int(u), pts.size() - 2)
		var c := caminho.sample(i, u - i)
		var t := (caminho.sample(i, minf(u - i + 0.02, 1.0)) - caminho.sample(i, maxf(u - i - 0.02, 0.0))).normalized()
		var lado := Vector2(-t.y, t.x)
		var v: Array = []
		var n: Array = []
		for k in LADOS + 1:
			var ang := TAU * k / LADOS
			var fora := lado * sin(ang)
			v.append(Vector3(cos(ang) * rx, c.y + fora.y * ry, c.x + fora.x * ry))
			n.append(Vector3(cos(ang) / rx, fora.y / ry, fora.x / ry).normalized())
		aneis.append([v, n])
	for s in passos:
		for k in LADOS:
			var a: Array = aneis[s]
			var b: Array = aneis[s + 1]
			quad([a[0][k], a[0][k + 1], b[0][k + 1], b[0][k]], [a[1][k], a[1][k + 1], b[1][k + 1], b[1][k]], tipo)
	if not fechado:
		for ponta in [0, passos]:
			var anel: Array = aneis[ponta]
			var viz: Array = aneis[1 if ponta == 0 else passos - 1]
			var fora: Vector3 = (anel[0][0] - viz[0][0]).normalized()
			for k in range(1, LADOS - 1):
				tri([anel[0][0], anel[0][k], anel[0][k + 1]], [fora, fora, fora], tipo)


## Medalha redonda na lateral, de x0 a x1.
func disco(lado: float, c: Vector2, raio: float, x0: float, x1: float, tipo: int) -> void:
	const LADOS := 14
	for i in LADOS:
		var a := Vector2.from_angle(TAU * i / LADOS)
		var b := Vector2.from_angle(TAU * (i + 1) / LADOS)
		var na := Vector3(0, a.y, a.x)
		var nb := Vector3(0, b.y, b.x)
		var meio := Vector3(0, c.y, c.x)
		var fora := Vector3(lado, 0, 0)
		var p0 := meio + na * raio
		var p1 := meio + nb * raio
		quad([p0 + fora * x0, p1 + fora * x0, p1 + fora * x1, p0 + fora * x1], [na, nb, nb, na], tipo)
		tri([meio + fora * x1, p0 + fora * x1, p1 + fora * x1], [fora, fora, fora], tipo)


## ate: quantos andares desenhar de cima para baixo (a parte escondida pode ficar de fora).
func bola(c: Vector3, raio: float, tipo: int, lados := 8, andares := 4, ate := 99) -> void:
	for i in mini(andares, ate):
		for k in lados:
			var n: Array = []
			for q: Array in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var fi := PI * float(q[0]) / andares
				var te := TAU * float(q[1]) / lados
				n.append(Vector3(sin(fi) * cos(te), cos(fi), sin(fi) * sin(te)))
			quad(n.map(func(v: Vector3) -> Vector3: return c + v * raio), n, tipo)


## Casco redondo ao longo de Z (cabeça, focinho, barriga). Cada corte é [z, meia largura, y baixo, y alto],
## da frente para trás. quina: 1 = oval, menor = mais quadrado. tipos: [em cima, dos lados, embaixo].
func casco(cortes: Array, quina: float, tipos: Array, regiao := "", lados := 16) -> void:
	var ponto := func(s: int, k: int) -> Vector3:
		var c: Array = cortes[clampi(s, 0, cortes.size() - 1)]
		var a := TAU * (k + 0.5) / lados
		return Vector3(signf(cos(a)) * pow(absf(cos(a)), quina) * float(c[1]),
			(float(c[2]) + float(c[3])) * 0.5 + signf(sin(a)) * pow(absf(sin(a)), quina) * (float(c[3]) - float(c[2])) * 0.5, c[0])
	var normal := func(s: int, k: int) -> Vector3:
		var volta: Vector3 = ponto.call(s, k + 1) - ponto.call(s, k - 1)
		var anda: Vector3 = ponto.call(s + 1, k) - ponto.call(s - 1, k)
		return volta.cross(anda).normalized()
	for s in cortes.size() - 1:
		for k in lados:
			var alto := sin(TAU * (k + 1.0) / lados)
			var tipo: int = tipos[0] if alto > 0.72 else (tipos[2] if alto < -0.72 else tipos[1])
			var v: Array = []
			var n: Array = []
			var p: Array = []
			for q: Array in [[s, k], [s, k + 1], [s + 1, k + 1], [s + 1, k]]:
				var onde: Vector3 = ponto.call(q[0], q[1])
				v.append(onde)
				n.append(normal.call(q[0], q[1]))
				p.append(uv(regiao, onde.z, onde.y, signf(onde.x)))
			quad(v, n, tipo, p)
	for s: int in [0, cortes.size() - 1]:
		var fora := Vector3(0, 0, -1.0 if s == 0 else 1.0)
		for k in range(1, lados - 1):
			tri([ponto.call(s, 0), ponto.call(s, k), ponto.call(s, k + 1)], [fora, fora, fora], tipos[1])


## Dente ou espinho: pirâmide de base quadrada em "p", com a ponta em "ponta".
func espinho(p: Vector3, ponta: Vector3, meia: float, tipo: int) -> void:
	var rumo := (ponta - p).normalized()
	var x := rumo.cross(Vector3.BACK if absf(rumo.z) < 0.9 else Vector3.UP).normalized() * meia
	var z := rumo.cross(x)
	for i in 4:
		var a: Vector3 = [x + z, x - z, -x - z, -x + z][i]
		var b: Vector3 = [x - z, -x - z, -x + z, x + z][i]
		var n := ((a + b).normalized() + rumo * meia / p.distance_to(ponta)).normalized()
		tri([p + a, p + b, ponta], [n, n, n], tipo)


## Pele lisa por anéis com o mesmo número de pontos, um tipo por faixa. "centro" fica do lado de
## dentro (é dele que as normais fogem); claro = faixas com o fio claro da quina; ponto(v) dá o
## lugar na gravura. Quina viva: comece outra pele.
func pele(aneis: Array[PackedVector3Array], tipos: Array, centro: Vector3, claros: Array = [], ponto := Callable()) -> void:
	var lados := aneis[0].size()
	var normais: Array[PackedVector3Array] = []
	for s in aneis.size():
		var linha := PackedVector3Array()
		var antes := aneis[maxi(s - 1, 0)]
		var depois := aneis[mini(s + 1, aneis.size() - 1)]
		for i in lados:
			var volta := aneis[s][(i + 1) % lados] - aneis[s][i - 1]
			if volta.length_squared() < 1e-10:  # anel fechado num ponto só
				volta = antes[(i + 1) % lados] - antes[i - 1]
			var n := volta.cross(depois[i] - antes[i]).normalized()
			linha.append(n if n.dot(aneis[s][i] - centro) >= 0.0 else -n)
		normais.append(linha)
	for s in aneis.size() - 1:
		for i in lados:
			var v: Array = []
			var n: Array = []
			var p: Array = []
			var b: Array = []
			for q: Array in [[s, i], [s, i + 1], [s + 1, i + 1], [s + 1, i]]:
				var onde := aneis[q[0]][int(q[1]) % lados]
				v.append(onde)
				n.append(normais[q[0]][int(q[1]) % lados])
				p.append(ponto.call(onde) if ponto.is_valid() else VAZIO)
				b.append(1.0 if q[0] in claros else 0.0)
			quad(v, n, tipos[s], p, b)
