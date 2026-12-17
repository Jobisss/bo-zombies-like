extends RefCounted
## Peças do Vestíbulo de Retorno do térreo expandido (modelos 41 e 42 e o banco de espera).
## Frente em +Z, chão em y = 0; elevador e painel encostam na parede em z = 0. Paleta do Salão.

const S = preload("res://scripts/modelos_salao.gd")
const CAT := "Retorno"
const ACO := Color("#C9CFD6")
const ACO_ESC := Color("#8C93A0")
const MENTA_ESC := Color("#5FA88E")
const AMBAR := Color("#FFB347")
const VERMELHO := Color("#E8505B")
## Onde a Missao põe o contador (Label3D) no painel de chamada, em coordenadas da peça.
const VISOR_PAINEL := Vector3(0, 1.56, 0.075)


static func pecas(p: Callable) -> Dictionary:
	return {
		"elevador_retorno": {"nome": "41 Elevador (portas que abrem, cabine, painel de andar)", "cat": CAT, "solido": true,
			"colisoes": [AABB(Vector3(-1.75, 0, 0), Vector3(3.5, 3.25, 1.95))],
			"partes": _elevador(p)},
		"painel_chamada_retorno": {"nome": "42 Painel de chamada do elevador (botão e contador)", "cat": CAT, "solido": false,
			"partes": _painel(p)},
		"banco_espera_retorno": {"nome": "Banco de espera sem encosto (2,4 m)", "cat": CAT, "solido": true,
			"partes": _banco(p)},
	}


## Elevador encostado na parede: cabine aberta atrás das portas (fundo de madeira, corrimão, luz no
## teto), moldura de aço, portas de correr (metas "porta_elev_esq"/"porta_elev_dir") e o painel de
## andar em cima com a luz (meta "luz_elevador": apagada, âmbar chegando, verde quando abre).
static func _elevador(p: Callable) -> Array:
	var a: Array = [
		# cabine
		p.call(Vector3(2.2, 0.02, 1.6), Vector3(0, 0.06, 0.85), S.GRAFITE),
		p.call(Vector3(2.2, 2.5, 0.05), Vector3(0, 1.3, 0.08), S.MADEIRA),
		p.call(Vector3(0.05, 2.5, 1.65), Vector3(-1.12, 1.3, 0.88), ACO),
		p.call(Vector3(0.05, 2.5, 1.65), Vector3(1.12, 1.3, 0.88), ACO),
		p.call(Vector3(2.3, 0.08, 1.7), Vector3(0, 2.58, 0.88), ACO_ESC),
		p.call(Vector3(1.2, 0.02, 0.6), Vector3(0, 2.53, 0.9), Color("#FFF6E0"), {"emissivo": true}),
		p.call(Vector3(2.0, 0.05, 0.05), Vector3(0, 0.95, 0.16), ACO_ESC, {"forma": "cilindro", "radiais": 6, "aneis": 0, "giro": Vector3(0, 0, 90)}),
		# moldura de aço
		p.call(Vector3(0.6, 3.25, 0.25), Vector3(-1.45, 1.625, 1.82), ACO_ESC, {"forma": "chanfrado"}),
		p.call(Vector3(0.6, 3.25, 0.25), Vector3(1.45, 1.625, 1.82), ACO_ESC, {"forma": "chanfrado"}),
		p.call(Vector3(2.3, 0.75, 0.25), Vector3(0, 2.875, 1.82), ACO_ESC),
		p.call(Vector3(2.36, 0.06, 0.27), Vector3(0, 2.52, 1.83), MENTA_ESC),
		p.call(Vector3(2.4, 0.05, 0.3), Vector3(0, 0.05, 1.82), ACO),  # soleira
		# painel do andar
		p.call(Vector3(0.9, 0.34, 0.03), Vector3(0, 2.92, 1.95), S.GRAFITE, {"forma": "chanfrado"}),
		p.call(Vector3(0.8, 0.26, 0.001), Vector3(0, 2.92, 1.967), Color.WHITE, {"forma": "quadro", "face": "andar_elevador"}),
		p.call(Vector3(0.14, 0.14, 0.08), Vector3(0.6, 2.92, 1.95), S.GRAFITE, {"forma": "esfera", "meta": "luz_elevador"}),
	]
	# portas de correr: cada folha com um friso vertical
	for s in [-1.0, 1.0]:
		var meta := "porta_elev_esq" if s < 0 else "porta_elev_dir"
		a.append(p.call(Vector3(1.12, 2.48, 0.05), Vector3(s * 0.56, 1.3, 1.66), ACO, {"meta": meta}))
		a.append(p.call(Vector3(0.03, 2.3, 0.01), Vector3(s * 0.85, 1.3, 1.69), ACO_ESC, {"meta": meta}))
	return a


## Painel de chamada na parede: placa de aço, visor escuro (o contador é um Label3D da Missao),
## botão grande (meta "botao_elevador": vermelho, âmbar chamado) e setas.
static func _painel(p: Callable) -> Array:
	return [
		p.call(Vector3(0.46, 0.9, 0.05), Vector3(0, 1.35, 0.025), ACO, {"forma": "chanfrado"}),
		p.call(Vector3(0.36, 0.2, 0.02), Vector3(0, 1.56, 0.055), Color("#1F3A36")),
		p.call(Vector3(0.22, 0.06, 0.22), Vector3(0, 1.2, 0.07), S.GRAFITE, {"forma": "cilindro", "radiais": 14, "aneis": 0, "giro": Vector3(90, 0, 0)}),
		p.call(Vector3(0.17, 0.06, 0.17), Vector3(0, 1.2, 0.09), VERMELHO, {"forma": "cilindro", "radiais": 14, "aneis": 0, "giro": Vector3(90, 0, 0), "emissivo": true, "meta": "botao_elevador"}),
		p.call(Vector3(0.1, 0.06, 0.01), Vector3(0, 1.0, 0.055), MENTA_ESC, {"giro": Vector3(0, 0, 45)}),
		p.call(Vector3(0.1, 0.06, 0.01), Vector3(0, 1.0, 0.055), MENTA_ESC, {"giro": Vector3(0, 0, -45)}),
	]


## Banco de espera (sofá 02 sem encosto): almofada menta em estrutura de aço.
static func _banco(p: Callable) -> Array:
	var a: Array = [
		p.call(Vector3(2.4, 0.14, 0.6), Vector3(0, 0.45, 0), S.MENTA, {"forma": "chanfrado"}),
		p.call(Vector3(2.3, 0.05, 0.5), Vector3(0, 0.36, 0), ACO_ESC),
	]
	for k in 3:
		a.append(p.call(Vector3(0.06, 0.06, 0.06), Vector3(-0.8 + k * 0.8, 0.53, 0), MENTA_ESC, {"forma": "esfera"}))
	for x in [-1.05, 1.05]:
		for z in [-0.22, 0.22]:
			a.append(p.call(Vector3(0.05, 0.36, 0.05), Vector3(x, 0.18, z), ACO_ESC, {"forma": "cilindro", "radiais": 6, "aneis": 0}))
	return a
