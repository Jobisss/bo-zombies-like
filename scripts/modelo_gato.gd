class_name ModeloGato
extends Node3D
## O Gato em 3D (dados/npcs/gato.glb, feito por ferramentas/gerar_gato.py para combinar com os
## retratos). Aqui ficam o corpo, as poses e o rosto; quem decide o que ele faz é o GatoNpc.
## As poses são números (altura do quadril, giros da coluna, lugar de cada pata) que se misturam:
## trocar de pose anda de uma para a outra sem corte, e as patas ficam firmes no chão.
## O rosto é um desenho por cima da cabeça: 8 olhares e 8 bocas em gato_rosto.png.
## Frente = +Z. Custo: 1 desenho do gato + 1 da sombra, 5,2 mil triângulos.

const ARQUIVO := "gato"
## Ordem dos quadros de gato_rosto.png (ferramentas/gerar_gato.py, rosto()).
enum Olho { CALMO, FELIZ, BRAVO, SURPRESO, TRISTE, FECHADO, SORRINDO, DECIDIDO }
enum Boca { TORTA, FELIZ, TRISTE, FALA, BOCEJO, LINGUA, NEUTRA, MIADO }
## Expressão do diálogo (as mesmas dos retratos) -> [olhar, boca].
const EXPRESSOES := {
	"": [Olho.CALMO, Boca.TORTA], "feliz": [Olho.FELIZ, Boca.FELIZ], "bravo": [Olho.BRAVO, Boca.TRISTE],
	"surpreso": [Olho.SURPRESO, Boca.NEUTRA], "assustado": [Olho.SURPRESO, Boca.TRISTE],
	"triste": [Olho.TRISTE, Boca.TRISTE], "preocupado": [Olho.TRISTE, Boca.NEUTRA],
	"determinado": [Olho.DECIDIDO, Boca.NEUTRA],
}
## Uma pose. quadril = altura e frente; giros em graus (negativo = levanta a frente);
## mao / pe = lugar das patas da esquerda (a direita espelha); rabo = [quanto encosta no chão, quanto ergue, volta].
const POSES := {
	"em_pe": {"quadril": Vector2(0.262, -0.130), "giros": [0.0, 0.0, 0.0, 0.0, 0.0], "mao": Vector3(0.056, 0.035, 0.125),
		"pe": Vector3(0.070, 0.035, -0.170), "rabo": [0.0, 0.0, 0.0]},
	"sentado": {"quadril": Vector2(0.128, -0.115), "giros": [-40.0, -10.0, -4.0, 26.0, 28.0], "mao": Vector3(0.040, 0.035, 0.115),
		"pe": Vector3(0.094, 0.035, 0.005), "rabo": [1.0, 0.0, 235.0]},
	"deitado": {"quadril": Vector2(0.108, -0.120), "giros": [3.0, -3.0, -2.0, -3.0, 5.0], "mao": Vector3(0.050, 0.035, 0.215),
		"pe": Vector3(0.098, 0.035, -0.045), "rabo": [1.0, 0.0, 200.0]},
	"dormindo": {"quadril": Vector2(0.104, -0.120), "giros": [3.0, 3.0, 8.0, 34.0, -26.0], "mao": Vector3(0.046, 0.035, 0.180),
		"pe": Vector3(0.098, 0.035, -0.045), "rabo": [1.0, 0.0, 240.0]},
	"espreguicando": {"quadril": Vector2(0.285, -0.150), "giros": [26.0, 6.0, -12.0, -14.0, -12.0], "mao": Vector3(0.056, 0.035, 0.245),
		"pe": Vector3(0.070, 0.035, -0.190), "rabo": [0.0, 12.0, 0.0]},
	"arrepiado": {"quadril": Vector2(0.285, -0.090), "giros": [-16.0, 14.0, 20.0, -6.0, -10.0], "mao": Vector3(0.056, 0.035, 0.060),
		"pe": Vector3(0.070, 0.035, -0.120), "rabo": [0.0, 22.0, 0.0]},
}
const GESTOS := {"lamber": 3.6, "bocejar": 1.9, "espreguicar": 2.6, "piscar_lento": 1.5, "orelha": 0.35, "miar": 0.7, "susto": 0.9}
const TRONCO := ["quadril", "coluna", "peito", "pescoco", "cabeca"]
const SOMBRA_R := 0.30
const LUZ_CADA := 0.4
## Daqui para longe (m) da câmera ele fica parado: nada é calculado.
const LONGE := 26.0
## Cor do pelo, na ordem das variantes da peça "Gato" (alfa 0 = o laranja da textura).
const PELAGENS := [Color(1, 1, 1, 0), Color(0.42, 0.38, 0.46, 1), Color(1.25, 1.25, 1.38, 1), Color(2.1, 2.05, 1.95, 1)]

var pose := "sentado"
## 0 parado, 1 andando, 2 correndo.
var andando := 0.0
## Para onde olha (no mundo); INF = para a frente.
var olhar := Vector3.INF
var expressao := ""
var falando := false
var pelagem := 0
var material: ShaderMaterial
var malha: MeshInstance3D
var gesto := ""

var _esq: Skeleton3D
var _osso := {}
var _pai := {}
var _solto := {}  # lugar do osso em relação ao pai, na malha parada
var _lugar := {}  # lugar do osso na malha parada
var _g := {}  # giro de cada osso no corpo
var _p := {}  # lugar de cada osso no corpo
var _v := {}  # pose misturada
var _t := randf() * 20.0
var _fase := 0.0
var _gesto_t := 0.0
var _olha := Vector2.ZERO  # giro da cabeça (lado, cima)
var _pisca := 2.0
var _t_luz := 0.0
var _t_orelha := 3.0
static var _shader: Shader
static var _mat_sombra: StandardMaterial3D


func _init() -> void:
	name = "ModeloGato"


func _ready() -> void:
	var cena: PackedScene = load("%s/%s.glb" % [PessoaNpc.PASTA, ARQUIVO])
	if cena == null:
		push_warning("Falta o modelo do gato")
		set_process(false)
		return
	var corpo := cena.instantiate() as Node3D
	add_child(corpo)
	malha = corpo.find_children("*", "MeshInstance3D", true, false)[0]
	material = _novo_material()
	material.set_shader_parameter("pelagem", PELAGENS[clampi(pelagem, 0, PELAGENS.size() - 1)])
	malha.material_override = material
	malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malha.extra_cull_margin = 0.4
	malha.visibility_range_end = PessoaNpc.ALCANCE
	malha.set_meta("pessoa", true)  # fora dos lotes do Construtor
	_esq = corpo.find_children("*", "Skeleton3D", true, false)[0]
	for i in _esq.get_bone_count():
		var n := _esq.get_bone_name(i)
		var pai := _esq.get_bone_parent(i)
		_osso[n] = i
		_pai[n] = _esq.get_bone_name(pai) if pai >= 0 else ""
		_solto[n] = _esq.get_bone_rest(i).origin
		_lugar[n] = _esq.get_bone_global_rest(i).origin
		_g[n] = Basis()
		_p[n] = _lugar[n]
	_v = (POSES[pose] as Dictionary).duplicate(true)
	_por_sombra()
	_posar(0.0)
	_rosto(0.0)


## Faz uma coisa rápida por cima da pose (GESTOS diz quanto dura).
func fazer(nome: String) -> void:
	if gesto == "" or nome in ["susto", "miar"]:
		gesto = nome
		_gesto_t = 0.0


func ponto_da_boca() -> Vector3:
	return to_global(_p.get("cabeca", Vector3(0, 0.45, 0.2)) + Vector3(0, 0.02, 0.1))


func _process(delta: float) -> void:
	_t += delta
	if gesto != "":
		_gesto_t += delta
		if _gesto_t >= float(GESTOS[gesto]):
			gesto = ""
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(global_position) > LONGE * LONGE:
		return
	_t_luz -= delta
	if _t_luz <= 0.0:
		_t_luz = LUZ_CADA + randf() * 0.2
		Zumbi.aplicar_luz(material, global_position + Vector3(0, 0.45, 0))
	_posar(delta)
	_rosto(delta)


# ------------------------------------------------------------------ corpo
func _posar(delta: float) -> void:
	var nome := "em_pe" if andando > 0.05 else pose
	if gesto == "espreguicar" and _gesto_t < 1.9:
		nome = "espreguicando"
	elif gesto == "susto":
		nome = "arrepiado"
	var alvo: Dictionary = POSES[nome]
	var k := 1.0 - exp(-delta * (16.0 if gesto == "susto" else 7.0)) if delta > 0.0 else 1.0
	for c in ["quadril", "mao", "pe"]:
		_v[c] = _v[c].lerp(alvo[c], k)
	for c in ["giros", "rabo"]:
		for i in (_v[c] as Array).size():
			_v[c][i] = lerpf(_v[c][i], alvo[c][i], k)
	var respira := sin(_t * (1.3 if pose == "dormindo" else 2.1))
	var giros: Array = (_v["giros"] as Array).duplicate()
	var quadril := Vector3(0, _v["quadril"].x + 0.0018 * respira, _v["quadril"].y)
	var lado := [0.0, 0.0, 0.0, 0.0, 0.0]
	var tomba := [0.0, 0.0, 0.0, 0.0, 0.0]
	giros[2] += 0.9 * respira
	giros[3] -= 0.6 * respira
	var mao := [_v["mao"], _v["mao"]]
	var pe := [_v["pe"], _v["pe"]]
	for q: Array in [mao, pe]:
		q[1] = (q[1] as Vector3) * Vector3(-1, 1, 1)
	var pulso := [0.0, 0.0]
	var anda := clampf(andando, 0.0, 1.0)
	var corre := clampf(andando - 1.0, 0.0, 1.0)
	if anda > 0.0:
		_fase = fmod(_fase + delta * lerpf(9.0, 15.0, corre), TAU)
		var largo := lerpf(0.055, 0.095, corre) * anda
		for i in 2:
			# diagonal: mão esquerda com pé direito
			var fm := _fase + PI * i
			var fp := fm + PI + 0.35
			mao[i] += Vector3(-0.014 * (1 - 2 * i) * anda, maxf(sin(fm), 0.0) * 0.050 * anda, cos(fm) * largo)
			pe[i] += Vector3(-0.012 * (1 - 2 * i) * anda, maxf(sin(fp), 0.0) * 0.042 * anda, cos(fp) * largo)
			pulso[i] = maxf(sin(fm), 0.0) * 50.0 * anda
		quadril.y += (0.006 * sin(_fase * 2.0) - 0.010) * anda
		lado[0] = 4.0 * sin(_fase) * anda
		lado[2] = -7.0 * sin(_fase) * anda
		lado[4] = 3.0 * sin(_fase) * anda
		giros[3] += 6.0 * anda
		giros[4] -= 4.0 * anda
	_mexer_cabeca(delta, giros, lado, tomba)
	# lambe a mão esquerda
	if gesto == "lamber":
		var f := smoothstep(0.0, 0.45, _gesto_t) * (1.0 - smoothstep(3.1, 3.6, _gesto_t))
		var vai := sin(_gesto_t * 9.0)
		mao[0] = (mao[0] as Vector3).lerp(Vector3(0.030, 0.262 + 0.008 * vai, 0.205), f)
		pulso[0] = lerpf(pulso[0], 70.0, f)
		giros[3] += 14.0 * f
		giros[4] += (16.0 + 7.0 * vai) * f
		lado[4] = lerpf(lado[4], 8.0, f)
		tomba[4] += 6.0 * f
	elif gesto == "bocejar":
		var f := sin(clampf(_gesto_t / 1.9, 0.0, 1.0) * PI)
		giros[4] -= 20.0 * f
	elif gesto == "miar":
		giros[4] -= 9.0 * sin(clampf(_gesto_t / 0.7, 0.0, 1.0) * PI)
	elif gesto == "susto":
		quadril.y += 0.10 * sin(clampf(_gesto_t / 0.3, 0.0, 1.0) * PI)
	# tronco
	var giro := Basis()
	for i in TRONCO.size():
		var n: String = TRONCO[i]
		giro = giro * Basis(Vector3.UP, deg_to_rad(lado[i])) * Basis(Vector3.RIGHT, deg_to_rad(giros[i])) \
			* Basis(Vector3.BACK, deg_to_rad(tomba[i]))
		_g[n] = giro
		_p[n] = quadril if i == 0 else _p[_pai[n]] + _g[_pai[n]] * _solto[n]
		_girar(n, giro)
	_esq.set_bone_pose_position(_osso["quadril"], quadril)
	for i in 2:
		var s := "e" if i == 0 else "d"
		_perna("braco_" + s, "antebraco_" + s, "mao_" + s, mao[i], Vector3(0.10 - 0.2 * i, 0, -1), pulso[i])
		_perna("coxa_" + s, "canela_" + s, "pe_" + s, pe[i], Vector3(0.35 - 0.7 * i, 0.25, 1), 0.0)
		_orelha(s, 1.0 - 2.0 * i, delta)
	_mexer_rabo(anda)


func _mexer_cabeca(delta: float, giros: Array, lado: Array, tomba: Array) -> void:
	var quer := Vector2.ZERO
	if olhar != Vector3.INF and pose != "dormindo" and gesto not in ["lamber", "espreguicar"]:
		var d := to_local(olhar) - Vector3(0, 0.45, 0.1)
		if d.length() > 0.05:
			quer.x = clampf(rad_to_deg(atan2(d.x, d.z)), -75.0, 75.0)
			quer.y = clampf(rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())), -25.0, 42.0)
			if absf(rad_to_deg(atan2(d.x, d.z))) > 125.0:
				quer = Vector2.ZERO  # atrás dele: não torce o pescoço
	elif pose != "dormindo" and andando < 0.05:
		quer = Vector2(26.0 * sin(_t * 0.31) * sin(_t * 0.83), 5.0 * sin(_t * 0.47))
	_olha = _olha.lerp(quer, 1.0 - exp(-delta * 5.0))
	lado[3] += _olha.x * 0.40
	lado[4] += _olha.x * 0.60
	giros[3] -= _olha.y * 0.35
	giros[4] -= _olha.y * 0.65
	if falando:
		giros[4] += 2.4 * sin(_t * 9.0)
		tomba[4] += 3.5 * sin(_t * 3.1)
	if expressao == "surpreso" or expressao == "assustado":
		giros[4] -= 5.0


func _orelha(s: String, x: float, delta: float) -> void:
	if x > 0.0:
		_t_orelha -= delta
		if _t_orelha <= 0.0:
			_t_orelha = randf_range(2.5, 7.0)
			if gesto == "":
				fazer("orelha")
	var tras := 0.0
	match expressao:
		"bravo", "assustado":
			tras = 1.0
		"triste", "preocupado":
			tras = 0.6
	if gesto == "susto":
		tras = 1.0
	var mexe := sin(_gesto_t / 0.35 * TAU) * 14.0 if gesto == "orelha" and x > 0.0 else 0.0
	var b := Basis(Vector3.BACK, deg_to_rad(-x * (20.0 * tras + mexe))) * Basis(Vector3.RIGHT, deg_to_rad(-16.0 * tras))
	_esq.set_bone_pose_rotation(_osso["orelha_" + s], b.get_rotation_quaternion())


## Coxa, canela e pata: a pata vai para "alvo" (no corpo) e o joelho dobra para o lado de "dobra".
func _perna(a: String, b: String, c: String, alvo: Vector3, dobra: Vector3, pulso: float) -> void:
	var pai: String = _pai[a]
	var ini: Vector3 = _p[pai] + _g[pai] * _solto[a]
	var l1: float = (_solto[b] as Vector3).length()
	var l2: float = (_solto[c] as Vector3).length()
	var d := alvo - ini
	var dist := maxf(d.length(), 0.001)
	var estica := maxf(1.0, dist / (l1 + l2) * 1.001)  # não alcança: a perna cresce um pouco, a pata não sai do chão
	l1 *= estica
	l2 *= estica
	dist = clampf(dist, absf(l1 - l2) + 0.002, l1 + l2 - 0.0001)
	var rumo := d.normalized()
	dobra = dobra.lerp(Vector3(signf(dobra.x), 0.55, -0.7), smoothstep(0.20, 0.13, ini.y) if a.begins_with("braco") else 0.0)  # deitado: cotovelo para fora
	var ao_lado := (dobra - rumo * dobra.dot(rumo)).normalized()
	var ca := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var meio := ini + (rumo * ca + ao_lado * sqrt(1.0 - ca * ca)) * l1
	var fim := ini + rumo * dist
	_g[a] = _virar(_solto[b], meio - ini, _g[pai])
	_g[b] = _virar(_solto[c], fim - meio, _g[a])
	_girar(a, _g[a])
	_girar(b, _g[b])
	_esq.set_bone_pose_position(_osso[b], _solto[b] * estica)
	_esq.set_bone_pose_position(_osso[c], _solto[c] * estica)
	_g[c] = Basis(Vector3.RIGHT, deg_to_rad(pulso))  # pata plana no chão
	_girar(c, _g[c])


## Giro que leva a direção "de" (malha parada) para "para", torcendo o mínimo a partir do pai.
func _virar(de: Vector3, para: Vector3, base: Basis) -> Basis:
	return Basis(Quaternion((base * de).normalized(), para.normalized())) * base


func _girar(n: String, giro: Basis) -> void:
	var pai: String = _pai[n]
	var antes: Basis = _g[pai] if pai != "raiz" and pai != "" else Basis()
	_esq.set_bone_pose_rotation(_osso[n], (antes.inverse() * giro).get_rotation_quaternion())


func _mexer_rabo(anda: float) -> void:
	var bravo := expressao == "bravo"
	var dorme := pose == "dormindo"
	var vel := 5.5 if bravo else (1.1 if dorme else 1.7)
	var forca := 13.0 if bravo else (2.0 if dorme else 7.0)
	var r: Array = _v["rabo"]
	var chao: float = r[0]
	var ergue := Basis(Vector3.RIGHT, deg_to_rad(r[1]))
	var onde: Vector3 = _p["quadril"] + _g["quadril"] * _solto["rabo1"]
	var antes: Basis = _g["quadril"]
	for i in 6:
		var n := "rabo%d" % (i + 1)
		var parte: Vector3 = _solto["rabo%d" % (i + 2)] if i < 5 else Vector3(0, 0.062, 0.003)
		var comp := parte.length()
		var onda := sin(_t * vel - i * 0.75) * forca * (0.3 + i * 0.18) * (1.0 - 0.4 * anda)
		# no ar segue a curva da malha; no chão desce até encostar e dá a volta no corpo
		var no_ar := Basis(Vector3.BACK, deg_to_rad(onda)) * (ergue * parte)
		var volta := deg_to_rad(r[2] * (i + 0.6) / 5.6 + onda * 0.6)
		var desce := clampf((0.034 - onde.y) / comp, -0.85, 0.5)
		var deitado := Vector3(sin(volta), 0, -cos(volta)) * sqrt(1.0 - desce * desce) + Vector3.UP * desce
		var rumo := no_ar.normalized().slerp(deitado.normalized(), chao)
		var g := _virar(parte, rumo, antes)
		_esq.set_bone_pose_rotation(_osso[n], (antes.inverse() * g).get_rotation_quaternion())
		antes = g
		onde += rumo * comp


# ------------------------------------------------------------------ rosto
func _rosto(delta: float) -> void:
	var e: Array = EXPRESSOES.get(expressao, EXPRESSOES[""])
	var olho: int = e[0]
	var boca: int = e[1]
	_pisca -= delta
	if _pisca <= 0.0:
		_pisca = randf_range(2.2, 5.5)
	if pose == "dormindo" or _pisca < 0.13:
		olho = Olho.FECHADO
	if falando:
		boca = [Boca.FALA, boca, Boca.MIADO, boca][int(_t * 9.0) % 4]
	match gesto:
		"lamber":
			olho = Olho.SORRINDO
			boca = Boca.LINGUA
		"bocejar":
			if _gesto_t > 0.25 and _gesto_t < 1.6:
				olho = Olho.FECHADO
				boca = Boca.BOCEJO
		"espreguicar":
			olho = Olho.SORRINDO
		"piscar_lento":
			olho = Olho.FECHADO if _gesto_t > 0.2 and _gesto_t < 1.2 else Olho.FELIZ
			boca = Boca.FELIZ
		"miar":
			boca = Boca.MIADO
		"susto":
			olho = Olho.SURPRESO
			boca = Boca.MIADO
	material.set_shader_parameter("olho", float(olho))
	material.set_shader_parameter("boca", float(boca))


## Mesma luz das pessoas (PessoaNpc._material), mais o rosto por cima do pelo.
static func _novo_material() -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform sampler2D pele : source_color, filter_linear_mipmap;
uniform sampler2D rosto : source_color, filter_linear_mipmap;
uniform vec4 pelagem = vec4(1.0, 1.0, 1.0, 0.0);
uniform float olho = 0.0;
uniform float boca = 0.0;
uniform vec3 luz_amb = vec3(0.82);
uniform vec3 luz_cor = vec3(0.32);
uniform vec3 luz_dir = vec3(0.35, 0.85, 0.4);
varying vec3 v_luz;
varying float v_beira;
void vertex() {
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float d = max(dot(n, normalize(luz_dir)), 0.0);
	v_luz = luz_amb * (0.76 + 0.24 * (n.y * 0.5 + 0.5)) + luz_cor * d;
}
void fragment() {
	vec3 cor = texture(pele, UV).rgb;
	cor = mix(cor, min(dot(cor, vec3(0.45, 0.45, 0.1)) * pelagem.rgb, vec3(0.95)), pelagem.a);
	if (COLOR.r > 0.02 && UV2.x > 0.0 && UV2.x < 1.0 && UV2.y > 0.0 && UV2.y < 1.0) {
		// em cima os olhos, embaixo a boca; 4 quadros por linha, 2 linhas de cada
		float baixo = step(0.5, UV2.y);
		float q = floor(mix(olho, boca, baixo) + 0.5);
		vec2 dentro = clamp(vec2(UV2.x, UV2.y * 2.0 - baixo), vec2(0.008), vec2(0.992));
		vec2 cel = vec2(mod(q, 4.0), floor(q / 4.0) + baixo * 2.0);
		vec4 f = textureGrad(rosto, (cel + dentro) * 0.25, dFdx(UV2) * vec2(0.25, 0.5), dFdy(UV2) * vec2(0.25, 0.5));
		cor = mix(cor, f.rgb, f.a * smoothstep(0.02, 0.3, COLOR.r));
	}
	cor = mix(cor, vec3(0.95, 0.86, 0.72), COLOR.b);
	ALBEDO = min(cor * v_luz * 1.28, cor * 1.12 + 0.03);
}
"""
	var m := ShaderMaterial.new()
	m.shader = _shader
	for n: Array in [["pele", ARQUIVO], ["rosto", ARQUIVO + "_rosto"]]:
		var img := (load("%s/%s.png" % [PessoaNpc.PASTA, n[1]]) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
		m.set_shader_parameter(n[0], ImageTexture.create_from_image(img))
	return m


## Mancha macia no chão, como a das criaturas.
func _por_sombra() -> void:
	if _mat_sombra == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0.08, 0.05, 0.14, 0.55), Color(0.08, 0.05, 0.14, 0.0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_mat_sombra = StandardMaterial3D.new()
		_mat_sombra.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_sombra.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_sombra.albedo_texture = t
		_mat_sombra.texture_repeat = false  # repetindo, a borda do quadrado aparece
	var q := QuadMesh.new()
	q.size = Vector2(SOMBRA_R * 1.5, SOMBRA_R * 2.2)
	q.orientation = PlaneMesh.FACE_Y
	q.material = _mat_sombra
	var s := MeshInstance3D.new()
	s.name = "Sombra"
	s.mesh = q
	s.position.y = 0.008
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.visibility_range_end = 20.0
	s.set_meta("pessoa", true)
	add_child(s)
