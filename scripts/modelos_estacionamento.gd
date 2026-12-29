extends RefCounted
## O estacionamento do Pátio: calçada, canteiro com coqueiro, bobina de fibra, cone, placas, toldo, banco,
## tinta no chão (setas, vagas, faixa) e os faróis dos carros.
## Cada peça é UMA malha com um atlas só (dados/texturas_pecas/patio.png, ou patio_pintura.png para o que tem
## recorte), feitos por ferramentas/textura_patio.py: tudo junto custa 1 desenho por atlas em cada lote.
## Origem = pé da peça, medidas em metros. Frente = +Z. O piso das zonas fica em y = 0,05.

const M = preload("res://scripts/modelos_comida.gd")  # caixa, torno e disco com UV no atlas
const CAT := "Pátio"
const PISO := 0.05
# pedaços de patio.png em px (iguais aos de ferramentas/textura_patio.py)
const R_CALCADA := Rect2(0, 0, 128, 128)
const R_MEIO_FIO := Rect2(0, 128, 128, 32)
const R_ZEBRA := Rect2(0, 160, 128, 32)
const R_GRAMA := Rect2(128, 0, 128, 128)
const R_TERRA := Rect2(256, 0, 64, 64)
const R_TRONCO := Rect2(256, 64, 64, 128)
const R_ARBUSTO := Rect2(384, 0, 128, 128)
const R_TABUA := Rect2(384, 128, 128, 64)
const R_CABO := Rect2(384, 192, 128, 64)
const R_DISCO := Rect2(128, 128, 128, 128)
const R_CONE := Rect2(0, 192, 64, 64)
const R_METAL := Rect2(64, 192, 64, 64)
const R_PLACA_P := Rect2(0, 256, 64, 64)
const R_PLACA_CARGA := Rect2(64, 256, 64, 64)
const R_PLACA_PARE := Rect2(128, 256, 64, 64)
const R_TOLDO := Rect2(192, 256, 64, 64)
const R_ESCURO := Rect2(256, 256, 64, 64)
const R_FAROL := Rect2(320, 256, 64, 32)
const R_FAROL_REDONDO := Rect2(320, 288, 64, 64)
const R_LANTERNA := Rect2(384, 256, 64, 32)
# tinta no chão (patio_pintura.png): pedaço, largura e comprimento em metros
const R_FOLHA := Rect2(160, 320, 96, 192)
const PINTURAS := {
	"seta": ["Seta de mão", Rect2(0, 0, 64, 192), 1.1, 3.4],
	"linha": ["Linha branca (1 m, estique)", Rect2(64, 0, 24, 192), 0.16, 1.0],
	"linha_amarela": ["Linha amarela (1 m, estique)", Rect2(96, 0, 24, 192), 0.16, 1.0],
	"carga": ["CARGA pintado no chão", Rect2(256, 0, 256, 96), 3.6, 1.35],
	"zebrado": ["Área zebrada", Rect2(256, 96, 256, 128), 6.0, 3.0],
	"faixa": ["Faixa de pedestre", Rect2(128, 0, 128, 128), 3.2, 3.2],
	"oleo": ["Mancha de óleo", Rect2(0, 192, 128, 96), 1.5, 1.1],
	"trinca": ["Trinca no asfalto", Rect2(128, 192, 128, 128), 2.4, 2.4],
	"bueiro": ["Tampa de bueiro", Rect2(256, 224, 96, 96), 0.9, 0.9],
	"remendo": ["Remendo no asfalto", Rect2(352, 224, 128, 96), 2.8, 2.0],
	"poca": ["Poça d'água", Rect2(0, 320, 128, 96), 2.4, 1.7],
}


static func pecas(p: Callable) -> Dictionary:
	var d := {
		"calcada_patio": {"nome": "Calçada com meio-fio (2 × 1,8 m, estique)", "cat": CAT, "solido": false,
			"partes": [_parte(p, "calcada", Vector3(2.0, 0.07, 1.8))]},
		"canteiro_patio": {"nome": "Canteiro com grama e arbustos (8 × 1,8 m)", "cat": CAT, "solido": true,
			"colisoes": [AABB(Vector3(-4.0, 0, -0.9), Vector3(8.0, 0.42, 1.8)), AABB(Vector3(-3.6, 0.42, -0.45), Vector3(2.0, 0.6, 0.9)),
				AABB(Vector3(1.6, 0.42, -0.45), Vector3(2.0, 0.6, 0.9))],
			"partes": [_parte(p, "canteiro", Vector3(8.0, 0.42, 1.8))]},
		"coqueiro_patio": {"nome": "Coqueiro (5 m)", "cat": CAT, "solido": true,
			"colisoes": [AABB(Vector3(-0.16, 0, -0.16), Vector3(0.32, 3.0, 0.32))],
			"partes": [_parte(p, "tronco", Vector3(0.4, 5.0, 0.4), {"vazado": true}),
				_parte(p, "folhas", Vector3(4.4, 1.6, 4.4), {"atlas": "patio_pintura", "recorte": true, "vazado": true})]},
		"arbusto_patio": {"nome": "Arbusto florido", "cat": CAT, "solido": true,
			"partes": [_parte(p, "arbusto", Vector3(1.1, 0.9, 1.1), {"vazado": true})]},
		"bobina_patio": {"nome": "Bobina de cabo de fibra", "cat": CAT, "solido": true,
			"partes": [_parte(p, "bobina", Vector3(1.0, 1.7, 1.7))]},
		"cone_patio": {"nome": "Cone (voa com tiro)", "cat": CAT, "solido": true,
			"partes": [_parte(p, "cone", Vector3(0.42, 0.66, 0.42))]},
		"placa_vaga_patio": {"nome": "Placa: estacionamento", "cat": CAT, "solido": false, "partes": [_parte(p, "placa_p", Vector3(0.6, 2.4, 0.08))]},
		"placa_carga_patio": {"nome": "Placa: carga e descarga", "cat": CAT, "solido": false, "partes": [_parte(p, "placa_carga", Vector3(0.6, 2.4, 0.08))]},
		"placa_pare_patio": {"nome": "Placa: pare", "cat": CAT, "solido": false, "partes": [_parte(p, "placa_pare", Vector3(0.6, 2.4, 0.08))]},
		"toldo_patio": {"nome": "Toldo listrado (4,6 m)", "cat": CAT, "solido": false,
			"partes": [_parte(p, "toldo", Vector3(4.6, 0.8, 1.5), {"vazado": true})]},
		"banco_patio": {"nome": "Banco de praça", "cat": CAT, "solido": true, "partes": [_parte(p, "banco", Vector3(1.7, 0.85, 0.6))]},
		"batente_patio": {"nome": "Batente de vaga", "cat": CAT, "solido": false, "partes": [_parte(p, "batente", Vector3(1.7, 0.14, 0.2))]},
	}
	for k: String in PINTURAS:
		var t: Array = PINTURAS[k]
		d["pintura_" + k] = {"nome": "Pintura: " + String(t[0]), "cat": CAT, "solido": false,
			"partes": [_parte(p, k, Vector3(t[2], 0.004, t[3]), {"atlas": "patio_pintura", "recorte": true, "detalhe": true, "vazado": true})]}
	return d


static func _parte(p: Callable, conjunto: String, tam: Vector3, extra := {}) -> Dictionary:
	var e := {"forma": "patio", "conjunto": conjunto, "atlas": "patio"}
	e.merge(extra, true)
	return p.call(tam, Vector3(0, tam.y * 0.5, 0), Color.WHITE, e)


static func malha(conjunto: String, tam: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match conjunto:
		"calcada":
			_calcada(st, tam)
		"canteiro":
			_canteiro(st, tam)
		"tronco":
			_tronco(st)
		"folhas":
			_folhas(st)
		"arbusto":
			_moita(st, Vector3.ZERO, 0.5, 3)
		"moitas_floreira":
			for k in 4:
				_moita(st, Vector3(-0.72 + k * 0.48, -0.06, 0.06 if k % 2 else -0.05), 0.3 if k % 2 else 0.36, 40 + k)
		"bobina":
			_bobina(st)
		"cone":
			M._caixa(st, _em(Vector3(0, PISO + 0.02, 0)), Vector3(0.4, 0.04, 0.4), R_ESCURO, R_ESCURO)
			M._torno(st, _em(Vector3(0, PISO + 0.04, 0)), [[0.15, 0.0, 0.0], [0.035, 0.56, 1.0], [0.0, 0.565, 1.0]], R_CONE, 10)
		"placa_p":
			_placa(st, R_PLACA_P)
		"placa_carga":
			_placa(st, R_PLACA_CARGA)
		"placa_pare":
			_placa(st, R_PLACA_PARE)
		"toldo":
			_toldo(st, tam)
		"banco":
			_banco(st)
		"batente":
			M._caixa(st, _em(Vector3(0, PISO + 0.06, 0)), Vector3(1.7, 0.12, 0.18), R_ZEBRA, R_ZEBRA)
		"farol":
			_lente(st, tam, R_FAROL, 1.0)
		"farol_redondo":
			_lente_redonda(st, tam, R_FAROL_REDONDO)
		"lanterna":
			_lente(st, tam, R_LANTERNA, -1.0)
		_:
			_pintura(st, tam, PINTURAS[conjunto][1])
	if conjunto in ["farol", "farol_redondo", "lanterna"]:
		st.index()
		return st.commit()
	# as peças são desenhadas a partir do pé; a parte do Catálogo é medida pelo centro
	var pronta := SurfaceTool.new()
	pronta.append_from(st.commit(), 0, Transform3D(Basis(), Vector3(0, -tam.y * 0.5, 0)))
	pronta.index()
	return pronta.commit()


static func _em(p: Vector3, giro := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, giro), p)


## Retângulo com o desenho inteiro, cortado em pedaços (a luz assada é por vértice).
static func _plano(st: SurfaceTool, o: Vector3, ex: Vector3, ey: Vector3, r: Rect2, passo := 0.9) -> void:
	var nx := maxi(1, ceili(ex.length() / passo))
	var ny := maxi(1, ceili(ey.length() / passo))
	var n := ex.cross(ey).normalized()
	for i in nx:
		for j in ny:
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
				var u := Vector2((i + c.x) / nx, (j + c.y) / ny)
				M._v(st, o + ex * u.x + ey * u.y, n, r, Vector2(u.x, 1.0 - u.y))


## Tinta deitada no piso; o alto do desenho aponta para -Z.
static func _pintura(st: SurfaceTool, tam: Vector3, r: Rect2) -> void:
	_plano(st, Vector3(-tam.x * 0.5, PISO + 0.007, tam.z * 0.5), Vector3(tam.x, 0, 0), Vector3(0, 0, -tam.z), r)


## Calçada: placas de 1 m, com o meio-fio virado para +Z. As placas se repetem quando a peça estica.
static func _calcada(st: SurfaceTool, tam: Vector3) -> void:
	var n := maxi(1, roundi(tam.x / 2.0))
	var l := tam.x / n
	var y := PISO + 0.07
	for k in n:
		var x := -tam.x * 0.5 + k * l
		var f := tam.z * 0.5
		_plano(st, Vector3(x, y, f - 0.16), Vector3(l, 0, 0), Vector3(0, 0, 0.16 - tam.z), R_CALCADA)
		_plano(st, Vector3(x, y, f), Vector3(l, 0, 0), Vector3(0, 0, -0.16), R_MEIO_FIO)
		_plano(st, Vector3(x, 0, f), Vector3(l, 0, 0), Vector3(0, y, 0), R_MEIO_FIO)
	for s in [-1.0, 1.0]:
		_plano(st, Vector3(s * tam.x * 0.5, 0, s * tam.z * 0.5), Vector3(0, 0, -s * tam.z), Vector3(0, y, 0), R_MEIO_FIO)


static func _canteiro(st: SurfaceTool, tam: Vector3) -> void:
	var a := tam * 0.5
	var h := 0.36
	var b := 0.18  # largura da mureta
	for s in [-1.0, 1.0]:
		var n := maxi(1, roundi(tam.x / 2.0))
		var l := tam.x / n
		for k in n:
			var x: float = s * (-a.x + k * l)
			_plano(st, Vector3(x, 0, s * a.z), Vector3(s * l, 0, 0), Vector3(0, h, 0), R_ZEBRA if k in [0, n - 1] else R_MEIO_FIO)
			_plano(st, Vector3(x, h, s * a.z), Vector3(s * l, 0, 0), Vector3(0, 0, -s * b), R_MEIO_FIO)
		_plano(st, Vector3(s * a.x, 0, s * a.z), Vector3(0, 0, -s * tam.z), Vector3(0, h, 0), R_ZEBRA)
		_plano(st, Vector3(s * a.x, h, s * a.z), Vector3(0, 0, -s * tam.z), Vector3(-s * b, 0, 0), R_MEIO_FIO)
	var ng := maxi(1, roundi((tam.x - b * 2) / 1.6))
	var lg := (tam.x - b * 2) / ng
	for k in ng:
		_plano(st, Vector3(-a.x + b + k * lg, h - 0.05, a.z - b), Vector3(lg, 0, 0), Vector3(0, 0, -(tam.z - b * 2)), R_GRAMA)
	for x in [-3.1, -2.2, 2.1, 3.0]:
		_moita(st, Vector3(x, h - 0.1, 0.08 if x > 0.0 else -0.06), 0.46, int(x * 10.0))


## Moita: três bolas de folha com flores.
static func _moita(st: SurfaceTool, p: Vector3, r: float, semente: int) -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = semente
	for k in 3:
		var a := k * TAU / 3.0 + sorte.randf()
		var rr := r * sorte.randf_range(0.72, 0.95)
		var t := Transform3D(Basis(Vector3.UP, sorte.randf() * TAU) * Basis(Vector3.BACK, sorte.randf_range(-0.3, 0.3)),
			p + Vector3(cos(a) * r * 0.45, rr * 0.7, sin(a) * r * 0.35))
		M._torno(st, t, M._bola(rr, 0.8, 0.86), R_ARBUSTO, 9)


const CURVA := [Vector3(0, 0, 0), Vector3(0.04, 0.9, 0.0), Vector3(0.14, 1.9, 0.02), Vector3(0.32, 2.9, 0.05), Vector3(0.58, 3.8, 0.09), Vector3(0.86, 4.5, 0.12)]


## Tronco curvo com anéis e três cocos.
static func _tronco(st: SurfaceTool) -> void:
	var lados := 7
	for k in CURVA.size() - 1:
		for i in lados:
			var q := []
			for c in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var ang: float = c[0] * TAU / lados
				var d := Vector3(cos(ang), 0, sin(ang))
				var raio := lerpf(0.17, 0.09, float(c[1]) / (CURVA.size() - 1)) + (0.07 if c[1] == 0 else 0.0)
				q.append([(CURVA[c[1]] as Vector3) + d * raio, d, Vector2(float(c[0]) / lados, 1.0 - float(c[1] - k))])
			for j in [0, 1, 2, 0, 2, 3]:
				M._v(st, q[j][0], q[j][1], R_TRONCO, q[j][2])
	for k in 3:
		var a := k * 2.1 + 0.4
		M._torno(st, _em(CURVA[5] + Vector3(cos(a) * 0.15, -0.08, sin(a) * 0.15)), M._bola(0.11, 1.0), R_TERRA, 7)


## Nove folhas que saem do topo e caem na ponta.
static func _folhas(st: SurfaceTool) -> void:
	var topo: Vector3 = CURVA[5]
	for k in 9:
		var a := k * TAU / 9.0 + (0.18 if k % 2 == 0 else 0.0)
		var fora := Vector3(cos(a), 0, sin(a))
		var lado := Vector3(-sin(a), 0, cos(a))
		var alto := 0.75 if k % 2 == 0 else 0.3
		var comp := 2.1 if k % 2 == 0 else 1.85
		var ant := topo
		var n := 4
		for i in n:
			var u := float(i + 1) / n
			var prox := topo + fora * comp * sin(u * 1.35) + Vector3.UP * (alto * sin(u * PI * 0.8) - 1.35 * u * u * u)
			var nrm := (prox - ant).cross(lado).normalized()
			if nrm.y < 0.0:
				nrm = -nrm
			for c: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
				# os dois lados da folha caem um pouco (em telhado)
				var p := (ant if c.y < 0.5 else prox) + lado * c.x * 0.44
				M._v(st, p, nrm, R_FOLHA, Vector2(c.x * 0.5 + 0.5, 1.0 - (i + c.y) / n))
			ant = prox


static func _bobina(st: SurfaceTool) -> void:
	var r := 0.82
	var deitado := Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0, r + PISO, 0))  # eixo ao longo de X
	M._torno(st, deitado.translated_local(Vector3(0, -0.36, 0)), [[0.56, 0.0, 0.0], [0.56, 0.72, 1.0]], R_CABO, 14)
	for s in [-1.0, 1.0]:
		var t := deitado.translated_local(Vector3(0, s * 0.41, 0))
		M._torno(st, t, [[r, -0.05, 0.0], [r, 0.05, 1.0]], R_TABUA, 18)
		for f in [-1.0, 1.0]:  # as duas faces, cada uma virada para o seu lado (o texto não sai espelhado)
			M._disco(st, t.translated_local(Vector3(0, f * 0.05, 0)) * Transform3D(Basis(Vector3.RIGHT, 0.0 if f > 0.0 else PI), Vector3.ZERO), r, R_DISCO, 18)
	for s in [-1.0, 1.0]:  # calços: não rola
		M._caixa(st, Transform3D(Basis(Vector3.RIGHT, s * 0.5), Vector3(0, PISO + 0.07, s * 0.5)), Vector3(0.95, 0.1, 0.2), R_TABUA, R_TABUA)


static func _placa(st: SurfaceTool, r: Rect2) -> void:
	M._torno(st, _em(Vector3.ZERO), [[0.03, 0.0, 0.0], [0.03, 2.4, 1.0], [0.0, 2.41, 1.0]], R_METAL, 6)
	M._caixa(st, _em(Vector3(0, 2.08, 0.045)), Vector3(0.62, 0.62, 0.03), R_ESCURO, R_ESCURO)
	_plano(st, Vector3(-0.3, 1.78, 0.064), Vector3(0.6, 0, 0), Vector3(0, 0.6, 0), r)


## Toldo preso na parede (origem embaixo do pano, encostada nela): pano inclinado, babado e braços.
static func _toldo(st: SurfaceTool, tam: Vector3) -> void:
	var n := 5
	var l := tam.x / n
	var alto := 0.75
	for k in n:
		var x := -tam.x * 0.5 + k * l
		_plano(st, Vector3(x, 0.2, tam.z), Vector3(l, 0, 0), Vector3(0, alto - 0.2, -tam.z), R_TOLDO, 0.8)
		for m in 4:  # babado em bicos
			var a := x + m * l / 4.0
			var u := m * 0.25
			for v in [[0.0, 0.2, 0.0], [0.25, 0.2, 0.0], [0.125, -0.02, 0.0], ]:
				M._v(st, Vector3(a + l * float(v[0]), v[1], tam.z), Vector3.BACK, R_TOLDO, Vector2(u + 0.125, 0.5))
	for s in [-1.0, 1.0]:
		var x: float = s * tam.x * 0.5
		for p: Vector3 in [Vector3(x, 0.2, 0), Vector3(x, 0.2, tam.z), Vector3(x, alto, 0)]:
			M._v(st, p, Vector3(s, 0, 0), R_TOLDO, Vector2(0.4, 0.5))
		M._caixa(st, _em(Vector3(s * (tam.x * 0.5 - 0.02), 0.2, tam.z * 0.5)), Vector3(0.05, 0.05, tam.z), R_METAL, R_METAL)
	M._caixa(st, _em(Vector3(0, 0.2, tam.z - 0.03)), Vector3(tam.x, 0.05, 0.05), R_METAL, R_METAL)


static func _banco(st: SurfaceTool) -> void:
	for k in 3:
		M._caixa(st, _em(Vector3(0, PISO + 0.44, -0.12 + k * 0.17)), Vector3(1.7, 0.05, 0.14), R_TABUA, R_TABUA)
	for k in 2:
		M._caixa(st, Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, PISO + 0.62 + k * 0.17, -0.25 - k * 0.035)), Vector3(1.7, 0.13, 0.04), R_TABUA, R_TABUA)
	for x in [-0.65, 0.65]:
		M._caixa(st, _em(Vector3(x, PISO + 0.21, 0.05)), Vector3(0.08, 0.42, 0.46), R_ESCURO, R_ESCURO)
		M._caixa(st, Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(x, PISO + 0.63, -0.3)), Vector3(0.07, 0.5, 0.05), R_ESCURO, R_ESCURO)


## Farol ou lanterna retangular: caixinha com o desenho na frente (lado = +1 olha para +Z).
static func _lente(st: SurfaceTool, tam: Vector3, r: Rect2, lado: float) -> void:
	M._caixa(st, _em(Vector3.ZERO), tam, R_METAL, R_METAL)
	_plano(st, Vector3(-tam.x * 0.5 * lado, -tam.y * 0.5, (tam.z * 0.5 + 0.004) * lado), Vector3(tam.x * lado, 0, 0), Vector3(0, tam.y, 0), r)


static func _lente_redonda(st: SurfaceTool, tam: Vector3, r: Rect2) -> void:
	var t := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	M._torno(st, t, [[tam.x * 0.5, -tam.z * 0.5, 0.0], [tam.x * 0.5, tam.z * 0.5, 1.0]], R_METAL, 14)
	M._disco(st, t.translated_local(Vector3(0, tam.z * 0.5, 0)), tam.x * 0.5, r, 14)
