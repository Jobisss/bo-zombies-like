extends SceneTree
## Etapa 5: secundárias do térreo expandido (fita + log abrem a portinhola, gato, coração).
## godot --headless --path . -s tests/teste_segredos.gd
var _falhas := 0
var _ok := 0


func _checar(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falhas += 1
		print("  FALHOU  ", nome)


func _cena(cn: Cenas, id: String) -> void:
	var a := {}
	for x in cn.alvos:
		if String(x["id"]) == id:
			a = x
	_checar(not a.is_empty(), "objeto de cena %s no mapa" % id)
	cn.usar(a)
	for k in 40:
		await process_frame
		if cn.dialogo.ativo:
			cn.dialogo.acabou.emit("")
			break
	for k in 5:
		await process_frame


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	for k in 5:
		await process_frame
	var s: Segredos = main.segredos
	var cn: Cenas = main.cenas
	var pr: Progressao = main.progressao
	main.horda.ligada = false
	_checar(s != null and s.ativa, "segredos ligados")
	_checar(s._i_portinhola >= 0, "portinhola no mapa")
	_checar(s._monitor != null, "monitor do teclado K achado")
	_checar(s._pos_gato.z > 32.0, "baú do gato do Pátio (%s)" % s._pos_gato)
	# log antes da fita: não abre
	var pts0: int = pr.pontos
	await _cena(cn, "segredo_log")
	_checar(cn.marcas.has("log_noc") and not s.portinhola_aberta, "só o log não abre")
	await _cena(cn, "segredo_fita")
	_checar(s.portinhola_aberta, "fita + log abrem a portinhola")
	_checar(pr.pontos - pts0 >= Segredos.PONTOS_B, "deu os pontos (%d)" % (pr.pontos - pts0))
	for k in 50:
		await process_frame
	var girou := false
	for f in main.construtor._nos[s._i_portinhola].find_children("*", "MeshInstance3D", true, false):
		if f.has_meta("porta_abre") and absf(f.rotation.y) > 1.0:
			girou = true
	_checar(girou, "porta da portinhola girou")
	await _cena(cn, "segredo_teclado")
	_checar(cn.vistas.has("segredo_teclado"), "teclado antes do resgate: jjjj")
	# gato
	_checar(not s._patinha.visible, "patinha escondida no começo")
	main.jogador.global_position = s._pos_gato + Vector3(1.5, 0.1, 0)
	for k in 3:
		await process_frame
	_checar(s.achou_gato and s._patinha.visible, "achou o gato: patinha no HUD")
	# coração
	main.missao.soltar_ping()
	for k in 3:
		await process_frame
	_checar(s.coracao and cn.marcas.has("ping_salvo"), "Ping salvo marca ping_salvo")
	_checar(is_instance_valid(s._tela_coracao), "tela com coração no monitor")
	await _cena(cn, "segredo_teclado")
	_checar(cn.vistas.has("segredo_teclado_coracao"), "teclado depois do resgate: coração")
	# outra ordem: fita primeiro, o log mostra a versão com o código
	s.desligar()
	cn.marcas.clear()
	cn.vistas.clear()
	s.portinhola_aberta = false
	s.ativa = true
	cn.cena_acabou.connect(s._ao_acabar_cena)
	await _cena(cn, "segredo_fita")
	_checar(not s.portinhola_aberta, "só a fita não abre")
	await _cena(cn, "segredo_log")
	_checar(cn.vistas.has("segredo_log_fita") and s.portinhola_aberta, "fita depois log: log com código e abre")
	print("\n%d ok, %d falhas" % [_ok, _falhas])
	print("PASSOU" if _falhas == 0 else "FALHOU")
	quit(1 if _falhas else 0)
