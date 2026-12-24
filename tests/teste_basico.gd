extends SceneTree
## Teste automático: godot --headless --path . -s tests/teste_basico.gd
## Confere catálogo, colocar/apagar, salvar/abrir e entrada/saída do modo de teste.

var _erros := 0


func _confere(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FALHOU  ", msg)
		_erros += 1


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var c: Construtor = main.construtor
	# os testes antigos conferem os materiais clássicos; a luz assada é testada no fim
	main.aplicar_tipo_luz("classica", 0.42)
	_confere(Catalogo.pecas().size() >= 20, "catálogo tem %d peças" % Catalogo.pecas().size())
	for id in Catalogo.pecas():
		var no := Catalogo.criar_no(id, 99, true)
		_confere(no.get_child_count() > 0, "peça %s monta" % id)
		no.free()

	var inicial := c.pecas.size()
	if FileAccess.file_exists(main._caminho(main.MAPA_INICIAL)):
		_confere(inicial > 0, "mapa inicial carregou (%d peças)" % inicial)

	c.limpar()
	c.escolher_peca("parede")
	c.colocar(Vector3(0, 0, 0))
	_confere(c.pecas.size() == 1, "colocar uma parede")
	_confere(not c.colocar(Vector3(0, 0, 0)), "não duplica na mesma posição")
	c.escolher_peca("spawn_jogador")
	c.colocar(Vector3(2, 0, 2))
	c.colocar(Vector3(4, 0, 4))
	_confere(c.pecas.size() == 2, "início do jogador é único")
	_confere(c.posicao_inicio().is_equal_approx(Vector3(4, 0.1, 4)), "posição inicial do jogador")
	_confere(c.apagar_em(Vector3(0.5, 0, 0)), "apagar a parede pelo ponto")
	_confere(c.pecas.size() == 1, "sobrou 1 peça")

	main.salvar("teste_automatico")
	_confere(main.listar_mapas().has("teste_automatico") and main.listar_mapas().has("estande"), "lista de mapas salvos mostra o mapa novo e o estande")
	var lm: OptionButton = main.painel._lista_mapas
	var na_lista := -1
	for k in lm.item_count:
		if lm.get_item_metadata(k) == "teste_automatico":
			na_lista = k
	_confere(na_lista > 0, "mapa salvo aparece na lista do painel")
	c.limpar()
	main.carregar("teste_automatico")
	_confere(c.pecas.size() == 1, "salvar e abrir mantém as peças")
	DirAccess.remove_absolute(main._caminho("teste_automatico"))

	main.alternar_teste()
	await process_frame
	await physics_frame
	_confere(main.em_teste and main.jogador != null, "entrou no modo de teste")
	for i in 30:
		await physics_frame
	_confere(main.jogador.is_on_floor(), "jogador pousou no chão")
	main.alternar_teste()
	await process_frame
	_confere(not main.em_teste, "voltou ao Montador")

	# ---------------------------------------------------- ferramentas do Montador
	c.limpar()
	c.escolher_peca("parede")
	c.colocar(Vector3(0, 0, 0))
	c.colocar(Vector3(2, 0, 0))
	_confere(c.pecas.size() == 2, "duas paredes")
	c.desfazer()
	_confere(c.pecas.size() == 1, "Ctrl+Z desfaz a última")
	c.refazer()
	_confere(c.pecas.size() == 2, "Ctrl+Y refaz")
	c.selecionar([0])
	c.mover_selecao(Vector3(0, 0.5, 0))
	_confere(is_equal_approx(c.pecas[0]["y"], 0.5) and is_equal_approx(c._nos[0].position.y, 0.5), "mover a seleção para cima")
	c.girar(15.0)
	_confere(is_equal_approx(c.pecas[0]["giro"], 15.0), "girar 15°")
	c.aplicar_prop("escala", Vector3(2, 1, 1))
	_confere(is_equal_approx(Catalogo.aabb("parede", c._esc(c.pecas[0])).size.x, 4.0), "parede esticada para 4 m")
	var forma: CollisionShape3D = c._nos[0].find_children("*", "CollisionShape3D", true, false)[0]
	_confere(is_equal_approx((forma.shape as BoxShape3D).size.x, 4.0), "a colisão acompanha o tamanho")
	c.aplicar_prop("cor", "#ff8800")
	var mi: MeshInstance3D = c._nos[0].find_children("*", "MeshInstance3D", true, false)[0]
	_confere((mi.material_override as StandardMaterial3D).albedo_color.is_equal_approx(Color("#ff8800")), "cor personalizada")
	c.apagar_selecao()
	_confere(c.pecas.size() == 1, "apagar seleção")
	c.desfazer()
	_confere(c.pecas.size() == 2 and is_equal_approx(c.pecas[1]["sx"], 2.0) or is_equal_approx(c.pecas[0]["sx"], 2.0), "desfazer traz a peça de volta com tamanho e cor")
	main.salvar("teste_props")
	c.limpar()
	main.carregar("teste_props")
	var achou := false
	for d in c.pecas:
		if is_equal_approx(d["sx"], 2.0) and d["cor"] != "" and Color(d["cor"]).is_equal_approx(Color("#ff8800")) and is_equal_approx(d["giro"], 15.0):
			achou = true
	_confere(achou, "salvar e abrir guarda tamanho, cor e giro")
	DirAccess.remove_absolute(main._caminho("teste_props"))
	var antigo := c.importar({"pecas": [{"id": "parede", "x": 0, "y": 0, "z": 0, "rot": 1}]})
	_confere(antigo == 1 and is_equal_approx(c.pecas[0]["giro"], 90.0), "mapa antigo (rot) abre com giro 90°")

	c.limpar()
	c.set_ferramenta(Construtor.Ferramenta.COLOCAR)
	c.escolher_peca("chao")
	var area := c._lista_preencher(Vector3(0, 0, 0), Vector3(6, 0, 4))
	_confere(area.size() == 12, "preencher piso 2×2 numa área 8×6 = 12 peças (%d)" % area.size())
	c.escolher_peca("parede")
	var fila := c._lista_preencher(Vector3(0, 0, 0), Vector3(0, 0, 8))
	_confere(fila.size() == 5 and is_equal_approx(fila[0]["giro"], 90.0), "fila de paredes ao longo de Z gira sozinha (%d)" % fila.size())
	var sala := c._lista_sala(Vector3(0, 0, 0), Vector3(6, 0, 4))
	var n_paredes := 0
	for d in sala:
		if d["id"] == "parede":
			n_paredes += 1
	_confere(sala.size() - n_paredes == 6 and n_paredes == 10, "sala 6×4: 6 pisos e 10 paredes")
	c.adicionar_varias(sala)
	_confere(c.pecas.size() == 16, "sala colocada")
	c.desfazer()
	_confere(c.pecas.size() == 0, "sala sai inteira com um Ctrl+Z")
	c.adicionar_varias(sala)
	c.selecionar([0, 1, 2])
	c.copiar()
	_confere(c._area_copia.size() == 3, "copiar 3 peças")
	c.limpar()

	# carimbo: dois monitores girados, copiados e colocados de novo girados
	c.escolher_peca("monitor")
	c.giro = 30.0
	c.colocar(Vector3(0, 0.75, 0))
	c.giro = 330.0
	c.colocar(Vector3(0.7, 0.75, 0))
	c.selecionar([0, 1])
	c.copiar()
	_confere(c.grupo.size() == 2 and c.ferramenta == Construtor.Ferramenta.COLOCAR, "Ctrl+C vira carimbo com 2 peças")
	c.passo_giro = 90.0
	c.girar(90.0)
	var carimbo := c._lista_grupo(Vector3(5, 0.75, 5))
	c.adicionar_varias(carimbo)
	c.adicionar_varias(c._lista_grupo(Vector3(10, 0.75, 5)))
	_confere(c.pecas.size() == 6, "carimbou o par duas vezes (%d peças)" % c.pecas.size())
	var giros: Array = []
	for k in [2, 3]:
		giros.append(roundi(c.pecas[k]["giro"]))
	giros.sort()
	_confere(giros == [60, 120], "o par carimbado mantém o ângulo entre eles e gira junto (%s)" % [giros])
	_confere(is_equal_approx(c.pecas[2]["y"], 0.75), "carimbo pousa na mesma altura")
	var dist_original: float = Vector2(c.pecas[0]["x"], c.pecas[0]["z"]).distance_to(Vector2(c.pecas[1]["x"], c.pecas[1]["z"]))
	var dist_copia: float = Vector2(c.pecas[2]["x"], c.pecas[2]["z"]).distance_to(Vector2(c.pecas[3]["x"], c.pecas[3]["z"]))
	_confere(is_equal_approx(snappedf(dist_original, 0.01), snappedf(dist_copia, 0.01)), "distância entre os monitores igual")
	c.sair_do_carimbo()
	_confere(c.grupo.is_empty(), "Esc sai do carimbo")
	c.giro = 0.0
	c.limpar()

	# ---------------------------------------------------- grade fina e empilhar
	c.limpar()
	c.ir_para_andar(0)
	c.vista_3d = false
	c.alvo = Vector3.ZERO
	c._posicionar_camera()
	c.escolher_peca("mesa_grande")
	c.colocar(Vector3(0, 0, 0))
	c.escolher_peca("teclado")
	c.set_passo(0.05)
	await process_frame
	var tela := c.camera.unproject_position(Vector3(1.03, 0.76, 0.21))
	var pouso: Variant = c._ponto_colocar(tela)
	_confere(pouso != null and is_equal_approx((pouso as Vector3).y, 0.75), "teclado pousa no tampo da mesa (y = %s)" % [pouso])
	_confere(pouso != null and is_equal_approx((pouso as Vector3).x, 1.05) and is_equal_approx((pouso as Vector3).z, 0.2), "grade de 5 cm (%s)" % [pouso])
	c.empilhar = false
	pouso = c._ponto_colocar(tela)
	_confere(pouso != null and is_equal_approx((pouso as Vector3).y, 0.0), "sem empilhar, vai para o chão")
	c.empilhar = true
	c.set_passo(0.0)
	pouso = c._ponto_colocar(tela)
	_confere(pouso != null and absf((pouso as Vector3).x - 1.03) < 0.02 and is_equal_approx((pouso as Vector3).y, 0.75), "grade livre não encaixa (%s)" % [pouso])
	c.set_passo(1.0)
	c.vista_3d = true
	c._posicionar_camera()
	c.limpar()

	# ---------------------------------------------------- andares e escada
	c.limpar()
	c.escolher_peca("escada")
	c.colocar(Vector3(0, 0, 0))
	c.ir_para_andar(1)
	_confere(is_equal_approx(c.elevacao, 3.0) and c.andar() == 1, "subiu para o 1º andar (3 m)")
	c.escolher_peca("laje")
	for z in [-4.0, -6.0, -8.0]:
		c.colocar(Vector3(0, 3, z))
	c.ir_para_andar(0)
	_confere(not c._nos[1].visible and c._nos[0].visible, "no térreo, a laje de cima some e a escada aparece")
	c.ir_para_andar(1)
	_confere(c._nos[1].visible, "no 1º andar, a laje aparece")
	c.ir_para_andar(0)
	c.escolher_peca("spawn_jogador")
	c.colocar(Vector3(0, 0, 5))
	c.alternar_vista()
	_confere(c.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "vista de cima")
	c.alternar_vista()
	_confere(c.camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "vista 3D")
	main.alternar_teste()
	await process_frame
	_confere(c._nos[1].visible, "no teste, todos os andares aparecem")
	for i in 20:
		await physics_frame
	var w := InputEventKey.new()
	w.physical_keycode = KEY_W
	w.keycode = KEY_W
	w.pressed = true
	Input.parse_input_event(w)
	for i in 150:
		await physics_frame
	w = w.duplicate()
	w.pressed = false
	Input.parse_input_event(w)
	_confere(main.jogador.global_position.y > 2.8, "jogador subiu a escada até o 1º andar (y = %.2f, z = %.2f)" % [main.jogador.global_position.y, main.jogador.global_position.z])
	main.alternar_teste()
	await process_frame

	# ---------------------------------------------------- estande de tiro
	var ids_armas := Armas.carregar().map(func(a: Dictionary) -> String: return a["id"])
	_confere(["pistola", "smg", "lutogun", "biatrix", "escopta"].all(func(id: String) -> bool:
		return ids_armas.has(id)), "armas básicas no armas.json, com a EscoPTa")
	main.abrir_estande()
	await process_frame
	await process_frame
	_confere(main.em_teste and main.atirador != null, "estande abriu e entrou no teste")
	var bonecos := get_nodes_in_group("bonecos")
	_confere(bonecos.size() >= 7, "estande tem %d bonecos" % bonecos.size())
	for i in 30:
		await physics_frame
	var at: Atirador = main.atirador
	var jg: Jogador = main.jogador
	var alvo: Boneco = null
	for b in bonecos:
		if is_equal_approx(b.global_position.z, -5.0):
			alvo = b
	_confere(alvo != null, "boneco a 5 m existe")
	at.armas[0]["disp_quadril"] = 0.0
	at.armas[0]["bloom"] = 0.0
	jg.olhar_para(alvo.global_position + Vector3(0, 0.8, 0))
	await process_frame
	await process_frame
	var antes := alvo.vida
	at._cooldown = 0.0
	at._disparar()
	_confere(alvo.vida < antes, "tiro no corpo tira vida (%d -> %d)" % [antes, alvo.vida])
	_confere(at.pente() == 7, "gastou 1 bala do pente")
	var sg: Sangue = at.sangue
	_confere(sg != null and sg.acertos >= 1 and sg.gotas_no_ar() > 10, "tiro solta sangue (%d gotas no ar)" % (sg.gotas_no_ar() if sg else 0))
	var dir_tiro := (alvo.global_position - jg.global_position) * Vector3(1, 0, 1)
	for i in 200:
		sg._mover_gotas(1.0 / 60.0)
		sg._crescer(1.0 / 60.0)
	_confere(sg.gotas_no_ar() == 0 and sg.manchas_no_mapa() > 3, "gotas caem e viram manchas (%d)" % sg.manchas_no_mapa())
	var media := Vector3.ZERO
	for i in sg.manchas_no_mapa():
		media += sg.centro_da_mancha(i)
	media /= sg.manchas_no_mapa()
	_confere((media - alvo.global_position).dot(dir_tiro) > 0.0, "o sangue vai na direção do tiro, para longe do jogador")
	_confere(absf(media.y - alvo.global_position.y) < 0.1, "manchas ficam no chão")
	# o sangue sai na direção da bala, não para cima
	sg.limpar()
	var o_tiro := jg.global_position + Vector3(0, 1.6, 0)
	var p_tiro := alvo.global_position + Vector3(0, 1.0, 0)
	sg.acerto(o_tiro, p_tiro, 1.0)
	var vm := Vector3.ZERO
	for i in sg.gotas_no_ar():
		vm += sg._vel[i]
	vm /= maxi(sg.gotas_no_ar(), 1)
	var dir_bala := (p_tiro - o_tiro).normalized()
	_confere(vm.normalized().dot(dir_bala) > 0.85 and vm.y < vm.length() * 0.3, "gotas saem na direção da bala, sem subir demais (vel média %s)" % vm)
	sg.limpar()
	var intens := Sangue.intensidade
	Sangue.intensidade = 0.0
	var acertos_antes := sg.acertos
	sg.acerto(jg.global_position, alvo.global_position + Vector3(0, 0.8, 0))
	_confere(sg.acertos == acertos_antes, "sangue em 0% desliga")
	Sangue.intensidade = intens
	for i in 30:
		sg.acerto(jg.global_position, alvo.global_position + Vector3(0, 0.8, 0), 4.0, true, true)
	_confere(sg.gotas_no_ar() <= Sangue.MAX_GOTAS and sg.manchas_no_mapa() <= Sangue.MAX_MANCHAS, "sangue respeita o limite (%d gotas, %d manchas)" % [sg.gotas_no_ar(), sg.manchas_no_mapa()])
	# paredes que davam problema: coluna fina atrás do zumbi e parede de raspão do lado
	sg.limpar()
	var obst: Array[StaticBody3D] = []
	for cfg in [[Vector3(0.35, 2.5, 0.35), Vector3(0, 1.25, -6.6), 0.0], [Vector3(0.1, 2.5, 4.0), Vector3(0.45, 1.25, -6.5), 15.0]]:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = cfg[0]
		cs.shape = bx
		sb.add_child(cs)
		jg.get_parent().add_child(sb)
		sb.global_position = cfg[1]
		sb.rotation_degrees.y = cfg[2]
		obst.append(sb)
	await physics_frame
	await physics_frame
	for i in 12:
		sg.acerto(jg.global_position + Vector3(0, 1.6, 0), alvo.global_position + Vector3(0, 1.0, -0.15), 4.0, i % 2 == 0, i % 3 == 0, alvo.corpos_rids())
	for i in 200:
		sg._mover_gotas(1.0 / 60.0)
	# nenhuma mancha pode ficar no ar: tem que ter chão ou parede encostado nela
	var espaco_t := jg.get_world_3d().direct_space_state
	var soltas := 0
	for i in sg.manchas_no_mapa():
		var cm := sg.centro_da_mancha(i)
		var encostada := false
		# centro a até 3 cm de uma superfície (pode estar bem na quina de uma coluna)
		for off in [Vector3.ZERO, Vector3(0.03, 0, 0), Vector3(-0.03, 0, 0), Vector3(0, 0, 0.03), Vector3(0, 0, -0.03)]:
			for d in [Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
				var qq := PhysicsRayQueryParameters3D.create(cm + off - d * 0.1, cm + off + d * 0.1)
				if not espaco_t.intersect_ray(qq).is_empty():
					encostada = true
					break
		if not encostada:
			soltas += 1
	_confere(soltas == 0, "nenhuma mancha de sangue fica no ar (%d soltas de %d)" % [soltas, sg.manchas_no_mapa()])
	# mancha de parede não pode passar da quina da coluna (pedaço esticado no ar)
	# (sem tela o MultiMesh não guarda nada: olha o tamanho final de cada mancha ainda crescendo)
	var na_quina := 0
	var de_parede := 0
	for cr in sg._crescendo:
		var tf: Transform3D = cr[1]
		var nz := tf.basis.z.normalized()
		if absf(nz.y) > 0.6:
			continue
		de_parede += 1
		for cq: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var pc: Vector3 = tf.origin + tf.basis.x * 0.42 * cq.x + tf.basis.y * 0.42 * cq.y
			var qq := PhysicsRayQueryParameters3D.create(pc + nz * 0.1, pc - nz * 0.1)
			if espaco_t.intersect_ray(qq).is_empty():
				na_quina += 1
				break
	_confere(na_quina == 0, "mancha de parede não sobra para fora da quina (%d de %d)" % [na_quina, de_parede])
	for sb in obst:
		sb.queue_free()
	sg.limpar()
	alvo.vida = Boneco.VIDA_MAX
	alvo.vida = Boneco.VIDA_MAX
	jg.recuo = Vector2.ZERO
	jg.olhar_para(alvo.global_position + Vector3(0, 1.38, 0))
	await process_frame
	await process_frame
	at._disparar()
	_confere(is_equal_approx(alvo.vida, Boneco.VIDA_MAX - 80.0), "tiro na cabeça dá dano dobrado (vida %d)" % alvo.vida)
	var parados: Array = []
	for b in bonecos:
		if not b.movel and b.global_position.z > -21.0:
			parados.append(b)
	for i in at.armas.size():
		if at.armas[i]["id"] in [Atirador.ID_MOUSE, Atirador.ID_CAFE, Atirador.ID_CHICOTE, Atirador.ID_LASER,
				Atirador.ID_TECLADO, Atirador.ID_CARIMBO]:
			continue  # projéteis com tempo de voo são verificados nos testes dedicados
		alvo = parados[i % parados.size()]
		at.trocar_para(i)
		at._trocando = 0.0
		at._cooldown = 0.0
		jg.recuo = Vector2.ZERO
		alvo.vida = Boneco.VIDA_MAX
		alvo.morto = false
		at.armas[i]["disp_quadril"] = 0.0
		at.armas[i]["bloom"] = 0.0
		jg.olhar_para(alvo.global_position + Vector3(0, 0.8, 0))
		await process_frame
		await process_frame
		var abates_antes := at.abates
		var soma := 0.0
		for bb in bonecos:
			soma += bb.vida
		if at.armas[i]["id"] == Atirador.ID_FOGO:  # jato curto, que fere a cada dois sopros
			at.armas[i]["alcance"] = 60.0
			at._disparar()
			at._cooldown = 0.0
		at._disparar()
		var soma2 := 0.0
		for bb in bonecos:
			soma2 += bb.vida
		_confere(soma2 < soma or at.abates > abates_antes, "%s acerta (dano total %d)" % [at.arma()["nome"], soma - soma2])
	at.trocar_para(0)
	at._trocando = 0.0
	at.municao[0]["pente"] = 0
	at.municao_infinita = false
	at.recarregar()
	_confere(at.recarregando, "recarga começa")
	for i in 400:
		await physics_frame
		if not at.recarregando:
			break
	_confere(at.pente() == 8, "recarga enche o pente")
	jg.alternar_voo()
	var y0 := jg.global_position.y
	jg.global_position.y += 3.0
	for i in 10:
		await physics_frame
	_confere(jg.voando and jg.global_position.y > y0 + 2.5, "voo livre não cai")
	jg.alternar_voo()
	main.alternar_tela_cheia()
	main.alternar_teste()
	await process_frame
	_confere(not main.em_teste and not Boneco.ativos, "saiu do estande")
	_confere(Engine.time_scale == 1.0, "tempo do jogo normal")
	var bkp: String = main._pasta().path_join("_antes_do_estande.json")
	if FileAccess.file_exists(bkp):
		DirAccess.remove_absolute(bkp)

	# ---- sombras leves
	c.limpar()
	c.ir_para_andar(0)
	c.escolher_peca("chao")
	c.colocar(Vector3(0, 0, 0))
	c.escolher_peca("marcador_zona")
	c.colocar(Vector3(6, 0, 6))
	c.escolher_peca("mesa_grande")
	c.colocar(Vector3(0, 0, 0))
	c.escolher_peca("teclado")
	c.colocar(Vector3(0, 0.75, 0))
	c.escolher_peca("parede")
	c.colocar(Vector3(10, 0, 0))
	var sb: Sombras = main.sombras
	main.aplicar_sombras(true, false)
	sb.reconstruir()
	var contatos: PackedVector3Array = sb.mesh.get_faces()
	_confere(Array(contatos).any(func(p: Vector3) -> bool: return is_equal_approx(p.y, 0.754)), "teclado projeta sombra no tampo real da mesa")
	main.aplicar_sombras(true, true)
	sb.reconstruir()
	var duas := sb.mesh.get_faces().size()
	_confere(duas > contatos.size(), "sombras de contato e do sol dividem uma malha")
	main.aplicar_sombras(false, true)
	sb.reconstruir()
	_confere(sb.visible and sb.mesh.get_faces().size() == duas - contatos.size(), "só a sombra do sol")
	main.aplicar_sombras(false, false)
	_confere(not sb.visible, "sombras desligadas")
	var v0 := c.versao
	c.escolher_peca("cadeira")
	c.colocar(Vector3(4, 0, 4))
	_confere(c.versao > v0, "mapa mudou: sombras vão se refazer")
	main.aplicar_sombras(true, true)
	_confere(sb.visible and not main.sol.shadow_enabled, "padrão: as duas sombras falsas, sem sombra de luz pesada")
	c.limpar()
	c.ir_para_andar(2)
	c.importar({"pecas": [
		{"id": "chao", "y": 5.5}, {"id": "chao", "x": 2.5, "y": 5.2},
		{"id": "parede", "x": 0.7, "y": 5.55}, {"id": "parede", "x": 20, "y": 5.55},
	]})
	var direcao_original := sb.direcao_sol
	sb.direcao_sol = Vector3(1, -1, 0)
	main.aplicar_sombras(false, true)
	sb.reconstruir()
	var niveis: PackedVector3Array = sb.mesh.get_faces()
	var superior := false
	var inferior := false
	var no_vao := false
	for p in niveis:
		superior = superior or absf(p.y - 5.554) < 0.001
		inferior = inferior or absf(p.y - 5.254) < 0.001
		no_vao = no_vao or (p.x > 1.001 and p.x < 1.499) or p.x > 3.501 or p.x < -1.001
	_confere(superior and inferior and not no_vao, "sombra segue os dois pisos e deixa o vão e a parede suspensa sem manchas")
	c.importar({"pecas": [
		{"id": "escada", "y": 3.0}, {"id": "chao", "x": -2, "y": 3.5, "z": 2.5},
		{"id": "parede", "x": -1.55, "y": 3.55, "z": 2.48},
	]})
	sb.reconstruir()
	var degraus_sombra := Array(sb.mesh.get_faces())
	_confere(degraus_sombra.any(func(p: Vector3) -> bool: return p.x > -0.9 and absf(p.y - 3.254) < 0.001)
		and degraus_sombra.any(func(p: Vector3) -> bool: return p.x > -0.9 and absf(p.y - 3.504) < 0.001),
		"sombra recorta a projeção na altura de cada degrau")
	c.ir_para_andar(0)
	c.importar({"pecas": [
		{"id": "chao", "x": 2, "y": -0.5}, {"id": "parede", "x": 0.7},
	]})
	main._atualizar_terreno()
	sb.reconstruir()
	var sombra_fosso := Array(sb.mesh.get_faces())
	_confere(sombra_fosso.any(func(p: Vector3) -> bool: return absf(p.y + 0.446) < 0.001)
		and not sombra_fosso.any(func(p: Vector3) -> bool: return absf(p.y - 0.004) < 0.001 and p.x > 1.001 and p.x < 2.999),
		"sombra segue o fundo do fosso e deixa livre a abertura do terreno")
	sb.direcao_sol = direcao_original
	main.aplicar_sombras(true, true)
	c.limpar()

	# ---------------------------------------------------- subsolo (escada que desce)
	c.ir_para_andar(-1)
	_confere(is_equal_approx(c.elevacao, -3.0) and c.andar() == -1, "desceu para o subsolo 1 (-3 m)")
	await process_frame
	_confere(not main._terreno.visible, "no subsolo, o terreno some no Montador")
	c.ir_para_andar(-5)
	_confere(c.andar() == Construtor.MIN_ANDAR, "não passa do subsolo %d" % -Construtor.MIN_ANDAR)
	c.limpar()
	c.ir_para_andar(0)
	c.escolher_peca("parede")
	c.giro = 0.0
	c.colocar(Vector3(0, 0, 0))
	c.giro = 90.0
	var no_canto := c._com_ima(Vector3(-1, 0, 1))
	_confere(no_canto.is_equal_approx(Vector3(-0.9, 0, 0.9)), "ímã: parede encosta no canto da outra %s" % [no_canto])
	c.ima = false
	_confere(c._com_ima(Vector3(-1, 0, 1)).is_equal_approx(Vector3(-1, 0, 1)), "ímã desligado: fica na grade")
	c.ima = true
	c.giro = 0.0
	c.escolher_peca("chao")
	c.colocar(Vector3(10, 0, 0))
	c.escolher_peca("parede")
	_confere(c._com_ima(Vector3(10, 0, 0)).is_equal_approx(Vector3(10, 0, 0)), "ímã: emenda do piso não puxa a parede")
	c.limpar()
	# alças: puxar a borda +X de um piso 2×2 até encostar na parede (ímã) e a borda -X fica parada
	c.escolher_peca("chao")
	c.colocar(Vector3(0, 0, 0))
	c.escolher_peca("parede")
	c.giro = 90.0
	c.colocar(Vector3(4.1, 0, 0))
	c.giro = 0.0
	c.selecionar([0])
	_confere(c._alcas_mundo().size() == 9, "piso selecionado mostra 9 alças")
	var k_dir := Construtor._LADOS_ALCA.find(Vector3(1, 0, 0))
	c._comecar_alca(k_dir)
	var alvo_tela := c.camera.unproject_position(Vector3(3.8, c.pecas[0]["y"] + Catalogo.aabb("chao").end.y, 0))
	c._arrastar_alca(alvo_tela, false)
	c._fim_esquerdo()
	var cx_piso := Catalogo.aabb("chao", c._esc(c.pecas[0]))
	var esq: float = c.pecas[0]["x"] + cx_piso.position.x
	var dir_piso: float = c.pecas[0]["x"] + cx_piso.end.x
	_confere(is_equal_approx(esq, -1.0) and absf(dir_piso - 4.0) < 0.02, "alça estica o piso até a parede (%.2f a %.2f)" % [esq, dir_piso])
	c.desfazer()
	_confere(is_equal_approx(c.pecas[0]["sx"], 1.0), "esticar pela alça dá para desfazer")
	c.limpar()
	# vão e porta na parede
	c.escolher_peca("parede")
	c.colocar(Vector3(0, 0, 0))
	c.selecionar([0])
	c.aplicar_prop("abertura", {"tipo": "porta"})
	var corpo_vao: StaticBody3D = c._nos[0].find_children("*", "StaticBody3D", true, false)[0]
	var bloqueia_meio := false
	for f_vao in corpo_vao.get_children():
		var bx: Vector3 = (f_vao.shape as BoxShape3D).size
		var px: Vector3 = f_vao.position
		if absf(px.x) < bx.x / 2.0 and absf(1.0 - px.y) < bx.y / 2.0:
			bloqueia_meio = true
	_confere(corpo_vao.get_child_count() == 3 and not bloqueia_meio, "porta abre um vão de verdade na parede (dá para passar)")
	c.aplicar_prop("abertura", {"w": 1.6, "off": 0.1})
	c.aplicar_prop("abertura", {"y": 0.5})
	var formas_susp: int = c._nos[0].find_children("*", "StaticBody3D", true, false)[0].get_child_count()
	_confere(formas_susp == 4 and is_equal_approx(c.pecas[0]["ab_y"], 0.5), "porta suspensa: parede embaixo do vão também (%d caixas)" % formas_susp)
	var salvo_vao: Dictionary = JSON.parse_string(JSON.stringify(c.exportar()))
	c.importar(salvo_vao)
	_confere(c.pecas[0].get("ab_tipo", "") == "porta" and is_equal_approx(c.pecas[0]["ab_w"], 1.6) and is_equal_approx(c.pecas[0].get("ab_y", 0.0), 0.5), "salvar e abrir guarda a porta (e a altura dela)")
	c.selecionar([0])
	c.aplicar_prop("abertura", {"tipo": ""})
	_confere(not c.pecas[0].has("ab_tipo") and c._nos[0].find_children("*", "StaticBody3D", true, false)[0].get_child_count() == 1, "tirar a porta volta a parede inteira")
	c.limpar()
	main.painel._catalogo.grab_focus()
	_confere(not c._digitando(), "catálogo clicado não trava o WASD")
	main.painel._busca.grab_focus()
	_confere(c._digitando(), "digitando na busca: WASD escreve, não anda")
	main.painel._busca.release_focus()
	c.ir_para_andar(9)
	_confere(c.andar() == 9, "dá para montar até o 9º andar")
	c.ir_para_andar(0)
	c.escolher_peca("chao")
	c.colocar(Vector3(0, 0, 0))
	c.mover_mapa_andares(3)
	_confere(is_equal_approx(c.pecas[0]["y"], 9.0) and c.andar() == 3, "mapa inteiro sobe 3 andares e a câmera vai junto")
	c.desfazer()
	_confere(is_equal_approx(c.pecas[0]["y"], 0.0), "subir o mapa dá para desfazer")
	c.limpar()
	c.importar({"pecas": [{"id": "chao", "x": 10.0, "y": 9.0, "z": 4.0}, {"id": "chao", "x": 12.0, "y": 9.0, "z": 4.0}]})
	c.enquadrar_mapa()
	_confere(c.andar() == 3 and is_equal_approx(c.alvo.x, 11.0), "ao abrir, a câmera vai para o andar e o meio do mapa")
	c.limpar()
	c.ir_para_andar(-1)
	c.escolher_peca("escada")
	c.colocar(Vector3(0, -3, 0))
	var buracos := c.buracos_no_terreno()
	_confere(buracos.size() == 1 and (buracos[0]["r"] as Rect2).is_equal_approx(Rect2(-1, -3, 2, 6)) and buracos[0]["fundo"] == 0.0,
		"buraco no terreno em cima da escada, sem barranco (subsolo de verdade) %s" % [buracos])
	var escada_funda: Dictionary = c.pecas[c.pecas.size() - 1].duplicate()
	escada_funda["x"] = 20.0
	escada_funda["y"] = -6.0
	c.pecas.append(escada_funda)
	_confere(c.buracos_no_terreno().size() == 1, "escada entre dois subsolos (-6 a -3 m) não fura o terreno")
	var escada_meia: Dictionary = escada_funda.duplicate()
	escada_meia["y"] = -3.35
	escada_meia["sy"] = 0.7867  # sobe de -3,35 até -1 m: a cabeça bateria no terreno
	c.pecas[c.pecas.size() - 1] = escada_meia
	var bm := c.buracos_no_terreno()
	_confere(bm.size() == 2 and bm[1]["fundo"] == 0.0, "escada que chega a -1 m também abre o terreno %s" % [bm])
	c.pecas.pop_back()
	var sala_sub := c._lista_sala(Vector3(4, -3, 0), Vector3(8, -3, 4))
	_confere(sala_sub.size() > 0 and sala_sub[0]["id"] == "laje", "sala no subsolo usa laje (piso sólido)")
	c.ir_para_andar(0)
	c.escolher_peca("spawn_jogador")
	c.colocar(Vector3(0, 0, 10))
	await process_frame
	_confere(main._terreno.visible and main._terreno_forma.get_child_count() == 4, "terreno com buraco (%d faixas)" % main._terreno_forma.get_child_count())
	main.alternar_teste()
	await process_frame
	var jsub: Jogador = main.jogador
	for i in 30:
		await physics_frame
	_confere(absf(jsub.position.y) < 0.15, "fora do buraco, o jogador fica no térreo (%.2f)" % jsub.position.y)
	jsub.position = Vector3(0, 0.3, 1.5)
	for i in 60:
		await physics_frame
	_confere(jsub.position.y < -1.0, "em cima da escada, o jogador desce para o subsolo (%.2f)" % jsub.position.y)
	main.alternar_teste()
	await process_frame
	c.limpar()
	await process_frame
	_confere(main._terreno_forma.get_child_count() == 1, "sem escada, o terreno volta inteiro")

	# ---------------------------------------------------- degraus feitos de piso
	c.limpar()
	c.escolher_peca("chao")
	var degraus := [[0.25, -3.0], [0.5, -5.0], [0.75, -7.0], [0.75, -9.0]]
	for dg in degraus:
		c.colocar(Vector3(0, dg[0], dg[1]))
	c.escolher_peca("spawn_jogador")
	c.colocar(Vector3(0, 0, 0))
	main.alternar_teste()
	await process_frame
	for i in 20:
		await physics_frame
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_W
	tecla.keycode = KEY_W
	tecla.pressed = true
	Input.parse_input_event(tecla)
	for i in 100:
		await physics_frame
	tecla = tecla.duplicate()
	tecla.pressed = false
	Input.parse_input_event(tecla)
	var jd: Jogador = main.jogador
	_confere(jd.global_position.y > 0.7 and jd.global_position.z < -6.0, "jogador sobe degraus de piso andando (y = %.2f, z = %.2f)" % [jd.global_position.y, jd.global_position.z])
	main.alternar_teste()
	await process_frame
	c.limpar()

	# ---------------------------------------------------- andar de cima como fantasma
	c.limpar()
	c.escolher_peca("parede")
	c.colocar(Vector3(0, 0, 0))
	c.colocar(Vector3(0, 3, 0))
	c.colocar(Vector3(4, 6, 0))
	c.ir_para_andar(0)
	c.definir_andar_cima(0)
	_confere(not c._nos[1].visible, "andar de cima escondido")
	c.definir_andar_cima(2)
	var mi_f: MeshInstance3D = c._nos[1].find_children("*", "MeshInstance3D", true, false)[0]
	_confere(c._nos[1].visible and mi_f.material_override == c._mat_andar_cima and not c._nos[2].visible,
		"andar de cima aparece como fantasma (só o logo acima)")
	c.ir_para_andar(1)
	_confere(mi_f.material_override != c._mat_andar_cima, "subindo, a peça volta ao normal")
	c.ir_para_andar(0)
	main.alternar_teste()
	await process_frame
	_confere(mi_f.material_override != c._mat_andar_cima, "no teste não tem fantasma")
	main.alternar_teste()
	await process_frame
	c.definir_andar_cima(0)

	# ---------------------------------------------------- textura e grafite
	c.limpar()
	_confere(Catalogo.listar_imagens(Catalogo.PASTA_TEXTURAS)[0] == "01_tijolo_cinza", "tijolo cinza é a primeira textura")
	_confere(Painel._nome_bonito("01_tijolo_cinza") == "Tijolo Cinza", "número do começo some do nome")
	_confere(Catalogo.listar_imagens(Catalogo.PASTA_GRAFITES).has("estase"), "grafite estase existe")
	_confere(Catalogo.listar_imagens(Catalogo.PASTA_GRAFITES)[0] == "01_logo_rd", "logo RD é o primeiro grafite")
	c.escolher_peca("parede")
	for x in [-2.0, 0.0, 2.0]:
		c.colocar(Vector3(x, 0, 0))
	c.colocar(Vector3(10, 0, 0))
	c.selecionar([0, 1, 2])
	c.aplicar_prop("textura", "01_tijolo_cinza")
	var mi_t: MeshInstance3D = c._nos[0].find_children("*", "MeshInstance3D", true, false)[0]
	_confere(mi_t.material_override.albedo_texture != null, "parede com textura de tijolo")
	_confere(c.pecas[3]["textura"] == "", "parede fora da seleção continua lisa")
	c.camera.global_position = Vector3(0, 1.5, 10)
	c.aplicar_grafite("estase", 2)
	var us: Array = []
	for i in 3:
		var gs: Array = c._nos[i].find_children("Grafite", "MeshInstance3D", true, false)
		_confere(gs.size() == 1, "parede %d tem um pedaço do grafite" % i)
		if gs.size() == 1:
			var arr: Array = (gs[0] as MeshInstance3D).mesh.surface_get_arrays(0)
			var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var umin := 9.0
			var umax := -9.0
			for k in uv.size():
				umin = minf(umin, uv[k].x)
				umax = maxf(umax, uv[k].x)
			us.append([snappedf(umin, 0.01), snappedf(umax, 0.01), verts[0].z > 0])
	_confere(us == [[0.0, 0.33, true], [0.33, 0.67, true], [0.67, 1.0, true]],
		"grafite Preencher dividido nas 3 paredes, na face virada para a câmera %s" % [us])
	c.selecionar([1])
	c.virar_grafite()
	var g1: MeshInstance3D = c._nos[1].find_children("Grafite", "MeshInstance3D", true, false)[0]
	_confere(g1.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX][0].z < 0, "virar lado passa o grafite para trás")
	var dados: Dictionary = c.exportar()
	var copia: Dictionary = JSON.parse_string(JSON.stringify(dados))
	c.importar(copia)
	_confere(c.pecas[0]["textura"] == "01_tijolo_cinza" and c.pecas[0]["grafite"] == "estase" and c.pecas[3].get("grafite", "") == "",
		"textura e grafite salvam e abrem")
	c.selecionar([0, 1, 2])
	c.aplicar_grafite("")
	_confere(not c.pecas[0].has("grafite") and c._nos[0].find_children("Grafite", "MeshInstance3D", true, false).is_empty(), "tirar grafite")
	c.desfazer()
	_confere(c.pecas[0].has("grafite"), "desfazer devolve o grafite")
	c.selecionar([3])
	c.aplicar_grafite("03_referencia_digital", 1)
	_confere(is_equal_approx(c.pecas[3]["g_w"], 2.0) and c.pecas[3]["g_h"] < 0.4,
		"letreiro largo mantém a proporção (%.2f × %.2f m)" % [c.pecas[3]["g_w"], c.pecas[3]["g_h"]])
	var off0: float = c.pecas[3]["g_off"]
	var gy0: float = c.pecas[3]["g_y"]
	var h0: float = c.pecas[3]["g_h"]
	c.ajustar_grafite(0.3, -0.2)
	_confere(is_equal_approx(c.pecas[3]["g_off"], off0 + 0.3) and is_equal_approx(c.pecas[3]["g_y"], gy0 - 0.2), "mover grafite")
	c.definir_largura_grafite(1.0)
	_confere(is_equal_approx(c.pecas[3]["g_w"], 1.0) and is_equal_approx(c.pecas[3]["g_h"], h0 * 0.5), "largura exata do grafite, altura acompanha")
	_confere(not c._nos[3].find_children("Grafite", "MeshInstance3D", true, false).is_empty(), "grafite ajustado continua na parede")
	_confere(is_equal_approx(c.props_alvo()["g_w"], 1.0), "painel recebe a largura do grafite")
	c.desfazer()
	_confere(is_equal_approx(c.pecas[3]["g_w"], 2.0), "desfazer volta a largura")
	c.limpar()

	# ---------------------------------------------------- quantidade de degraus
	c.limpar()
	c.escolher_peca("escada")
	c.aplicar_prop("escala", Vector3(1, 0.5, 0.5))
	c.aplicar_prop("degraus", 6)
	c.colocar(Vector3(0, 0, 0))
	_confere(c.pecas[0]["degraus"] == 6, "escada guarda 6 degraus")
	var malha: Mesh = (c._nos[0].find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	_confere(malha.surface_get_array_len(0) == 6 * 36, "escada desenhada com 6 degraus (%d vértices)" % malha.surface_get_array_len(0))
	c.selecionar([0])
	c.aplicar_prop("degraus", 4)
	malha = (c._nos[0].find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	_confere(malha.surface_get_array_len(0) == 4 * 36, "mudar degraus da escada selecionada")
	var dados_e: Dictionary = JSON.parse_string(JSON.stringify(c.exportar()))
	c.importar(dados_e)
	_confere(c.pecas[0]["degraus"] == 4, "degraus salvam e abrem")
	c.limpar()

	c.escolher_peca("escada_ferro")
	_confere(main.painel._linha_degraus.visible, "escada de ferro mostra o controle de degraus no Montador")
	c.aplicar_prop("escala", Vector3(0.8, 0.5, 0.6))
	c.aplicar_prop("degraus", 7)
	c.escolher_variante(2)
	c.giro = 90.0
	c.colocar(Vector3(1, -1.5, 0))
	var ferro := c._nos[0]
	var chapa_ferro := ferro.get_child(0) as MeshInstance3D
	var corpo_ferro := ferro.find_children("*", "StaticBody3D", true, false)[0] as StaticBody3D
	_confere(chapa_ferro.mesh.get_faces().size() == 7 * 36 and chapa_ferro.material_override.albedo_texture != null,
		"escada de ferro monta sete degraus de chapa xadrez")
	_confere(corpo_ferro.get_child_count() == 3 and corpo_ferro.get_node("RampaAberta").shape.points.size() == 8,
		"escada de ferro usa rampa fina e dois guarda-corpos")
	_confere(c.buracos_no_terreno().size() == 1, "escada de ferro também abre o terreno")
	var dados_ferro: Dictionary = JSON.parse_string(JSON.stringify(c.exportar()))
	c.importar(dados_ferro)
	var peca_ferro := c.pecas[0]
	_confere(peca_ferro["degraus"] == 7 and peca_ferro["variante"] == 2 and is_equal_approx(peca_ferro["giro"], 90.0)
		and c._esc(peca_ferro).is_equal_approx(Vector3(0.8, 0.5, 0.6)),
		"escada de ferro preserva tamanho, giro, degraus e corrimãos ao salvar")
	c.selecionar([0])
	c.aplicar_prop("variante", 3)
	corpo_ferro = c._nos[0].find_children("*", "StaticBody3D", true, false)[0] as StaticBody3D
	_confere(corpo_ferro.get_child_count() == 1, "variante aberta da escada deixa só a colisão da rampa")
	c.limpar()

	# ---------------------------------------------------- fosso (piso rebaixado 1 m)
	c.limpar()
	c.escolher_peca("escada")
	c.aplicar_prop("escala", Vector3(1, 1.0 / 3.0, 1.0 / 6.0))
	c.aplicar_prop("degraus", 4)
	c.giro = 90.0
	c.colocar(Vector3(0.5, -1, 0))
	c.giro = 0.0
	c.escolher_peca("chao")
	for x in [2.0, 4.0, 6.0]:
		c.colocar(Vector3(x, -1, 0))
	c.colocar(Vector3(-1, 0, 0))
	c.colocar(Vector3(-3, 0, 0))
	c.escolher_peca("spawn_jogador")
	c.colocar(Vector3(-3, 0.05, 0))
	var bf := c.buracos_no_terreno()
	var rs: Array = bf.map(func(b: Dictionary) -> Rect2: return b["r"])
	_confere(bf.size() == 1 and bf[0]["fundo"] == 1.0 and rs[0].is_equal_approx(Rect2(0, -1, 7, 2)),
		"fosso: escada e piso rebaixado viram um buraco só, com barranco de 1 m %s" % [bf])
	await process_frame
	var vfosso: int = main._terreno.mesh.surface_get_array_len(0)
	_confere(vfosso > 6 * 4, "terreno com paredes de terra em volta do fosso (%d vértices)" % vfosso)
	main.alternar_teste()
	await process_frame
	var jf: Jogador = main.jogador
	jf.rotation.y = -PI / 2.0  # olha para +X
	for i in 20:
		await physics_frame
	var tw := InputEventKey.new()
	tw.physical_keycode = KEY_W
	tw.keycode = KEY_W
	tw.pressed = true
	Input.parse_input_event(tw)
	for i in 90:
		await physics_frame
	tw = tw.duplicate()
	tw.pressed = false
	Input.parse_input_event(tw)
	_confere(jf.global_position.y < -0.85 and jf.global_position.x > 3.0,
		"jogador desce a escada e anda no fosso sem bater no terreno (x = %.2f, y = %.2f)" % [jf.global_position.x, jf.global_position.y])
	# volta: sobe a escada e o degrau de 5 cm do piso lá em cima
	jf.rotation.y = PI / 2.0  # olha para -X
	tw = tw.duplicate()
	tw.pressed = true
	Input.parse_input_event(tw)
	for i in 120:
		await physics_frame
	tw = tw.duplicate()
	tw.pressed = false
	Input.parse_input_event(tw)
	_confere(jf.global_position.y > -0.02 and jf.global_position.x < -4.0,
		"jogador sobe a escada do fosso e o piso de cima (x = %.2f, y = %.2f)" % [jf.global_position.x, jf.global_position.y])
	main.alternar_teste()
	await process_frame
	c.limpar()

	# ---------------------------------------------------- agrupar malhas no teste
	c.limpar()
	c.escolher_peca("monitor")
	for k in 20:
		c.colocar(Vector3(k * 0.6, 0, 3))
	c.escolher_peca("parede")
	c.colocar(Vector3(0, 0, 8))
	c.colocar(Vector3(40, 0, 8))
	var partes_monitor: int = c._nos[0].find_children("*", "MeshInstance3D", true, false).size()
	main.alternar_teste()
	await process_frame
	var lotes: int = c.qtd_lotes()
	_confere(lotes > 0 and lotes <= partes_monitor + 2,
		"20 monitores + 2 paredes viram %d lotes (cada monitor tem %d partes)" % [lotes, partes_monitor])
	_confere(not c._nos[0].find_children("*", "MeshInstance3D", true, false)[0].visible, "peças originais escondidas no teste")
	var bala := PhysicsRayQueryParameters3D.create(Vector3(0, 2, 12), Vector3(0, 2, 0))
	_confere(not main.get_world_3d().direct_space_state.intersect_ray(bala).is_empty(), "colisão da parede continua no teste")
	main.alternar_teste()
	await process_frame
	_confere(c.qtd_lotes() == 0 and c._nos[0].find_children("*", "MeshInstance3D", true, false)[0].visible, "voltando ao Montador, peças separadas de novo")
	c.limpar()
	# balcão (partes de formatos diferentes) não pode perder nada ao agrupar
	c.escolher_peca("balcao")
	c.colocar(Vector3(0, 0, 0))
	var tri_antes := 0
	for parte_b in c._nos[0].find_children("*", "MeshInstance3D", true, false):
		tri_antes += parte_b.mesh.get_faces().size() / 3
	main.alternar_teste()
	await process_frame
	var tri_lotes := 0
	for lote in c._lotes.get_children():
		tri_lotes += lote.mesh.get_faces().size() / 3
	_confere(tri_lotes == tri_antes, "balcão agrupado mantém todos os triângulos (%d de %d)" % [tri_lotes, tri_antes])
	main.alternar_teste()
	await process_frame
	c.limpar()

	# ---------------------------------------------------- luminárias e trilho de spots
	c.limpar()
	c.ir_para_andar(0)
	c.escolher_peca("trilho_spots")
	_confere(c.degraus == 4, "trilho começa com 4 spots")
	c.aplicar_prop("degraus", 6)
	c.colocar(Vector3(0, 0, 0))
	var marcas := c._nos[0].get_children().filter(func(n: Node) -> bool: return n.has_meta("tipo"))
	_confere(marcas.size() == 6, "trilho com 6 spots tem 6 pontos de luz (%d)" % marcas.size())
	c.escolher_peca("luz_quadrada")
	c.colocar(Vector3(4, 0, 0))
	c.escolher_peca("luz_redonda")
	c.colocar(Vector3(8, 0, 0))
	main.iluminacao.definir(4, true)
	await process_frame
	await process_frame
	_confere(main.iluminacao.qtd_pontos() == 8, "iluminação acha os 8 pontos de luz (%d)" % main.iluminacao.qtd_pontos())
	_confere(main.iluminacao.qtd_reais_acesas() == 4, "só as 4 mais perto acendem luz de verdade (%d)" % main.iluminacao.qtd_reais_acesas())
	_confere(main.iluminacao._mm.multimesh.instance_count == 8, "um círculo de luz no chão para cada ponto")
	var y_antes := -1.0
	for circ in main.iluminacao._circulos:
		if absf(circ[0].x - 4.0) < 0.5 and absf(circ[0].z) < 0.5:
			y_antes = circ[0].y
	c.escolher_peca("mesa_grande")
	c.colocar(Vector3(4, 0, 0))
	await process_frame
	await process_frame
	var y_mesa := -1.0
	for circ in main.iluminacao._circulos:
		if absf(circ[0].x - 4.0) < 0.5 and absf(circ[0].z) < 0.5:
			y_mesa = circ[0].y
	_confere(y_antes >= 0.0 and y_antes < 0.1 and absf(y_mesa - 0.762) < 0.02, "brilho da luz cai em cima da mesa, não embaixo (%.2f -> %.2f)" % [y_antes, y_mesa])
	c.desfazer()
	await process_frame
	c.selecionar([1])
	c.mover_selecao(Vector3(0, -0.2, 0))
	_confere(is_equal_approx(c.pecas[1]["y"], 0.0) and is_equal_approx(c.pecas[1]["alt"], -0.2), "Q/E abaixa a luminária sem mudar de andar")
	c.selecionar([])
	Catalogo.definir_por_pixel(false)
	_confere(Catalogo.material(Color.RED).shading_mode == BaseMaterial3D.SHADING_MODE_PER_VERTEX, "luz por vértice (leve)")
	Catalogo.definir_por_pixel(true)
	_confere(Catalogo.material(Color.RED).shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL, "luz por pixel (melhor)")
	main.iluminacao.definir(0, true)
	c.limpar()
	# luminária gruda embaixo da laje do andar de cima, mesmo com ela escondida no Montador
	c.ir_para_andar(1)
	c.escolher_peca("laje")
	c.colocar(Vector3(0, 3, 0))
	c.ir_para_andar(0)
	c.set_passo(0.25)
	c.escolher_peca("luz_quadrada")
	c.camera.look_at_from_position(Vector3(0.3, 12, 0.45), Vector3(0.3, 0, 0.4))
	var et: Dictionary = c._encaixe(c.camera.unproject_position(Vector3(0.3, 2.8, 0.4)))
	_confere(not et.is_empty() and et["pos"].is_equal_approx(Vector3(0.25, 0, 0.5)) and is_equal_approx(et["alt"], 0.0),
		"luminária encaixa no teto (grade de 25 cm) %s" % [et])
	c.camera.look_at_from_position(Vector3(0.6, 1.5, 3), Vector3(0.5, 2.8, -0.5))
	var et2: Dictionary = c._encaixe(c.camera.unproject_position(Vector3(0.5, 2.8, -0.5)))
	_confere(not et2.is_empty() and is_equal_approx(et2["pos"].z, -0.5), "olhando de baixo também encaixa no teto")
	c.camera.look_at_from_position(Vector3(8, 12, 0.05), Vector3(8, 0, 0))
	var et3: Dictionary = c._encaixe(c.camera.unproject_position(Vector3(8, 2.8, 0)))
	_confere(not et3.is_empty() and is_equal_approx(et3["pos"].x, 8.0) and is_equal_approx(et3["alt"], 0.0),
		"sem laje em cima, gruda no teto imaginário a 2,8 m %s" % [et3])
	c.escolher_peca("laje")
	c.colocar(Vector3(10, 3.2, 0))
	c.escolher_peca("luz_quadrada")
	c.camera.look_at_from_position(Vector3(10, 12, 0.05), Vector3(10, 0, 0))
	var et4: Dictionary = c._encaixe(c.camera.unproject_position(Vector3(10, 3.0, 0)))
	_confere(not et4.is_empty() and is_equal_approx(et4["alt"], 0.2), "laje mais alta (3,2 m): a luz sobe junto %s" % [et4])
	c.set_passo(1.0)
	c.limpar()

	# ---------------------------------------------------- cor do teto (parte de baixo da laje)
	c.limpar()
	c.ir_para_andar(1)
	c.escolher_peca("laje")
	c.aplicar_prop("cor_teto", "a8e6c3")
	c.colocar(Vector3(0, 3, 0))
	c.colocar(Vector3(2, 3, 0))
	_confere(c.pecas[0].get("cor_teto", "") == "a8e6c3", "laje nasce com o teto verde do pincel")
	var teto: Array = c._nos[0].find_children("Teto", "MeshInstance3D", true, false)
	_confere(teto.size() == 1 and (teto[0] as MeshInstance3D).material_override.albedo_color.is_equal_approx(Color("a8e6c3")), "parte de baixo da laje fica verde")
	_confere(c._nos[0].get_child(0).material_override.albedo_color != Color("a8e6c3"), "o piso de cima continua na cor da laje")
	c.selecionar([1])
	c.aplicar_prop("cor_teto", "")
	_confere(not c.pecas[1].has("cor_teto") and c._nos[1].find_children("Teto", "MeshInstance3D", true, false).is_empty(), "Igual tira a cor do teto")
	_confere(Construtor._normalizar(JSON.parse_string(JSON.stringify(c.pecas[0])))["cor_teto"] == "a8e6c3", "cor do teto salva e abre")
	c.selecionar([])
	c.ir_para_andar(0)
	c.limpar()

	# ---------------------------------------------------- peça de parede (grade vertical)
	c.limpar()
	c.ir_para_andar(0)
	c.cortar_paredes = false
	c.set_passo(0.25)
	c.escolher_peca("parede")
	c.colocar(Vector3(0, 0, 0))
	c.escolher_peca("ar_condicionado")
	c.camera.look_at_from_position(Vector3(0.3, 1.9, 4), Vector3(0.3, 1.9, 0))
	var enc: Dictionary = c._encaixe_parede(c.camera.unproject_position(Vector3(0.3, 1.9, 0.1)))
	_confere(not enc.is_empty() and is_equal_approx(enc["giro"], 0.0), "ar-condicionado gruda na face da frente da parede")
	if not enc.is_empty():
		_confere(enc["pos"].is_equal_approx(Vector3(0.25, 0, 0)) and is_equal_approx(enc["alt"], 2.0 - 2.36),
			"encaixe na grade da parede: x 0,25 e âncora a 2 m (%s, alt %.2f)" % [enc["pos"], enc["alt"]])
		c.colocar_na_parede(enc)
		var ac_d: Dictionary = c.pecas[1]
		_confere(is_equal_approx(ac_d["y"], 0.0) and is_equal_approx(c._nos[1].position.y, 2.0 - 2.36), "peça de parede fica no andar, com altura extra")
		var volta := Construtor._normalizar(JSON.parse_string(JSON.stringify(ac_d)))
		_confere(is_equal_approx(volta.get("alt", 0.0), 2.0 - 2.36), "altura na parede salva e abre")
		c.selecionar([1])
		c.mover_selecao(Vector3(0, 0.25, 0))
		_confere(is_equal_approx(c.pecas[1]["y"], 0.0) and is_equal_approx(c.pecas[1]["alt"], 2.25 - 2.36), "Q/E sobe a peça na parede sem mudar de andar")
		c.selecionar([])
	c.camera.look_at_from_position(Vector3(-0.4, 1.0, -4), Vector3(-0.4, 1.0, 0))
	var enc2: Dictionary = c._encaixe_parede(c.camera.unproject_position(Vector3(-0.4, 1.0, -0.1)))
	_confere(not enc2.is_empty() and is_equal_approx(enc2["giro"], 180.0), "do outro lado, vira para trás")
	c.camera.look_at_from_position(Vector3(5, 1.0, 4), Vector3(5, 0, 0))
	_confere(c._encaixe_parede(c.camera.unproject_position(Vector3(5, 0, 0))).is_empty(), "fora da parede, coloca no chão normal")
	c.set_passo(1.0)
	c.cortar_paredes = true
	c.limpar()

	# ---------------------------------------------------- clique pelas partes, não pela caixa
	c.limpar()
	c.ir_para_andar(0)
	c.escolher_peca("mesa_grande")
	c.colocar(Vector3(0, 0, 0))
	c.escolher_peca("lixeira_pedal")
	c.colocar(Vector3(2, 0, 0.3))
	c.vista_3d = true
	c.camera_livre = false
	c.alvo = Vector3(2, 0.2, 0.3)
	c.orbita = 0.0
	c.inclinacao = deg_to_rad(20)
	c.distancia = 10.0
	c.cortar_paredes = false
	c._posicionar_camera()
	await process_frame
	_confere(c.pegar_na_tela(c.camera.unproject_position(Vector3(2, 0.2, 0.3))) == 1, "clique passa embaixo do tampo da mesa e pega a lixeira")
	_confere(c.pegar_na_tela(c.camera.unproject_position(Vector3(-2, 0.75, 0.5))) == 0, "clique no tampo pega a mesa")
	# de cima: o tampo tampa a lixeira; clicar de novo no mesmo lugar passa para a de trás
	c.inclinacao = deg_to_rad(80)
	c._posicionar_camera()
	await process_frame
	var tela_lixo := c.camera.unproject_position(Vector3(2, 0.2, 0.3))
	c._set_selecao([])
	var p1 := c.pegar_clique(tela_lixo)
	c._set_selecao([p1])
	var p2 := c.pegar_clique(tela_lixo)
	c._set_selecao([p2])
	var p3 := c.pegar_clique(tela_lixo)
	_confere(p1 == 0 and p2 == 1 and p3 == 0, "clicar de novo no mesmo lugar pega a peça de trás e depois volta (%d %d %d)" % [p1, p2, p3])
	c._set_selecao([])
	c.cortar_paredes = true

	# ---------------------------------------------------- câmera dentro das salas
	c.limpar()
	c.ir_para_andar(0)
	c.escolher_peca("parede")
	c.colocar(Vector3(0, 0, 4))
	c.escolher_peca("cadeira")
	c.colocar(Vector3(0, 0, 0))
	c.vista_3d = true
	c.camera_livre = false
	c.alvo = Vector3(0, 0, 0)
	c.orbita = 0.0
	c.inclinacao = deg_to_rad(20)
	c.distancia = 10.0
	c.cortar_paredes = true
	c._posicionar_camera()
	_confere(c._cortadas.has(0) and not c._cortadas.has(1), "parede entre a câmera e o centro fica transparente")
	var tela_cadeira := c.camera.unproject_position(Vector3(0, 0.5, 0))
	_confere(c.pegar_na_tela(tela_cadeira) == 1, "clique passa pela parede transparente e pega a cadeira")
	c.alternar_corte()
	_confere(c._cortadas.is_empty() and c.pegar_na_tela(tela_cadeira) == 0, "sem o corte, a parede pega o clique")
	c.alternar_corte()
	c.alternar_camera_livre()
	_confere(c.camera_livre and c.camera.global_position.is_equal_approx(c._olho), "câmera livre começa onde a câmera estava")
	var antes_livre := c._olho
	c._zoom(0.9)
	_confere(c._olho.distance_to(antes_livre) > 0.5 and c._olho.z < antes_livre.z, "roda leva a câmera livre para a frente")
	c.selecionar([1])
	c.focar()
	_confere(c._olho.distance_to(Vector3(0, 1, 0)) < 4.0, "F leva a câmera livre para perto da seleção")
	c.alternar_camera_livre()
	_confere(not c.camera_livre, "M volta à câmera que gira")
	c.limpar()

	# --- balcão com frigobar
	var balcao := Catalogo.criar_no("balcao", 0, true)
	var caixa_b := Catalogo.aabb("balcao")
	_confere(absf(caixa_b.size.x - 2.26) < 0.01 and absf(caixa_b.end.y - 0.92) < 0.01, "balcão tem 2,26 m e 0,92 m de altura")
	var tem_corpo := false
	var tem_tex := false
	for filho in balcao.get_children():
		if filho is StaticBody3D:
			tem_corpo = true
		if filho is MeshInstance3D and filho.material_override.albedo_texture != null:
			tem_tex = true
	_confere(tem_corpo and tem_tex, "balcão é sólido e tem textura")
	var balcao_tex := Catalogo.criar_no("balcao", 1, false, Vector3.ONE, null, "01_tijolo_cinza")
	_confere(Catalogo.aceita_textura("balcao") and balcao_tex.get_child_count() == balcao.get_child_count() - 1, "balcão aceita textura do painel")
	var armario := Catalogo.criar_no("balcao_armario", 0, true)
	_confere(is_equal_approx(Catalogo.aabb("balcao_armario").size.x, caixa_b.size.x) and armario.get_child_count() == balcao.get_child_count() - 2,
		"balcão com armário tem o mesmo tamanho, sem o frigobar")
	armario.free()
	var perf := Catalogo.criar_no("parede_perfurada", 0, false)
	var mat_perf: StandardMaterial3D = perf.get_child(0).material_override
	_confere(mat_perf.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and mat_perf.albedo_texture != null, "parede perfurada tem furos de verdade")
	var mat_vista = perf.get_child(1).material_override
	_confere(mat_vista is ShaderMaterial and mat_vista.get_shader_parameter("foto") != null, "parede perfurada mostra a cidade lá fora pelos furos")
	perf.free()
	_confere(Catalogo.aabb("cortina_fechada").position.y < 0.1 and Catalogo.aabb("cortina_aberta").position.y > 1.5, "cortina fechada desce até embaixo, aberta fica enrolada")
	balcao.free()
	balcao_tex.free()

	# O mapa editável precisa carregar todas as peças da versão salva.
	c.limpar()
	main.carregar("sala1_referencia_otimizada")
	var revisado: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://mapas/sala1_referencia_otimizada.json"))
	var pecas_revisadas: Array = revisado["pecas"]
	_confere(c.pecas.size() == pecas_revisadas.size(), "Mapa Referência 1 abre com todos os modelos")
	_confere(c.estilo_ps1, "Mapa Referência 1 otimizado abre com a ambientação PS1")
	main.alternar_teste()
	main.sombras.reconstruir()
	_confere(main.sombras.mesh != null, "Mapa Referência 1 monta as sombras recortadas")
	main.alternar_teste()

	for id in ["mesa_audio", "microfone_mesa"]:
		var equipamento := Catalogo.criar_no(id)
		var vertices := 0
		var tem_colisao := false
		for filho in equipamento.get_children():
			if filho is MeshInstance3D:
				vertices += filho.mesh.get_faces().size()
			tem_colisao = tem_colisao or filho is StaticBody3D
		_confere(vertices > 0 and vertices <= 900 and not tem_colisao,
			"%s é um objeto leve de bancada (%d triângulos)" % [id, vertices / 3])
		equipamento.free()

	# ---- luz assada (por vértice)
	main.aplicar_tipo_luz("assada", 0.42)
	_confere(Catalogo.material(Color.RED) is ShaderMaterial, "luz assada: as peças usam o shader assado")
	_confere(Catalogo.material_peca("laminado", Color.WHITE) is ShaderMaterial, "luz assada: peça com textura também")
	_confere(not Catalogo.shader_com_luz(Catalogo.material(Color.WHITE, true)), "luz assada: luminária (emissiva) não recebe luz")
	var pecas_luz: Array = [
		{"id": "mesa_grande", "x": 0, "y": 0, "z": 0},
		{"id": "luz_quadrada", "x": 0, "y": 0, "z": 0},
		{"id": "parede", "x": 0, "y": 0, "z": 2},
	]
	for px in range(-4, 6, 2):
		for pz in range(-4, 6, 2):
			pecas_luz.append({"id": "chao", "x": px, "y": 0, "z": pz})
	c.importar({"pecas": pecas_luz})
	await process_frame
	var la: LuzAssada = main.luz_assada
	var ceu_antes := la.ceu
	la.ceu = Color.BLACK  # sem teto no teste: o céu clarearia tudo igual
	var dados_luz := la._coletar()
	_confere((dados_luz["luzes"] as Array).size() == 1, "luz assada acha a luminária")
	_confere(int(dados_luz["vertices"]) > 500, "luz assada junta os vértices das peças (%d)" % int(dados_luz["vertices"]))
	var assado: Dictionary = la._assar(dados_luz)
	var luzes_t: Array = dados_luz["luzes"]
	var topo_t: float = (dados_luz["o"] as Vector3).y + (dados_luz["n"] as Vector3i).y * float(dados_luz["c"])
	var ler := func(p: Vector3, n: Vector3) -> float:
		var cv: Color = la._luz_vertice(p, n, luzes_t, la.ambiente_cima, la.ambiente_baixo, topo_t)
		return cv.r * cv.a  # luz × canto escuro, como o shader faz
	var em_cima: float = ler.call(Vector3(0.1, 0.75, 0.1), Vector3.UP)
	var embaixo: float = ler.call(Vector3(0.1, 0.05, 0.1), Vector3.UP)
	var frente: float = ler.call(Vector3(0.1, 1.5, 1.88), Vector3.BACK * -1.0)
	var atras: float = ler.call(Vector3(0.1, 1.5, 2.12), Vector3.BACK)
	var chao_frente: float = ler.call(Vector3(0.3, 0.05, 1.4), Vector3.UP)
	var chao_atras: float = ler.call(Vector3(0.3, 0.05, 3.0), Vector3.UP)
	print("    luz: mesa %.2f, embaixo %.2f, parede frente %.2f, atrás %.2f, chão frente %.2f, atrás %.2f" % [em_cima, embaixo, frente, atras, chao_frente, chao_atras])
	_confere(em_cima > embaixo + 0.25, "luz assada: em cima da mesa é claro, embaixo fica na sombra")
	_confere(frente > atras + 0.15, "luz assada: a face da parede virada para a luminária é mais clara")
	_confere(chao_frente > chao_atras + 0.15, "luz assada: a parede faz sombra no chão")
	_confere(embaixo > 0.3, "luz assada: a sombra não fica preta")
	la.ceu = ceu_antes
	la._aplicar(assado)
	_confere(la.ultimo_luzes == 1, "luz assada: terminou o cálculo")
	var com_cor := 0
	for no in c._nos:
		for filho_luz in no.find_children("*", "MeshInstance3D", true, false):
			var m := filho_luz as MeshInstance3D
			if m.mesh is ArrayMesh and m.mesh.get_surface_count() > 0:
				var cs: Variant = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
				if cs is PackedColorArray and (cs as PackedColorArray).size() > 0 and (cs as PackedColorArray)[0].a < 0.5:
					com_cor += 1
	_confere(com_cor >= 20, "luz assada: as malhas guardam a luz na cor do vértice (%d)" % com_cor)
	var caixa_sub := BoxMesh.new()
	caixa_sub.size = Vector3(3, 0.05, 1.5)
	Catalogo.subdividir(caixa_sub)
	_confere(caixa_sub.subdivide_width == 4 and caixa_sub.subdivide_depth == 2, "luz assada: caixa grande ganha cortes")
	# ---- clima "noite quente": mesma luz assada, outras cores, e os brilhos falsos das luminárias
	main.aplicar_tipo_luz("noite", 0.42)
	_confere(la.clima == "noite" and la.cor_luz.a > 0.0 and la.ambiente_lado.v < 0.6, "noite quente: ambiente escuro e luminária âmbar")
	_confere(Catalogo.material(Color.RED) is ShaderMaterial, "noite quente usa a luz assada")
	la.ceu = Color.BLACK
	var dados_noite := la._coletar()
	var noite_assada: Dictionary = la._assar(dados_noite)
	var todas_noite: Array = noite_assada["lista_luzes"]
	var rebotes := todas_noite.filter(func(l: Dictionary) -> bool: return l["tipo"] == "rebote")
	_confere(rebotes.size() > 0 and int(noite_assada["luzes"]) == 1, "noite quente: a luz rebate no chão e nos móveis (%d rebotes)" % rebotes.size())
	var chao_noite: Array[float] = []
	for k in 17:
		# chão em linha reta, do lado aberto (sem a parede)
		var cv: Color = la._luz_vertice(Vector3(0.1, 0.05, -1.0 - k * 0.5), Vector3.UP, todas_noite, la.ambiente_cima, la.ambiente_baixo, topo_t)
		chao_noite.append(cv.r)
	_confere(chao_noite[6] > chao_noite[16] + 0.03, "noite quente: a luz ainda chega a 4 m da luminária (%.2f > %.2f)" % [chao_noite[6], chao_noite[16]])
	var luz_n: Dictionary = (dados_noite["luzes"] as Array)[0]
	var raio_n := la._raio(luz_n)
	_confere(la._queda(pow(raio_n * 0.95, 2.0), raio_n, luz_n) < 0.01, "noite quente: a luz some devagar, sem borda cortada")
	# luz rebatida desligada no painel: sem rebotes
	la.com_rebote = false
	var sem_rebote: Array = la._assar(la._coletar())["lista_luzes"]
	la.com_rebote = true
	_confere(sem_rebote.filter(func(l: Dictionary) -> bool: return l["tipo"] == "rebote").is_empty(), "luz rebatida desligada: nenhum rebote")
	# Montador com a luz desligada: não começa cálculo nenhum enquanto edita
	var montador_antes: bool = la.no_montador
	la.no_montador = false
	c.set_ativo(true)
	la.recalcular()
	la._process(5.0)
	la._process(5.0)
	_confere(la._thread == null and not la.assando(), "luz desligada no Montador: não calcula enquanto edita")
	la.no_montador = montador_antes
	var caixinhas: Array = main.painel._caixa_assada.find_children("*", "CheckBox", true, false)
	_confere(caixinhas.size() >= 2, "painel: caixinhas da luz no Montador e da luz rebatida (%d)" % caixinhas.size())
	la.ceu = LuzAssada.CLIMAS["noite"]["ceu"]
	main.brilhos.reconstruir()
	_confere(main.brilhos.visible and main.brilhos.mesh != null and main.brilhos.mesh.get_surface_count() == 1, "noite quente: cones e halos numa malha só")
	main.aplicar_tipo_luz("assada", 0.42)
	_confere(la.clima == "dia" and not main.brilhos.visible, "volta para a assada de dia sem os brilhos")
	main.aplicar_tipo_luz("classica", 0.42)
	_confere(Catalogo.material(Color.RED) is StandardMaterial3D, "dá para voltar para a luz clássica")
	c.limpar()

	print("RESULTADO: ", "tudo certo" if _erros == 0 else "%d falha(s)" % _erros)
	quit(_erros)
