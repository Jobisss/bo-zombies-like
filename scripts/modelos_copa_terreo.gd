extends RefCounted
## Peças da Copa do térreo expandido (ordem-implementacao-terreo.txt, modelos 19, 20 e 21 + a
## máquina do Café Coado e a luminária pendente curta). Frente em +Z, chão em y = 0.
## Mesma paleta curta do Salão (ModelosSalao): poucas cores = poucos desenhos na GT 710.

const S = preload("res://scripts/modelos_salao.gd")
const CAT := "Copa"
const VERMELHO := Color("#E8505B")
const VERDE := Color("#6FE08A")
const COR_CAFE := Color("#C98B5A")  # mesma cor do adesivo do Café Coado no HUD (Perks.LISTA)


static func pecas(p: Callable) -> Dictionary:
	return {
		"maquina_cafe_copa": {"nome": "Máquina do Café Coado (vantagem; rótulo = vantagem)", "cat": "Jogabilidade",
			"solido": true, "preco_padrao": 2000, "rotulo_padrao": "Café Coado",
			"placa": {"x": 0.0, "y": 1.74, "z": 0.3, "tam": 30},
			"partes": _maquina_cafe(p)},
		"geladeira_copa": {"nome": "19 Geladeira duas portas com ímãs", "cat": CAT, "solido": true,
			"partes": _geladeira(p)},
		"mesa_redonda_copa": {"nome": "20 Mesa redonda da copa", "cat": CAT, "solido": true,
			"partes": _mesa_redonda(p)},
		"cadeira_plastico_copa": {"nome": "20 Cadeira de plástico (variantes de cor)", "cat": CAT, "solido": true,
			"variantes": [{"nome": "Amarela", "cor": S.AMARELO}, {"nome": "Menta", "cor": S.MENTA},
				{"nome": "Rosa", "cor": S.ROSA}, {"nome": "Lilás", "cor": S.LILAS}],
			"partes": _cadeira(p)},
		"armario_fusivel_copa": {"nome": "21 Armário do fusível (parede; a porta abre)", "cat": CAT, "solido": false,
			"parede": {"fundo": 0.0, "ancora": 1.35}, "dobradica": Vector3(-0.3, 0, 0.13),
			"partes": _armario_fusivel(p)},
		"pendente_copa": {"nome": "Luminária pendente curta (copa)", "cat": "Iluminação", "solido": false, "no_teto": true,
			"partes": [
				p.call(Vector3(0.012, 0.75, 0.012), Vector3(0, 2.425, 0), S.GRAFITE, {"forma": "cilindro", "radiais": 4, "aneis": 0}),
				p.call(Vector3(0.42, 0.2, 0.42), Vector3(0, 1.97, 0), S.AMARELO, {"forma": "cilindro", "raio_topo": 0.3, "radiais": 12, "aneis": 0}),
				p.call(Vector3(0.15, 0.1, 0.15), Vector3(0, 1.85, 0), Color("#FFF1D0"), {"forma": "esfera", "emissivo": true}),
			],
			"luzes": [{"pos": Vector3(0, 1.78, 0), "tipo": "omni", "alcance": 4.5, "energia": 1.5, "cor": Color("#FFD9A0")}]},
	}


## Máquina grande de café: móvel escuro embaixo, corpo caramelo, nicho da xícara, moedor em cima,
## placa com o nome e a luz de estado (vermelha = desligada, verde = pronta; Perks troca a cor).
static func _maquina_cafe(p: Callable) -> Array:
	var a: Array = [
		p.call(Vector3(0.95, 0.9, 0.62), Vector3(0, 0.45, 0), S.AMEIXA, {"forma": "chanfrado"}),
		p.call(Vector3(0.9, 1.05, 0.56), Vector3(0, 1.43, -0.02), S.CARAMELO, {"forma": "chanfrado"}),
		p.call(Vector3(0.96, 0.06, 0.6), Vector3(0, 1.98, -0.02), S.AMEIXA),
		# nicho da xícara, bandeja e bico
		p.call(Vector3(0.44, 0.42, 0.02), Vector3(0, 1.14, 0.265), S.GRAFITE),
		p.call(Vector3(0.46, 0.03, 0.16), Vector3(0, 0.93, 0.33), S.GRAFITE),
		p.call(Vector3(0.06, 0.08, 0.06), Vector3(0, 1.31, 0.3), S.BRANCO, {"forma": "cilindro", "radiais": 8, "aneis": 0}),
		p.call(Vector3(0.11, 0.12, 0.11), Vector3(0, 1.01, 0.33), S.BRANCO, {"forma": "cilindro", "radiais": 10, "aneis": 0}),
		# placa do nome (o rótulo é escrito nela) e o adesivo redondo do HUD
		p.call(Vector3(0.78, 0.24, 0.03), Vector3(0, 1.74, 0.27), S.AMEIXA),
		p.call(Vector3(0.2, 0.03, 0.2), Vector3(-0.31, 1.47, 0.27), COR_CAFE, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 12, "aneis": 0}),
		p.call(Vector3(0.12, 0.035, 0.12), Vector3(-0.31, 1.47, 0.275), S.CREME, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 10, "aneis": 0}),
		# luz de estado (meta "lampada_cafe")
		p.call(Vector3(0.15, 0.15, 0.15), Vector3(0.31, 1.47, 0.28), VERMELHO, {"forma": "esfera", "emissivo": true, "meta": "lampada_cafe"}),
		# giroflex em cima: dá para ver de longe se a máquina está pronta
		p.call(Vector3(0.14, 0.05, 0.14), Vector3(-0.22, 2.035, 0.05), S.GRAFITE, {"forma": "cilindro", "radiais": 8, "aneis": 0}),
		p.call(Vector3(0.18, 0.16, 0.18), Vector3(-0.22, 2.12, 0.05), VERMELHO, {"forma": "esfera", "emissivo": true, "meta": "lampada_cafe"}),
		# botões
		p.call(Vector3(0.06, 0.04, 0.02), Vector3(0.26, 1.18, 0.27), S.CREME),
		p.call(Vector3(0.06, 0.04, 0.02), Vector3(0.26, 1.1, 0.27), S.CREME),
		p.call(Vector3(0.06, 0.04, 0.02), Vector3(-0.26, 1.18, 0.27), S.CREME),
		# moedor em cima com os grãos
		p.call(Vector3(0.26, 0.3, 0.26), Vector3(0.18, 2.16, -0.05), S.CREME, {"forma": "cilindro", "raio_topo": 1.25, "radiais": 10, "aneis": 0}),
		p.call(Vector3(0.3, 0.04, 0.3), Vector3(0.18, 2.33, -0.05), S.AMEIXA, {"forma": "cilindro", "radiais": 10, "aneis": 0}),
		# portinhas do móvel
		p.call(Vector3(0.02, 0.7, 0.01), Vector3(0, 0.45, 0.315), S.GRAFITE),
		p.call(Vector3(0.03, 0.14, 0.03), Vector3(-0.08, 0.6, 0.325), S.CREME),
		p.call(Vector3(0.03, 0.14, 0.03), Vector3(0.08, 0.6, 0.325), S.CREME),
	]
	return a


## Geladeira oca: as portas (metas "porta_baixo" e "porta_cima") abrem com tiro ou com o E
## (reacoes.gd) e mostram o fundo aceso com as prateleiras e a comida.
static func _geladeira(p: Callable) -> Array:
	var dentro := Color("#DDF6FF")
	var a: Array = [
		p.call(Vector3(0.76, 0.08, 0.6), Vector3(0, 0.04, -0.02), S.GRAFITE),
		p.call(Vector3(0.8, 1.9, 0.05), Vector3(0, 1.0, -0.315), S.CREME),
		p.call(Vector3(0.05, 1.9, 0.6), Vector3(-0.375, 1.0, -0.02), S.CREME),
		p.call(Vector3(0.05, 1.9, 0.6), Vector3(0.375, 1.0, -0.02), S.CREME),
		p.call(Vector3(0.8, 0.06, 0.62), Vector3(0, 1.92, -0.01), S.CREME),
		p.call(Vector3(0.8, 0.06, 0.62), Vector3(0, 0.08, -0.01), S.CREME),
		p.call(Vector3(0.74, 0.06, 0.6), Vector3(0, 1.38, -0.02), S.CREME),
		p.call(Vector3(0.7, 1.76, 0.01), Vector3(0, 1.0, -0.283), dentro, {"emissivo": true}),
	]
	for y in [0.5, 0.92]:
		a.append(p.call(Vector3(0.7, 0.02, 0.5), Vector3(0, y, -0.03), S.BRANCO))
	# comida: leite, latas, pote, melancia e o gelo em cima
	for item in [[-0.22, 0.62, 0.1, 0.22, S.BRANCO], [-0.08, 0.59, 0.09, 0.15, S.ROSA], [0.03, 0.59, 0.09, 0.15, S.MENTA],
			[0.2, 0.6, 0.2, 0.17, S.LILAS], [-0.18, 1.02, 0.2, 0.17, S.AMARELO], [0.1, 1.0, 0.09, 0.13, S.AZUL],
			[0.22, 1.0, 0.09, 0.13, S.AZUL], [-0.12, 0.24, 0.28, 0.24, S.SALVIA], [0.18, 0.2, 0.18, 0.16, S.CARAMELO], [0.0, 1.5, 0.4, 0.16, S.AZUL]]:
		a.append(p.call(Vector3(item[2], item[3], 0.12), Vector3(item[0], item[1], 0.02), item[4], {"detalhe": true}))
	var baixo := {"meta": "porta_baixo"}
	var cima := {"meta": "porta_cima"}
	a.append(p.call(Vector3(0.8, 1.28, 0.06), Vector3(0, 0.73, 0.32), S.CREME, baixo.merged({"forma": "chanfrado"})))
	a.append(p.call(Vector3(0.8, 0.54, 0.06), Vector3(0, 1.67, 0.32), S.CREME, cima.merged({"forma": "chanfrado"})))
	a.append(p.call(Vector3(0.035, 0.32, 0.05), Vector3(0.3, 1.6, 0.37), S.GRAFITE, cima))
	a.append(p.call(Vector3(0.035, 0.55, 0.05), Vector3(0.3, 1.04, 0.37), S.GRAFITE, baixo))
	# ímãs coloridos e um bilhete
	var imas := [[-0.2, 1.62, S.ROSA], [-0.05, 1.7, S.MENTA], [-0.22, 1.12, S.AMARELO], [0.05, 0.95, S.AZUL], [-0.12, 0.8, S.LILAS]]
	for im in imas:
		a.append(p.call(Vector3(0.07, 0.02, 0.07), Vector3(im[0], im[1], 0.36), im[2],
			(cima if im[1] > 1.4 else baixo).merged({"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 8, "aneis": 0})))
	a.append(p.call(Vector3(0.16, 0.2, 0.005), Vector3(-0.1, 1.04, 0.353), S.BRANCO, baixo.merged({"giro": Vector3(0, 0, 6)})))
	return a


static func _mesa_redonda(p: Callable) -> Array:
	return [
		p.call(Vector3(1.1, 0.04, 1.1), Vector3(0, 0.74, 0), S.CREME, {"forma": "cilindro", "radiais": 20, "aneis": 0}),
		p.call(Vector3(1.12, 0.03, 1.12), Vector3(0, 0.71, 0), S.MADEIRA, {"forma": "cilindro", "radiais": 20, "aneis": 0}),
		p.call(Vector3(0.09, 0.7, 0.09), Vector3(0, 0.36, 0), S.GRAFITE, {"forma": "cilindro", "radiais": 8, "aneis": 0}),
		p.call(Vector3(0.55, 0.03, 0.55), Vector3(0, 0.015, 0), S.GRAFITE, {"forma": "cilindro", "radiais": 12, "aneis": 0}),
		# duas canecas e o pote de açúcar
		p.call(Vector3(0.08, 0.09, 0.08), Vector3(0.22, 0.805, 0.12), S.ROSA, {"forma": "cilindro", "radiais": 8, "aneis": 0}),
		p.call(Vector3(0.08, 0.09, 0.08), Vector3(-0.18, 0.805, -0.2), S.MENTA, {"forma": "cilindro", "radiais": 8, "aneis": 0}),
		p.call(Vector3(0.12, 0.1, 0.12), Vector3(0, 0.81, 0), S.BRANCO, {"forma": "cilindro", "raio_topo": 0.85, "radiais": 10, "aneis": 0}),
	]


## Cadeira de plástico empilhável: assento e encosto da cor da variante, pés finos.
static func _cadeira(p: Callable) -> Array:
	var a: Array = [
		p.call(Vector3(0.44, 0.05, 0.42), Vector3(0, 0.45, 0.02), S.AMARELO, {"forma": "tampo_chanfrado", "var": true}),
		p.call(Vector3(0.44, 0.34, 0.04), Vector3(0, 0.74, -0.2), S.AMARELO, {"giro": Vector3(-10, 0, 0), "var": true}),
		p.call(Vector3(0.36, 0.06, 0.05), Vector3(0, 0.66, -0.19), S.GRAFITE, {"giro": Vector3(-10, 0, 0)}),
	]
	for x in [-0.19, 0.19]:
		for z in [-0.17, 0.2]:
			a.append(p.call(Vector3(0.035, 0.44, 0.035), Vector3(x, 0.215, z), S.GRAFITE, {"forma": "cilindro", "radiais": 6, "aneis": 0}))
	return a


## Armário do fusível na parede (fundo em z = 0): caixa lilás, porta com raio amarelo que abre
## (partes com meta "porta_abre" giram na dobradiça) e os fusíveis por dentro.
static func _armario_fusivel(p: Callable) -> Array:
	var porta := {"meta": "porta_abre"}
	var a: Array = [
		p.call(Vector3(0.64, 0.74, 0.22), Vector3(0, 1.35, 0.11), S.LILAS_ESC),
		p.call(Vector3(0.56, 0.66, 0.01), Vector3(0, 1.35, 0.222), S.GRAFITE),  # fundo de dentro
	]
	for i in 3:
		a.append(p.call(Vector3(0.06, 0.16, 0.06), Vector3(-0.15 + i * 0.15, 1.45, 0.24), S.BRANCO if i != 1 else S.AMARELO,
			{"forma": "cilindro", "radiais": 6, "aneis": 0}))
	a.append(p.call(Vector3(0.44, 0.06, 0.04), Vector3(0, 1.17, 0.24), S.CREME))
	a.append(p.call(Vector3(0.6, 0.7, 0.03), Vector3(0, 1.35, 0.245), S.LILAS, porta))
	a.append(p.call(Vector3(0.2, 0.2, 0.01), Vector3(0, 1.42, 0.263), S.AMARELO, porta.merged({"giro": Vector3(0, 0, 45)})))
	a.append(p.call(Vector3(0.05, 0.13, 0.012), Vector3(0, 1.42, 0.27), S.GRAFITE, porta.merged({"giro": Vector3(0, 0, -20)})))
	a.append(p.call(Vector3(0.03, 0.12, 0.04), Vector3(0.24, 1.33, 0.27), S.CREME, porta))
	return a
