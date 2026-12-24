extends RefCounted
## Plantas de vaso (22/12/2026): samambaia, espada-de-são-jorge, costela-de-adão e lírio-da-paz.
##
## Leve para a GT 710: cada planta são 2 malhas (vaso e folhas) com o mesmo material, um atlas só
## (dados/texturas_pecas/plantas.png, feito por ferramentas/textura_plantas.py), então todas as
## plantas de um lote viram UM desenho. O recorte das folhas é da malha: nada de transparência.
## O vaso é a parte "var": troca de cor no Montador. O espaço ocupado é o da samambaia antiga.

const CAT := "Escritório"
const ATLAS := 512.0
# pedaços do atlas em px (iguais aos de ferramentas/textura_plantas.py)
const R_SAMAMBAIA := Rect2(0, 0, 128, 256)
const R_ESPADA := Rect2(128, 0, 64, 256)
const R_LIRIO := Rect2(192, 0, 128, 256)
const R_COSTELA := Rect2(320, 0, 192, 256)
const R_VASO := Rect2(0, 256, 256, 128)
const R_VASO_FRISO := Rect2(0, 384, 256, 128)
const R_TERRA := Rect2(256, 256, 128, 128)
const R_FLOR := Rect2(384, 256, 64, 128)
const R_MIOLO := Rect2(448, 256, 32, 64)
const R_TALO := Rect2(480, 256, 32, 64)
const R_MADEIRA := Rect2(448, 320, 64, 64)

const TAM_VASO := Vector3(0.36, 0.38, 0.36)
const TAM_FOLHAS := Vector3(0.9, 0.7, 0.9)
const LADOS_VASO := 12
const OURO := 2.39996  # ângulo de ouro: espalha as folhas sem repetir

# Contorno de meia folha: [t na nervura, t na borda, largura 0 a 1], da base para a ponta.
const FOLHA_ESPADA := [[0.0, 0.0, 0.5], [0.3, 0.3, 0.85], [0.6, 0.6, 1.0], [0.85, 0.85, 0.7], [1.0, 1.0, 0.0]]
const FOLHA_LIRIO := [[0.0, 0.0, 0.05], [0.14, 0.14, 0.62], [0.36, 0.36, 1.0], [0.6, 0.6, 0.86], [0.82, 0.82, 0.42], [1.0, 1.0, 0.0]]
# costela-de-adão: coração com 4 rasgos de cada lado
const FOLHA_COSTELA := [[0.12, 0.02, 0.1], [0.14, -0.07, 0.5], [0.18, 0.06, 0.92], [0.21, 0.2, 0.96], [0.27, 0.24, 0.3],
	[0.31, 0.33, 1.0], [0.38, 0.45, 0.96], [0.43, 0.41, 0.26], [0.47, 0.53, 0.92], [0.54, 0.64, 0.8],
	[0.59, 0.57, 0.22], [0.63, 0.71, 0.7], [0.7, 0.81, 0.54], [0.75, 0.73, 0.18], [0.8, 0.87, 0.4], [1.0, 1.0, 0.0]]

static var _folha_samambaia: Array = []


static func pecas(p: Callable) -> Dictionary:
	var d := {}
	d["samambaia"] = _planta(p, "Vaso com samambaia", "samambaia")
	d["samambaia_refinada"] = _planta(p, "Samambaia com folhas arqueadas", "samambaia")
	d["espada_sao_jorge"] = _planta(p, "Espada-de-são-jorge", "espada")
	d["costela_adao"] = _planta(p, "Costela-de-adão", "costela")
	d["lirio_paz"] = _planta(p, "Lírio-da-paz com flores", "lirio")
	return d


static func _planta(p: Callable, nome: String, especie: String) -> Dictionary:
	return {"nome": nome, "cat": CAT, "solido": false, "partes": [
		p.call(TAM_VASO, Vector3(0, 0.19, 0), Color("#4A4E57"), {"forma": "vaso_planta", "especie": especie, "atlas": "plantas", "var": true, "meta": "vaso"}),
		p.call(TAM_FOLHAS, Vector3(0, 0.68, 0), Color.WHITE, {"forma": "folhagem", "especie": especie, "atlas": "plantas"}),
	]}


# --- vaso ---------------------------------------------------------------------------------------

## Vaso torneado com borda, terra e, conforme a espécie, pratinho ou pés de madeira.
static func malha_vaso(tam: Vector3, especie: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var esc := tam / TAM_VASO
	var pos := Vector3(0, -0.19, 0)
	var r := R_VASO
	# [raio, altura, v no atlas]
	var perfil := [[0.125, 0.03, 0.0], [0.155, 0.19, 0.42], [0.172, 0.31, 0.8], [0.196, 0.312, 0.86], [0.2, 0.385, 1.0], [0.168, 0.385, 0.95], [0.165, 0.35, 0.82]]
	match especie:
		"espada":  # cilindro baixo com friso, em cima de pés de madeira
			r = R_VASO_FRISO
			perfil = [[0.155, 0.1, 0.0], [0.178, 0.125, 0.08], [0.183, 0.37, 0.88], [0.172, 0.385, 1.0], [0.158, 0.385, 0.95], [0.155, 0.35, 0.82]]
		"costela":  # barrigudo
			perfil = [[0.12, 0.0, 0.0], [0.178, 0.09, 0.2], [0.196, 0.19, 0.46], [0.172, 0.3, 0.78], [0.166, 0.318, 0.84], [0.19, 0.34, 0.88], [0.19, 0.385, 1.0], [0.16, 0.385, 0.95], [0.157, 0.35, 0.82]]
		"lirio":  # alto e liso, abrindo para cima, com friso
			r = R_VASO_FRISO
			perfil = [[0.115, 0.03, 0.0], [0.15, 0.2, 0.42], [0.186, 0.36, 0.87], [0.192, 0.385, 1.0], [0.172, 0.385, 0.95], [0.165, 0.35, 0.82]]
	_torneado(st, perfil, r, pos, esc)
	var boca: float = perfil[-1][0]
	# terra: um montinho
	for i in LADOS_VASO:
		var a := i * TAU / LADOS_VASO
		var b := (i + 1) * TAU / LADOS_VASO
		var pa := Vector3(cos(a), 0, sin(a))
		var pb := Vector3(cos(b), 0, sin(b))
		_v(st, (Vector3(0, 0.372, 0) + pos) * esc, Vector3.UP, R_TERRA, Vector2(0.5, 0.5))
		_v(st, (pa * boca + Vector3(0, 0.35, 0) + pos) * esc, (Vector3.UP + pa * 0.3).normalized(), R_TERRA, Vector2(0.5 + pa.x * 0.45, 0.5 + pa.z * 0.45))
		_v(st, (pb * boca + Vector3(0, 0.35, 0) + pos) * esc, (Vector3.UP + pb * 0.3).normalized(), R_TERRA, Vector2(0.5 + pb.x * 0.45, 0.5 + pb.z * 0.45))
	if especie == "espada":
		for i in 4:
			var d := Vector3(1, 0, 0).rotated(Vector3.UP, TAU * (i + 0.5) / 4.0)
			_haste(st, [(d * 0.185 + pos) * esc, (d * 0.135 + Vector3(0, 0.12, 0) + pos) * esc], 0.02, 0.026, R_MADEIRA, 4)
	elif especie != "costela":
		# pratinho
		_torneado(st, [[0.15, 0.0, 0.3], [0.185, 0.035, 0.7], [0.172, 0.035, 0.95], [0.12, 0.03, 0.82]], r, pos, esc)
	st.index()
	return st.commit()


static func _torneado(st: SurfaceTool, perfil: Array, r: Rect2, pos: Vector3, esc: Vector3) -> void:
	for k in perfil.size() - 1:
		var p0: Array = perfil[k]
		var p1: Array = perfil[k + 1]
		var nr := Vector2(p1[1] - p0[1], p0[0] - p1[0]).normalized()  # normal do trecho (raio, altura)
		for i in LADOS_VASO:
			var q := []
			for c in [[i, p0], [i, p1], [i + 1, p1], [i + 1, p0]]:
				var a: float = c[0] * TAU / LADOS_VASO
				var d := Vector3(cos(a), 0, sin(a))
				q.append([(d * c[1][0] + Vector3(0, c[1][1], 0) + pos) * esc, (d * nr.x + Vector3.UP * (nr.y + 0.45)).normalized(),
					Vector2(float(c[0]) / LADOS_VASO, 1.0 - c[1][2])])
			for j in [0, 1, 2, 0, 2, 3]:
				_v(st, q[j][0], q[j][1], r, q[j][2])


# --- folhas -------------------------------------------------------------------------------------

## Folhas de uma espécie. Origem = centro da parte (0,68 m do chão); a terra fica em y = -0,32.
static func malha_folhas(tam: Vector3, especie: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var esc := tam / TAM_FOLHAS
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash(especie)
	match especie:
		"espada":
			_espada(st, esc, sorte)
		"costela":
			_costela(st, esc, sorte)
		"lirio":
			_lirio(st, esc, sorte)
		_:
			_samambaia(st, esc, sorte)
	st.index()
	return st.commit()


## 18 frondes em 3 andares: as de fora caem por cima do vaso, as do meio ficam em pé.
static func _samambaia(st: SurfaceTool, esc: Vector3, sorte: RandomNumberGenerator) -> void:
	if _folha_samambaia.is_empty():
		# 8 pares de folíolos: a borda faz dente de serra
		for k in 8:
			var larg := [0.55, 0.82, 0.98, 1.0, 0.92, 0.76, 0.56, 0.34][k] as float
			_folha_samambaia.append([k / 8.0, k / 8.0 + 0.012, larg * 0.42])
			_folha_samambaia.append([(k + 0.6) / 8.0, (k + 0.95) / 8.0, larg])
		_folha_samambaia.append([1.0, 1.0, 0.0])
	for i in 18:
		var andar := 0 if i < 7 else (1 if i < 13 else 2)
		var az := (i * TAU / 7.0 if andar == 0 else (i * TAU / 6.0 + 0.5 if andar == 1 else i * TAU / 5.0 + 0.2)) + sorte.randf_range(-0.16, 0.16)
		var comp: float = [0.62, 0.64, 0.6][andar] * sorte.randf_range(0.92, 1.06)
		var e0: float = [66.0, 80.0, 90.0][andar]
		var e1: float = [-80.0, -40.0, 22.0][andar] + sorte.randf_range(-8, 8)
		_folha(st, Vector3(cos(az) * 0.05, -0.32, sin(az) * 0.05), az, comp, 0.115, e0, e1, _folha_samambaia, R_SAMAMBAIA, 0.25, sorte.randf_range(-0.25, 0.25), esc)


static func _espada(st: SurfaceTool, esc: Vector3, sorte: RandomNumberGenerator) -> void:
	for i in 13:
		var raio := 0.024 * sqrt(float(i)) * 1.45
		var az := i * OURO
		var comp := lerpf(0.92, 0.5, i / 12.0) * sorte.randf_range(0.9, 1.08)
		var incl := lerpf(88.0, 70.0, i / 12.0)
		_folha(st, Vector3(cos(az) * raio, -0.33, sin(az) * raio), az, comp, 0.058, incl, incl + sorte.randf_range(-6, 9),
			FOLHA_ESPADA, R_ESPADA, 0.45, sorte.randf_range(-0.9, 0.9), esc)


static func _costela(st: SurfaceTool, esc: Vector3, sorte: RandomNumberGenerator) -> void:
	for i in 10:
		var az := i * OURO
		var k := i / 9.0
		# talo sobe e abre; a folha sai da ponta dele virada para fora
		var alt := lerpf(0.62, 0.16, k) + sorte.randf_range(-0.03, 0.03)
		var longe := lerpf(0.05, 0.2, sqrt(k))
		var d := Vector3(cos(az), 0, sin(az))
		var pe := d * 0.03 + Vector3(0, -0.33, 0)
		var topo := d * longe + Vector3(0, -0.32 + alt, 0)
		_haste(st, [pe * esc, (pe.lerp(topo, 0.55) - d * longe * 0.25) * esc, topo * esc], 0.011, 0.008, R_TALO, 3)
		_folha(st, topo - d * 0.035, az + sorte.randf_range(-0.2, 0.2), lerpf(0.32, 0.28, k), 0.155, lerpf(48.0, 22.0, k), lerpf(-28.0, -62.0, k),
			FOLHA_COSTELA, R_COSTELA, 0.22, sorte.randf_range(-0.25, 0.25), esc)


static func _lirio(st: SurfaceTool, esc: Vector3, sorte: RandomNumberGenerator) -> void:
	for i in 16:
		var az := i * OURO
		var k := i / 15.0
		var comp := lerpf(0.62, 0.5, k) * sorte.randf_range(0.92, 1.06)
		_folha(st, Vector3(cos(az) * 0.05, -0.33, sin(az) * 0.05), az, comp, 0.092, lerpf(90.0, 70.0, k), lerpf(8.0, -62.0, k),
			FOLHA_LIRIO, R_LIRIO, 0.35, sorte.randf_range(-0.3, 0.3), esc)
	# 4 flores: talo fino, pétala branca em concha e miolo amarelo
	for i in 4:
		var az := i * TAU / 4.0 + 0.6
		var d := Vector3(cos(az), 0, sin(az))
		var topo := d * (0.1 + 0.035 * (i % 2)) + Vector3(0, [0.36, 0.24, 0.31, 0.18][i], 0)
		_haste(st, [Vector3(0, -0.33, 0), (topo * 0.5 + Vector3(0, -0.13, 0) - d * 0.02) * esc, topo * esc], 0.007, 0.006, R_TALO, 3)
		_folha(st, topo - d * 0.012, az + PI, 0.2, 0.062, 100.0, 62.0, FOLHA_LIRIO, R_FLOR, 0.6, 0.0, esc)
		_haste(st, [topo * esc, (topo + d * 0.022 + Vector3(0, 0.1, 0)) * esc], 0.014, 0.009, R_MIOLO, 5)


## Uma folha dobrada na nervura. az: para onde ela cai; e0 e e1: inclinação (graus) na base e na
## ponta; dobra: quanto as metades sobem; torce: giro em volta da nervura (radianos).
static func _folha(st: SurfaceTool, base: Vector3, az: float, comp: float, larg: float, e0: float, e1: float,
		perfil: Array, r: Rect2, dobra: float, torce: float, esc: Vector3) -> void:
	var fora := Vector3(cos(az), 0, sin(az))
	var lado := fora.cross(Vector3.UP)
	# nervura: arco cuja inclinação muda por igual da base até a ponta
	const N := 16
	var linha := PackedVector3Array([base])
	for i in N:
		var e := deg_to_rad(lerpf(e0, e1, (i + 0.5) / N))
		linha.append(linha[i] + (fora * cos(e) + Vector3.UP * sin(e)) * comp / N)
	for s in [-1.0, 1.0]:
		var antes: Array = []
		for q in perfil:
			var meio: Vector3 = _na_linha(linha, q[0])
			var na_borda := _na_linha(linha, q[1])
			var e := deg_to_rad(lerpf(e0, e1, clampf(q[1], 0.0, 1.0)))
			var cima := Vector3.UP * cos(e) - fora * sin(e)
			var l := lado.rotated((fora * cos(e) + Vector3.UP * sin(e)).normalized(), torce)
			var c := cima.rotated((fora * cos(e) + Vector3.UP * sin(e)).normalized(), torce)
			var x: float = q[2]
			var borda: Vector3 = na_borda + (l * s + c * dobra) * larg * x
			# a luz vê um volume redondo (folha + direção para fora), não cada triângulo solto
			var n_meio := (c + fora * 0.5 + Vector3.UP * (2.5 if r == R_FLOR else 0.5)).normalized()  # flor sempre clara
			var n_borda: Vector3 = (n_meio - l * s * dobra).normalized()
			var agora := [[meio * esc, n_meio, Vector2(0.5, 1.0 - q[0])],
				[borda * esc, n_borda, Vector2(0.5 + 0.5 * s * x, 1.0 - clampf(q[1], 0.0, 1.0))]]
			if not antes.is_empty():
				_tri(st, antes[0], antes[1], agora[1], r)
				_tri(st, antes[0], agora[1], agora[0], r)
			antes = agora


static func _na_linha(linha: PackedVector3Array, t: float) -> Vector3:
	var f := t * (linha.size() - 1)
	var i := clampi(floori(f), 0, linha.size() - 2)
	return linha[i] + (linha[i + 1] - linha[i]) * (f - i)  # t < 0 continua reto para trás


static func _tri(st: SurfaceTool, a: Array, b: Array, c: Array, r: Rect2) -> void:
	if (b[0] - a[0]).cross(c[0] - a[0]).length_squared() < 1e-12:
		return  # na ponta a borda encontra a nervura
	for v in [a, b, c]:
		_v(st, v[0], v[1], r, v[2])


## Tubinho (talo, pé de madeira, miolo) que passa pelos pontos.
static func _haste(st: SurfaceTool, pts: Array, r0: float, r1: float, r: Rect2, lados: int) -> void:
	for k in pts.size() - 1:
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		var eixo := (b - a).normalized()
		var x := eixo.cross(Vector3.RIGHT if absf(eixo.x) < 0.8 else Vector3.BACK).normalized()
		var y := eixo.cross(x)
		var ra := lerpf(r0, r1, float(k) / (pts.size() - 1))
		var rb := lerpf(r0, r1, float(k + 1) / (pts.size() - 1))
		for i in lados:
			var d0 := x * cos(i * TAU / lados) + y * sin(i * TAU / lados)
			var d1 := x * cos((i + 1) * TAU / lados) + y * sin((i + 1) * TAU / lados)
			var u0 := float(i) / lados
			var u1 := float(i + 1) / lados
			var q := [[a + d0 * ra, d0, Vector2(u0, 1)], [b + d0 * rb, d0, Vector2(u0, 0)], [b + d1 * rb, d1, Vector2(u1, 0)], [a + d1 * ra, d1, Vector2(u1, 1)]]
			_tri(st, q[0], q[1], q[2], r)
			_tri(st, q[0], q[2], q[3], r)
			if k == pts.size() - 2:
				_tri(st, [b, eixo, Vector2(0.5, 0)], q[2], q[1], r)


## Vértice com o UV dentro do pedaço r do atlas (com 2 px de folga, para o mipmap não vazar).
static func _v(st: SurfaceTool, p: Vector3, n: Vector3, r: Rect2, uv: Vector2) -> void:
	st.set_normal(n)
	st.set_uv((r.position + Vector2(2, 2) + uv * (r.size - Vector2(4, 4))) / ATLAS)
	# quanto o ponto balança (Catalogo, V_PLANTA): nada no vaso, mais na ponta das folhas
	var folha := r not in [R_VASO, R_VASO_FRISO, R_TERRA, R_MADEIRA]
	st.set_uv2(Vector2(clampf(Vector3(p.x, p.y + 0.32, p.z).length() / 0.75, 0.0, 1.0) if folha else 0.0, 0.0))
	st.add_vertex(p)
