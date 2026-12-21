extends RefCounted
## Móveis do Salão de Estações (lista-modelos-salao.txt do Jobiss, modelos 01 a 16 e o kit 13).
## Frente em +Z, chão em y = 0, origem no centro. Paleta curta e repetida em todos (cada cor vira
## um material, e cada material vira um desenho por lote: menos cores = menos desenhos na GT 710).

const PESSEGO := Color("#F2C49B")
const AMEIXA := Color("#6E4A6B")
const CREME := Color("#F6EBDD")
const LILAS := Color("#B9A0D6")
const LILAS_ESC := Color("#8E6FB0")
const MENTA := Color("#A8DCC8")
const CARAMELO := Color("#D49A5E")
const SALVIA := Color("#9DBFA4")
const BEGE := Color("#E3D3B5")
const MADEIRA := Color("#E0B98A")
const GRAFITE := Color("#423749")
const BRANCO := Color("#F7F3EC")
const AMARELO := Color("#F7D154")
const ROSA := Color("#E8A0A8")
const AZUL := Color("#8FB8E8")

const ALT_MESA := 0.75
const CAT := "Salão"


static func pecas(p: Callable) -> Dictionary:
	var d := {
		# colisão em L (2 caixas): uma caixa só cobria o canto vazio e não deixava chegar no posto do SOS
		"mesa_l_salao": _peca("01 Mesa em L (Plantão / Operações)", _mesa_l(p), true).merged({"colisoes": [
			AABB(Vector3(-1.5, 0, -0.4), Vector3(3.0, ALT_MESA + 0.28, 0.8)),
			AABB(Vector3(0.7, 0, 0.4), Vector3(0.8, ALT_MESA, 1.2))]}),
		"sofa_salao": _peca("02 Sofá de três lugares", _sofa(p), true),
		"mesa_centro_salao": _peca("03 Mesa de centro redonda", _mesa_centro(p), true),
		"cabideiro_salao": _peca("04 Cabideiro", _cabideiro(p), true),
		"arquivo_baixo_salao": _peca("05 Arquivo / gaveteiro baixo", _arquivo(p), true),
		"impressora_salao": _peca("06 Impressora multifuncional", _impressora(p), true),
		"bancada_curva_salao": _peca("07 Bancada curva (3 postos)", _bancada_curva(p), true),
		"mesa_oval_salao": _peca("08 Mesa oval de reunião", _mesa_oval(p), true),
		"quadro_branco_salao": _peca_parede("09 Quadro branco de parede", _painel(p, false)),
		"mural_turnos_salao": _peca_parede("09 Mural de turnos (variante)", _painel(p, true)),
		"bancada_alta_salao": _peca("10 Bancada alta de projetos", _bancada_alta(p), true),
		"banqueta_salao": _peca("11 Banqueta", _banqueta(p), true),
		"expositor_salao": _peca("12 Expositor baixo", _expositor(p), true),
		"armario_alto_salao": _peca("14 Armário alto fechado", _armario_alto(p), true),
		"carrinho_salao": _peca("15 Carrinho utilitário", _carrinho(p), true),
		"modem_salao": _peca("16 Modem antigo", _modem(p, BEGE)),
		"modem_lilas_salao": _peca("16 Modem antigo (lilás)", _modem(p, LILAS)),
		# 13 kit de miudezas
		"caneca_salao": _peca("13 Caneca", _caneca(p)),
		"revista_salao": _peca("13 Revista fechada", [
			p.call(Vector3(0.21, 0.012, 0.28), Vector3(0, 0.006, 0), AZUL),
			p.call(Vector3(0.16, 0.002, 0.08), Vector3(0, 0.013, -0.07), AMARELO)]),
		"bandeja_papel_salao": _peca("13 Bandeja com papel", [
			p.call(Vector3(0.34, 0.03, 0.26), Vector3(0, 0.015, 0), AMEIXA),
			p.call(Vector3(0.3, 0.04, 0.22), Vector3(0, 0.05, 0), BRANCO)]),
		"caixa_suprimentos_salao": _peca("13 Caixa de suprimentos", [
			p.call(Vector3(0.4, 0.26, 0.3), Vector3(0, 0.13, 0), BEGE, {"forma": "chanfrado"}),
			p.call(Vector3(0.24, 0.08, 0.005), Vector3(0, 0.17, 0.152), AMEIXA)]),
		"bloco_salao": _peca("13 Bloco de notas", [
			p.call(Vector3(0.15, 0.015, 0.21), Vector3(0, 0.0075, 0), AMARELO),
			p.call(Vector3(0.012, 0.012, 0.16), Vector3(0.09, 0.006, 0), GRAFITE, {"giro": Vector3(0, 10, 0)})]),
		"amostras_salao": _peca("13 Amostras de materiais", [
			p.call(Vector3(0.14, 0.02, 0.14), Vector3(-0.17, 0.01, 0), LILAS),
			p.call(Vector3(0.14, 0.03, 0.14), Vector3(0, 0.015, 0.02), MENTA),
			p.call(Vector3(0.14, 0.025, 0.14), Vector3(0.17, 0.0125, -0.01), CARAMELO)]),
		"ficha_salao": _peca("13 Ficha de projeto", [
			p.call(Vector3(0.22, 0.004, 0.3), Vector3(0, 0.002, 0), BRANCO, {"giro": Vector3(0, -8, 0)}),
			p.call(Vector3(0.14, 0.002, 0.02), Vector3(0, 0.005, -0.09), LILAS_ESC, {"giro": Vector3(0, -8, 0)})]),
		"prototipo_salao": _peca("13 Carcaça de protótipo", [
			p.call(Vector3(0.36, 0.16, 0.26), Vector3(0, 0.08, 0), LILAS, {"forma": "chanfrado"}),
			p.call(Vector3(0.16, 0.07, 0.005), Vector3(-0.05, 0.09, 0.131), MENTA, {"emissivo": true}),
			p.call(Vector3(0.04, 0.04, 0.01), Vector3(0.11, 0.09, 0.132), AMARELO)]),
		"caixa_carrinho_salao": _peca("13 Caixa do carrinho", [
			p.call(Vector3(0.36, 0.2, 0.3), Vector3(0, 0.1, 0), CARAMELO, {"forma": "chanfrado"})]),
		"caixa_carrinho_menta_salao": _peca("13 Caixa do carrinho (menta)", [
			p.call(Vector3(0.36, 0.2, 0.3), Vector3(0, 0.1, 0), MENTA, {"forma": "chanfrado"})]),
		# acessos do Salão
		"placa_saida_salao": {"nome": "Placa de saída (rótulo = destino)", "cat": CAT, "solido": false,
			"parede": {"fundo": -0.03, "ancora": 2.3},
			"placa": {"y": 2.3, "z": 0.04, "tam": 56},
			"partes": [
				p.call(Vector3(1.3, 0.38, 0.05), Vector3(0, 2.3, 0), AMEIXA, {"forma": "chanfrado"}),
				p.call(Vector3(1.2, 0.29, 0.01), Vector3(0, 2.3, 0.03), LILAS_ESC),
			]},
		"lampada_porta_salao": {"nome": "Luz da porta (âmbar > ciano ao abrir)", "cat": CAT, "solido": false,
			"parede": {"fundo": -0.03, "ancora": 3.15}, "luz_porta": true,
			"partes": [
				p.call(Vector3(0.62, 0.06, 0.08), Vector3(0, 3.15, 0), GRAFITE),
				p.call(Vector3(0.56, 0.05, 0.07), Vector3(0, 3.15, 0.03), Color("#FFB347"), {"emissivo": true}),
			]},
	}
	return d


static func _peca(nome: String, partes: Array, solido: bool = false) -> Dictionary:
	return {"nome": nome, "cat": CAT, "solido": solido, "partes": partes}


static func _peca_parede(nome: String, partes: Array) -> Dictionary:
	return {"nome": nome, "cat": CAT, "solido": false, "parede": {"fundo": -0.03, "ancora": 1.5}, "partes": partes}


## Painel de lado (perna de mesa): placa fina até o tampo.
static func _painel_perna(p: Callable, x: float, z: float, prof: float, alt: float = ALT_MESA) -> Dictionary:
	return p.call(Vector3(0.05, alt - 0.04, prof), Vector3(x, (alt - 0.04) * 0.5, z), AMEIXA)


# 01 ---------------------------------------------------------------- mesa em L
static func _mesa_l(p: Callable) -> Array:
	var y := ALT_MESA - 0.02
	return [
		p.call(Vector3(3.0, 0.04, 0.8), Vector3(0, y, 0), PESSEGO, {"forma": "tampo_chanfrado"}),
		p.call(Vector3(0.8, 0.04, 1.2), Vector3(1.1, y, 1.0), PESSEGO, {"forma": "tampo_chanfrado"}),
		_painel_perna(p, -1.45, 0, 0.7),
		_painel_perna(p, 1.1, 1.55, 0.05).merged({"tam": Vector3(0.7, ALT_MESA - 0.04, 0.05)}, true),
		p.call(Vector3(2.4, 0.42, 0.03), Vector3(-0.2, 0.45, -0.36), AMEIXA),  # painel de fundo
		p.call(Vector3(0.45, 0.6, 0.6), Vector3(1.1, 0.3, 0.75), LILAS_ESC, {"forma": "chanfrado"}),  # gaveteiro
		p.call(Vector3(0.36, 0.012, 0.012), Vector3(1.1, 0.48, 1.055), AMARELO),
		p.call(Vector3(0.36, 0.012, 0.012), Vector3(1.1, 0.25, 1.055), AMARELO),
		p.call(Vector3(2.9, 0.28, 0.04), Vector3(0, ALT_MESA + 0.14, -0.38), LILAS_ESC, {"forma": "chanfrado"}),  # divisória baixa
	]


# 02 ---------------------------------------------------------------- sofá
static func _sofa(p: Callable) -> Array:
	var partes := [
		p.call(Vector3(2.2, 0.26, 0.8), Vector3(0, 0.2, 0), LILAS_ESC, {"forma": "chanfrado"}),
		p.call(Vector3(2.2, 0.5, 0.22), Vector3(0, 0.6, -0.3), LILAS, {"forma": "encosto", "giro": Vector3(-8, 0, 0)}),
	]
	for k in 3:
		partes.append(p.call(Vector3(0.7, 0.14, 0.62), Vector3(-0.72 + k * 0.72, 0.4, 0.06), LILAS, {"forma": "tampo_chanfrado"}))
	for lado in [-1, 1]:
		partes.append(p.call(Vector3(0.18, 0.5, 0.82), Vector3(lado * 1.16, 0.33, 0), LILAS_ESC, {"forma": "chanfrado"}))
		partes.append(p.call(Vector3(0.22, 0.1, 0.84), Vector3(lado * 1.16, 0.6, 0), LILAS, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 10}))
		for fz in [-0.3, 0.3]:
			partes.append(p.call(Vector3(0.07, 0.08, 0.07), Vector3(lado * 1.1, 0.04, fz), AMEIXA, {"forma": "cilindro", "radiais": 6, "aneis": 0}))
	return partes


# 03 ---------------------------------------------------------------- mesa de centro
static func _mesa_centro(p: Callable) -> Array:
	return [
		p.call(Vector3(0.8, 0.05, 0.8), Vector3(0, 0.42, 0), MADEIRA, {"forma": "cilindro", "radiais": 16, "aneis": 0}),
		p.call(Vector3(0.1, 0.38, 0.1), Vector3(0, 0.2, 0), AMEIXA, {"forma": "cilindro", "radiais": 8, "aneis": 0}),
		p.call(Vector3(0.44, 0.03, 0.44), Vector3(0, 0.015, 0), AMEIXA, {"forma": "cilindro", "radiais": 12, "aneis": 0}),
	]


# 04 ---------------------------------------------------------------- cabideiro
static func _cabideiro(p: Callable) -> Array:
	var partes := [
		p.call(Vector3(0.05, 1.75, 0.05), Vector3(0, 0.875, 0), CREME, {"forma": "cilindro", "radiais": 8, "aneis": 0}),
		p.call(Vector3(0.42, 0.04, 0.42), Vector3(0, 0.02, 0), CREME, {"forma": "cilindro", "radiais": 12, "aneis": 0}),
		p.call(Vector3(0.09, 0.09, 0.09), Vector3(0, 1.79, 0), CREME, {"forma": "esfera"}),
	]
	for k in 3:
		var a := k * TAU / 3.0
		var dir := Vector3(sin(a), 0, cos(a))
		partes.append(p.call(Vector3(0.045, 0.24, 0.045), Vector3(0, 1.6, 0) + dir * 0.09, CREME,
			{"forma": "cilindro", "radiais": 6, "aneis": 0, "giro": Vector3(cos(a) * 50.0, 0, -sin(a) * 50.0)}))
		partes.append(p.call(Vector3(0.07, 0.07, 0.07), Vector3(0, 1.69, 0) + dir * 0.18, CARAMELO, {"forma": "esfera"}))
	return partes


# 05 ---------------------------------------------------------------- arquivo baixo
static func _arquivo(p: Callable) -> Array:
	var partes := [
		p.call(Vector3(1.0, 0.74, 0.5), Vector3(0, 0.37, 0), LILAS_ESC, {"forma": "chanfrado"}),
		p.call(Vector3(1.04, 0.04, 0.54), Vector3(0, 0.76, 0), PESSEGO, {"forma": "tampo_chanfrado"}),
	]
	for col in 2:
		for lin in 2:
			var c := Vector3(-0.245 + col * 0.49, 0.2 + lin * 0.33, 0.252)
			partes.append(p.call(Vector3(0.45, 0.29, 0.02), c, LILAS, {"forma": "chanfrado"}))
			partes.append(p.call(Vector3(0.16, 0.025, 0.02), c + Vector3(0, 0.08, 0.016), AMARELO))
	return partes


# 06 ---------------------------------------------------------------- impressora
static func _impressora(p: Callable) -> Array:
	return [
		p.call(Vector3(0.9, 0.55, 0.62), Vector3(0, 0.275, 0), CREME, {"forma": "chanfrado"}),
		p.call(Vector3(0.84, 0.03, 0.02), Vector3(0, 0.36, 0.31), BEGE),
		p.call(Vector3(0.84, 0.03, 0.02), Vector3(0, 0.18, 0.31), BEGE),
		p.call(Vector3(0.82, 0.36, 0.58), Vector3(0, 0.73, 0), LILAS, {"forma": "chanfrado"}),
		p.call(Vector3(0.86, 0.07, 0.62), Vector3(0, 0.95, -0.01), CREME, {"forma": "tampo_chanfrado"}),
		p.call(Vector3(0.5, 0.025, 0.24), Vector3(-0.1, 0.62, 0.38), BRANCO, {"giro": Vector3(-10, 0, 0)}),  # bandeja
		p.call(Vector3(0.18, 0.1, 0.02), Vector3(0.26, 0.82, 0.3), MENTA, {"emissivo": true}),  # tela
		p.call(Vector3(0.05, 0.03, 0.02), Vector3(0.26, 0.75, 0.3), AMARELO),
	]


# 07 ---------------------------------------------------------------- bancada curva
static func _bancada_curva(p: Callable) -> Array:
	var partes: Array = []
	# 3 trechos em arco (centro + laterais giradas), cada um um posto de trabalho
	for k: int in [-1, 0, 1]:
		var giro: float = -k * 22.0
		var c := Vector3(k * 1.15, 0, -absf(k) * 0.22)
		var ry := deg_to_rad(giro)
		var tras := Vector3(sin(ry), 0, cos(ry)) * -0.33
		partes.append(p.call(Vector3(1.3, 0.04, 0.8), c + Vector3(0, ALT_MESA - 0.02, 0), PESSEGO, {"giro": Vector3(0, giro, 0)}))  # (tampo_chanfrado não aceita giro)
		partes.append(p.call(Vector3(1.24, 0.3, 0.04), c + tras + Vector3(0, ALT_MESA + 0.15, 0), LILAS_ESC, {"forma": "chanfrado", "giro": Vector3(0, giro, 0)}))
		partes.append(p.call(Vector3(1.2, 0.4, 0.03), c + tras + Vector3(0, 0.45, 0), AMEIXA, {"giro": Vector3(0, giro, 0)}))
	for x in [-1.8, 1.8]:
		partes.append(p.call(Vector3(0.05, ALT_MESA - 0.04, 0.7), Vector3(x, (ALT_MESA - 0.04) * 0.5, -0.5), AMEIXA, {"giro": Vector3(0, -22.0 * signf(x), 0)}))
	partes.append(p.call(Vector3(0.05, ALT_MESA - 0.04, 0.6), Vector3(0, (ALT_MESA - 0.04) * 0.5, 0), AMEIXA))
	return partes


# 08 ---------------------------------------------------------------- mesa oval
static func _mesa_oval(p: Callable) -> Array:
	return [
		p.call(Vector3(3.3, 0.06, 2.1), Vector3(0, ALT_MESA - 0.03, 0), MENTA, {"forma": "cilindro", "radiais": 20, "aneis": 0}),
		p.call(Vector3(3.36, 0.02, 2.16), Vector3(0, ALT_MESA - 0.07, 0), AMEIXA, {"forma": "cilindro", "radiais": 20, "aneis": 0}),
		p.call(Vector3(0.16, ALT_MESA - 0.08, 0.16), Vector3(-0.8, (ALT_MESA - 0.08) * 0.5, 0), AMEIXA, {"forma": "cilindro", "radiais": 8, "aneis": 0}),
		p.call(Vector3(0.16, ALT_MESA - 0.08, 0.16), Vector3(0.8, (ALT_MESA - 0.08) * 0.5, 0), AMEIXA, {"forma": "cilindro", "radiais": 8, "aneis": 0}),
		p.call(Vector3(0.7, 0.03, 0.5), Vector3(-0.8, 0.015, 0), AMEIXA, {"forma": "tampo_chanfrado"}),
		p.call(Vector3(0.7, 0.03, 0.5), Vector3(0.8, 0.015, 0), AMEIXA, {"forma": "tampo_chanfrado"}),
	]


# 09 ---------------------------------------------------------------- quadro / mural (parede)
static func _painel(p: Callable, mural: bool) -> Array:
	var partes := [
		p.call(Vector3(1.8, 1.1, 0.05), Vector3(0, 1.5, 0), AMEIXA, {"forma": "chanfrado"}),
		p.call(Vector3(1.68, 0.98, 0.01), Vector3(0, 1.5, 0.03), CARAMELO if mural else BRANCO),
	]
	if mural:
		# escala de turno, aviso de manutenção e indicação do NOC
		partes.append(p.call(Vector3(0.46, 0.6, 0.005), Vector3(-0.55, 1.55, 0.04), CREME, {"giro": Vector3(0, 0, 2)}))
		partes.append(p.call(Vector3(0.42, 0.42, 0.005), Vector3(0.02, 1.62, 0.04), AMARELO, {"giro": Vector3(0, 0, -3)}))
		partes.append(p.call(Vector3(0.46, 0.34, 0.005), Vector3(0.56, 1.4, 0.04), ROSA, {"giro": Vector3(0, 0, 4)}))
		for x in [-0.55, 0.02, 0.56]:
			partes.append(p.call(Vector3(0.04, 0.04, 0.02), Vector3(x, 1.83, 0.045), Color("#E8505B"), {"forma": "esfera"}))
	else:
		partes.append(p.call(Vector3(1.0, 0.03, 0.005), Vector3(-0.2, 1.7, 0.04), AZUL))
		partes.append(p.call(Vector3(0.7, 0.03, 0.005), Vector3(-0.35, 1.58, 0.04), ROSA))
		partes.append(p.call(Vector3(1.0, 0.04, 0.06), Vector3(0, 0.97, 0.04), AMEIXA))  # calha das canetas
	return partes


# 10 ---------------------------------------------------------------- bancada alta
static func _bancada_alta(p: Callable) -> Array:
	var alt := 1.0
	var partes := [
		p.call(Vector3(5.2, 0.05, 1.0), Vector3(0, alt - 0.025, 0), MADEIRA, {"forma": "tampo_chanfrado"}),
		p.call(Vector3(4.9, 0.05, 0.05), Vector3(0, 0.25, 0), AMEIXA),  # travessa baixa (apoio dos pés)
	]
	for x in [-2.45, 0.0, 2.45]:
		partes.append(p.call(Vector3(0.06, alt - 0.05, 0.86), Vector3(x, (alt - 0.05) * 0.5, 0), AMEIXA))
	return partes


# 11 ---------------------------------------------------------------- banqueta
static func _banqueta(p: Callable) -> Array:
	return [
		p.call(Vector3(0.38, 0.07, 0.38), Vector3(0, 0.7, 0), CARAMELO, {"forma": "cilindro", "radiais": 12, "aneis": 0}),
		p.call(Vector3(0.05, 0.66, 0.05), Vector3(0, 0.34, 0), AMEIXA, {"forma": "cilindro", "radiais": 6, "aneis": 0}),
		p.call(Vector3(0.36, 0.03, 0.36), Vector3(0, 0.015, 0), AMEIXA, {"forma": "cilindro", "radiais": 10, "aneis": 0}),
		p.call(Vector3(0.3, 0.025, 0.3), Vector3(0, 0.28, 0), AMEIXA, {"forma": "cilindro", "radiais": 10, "aneis": 0}),
	]


# 12 ---------------------------------------------------------------- expositor baixo
static func _expositor(p: Callable) -> Array:
	return [
		p.call(Vector3(2.6, 0.7, 0.8), Vector3(0, 0.35, 0), CREME, {"forma": "chanfrado"}),
		p.call(Vector3(2.66, 0.04, 0.86), Vector3(0, 0.72, 0), MADEIRA, {"forma": "tampo_chanfrado"}),
		p.call(Vector3(1.3, 0.3, 0.02), Vector3(-0.55, 0.38, 0.4), AMEIXA),  # nicho das amostras
		p.call(Vector3(0.3, 0.18, 0.02), Vector3(-0.95, 0.38, 0.415), MENTA),
		p.call(Vector3(0.3, 0.18, 0.02), Vector3(-0.55, 0.38, 0.415), LILAS),
		p.call(Vector3(0.3, 0.18, 0.02), Vector3(-0.15, 0.38, 0.415), CARAMELO),
	]


# 14 ---------------------------------------------------------------- armário alto
static func _armario_alto(p: Callable) -> Array:
	return [
		p.call(Vector3(1.0, 2.1, 0.55), Vector3(0, 1.05, 0), SALVIA, {"forma": "chanfrado"}),
		p.call(Vector3(0.012, 1.9, 0.02), Vector3(0, 1.05, 0.28), AMEIXA),
		p.call(Vector3(0.025, 0.3, 0.03), Vector3(-0.06, 1.1, 0.29), AMARELO),
		p.call(Vector3(0.025, 0.3, 0.03), Vector3(0.06, 1.1, 0.29), AMARELO),
		p.call(Vector3(1.04, 0.05, 0.59), Vector3(0, 2.1, 0), AMEIXA),
		p.call(Vector3(1.0, 0.08, 0.5), Vector3(0, 0.04, 0), AMEIXA),
	]


# 15 ---------------------------------------------------------------- carrinho
static func _carrinho(p: Callable) -> Array:
	var partes: Array = []
	for k in 3:
		partes.append(p.call(Vector3(0.9, 0.03, 0.5), Vector3(0, 0.16 + k * 0.34, 0), LILAS_ESC, {"forma": "tampo_chanfrado"}))
	for x in [-0.42, 0.42]:
		for z in [-0.22, 0.22]:
			partes.append(p.call(Vector3(0.03, 0.82, 0.03), Vector3(x, 0.5, z), GRAFITE))
			partes.append(p.call(Vector3(0.09, 0.04, 0.09), Vector3(x, 0.045, z), GRAFITE, {"forma": "cilindro", "giro": Vector3(0, 0, 90), "radiais": 8, "aneis": 0}))
	partes.append(p.call(Vector3(0.04, 0.04, 0.5), Vector3(0.48, 0.92, 0), AMARELO, {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 8, "aneis": 0}))
	partes.append(p.call(Vector3(0.1, 0.03, 0.03), Vector3(0.44, 0.92, -0.22), GRAFITE))
	partes.append(p.call(Vector3(0.1, 0.03, 0.03), Vector3(0.44, 0.92, 0.22), GRAFITE))
	return partes


# 16 ---------------------------------------------------------------- modem antigo
static func _modem(p: Callable, cor: Color) -> Array:
	var partes := [
		p.call(Vector3(0.34, 0.07, 0.24), Vector3(0, 0.035, 0), cor, {"forma": "chanfrado"}),
		p.call(Vector3(0.3, 0.015, 0.2), Vector3(0, 0.075, -0.005), cor, {"forma": "tampo_chanfrado"}),
	]
	for k in 5:
		partes.append(p.call(Vector3(0.02, 0.012, 0.01), Vector3(-0.1 + k * 0.05, 0.04, 0.121), MENTA if k < 3 else AMARELO, {"emissivo": true}))
	return partes


# 13 ---------------------------------------------------------------- caneca
static func _caneca(p: Callable) -> Array:
	return [
		p.call(Vector3(0.085, 0.1, 0.085), Vector3(0, 0.05, 0), ROSA, {"forma": "cilindro", "radiais": 10, "aneis": 0}),
		p.call(Vector3(0.07, 0.005, 0.07), Vector3(0, 0.098, 0), CARAMELO, {"forma": "cilindro", "radiais": 10, "aneis": 0}),
		p.call(Vector3(0.015, 0.06, 0.04), Vector3(0.05, 0.05, 0), ROSA),
	]
