extends SceneTree
## Corte Real (G da Fibra Laser): criatura partida, objeto fatiado e tudo de volta na onda seguinte.
## godot --headless --path . --fixed-fps 60 -s tests/teste_corte_real.gd

var _erros := 0
var main: Node
var a: Atirador
var j: Jogador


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


## A mira varre em "quadros" quadros de um ponto ao outro, com o Corte Real ligado.
func _varrer(de: Vector3, ate: Vector3, quadros := 14) -> void:
	a.especiais.esperas.clear()
	j.olhar_para(de)
	a.especiais.usar()
	for q in quadros + 1:
		j.olhar_para(de.lerp(ate, float(q) / quadros))
		a._processar_fibra(1.0 / 60.0, false)
		await _quadros(1)
	a.especiais.modo_t = 0.0
	a._processar_fibra(1.0 / 60.0, false)
	await _quadros(3)


func _criatura(onde: Vector3, vida: float) -> Zumbi:
	var z: Zumbi = main.horda.nascer(ModeloZumbi.Tipo.ERRANTE, false, onde)
	z._nascendo = 0.0
	z._visual.position.y = 0.0
	z.alvo = null
	z.set_physics_process(false)
	z.vida = vida
	return z


## Área das duas metades somada, sem as tampas, tem que dar a do inteiro.
static func _area(m: Mesh) -> float:
	var s := 0.0
	var f := m.get_faces()
	for i in range(0, f.size(), 3):
		s += (f[i + 1] - f[i]).cross(f[i + 2] - f[i]).length() * 0.5
	return s


func _initialize() -> void:
	# --- a faca: esfera cortada fora do meio
	var bola := SphereMesh.new()
	var inteira := ArrayMesh.new()
	inteira.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bola.get_mesh_arrays())
	var n := Vector3(0.3, 1.0, 0.2).normalized()
	var r := CorteObjetos.fatiar(inteira, n, 0.13, Color.WHITE)
	_confere(absf(_area(r[0]) + _area(r[1]) - _area(inteira)) < 0.01, "as duas metades somam o inteiro")
	var certo := true
	for k in 2:
		for v in (r[k] as Mesh).get_faces():
			certo = certo and (v.dot(n) - 0.13) * (1.0 if k == 0 else -1.0) > -0.001
	_confere(certo, "nenhuma metade passa do plano do corte")
	_confere(absf(_area(r[2]) - PI * (0.25 - 0.13 * 0.13)) < 0.03, "a tampa fecha o buraco (%.3f m²)" % _area(r[2]))
	_confere(CorteObjetos.fatiar(inteira, n, 0.9, Color.WHITE)[0] == null, "plano fora da malha não corta")

	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var pecas := [_peca("spawn_jogador", 0, 0), _peca("ponto_nascimento", 6, 6), _peca("bau_gato", 6, 2),
		_peca("cadeira_couro", -1.2, -4), _peca("monitor_refinado", 0.0, -4), _peca("caixote_madeira", 1.2, -4)]
	for x in range(-4, 5):
		for z in range(-6, 5):
			pecas.append(_peca("chao", x * 2.0, z * 2.0))
	main.construtor.importar({"pecas": pecas})
	main._entrar_no_teste()
	await _quadros(5)
	main.horda.ligada = false
	a = main.atirador
	j = main.jogador
	var id := a.indice_de(Atirador.ID_LASER)
	a.possui[id] = true
	a.trocar_para(id)
	for i in 2:
		Turbo.subir(a.arma())
	a.vestir_turbo()
	await _quadros(45)
	a.set_process(false)
	a._trocando = 0.0
	j.set_physics_process(false)
	j.global_position = Vector3(0, 0.05, 0)
	await _quadros(2)

	# --- objetos
	var inter: Interativos = main.interativos
	var corte := inter.corte
	var antes := inter._objetos.size()
	_confere(antes >= 2, "a cadeira e o monitor estão no mapa (%d)" % antes)
	await _varrer(Vector3(-2.4, 0.28, -4), Vector3(2.4, 0.28, -4))
	await _quadros(8)
	_confere(corte._fatiados >= 3 and corte._pedacos.size() >= 6, "cadeira, monitor e caixote fatiados (%d cortes, %d pedaços)" % [corte._fatiados, corte._pedacos.size()])
	_confere(inter._objetos.size() == antes - 2, "o inteiro sai do mapa")
	var parados := corte._pedacos.filter(func(p: Dictionary) -> bool: return p["fixo"])
	_confere(parados.size() == 1, "a parte de baixo do caixote fica no lugar")
	_confere(corte._pedacos.all(func(p: Dictionary) -> bool: return p["partes"].size() >= 2), "todo pedaço tem casca e tampa")
	await _varrer(Vector3(-1.1, 1.6, -4), Vector3(-1.1, 0.0, -4))
	await _quadros(4)
	_confere(corte._pedacos.any(func(p: Dictionary) -> bool: return p["ger"] >= 2), "um pedaço pode ser cortado de novo")
	await _quadros(90)
	_confere(corte._pedacos.all(func(p: Dictionary) -> bool: return p["corpo"].global_position.y > -1.0), "nenhum pedaço atravessa o chão")
	a.especiais.esperas.clear()
	var barulho := inter._objetos.size()
	inter.reacoes.consertar()
	await _quadros(3)
	_confere(inter._objetos.size() == antes and barulho == antes - 2, "a onda nova traz os objetos de volta")
	_confere(corte._pedacos.all(func(p: Dictionary) -> bool: return not p["fixo"]) and corte._cortados.is_empty(), "e tira o que tinha ficado no lugar deles")
	for no: Node3D in inter._objetos.map(func(o: Dictionary) -> Node3D: return o["no"]):
		_confere(no.visible, "%s aparece inteiro" % no.name)
	for p in corte._pedacos.duplicate():
		corte._tirar(p)
	for o in inter._objetos:
		(o["corpo"] as Node3D).global_position.y = -30.0

	# --- criaturas
	var fraca := _criatura(Vector3(-1.0, 0.05, -3), 100.0)
	var forte := _criatura(Vector3(1.0, 0.05, -3), 5000.0)
	var longe := _criatura(Vector3(0.0, 0.05, -CorteReal.ALCANCE - 2.0), 100.0)
	await _quadros(3)
	await _varrer(Vector3(-2.6, 0.95, -3), Vector3(2.6, 0.95, -3), 26)
	var partida := fraca.get_node_or_null("Partido") as CorpoPartido
	_confere(fraca.morto and partida != null and partida.metades.size() == 2 and not fraca._visual.visible, "quem morre no corte cai partido em dois")
	var perdeu := 5000.0 - forte.vida
	var golpe := float(a.arma()["dano"]) * float(EspeciaisArmas.FICHAS["fibra_laser"]["dano"])
	_confere(not forte.morto and perdeu > golpe * 0.4 and perdeu < golpe * 1.6, "quem aguenta leva um golpe só (%.0f de %.0f)" % [perdeu, golpe])
	_confere(longe.vida == 100.0, "o corte para em %d m" % int(CorteReal.ALCANCE))
	if partida:
		await _quadros(50)
		_confere(is_instance_valid(partida) and partida.metades[0].global_position.distance_to(partida.metades[1].global_position) > 0.15, "as metades se separam")
	_confere(a.calor_fibra == 0.0 and not a._feixe_ligado(), "o feixe não esquenta e apaga no fim do modo")

	# --- parede protege
	var parede := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	(forma.shape as BoxShape3D).size = Vector3(8, 4, 0.2)
	parede.add_child(forma)
	main.add_child(parede)
	parede.global_position = Vector3(0, 1.5, -1.8)
	await _quadros(3)
	var vida := forte.vida
	await _varrer(Vector3(-2.6, 0.95, -3), Vector3(2.6, 0.95, -3))
	_confere(forte.vida == vida, "parede segura o Corte Real")
	_confere(CorteLaser.de(a)._proximo[0] > 0, "e fica com o risco em brasa")

	main.queue_free()
	await process_frame
	print("ERROS: %d" % _erros)
	quit(1 if _erros else 0)
