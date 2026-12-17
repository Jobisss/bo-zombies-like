extends RefCounted
## Peças do Pátio de serviço do térreo expandido (modelos 33 a 36, faixa de céu e pegadas do gato).
## Frente em +Z, chão em y = 0. Paleta curta do Salão (ModelosSalao).

const S = preload("res://scripts/modelos_salao.gd")
const CAT := "Pátio"
const CONCRETO := Color("#E3DCD0")
const LARANJA := Color("#F2A65A")
const LUZ_QUENTE := Color("#FFE2A8")


static func pecas(p: Callable) -> Dictionary:
	return {
		"poste_luz_patio": {"nome": "33 Poste de luz externo com cúpula", "cat": CAT, "solido": true,
			"colisoes": [AABB(Vector3(-0.15, 0, -0.15), Vector3(0.3, 5.0, 0.3))],
			"partes": _poste(p),
			"luzes": [{"pos": Vector3(0, 4.35, 0.75), "tipo": "omni", "alcance": 8.0, "energia": 1.8, "cor": LUZ_QUENTE}]},
		"barreira_zebra": {"nome": "34 Barreira de concreto zebrada (1,6 × 0,6 m)", "cat": CAT, "solido": true,
			"partes": _barreira(p)},
		"cacamba_patio": {"nome": "35 Caçamba de entulho (4 × 2 m)", "cat": CAT, "solido": true,
			"partes": _cacamba(p)},
		"portao_arena_patio": {"nome": "36 Portão da Arena com encaixe do módulo (moldura)", "cat": CAT, "solido": true,
			"colisoes": [AABB(Vector3(-2.55, 0, -0.3), Vector3(0.6, 3.6, 0.6)), AABB(Vector3(1.95, 0, -0.3), Vector3(0.6, 3.6, 0.6))],
			"partes": _portao_arena(p)},
		"faixa_ceu": {"nome": "Faixa de céu com cidade e coqueiros (32 × 32 m, olha para +Z)", "cat": CAT, "solido": false,
			"partes": [p.call(Vector3(32.0, 32.0, 0.001), Vector3(0, 15.0, 0), Color.WHITE, {"forma": "quadro", "face": "ceu", "detalhe": true})]},
		"pegada_gato": {"nome": "Pegada lilás do gato (decalque)", "cat": CAT, "solido": false,
			"partes": _pegada(p)},
	}


static func _poste(p: Callable) -> Array:
	return [
		p.call(Vector3(0.5, 0.3, 0.5), Vector3(0, 0.15, 0), CONCRETO, {"forma": "cilindro", "radiais": 10, "aneis": 0}),
		p.call(Vector3(0.14, 4.4, 0.14), Vector3(0, 2.5, 0), S.GRAFITE, {"forma": "cilindro", "radiais": 8, "aneis": 0}),
		p.call(Vector3(0.08, 0.08, 0.9), Vector3(0, 4.62, 0.4), S.GRAFITE),
		p.call(Vector3(0.62, 0.22, 0.62), Vector3(0, 4.55, 0.82), S.AMEIXA, {"forma": "cilindro", "raio_topo": 0.35, "radiais": 12, "aneis": 0}),
		p.call(Vector3(0.3, 0.12, 0.3), Vector3(0, 4.42, 0.82), LUZ_QUENTE, {"forma": "esfera", "emissivo": true}),
		p.call(Vector3(0.2, 0.3, 0.12), Vector3(0, 1.2, 0.1), S.AMEIXA),
	]


## Barreira tipo "new jersey": base larga, topo estreito, faixas zebradas nas duas faces.
static func _barreira(p: Callable) -> Array:
	var a: Array = [
		p.call(Vector3(1.6, 0.35, 0.6), Vector3(0, 0.175, 0), CONCRETO, {"forma": "chanfrado"}),
		p.call(Vector3(1.6, 0.5, 0.3), Vector3(0, 0.6, 0), CONCRETO, {"forma": "chanfrado"}),
	]
	for i in 5:
		var x := -0.64 + i * 0.32
		for z in [0.155, -0.155]:
			a.append(p.call(Vector3(0.16, 0.3, 0.01), Vector3(x, 0.62, z), S.AMARELO if i % 2 == 0 else S.GRAFITE, {"giro": Vector3(0, 0, 25)}))
	return a


static func _cacamba(p: Callable) -> Array:
	var a: Array = [
		p.call(Vector3(3.6, 1.3, 1.8), Vector3(0, 0.8, 0), LARANJA, {"forma": "chanfrado"}),
		p.call(Vector3(3.0, 0.15, 1.5), Vector3(0, 0.08, 0), S.GRAFITE),
		p.call(Vector3(3.7, 0.08, 1.9), Vector3(0, 1.45, 0), LARANJA.darkened(0.15)),
	]
	for x in [-1.2, 0.0, 1.2]:
		for z in [0.92, -0.92]:
			a.append(p.call(Vector3(0.1, 1.2, 0.06), Vector3(x, 0.8, z), LARANJA.darkened(0.2)))
	# entulho por cima
	var restos := [[-1.1, 0.2, S.BEGE, 0.6], [-0.3, -0.3, S.GRAFITE, 0.5], [0.5, 0.25, CONCRETO, 0.7], [1.2, -0.2, S.MADEIRA, 0.45], [0.1, 0.4, S.LILAS, 0.35]]
	for r in restos:
		a.append(p.call(Vector3(r[3], r[3] * 0.6, r[3] * 0.8), Vector3(r[0], 1.5, r[1]), r[2], {"forma": "esfera"}))
	a.append(p.call(Vector3(1.4, 0.06, 0.12), Vector3(-0.2, 1.62, 0.1), S.MADEIRA, {"giro": Vector3(0, 30, 12)}))
	return a


## Moldura do portão da Arena (o vão de 4 m fica entre os pilares). Encaixe do módulo no pilar da
## esquerda: o módulo (meta "modulo_encaixe") só aparece no passo 6; a luz (meta "luz_encaixe")
## vai de vermelha a verde. Missao cuida disso.
static func _portao_arena(p: Callable) -> Array:
	var a: Array = [
		p.call(Vector3(0.6, 3.6, 0.6), Vector3(-2.25, 1.8, 0), S.LILAS_ESC, {"forma": "chanfrado"}),
		p.call(Vector3(0.6, 3.6, 0.6), Vector3(2.25, 1.8, 0), S.LILAS_ESC, {"forma": "chanfrado"}),
		p.call(Vector3(5.1, 0.4, 0.5), Vector3(0, 3.4, 0), S.LILAS_ESC),
		p.call(Vector3(4.6, 0.12, 0.52), Vector3(0, 3.22, 0), S.AMARELO),
		# encaixe na frente do pilar esquerdo
		p.call(Vector3(0.5, 0.6, 0.2), Vector3(-2.25, 1.15, 0.36), S.GRAFITE, {"forma": "chanfrado"}),
		p.call(Vector3(0.36, 0.22, 0.02), Vector3(-2.25, 1.12, 0.465), S.AMEIXA),
		p.call(Vector3(0.12, 0.12, 0.12), Vector3(-2.25, 1.55, 0.42), Color("#E8505B"), {"forma": "esfera", "emissivo": true, "meta": "luz_encaixe"}),
		# o módulo encaixado (aparece no passo 6)
		p.call(Vector3(0.34, 0.2, 0.12), Vector3(-2.25, 1.12, 0.52), S.GRAFITE, {"meta": "modulo_encaixe"}),
		p.call(Vector3(0.35, 0.04, 0.13), Vector3(-2.25, 1.06, 0.52), LARANJA, {"meta": "modulo_encaixe"}),
		p.call(Vector3(0.16, 0.07, 0.01), Vector3(-2.25, 1.14, 0.585), Color("#7FE0B0"), {"emissivo": true, "meta": "modulo_encaixe"}),
	]
	for i in 6:  # zebra na base dos pilares
		for x in [-2.25, 2.25]:
			a.append(p.call(Vector3(0.62, 0.18, 0.62), Vector3(x, 0.09 + i * 0.36, 0), S.AMARELO))
	return a


static func _pegada(p: Callable) -> Array:
	var c := S.LILAS_ESC
	var a: Array = [p.call(Vector3(0.11, 0.006, 0.1), Vector3(0, 0.053, -0.02), c, {"forma": "cilindro", "radiais": 8, "aneis": 0})]
	for d in [[-0.065, 0.06], [-0.022, 0.085], [0.022, 0.085], [0.065, 0.06]]:
		a.append(p.call(Vector3(0.04, 0.006, 0.045), Vector3(d[0], 0.053, d[1]), c, {"forma": "cilindro", "radiais": 6, "aneis": 0}))
	return a
