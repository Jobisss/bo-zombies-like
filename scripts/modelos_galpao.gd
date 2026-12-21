extends RefCounted
## Peças do Galpão do térreo expandido (concept 02-concept-galpao.png; modelos 28 a 32, faixa de
## chão e pilar zebrado). Frente em +Z, chão em y = 0. Paleta curta do Salão (ModelosSalao).

const S = preload("res://scripts/modelos_salao.gd")
const CAT := "Galpão"
const LARANJA := Color("#F2A65A")
const LARANJA_ESC := Color("#C9773A")
const PAPELAO := Color("#D9A066")
const MADEIRA_PALETE := Color("#C08A5B")
const VERDE_CAIXA := Color("#6FA88E")
const ROSA_EMP := Color("#E88AA8")


static func pecas(p: Callable) -> Dictionary:
	return {
		"caixas_palete_baixa": {"nome": "29 Caixas de papelão no palete (1 nível)", "cat": CAT, "solido": true,
			"partes": _pilha(p, 1, false, false)},
		"caixas_palete_media": {"nome": "29 Caixas de papelão no palete (2 níveis, caixote verde)", "cat": CAT, "solido": true,
			"partes": _pilha(p, 2, false, true)},
		"caixas_palete_alta": {"nome": "29 Caixas de papelão no palete (3 níveis)", "cat": CAT, "solido": true,
			"partes": _pilha(p, 3, false, false)},
		"caixas_palete_lona": {"nome": "29 Caixas de papelão no palete (2 níveis, lona lilás)", "cat": CAT, "solido": true,
			"partes": _pilha(p, 2, true, false)},
		"portao_enrolar_galpao": {"nome": "28 Portão de enrolar 4 × 3 m (sobe quando a porta abre)", "cat": CAT, "solido": false,
			"enrolar": true, "partes": _portao(p)},
		"empilhadeira_galpao": {"nome": "30 Empilhadeira rosa", "cat": CAT, "solido": true,
			"partes": _empilhadeira(p)},
		"exaustor_galpao": {"nome": "31 Exaustor de parede", "cat": CAT, "solido": false,
			"parede": {"fundo": 0.0, "ancora": 3.6}, "partes": _exaustor(p)},
		"modulo_portao_galpao": {"nome": "32 Módulo do portão (o Encarregado solta)", "cat": CAT, "solido": false,
			"partes": _modulo(p)},
		"faixa_chao_galpao": {"nome": "Faixa amarela de chão (1 m, estique)", "cat": CAT, "solido": false,
			"partes": [p.call(Vector3(1.0, 0.008, 0.14), Vector3(0, 0.054, 0), S.AMARELO)]},
		"pilar_zebra_galpao": {"nome": "Pilar com zebra (6 m)", "cat": CAT, "solido": true,
			"partes": _pilar(p)},
	}


## Palete de madeira com 2 × 2 caixas por nível; em cima, opcional: lona lilás caída ou caixote verde.
static func _pilha(p: Callable, niveis: int, lona: bool, caixote: bool) -> Array:
	var a: Array = [
		p.call(Vector3(1.2, 0.03, 1.0), Vector3(0, 0.135, 0), MADEIRA_PALETE),
	]
	for x in [-0.5, 0.0, 0.5]:
		a.append(p.call(Vector3(0.14, 0.1, 1.0), Vector3(x, 0.05, 0), MADEIRA_PALETE.darkened(0.15)))
	var y := 0.15
	var h := 0.42
	for n in niveis:
		for x in [-0.29, 0.29]:
			for z in [-0.24, 0.24]:
				var tom := PAPELAO if (n + int(x > 0) + int(z > 0)) % 2 == 0 else PAPELAO.darkened(0.08)
				a.append(p.call(Vector3(0.56, h, 0.46), Vector3(x, y + h * 0.5, z), tom, {"forma": "chanfrado"}))
				a.append(p.call(Vector3(0.08, 0.012, 0.47), Vector3(x, y + h + 0.002, z), S.BEGE))  # fita
		y += h
	if lona:
		a.append(p.call(Vector3(1.24, 0.1, 1.04), Vector3(0, y + 0.03, 0), S.LILAS, {"forma": "chanfrado"}))
		a.append(p.call(Vector3(1.22, 0.36, 0.04), Vector3(0.0, y - 0.15, 0.52), S.LILAS, {"giro": Vector3(6, 0, 0)}))
		a.append(p.call(Vector3(0.04, 0.3, 0.7), Vector3(0.61, y - 0.12, 0.1), S.LILAS, {"giro": Vector3(0, 0, -6)}))
	if caixote:
		a.append(p.call(Vector3(0.7, 0.32, 0.5), Vector3(-0.1, y + 0.16, 0), VERDE_CAIXA, {"forma": "chanfrado"}))
		a.append(p.call(Vector3(0.74, 0.05, 0.54), Vector3(-0.1, y + 0.34, 0), S.CREME))
	return a


## Portão de enrolar: caixa do rolo em cima, trilhos dos lados e a cortina laranja com ripas
## (partes com meta "cortina" encolhem para cima quando a porta abre: Progressao._enrolar_portoes).
static func _portao(p: Callable) -> Array:
	var cortina := {"meta": "cortina"}
	var a: Array = [
		p.call(Vector3(4.7, 0.55, 0.55), Vector3(0, 3.28, 0), LARANJA_ESC, {"forma": "chanfrado"}),
		p.call(Vector3(4.74, 0.06, 0.58), Vector3(0, 3.0, 0), S.GRAFITE),
		p.call(Vector3(0.16, 3.0, 0.22), Vector3(-2.18, 1.5, 0.0), S.GRAFITE),
		p.call(Vector3(0.16, 3.0, 0.22), Vector3(2.18, 1.5, 0.0), S.GRAFITE),
		p.call(Vector3(4.2, 3.0, 0.04), Vector3(0, 1.5, -0.02), LARANJA, cortina),
		p.call(Vector3(4.2, 3.0, 0.001), Vector3(0, 1.5, 0.002), Color.WHITE, cortina.merged({"forma": "quadro", "face": "enrolar"})),
		p.call(Vector3(4.2, 0.1, 0.08), Vector3(0, 0.05, 0.0), S.GRAFITE, cortina),
		# botoeira com luz ao lado
		p.call(Vector3(0.22, 0.32, 0.1), Vector3(2.55, 1.35, 0.0), S.AMARELO),
		p.call(Vector3(0.08, 0.08, 0.04), Vector3(2.55, 1.42, 0.06), Color("#E8505B"), {"emissivo": true}),
	]
	return a


## Empilhadeira rosa (frente com os garfos em +Z): corpo, contrapeso, banco, coluna, garfos e teto.
static func _empilhadeira(p: Callable) -> Array:
	var a: Array = [
		p.call(Vector3(1.1, 0.75, 1.6), Vector3(0, 0.62, -0.25), ROSA_EMP, {"forma": "chanfrado"}),
		p.call(Vector3(1.1, 0.55, 0.45), Vector3(0, 0.9, -0.95), ROSA_EMP.darkened(0.12), {"forma": "chanfrado"}),
		p.call(Vector3(0.5, 0.12, 0.45), Vector3(0, 1.06, -0.35), S.GRAFITE),
		p.call(Vector3(0.5, 0.5, 0.1), Vector3(0, 1.32, -0.58), S.GRAFITE, {"giro": Vector3(-8, 0, 0)}),
		p.call(Vector3(0.08, 0.6, 0.08), Vector3(0, 1.25, 0.25), S.GRAFITE, {"forma": "cilindro", "radiais": 6, "aneis": 0, "giro": Vector3(-20, 0, 0)}),
		p.call(Vector3(0.36, 0.04, 0.36), Vector3(0, 1.53, 0.36), S.GRAFITE, {"forma": "cilindro", "radiais": 10, "aneis": 0, "giro": Vector3(-20, 0, 0)}),
		# coluna e garfos
		p.call(Vector3(0.1, 2.3, 0.12), Vector3(-0.38, 1.2, 0.62), S.GRAFITE),
		p.call(Vector3(0.1, 2.3, 0.12), Vector3(0.38, 1.2, 0.62), S.GRAFITE),
		p.call(Vector3(0.86, 0.1, 0.1), Vector3(0, 2.3, 0.62), S.GRAFITE),
		p.call(Vector3(0.86, 0.4, 0.06), Vector3(0, 0.35, 0.72), S.GRAFITE),
		p.call(Vector3(0.1, 0.05, 1.0), Vector3(-0.25, 0.1, 1.2), S.GRAFITE),
		p.call(Vector3(0.1, 0.05, 1.0), Vector3(0.25, 0.1, 1.2), S.GRAFITE),
		# teto de proteção
		p.call(Vector3(1.1, 0.06, 1.1), Vector3(0, 2.15, -0.3), ROSA_EMP),
	]
	for x in [-0.5, 0.5]:
		for z in [0.2, -0.8]:
			a.append(p.call(Vector3(0.06, 1.2, 0.06), Vector3(x, 1.55, z), S.GRAFITE))
		for z in [0.35, -0.75]:
			a.append(p.call(Vector3(0.5, 0.22, 0.5), Vector3(x * 1.08, 0.25, z), S.GRAFITE, {"forma": "cilindro", "giro": Vector3(0, 0, 90), "radiais": 12, "aneis": 0}))
			a.append(p.call(Vector3(0.26, 0.24, 0.26), Vector3(x * 1.1, 0.25, z), S.CREME, {"forma": "cilindro", "giro": Vector3(0, 0, 90), "radiais": 8, "aneis": 0}))
	a.append(p.call(Vector3(0.1, 0.1, 0.1), Vector3(0.45, 2.24, -0.3), S.AMARELO, {"forma": "esfera", "emissivo": true}))
	return a


static func _exaustor(p: Callable) -> Array:
	var a: Array = [
		p.call(Vector3(1.1, 1.1, 0.35), Vector3(0, 3.6, 0.175), S.CREME, {"forma": "chanfrado"}),
		p.call(Vector3(0.9, 0.04, 0.9), Vector3(0, 3.6, 0.36), S.GRAFITE, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 20, "aneis": 0}),
		p.call(Vector3(0.18, 0.06, 0.18), Vector3(0, 3.6, 0.39), S.CREME, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 10, "aneis": 0}),
	]
	for k in 4:
		a.append(p.call(Vector3(0.14, 0.36, 0.02), Vector3(0, 3.6, 0.38), S.LILAS_ESC, {"giro": Vector3(0, 0, 45 + k * 90)}))
	for k in 3:
		a.append(p.call(Vector3(0.9, 0.02, 0.02), Vector3(0, 3.36 + k * 0.24, 0.4), S.CREME))
	return a


## Módulo do portão: caixa escura com faixas laranja, visor verde e alça.
static func _modulo(p: Callable) -> Array:
	return [
		p.call(Vector3(0.5, 0.3, 0.36), Vector3(0, 0.15, 0), S.GRAFITE, {"forma": "chanfrado"}),
		p.call(Vector3(0.52, 0.05, 0.38), Vector3(0, 0.08, 0), LARANJA),
		p.call(Vector3(0.52, 0.05, 0.38), Vector3(0, 0.24, 0), LARANJA),
		p.call(Vector3(0.22, 0.1, 0.01), Vector3(0, 0.16, 0.185), Color("#7FE0B0"), {"emissivo": true}),
		p.call(Vector3(0.3, 0.04, 0.04), Vector3(0, 0.36, 0), S.CREME),
		p.call(Vector3(0.04, 0.08, 0.04), Vector3(-0.13, 0.32, 0), S.CREME),
		p.call(Vector3(0.04, 0.08, 0.04), Vector3(0.13, 0.32, 0), S.CREME),
	]


static func _pilar(p: Callable) -> Array:
	var a: Array = [p.call(Vector3(0.42, 6.0, 0.42), Vector3(0, 3.0, 0), S.LILAS_ESC)]
	for k in 8:
		a.append(p.call(Vector3(0.44, 0.22, 0.44), Vector3(0, 0.11 + k * 0.22, 0), S.AMARELO if k % 2 == 0 else S.GRAFITE))
	return a
