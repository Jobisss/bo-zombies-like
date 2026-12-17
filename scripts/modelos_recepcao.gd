extends RefCounted
## Peças da Recepção do térreo (ordem-implementacao-terreo.txt, modelos 17 e 18 + letreiro e
## faixa de tapete). Frente em +Z, chão em y = 0. Mesma paleta curta do Salão (ModelosSalao).

const S = preload("res://scripts/modelos_salao.gd")
const CAT := "Recepção"
const AZUL_PAREDE := Color("#5E86C2")


static func pecas(p: Callable) -> Dictionary:
	return {
		"balcao_curvo_recepcao": {"nome": "17 Balcão de recepção curvo (5 × 1,2 m)", "cat": CAT, "solido": true,
			"partes": _balcao(p)},
		"livro_registro_recepcao": {"nome": "18 Livro de registro do plantão (aberto)", "cat": CAT, "solido": false,
			"partes": [
				p.call(Vector3(0.46, 0.02, 0.32), Vector3(0, 0.01, 0), S.AMEIXA, {"forma": "tampo_chanfrado"}),
				p.call(Vector3(0.44, 0.3, 0.001), Vector3(0, 0.0215, 0), Color.WHITE, {"forma": "quadro", "face": "registro", "giro": Vector3(-90, 0, 0)}),
				p.call(Vector3(0.012, 0.012, 0.18), Vector3(0.12, 0.028, 0.02), S.GRAFITE, {"giro": Vector3(0, 25, 0)}),
			]},
		"letreiro_recepcao": {"nome": "Letreiro de parede (rótulo = nome)", "cat": CAT, "solido": false,
			"parede": {"fundo": -0.03, "ancora": 2.25},
			"placa": {"x": 0.35, "y": 2.27, "z": 0.06, "tam": 60},
			"partes": _letreiro(p)},
		"tapete_faixa_recepcao": {"nome": "Faixa de tapete (1 × 1 m, estique; fica sobre o piso)", "cat": CAT, "solido": false,
			"partes": [
				p.call(Vector3(1.0, 0.012, 1.0), Vector3(0, 0.056, 0), S.AMEIXA),
				p.call(Vector3(0.84, 0.004, 1.0), Vector3(0, 0.064, 0), S.LILAS_ESC),
			]},
	}


## Arco de 5 trechos, convexo para a frente (+Z): painel lilás na frente, faixa azul, peitoril creme
## em cima e a mesa de trabalho mais baixa atrás (onde ficam os monitores do plantão).
static func _balcao(p: Callable) -> Array:
	var partes: Array = []
	var raio := 4.0
	for k in 5:
		var a := deg_to_rad(-30.0 + k * 15.0)
		var giro := Vector3(0, rad_to_deg(a), 0)
		var fora := Vector3(sin(a), 0, cos(a))
		var c := fora * raio - Vector3(0, 0, raio)
		partes.append(p.call(Vector3(1.08, 1.02, 0.07), c + Vector3(0, 0.53, 0), S.LILAS, {"giro": giro}))
		partes.append(p.call(Vector3(1.1, 0.08, 0.02), c + fora * 0.045 + Vector3(0, 0.82, 0), AZUL_PAREDE, {"giro": giro}))
		partes.append(p.call(Vector3(1.04, 0.07, 0.03), c + fora * 0.04 + Vector3(0, 0.035, 0), S.AMEIXA, {"giro": giro}))
		partes.append(p.call(Vector3(1.12, 0.045, 0.34), c - fora * 0.12 + Vector3(0, 1.06, 0), S.CREME, {"giro": giro}))
		partes.append(p.call(Vector3(1.04, 0.04, 0.62), c - fora * 0.5 + Vector3(0, 0.75, 0), S.CREME, {"giro": giro}))
	# laterais (fecham as pontas do arco)
	for lado in [-1.0, 1.0]:
		var a := deg_to_rad(lado * 37.5)
		var fora := Vector3(sin(a), 0, cos(a))
		var c := fora * (raio - 0.4) - Vector3(0, 0, raio)
		partes.append(p.call(Vector3(0.06, 1.04, 0.86), c + Vector3(0, 0.52, 0), S.LILAS_ESC, {"giro": Vector3(0, rad_to_deg(a), 0)}))
	return partes


## Placa larga azul com o logo inventado (anel com uma onda) à esquerda; o nome vem do rótulo.
static func _letreiro(p: Callable) -> Array:
	var y := 2.25
	return [
		p.call(Vector3(3.4, 0.9, 0.06), Vector3(0, y, 0), S.AMEIXA, {"forma": "chanfrado"}),
		p.call(Vector3(3.3, 0.8, 0.02), Vector3(0, y, 0.035), AZUL_PAREDE),
		p.call(Vector3(0.62, 0.04, 0.62), Vector3(-1.25, y + 0.02, 0.06), S.CREME, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 16, "aneis": 0}),
		p.call(Vector3(0.48, 0.05, 0.48), Vector3(-1.25, y + 0.02, 0.065), AZUL_PAREDE, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 16, "aneis": 0}),
		p.call(Vector3(0.14, 0.05, 0.02), Vector3(-1.38, y + 0.0, 0.095), S.MENTA, {"emissivo": true, "giro": Vector3(0, 0, 35)}),
		p.call(Vector3(0.14, 0.05, 0.02), Vector3(-1.25, y + 0.04, 0.095), S.MENTA, {"emissivo": true, "giro": Vector3(0, 0, -35)}),
		p.call(Vector3(0.14, 0.05, 0.02), Vector3(-1.12, y + 0.0, 0.095), S.MENTA, {"emissivo": true, "giro": Vector3(0, 0, 35)}),
		p.call(Vector3(2.2, 0.03, 0.01), Vector3(0.35, y - 0.22, 0.05), S.AMARELO),
	]
