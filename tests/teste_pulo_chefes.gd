extends SceneTree
## Dá para pular cada golpe de chão dos chefes? Usa o jogador e as teclas de verdade: repete o golpe
## apertando ESPAÇO em cada instante e mede a janela (ms) em que o pulo salva, parado, andando e correndo.
## godot --headless --fixed-fps 60 --path . -s tests/teste_pulo_chefes.gd [-- pulso|cabos|pisao]
## Mínimo aceito: 250 ms (reação de gente, com o golpe já à vista).
const MINIMO := 250.0
const PASSO := 3  # quadros entre um aperto e o próximo
var _falhas := 0
var _ok := 0
var h: Horda
var j: Jogador
var segundo := 0  # quadros até o 2º aperto (pulso duplo); 0 = um pulo só
var limite := func() -> bool: return false


func _tecla(k: int, aperta: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k as Key
	e.keycode = k as Key
	e.pressed = aperta
	Input.parse_input_event(e)


## Uma tentativa. pulo = quadro em que aperta (-1 = não pula). true = levou o golpe.
func _tentar(comecar: Callable, segurar: Callable, onde: Vector3, frente: Vector3, vel: String, quadros: int, pulo: int) -> bool:
	j.global_position = onde
	j.velocity = Vector3.ZERO
	j.rotation = Vector3(0, atan2(-frente.x, -frente.z), 0)
	for k in 6:
		segurar.call()
		await physics_frame
	h.vida_jogador = 100.0
	h._t_dano = 99.0
	comecar.call()
	if vel != "parado":
		_tecla(KEY_W, true)
		_tecla(KEY_SHIFT, vel == "correndo")
	var levou := false
	for k in quadros:
		if k == pulo: _tecla(KEY_SPACE, true)
		if k == pulo + 3: _tecla(KEY_SPACE, false)
		if segundo > 0 and pulo >= 0:
			if k == pulo + segundo: _tecla(KEY_SPACE, true)
			if k == pulo + segundo + 3: _tecla(KEY_SPACE, false)
		segurar.call()
		if limite.call():  # chegou no pedestal: para (ficar em cima dá choque, que não se pula)
			_tecla(KEY_W, false)
		await physics_frame
		if h.vida_jogador < 99.0:
			levou = true
			break
	for t in [KEY_W, KEY_SHIFT, KEY_SPACE]:
		_tecla(t, false)
	await physics_frame
	return levou


func _medir(nome: String, comecar: Callable, segurar: Callable, onde: Vector3, frente: Vector3, vel: String, quadros: int) -> void:
	if not await _tentar(comecar, segurar, onde, frente, vel, quadros, -1):
		print("  --  ", nome, ": não alcança, nem precisa pular")
		return
	var salvos := 0
	for f in range(0, quadros, PASSO):
		if not await _tentar(comecar, segurar, onde, frente, vel, quadros, f):
			salvos += 1
	var ms := salvos * PASSO * 1000.0 / 60.0
	if ms >= MINIMO: _ok += 1
	else: _falhas += 1
	print("  %s  %s: janela de %d ms" % ["ok" if ms >= MINIMO else "FALHOU", nome, ms])


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	for k in 10: await physics_frame
	var m: Missao = main.missao
	h = main.horda
	j = main.jogador
	m.set_process(false)
	h.ligada = false
	h.onda = 13
	for p in main.progressao.portas:
		if not p["aberta"]: main.progressao._abrir(p)
	var fora := Vector3(0, 0, -1)
	var modos := [["parado", fora, "parado"], ["andando para longe", fora, "andando"], ["correndo para longe", fora, "correndo"],
		["correndo para perto", -fora, "correndo"]]

	if a.is_empty() or a.has("pulso") or a.has("cabos"):
		j.global_position = Vector3(76, 0.1, 18)
		m._nascer_chefe("no_fantasma")
		var z := m._chefe
		z._nascendo = 0.0
		var ce: Chefes = z.get_node("Chefe")
		var l := ce.luta
		ce.acordado = true
		var segurar := func() -> void: ce._espera = 99.0
		for k in 30:
			segurar.call()
			await physics_frame
		limite = func() -> bool: return l._dist(j) < 2.4
		if a.is_empty() or a.has("pulso"):
			for r in [3.5, 6.0, 10.0]:
				for md in modos:
					await _medir("pulso a %.1f m, %s" % [r, md[0]], func() -> void:
						l.limpar_golpes()
						l._soltar_anel(LutaNoFantasma.PULSO_AVISO), segurar, Vector3(76, 0.1, 27 - r), md[1], md[2], 134)
			segundo = 41
			for r in [3.5, 6.0, 10.0]:
				await _medir("pulso duplo a %.1f m, parado, 2 pulos" % r, func() -> void:
					l.limpar_golpes()
					l._soltar_anel(LutaNoFantasma.PULSO_AVISO)
					l._soltar_anel(LutaNoFantasma.PULSO_AVISO + LutaNoFantasma.PULSO_SEGUNDO), segurar, Vector3(76, 0.1, 27 - r), fora, "parado", 174)
			segundo = 0
		if a.is_empty() or a.has("cabos"):
			for fase in [2, 3]:
				ce.fase_luta = fase
				l.preparar_fase(fase)
				m.escudo_acabou()
				z.vida = z.vida_max * (0.6 if fase == 2 else 0.3)
				for r in [2.6, 5.0, 10.0]:
					# ângulo até o cabo: dá tempo de ver chegando, e a tentativa acaba antes do cabo seguinte
					var ang: float = {2.6: 1.2, 5.0: 0.8, 10.0: 0.5}[r]
					for md in [["parado", fora, "parado"], ["correndo contra o cabo", Vector3(1, 0, 0), "correndo"]]:
						await _medir("cabo fase %d a %.1f m, %s" % [fase, r, md[0]], func() -> void:
							l.limpar_golpes()
							l._soltar_cabos()
							l._cabos_lado = 1.0
							l._cabos_ang = PI * 0.5 - (0.4 if md[2] == "parado" else ang)
							l._cabos_t = LutaNoFantasma.CABO_AVISO, segurar, Vector3(76, 0.1, 27 - r), md[1], md[2], 95 if md[2] == "parado" else 58)
		h.vivos.erase(z)
		z.queue_free()

	limite = func() -> bool: return false
	if a.is_empty() or a.has("pisao"):
		var z2 := h.nascer(ModeloZumbi.Tipo.PESADO, false, Vector3(52, 0, 28), 0.0)
		z2.vida_max *= 24.0
		var c2 := Chefes.vestir(z2, "encarregado", h)
		c2._entrar_fase3()
		z2.vida = z2.vida_max * 0.3
		z2._nascendo = 0.0
		z2.fixo = true
		var segurar2 := func() -> void:
			c2._t_palete = 99.0
			c2._t_ajudante = 99.0
			c2._espera = 99.0
			z2._espera_ataque = 9.0
		for k in 30:
			segurar2.call()
			await physics_frame
		for r in [2.5, 5.0]:
			for md in modos:
				await _medir("pisão a %.1f m, %s" % [r, md[0]], func() -> void:
					c2.golpe = "pisao_aviso"
					c2.t_golpe = Chefes.PISAO_AVISO
					c2._acertou = false, segurar2, z2.global_position + Vector3(0, 0.05, -r), md[1], md[2], 92)
	print("teste_pulo_chefes: %d ok, %d falhas" % [_ok, _falhas])
	print("PASSOU" if _falhas == 0 else "FALHOU")
	quit(1 if _falhas > 0 else 0)
