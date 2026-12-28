class_name ModeloMouseBumerangue
extends ModeloTurbo
## Mouse de bolinha gordinho (arte em referencias_armas/lootbox/02-mouse-bumerangue): casco lilás em
## cúpula, os dois botões creme em cunha, com o vão escuro em volta, a rodinha menta no meio e o fio
## saindo da frente. Os botões afundam no clique e a rodinha gira.
## Usa a pintura das armas do 2º turbo (ModeloTurbo), que já é feita para placa fraca.
## A frente do mouse é -Z, o topo é +Y e a origem fica no meio do casco (ele gira em torno dela).

const CREME := Color("#FFEAC3")
const CINZA := Color("#C7C3CF")
const TINTA := Color("#2A1B2E")

enum { CASCO, BOTAO, RODA, CABO, BASE, ESCURO, LUZ, ENFEITE }
const MEIA_LARGURA := 0.086
const MEIO_COMPRIMENTO := 0.108
## Altura da origem acima da mesa, e onde a parede do casco vira cúpula.
const MEIO := 0.044
const PAREDE := 0.042
const SAIDA_CABO := Vector3(0.0, -0.016, -0.137)
const EIXO_RODA := Vector3(0.0, 0.0130, -0.049)
## Dobradiça dos botões, lá atrás: o clique afunda a ponta.
const DOBRA := Vector3(0.0, 0.030, 0.004)
const REGIAO := [-0.10, 0.10, -0.12, 0.12]  # x e z cobertos pela gravura, vista de cima
const LADOS := 28
const TONS := """
	vec3(0.33, 0.17, 0.52), vec3(0.53, 0.33, 0.74), vec3(0.74, 0.54, 0.93), vec3(0.86, 0.71, 1.0), vec3(0.98, 0.93, 1.0),
	vec3(0.62, 0.42, 0.44), vec3(0.86, 0.68, 0.55), vec3(1.0, 0.91, 0.73), vec3(1.0, 0.97, 0.87), vec3(1.0, 1.0, 1.0),
	vec3(0.12, 0.38, 0.42), vec3(0.24, 0.58, 0.53), vec3(0.46, 0.83, 0.68), vec3(0.68, 0.96, 0.82), vec3(0.95, 1.0, 0.97),
	vec3(0.40, 0.38, 0.50), vec3(0.58, 0.56, 0.68), vec3(0.76, 0.75, 0.84), vec3(0.90, 0.89, 0.96), vec3(1.0, 1.0, 1.0),
	vec3(0.24, 0.12, 0.40), vec3(0.36, 0.20, 0.56), vec3(0.50, 0.32, 0.72), vec3(0.62, 0.44, 0.84), vec3(0.78, 0.62, 0.95),
	vec3(0.06, 0.04, 0.09), vec3(0.09, 0.06, 0.13), vec3(0.13, 0.09, 0.18), vec3(0.18, 0.13, 0.24), vec3(0.32, 0.26, 0.40),
	vec3(0.50, 0.06, 0.16), vec3(0.74, 0.12, 0.22), vec3(0.94, 0.24, 0.32), vec3(1.0, 0.52, 0.52), vec3(1.0, 0.90, 0.88),
	vec3(0.62, 0.42, 0.44), vec3(0.86, 0.68, 0.55), vec3(1.0, 0.91, 0.73), vec3(1.0, 0.97, 0.87), vec3(1.0, 1.0, 1.0)
"""
const PINTURA := """claridade = 0.80;
	if (gravada > 0.5 && tipo == 0) {
		cor = mix(cor, cor_de(5, t), g.b);
		cor = mix(cor, cor_de(1, t), g.r);
	}
	if (tipo == 6) {
		claridade = 1.0;
	}
	"""

var _botoes: Array[Node3D] = []
var _roda: Node3D
var _laco: Node3D
var _clique := [0.0, 0.0]
var _gira := 0.0
var _espera := 2.0
## Com corda de verdade ele fica escondido, também depois que o turbo troca a roupa.
var com_laco := true


func _init() -> void:
	_preparar(_nome())
	_montar_partes()


## O mouse com o fio dobrado em laço (loja, caixa e menu de armas). Na mão o fio é uma CordaMouse.
static func criar() -> ModeloMouseBumerangue:
	return ModeloMouseBumerangue.new()


func _nome() -> String:
	return "MouseBumerangue"


func _montar_partes() -> void:
	_parte("Casco", "CascoMouse")
	for lado in 2:
		var b := _parte("BotaoE" if lado == 0 else "BotaoD")
		b.position = DOBRA
		_botoes.append(b)
	_roda = _parte("Rodinha")
	_roda.position = EIXO_RODA
	_laco = _parte("Laco")


func _receita() -> Dictionary:
	return {"tons": TONS, "lustram": 4, "fosco": ESCURO, "pintura": PINTURA, "faces": "NORMAL.y * 1.4",
		"gravura": preload("res://dados/armas_tex/mouse_bumerangue.png")}


func _fazer_malhas() -> Dictionary:
	return {"Casco": _malha_casco(), "BotaoE": _malha_botao(-1.0), "BotaoD": _malha_botao(1.0), "Rodinha": _malha_roda(), "Laco": _malha_laco()}


# ------------------------------------------------------------------ movimento
## De onde o fio sai, e para que lado (espaço do mouse).
func saida() -> Vector3:
	return SAIDA_CABO


func rumo_do_fio() -> Vector3:
	return Vector3.FORWARD


## O laço de enfeite só aparece quando não há corda de verdade.
func mostrar_laco(sim: bool) -> void:
	com_laco = sim
	_laco.visible = sim


## qual: 0 = esquerdo, 1 = direito.
func clicar(qual: int) -> void:
	_clique[qual] = 1.0
	_por_botoes()


func girar_roda(volta: float) -> void:
	_gira += volta


func posar_tiro(ligada: bool) -> void:
	_clique = [1.0 if ligada else 0.0, 0.0]
	_por_botoes()


func _process(dt: float) -> void:
	super(dt)
	_espera -= dt
	if _espera <= 0.0:  # parado na mão, dá uns cliques sozinho
		_espera = randf_range(2.5, 6.0)
		clicar(randi() % 2)
		_gira += 0.9
	if _gira > 0.0:
		var passo := minf(_gira, dt * 14.0)
		_gira -= passo
		_roda.rotation.x -= passo
	if _clique[0] > 0.0 or _clique[1] > 0.0:
		for i in 2:
			_clique[i] = maxf(_clique[i] - dt * 6.0, 0.0)
		_por_botoes()


func _por_botoes() -> void:
	for i in 2:
		_botoes[i].rotation.x = -0.075 * sin(minf(_clique[i] * 1.6, 1.0) * PI * 0.5)


# ------------------------------------------------------------------ malhas
## Contorno do casco visto de cima, na fração r do tamanho: a frente é mais quadrada que a traseira.
static func _planta(ang: float, r := 1.0) -> Vector2:
	var s := sin(ang)
	var c := cos(ang)
	var q := lerpf(0.66, 0.92, smoothstep(-0.5, 0.5, c))
	return Vector2(signf(s) * pow(absf(s), q) * MEIA_LARGURA, signf(c) * pow(absf(c), q) * MEIO_COMPRIMENTO) * r


## Altura da cúpula: rampa baixa na frente, onde ficam os botões, e gordinha atrás.
static func _altura(x: float, z: float) -> float:
	var r := pow(absf(x) / MEIA_LARGURA, 2.7) + pow(absf(z) / MEIO_COMPRIMENTO, 2.7)
	var topo := lerpf(0.056, 0.112, smoothstep(-0.128, 0.034, z))
	return PAREDE + (topo - PAREDE) * pow(maxf(1.0 - r, 0.0), 0.46) - MEIO


static func _anel_casco(y: float, r: float) -> PackedVector3Array:
	var anel := PackedVector3Array()
	for i in LADOS:
		var p := _planta(TAU * i / LADOS, r)
		anel.append(Vector3(p.x, y - MEIO, p.y))
	return anel


static func _anel_cupula(r: float) -> PackedVector3Array:
	var anel := PackedVector3Array()
	for i in LADOS:
		var p := _planta(TAU * i / LADOS, r)
		anel.append(Vector3(p.x, _altura(p.x, p.y), p.y))
	return anel


static func _na_gravura(v: Vector3) -> Vector2:
	return Vector2(inverse_lerp(REGIAO[0], REGIAO[1], v.x), inverse_lerp(REGIAO[2], REGIAO[3], v.z))


## O casco inteiro sem botões, rodinha nem fio.
static func _casco(f: FormaArma) -> void:
	var fundo := Vector3(0, -0.02, 0)
	f.pele([_anel_casco(0.0, 0.0), _anel_casco(0.0, 0.90), _anel_casco(0.005, 0.975), _anel_casco(0.020, 1.0)], [BASE, BASE, BASE], Vector3.ZERO)
	f.pele([_anel_casco(0.020, 1.0), _anel_casco(0.0205, 0.978), _anel_casco(0.0235, 0.978), _anel_casco(0.024, 1.0)], [ESCURO, ESCURO, ESCURO], fundo)
	f.pele([_anel_casco(0.024, 1.0), _anel_casco(PAREDE, 0.997), _anel_cupula(0.985), _anel_cupula(0.93), _anel_cupula(0.80), _anel_cupula(0.60), _anel_cupula(0.36), _anel_cupula(0.0)],
		[CASCO, CASCO, CASCO, CASCO, CASCO, CASCO, CASCO], fundo, [2], _na_gravura)


static func _malha_casco() -> ArrayMesh:
	var f := FormaArma.new()
	_casco(f)
	_vao_da_roda(f)
	_saida_do_fio(f, -1.0)
	_embaixo(f)
	return f.fechar()


## Fenda escura por onde a rodinha aparece e a ponte creme entre os botões, na frente.
static func _vao_da_roda(f: FormaArma) -> void:
	_placa(f, PackedVector2Array([Vector2(-0.0150, -0.088), Vector2(0.0150, -0.088), Vector2(0.0150, -0.016), Vector2(-0.0150, -0.016)]), 0.004, 0.0012, 0.0, ESCURO, ESCURO)
	_placa(f, PackedVector2Array([Vector2(-0.0135, -0.1015), Vector2(0.0135, -0.1015), Vector2(0.0135, -0.0835), Vector2(-0.0135, -0.0835)]), 0.003, 0.0050, 0.002, BOTAO, ESCURO)


## Placa que acompanha a cúpula, com beirada redonda e um vão em volta. pts em (x, z).
static func _placa(f: FormaArma, pts: PackedVector2Array, canto: float, relevo: float, vao: float, tipo: int, tipo_vao: int, desloca := Vector3.ZERO) -> void:
	const N := 30
	# arredonda os cantos (encolhe e cresce) e espalha os pontos por igual
	var redondo := Geometry2D.offset_polygon(Geometry2D.offset_polygon(pts, -canto, Geometry2D.JOIN_MITER)[0], canto, Geometry2D.JOIN_ROUND)[0]
	var total := 0.0
	for i in redondo.size():
		total += redondo[i].distance_to(redondo[(i + 1) % redondo.size()])
	var borda := PackedVector2Array()
	var trecho := 0
	var andou := 0.0
	for k in N:
		var alvo := total * k / N
		while andou + redondo[trecho].distance_to(redondo[(trecho + 1) % redondo.size()]) < alvo:
			andou += redondo[trecho].distance_to(redondo[(trecho + 1) % redondo.size()])
			trecho += 1
		borda.append(redondo[trecho].move_toward(redondo[(trecho + 1) % redondo.size()], alvo - andou))
	var meio := Vector2.ZERO
	for q in borda:
		meio += q / N
	var anel := func(encolhe: float, cresce: float, alto: float) -> PackedVector3Array:
		var r := PackedVector3Array()
		for i in N:
			var reta := (borda[(i + 1) % N] - borda[i - 1]).normalized()
			var fora := Vector2(reta.y, -reta.x)
			if fora.dot(borda[i] - meio) < 0.0:
				fora = -fora
			var q := (borda[i] + fora * cresce).lerp(meio, encolhe)
			# a placa afina para trás e entra lisa na cúpula
			var fino := 1.0 - 0.55 * smoothstep(-0.060, 0.012, q.y)
			r.append(Vector3(q.x, _altura(q.x, q.y) + alto * fino, q.y) - desloca)
		return r
	var dentro := Vector3(meio.x, _altura(meio.x, meio.y) - 0.06, meio.y) - desloca
	if vao > 0.0:
		f.pele([anel.call(0.0, vao, 0.0006), anel.call(0.0, -0.001, 0.0009)], [tipo_vao], dentro)
	var bisel := minf(relevo * 0.55, 0.0042)
	f.pele([anel.call(0.0, 0.0, -0.002), anel.call(0.0, 0.0, relevo - bisel), anel.call(0.0, -bisel * 0.35, relevo - bisel * 0.35), anel.call(0.0, -bisel, relevo),
		anel.call(0.45, -bisel, relevo), anel.call(1.0, 0.0, relevo)], [tipo, tipo, tipo, tipo, tipo], dentro, [2], _na_gravura)


## M1 (lado -1) e M2 (lado 1): cunha larga que começa na beirada da frente e sobe até a cúpula.
static func _contorno_botao(lado: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.append(Vector2(0.0160 * lado, -0.1012))
	for i in 9:
		var p := _planta(PI - lerpf(0.24, 1.50, i / 8.0), 0.94)
		pts.append(Vector2(p.x * lado, p.y))
	pts.append(Vector2(0.0790 * lado, 0.002))
	pts.append(Vector2(0.052 * lado, 0.010))
	pts.append(Vector2(0.0160 * lado, 0.011))
	if lado < 0.0:
		pts.reverse()
	return pts


static func _malha_botao(lado: float) -> ArrayMesh:
	var f := FormaArma.new()
	_placa(f, _contorno_botao(lado), 0.0055, 0.0085, 0.0028, BOTAO, ESCURO, DOBRA)
	return f.fechar()


## Pneu frisado, com os sulcos escuros. A origem é o eixo.
static func _malha_roda(raio := 0.0365) -> ArrayMesh:
	const GOMOS := 15
	var f := FormaArma.new()
	for i in GOMOS:
		var a := TAU * i / GOMOS
		var b := TAU * (i + 0.76) / GOMOS
		var c := TAU * (i + 1.0) / GOMOS
		var p := func(x: float, ang: float, r: float) -> Vector3: return Vector3(x, cos(ang) * r, sin(ang) * r)
		var n := func(ang: float, x := 0.0) -> Vector3: return Vector3(x, cos(ang), sin(ang)).normalized()
		for s: Array in [[-0.0115, 0.86, -0.0080, 1.0, -0.9], [-0.0080, 1.0, 0.0080, 1.0, 0.0], [0.0080, 1.0, 0.0115, 0.86, 0.9]]:
			f.quad([p.call(s[0], a, raio * s[1]), p.call(s[0], b, raio * s[1]), p.call(s[2], b, raio * s[3]), p.call(s[2], a, raio * s[3])],
				[n.call(a, s[4]), n.call(b, s[4]), n.call(b, s[4]), n.call(a, s[4])], RODA, [FormaArma.VAZIO, FormaArma.VAZIO, FormaArma.VAZIO, FormaArma.VAZIO],
				[0.0, 0.0, 0.0, 0.0])
		var m := (b + c) * 0.5
		f.quad([p.call(-0.0105, b, raio * 0.88), p.call(-0.0105, c, raio * 0.88), p.call(0.0105, c, raio * 0.88), p.call(0.0105, b, raio * 0.88)], [n.call(m), n.call(m), n.call(m), n.call(m)], ESCURO)
		for q: Array in [[b, 1.0], [c, -1.0]]:  # paredes do sulco
			var lado: Vector3 = Vector3(0, -sin(q[0]), cos(q[0])) * q[1]
			f.quad([p.call(-0.0085, q[0], raio), p.call(0.0085, q[0], raio), p.call(0.0085, q[0], raio * 0.88), p.call(-0.0085, q[0], raio * 0.88)], [lado, lado, lado, lado], ESCURO)
	return f.fechar()


## Moldura na parede do casco e o reforço de borracha. para: -1 = na frente, 1 = atrás.
static func _saida_do_fio(f: FormaArma, para: float) -> void:
	var z0 := (MEIO_COMPRIMENTO - 0.008) * para
	var aneis: Array[PackedVector3Array] = []
	for c: Vector3 in [Vector3(0.0240, 0.0170, 0.0), Vector3(0.0240, 0.0170, 0.0125), Vector3(0.0205, 0.0140, 0.0165), Vector3(0.0125, 0.0105, 0.0165)]:
		var anel := PackedVector3Array()
		for i in 16:
			var ang := TAU * (i + 0.5) / 16
			anel.append(Vector3(signf(cos(ang)) * pow(absf(cos(ang)), 0.55) * c.x, SAIDA_CABO.y + signf(sin(ang)) * pow(absf(sin(ang)), 0.55) * c.y, z0 + c.z * para))
		aneis.append(anel)
	f.pele(aneis, [CASCO, CASCO, ESCURO], Vector3(0, SAIDA_CABO.y, 0), [1])
	f.mover = Transform3D(Basis(Vector3.UP, 0.0 if para < 0.0 else PI), Vector3.ZERO)
	f.torno(SAIDA_CABO.y, [[-0.108, 0.0118], [-0.120, 0.0118], [-0.121, 0.0100], [-0.125, 0.0100], [-0.126, 0.0112], [-0.134, 0.0105], [-0.138, 0.0085], [-0.138, 0.0]], CABO, 10)
	f.mover = Transform3D.IDENTITY


## Pezinhos e a lente vermelha, que aparecem com o mouse girando no ar.
static func _embaixo(f: FormaArma) -> void:
	for q: Array in [[Vector3(-0.044, 0, -0.066), 0.013, CABO], [Vector3(0.044, 0, -0.066), 0.013, CABO], [Vector3(-0.044, 0, 0.066), 0.013, CABO], [Vector3(0.044, 0, 0.066), 0.013, CABO],
			[Vector3.ZERO, 0.022, ESCURO], [Vector3(0, -0.001, 0), 0.012, LUZ]]:
		f.mover = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), (q[0] as Vector3) + Vector3.DOWN * (MEIO - 0.001))
		f.torno(0.0, [[0.0, q[1]], [-0.0035, float(q[1]) * 0.92], [-0.0035, 0.0]], q[2], 10)
	f.mover = Transform3D.IDENTITY


static func _malha_laco() -> ArrayMesh:
	var f := FormaArma.new()
	var c := Curve3D.new()
	c.bake_interval = 0.018
	c.add_point(SAIDA_CABO, Vector3.ZERO, Vector3(0.0, 0.0, -0.03))
	c.add_point(SAIDA_CABO + Vector3(-0.040, -0.006, -0.092), Vector3(-0.004, 0, 0.042), Vector3(0.004, 0, -0.036))
	c.add_point(SAIDA_CABO + Vector3(0.040, 0.004, -0.092), Vector3(-0.004, 0, -0.036), Vector3(0.004, 0, 0.042))
	c.add_point(SAIDA_CABO, Vector3(0.0, 0.0, -0.03), Vector3.ZERO)
	f.cordao(Array(c.get_baked_points()), Vector3.UP, 0.0078, CABO)
	return f.fechar()
