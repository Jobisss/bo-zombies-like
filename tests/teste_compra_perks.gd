extends SceneTree
## Compra das vantagens: item, mão ocupada, efeito no meio do gesto, HUD, queda no meio e saída.
## godot --headless --fixed-fps 60 --path . -s tests/teste_compra_perks.gd
var oks := 0
var falhas := 0

func _checar(ok: bool, nome: String) -> void:
	if ok: oks += 1
	else:
		falhas += 1
		print("FALHOU: ", nome)

func _posto(pk: Perks, nome: String) -> Dictionary:
	for p in pk.postos:
		if p["nome"] == nome: return p
	return {}

func _ir(main: Node, p: Dictionary) -> void:
	var no: Node3D = main.construtor._nos[p["i"]]
	main.jogador.global_position = no.global_position + no.global_basis.z.normalized() * 1.4
	for k in 3: await process_frame

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar("terreo_expandido")
	await process_frame
	main._entrar_no_teste()
	for k in 5: await process_frame
	var h: Horda = main.horda
	h.ligada = false
	main.jogador.set_physics_process(false)
	main.jogador.travado = false
	var pk: Perks = main.perks
	var at: Atirador = main.atirador
	var pr: Progressao = main.progressao
	for d in Perks.LISTA.values():
		_checar(ItensPerk.icone(d["icone"]) != null, "ícone %s existe" % d["icone"])
		_checar(ItensPerk.malha(d["efeito"]).get_surface_count() == 1, "item %s numa malha só" % d["efeito"])
		_checar(ResourceLoader.exists("res://dados/sons/cenas/%s.ogg" % d["som"]), "som %s existe" % d["som"])
		_checar(InstalarPerk.GESTOS.has(d["gesto"]), "gesto %s existe" % d["gesto"])
	_checar(pk._letreiros.size() == 4, "4 letreiros (%d)" % pk._letreiros.size())
	var fibra := _posto(pk, "Fibra Blindada")
	var etiqueta: Label3D = main.construtor._nos[fibra["i"]].find_children("*", "Label3D", true, false)[0]
	_checar(not etiqueta.visible, "texto solto da máquina some")
	var fora := 0
	for s in main.salas_longe._soltas:
		if is_instance_valid(s[0]) and pk.is_ancestor_of(s[0]): fora += 1
	_checar(fora >= 7, "letreiros somem nas salas escuras (%d)" % fora)
	# sem energia
	main.missao.definir_energia(false)
	await _ir(main, fibra)
	_checar(pk._letreiros[fibra["i"]]._estado == 0, "letreiro apagado sem energia")
	_checar(not pk._hud._cartao.get("ligado", true), "cartão avisa que falta energia")
	main.missao.definir_energia(true)
	pr.dar_pontos(-pr.pontos)
	await _ir(main, fibra)
	_checar(pk._letreiros[fibra["i"]]._estado == 1, "letreiro aceso com energia")
	_checar(pk._hud._cartao.get("falta", 0) == 2500 and not pk.usar(fibra), "sem pontos não compra")
	# compra
	pr.dar_pontos(20000 - pr.pontos)
	_checar(pk.usar(fibra) and pr.pontos == 17500, "comprar cobra na hora")
	_checar(not pk.usar(_posto(pk, "Ping Baixo")), "uma compra por vez")
	var ocupou := false
	var cedo := false
	var arma_antes := at.indice
	while pk.instalando and not pk.tem.has("Fibra Blindada"):
		ocupou = ocupou or at.maos_ocupadas
		cedo = cedo or h.vida_max != Horda.VIDA_JOGADOR
		await process_frame
	_checar(not cedo, "efeito não vale antes do gesto")
	_checar(ocupou, "a arma desce para usar o item")
	_checar(h.vida_max == Perks.VIDA_FIBRA, "efeito vale no meio do gesto")
	while pk.instalando:
		await process_frame
	_checar(not at.maos_ocupadas and at.indice == arma_antes, "a mesma arma volta para a mão")
	_checar(main.jogador.camera.find_child("VistaPerk*", false, false) == null, "a mão do item some")
	for k in 150: await process_frame
	_checar(pk._hud._revela == "" and pk._hud._colando.is_empty(), "revelação termina e o adesivo cola")
	_checar(pk._letreiros[fibra["i"]]._estado == 2, "letreiro da máquina comprada muda")
	_checar(not pk.usar(fibra), "não compra de novo")
	# cair no meio: pontos voltam, nada fica preso
	var ping := _posto(pk, "Ping Baixo")
	var antes := pr.pontos
	pk.usar(ping)
	for k in 40: await process_frame
	_checar(at.maos_ocupadas, "no meio da compra")
	h.ligada = true
	h._cair()
	_checar(pr.pontos == antes and pk.instalando == null and not at.maos_ocupadas, "cair no meio devolve os pontos")
	_checar(pk.tem.is_empty() and pk._hud._caindo.size() == 1, "adesivo descola ao cair")
	h._caido = 0.0
	h._levantar()
	h.ligada = false
	for k in 80: await process_frame
	_checar(pk._hud._caindo.is_empty() and at.mult_cadencia == 1.0, "queda termina sem efeito")
	# conversa no meio: a vantagem paga vale na hora
	pk.usar(ping)
	for k in 10: await process_frame
	main.jogador.travado = true
	for k in 2: await process_frame
	_checar(pk.tem.has("Ping Baixo") and pk.instalando == null, "conversa no meio não perde a compra")
	main.jogador.travado = false
	# sair do teste no meio
	pk.usar(_posto(pk, "Banda Larga"))
	for k in 40: await process_frame
	main._sair_do_teste()
	for k in 3: await process_frame
	_checar(main.perks == null, "sair do teste no meio não quebra")
	print("teste_compra_perks: %d ok, %d falhas" % [oks, falhas])
	quit(1 if falhas else 0)
