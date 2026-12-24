extends RefCounted
## Peças de copa com frente em +Z e origem na superfície de apoio.

const GRAFITE := Color("#423749")
const PEDRA := Color("#514455")
const AMEIXA := Color("#55465E")
const CINZA := Color("#9D92A7")
const INOX := Color("#C4B8CB")
const CREME := Color("#F6EBDD")
const MADEIRA := Color("#B68161")
const MENTA := Color("#83BDB1")
const ROSA := Color("#BE6278")


static func pecas(p: Callable) -> Dictionary:
	var copa := {
		"mesa_copa": _peca("Mesa de copa com pés de madeira", _mesa(p), true),
		"frigobar_copa": _peca("Frigobar preto", _frigobar(p), true),
		"gaveteiro_copa": _peca("Gaveteiro preto da copa", _gaveteiro(p), true),
		"armario_pia_copa": _peca("Armário cinza da pia", _armario(p), true),
		"bancada_pia_copa": _peca("Bancada preta com pia e torneira", _bancada(p)),
		"purificador_copa": _peca("Purificador de água em inox", _purificador(p)),
		"porta_copos_copa": _peca("Porta-copos tubular de parede", _porta_copos(p)),
		"bacia_copa": _peca("Vasilha verde da copa", [
			p.call(Vector3(0.245, 0.095, 0.245), Vector3(0, 0.0575, 0), MENTA,
				{"forma": "cilindro", "raio_topo": 0.65, "aneis": 0}),
			p.call(Vector3(0.253, 0.01, 0.253), Vector3(0, 0.005, 0), CINZA,
				{"forma": "cilindro", "aneis": 0}),
		]),
		"frascos_copa": _peca("Frascos da pia", _frascos(p)),
		"esponja_copa": _peca("Esponja vermelha", [
			p.call(Vector3(0.126, 0.014, 0.078), Vector3(0, 0.007, 0), AMEIXA,
				{"forma": "tampo_chanfrado"}),
			p.call(Vector3(0.125, 0.018, 0.076), Vector3(0, 0.022, 0), ROSA,
				{"forma": "tampo_chanfrado"}),
		]),
		"tapete_copa": _peca("Tapete preto da copa", [
			p.call(Vector3(1.38, 0.006, 0.49), Vector3(0, 0.003, 0), AMEIXA,
				{"forma": "tampo_chanfrado"}),
			p.call(Vector3(1.35, 0.003, 0.46), Vector3(0, 0.007, 0), GRAFITE,
				{"forma": "tampo_chanfrado", "tex": "tela", "tex_escala": 8.0}),
		]),
		"porta_branca_copa": _peca("Porta branca com maçaneta", _porta(p), true),
		"cilindro_branco_copa": _peca("Cilindro branco com base preta", _cilindro(p)),
	}
	copa["porta_copos_copa"]["parede"] = {"fundo": 0.0, "ancora": 0.48}
	copa["porta_branca_copa"]["cat"] = "Estrutura"
	return copa


static func _peca(nome: String, partes: Array, solido: bool = false) -> Dictionary:
	return {"nome": nome, "cat": "Escritório", "solido": solido, "partes": partes}


static func _mesa(p: Callable) -> Array:
	var partes := [
		p.call(Vector3(1.16, 0.035, 0.68), Vector3(0, 0.745, 0), CREME,
			{"forma": "tampo_chanfrado"}),
		p.call(Vector3(0.99, 0.056, 0.49), Vector3(0, 0.703, 0), MADEIRA),
	]
	for lado in [-1, 1]:
		for frente in [-1, 1]:
			partes.append(p.call(Vector3(0.049, 0.715, 0.049), Vector3(lado * 0.475, 0.358, frente * 0.253), MADEIRA,
				{"giro": Vector3(frente * 2.0, 0, -lado * 2.5), "tex": "laminado"}))
	return partes


## Frigobar oco: a porta (meta "porta_baixo") abre com tiro ou com o E (reacoes.gd).
static func _frigobar(p: Callable) -> Array:
	var porta := {"meta": "porta_baixo"}
	var a := [
		p.call(Vector3(0.575, 0.79, 0.04), Vector3(0, 0.406, -0.244), GRAFITE),
		p.call(Vector3(0.04, 0.79, 0.45), Vector3(-0.2675, 0.406, -0.0), GRAFITE),
		p.call(Vector3(0.04, 0.79, 0.45), Vector3(0.2675, 0.406, -0.0), GRAFITE),
		p.call(Vector3(0.575, 0.04, 0.45), Vector3(0, 0.781, -0.0), GRAFITE),
		p.call(Vector3(0.525, 0.05, 0.44), Vector3(0, 0.025, -0.028), AMEIXA),
		p.call(Vector3(0.49, 0.7, 0.01), Vector3(0, 0.41, -0.218), Color("#DDF6FF"), {"emissivo": true}),
		p.call(Vector3(0.49, 0.015, 0.4), Vector3(0, 0.42, -0.01), CINZA),
		p.call(Vector3(0.568, 0.764, 0.045), Vector3(0, 0.411, 0.247), AMEIXA, porta.merged({"forma": "chanfrado"})),
		p.call(Vector3(0.54, 0.70, 0.008), Vector3(-0.008, 0.415, 0.27), GRAFITE, porta.merged({"forma": "chanfrado"})),
		p.call(Vector3(0.012, 0.676, 0.019), Vector3(0.268, 0.42, 0.275), CINZA, porta),
		p.call(Vector3(0.026, 0.19, 0.016), Vector3(0.227, 0.59, 0.282), PEDRA, porta),
	]
	var cores := [Color("#E8A0A8"), Color("#8FB8E8"), Color("#F7D154"), Color("#A8DCC8")]
	for k in 8:
		a.append(p.call(Vector3(0.08, 0.14, 0.08), Vector3(-0.17 + (k % 4) * 0.112, 0.125 + (k / 4) * 0.375, 0.05), cores[(k * 3) % 4], {"detalhe": true}))
	return a


static func _gaveteiro(p: Callable) -> Array:
	var partes := [
		p.call(Vector3(0.72, 0.50, 0.58), Vector3(0, 0.25, -0.005), GRAFITE),
		p.call(Vector3(0.74, 0.028, 0.62), Vector3(0, 0.509, 0), PEDRA),
	]
	for y in [0.155, 0.370]:
		partes.append(p.call(Vector3(0.689, 0.199, 0.021), Vector3(0, y, 0.298), AMEIXA))
		partes.append(p.call(Vector3(0.685, 0.014, 0.016), Vector3(0, y + 0.088, 0.315), INOX))
	return partes


static func _armario(p: Callable) -> Array:
	var partes := [
		p.call(Vector3(2.04, 0.025, 0.56), Vector3(0, 0.0125, -0.018), GRAFITE),
		p.call(Vector3(1.99, 0.061, 0.53), Vector3(0, 0.031, -0.03), AMEIXA),
		p.call(Vector3(2.02, 0.64, 0.58), Vector3(0, 0.38, -0.008), GRAFITE),
		p.call(Vector3(2.025, 0.026, 0.028), Vector3(0, 0.787, 0.296), INOX),
	]
	for x in [-0.673, -0.003]:
		partes.append(p.call(Vector3(0.654, 0.696, 0.025), Vector3(x, 0.421, 0.296), CINZA,
			{"tex": "laminado"}))
	for y in [0.193, 0.423, 0.653]:
		partes.append(p.call(Vector3(0.633, 0.214, 0.026), Vector3(0.666, y, 0.296), CINZA,
			{"tex": "laminado"}))
		partes.append(p.call(Vector3(0.61, 0.015, 0.019), Vector3(0.666, y + 0.086, 0.315), INOX))
	return partes


## Quatro trechos do tampo deixam a cuba aberta de verdade.
static func _bancada(p: Callable) -> Array:
	var pedra := {"tex": "pedra", "tex_escala": 1.5}
	var partes := [
		p.call(Vector3(2.10, 0.05, 0.195), Vector3(0, 0.025, -0.225), PEDRA, pedra),
		p.call(Vector3(2.10, 0.05, 0.105), Vector3(0, 0.025, 0.273), PEDRA, pedra),
		p.call(Vector3(0.55, 0.05, 0.348), Vector3(-0.775, 0.025, 0.046), PEDRA, pedra),
		p.call(Vector3(0.93, 0.05, 0.348), Vector3(0.585, 0.025, 0.046), PEDRA, pedra),
		p.call(Vector3(2.10, 0.149, 0.025), Vector3(0, 0.1245, -0.311), PEDRA, pedra),
		p.call(Vector3(0.57, 0.02, 0.29), Vector3(-0.19, -0.082, 0.046), GRAFITE),
		p.call(Vector3(0.613, 0.111, 0.021), Vector3(-0.19, -0.016, -0.111), GRAFITE,
			{"giro": Vector3(8, 0, 0)}),
		p.call(Vector3(0.613, 0.111, 0.021), Vector3(-0.19, -0.016, 0.203), GRAFITE,
			{"giro": Vector3(-8, 0, 0)}),
		p.call(Vector3(0.02, 0.111, 0.32), Vector3(-0.482, -0.016, 0.046), GRAFITE,
			{"giro": Vector3(0, 0, 7)}),
		p.call(Vector3(0.02, 0.111, 0.32), Vector3(0.102, -0.016, 0.046), GRAFITE,
			{"giro": Vector3(0, 0, -7)}),
		p.call(Vector3(0.065, 0.003, 0.065), Vector3(-0.19, -0.070, 0.057), INOX,
			{"forma": "cilindro", "aneis": 0}),
		p.call(Vector3(0.041, 0.004, 0.041), Vector3(-0.19, -0.068, 0.057), GRAFITE,
			{"forma": "cilindro", "aneis": 0}),
		p.call(Vector3(0.08, 0.017, 0.074), Vector3(-0.19, 0.058, -0.237), INOX,
			{"forma": "cilindro", "aneis": 0}),
	]
	var curva := [Vector3(-0.19, 0.061, -0.237), Vector3(-0.19, 0.22, -0.237),
		Vector3(-0.19, 0.312, -0.188), Vector3(-0.19, 0.344, -0.115),
		Vector3(-0.19, 0.313, -0.054), Vector3(-0.19, 0.255, -0.039)]
	for i in range(curva.size() - 1):
		partes.append(_tubo(p, curva[i], curva[i + 1], 0.027, INOX))
	partes.append(_tubo(p, curva[-1], curva[-1] - Vector3.UP * 0.022, 0.032, GRAFITE))
	return partes


static func _purificador(p: Callable) -> Array:
	var partes := [
		p.call(Vector3(0.49, 0.415, 0.30), Vector3(0, 0.2195, -0.042), GRAFITE,
			{"forma": "chanfrado"}),
		p.call(Vector3(0.45, 0.035, 0.37), Vector3(0, 0.0175, 0.004), INOX,
			{"forma": "tampo_chanfrado"}),
		p.call(Vector3(0.274, 0.079, 0.036), Vector3(-0.076, 0.3815, 0.11), INOX),
		p.call(Vector3(0.031, 0.306, 0.041), Vector3(-0.194, 0.20, 0.111), INOX),
		p.call(Vector3(0.129, 0.384, 0.049), Vector3(0.152, 0.222, 0.114), AMEIXA),
		p.call(Vector3(0.211, 0.28, 0.009), Vector3(-0.072, 0.183, 0.111), Color("#8C8196")),
		p.call(Vector3(0.047, 0.087, 0.042), Vector3(-0.077, 0.311, 0.134), INOX,
			{"forma": "cilindro", "aneis": 0}),
		p.call(Vector3(0.214, 0.008, 0.16), Vector3(-0.074, 0.039, 0.092), AMEIXA,
			{"forma": "tampo_chanfrado"}),
	]
	for i in 4:
		partes.append(p.call(Vector3(0.155, 0.003, 0.006), Vector3(-0.073, 0.044, 0.046 + i * 0.028), GRAFITE))
	for y in [0.165, 0.24, 0.315]:
		partes.append(p.call(Vector3(0.065, 0.040, 0.017), Vector3(0.145, y, 0.151), INOX,
			{"forma": "chanfrado"}))
	partes.append(p.call(Vector3(0.02, 0.009, 0.008), Vector3(0.145, 0.382, 0.144), MENTA, {"emissivo": true}))
	return partes


static func _porta_copos(p: Callable) -> Array:
	var fosco := Color("#A8A4B9")
	var partes := [
		p.call(Vector3(0.26, 0.08, 0.028), Vector3(0, 0.105, 0.014), GRAFITE),
		p.call(Vector3(0.083, 0.47, 0.083), Vector3(-0.022, 0.367, 0.075), fosco,
			{"forma": "cilindro", "aneis": 0}),
		p.call(Vector3(0.088, 0.021, 0.088), Vector3(-0.022, 0.602, 0.075), INOX,
			{"forma": "cilindro", "aneis": 0}),
		p.call(Vector3(0.099, 0.031, 0.099), Vector3(-0.022, 0.145, 0.075), INOX,
			{"forma": "cilindro", "aneis": 0}),
		p.call(Vector3(0.061, 0.116, 0.061), Vector3(-0.022, 0.07, 0.075), CREME,
			{"forma": "cilindro", "raio_topo": 1.24, "aneis": 0}),
		p.call(Vector3(0.011, 0.41, 0.005), Vector3(-0.037, 0.363, 0.118), INOX),
		p.call(Vector3(0.021, 0.008, 0.005), Vector3(0.085, 0.105, 0.031), ROSA, {"emissivo": true}),
		p.call(Vector3(0.09, 0.10, 0.014), Vector3(0.29, 0.265, 0.009), CREME),
		p.call(Vector3(0.027, 0.024, 0.022), Vector3(0.29, 0.253, 0.023), GRAFITE),
	]
	var cabo := [Vector3(0.13, 0.103, 0.032), Vector3(0.21, 0.100, 0.032),
		Vector3(0.325, 0.137, 0.036), Vector3(0.343, 0.185, 0.038),
		Vector3(0.294, 0.208, 0.039), Vector3(0.243, 0.183, 0.04),
		Vector3(0.258, 0.134, 0.041), Vector3(0.301, 0.143, 0.042),
		Vector3(0.29, 0.253, 0.042)]
	for i in range(cabo.size() - 1):
		partes.append(_tubo(p, cabo[i], cabo[i + 1], 0.009, GRAFITE))
	return partes


static func _frascos(p: Callable) -> Array:
	var partes := []
	for i in 2:
		var x := -0.045 + i * 0.089
		var h := 0.16 + i * 0.026
		partes.append(p.call(Vector3(0.068, h, 0.068), Vector3(x, h * 0.5, 0),
			GRAFITE if i == 0 else MENTA, {"forma": "cilindro", "aneis": 0}))
		partes.append(p.call(Vector3(0.069, 0.035, 0.069), Vector3(x, 0.075, 0), CREME,
			{"forma": "cilindro", "aneis": 0}))
		partes.append(p.call(Vector3(0.034, 0.023, 0.034), Vector3(x, h + 0.0115, 0),
			ROSA if i == 0 else AMEIXA, {"forma": "cilindro", "aneis": 0}))
	return partes


static func _porta(p: Callable) -> Array:
	var partes := [
		p.call(Vector3(0.80, 2.05, 0.040), Vector3(0, 1.025, 0), CREME),
		p.call(Vector3(0.74, 1.96, 0.004), Vector3(0, 1.025, 0.023), Color("#EFE1DD")),
		p.call(Vector3(0.019, 0.10, 0.029), Vector3(0.389, 0.26, -0.016), INOX),
		p.call(Vector3(0.019, 0.10, 0.029), Vector3(0.389, 1.79, -0.016), INOX),
	]
	for lado in [-1, 1]:
		partes.append(p.call(Vector3(0.076, 0.008, 0.076), Vector3(-0.30, 1.01, lado * 0.025), INOX,
			{"forma": "cilindro", "giro": Vector3(90, 0, 0), "aneis": 0}))
		partes.append(p.call(Vector3(0.026, 0.026, 0.032), Vector3(-0.30, 1.01, lado * 0.041), INOX))
		partes.append(p.call(Vector3(0.105, 0.027, 0.023), Vector3(-0.255, 1.01, lado * 0.060), INOX,
			{"forma": "chanfrado"}))
	return partes


static func _cilindro(p: Callable) -> Array:
	return [
		p.call(Vector3(0.229, 0.029, 0.229), Vector3(0, 0.0145, 0), GRAFITE,
			{"forma": "cilindro", "aneis": 0}),
		p.call(Vector3(0.191, 0.86, 0.191), Vector3(0, 0.444, 0), CREME,
			{"forma": "cilindro", "raio_topo": 1.06, "aneis": 0}),
		p.call(Vector3(0.205, 0.033, 0.205), Vector3(0, 0.882, 0), CINZA,
			{"forma": "cilindro", "raio_topo": 0.92, "aneis": 0}),
	]


static func _tubo(p: Callable, a: Vector3, b: Vector3, diametro: float, cor: Color) -> Dictionary:
	var eixo := b - a
	var giro := Quaternion(Vector3.UP, eixo.normalized()).get_euler() * (180.0 / PI)
	return p.call(Vector3(diametro, eixo.length() + diametro * 0.24, diametro), (a + b) * 0.5, cor,
		{"forma": "cilindro", "giro": giro, "aneis": 0, "radiais": 6})
