extends RefCounted
## Peças do NOC / Servidores do térreo expandido (concept 01-concept-noc.png; modelos 25, 26 e 27,
## fileira de racks e o gerador grande). Frente em +Z, chão em y = 0. Paleta curta do Salão.

const S = preload("res://scripts/modelos_salao.gd")
const CAT := "NOC"
const RACK := Color("#9DCFB4")      # verde-menta dos racks do concept
const RACK_ESC := Color("#6FA88E")
const COBRE := Color("#D08A55")
const COBRE_ESC := Color("#9C5E3A")
const LARANJA := Color("#FFB347")
const VERDE_LUZ := Color("#7FE0B0")


static func pecas(p: Callable) -> Dictionary:
	return {
		"rack_servidor_fileira": {"nome": "Fileira de 4 racks na base iluminada (3,2 m)", "cat": CAT, "solido": true,
			"partes": _fileira(p)},
		"gerador_noc": {"nome": "Gerador grande amarelo com faixa zebrada (3 × 1,6 m)", "cat": "Jogabilidade", "solido": true,
			"partes": _gerador(p)},
		"cano_cobre_noc": {"nome": "25 Canos de cobre de teto (trecho de 2 m, com luz verde)", "cat": CAT, "solido": false,
			"no_teto": true, "partes": _cano(p)},
		"janela_radar_noc": {"nome": "26 Janela-radar redonda (parede; tela animada)", "cat": CAT, "solido": false,
			"parede": {"fundo": 0.0, "ancora": 1.75}, "partes": _radar(p)},
		"floreira_noc": {"nome": "27 Floreira baixa de concreto (cobertura baixa)", "cat": CAT, "solido": true,
			"partes": _floreira(p)},
		"armario_manutencao_noc": {"nome": "Portinhola de manutenção (secundária B; a porta abre)", "cat": CAT, "solido": false,
			"parede": {"fundo": 0.0, "ancora": 1.1}, "dobradica": Vector3(-0.42, 0, 0.3),
			"partes": _portinhola(p)},
	}


## 4 racks verdes com a porta escura cheia de LEDs azuis (textura "leds_rack"), em cima de uma base
## escura com a faixa laranja acesa embaixo, como no concept.
static func _fileira(p: Callable) -> Array:
	var a: Array = [
		p.call(Vector3(3.2, 0.14, 1.2), Vector3(0, 0.07, 0), S.AMEIXA, {"forma": "chanfrado"}),
		p.call(Vector3(3.0, 0.04, 0.02), Vector3(0, 0.09, 0.605), LARANJA, {"emissivo": true}),
		p.call(Vector3(3.0, 0.04, 0.02), Vector3(0, 0.09, -0.605), LARANJA, {"emissivo": true}),
	]
	for k in 4:
		var x := -1.17 + k * 0.78
		a.append(p.call(Vector3(0.72, 1.95, 0.95), Vector3(x, 1.115, 0), RACK, {"forma": "chanfrado"}))
		a.append(p.call(Vector3(0.74, 0.08, 0.97), Vector3(x, 2.1, 0), RACK_ESC))
		a.append(p.call(Vector3(0.6, 1.62, 0.001), Vector3(x, 1.08, 0.48), Color.WHITE, {"forma": "quadro", "face": "leds_rack"}))
		a.append(p.call(Vector3(0.6, 1.62, 0.001), Vector3(x, 1.08, -0.48), Color.WHITE, {"forma": "quadro", "face": "leds_rack", "giro": Vector3(0, 180, 0)}))
		# grade de ventilação em cima da porta
		a.append(p.call(Vector3(0.5, 0.1, 0.02), Vector3(x, 1.98, 0.48), RACK_ESC))
		a.append(p.call(Vector3(0.03, 0.4, 0.03), Vector3(x + 0.26, 1.2, 0.49), S.CREME))
	return a


## Tanque amarelo deitado, tampas e aros, escapamento quadrado com cano de cobre até o teto, painel
## de controle e a base com faixa zebrada.
static func _gerador(p: Callable) -> Array:
	var a: Array = [
		p.call(Vector3(3.2, 0.24, 1.7), Vector3(0, 0.12, 0), S.GRAFITE, {"forma": "chanfrado"}),
		p.call(Vector3(1.3, 2.4, 1.3), Vector3(-0.15, 1.0, 0), S.AMARELO, {"forma": "cilindro", "giro": Vector3(0, 0, 90), "radiais": 16, "aneis": 0}),
		p.call(Vector3(1.36, 0.12, 1.36), Vector3(-1.35, 1.0, 0), S.CARAMELO, {"forma": "cilindro", "giro": Vector3(0, 0, 90), "radiais": 16, "aneis": 0}),
		p.call(Vector3(1.36, 0.12, 1.36), Vector3(1.05, 1.0, 0), S.CARAMELO, {"forma": "cilindro", "giro": Vector3(0, 0, 90), "radiais": 16, "aneis": 0}),
		p.call(Vector3(1.36, 0.1, 1.36), Vector3(-0.15, 1.0, 0), S.CARAMELO, {"forma": "cilindro", "giro": Vector3(0, 0, 90), "radiais": 16, "aneis": 0}),
		p.call(Vector3(0.9, 0.08, 0.9), Vector3(-1.43, 1.0, 0), S.AMARELO, {"forma": "cilindro", "giro": Vector3(0, 0, 90), "radiais": 12, "aneis": 0}),
		p.call(Vector3(0.18, 0.1, 0.18), Vector3(-1.5, 1.0, 0), S.GRAFITE, {"forma": "cilindro", "giro": Vector3(0, 0, 90), "radiais": 8, "aneis": 0}),
		# pés do tanque
		p.call(Vector3(0.2, 0.45, 1.0), Vector3(-0.9, 0.45, 0), S.GRAFITE),
		p.call(Vector3(0.2, 0.45, 1.0), Vector3(0.6, 0.45, 0), S.GRAFITE),
		# grade lateral
		p.call(Vector3(0.7, 0.4, 0.04), Vector3(0.4, 1.05, 0.64), S.CARAMELO),
		# escapamento e cano até o teto
		p.call(Vector3(0.6, 0.7, 0.6), Vector3(0.5, 1.95, 0), S.AMARELO, {"forma": "chanfrado"}),
		p.call(Vector3(0.64, 0.06, 0.64), Vector3(0.5, 2.31, 0), S.CARAMELO),
		p.call(Vector3(0.16, 1.0, 0.16), Vector3(0.5, 2.8, 0), COBRE, {"forma": "cilindro", "radiais": 8, "aneis": 0}),
		p.call(Vector3(0.22, 0.08, 0.22), Vector3(0.5, 2.6, 0), COBRE_ESC, {"forma": "cilindro", "radiais": 8, "aneis": 0}),
		# painel de controle na ponta direita
		p.call(Vector3(0.45, 0.95, 0.5), Vector3(1.35, 0.715, 0.3), S.AMEIXA, {"forma": "chanfrado"}),
		p.call(Vector3(0.3, 0.2, 0.02), Vector3(1.35, 0.95, 0.555), VERDE_LUZ, {"emissivo": true}),
		p.call(Vector3(0.08, 0.08, 0.08), Vector3(1.25, 0.7, 0.56), Color("#E8505B"), {"forma": "esfera", "emissivo": true}),
		p.call(Vector3(0.08, 0.08, 0.08), Vector3(1.45, 0.7, 0.56), S.CREME, {"forma": "esfera"}),
	]
	for i in 8:  # faixa zebrada na frente e atrás da base
		var x := -1.4 + i * 0.4
		for z in [0.86, -0.86]:
			a.append(p.call(Vector3(0.18, 0.2, 0.02), Vector3(x, 0.12, z), S.AMARELO, {"giro": Vector3(0, 0, 35)}))
	return a


## Trecho de 2 m de dois canos de cobre com braçadeiras e a calha de luz verde embaixo.
## Fica no teto (topo em 2,8 m, como as luminárias).
static func _cano(p: Callable) -> Array:
	var a: Array = []
	for z in [-0.12, 0.12]:
		a.append(p.call(Vector3(0.11, 2.0, 0.11), Vector3(0, 2.6, z), COBRE, {"forma": "cilindro", "giro": Vector3(0, 0, 90), "radiais": 8, "aneis": 0}))
	for x in [-0.8, 0.8]:
		a.append(p.call(Vector3(0.05, 0.22, 0.4), Vector3(x, 2.69, 0), S.GRAFITE))
		a.append(p.call(Vector3(0.06, 0.16, 0.42), Vector3(x, 2.6, 0), COBRE_ESC))
	a.append(p.call(Vector3(1.6, 0.06, 0.2), Vector3(0, 2.47, 0), S.GRAFITE))
	a.append(p.call(Vector3(1.5, 0.03, 0.14), Vector3(0, 2.43, 0), VERDE_LUZ, {"emissivo": true}))
	return a


## Janela arredondada com moldura lilás e a tela do radar (shader "radar": anéis azuis com pulso a cada 1 s).
static func _radar(p: Callable) -> Array:
	return [
		p.call(Vector3(1.5, 2.0, 0.14), Vector3(0, 1.75, 0.07), S.LILAS_ESC, {"forma": "chanfrado"}),
		p.call(Vector3(1.3, 1.8, 0.001), Vector3(0, 1.75, 0.145), Color.WHITE, {"forma": "quadro", "shader": "radar"}),
		p.call(Vector3(1.6, 0.1, 0.22), Vector3(0, 0.72, 0.11), S.AMEIXA),
	]


static func _floreira(p: Callable) -> Array:
	var a: Array = [
		p.call(Vector3(2.0, 0.62, 0.8), Vector3(0, 0.31, 0), S.LILAS, {"forma": "chanfrado"}),
		p.call(Vector3(1.86, 0.04, 0.66), Vector3(0, 0.6, 0), S.CARAMELO),
	]
	# moitas floridas do Pátio (mesmo atlas); a floreira continua da mesma altura para pular e atirar por cima
	a.append(p.call(Vector3(1.9, 0.35, 0.7), Vector3(0, 0.785, 0), Color.WHITE, {"forma": "patio", "conjunto": "moitas_floreira", "atlas": "patio", "vazado": true}))
	return a


## Portinhola de manutenção (secundária B): armário de parede cinza com grade e aviso; por dentro,
## munição e o estoque de pontos (moedas) que a Segredos entrega quando a porta abre.
static func _portinhola(p: Callable) -> Array:
	var porta := {"meta": "porta_abre"}
	var a: Array = [
		# caixa oca: fundo, laterais, teto e chão (o que está dentro aparece com a porta aberta)
		p.call(Vector3(0.9, 1.0, 0.03), Vector3(0, 1.1, 0.015), S.GRAFITE),
		p.call(Vector3(0.05, 1.0, 0.3), Vector3(-0.425, 1.1, 0.15), S.GRAFITE),
		p.call(Vector3(0.05, 1.0, 0.3), Vector3(0.425, 1.1, 0.15), S.GRAFITE),
		p.call(Vector3(0.9, 0.05, 0.3), Vector3(0, 1.575, 0.15), S.GRAFITE),
		p.call(Vector3(0.9, 0.05, 0.3), Vector3(0, 0.625, 0.15), S.GRAFITE),
		p.call(Vector3(0.8, 0.9, 0.01), Vector3(0, 1.1, 0.035), S.AMEIXA),  # fundo de dentro
		p.call(Vector3(0.8, 0.03, 0.24), Vector3(0, 1.12, 0.15), S.GRAFITE),  # prateleira
		p.call(Vector3(0.36, 0.2, 0.18), Vector3(0.1, 1.235, 0.14), Color("#E07A8B"), {"forma": "chanfrado"}),  # kit
		p.call(Vector3(0.5, 0.26, 0.2), Vector3(-0.1, 0.78, 0.16), Color("#6E8F5A"), {"forma": "chanfrado"}),
		p.call(Vector3(0.3, 0.04, 0.16), Vector3(-0.1, 0.93, 0.16), S.AMARELO),
	]
	for k in 4:  # pilha de moedinhas
		a.append(p.call(Vector3(0.12, 0.025, 0.12), Vector3(0.24, 0.665 + k * 0.03, 0.16), S.AMARELO,
			{"forma": "cilindro", "radiais": 10, "aneis": 0, "emissivo": true}))
	a.append(p.call(Vector3(0.86, 0.96, 0.03), Vector3(0, 1.1, 0.315), Color("#9A8FA8"), porta))
	for k in 5:  # grade de ventilação na porta
		a.append(p.call(Vector3(0.5, 0.03, 0.01), Vector3(0, 1.32 + k * -0.06, 0.335), S.GRAFITE, porta))
	a.append(p.call(Vector3(0.3, 0.16, 0.01), Vector3(0, 0.88, 0.335), S.AMARELO, porta))
	a.append(p.call(Vector3(0.22, 0.03, 0.012), Vector3(0, 0.88, 0.342), S.GRAFITE, porta))
	a.append(p.call(Vector3(0.04, 0.14, 0.05), Vector3(0.36, 1.1, 0.35), S.CREME, porta))
	return a
