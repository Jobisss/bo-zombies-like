class_name ModeloCaixaBitonet
extends RefCounted
## Modelo da Caixa da Bitonet: baú de tábuas lilás com ferragens douradas, medalhão com o sinal
## aceso, fecho em cara de gato, orelhas na tampa, patinhas no lugar dos pés e antenas de roteador.
## Tudo em código: 2 malhas (corpo e tampa) com um material só, pintadas pelo atlas
## dados/texturas_pecas/caixa_bitonet.png (ferramentas/textura_caixa_bitonet.py). Frente = +Z.
## Também ficam aqui a luz de dentro, o feixe e o halo no chão.

const ATLAS := "res://dados/texturas_pecas/caixa_bitonet.png"
const TAM_ATLAS := Vector2(1024, 512)
## Retângulos do atlas (os mesmos de textura_caixa_bitonet.py).
const R_CORPO := Rect2(0, 0, 640, 256)
const R_TAMPA := Rect2(0, 256, 640, 256)
const R_MEDALHAO := Rect2(640, 0, 192, 192)
const R_GATO := Rect2(832, 0, 192, 192)
const R_FORRO := Rect2(640, 192, 192, 192)
const R_METAL := Rect2(834, 194, 188, 60)
## Cores lisas do atlas, na ordem (4 por linha, a partir de 832,256).
enum {OURO, OURO_ESCURO, CREME, ROSA, LILAS, LILAS_ESCURO, ROXO, GRAFITE, MENTA, AMBAR, PINK, OURO_CLARO}

## Dobradiça da tampa (atrás, na altura da boca).
const DOBRADICA := Vector3(0, 0.56, -0.33)
## Tampa aberta: quase em pé e com a dobradiça mais para a frente, senão ela entra na parede (os
## baús do mapa ficam com o centro a 0,43 m dela).
const ANGULO_ABERTA := -1.55
const Z_ABERTA := -0.19
## Meia largura e meia profundidade do corpo embaixo e na boca (abre para cima).
const EMBAIXO := Vector2(0.405, 0.285)
const EM_CIMA := Vector2(0.455, 0.33)
const Y0 := 0.075
const Y1 := 0.55
## Altura do forro aceso lá dentro.
const FUNDO := 0.3
## Tampa: meia largura, raio em z e altura da curva.
const TAMPA_X := 0.455
const TAMPA_R := 0.335
const TAMPA_ALTO := 0.215
const FITAS := [-0.235, 0.235]

static var _corpo: ArrayMesh
static var _tampa: ArrayMesh
static var _sh_caixa: Shader
static var _sh_feixe: Shader
static var _sh_halo: Shader


## Luz igual à das criaturas (Zumbi.aplicar_luz serve), mas a pintura não estoura no claro e o que
## tem alfa baixo no atlas brilha sozinho. "energia" acende tudo quando a caixa abre.
static func material() -> ShaderMaterial:
	if _sh_caixa == null:
		_sh_caixa = Shader.new()
		_sh_caixa.code = """shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;
uniform vec3 luz_amb = vec3(0.82);
uniform vec3 luz_cor = vec3(0.32);
uniform vec3 luz_dir = vec3(0.35, 0.85, 0.4);
uniform float energia = 0.0;
uniform vec4 cor_brilho : source_color = vec4(0.486, 0.96, 0.769, 1.0);
uniform sampler2D pintura : source_color, filter_linear_mipmap;
varying float v_d;
varying float v_cima;
void vertex() {
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_d = dot(n, normalize(luz_dir));
	v_cima = n.y * 0.5 + 0.5;
}
void fragment() {
	vec4 tinta = texture(pintura, UV);
	// luz em 2 tons, como o resto do jogo
	float w = fwidth(v_d) + 0.03;
	float d = smoothstep(0.05 - w, 0.05 + w, v_d);
	vec3 luz = luz_amb * (0.86 + 0.14 * v_cima) * mix(0.8, 1.0, d) + luz_cor * d * 0.7;
	vec3 c = tinta.rgb * min(luz, vec3(1.08)) * COLOR.r;
	// COLOR.g = quanto a luz de dentro bate neste ponto (forro e parede de dentro)
	c += cor_brilho.rgb * COLOR.g * (0.1 + 0.75 * energia);
	float g = clamp((1.0 - tinta.a) * 2.0, 0.0, 1.0);
	float pulso = 0.94 + 0.12 * sin(TIME * 2.6) + 0.3 * energia;
	ALBEDO = mix(c, tinta.rgb * pulso, g);
}
"""
	var m := ShaderMaterial.new()
	m.shader = _sh_caixa
	m.set_shader_parameter("pintura", load(ATLAS))
	return m


## Coluna de luz macia: some nas bordas e em cima, com ondas de sinal subindo. Origem no chão.
static func feixe() -> MeshInstance3D:
	if _sh_feixe == null:
		_sh_feixe = Shader.new()
		_sh_feixe.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_back, shadows_disabled, depth_draw_never;
uniform vec4 cor : source_color = vec4(0.486, 0.96, 0.769, 1.0);
uniform float energia = 0.0;
varying vec3 v_pos;
void vertex() { v_pos = VERTEX; }
void fragment() {
	// de lado no cilindro a normal foge da câmera: a borda apaga aos poucos
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float meio = clamp(dot(normalize(n.xz), normalize(v.xz + vec2(0.0001))), 0.0, 1.0);
	float h = clamp(v_pos.y / 6.0 + 0.5, 0.0, 1.0);
	float corpo = pow(meio, 2.5) * 0.20 + pow(meio, 14.0) * 0.18;
	float onda = fract(h * 5.0 + (1.0 - meio) * 0.22 - TIME * 0.35);
	float sinal = smoothstep(0.0, 0.05, onda) * (1.0 - smoothstep(0.07, 0.16, onda));
	float a = corpo + sinal * pow(meio, 1.6) * 0.24;
	// fechada: nasce acima da tampa (senão risca a madeira); aberta: sai de dentro
	float ini = mix(0.06, 0.0, energia);
	a *= smoothstep(ini, ini + 0.06, h) * pow(1.0 - h, 0.8);
	ALBEDO = cor.rgb * a * (1.0 + energia * 0.8);
}
"""
	var cil := CylinderMesh.new()
	cil.bottom_radius = 0.34
	cil.top_radius = 0.62
	cil.height = 6.0
	cil.radial_segments = 16
	cil.rings = 0
	cil.cap_top = false
	cil.cap_bottom = false
	return _luz("Feixe", cil, _sh_feixe)


## Brilho no chão em volta da caixa.
static func halo() -> MeshInstance3D:
	if _sh_halo == null:
		_sh_halo = Shader.new()
		_sh_halo.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_back, shadows_disabled, depth_draw_never;
uniform vec4 cor : source_color = vec4(0.486, 0.96, 0.769, 1.0);
uniform float energia = 0.0;
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float a = pow(clamp(1.0 - r, 0.0, 1.0), 1.5) * 0.5;
	float onda = fract(r - TIME * 0.35);
	a += smoothstep(0.0, 0.04, onda) * (1.0 - smoothstep(0.05, 0.12, onda)) * (1.0 - smoothstep(0.5, 1.0, r)) * 0.12;
	ALBEDO = cor.rgb * a * (0.8 + energia);
}
"""
	var q := PlaneMesh.new()
	q.size = Vector2(2.3, 2.1)
	return _luz("Halo", q, _sh_halo)


static func _luz(nome: String, malha: Mesh, sh: Shader) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = malha
	var m := ShaderMaterial.new()
	m.shader = sh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ------------------------------------------------------------------ corpo
static func malha_corpo() -> ArrayMesh:
	if _corpo:
		return _corpo
	var st := _comecar()
	var C := ModeloItens
	# paredes de tábua (por fora) e as de dentro, até o forro
	var fora := _anel(Y0, 0.0)
	var boca := _anel(Y1, 0.0)
	var boca_d := _anel(Y1, 0.045)
	var forro := _anel(FUNDO, 0.045)
	var eixo := Vector3(0, 0.3, 0)
	for k in 4:
		var j := (k + 1) % 4
		var r := R_CORPO if k % 2 == 0 else Rect2(R_CORPO.position + Vector2(90, 0), Vector2(440, 256))
		_face(st, [fora[k], fora[j], boca[j], boca[k]], r, eixo)
		# dentro: a luz bate mais perto do fundo
		_face(st, [forro[k], forro[j], boca_d[j], boca_d[k]], R_FORRO, eixo, true,
			[Color(0.75, 0.75, 0), Color(0.75, 0.75, 0), Color(0.75, 0.15, 0), Color(0.75, 0.15, 0)])
		_face(st, [boca[k], boca[j], boca_d[j], boca_d[k]], _lisa(OURO_ESCURO), eixo)
	_face(st, forro, R_FORRO, Vector3.ZERO, false, [Color(1, 0.8, 0), Color(1, 0.8, 0), Color(1, 0.8, 0), Color(1, 0.8, 0)])
	# aros dourados em volta: na boca e na base
	_aro(st, Y1 - 0.032, 0.05, 0.016)
	_aro(st, Y0 + 0.028, 0.056, 0.02)
	# cantoneiras em pé, com um rebite em cada ponta
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_barra(st, _ponto(sx, sz, Y0), _ponto(sx, sz, Y1), Vector2(0.034, 0.034), OURO)
	for sx: float in [-1.0, 1.0]:
		for y: float in [Y0 + 0.095, Y1 - 0.1]:
			_rebite(st, _ponto(sx, 1.0, y) + Vector3(0, 0, 0.034), Vector3.BACK, 0.013)
			_rebite(st, _ponto(sx, 1.0, y) + Vector3(sx * 0.034, 0, 0), Vector3(sx, 0, 0), 0.013)
	# fitas de metal na frente, que continuam na tampa
	for x: float in FITAS:
		_fita(st, x, 0.036)
		for y: float in [Y0 + 0.095, Y1 - 0.095]:
			_rebite(st, Vector3(x, y, _z_frente(y) + 0.014), Vector3.BACK, 0.014)
	# medalhão do sinal
	var m := Vector3(0, 0.285, _z_frente(0.285))
	_disco(st, m, 0.142, 0.038, R_MEDALHAO, 20)
	# alças dos lados
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.437
		_uv(st, _lisa(OURO_ESCURO))
		for z: float in [-0.095, 0.095]:
			C.caixa(st, Vector3(x + sx * 0.012, 0.37, z), Vector3(0.045, 0.055, 0.04), 0.0)
		_uv(st, _lisa(GRAFITE))
		C.caixa(st, Vector3(x + sx * 0.04, 0.345, 0), Vector3(0.026, 0.032, 0.2), 0.0)
	# pés: patinhas creme com 3 dedos
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var pe := Vector3(sx * 0.34, 0.04, sz * 0.235)
			_uv(st, _lisa(CREME))
			C.caixa(st, pe, Vector3(0.17, 0.08, 0.14), 0.022 if sz > 0.0 else 0.0)
			if sz > 0.0:
				for k in 3:
					C.caixa(st, pe + Vector3((k - 1) * 0.055, -0.009, 0.075), Vector3(0.05, 0.058, 0.05), 0.016)
	# luzinhas de roteador entre as fitas, na base
	for k in 5:
		_uv(st, _lisa([MENTA, MENTA, AMBAR, MENTA, PINK][k]))
		C.caixa(st, Vector3((k - 2) * 0.05, Y0 + 0.028, _z_frente(Y0) + 0.024), Vector3(0.024, 0.02, 0.014), 0.0)
	# antenas atrás, uma de cada lado
	for sx: float in [-1.0, 1.0]:
		var pe := Vector3(sx * 0.475, 0.46, -0.25)
		var ponta := pe + Vector3(sx * 0.075, 0.6, 0)
		_uv(st, _lisa(GRAFITE))
		C.caixa(st, pe, Vector3(0.07, 0.1, 0.08), 0.0)
		_barra(st, pe, ponta, Vector2(0.018, 0.018), GRAFITE)
		_uv(st, _lisa(OURO))
		C.caixa(st, pe.lerp(ponta, 0.14), Vector3(0.052, 0.03, 0.052), 0.0)
		_uv(st, _lisa(MENTA))
		C.caixa(st, ponta, Vector3(0.058, 0.075, 0.058), 0.02)
	_corpo = st.commit()
	return _corpo


# ------------------------------------------------------------------ tampa
## Espaço relativo à dobradiça (gira em X).
static func malha_tampa() -> ArrayMesh:
	if _tampa:
		return _tampa
	var st := _comecar()
	var C := ModeloItens
	var d := DOBRADICA
	var n := 10
	# casco de tábuas por fora e forro curvo por dentro
	_casca(st, -TAMPA_X, TAMPA_X, 0.0, n, R_TAMPA, true)
	_casca(st, -TAMPA_X + 0.04, TAMPA_X - 0.04, -0.045, n, R_FORRO, false)
	for sx: float in [-1.0, 1.0]:
		var x := sx * TAMPA_X
		# lado: tábuas por fora, roxo por dentro
		for k in n:
			var a := _arco(x, k, n, 0.0)
			var b := _arco(x, k + 1, n, 0.0)
			var pe_a := Vector3(x, a.y, 0)
			var pe_b := Vector3(x, b.y, 0)
			_face_uv(st, [a, b, pe_b, pe_a], [_uv_lado(a), _uv_lado(b), _uv_lado(pe_b), _uv_lado(pe_a)], Vector3(0, a.y, 0) - d)
			var xi := sx * (TAMPA_X - 0.04)
			var i0 := _arco(xi, k, n, -0.045)
			var i1 := _arco(xi, k + 1, n, -0.045)
			_face(st, [i0, i1, Vector3(xi, i1.y, 0), Vector3(xi, i0.y, 0)], _lisa(ROXO), Vector3(sx, 0, 0))
		# arcos dourados: na ponta e a fita que vem do corpo
		_arco_metal(st, x - sx * 0.026, 0.036, 0.018, n)
	for x: float in FITAS:
		_arco_metal(st, x, 0.036, 0.013, n)
		for g: float in [0.17, 0.5, 0.83]:
			var p := Vector3(x, d.y + sin(PI * g) * TAMPA_ALTO, cos(PI * g) * TAMPA_R)
			var nn := Vector3(0, sin(PI * g) / TAMPA_ALTO, cos(PI * g) / TAMPA_R).normalized()
			_rebite(st, p + nn * 0.013 - d, nn, 0.015)
	# aro da beirada
	for z: float in [-1.0, 1.0]:
		_bloco(st, Vector3(0, 0.578, z * (TAMPA_R + 0.002)) - d, Vector3(TAMPA_X * 2.0 + 0.05, 0.045, 0.036), R_METAL)
	for sx: float in [-1.0, 1.0]:
		_bloco(st, Vector3(sx * TAMPA_X, 0.578, 0) - d, Vector3(0.044, 0.045, TAMPA_R * 2.0), R_METAL)
	# orelhas de gato
	for sx: float in [-1.0, 1.0]:
		_orelha(st, Vector3(sx * 0.345, d.y + TAMPA_ALTO - 0.03, 0.05) - d, sx)
	# fecho: cara de gato por cima da junta
	_gato(st, Vector3(0, 0.6, TAMPA_R + 0.012) - d, 0.23, 0.036)
	_tampa = st.commit()
	return _tampa


static func _orelha(st: SurfaceTool, c: Vector3, sx: float) -> void:
	var e := Vector3(-0.085 * sx, 0, 0)
	var f := Vector3(0.095 * sx, -0.045, 0)
	var ponta := c + Vector3(0.05 * sx, 0.17, -0.01)
	var z := Vector3(0, 0, 0.045)
	var dentro := c + Vector3(0, 0.05, 0)
	_uv(st, _lisa(LILAS))
	ModeloItens._tri(st, c + e + z, c + f + z, ponta, dentro)
	ModeloItens._tri(st, c + e - z, c + f - z, ponta, dentro)
	ModeloItens._tri(st, c + e + z, c + e - z, ponta, dentro)
	ModeloItens._tri(st, c + f + z, c + f - z, ponta, dentro)
	# miolo rosa, um pouco à frente da face
	_uv(st, _lisa(ROSA))
	var o := Vector3(0, 0, 0.006)
	var g := (c + e + z + c + f + z + ponta) / 3.0
	ModeloItens._tri(st, g.lerp(c + e + z, 0.62) + o, g.lerp(c + f + z, 0.62) + o, g.lerp(ponta, 0.66) + o, dentro)


## Silhueta da cara do gato (0..1, y para baixo, igual ao desenho do atlas), em sentido horário.
const GATO := [Vector2(0.03, 0.06), Vector2(0.3, 0.24), Vector2(0.7, 0.24), Vector2(0.97, 0.06),
	Vector2(0.985, 0.62), Vector2(0.86, 0.84), Vector2(0.64, 0.97), Vector2(0.36, 0.97), Vector2(0.14, 0.84), Vector2(0.015, 0.62)]

static func _gato(st: SurfaceTool, c: Vector3, tam: float, esp: float) -> void:
	var frente: Array[Vector3] = []
	for g: Vector2 in GATO:
		frente.append(c + Vector3((g.x - 0.5) * tam, (0.5 - g.y) * tam, esp))
	var meio := c + Vector3(0, 0, esp)
	var n := GATO.size()
	for k in n:
		var j := (k + 1) % n
		var uvs := [_no_atlas(R_GATO, Vector2(0.5, 0.5)), _no_atlas(R_GATO, GATO[k]), _no_atlas(R_GATO, GATO[j])]
		_tri_uv(st, [meio, frente[k], frente[j]], uvs, c - Vector3(0, 0, 1))
		_face(st, [frente[k], frente[j], frente[j] - Vector3(0, 0, esp), frente[k] - Vector3(0, 0, esp)], _lisa(OURO_ESCURO), c)


# ------------------------------------------------------------------ ferramentas
static func _comecar() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(1, 0, 0))
	return st


static func _no_atlas(r: Rect2, u: Vector2) -> Vector2:
	return (r.position + r.size * u) / TAM_ATLAS


static func _lisa(i: int) -> Rect2:
	return Rect2(832 + (i % 4) * 48 + 20, 256 + (i / 4) * 48 + 20, 8, 8)


## Cor lisa para o que vem depois (as peças de ModeloItens não mexem no UV).
static func _uv(st: SurfaceTool, r: Rect2) -> void:
	st.set_uv(_no_atlas(r, Vector2(0.5, 0.5)))


static func _tri_uv(st: SurfaceTool, v: Array, uv: Array, dentro: Vector3, normais: Array = [], cores: Array = []) -> void:
	var nf := ((v[1] - v[0]) as Vector3).cross(v[2] - v[0])
	if nf.length_squared() < 1e-14:
		return
	nf = nf.normalized()
	var ordem := [0, 2, 1]  # a frente é desenhada no sentido horário
	if nf.dot((v[0] + v[1] + v[2]) / 3.0 - dentro) < 0.0:
		nf = -nf
		ordem = [0, 1, 2]
	for k: int in ordem:
		st.set_normal(normais[k] if normais else nf)
		st.set_uv(uv[k])
		if cores:
			st.set_color(cores[k])
		st.add_vertex(v[k])
	if cores:
		st.set_color(Color(1, 0, 0))


static func _face_uv(st: SurfaceTool, v: Array, uv: Array, dentro: Vector3, normais: Array = [], cores: Array = []) -> void:
	for t: Array in [[0, 1, 2], [0, 2, 3]]:
		var pega := func(l: Array) -> Array: return [l[t[0]], l[t[1]], l[t[2]]] if l else []
		_tri_uv(st, pega.call(v), pega.call(uv), dentro, pega.call(normais), pega.call(cores))


## Quatro pontos (de baixo: 0 e 1; de cima: 2 e 3) com um retângulo do atlas esticado. virada = a
## face olha para "dentro" (parede interna).
static func _face(st: SurfaceTool, v: Array, r: Rect2, dentro: Vector3, virada := false, cores: Array = []) -> void:
	var uv := [_no_atlas(r, Vector2(0, 1)), _no_atlas(r, Vector2(1, 1)), _no_atlas(r, Vector2(1, 0)), _no_atlas(r, Vector2(0, 0))]
	if virada:
		var centro: Vector3 = (v[0] + v[1] + v[2] + v[3]) * 0.25
		dentro = centro * 2.0 - dentro
	_face_uv(st, v, uv, dentro, [], cores)


static func _meia(y: float) -> Vector2:
	return EMBAIXO.lerp(EM_CIMA, inverse_lerp(Y0, Y1, y))


static func _z_frente(y: float) -> float:
	return _meia(y).y


static func _ponto(sx: float, sz: float, y: float) -> Vector3:
	var m := _meia(y)
	return Vector3(sx * m.x, y, sz * m.y)


## Os 4 cantos do corpo na altura y, encolhidos "e" (frente, direita, trás, esquerda).
static func _anel(y: float, e: float) -> Array:
	var m := _meia(y) - Vector2(e, e)
	return [Vector3(-m.x, y, m.y), Vector3(m.x, y, m.y), Vector3(m.x, y, -m.y), Vector3(-m.x, y, -m.y)]


## Barra reta de seção retangular entre dois pontos quase na vertical (h = meia largura em x e z).
static func _barra(st: SurfaceTool, de: Vector3, ate: Vector3, h: Vector2, lisa: int) -> void:
	var a: Array[Vector3] = []
	var b: Array[Vector3] = []
	for s: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var o := Vector3(s.x * h.x, 0, s.y * h.y)
		a.append(de + o)
		b.append(ate + o)
	var meio := (de + ate) * 0.5
	for k in 4:
		var j := (k + 1) % 4
		_face(st, [a[k], a[j], b[j], b[k]], _lisa(lisa), meio)
	_face(st, b, _lisa(lisa), meio)


## Caixa com a pintura de metal em cada face, no comprimento.
static func _bloco(st: SurfaceTool, c: Vector3, t: Vector3, r: Rect2) -> void:
	var h := t * 0.5
	var q := func(x: float, y: float, z: float) -> Vector3: return c + Vector3(x * h.x, y * h.y, z * h.z)
	for s: float in [-1.0, 1.0]:
		_face(st, [q.call(-1, -1, s), q.call(1, -1, s), q.call(1, 1, s), q.call(-1, 1, s)], r, c)
		_face(st, [q.call(s, -1, -1), q.call(s, -1, 1), q.call(s, 1, 1), q.call(s, 1, -1)], r, c)
		_face(st, [q.call(-1, s, 1), q.call(1, s, 1), q.call(1, s, -1), q.call(-1, s, -1)], _lisa(OURO), c)


## Aro dourado em volta do corpo, saltado "e" para fora.
static func _aro(st: SurfaceTool, y: float, alt: float, e: float) -> void:
	var m := _meia(y)
	for s: float in [-1.0, 1.0]:
		_bloco(st, Vector3(0, y, s * m.y), Vector3((m.x + e) * 2.0, alt, e * 2.0), R_METAL)
		_bloco(st, Vector3(s * m.x, y, 0), Vector3(e * 2.0, alt, m.y * 2.0), R_METAL)


## Fita de metal em pé na frente do corpo (h = meia largura).
static func _fita(st: SurfaceTool, x: float, h: float) -> void:
	var e := 0.014
	var a := Y0 + 0.05
	var b := Y1 - 0.05
	var za := _z_frente(a) + e
	var zb := _z_frente(b) + e
	var v := [Vector3(x - h, a, za), Vector3(x + h, a, za), Vector3(x + h, b, zb), Vector3(x - h, b, zb)]
	# a pintura do metal corre no comprimento: UV deitado
	var uv := [_no_atlas(R_METAL, Vector2(0, 0)), _no_atlas(R_METAL, Vector2(0, 1)), _no_atlas(R_METAL, Vector2(1, 1)), _no_atlas(R_METAL, Vector2(1, 0))]
	_face_uv(st, v, uv, Vector3(x, 0.3, 0))
	var volta := Vector3(0, 0, -e)
	for l: Array in [[v[0], v[3]], [v[1], v[2]]]:
		_face(st, [l[0], l[1], l[1] + volta, l[0] + volta], _lisa(OURO_ESCURO), Vector3(x, 0.3, za - e * 0.5))


## Cabeça de rebite: ponta baixa de 6 lados, sem o fundo (fica encostado na peça).
static func _rebite(st: SurfaceTool, c: Vector3, eixo: Vector3, r: float) -> void:
	_uv(st, _lisa(OURO_CLARO))
	var u := eixo.cross(Vector3.UP if absf(eixo.y) < 0.9 else Vector3.RIGHT).normalized() * r
	var w := eixo.cross(u)
	for i in 6:
		var a := TAU * i / 6.0
		var b := TAU * (i + 1) / 6.0
		ModeloItens._tri(st, c + u * cos(a) + w * sin(a), c + u * cos(b) + w * sin(b), c + eixo * r * 0.9, c - eixo * r)


## Disco grosso virado para a frente, com o retângulo do atlas no rosto.
static func _disco(st: SurfaceTool, c: Vector3, raio: float, esp: float, r: Rect2, lados: int) -> void:
	var f := c + Vector3(0, 0, esp)
	for i in lados:
		var u0 := Vector2.from_angle(TAU * i / lados)
		var u1 := Vector2.from_angle(TAU * (i + 1) / lados)
		var a := f + Vector3(u0.x, u0.y, 0) * raio
		var b := f + Vector3(u1.x, u1.y, 0) * raio
		var uv := func(u: Vector2) -> Vector2: return _no_atlas(r, Vector2(0.5, 0.5) + Vector2(u.x, -u.y) * 0.49)
		_tri_uv(st, [f, a, b], [uv.call(Vector2.ZERO), uv.call(u0), uv.call(u1)], c - Vector3(0, 0, 1))
		_face(st, [a, b, b - Vector3(0, 0, esp), a - Vector3(0, 0, esp)], _lisa(OURO_ESCURO), c)


## Ponto da curva da tampa (k de 0 = frente a n = trás), saltado "e", relativo à dobradiça.
static func _arco(x: float, k: int, n: int, e: float) -> Vector3:
	var a := PI * k / n
	return Vector3(x, DOBRADICA.y + sin(a) * (TAMPA_ALTO + e), cos(a) * (TAMPA_R + e)) - DOBRADICA


static func _arco_n(k: int, n: int) -> Vector3:
	var a := PI * k / n
	return Vector3(0, sin(a) / TAMPA_ALTO, cos(a) / TAMPA_R).normalized()


static func _uv_lado(p: Vector3) -> Vector2:
	return _no_atlas(R_TAMPA, Vector2(0.5 + (p.z + DOBRADICA.z) * 0.9, 1.0 - clampf(p.y / TAMPA_ALTO, 0.0, 1.0) * 0.6))


static func _casca(st: SurfaceTool, x0: float, x1: float, e: float, n: int, r: Rect2, por_fora: bool) -> void:
	var s := 1.0 if por_fora else -1.0
	for k in n:
		var v := [_arco(x0, k, n, e), _arco(x1, k, n, e), _arco(x1, k + 1, n, e), _arco(x0, k + 1, n, e)]
		var v0 := 1.0 - float(k) / n
		var v1 := 1.0 - float(k + 1) / n
		var uv := [_no_atlas(r, Vector2(0, v0)), _no_atlas(r, Vector2(1, v0)), _no_atlas(r, Vector2(1, v1)), _no_atlas(r, Vector2(0, v1))]
		var na := _arco_n(k, n) * s
		var nb := _arco_n(k + 1, n) * s
		var meio := Vector3(0, 0, -DOBRADICA.z)
		if not por_fora:
			meio = ((v[0] + v[1] + v[2] + v[3]) as Vector3) * 0.25 + _arco_n(k, n)
		var luz := Color(1, 0, 0) if por_fora else Color(0.85, 0.35, 0)
		_face_uv(st, v, uv, meio, [na, na, nb, nb], [luz, luz, luz, luz])


## Fita de metal que acompanha a curva da tampa.
static func _arco_metal(st: SurfaceTool, x: float, h: float, e: float, n: int) -> void:
	for k in n:
		var a := _arco(x, k, n, e)
		var b := _arco(x, k + 1, n, e)
		var o := Vector3(h, 0, 0)
		var u0 := float(k) / n
		var u1 := float(k + 1) / n
		var uv := [_no_atlas(R_METAL, Vector2(u0, 0)), _no_atlas(R_METAL, Vector2(u0, 1)), _no_atlas(R_METAL, Vector2(u1, 1)), _no_atlas(R_METAL, Vector2(u1, 0))]
		var na := _arco_n(k, n)
		var nb := _arco_n(k + 1, n)
		_face_uv(st, [a - o, a + o, b + o, b - o], uv, Vector3(x, 0, -DOBRADICA.z), [na, na, nb, nb])
		var a0 := _arco(x, k, n, 0.0)
		var b0 := _arco(x, k + 1, n, 0.0)
		for s: Vector3 in [-o, o]:
			_face(st, [a + s, b + s, b0 + s, a0 + s], _lisa(OURO_ESCURO), a - s)
