class_name EspiritosLuto
extends Node3D
## Espíritos do Último Adeus (G da LutoGun do 2º turbo): lençóis com o nome de quem se foi, que voam
## até a criatura, batem e recuam. Aqui é só o desenho, feito de trechos de voo prontos: quem manda
## (EspeciaisArmas) escolhe o alvo e avisa cada trecho, e no PC do amigo os mesmos trechos são vistos.

const TAMANHO := 0.36
## Depois da batida ele volta para trás e para cima em RECUO segundos.
const RECUO := 0.34
## Sem trecho novo por este tempo, dá tchau: sobe e some.
const ESPERA := 0.7
const SUMIR := 0.45
const CORES := [Color("#FFFFFF"), Color("#DCCBFF"), Color("#FFD3E6"), Color("#CFF0FF"), Color("#FFF0C2"), Color("#D3FFE4")]

const SHADER := """shader_type spatial;
render_mode unshaded, cull_disabled;
instance uniform vec3 cor : source_color = vec3(1.0);
instance uniform float fase = 0.0;
varying flat int tipo;
varying float sombra;
void vertex() {
	tipo = int(COLOR.r * 4.0 + 0.5);
	// a barra do lençol balança; a cabeça fica firme
	float solto = COLOR.g;
	VERTEX.x += sin(TIME * 11.0 + VERTEX.y * 7.0 + fase) * 0.13 * solto;
	VERTEX.z += (sin(TIME * 9.0 + VERTEX.x * 6.0 + fase) * 0.10 + 0.35) * solto;
	sombra = NORMAL.y * 0.6 - NORMAL.x * 0.5 + 0.30;
}
void fragment() {
	vec3 c = tipo == 1 ? vec3(0.015, 0.011, 0.024) : (tipo == 2 ? vec3(0.83, 0.13, 0.30) : cor);
	ALBEDO = tipo == 0 && sombra < 0.0 ? c * vec3(0.52, 0.42, 0.86) : c;
}
"""

static var _malha: ArrayMesh
static var _material: ShaderMaterial

var _bando: Array[Dictionary] = []


func _ready() -> void:
	_preparar()
	set_process(false)


## Um voo do espírito "i", de um ponto a outro em "tempo" s. bate = no fim acerta alguém e recua.
func trecho(i: int, nome: String, de: Vector3, ate: Vector3, tempo: float, bate: bool) -> void:
	while _bando.size() <= i:
		_bando.append(_nascer(_bando.size()))
	var e := _bando[i]
	var no: Node3D = e["no"]
	if not no.visible:
		no.visible = true
		no.scale = Vector3.ONE * 0.05
		e["tamanho"] = 0.05
	(e["nome"] as Label3D).text = nome
	e.merge({"de": de, "ate": ate, "dur": maxf(tempo, 0.05), "t": 0.0, "bate": bate, "parado": 0.0,
		"meio": meio_do_voo(i, de, ate)}, true)
	set_process(true)


## Onde o espírito fica depois de bater, para o próximo trecho começar dali nos dois lados.
static func recuo(de: Vector3, ate: Vector3) -> Vector3:
	var volta := (de - ate).slide(Vector3.UP)
	return ate + (volta.normalized() if volta.length() > 0.05 else Vector3.BACK) * 1.1 + Vector3.UP * 0.75


## Ponto que puxa a curva do voo: cada um abre para um lado.
static func meio_do_voo(i: int, de: Vector3, ate: Vector3) -> Vector3:
	var d := ate - de
	return (de + ate) * 0.5 + d.cross(Vector3.UP) * (0.32 if i % 2 == 0 else -0.32) + Vector3.UP * minf(d.length() * 0.16, 0.8)


func _process(dt: float) -> void:
	var algum := false
	for i in _bando.size():
		var e := _bando[i]
		var no: Node3D = e["no"]
		if not no.visible:
			continue
		algum = true
		e["t"] += dt
		var antes := no.position
		var u: float = e["t"] / e["dur"]
		var estica := 0.0
		if u < 1.0:
			var k := u * u * (3.0 - 2.0 * u) if not e["bate"] else u * u * (1.7 - 0.7 * u)  # na batida chega acelerando
			no.position = (e["de"] as Vector3).lerp(e["meio"], k).lerp((e["meio"] as Vector3).lerp(e["ate"], k), k)
			estica = 0.28 * smoothstep(0.5, 1.0, u) if e["bate"] else 0.0
		elif e["bate"]:
			var r := clampf((e["t"] - e["dur"]) / RECUO, 0.0, 1.0)
			no.position = (e["ate"] as Vector3).lerp(recuo(e["de"], e["ate"]), 1.0 - (1.0 - r) * (1.0 - r))
			estica = -0.35 * (1.0 - r)  # amassa na pancada
			if r >= 1.0:
				e["parado"] += dt
		else:
			e["parado"] += dt
		var anda := no.position - antes
		if anda.slide(Vector3.UP).length_squared() > 1e-6 and (u < 1.0 or not e["bate"]):
			no.rotation.y = lerp_angle(no.rotation.y, atan2(-anda.x, -anda.z), 1.0 - exp(-12.0 * dt))
		e["tamanho"] = move_toward(e["tamanho"], 1.0, dt * 3.5)
		var tam: float = e["tamanho"]
		var tchau: float = clampf((e["parado"] - ESPERA) / SUMIR, 0.0, 1.0)
		if tchau > 0.0:
			no.position.y += dt * 2.6
			tam *= 1.0 - tchau * tchau
		if tchau >= 1.0:
			no.visible = false
		var corpo: Node3D = e["corpo"]
		corpo.scale = Vector3(1.0 - estica * 0.5, 1.0 - estica * 0.5, 1.0 + estica) * TAMANHO
		corpo.rotation.x = -0.25 - estica
		corpo.position.y = sin(Time.get_ticks_msec() * 0.006 + i * 1.7) * 0.05
		no.scale = Vector3.ONE * maxf(tam, 0.02)
	set_process(algum)


func _nascer(i: int) -> Dictionary:
	var e := amostra(i)
	add_child(e["no"])
	(e["no"] as Node3D).visible = false
	return e


## Espírito montado (também serve para a placa de vídeo já conhecer a pintura: VisualTurbo.aquecer).
static func amostra(i: int, nome := "") -> Dictionary:
	_preparar()
	var no := Node3D.new()
	no.name = "Espirito%d" % i
	var corpo := MeshInstance3D.new()
	corpo.name = "Corpo"
	corpo.mesh = _malha
	corpo.material_override = _material
	corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	corpo.scale = Vector3.ONE * TAMANHO
	corpo.set_instance_shader_parameter("cor", CORES[i % CORES.size()])
	corpo.set_instance_shader_parameter("fase", i * 2.1)
	no.add_child(corpo)
	var l := Label3D.new()
	l.name = "Nome"
	l.text = nome
	l.font = EfeitoEspecial.fonte()
	l.font_size = 56
	l.outline_size = 18
	l.pixel_size = 0.0036
	l.modulate = CORES[i % CORES.size()]
	l.outline_modulate = EfeitoEspecial.TINTA
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	l.position.y = 0.50
	no.add_child(l)
	return {"no": no, "corpo": corpo, "nome": l, "tamanho": 0.05, "parado": 0.0, "t": 0.0, "dur": 1.0, "bate": false}


static func _preparar() -> void:
	if _malha:
		return
	_malha = _fazer_malha()
	_material = ShaderMaterial.new()
	_material.shader = Shader.new()
	_material.shader.code = SHADER


## Lençol de fantasma com 1 m de altura mais ou menos, olhando para -Z. Cor do vértice: R = tinta
## (0 pano, 1 escuro, 2 rosa, em quartos), G = quanto balança.
static func _fazer_malha() -> ArrayMesh:
	const LADOS := 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ponto := func(j: int, k: int) -> Vector3:
		var perfil: Vector2 = [Vector2(0.0, 0.62), Vector2(0.26, 0.56), Vector2(0.42, 0.38), Vector2(0.46, 0.12),
			Vector2(0.45, -0.16), Vector2(0.50, -0.42)][j]
		var a := TAU * k / LADOS
		var barra := (0.13 if k % 2 == 0 else -0.10) if j == 5 else 0.0  # pontas da barra
		return Vector3(cos(a) * perfil.x, perfil.y + barra, sin(a) * perfil.x)
	for j in 5:
		for k in LADOS:
			for q: Vector2i in [Vector2i(j, k), Vector2i(j + 1, k), Vector2i(j + 1, k + 1), Vector2i(j, k), Vector2i(j + 1, k + 1), Vector2i(j, k + 1)]:
				var p: Vector3 = ponto.call(q.x, q.y)
				st.set_color(Color(0, clampf((0.05 - p.y) * 1.7, 0.0, 1.0), 0))
				st.set_normal((p * Vector3(1.0, 0.55, 1.0)).normalized())
				st.add_vertex(p)
	# olhos compridos, boca aberta e bochechas, meio palmo na frente do pano
	_mancha(st, Vector3(-0.17, 0.30, -0.42), 0.075, 0.125, 1)
	_mancha(st, Vector3(0.17, 0.30, -0.42), 0.075, 0.125, 1)
	_mancha(st, Vector3(0.0, 0.06, -0.485), 0.085, 0.115, 1)
	_mancha(st, Vector3(-0.29, 0.14, -0.385), 0.065, 0.04, 2)
	_mancha(st, Vector3(0.29, 0.14, -0.385), 0.065, 0.04, 2)
	# bracinhos para a frente
	for lado: float in [-1.0, 1.0]:
		var ombro := Vector3(lado * 0.40, 0.06, -0.12)
		var mao := Vector3(lado * 0.50, 0.16, -0.68)
		for k in 6:
			var a := TAU * k / 6.0
			var b := TAU * (k + 1) / 6.0
			var na := Vector3(cos(a), sin(a), 0)
			var nb := Vector3(cos(b), sin(b), 0)
			for v: Array in [[ombro + na * 0.13, na], [mao + na * 0.085, na], [mao + nb * 0.085, nb], [ombro + na * 0.13, na],
					[mao + nb * 0.085, nb], [ombro + nb * 0.13, nb], [mao + na * 0.085, na], [mao + Vector3(0, 0, -0.07), Vector3.FORWARD], [mao + nb * 0.085, nb]]:
				st.set_color(Color.BLACK)
				st.set_normal(v[1])
				st.add_vertex(v[0])
	st.index()
	return st.commit()


## Oval de 8 lados encostado no pano, virado para fora.
static func _mancha(st: SurfaceTool, c: Vector3, rx: float, ry: float, tipo: int) -> void:
	var fora := Vector3(c.x, 0.0, c.z).normalized()
	var lado := Vector3.UP.cross(fora).normalized()
	for k in 8:
		for q: Vector3 in [Vector3.ZERO, _borda(k, rx, ry), _borda(k + 1, rx, ry)]:
			st.set_color(Color(tipo / 4.0, 0, 0))
			st.set_normal(fora)
			st.add_vertex(c + lado * q.x + Vector3.UP * q.y + fora * (0.055 if q == Vector3.ZERO else 0.02))


static func _borda(k: int, rx: float, ry: float) -> Vector3:
	return Vector3(cos(TAU * k / 8.0) * rx, sin(TAU * k / 8.0) * ry, 0.0)
