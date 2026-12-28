class_name CorteLaser
extends Node3D
## O que a Fibra Laser deixa no mundo: o risco em brasa nas paredes e no chão (esfria do branco ao
## rosa e vira carvão), as faíscas, a queimadura na pele das criaturas e, no "Corte Real" (G), a
## criatura partida em duas no caminho do feixe (CorpoPartido).
## Só visual, um para todos os jogadores: duas MultiMesh opacas que andam na placa de vídeo. O nó
## dorme quando não há nada aceso.

const RISCOS := 220
const FAISCAS := 110
const VIDA_RISCO := 5.0
const VIDA_CORTE := 11.0
const PASSO_RISCO := 0.05  # m entre um pedaço do risco e o seguinte
const QUEIMADURAS := 6  # pontos por criatura
const VIDA_QUEIMA := 5.0
const MAX_PARTIDOS := 8
const NUNCA := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)

## Instância: X = metade do comprimento no rumo do risco, Y = meia largura, Z = para fora da parede.
## INSTANCE_CUSTOM: nascimento, duração, semente, corte do G.
const RISCO := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
uniform float t = 0.0;
varying vec2 q;
varying flat vec4 dado;
varying flat vec2 medida;
float acaso(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	dado = vec4(t - INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w);
	medida = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	q = VERTEX.xy * medida;
	if (dado.x < 0.0 || dado.x > dado.y) VERTEX = vec3(0.0);
}
void fragment() {
	float r = medida.y;
	float d = length(vec2(max(abs(q.x) - (medida.x - r), 0.0), q.y)) / r;
	// beirada roída, em quadradinhos
	float grao = acaso(floor(q * 90.0) + dado.z * 91.0);
	float resta = 1.0 - smoothstep(0.72, 1.0, dado.x / dado.y);
	d += grao * 0.22;
	if (d > resta) discard;
	float quente = exp(-dado.x * mix(1.7, 0.75, dado.w)) * (1.12 - abs(q.y) / r - grao * 0.22) + (grao - 0.5) * 0.10;
	vec3 cor = vec3(0.018, 0.007, 0.030);
	if (quente > 0.10) cor = vec3(0.20, 0.004, 0.055);
	if (quente > 0.24) cor = vec3(0.90, 0.012, 0.21);
	if (quente > 0.48) cor = vec3(1.0, 0.17, 0.36);
	if (quente > 0.72) cor = vec3(1.0, 0.86, 0.90);
	ALBEDO = cor;
	ALPHA = 1.0;
}
"""
## Faísca que cai e quica no nada. Instância: X = nascimento, duração, tamanho; Y = velocidade;
## Z = cor (0 = rosa, 1 = branca, 2 = fumaça). Tudo no shader.
const FAISCA := """shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
uniform float t = 0.0;
varying vec2 q;
varying flat float k;
varying flat float tipo;
void vertex() {
	float idade = t - MODEL_MATRIX[0].x;
	k = idade / max(MODEL_MATRIX[0].y, 0.001);
	float vivo = step(0.0, k) * step(k, 1.0) * step(0.001, MODEL_MATRIX[0].y);
	tipo = MODEL_MATRIX[2].x;
	vec3 v0 = MODEL_MATRIX[1].xyz;
	float cai = tipo > 1.5 ? -0.5 : 9.0;
	vec3 p = MODEL_MATRIX[3].xyz + v0 * idade - vec3(0.0, 0.5 * cai * idade * idade, 0.0);
	vec3 c = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	float tam = MODEL_MATRIX[0].z * vivo;
	q = VERTEX.xy;
	if (tipo > 1.5) {
		tam *= 0.35 + 0.9 * smoothstep(0.0, 0.4, k);
		VERTEX = c + vec3(VERTEX.xy * tam, 0.0);
	} else {
		vec3 rumo = mat3(VIEW_MATRIX) * (v0 - vec3(0.0, cai * idade, 0.0));
		vec2 r2 = normalize(rumo.xy + vec2(0.0001, 0.0));
		float estica = clamp(length(rumo) * 0.45, 1.0, 3.2);
		VERTEX = c + vec3((r2 * VERTEX.x * estica + vec2(-r2.y, r2.x) * VERTEX.y * 0.55) * tam * (1.0 - k * 0.6), 0.0);
	}
}
void fragment() {
	float r = length(q);
	if (tipo > 1.5) {
		// bolinha de fumaça que se rasga
		if (r > 0.95 || r < smoothstep(0.45, 1.0, k)) discard;
		ALBEDO = vec3(0.20, 0.11, 0.22);
	} else {
		if (abs(q.x) + abs(q.y) > 1.0) discard;
		vec3 rosa = mix(vec3(1.0, 0.10, 0.34), vec3(1.0, 0.62, 0.10), tipo);
		ALBEDO = r < 0.45 * (1.0 - k) ? vec3(1.0, 0.95, 0.90) : mix(rosa, vec3(0.45, 0.01, 0.10), k * k);
	}
	ALPHA = 1.0;
}
"""

static var _mats: Array[ShaderMaterial] = []
static var _unico: CorteLaser

var _grupos: Array[MultiMeshInstance3D] = []
var _proximo: Array[int] = [0, 0]
var _t := 0.0
var _ate := 0.0
## quem atira -> {ponto, normal, quando}: o fim do risco que está sendo feito.
var _pontas := {}
## criatura -> [{osso, local, nasce, liga}]
var _queimadas := {}
## criatura -> {n, d, dir, ate}: se morrer até lá, é partida neste plano (no espaço dela).
var _condenadas := {}
var _partidos: Array = []


static func de(no: Node) -> CorteLaser:
	var tela := no.get_viewport()
	if not is_instance_valid(_unico) or _unico.is_queued_for_deletion() or _unico.get_parent() != tela:
		if is_instance_valid(_unico):
			_unico.queue_free()
		_unico = CorteLaser.new()
		_unico.name = "CorteLaser"
		tela.add_child(_unico)
	return _unico


func _init() -> void:
	_preparar()
	for i in 2:
		var g := _grupo(i, [RISCOS, FAISCAS][i])
		add_child(g)
		_grupos.append(g)


func _ready() -> void:
	top_level = true
	_acordar(_ate > _t)


## Parado e pequeno, para a placa de vídeo já conhecer as pinturas (VisualTurbo.aquecer).
static func amostra() -> Node3D:
	_preparar()
	var raiz := Node3D.new()
	for i in 2:
		var g := _grupo(i, 1)
		g.multimesh.set_instance_transform(0, Transform3D(Vector3(0.01, 1000, 0), Vector3(0, 0.01, 0), Vector3(0, 0, 0.01), Vector3.ZERO))
		if i == 0:
			g.multimesh.set_instance_custom_data(0, Color(0, 1000, 0, 0))
		raiz.add_child(g)
	raiz.add_child(FeixeLaser.amostra())
	raiz.add_child(CorpoPartido.amostra())
	raiz.add_child(CorteObjetos.amostra())
	return raiz


# ------------------------------------------------------------------ risco nas paredes
## O feixe de "quem" está batendo aqui. Emenda com o ponto anterior se for a mesma parede.
func riscar(quem: Variant, ponto: Vector3, normal: Vector3, corte := false) -> void:
	_comecar()
	var larga := 0.034 if corte else 0.021
	var antes: Dictionary = _pontas.get(quem, {})
	var emenda: bool = not antes.is_empty() and _t - float(antes["quando"]) < 0.18 and (antes["normal"] as Vector3).dot(normal) > 0.98 \
		and absf(((antes["ponto"] as Vector3) - ponto).dot(normal)) < 0.03
	if emenda:
		var anda := (antes["ponto"] as Vector3).distance_to(ponto)
		if anda < PASSO_RISCO:
			# parado: o mesmo lugar continua em brasa
			antes["quando"] = _t
			if _t - float(antes["posto"]) > 0.16:
				antes["posto"] = _t
				_risco(ponto, ponto, normal, larga * 1.35, corte)
			return
		_risco(antes["ponto"], ponto, normal, larga, corte)
	else:
		_risco(ponto, ponto, normal, larga, corte)
	_pontas[quem] = {"ponto": ponto, "normal": normal, "quando": _t, "posto": _t}


## O feixe saiu da parede: o próximo risco não emenda com este.
func levantar(quem: Variant) -> void:
	_pontas.erase(quem)


func _risco(a: Vector3, b: Vector3, normal: Vector3, larga: float, corte: bool) -> void:
	var x := b - a
	var meia := x.length() * 0.5 + larga
	x = x.slide(normal).normalized() if x.length() > 0.001 else normal.cross(Vector3(0.31, 0.77, 0.55)).normalized()
	var y := normal.cross(x)
	var dura := VIDA_CORTE if corte else VIDA_RISCO
	var i := _por(0, Transform3D(x * meia, y * larga, normal, (a + b) * 0.5 + normal * (0.008 + 0.0006 * (_proximo[0] % 5))))
	_grupos[0].multimesh.set_instance_custom_data(i, Color(_t, dura * randf_range(0.9, 1.0), randf(), 1.0 if corte else 0.0))
	_ate = maxf(_ate, _t + dura)


# ------------------------------------------------------------------ faíscas
## Faíscas saindo da superfície; "fumaca" = quantas bolinhas de fumaça junto.
func faiscar(ponto: Vector3, normal: Vector3, quantas: int, forca := 1.0, fumaca := 0) -> void:
	_comecar()
	for i in quantas:
		var v := (normal * randf_range(0.5, 1.5) + Vector3(randf_range(-1, 1), randf_range(-0.3, 1.2), randf_range(-1, 1))) * 1.9 * forca
		var dura := randf_range(0.18, 0.42)
		_por(1, Transform3D(Vector3(_t, dura, randf_range(0.014, 0.028)), v, Vector3(1.0 if i % 3 == 0 else 0.0, 0, 0), ponto + normal * 0.02))
		_ate = maxf(_ate, _t + dura)
	for i in fumaca:
		var dura := randf_range(0.45, 0.8)
		_por(1, Transform3D(Vector3(_t, dura, randf_range(0.022, 0.042)), normal * 0.25 + Vector3(randf_range(-0.15, 0.15), randf_range(0.35, 0.7), randf_range(-0.15, 0.15)),
			Vector3(2, 0, 0), ponto + normal * 0.03))
		_ate = maxf(_ate, _t + dura)


# ------------------------------------------------------------------ criaturas
## O feixe passou aqui na pele: a marca fica presa no osso e anda com a criatura.
func queimar(z: Variant, ponto: Vector3, rumo: Vector3) -> void:
	if not is_instance_valid(z) or not z is Zumbi or z.so_visual or is_instance_valid(z.protetor):
		return
	_comecar()
	var esq := (z as Zumbi)._esq
	var lista: Array = _queimadas.get(z, [])
	var local := esq.global_transform.affine_inverse() * ponto
	var fundo := (esq.global_basis.inverse() * rumo).normalized()
	(z as Zumbi)._mat.set_shader_parameter("brasa_rumo", fundo)
	var osso := (z as Zumbi).osso_do_ponto(local)
	var pose := esq.get_bone_global_pose(osso)
	var base := pose
	var liga := false
	if not lista.is_empty():
		var ultimo: Dictionary = lista[-1]
		if _t - float(ultimo["nasce"]) < 0.25:
			# a dor sacode a cabeça a cada golpe: sem essa média, o risco reto sairia em zigue-zague
			if osso == ultimo["osso"]:
				base = (ultimo["base"] as Transform3D).interpolate_with(pose, 0.15)
				local = pose * (base.affine_inverse() * local)
			var degrau := fundo.dot((ultimo["agora"] as Vector3) - local)
			if absf(degrau) < 0.45:
				local += fundo * degrau * 0.8
			liga = local.distance_to(ultimo["agora"]) < 0.45
		if local.distance_to(ultimo["agora"]) < 0.065:
			ultimo["nasce"] = _t
			if osso == ultimo["osso"]:
				ultimo["base"] = base
			_ate = maxf(_ate, _t + VIDA_QUEIMA)
			return
	lista.append({"osso": osso, "local": pose.affine_inverse() * local, "base": base, "agora": local, "nasce": _t, "liga": liga})
	if lista.size() > QUEIMADURAS:
		lista.pop_front()
		lista[0]["liga"] = false
	_queimadas[z] = lista
	_ate = maxf(_ate, _t + VIDA_QUEIMA)
	_atualizar_queimadas()


## O corte do G passou por z. "normal" e "ponto" dão o plano; "rumo" é para onde o feixe ia.
## O desenho do corte aparece já; se ela morrer até meio segundo depois, parte em duas ali.
func condenar(z: Variant, ponto: Vector3, normal: Vector3, rumo: Vector3) -> void:
	if not is_instance_valid(z) or not z is Zumbi:
		return
	_comecar()
	var esq := (z as Zumbi)._esq.global_transform
	var n := (esq.basis.inverse() * normal).normalized()
	_condenadas[z] = {"n": n, "d": n.dot(esq.affine_inverse() * ponto), "rumo": rumo, "ate": _t + 0.6, "nasce": _t}
	(z as Zumbi)._mat.set_shader_parameter("talho", Vector4(n.x, n.y, n.z, n.dot(esq.affine_inverse() * ponto)))
	faiscar(ponto, -rumo, 9, 1.5)
	_ate = maxf(_ate, _t + 1.6)


func partidos() -> Array:
	_partidos = _partidos.filter(func(p: Variant) -> bool: return is_instance_valid(p))
	return _partidos


func _atualizar_queimadas() -> void:
	for z: Variant in _queimadas.keys():
		var lista: Array = _queimadas[z]
		if not is_instance_valid(z) or not z.is_inside_tree():
			_queimadas.erase(z)
			continue
		while not lista.is_empty() and _t - float(lista[0]["nasce"]) > VIDA_QUEIMA:
			lista.pop_front()
			if not lista.is_empty():
				lista[0]["liga"] = false
		var mat: ShaderMaterial = z._mat
		mat.set_shader_parameter("brasas", lista.size())
		if lista.is_empty():
			_queimadas.erase(z)
			continue
		var pts := PackedVector4Array()
		pts.resize(QUEIMADURAS)
		for i in lista.size():
			var b: Dictionary = lista[i]
			var p: Vector3 = z._esq.get_bone_global_pose(b["osso"]) * (b["local"] as Vector3)
			b["agora"] = p
			var calor := exp(-(_t - float(b["nasce"])) * 1.6)
			pts[i] = Vector4(p.x, p.y, p.z, calor if b["liga"] else -calor - 0.0001)
		mat.set_shader_parameter("brasa", pts)


func _atualizar_condenadas() -> void:
	for z: Variant in _condenadas.keys():
		var c: Dictionary = _condenadas[z]
		if not is_instance_valid(z) or not z.is_inside_tree():
			_condenadas.erase(z)
			continue
		var idade: float = _t - float(c["nasce"])
		(z._mat as ShaderMaterial).set_shader_parameter("talho_quente", maxf(1.0 - idade / 1.4, 0.0))
		if z.morto and c["ate"] > 0.0:
			if partidos().size() < MAX_PARTIDOS and not EspeciaisArmas._chefe(z):
				var corpo := CorpoPartido.partir(z, c["n"], c["d"], c["rumo"])
				if corpo:
					_partidos.append(corpo)
			_condenadas.erase(z)
		elif idade > 0.6 and c["ate"] > 0.0:
			c["ate"] = 0.0
		if idade > 1.4:
			_condenadas.erase(z)


# ------------------------------------------------------------------ por dentro
func _comecar() -> void:
	if _ate <= _t:
		_t = 0.0  # do zero, para o tempo não perder a precisão
		_ate = 0.0
		_pontas.clear()
	_acordar(true)


func _process(dt: float) -> void:
	_t += dt
	_atualizar_queimadas()
	_atualizar_condenadas()
	if _t >= _ate and _queimadas.is_empty() and _condenadas.is_empty():
		_acordar(false)
		# ninguém pode renascer quando o relógio voltar a zero
		for g in _grupos:
			for i in g.multimesh.instance_count:
				g.multimesh.set_instance_transform(i, NUNCA)
	for m in _mats:
		m.set_shader_parameter("t", _t)


func _por(grupo: int, lugar: Transform3D) -> int:
	var mm := _grupos[grupo].multimesh
	var i := _proximo[grupo]
	mm.set_instance_transform(i, lugar)
	_proximo[grupo] = (i + 1) % mm.instance_count
	return i


func _acordar(sim: bool) -> void:
	visible = sim
	set_process(sim)


static func _grupo(qual: int, quantos: int) -> MultiMeshInstance3D:
	var g := MultiMeshInstance3D.new()
	g.material_override = _mats[qual]
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# as peças andam na placa de vídeo, longe da origem: sem isto a câmera deixaria de desenhar
	g.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	g.multimesh = MultiMesh.new()
	g.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	g.multimesh.use_custom_data = qual == 0
	var quadro := QuadMesh.new()
	quadro.size = Vector2(2, 2)
	g.multimesh.mesh = quadro
	g.multimesh.instance_count = quantos
	for i in quantos:
		g.multimesh.set_instance_transform(i, NUNCA)
	return g


static func _preparar() -> void:
	if not _mats.is_empty():
		return
	for codigo: String in [RISCO, FAISCA]:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = codigo
		m.render_priority = 1 if _mats.is_empty() else 101  # as faíscas, depois do Contorno
		_mats.append(m)
