extends SceneTree
## Criaturas trabalhando para o jogador (Cabo de Rede Chicote): limites, tempo, rodada e Briga Geral.
## godot --headless --path . --fixed-fps 60 -s tests/teste_servico_chicote.gd

const Tipo := ModeloZumbi.Tipo
var _erros := 0
var main: Node
var h: Horda
var a: Atirador
var j: Jogador


func _confere(ok: bool, msg: String) -> void:
	print("  ok  " if ok else "  FALHOU  ", msg)
	if not ok:
		_erros += 1


func _quadros(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame


func _ate(cond: Callable, limite: float) -> bool:
	for i in int(limite * 60):
		if cond.call():
			return true
		await physics_frame
	return false


func _nasce(tipo: int, pos: Vector3, vida := 100.0) -> Zumbi:
	var z := h.nascer(tipo, false, pos, PI)
	z.global_position = pos
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z.vida_max = vida
	z.vida = vida
	return z


func _limpar() -> void:
	for z in h.vivos.duplicate():
		z.queue_free()
	h.vivos.clear()
	a.especiais.reiniciar()
	h.vida_jogador = 100.0
	h.faltam = 50  # a rodada não acaba no meio do teste
	h._t_spawn = 1e9
	j.global_position = Vector3(0, 0.05, 2)
	await _quadros(3)


## Chicotada direta, sem depender da mira nem da recarga.
func _plugar(z: Zumbi) -> void:
	a._plugar_chicote(z, z.centro(), float(a.arma()["dano"]))


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var pecas: Array = []
	for x in range(-7, 8):
		for z in range(-9, 6):
			pecas.append({"id": "chao", "x": x * 2.0, "z": z * 2.0})
	pecas.append({"id": "spawn_jogador", "x": 0.0, "z": 2.0})
	pecas.append({"id": "ponto_nascimento", "x": 12.0, "z": 9.0})
	for p: Dictionary in pecas:
		p.merge({"y": 0.0, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0, "variante": 0, "cor": "", "textura": "",
			"rotulo": "", "preco": 0, "degraus": 12})
	main.construtor.importar({"pecas": pecas})
	main._entrar_no_teste()
	await _quadros(5)
	h = main.horda
	a = main.atirador
	j = main.jogador
	h.ligada = true
	h.onda = 1
	await _ate(func() -> bool: return h.nav_pronta, 10.0)
	var i := a.indice_de(Atirador.ID_CHICOTE)
	a.possui[i] = true
	a.trocar_para(i)
	await _quadros(45)

	# --- nível 0: 1 de cada vez
	await _limpar()
	var z := _nasce(Tipo.ERRANTE, Vector3(0, 0.05, 1))
	var v := _nasce(Tipo.ERRANTE, Vector3(1.5, 0.05, -2))
	_plugar(z)
	_confere(z.na_equipe() and a.equipe_chicote().size() == 1, "sem turbo: pluga 1")
	_plugar(v)
	_confere(not v.na_equipe() and v.vida < 100.0 and z.servico.ordem == v, "sem vaga: machuca e vira o alvo da equipe")
	var tiro := {}
	a._somar_explosao(z.centro(), 0.5, 999.0, tiro)
	_confere(tiro.is_empty() and not z.levar_dano(999.0), "arma e explosão do jogador não ferem quem trabalha para ele")
	var q := PhysicsRayQueryParameters3D.create(z.centro() + Vector3(0, 0, 3), z.centro() - Vector3(0, 0, 0.2), Atirador.MASCARA_TIRO, [j.get_rid()])
	_confere(j.get_world_3d().direct_space_state.intersect_ray(q).is_empty(), "o tiro passa por ela")
	var pontos: int = main.progressao.pontos
	var abates := a.abates
	_confere(await _ate(func() -> bool: return v.morto, 10.0), "ela mata a outra sozinha")
	_confere(a.abates == abates + 1 and main.progressao.pontos == pontos + Progressao.PONTOS_ABATE, "a morte vale para o jogador")
	await _quadros(240)
	var perto := z.global_position.distance_to(j.global_position)
	_confere(h.vida_jogador == 100.0 and perto < 3.5, "sem serviço ela segue o jogador e não bate nele (%.1f m)" % perto)
	_confere(await _ate(func() -> bool: return z.morto, 15.5), "acabou o tempo: ela morre")
	_confere(a.equipe_chicote().is_empty(), "e a vaga abre")

	# --- apanha de volta e larga o jogador
	await _limpar()
	z = _nasce(Tipo.ERRANTE, Vector3(0, 0.05, 0))
	v = _nasce(Tipo.PESADO, Vector3(1.0, 0.05, 0), 5000.0)
	_plugar(z)
	_confere(await _ate(func() -> bool: return z.vida < z.vida_max, 8.0) and v.alvo == z, "quem apanha revida nela")
	z.servico.resta = 0.05
	await _ate(func() -> bool: return v.servico and v.servico.modo == ServicoChicote.Modo.NADA, 5.0)
	_confere(v.alvo == j, "e depois volta a caçar o jogador")

	# --- todo tipo comum serve; chefe não
	for t: int in [Tipo.CORREDOR, Tipo.PESADO, Tipo.GOTEJADOR, Tipo.RAMAL, Tipo.CURTO]:
		await _limpar()
		z = _nasce(t, Vector3(0, 0.05, 1))
		v = _nasce(Tipo.ERRANTE, Vector3(1, 0.05, -3))
		_plugar(z)
		var bom := z.na_equipe() and await _ate(func() -> bool: return v.morto, 12.0)
		_confere(bom and h.vida_jogador == 100.0, "%s trabalha e não ataca o jogador" % ModeloZumbi.NOMES[t])
	await _limpar()
	z = _nasce(Tipo.PESADO, Vector3(0, 0.05, 1), 5000.0)
	var chefe := Node.new()
	chefe.name = "Chefe"
	z.add_child(chefe)
	_plugar(z)
	_confere(not z.na_equipe() and z.vida < 5000.0, "chefe não é plugado, só leva a chicotada")

	# --- a rodada não fica esperando quem trabalha
	await _limpar()
	z = _nasce(Tipo.ERRANTE, Vector3(0, 0.05, 1))
	h.faltam = 0
	h._t_pausa = 99.0
	_plugar(z)
	_confere(await _ate(func() -> bool: return h.vivos.is_empty(), 4.0), "só sobrou a equipe: a rodada acaba logo")

	# --- turbos
	Turbo.subir(a.armas[i])
	await _limpar()
	for k in 3:
		_plugar(_nasce(Tipo.ERRANTE, Vector3(k * 1.5, 0.05, 0)))
	_confere(a.equipe_chicote().size() == 2, "turbo 1: 2 trabalham (%d)" % a.equipe_chicote().size())
	Turbo.subir(a.armas[i])
	await _limpar()
	var muitos: Array[Zumbi] = []
	for k in 8:
		muitos.append(_nasce(Tipo.ERRANTE, Vector3(k % 4 * 1.2 - 1.8, 0.05, -floorf(k / 4.0) * 1.2)))
	await _quadros(2)
	_plugar(muitos[0])
	_confere(a.equipe_chicote().size() == 3, "turbo 2: uma chicotada pluga 3 (%d)" % a.equipe_chicote().size())
	for m in muitos:
		_plugar(m)
	_confere(a.equipe_chicote().size() == 5, "turbo 2: no máximo 5 (%d)" % a.equipe_chicote().size())

	# --- Briga Geral
	await _limpar()
	_nasce(Tipo.ERRANTE, Vector3(0, 0.05, 1))
	_confere(not a.especiais.usar() and not a.especiais.esperas.has("chicote_rede"), "G com uma criatura só não gasta o especial")
	await _limpar()
	muitos.clear()
	for k in 8:
		muitos.append(_nasce(Tipo.ERRANTE, Vector3(k % 4 * 1.5 - 2.2, 0.05, 0.5 - floorf(k / 4.0) * 1.5), 5000.0))
	_confere(a.especiais.usar(), "G liga a Briga Geral")
	var brigando := muitos.filter(func(m: Zumbi) -> bool: return m.servico and m.servico.modo == ServicoChicote.Modo.BRIGA)
	_confere(brigando.size() == 8, "as 8 entram na briga (%d)" % brigando.size())
	await _quadros(570)
	var feridos := muitos.filter(func(m: Zumbi) -> bool: return m.vida < 4900.0).size()
	_confere(h.vida_jogador == 100.0, "por quase 10 s ninguém bate no jogador")
	_confere(feridos >= 6, "elas se batem de verdade (%d de 8 feridas)" % feridos)
	await _quadros(60)
	_confere(muitos.all(func(m: Zumbi) -> bool: return m.servico.modo == ServicoChicote.Modo.NADA and m.alvo == j), "acaba em 10 s e todas voltam a caçar o jogador")
	_confere(muitos[0].is_in_group("bonecos"), "na briga elas continuam levando tiro")
	print("ERROS: %d" % _erros)
	quit(1 if _erros else 0)
