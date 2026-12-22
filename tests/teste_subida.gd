extends SceneTree
## Jogador em cima da caminhonete (teto 1,8 m e carroceria 1,45 m) e de uma mesa: a criatura sobe
## por qualquer lado e acerta; sem ele lá, o limite continua 1,25 m.
## godot --headless --fixed-fps 60 --path . -s tests/teste_subida.gd
var _erros := 0
var main: Node


func _confere(ok: bool, txt: String) -> void:
	print("  ok  " if ok else "  FALHOU  ", txt)
	if not ok:
		_erros += 1


func _peca(id: String, x: float, z: float, extra := {}) -> Dictionary:
	var d := {"id": id, "x": x, "y": 0.0, "z": z, "giro": 0.0, "sx": 1.0, "sy": 1.0, "sz": 1.0,
		"variante": 0, "cor": "", "textura": "", "rotulo": "", "preco": 0, "degraus": 12}
	d.merge(extra, true)
	return d


## Segundos até a criatura que nasce em "de" acertar o jogador parado em "em" (-1 = não acertou).
func _tempo(em: Vector3, de: Vector3, limite: float) -> float:
	var h: Horda = main.horda
	main.jogador.global_position = em
	await physics_frame
	h.vida_jogador = 1e9
	var z := h.nascer(0, false, de)
	var t := -1.0
	for k in int(limite * 60):
		await physics_frame
		if h.vida_jogador < 1e9 - 1.0:
			t = k / 60.0
			break
	z.queue_free()
	h.vivos.clear()
	await physics_frame
	return t


func _initialize() -> void:
	seed(3)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var lista: Array = []
	for gx in range(-5, 6):
		for gz in range(-5, 6):
			lista.append(_peca("chao", gx * 2.0, gz * 2.0))
	lista.append(_peca("caminhonete_madeira", 0.0, 0.0))
	lista.append(_peca("spawn_jogador", 0.0, -8.0))
	lista.append(_peca("ponto_nascimento", 0.0, 8.0))
	main.construtor.importar({"pecas": lista})
	main._entrar_no_teste()
	var h: Horda = main.horda
	h.ligada = false
	while not h.nav_pronta or h._assando:
		await process_frame
	main.jogador.set_physics_process(false)
	for alvo: Array in [["teto", Vector3(0, 1.82, 0.26)], ["carroceria", Vector3(0, 1.47, -1.5)], ["capô", Vector3(0, 1.18, 1.8)]]:
		for lado: Array in [["frente", Vector3(0, 0.05, 6)], ["trás", Vector3(0, 0.05, -6)], ["lado", Vector3(5, 0.05, 0)], ["outro lado", Vector3(-5, 0.05, 0)]]:
			var t: float = await _tempo(alvo[1], lado[1], 12.0)
			_confere(t >= 0.0 and t < 9.0, "jogador no %s, criatura vem de %s: acerta em %.1f s" % [alvo[0], lado[0], t])
	# sem o jogador lá em cima, o limite continua 1,25 m
	var z := h.nascer(0, false, Vector3(1.6, 0.05, 0.3))
	await create_timer(0.7).timeout
	_confere(not z._medir_escalada(z.global_transform, Vector3(-0.9, 0, 0), 1.25), "sem o jogador lá em cima, não sobe 1,8 m")
	print("teste_subida: ", "PASSOU" if _erros == 0 else "%d FALHAS" % _erros)
	quit(1 if _erros > 0 else 0)
