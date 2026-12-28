extends SceneTree
## Renderiza os modelos reais em ícones. Rodar com Godot em modo gráfico.
## godot --path . -s res://ferramentas/gerar_icones_armas_hud.gd [-- id id ...]  (sem ids = todos)

const PASTA := "res://dados/hud"
const SAIDA := Vector2i(94, 36)
const PALETAS := {
	"pistola": Color("#9DDDBC"), "pistola_ouro": Color(0, 0, 0, 0), "smg": Color("#92D0F5"), "metralhaping_turbo": Color(0, 0, 0, 0), "lutogun": Color("#C1A2CD"), "lutogun_turbo": Color(0, 0, 0, 0),
	"biatrix": Color("#B4E88F"), "escopta": Color("#FFAAAA"),
	# cor transparente = mantém as cores do modelo (as duas pistolas, menta e lilás)
	"pingpong": Color(0, 0, 0, 0), "katana": Color("#B9B4F2"), "katana_turbo": Color(0, 0, 0, 0), "biatrix_turbo": Color(0, 0, 0, 0), "escopta_turbo": Color(0, 0, 0, 0),
	"pingpong_turbo": Color(0, 0, 0, 0), "lanca_chamas": Color(0, 0, 0, 0), "lanca_chamas_turbo": Color(0, 0, 0, 0),
	"cafeteira": Color(0, 0, 0, 0), "cafeteira_turbo": Color(0, 0, 0, 0),
	"mouse_bumerangue": Color(0, 0, 0, 0), "mouse_bumerangue_turbo": Color(0, 0, 0, 0),
	"latencia_zero": Color(0, 0, 0, 0), "latencia_zero_turbo": Color(0, 0, 0, 0),
	"fibra_laser": Color(0, 0, 0, 0), "fibra_laser_turbo": Color(0, 0, 0, 0),
}
const CONTORNO := Color("#292433")


func _initialize() -> void:
	call_deferred("_gerar")


func _gerar() -> void:
	var erro := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PASTA))
	if erro != OK:
		quit(erro)
		return
	var vista := SubViewport.new()
	vista.size = Vector2i(480, 240)
	vista.own_world_3d = true
	vista.transparent_bg = true
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vista)
	var ambiente := WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.environment.ambient_light_color = Color.WHITE
	ambiente.environment.ambient_light_energy = 0.86
	vista.add_child(ambiente)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-35, -64, 8)
	luz.light_energy = 0.75
	vista.add_child(luz)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	vista.add_child(camera)
	camera.make_current()
	var pedidos := OS.get_cmdline_user_args()
	for id: String in PALETAS:
		if not pedidos.is_empty() and not pedidos.has(id):
			continue
		var modelo := _modelo(id)
		var energia := modelo.get_node_or_null("Energia")
		if energia:
			energia.free()
		vista.add_child(modelo)
		var limites := _limites(modelo)
		var centro := limites.get_center()
		camera.position = centro + Vector3(-1.2, 0.17, -0.21)
		camera.look_at(centro)
		camera.size = maxf(limites.size.z * 0.61, limites.size.y * 1.2)
		await process_frame
		await RenderingServer.frame_post_draw
		var foto := vista.get_texture().get_image()
		var icone := _pintar(foto, PALETAS[id])
		if icone == null:
			push_error("A captura do ícone ficou vazia: " + id)
			quit(ERR_CANT_CREATE)
			return
		erro = icone.save_png(PASTA.path_join(id + ".png"))
		if erro != OK:
			quit(erro)
			return
		print("Ícone salvo: ", id)
		vista.remove_child(modelo)
		modelo.queue_free()
	quit()


func _modelo(id: String) -> Node3D:
	match id:
		"pistola_ouro":
			return ModeloPistolaOuro.new()
		"lutogun_turbo":
			return ModeloLutogunTurbo.new()
		"metralhaping_turbo":
			return ModeloMetralhapingTurbo.new()
		"biatrix_turbo":
			return ModeloBiatrixTurbo.new()
		"escopta_turbo":
			return ModeloEscoptaTurbo.new()
		"pingpong_turbo":
			var dupla := ModeloPingpongTurbo.new()
			dupla.pistolas[1].position = Vector3(-0.12, 0.075, 0.14)
			return dupla
		"lanca_chamas":
			return ModeloLancaChamas.criar()
		"lanca_chamas_turbo":
			return ModeloLancaChamasTurbo.new()
		"cafeteira":
			return ModeloCafeteira.criar_mostra()
		"cafeteira_turbo":
			return ModeloCafeteiraTurbo.new()
		"mouse_bumerangue":
			return ModeloMouseBumerangue.criar()
		"mouse_bumerangue_turbo":
			return ModeloMouseTurbo.new()
		"latencia_zero":
			return ModeloLatencia.criar()
		"latencia_zero_turbo":
			return ModeloLatenciaTurbo.new()
		"fibra_laser":
			return ModeloFibraLaser.criar()
		"fibra_laser_turbo":
			return ModeloFibraLaserTurbo.new()
		"katana_turbo":
			return ModeloKatanaTurbo.new()
		"escopta":
			return ModeloEscopta.criar()
		"katana":
			return ModeloKatana.criar()
		"pingpong":
			var par := Node3D.new()
			par.add_child(ModeloPingPong.criar(ModeloPingPong.PING))
			var pong := ModeloPingPong.criar(ModeloPingPong.PONG)
			pong.position = Vector3(0.12, 0.06, 0.11)
			par.add_child(pong)
			return par
	return (Atirador.MODELOS[id] as PackedScene).instantiate() as Node3D


func _limites(modelo: Node3D) -> AABB:
	if modelo is MeshInstance3D:
		return modelo.get_aabb()
	var malhas := modelo.find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return m.name != "ChamaPiloto")
	var caixa := AABB()
	for malha: MeshInstance3D in malhas:
		var local := modelo.global_transform.affine_inverse() * malha.global_transform * malha.get_aabb()
		caixa = caixa.merge(local) if caixa.has_volume() else local
	return caixa


func _pintar(foto: Image, destaque: Color) -> Image:
	var corte := foto.get_used_rect()
	if not corte.has_area():
		return null
	var rosto := foto.get_region(corte)
	var escala := minf(float(SAIDA.x - 4) / corte.size.x, float(SAIDA.y - 4) / corte.size.y)
	var tamanho := Vector2i(Vector2(corte.size) * escala)
	rosto.resize(tamanho.x, tamanho.y, Image.INTERPOLATE_LANCZOS)
	var icone := Image.create_empty(SAIDA.x, SAIDA.y, false, Image.FORMAT_RGBA8)
	var inicio := (SAIDA - tamanho) / 2
	var tom_escuro := destaque.lerp(CONTORNO, 0.64)
	for y in tamanho.y:
		for x in tamanho.x:
			if rosto.get_pixel(x, y).a >= 0.36:
				for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					icone.set_pixelv(inicio + Vector2i(x, y) + offset, CONTORNO)
	for y in tamanho.y:
		for x in tamanho.x:
			var cor := rosto.get_pixel(x, y)
			if cor.a >= 0.36:
				if destaque.a <= 0.0:
					cor.a = 1.0
					icone.set_pixelv(inicio + Vector2i(x, y), Color(snappedf(cor.r, 0.1), snappedf(cor.g, 0.1), snappedf(cor.b, 0.1)))
					continue
				var luz := clampf(snappedf((cor.v - 0.13) * 1.55, 0.2), 0.0, 1.0)
				icone.set_pixelv(inicio + Vector2i(x, y), tom_escuro.lerp(destaque, luz))
	return icone
