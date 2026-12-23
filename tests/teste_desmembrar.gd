extends SceneTree
## Teste do desmembramento: godot --headless --path . -s tests/teste_desmembrar.gd
## Regiões (cabeça, tronco, braço, perna), limite de dano por membro, braço que solta,
## perna que solta (cai e rasteja), cabeça que só solta no tiro fatal, e a soma dos bagos.

var _erros := 0


func _confere(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FALHOU  ", msg)
		_erros += 1


func _nova(vida: float, tipo := ModeloZumbi.Tipo.ERRANTE) -> Zumbi:
	var z := Zumbi.new(tipo)
	root.add_child(z)
	z.configurar(vida, false)
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	return z


## Tiro de verdade (raio nas camadas que o Atirador usa) de "de" até "ate": a região que pegou.
func _raio(z: Zumbi, de: Vector3, ate: Vector3) -> String:
	var q := PhysicsRayQueryParameters3D.create(de, ate, Zumbi.CAMADA | Zumbi.CAMADA_ACERTO)
	var r := z.get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty() or r["collider"].get_meta("boneco", null) != z:
		return ""
	return z.regiao_do_ponto(r["position"], r["collider"].get_meta("parte", "corpo"))


## O Ramal se desmembra igual aos outros, com o fio e o fone valendo como braço.
func _ramal() -> void:
	print("Ramal:")
	var R := ModeloZumbi.Tipo.RAMAL
	for nome in ["braco_e", "braco_d", "perna_e", "perna_d"]:
		var z := _nova(100.0, R)
		z.global_position = Vector3(20, 0, 0)
		z.set_physics_process(false)
		for k in 30:
			await physics_frame
		var fora: Vector3 = z.global_basis.x * (-3.0 if nome.ends_with("_e") else 3.0)
		var pontos: Array = [(z._acertos[nome].get_child(0) as Node3D).global_position]
		if nome == "braco_e":
			pontos = [pontos[0], z.fone._corpo_fone.global_position, z.fone._p[4]]
		for p: Vector3 in pontos:
			_confere(_raio(z, p + fora, p) == nome, "tiro em %s pega no membro certo (%s)" % [nome, _raio(z, p + fora, p)])
		z.levar_dano_regioes({nome: 25.0}, Vector3.FORWARD)
		z.levar_dano_regioes({nome: 25.0}, Vector3.FORWARD)
		_confere(z.soltos.has(nome) and not z.morto, "%s solta com 2 tiros da pistola e ele segue vivo" % nome)
		_confere(z.find_children("Toco_" + nome, "", true, false).size() == 1, "encaixe lilás no lugar de %s" % nome)
		_confere(z.rastejando == nome.begins_with("perna"), "sem perna rasteja, sem braço anda (%s)" % nome)
		await physics_frame
		await physics_frame
		for p: Vector3 in pontos:
			_confere(_raio(z, p + fora, p) != nome, "%s solto não é mais alvo" % nome)
		if nome == "braco_e":
			_confere(not z.fone_ativo() and z._esq.get_bone_pose_scale(ModeloZumbi.OSSO_FIO + 3).x < 0.01, "o fio e o fone vão embora com o braço")
			z.levar_dano_regioes({"braco_d": 60.0}, Vector3.FORWARD)
			_confere(z.sem_bracos() and not z.morto, "dá para tirar os dois braços")
		z.free()
	var c := _nova(100.0, R)
	c.levar_dano_regioes({"cabeca": 200.0})
	_confere(c.morto and c.soltos.has("cabeca"), "tiro fatal na cabeça: cabeça solta")
	# perna solta no meio do lançamento: o golpe acaba e o fone cai
	var l := _nova(300.0, R)
	l.fone._entrar(FoneRamal.Fase.PUXA)
	l.soltar("perna_d")
	await process_frame
	await process_frame
	_confere(not l.fone.ocupado() and l.rastejando, "perder a perna no meio do golpe solta o fone")


func _initialize() -> void:
	await process_frame
	var chao := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(30, 0.2, 30)
	cs.shape = bx
	cs.position.y = -0.1
	chao.add_child(cs)
	root.add_child(chao)

	print("peças:")
	for t in ModeloZumbi.Tipo.size():
		for o in ModeloZumbi.OSSOS_SOLTOS:
			var m := ModeloZumbi.malha_peca(t, o)
			_confere(m != null and m.get_surface_count() == 1, "%s: peça do osso %s existe" % [ModeloZumbi.NOMES[t], ModeloZumbi.NOMES_OSSOS[o]])

	print("regiões:")
	var z := _nova(100.0)
	await physics_frame
	await process_frame
	var sk := z._esq.global_transform
	var osso := func(o: int, off := Vector3.ZERO) -> Vector3:
		return sk * (z._esq.get_bone_global_pose(o) * off)
	_confere(z.regiao_do_ponto(osso.call(ModeloZumbi.Osso.BRACO_D, Vector3(0, -0.04, -0.3))) == "braco_d", "ponto no antebraço direito = braco_d")
	_confere(z.regiao_do_ponto(osso.call(ModeloZumbi.Osso.BRACO_E, Vector3(0, -0.04, -0.3))) == "braco_e", "ponto no antebraço esquerdo = braco_e")
	_confere(z.regiao_do_ponto(osso.call(ModeloZumbi.Osso.PERNA_E, Vector3(0, -0.2, 0))) == "perna_e", "ponto no joelho esquerdo = perna_e")
	_confere(z.regiao_do_ponto(osso.call(ModeloZumbi.Osso.TRONCO, Vector3(0, 0.15, -0.15))) == "tronco", "ponto na barriga = tronco")
	_confere(z.regiao_do_ponto(Vector3.ZERO, "braco_d") == "braco_d", "caixa do braço já diz a região")
	_confere(z.corpos_rids().size() == 7, "7 corpos de acerto (corpo, cabeça, tronco, 2 braços, 2 pernas)")

	print("braço:")
	var lim := z.limite_membro("braco_d")
	_confere(lim >= 35.0 and lim <= 40.0, "limite do braço baixo: 2 tiros da pistola RD (%.0f)" % lim)
	z.levar_dano_regioes({"braco_d": 25.0}, Vector3.FORWARD)
	_confere(not z.soltos.has("braco_d"), "um tiro de pistola não arranca o braço")
	_confere(is_equal_approx(z.vida, 100.0 - 25.0 * Zumbi.FATOR_VIDA_MEMBRO), "dano no braço vai em parte para a vida (%.0f)" % z.vida)
	z.levar_dano_regioes({"braco_d": 25.0}, Vector3.FORWARD)
	_confere(z.soltos.has("braco_d") and not z.morto, "segundo tiro arranca o braço e ele continua vivo")
	_confere(z.ultimos_soltos.size() == 1, "avisa o que soltou (para o sangue)")
	_confere(z.get_node_or_null("Visual/Esqueleto").find_children("Toco_braco_d", "", true, false).size() == 1, "encaixe lilás aparece no ombro")
	_confere(Zumbi.pecas != null and Zumbi.pecas.ativas() >= 1, "o braço sai voando")
	_confere(z._esq.get_bone_pose_scale(ModeloZumbi.Osso.BRACO_D).x < 0.01, "braço some do corpo")
	_confere(z.regiao_do_ponto(osso.call(ModeloZumbi.Osso.BRACO_D, Vector3(0, -0.04, -0.3))) != "braco_d", "braço solto não é mais alvo")

	print("perna:")
	var z2 := _nova(100.0)
	await physics_frame
	var v0 := z2.velocidade()
	z2.levar_dano_regioes({"perna_e": 80.0}, Vector3.FORWARD)
	_confere(z2.soltos.has("perna_e") and z2.rastejando, "perna solta: cai e rasteja")
	_confere(z2.velocidade() < v0, "rastejando fica mais lento (%.2f < %.2f)" % [z2.velocidade(), v0])
	var cor := Zumbi.new(ModeloZumbi.Tipo.CORREDOR)
	root.add_child(cor)
	cor.configurar(100.0, true)
	cor._nascendo = 0.0
	var vc := cor.velocidade()
	cor.soltar("perna_d")
	_confere(is_equal_approx(cor.velocidade(), 1.0) and is_equal_approx(vc, 3.2), "Corredor sem perna: de %.1f para %.1f m/s" % [vc, cor.velocidade()])

	print("cabeça:")
	var z3 := _nova(100.0)
	z3.levar_dano_regioes({"cabeca": 80.0})
	_confere(not z3.soltos.has("cabeca") and not z3.morto, "tiro na cabeça que não mata: cabeça fica")
	z3.levar_dano_regioes({"cabeca": 80.0})
	_confere(z3.morto and z3.soltos.has("cabeca"), "tiro fatal na cabeça: cabeça solta")

	print("tronco e escopeta:")
	var z4 := _nova(300.0)
	z4.levar_dano_regioes({"tronco": 30.0}, Vector3(0, 0, -1))
	_confere(z4._flinch > 0.2 and z4.empurrao.length() > 1.0, "tronco: tranco de impacto")
	var alvos := {}
	for b in 9:
		Atirador._somar_alvo(alvos, z4, "braco_e" if b < 4 else "tronco", 30.0, Vector3.ZERO, Vector3.FORWARD)
	var info: Dictionary = alvos[z4]
	_confere(is_equal_approx(float(info["regioes"]["braco_e"]), 120.0) and is_equal_approx(float(info["dano"]), 270.0), "bagos somam por região (braço 120, total 270)")
	var vida_antes := z4.vida
	z4.levar_dano_regioes(info["regioes"], Vector3.FORWARD)
	_confere(z4.soltos.has("braco_e"), "4 bagos no braço arrancam o braço")
	_confere(is_equal_approx(vida_antes - z4.vida, 150.0 + 120.0 * Zumbi.FATOR_VIDA_MEMBRO), "vida leva o total uma vez só")

	print("katana carregada:")
	var z5 := _nova(400.0)
	z5.levar_dano_regioes({"perna_d": 60.0}, Vector3.FORWARD, 3.0)
	_confere(z5.soltos.has("perna_d"), "golpe carregado (bônus no membro) corta a perna mirada")

	await _ramal()

	print("pedaços no chão:")
	await create_timer(2.5).timeout
	var paradas := 0
	for p in Zumbi.pecas._pecas:
		if p["t"] >= 0.0 and p["parada"]:
			paradas += 1
			_confere((p["no"] as Node3D).global_position.y > -0.05, "peça parou em cima do chão (y %.2f)" % (p["no"] as Node3D).global_position.y)
	_confere(paradas >= 1, "peças quicam e param (%d)" % paradas)

	print("\n%s (%d erros)" % ["PASSOU" if _erros == 0 else "FALHOU", _erros])
	quit(1 if _erros > 0 else 0)
