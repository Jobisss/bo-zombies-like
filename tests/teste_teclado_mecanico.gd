extends SceneTree
## godot --headless --path . --fixed-fps 60 -s tests/teste_teclado_mecanico.gd

var _erros := 0


func _confere(ok: bool, msg: String) -> void:
	print("  ok  " if ok else "  FALHOU  ", msg)
	if not ok:
		_erros += 1


func _quadros(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame


func _peca(id: String, x: float, z: float) -> Dictionary:
	return {"id": id, "x": x, "y": 0.0, "z": z, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0,
		"variante": 0, "cor": "", "textura": "", "rotulo": "", "preco": 0, "degraus": 12}


func _boneco(pai: Node, x: float, z: float) -> Boneco:
	var b := Boneco.new()
	pai.add_child(b)
	b.global_position = Vector3(x, 0.05, z)
	return b


func _golpear(a: Atirador) -> void:
	a._disparar()
	a._process(Atirador.TECLADO_IMPACTO)


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var pecas := [_peca("spawn_jogador", 0, 0), _peca("ponto_nascimento", 4, 4), _peca("bau_gato", 3, 2)]
	for x in range(-2, 3):
		for z in range(-4, 3):
			pecas.append(_peca("chao", x * 2.0, z * 2.0))
	main.construtor.importar({"pecas": pecas})
	main._entrar_no_teste()
	await _quadros(5)
	main.horda.ligada = false

	var a: Atirador = main.atirador
	var j: Jogador = main.jogador
	var caixa: CaixaBitonet = main.loja.caixa
	var id := a.indice_de(Atirador.ID_TECLADO)
	_confere(id >= 0 and caixa != null and id in caixa.sorteio, "Teclado Mecânico aparece na Caixa da Bitonet")
	if id < 0 or caixa == null:
		quit(1)
		return
	var armas_antigas := [{"id": "pistola"}]
	Armas._acrescentar_armas_novas(armas_antigas)
	_confere(armas_antigas.any(func(item: Dictionary) -> bool: return item["id"] == Atirador.ID_TECLADO)
		and CaixaBitonet.raridade(a.armas[id]) == "comum", "catálogos anteriores recebem a arma comum")
	var mostra: Node3D = main.loja._modelo_arma(Atirador.ID_TECLADO)
	var tris := 0
	for mi: MeshInstance3D in mostra.find_children("*", "MeshInstance3D", true, false):
		tris += mi.mesh.get_faces().size() / 3
	var lote: MultiMesh = mostra.get_node("TeclasMoveis").multimesh
	tris += lote.mesh.get_faces().size() / 3 * lote.instance_count
	_confere(Loja._caixa_de(mostra).size.z > 0.8 and tris <= 1500, "vitrine pronta com %d triângulos" % tris)
	mostra.free()
	caixa.estado = "esperando"
	caixa.sorteada = id
	_confere(caixa.usar({"bau": caixa.ativo}, func(_preco: int) -> bool: return true) and a.indice == id
		and a.corpo_a_corpo() and not a.precisa_municao(id), "pegar na caixa equipa o teclado sem munição")
	var modelo := a._teclado
	_confere(ResourceLoader.exists("res://dados/sons/teclado_impacto.wav"), "som da pancada importado")

	j.set_physics_process(false)
	j.global_position = Vector3(0, 0.05, 0)
	j.olhar_para(Vector3(0, 1.55, -10))
	var linha: Array[Boneco] = []
	for x in [-1.55, -0.96, -0.38, 0.32, 0.91, 1.53]:
		linha.append(_boneco(main, x, -1.55))
	var atras := _boneco(main, 0, 1.3)
	var longe := _boneco(main, 0, -4)
	var bloqueado := _boneco(main, 0, -2.48)
	var parede := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.65, 3, 0.12)
	forma.shape = box
	parede.add_child(forma)
	main.add_child(parede)
	parede.global_position = Vector3(0, 1.5, -2.19)
	var z: Zumbi = main.horda.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(0, 0.05, -0.95), PI)
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z.vida = 130.0
	z.set_physics_process(false)
	Boneco.ativos = true
	await _quadros(24)
	a.set_process(false)
	a._disparar()
	a._process(0.12)
	_confere(linha[0].vida == Boneco.VIDA_MAX and a.bonus_teclado() == 0, "preparo do golpe não aplica dano")
	a._process(0.13)
	_confere(linha.all(func(b: Boneco) -> bool: return b.vida == Boneco.VIDA_MAX - 60.0),
		"uma varrida atinge os seis alvos na frente uma vez")
	_confere(atras.vida == Boneco.VIDA_MAX and longe.vida == Boneco.VIDA_MAX and bloqueado.vida == Boneco.VIDA_MAX,
		"alvos atrás, longe ou protegidos por parede ficam intactos")
	var marca := z.find_child("MarcaTeclado", true, false) as Label3D
	_confere(z.vida == 70.0 and marca != null and marca.visible and marca.scale.x < 0.0
		and modelo._quantas == 3 and modelo._tempo_teclas < ModeloTecladoMecanico.DURACAO_TECLAS,
		"impacto solta teclas e imprime QWERTY espelhado no zumbi")
	a._process(0.76)
	_confere(linha[0].vida == Boneco.VIDA_MAX - 60.0 and modelo._tempo_teclas == ModeloTecladoMecanico.DURACAO_TECLAS,
		"as teclas se encaixam no fim da animação sem repetir o dano")
	await _quadros(43)
	_confere(marca != null and not marca.visible, "marca do impacto some depois de um instante")
	z.levar_dano(z.vida + 1.0)
	await _quadros(2)

	linha[0].vida = 25.0
	_golpear(a)
	_confere(a.bonus_teclado() == 1 and is_equal_approx(j.mult_vel, 1.1),
		"um abate com a varrida concede 10% de velocidade")
	var fase := modelo.fase_rgb
	modelo.animar(0.1, 1)
	var com_bonus := fposmod(modelo.fase_rgb - fase, 1.0)
	fase = modelo.fase_rgb
	modelo.animar(0.1, 0)
	_confere(com_bonus > fposmod(modelo.fase_rgb - fase, 1.0), "a faixa RGB acelera com o bônus")
	a._process(0.8)
	for i in range(1, linha.size()):
		linha[i].vida = 130.0
	linha[1].vida = 25.0
	_golpear(a)
	_confere(a.bonus_teclado() == 2 and is_equal_approx(j.mult_vel, 1.2), "o segundo abate soma mais 10%")
	a.trocar_para(a.indice_de("pistola"))
	a._process(4.01)
	_confere(a.bonus_teclado() == 1 and is_equal_approx(j.mult_vel, 1.1),
		"cada carga dura cinco segundos e continua contando após trocar de arma")
	a._process(1.04)
	_confere(a.bonus_teclado() == 0 and is_equal_approx(j.mult_vel, 1.0), "o bônus expira sem deixar velocidade residual")
	a.trocar_para(id)
	a._process(0.40)
	for i in range(2, linha.size()):
		linha[i].vida = 25.0
	_golpear(a)
	_confere(a.bonus_teclado() == 3 and is_equal_approx(j.mult_vel, 1.3), "quatro abates na mesma varrida respeitam o limite de 30%")
	a.comecar_sobrevivencia()
	a._process(0.016)
	_confere(a.bonus_teclado() == 0 and is_equal_approx(j.mult_vel, 1.0), "nova partida limpa as cargas")
	main.queue_free()
	await process_frame
	print("ERROS: %d" % _erros)
	quit(1 if _erros else 0)
