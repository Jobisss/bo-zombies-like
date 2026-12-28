class_name ModeloLatenciaTurbo
extends ModeloLatencia
## Latência Zero no 2º turbo: o rifle vira um satélite espião. O corpo é embrulhado na folha
## dourada amassada das naves, o cano atravessa uma antena parabólica, dois painéis solares saem dos
## lados (dão uma batida de asa no tiro) e o visor é um radar girando. É ele que enxerga através das
## paredes (ver RaioX). A troca do SIM é a mesma do rifle normal.

const PAINEL := Vector3(0.050, 0.050, -0.300)
## Aqui a linha OURO é o detalhe menta e a CREME é a célula solar.
const TONS_NAVE := """
	vec3(0.52, 0.24, 0.06), vec3(0.80, 0.45, 0.07), vec3(0.98, 0.70, 0.17), vec3(1.0, 0.87, 0.42), vec3(1.0, 1.0, 0.88),
	vec3(0.42, 0.40, 0.58), vec3(0.66, 0.64, 0.80), vec3(0.90, 0.90, 0.97), vec3(0.98, 0.98, 1.0), vec3(1.0, 1.0, 1.0),
	vec3(0.30, 0.17, 0.50), vec3(0.49, 0.33, 0.74), vec3(0.70, 0.54, 0.91), vec3(0.86, 0.75, 0.99), vec3(1.0, 0.97, 1.0),
	vec3(0.09, 0.09, 0.22), vec3(0.17, 0.17, 0.36), vec3(0.27, 0.28, 0.52), vec3(0.42, 0.45, 0.70), vec3(0.72, 0.77, 0.95),
	vec3(0.11, 0.42, 0.42), vec3(0.27, 0.68, 0.60), vec3(0.52, 0.88, 0.75), vec3(0.76, 0.98, 0.88), vec3(1.0, 1.0, 1.0),
	vec3(0.08, 0.10, 0.36), vec3(0.12, 0.20, 0.58), vec3(0.18, 0.36, 0.82), vec3(0.36, 0.62, 0.98), vec3(0.80, 0.93, 1.0),
	vec3(0.05, 0.03, 0.10), vec3(0.09, 0.06, 0.16), vec3(0.15, 0.10, 0.24), vec3(0.24, 0.17, 0.35), vec3(0.40, 0.32, 0.55),
	vec3(0.02, 0.14, 0.22), vec3(0.04, 0.30, 0.38), vec3(0.16, 0.72, 0.70), vec3(0.45, 1.0, 0.86), vec3(1.0, 1.0, 1.0)
"""
const PINTURA_NAVE := """claridade = 0.80;
	if (tipo == 0) {
		// folha amassada: triângulos soltos, cada um com o seu tom
		vec2 q = vec2(p.z * 30.0 + p.x * 17.0, p.y * 34.0 + p.x * 23.0);
		vec2 c = floor(q);
		c.x += step(fract(q.x) + fract(q.y), 1.0) * 37.0;
		float amassa = fract(sin(dot(c, vec2(12.99, 78.23))) * 437.58);
		cor = cor_de(0, t + (amassa - 0.5) * 0.42);
	}
	if (tipo == 5) {
		// células solares com trilhos claros
		vec2 q = vec2(p.x * 34.0, p.z * 34.0);
		vec2 b = abs(fract(q) - 0.5);
		cor = cor_de(5, 0.30 + step(0.60, f) * step(f, 0.72) * 0.42);
		cor = mix(cor, cor_de(1, 0.5), step(0.455, max(b.x, b.y)));
		acesa = 1.0;
	}
	if (tipo == 7) {
		// radar: anéis, cruz e o ponteiro que gira deixando rastro
		vec2 d = p.xy - vec2(0.0, 0.148);
		float raio = length(d) / 0.0505;
		float volta = fract(atan(d.x, d.y) / 6.28318 - TIME * 0.45);
		cor = cor_de(7, 0.25);
		cor = mix(cor, cor_de(7, 0.45), smoothstep(0.55, 1.0, volta) * 0.85);
		float aneis = step(abs(fract(raio * 2.5) - 0.5), 0.07) + step(min(abs(d.x), abs(d.y)), 0.0007);
		cor = mix(cor, cor_de(7, 0.5), min(aneis, 1.0) * 0.7);
		claridade = 1.05;
		acesa = 1.0;
	}
	if (gravada > 0.5) {
		cor = mix(cor, cor_de(6, 0.4), g.b);
		cor = mix(cor, cor_de(1, max(t, 0.5)), g.g);
		float corre = step(0.35, fract(p.z * 22.0 + TIME * 1.6));
		cor = mix(cor, cor_de(7, mix(0.55, 0.75, corre)), g.r);
		claridade = mix(claridade, 1.05, g.r);
	}"""

var _paineis: Array[MeshInstance3D] = []


func _acrescentar() -> void:
	_ping.modulate = Color("#D8FFF0")
	_ping.outline_size = 10
	_ping.outline_modulate = Color("#06202C")
	for i in 2:
		_paineis.append(_parte("Painel", "PainelE" if i == 0 else "PainelD"))
		_paineis[i].position = PAINEL * Vector3(-1.0 if i == 0 else 1.0, 1, 1)


func _nome() -> String:
	return "LatenciaTurbo"


func _receita() -> Dictionary:
	return {"tons": TONS_NAVE, "lustram": 5, "fosco": LUZ, "pintura": PINTURA_NAVE,
		"gravura": preload("res://dados/armas_tex/latencia_zero.png")}


func _fazer_malhas() -> Dictionary:
	return {"Corpo": _malha_nave(), "Cano": _malha_cano_nave(), "Antena": _malha_farol(), "Sinal": _malha_sinal(BRANCO),
		"Tampa": _malha_tampa(), "Cartao": _malha_cartao(), "Painel": _malha_painel()}


func _mexer() -> void:
	super()
	# farolete no lugar das anteninhas: fica em pé, só treme um pouco
	var t := _desde / VOLTA
	for i in _antenas.size():
		_antenas[i].rotation *= 0.35
	for i in _paineis.size():
		var lado := -1.0 if i == 0 else 1.0
		# o da esquerda um pouco caído: na mão, é assim que se vê a face dele
		var bate := sin(_desde * 21.0) * exp(-_desde * 5.0) * (1.0 - t) * 0.55
		_paineis[i].rotation = Vector3(0, 0, lado * bate + (PI + 0.22 if i == 0 else 0.30))


# ------------------------------------------------------------------ malhas
static func _malha_nave() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	_carcaca(f, MENTA, "lado")
	_ferragens(f)
	_empunhadura(f)
	_coronha(f)
	_visor(f, LILAS, LUZ)
	# cintas menta apertando a folha e o eixo dos painéis
	for z: float in [-0.258, 0.018]:
		f.macio([Vector3(z - 0.007, -0.040, 0.006), Vector3(z - 0.007, 0.0945 if z < -0.1 else 0.082, 0.008), Vector3(z + 0.007, 0.0945 if z < -0.1 else 0.080, 0.008), Vector3(z + 0.007, -0.040, 0.006)], 0.0, 0.0515, 0.006, OURO, "", 1)
	for lado: float in [-1.0, 1.0]:
		f.disco(lado, Vector2(PAINEL.z, PAINEL.y), 0.0190, 0.040, 0.0560, BRANCO)
	return f.fechar()


## Cano de nave: a antena passa pelo meio da parabólica, que vai junto no coice.
static func _malha_cano_nave() -> ArrayMesh:
	var f := FormaArma.new()
	var y := BOCA.y
	f.torno(y, [[-0.420, 0.0200], [-0.690, 0.0135]], BRANCO, 14)
	for z: float in [-0.548, -0.600, -0.646]:
		f.torno(y, [[z + 0.012, 0.0140], [z + 0.007, 0.0205], [z, 0.0205], [z - 0.004, 0.0]], OURO, 14)
	# costas brancas do prato, borda menta e o fundo claro virado para a frente
	f.torno(y, [[-0.470, 0.0200], [-0.476, 0.0420], [-0.490, 0.0660], [-0.512, 0.0860]], BRANCO, 20)
	f.torno(y, [[-0.508, 0.0830], [-0.508, 0.0900], [-0.516, 0.0910], [-0.520, 0.0860], [-0.516, 0.0820]], OURO, 20)
	f.torno(y, [[-0.514, 0.0840], [-0.494, 0.0640], [-0.481, 0.0400], [-0.476, 0.0150]], LILAS, 20)
	# três hastes do prato até o foco
	for i in 3:
		var a := TAU * i / 3.0 + PI * 0.5
		var r := Vector3(cos(a), sin(a), 0)
		f.cordao([Vector3(0, y, -0.510) + r * 0.080, Vector3(0, y, -0.590) + r * 0.016], r, 0.0034, ESCURO)
	# ponta: a lente que mira
	f.torno(y, [[-0.684, 0.0130], [-0.690, 0.0215], [-0.720, 0.0230], [-0.729, 0.0190]], LILAS, 14)
	f.torno(y, [[-0.7285, 0.0195], [-0.7285, 0.0]], ESCURO, 14)
	return f.fechar()


## Farolete em cima da dobradiça.
static func _malha_farol() -> ArrayMesh:
	var f := FormaArma.new()
	f.mover = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	f.torno(0.0, [[0.004, 0.0], [0.004, 0.0100], [-0.018, 0.0070], [-0.040, 0.0060]], BRANCO, 10)
	f.mover = Transform3D.IDENTITY
	f.bola(Vector3(0, 0.046, 0), 0.0100, OURO, 10, 6)
	return f.fechar()


## Asa solar: sai da origem para +X, com moldura branca e células dos dois lados.
static func _malha_painel() -> ArrayMesh:
	var f := FormaArma.new()
	f.mover = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)
	f.torno(0.0, [[0.0, 0.0070], [-0.036, 0.0070]], BRANCO, 8)
	f.mover = Transform3D.IDENTITY
	for k in 2:
		var x := 0.062 + k * 0.066
		f.macio([Vector3(-0.054, -0.0035, 0.002), Vector3(-0.054, 0.0035, 0.002), Vector3(0.054, 0.0035, 0.002), Vector3(0.054, -0.0035, 0.002)], x, 0.0310, 0.002, BRANCO, "", 1)
		f.macio([Vector3(-0.049, -0.0045, 0.001), Vector3(-0.049, 0.0045, 0.001), Vector3(0.049, 0.0045, 0.001), Vector3(0.049, -0.0045, 0.001)], x, 0.0268, 0.001, CREME, "", 1)
	return f.fechar()
