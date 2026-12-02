class_name Iluminacao
extends Node3D
## Luzes das luminárias, pensadas para placa fraca (GT 710):
## - as luminárias mais perto da câmera ganham luz de verdade (OmniLight/SpotLight, sem sombra);
##   quantas: "reais" (0, 4, 8 ou 16). As outras não pesam nada.
## - todas desenham um círculo de luz suave no chão (1 draw call para todas, MultiMesh),
##   assim o ambiente parece iluminado mesmo longe da câmera.

const INTERVALO := 0.15  # segundos entre as trocas de qual luminária ganha luz de verdade
const MAX_CIRCULOS := 2000

var construtor: Construtor
var reais := 0
var circulos := true

var _pontos: Array = []  # [{t: Transform3D, tipo, alcance, energia, cor, angulo, chao}]
var _versao := -1
var _tempo := 0.0
var _omni: Array[OmniLight3D] = []
var _spot: Array[SpotLight3D] = []
var _mm: MultiMeshInstance3D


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


func _montar_circulos() -> void:
	var mm := _mm.multimesh
	var lista: Array = []
	if circulos:
		for p in _pontos:
			var t: Transform3D = p["t"]
			var dir := -t.basis.z
			var origem := t.origin
			var chao: float = p["chao"] + 0.012
			var altura := origem.y - chao
			if altura <= 0.1:
				continue
			var centro := Vector3(origem.x, chao, origem.z)
			var raio: float = p["alcance"] * 0.45
			var forca := 0.32
			if p["tipo"] == "spot" and dir.y < -0.15:
				var dist := altura / -dir.y
				centro = origem + dir * dist
				centro.y = chao
				raio = dist * tan(deg_to_rad(p["angulo"])) * 1.15
				forca = 0.42
			lista.append([centro, raio, (p["cor"] as Color) * forca])
			if lista.size() >= MAX_CIRCULOS:
				break
	mm.instance_count = lista.size()
	for k in lista.size():
		var r: float = lista[k][1]
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(r, 1, r)), lista[k][0]))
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
