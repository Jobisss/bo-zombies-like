extends SceneTree
## Fotos das peças de 2026-12-11 (telão NOC, marcenaria, veículos), fora do mapa, luz clássica.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/_foto_pecas_novas.gd -- <pasta_saida>

const MARC := ["bancada_marceneiro", "serra_bancada", "furadeira_coluna", "serra_fita", "compressor_ar",
	"pilha_tabuas", "compensado_encostado", "cavaletes_tabua", "armario_inacabado", "mesa_inacabada",
	"cadeira_inacabada", "estante_inacabada", "caixote_madeira", "palete", "paletes_pilha",
	"painel_ferramentas", "barril_serragem", "estante_latas"]

var cam: Camera3D


func _foto(saida: String, nome: String, de: Vector3, para: Vector3, fov: float = 55.0) -> void:
	cam.global_position = de
	cam.look_at(para)
	cam.fov = fov
	for k in 4:
		await process_frame
	root.get_texture().get_image().save_png(saida.path_join(nome + ".png"))
	print("FOTO ", nome)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[0] if args.size() > 0 else "/tmp/fotos_pecas"
	DirAccess.make_dir_recursive_absolute(saida)
	Catalogo.definir_luz_assada(false)
	var mundo := Node3D.new()
	root.add_child(mundo)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#BFD3E2")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.ambient_light_energy = 0.7
	amb.environment = env
	mundo.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 35, 0)
	sol.light_energy = 1.0
	mundo.add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	chao.mesh = pm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color("#9C9A94")
	chao.material_override = mc
	mundo.add_child(chao)
	var parede := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(40, 4, 0.2)
	parede.mesh = bm
	parede.position = Vector3(0, 2, -1.1)
	parede.material_override = mc
	mundo.add_child(parede)
	cam = Camera3D.new()
	mundo.add_child(cam)
	cam.current = true
	# marcenaria: duas fileiras encostadas na parede
	var x := -11.0
	for i in MARC.size():
		var id: String = MARC[i]
		var no := Catalogo.criar_no(id)
		var caixa := Catalogo.aabb(id)
		var fileira := i / 9
		if i % 9 == 0:
			x = -11.0
		x += caixa.size.x * 0.5 + 0.35
		var fundo: float = Catalogo.pecas()[id].get("parede", {}).get("fundo", caixa.position.z)
		no.position = Vector3(x, 0, -1.0 - fundo) + Vector3(0, 0, fileira * 3.2)
		if fileira == 1:
			no.position.z = 2.5 - caixa.position.z
		x += caixa.size.x * 0.5 + 0.35
		mundo.add_child(no)
	# telões
	var t := Catalogo.criar_no("telao_noc")
	t.position = Vector3(8, 0, -1.0 + 0.06)
	mundo.add_child(t)
	var vw := Catalogo.criar_no("video_wall_noc")
	vw.position = Vector3(13, 0, -1.0 + 0.06)
	mundo.add_child(vw)
	# veículos
	var v1 := Catalogo.criar_no("carro_hatch", 1)
	v1.position = Vector3(-6, 0, 9)
	mundo.add_child(v1)
	var v2 := Catalogo.criar_no("carro_hatch_escada", 0)
	v2.position = Vector3(-2, 0, 9)
	mundo.add_child(v2)
	var v3 := Catalogo.criar_no("caminhonete_madeira", 0)
	v3.position = Vector3(3, 0, 9)
	mundo.add_child(v3)
	await process_frame
	await _foto(saida, "1_marcenaria_a", Vector3(-6.5, 2.4, 4.0), Vector3(-6.5, 0.7, -0.5), 70)
	await _foto(saida, "2_marcenaria_b", Vector3(-1.5, 2.2, 5.5), Vector3(-1.5, 0.7, 0.5), 70)
	await _foto(saida, "3_marcenaria_fila2", Vector3(-6.0, 2.0, 7.5), Vector3(-6.0, 0.6, 3.0), 75)
	await _foto(saida, "4_telao", Vector3(10.5, 1.7, 5.0), Vector3(10.5, 1.6, -1.0), 70)
	await _foto(saida, "5_carros_frente", Vector3(-1.0, 2.0, 15.5), Vector3(-1.0, 0.7, 9.0), 70)
	await _foto(saida, "6_hatch_34", Vector3(-8.5, 1.6, 12.6), Vector3(-6, 0.6, 9), 50)
	await _foto(saida, "7_hatch_escada_tras", Vector3(0.6, 2.4, 5.0), Vector3(-2, 0.8, 9), 50)
	await _foto(saida, "8_caminhonete_34", Vector3(6.8, 1.8, 13.5), Vector3(3, 0.8, 9.3), 55)
	await _foto(saida, "9_caminhonete_tras", Vector3(5.6, 2.8, 4.6), Vector3(3, 0.9, 8.2), 55)
	quit()
