extends RefCounted
## Peças da Arena das Antenas do térreo expandido (modelos 37 a 40, anel do chão, pedestal e arandela).
## Frente em +Z, chão em y = 0. Paleta curta do Salão (ModelosSalao). Concept: 03-concept-antenas.png.

const S = preload("res://scripts/modelos_salao.gd")
const CAT := "Arena"
const CONCRETO := Color("#E3DCD0")
const TORRE := Color("#6A5488")
const TELA := Color("#CFCADB")
const VERDE_PORTA := Color("#5FC9B0")
const VERDE_RELE := Color("#8FD18A")
const AMARELO_RELE := Color("#F2C94C")
const CIANO := Color("#7FE8E0")
const LUZ_QUENTE := Color("#FFE2A8")
const VERMELHO := Color("#E8505B")


const TOPO_LUZ := Vector3(0, 23.1, 0)


static func pecas(p: Callable) -> Dictionary:
	return {
		"alambrado_arena": {"nome": "37 Alambrado (trecho de 2 m com poste)", "cat": CAT, "solido": true,
			"colisoes": [AABB(Vector3(-1.0, 0, -0.05), Vector3(2.0, 1.6, 0.1))],
			"partes": _alambrado(p)},
		"torre_antena": {"nome": "38 Torre de antena treliçada (20 m, fica fora da área)", "cat": CAT, "solido": true,
			"colisoes": [AABB(Vector3(-1.7, 0, -1.7), Vector3(3.4, 4.0, 3.4))],
			"partes": _torre(p)},
		"rele_arena": {"nome": "39 Relé com parabólica e alavanca (R1 amarelo, R2 verde)", "cat": CAT, "solido": true,
			"variantes": [{"nome": "R1 amarelo", "cor": AMARELO_RELE}, {"nome": "R2 verde", "cor": VERDE_RELE}],
			"alavanca": Vector3(0.68, 1.0, 0.1),
			"colisoes": [AABB(Vector3(-0.7, 0, -0.55), Vector3(1.4, 1.75, 1.1))],
			"partes": _rele(p)},
		"casa_maquinas_arena": {"nome": "40 Casa de máquinas com porta dupla verde (moldura de um vão de 4 m)", "cat": CAT,
			"solido": true, "porta_dupla": true,
			"colisoes": [AABB(Vector3(-3.7, 0, 0), Vector3(1.7, 3.7, 2.4)), AABB(Vector3(2.0, 0, 0), Vector3(1.7, 3.7, 2.4))],
			"partes": _casa(p),
			"luzes": [{"pos": Vector3(-1.2, 3.3, 2.3), "tipo": "omni", "alcance": 6.0, "energia": 1.4, "cor": LUZ_QUENTE},
				{"pos": Vector3(1.2, 3.3, 2.3), "tipo": "omni", "alcance": 6.0, "energia": 1.4, "cor": LUZ_QUENTE}]},
		"anel_arena": {"nome": "Anel pintado no chão da Arena (20 × 20 m, pulso ciano)", "cat": CAT, "solido": false,
			"partes": [p.call(Vector3(20.0, 20.0, 0.001), Vector3(0, 0.058, 0), Color.WHITE,
				{"forma": "quadro", "shader": "anel_arena", "detalhe": true, "giro": Vector3(-90, 0, 0)})]},
		"pedestal_no_fantasma": {"nome": "Pedestal do Nó Fantasma (brilho ciano)", "cat": CAT, "solido": true,
			"partes": _pedestal(p)},
		"arandela_arena": {"nome": "Arandela de muro (luz quente)", "cat": CAT, "solido": false,
			"partes": _arandela(p),
			"luzes": [{"pos": Vector3(0, 1.9, 0.5), "tipo": "omni", "alcance": 6.5, "energia": 1.3, "cor": LUZ_QUENTE, "parede": true}]},
	}


## Trecho de 2 m: tela de losangos (textura com furo, sem transparência), postes nas pontas e cano em cima.
static func _alambrado(p: Callable) -> Array:
	var a: Array = [
		p.call(Vector3(2.0, 1.42, 0.02), Vector3(0, 0.79, 0), TELA, {"tex": "alambrado", "tex_escala": 2.0, "recorte": true, "detalhe": true}),
		p.call(Vector3(0.05, 2.0, 0.05), Vector3(0, 1.52, 0), S.GRAFITE, {"forma": "cilindro", "radiais": 6, "aneis": 0, "giro": Vector3(0, 0, 90), "detalhe": true}),
		p.call(Vector3(2.0, 0.03, 0.03), Vector3(0, 0.07, 0), S.GRAFITE, {"detalhe": true}),
	]
	for x in [-0.97, 0.97]:
		a.append(p.call(Vector3(0.07, 1.6, 0.07), Vector3(x, 0.8, 0), S.GRAFITE, {"forma": "cilindro", "radiais": 6, "aneis": 0}))
	return a


## Barra fina entre dois pontos que ficam no mesmo plano x (gira em X) ou no mesmo plano z (gira em Z).
static func _barra(p: Callable, a: Vector3, b: Vector3, grossura: float, cor: Color) -> Dictionary:
	var d := b - a
	var giro := Vector3.ZERO
	if absf(d.x) < 0.001:
		giro.x = rad_to_deg(atan2(d.z, d.y))
	else:
		giro.z = rad_to_deg(atan2(-d.x, d.y))
	return p.call(Vector3(grossura, d.length(), grossura), (a + b) * 0.5, cor, {"giro": giro, "detalhe": true})


## Torre treliçada de 4 pernas que afinam de 3,2 m na base a 0,9 m no topo, com X em cada lance,
## plataforma, 3 parabólicas e mastro com a lâmpada apagada no topo (a Missao põe a luz que pulsa
## no passo 6 em TOPO_LUZ, separada, para a torre continuar no lote).
static func _torre(p: Callable) -> Array:
	const H := 20.0
	const B := 1.6
	const T := 0.45
	var a: Array = []
	var meia := func(y: float) -> float: return B + (T - B) * y / H
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var dx: float = (T - B) * sx
			var dz: float = (T - B) * sz
			var l := Vector3(dx, H, dz).length()
			var gz := rad_to_deg(asin(-dx / l))
			var gx := rad_to_deg(atan2(dz, H))
			a.append(p.call(Vector3(0.16, l, 0.16), Vector3((B + T) * 0.5 * sx, H * 0.5, (B + T) * 0.5 * sz), TORRE,
				{"giro": Vector3(gx, 0, gz), "detalhe": true}))
			a.append(p.call(Vector3(0.5, 0.3, 0.5), Vector3(B * sx, 0.15, B * sz), CONCRETO, {"forma": "chanfrado"}))
	var niveis := [0.0, 2.6, 5.0, 7.2, 9.3, 11.3, 13.2, 15.0, 16.7, 18.4, H]
	for k in niveis.size() - 1:
		var y0: float = niveis[k]
		var y1: float = niveis[k + 1]
		var w0: float = meia.call(y0)
		var w1: float = meia.call(y1)
		for s in [-1.0, 1.0]:
			# faces de frente e de trás (plano z constante, aproximado no meio do lance)
			var zf: float = s * (w0 + w1) * 0.5
			a.append(_barra(p, Vector3(-w0, y0, zf), Vector3(w1, y1, zf), 0.07, TORRE))
			a.append(_barra(p, Vector3(w0, y0, zf), Vector3(-w1, y1, zf), 0.07, TORRE))
			# faces dos lados (plano x constante)
			var xf: float = s * (w0 + w1) * 0.5
			a.append(_barra(p, Vector3(xf, y0, -w0), Vector3(xf, y1, w1), 0.07, TORRE))
			a.append(_barra(p, Vector3(xf, y0, w0), Vector3(xf, y1, -w1), 0.07, TORRE))
		if k > 0:
			for s in [-1.0, 1.0]:
				a.append(p.call(Vector3(w0 * 2.0, 0.08, 0.08), Vector3(0, y0, s * w0), TORRE, {"detalhe": true}))
				a.append(p.call(Vector3(0.08, 0.08, w0 * 2.0), Vector3(s * w0, y0, 0), TORRE, {"detalhe": true}))
	# plataforma com guarda-corpo amarelo
	var yp := 16.7
	a.append(p.call(Vector3(2.6, 0.12, 2.6), Vector3(0, yp, 0), S.GRAFITE))
	for s in [-1.0, 1.0]:
		a.append(p.call(Vector3(2.6, 0.06, 0.06), Vector3(0, yp + 0.9, s * 1.3), S.AMARELO, {"detalhe": true}))
		a.append(p.call(Vector3(0.06, 0.06, 2.6), Vector3(s * 1.3, yp + 0.9, 0), S.AMARELO, {"detalhe": true}))
	# parabólicas (cone raso virado para fora) presas na plataforma
	for d in [[Vector3(1.05, 15.6, 0.6), Vector3(0, 0, -80)], [Vector3(-1.0, 13.8, 0.5), Vector3(0, 0, 80)], [Vector3(0.2, 14.8, 1.0), Vector3(80, 0, 0)]]:
		a.append(p.call(Vector3(1.3, 0.3, 1.3), d[0], S.BRANCO, {"forma": "cilindro", "raio_topo": 0.18, "radiais": 12, "aneis": 0, "giro": d[1]}))
		a.append(p.call(Vector3(0.18, 0.18, 0.18), d[0], S.GRAFITE, {"forma": "esfera"}))
	# antenas painel no topo e mastro com a luz
	for s in [-1.0, 1.0]:
		a.append(p.call(Vector3(0.3, 1.6, 0.12), Vector3(s * 0.55, H - 0.6, 0), S.BRANCO, {"forma": "chanfrado"}))
	a.append(p.call(Vector3(0.1, 3.0, 0.1), Vector3(0, H + 1.5, 0), TORRE, {"forma": "cilindro", "radiais": 6, "aneis": 0}))
	a.append(p.call(Vector3(0.3, 0.3, 0.3), Vector3(0, H + 3.1, 0), S.GRAFITE, {"forma": "esfera"}))
	return a


## Relé: armário da cor da variante com tela, parabólica em cima, grade amarela na frente e a
## alavanca do lado direito (partes meta "alavanca" giram no pivô da peça). Luz (meta "luz_rele").
static func _rele(p: Callable) -> Array:
	var cor := AMARELO_RELE
	var a: Array = [
		p.call(Vector3(1.8, 0.14, 1.5), Vector3(0, 0.07, 0.1), CONCRETO, {"forma": "chanfrado"}),
		p.call(Vector3(1.2, 1.5, 0.9), Vector3(0, 0.89, 0), cor, {"forma": "chanfrado", "var": true}),
		p.call(Vector3(1.26, 0.1, 0.96), Vector3(0, 1.67, 0), cor.darkened(0.15), {"var": true}),
		p.call(Vector3(0.84, 0.5, 0.04), Vector3(0, 1.12, 0.44), S.GRAFITE, {"forma": "chanfrado"}),
		p.call(Vector3(0.74, 0.4, 0.001), Vector3(0, 1.12, 0.462), Color.WHITE, {"forma": "quadro", "face": "rele"}),
		p.call(Vector3(0.12, 0.12, 0.08), Vector3(0.42, 1.48, 0.44), VERMELHO, {"forma": "esfera", "emissivo": true, "meta": "luz_rele"}),
	]
	for k in 3:  # grelha de ventilação
		a.append(p.call(Vector3(0.7, 0.04, 0.02), Vector3(0, 0.42 + k * 0.1, 0.455), cor.darkened(0.3), {"var": true}))
	# parabólica
	a.append(p.call(Vector3(0.1, 0.5, 0.1), Vector3(0, 1.95, -0.1), S.GRAFITE, {"forma": "cilindro", "radiais": 6, "aneis": 0}))
	a.append(p.call(Vector3(1.0, 0.24, 1.0), Vector3(0, 2.35, 0.0), S.BRANCO, {"forma": "cilindro", "raio_topo": 0.16, "radiais": 14, "aneis": 0, "giro": Vector3(-125, 0, 0)}))
	a.append(p.call(Vector3(0.04, 0.5, 0.04), Vector3(0, 2.5, 0.2), S.GRAFITE, {"forma": "cilindro", "radiais": 5, "aneis": 0, "giro": Vector3(55, 0, 0)}))
	a.append(p.call(Vector3(0.1, 0.1, 0.1), Vector3(0, 2.66, 0.4), S.GRAFITE, {"forma": "esfera"}))
	# grade amarela na frente (como no concept)
	for x in [-0.8, 0.8]:
		a.append(p.call(Vector3(0.06, 0.62, 0.06), Vector3(x, 0.45, 0.78), S.AMARELO, {"forma": "cilindro", "radiais": 6, "aneis": 0}))
	a.append(p.call(Vector3(1.66, 0.06, 0.06), Vector3(0, 0.76, 0.78), S.AMARELO))
	a.append(p.call(Vector3(1.66, 0.05, 0.05), Vector3(0, 0.48, 0.78), S.AMARELO))
	# alavanca: caixa fixa e o cabo que gira (pivô em (0.68, 1.0, 0.1))
	a.append(p.call(Vector3(0.16, 0.36, 0.3), Vector3(0.68, 1.0, 0.1), S.GRAFITE, {"forma": "chanfrado"}))
	a.append(p.call(Vector3(0.05, 0.5, 0.05), Vector3(0.78, 1.25, 0.1), S.GRAFITE, {"forma": "cilindro", "radiais": 6, "aneis": 0, "meta": "alavanca"}))
	a.append(p.call(Vector3(0.13, 0.13, 0.13), Vector3(0.78, 1.5, 0.1), VERMELHO, {"forma": "esfera", "meta": "alavanca"}))
	return a


## Casa de máquinas em volta do vão de 4 m (de x = -2 a 2, parede em z = 0, frente para +Z): dois
## blocos laterais com zebra, laje com guarda-corpo, moldura verde e as duas folhas verdes que
## correm para dentro dos blocos quando a porta abre (metas "folha_esq" e "folha_dir").
static func _casa(p: Callable) -> Array:
	var parede := Color("#C9B8DE")
	var a: Array = []
	for s in [-1.0, 1.0]:
		a.append(p.call(Vector3(1.7, 3.7, 2.4), Vector3(s * 2.85, 1.85, 1.2), parede, {"forma": "chanfrado"}))
		a.append(p.call(Vector3(0.18, 3.3, 0.18), Vector3(s * 2.09, 1.65, 2.42), VERDE_PORTA.darkened(0.25)))
		for i in 5:  # zebra na quina da frente
			a.append(p.call(Vector3(0.5, 0.32, 0.02), Vector3(s * 3.3, 0.3 + i * 0.64, 2.41), S.AMARELO if i % 2 == 0 else S.GRAFITE))
	a.append(p.call(Vector3(4.2, 0.5, 2.4), Vector3(0, 3.45, 1.2), parede, {"forma": "chanfrado"}))
	a.append(p.call(Vector3(4.2, 0.18, 0.18), Vector3(0, 3.25, 2.42), VERDE_PORTA.darkened(0.25)))
	a.append(p.call(Vector3(7.8, 0.25, 2.8), Vector3(0, 3.82, 1.3), S.GRAFITE))
	a.append(p.call(Vector3(1.6, 0.3, 0.04), Vector3(0, 3.45, 2.43), S.AMARELO))
	# guarda-corpo amarelo na laje
	for x in [-3.8, -1.9, 0.0, 1.9, 3.8]:
		a.append(p.call(Vector3(0.06, 0.8, 0.06), Vector3(x, 4.35, 2.6), S.AMARELO, {"forma": "cilindro", "radiais": 6, "aneis": 0}))
	a.append(p.call(Vector3(7.7, 0.07, 0.07), Vector3(0, 4.75, 2.6), S.AMARELO))
	# luminárias debaixo da laje
	for x in [-1.2, 1.2]:
		a.append(p.call(Vector3(0.6, 0.1, 0.3), Vector3(x, 3.66, 2.3), S.GRAFITE))
		a.append(p.call(Vector3(0.5, 0.03, 0.22), Vector3(x, 3.6, 2.3), LUZ_QUENTE, {"emissivo": true}))
	# folhas verdes (na frente da porta paga, que afunda por trás delas)
	for s in [-1.0, 1.0]:
		var meta := "folha_esq" if s < 0 else "folha_dir"
		a.append(p.call(Vector3(1.98, 3.08, 0.08), Vector3(s * 1.0, 1.56, 0.2), VERDE_PORTA, {"meta": meta}))
		a.append(p.call(Vector3(1.4, 1.1, 0.02), Vector3(s * 1.0, 2.2, 0.25), CIANO, {"meta": meta, "emissivo": true}))
		a.append(p.call(Vector3(0.06, 0.4, 0.05), Vector3(s * 0.15, 1.2, 0.27), S.GRAFITE, {"meta": meta}))
	return a


static func _pedestal(p: Callable) -> Array:
	var a: Array = [
		p.call(Vector3(3.0, 0.3, 3.0), Vector3(0, 0.15, 0), S.AMEIXA, {"forma": "cilindro", "radiais": 20, "aneis": 0}),
		p.call(Vector3(2.7, 0.06, 2.7), Vector3(0, 0.32, 0), CIANO, {"forma": "cilindro", "radiais": 20, "aneis": 0, "emissivo": true}),
		p.call(Vector3(2.2, 0.1, 2.2), Vector3(0, 0.36, 0), S.GRAFITE, {"forma": "cilindro", "radiais": 20, "aneis": 0}),
		p.call(Vector3(1.2, 0.02, 1.2), Vector3(0, 0.42, 0), CIANO, {"forma": "cilindro", "radiais": 16, "aneis": 0, "emissivo": true}),
	]
	for k in 6:
		var ang := TAU * k / 6.0
		a.append(p.call(Vector3(0.14, 0.08, 0.06), Vector3(cos(ang) * 1.45, 0.18, sin(ang) * 1.45), CIANO,
			{"emissivo": true, "giro": Vector3(0, -rad_to_deg(ang) + 90, 0)}))
	return a


## Arandela de muro: caixa grafite com difusor quente virado para baixo (fundo em z = 0).
static func _arandela(p: Callable) -> Array:
	return [
		# chapa na parede, chapéu e o bojo de vidro aceso com a gradinha na frente
		p.call(Vector3(0.62, 0.5, 0.05), Vector3(0, 2.02, 0.025), S.AMEIXA, {"forma": "chanfrado"}),
		p.call(Vector3(0.58, 0.09, 0.34), Vector3(0, 2.2, 0.17), S.GRAFITE, {"forma": "chanfrado"}),
		p.call(Vector3(0.44, 0.25, 0.22), Vector3(0, 2.03, 0.15), LUZ_QUENTE, {"emissivo": true, "forma": "chanfrado"}),
		p.call(Vector3(0.5, 0.035, 0.27), Vector3(0, 1.9, 0.15), S.GRAFITE),
		p.call(Vector3(0.03, 0.28, 0.03), Vector3(-0.11, 2.03, 0.27), S.GRAFITE),
		p.call(Vector3(0.03, 0.28, 0.03), Vector3(0.11, 2.03, 0.27), S.GRAFITE),
	]
