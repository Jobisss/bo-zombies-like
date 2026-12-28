extends SceneTree
## godot --headless --path . --fixed-fps 60 -s tests/teste_latencia_zero.gd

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


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var pecas: Array = []
	for x in range(-3, 4):
		for z in range(-8, 3):
			pecas.append(_peca("chao", x * 2.0, z * 2.0))
	pecas.append(_peca("spawn_jogador", 0.0, 0.0))
	pecas.append(_peca("ponto_nascimento", 3.0, 5.0))
	pecas.append(_peca("bau_gato", 3.4, 1.0))
	main.construtor.importar({"pecas": pecas})
	main._entrar_no_teste()
	await _quadros(5)
	main.horda.ligada = false
	var a: Atirador = main.atirador
	var j: Jogador = main.jogador
	var caixa: CaixaBitonet = main.loja.caixa
	var id := a.indice_de(Atirador.ID_LATENCIA)
	_confere(id >= 0 and caixa != null and id in caixa.sorteio, "arma incluída na Caixa da Bitonet")
	if id < 0 or caixa == null:
		quit(1)
		return
	var antigo := [{"id": "pistola"}]
	Armas._acrescentar_armas_novas(antigo)
	_confere(antigo.any(func(arma: Dictionary) -> bool: return arma["id"] == Atirador.ID_LATENCIA), "catálogos antigos recebem Latência Zero")
	_confere(CaixaBitonet.raridade(a.armas[id]) == "rara", "sorteada como arma rara")
	var mostra: Node3D = main.loja._modelo_arma(Atirador.ID_LATENCIA)
	_confere(Loja._caixa_de(mostra).size.z > 0.8, "a caixa tem o modelo completo mesmo antes de entrar na cena")
	mostra.free()
	caixa.estado = "esperando"
	caixa.sorteada = id
	_confere(caixa.usar({"bau": caixa.ativo}, func(_valor: int) -> bool: return true) and a.indice == id and a.pente() == 5,
		"pegar na caixa equipa a arma com cinco cargas")
	var modelo := a._latencia
	var tri := 0
	for mi: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		tri += mi.mesh.get_faces().size() / 3
	_confere(tri > 500 and tri <= 5000, "modelo com visor, antena e SIM fica em %d triângulos" % tri)
	_confere(ResourceLoader.exists("res://dados/sons/latencia_piu.wav") and
		ResourceLoader.exists("res://dados/sons/latencia_sim.wav"), "sons de disparo e troca de SIM disponíveis")

	j.set_physics_process(false)
	j.global_position = Vector3(0, 0.05, 0)
	j.camera.position.y = 0.80
	j.olhar_para(Vector3(0, 0.85, -12.0))
	var linha: Array[Boneco] = []
	for i in 6:
		var alvo := Boneco.new()
		main.add_child(alvo)
		alvo.global_position = Vector3(0, 0.05, -3.0 - i * 2.1)
		linha.append(alvo)
	Boneco.ativos = true
	a.armas[id]["disp_quadril"] = 0.0
	a.armas[id]["bloom"] = 0.0
	await _quadros(23)
	var traco := a._traco_i
	a._disparar()
	_confere(a.pente() == 4, "disparo consome uma única carga")
	_confere(linha.slice(0, 5).all(func(b: Boneco) -> bool: return is_equal_approx(b.vida, 102.0)),
		"cinco alvos alinhados recebem o dano completo de 48")
	_confere(linha[5].vida == Boneco.VIDA_MAX, "a sexta criatura fica fora do feixe")
	_confere(a._pacotes_t.count(Atirador.VIDA_PACOTE) == 5, "cada acerto emite um +1 de pacote entregue")
	_confere(a._tracos[traco].visible and is_equal_approx(a._tracos_t[traco], 0.20), "feixe azul-claro dura 0,20 s")
	_confere(a.ping_latencia() > 900, "o ping estoura no visor logo depois do tiro (%d ms)" % a.ping_latencia())
	await _quadros(5)
	_confere(a._tracos[traco].visible, "traço continua visível depois do disparo")
	await _quadros(12)
	_confere(not a._tracos[traco].visible, "o mesmo traço volta ao pool ao expirar")

	var parede := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caixa_parede := BoxShape3D.new()
	caixa_parede.size = Vector3(2, 3, 0.14)
	forma.shape = caixa_parede
	parede.add_child(forma)
	main.add_child(parede)
	parede.global_position = Vector3(0, 1.5, -4.25)
	for b in linha:
		b.vida = Boneco.VIDA_MAX
	j.recuo = Vector2.ZERO
	await _quadros(4)
	a._disparar()
	_confere(linha[0].vida == 102.0 and linha.slice(1).all(func(b: Boneco) -> bool: return b.vida == Boneco.VIDA_MAX),
		"uma parede interrompe o feixe depois do primeiro alvo")
	_confere(a._raio_x.quantos() == 0 and not a.ve_atraves(), "sem o 2º turbo não tem raio X")
	await _quadros(55)
	_confere(a.ping_latencia() == 0, "o ping volta a 0 ms quando dá para atirar de novo")

	# 2º turbo: raio X e tiro que atravessa parede
	var normal: Dictionary = a.armas[id].duplicate(true)
	for n in 2:
		Turbo.subir(a.armas[id])
	a.vestir_turbo()
	_confere(a._latencia is ModeloLatenciaTurbo and a._latencia.tampa != null, "no 2º turbo o rifle vira o satélite espião")
	for b in linha:
		b.global_position.y = -50.0
	var atras: Array[Zumbi] = []
	for i in 3:
		var alvo: Zumbi = main.horda.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(0, 0.05, -6.0 - i * 2.0))
		alvo._nascendo = 0.0
		alvo._visual.position.y = 0.0
		alvo.alvo = null
		alvo.set_physics_process(false)
		alvo.vida = 5000.0
		atras.append(alvo)
	j.olhar_para(Vector3(0, 0.85, -12.0))
	j.recuo = Vector2.ZERO
	await _quadros(20)
	_confere(a._raio_x.quantos() == 3 and atras.all(func(b: Zumbi) -> bool: return b.tem_pintura_por_cima()),
		"o raio X pinta as 3 criaturas atrás da parede")
	var tiro := func() -> void:
		await _quadros(25)  # o coice do tiro anterior assenta
		j.recuo = Vector2.ZERO
		j.olhar_para(Vector3(0, 0.85, -12.0))
		await _quadros(2)
		for b in atras:
			b.vida = 5000.0
		a._disparar()
	await tiro.call()
	var feriu: Array = atras.map(func(b: Zumbi) -> float: return 5000.0 - b.vida)
	_confere(feriu.min() > 0.0, "o tiro do satélite atravessa a parede e acerta as 3")
	a.especiais.esperas.clear()
	_confere(a.especiais.usar() and a.especiais.ativo(Atirador.ID_LATENCIA), "o G liga o Sinal Total")
	await tiro.call()
	for k in 3:
		var agora := 5000.0 - atras[k].vida
		_confere(is_equal_approx(agora, feriu[k] * 2.0), "atrás da parede: metade do dano; no G, 100%% (%.0f e %.0f)" % [feriu[k], agora])
	a.especiais.limpar()
	parede.global_position.y = -50.0
	await tiro.call()
	_confere(is_equal_approx(5000.0 - atras[0].vida, feriu[0] * 2.0), "sem parede no caminho o dano é sempre inteiro (%.0f)" % (5000.0 - atras[0].vida))
	a.trocar_para(a.indice_de("pistola"))
	await _quadros(30)
	_confere(a._raio_x.quantos() == 0 and not atras[2].tem_pintura_por_cima(), "guardar a arma apaga o raio X")
	for b in atras:
		main.horda.vivos.erase(b)
		b.queue_free()
	a.armas[id] = normal
	a.trocar_para(id)
	await _quadros(30)
	modelo = a._latencia
	parede.queue_free()
	for b in linha:
		b.queue_free()

	var teste_cabeca := Boneco.new()
	main.add_child(teste_cabeca)
	teste_cabeca.global_position = Vector3(0, 0.05, -5)
	teste_cabeca.vida = 300.0
	j.camera.position.y = 1.38
	j.olhar_para(teste_cabeca.global_position + Vector3.UP * 1.38)
	j.recuo = Vector2.ZERO
	await _quadros(5)
	a._disparar()
	_confere(a.ultimo_cabeca and a.ultimo_dano == 192 and teste_cabeca.vida == 108.0,
		"tiro na cabeça vale 4×, confirmado pela vida do alvo de treino")
	teste_cabeca.queue_free()

	var z: Zumbi = main.horda.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3(2, 0.05, -6.0))
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z.alvo = null
	z.vida = 110.0
	await _quadros(4)
	var cabeca := z._cabeca.get_child(0) as CollisionShape3D
	j.olhar_para(cabeca.global_position)
	j.recuo = Vector2.ZERO
	await _quadros(3)
	var abates := a.abates
	a._disparar()
	_confere(z.morto and z.soltos.has("cabeca") and a.abates == abates + 1, "acerto fatal solta a cabeça e registra o abate")
	await _quadros(22)

	var guardadas := a.reserva()
	var faltando := 5 - a.pente()
	a.recarregar()
	await _quadros(48)
	_confere(a.recarregando and modelo.tampa.rotation.z < -1.0 and modelo.cartao.visible and
		modelo.cartao.position.x < ModeloLatencia.POS_SIM.x - 0.07, "animação abre a tampa e tira o SIM na metade da recarga")
	var grip := a._maos.posicao_esquerda() - modelo.cartao.position
	_confere(grip.distance_to(ModeloLatencia.PEGA_SIM) < 0.028, "mão esquerda acompanha o SIM durante a troca")
	await _quadros(65)
	_confere(not a.recarregando and a.pente() == 5 and a.reserva() == guardadas - faltando and
		is_zero_approx(modelo.tampa.rotation.z) and not modelo.cartao.visible, "recarga termina com o SIM dentro e tampa fechada")

	main.queue_free()
	await process_frame
	print("ERROS: %d" % _erros)
	quit(1 if _erros else 0)
