class_name ChaoRua
extends RefCounted
## Chão do lado de fora do mapa (só no jogo): gramado colado na parede, calçada de ondas, rua com
## faixa e meio-fio dando a volta no quarteirão e cimento entre os prédios. O CeuCidade é quem cria.
##
## Leve: tudo plano, em 0 m (mesma altura do terreno, que continua dando a colisão), uma malha e um
## desenho só. As imagens são camadas de uma textura; a luz dos postes já vem pintada no alfa.
## Imagens: dados/ceu/rua_*.png (ferramentas/gerar_rua.py). As distâncias abaixo são as de lá.

const LARGURA := 20.0  # do mapa até os prédios
const VOLTA := 16.0  # metros por imagem no gramado e entre os prédios
const POSTE := 9.0  # distância do poste (a poça de luz está pintada aí)
const LONGE := 110.0  # até onde vai o chão, passando pelos prédios (a cidade pintada tapa o resto)
const IMAGENS := ["rua_faixa", "rua_esquina", "rua_quintal", "rua_grama"]
enum { FAIXA, ESQUINA, QUINTAL, GRAMA }
const LUZ_POSTE := Vector3(1.12, 0.90, 0.72)

const _SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2DArray imagens : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 noite = vec3(1.0);
uniform vec3 poste = vec3(1.0);
void fragment() {
	vec4 c = texture(imagens, vec3(UV, UV2.x));
	ALBEDO = c.rgb * mix(noite, max(noite, poste), c.a);
}
"""

static var _imagens: Texture2DArray


## Vãos entre postes de um lado do mapa: cada vão leva uma imagem da rua inteira.
static func vaos(compr: float) -> int:
	return maxi(2, roundi(compr / 17.0))


static func _textura() -> Texture2DArray:
	if _imagens:
		return _imagens
	var lista: Array[Image] = []
	for nome in IMAGENS:
		var tex := Catalogo.imagem(CeuCidade.PASTA, nome)
		if tex == null:
			return null
		var img: Image = tex.get_image().duplicate()
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		img.generate_mipmaps()
		lista.append(img)
	_imagens = Texture2DArray.new()
	_imagens.create_from_images(lista)
	return _imagens


static func material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = _SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("imagens", _textura())
	return mat


## area: retângulo do mapa; faixas: pedaços do terreno sem os buracos de escada (main._faixas_terreno).
static func malha(area: Rect2, faixas: Array[Rect2]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for f in faixas:
		var r := f.intersection(area)
		if r.has_area():
			_no_mundo(st, r, GRAMA)
	for lado in 4:
		var n: Vector2 = CeuCidade.LADOS[lado]
		var tg := Vector2(-n.y, n.x)
		var compr := absf(area.size.dot(tg))
		var a := area.get_center() + n * area.size * 0.5 - tg * compr * 0.5
		# meio pixel de folga na largura: a borda de fora não puxa a cor da de dentro
		_quadro(st, a, tg * compr, n * LARGURA, Rect2(0, 0.0005, vaos(compr), 0.999), FAIXA)
		_quadro(st, a + tg * compr, tg * LARGURA, n * LARGURA, Rect2(0.0005, 0.0005, 0.999, 0.999), ESQUINA)
	var d := area.grow(LARGURA)
	var g := area.grow(LARGURA + LONGE)
	_no_mundo(st, Rect2(g.position, Vector2(g.size.x, LONGE)), QUINTAL)
	_no_mundo(st, Rect2(g.position.x, d.end.y, g.size.x, LONGE), QUINTAL)
	_no_mundo(st, Rect2(g.position.x, d.position.y, LONGE, d.size.y), QUINTAL)
	_no_mundo(st, Rect2(d.end.x, d.position.y, LONGE, d.size.y), QUINTAL)
	return st.commit()


static func _no_mundo(st: SurfaceTool, r: Rect2, camada: int) -> void:
	_quadro(st, r.position, Vector2(r.size.x, 0), Vector2(0, r.size.y), Rect2(r.position / VOLTA, r.size / VOLTA), camada)


## Quadro no chão a partir do canto p, com os lados u e v (metros).
static func _quadro(st: SurfaceTool, p: Vector2, u: Vector2, v: Vector2, uv: Rect2, camada: int) -> void:
	var cantos := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	# a frente do triângulo no Godot é a horária: olhando de cima, depende do lado para onde v aponta
	var ordem := [0, 1, 2, 0, 2, 3] if u.cross(v) > 0.0 else [0, 2, 1, 0, 3, 2]
	for k in ordem:
		var c: Vector2 = cantos[k]
		var q := p + u * c.x + v * c.y
		st.set_uv(uv.position + uv.size * c)
		st.set_uv2(Vector2(camada, 0))
		st.add_vertex(Vector3(q.x, 0, q.y))
