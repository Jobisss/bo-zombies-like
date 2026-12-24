class_name Telas
extends Node3D
## Luz das telas dos monitores, AO VIVO (não fica gravada no mapa):
##   - antes ela entrava na luz assada por vértice e ficava "pintada" na mesa: o monitor voava com
##     um tiro e a poça de luz continuava lá, no lugar antigo;
##   - agora, 10 vezes por segundo, as MAX telas acesas mais perto da câmera vão para uma texturinha
##     (global "luz_telas") e o shader das peças soma essa luz em cada vértice (Catalogo._SHADER_ASSADO).
##     Tela que levou tiro (interativos: meta "tela_apagada") sai da conta.
##   - o halo frio na frente da tela (clima "noite", Brilhos) também é feito aqui e segue o monitor.
## Custo: 1 textura de 3×MAX pixels atualizada 10×/s e um laço curto no vertex shader; 1 draw para os halos
## (malha de MAX quadradinhos refeita 10×/s).

const MAX := 16
const ALCANCE_VISTA := 22.0  # m da câmera: mais longe que isso a tela não ilumina nada que se veja
const INTERVALO := 0.1
const HALO_TELA := 0.47
const FORCA_TELA := 0.15

## Luzes passageiras ou que mudam jogando (reacoes.gd): geladeira aberta, farol, faísca...
## chave -> {pos, cor, alcance, energia, [dir, angulo]}. Sem "angulo" ilumina para todo lado.
var vivas: Dictionary = {}
## Luz em cima das portas: a cor é a da própria lâmpada (âmbar trancada, ciano aberta).
const ALCANCE_PORTA := 1.9
const ENERGIA_PORTA := 0.38
var _portas: Array[int] = []

var construtor: Construtor
var luz_assada: LuzAssada
var brilhos: Brilhos

var _img: Image
var _tex: ImageTexture
var _t := 0.0
var _versao := -1
var _pecas: Array[int] = []
var _halos: MeshInstance3D

static var _registrado := false


func _ready() -> void:
	_img = Image.create(3, MAX, false, Image.FORMAT_RGBAF)
	_img.fill(Color(0, 0, 0, 0))
	_tex = ImageTexture.create_from_image(_img)
	registrar(_tex)
	RenderingServer.global_shader_parameter_set("luz_telas", _tex)
	RenderingServer.global_shader_parameter_set("luz_telas_n", 0)
	_montar_halos()


## Cria os globais do shader (chamado também pelo Catalogo, antes do primeiro material assado).
static func registrar(tex: Texture2D = null) -> void:
	if _registrado:
		return
	_registrado = true
	if tex == null:
		var img := Image.create(3, MAX, false, Image.FORMAT_RGBAF)
		tex = ImageTexture.create_from_image(img)
	RenderingServer.global_shader_parameter_add("luz_telas", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, tex)
	RenderingServer.global_shader_parameter_add("luz_telas_n", RenderingServer.GLOBAL_VAR_TYPE_INT, 0)
	RenderingServer.global_shader_parameter_add("telas_min", RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3.ZERO)
	RenderingServer.global_shader_parameter_add("telas_max", RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3.ZERO)


func _montar_halos() -> void:
	# mesmo shader dos brilhos das luminárias (quadrado aberto de frente para a câmera)
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = Brilhos.codigo()
	m.shader = sh
	_halos = MeshInstance3D.new()
	_halos.name = "HalosTelas"
	_halos.material_override = m
	_halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halos)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = INTERVALO
	atualizar()


## Lista de telas acesas: [{pos, dir, alcance, energia, angulo, cor, tam}], mais perto da câmera primeiro.
func telas_acesas() -> Array:
	var lista: Array = []
	if construtor == null:
		return lista
	if construtor.versao != _versao or _pecas.size() > construtor._nos.size():
		_versao = construtor.versao
		_pecas.clear()
		_portas.clear()
		for i in construtor.pecas.size():
			if Catalogo.pecas()[construtor.pecas[i]["id"]].get("luz_porta", false):
				_portas.append(i)
			if Catalogo.pecas()[construtor.pecas[i]["id"]].has("luz_tela"):
				_pecas.append(i)
	var cam := get_viewport().get_camera_3d()
	var olho := cam.global_position if cam else Vector3.ZERO
	for i in _pecas:
		if i >= construtor._nos.size():
			continue
		var no := construtor._nos[i]
		if not is_instance_valid(no) or not no.is_inside_tree() or no.has_meta("tela_apagada"):
			continue
		for filho in no.get_children():
			if filho is Node3D and String(filho.get_meta("tipo", "")) == "tela":
				var t: Transform3D = (filho as Node3D).global_transform
				var d := t.origin.distance_to(olho)
				if d > ALCANCE_VISTA:
					continue
				lista.append({"pos": t.origin, "dir": (-t.basis.z).normalized(), "dist": d,
					"alcance": float(filho.get_meta("alcance", 1.25)), "energia": float(filho.get_meta("energia", 0.6)),
					"angulo": float(filho.get_meta("angulo", 64.0)), "cor": filho.get_meta("cor", Color("#A6D7FF")),
					"tam": float(filho.get_meta("tam", 1.0))})
	for i in _portas:
		if i >= construtor._nos.size() or not is_instance_valid(construtor._nos[i]):
			continue
		var no := construtor._nos[i]
		var p := no.to_global(Vector3(0, 3.02, 0.22))
		var d := p.distance_to(olho)
		if d > ALCANCE_VISTA:
			continue
		for mi in no.find_children("*", "MeshInstance3D", true, false):
			if mi.has_meta("tela") and (mi as MeshInstance3D).material_override is ShaderMaterial:
				var cor: Variant = ((mi as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("cor")
				if cor is Color:
					# conta como mais longe: com muita coisa acesa, a tela na frente do jogador vem antes
					lista.append({"pos": p, "dir": Vector3.DOWN, "dist": d + 4.0, "alcance": ALCANCE_PORTA,
						"energia": ENERGIA_PORTA, "angulo": -1.0, "cor": cor, "tam": 0.0})
				break
	for v: Dictionary in vivas.values():
		var p: Vector3 = v["pos"]
		lista.append({"pos": p, "dir": v.get("dir", Vector3.DOWN), "dist": p.distance_to(olho) * 0.5, "alcance": v["alcance"],
			"energia": v["energia"], "angulo": v.get("angulo", -1.0), "cor": v["cor"], "tam": v.get("tam", 0.0)})
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["dist"] < b["dist"])
	return lista.slice(0, MAX)


func atualizar() -> void:
	var ativa := Catalogo.luz_assada and luz_assada != null
	var lista := telas_acesas() if ativa else []
	var forca := luz_assada.forca if luz_assada else 0.5
	var natural := luz_assada != null and luz_assada.meia_luz > 0.0
	var caixa := AABB()
	for k in lista.size():
		var l: Dictionary = lista[k]
		var p: Vector3 = l["pos"]
		var d: Vector3 = l["dir"]
		var r: float = l["alcance"] * (1.4 if natural else 1.0)
		var volume := AABB(p - Vector3.ONE * r, Vector3.ONE * (2.0 * r))
		caixa = volume if k == 0 else caixa.merge(volume)
		var c: Color = l["cor"] * (float(l["energia"]) * forca)
		_img.set_pixel(0, k, Color(p.x, p.y, p.z, r))
		_img.set_pixel(1, k, Color(d.x, d.y, d.z, cos(deg_to_rad(float(l["angulo"]))) if float(l["angulo"]) > 0.0 else -2.0))
		_img.set_pixel(2, k, Color(c.r, c.g, c.b, 1.0 if natural else 0.0))
	if not lista.is_empty():
		_tex.update(_img)
		RenderingServer.global_shader_parameter_set("telas_min", caixa.position)
		RenderingServer.global_shader_parameter_set("telas_max", caixa.end)
	RenderingServer.global_shader_parameter_set("luz_telas_n", lista.size())
	# halos (só quando os brilhos das luminárias estão ligados: clima "noite")
	var com_halo := ativa and brilhos != null and brilhos.visible and not lista.is_empty()
	if not com_halo:
		_halos.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var maior := 0.0
	for l in lista:
		if float(l["tam"]) <= 0.0:
			continue
		var tam: float = HALO_TELA * float(l["tam"])
		maior = maxf(maior, tam)
		var c: Vector3 = (l["pos"] as Vector3) + (l["dir"] as Vector3) * 0.08
		var cor: Color = l["cor"]
		for uv in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_color(Color(cor.r, cor.g, cor.b, FORCA_TELA))
			st.set_normal(Vector3.BACK)
			st.set_uv(uv)
			st.set_uv2(Vector2(1.0, tam))
			st.add_vertex(c)
	var am := st.commit()
	if am == null or am.get_surface_count() == 0:
		_halos.mesh = null
		return
	am.custom_aabb = am.get_aabb().grow(maior + 0.1)
	_halos.mesh = am
