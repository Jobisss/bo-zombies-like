extends SceneTree
## Lança-Chamas: jato, parede, queimadura, contágio, tanque, recarga, dragão e Sopro do Dragão.
## godot --headless --path . --fixed-fps 60 -s tests/teste_lanca_chamas.gd

const VIDA := 100000.0

var _erros := 0
var main: Node
var h: Horda
var a: Atirador
var j: Jogador
var i: int


func _confere(ok: bool, msg: String) -> void:
	print("  ok  " if ok else "  FALHOU  ", msg)
	if not ok:
		_erros += 1


func _quadros(n: int) -> void:
	for k in n:
		await physics_frame
	await process_frame


func _peca(id: String, x: float, z: float) -> Dictionary:
	return {"id": id, "x": x, "y": 0.0, "z": z, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0,
		"variante": 0, "cor": "", "textura": "", "rotulo": "", "preco": 0, "degraus": 12}


func _zumbi(pos: Vector3, vida := VIDA) -> Zumbi:
	var z := h.nascer(ModeloZumbi.Tipo.ERRANTE, false, pos, PI)
	z.global_position = pos
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z.vida = vida
	z.set_physics_process(false)
	return z


func _limpar() -> void:
	a.lanca.limpar()
	for z in h.vivos.duplicate():
		z.queue_free()
	h.vivos.clear()
	a.especiais.limpar()
	a.recarregando = false
	a.municao[i]["pente"] = int(a.arma()["pente"])
	await _quadros(3)


## Aperta o gatilho por este tempo, na cadência da arma.
func _soprar(segundos: float) -> void:
	for k in roundi(segundos * 10.0):
		a._cooldown = 0.0
		a._disparar()
		await _quadros(6)


func _feriu(z: Variant) -> float:
	return VIDA - z.vida if is_instance_valid(z) else 0.0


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
	j.olhar_para(Vector3(0, 1.2, -10))
	i = a.indice_de("lanca_chamas")
	a.possui[i] = true
	a.trocar_para(i)
	await _quadros(45)
	await _jato()
	await _contagio()
	await _tanque()
	await _dragao()
	for som in a._sons:
		som.stop()
	a.lanca.parar()
	var fim := Time.get_ticks_msec() + 160
	while Time.get_ticks_msec() < fim:
		await process_frame
	main.queue_free()
	await _quadros(3)
	print("ERROS: %d" % _erros)
	quit(1 if _erros else 0)


func _jato() -> void:
	_confere(a.lanca_na_mao() and a._lanca_mao is ModeloLancaChamas, "o extintor está na mão")
	await _limpar()
	var na_frente := _zumbi(Vector3(0, 0.05, -3))
	var atras := _zumbi(Vector3(0.3, 0.05, -5))
	var longe := _zumbi(Vector3(0, 0.05, -11))
	var ao_lado := _zumbi(Vector3(4, 0.05, -3))
	var nas_costas := _zumbi(Vector3(0, 0.05, 2.5))
	await _quadros(3)
	var pontos: int = main.progressao.pontos if "progressao" in main else 0
	await _soprar(0.6)
	_confere(_feriu(na_frente) > 0.0 and _feriu(atras) > 0.0, "o jato passa por quem está na frente e pega o de trás (%.0f e %.0f)" % [_feriu(na_frente), _feriu(atras)])
	_confere(_feriu(longe) == 0.0 and _feriu(ao_lado) == 0.0 and _feriu(nas_costas) == 0.0, "não alcança longe, ao lado nem atrás")
	_confere(na_frente.empurrao.length() < 0.1, "o fogo não dá tranco")
	_confere(a.lanca.soprando() and a.lanca._som.playing, "o ronco toca com o gatilho apertado")
	_confere(a.lanca.queimando(na_frente) and na_frente.tostado > 0.0, "quem é pego sai pegando fogo e chamuscado")
	await _quadros(30)
	_confere(not a.lanca.soprando() and not a.lanca._som.playing, "soltou o gatilho, o jato e o ronco param")
	var antes := _feriu(na_frente)
	await _quadros(60)
	_confere(_feriu(na_frente) > antes, "continua queimando depois (%.1f)" % (_feriu(na_frente) - antes))
	await _quadros(170)
	antes = _feriu(na_frente)
	_confere(not a.lanca.queimando(na_frente), "o fogo apaga depois de %s s" % LancaChamas.QUEIMA)
	await _quadros(60)
	_confere(_feriu(na_frente) == antes, "e para de ferir")
	_confere(not a.lanca.desenho().is_processing(), "sem fogo, o desenho para de gastar")

	await _limpar()
	var parede := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(6, 4, 0.2)
	parede.add_child(forma)
	parede.position = Vector3(0, 2, -2)
	main.add_child(parede)
	var protegido := _zumbi(Vector3(0, 0.05, -3))
	await _quadros(3)
	await _soprar(0.6)
	_confere(_feriu(protegido) == 0.0 and a.lanca.ate.z > -2.0, "a parede segura o fogo")
	parede.queue_free()


func _contagio() -> void:
	await _limpar()
	var primeiro := _zumbi(Vector3(0, 0.05, -4))
	var vizinho := _zumbi(Vector3(0.9, 0.05, -4))
	var terceiro := _zumbi(Vector3(1.8, 0.05, -4))
	await _quadros(3)
	a.lanca.acender(primeiro, 11.0, 0)
	await _quadros(50)
	_confere(a.lanca.queimando(vizinho), "o fogo passa para quem encosta")
	await _quadros(100)
	_confere(not a.lanca.queimando(terceiro) and _feriu(terceiro) == 0.0, "sem turbo, passa uma vez só")


func _tanque() -> void:
	await _limpar()
	var pente := a.pente()
	await _soprar(1.0)
	_confere(pente == 100 and a.pente() == 90, "um segundo gasta 10 do tanque (%d para %d)" % [pente, a.pente()])
	a.municao[i]["pente"] = 0
	a.recarregar()
	_confere(a.recarregando, "R troca o tanque")
	await _quadros(60)
	_confere(not a.lanca_na_mao() and not a.lanca.soprando(), "trocando o tanque não sai fogo")
	await _quadros(120)
	_confere(not a.recarregando and a.pente() == 100, "tanque cheio de novo")
	_confere((a._lanca_mao as ModeloLancaChamas)._tanque.position.length() < 0.001, "o tanque novo fica no lugar")
	await _soprar(0.2)
	a.trocar_para(a.indice_de("pistola"))
	await _quadros(20)
	_confere(not a.lanca.soprando() and not a.lanca._som.playing, "trocar de arma corta o fogo")
	a.trocar_para(i)
	await _quadros(45)


func _dragao() -> void:
	Turbo.subir(a.armas[i])
	Turbo.subir(a.armas[i])
	a.vestir_turbo()
	await _limpar()
	_confere(a._lanca_mao is ModeloLancaChamasTurbo, "2º turbo: vira o dragão")
	var morre := _zumbi(Vector3(0, 0.05, -4), 5.0)
	var perto := _zumbi(Vector3(1.7, 0.05, -4))
	var longe := _zumbi(Vector3(5, 0.05, -4))
	await _quadros(3)
	a.lanca.acender(morre, 20.0, 0)
	await _quadros(50)
	_confere(_feriu(perto) >= 20.0 * LancaChamas.ESTOURO_DANO - 0.1 and _feriu(longe) == 0.0, "quem morre em chamas explode em quem está perto (%.0f)" % _feriu(perto))
	_confere(a.lanca._chao.size() == 1, "e deixa fogo no chão")
	var pisa := _zumbi(Vector3(0, 0.05, -4))
	await _quadros(25)
	_confere(a.lanca.queimando(pisa), "quem pisa no fogo acende")
	await _quadros(200)
	_confere(a.lanca._chao.is_empty(), "o fogo do chão apaga")

	await _limpar()
	var fila := []
	for k in 24:
		fila.append(_zumbi(Vector3(-2.3 + 0.9 * (k % 6), 0.05, -3.0 - 0.9 * (k / 6)), 110.0))
	await _quadros(3)
	a.lanca.acender(fila[0], 20.0, 0)
	await _quadros(420)
	var sobrou := fila.filter(func(z: Variant) -> bool: return is_instance_valid(z) and not z.morto).size()
	_confere(sobrou == 0, "a corrente corre pela horda e acaba (%d sobraram)" % sobrou)
	_confere(a.lanca._queimando.is_empty() and a.lanca._chao.size() <= LancaChamas.MAX_CHAO, "e não deixa sujeira na memória")

	await _limpar()
	var alvo := _zumbi(Vector3(0, 0.05, -11.5))
	var chefe := _zumbi(Vector3(0.6, 0.05, -5), VIDA)
	var marca := Node.new()
	marca.name = "Chefe"
	chefe.add_child(marca)
	await _quadros(3)
	await _soprar(0.4)
	_confere(_feriu(alvo) == 0.0, "sem o G não chega a 11,5 m")
	var pente := a.pente()
	_confere(a.especiais.usar(), "G: Sopro do Dragão")
	await _soprar(1.0)
	_confere(_feriu(alvo) > 0.0, "com o G o fogo vai mais longe (%.0f)" % _feriu(alvo))
	_confere(a.pente() >= pente, "e não gasta o tanque")
	_confere(chefe.empurrao.length() < 0.1, "não empurra chefe")
	_confere((a._lanca_mao as ModeloLancaChamasTurbo)._azul > 0.9, "o dragão fica azul")
	await _quadros(330)
	_confere(not a.especiais.ativo("lanca_chamas") and (a._lanca_mao as ModeloLancaChamasTurbo)._azul == 0.0, "e volta ao normal no fim")
	await _limpar()
