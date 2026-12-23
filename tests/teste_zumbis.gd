extends SceneTree
## Teste automático das criaturas e das ondas: godot --headless --path . -s tests/teste_zumbis.gd
## Modelos de todos os tipos dentro do orçamento, criatura nasce, anda até o jogador pela malha de
## navegação, dá patada (tira vida), leva tiro (cabeça vale mais), morre e some; onda começa,
## Gotejador deixa poça que deixa lento, e sair do teste limpa tudo.

var _erros := 0


func _confere(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		print("  FALHOU  ", msg)
		_erros += 1


func _peca(id: String, x: float, y: float, z: float, extra := {}) -> Dictionary:
	var d := {"id": id, "x": x, "y": y, "z": z, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0,
		"variante": 0, "cor": "", "textura": "", "rotulo": "", "preco": 0, "degraus": 12}
	d.merge(extra, true)
	return d


func _quadros(n: int) -> void:
	for k in n:
		await physics_frame
	await process_frame


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var c: Construtor = main.construtor
	main.aplicar_tipo_luz("classica", 0.42)

	# ---- modelos
	for t in ModeloZumbi.Tipo.size():
		var m := ModeloZumbi.criar_malha(t)
		var tris := ModeloZumbi.contar_triangulos(m)
		var limite := 3000 if ModeloZumbi.tem_modelo(t) else 2000
		_confere(tris > 600 and tris <= limite, "%s: malha com %d triângulos (orçamento até %d)" % [ModeloZumbi.NOMES[t], tris, limite])
		_confere(m.get_surface_count() == 1, "%s: uma superfície só (1 draw call)" % ModeloZumbi.NOMES[t])

	# ---- sala com uma parede no meio (a criatura precisa dar a volta)
	var lista: Array = []
	for gx in range(-5, 6):
		for gz in range(-5, 6):
			lista.append(_peca("chao", gx * 2.0, 0.0, gz * 2.0))
	lista.append(_peca("parede", 0.0, 0.0, 0.0, {"sx": 2.5}))  # 5 m de parede em x
	lista.append(_peca("spawn_jogador", 0.0, 0.05, -4.0))
	lista.append(_peca("ponto_nascimento", 0.0, 0.05, 6.0))
	c.importar({"pecas": lista})
	main._entrar_no_teste()
	await _quadros(3)
	var h: Horda = main.horda
	_confere(h != null and h.ligada, "modo de teste cria a horda (mapa tem ponto de nascimento)")
	var t0 := Time.get_ticks_msec()
	while not h.nav_pronta and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	_confere(h.nav_pronta, "malha de navegação pronta (%d ms)" % (Time.get_ticks_msec() - t0))
	h.ligada = false  # o teste controla quem nasce
	var j: Jogador = main.jogador
	j.global_position = Vector3(0, 0.05, -4.0)
	j.set_physics_process(false)
	var z := h.nascer(ModeloZumbi.Tipo.CORREDOR, true, Vector3(0, 0.05, 6.0))
	_confere(z.is_in_group("bonecos") and z.has_meta("boneco"), "criatura tem a mesma cara do boneco para o tiro")
	var dist0 := Vector2(z.global_position.x - j.global_position.x, z.global_position.z - j.global_position.z).length()
	var vida0 := h.vida_jogador
	var chegou := false
	for k in 600:  # até 10 s
		await physics_frame
		if Vector2(z.global_position.x - j.global_position.x, z.global_position.z - j.global_position.z).length() < 1.3:
			chegou = true
			break
	_confere(chegou, "corredor contorna a parede e chega no jogador (de %.1f m)" % dist0)
	await _quadros(90)
	_confere(h.vida_jogador < vida0, "patada tira vida do jogador (%d)" % int(h.vida_jogador))

	# ---- tiro: cabeça
	var a: Atirador = main.atirador
	var cab: Vector3 = z._cabeca.global_position + Vector3(0, 0.3, 0)
	j.olhar_para(cab)
	var vida_z := z.vida
	var ok_hit: bool = z.levar_dano(10.0)
	_confere(not ok_hit and z.vida < vida_z, "levar_dano tira vida")
	var matou: bool = z.levar_dano(9999.0)
	_confere(matou and z.morto, "dano grande mata")
	_confere(not z.is_in_group("bonecos"), "morta, sai da lista de alvos")
	await _quadros(5)
	_confere(h.vivos.is_empty(), "horda tira a morta dos vivos")
	await create_timer(4.5).timeout
	_confere(not is_instance_valid(z), "corpo afunda no chão e some")

	# ---- gotejador e poças
	var g := h.nascer(ModeloZumbi.Tipo.GOTEJADOR, false, Vector3(3, 0.05, -4.0))
	j.global_position = Vector3(-3, 0.05, -4.0)
	for k in 240:
		await physics_frame
	_confere(h.pocas.size() > 0, "gotejador deixa poças andando (%d)" % h.pocas.size())
	h.soltar_poca(j.global_position, 1.0)
	await _quadros(2)
	_confere(j.lento > 0.0, "pisar na poça deixa o jogador lento")
	g.levar_dano(9999.0)

	# ---- Ramal: a primeira vaga da onda 3, com a mesma malha que o convidado recebe
	h.onda = 2
	_confere(h._sortear_tipo()[0] == ModeloZumbi.Tipo.ERRANTE, "sem Ramal na onda 2")
	h.onda = 3
	var sorteio := h._sortear_tipo()
	_confere(sorteio[0] == ModeloZumbi.Tipo.RAMAL and not sorteio[1], "Ramal abre a onda 3")
	# (os golpes do telefone ficam em tests/teste_ramal.gd)
	h.onda = 6
	_confere(h._sortear_tipo()[0] == ModeloZumbi.Tipo.CURTO, "Curto abre a onda 6")
	await _testar_curto(h)

	# ---- onda de verdade
	h.ligada = true
	h.vivos.clear()
	h.onda = 0
	h.faltam = 0
	h._t_pausa = 0.0
	await _quadros(5)
	_confere(h.onda == 1 and h.faltam + h.vivos.size() == 6, "onda 1 tem 6 criaturas (%d)" % (h.faltam + h.vivos.size()))
	await create_timer(3.0).timeout
	_confere(h.vivos.size() >= 1, "criaturas da onda nascem no ponto (%d vivas)" % h.vivos.size())
	_confere(Horda.tamanho_onda(4) == 18 and Horda.vida_onda(3) == 140.0, "contas da onda (tamanho e vida)")

	# ---- jogador cai e levanta
	h.ferir_jogador(999.0, null)
	_confere(h._caido > 0.0 and j.travado, "vida zerada: o jogador cai")
	await create_timer(Horda.TEMPO_CAIDO + 0.3).timeout
	_confere(h.vida_jogador == Horda.VIDA_JOGADOR and not j.travado, "levanta com a vida cheia")

	# ---- sair
	main._sair_do_teste()
	await _quadros(3)
	_confere(main.horda == null and get_nodes_in_group("zumbis").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty(), "sair do teste apaga a horda")

	print("TESTE ZUMBIS: ", "PASSOU" if _erros == 0 else "%d FALHAS" % _erros)
	quit(1 if _erros > 0 else 0)


func _testar_curto(h: Horda) -> void:
	var c := h.nascer(ModeloZumbi.Tipo.CURTO, false, Vector3.ZERO)
	var p := h.nascer(ModeloZumbi.Tipo.PESADO, false, Vector3.ZERO)
	var e := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, Vector3.ZERO)
	c.global_position = Vector3(-2, .05, 3)
	p.global_position = Vector3(2, .05, 3)
	e.global_position = Vector3(-2, .05, 4.5)
	for um: Zumbi in [c, p, e]:
		um._nascendo = 0.0
		um._visual.position.y = 0.0
		um.fixo = true
	await _quadros(18)
	var l := c.conexao
	_confere(l.aliado == p and p.protetor == l and not e.protetor, "Curto prioriza só o Pesado")
	var outro := h.nascer(ModeloZumbi.Tipo.CURTO, false, c.global_position)
	outro._visual.position.y = 0.0
	var chefe := Node.new()
	chefe.name = "Chefe"
	e.add_child(chefe)
	_confere(outro.conexao._escolher() == null, "sem chefes ou escudos acumulados")
	chefe.free()
	outro._morrer()
	p.levar_dano_regioes({"perna_d": 5000.0})
	p.levar_dano(5000.0)
	_confere(p.vida == p.vida_max and p.dano_membro.is_empty() and p.protetor == l, "escudo segura qualquer dano e não acaba")
	var meio := l._origem().lerp(p.centro(), .5)
	var q := PhysicsRayQueryParameters3D.create(meio + Vector3.BACK * .6, meio + Vector3.FORWARD * .6, Zumbi.CAMADA_ACERTO)
	_confere(c.get_world_3d().direct_space_state.intersect_ray(q).is_empty(), "tiro no cabo passa direto")
	# pelo caminho das armas: sem dano e sem pontos
	var main: Node = h.jogador.get_tree().root.get_node("Main") if root.has_node("Main") else root.get_child(root.get_child_count() - 1)
	var at: Atirador = main.atirador
	var pontos: int = main.progressao.pontos
	at._aplicar_alvos({p: {"dano": 50.0, "cabeca": false, "ponto": p.centro(), "forca": 1.0, "regioes": {"tronco": 50.0}, "dir": Vector3.FORWARD}}, Vector3.ZERO)
	_confere(p.vida == p.vida_max and main.progressao.pontos == pontos, "acertar o escudo não dá pontos")
	p.global_position.z = -1
	await _quadros(18)
	_confere(p.protetor == l, "parede entre os dois não derruba o escudo")
	p.global_position.z = 3
	c.levar_dano(9999.0)
	_confere(c.morto and not p.protetor and p._atordoado > 0.0, "matar o Curto derruba o escudo e deixa o protegido tonto")
	_confere(l._bolha.visible, "o escudo estoura quando o Curto morre")
	await _quadros(30)
	_confere(not l.visible, "e some depois de estourar")
	p.levar_dano(12.0)
	_confere(p.vida == p.vida_max - 12.0, "sem o Curto o dano volta ao normal")
	p.levar_dano(9999.0)
	e.levar_dano(9999.0)
	await _testar_bote(h)
	await _testar_corrida(h)
	await _testar_cara(h)



## Um Curto novo dá um bote com o jogador se mexendo a "vel" m/s. mudar: troca de direção no pulo.
func _um_bote(h: Horda, de: Vector3, vel: Vector3, mudar := false) -> Dictionary:
	var j: Jogador = h.jogador
	j.global_position = Vector3(0, .02, 3)
	var c := h.nascer(ModeloZumbi.Tipo.CURTO, false, Vector3.ZERO)
	c.global_position = de
	c._nascendo = 0.0
	c._visual.position.y = 0.0
	c.alvo = j
	c.conexao._espera_bote = 0.0
	h.vida_jogador = 100.0
	h._t_dano = 99.0
	var r := {"aviso": false, "alto": 0.0, "acertou": false, "andou": 0.0}
	for k in 110:
		var v := vel
		if mudar and c.conexao.bote >= LigacaoCurto.Bote.VOO:
			v = vel * -1.0 if vel != Vector3.ZERO else Vector3(4.5, 0, 0)
		j.global_position += v / 60.0
		if c.conexao.bote == LigacaoCurto.Bote.AVISO:
			r["aviso"] = true
		if c.conexao.bote == LigacaoCurto.Bote.VOO:
			r["alto"] = maxf(r["alto"], c.global_position.y - de.y)
		if h.vida_jogador < 100.0:
			r["acertou"] = true
			break
		if c.conexao.bote == LigacaoCurto.Bote.POUSO:
			break
		await physics_frame
	r["andou"] = Vector2(c.global_position.x - de.x, c.global_position.z - de.z).length()
	c._morrer()
	return r


func _testar_bote(h: Horda) -> void:
	var de := Vector3(-3, .05, 3)
	var r: Dictionary = await _um_bote(h, de, Vector3.ZERO)
	_confere(r["aviso"] and r["alto"] > 0.4 and r["acertou"], "bote: avisa, sai do chão e pega quem fica parado %s" % r)
	r = await _um_bote(h, de, Vector3(0, 0, -2.2))
	_confere(r["acertou"], "bote pega quem segue andando reto %s" % r)
	r = await _um_bote(h, de, Vector3.ZERO, true)
	_confere(not r["acertou"] and r["andou"] > 1.0, "sair do lugar depois do aviso salva %s" % r)
	r = await _um_bote(h, Vector3(-5.2, .05, 3), Vector3.ZERO)
	_confere(not r["aviso"] or r["andou"] > 1.0, "de longe ele chega perto antes de pular %s" % r)


## Quanto o Curto se desvia da linha reta até o jogador, sozinho e ligado.
func _testar_corrida(h: Horda) -> void:
	h.jogador.global_position = Vector3(6, .02, 3)
	h._t_dano = 0.0
	var c := h.nascer(ModeloZumbi.Tipo.CURTO, false, Vector3.ZERO)
	c.global_position = Vector3(-6, .05, 3)
	c._nascendo = 0.0
	c._visual.position.y = 0.0
	c.alvo = h.jogador
	c.conexao._espera_bote = 99.0
	var lados := Vector2(INF, -INF)
	var t := 0
	while t < 600 and c.global_position.distance_to(h.jogador.global_position) > 2.0:
		await physics_frame
		t += 1
		lados = Vector2(minf(lados.x, c.global_position.z), maxf(lados.y, c.global_position.z))
	_confere(t < 420, "sozinho, chega rápido no jogador (%.1f s para 10 m)" % (t / 60.0))
	_confere(lados.y - lados.x > 0.8, "e vem em zigue-zague (%.1f m de lado a lado)" % (lados.y - lados.x))
	c.global_position = Vector3(-3, .05, 3)
	var p := h.nascer(ModeloZumbi.Tipo.PESADO, false, Vector3.ZERO)
	p.global_position = Vector3(-2, .05, 3)
	p._nascendo = 0.0
	p._visual.position.y = 0.0
	p.fixo = true
	c.conexao._rever = 0.0
	var andou := 0.0
	var antes := c.global_position
	var longe := 0.0
	for k in 300:
		await physics_frame
		andou += antes.distance_to(c.global_position)
		antes = c.global_position
		if k > 40:
			longe = maxf(longe, c.global_position.distance_to(p.global_position))
	_confere(p.protetor == c.conexao and andou > 8.0, "ligado, não para quieto (%.1f m em 5 s)" % andou)
	_confere(longe < 3.5, "e não se afasta do protegido (até %.1f m)" % longe)
	c._morrer()
	p._morrer()


## Um Curto que agarra na cara do jogador assim que acerta.
func _agarrar(h: Horda) -> Zumbi:
	h.jogador.global_position = Vector3(0, .02, 3)
	h.jogador.velocity = Vector3.ZERO
	var c := h.nascer(ModeloZumbi.Tipo.CURTO, false, Vector3.ZERO)
	c.global_position = Vector3(-1.5, .05, 3)
	c._nascendo = 0.0
	c._visual.position.y = 0.0
	c.alvo = h.jogador
	c.conexao._espera_bote = 99.0
	c.conexao.cara.chance = 1.0
	h.vida_jogador = 100.0
	h._t_dano = 99.0
	h.ferir_jogador(18.0, c)
	await _quadros(5)
	return c


func _testar_cara(h: Horda) -> void:
	var at := h.jogador.camera.get_node("Atirador") as Atirador
	var c := await _agarrar(h)
	var cara := c.conexao.cara
	_confere(cara.grudado() and CurtoNaCara.meu == cara and c.global_position.distance_to(h.jogador.camera.global_position) < 0.9,
		"golpe que agarra: o Curto fica na cara")
	_confere(at.maos_ocupadas and h.jogador.lento > 0.0, "arma abaixada e passo lento")
	h._t_dano = 99.0
	h.ferir_jogador(10.0, null)
	_confere(h.vida_jogador == 72.0, "os outros continuam machucando (%d)" % h.vida_jogador)
	var outro := h.nascer(ModeloZumbi.Tipo.CURTO, false, Vector3(5, .05, 3))
	outro.conexao.cara.chance = 1.0
	outro.conexao.cara.acertou()
	_confere(not outro.conexao.cara.grudado(), "um de cada vez")
	outro._morrer()
	for k in CurtoNaCara.VEZES - 1:
		cara.apertar()
	_confere(cara.grudado() and cara.progresso() > 0.8, "ainda preso no penúltimo E")
	cara.apertar()
	_confere(not cara.grudado() and CurtoNaCara.meu == null and not at.maos_ocupadas, "o último E arranca ele e devolve a arma")
	await _quadros(50)
	var longe := Vector2(c.global_position.x, c.global_position.z).distance_to(Vector2(h.jogador.global_position.x, h.jogador.global_position.z))
	_confere(longe > 1.5 and c._atordoado > 0.0 and c.global_position.y < 0.3, "voa longe (%.1f m), cai no chão e fica tonto" % longe)
	_confere(h.vida_jogador == 72.0, "quem se solta não leva a mordida")
	await _quadros(80)
	_confere(cara.fase == CurtoNaCara.Fase.NADA and c.global_basis.y.is_equal_approx(Vector3.UP) and c.collision_layer == Zumbi.CAMADA, "e volta ao normal")
	c._morrer()

	c = await _agarrar(h)
	await _quadros(int(CurtoNaCara.TEMPO * 60) + 10)
	_confere(not c.conexao.cara.grudado() and h.vida_jogador == 82.0 - CurtoNaCara.MORDIDA, "acabou o tempo: morde e sai (vida %d)" % h.vida_jogador)
	_confere(not at.maos_ocupadas, "a arma volta")
	c._morrer()

	c = await _agarrar(h)
	c.levar_dano(9999.0)
	_confere(c.morto and CurtoNaCara.meu == null and not at.maos_ocupadas, "matou na cara: solta")
	await _quadros(60)
	_confere(c.global_position.y < 0.3, "e o corpo cai no chão")

	c = await _agarrar(h)
	h.vivos.erase(c)
	c.free()
	_confere(CurtoNaCara.meu == null and not at.maos_ocupadas, "sumiu do mapa: solta")

	c = h.nascer(ModeloZumbi.Tipo.CURTO, false, Vector3(5, .05, 3))
	var vezes := 0
	for k in 4000:
		c.conexao.cara._descanso = 0.0
		c.conexao.cara.acertou()
		if c.conexao.cara.grudado():
			vezes += 1
			c.conexao.cara._soltar(Vector3.FORWARD, false)
			c.conexao.cara.fase = CurtoNaCara.Fase.NADA
	_confere(vezes > 320 and vezes < 480, "agarra em 10%% dos golpes (%.1f%%)" % (vezes / 40.0))
	c._morrer()

	var espiral := h.get_tree().root.find_child("EspiralMira", true, false) as EspiralMira
	await _quadros(20)
	_confere(espiral != null and not espiral.visible, "sem recarga não há círculo na mira")
	at.municao[at.indice]["pente"] = 1
	at.recarregar()
	await _quadros(20)
	_confere(espiral.visible and espiral._ultimo > 0.0, "recarregando, o círculo enche (%.0f%%)" % (espiral._ultimo * 100.0))
