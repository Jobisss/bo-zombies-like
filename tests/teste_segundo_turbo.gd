extends SceneTree
## 2º turbo, ataque especial de cada arma, limite de 5 armas e cone da EscoPTa.
## godot --headless --path . --fixed-fps 60 -s tests/teste_segundo_turbo.gd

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


var main: Node
var h: Horda
var a: Atirador
var j: Jogador


func _zumbi(pos: Vector3, vida := 100000.0) -> Zumbi:
	var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, pos, PI)
	z.global_position = pos
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z.vida = vida
	z.set_physics_process(false)
	return z


func _limpar() -> void:
	for z in h.vivos.duplicate():
		z.queue_free()
	h.vivos.clear()
	a.especiais.limpar()
	a.limpar_carimbos()
	await _quadros(3)


func _tecla_g() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_G
	ev.pressed = true
	root.push_input(ev)


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var pecas := [_peca("spawn_jogador", 0, 0), _peca("ponto_nascimento", 8, 8)]
	for x in range(-7, 8):
		for z in range(-11, 6):
			pecas.append(_peca("chao", x * 2.0, z * 2.0))
	main.construtor.importar({"pecas": pecas})
	main._entrar_no_teste()
	await _quadros(6)
	h = main.horda
	h.ligada = false
	h.vida_jogador = 1e9
	a = main.atirador
	j = main.jogador
	j.set_physics_process(false)
	j.global_position = Vector3(0, 0.05, 0)
	j.olhar_para(Vector3(0, 1.4, -10))
	await _turbos()
	await _loja()
	await _especiais()
	await _limite()
	await _cone()
	for som in a._sons:
		som.stop()
	var fim := Time.get_ticks_msec() + 160
	while Time.get_ticks_msec() < fim:
		await process_frame
	main.queue_free()
	await _quadros(3)
	print("ERROS: %d" % _erros)
	quit(1 if _erros else 0)


func _turbos() -> void:
	for arma: Dictionary in a.armas:
		var b := arma.duplicate()
		var id: String = b["id"]
		_confere(Turbo.MELHORIAS.has(id) and EspeciaisArmas.FICHAS.has(id), "%s tem melhoria própria e especial" % id)
		Turbo.subir(b)
		var um := b.duplicate()
		_confere(is_equal_approx(b["dano"], arma["dano"] * 2.0) and not a.especiais.tem(b), "%s: 1º turbo dobra o dano, sem especial" % id)
		_confere(Turbo.subir(b) and is_equal_approx(b["dano"], arma["dano"] * 4.0) and a.especiais.tem(b)
			and b["nome"] == arma["nome"] + " Turbo 2" and not Turbo.subir(b), "%s: 2º dobra de novo e para por aí" % id)
		var muda := false
		for k in b:
			if k not in ["dano", "dano_carregado", "nome", "turbo", "turbinada", "sem_turbo", "pente", "reserva"] and b[k] != um[k]:
				muda = true
		_confere(muda, "%s: o 2º turbo muda mais que o dano" % id)
	var g: Dictionary = a.armas[a.indice_de("grampeador")].duplicate()
	var tempos := [g["prende"]]
	for i in 2:
		Turbo.subir(g)
		tempos.append(g["prende"])
	_confere(is_equal_approx(tempos[0], 1.5) and is_equal_approx(tempos[1], 3.0) and is_equal_approx(tempos[2], 4.5), "grampeador prende %s s" % [tempos])


func _loja() -> void:
	var pk: Perks = main.find_children("*", "Perks", true, false)[0]
	a.trocar_para(a.indice_de("pistola"))
	_confere(pk._preco_de({"tipo": "pap", "preco": 5000}) == 5000, "1º turbo custa o preço da máquina")
	pk.turbinar()
	_confere(pk._preco_de({"tipo": "pap", "preco": 5000}) == 20000 and pk._preco_de({"tipo": "cafe", "preco": 2500}) == 2500, "2º turbo custa 20000; o resto não muda")
	pk.turbinar()
	_confere(not pk.turbinar(), "não passa do 2º")


func _especiais() -> void:
	for i in a.armas.size():
		a.possui[i] = true
		while Turbo.subir(a.armas[i]):
			pass
		a.municao[i] = {"pente": int(a.armas[i]["pente"]), "reserva": int(a.armas[i]["reserva"])}
	# sem ninguém: os que precisam de alvo não gastam a espera
	a.trocar_para(a.indice_de("pistola"))
	await _quadros(40)
	_tecla_g()
	_confere(not a.especiais.esperas.has("pistola"), "sem alvo, a espera não é gasta")
	for i in a.armas.size():
		var id: String = a.armas[i]["id"]
		await _limpar()
		a.trocar_para(i)
		await _quadros(45)
		var lista := [_zumbi(Vector3(-0.6, 0.05, -3.2)), _zumbi(Vector3(0.7, 0.05, -4.2)), _zumbi(Vector3(0, 0.05, -5.6))]
		var chefe := _zumbi(Vector3(1.6, 0.05, -4.6))
		var no := Node.new()
		no.name = "Chefe"
		chefe.add_child(no)
		await _quadros(3)
		_tecla_g()
		var gastou: bool = a.especiais.esperas.has(id)
		var maior := [0.0, 0.0]
		var pente := a.pente()
		if id == "lutogun":
			lista[0].vida = 1.0
			a._cooldown = 0.0
			j.olhar_para(lista[0].centro())
			a._disparar()
		elif id == "smg":
			a._cooldown = 0.0
			j.olhar_para(lista[0].centro())
			a._disparar()
			_confere(a.pente() == pente, "Flood não gasta bala")
		for q in 160:
			for z in [lista[1], chefe]:
				var k := int(z == chefe)
				maior[k] = maxf(maior[k], maxf(z._atordoado, z.grampeado))
			await physics_frame
		j.olhar_para(Vector3(0, 1.4, -10))
		var feridos := 0
		for z in lista:
			if not is_instance_valid(z) or z.vida < 100000.0:
				feridos += 1
		var dano: float = 100000.0 - (lista[1].vida if is_instance_valid(lista[1]) else 0.0)
		var no_chefe: float = 100000.0 - chefe.vida
		_confere(gastou and feridos >= (1 if id == "smg" else 3), "%s: %s feriu %d de 3 (dano %.0f, chefe %.0f, preso %.1f s)" % [id, a.especiais.ficha(id)["nome"], feridos, dano, no_chefe, maior[0]])
		if id in ["grampeador", "latencia_zero", "chicote_rede"]:
			_confere(maior[0] > 2.0 and maior[1] <= 0.6, "%s: segura a criatura e não segura o chefe (%.1f s)" % [id, maior[1]])
		_tecla_g()
		_confere(float(a.especiais.esperas[id]) < float(a.especiais.ficha(id)["espera"]) - 1.0, "%s: não repete antes da espera" % id)
	await _limpar()
	a.trocar_para(a.indice_de("lutogun"))
	await _quadros(45)
	a.especiais.esperas.clear()
	a.especiais.usar()
	h.caiu.emit()
	_confere(not a.especiais.ativo("lutogun"), "cair encerra o especial")


func _limite() -> void:
	a.comecar_sobrevivencia()
	var ids := ["smg", "lutogun", "escopta", "katana"]
	for id in ids:
		a.dar_arma(a.indice_de(id))
	_confere(a.donas().size() == 5, "cabem 5 armas com a pistola")
	var gramp := a.indice_de("grampeador")
	_confere(a.arma_que_sai(gramp) == a.indice_de("katana") and "no lugar de" in a.texto_da_troca(gramp), "a 6ª avisa que troca a da mão:" + a.texto_da_troca(gramp))
	a.dar_arma(gramp)
	_confere(a.donas().size() == 5 and not a.possui[a.indice_de("katana")] and a.possui[gramp], "a da mão saiu e entrou a nova")
	a.trocar_para(a.indice_de("pistola"))
	a.dar_arma(a.indice_de("pingpong"))
	_confere(a.donas().size() == 5 and a.possui[a.indice_de("pistola")] and not a.possui[gramp], "com a pistola na mão sai a última usada; a pistola fica")
	a.dar_drone()
	_confere(a.donas().size() == 5 and a.tem_drone, "o drone não ocupa lugar")


func _cone() -> void:
	var esc := a.indice_de("escopta")
	a.armas[esc] = (a.armas[esc]["sem_turbo"] as Dictionary).duplicate() if a.armas[esc].has("sem_turbo") else a.armas[esc]
	a.possui[esc] = true
	a.trocar_para(esc)
	for dist in [2.0, 4.0, 7.0, 12.0]:
		await _limpar()
		var linha: Array = []
		for k in range(-3, 4):
			linha.append(_zumbi(Vector3(k * 0.75, 0.05, -dist)))
		await _quadros(30)
		var no_meio := 0.0
		var pegos := 0
		for t in 20:
			for z in linha:
				z.vida = 100000.0
			a._cooldown = 0.0
			a.bloom = 0.0
			a.recarregando = false
			j.recuo = Vector2.ZERO
			j.olhar_para(Vector3(0, 1.2, -dist))
			await _quadros(1)
			a.municao[esc]["pente"] = 2
			a._disparar()
			no_meio += (100000.0 - linha[3].vida) / 20.0
			for z in linha:
				pegos += int(z.vida < 100000.0)
			await _quadros(2)
		var bom := no_meio > 400.0 if dist < 3.0 else pegos / 20.0 >= 2.0
		_confere(bom, "EscoPTa a %d m: dano no do meio %.0f, criaturas atingidas por tiro %.1f" % [dist, no_meio, pegos / 20.0])
