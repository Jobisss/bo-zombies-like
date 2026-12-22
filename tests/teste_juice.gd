extends SceneTree
## godot --headless --path . -s tests/teste_juice.gd
## Sem --headless, acrescentar -- --fotos para capturar a interface em .godot/juice.
var falhas := 0
var total := 0
var main: Node
var fotos := false


func conferir(ok: bool, descricao: String) -> void:
	total += 1
	if not ok:
		falhas += 1
	print("OK " if ok else "FALHOU ", descricao)


func foto(nome: String) -> void:
	if fotos:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/juice/%s.png" % nome)


func tecla(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await process_frame


func mirar(item: Dictionary) -> void:
	var j: Jogador = main.jogador
	j.global_position = item.no.global_position + item.no.global_basis.z * 1.35 + Vector3.UP * 0.05
	j.olhar_para(item.centro)
	for k in 4:
		await process_frame
	conferir(main.loja._perto == item, "mira reconhece %s em %s" % [item.servico, item.centro])


func _initialize() -> void:
	fotos = "--fotos" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if fotos:
		DirAccess.make_dir_recursive_absolute("res://.godot/juice")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main._entrar_no_teste()
	var ce: Cenas = main.cenas
	var d: Dialogo = ce.dialogo
	for k in 4:
		await process_frame
	if d.ativo:
		d.acabou.emit("")
	ce.tocar("fabiano", false, true)
	for k in 60:
		if d._tem_opcoes() and d._texto_completo():
			break
		d.avancar()
	for k in 3:
		await process_frame
	conferir(d._opcoes.get_child_count() == 3, "Fabiano oferece o resgate como terceira opção")
	conferir(d._opcoes.position.y + d._opcoes.size.y <= d._caixa.size.y, "opções cabem na caixa")
	await foto("escolha")
	await tecla(KEY_3)
	conferir(ce.atual == "fabiano_sos", "tecla 3 inicia a rota do SOS")
	for k in 20:
		if not d.ativo:
			break
		d.avancar()
	await create_timer(1.85).timeout
	conferir(main.missao != null and main.missao.ativa and main.horda.esperando_inicio, "transição até a missão sem disparar a onda antes do SOS")
	if not main.missao:
		quit(1)
		return
	var h: Horda = main.horda
	var j: Jogador = main.jogador
	var loja: Loja = main.loja
	var u := loja.utilitarios
	var tiro: HudTiro = main._hud_tiro
	var at: Atirador = main.atirador
	j.set_physics_process(false)
	await create_timer(1.7).timeout
	conferir(u.alvos.size() == 7, "sete aparelhos fixos no térreo")
	var impressora := {}
	var som := {}
	var bebida := {}
	for item in u.alvos:
		await mirar(item)
		match item.servico:
			"ordem": impressora = item
			"bebida": bebida = item
			"som": som = item
	await mirar(bebida)
	conferir(not loja.usar(bebida) and bebida.t == 0.0, "vida cheia não gasta bebida")
	h.vida_jogador = 91.0
	await tecla(KEY_E)
	conferir(h.vida_jogador == 100.0 and bebida.t > 59.0, "E cura sem ultrapassar a vida máxima")
	h.vida_jogador = 50
	conferir(not loja.usar(bebida), "não reutiliza durante a recarga")
	u._process(61.0)
	conferir(loja.usar(bebida) and h.vida_jogador == 75.0, "bebida volta e recupera 25")
	loja._t_recado = 0.01
	await mirar(impressora)
	j.global_position += Vector3.BACK * 2.5
	j.olhar_para(impressora.centro)
	for k in 3: await process_frame
	conferir(u._dica.visible and loja._perto.is_empty(), "indicação à distância sem permitir uso remoto")
	await foto("dica")
	await mirar(impressora)
	await foto("impressora")
	await tecla(KEY_E)
	u._process(10.0)
	conferir(u._tempo == u.PRAZO and u._placar.visible, "ordem espera pelo primeiro abate")
	at.acertou.emit("morte", 100)
	at.acertou.emit("corpo", 20)
	conferir(tiro._marca_grande and u._abates == 1, "acerto secundário não apaga abate nem conta duas vezes")
	h.pausar(true)
	u._process(2.0)
	conferir(u._tempo == u.PRAZO, "pausa da história congela o desafio")
	h.pausar(false)
	var saldo: int = main.progressao.pontos
	j.global_position = Vector3(18.6, 0.05, 30.0)
	j.olhar_para(Vector3(18.6, 1.1, 23))
	loja._t_recado = 0.01
	var inimigo := h.nascer(0, false, Vector3(18.6, 0.0, 26.4))
	inimigo.global_position = Vector3(18.6, 0.0, 26.4)
	inimigo.rotation.y = PI
	inimigo.set_physics_process(false)
	await create_timer(1.12).timeout
	var fonte := Node3D.new()
	main.add_child(fonte)
	fonte.global_position = j.global_position + Vector3.RIGHT
	j.rotation.y = 0.0
	h.ferir_jogador(10.0, fonte)
	var vida: HudVida = h._hud_vida
	conferir(is_zero_approx(vida._angulo_ataque()), "ataque à direita")
	fonte.global_position = j.global_position - Vector3.RIGHT
	h.ferir_jogador(10.0, fonte)
	conferir(is_zero_approx(vida._angulo_ataque()), "golpe bloqueado pela graça não muda o alerta")
	j.rotation.y = PI * 0.5
	conferir(is_equal_approx(vida._angulo_ataque(), PI * 0.5), "ao girar, a direção passa para trás")
	j.rotation.y = 0.0
	fonte.queue_free()
	at.acertou.emit("morte", 100)
	conferir(tiro._sequencia == 2, "sequência de abates")
	await process_frame
	await foto("combate")
	var por_abate: int = main.progressao.pontos - saldo
	for i in 4:
		at.acertou.emit("morte", 100)
	conferir(main.progressao.pontos == saldo + por_abate * 5 + u.PREMIO, "paga bônus uma única vez")
	tiro._process(3.0)
	conferir(tiro._sequencia == 0, "sequência expira")
	u._process(80.0)
	loja.usar(impressora)
	at.acertou.emit("morte", 100)
	saldo = main.progressao.pontos
	u._process(26.0)
	conferir(u._tempo == 0 and main.progressao.pontos == saldo, "prazo esgotado não paga")
	var atingidos := {}
	var ponto := inimigo.centro()
	var origem := j.camera.global_position
	at._raio(origem, (ponto - origem).normalized(), 8.0, 500.0, 0, atingidos, true)
	at._aplicar_alvos(atingidos, origem)
	conferir(inimigo.morto and tiro._marca_grande, "tiro com colisão real confirma o abate na mira")
	await create_timer(0.9).timeout
	await mirar(som)
	conferir(not loja.usar(som) and som.t == 0.0, "pulso vazio não gasta a carga")
	var z := h.nascer(0, false, som.centro + Vector3(0.6, 0, 1.1))
	z.global_position = som.no.global_position + Vector3(0.6, 0.05, 1.1)
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z._ataque = 0.36
	var fora := h.nascer(0, false, som.centro + Vector3(0, 0, 7))
	fora._nascendo = 0.0
	var parede := h.nascer(0, false, som.centro - Vector3(0, 0, 2))
	parede._nascendo = 0.0
	conferir(loja.usar(som) and z._atordoado > 0.0 and z._ataque < 0.0, "som interrompe patada")
	conferir(fora._atordoado == 0 and parede._atordoado == 0, "limite de alcance e parede barram o pulso")
	conferir(not loja.usar(som), "som respeita tempo de recarga")
	await create_timer(0.1).timeout
	await foto("pulso")
	await create_timer(1.4).timeout
	conferir(z._atordoado <= 0.0, "criatura recupera o movimento")
	var pesado := h.nascer(ModeloZumbi.Tipo.PESADO, false, Vector3(18, 0, 25))
	pesado._nascendo = 0.0
	conferir(pesado.pulso_sonoro(som.centro) and is_equal_approx(pesado._atordoado, 0.65), "Pesado resiste à metade do atordoamento")
	var chefe := Node.new()
	chefe.name = "Chefe"
	pesado.add_child(chefe)
	conferir(not pesado.pulso_sonoro(som.centro), "pulso não interrompe chefes")
	h._t_dano = 9.0
	h.ferir_jogador(5.0, null)
	conferir(vida._alerta == 0.0, "dano sem origem não inventa direção")
	u._process(80.0)
	loja.usar(impressora)
	h._t_dano = 9.0
	h.ferir_jogador(999, null)
	conferir(not u._placar.visible and u._tempo == 0.0, "queda cancela ordem pendente")
	var objetos := 0
	for o in main.interativos._objetos:
		if main.construtor.pecas[o.i].id in ["caneca_salao","revista_salao","bloco_salao","bandeja_papel_salao","caixa_suprimentos_salao","modem_salao","modem_lilas_salao"]:
			main.interativos.levar_tiro(o.corpo, o.corpo.global_position, Vector3.RIGHT, 40)
			if o.acordado and not o.corpo.freeze:
				objetos += 1
	conferir(objetos == 10, "dez objetos de escritório reagem ao tiro (%d)" % objetos)
	main._sair_do_teste()
	await process_frame
	await process_frame
	conferir(not main.get_node("Hud").has_node("HoraExtra") and tiro._sequencia == 0, "sair limpa desafio e sequência")
	print("JUICE: %d verificações, %d falhas" % [total, falhas])
	quit(1 if falhas else 0)
