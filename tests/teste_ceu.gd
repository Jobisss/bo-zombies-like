extends SceneTree
## Céu em camadas, paralaxe e aves (scripts/ceu_cidade.gd).
## godot --headless --path . -s tests/teste_ceu.gd
var _ok := 0
var _falhas := 0


func _confere(cond: bool, texto: String) -> void:
	if cond:
		_ok += 1
		print("ok     ", texto)
	else:
		_falhas += 1
		print("FALHOU ", texto)


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	# um painel antigo, como em mapa salvo antes: não pode aparecer no jogo e volta no Montador
	var velho: Dictionary = main.construtor.pecas[0].duplicate()
	velho.merge({"id": "faixa_ceu", "x": 28.5, "y": 0.0, "z": 74.0, "sx": 1.0, "sy": 1.0, "sz": 1.0, "textura": "", "cor": ""}, true)
	var dados: Dictionary = {"versao": 2, "ambientacao": "ps1_pastel", "pecas": main.construtor.pecas.duplicate(true) + [velho]}
	main.construtor.importar(dados)
	await process_frame
	var i_velho: int = main.construtor.pecas.size() - 1
	_confere(main.ceu_cidade == null, "no Montador não tem céu de camadas")
	main._entrar_no_teste()
	var ceu: CeuCidade = main.ceu_cidade
	_confere(ceu != null and not main.construtor._nos[i_velho].visible, "no jogo o céu novo entra e o painel antigo some")
	main.jogador.travado = true
	main.jogador.set_physics_process(false)
	main.horda.ligada = false
	for n in ["Ceu", "Astros", "Sol", "nuvens_altas", "nuvens_baixas", "serra", "cidade_longe", "cidade_meio", "Predios", "Coqueiros"]:
		_confere(ceu.get_node_or_null(n) != null, "camada %s" % n)

	# paralaxe: andando de lado, o mais longe muda menos de ângulo
	var onde := func(p: Vector3) -> Array:
		main.jogador.global_position = p
		ceu._process(0.0)
		var r := []
		for n in ["Ceu", "serra", "cidade_longe", "cidade_meio", "Predios"]:
			r.append((ceu.get_node(n) as Node3D).global_position - p)
		return r
	var a: Array = onde.call(Vector3(20, 0, 44))
	var b: Array = onde.call(Vector3(40, 0, 44))
	var andou := []
	for k in a.size():
		andou.append((a[k] as Vector3).distance_to(b[k]))
	_confere(andou[0] < 0.01 and andou[0] < andou[1] and andou[1] < andou[2] and andou[2] < andou[3] and andou[3] < andou[4],
		"paralaxe em ordem, do céu parado ao prédio de perto: %s" % str(andou))

	# nenhum prédio, poste ou coqueiro entra no mapa
	var area := CeuCidade.area_do_mapa(main.construtor).grow(4.0)
	var dentro := 0
	for n in ["Predios", "Coqueiros"]:
		var v: PackedVector3Array = (ceu.get_node(n) as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for p in v:
			dentro += 1 if area.has_point(Vector2(p.x, p.z)) else 0
	_confere(dentro == 0, "nada do fundo invade o mapa (%d pontos)" % dentro)
	_confere(ceu.find_children("*", "CollisionShape3D", true, false).is_empty(), "o fundo não tem colisão")

	# aves: um bando atravessa, some e volta
	var viu := false
	var sumiu := false
	var voltou := false
	for k in 1200:
		ceu._process(0.1)
		var vis: bool = ceu.get_node("Bando0").visible
		voltou = voltou or (sumiu and vis)
		sumiu = sumiu or (viu and not vis)
		viu = viu or vis
	_confere(viu and sumiu and voltou, "bando passa, some e volta depois")
	_confere(ceu.get_node("Bando3").visible, "urubus rodando sempre no alto")

	main.aplicar_tipo_luz("noite", 0.42)
	_confere(not ceu.get_node("Sol").visible, "de noite o sol some")
	main.aplicar_tipo_luz("assada", 0.42)
	_confere(ceu.get_node("Sol").visible, "de dia o sol volta")
	main._sair_do_teste()
	await process_frame
	await process_frame
	_confere(main.ceu_cidade == null and not is_instance_valid(ceu), "ao sair do jogo o céu é apagado")
	_confere(main.construtor._nos[i_velho].visible, "o painel antigo volta no Montador")
	print("%d ok, %d falhas" % [_ok, _falhas])
	quit(1 if _falhas else 0)
