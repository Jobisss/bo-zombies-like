class_name EscudoNo
extends Node3D
## Apoio do Nó Fantasma (pedido do Jobiss, 23/12): escudo e cura que ele manda para os outros inimigos.
## O escudo segura os tiros até a carga acabar, o tempo passar ou o Nó que mandou cair. É outra coisa
## que a barreira do Curto: esta quebra com tiro. Quem tem a do Curto não recebe esta.
## Rede: o dono escolhe quem recebe e quando quebra; no convidado o tiro gasta a cópia da carga na hora
## e avisa o dono. Custo: 1 desenho por escudo e mais 1 (o cabo) no primeiro instante.

const ALCANCE := 11.0
const TEMPO := 9.0
## Carga = tanto x a vida da criatura comum da onda.
const CARGA := 0.7
const CURA := 0.5
## Só cura quem está abaixo desta fração da vida.
const FERIDO := 0.65
const T_CABO := 0.55
const LARANJA := Color("#FFB347")
const LILAS := Color("#C79BFF")
const VERDE := Color("#7FE0B0")

var z: Zumbi
var fonte: Zumbi
var carga := 0.0
var _carga_cheia := 1.0
var _t := 0.0
var _t_cabo := 0.0
var _estouro := 0.0
var _brilho := 0.0
var _bolha: MeshInstance3D
var _cabo: MeshInstance3D
var _mat: ShaderMaterial
var _mat_cabo: StandardMaterial3D

static var _shader: Shader
static var _esfera: SphereMesh


## O escudo desta criatura (cria na primeira vez).
static func de(criatura: Zumbi) -> EscudoNo:
	if criatura.escudo_no == null:
		var e := EscudoNo.new()
		e.name = "EscudoNo"
		e.z = criatura
		criatura.escudo_no = e
		criatura.add_child(e)
	return criatura.escudo_no


## Quem o Nó pode ajudar agora, do mais perto ao mais longe. ferido = só quem precisa de cura.
static func candidatos(no: Zumbi, ferido: bool, alcance := ALCANCE) -> Array[Zumbi]:
	var l: Array[Zumbi] = []
	for o: Zumbi in no.horda.vivos:
		if not is_instance_valid(o) or o == no or o.morto or o.na_equipe() or o._nascendo > 0.0 or o.is_queued_for_deletion():
			continue
		if no.global_position.distance_to(o.global_position) > alcance:
			continue
		var chefe: Chefes = o.get_node_or_null("Chefe") as Chefes
		if chefe and chefe.qual in ["no_fantasma", "copia_no"]:
			continue
		if ferido:
			if o.vida > o.vida_max * FERIDO:
				continue
		elif chefe and chefe.qual != "ajudante" or o.conexao or o.escudo or is_instance_valid(o.protetor) or (o.escudo_no and o.escudo_no.ligado()):
			continue
		l.append(o)
	l.sort_custom(func(a: Zumbi, b: Zumbi) -> bool:
		return a.global_position.distance_squared_to(no.global_position) < b.global_position.distance_squared_to(no.global_position))
	return l


## O dono: cura quem está ferido e põe escudo nos outros, até "quantos". Devolve quantos ajudou.
static func apoiar(no: Zumbi, quantos: int, vida_comum: float, alcance := ALCANCE) -> int:
	var feitos := 0
	var h := no.horda as HordaRede
	for o in candidatos(no, true, alcance):
		if feitos >= quantos:
			return feitos
		var nova := minf(o.vida + vida_comum * CURA, o.vida_max)
		de(o).curar(nova, no)
		if h:
			h.partida.golpe_chefe(o.get_meta("id_rede"), "cura_no", Vector3(nova, 0, float(no.get_meta("id_rede"))))
		feitos += 1
	for o in candidatos(no, false, alcance):
		if feitos >= quantos:
			return feitos
		var c := vida_comum * CARGA
		de(o).ligar(c, no)
		if h:
			h.partida.golpe_chefe(o.get_meta("id_rede"), "escudo_no", Vector3(c, 0, float(no.get_meta("id_rede"))))
		feitos += 1
	return feitos


## No convidado: o dono ligou (carga > 0) ou quebrou (0) o escudo, ou curou.
static func de_longe(criatura: Zumbi, golpe: String, v: Vector3) -> void:
	if criatura.morto:
		return
	var no: Variant = (criatura.horda as HordaRede).zumbis.get(int(v.z))
	var f: Zumbi = no if is_instance_valid(no) else null
	if golpe == "cura_no":
		(criatura as ZumbiRemoto).curou(v.x)
		de(criatura).curar(v.x, f)
	elif v.x > 0.0:
		de(criatura).ligar(v.x, f)
	else:
		de(criatura).quebrar(false)


func ligado() -> bool:
	return carga > 0.0


func ligar(valor: float, de_quem: Zumbi) -> void:
	_montar()
	fonte = de_quem
	carga = valor
	_carga_cheia = valor
	_t = TEMPO
	_t_cabo = T_CABO
	_estouro = 0.0
	_mat_cabo.albedo_color = LARANJA
	_mat.set_shader_parameter("estouro", 0.0)
	_bolha.visible = true
	set_process(true)


func curar(nova: float, de_quem: Zumbi) -> void:
	_montar()
	z.vida = maxf(z.vida, nova)
	if not ligado():
		fonte = de_quem
	_t_cabo = T_CABO
	_mat_cabo.albedo_color = VERDE
	z._mat.set_shader_parameter("flash", 0.0)
	set_process(true)


## O tiro bateu no escudo. true = ele segurou (também no golpe que o quebra).
func absorver(valor: float) -> bool:
	if carga <= 0.0:
		return false
	if valor <= 0.0:
		return true
	_brilho = 1.0
	carga -= valor
	if z is ZumbiRemoto:
		(z as ZumbiRemoto).partida.golpe((z as ZumbiRemoto).id, {"escudo_no": valor})
		if carga <= 0.0:
			quebrar(false)
	elif carga <= 0.0:
		quebrar(true)
	return true


func quebrar(avisar: bool) -> void:
	if _bolha == null or not _bolha.visible or _estouro > 0.0:
		carga = 0.0
		return
	carga = 0.0
	_estouro = 0.25
	var h := z.horda as HordaRede
	if avisar and h and h.dono and not z.morto:
		h.partida.golpe_chefe(z.get_meta("id_rede"), "escudo_no", Vector3.ZERO)


func _montar() -> void:
	if _bolha:
		return
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform float brilho = 0.0;
uniform float gasto = 0.0;
uniform float estouro = 0.0;
void vertex(){
	VERTEX *= 1.0 + estouro * 0.35;
}
void fragment(){
	float borda = 1.0 - max(dot(NORMAL, VIEW), 0.0);
	// linhas de tela de tubo subindo: é do Nó, não do Curto
	float linha = step(0.72, fract(UV.y * 14.0 - TIME * 1.4));
	ALBEDO = mix(mix(vec3(0.72, 0.5, 1.0), vec3(1.0, 0.45, 0.3), gasto), vec3(1.0), brilho * 0.7);
	ALPHA = (0.16 + 0.7 * borda * borda + 0.3 * linha + 0.3 * brilho) * (1.0 - estouro);
}
"""
		_esfera = SphereMesh.new()
		_esfera.radial_segments = 14
		_esfera.rings = 7
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_bolha = MeshInstance3D.new()
	_bolha.mesh = _esfera
	_bolha.material_override = _mat
	_bolha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolha.position = Vector3.UP * 0.8 * z._esc
	_bolha.scale = Vector3(1.35, 1.75, 1.35) * z._esc
	_bolha.visible = false
	add_child(_bolha)
	_cabo = MeshInstance3D.new()
	_cabo.mesh = BoxMesh.new()
	_mat_cabo = LutaNoFantasma._material(LARANJA)
	_cabo.material_override = _mat_cabo
	_cabo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cabo.visible = false
	add_child(_cabo)
	_cabo.top_level = true


func _process(delta: float) -> void:
	_t_cabo -= delta
	_cabo.visible = _t_cabo > 0.0 and is_instance_valid(fonte)
	if _cabo.visible:
		var de_p := fonte.global_position + Vector3.UP * 1.5
		var ate := z.centro()
		var d := de_p.distance_to(ate)
		if d > 0.1:
			var cima := Vector3.UP if absf(de_p.direction_to(ate).y) < 0.98 else Vector3.RIGHT
			var g := 0.09 * _t_cabo / T_CABO + 0.02
			_cabo.global_transform = Transform3D(Basis.looking_at(ate - de_p, cima).scaled_local(Vector3(g, g, d)), (de_p + ate) * 0.5)
	if _estouro > 0.0:
		_estouro -= delta
		_mat.set_shader_parameter("estouro", clampf(1.0 - _estouro / 0.25, 0.0, 1.0))
		if _estouro <= 0.0:
			_bolha.visible = false
	elif carga > 0.0:
		_t -= delta
		_brilho = maxf(_brilho - delta * 6.0, 0.0)
		_mat.set_shader_parameter("brilho", _brilho)
		_mat.set_shader_parameter("gasto", 1.0 - carga / _carga_cheia)
		var acabou := not is_instance_valid(fonte) or fonte.morto or _t <= 0.0
		if z.morto or (acabou and not z is ZumbiRemoto):
			quebrar(true)
		elif acabou and _t < -3.0:
			quebrar(false)  # o aviso do dono se perdeu com a criatura
	if _t_cabo <= 0.0 and carga <= 0.0 and _estouro <= 0.0:
		_bolha.visible = false
		set_process(false)
