class_name CorpoPartido
extends Node3D
## Criatura partida em duas pelo Corte Real da Fibra Laser, exatamente no plano por onde o feixe passou.
## Barato para a GT 710: nada de cortar malha. A malha dela é desenhada duas vezes, com a pose em que
## estava, e o shader joga fora o lado que não é daquela metade. A tampa do corte também sai do shader:
## onde se vê o avesso da pele, ele pinta a carne no plano do corte. Cada metade é um corpo físico.

const ESPERA := 0.09  # s com o risco aceso antes de escorregar
const VIDA := 3.2
const AFUNDA := 1.0

static var _shader: Shader

var metades: Array[RigidBody3D] = []
var _mats: Array[ShaderMaterial] = []
var _vel: Array[Vector3] = []
var _t := 0.0


## Lado do plano que esta metade guarda (1 ou -1), a tampa e a beira em brasa.
static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = Zumbi.shader().code.replace("cull_back", "cull_disabled").replace("/*PARTIDO*/", """
uniform float metade = 1.0;
uniform float beira = 1.0;
varying vec3 v_olho;
""").replace("void vertex() {", """void vertex() {
	v_olho = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;""").replace("void fragment() {", """void fragment() {
	if ((dot(v_corpo, talho.xyz) - talho.w) * metade < 0.0) discard;""").replace("/*MIOLO*/", """if (!FRONT_FACING) {
		// pelo buraco do corte só se vê o avesso: é ali que a tampa apareceria. p = o ponto dela nesta linha
		vec3 raio = v_corpo - v_olho;
		float k = (talho.w - dot(v_olho, talho.xyz)) / dot(raio, talho.xyz);
		vec3 p = v_olho + raio * k;
		float r = length((p - dot(p, talho.xyz) * talho.xyz) - centro_corte);
		vec3 carne = vec3(0.62, 0.030, 0.085);
		if (r < 0.105) carne = vec3(0.80, 0.075, 0.14);
		if (r < 0.052) carne = vec3(0.96, 0.80, 0.72);
		if (r < 0.026) carne = vec3(0.72, 0.18, 0.20);
		// onde o avesso está quase no plano é a beira da pele: em brasa
		float fundo = abs(dot(v_corpo, talho.xyz) - talho.w);
		carne = mix(carne, vec3(1.0, 0.10, 0.34), step(fundo, 0.030 * beira));
		carne = mix(carne, vec3(1.0, 0.86, 0.92), step(fundo, 0.013 * beira));
		ALBEDO = mix(carne, vec3(1.0, 0.45, 0.62), beira * beira * 0.45);
	}""").replace("uniform float beira = 1.0;", "uniform float beira = 1.0;\nuniform vec3 centro_corte = vec3(0.0);")
	return _shader


static func amostra() -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	var m := ShaderMaterial.new()
	m.shader = shader()
	mi.material_override = m
	return mi


## n e d: o plano no espaço do esqueleto dela. Devolve null se o corte passou fora do corpo.
static func partir(z: Zumbi, n: Vector3, d: float, rumo: Vector3) -> CorpoPartido:
	var lados := [_pontos(z, n, d, 1.0), _pontos(z, n, d, -1.0)]
	if (lados[0] as PackedVector3Array).size() < 6 or (lados[1] as PackedVector3Array).size() < 6:
		return null
	var c := CorpoPartido.new()
	c.name = "Partido"
	c.top_level = true
	z.add_child(c)
	c.global_transform = Transform3D.IDENTITY
	c._montar(z, n, d, rumo, lados)
	return c


## Cantos das caixas de cada osso que ficam deste lado do plano (os do outro lado vão para o plano).
static func _pontos(z: Zumbi, n: Vector3, d: float, lado: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var no_plano := PackedVector3Array()
	var dentro := false
	for osso in ModeloZumbi.NOMES_OSSOS.size():
		var caixa := ModeloZumbi.caixa_osso(z.tipo, osso)
		if caixa.size == Vector3.ZERO or z._esq.get_bone_pose_scale(osso).x < 0.1:
			continue
		var pose := z._esq.get_bone_global_pose(osso)
		var fora := PackedVector3Array()
		var aqui := 0
		for k in 8:
			var p := pose * caixa.get_endpoint(k)
			var s := (p.dot(n) - d) * lado
			if s >= 0.0:
				pts.append(p)
				aqui += 1
			else:
				fora.append(p - n * (s * lado))
		if aqui > 0:
			dentro = true
			no_plano.append_array(fora)
	if dentro:
		pts.append_array(no_plano)
	return pts


func _montar(z: Zumbi, n: Vector3, d: float, rumo: Vector3, lados: Array) -> void:
	var esq := z._esq
	var lugar := esq.global_transform
	var meio_corte := Vector3.ZERO
	var tronco := esq.get_bone_global_pose(Zumbi.Osso.RAIZ).origin.lerp(esq.get_bone_global_pose(Zumbi.Osso.CABECA).origin, 0.5)
	meio_corte = tronco - n * (tronco.dot(n) - d)
	# corte atravessado: o meio da carne é onde a espinha cruza o plano
	var raiz := esq.get_bone_global_pose(Zumbi.Osso.RAIZ).origin
	var cab := esq.get_bone_global_pose(Zumbi.Osso.CABECA).origin
	var desce := (cab - raiz).dot(n)
	if absf(desce) > 0.02:
		meio_corte = raiz + (cab - raiz) * clampf((d - raiz.dot(n)) / desce, -0.6, 1.4)
		meio_corte -= n * (meio_corte.dot(n) - d)
	for i in 2:
		var lado := 1.0 if i == 0 else -1.0
		var pts: PackedVector3Array = lados[i]
		var meio := Vector3.ZERO
		for p in pts:
			meio += p
		meio /= pts.size()
		var corpo := RigidBody3D.new()
		corpo.name = "Metade%d" % i
		corpo.collision_layer = 0
		corpo.collision_mask = 1
		corpo.mass = 20.0
		corpo.linear_damp = 0.2
		corpo.angular_damp = 1.4
		corpo.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		corpo.center_of_mass = meio
		var forma := CollisionShape3D.new()
		var casca := ConvexPolygonShape3D.new()
		# um pouco menor que as caixas, que sobram em volta da malha
		var menor := PackedVector3Array()
		for p in pts:
			menor.append(meio + (p - meio) * 0.86)
		casca.points = menor
		forma.shape = casca
		corpo.add_child(forma)
		var mi := MeshInstance3D.new()
		mi.name = "Malha"
		mi.mesh = z._malha.mesh
		mi.skin = z._malha.skin
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := z._mat.duplicate() as ShaderMaterial
		mat.shader = shader()
		mat.set_shader_parameter("talho", Vector4(n.x, n.y, n.z, d))
		mat.set_shader_parameter("talho_quente", 1.0)
		mat.set_shader_parameter("metade", lado)
		mat.set_shader_parameter("flash", 0.0)
		mat.set_shader_parameter("centro_corte", meio_corte - n * meio_corte.dot(n))
		mi.material_override = mat
		corpo.add_child(mi)
		add_child(corpo)
		corpo.global_transform = lugar
		corpo.freeze = true
		mi.skeleton = mi.get_path_to(esq)
		metades.append(corpo)
		_mats.append(mat)
		# a de cima escorrega pelo corte; as duas abrem para lados opostos
		var fora := (lugar.basis * n) * lado
		var escorre := rumo.slide(lugar.basis * n).normalized() if rumo.length() > 0.01 else Vector3.ZERO
		_vel.append(fora * (1.5 if fora.y > -0.2 else 0.5) + escorre * (1.0 if fora.y > 0.0 else 0.15) + Vector3.UP * maxf(fora.y, 0.0) * 0.8)
	# o que estava pendurado nos ossos (tocos de membro, por exemplo) vai com a metade dele
	for anexo: BoneAttachment3D in z._anexos.values():
		for filho in anexo.get_children():
			if filho is MeshInstance3D and filho.visible:
				var lado := (lugar.affine_inverse() * (filho as Node3D).global_position).dot(n) - d
				filho.reparent(metades[0 if lado > 0.0 else 1])
	z._visual.visible = false


func _physics_process(dt: float) -> void:
	var antes := _t
	_t += dt
	if antes < ESPERA and _t >= ESPERA:
		for i in 2:
			var c := metades[i]
			c.freeze = false
			c.linear_velocity = _vel[i]
			var fora := _vel[i].slide(Vector3.UP)
			c.angular_velocity = Vector3.UP.cross(fora) * (1.1 if i == 0 else 0.9) + Vector3(randf_range(-0.6, 0.6), randf_range(-0.8, 0.8), randf_range(-0.6, 0.6))
	if antes < VIDA and _t >= VIDA:
		for c in metades:
			c.freeze = true
			c.collision_mask = 0
	if _t > VIDA:
		for c in metades:
			c.global_position.y -= dt * 0.55
	for m in _mats:
		m.set_shader_parameter("beira", maxf(1.0 - _t / 1.8, 0.12))
		m.set_shader_parameter("talho_quente", maxf(1.0 - _t / 2.2, 0.15))
	if _t > VIDA + AFUNDA:
		queue_free()
