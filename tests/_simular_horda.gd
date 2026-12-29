extends SceneTree
## Quanto o jogador aguenta numa sala de 20 m com uma horda misturada, e quem tira a vida (não é teste).
## Ele corre, foge de quem está perto e mata a criatura mais próxima a cada MATA s; nasce outra igual.
##   godot --headless --path . --fixed-fps 60 -s tests/_simular_horda.gd -- [gotejadores] [vezes]
## A horda é a de uma onda 14: Errantes, Corredores, Pesados, um Ramal e um Curto, mais os Gotejadores.
const MATA := 1.2
const SALA := 10.0

var h: Horda
var j: Jogador


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var quantos := int(a[0]) if a.size() > 0 else 6
	var vezes := int(a[1]) if a.size() > 1 else 6
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var lista: Array = [["spawn_jogador", 0.0, 0.0], ["ponto_nascimento", 0.0, 8.0]]
	for gx in range(-14, 15):
		for gz in range(-14, 15):
			lista.append(["chao", gx * 2.0, gz * 2.0])
	main.construtor.importar({"pecas": lista.map(func(p: Array) -> Dictionary: return {"id": p[0], "x": p[1], "y": 0.0,
		"z": p[2], "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0, "variante": 0, "cor": "", "textura": "",
		"rotulo": "", "preco": 0, "degraus": 12})})
	main._entrar_no_teste()
	for k in 3:
		await physics_frame
	h = main.horda
	j = main.jogador
	while not h.nav_pronta:
		await physics_frame
	h.ligada = false
	j.set_physics_process(false)
	var T := ModeloZumbi.Tipo
	var outros: Array = [[T.ERRANTE, false], [T.ERRANTE, true], [T.ERRANTE, false], [T.ERRANTE, true], [T.ERRANTE, false],
		[T.ERRANTE, true], [T.CORREDOR, true], [T.CORREDOR, true], [T.PESADO, false], [T.PESADO, false], [T.RAMAL, false], [T.CURTO, false]]
	var total := 0.0
	var lento_total := 0.0
	var por: Dictionary = {}
	var ataques := 0
	var grupos: Dictionary = {}  # Gotejador -> quantos ataques já fez
	for vez in vezes:
		seed(100 + vez)
		for v in h.vivos:
			v.queue_free()
		h.vivos.clear()
		h.pocas.clear()
		j.global_position = Vector3(0, 0.05, 0)
		h._caido = 0.0
		j.travado = false
		h.vida_jogador = 100.0
		h._t_dano = 99.0
		h.set("_t_gosma", 0.0)
		j.lento = 0.0
		var todos: Array = outros.duplicate()
		for k in quantos:
			todos.append([T.GOTEJADOR, false])
		todos.shuffle()
		for k in todos.size():
			var z := h.nascer(todos[k][0], todos[k][1], Vector3(0, 0.05, randf_range(12, 18)).rotated(Vector3.UP, TAU * k / todos.size()))
			z._nascendo = 0.0
		var t := 0.0
		var vida := 100.0
		var dir := Vector3.FORWARD
		var t_mata := MATA
		while t < 90.0 and h.vida_jogador > 0.0:
			await physics_frame
			t += 1.0 / 60.0
			if h.vida_jogador < vida - 0.5:
				var tirou := roundi(vida - h.vida_jogador)
				por[tirou] = int(por.get(tirou, 0)) + 1
			vida = h.vida_jogador
			for z in h.vivos:
				if z.gosma:
					ataques += z.gosma._grupo - int(grupos.get(z, 0))
					grupos[z] = z.gosma._grupo
			lento_total += 1.0 / 60.0 if j.lento > 0.0 else 0.0
			j.lento = maxf(j.lento - 1.0 / 60.0, 0.0)
			t_mata -= 1.0 / 60.0
			if t_mata <= 0.0:
				t_mata = MATA
				var perto: Zumbi = null
				for z in h.vivos:
					if not perto or z.global_position.distance_to(j.global_position) < perto.global_position.distance_to(j.global_position):
						perto = z
				var corre: bool = perto.correndo
				var tipo := perto.tipo
				h.criatura_morreu(perto)
				perto.queue_free()
				h.nascer(tipo, corre, Vector3(0, 0.05, randf_range(12, 16)).rotated(Vector3.UP, randf() * TAU))._nascendo = 0.0
			# foge de quem está perto e volta para o meio
			var quer := -j.global_position * Vector3(1, 0, 1) * 0.004
			for z in h.vivos:
				var d := (j.global_position - z.global_position) * Vector3(1, 0, 1)
				quer += d.normalized() / maxf(d.length_squared(), 0.5)
			dir = dir.lerp(quer.normalized(), 0.12).normalized()
			j.global_position = (j.global_position + dir * Jogador.VEL_CORRER * (0.5 if j.lento > 0.0 else 1.0) / 60.0).clamp(Vector3(-SALA, 0, -SALA), Vector3(SALA, 1, SALA))
		total += t
		print("  vez %d: %s em %.0f s" % [vez + 1, "caiu" if h.vida_jogador <= 0.0 else "vivo", t])
	print("%d Gotejadores + %d outros: dura %.0f s em média, %.0f ataques de gosma por minuto, lento %.0f%% do tempo, golpes por dano %s" % [quantos, outros.size(), total / vezes, ataques / total * 60.0, lento_total / total * 100.0, por])
	quit()
