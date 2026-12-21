extends RefCounted
## Peças do Estúdio do térreo expandido (ordem-implementacao-terreo.txt, modelos 22, 23 e 24 +
## caixa de som). Frente em +Z, chão em y = 0. Paleta curta do Salão (ModelosSalao).
## O Retransmissor (22) substitui o modelo antigo do pack_a_punch (mesmo id, os mapas não mudam).

const S = preload("res://scripts/modelos_salao.gd")
const CAT := "Estúdio"
const LUZ_APAGADA := Color("#4A3F5C")
const VERMELHO := Color("#E8505B")


static func pecas(p: Callable) -> Dictionary:
	return {
		"pack_a_punch": {"nome": "22 Retransmissor (turbina a arma; 3 estados de luz)", "cat": "Jogabilidade",
			"solido": true, "preco_padrao": 5000, "rotulo_padrao": "Retransmissor",
			"partes": _retransmissor(p)},
		"placa_no_ar_estudio": {"nome": "23 Placa NO AR (parede; rótulo = texto)", "cat": CAT, "solido": false,
			"parede": {"fundo": 0.0, "ancora": 2.5},
			"placa": {"x": 0.0, "y": 2.5, "z": 0.075, "tam": 64},
			"partes": [
				p.call(Vector3(0.9, 0.34, 0.06), Vector3(0, 2.5, 0.03), S.AMEIXA),
				p.call(Vector3(0.8, 0.25, 0.02), Vector3(0, 2.5, 0.065), VERMELHO, {"emissivo": true}),
				p.call(Vector3(0.04, 0.12, 0.04), Vector3(-0.3, 2.72, 0.03), S.GRAFITE),
				p.call(Vector3(0.04, 0.12, 0.04), Vector3(0.3, 2.72, 0.03), S.GRAFITE),
			]},
		"gravador_rolo_estudio": {"nome": "24 Gravador de fita de rolo no móvel", "cat": CAT, "solido": true,
			"partes": _gravador(p)},
		"caixa_som_estudio": {"nome": "Caixa de som preta de chão", "cat": CAT, "solido": true,
			"partes": _caixa_som(p)},
	}


## Gabinete alto lilás com o dial grande, visor de frequência, faixa de luz e antena.
## Partes com meta "luz_retransmissor": Perks pinta apagado / âmbar (sintonizando) / menta (pronto).
static func _retransmissor(p: Callable) -> Array:
	var luz := {"emissivo": true, "meta": "luz_retransmissor"}
	var a: Array = [
		p.call(Vector3(1.2, 0.12, 0.7), Vector3(0, 0.06, 0), S.GRAFITE),
		p.call(Vector3(1.2, 1.6, 0.66), Vector3(0, 0.92, 0), S.LILAS_ESC, {"forma": "chanfrado"}),
		p.call(Vector3(1.26, 0.06, 0.72), Vector3(0, 1.75, 0), S.AMEIXA),
		p.call(Vector3(1.0, 1.32, 0.02), Vector3(0, 0.98, 0.335), S.AMEIXA),
		# dial grande com ponteiro
		p.call(Vector3(0.58, 0.03, 0.58), Vector3(-0.17, 1.2, 0.345), S.GRAFITE, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 20, "aneis": 0}),
		p.call(Vector3(0.5, 0.04, 0.5), Vector3(-0.17, 1.2, 0.36), S.CREME, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 20, "aneis": 0}),
		p.call(Vector3(0.02, 0.21, 0.01), Vector3(-0.13, 1.26, 0.385), VERMELHO, {"giro": Vector3(0, 0, -35)}),
		p.call(Vector3(0.07, 0.03, 0.07), Vector3(-0.17, 1.2, 0.385), S.GRAFITE, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 8, "aneis": 0}),
		# visor da frequência e a faixa de estado
		p.call(Vector3(0.34, 0.14, 0.02), Vector3(0.28, 1.36, 0.35), luz_cor(), luz),
		p.call(Vector3(0.92, 0.06, 0.02), Vector3(0, 1.62, 0.35), luz_cor(), luz),
		# botões de sintonia
		p.call(Vector3(0.09, 0.05, 0.09), Vector3(0.2, 1.12, 0.36), S.CREME, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 10, "aneis": 0}),
		p.call(Vector3(0.09, 0.05, 0.09), Vector3(0.36, 1.12, 0.36), S.CREME, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 10, "aneis": 0}),
		# fenda onde a arma entra e a grade do alto-falante
		p.call(Vector3(0.7, 0.1, 0.03), Vector3(0, 0.86, 0.35), S.GRAFITE),
	]
	for i in 5:
		a.append(p.call(Vector3(0.74, 0.028, 0.02), Vector3(0, 0.38 + i * 0.075, 0.35), S.GRAFITE))
	# antena telescópica com a ponta acesa e a parabólica pequena
	a.append(p.call(Vector3(0.07, 0.36, 0.07), Vector3(0.52, 1.96, -0.12), S.CREME, {"forma": "cilindro", "radiais": 8, "aneis": 0}))
	a.append(p.call(Vector3(0.035, 0.42, 0.035), Vector3(0.52, 2.33, -0.12), S.BRANCO, {"forma": "cilindro", "radiais": 6, "aneis": 0}))
	a.append(p.call(Vector3(0.1, 0.1, 0.1), Vector3(0.52, 2.56, -0.12), luz_cor(), {"forma": "esfera", "emissivo": true, "meta": "luz_retransmissor"}))
	a.append(p.call(Vector3(0.06, 0.18, 0.06), Vector3(-0.3, 1.87, -0.1), S.GRAFITE, {"forma": "cilindro", "radiais": 6, "aneis": 0}))
	a.append(p.call(Vector3(0.5, 0.1, 0.5), Vector3(-0.3, 2.02, -0.06), S.CREME, {"forma": "cilindro", "raio_topo": 1.0, "radiais": 12, "aneis": 0, "giro": Vector3(-30, 0, 0)}))
	return a


static func luz_cor() -> Color:
	return LUZ_APAGADA


static func _gravador(p: Callable) -> Array:
	var a: Array = [
		p.call(Vector3(0.75, 0.72, 0.48), Vector3(0, 0.36, 0), S.AMEIXA, {"forma": "chanfrado"}),
		p.call(Vector3(0.66, 0.62, 0.2), Vector3(0, 1.04, -0.08), S.GRAFITE, {"forma": "chanfrado"}),
		p.call(Vector3(0.6, 0.18, 0.02), Vector3(0, 0.83, 0.025), S.CREME),
		p.call(Vector3(0.12, 0.05, 0.01), Vector3(0.18, 0.86, 0.037), S.AMARELO, {"emissivo": true}),
	]
	for lado in [-1, 1]:
		a.append(p.call(Vector3(0.26, 0.025, 0.26), Vector3(lado * 0.15, 1.16, 0.035), S.CREME, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 16, "aneis": 0}))
		a.append(p.call(Vector3(0.15, 0.03, 0.15), Vector3(lado * 0.15, 1.16, 0.045), S.CARAMELO, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 12, "aneis": 0}))
		a.append(p.call(Vector3(0.05, 0.035, 0.05), Vector3(lado * 0.15, 1.16, 0.06), S.GRAFITE, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 6, "aneis": 0}))
	a.append(p.call(Vector3(0.3, 0.012, 0.01), Vector3(0, 1.075, 0.05), S.CARAMELO))  # fita entre os rolos
	for i in 4:
		a.append(p.call(Vector3(0.05, 0.03, 0.02), Vector3(-0.2 + i * 0.09, 0.8, 0.04), S.GRAFITE))
	return a


static func _caixa_som(p: Callable) -> Array:
	return [
		p.call(Vector3(0.46, 0.74, 0.4), Vector3(0, 0.37, 0), S.GRAFITE, {"forma": "chanfrado"}),
		p.call(Vector3(0.3, 0.03, 0.3), Vector3(0, 0.26, 0.205), S.AMEIXA, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 14, "aneis": 0}),
		p.call(Vector3(0.14, 0.035, 0.14), Vector3(0, 0.26, 0.215), S.CREME, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 10, "aneis": 0}),
		p.call(Vector3(0.14, 0.03, 0.14), Vector3(0, 0.56, 0.205), S.AMEIXA, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 10, "aneis": 0}),
		p.call(Vector3(0.06, 0.035, 0.06), Vector3(0, 0.56, 0.215), S.CREME, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 8, "aneis": 0}),
	]
