class_name Sangue
extends Node3D
## Sangue reativo ao tiro (sangue de desenho, a única cor forte do jogo).
##
## Cada acerto usa a direção do tiro (de onde o jogador está até o ponto do acerto):
## - lança gotas que voam para cima e para frente, na direção da bala (e umas poucas para trás);
## - quando a gota cai no chão, vira uma manchinha lá;
## - se tem parede logo atrás do zumbi, o sangue gruda nela;
## - deixa uma poça no chão, esticada na direção do tiro, que cresce rapidinho.
##
## Leve para a GT 710: tudo em 2 MultiMesh (1 chamada de desenho para todas as gotas e
## 1 para todas as manchas), sem física de verdade (as gotas são só conta na CPU),
## no máximo 2 raios por acerto, e as manchas reaproveitam as mais velhas (anel).

const ATLAS := "res://dados/sangue/manchas.png"
const OPCOES := "user://opcoes_sangue.cfg"
## Sangue gruda só no mapa parado: não em porta nem em objeto solto (interativos.gd), que se mexem.
## (as janelas com barricada também ficam de fora: o corpo invisível delas deixava sangue grudado no ar)
const MASCARA_MAPA := 0xFFFFFFFF & ~(Interativos.CAMADA_OBJETO | Interativos.CAMADA_PORTA | Zumbi.CAMADA
		| Barricadas.CAMADA_JANELA | Barricadas.CAMADA_TABUAS)
const MAX_GOTAS := 640
const MAX_MANCHAS := 512
const GRAVIDADE := 15.0
const ARRASTO := 1.6
const VIDA_GOTA := 2.2
const COR := Color("#E8243B")
const COR_ESCURA := Color("#B5172E")
const CONFETE := [Color("#F7A8C4"), Color("#A8D8F7"), Color("#F7E7A1"), Color("#B9F0C2"), Color("#D2B8F5"), Color("#FFC59E")]
# células do atlas (ver ferramentas/gerar_sangue.py)
const CEL_DIRECIONAL := [0, 1, 2, 3, 4, 5]
const CEL_REDONDA := [6, 7, 8, 9]
const CEL_GOTAS := [10, 11, 12, 13, 14, 15]

## 0 = sem sangue, 1 = normal, 2 = o dobro. O menu do jogo pode mexer aqui.
static var intensidade := 1.0
## Troca o sangue por confete colorido (opção de sangue reduzido do GDD).
static var confete := false
static var _opcoes_lidas := false

var acertos := 0  # conta para os testes
var _excluir: Array[RID] = []

# gotas no ar (arrays paralelos; _n = quantas estão vivas, sempre nas primeiras posições)
var _n := 0
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _vida := PackedFloat32Array()
var _tam := PackedFloat32Array()
var _chao := PackedFloat32Array()  # altura do chão embaixo do acerto
var _parede := []  # null ou [Plane, ponto onde o raio bateu]: parede atrás do zumbi
var _cor := PackedColorArray()
var _mancha := PackedByteArray()  # 1 = deixa mancha quando cair

var _mm_gotas: MultiMesh
var _mm_manchas: MultiMesh
var _mancha_i := 0
var _centros := PackedVector3Array()  # onde cada mancha está (para os testes)
var _manchas_usadas := 0
var _crescendo: Array = []  # [indice, Transform3D final, t, atraso, duração]
var _camada := 0


static func carregar_opcoes() -> void:
	_opcoes_lidas = true
	var cfg := ConfigFile.new()
	if cfg.load(OPCOES) == OK:
		intensidade = clampf(float(cfg.get_value("sangue", "intensidade", 1.0)), 0.0, 2.0)
		confete = bool(cfg.get_value("sangue", "confete", false))


static func salvar_opcoes() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("sangue", "intensidade", intensidade)
	cfg.set_value("sangue", "confete", confete)
	cfg.save(OPCOES)


func _init() -> void:
	name = "Sangue"
	if not _opcoes_lidas:
		carregar_opcoes()
	_pos.resize(MAX_GOTAS)
	_vel.resize(MAX_GOTAS)
	_vida.resize(MAX_GOTAS)
	_tam.resize(MAX_GOTAS)
	_chao.resize(MAX_GOTAS)
	_parede.resize(MAX_GOTAS)
	_cor.resize(MAX_GOTAS)
	_mancha.resize(MAX_GOTAS)
	_centros.resize(MAX_MANCHAS)

	# gotas: bolinha de 5 lados (poucos triângulos), sem luz, cor por instância
	var bola := SphereMesh.new()
	bola.radius = 0.5
	bola.height = 1.0
	bola.radial_segments = 6
	bola.rings = 3
	var mat_g := StandardMaterial3D.new()
	mat_g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_g.vertex_color_use_as_albedo = true
	bola.material = mat_g
	_mm_gotas = MultiMesh.new()
	_mm_gotas.transform_format = MultiMesh.TRANSFORM_3D
	_mm_gotas.use_colors = true
	_mm_gotas.mesh = bola
	_mm_gotas.instance_count = MAX_GOTAS
	_mm_gotas.visible_instance_count = 0
	var mi_g := MultiMeshInstance3D.new()
	mi_g.name = "Gotas"
	mi_g.multimesh = _mm_gotas
	mi_g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# as gotas andam pelo mundo todo: caixa grande para nunca sumirem por engano
	mi_g.custom_aabb = AABB(Vector3(-500, -100, -500), Vector3(1000, 200, 1000))
	add_child(mi_g)

	# manchas: quadrado deitado no chão ou colado na parede, figura vem do atlas
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _material_manchas()
	_mm_manchas = MultiMesh.new()
	_mm_manchas.transform_format = MultiMesh.TRANSFORM_3D
	_mm_manchas.use_colors = true
	_mm_manchas.use_custom_data = true
	_mm_manchas.mesh = quad
	_mm_manchas.instance_count = MAX_MANCHAS
	_mm_manchas.visible_instance_count = 0
	var mi_m := MultiMeshInstance3D.new()
	mi_m.name = "Manchas"
	mi_m.multimesh = _mm_manchas
	mi_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_m.custom_aabb = mi_g.custom_aabb
	add_child(mi_m)


func _material_manchas() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform sampler2D atlas : filter_linear, repeat_disable;
varying vec2 celula;
varying vec4 cor;
void vertex() {
	float c = INSTANCE_CUSTOM.x;
	celula = vec2(mod(c, 4.0), floor(c / 4.0));
	cor = COLOR;
}
void fragment() {
	vec4 t = texture(atlas, (celula + clamp(UV, 0.01, 0.99)) * 0.25);
	if (t.a < 0.5) {
		discard;
	}
	ALBEDO = cor.rgb * t.r + vec3(1.0, 0.86, 0.88) * t.g * 0.6;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var tex: Texture2D = load(ATLAS) if ResourceLoader.exists(ATLAS) else null
	if tex == null and FileAccess.file_exists(ATLAS):
		tex = ImageTexture.create_from_image(Image.load_from_file(ATLAS))
	m.set_shader_parameter("atlas", tex)
	return m


func _ready() -> void:
	# desenha 1 gota e 1 mancha invisíveis nos 2 primeiros quadros: o Godot compila os
	# shaders agora, e não no primeiro tiro (evita a travadinha no primeiro sangue)
	var minusculo := Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0))
	_mm_gotas.set_instance_transform(0, minusculo)
	_mm_manchas.set_instance_transform(0, minusculo)
	_mm_manchas.set_instance_custom_data(0, Color(0, 0, 0, 0))
	_mm_gotas.visible_instance_count = 1
	_mm_manchas.visible_instance_count = 1
	await get_tree().process_frame
	await get_tree().process_frame
	if _n == 0:
		_mm_gotas.visible_instance_count = 0
	if _manchas_usadas == 0:
		_mm_manchas.visible_instance_count = 0


## O que os raios do sangue devem ignorar (o jogador, por exemplo).
func ignorar(rids: Array[RID]) -> void:
	_excluir = rids


func gotas_no_ar() -> int:
	return _n


func manchas_no_mapa() -> int:
	return _manchas_usadas


func centro_da_mancha(i: int) -> Vector3:
	return _centros[i]


func limpar() -> void:
	_n = 0
	_manchas_usadas = 0
	_mancha_i = 0
	_crescendo.clear()
	_mm_gotas.visible_instance_count = 0
	_mm_manchas.visible_instance_count = 0


## Um acerto. origem = de onde veio o tiro (câmera), ponto = onde a bala pegou.
## forca: 1 = tiro normal; a escopeta soma vários. extra: rids a ignorar (o próprio zumbi).
func acerto(origem: Vector3, ponto: Vector3, forca: float = 1.0, cabeca: bool = false, morte: bool = false, extra: Array[RID] = []) -> void:
	if intensidade <= 0.0 or not is_inside_tree():
		return
	acertos += 1
	var dir := ponto - origem
	if dir.length_squared() < 0.0001:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var plano := Vector3(dir.x, 0.0, dir.z)
	plano = plano.normalized() if plano.length_squared() > 0.0001 else Vector3.FORWARD

	var excluir: Array[RID] = _excluir.duplicate()
	excluir.append_array(extra)
	var espaco := get_world_3d().direct_space_state

	# 1) chão embaixo do acerto
	var chao_y := ponto.y - 1.5
	var tem_chao := false
	var q := PhysicsRayQueryParameters3D.create(ponto + Vector3.UP * 0.1, ponto + Vector3.DOWN * 6.0, MASCARA_MAPA, excluir)
	var r := espaco.intersect_ray(q)
	if not r.is_empty():
		chao_y = r["position"].y
		tem_chao = true

	# 2) parede atrás do zumbi, na direção do tiro
	var alcance_parede := 3.5 if morte else 2.6
	q = PhysicsRayQueryParameters3D.create(ponto, ponto + dir * alcance_parede, MASCARA_MAPA, excluir)
	r = espaco.intersect_ray(q)
	var parede: Variant = null
	if not r.is_empty():
		var n: Vector3 = r["normal"]
		var col: Object = r["collider"]
		# só vale parede de verdade, virada para o jogador (nada de outro zumbi nem parede de raspão)
		if absf(n.y) < 0.6 and n.dot(-dir) > 0.4 and not (col and col.has_meta("boneco")):
			parede = [Plane(n, r["position"]), r["position"]]
			var tam_p := (0.55 if cabeca else 0.4) * (1.6 if morte else 1.0) * sqrt(forca)
			var dist: float = ponto.distance_to(r["position"])
			_mancha_parede(r["position"], n, dir, tam_p * lerpf(1.2, 0.7, dist / alcance_parede), dist / 9.0)

	# 3) gotas voando
	var k := intensidade * sqrt(clampf(forca, 1.0, 4.0))
	var qtd := int((130.0 if morte else (65.0 if cabeca else 42.0)) * k)
	var velocidade := (1.35 if morte else 1.0) * (1.15 if cabeca else 1.0)
	var lado := plano.cross(Vector3.UP)
	var cima_dir := lado.cross(dir).normalized()  # "para cima" visto pela bala
	for i in qtd:
		var para_tras := randf() < 0.08  # respingo de entrada, voltando um pouco para o jogador
		var d: Vector3
		if para_tras:
			d = -dir * randf_range(0.5, 1.4)
			d.y += randf_range(0.0, 0.8)
		else:
			# jato em cone fechado em volta da direção da bala (a maioria bem reta,
			# uma parte abre mais), com só um tiquinho de subida
			var abre := deg_to_rad(randf_range(0.0, 14.0) if randf() < 0.7 else randf_range(14.0, 32.0))
			var giro := randf() * TAU
			var desvio := lado * cos(giro) + cima_dir * sin(giro)
			d = (dir * cos(abre) + desvio * sin(abre)) * randf_range(4.0, 10.0)
			d.y += randf_range(0.0, 0.9)
		var tam := randf_range(0.03, 0.08) * (1.3 if morte else 1.0)
		if para_tras:
			tam *= 0.7
		elif randf() < 0.12:
			tam *= 1.8  # umas gotonas
		_soltar(ponto + Vector3(randf_range(-0.05, 0.05), randf_range(-0.05, 0.05), randf_range(-0.05, 0.05)),
			d * velocidade, tam, chao_y, parede, i % 3 == 0 or tam > 0.09)

	# 4) poça esticada no chão, na direção do tiro
	if tem_chao:
		var tam_poca := (1.0 if cabeca else 0.8) * sqrt(k)
		var frente := randf_range(0.35, 0.9)
		var centro := Vector3(ponto.x, chao_y, ponto.z) + plano * frente
		_mancha_chao(centro, plano, Vector2(tam_poca * 1.7, tam_poca), _sortear(CEL_DIRECIONAL), 0.12, 0.25)
		if morte:
			# poça grande embaixo de onde ele caiu, crescendo devagar
			var sob := Vector3(ponto.x, chao_y, ponto.z) + plano * 0.5
			var t_morte := randf_range(1.5, 2.0) * sqrt(k)
			_mancha_chao(sob, plano.rotated(Vector3.UP, randf() * TAU), Vector2(t_morte, t_morte), _sortear(CEL_REDONDA), 0.3, 1.6)
			_mancha_chao(sob + plano * t_morte * 0.6, plano, Vector2(t_morte * 1.3, t_morte * 0.8), _sortear(CEL_DIRECIONAL), 0.2, 0.5)


func _soltar(p: Vector3, v: Vector3, tam: float, chao_y: float, parede: Variant, deixa_mancha: bool) -> void:
	var i := _n
	if i >= MAX_GOTAS:
		i = randi() % MAX_GOTAS  # cheio: troca uma qualquer
	else:
		_n += 1
	_pos[i] = p
	_vel[i] = v
	_vida[i] = VIDA_GOTA
	_tam[i] = tam
	_chao[i] = chao_y
	_parede[i] = parede
	_cor[i] = _cor_nova()
	_mancha[i] = 1 if deixa_mancha else 0


## Onde o caminho de "de" até "ate" bate numa parede: [ponto, normal] ou null. Ignora zumbis.
func _parede_em(de: Vector3, ate: Vector3) -> Variant:
	var q := PhysicsRayQueryParameters3D.create(de, ate, MASCARA_MAPA, _excluir)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return null
	var col: Object = r["collider"]
	if col and col.has_meta("boneco"):
		return null
	if absf((r["normal"] as Vector3).y) > 0.6:
		return null
	return [r["position"], r["normal"]]


## Altura do chão embaixo de p (null se não tem nada perto). Ignora zumbis.
func _chao_em(p: Vector3, perto_de: float) -> Variant:
	var de := Vector3(p.x, maxf(p.y, perto_de) + 0.4, p.z)
	var q := PhysicsRayQueryParameters3D.create(de, Vector3(p.x, perto_de - 3.0, p.z), MASCARA_MAPA, _excluir)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return null
	var col: Object = r["collider"]
	if col and col.has_meta("boneco"):
		return null
	if (r["normal"] as Vector3).y < 0.6:
		return null
	return r["position"].y


func _cor_nova() -> Color:
	if confete:
		return CONFETE[randi() % CONFETE.size()]
	return COR.lerp(COR_ESCURA, randf() * 0.5)


func _sortear(lista: Array) -> int:
	return lista[randi() % lista.size()]


func _process(delta: float) -> void:
	if _n > 0:
		_mover_gotas(minf(delta, 0.05))
	if not _crescendo.is_empty():
		_crescer(delta)


func _mover_gotas(dt: float) -> void:
	var i := 0
	var arrasto := maxf(1.0 - ARRASTO * dt, 0.0)
	while i < _n:
		var v := _vel[i]
		v.y -= GRAVIDADE * dt
		v *= arrasto
		var p := _pos[i] + v * dt
		_vida[i] -= dt
		var caiu := p.y <= _chao[i]
		if caiu and _mancha[i] == 1:
			# o chão foi medido embaixo do zumbi; longe dali pode ser outra altura (mesa,
			# degrau, buraco). Confere com 1 raio só nas gotas que deixam mancha.
			var chao_aqui: Variant = _chao_em(p, _chao[i])
			if chao_aqui == null:
				_mancha[i] = 0  # sem chão por perto: cai sem deixar mancha
			elif absf(chao_aqui - _chao[i]) > 0.03:
				_chao[i] = chao_aqui
				caiu = p.y <= _chao[i]
		var bateu := false
		var plano: Variant = _parede[i]
		if plano != null and (plano[0] as Plane).distance_to(p) < 0.0:
			var pl0: Plane = plano[0]
			# só gruda indo contra a parede e perto de onde o raio bateu (o plano é infinito,
			# a parede não): fora disso a gota segue voando e esquece a parede
			if v.dot(pl0.normal) < 0.0 and pl0.project(p).distance_to(plano[1]) < 1.2:
				bateu = true
				if _mancha[i] == 1:
					# confere com 1 raio se a parede existe mesmo ali (coluna fina, quina...)
					var onde: Variant = _parede_em(_pos[i], p + v.normalized() * 0.15)
					if onde == null:
						bateu = false
						_parede[i] = null
					else:
						_parede[i] = [Plane(onde[1], onde[0]), onde[0]]
						plano = _parede[i]
			else:
				_parede[i] = null
		if caiu or bateu or _vida[i] <= 0.0:
			if _mancha[i] == 1:
				if bateu:
					var pl: Plane = plano[0]
					_mancha_parede(pl.project(p), pl.normal, v.normalized(), _tam[i] * randf_range(4.0, 7.0), 0.0, _cor[i])
				elif caiu:
					var hv := Vector3(v.x, 0.0, v.z)
					var tam := _tam[i] * randf_range(5.0, 9.0)
					_mancha_chao(Vector3(p.x, _chao[i], p.z), hv, Vector2(tam * 1.4, tam), _sortear(CEL_GOTAS), 0.0, 0.08, _cor[i])
			# tira a gota: a última viva vem para o lugar dela
			_n -= 1
			_pos[i] = _pos[_n]
			_vel[i] = _vel[_n]
			_vida[i] = _vida[_n]
			_tam[i] = _tam[_n]
			_chao[i] = _chao[_n]
			_parede[i] = _parede[_n]
			_cor[i] = _cor[_n]
			_mancha[i] = _mancha[_n]
			continue
		_pos[i] = p
		_vel[i] = v
		# gota esticada na direção em que voa (parece um jato)
		var vel := v.length()
		var t := Transform3D()
		if vel > 0.3:
			var cima := Vector3.UP if absf(v.y) < vel * 0.98 else Vector3.RIGHT
			t.basis = Basis.looking_at(v / vel, cima)
		var s := _tam[i]
		t.basis = t.basis * Basis.from_scale(Vector3(s, s, s * (1.0 + minf(vel * 0.25, 2.5))))
		t.origin = p
		_mm_gotas.set_instance_transform(i, t)
		_mm_gotas.set_instance_color(i, _cor[i])
		i += 1
	_mm_gotas.visible_instance_count = _n


## Mancha no chão. "frente" diz para onde o rastro do desenho aponta (o atlas aponta para +X).
func _mancha_chao(centro: Vector3, frente: Vector3, tam: Vector2, celula: int, atraso: float, duracao: float, cor: Variant = null) -> void:
	frente.y = 0.0
	if frente.length_squared() < 0.0001:
		frente = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	frente = frente.normalized()
	var lado := frente.cross(Vector3.UP).normalized()
	# poça grande não pode passar da borda (mesa, degrau, beirada): encolhe até caber
	if tam.x > 0.25:
		var k := 1.0
		for tentativa in 4:
			if _apoiada(centro, frente * tam.x * k * 0.42, lado * tam.y * k * 0.42):
				break
			k *= 0.6
		if k < 0.13:
			return  # nem pequena cabe (beirada fina): sem poça
		tam *= k
	_camada = (_camada + 1) % 40
	# QuadMesh fica em pé (plano XY): X = rastro do desenho, Y = lado, Z = normal (para cima)
	var t := Transform3D(Basis(frente * tam.x, lado * tam.y, Vector3.UP), centro + Vector3.UP * (0.006 + _camada * 0.0004))
	_nova_mancha(t, celula, atraso, duracao, cor)


## Todo o contorno da poça (8 pontos) tem chão na mesma altura do centro?
func _apoiada(centro: Vector3, eixo_a: Vector3, eixo_b: Vector3) -> bool:
	for k in 8:
		var a := TAU * k / 8.0
		var p := centro + eixo_a * cos(a) + eixo_b * sin(a)
		var y: Variant = _chao_em(p + Vector3.UP * 0.05, centro.y)
		if y == null or absf(float(y) - centro.y) > 0.06:
			return false
	return true


## Todo o contorno da mancha (8 pontos) tem parede no mesmo plano do centro?
func _apoiada_parede(ponto: Vector3, normal: Vector3, eixo_a: Vector3, eixo_b: Vector3) -> bool:
	var espaco := get_world_3d().direct_space_state
	var pl := Plane(normal, ponto)
	for k in 8:
		var a := TAU * k / 8.0
		var p := ponto + eixo_a * cos(a) + eixo_b * sin(a)
		var q := PhysicsRayQueryParameters3D.create(p + normal * 0.08, p - normal * 0.08, MASCARA_MAPA, _excluir)
		var r := espaco.intersect_ray(q)
		if r.is_empty() or (r["normal"] as Vector3).dot(normal) < 0.9 or absf(pl.distance_to(r["position"])) > 0.04:
			return false
	return true


func _mancha_parede(ponto: Vector3, normal: Vector3, dir: Vector3, tam: float, atraso: float, cor: Variant = null) -> void:
	# o rastro segue a bala, "escorrendo" pela parede
	var ao_longo := dir - normal * dir.dot(normal)
	if ao_longo.length_squared() < 0.0001:
		ao_longo = Vector3.DOWN - normal * Vector3.DOWN.dot(normal)
	ao_longo = ao_longo.normalized()
	var outro := normal.cross(ao_longo).normalized()
	# mancha não pode passar da quina (coluna, batente, fim da parede): encolhe até caber
	if tam > 0.12:
		var k := 1.0
		for tentativa in 4:
			if _apoiada_parede(ponto, normal, ao_longo * tam * 1.3 * k * 0.42, outro * tam * k * 0.42):
				break
			k *= 0.6
		if k < 0.13:
			return  # nem pequena cabe (quina fina): sem mancha
		tam *= k
	_camada = (_camada + 1) % 40
	var t := Transform3D(Basis(ao_longo * tam * 1.3, outro * tam, normal), ponto + normal * (0.008 + _camada * 0.0004))
	_nova_mancha(t, _sortear(CEL_DIRECIONAL) if tam > 0.25 else _sortear(CEL_GOTAS), atraso, 0.1, cor)


func _nova_mancha(final: Transform3D, celula: int, atraso: float, duracao: float, cor: Variant) -> void:
	var i := _mancha_i
	_mancha_i = (_mancha_i + 1) % MAX_MANCHAS
	_manchas_usadas = mini(_manchas_usadas + 1, MAX_MANCHAS)
	_mm_manchas.visible_instance_count = _manchas_usadas
	_centros[i] = final.origin
	var c: Color = cor if cor != null else _cor_nova()
	_mm_manchas.set_instance_color(i, c.darkened(0.08))
	_mm_manchas.set_instance_custom_data(i, Color(float(celula), 0, 0, 0))
	# se essa vaga ainda estava crescendo, esquece
	for k in range(_crescendo.size() - 1, -1, -1):
		if _crescendo[k][0] == i:
			_crescendo.remove_at(k)
	var t0 := final
	t0.basis = final.basis * Basis.from_scale(Vector3(0.001, 0.001, 1.0))
	_mm_manchas.set_instance_transform(i, t0)
	_crescendo.append([i, final, 0.0, atraso, maxf(duracao, 0.01)])


func _crescer(dt: float) -> void:
	for k in range(_crescendo.size() - 1, -1, -1):
		var c: Array = _crescendo[k]
		c[2] += dt
		var t: float = (c[2] - c[3]) / c[4]
		if t <= 0.0:
			continue
		var fim: Transform3D = c[1]
		if t >= 1.0:
			_mm_manchas.set_instance_transform(c[0], fim)
			_crescendo.remove_at(k)
			continue
		# cresce rápido e dá uma passadinha do tamanho (fica com cara de desenho)
		var e := 1.0 - pow(1.0 - t, 3.0)
		e = e + sin(t * PI) * 0.08
		var tt := fim
		tt.basis = fim.basis * Basis.from_scale(Vector3(e, e, 1.0))
		_mm_manchas.set_instance_transform(c[0], tt)
