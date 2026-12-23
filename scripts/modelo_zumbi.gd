class_name ModeloZumbi
extends RefCounted
## Modelo das criaturas da Estase (ver o documento de game design e as artes 1 e 2 dele):
## chibi, cabeça grandona verde com o cérebro à mostra, cabelo lilás espetado, olhos de bolinha,
## boca aberta com dentinho e língua, pontos (costura) e curativo no rosto, camisa creme rasgada,
## gravata azul, crachá no cordão lilás, calça amarela de perninhas gordinhas, sapato marrom
## e manchas de sangue. O Corredor usa fones e roupa violeta, o Pesado usa ombreiras
## de trabalho e o Gotejador usa um avental manchado de gosma.
##
## Tudo numa malha só, com a cor no vértice e faces chapadas (low-poly como na arte):
## 1 draw call por criatura, ~1.200 triângulos. A malha tem pesos de esqueleto (1 osso por vértice)
## para a animação procedural do Zumbi. Frente = -Z, pé no y = 0.

enum Tipo { ERRANTE, CORREDOR, PESADO, GOTEJADOR, RAMAL, CURTO, REBOTE }

const NOMES := ["Errante", "Corredor", "Pesado", "Gotejador", "Ramal", "Curto", "Sargento Rebote"]

enum Osso { RAIZ, TRONCO, CABECA, BRACO_E, BRACO_D, PERNA_E, PERNA_D }
const NOMES_OSSOS := ["raiz", "tronco", "cabeca", "braco_e", "braco_d", "perna_e", "perna_d"]
## Ramal: o fio do telefone tem ossos próprios (NOS_FIO nós + o fone), soltos no esqueleto; quem os
## move é o FoneRamal. FIO_DE = saída da manga, FIO_ATE = onde o fio entra no fone (no modelo).
const NOS_FIO := 9
const OSSO_FIO := 7
const VOLTAS_FIO := 7
const COR_FIO := Color("#5A2D4C00")  # alfa 0 = cor pura, sem a textura
const FIO_DE := Vector3(-0.2, 1.085, -0.115)
const FIO_ATE := Vector3(-0.02, 0.965, -0.68)

const PELE := Color("#B7DCA0")
const CABELO := Color("#C9A2D8")
const CEREBRO := Color("#F2A3A6")
const CAMISAS := [Color("#F3E5CF"), Color("#B8A4D5"), Color("#706E78"), Color("#789381"), Color("#D93A49"), Color("#FFB531"), Color("#293257")]
const CALCAS := [Color("#D7B26B"), Color("#5F527F"), Color("#756356"), Color("#586D64"), Color("#533049"), Color("#333683"), Color("#232845")]
const CALCADOS := [Color("#79554B"), Color("#E5D9DA"), Color("#504B51"), Color("#454D47"), Color("#944B39"), Color("#FFF0DB"), Color("#473544")]
const GRAVATA := Color("#527FBD")
const SANGUE := Color("#E5484D")
const OLHO := Color("#3A2E33")
const BOCA := Color("#8E3A4C")
const LINGUA := Color("#F28FA2")
const DENTE := Color("#FFFDF5")
const CURATIVO := Color("#EECDA8")
const COSTURA := Color("#9A4855")
const CRACHA := Color("#F4EEF9")
const CORDAO := Color("#B48ED0")
const GOSMA := Color("#ACE34E")
const FONE := Color("#F3D6A4")
const FONE_CONCHA := Color("#5D427C")
const AVENTAL := Color("#3D6356")
const LONA := Color("#D2A174")


## Medidas de cada tipo (antes da escala geral).
static func parametros(tipo: int) -> Dictionary:
	var p := {
		"escala": 1.0, "corpo": Vector3(0.26, 0.24, 0.2), "barriga": 0.0, "cabeca": 0.39,
		"perna": Vector3(0.13, 0.17, 0.14), "ombro": 0.27, "fone": false, "bravo": false, "gosma": false,
	}
	if tem_modelo(tipo):
		# modelo novo (dados/zumbis): a cabeça de acerto vem da malha
		var d := _modelo(tipo)
		p["cabeca"] = float(d["raio_cabeca"]) * 0.92
	match tipo:
		Tipo.CORREDOR:
			p["escala"] = 0.86
			p["fone"] = true
		Tipo.PESADO:
			p["escala"] = 1.22
			p["corpo"] = Vector3(0.36, 0.27, 0.29)
			p["barriga"] = 0.06
			p["perna"] = Vector3(0.16, 0.18, 0.17)
			p["ombro"] = 0.37
			p["bravo"] = true
		Tipo.GOTEJADOR:
			p["gosma"] = true
		Tipo.REBOTE:
			p["escala"] = 1.22
			p["corpo"] = Vector3(.36, .28, .28)
			p["cabeca"] = float(p["cabeca"]) / 1.22
			p["bravo"] = true
		Tipo.CURTO:
			p["escala"] = 0.54
			p["corpo"] = Vector3(0.41, 0.22, 0.35)
			p["cabeca"] = 0.22
	return p


## Posição de repouso de cada osso (em relação ao pai), já com a escala do tipo.
static func ossos(tipo: int) -> Array:
	if tem_modelo(tipo):
		return _ossos_modelo(tipo)
	var p := parametros(tipo)
	var e: float = p["escala"]
	var c: Vector3 = p["corpo"]
	var pe: Vector3 = p["perna"]
	var o: float = p["ombro"]
	return [
		["raiz", -1, Vector3(0, 0.42, 0) * e],
		["tronco", Osso.RAIZ, Vector3(0, 0.06, 0) * e],
		["cabeca", Osso.TRONCO, Vector3(0, 0.36 + (c.y - 0.24), 0) * e],
		["braco_e", Osso.TRONCO, Vector3(-o, 0.3 + (c.y - 0.24) * 0.8, -0.02) * e],
		["braco_d", Osso.TRONCO, Vector3(o, 0.3 + (c.y - 0.24) * 0.8, -0.02) * e],
		["perna_e", Osso.RAIZ, Vector3(-pe.x * 0.95, -0.02, 0) * e],
		["perna_d", Osso.RAIZ, Vector3(pe.x * 0.95, -0.02, 0) * e],
	]


## Posição global de repouso de cada osso (para pesar os vértices).
static func _ossos_globais(tipo: int) -> Array[Vector3]:
	var l: Array[Vector3] = []
	for b in ossos(tipo):
		var pai: int = b[1]
		l.append((l[pai] if pai >= 0 else Vector3.ZERO) + (b[2] as Vector3))
	return l


## Ossos que podem se soltar (desmembramento): cada um vira uma peça própria.
const OSSOS_SOLTOS := [Osso.CABECA, Osso.BRACO_E, Osso.BRACO_D, Osso.PERNA_E, Osso.PERNA_D]
## Cor do "encaixe de boneco" que aparece no toco e na peça solta.
## Alfa 0 = cor pura (no modelo com textura, só o que tem alfa 1 pega a textura).
const ENCAIXE := Color("#B48ED000")
const ENCAIXE_DENTRO := Color("#6E4F8C00")

static var _pecas: Dictionary = {}


# ------------------------------------------------------------------ construção
var _st: SurfaceTool
## Uma SurfaceTool por osso que solta: os mesmos vértices, com origem no osso (para a peça voar).
var _st_pecas: Dictionary = {}
var _origem_osso: Array[Vector3] = []
var _cor := Color.WHITE
var _osso := 0
var _tris := 0
var _e := 1.0


static func criar_malha(tipo: int) -> ArrayMesh:
	if tem_modelo(tipo):
		return _criar_malha_modelo(tipo)
	var m := ModeloZumbi.new()
	var malha := m._montar(tipo)
	var pecas := {}
	for o in m._st_pecas:
		var st: SurfaceTool = m._st_pecas[o]
		pecas[o] = st.commit()
	_pecas[tipo] = pecas
	return malha


## Malha do pedaço que solta (cabeça, braço, perna), com o encaixe lilás de boneco na junta.
## Origem = onde o osso fica no corpo (já na escala do tipo).
static func malha_peca(tipo: int, osso: int) -> ArrayMesh:
	if not _pecas.has(tipo):
		criar_malha(tipo)
	return (_pecas[tipo] as Dictionary).get(osso)


## Encaixe de boneco (tampinha lilás com o miolo roxo) virado para "eixo", raio r.
## Vai no toco que fica no corpo; a peça solta já tem o dela.
static func malha_toco(eixo: Vector3, r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_encaixe(st, Vector3.ZERO, eixo.normalized(), r)
	return st.commit()


static func malha_corte(eixo: Vector3, raio: float, afastamento: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := _base_normal(eixo)
	var centro := eixo * (raio * afastamento)
	for i in 10:
		var a := i * TAU / 10.0
		var b := (i + 1) * TAU / 10.0
		var p := centro + (base.x * cos(a) + base.y * sin(a)) * raio
		var q := centro + (base.x * cos(b) + base.y * sin(b)) * raio
		_tri_fora(st, centro, p, q, eixo)
	return st.commit()


static func _encaixe(st: SurfaceTool, base: Vector3, eixo: Vector3, r: float) -> void:
	var b := _base_normal(eixo)
	var lados := 10
	var alto := r * 0.45
	var topo := base + eixo * alto
	var ri := r * 0.62
	var fundo := topo - eixo * alto * 0.3
	for i in lados:
		var a0 := TAU * i / lados
		var a1 := TAU * (i + 1) / lados
		var d0 := b.x * cos(a0) + b.y * sin(a0)
		var d1 := b.x * cos(a1) + b.y * sin(a1)
		var n := (d0 + d1).normalized()
		st.set_color(ENCAIXE)
		_tri_fora(st, base + d0 * r, topo + d0 * r, topo + d1 * r, n)  # anel lilás
		_tri_fora(st, base + d0 * r, topo + d1 * r, base + d1 * r, n)
		_tri_fora(st, topo + d0 * r, topo + d0 * ri, topo + d1 * ri, eixo)  # borda de cima
		_tri_fora(st, topo + d0 * r, topo + d1 * ri, topo + d1 * r, eixo)
		_tri_fora(st, topo + d0 * ri, fundo + d0 * ri, fundo + d1 * ri, -d0)  # parede do miolo
		_tri_fora(st, topo + d0 * ri, fundo + d1 * ri, topo + d1 * ri, -d0)
		st.set_color(ENCAIXE_DENTRO)
		_tri_fora(st, fundo, fundo + d0 * ri, fundo + d1 * ri, eixo)  # miolo roxo


## Triângulo com a frente virada para "fora" (mesma convenção do ModeloEscopta._tri_n).
static func _tri_fora(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, fora: Vector3) -> void:
	var face := (b - a).cross(c - a)
	if face.length_squared() < 1e-14:
		return
	var v := [a, c, b] if face.dot(fora) > 0.0 else [a, b, c]
	for p in v:
		st.set_normal(fora.normalized())
		st.add_vertex(p)


static func contar_triangulos(malha: ArrayMesh) -> int:
	var n := 0
	for s in malha.get_surface_count():
		var indices := malha.surface_get_array_index_len(s)
		n += (indices if indices > 0 else malha.surface_get_array_len(s)) / 3
	return n


func _montar(tipo: int) -> ArrayMesh:
	var p := parametros(tipo)
	_e = p["escala"]
	_st = SurfaceTool.new()
	_st.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g: Array[Vector3] = []
	for v in _ossos_globais(tipo):
		g.append(v / _e)  # a escala do tipo entra só no fim (_v)
	_origem_osso.assign(_ossos_globais(tipo))
	for o in OSSOS_SOLTOS:
		var sp := SurfaceTool.new()
		sp.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st_pecas[o] = sp
	var c: Vector3 = p["corpo"]
	var cb := c + Vector3(0, 0, float(p["barriga"]))
	var R: float = p["cabeca"]
	var camisa: Color = CAMISAS[tipo]
	var calca: Color = CALCAS[tipo]
	var sapato: Color = CALCADOS[tipo]

	# ---------------- pernas gordinhas, quadril e sapatos
	var pe: Vector3 = p["perna"]
	for lado in [-1.0, 1.0]:
		var ob := Osso.PERNA_E if lado < 0 else Osso.PERNA_D
		var base: Vector3 = g[ob]
		_usar(calca, ob)
		_elipsoide(base + Vector3(0, -0.17, 0), Vector3(pe.x, pe.y, pe.z), 8, 5)
		var pe_pos := Vector3(base.x, 0.065, -0.035)
		_usar(sapato, ob)
		_elipsoide(pe_pos, Vector3(pe.x * 0.72, 0.068, pe.z * 0.95), 8, 4)
		_usar(sapato.darkened(0.34), ob)
		_caixa(pe_pos - Vector3(0, 0.047, 0), Vector3(pe.x * 1.32, 0.03, pe.z * 1.66), Basis())
	_usar(calca, Osso.RAIZ)
	_elipsoide(g[Osso.RAIZ] + Vector3(0, 0.0, 0), Vector3(c.x * 1.0, 0.13, c.z * 1.02), 10, 4)

	# ---------------- tronco: camisa com barra rasgada, gola e pescoço
	var tr: Vector3 = g[Osso.TRONCO]
	var centro_corpo := tr + Vector3(0, c.y * 0.62, 0)
	_usar(camisa, Osso.TRONCO)
	_elipsoide(centro_corpo, cb, 10, 6)
	_usar(camisa.darkened(0.13), Osso.TRONCO)
	_barra_rasgada(centro_corpo + Vector3(0, -c.y * 0.6, 0), c.x * 1.04, c.z * 1.06 + float(p["barriga"]) * 0.6, 0.09)
	_detalhar_roupa(tipo, centro_corpo, cb)
	# pescoço verde em "V" no peito
	_usar(PELE, Osso.TRONCO)
	_disco(_na_superficie(centro_corpo, c, Vector3(0, 0.78, -0.62)), Vector3(0, 0.55, -1), 0.07, 0.06)
	# gola
	_usar(camisa.lightened(0.22), Osso.TRONCO)
	for lado in [-1.0, 1.0]:
		var gp := _na_superficie(centro_corpo, c, Vector3(0.28 * lado, 0.8, -0.55))
		_caixa(gp + Vector3(0, 0, -0.01), Vector3(0.1, 0.035, 0.07), Basis(Vector3.FORWARD, 0.5 * lado) * Basis(Vector3.RIGHT, 0.5))

	# gravata: nó + 4 pedaços que seguem a barriga e balançam para o lado
	_usar(GRAVATA, Osso.TRONCO)
	var topo := _na_superficie(centro_corpo, c, Vector3(0.0, 0.7, -0.72)) + Vector3(0, 0, -0.015)
	_caixa(topo, Vector3(0.06, 0.05, 0.035), Basis())
	var ant := topo
	for k in 4:
		var t := float(k + 1) / 4.0
		var alvo := _na_superficie(centro_corpo, cb, Vector3(0.18 * t, 0.62 - 1.35 * t, -1.0)) + Vector3(0, 0, -0.018)
		var meio := (ant + alvo) * 0.5
		var larg := lerpf(0.05, 0.085, t)
		var b := _base_olhando(alvo - ant)
		_caixa(meio, Vector3(larg, (alvo - ant).length() + 0.01, 0.018), b)
		ant = alvo
	# ponta da gravata
	_caixa(ant + Vector3(0, -0.02, 0), Vector3(0.06, 0.045, 0.018), Basis(Vector3.FORWARD, PI * 0.25))

	# cordão lilás e crachá
	var cracha := _na_superficie(centro_corpo, cb, Vector3(-0.45, -0.25, -0.86)) + Vector3(0, 0, -0.02)
	_usar(CORDAO, Osso.TRONCO)
	for lado in [-1.0, 1.0]:
		var de := _na_superficie(centro_corpo, c, Vector3(0.22 * lado - 0.05, 0.86, -0.45))
		var ate := cracha + Vector3(0.03 * lado, 0.05, 0)
		_caixa((de + ate) * 0.5 + Vector3(0, 0, -0.012), Vector3(0.018, (ate - de).length(), 0.012), _base_olhando(ate - de))
	_caixa(cracha + Vector3(0, 0, 0.004), Vector3(0.105, 0.125, 0.012), Basis())
	_usar(CRACHA, Osso.TRONCO)
	_caixa(cracha + Vector3(0, 0, -0.005), Vector3(0.085, 0.1, 0.01), Basis())
	_usar(GRAVATA, Osso.TRONCO)
	_disco(cracha + Vector3(0, 0.012, -0.011), Vector3(0, 0, -1), 0.018, 0.018, 6)

	# ---------------- braços esticados para a frente (pose de zumbi)
	for lado in [-1.0, 1.0]:
		var ob := Osso.BRACO_E if lado < 0 else Osso.BRACO_D
		var om: Vector3 = g[ob]
		_usar(camisa, ob)
		_elipsoide(om + Vector3(0.01 * lado, -0.02, -0.1), Vector3(0.085, 0.085, 0.14), 7, 4)
		if tipo == Tipo.PESADO:
			_usar(LONA, ob)
			_caixa(om + Vector3(lado * 0.015, 0.032, -0.06), Vector3(0.19, 0.082, 0.20),
				Basis(Vector3.FORWARD, lado * 0.28))
		_usar(PELE, ob)
		_elipsoide(om + Vector3(0.0, -0.04, -0.26), Vector3(0.06, 0.06, 0.1), 7, 3)  # antebraço
		var mao := om + Vector3(0.0, -0.05, -0.38)
		_elipsoide(mao, Vector3(0.11, 0.095, 0.11), 7, 4)
		for f in 3:  # dedinhos caídos
			_elipsoide(mao + Vector3((f - 1) * 0.055, -0.06, -0.08), Vector3(0.032, 0.05, 0.032), 5, 3)
		_elipsoide(mao + Vector3(-0.06 * lado, 0.0, -0.02), Vector3(0.025, 0.025, 0.04), 5, 3)  # dedão

	# ---------------- cabeça grandona
	var ch: Vector3 = g[Osso.CABECA] + Vector3(0, R * 0.92, 0)
	var rc := Vector3(R * 1.04, R * 0.96, R * 0.98)
	var dir_cerebro := Vector3(0.28, 0.93, 0.1).normalized()
	_usar(PELE, Osso.CABECA)
	_elipsoide(ch, rc, 12, 8)
	# orelhas
	for lado in [-1.0, 1.0]:
		_elipsoide(ch + Vector3(rc.x * 0.98 * lado, -R * 0.08, 0.02), Vector3(0.05, 0.08, 0.065) * (R / 0.36), 6, 3)
	# cérebro à mostra (com dobrinhas)
	_usar(CEREBRO, Osso.CABECA)
	var cc := ch + Vector3(rc.x * dir_cerebro.x, rc.y * dir_cerebro.y, rc.z * dir_cerebro.z) * 0.9
	var dobras := func(d: Vector3) -> float:
		return 1.0 + 0.09 * sin(d.x * 11.0 + d.z * 5.0) * sin(d.z * 9.0 - d.x * 3.0) + (-0.14 if absf(d.x) < 0.1 and d.y > 0.3 else 0.0)
	_elipsoide(cc, Vector3(R * 0.62, R * 0.42, R * 0.66), 12, 6, dobras, Callable(), Basis(Vector3.FORWARD, -0.3))
	# cabelo lilás: casca espetada que cobre topo e nuca, com buraco no cérebro
	_usar(CABELO, Osso.CABECA)
	var rh := rc * 1.07
	_elipsoide(ch + Vector3(0, R * 0.03, 0), rh, 14, 8, Callable(), func(d: Vector3) -> bool:
		if d.dot(dir_cerebro) > 0.72:
			return false
		var ang := atan2(d.x, -d.z)  # 0 = frente
		var dente := absf(fposmod(ang * 7.0 / PI, 2.0) - 1.0)  # serrilhado
		var limite := 0.35 + 0.22 * dente
		if d.z > 0.0:
			limite -= 0.45 * d.z  # na nuca o cabelo desce mais
		return d.y > limite)
	# mechas espetadas na franja e dos lados
	for k in 7:
		var a := -1.6 + k * 0.53
		var dd := Vector3(sin(a), 0.38, -cos(a)).normalized()
		if dd.dot(dir_cerebro) > 0.7:
			continue
		var base_m := ch + Vector3(rh.x * dd.x, rh.y * dd.y, rh.z * dd.z)
		var ponta := base_m + (dd * 0.6 + Vector3(0, -0.8, 0)).normalized() * R * 0.42
		_cone(base_m, ponta, R * 0.2, 4)
	for k in 4:  # tufos em cima
		var a := 2.4 + k * 0.9
		var dd := Vector3(sin(a) * 0.6, 0.8, -cos(a) * 0.6).normalized()
		if dd.dot(dir_cerebro) > 0.75:
			continue
		var base_m := ch + Vector3(rh.x * dd.x, rh.y * dd.y, rh.z * dd.z) * 0.96
		_cone(base_m, base_m + (dd + Vector3(0, 0.2, 0)).normalized() * R * 0.3, R * 0.22, 4)

	# rosto (frente = -Z)
	var fr := func(d: Vector3) -> Vector3:
		var n := d.normalized()
		return ch + Vector3(rc.x * n.x, rc.y * n.y, rc.z * n.z)
	_usar(OLHO, Osso.CABECA)
	for lado in [-1.0, 1.0]:
		var dn := Vector3(0.36 * lado, 0.06, -1).normalized()
		_disco(fr.call(dn), dn, R * 0.093, R * 0.097, 6)
	if p["bravo"]:
		for lado in [-1.0, 1.0]:
			var dn := Vector3(0.36 * lado, 0.3, -1).normalized()
			_caixa(fr.call(dn) + dn * 0.01, Vector3(R * 0.24, R * 0.07, 0.03), _base_normal(dn) * Basis(Vector3.FORWARD, -0.45 * lado))
	# boca aberta, dentinho e língua caída
	var dboca := Vector3(0, -0.36, -1).normalized()
	var pboca: Vector3 = fr.call(dboca)
	_usar(BOCA, Osso.CABECA)
	_disco(pboca, dboca, R * 0.3, R * 0.21, 10)
	_usar(DENTE, Osso.CABECA)
	_caixa(pboca + dboca * 0.012 + Vector3(R * 0.06, R * 0.11, 0), Vector3(R * 0.11, R * 0.1, 0.02), _base_normal(dboca))
	_usar(LINGUA, Osso.CABECA)
	_elipsoide(pboca + dboca * 0.03 + Vector3(-R * 0.03, -R * 0.2, 0), Vector3(R * 0.13, R * 0.24, R * 0.07), 6, 5)
	# costura (X X) na bochecha e curativo na outra
	_usar(COSTURA, Osso.CABECA)
	var dcos := Vector3(0.62, -0.12, -0.78).normalized()
	var pc: Vector3 = fr.call(dcos)
	_caixa(pc, Vector3(R * 0.42, R * 0.04, 0.012), _base_normal(dcos) * Basis(Vector3.FORWARD, 0.55))
	for k in 3:
		_caixa(pc + _base_normal(dcos) * Vector3((k - 1) * R * 0.13, (k - 1) * R * 0.08, 0.004),
			Vector3(R * 0.04, R * 0.17, 0.012), _base_normal(dcos) * Basis(Vector3.FORWARD, 0.55 - 0.9))
	_usar(CURATIVO, Osso.CABECA)
	var dcur := Vector3(-0.66, -0.14, -0.74).normalized()
	_caixa(fr.call(dcur), Vector3(R * 0.3, R * 0.18, 0.02), _base_normal(dcur) * Basis(Vector3.FORWARD, -0.6))

	# fone do Corredor
	if p["fone"]:
		_usar(FONE, Osso.CABECA)
		var arco := 7
		var antp := Vector3.ZERO
		for k in arco + 1:
			var a := lerpf(-PI * 0.5, PI * 0.5, float(k) / arco)
			var pt := ch + Vector3(sin(a) * rh.x * 1.06, cos(a) * rh.y * 1.08, -0.02)
			if k > 0:
				_caixa((antp + pt) * 0.5, Vector3(0.052, (pt - antp).length() + 0.02, 0.074), _base_olhando(pt - antp))
			antp = pt
		for lado in [-1.0, 1.0]:
			_usar(FONE_CONCHA, Osso.CABECA)
			_cilindro(ch + Vector3(rc.x * 0.99 * lado, -R * 0.05, 0), Vector3(lado, 0, 0), R * 0.37, 0.082, 8)
			_usar(FONE, Osso.CABECA)
			_cilindro(ch + Vector3(rc.x * 0.99 * lado + 0.045 * lado, -R * 0.05, 0), Vector3(lado, 0, 0), R * 0.24, 0.018, 6)

	# ---------------- sangue exagerado (camisa na frente e atrás, calça)
	_usar(SANGUE, Osso.TRONCO)
	for s in [[Vector3(-0.62, -0.2, -0.76), 0.075], [Vector3(-0.5, -0.45, -0.75), 0.045], [Vector3(-0.72, 0.05, -0.68), 0.03],
			[Vector3(0.45, -0.3, 0.85), 0.07], [Vector3(0.3, -0.05, 0.95), 0.035], [Vector3(0.75, 0.35, -0.55), 0.03]]:
		var dn: Vector3 = (s[0] as Vector3).normalized()
		_disco(_na_superficie(centro_corpo, cb, dn), Vector3(dn.x / cb.x, dn.y / cb.y, dn.z / cb.z).normalized(), s[1], float(s[1]) * 0.85, 7)
	_usar(SANGUE, Osso.RAIZ)
	_disco(g[Osso.RAIZ] + Vector3(0.12, -0.02, 0.19), Vector3(0.4, 0, 1).normalized(), 0.05, 0.08, 6)

	# ---------------- gosma do Gotejador
	if p["gosma"]:
		_usar(GOSMA, Osso.CABECA)
		_elipsoide(cc + Vector3(0, R * 0.15, 0), Vector3(R * 0.5, R * 0.16, R * 0.45), 8, 3)
		for k in 5:
			var a := -1.2 + k * 0.6
			var dd := Vector3(sin(a), 0.2, -cos(a)).normalized()
			var b0 := ch + Vector3(rh.x * dd.x, rh.y * dd.y, rh.z * dd.z)
			_elipsoide(b0 + Vector3(0, -R * 0.13, 0) + dd * 0.016, Vector3(0.035, 0.095 + 0.047 * (k % 2), 0.036), 5, 3)
		for lado in [-1.0, 1.0]:
			var ob := Osso.BRACO_E if lado < 0 else Osso.BRACO_D
			_usar(GOSMA, ob)
			var mao: Vector3 = g[ob] + Vector3(0, -0.05, -0.36)
			_elipsoide(mao + Vector3(0, -0.09, -0.02), Vector3(0.03, 0.08, 0.03), 5, 3)
			_elipsoide(g[ob] + Vector3(0.06 * lado, -0.08, -0.12), Vector3(0.04, 0.09, 0.04), 5, 3)
		_usar(GOSMA, Osso.TRONCO)
		for de_frente in [-1.0, 1.0]:
			for k in 3:
				var dn := Vector3(-0.43 + k * 0.38, -0.06 - 0.12 * (k % 2), de_frente)
				_elipsoide(_na_superficie(centro_corpo, cb, dn) + Vector3(0, -0.055, 0.025 * de_frente),
					Vector3(0.036, 0.092 - 0.025 * (k % 2), 0.031), 5, 3)
		for lado in [-1.0, 1.0]:
			var ob := Osso.PERNA_E if lado < 0 else Osso.PERNA_D
			_usar(GOSMA, ob)
			_elipsoide(Vector3((g[ob] as Vector3).x, 0.11, -0.06), Vector3(pe.x * 0.8, 0.04, pe.z * 0.9), 7, 3)

	# encaixe de boneco na junta de cada peça (só na peça solta; no corpo ele aparece quando solta)
	for o in OSSOS_SOLTOS:
		var eixo := eixo_junta(o)
		_encaixe(_st_pecas[o], Vector3.ZERO, -eixo, raio_junta(o) * _e)
	_st.index()
	return _st.commit()


## Para onde o membro sai do corpo (o toco no corpo olha para cá; a peça, para o outro lado).
static func eixo_junta(o: int) -> Vector3:
	match o:
		Osso.CABECA:
			return Vector3.UP
		Osso.BRACO_E:
			return Vector3(-0.35, -0.1, -1.0).normalized()
		Osso.BRACO_D:
			return Vector3(0.35, -0.1, -1.0).normalized()
	return Vector3.DOWN


static func raio_junta(o: int) -> float:
	match o:
		Osso.CABECA:
			return 0.09
		Osso.BRACO_E, Osso.BRACO_D:
			return 0.07
	return 0.1


# Os acabamentos largos ficam legíveis junto à camisa rasgada em baixa resolução.
func _detalhar_roupa(tipo: int, centro: Vector3, raios: Vector3) -> void:
	match tipo:
		Tipo.ERRANTE:
			_usar(Color("#D8C6A9"), Osso.TRONCO)
			_retalho(centro, raios, Vector3(0, 0.48, 1), Vector2(1.04, 0.15))
		Tipo.CORREDOR:
			_usar(FONE_CONCHA, Osso.TRONCO)
			_retalho(centro, raios, Vector3(0, 0.14, 1), Vector2(0.93, 0.72))
			_usar(FONE, Osso.TRONCO)
			for lado in [-1.0, 1.0]:
				_retalho(centro, raios, Vector3(0.39 * lado, 0.14, 1), Vector2(0.15, 0.59))
		Tipo.PESADO:
			_usar(LONA, Osso.TRONCO)
			for lado in [-1.0, 1.0]:
				_retalho(centro, raios, Vector3(0, 0.13, lado), Vector2(1.10, 0.19))
		Tipo.GOTEJADOR:
			_usar(AVENTAL, Osso.TRONCO)
			_retalho(centro, raios, Vector3(0, -0.21, -1), Vector2(0.96, 1.0))
			_retalho(centro, raios, Vector3(0, -0.14, 1), Vector2(1.02, 0.74))


## Recorte de tecido preso ao tronco. Três fileiras acompanham o torso sem chapa plana.
func _retalho(centro: Vector3, raios: Vector3, meio: Vector3, tam: Vector2) -> void:
	var pontos: Array[Vector3] = []
	for y in range(-1, 2):
		for x in range(-1, 2):
			var d := meio + Vector3(float(x) * tam.x * 0.5, float(y) * tam.y * 0.5, 0)
			pontos.append(_na_superficie(centro, raios, d) + d.normalized() * 0.006)
	for y in 2:
		for x in 2:
			var i := y * 3 + x
			_tri(pontos[i], pontos[i + 1], pontos[i + 4], centro)
			_tri(pontos[i], pontos[i + 4], pontos[i + 3], centro)


# ------------------------------------------------------------------ primitivas
func _usar(cor: Color, osso: int) -> void:
	_cor = cor
	_osso = osso


func _v(p: Vector3, n: Vector3) -> void:
	_st.set_color(_cor)
	_st.set_normal(n)
	_st.set_bones(PackedInt32Array([_osso, 0, 0, 0]))
	_st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
	_st.add_vertex(p * _e)
	if _st_pecas.has(_osso):
		var sp: SurfaceTool = _st_pecas[_osso]
		sp.set_color(_cor)
		sp.set_normal(n)
		sp.add_vertex(p * _e - _origem_osso[_osso])


## Triângulo chapado; "dentro" é um ponto de dentro da peça (decide para onde a face aponta).
func _tri(a: Vector3, b: Vector3, c: Vector3, dentro: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	if n.dot((a + b + c) / 3.0 - dentro) < 0.0:
		n = -n
		var t := b
		b = c
		c = t
	# na Godot a face da frente é a de ordem horária vista de fora
	_v(a, n)
	_v(c, n)
	_v(b, n)
	_tris += 1


## Elipsoide em grade (longitude × latitude). deforma(d) multiplica o raio; filtro(d) diz se o
## quadradinho (pelo centro dele) entra.
func _elipsoide(centro: Vector3, raios: Vector3, lon: int, lat: int, deforma: Callable = Callable(), filtro: Callable = Callable(), base: Basis = Basis()) -> void:
	var pts := []
	for j in lat + 1:
		var fi := PI * float(j) / lat - PI * 0.5
		var linha := []
		for i in lon:
			var te := TAU * float(i) / lon
			var d := Vector3(cos(fi) * sin(te), sin(fi), -cos(fi) * cos(te))
			var k := 1.0 if not deforma.is_valid() else float(deforma.call(d))
			linha.append(centro + base * Vector3(d.x * raios.x, d.y * raios.y, d.z * raios.z) * k)
		pts.append(linha)
	for j in lat:
		for i in lon:
			var i2 := (i + 1) % lon
			if filtro.is_valid():
				var fi := PI * (float(j) + 0.5) / lat - PI * 0.5
				var te := TAU * (float(i) + 0.5) / lon
				if not bool(filtro.call(Vector3(cos(fi) * sin(te), sin(fi), -cos(fi) * cos(te)))):
					continue
			var a: Vector3 = pts[j][i]
			var b: Vector3 = pts[j][i2]
			var c: Vector3 = pts[j + 1][i2]
			var d2: Vector3 = pts[j + 1][i]
			if j > 0:
				_tri(a, b, c, centro)
			if j < lat - 1:
				_tri(a, c, d2, centro)
	# casca (cabelo) também precisa aparecer por dentro na borda: as duas faces
	if filtro.is_valid():
		var cor := _cor
		_cor = cor.darkened(0.25)
		for j in lat:
			for i in lon:
				var fi := PI * (float(j) + 0.5) / lat - PI * 0.5
				var te := TAU * (float(i) + 0.5) / lon
				if not bool(filtro.call(Vector3(cos(fi) * sin(te), sin(fi), -cos(fi) * cos(te)))):
					continue
				var i2 := (i + 1) % lon
				var a: Vector3 = pts[j][i]
				var b: Vector3 = pts[j][i2]
				var c: Vector3 = pts[j + 1][i2]
				var d2: Vector3 = pts[j + 1][i]
				var meio := (a + c) * 0.5
				var longe := meio + (meio - centro) * 4.0
				if j > 0:
					_tri(a, b, c, longe)
				if j < lat - 1:
					_tri(a, c, d2, longe)
		_cor = cor


## Disco achatado colado numa superfície (olho, boca, mancha).
func _disco(centro: Vector3, normal: Vector3, rx: float, ry: float, seg: int = 8) -> void:
	var b := _base_normal(normal.normalized())
	var n := normal.normalized()
	var c := centro + n * 0.006
	var pts: Array[Vector3] = []
	for i in seg:
		var a := TAU * float(i) / seg
		pts.append(c + b * Vector3(cos(a) * rx, sin(a) * ry, 0))
	var meio := c + n * 0.004
	for i in seg:
		_tri(meio, pts[i], pts[(i + 1) % seg], c - n)


func _caixa(centro: Vector3, tam: Vector3, b: Basis) -> void:
	var h := tam * 0.5
	var p := func(x: float, y: float, z: float) -> Vector3: return centro + b * Vector3(x * h.x, y * h.y, z * h.z)
	var f := [
		[Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(1, -1, 1)],
		[Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1), Vector3(-1, -1, -1)],
		[Vector3(-1, 1, -1), Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, -1)],
		[Vector3(-1, -1, 1), Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1)],
		[Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1)],
		[Vector3(1, -1, -1), Vector3(-1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1)],
	]
	for q in f:
		var a: Vector3 = p.call(q[0].x, q[0].y, q[0].z)
		var bb: Vector3 = p.call(q[1].x, q[1].y, q[1].z)
		var cc: Vector3 = p.call(q[2].x, q[2].y, q[2].z)
		var dd: Vector3 = p.call(q[3].x, q[3].y, q[3].z)
		_tri(a, bb, cc, centro)
		_tri(a, cc, dd, centro)


func _cone(base: Vector3, ponta: Vector3, r: float, seg: int) -> void:
	var b := _base_normal((ponta - base).normalized())
	var pts: Array[Vector3] = []
	for i in seg:
		var a := TAU * float(i) / seg + 0.4
		pts.append(base + b * Vector3(cos(a) * r, sin(a) * r * 0.55, 0))
	var dentro := base + (ponta - base) * 0.25
	for i in seg:
		_tri(pts[i], pts[(i + 1) % seg], ponta, dentro)


func _cilindro(centro: Vector3, eixo: Vector3, r: float, alt: float, seg: int) -> void:
	var b := _base_normal(eixo.normalized())
	var n := eixo.normalized()
	var a0 := centro - n * alt * 0.5
	var a1 := centro + n * alt * 0.5
	var p0: Array[Vector3] = []
	var p1: Array[Vector3] = []
	for i in seg:
		var a := TAU * float(i) / seg
		var o := b * Vector3(cos(a) * r, sin(a) * r, 0)
		p0.append(a0 + o)
		p1.append(a1 + o)
	for i in seg:
		var i2 := (i + 1) % seg
		_tri(p0[i], p0[i2], p1[i2], centro)
		_tri(p0[i], p1[i2], p1[i], centro)
		_tri(a0, p0[i], p0[i2], centro)
		_tri(a1, p1[i], p1[i2], centro)


## Barra da camisa rasgada: anel em zigue-zague pendurado em volta da cintura.
func _barra_rasgada(centro: Vector3, rx: float, rz: float, alt: float) -> void:
	var seg := 14
	for i in seg:
		var a0 := TAU * float(i) / seg
		var a1 := TAU * float(i + 1) / seg
		var am := (a0 + a1) * 0.5
		var p0 := centro + Vector3(sin(a0) * rx, alt * 0.5, -cos(a0) * rz)
		var p1 := centro + Vector3(sin(a1) * rx, alt * 0.5, -cos(a1) * rz)
		var funda := alt * (1.0 if i % 2 == 0 else 0.55) * (0.8 + 0.4 * absf(sin(am * 3.0)))
		var pm := centro + Vector3(sin(am) * rx * 1.03, alt * 0.5 - funda, -cos(am) * rz * 1.03)
		_tri(p0, p1, pm, centro + Vector3(0, alt * 0.3, 0))
		_tri(p0, pm, p1, centro + Vector3(sin(am) * rx * 3.0, 0, -cos(am) * rz * 3.0))  # verso


# ------------------------------------------------------------------ apoio
## Ponto na superfície do elipsoide (centro, raios) na direção d.
static func _na_superficie(centro: Vector3, raios: Vector3, d: Vector3) -> Vector3:
	var n := d.normalized()
	# raio do elipsoide na direção n
	var k := 1.0 / sqrt(pow(n.x / raios.x, 2) + pow(n.y / raios.y, 2) + pow(n.z / raios.z, 2))
	return centro + n * k


## Base com Z = normal (o disco/caixa fica deitado na superfície).
static func _base_normal(n: Vector3) -> Basis:
	var z := n.normalized()
	var cima := Vector3.UP if absf(z.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var x := cima.cross(z).normalized()
	var y := z.cross(x).normalized()
	return Basis(x, y, z)


## Base com Y ao longo de "dir" (peça comprida entre dois pontos).
static func _base_olhando(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var frente := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT
	var x := y.cross(frente).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


# ------------------------------------------------------------------ modelos novos (dados/zumbis)
## Os infectados feitos em 3D (Tripo) convertidos por ferramentas/converter_zumbis.py: uma malha de
## ~3.000 triângulos com textura de 512, cada vértice preso a um dos 7 ossos do jogo (a mesma
## animação, caixas de acerto e desmembramento dos modelos de código). Sem o arquivo, fica o antigo.
const PASTA_MODELOS := "res://dados/zumbis"
const ARQUIVOS := ["errante", "corredor", "pesado", "gotejador", "ramal", "curto", "rebote"]
static var _modelos: Dictionary = {}
static var _esqueletos: Dictionary = {}
static var _texturas: Dictionary = {}
## false = força os modelos de código (comparar / testes antigos).
static var usar_modelos := true


static func tem_modelo(tipo: int) -> bool:
	return usar_modelos and FileAccess.file_exists("%s/%s.bin" % [PASTA_MODELOS, ARQUIVOS[tipo]])


static func textura(tipo: int) -> Texture2D:
	if not tem_modelo(tipo):
		return null
	if not _texturas.has(tipo):
		var img := (load("%s/%s.png" % [PASTA_MODELOS, ARQUIVOS[tipo]]) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
		_texturas[tipo] = ImageTexture.create_from_image(img)
	return _texturas[tipo]


## Dados do .bin + a parte dele no esqueletos.json.
static func _modelo(tipo: int) -> Dictionary:
	if _modelos.has(tipo):
		return _modelos[tipo]
	if _esqueletos.is_empty():
		_esqueletos = JSON.parse_string(FileAccess.get_file_as_string(PASTA_MODELOS + "/esqueletos.json"))
	var d: Dictionary = (_esqueletos[ARQUIVOS[tipo]] as Dictionary).duplicate()
	var b := FileAccess.get_file_as_bytes("%s/%s.bin" % [PASTA_MODELOS, ARQUIVOS[tipo]])
	var n := b.decode_u32(0)
	var ni := b.decode_u32(4)
	var i := 8
	var pos := b.slice(i, i + n * 12).to_float32_array()
	i += n * 12
	var nrm := b.slice(i, i + n * 12).to_float32_array()
	i += n * 12
	var uv := b.slice(i, i + n * 8).to_float32_array()
	i += n * 8
	var osso := b.slice(i, i + n)
	i += n
	var idx := b.slice(i, i + ni * 4).to_int32_array()
	var v := PackedVector3Array()
	var vn := PackedVector3Array()
	var vt := PackedVector2Array()
	v.resize(n)
	vn.resize(n)
	vt.resize(n)
	for k in n:
		v[k] = Vector3(pos[k * 3], pos[k * 3 + 1], pos[k * 3 + 2])
		vn[k] = Vector3(nrm[k * 3], nrm[k * 3 + 1], nrm[k * 3 + 2])
		vt[k] = Vector2(uv[k * 2], uv[k * 2 + 1])
	d["v"] = v
	d["n"] = vn
	d["uv"] = vt
	d["osso"] = osso
	d["idx"] = idx
	if tipo == Tipo.RAMAL:
		_trocar_fio(d)
		v = d["v"]
		osso = d["osso"]
		n = v.size()
	_modelos[tipo] = d
	# caixa de cada osso (em volta dos vértices dele, a partir da junta): as caixas de acerto
	# cobrem o membro inteiro, mão e pé incluídos
	var nomes_j := ["raiz", "tronco", "cabeca", "braco_e", "braco_d", "perna_e", "perna_d"]
	var caixas := {}
	for o in 7:
		var j := _junta(tipo, nomes_j[o])
		var cx := AABB()
		var primeiro := true
		for k in n:
			if osso[k] != o:
				continue
			if primeiro:
				cx = AABB(v[k] - j, Vector3.ZERO)
				primeiro = false
			else:
				cx = cx.expand(v[k] - j)
		caixas[o] = cx
	d["caixas"] = caixas
	return d


## Caixa (em volta dos vértices) do osso no modelo novo, relativa à junta; size zero = sem modelo.
static func caixa_osso(tipo: int, osso: int) -> AABB:
	if not tem_modelo(tipo):
		return AABB()
	return (_modelo(tipo)["caixas"] as Dictionary).get(osso, AABB())


static func _junta(tipo: int, nome: String) -> Vector3:
	var a: Array = (_modelo(tipo)["ossos"] as Dictionary)[nome]
	return Vector3(a[0], a[1], a[2])


static func _ossos_modelo(tipo: int) -> Array:
	var raiz := _junta(tipo, "raiz")
	var tronco := _junta(tipo, "tronco")
	var lista := [
		["raiz", -1, raiz],
		["tronco", Osso.RAIZ, tronco - raiz],
		["cabeca", Osso.TRONCO, _junta(tipo, "cabeca") - tronco],
		["braco_e", Osso.TRONCO, _junta(tipo, "braco_e") - tronco],
		["braco_d", Osso.TRONCO, _junta(tipo, "braco_d") - tronco],
		["perna_e", Osso.RAIZ, _junta(tipo, "perna_e") - raiz],
		["perna_d", Osso.RAIZ, _junta(tipo, "perna_d") - raiz],
	]
	if tipo == Tipo.RAMAL:
		for k in NOS_FIO:
			lista.append(["fio%d" % k, -1, FIO_DE.lerp(FIO_ATE, k / (NOS_FIO - 1.0))])
		lista.append(["fone", -1, FIO_ATE])
	if tipo == Tipo.CURTO:
		lista.append(["cauda", Osso.TRONCO, _junta(tipo, "cauda") - tronco])
	return lista


static func junta_braco_ramal() -> Vector3:
	return _junta(Tipo.RAMAL, "braco_e")


## Troca a mola do modelo (dura e colada na mão, vira lasca quando estica) por um fio espiral de
## verdade, com cada anel preso aos nós do fio. Marca também o que é fone. Guarda em d["fio"], por
## vértice: [osso, osso, peso do segundo] ou null (segue d["osso"]).
static func _trocar_fio(d: Dictionary) -> void:
	var img := textura(Tipo.RAMAL).get_image()
	var v: PackedVector3Array = d["v"]
	var nrm: PackedVector3Array = d["n"]
	var uv: PackedVector2Array = d["uv"]
	var osso: PackedByteArray = d["osso"]
	var fio := []
	fio.resize(v.size())
	var mola := PackedByteArray()
	mola.resize(v.size())
	for k in v.size():
		if osso[k] != Osso.BRACO_E and osso[k] != Osso.BRACO_D:
			continue
		var c := img.get_pixelv(Vector2i(uv[k].posmod(1.0) * Vector2(img.get_size() - Vector2i.ONE)))
		var p := v[k]
		var esq := osso[k] == Osso.BRACO_E
		var escuro := c.get_luminance() < 0.3 and c.g < c.r
		if p.z > -0.12 or (not esq and p.x > 0.06):
			if esq and escuro and p.z < -0.03:
				osso[k] = Osso.BRACO_E
				mola[k] = 1  # resto da mola dentro da manga
			continue
		if c.g > c.r and c.g > c.b * 1.5 and p.z > -0.7:
			osso[k] = Osso.BRACO_D  # pedaço da mão direita que veio no braço errado
		elif p.z < -0.7 or (p.z < -0.58 and (p.y < 0.88 or (c.r > 0.5 and c.g < 0.36 and c.b < 0.44))):
			osso[k] = Osso.BRACO_E
			fio[k] = [OSSO_FIO + NOS_FIO, 0, 0.0]
		elif esq and p.z > -0.17 and c.get_luminance() > 0.45:
			pass  # barra da manga
		else:
			osso[k] = Osso.BRACO_E
			mola[k] = 1
	var idx := PackedInt32Array()
	var velho: PackedInt32Array = d["idx"]
	for t in range(0, velho.size(), 3):
		if mola[velho[t]] + mola[velho[t + 1]] + mola[velho[t + 2]] == 0:
			idx.append_array([velho[t], velho[t + 1], velho[t + 2]])
	var cores := PackedColorArray()
	cores.resize(v.size())
	cores.fill(Color.WHITE)
	# o fio: tubo de 3 lados em espiral, 7 pedaços por volta
	var reto := Basis.looking_at(FIO_ATE - FIO_DE)
	var comp := FIO_DE.distance_to(FIO_ATE)
	var passos := VOLTAS_FIO * 7
	var base := v.size()
	for k in passos + 1:
		var s := k / float(passos)
		var ang := s * VOLTAS_FIO * TAU
		var raio := 0.062 * minf(1.0, minf(s, 1.0 - s) * 14.0)
		var fora := reto * Vector3(cos(ang), sin(ang), 0)
		var centro := FIO_DE + reto * Vector3(0, 0, -comp * s) + fora * raio
		var no := s * (NOS_FIO - 1)
		var i := mini(int(no), NOS_FIO - 2)
		for l in 3:
			var a := l * TAU / 3.0
			var normal := fora * cos(a) + reto.z * sin(a)
			v.append(centro + normal * 0.03)
			nrm.append(normal)
			uv.append(Vector2.ZERO)
			osso.append(Osso.BRACO_E)
			cores.append(COR_FIO)
			fio.append([OSSO_FIO + i, OSSO_FIO + i + 1, no - i])
			if k < passos:
				var p0 := base + k * 3 + l
				var p1 := base + k * 3 + (l + 1) % 3
				idx.append_array([p0, p0 + 3, p1, p1, p0 + 3, p1 + 3])
	# tampa escura na boca da manga, de onde o fio sai
	var tampa := v.size()
	for l in 9:
		var a := l * TAU / 8.0
		v.append(FIO_DE + reto * (Vector3(0, 0, -0.03) if l == 8 else Vector3(cos(a), sin(a), 0) * 0.075 + Vector3(0, 0, 0.03)))
		nrm.append(-reto.z)
		uv.append(Vector2.ZERO)
		osso.append(Osso.BRACO_E)
		cores.append(COR_FIO)
		fio.append(null)
		if l < 8:
			idx.append_array([tampa + 8, tampa + (l + 1) % 8, tampa + l])
	d["v"] = v
	d["n"] = nrm
	d["uv"] = uv
	d["osso"] = osso
	d["idx"] = idx
	d["cor"] = cores
	d["fio"] = fio


## O braço do Ramal na pose de agora, com a origem na junta: a peça que cai quando ele solta (o fio
## fica torto como estava, em vez de esticado como no modelo).
static func malha_braco_ramal(esq: Skeleton3D) -> ArrayMesh:
	criar_malha(Tipo.RAMAL)
	var d := _modelo(Tipo.RAMAL)
	var v: PackedVector3Array = d["v"]
	var n: PackedVector3Array = d["n"]
	var uv: PackedVector2Array = d["uv"]
	var cor: PackedColorArray = d["cor"]
	var osso: PackedByteArray = d["osso"]
	var fio: Array = d["fio"]
	var idx: PackedInt32Array = d["idx"]
	var braco_inv := esq.get_bone_global_pose(Osso.BRACO_E).affine_inverse()
	var poses: Array[Transform3D] = []
	for o in esq.get_bone_count():
		poses.append(braco_inv * esq.get_bone_global_pose(o) * esq.get_bone_global_rest(o).affine_inverse())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, idx.size(), 3):
		if osso[idx[t]] != Osso.BRACO_E or osso[idx[t + 1]] != Osso.BRACO_E or osso[idx[t + 2]] != Osso.BRACO_E:
			continue
		for c in 3:
			var k := idx[t + c]
			var w: Array = fio[k] if fio[k] else [Osso.BRACO_E, 0, 0.0]
			var a: Transform3D = poses[w[0]]
			var b: Transform3D = poses[w[1]] if w[2] > 0.0 else a
			st.set_color(cor[k])
			st.set_normal((a.basis * n[k]).lerp(b.basis * n[k], w[2]).normalized())
			st.set_uv(uv[k])
			st.add_vertex((a * v[k]).lerp(b * v[k], w[2]))
	_encaixe(st, Vector3.ZERO, -eixo_junta(Osso.BRACO_E), raio_junta(Osso.BRACO_E))
	return st.commit()


static func _criar_malha_modelo(tipo: int) -> ArrayMesh:
	var d := _modelo(tipo)
	var v: PackedVector3Array = d["v"]
	var osso: PackedByteArray = d["osso"]
	var n := v.size()
	var ossos := PackedInt32Array()
	var pesos := PackedFloat32Array()
	var cores := PackedColorArray()
	ossos.resize(n * 4)
	pesos.resize(n * 4)
	cores.resize(n)
	for k in n:
		ossos[k * 4] = osso[k]
		pesos[k * 4] = 1.0
		cores[k] = Color.WHITE
	var fio: Array = d.get("fio", [])
	for k in fio.size():
		if fio[k]:
			ossos[k * 4] = fio[k][0]
			ossos[k * 4 + 1] = fio[k][1]
			pesos[k * 4] = 1.0 - fio[k][2]
			pesos[k * 4 + 1] = fio[k][2]
	if d.has("cor"):
		cores = d["cor"]
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = d["n"]
	arr[Mesh.ARRAY_TEX_UV] = d["uv"]
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_BONES] = ossos
	arr[Mesh.ARRAY_WEIGHTS] = pesos
	arr[Mesh.ARRAY_INDEX] = d["idx"]
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	# peças que soltam: os triângulos do osso, com a origem no osso e o encaixe lilás na junta
	var globais := _ossos_globais(tipo)
	var idx: PackedInt32Array = d["idx"]
	var nrm: PackedVector3Array = d["n"]
	var uv: PackedVector2Array = d["uv"]
	var e := float(parametros(tipo)["escala"])
	var pecas := {}
	for o in OSSOS_SOLTOS:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in range(0, idx.size(), 3):
			var conta := int(osso[idx[t]] == o) + int(osso[idx[t + 1]] == o) + int(osso[idx[t + 2]] == o)
			if conta < 2:
				continue
			for c in 3:
				var k := idx[t + c]
				st.set_color(Color.WHITE)
				st.set_normal(nrm[k])
				st.set_uv(uv[k])
				st.add_vertex(v[k] - globais[o])
		_encaixe(st, Vector3.ZERO, -eixo_junta(o), raio_junta(o) * e)
		pecas[o] = st.commit()
	_pecas[tipo] = pecas
	return malha

