class_name CeuCidade
extends Node3D
## Céu desenhado e cidade em volta do mapa, em camadas com paralaxe (só no jogo, não no Montador).
## De trás para a frente: céu pintado, sol/lua/estrelas, nuvens altas, nuvens baixas, serra, cidade
## longe, cidade do meio e, de perto, prédios 3D de verdade com postes e coqueiros. Bandos passam voando.
## O chão da rua em volta do mapa é o ChaoRua; carros e plantas da calçada entram nas malhas daqui.
##
## Paralaxe: cada camada anda junto com a câmera uma fração "segue" do caminho. 1 = infinito (nunca
## chega perto); 0 = parada no mundo. Uma faixa de raio R que segue k se move na tela como algo a
## R / (1 - k) metros, sem precisar de malha gigante. As nuvens ainda giram devagar com o vento.
##
## Leve: tudo sem luz, uma malha e um desenho por camada; as aves batem asa no shader.
## Imagens: dados/ceu (ferramentas/gerar_ceu.py).

const PASTA := "res://dados/ceu"
const PECA_ANTIGA := "faixa_ceu"  # painel de céu de antes: some no jogo
const OLHO := 1.6
const LADOS: Array[Vector2] = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)]
const ALCANCE_CAMERA := 420.0
const TOM_NOITE := Color(0.50, 0.46, 0.74)

## Faixas em pé: raio, base e altura em metros, quantas vezes a imagem dá a volta.
const FAIXAS := [
	{"img": "serra", "raio": 215.0, "base": -9.0, "alt": 82.0, "voltas": 2, "segue": 0.93, "ordem": -8},
	{"img": "cidade_longe", "raio": 175.0, "base": -7.0, "alt": 66.0, "voltas": 2, "segue": 0.80, "ordem": -7},
	{"img": "cidade_meio", "raio": 135.0, "base": -5.0, "alt": 52.0, "voltas": 3, "segue": 0.45, "ordem": -6},
]
## Nuvens: pedaço da esfera entre duas alturas (graus), giro do vento em graus por segundo.
const NUVENS := [
	{"img": "nuvens_altas", "raio": 270.0, "de": 20.0, "ate": 56.0, "vento": 0.10, "ordem": -10},
	{"img": "nuvens_baixas", "raio": 255.0, "de": 3.0, "ate": 37.0, "vento": 0.32, "ordem": -9},
]
## Bandos. "volta" > 0: fica rodando no alto (urubus); senão atravessa o céu e some por um tempo.
const BANDOS := [
	{"aves": 9, "forma": "v", "alto": 25.0, "vel": 10.0, "tam": 1.0, "cor": Color(1, 1, 1), "bate": 1.0, "volta": 0.0, "espera": Vector2(4, 12)},
	{"aves": 6, "forma": "solto", "alto": 15.0, "vel": 13.0, "tam": 0.75, "cor": Color(0.74, 0.70, 0.90), "bate": 1.7, "volta": 0.0, "espera": Vector2(8, 20)},
	{"aves": 13, "forma": "v", "alto": 58.0, "vel": 12.0, "tam": 1.5, "cor": Color(0.42, 0.33, 0.56), "bate": 0.8, "volta": 0.0, "espera": Vector2(6, 18)},
	{"aves": 4, "forma": "roda", "alto": 44.0, "vel": 7.0, "tam": 1.7, "cor": Color(0.30, 0.22, 0.36), "bate": 0.12, "volta": 17.0, "espera": Vector2.ZERO},
]
const MEIO_CAMINHO := 170.0  # o bando nasce e some a esta distância de quem joga

const _SHADER_CAMADA := """
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled#MODO#;
uniform sampler2D imagem : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 noite = vec3(1.0);
void vertex() {
#VERTICE#
}
void fragment() {
	vec4 c = texture(imagem, UV) * COLOR;
	// janela acesa (amarelo) não escurece à noite
	float acesa = #ACESA#;
	ALBEDO = c.rgb * mix(noite, vec3(1.0), acesa);
#ALFA#
}
"""
const _SHADER_AVE := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform float ritmo = 1.0;
uniform vec3 noite = vec3(1.0);
void vertex() {
	// bate por um tempo e plana por outro; a ponta da asa chega atrasada
	float fase = INSTANCE_CUSTOM.x * 6.283;
	float t = TIME * 8.0 * ritmo + fase;
	float forca = mix(0.12, 1.0, smoothstep(-0.35, 0.1, sin(TIME * 0.9 * ritmo + fase * 0.7)));
	float x = abs(VERTEX.x);
	float raiz = max(x - 0.07, 0.0);
	float ponta = max(x - 0.48, 0.0);
	VERTEX.y += raiz * (0.18 + sin(t) * 0.75 * forca) + ponta * (sin(t - 0.9) * 0.8 * forca - 0.25);
	VERTEX.x *= 1.0 - 0.16 * forca * abs(sin(t));
}
void fragment() {
	ALBEDO = COLOR.rgb * noite;
}
"""

static var _texturas := {}

var _segue: Array = []  # [nó, fração]
var _girando: Array = []  # [nó, graus por segundo]
var _bandos: Array = []
var _materiais: Array[ShaderMaterial] = []
var _mat_chao: ShaderMaterial
var _sol: MeshInstance3D
var _centro := Vector3.ZERO
var _sorte := RandomNumberGenerator.new()


## Painéis de céu antigos não entram no jogo (chamar antes de juntar as malhas; false devolve).
static func esconder(c: Construtor, some := true) -> void:
	for i in c.pecas.size():
		if String(c.pecas[i]["id"]) == PECA_ANTIGA:
			c._nos[i].visible = not some


## Retângulo do mapa no chão, sem contar os painéis de céu antigos.
static func area_do_mapa(c: Construtor) -> Rect2:
	var r := Rect2()
	var vazio := true
	for d in c.pecas:
		if String(d["id"]) == PECA_ANTIGA:
			continue
		var p := Vector2(d["x"], d["z"])
		r = Rect2(p, Vector2.ZERO) if vazio else r.expand(p)
		vazio = false
	return r


## area: retângulo do mapa; para_o_sol: direção de onde vem a luz do sol; faixas: terreno sem os buracos.
func montar(area: Rect2, para_o_sol: Vector3, faixas: Array[Rect2]) -> void:
	name = "CeuCidade"
	process_priority = 90  # depois do jogador, antes da câmera de baixa resolução
	_sorte.seed = 2212
	_centro = Vector3(area.get_center().x, 0.0, area.get_center().y)
	var giro_sol := atan2(-para_o_sol.x, para_o_sol.z)
	_montar_ceu(giro_sol)
	_montar_astros(giro_sol)
	for n in NUVENS:
		var m := _camada(_malha_esfera(n["raio"], n["de"], n["ate"], 2, 0.0), _material(n["img"], ["blend_mix", "depth_draw_never", "cull_disabled"], n["ordem"]), 1.0)
		m.name = String(n["img"])
		_girando.append([m, float(n["vento"])])
	for f in FAIXAS:
		var m := _camada(_malha_cilindro(f["raio"], f["base"], f["alt"], f["voltas"]), _material(f["img"], ["blend_mix", "depth_draw_never", "cull_disabled"], f["ordem"]), f["segue"])
		m.name = String(f["img"])
	_montar_predios(area, Vector2(para_o_sol.x, para_o_sol.z).normalized())
	_mat_chao = ChaoRua.material()
	_materiais.append(_mat_chao)
	_no_malha(ChaoRua.malha(area, faixas), _mat_chao).name = "Chao"
	for b in BANDOS:
		_montar_bando(b)
	_process(0.0)


## Clima "Noite quente": sem sol e tudo mais escuro, menos as janelas acesas.
func definir_noite(ligada: bool) -> void:
	var c := TOM_NOITE if ligada else Color.WHITE
	_sol.visible = not ligada
	for m in _materiais:
		m.set_shader_parameter("noite", Vector3(c.r, c.g, c.b))
	_mat_chao.set_shader_parameter("poste", ChaoRua.LUZ_POSTE if ligada else Vector3.ZERO)


func _process(delta: float) -> void:
	for g in _girando:
		(g[0] as Node3D).rotate_y(deg_to_rad(float(g[1])) * delta)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var olho := cam.global_position - Vector3(0, OLHO, 0)
	for s in _segue:
		(s[0] as Node3D).position = _centro.lerp(olho, s[1])
	for b in _bandos:
		_voar(b, delta, olho)


# ------------------------------------------------------------ materiais e malhas
## Lê a imagem e garante os mipmaps (a importação padrão do Godot não os cria e o fundo cintila).
static func _textura(nome: String) -> Texture2D:
	if _texturas.has(nome):
		return _texturas[nome]
	var tex := Catalogo.imagem(PASTA, nome)
	if tex:
		var img := tex.get_image()
		if not img.has_mipmaps():
			if img.is_compressed():
				img.decompress()
			img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
	_texturas[nome] = tex
	return tex


func _material(img: String, modos: Array, ordem: int, vertice := "", alfa := "\tALPHA = c.a;", acesa := "smoothstep(0.30, 0.45, c.r - c.b)") -> ShaderMaterial:
	var sh := Shader.new()
	var modo := ""
	for m in modos:
		modo += ", " + String(m)
	sh.code = _SHADER_CAMADA.replace("#MODO#", modo).replace("#VERTICE#", vertice).replace("#ALFA#", alfa).replace("#ACESA#", acesa)
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.render_priority = ordem
	mat.set_shader_parameter("imagem", _textura(img))
	_materiais.append(mat)
	return mat


func _no_malha(malha: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malha
	if mat:
		m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _camada(malha: Mesh, mat: Material, segue: float) -> MeshInstance3D:
	var m := _no_malha(malha, mat)
	_segue.append([m, segue])
	return m


## Direção no horizonte. O ângulo cresce para a direita de quem olha de dentro (a imagem não espelha).
static func _dir(ang: float) -> Vector3:
	return Vector3(-sin(ang), 0.0, cos(ang))


static func _malha_esfera(raio: float, de: float, ate: float, voltas: int, v_base: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu := 40
	var nv := 8
	for j in nv + 1:
		var e := deg_to_rad(lerpf(de, ate, float(j) / nv))
		# v: 1 embaixo, quase 0 em cima. v_base: graus de sobra abaixo do horizonte que repetem a última linha
		var v := clampf(1.0 - (rad_to_deg(e) - de - v_base) / (ate - de - v_base), 0.006, 0.994)
		for i in nu + 1:
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(float(i) / nu * voltas, v))
			st.add_vertex((_dir(TAU * i / nu) * cos(e) + Vector3.UP * sin(e)) * raio)
	_indices_grade(st, nu, nv)
	return st.commit()


static func _malha_cilindro(raio: float, base: float, alt: float, voltas: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu := 48
	# a primeira linha é uma saia bem funda: voando por cima do mapa não aparece céu embaixo da cidade
	for k in [[base - 120.0, 0.994], [base, 0.994], [base + alt, 0.006]]:
		for i in nu + 1:
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(float(i) / nu * voltas, k[1]))
			st.add_vertex(_dir(TAU * i / nu) * raio + Vector3.UP * float(k[0]))
	_indices_grade(st, nu, 2)
	return st.commit()


static func _indices_grade(st: SurfaceTool, nu: int, nv: int) -> void:
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			for k in [a, a + nu + 1, a + 1, a + 1, a + nu + 1, a + nu + 2]:
				st.add_index(k)


# ------------------------------------------------------------ céu, sol, lua e estrelas
func _montar_ceu(giro_sol: float) -> void:
	# desce 12 graus abaixo do horizonte; o sol está no meio da imagem
	var mat := _material("ceu", ["cull_disabled"], 0, "", "", "0.0")
	var m := _camada(_malha_esfera(300.0, -12.0, 90.0, 1, 12.0), mat, 1.0)
	m.name = "Ceu"
	m.rotation.y = PI - giro_sol
	m.sorting_offset = -1000.0  # desenha por último entre os opacos: parede na frente já descarta


## Um quadro virado para o centro, com um pedaço do atlas de 1024 × 512.
static func _quadro_astro(st: SurfaceTool, dir: Vector3, dist: float, tam: float, uv: Rect2, cor: Color, pisca: Vector2) -> void:
	var lado := dir.cross(Vector3.UP).normalized() * tam * 0.5
	var cima := lado.cross(dir).normalized() * tam * 0.5
	var c := dir * dist
	for k in [[-1, 1], [1, 1], [1, -1], [-1, 1], [1, -1], [-1, -1]]:
		st.set_color(cor)
		st.set_uv(uv.position + uv.size * Vector2((k[0] + 1) * 0.5, (1 - k[1]) * 0.5))
		st.set_uv2(pisca)
		st.add_vertex(c + lado * k[0] + cima * k[1])


func _montar_astros(giro_sol: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var alto := func(ang: float, graus: float) -> Vector3:
		return _dir(ang) * cos(deg_to_rad(graus)) + Vector3.UP * sin(deg_to_rad(graus))
	for i in 90:
		# estrelas: mais juntas no lado oposto ao sol e no alto
		var ang := giro_sol + PI + _sorte.randfn(0.0, 1.1)
		var h := _sorte.randf_range(28.0, 82.0)
		if absf(angle_difference(ang, giro_sol)) < 1.0:
			h = maxf(h, 60.0)
		var t := _sorte.randf_range(1.6, 3.4) if i % 9 else _sorte.randf_range(5.0, 7.5)
		_quadro_astro(st, alto.call(ang, h), 290.0, t, Rect2(0.75, 0, 0.25, 0.5), Color(1, 1, 1, _sorte.randf_range(0.55, 1.0)), Vector2(_sorte.randf() * TAU, 0.6))
	_quadro_astro(st, alto.call(giro_sol + PI * 0.92, 33.0), 285.0, 40.0, Rect2(0.5, 0, 0.25, 0.5), Color.WHITE, Vector2.ZERO)
	var mat := _material("astros", ["blend_mix", "depth_draw_never", "cull_disabled"], -11,
		"\tCOLOR.a *= 1.0 - UV2.y * (0.5 + 0.5 * sin(TIME * 1.7 + UV2.x));", "\tALPHA = c.a;", "1.0")
	_camada(st.commit(), mat, 1.0).name = "Astros"
	# o sol é separado: some no clima de noite
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quadro_astro(st, alto.call(giro_sol, 19.0), 285.0, 92.0, Rect2(0, 0, 0.5, 1), Color.WHITE, Vector2.ZERO)
	_sol = _camada(st.commit(), mat, 1.0)
	_sol.name = "Sol"


# ------------------------------------------------------------ prédios de perto (3D, parados no mundo)
const _AT := Vector2(2048, 1024)  # atlas predios.png
const _UV_LAJE := Rect2(1536, 0, 256, 256)
const _UV_BRANCO := Rect2(1808, 16, 32, 32)
const _UV_NANQUIM := Rect2(1872, 16, 32, 32)
const _UV_CAIXA := Rect2(1792, 64, 128, 128)
const _UV_ARBUSTO := Rect2(1536, 256, 256, 192)
const _UV_CAPIM := Rect2(1792, 256, 256, 192)
const _UV_COQUEIRO := Rect2(1536, 456, 512, 568)


static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, px: Rect2, cor: Color) -> void:
	# a, b em cima (esquerda, direita); c, d embaixo (direita, esquerda), vistos de fora
	var o := (px.position + Vector2(1, 1)) / _AT
	var t := (px.size - Vector2(2, 2)) / _AT
	var uv := [o, o + Vector2(t.x, 0), o + t, o + Vector2(0, t.y)]
	var p := [a, b, c, d]
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_color(cor)
		st.set_uv(uv[k])
		st.add_vertex(p[k])


## Caixa com a mesma imagem nos quatro lados. Cada lado ganha um tom chapado conforme olha para o sol.
static func _caixa(st: SurfaceTool, c: Vector3, t: Vector3, lados: Rect2, topo: Rect2, sol: Vector2, cor := Color.WHITE) -> void:
	var h := t * 0.5
	for n in LADOS:
		var fora := Vector3(n.x * h.x, 0, n.y * h.z)
		var dir := Vector3(n.y * h.x, 0, -n.x * h.z)  # direita de quem olha de fora
		var luz: float = n.dot(sol)
		var tom := Color(1.0, 0.92, 0.84) if luz > 0.3 else (Color(0.80, 0.73, 0.90) if luz > -0.6 else Color(0.63, 0.56, 0.80))
		var y := Vector3(0, h.y, 0)
		_face(st, c + fora - dir + y, c + fora + dir + y, c + fora + dir - y, c + fora - dir - y, lados, tom * cor)
	_face(st, c + Vector3(-h.x, h.y, -h.z), c + Vector3(h.x, h.y, -h.z), c + Vector3(h.x, h.y, h.z), c + Vector3(-h.x, h.y, h.z), topo, cor)


func _montar_predios(area: Rect2, sol: Vector2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var folhas := SurfaceTool.new()
	folhas.begin(Mesh.PRIMITIVE_TRIANGLES)
	var letreiro := 0
	# quatro ruas em volta do mapa: fileira baixa na frente, torres espalhadas atrás
	for lado in 4:
		var n: Vector2 = LADOS[lado]
		var tg := Vector2(-n.y, n.x)
		var meio := area.get_center() + n * area.size * 0.5
		var compr: float = absf(area.size.dot(tg))
		for fila in 2:
			var s := -compr * 0.5 - (12.0 if fila == 0 else 26.0)
			var fim := -s
			while s < fim:
				var larg := _sorte.randf_range(9.0, 15.0) if fila == 0 else _sorte.randf_range(10.0, 14.0)
				var vao := _sorte.randf_range(3.0, 9.0) if fila == 0 else _sorte.randf_range(9.0, 24.0)
				var fundo := _sorte.randf_range(9.0, 13.0)
				var alto := _sorte.randf_range(7.5, 13.0) if fila == 0 else _sorte.randf_range(17.0, 27.0)
				var p2 := meio + tg * (s + larg * 0.5) + n * ((20.0 if fila == 0 else 42.0) + fundo * 0.5 + _sorte.randf_range(0.0, 4.0))
				# o lado do sol fica mais aberto, para ele aparecer por cima dos telhados
				if (p2 - area.get_center()).normalized().dot(sol) > 0.9:
					alto = minf(alto, 9.0)
				var t := Vector3(larg if tg.x != 0.0 else fundo, alto, fundo if tg.x != 0.0 else larg)
				var alta := alto > 14.0
				var px := Rect2(_sorte.randi_range(0, 5) * 256, 0 if alta else 512, 256, 512 if alta else 256)
				_caixa(st, Vector3(p2.x, alto * 0.5, p2.y), t, px, _UV_LAJE, sol)
				letreiro = _telhado(st, p2, alto, t, n, sol, letreiro, fila)
				s += larg + vao
				if fila == 0 and vao > 4.5:
					_coqueiro(folhas, meio + tg * (s - vao * 0.5) + n * _sorte.randf_range(18.4, 19.4), _sorte.randf_range(8.0, 12.5))
		_postes(st, meio, tg, n, compr, sol)
		_carros(st, meio, tg, n, compr, sol)
		_plantas(folhas, meio, tg, n, compr)
	st.generate_normals()
	var pred := _no_malha(st.commit(), _material("predios", ["cull_disabled"], 0, "", ""))
	pred.name = "Predios"
	folhas.generate_normals()
	# coqueiros balançam: UV2.x = quanto o ponto mexe (0 no pé, 1 na copa)
	var coq := _no_malha(folhas.commit(), _material("predios", ["cull_disabled"], 0,
		"\tVERTEX.x += sin(TIME * 1.1 + UV2.y) * 0.35 * UV2.x;\n\tVERTEX.z += cos(TIME * 0.8 + UV2.y) * 0.22 * UV2.x;",
		"\tALPHA = c.a;\n\tALPHA_SCISSOR_THRESHOLD = 0.5;"))
	coq.name = "Coqueiros"


## Caixa-d'água, antena ou letreiro em cima do prédio. Devolve o próximo letreiro.
func _telhado(st: SurfaceTool, p: Vector2, alto: float, t: Vector3, n: Vector2, sol: Vector2, letreiro: int, fila: int) -> int:
	var sorte := _sorte.randf()
	var c := Vector3(p.x, alto, p.y)
	if fila == 0 and sorte < 0.38:
		# de frente para o mapa
		var larg := minf(8.0, absf(t.x * n.y) + absf(t.z * n.x))
		var h := larg * 160.0 / 512.0
		var frente := c - Vector3(n.x * t.x, 0, n.y * t.z) * 0.42
		var dir := Vector3(-n.y, 0, n.x) * larg * 0.5  # direita de quem olha do mapa
		var y0 := Vector3(0, 1.0, 0)
		var y1 := Vector3(0, 1.0 + h, 0)
		_face(st, frente - dir + y1, frente + dir + y1, frente + dir + y0, frente - dir + y0, Rect2((letreiro % 3) * 512, 768, 512, 160), Color.WHITE)
		for k in [-0.7, 0.7]:
			_caixa(st, frente + dir * k + Vector3(n.x, 0, n.y) * 0.2 + Vector3(0, 0.8, 0), Vector3(0.22, 1.6, 0.22), _UV_NANQUIM, _UV_NANQUIM, sol)
		return letreiro + 1
	if sorte < 0.72:
		_caixa(st, c + Vector3(t.x * 0.22, 1.2, -t.z * 0.18), Vector3(2.4, 2.4, 2.4), _UV_CAIXA, _UV_LAJE, sol)
		_caixa(st, c + Vector3(-t.x * 0.2, 1.0, t.z * 0.1), Vector3(3.0, 2.0, 3.0), _UV_LAJE, _UV_LAJE, sol)
	else:
		_caixa(st, c + Vector3(0, 2.6, 0), Vector3(0.16, 5.2, 0.16), _UV_NANQUIM, _UV_NANQUIM, sol)
		for k in 3:
			_caixa(st, c + Vector3(0, 2.8 + k * 0.9, 0), Vector3(1.9 - k * 0.45, 0.11, 0.11), _UV_NANQUIM, _UV_NANQUIM, sol)
	return letreiro


## Postes com fios de rede em volta do mapa (é uma cidade de provedor de internet).
func _postes(st: SurfaceTool, meio: Vector2, tg: Vector2, n: Vector2, compr: float, sol: Vector2) -> void:
	const ALTO := 9.0
	const MADEIRA := Color(0.55, 0.42, 0.52)
	var vaos := ChaoRua.vaos(compr)
	var antes := Vector3.INF
	for i in vaos + 1:
		var p := meio + tg * (float(i) / vaos - 0.5) * compr + n * ChaoRua.POSTE
		var pe := Vector3(p.x, 0, p.y)
		_caixa(st, pe + Vector3(0, ALTO * 0.5, 0), Vector3(0.28, ALTO, 0.28), _UV_BRANCO, _UV_BRANCO, sol, MADEIRA)
		for h in [ALTO - 0.6, ALTO - 1.7]:
			_caixa(st, pe + Vector3(0, h, 0), Vector3(0.16, 0.16, 0.16) + Vector3(absf(n.x), 0, absf(n.y)) * 2.0, _UV_BRANCO, _UV_BRANCO, sol, MADEIRA)
		# braço com a lâmpada para o lado da rua (a poça de luz já está pintada no chão)
		var rua := Vector3(n.x, 0, n.y)
		_caixa(st, pe + rua * 0.7 + Vector3(0, 6.2, 0), Vector3(0.1, 0.1, 0.1) + rua.abs() * 1.3, _UV_NANQUIM, _UV_NANQUIM, sol)
		_caixa(st, pe + rua * 1.45 + Vector3(0, 6.18, 0), Vector3(0.34, 0.16, 0.34) + rua.abs() * 0.36, _UV_NANQUIM, _UV_NANQUIM, sol)
		_caixa(st, pe + rua * 1.45 + Vector3(0, 6.04, 0), Vector3(0.26, 0.14, 0.26) + rua.abs() * 0.3, _UV_BRANCO, _UV_BRANCO, sol, Color("#FFD97A"))
		if antes != Vector3.INF:
			for f in [[-0.9, ALTO - 0.5], [0.9, ALTO - 0.5], [-0.9, ALTO - 1.6]]:
				var lado := Vector3(n.x, 0, n.y) * float(f[0])
				_fio(st, antes + lado + Vector3(0, f[1], 0), pe + lado + Vector3(0, f[1], 0))
		antes = pe


## Carros estacionados do outro lado da rua, encostados no meio-fio (sorteio próprio: não muda os prédios).
func _carros(st: SurfaceTool, meio: Vector2, tg: Vector2, n: Vector2, compr: float, sol: Vector2) -> void:
	const PINTURAS := ["#E8707A", "#7FC4D8", "#F2C46A", "#EDE3DA", "#8E7CC9", "#79B894"]
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash(n) + 7
	var s := -compr * 0.5 + sorte.randf_range(3.0, 8.0)
	while s < compr * 0.5 - 3.0:
		var p := meio + tg * s + n * 15.95
		_carro(st, Vector3(p.x, 0, p.y), tg * (1.0 if sorte.randf() < 0.5 else -1.0), Color(PINTURAS[sorte.randi() % PINTURAS.size()]), sol)
		s += sorte.randf_range(5.6, 19.0)


## Hatch de caixas: 3,9 m, virado para "frente". A cabine afunila em cima.
func _carro(st: SurfaceTool, pe: Vector3, frente: Vector2, cor: Color, sol: Vector2) -> void:
	var f := Vector3(frente.x, 0, frente.y)
	var l := Vector3(-frente.y, 0, frente.x)
	var tam := func(compr: float, alto: float, larg: float) -> Vector3:
		return f.abs() * compr + l.abs() * larg + Vector3(0, alto, 0)
	var cx := func(x: float, y: float, z: float, t: Vector3, c: Color) -> void:
		_caixa(st, pe + f * x + Vector3(0, y, 0) + l * z, t, _UV_BRANCO, _UV_BRANCO, sol, c)
	const PRETO := Color("#2A1B2E")
	cx.call(0.0, 0.015, 0.0, tam.call(4.3, 0.03, 2.0), Color("#5A4F74"))  # sombra no chão
	for x in [-1.22, 1.25]:
		for z in [-0.76, 0.76]:
			cx.call(x, 0.31, z, tam.call(0.62, 0.62, 0.24), PRETO)
			cx.call(x, 0.31, z * 1.02, tam.call(0.28, 0.28, 0.25), Color("#CFC2DA"))
	cx.call(0.0, 0.62, 0.0, tam.call(3.9, 0.56, 1.66), cor)
	cx.call(0.0, 0.42, 0.0, tam.call(4.02, 0.16, 1.70), Color("#5E5078"))  # para-choque
	for z in [-0.58, 0.58]:
		cx.call(1.94, 0.70, z, tam.call(0.06, 0.18, 0.30), Color("#FFF3D8"))
		cx.call(-1.94, 0.72, z, tam.call(0.06, 0.20, 0.24), Color("#D8485A"))
	# cabine: vidro escuro afunilado, teto e colunas da cor do carro
	var baixo := [Vector2(1.0, 0.78), Vector2(1.0, -0.78), Vector2(-1.8, -0.78), Vector2(-1.8, 0.78)]
	var cima := [Vector2(0.35, 0.62), Vector2(0.35, -0.62), Vector2(-1.55, -0.62), Vector2(-1.55, 0.62)]
	var no := func(q: Vector2, y: float) -> Vector3:
		return pe + f * q.x + l * q.y + Vector3(0, y, 0)
	for k in 4:
		var j := (k + 1) % 4
		_face(st, no.call(cima[k], 1.42), no.call(cima[j], 1.42), no.call(baixo[j], 0.90), no.call(baixo[k], 0.90), _UV_BRANCO, Color("#4B4480"))
	cx.call(-0.6, 1.45, 0.0, tam.call(1.98, 0.09, 1.32), cor)
	for z in [-0.72, 0.72]:
		cx.call(-0.55, 1.16, z, tam.call(0.12, 0.52, 0.10), cor)


## Arbustos e capim no gramado, encostados na calçada (depois das janelas, longe de onde as criaturas nascem).
func _plantas(st: SurfaceTool, meio: Vector2, tg: Vector2, n: Vector2, compr: float) -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash(n) + 11
	var s := -compr * 0.5 + 1.0
	while s < compr * 0.5 - 1.0:
		var arbusto := sorte.randf() < 0.6
		var larg := sorte.randf_range(1.3, 1.9) if arbusto else sorte.randf_range(0.8, 1.2)
		# em X com a parede: cheia de qualquer lado que se olhe, sem encostar no mapa
		_moita(st, meio + tg * s + n * sorte.randf_range(4.70, 4.76), PI * 0.25 + sorte.randf_range(-0.05, 0.05), larg, _UV_ARBUSTO if arbusto else _UV_CAPIM, sorte.randf() * TAU)
		s += sorte.randf_range(1.6, 3.0) if sorte.randf() < 0.55 else sorte.randf_range(4.0, 8.0)


## Dois quadros iguais cruzados.
func _moita(st: SurfaceTool, p: Vector2, gira: float, larg: float, px: Rect2, fase: float) -> void:
	var o := (px.position + Vector2(1, 1)) / _AT
	var t := (px.size - Vector2(2, 2)) / _AT
	var alto := larg * px.size.y / px.size.x
	for k in 2:
		var d := _dir(gira + k * PI * 0.5) * larg * 0.5
		for q in [[-1, 1], [1, 1], [1, 0], [-1, 1], [1, 0], [-1, 0]]:
			st.set_color(Color.WHITE if k == 0 else Color(0.84, 0.78, 0.92))
			st.set_uv(o + t * Vector2((q[0] + 1) * 0.5, 1 - q[1]))
			st.set_uv2(Vector2(q[1] * 0.12, fase))
			st.add_vertex(Vector3(p.x, alto * q[1], p.y) + d * q[0])


## Fio com barriga: fita em pé de 6 cm.
static func _fio(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	const PARTES := 6
	var g := Vector3(0, 0.03, 0)
	var p := a
	for i in range(1, PARTES + 1):
		var t := float(i) / PARTES
		var q := a.lerp(b, t) - Vector3(0, 4.0 * t * (1.0 - t) * 0.9, 0)
		_face(st, p + g, q + g, q - g, p - g, _UV_NANQUIM, Color.WHITE)
		p = q


## Dois quadros cruzados com o coqueiro do atlas.
func _coqueiro(st: SurfaceTool, p: Vector2, alto: float) -> void:
	var larg := alto * _UV_COQUEIRO.size.x / _UV_COQUEIRO.size.y
	var gira := _sorte.randf() * PI
	var fase := _sorte.randf() * TAU
	var pe := Vector3(p.x, 0, p.y)
	var o := (_UV_COQUEIRO.position + Vector2(1, 1)) / _AT
	var t := (_UV_COQUEIRO.size - Vector2(2, 2)) / _AT
	for k in 2:
		var d := _dir(gira + k * PI * 0.5) * larg * 0.5
		for q in [[-1, 1], [1, 1], [1, 0], [-1, 1], [1, 0], [-1, 0]]:
			st.set_color(Color.WHITE if k == 0 else Color(0.84, 0.78, 0.92))
			st.set_uv(o + t * Vector2((q[0] + 1) * 0.5, 1 - q[1]))
			st.set_uv2(Vector2(q[1], fase))
			st.add_vertex(pe + d * q[0] + Vector3(0, alto * q[1], 0))


# ------------------------------------------------------------ aves
## Uma ave de 1,9 m de asa aberta (exagerada, para ler de longe): corpo, rabo, bico e asas em dois gomos.
static func _malha_ave() -> ArrayMesh:
	const CLARO := Color("#FFF3E2")
	const ASA := Color("#CFC2E6")
	const PONTA := Color("#3B2A48")
	const BICO := Color("#F2A65A")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, cor: Color) -> void:
		for v in [a, b, c]:
			st.set_color(cor)
			st.add_vertex(v)
	# corpo: losango comprido (frente em -Z)
	var f := Vector3(0, 0.02, -0.42)
	var r := Vector3(0, 0.03, 0.38)
	var c := Vector3(0, 0.11, -0.05)
	var b := Vector3(0, -0.12, -0.08)
	for s in [-1.0, 1.0]:
		var l := Vector3(0.10 * s, 0, -0.08)
		tri.call(f, c, l, CLARO)
		tri.call(c, r, l, CLARO)
		tri.call(f, l, b, ASA)
		tri.call(l, r, b, ASA)
		tri.call(r + Vector3(0, 0, -0.12), Vector3(0.13 * s, 0.03, 0.60), Vector3(0, 0.03, 0.54), PONTA)  # rabo
		# asa: gomo de dentro e ponta escura
		var a1 := Vector3(0.06 * s, 0.04, -0.20)
		var a2 := Vector3(0.06 * s, 0.04, 0.12)
		var m1 := Vector3(0.50 * s, 0.04, -0.28)
		var m2 := Vector3(0.50 * s, 0.04, 0.06)
		var p1 := Vector3(0.74 * s, 0.04, -0.19)
		var p2 := Vector3(0.70 * s, 0.04, 0.06)
		var p := Vector3(0.96 * s, 0.04, 0.06)
		tri.call(a1, m1, a2, CLARO)
		tri.call(m1, m2, a2, ASA)
		tri.call(m1, p1, m2, CLARO)
		tri.call(p1, p2, m2, ASA)
		tri.call(p1, p, p2, PONTA)
	tri.call(f + Vector3(-0.035, 0, 0), f + Vector3(0, -0.01, -0.13), f + Vector3(0.035, 0, 0), BICO)
	st.generate_normals()
	return st.commit()


func _montar_bando(b: Dictionary) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _malha_ave()
	mm.instance_count = b["aves"]
	for i in mm.instance_count:
		var p := Vector3.ZERO
		var giro := 0.0
		match String(b["forma"]):
			"v":
				var fila := ceili(i * 0.5)
				p = Vector3(fila * 1.7 * (1.0 if i % 2 else -1.0), 0, fila * 1.5)
			"solto":
				p = Vector3(_sorte.randf_range(-3, 3), _sorte.randf_range(-1.2, 1.2), i * 1.3)
			"roda":
				# espalhadas no círculo, cada uma num raio e altura
				giro = TAU * i / mm.instance_count + _sorte.randf_range(-0.4, 0.4)
				p = Vector3(float(b["volta"]) * _sorte.randf_range(0.7, 1.15), _sorte.randf_range(-4, 5), 0).rotated(Vector3.UP, giro)
		if giro == 0.0:
			p += Vector3(_sorte.randf_range(-0.3, 0.3), _sorte.randf_range(-0.3, 0.3), _sorte.randf_range(-0.3, 0.3))
		var base := Basis(Vector3.UP, giro).scaled(Vector3.ONE * float(b["tam"]) * _sorte.randf_range(0.9, 1.1))
		if giro != 0.0:
			base = base * Basis(Vector3.BACK, 0.35)  # inclinada para dentro da curva
		mm.set_instance_transform(i, Transform3D(base, p * (float(b["tam"]) if giro == 0.0 else 1.0)))
		mm.set_instance_color(i, b["cor"])
		mm.set_instance_custom_data(i, Color(_sorte.randf(), 0, 0))
	var no := MultiMeshInstance3D.new()
	no.name = "Bando%d" % _bandos.size()
	no.multimesh = mm
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.custom_aabb = AABB(Vector3(-24, -10, -24), Vector3(48, 20, 60))
	var sh := Shader.new()
	sh.code = _SHADER_AVE
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("ritmo", b["bate"])
	_materiais.append(mat)
	no.material_override = mat
	no.visible = false
	add_child(no)
	_bandos.append({"no": no, "def": b, "espera": 1.0 + 3.0 * _bandos.size(), "andou": -1.0, "de": Vector3.ZERO, "dir": Vector3.FORWARD, "t": 0.0})


func _voar(e: Dictionary, delta: float, olho: Vector3) -> void:
	var no: Node3D = e["no"]
	var b: Dictionary = e["def"]
	e["t"] += delta
	if float(b["volta"]) > 0.0:
		no.visible = true
		var t: float = e["t"]
		no.position = _centro + Vector3(sin(t * 0.05) * 26.0, float(b["alto"]) + sin(t * 0.13) * 3.0, cos(t * 0.04) * 20.0 + 12.0)
		no.rotation.y = fposmod(t * float(b["vel"]) / float(b["volta"]), TAU)
		return
	if e["andou"] < 0.0:
		e["espera"] -= delta
		if e["espera"] > 0.0:
			return
		soltar_bando(_bandos.find(e), olho)
	e["andou"] += delta * float(b["vel"])
	if e["andou"] > MEIO_CAMINHO * 2.0:
		e["andou"] = -1.0
		var esp: Vector2 = b["espera"]
		e["espera"] = _sorte.randf_range(esp.x, esp.y)
		no.visible = false
		return
	no.position = (e["de"] as Vector3) + (e["dir"] as Vector3) * float(e["andou"]) + Vector3(0, sin(float(e["t"]) * 0.6) * 1.2, 0)


## Manda o bando i atravessar o céu perto de quem joga, num rumo sorteado.
func soltar_bando(i: int, olho: Vector3) -> void:
	var e: Dictionary = _bandos[i]
	var d := _dir(_sorte.randf() * TAU)
	var lado := d.cross(Vector3.UP) * _sorte.randf_range(8.0, 34.0) * (1.0 if _sorte.randf() < 0.5 else -1.0)
	e["dir"] = d
	e["de"] = Vector3(olho.x, float(e["def"]["alto"]) + _sorte.randf_range(-2.0, 4.0), olho.z) + lado - d * MEIO_CAMINHO
	e["andou"] = 0.0
	var no: Node3D = e["no"]
	no.position = e["de"]
	no.basis = Basis.looking_at(d)
	no.visible = true
