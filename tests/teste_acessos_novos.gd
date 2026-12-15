extends SceneTree
## Fechamentos, progressão e novos pontos de compra no mapa principal.

const MAPA := "sala1_referencia_otimizada"
const AREA := "Marcenaria"
const ENTRADA := Vector3(-16.75, 4.85, 2.025)

var _falhas := 0


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.aplicar_tipo_luz("classica", 0.42)
	main.carregar(MAPA)
	await process_frame
	main._entrar_no_teste()
	main.horda.ligada = false
	var jogador: Jogador = main.jogador
	jogador.set_physics_process(false)
	var prog: Progressao = main.progressao
	var loja: Loja = main.loja
	var portas := prog.portas.filter(func(p: Dictionary) -> bool: return p["area"] == AREA)
	_ok(portas.size() == 1, "a marcenaria tem uma porta própria na progressão")
	if portas.size() != 1:
		quit(1)
		return
	var porta: Dictionary = portas[0]
	var no: Node3D = porta["no"]
	var espaco: PhysicsDirectSpaceState3D = jogador.get_world_3d().direct_space_state
	var fora := ENTRADA + Vector3.RIGHT * 0.95
	var dentro := ENTRADA + Vector3.LEFT * 0.80
	await physics_frame
	var colisao: Dictionary = espaco.intersect_ray(PhysicsRayQueryParameters3D.create(fora, dentro, 1))
	_ok(no.is_ancestor_of(colisao.get("collider")), "porta trancada tem colisão no vão")
	var emendas := [
		[Vector3(-16.33, 6.83, 4.4), Vector3(-16.64, 6.83, 4.4)],
		[Vector3(-16.62, 6.45, 1.35), Vector3(-16.62, 6.45, 0.70)],
		[Vector3(-16.94, 5.1, 14.2), Vector3(-16.94, 5.1, 14.8)],
	]
	for i in emendas.size():
		var r := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(emendas[i][0], emendas[i][1], 1))
		_ok(not r.is_empty(), "parede fecha a emenda %d" % (i + 1))

	_ok(not prog.comprar(porta), "os pontos iniciais não destrancam a marcenaria")
	prog.liberar("1º andar")
	_ok(not porta["aberta"], "liberar o andar mantém a tranca da marcenaria")
	_ok(_spawns_galpao(prog) == 0, "os nascimentos do galpão começam desativados")
	prog.dar_pontos(int(porta["preco"]) - prog.pontos + 50)
	_ok(prog.comprar(porta) and prog.pontos == 50, "a compra cobra o preço e libera a porta")
	_ok(not prog.comprar(porta) and prog.pontos == 50, "abrir outra vez não cobra pontos")
	await physics_frame
	await physics_frame
	_ok(espaco.intersect_ray(PhysicsRayQueryParameters3D.create(fora, dentro, 1)).is_empty(),
		"o vão fica livre depois de abrir")
	_ok(_spawns_galpao(prog) == 3, "os três pontos da marcenaria despertam juntos")

	var postos_novos := [
		["escopta", Vector3(-30.8, 3.8, -9.15), Vector3(-30.8, 5.1, -10.37), 1500],
		["biatrix", Vector3(1.8, 3.8, 12.05), Vector3(3.07, 5.1, 12.05), 4000],
	]
	for dados: Array in postos_novos:
		jogador.global_position = dados[1]
		jogador.olhar_para(dados[2])
		await process_frame
		await process_frame
		var perto := loja._mais_perto()
		var correto: bool = perto.get("arma", -1) == main.atirador.indice_de(dados[0]) and perto.get("preco") == dados[3]
		_ok(correto, "o posto %s é alcançável e tem o preço certo" % dados[0])
		if correto:
			prog.dar_pontos(dados[3])
			_ok(loja.usar(perto) and main.atirador.arma()["id"] == dados[0], "a compra equipa %s" % dados[0])

	main._sair_do_teste()
	await process_frame
	print("TESTE ACESSOS NOVOS: ", "PASSOU" if not _falhas else "FALHOU (%d)" % _falhas)
	quit(1 if _falhas else 0)


func _spawns_galpao(prog: Progressao) -> int:
	return prog.pontos_ativos().filter(func(p: Dictionary) -> bool: return p["area"] == AREA).size()


func _ok(condicao: bool, msg: String) -> void:
	print(("  ok  " if condicao else "  FALHOU  ") + msg)
	if not condicao:
		_falhas += 1
