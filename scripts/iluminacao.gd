class_name Iluminacao
extends Node3D
## Luzes das luminárias, pensadas para placa fraca (GT 710):
## - as luminárias mais perto da câmera ganham luz de verdade (OmniLight/SpotLight, sem sombra);
##   quantas: "reais" (0, 4, 8 ou 16). As outras não pesam nada.
## - todas desenham um círculo de luz suave onde a luz bate primeiro (chão, mesa, balcão, parede...),
##   1 draw call para todas (MultiMesh). O "onde bate" é calculado só quando o mapa muda.

const INTERVALO := 0.15  # segundos entre as trocas de qual luminária ganha luz de verdade
const MAX_CIRCULOS := 2000
const CELULA := 2.0  # metros: grade para achar rápido as peças embaixo de cada luz
const FORCA_OMNI := 0.13
const FORCA_SPOT := 0.17

var construtor: Construtor
var reais := 0
var circulos := true
## Com a luz assada ligada, desativa as luzes e manchas do modo clássico.
var desligada := false:
	set(valor):
		if desligada != valor:
			desligada = valor
			_versao = -1
var forca_circulos := 1.0:
	set(valor):
		forca_circulos = valor
		_versao = -1

var _pontos: Array = []  # [{t: Transform3D, tipo, alcance, energia, cor, angulo, chao}]
var _versao := -1
var _tempo := 0.0
var _omni: Array[OmniLight3D] = []
var _spot: Array[SpotLight3D] = []
var _mm: MultiMeshInstance3D
var _caixas: Array = []  # caixas (AABB no mundo) das partes das peças, para ver onde a luz bate
var _grade: Dictionary = {}  # Vector2i -> [índices em _caixas]
var _circulos: Array = []  # [centro, raio, cor, normal] do último cálculo


func _ready() -> void:
	_mm = MultiMeshInstance3D.new()
	_mm.name = "CirculosDeLuz"
	_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var quad := PlaneMesh.new()
	quad.size = Vector2(2, 2)
	mm.mesh = quad
	_mm.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	grad.add_point(0.45, Color(1, 1, 1, 0.55))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	mat.albedo_texture = tex
	_mm.material_override = mat
	add_child(_mm)


func _process(delta: float) -> void:
	if construtor == null:
		return
	if desligada:
		if _versao != -2:
			_versao = -2
			_pontos.clear()
			_montar_circulos()
			_escolher_reais()
		return
	if construtor.versao != _versao:
		_versao = construtor.versao
		_coletar()
		_montar_circulos()
	_tempo -= delta
	if _tempo <= 0.0:
		_tempo = INTERVALO
		_escolher_reais()


## Lê os pontos de luz de todas as luminárias visíveis.
func _coletar() -> void:
	_pontos.clear()
	for i in construtor._nos.size():
		var no := construtor._nos[i]
		if not Catalogo.pecas()[construtor.pecas[i]["id"]].has("luzes"):
			continue
		if not is_instance_valid(no) or not no.is_inside_tree() or not no.visible \
				or String(no.get_meta("fantasma", "")) == "cima":
			continue
		for filho in no.get_children():
			if filho is Node3D and filho.has_meta("tipo"):
				var m := filho as Node3D
				_pontos.append({
					"t": m.global_transform, "tipo": String(m.get_meta("tipo", "omni")),
					"alcance": float(m.get_meta("alcance", 5.0)), "energia": float(m.get_meta("energia", 1.0)),
					"cor": m.get_meta("cor", Color.WHITE), "angulo": float(m.get_meta("angulo", 35.0)),
					"chao": float(construtor.pecas[i]["y"]),
				})


## Guarda as caixas de todas as partes das peças (menos as luminárias), numa grade 2×2 m.
func _coletar_caixas() -> void:
	_caixas.clear()
	_grade.clear()
	for i in construtor._nos.size():
		var no := construtor._nos[i]
		if Catalogo.pecas()[construtor.pecas[i]["id"]].has("luzes"):
			continue
		if not is_instance_valid(no) or not no.is_inside_tree() or not no.visible \
				or String(no.get_meta("fantasma", "")) == "cima":
			continue
		for filho in no.find_children("*", "MeshInstance3D", true, false):
			var mi := filho as MeshInstance3D
			if mi.mesh == null:
				continue
			var caixa: AABB = mi.global_transform * mi.get_aabb()
			var k := _caixas.size()
			_caixas.append(caixa)
			var a := Vector2i(floori(caixa.position.x / CELULA), floori(caixa.position.z / CELULA))
			var b := Vector2i(floori(caixa.end.x / CELULA), floori(caixa.end.z / CELULA))
			for cx in range(a.x, b.x + 1):
				for cz in range(a.y, b.y + 1):
					var c := Vector2i(cx, cz)
					if not _grade.has(c):
						_grade[c] = []
					_grade[c].append(k)


## Primeiro lugar onde o raio bate: [distância, normal da face]. Sem nada: [INF, ...].
func _raio(origem: Vector3, dir: Vector3, maximo: float) -> Array:
	var fim := origem + dir * maximo
	var a := Vector2i(floori(minf(origem.x, fim.x) / CELULA), floori(minf(origem.z, fim.z) / CELULA))
	var b := Vector2i(floori(maxf(origem.x, fim.x) / CELULA), floori(maxf(origem.z, fim.z) / CELULA))
	var melhor := maximo
	var normal := Vector3.UP
	var achou := false
	var vistos := {}
	for cx in range(a.x, b.x + 1):
		for cz in range(a.y, b.y + 1):
			for k in _grade.get(Vector2i(cx, cz), []):
				if vistos.has(k):
					continue
				vistos[k] = true
				var r := _bate_caixa(_caixas[k], origem, dir)
				if r[0] >= 0.0 and r[0] < melhor:
					melhor = r[0]
					normal = r[1]
					achou = true
	return [melhor if achou else INF, normal]


## Raio contra caixa (método das placas). Devolve [t de entrada, normal da face] ou [-1, ...].
func _bate_caixa(caixa: AABB, o: Vector3, d: Vector3) -> Array:
	var t_ent := -INF
	var t_sai := INF
	var normal := Vector3.UP
	for eixo in 3:
		var mn := caixa.position[eixo]
		var mx := caixa.end[eixo]
		if absf(d[eixo]) < 1e-6:
			if o[eixo] < mn or o[eixo] > mx:
				return [-1.0, normal]
			continue
		var t1 := (mn - o[eixo]) / d[eixo]
		var t2 := (mx - o[eixo]) / d[eixo]
		var n := Vector3.ZERO
		n[eixo] = -signf(d[eixo])
		if t1 > t2:
			var tmp := t1
			t1 = t2
			t2 = tmp
		if t1 > t_ent:
			t_ent = t1
			normal = n
		t_sai = minf(t_sai, t2)
		if t_ent > t_sai:
			return [-1.0, normal]
	if t_sai < 0.0 or t_ent < 0.0:
		return [-1.0, normal]  # começa dentro da caixa: ignora (é a própria luminária/teto)
	return [t_ent, normal]


func _montar_circulos() -> void:
	var mm := _mm.multimesh
	var lista: Array = []
	if circulos:
		_coletar_caixas()
		for p in _pontos:
			var t: Transform3D = p["t"]
			var origem := t.origin
			var spot: bool = p["tipo"] == "spot"
			var dir := (-t.basis.z).normalized() if spot else Vector3.DOWN
			var maximo := maxf(float(p["alcance"]), 1.0) * (1.0 if spot else 1.5)
			var r := _raio(origem, dir, maximo)
			var dist: float = r[0]
			var normal: Vector3 = r[1]
			if dist == INF:
				# não bateu em peça nenhuma: usa o chão do andar
				var altura := origem.y - float(p["chao"])
				if dir.y > -0.15 or altura <= 0.1:
					continue
				dist = altura / -dir.y
				if dist > maximo:
					continue
				normal = Vector3.UP
			if dist < 0.05:
				continue
			var centro := origem + dir * dist + normal * 0.012
			var raio: float = float(p["alcance"]) * 0.45
			var forca := FORCA_OMNI
			if spot:
				raio = dist * tan(deg_to_rad(p["angulo"])) * 1.15
				forca = FORCA_SPOT
			else:
				raio = minf(raio, dist * 1.3)  # luz perto da mesa: círculo menor
			lista.append([centro, raio, (p["cor"] as Color) * (forca * forca_circulos), normal])
			if lista.size() >= MAX_CIRCULOS:
				break
	_circulos = lista
	mm.instance_count = lista.size()
	for k in lista.size():
		var r: float = lista[k][1]
		var n: Vector3 = lista[k][3]
		var base := Basis.IDENTITY
		if not n.is_equal_approx(Vector3.UP):
			# deita o círculo na face que a luz acertou (parede, lado do móvel)
			var lado := Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT
			var x := lado.cross(n).normalized()
			base = Basis(x, n, x.cross(n))
		mm.set_instance_transform(k, Transform3D(base * Basis.from_scale(Vector3(r, 1, r)), lista[k][0]))
		var c: Color = lista[k][2]
		mm.set_instance_color(k, Color(c.r, c.g, c.b, 1.0))
	_mm.visible = not lista.is_empty()


## Liga luz de verdade nas luminárias mais perto da câmera.
func _escolher_reais() -> void:
	var cam := get_viewport().get_camera_3d()
	var ordem: Array = []
	if cam and reais > 0:
		var olho := cam.global_position
		for k in _pontos.size():
			ordem.append([olho.distance_squared_to((_pontos[k]["t"] as Transform3D).origin), k])
		ordem.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		ordem = ordem.slice(0, reais)
	var n_omni := 0
	var n_spot := 0
	for item in ordem:
		var p: Dictionary = _pontos[item[1]]
		var luz: Light3D
		if p["tipo"] == "spot":
			if n_spot >= _spot.size():
				var s := SpotLight3D.new()
				s.shadow_enabled = false
				s.spot_attenuation = 0.8
				add_child(s)
				_spot.append(s)
			var sp := _spot[n_spot]
			n_spot += 1
			sp.spot_range = p["alcance"]
			sp.spot_angle = p["angulo"]
			luz = sp
		else:
			if n_omni >= _omni.size():
				var o := OmniLight3D.new()
				o.shadow_enabled = false
				o.omni_attenuation = 1.2
				add_child(o)
				_omni.append(o)
			var om := _omni[n_omni]
			n_omni += 1
			om.omni_range = p["alcance"]
			luz = om
		luz.global_transform = p["t"]
		luz.light_color = p["cor"]
		luz.light_energy = p["energia"]
		luz.visible = true
	for k in range(n_omni, _omni.size()):
		_omni[k].visible = false
	for k in range(n_spot, _spot.size()):
		_spot[k].visible = false


func qtd_reais_acesas() -> int:
	var n := 0
	for l in _omni:
		n += 1 if l.visible else 0
	for l in _spot:
		n += 1 if l.visible else 0
	return n


func qtd_pontos() -> int:
	return _pontos.size()


func definir(nova_reais: int, com_circulos: bool) -> void:
	reais = clampi(nova_reais, 0, 32)
	circulos = com_circulos
	_versao = -1
	_tempo = 0.0
