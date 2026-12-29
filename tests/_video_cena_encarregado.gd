extends SceneTree
## Vídeo do QTE do Encarregado jogado sozinho: agarrão, cena final e o cartão no portão (não é teste).
## O quadro em que a parte boa começa sai no log como "INICIO n" (antes disso é a tela de carregamento):
## xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 --resolution 1280x720 \
##   --write-movie /tmp/v.avi -s tests/_video_cena_encarregado.gd
const FPS := 30
var qte: Qte


## Gravar é mais lento que jogar: o tempo do QTE, que é de verdade, passa a contar em quadros.
func _process(_d: float) -> bool:
	if is_instance_valid(qte):
		qte._ultimo_us = Time.get_ticks_usec() - 1000000 / FPS
	return false


func _s(seg: float) -> void:
	for k in int(seg * FPS): await process_frame


func _passo(ce: Chefes, nome: String) -> void:
	for k in 600:
		if is_instance_valid(ce.cena) and ce.cena.passo == nome and qte.em_andamento(): return
		await process_frame


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	for k in 5: await process_frame
	var m: Missao = main.missao
	var h: Horda = main.horda
	var j: Jogador = main.jogador
	qte = m._qte
	m.definir_energia(true)
	m._ir_para(5)
	h.ligada = true
	h.vida_jogador = 100.0
	h.esperando_inicio = false
	h.onda = 9
	j.global_position = Vector3(30, 0.1, 22)
	m._chamar_chefe("encarregado")
	await process_frame
	m._chefe._nascendo = 0.02
	for k in 3: await process_frame
	var ce: Chefes = m._chefe.get_node("Chefe")
	var z := m._chefe
	while is_instance_valid(main._tela_carregando) and main._tela_carregando.visible: await process_frame
	ce.set_process(false)
	z.fixo = true
	j.global_position = Vector3(52, 0.1, 17)
	await _s(3.0)  # o cartaz do nome sai
	z.global_position = Vector3(52, 0.05, 23)
	j.global_position = Vector3(54.5, 0.1, 19.5)
	j.olhar_para(Vector3(57, 1.4, 25))
	z.poses.usar("aviso")
	await _s(0.5)
	print("INICIO ", Engine.get_process_frames())
	await _s(0.6)
	j.dar_dash(Vector3(-0.6, 0, 1).normalized() * 8.0, 0.25)  # vinha correndo, olhando para o lado
	await _s(0.25)
	z.fixo = false
	ce.set_process(true)
	ce.golpe = "rugido"
	ce.t_golpe = 99.0
	ce._comecar_agarrao(j)
	await _s(0.9)
	while qte.em_andamento():
		qte.apertar(KEY_E)
		await _s(0.13)
	await _s(1.2)
	ce.fase_luta = 3
	ce._entrar_fase3()
	ce.golpe = ""
	z.vida = z.vida_max * 0.05
	j.olhar_para(z.global_position + Vector3.UP * 1.4)
	await _s(0.5)
	z.levar_dano(1e9)
	await _passo(ce, "sacar")
	await _s(1.0)
	qte.apertar(KEY_E)
	await _passo(ce, "desviar")
	await _s(0.75)
	qte.apertar(qte.teclas[0])
	await _passo(ce, "bater")
	await _s(0.7)
	qte.apertar(KEY_F)
	await _passo(ce, "atirar")
	await _s(1.0)
	qte.apertar(Qte.TIRO)
	for k in 600:
		if m.onda_cartao > 0 and not is_instance_valid(h.get_node_or_null("CenaEncarregado")): break
		await process_frame
	await _s(1.0)
	print("CORTE ", Engine.get_process_frames())
	j.global_position = Vector3(51.4, 0.1, 29.4)
	j.olhar_para(m.leitor.global_position + Vector3(0.7, 0, 0))
	await _s(1.6)
	h.onda = m.onda_cartao
	h.onda_mudou.emit(h.onda)
	await _s(1.6)
	main.cenas.tocar("terreo_5")
	await _s(2.0)
	for k in 6:  # passa as falas e olha o portão subir
		main.cenas.dialogo.avancar()
		await _s(0.7)
		if not j.travado: break
	j.olhar_para(Vector3(53.4, 1.5, 32))
	await _s(3.0)
	print("FIM ", Engine.get_process_frames())
	quit()
