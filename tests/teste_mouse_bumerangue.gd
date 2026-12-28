extends SceneTree
## godot --headless --path . --fixed-fps 60 -s tests/teste_mouse_bumerangue.gd

var _erros := 0


func _confere(ok: bool, passo: String) -> void:
	print("  ok  " if ok else "  FALHOU  ", passo)
	if not ok:
		_erros += 1


func _quadros(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame


func _ate_voltar(voo: VooMouse) -> void:
	for i in 240:
		if not voo.em_voo:
			break
		await physics_frame
	await process_frame


## Algum ponto do fio fica longe da reta entre o punho e o mouse.
func _fio_torto(corda: CordaMouse) -> bool:
	var pontos := corda._agora
	for p in pontos:
		if Geometry3D.get_closest_point_to_segment(p, pontos[0], pontos[-1]).distance_to(p) > 0.02:
			return true
	return false


func _peca(id: String, x: float, z: float, rotulo := "", preco := 0) -> Dictionary:
	return {"id": id, "x": x, "y": 0.0, "z": z, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0,
		"variante": 0, "cor": "", "textura": "", "rotulo": rotulo, "preco": preco, "degraus": 12}


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var pecas: Array = []
	for x in range(-3, 4):
		for z in range(-7, 3):
			pecas.append(_peca("chao", x * 2.0, z * 2.0))
	pecas.append(_peca("spawn_jogador", 0.0, 0.0))
	pecas.append(_peca("ponto_nascimento", 3.0, 3.0))
	pecas.append(_peca("arma_parede", 3.0, 0.0, "Mouse Bumerangue", 750))
	main.construtor.importar({"pecas": pecas})
	main._entrar_no_teste()
	await _quadros(4)
	main.horda.ligada = false
	var a: Atirador = main.atirador
	var loja: Loja = main.loja
	var id := a.indice_de(Atirador.ID_MOUSE)
	_confere(id >= 0, "consta no catálogo e nas armas disponíveis")
	if id < 0 or loja.postos.is_empty():
		quit(1)
		return
	var antigos := [{"id": "pistola"}]
	Armas._acrescentar_armas_novas(antigos)
	_confere(antigos.any(func(arma: Dictionary) -> bool: return arma["id"] == Atirador.ID_MOUSE), "entra em catálogos salvos antes da atualização")
	a.comecar_sobrevivencia()
	main.progressao.dar_pontos(750 - main.progressao.pontos)
	_confere(loja.postos[0]["arma"] == id and not a.possui[id], "posto reconhece o rótulo da arma")
	_confere(loja.usar(loja.postos[0]) and a.indice == id and main.progressao.pontos == 0, "compra equipa a arma por 750 pontos")
	_confere(a.infinita() and not a.precisa_municao(id), "sem consumo nem compra de munição")
	_confere(loja.texto_do_aviso(loja.postos[0]) == ["Mouse Bumerangue: já é sua", false],
		"o posto reconhece a compra e não oferece munição")
	var triangulos := 0
	for parte: MeshInstance3D in a._mouse_mao.find_children("*", "MeshInstance3D", true, false):
		triangulos += parte.mesh.get_faces().size() / 3
	_confere(triangulos > 0 and triangulos < 3000, "modelo abaixo de 3.000 triângulos (%d)" % triangulos)
	var mao := a._maos.mao_mouse as MaoMouse
	_confere(mao != null and mao.mesh.get_faces().size() < 3 * 1500, "mão abaixo de 1.500 triângulos")
	var segurando := mao.mesh
	_confere(ResourceLoader.exists("res://dados/sons/mouse_arremesso.wav") and
		ResourceLoader.exists("res://dados/sons/mouse_clique.wav"), "sons do arremesso e da pegada disponíveis")
	var mapa: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://mapas/referencia_terreo.json"))
	_confere(mapa["pecas"].any(func(p: Dictionary) -> bool: return p["id"] == "arma_parede" and p["rotulo"] == "Mouse Bumerangue"), "posto disponível no mapa da campanha")

	var j := a.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(0.0, 0.05, 0.0)
	var boneco := Boneco.new()
	main.add_child(boneco)
	boneco.global_position = Vector3(0.0, 0.05, -4.0)
	Boneco.ativos = true
	j.olhar_para(boneco.global_position + Vector3.UP * 0.8)
	await _quadros(25)

	var voo := a._voo_mouse
	_confere(voo.corda.visible and not a._mouse_mao._laco.visible, "o fio aparece na mão, sem o laço de enfeite")
	var golpes: Array[bool] = []
	voo.atingiu.connect(func(_alvo, _colisao, _ponto, _normal, _direcao, _dano) -> void:
		golpes.append(voo.voltando))
	var pente := a.pente()
	a._disparar()
	_confere(voo.em_voo and not a._mouse_mao.visible and voo.corda.visible, "arremesso sai da mão com o fio preso")
	_confere(boneco.vida == Boneco.VIDA_MAX, "dano só ocorre quando o projétil alcança o alvo")
	await _quadros(4)
	_confere(mao.mesh != segurando, "a mão abre no arremesso")
	var posicao := voo.global_position
	a._disparar()
	_confere(voo.global_position == posicao, "um segundo clique durante o voo não gera outro mouse")
	_confere(_fio_torto(voo.corda), "o fio faz curva no ar, não fica esticado")
	await _ate_voltar(voo)
	_confere(golpes == [false, true] and is_equal_approx(boneco.vida, Boneco.VIDA_MAX - 2.0 * float(a.arma()["dano"])),
		"mesmo alvo atingido uma vez na ida e uma vez na volta (%s, vida %.0f)" % [golpes, boneco.vida])
	_confere(a.mouse_na_mao() and a._mouse_mao.visible and voo.corda.visible and a.pente() == pente,
		"volta para a mão com o fio recolhido e sem gastar munição")
	await _quadros(20)
	_confere(mao.mesh == segurando, "a mão fecha de volta no mouse")
	a.recarregar()
	_confere(not a.recarregando, "não tem recarga manual")

	boneco.queue_free()
	var parede := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(4.0, 3.0, 0.2)
	forma.shape = caixa
	parede.add_child(forma)
	main.add_child(parede)
	parede.global_position = Vector3(0.0, 1.5, -2.2)
	var protegido := Boneco.new()
	main.add_child(protegido)
	protegido.global_position = Vector3(0.0, 0.05, -4.0)
	await _quadros(2)
	j.olhar_para(Vector3(0.0, 1.2, -5.0))
	await _quadros(2)
	a._disparar()
	await _quadros(10)
	_confere(voo.em_voo and voo.ricocheteou and voo.voltando and voo._direcao.z > 0.0,
		"parede reflete o voo e inicia a volta mais lenta")
	a.trocar_para(a.indice_de("pistola"))
	j.global_position.x += 2.0
	await _ate_voltar(voo)
	_confere(a.mouse_na_mao(), "volta mesmo quando o jogador anda e troca de arma")
	_confere(is_equal_approx(protegido.vida, Boneco.VIDA_MAX), "paredes bloqueiam o dano")
	a.trocar_para(id)
	await _quadros(22)
	_confere(a._mouse_mao.visible and a._voo_mouse == voo, "reequipa o mesmo mouse pronto para arremessar")
	main.queue_free()
	await process_frame
	print("ERROS: %d" % _erros)
	quit(1 if _erros > 0 else 0)
