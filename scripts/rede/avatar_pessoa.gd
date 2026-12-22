class_name AvatarPessoa
extends Node3D
## Uma das pessoas da equipe (modelos de dados/npcs) de corpo inteiro e em movimento: os outros
## jogadores na partida e os personagens do menu. Os 8 modelos têm o mesmo esqueleto de 22 ossos em
## "T", mas só 4 têm animação em pé e nenhum corre ou segura arma. Por isso a pose é calculada aqui:
## pés e mãos vão para um ponto e o joelho e o cotovelo se ajeitam (dois ossos por membro).
## Serve igual para os 8 e custa 1 desenho por pessoa, mais a arma.
## Frente do nó = -Z, como o Jogador. O modelo olha para +Z, por isso o "corpo" fica girado.

enum Pose { SOLTO, ARMADO, CAIDO, FANTASMA }

const OSSOS := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head",
	"LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]
const VEL_CORRER := 6.5
## Passo: metros por volta completa das pernas (andando e correndo).
const PASSADA := Vector2(1.5, 2.6)
const MOLE := 12.0
## Golpe: por onde a mão passa, em relação ao peito (x + = esquerda, z + = frente): começo e fim.
const GOLPES := {
	"direita_esquerda": [Vector3(-0.46, 0.06, 0.16), Vector3(0.36, -0.08, 0.26)],
	"esquerda_direita": [Vector3(0.36, 0.0, 0.2), Vector3(-0.48, -0.02, 0.2)],
	"diagonal_desce": [Vector3(-0.42, 0.34, 0.12), Vector3(0.32, -0.32, 0.26)],
	"diagonal_sobe": [Vector3(0.32, -0.32, 0.22), Vector3(-0.42, 0.32, 0.18)],
	"cima_baixo": [Vector3(-0.16, 0.46, 0.06), Vector3(-0.05, -0.34, 0.36)],
	"faca": [Vector3(-0.2, -0.05, 0.1), Vector3(-0.02, 0.02, 0.56)],
}
static var _shader_fantasma: Array[Shader] = []

## Para onde anda (local: x = direita, z = frente positiva), em m/s.
var andar := Vector2.ZERO
var pose := Pose.SOLTO
var agachado := false
var no_ar := false
## Olhar para cima/baixo (radianos, + = para cima).
var mira := 0.0
var recarregando := false
## Só no menu: comemora de braço levantado quando fica pronto.
var acenando := false
## A arma saiu da mão (Mouse Bumerangue voando).
var arma_fora := false

var malha: MeshInstance3D
var material: ShaderMaterial
var arma: Node3D
var _corpo: Node3D
var _esq: Skeleton3D
var _osso: Dictionary = {}  # nome -> índice
var _pai: PackedInt32Array = []
var _solto: PackedVector3Array = []  # posição de cada osso em relação ao pai
var _g: Array[Quaternion] = []  # giro de cada osso no espaço do corpo
var _p: PackedVector3Array = []  # posição de cada osso no espaço do corpo
var _fase := randf() * TAU
var _t := randf() * 10.0
var _anda := 0.0
var _abaixa := 0.0
var _golpe := ""
var _golpe_t := 0.0
var _golpe_dur := 0.34
var _mat_fantasma: ShaderMaterial
var _coice := 0.0
var _rec := 0.0
var _mira_suave := 0.0
var _dir := Vector2(0, 1)
var _duas_maos := true
var _ponta := 0.5  # do cabo até a boca da arma
var _alto := 0.0


func _init(pessoa := "bia") -> void:
	var arquivo := String(PessoaNpc.PESSOAS[pessoa]["arquivo"])
	_corpo = Node3D.new()
	_corpo.name = "Corpo"
	_corpo.rotation.y = PI
	add_child(_corpo)
	var cena := PessoaNpc._cena(arquivo).instantiate() as Node3D
	_corpo.add_child(cena)
	for ap in cena.find_children("*", "AnimationPlayer", true, false):
		ap.free()
	malha = cena.find_children("*", "MeshInstance3D", true, false)[0]
	material = PessoaNpc._material(arquivo)
	malha.material_override = material
	malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a pose sai da caixa do "T": sem folga, agachado ou caído sumiria na beira da tela
	malha.extra_cull_margin = 0.6
	_esq = cena.find_children("*", "Skeleton3D", true, false)[0]
	for nome: String in OSSOS:
		var i := _esq.find_bone(nome)
		_osso[nome] = i
	for i in _esq.get_bone_count():
		_pai.append(_esq.get_bone_parent(i))
		_solto.append(_esq.get_bone_rest(i).origin)
		_g.append(Quaternion.IDENTITY)
		_p.append(_esq.get_bone_global_rest(i).origin)
	_alto = _p[_osso["Hips"]].y


func _process(delta: float) -> void:
	_t += delta
	var vel := andar.length()
	_anda = move_toward(_anda, clampf(vel / 2.0, 0.0, 1.0), delta * 6.0)
	if vel > 0.2:
		_dir = _dir.slerp(andar / vel, 1.0 - exp(-MOLE * delta)) if _dir.length() > 0.1 else andar / vel
	var corre := clampf((vel - 3.0) / (VEL_CORRER - 3.0), 0.0, 1.0)
	_fase = fmod(_fase + delta * vel / lerpf(PASSADA.x, PASSADA.y, corre) * TAU, TAU)
	var k := 1.0 - exp(-MOLE * delta)
	var baixo := 1.0 if pose == Pose.CAIDO else (0.62 if agachado else 0.0)
	_abaixa = lerpf(_abaixa, baixo, k)
	if _golpe != "":
		_golpe_t += delta
		if _golpe_t >= _golpe_dur:
			_golpe = ""
	_coice = move_toward(_coice, 0.0, delta * 7.0)
	_rec = move_toward(_rec, 1.0 if recarregando else 0.0, delta * 5.0)
	_mira_suave = lerpf(_mira_suave, clampf(mira, -1.2, 1.2), k)
	if is_instance_valid(arma):
		arma.visible = pose != Pose.FANTASMA and not arma_fora
	_posar(corre)
	var assombra := pose == Pose.FANTASMA
	malha.material_override = _fantasma() if assombra else material
	_corpo.rotation.x = 0.14 if assombra else 0.0
	_corpo.position.y = 0.3 + sin(_t * 1.7) * 0.07 if assombra else 0.0


## Tranco do tiro nos braços.
func coice() -> void:
	_coice = 1.0


## Golpe de corpo a corpo: os nomes são os de GolpesKatana, mais "faca" (estocada).
func golpear(nome: String, dur: float) -> void:
	_golpe = nome if GOLPES.has(nome) else "cima_baixo"
	_golpe_t = 0.0
	_golpe_dur = maxf(dur, 0.2)


## A lâmina está passando na frente agora (é quando ela deixa rastro).
func cortando() -> bool:
	var k := _golpe_t / _golpe_dur
	return _golpe != "" and is_instance_valid(arma) and arma.visible and k > 0.22 and k < 0.7


## Mesma pessoa, transparente e brilhando na borda, sumindo para baixo. Duas passadas: a 1ª só marca a
## frente do corpo, para não aparecer um braço por dentro do outro.
func _fantasma() -> ShaderMaterial:
	if _mat_fantasma:
		return _mat_fantasma
	if _shader_fantasma.is_empty():
		for fragmento: String in ["ALBEDO = vec3(0.0); ALPHA = 0.0;", """
	float cinza = dot(texture(pele, UV).rgb, vec3(0.3, 0.55, 0.15));
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	ALBEDO = mix(vec3(0.30, 0.52, 0.72), vec3(0.86, 1.0, 0.97), clamp(cinza * 1.5 + borda * 0.8, 0.0, 1.0));
	ALPHA = (0.5 + 0.45 * borda) * smoothstep(0.1, 0.85, v_alto);
	ALPHA *= smoothstep(0.7, 1.7, length(VERTEX));  // colado na câmera não tampa a tela"""]:
			var sh := Shader.new()
			sh.code = """shader_type spatial;
render_mode unshaded, cull_back, blend_mix, shadows_disabled, %s;
uniform sampler2D pele : source_color, filter_linear_mipmap;
varying float v_alto;
void vertex() {
	vec4 p = MODEL_MATRIX * vec4(VERTEX, 1.0);
	v_alto = p.y - NODE_POSITION_WORLD.y;
	float solto = 1.0 - smoothstep(0.0, 0.9, v_alto);
	p.x += sin(TIME * 3.0 + v_alto * 9.0) * 0.045 * solto;
	p.z += cos(TIME * 2.6 + v_alto * 8.0) * 0.045 * solto;
	VERTEX = (inverse(MODEL_MATRIX) * p).xyz;
}
void fragment() {%s
}
""" % ["depth_draw_always" if _shader_fantasma.is_empty() else "depth_draw_never", fragmento]
			_shader_fantasma.append(sh)
	_mat_fantasma = ShaderMaterial.new()
	_mat_fantasma.shader = _shader_fantasma[0]
	var cor := ShaderMaterial.new()
	cor.shader = _shader_fantasma[1]
	cor.set_shader_parameter("pele", material.get_shader_parameter("pele"))
	_mat_fantasma.next_pass = cor
	return _mat_fantasma


## Troca a arma da mão. no: modelo com o cano para -Z (dono passa a ser o avatar); null = mãos livres.
## caixa: AABB do modelo, para achar o cabo e acertar o tamanho.
func por_arma(no: Node3D, caixa := AABB(), curta := false) -> void:
	if is_instance_valid(arma):
		arma.queue_free()
	arma = null
	_duas_maos = not curta
	if no == null:
		return
	arma = Node3D.new()
	arma.name = "Arma"
	_corpo.add_child(arma)
	var esc := minf(1.0, (0.34 if curta else 0.78) / maxf(caixa.size.z, 0.05))
	no.scale *= esc
	no.rotation.y += PI
	# o cabo fica no terço de trás do modelo, um pouco abaixo do meio
	var cabo := caixa.get_center() + Vector3(0, -caixa.size.y * 0.12, caixa.size.z * (0.24 if curta else 0.2))
	no.position = -(Basis(Vector3.UP, PI) * cabo) * esc
	_ponta = caixa.size.z * (0.74 if curta else 0.7) * esc
	arma.add_child(no)
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Ponta da arma no mundo (clarão e traço do tiro).
func cano() -> Vector3:
	if is_instance_valid(arma):
		return arma.global_transform * Vector3(0, 0.03, _ponta)
	return global_position + Vector3(0, 1.3, 0)


# ------------------------------------------------------------------ a pose
func _girar(nome: String, g: Quaternion) -> void:
	var i: int = _osso[nome]
	_g[i] = g


## Recalcula onde ficou o osso (depois de girar os de cima).
func _onde(nome: String) -> Vector3:
	var i: int = _osso[nome]
	var pai := _pai[i]
	if pai >= 0:
		_p[i] = _p[pai] + _g[pai] * _solto[i]
	return _p[i]


func _posar(corre: float) -> void:
	var s := sin(_fase)
	var respira := sin(_t * 1.8) * 0.006
	var anda := _anda * (1.0 - _abaixa * 0.3)
	# quadril: sobe e desce duas vezes por passada; desce ao agachar; ajoelha caído
	var altura := _alto - 0.02 + respira - 0.035 * absf(s) * anda * (1.0 + corre)
	altura = lerpf(altura, _alto * 0.42, _abaixa)
	if no_ar:
		altura += 0.03
	var quadril := Vector3(sin(_fase) * 0.018 * anda, altura, -0.05 * _abaixa)
	_p[_osso["Hips"]] = quadril
	var inclina := 0.05 * anda + 0.2 * corre * anda * _dir.y + 0.22 * _abaixa
	if pose == Pose.CAIDO:
		inclina += 0.12 + sin(_t * 2.6) * 0.04
	var gira := s * 0.09 * anda
	_girar("Hips", Quaternion.from_euler(Vector3(inclina * 0.4, gira, s * 0.03 * anda)))
	# tronco: divide a inclinação e um pedaço da mira
	var armado := pose == Pose.ARMADO or pose == Pose.CAIDO
	var curva := inclina * 0.25 - _mira_suave * (0.16 if armado else 0.0)
	var torce := -0.10 if armado and _duas_maos else 0.0
	for k in 3:
		var nome: String = ["Spine", "Spine1", "Spine2"][k]
		_onde(nome)
		_girar(nome, Quaternion.from_euler(Vector3(inclina * 0.4 + curva * (k + 1), gira * (0.3 - 0.4 * k) + torce * (k + 1), 0)))
	# cabeça: olha para onde mira, sem balançar com o corpo
	_onde("Neck")
	_girar("Neck", Quaternion.from_euler(Vector3(-_mira_suave * 0.5 + inclina * 0.4, 0, 0)))
	_onde("Head")
	var cabeca := Vector3(-_mira_suave * 0.85, 0, 0)
	if not armado:
		cabeca += Vector3(sin(_t * 0.9) * 0.04, sin(_t * 0.45) * 0.18, 0)
	if pose == Pose.CAIDO:
		cabeca.x += 0.15
	_girar("Head", Quaternion.from_euler(cabeca))
	_pernas(corre, anda)
	if pose == Pose.FANTASMA:
		_bracos_fantasma()
	elif armado and is_instance_valid(arma):
		_bracos_armados()
	else:
		_bracos_soltos(anda, corre)
	_esq.set_bone_pose_position(_osso["Hips"], quadril)
	for i in _g.size():
		var pai := _pai[i]
		_esq.set_bone_pose_rotation(i, _g[i] if pai < 0 else _g[pai].inverse() * _g[i])


func _pernas(corre: float, anda: float) -> void:
	var passo := lerpf(0.27, 0.5, corre) * anda
	var erguer := lerpf(0.1, 0.24, corre) * anda
	for lado: String in ["Left", "Right"]:
		var x := 1.0 if lado == "Left" else -1.0
		var f := _fase + (0.0 if lado == "Left" else PI)
		var coxa := _onde(lado + "UpLeg")
		var no_chao: Vector3 = _esq.get_bone_global_rest(_osso[lado + "Foot"]).origin
		# o pé anda na direção do movimento (de lado e de costas também): vai pelo ar, volta no chão
		var vai := -cos(f) * passo
		var sobe := maxf(sin(f), 0.0) * erguer
		var pe := Vector3(no_chao.x + _dir.x * -vai + x * 0.05 * _abaixa, no_chao.y + sobe, no_chao.z + _dir.y * vai)
		var bico := 0.35 * maxf(sin(f), 0.0) * anda
		if pose == Pose.CAIDO:
			# ajoelhado: um joelho no chão, o outro pé na frente
			pe = Vector3(no_chao.x + x * 0.04, 0.07, -0.42) if lado == "Right" else Vector3(no_chao.x + 0.06, no_chao.y, 0.26)
			bico = 1.2 if lado == "Right" else 0.0
		elif agachado or _abaixa > 0.05:
			pe.z += _abaixa * (0.2 if lado == "Left" else -0.16)
			bico += _abaixa * (0.0 if lado == "Left" else 0.5)
		if pose == Pose.FANTASMA:
			pe = no_chao + Vector3(0, 0.1, -0.3 - 0.06 * sin(_t * 2.3 + x))
			bico = 1.1
		if no_ar and pose != Pose.FANTASMA:
			pe = Vector3(no_chao.x, no_chao.y + (0.22 if lado == "Left" else 0.1), 0.12 if lado == "Left" else -0.14)
			bico = 0.4
		_membro(lado + "UpLeg", lado + "Leg", lado + "Foot", coxa, pe, Vector3(x * 0.12, 0.1, 1.0))
		_girar(lado + "Foot", Quaternion.from_euler(Vector3(bico, x * 0.08, 0)))
		_onde(lado + "ToeBase")
		_girar(lado + "ToeBase", _g[_osso[lado + "Foot"]] * Quaternion.from_euler(Vector3(-bico * 0.6, 0, 0)))


## Braços para a frente, mãos caídas: "buuu".
func _bracos_fantasma() -> void:
	for lado: String in ["Left", "Right"]:
		var x := 1.0 if lado == "Left" else -1.0
		var ombro := _ombro(lado, 0.2)
		var mao := ombro + Vector3(x * -0.02, 0.02 + sin(_t * 2.1 + x) * 0.05, _alcance(lado) * 0.86)
		_membro(lado + "Arm", lado + "ForeArm", lado + "Hand", ombro, mao, Vector3(x * 0.7, -0.6, 0.0))
		_girar(lado + "Hand", _g[_osso[lado + "ForeArm"]] * Quaternion(Vector3.RIGHT, 0.9))


func _bracos_soltos(anda: float, corre: float) -> void:
	for lado: String in ["Left", "Right"]:
		var x := 1.0 if lado == "Left" else -1.0
		var ombro := _ombro(lado, 0.0)
		var comp := _alcance(lado)
		var balanco := cos(_fase + (0.0 if lado == "Left" else PI)) * anda
		var mao := ombro + Vector3(x * (0.13 + 0.02 * corre), -comp * lerpf(0.94, 0.62, corre * anda),
			balanco * lerpf(0.2, 0.34, corre) + 0.05 + 0.2 * corre * anda)
		mao.y += sin(_t * 1.8 + x) * 0.004
		if acenando and lado == "Right":
			mao = ombro + Vector3(-0.2 + sin(_t * 9.0) * 0.08, comp * 0.8, 0.1)
		_membro(lado + "Arm", lado + "ForeArm", lado + "Hand", ombro, mao, Vector3(x * 0.5, -0.2, -1.0))
		_girar(lado + "Hand", _g[_osso[lado + "ForeArm"]])


func _bracos_armados() -> void:
	var peito := _p[_osso["Spine2"]]
	var gm := Quaternion(Vector3.RIGHT, -_mira_suave)
	var ombros := peito + Vector3(0, 0.13, 0)
	var balanco := Vector3(sin(_fase) * 0.012, absf(sin(_fase)) * 0.014, 0) * _anda
	var cabo := Vector3(-0.09, -0.07, 0.27) if _duas_maos else Vector3(-0.04, 0.0, 0.4)
	cabo += balanco + Vector3(0, 0.02, -0.07) * _coice
	var giro := gm * Quaternion(Vector3.RIGHT, -0.16 * _coice + 0.35 * _rec)
	if _golpe != "":
		# arma o braço, corta depressa e volta para a posição de guarda
		var k := _golpe_t / _golpe_dur
		var de: Vector3 = GOLPES[_golpe][0]
		var ate: Vector3 = GOLPES[_golpe][1]
		var passa := smoothstep(0.24, 0.58, k)
		var mao := de.lerp(ate, passa) + Vector3(0, 0, 0.24 * sin(passa * PI))
		var forca := smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.68, 1.0, k))
		cabo = cabo.lerp(mao, forca)
		var aponta := (mao + Vector3(0.09, 0.0, 0.1)).normalized()
		giro = giro.slerp(gm * Quaternion(Vector3.BACK, aponta), forca)
	var direita := ombros + gm * cabo
	arma.position = direita
	arma.quaternion = giro
	var frente := Vector3(0.05, 0.0, 0.25) if _duas_maos else Vector3(0.05, -0.04, 0.0)
	var esquerda := direita + giro * frente
	# recarga: a mão esquerda desce até a cintura e volta com o pente
	var busca := _rec * (0.5 - 0.5 * cos(_t * 7.0))
	esquerda = esquerda.lerp(_p[_osso["Hips"]] + Vector3(0.2, 0.08, 0.14), busca)
	for lado: String in ["Left", "Right"]:
		var x := 1.0 if lado == "Left" else -1.0
		var ombro := _ombro(lado, 0.25)
		var mao := esquerda if lado == "Left" else direita
		_membro(lado + "Arm", lado + "ForeArm", lado + "Hand", ombro, mao, Vector3(x * 0.55, -1.0, -0.15))
		_girar(lado + "Hand", _g[_osso[lado + "ForeArm"]])


## Ombro: clavícula acompanha o tronco e vai um pouco para a frente segurando arma.
func _ombro(lado: String, frente: float) -> Vector3:
	var x := 1.0 if lado == "Left" else -1.0
	_onde(lado + "Shoulder")
	_girar(lado + "Shoulder", _g[_osso["Spine2"]] * Quaternion(Vector3.UP, -x * frente))
	return _onde(lado + "Arm")


func _alcance(lado: String) -> float:
	return _solto[_osso[lado + "ForeArm"]].length() + _solto[_osso[lado + "Hand"]].length()


## Dois ossos (coxa+canela, braço+antebraço) de "de" até "ate"; "lado" = para onde o joelho aponta.
func _membro(a: String, b: String, c: String, de: Vector3, ate: Vector3, lado: Vector3) -> void:
	var oa := _solto[_osso[b]]
	var ob := _solto[_osso[c]]
	var la := oa.length()
	var lb := ob.length()
	var d := ate - de
	var dist := clampf(d.length(), absf(la - lb) + 0.01, la + lb - 0.004)
	d = d.normalized()
	var fora := (lado - d * lado.dot(d)).normalized()
	var cos_a := clampf((la * la + dist * dist - lb * lb) / (2.0 * la * dist), -1.0, 1.0)
	var meio := de + d * (cos_a * la) + fora * (sqrt(1.0 - cos_a * cos_a) * la)
	var fim := de + d * dist
	_girar(a, _apontar(oa, meio - de, fora))
	_onde(b)
	_girar(b, _apontar(ob, fim - meio, fora))
	_onde(c)


## Giro que leva a direção do osso em "T" para a direção pedida, com o joelho virado para "fora".
## Braço: a referência é o cotovelo para trás; perna: o joelho para a frente.
static func _apontar(repouso: Vector3, quer: Vector3, fora: Vector3) -> Quaternion:
	var r := repouso.normalized()
	var ref := Vector3(0, 0, 1) if absf(r.y) > absf(r.x) else Vector3(0, 0, -1)
	var q := quer.normalized()
	var x0 := (ref - r * ref.dot(r)).normalized()
	var x1 := (fora - q * fora.dot(q)).normalized()
	var de := Basis(x0, r, x0.cross(r))
	var para := Basis(x1, q, x1.cross(q))
	return (para * de.transposed()).get_rotation_quaternion()
