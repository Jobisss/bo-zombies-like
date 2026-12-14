class_name Historia
extends Node
## Cenas e diálogos no modo de teste (F1). Lê dialogos/<nome do mapa>.txt (ver Roteiro e
## dialogos/_modelo.txt) e liga as peças da aba "História" do Montador às cenas:
##   - Personagem (NPC): rótulo = nome. Perto dele, olhando, aparece "E  Conversar com ...".
##     Toca a cena com o nome dele (ou "Nome > cena" no rótulo). Ele vira para o jogador e
##     dá pulinhos de fala enquanto o texto dele aparece.
##   - Gatilho de cena: área. Toca a cena do rótulo uma vez, quando o jogador entra (2,6 m de altura).
##   - Gatilho de cena: objeto. Coloque em cima/do lado de um objeto: olhando para ele de perto,
##     aparece "E  <título da cena>" (ou "Examinar"). Pode repetir.
##   - Ponto de cena: lugar com nome (rótulo) para @mover, @olhar, @virar e @camera.
## A cena "inicio" (se existir) toca sozinha quando o teste começa.
## Durante a cena o jogador fica parado; Tab segurado pula. Nada disso custa desenho extra:
## os gatilhos e pontos somem no jogo, e cada NPC é 1 draw call.

signal pediu_mapa(nome: String)
## Erro no arquivo de diálogos ou cena que falta (o main mostra no alto da tela).
signal avisou(texto: String)

const IDS := ["npc", "gatilho_area", "gatilho_objeto", "ponto_cena", "barreira_cena"]
const MARCADORES := ["gatilho_area", "gatilho_objeto", "ponto_cena", "barreira_cena"]
## No mapa de história (sem combate) estas peças de jogo somem (a porta paga some e deixa passar).
const SO_COMBATE := ["arma_parede", "caixa_municao", "kit_medico", "porta_paga"]
const PASTA := "res://dialogos"
const DIST_NPC := 2.7
const DIST_OBJETO := 2.1
const ALTURA_AREA := 2.6

var construtor: Construtor
var jogador: Jogador
var roteiro: Roteiro
var caixa: CaixaDialogo
var mapa := ""
var tocando := false
## Nome da cena que está tocando ("" se nenhuma).
var cena_atual := ""
## marca -> true. "viu:<cena>" é marcada sozinha quando a cena acaba (ou quando sai dela para outra).
var marcas: Dictionary = {}
## chave normalizada -> {i, no, malha, mat, nome, cena, ap, ocupado, falando}
var npcs: Dictionary = {}
## [{r: Rect2, y0, y1, cena, feito}]
var areas: Array = []
## [{pos, cena}]
var objetos: Array = []
## chave -> {pos, giro}
var pontos: Dictionary = {}
## Paredes invisíveis que somem quando a marca existe. [{corpo: StaticBody3D, marca, aberta}]
var barreiras: Array = []
## Avisos para o jogador (arquivo com erro, cena que não existe...).
var avisos: Array[String] = []

var _hud: CanvasLayer
var _prompt: Label
var _alvo: Dictionary = {}
var _fonte := SystemFont.new()
var _t := 0.0
var _t_luz := 0.0
var _escondidas: Array[int] = []
var _camera_solta := false
var _camera_local := Transform3D()
var _som: AudioStreamPlayer
var _fim_mapa := ""


static func caminho_dialogos(nome_mapa: String) -> String:
	return "%s/%s.txt" % [PASTA, nome_mapa]


## Arquivo novo de diálogos (botão "Abrir diálogos deste mapa" quando ainda não existe).
static func texto_inicial(nome_mapa: String) -> String:
	return """# Diálogos do mapa %s
# Guia completo de todos os comandos: dialogos/_modelo.txt
# Salve o arquivo e aperte F1 no Montador: as cenas são lidas toda vez que o teste começa.

@personagem Fabiano | direita | fabiano | #8FB8F0 | 0.85
@personagem Bit | esquerda | bit | #F7D154 | 1.7
@personagem Você | esquerda | voce | #F7D154 | 1.1

# Personagem com rótulo "Fabiano" no Montador toca esta cena quando você aperta E perto dele.
=== fabiano | Conversar com o Fabiano
Fabiano: Oi! Escreva aqui o que eu falo.
Você: E aqui o que você responde.
? Escolha uma resposta:
- Legal! -> fabiano_legal
- Tchau.

=== fabiano_legal
Fabiano (feliz): Viu? Cada escolha pode levar para outra cena.
""" % nome_mapa


## Esconde gatilhos e pontos (e, no mapa de história, as peças de combate) ANTES de juntar as malhas.
static func esconder(c: Construtor, de_historia: bool) -> void:
	for i in c.pecas.size():
		var id := String(c.pecas[i]["id"])
		if id in MARCADORES or (de_historia and id in SO_COMBATE):
			c._nos[i].visible = false
			if de_historia and id == "porta_paga":
				for f in c._nos[i].find_children("*", "CollisionShape3D", true, false):
					(f as CollisionShape3D).disabled = true
		elif id == "npc":
			for e in c._nos[i].find_children("*", "Label3D", true, false):
				(e as Label3D).visible = false


func ligar(c: Construtor, j: Jogador, hud: CanvasLayer, nome_mapa: String) -> void:
	construtor = c
	jogador = j
	_hud = hud
	mapa = nome_mapa
	roteiro = Roteiro.carregar(caminho_dialogos(nome_mapa))
	for e in roteiro.erros:
		_avisar("%s.txt %s" % [nome_mapa, e])
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 700
	caixa = CaixaDialogo.new()
	caixa.name = "CaixaDialogo"
	hud.add_child(caixa)
	_prompt = Label.new()
	_prompt.name = "PromptHistoria"
	_prompt.add_theme_font_override("font", _fonte)
	_prompt.add_theme_font_size_override("font_size", 20)
	_prompt.add_theme_color_override("font_color", Color("#FBF6EE"))
	_prompt.add_theme_color_override("font_outline_color", Color("#2A2340"))
	_prompt.add_theme_constant_override("outline_size", 7)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.visible = false
	hud.add_child(_prompt)
	_som = AudioStreamPlayer.new()
	add_child(_som)

	for i in c.pecas.size():
		var d: Dictionary = c.pecas[i]
		var id := String(d["id"])
		if not id in IDS:
			continue
		var no: Node3D = c._nos[i]
		var rot := String(d["rotulo"]).strip_edges()
		match id:
			"npc":
				var partes := rot.split(">", true, 1)
				var nome := partes[0].strip_edges()
				if nome == "":
					nome = ModeloNpc.NOMES_NPC[clampi(int(d["variante"]), 0, ModeloNpc.NOMES_NPC.size() - 1)]
				var cena := partes[1].strip_edges() if partes.size() > 1 else nome
				var malha := no.get_node_or_null("Malha") as MeshInstance3D
				npcs[Roteiro.normalizar(nome)] = {"i": i, "no": no, "malha": malha,
					"mat": malha.material_override if malha else null, "nome": nome, "cena": cena,
					"ap": int(d["variante"]), "ocupado": false, "falando": false, "fase": randf() * TAU}
				if not roteiro.tem_cena(cena):
					_avisar("%s: a cena \"%s\" não existe em %s.txt" % [nome, cena, nome_mapa])
			"gatilho_area":
				var r := c._pegada(d, Catalogo.aabb(id, c._esc(d)))
				areas.append({"r": r, "y0": float(d["y"]) - 0.4, "y1": float(d["y"]) + ALTURA_AREA, "cena": rot, "feito": false})
				if not roteiro.tem_cena(rot):
					_avisar("Gatilho de área: a cena \"%s\" não existe em %s.txt" % [rot, nome_mapa])
			"gatilho_objeto":
				objetos.append({"pos": no.global_position + Vector3(0, 1.0 * float(d.get("sy", 1.0)), 0), "cena": rot})
				if not roteiro.tem_cena(rot):
					_avisar("Gatilho de objeto: a cena \"%s\" não existe em %s.txt" % [rot, nome_mapa])
			"ponto_cena":
				pontos[Roteiro.normalizar(rot)] = {"pos": no.global_position, "giro": no.global_rotation.y}
			"barreira_cena":
				var corpo := StaticBody3D.new()
				corpo.name = "BarreiraCena"
				var forma := CollisionShape3D.new()
				var caixa_f := BoxShape3D.new()
				var e := c._esc(d)
				caixa_f.size = Vector3(2.0 * e.x, 3.0 * e.y, 0.3 * e.z)
				forma.shape = caixa_f
				corpo.add_child(forma)
				add_child(corpo)
				corpo.global_transform = no.global_transform.orthonormalized()
				corpo.global_position += corpo.global_transform.basis.y * 1.5 * e.y
				barreiras.append({"corpo": corpo, "marca": Roteiro.normalizar(rot), "aberta": false})
	if roteiro.tem_cena("inicio"):
		_tocar_depois.call_deferred("inicio")


func _tocar_depois(nome: String) -> void:
	await get_tree().process_frame
	tocar(nome)


func desligar() -> void:
	if is_instance_valid(caixa):
		caixa.queue_free()
	if is_instance_valid(_prompt):
		_prompt.queue_free()
	if jogador and is_instance_valid(jogador):
		if _camera_solta:
			_soltar_camera(false)
		jogador.travado = false
	# NPCs que andaram/sumiram e etiquetas: refaz as peças como estavam no Montador
	if construtor:
		for i in construtor.pecas.size():
			var id := String(construtor.pecas[i]["id"])
			if id == "npc" or (id == "porta_paga" and construtor.modo_historia):
				construtor._refazer_no(i)
			elif id in MARCADORES or id in SO_COMBATE or id == "porta_paga":
				var no := construtor._nos[i]
				no.visible = true
				for e in no.find_children("*", "Label3D", true, false):
					(e as Label3D).visible = true
				construtor._aplicar_vis(no, construtor.pecas[i])
	npcs.clear()


# ------------------------------------------------------------------ quadro a quadro
func _process(delta: float) -> void:
	if jogador == null or not is_instance_valid(jogador):
		return
	_t += delta
	_animar_npcs(delta)
	for b in barreiras:
		var aberta := marcas.has(b["marca"])
		if aberta != b["aberta"]:
			b["aberta"] = aberta
			(b["corpo"] as StaticBody3D).process_mode = Node.PROCESS_MODE_DISABLED if aberta else Node.PROCESS_MODE_INHERIT
	if tocando:
		_prompt.visible = false
		return
	var p := jogador.global_position
	for a in areas:
		if a["feito"] or a["cena"] == "":
			continue
		if (a["r"] as Rect2).has_point(Vector2(p.x, p.z)) and p.y >= a["y0"] and p.y <= a["y1"]:
			a["feito"] = true
			if roteiro.tem_cena(a["cena"]):
				tocar(a["cena"])
				return
	_alvo = _achar_alvo()
	_prompt.visible = not _alvo.is_empty()
	if _prompt.visible:
		_prompt.text = "E   " + String(_alvo["texto"])
		var tela := _prompt.get_viewport_rect().size
		_prompt.reset_size()
		_prompt.position = Vector2((tela.x - _prompt.size.x) * 0.5, tela.y * 0.62)
		_prompt.add_theme_color_override("font_color", Color("#FBF6EE") if _alvo["ok"] else Color("#F2A3A6"))


func _achar_alvo() -> Dictionary:
	var cam := jogador.camera
	var olho := cam.global_position
	var frente := -cam.global_transform.basis.z
	var melhor := {}
	var melhor_nota := -INF
	for n in npcs.values():
		var no: Node3D = n["no"]
		if not no.visible:
			continue
		var cab := no.global_position + Vector3(0, ModeloNpc.altura_cabeca(n["ap"]) * 0.8, 0)
		var dist := olho.distance_to(cab)
		if dist > DIST_NPC:
			continue
		var dot := frente.dot((cab - olho).normalized())
		if dot < 0.55 and dist > 1.2:
			continue
		var nota := dot - dist * 0.1
		if nota > melhor_nota:
			melhor_nota = nota
			var c := roteiro.cena(n["cena"])
			var titulo: String = c.get("titulo", "")
			melhor = {"cena": n["cena"], "npc": n, "ok": not c.is_empty(),
				"texto": (titulo if titulo != "" else "Conversar com " + String(n["nome"])) if not c.is_empty() \
					else "(falta a cena \"%s\" no arquivo de diálogos)" % n["cena"]}
	for o in objetos:
		var dist := olho.distance_to(o["pos"])
		if dist > DIST_OBJETO:
			continue
		var dot := frente.dot((o["pos"] - olho).normalized())
		if dot < 0.75 and dist > 1.0:
			continue
		var nota: float = dot - dist * 0.1
		if nota > melhor_nota:
			melhor_nota = nota
			var c := roteiro.cena(o["cena"])
			var titulo: String = c.get("titulo", "")
			melhor = {"cena": o["cena"], "npc": {}, "ok": not c.is_empty(),
				"texto": (titulo if titulo != "" else "Examinar") if not c.is_empty() \
					else "(falta a cena \"%s\" no arquivo de diálogos)" % o["cena"]}
	return melhor


func _unhandled_input(event: InputEvent) -> void:
	if tocando or _alvo.is_empty() or not _alvo["ok"]:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		get_viewport().set_input_as_handled()
		tocar(_alvo["cena"], _alvo["npc"])


## Respirar, virar para o jogador quando ele chega perto, pulinhos enquanto fala, e a luz do lugar.
func _animar_npcs(delta: float) -> void:
	_t_luz -= delta
	var luz := _t_luz <= 0.0
	if luz:
		_t_luz = 0.3
	var pj := jogador.global_position
	for n in npcs.values():
		var no: Node3D = n["no"]
		var malha: MeshInstance3D = n["malha"]
		if malha == null or not no.visible:
			continue
		var fase: float = n["fase"] + _t
		var falando: bool = n["falando"] and caixa.digitando()
		malha.position.y = absf(sin(_t * 15.0)) * 0.03 if falando else 0.0
		malha.scale = Vector3(1.0, 1.0 + 0.014 * sin(fase * 2.3), 1.0)
		if not n["ocupado"]:
			var d := pj - no.global_position
			d.y = 0.0
			if d.length() < 3.2 and d.length() > 0.1:
				no.rotation.y = lerp_angle(no.rotation.y, atan2(d.x, d.z), minf(1.0, delta * 5.0))
		if luz and n["mat"] is ShaderMaterial:
			Zumbi.aplicar_luz(n["mat"], no.global_position + Vector3(0, 0.8, 0))


# ------------------------------------------------------------------ tocar uma cena
func tocar(nome: String, npc: Dictionary = {}) -> void:
	if tocando:
		return
	var c := roteiro.cena(nome)
	if c.is_empty():
		_avisar("A cena \"%s\" não existe em %s.txt" % [nome, mapa])
		return
	tocando = true
	_prompt.visible = false
	jogador.travado = true
	jogador.velocity = Vector3.ZERO
	caixa.em_cena(true)
	_fim_mapa = ""
	if not npc.is_empty():
		npc["ocupado"] = true
		_virar_npc(npc, jogador.global_position, 0.25)
		await _olhar_suave(_cabeca(npc), 0.35)
	var passos: Array = c["passos"]
	var i := 0
	cena_atual = c["nome"]
	var guarda := 0
	while i < passos.size():
		guarda += 1
		if guarda > 5000:
			push_warning("Historia: cena em laço sem fim (%s)" % cena_atual)
			break
		var p: Dictionary = passos[i]
		i += 1
		var pular_para := ""
		match String(p["tipo"]):
			"fala":
				var quem: String = p["quem"]
				var dados := roteiro.personagem(quem) if quem != "" else {}
				for n in npcs.values():
					n["falando"] = Roteiro.normalizar(n["nome"]) == Roteiro.normalizar(quem)
				caixa.falar(dados, p["expr"], p["texto"])
				await caixa.avancou
			"escolha":
				var textos: Array = []
				for o in p["opcoes"]:
					textos.append(o["texto"])
				caixa.mostrar_escolhas(p["pergunta"], textos)
				var k: int = await caixa.escolheu
				pular_para = p["opcoes"][k]["cena"]
				marcas["escolha:" + Roteiro.normalizar(c["nome"])] = k
			"marca":
				marcas[Roteiro.normalizar(p["nome"])] = true
			"desmarca":
				marcas.erase(Roteiro.normalizar(p["nome"]))
			"se":
				if marcas.has(p["marca"]) != p["nao"]:
					pular_para = p["cena"]
			"vai":
				pular_para = p["nome"]
			"fim":
				break
			"olhar":
				caixa.esconder_caixa()
				await _olhar_suave(_posicao_alvo(p["alvo"], p["linha"]), 0.5)
			"virar":
				var n := _npc(p["quem"], p["linha"])
				if not n.is_empty():
					n["ocupado"] = true
					await _virar_npc(n, _posicao_alvo(p["alvo"], p["linha"]), 0.3)
			"mover":
				caixa.esconder_caixa()
				await _mover(p)
			"animar":
				var n := _npc(p["quem"], p["linha"])
				if not n.is_empty():
					await _animar(n, p["anim"])
			"camera":
				caixa.esconder_caixa()
				await _camera(p)
			"tela":
				if p["modo"] != "clarear":
					caixa.esconder_caixa()
				await caixa.tela(p["modo"], p["seg"]).finished
			"faixas":
				caixa.faixas(p["ligar"])
			"esperar":
				caixa.esconder_caixa()
				if not caixa.pulando and p["seg"] > 0.0:
					await get_tree().create_timer(p["seg"]).timeout
			"som":
				_tocar_som(p["nome"])
			"efeito":
				caixa.efeito(p["nome"])
			"teleportar":
				var k := Roteiro.normalizar(p["nome"])
				if pontos.has(k):
					jogador.global_position = pontos[k]["pos"] + Vector3(0, 0.05, 0)
					jogador.rotation.y = pontos[k]["giro"] + PI  # o jogador olha para -Z; o ponto aponta +Z
					jogador._inclinacao = 0.0
					jogador.velocity = Vector3.ZERO
					jogador.esquecer_seguro()
				else:
					_avisar("linha %d: não tem Ponto de cena \"%s\" no mapa" % [p["linha"], p["nome"]])
			"sumir", "aparecer":
				var n := _npc(p["nome"], p["linha"])
				if not n.is_empty():
					var ver: bool = p["tipo"] == "aparecer"
					(n["no"] as Node3D).visible = ver
					for corpo in (n["no"] as Node3D).find_children("*", "CollisionShape3D", true, false):
						(corpo as CollisionShape3D).set_deferred("disabled", not ver)
			"trocar":
				var n := _npc(p["quem"], p["linha"])
				if not n.is_empty():
					n["cena"] = p["cena"]
			"mapa":
				_fim_mapa = p["nome"]
				break
		if pular_para != "":
			var nova := roteiro.cena(pular_para)
			if nova.is_empty():
				_avisar("linha %d: a cena \"%s\" não existe" % [p["linha"], pular_para])
				continue
			# "viu:<cena>" marca quando a cena acaba (ou sai dela): dentro dela, "@se viu <ela>"
			# ainda diz que é a primeira vez
			marcas["viu:" + Roteiro.normalizar(c["nome"])] = true
			c = nova
			passos = c["passos"]
			i = 0
			cena_atual = c["nome"]
	marcas["viu:" + Roteiro.normalizar(c["nome"])] = true
	await _terminar()


func _terminar() -> void:
	for n in npcs.values():
		n["falando"] = false
		n["ocupado"] = false
	caixa.em_cena(false)
	caixa.faixas(false)
	caixa.efeito("nenhum")
	if _camera_solta:
		await _soltar_camera(true)
	if _fim_mapa != "":
		if caixa.tela_limpa():
			await caixa.tela("preto", 0.6).finished
		cena_atual = ""
		pediu_mapa.emit(_fim_mapa)
		return
	if not caixa.tela_limpa():
		await caixa.tela("clarear", 0.5).finished
	cena_atual = ""
	jogador.travado = false
	tocando = false


# ------------------------------------------------------------------ ajudantes
func _npc(nome: String, linha: int) -> Dictionary:
	var n: Dictionary = npcs.get(Roteiro.normalizar(nome), {})
	if n.is_empty():
		var msg := "linha %d: não tem personagem \"%s\" no mapa (peça Personagem com esse rótulo)" % [linha, nome]
		if not msg in avisos:
			_avisar(msg)
			push_warning(msg)
	return n


func _cabeca(n: Dictionary) -> Vector3:
	return (n["no"] as Node3D).global_position + Vector3(0, ModeloNpc.altura_cabeca(n["ap"]), 0)


## Onde fica "jogador", um personagem ou um ponto de cena (na altura dos olhos).
func _posicao_alvo(alvo: String, linha: int) -> Vector3:
	var k := Roteiro.normalizar(alvo)
	if k in ["jogador", "voce", "eu"]:
		return jogador.camera.global_position
	if npcs.has(k):
		return _cabeca(npcs[k])
	if pontos.has(k):
		return pontos[k]["pos"] + Vector3(0, 1.2, 0)
	var msg := "linha %d: não achei \"%s\" (nem personagem nem ponto de cena)" % [linha, alvo]
	if not msg in avisos:
		_avisar(msg)
	return jogador.camera.global_position - jogador.camera.global_transform.basis.z


## Vira a câmera do jogador suavemente para um ponto.
func _olhar_suave(alvo: Vector3, seg: float) -> void:
	var olho := jogador.camera.global_position
	var d := alvo - olho
	if d.length() < 0.05:
		return
	var yaw0 := jogador.rotation.y
	var pitch0: float = jogador._inclinacao
	var yaw1 := atan2(-d.x, -d.z)
	var pitch1 := clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.4, 1.4)
	if caixa.pulando or seg <= 0.0:
		jogador.rotation.y = yaw1
		jogador._inclinacao = pitch1
		return
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		var k := smoothstep(0.0, 1.0, t)
		jogador.rotation.y = lerp_angle(yaw0, yaw1, k)
		jogador._inclinacao = lerpf(pitch0, pitch1, k), 0.0, 1.0, seg)
	await tw.finished


func _virar_npc(n: Dictionary, alvo: Vector3, seg: float) -> void:
	var no: Node3D = n["no"]
	var d := alvo - no.global_position
	d.y = 0.0
	if d.length() < 0.05:
		return
	var y1 := atan2(d.x, d.z)
	var y0 := no.rotation.y
	if caixa.pulando:
		no.rotation.y = y1
		return
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void: no.rotation.y = lerp_angle(y0, y1, t), 0.0, 1.0, seg)
	await tw.finished


## @mover: anda em linha reta até o ponto (com balanço de passo) e vira para onde o ponto olha.
func _mover(p: Dictionary) -> void:
	var n := _npc(p["quem"], p["linha"])
	var k := Roteiro.normalizar(p["ponto"])
	if n.is_empty():
		return
	if not pontos.has(k):
		var msg := "linha %d: não tem Ponto de cena \"%s\" no mapa" % [p["linha"], p["ponto"]]
		if not msg in avisos:
			_avisar(msg)
		return
	n["ocupado"] = true
	var no: Node3D = n["no"]
	var destino: Vector3 = pontos[k]["pos"]
	var giro_fim: float = pontos[k]["giro"]
	var malha: MeshInstance3D = n["malha"]
	if caixa.pulando:
		no.global_position = destino
		no.rotation.y = giro_fim
		return
	var de := no.global_position
	var dist := Vector2(destino.x - de.x, destino.z - de.z).length()
	if dist > 0.05:
		await _virar_npc(n, destino, 0.2)
		var seg := dist / float(p["vel"])
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void:
			no.global_position = de.lerp(destino, t)
			if malha:
				malha.rotation.z = sin(t * seg * 11.0) * 0.07
				malha.position.y = absf(sin(t * seg * 11.0)) * 0.05, 0.0, 1.0, seg)
		await tw.finished
		if malha:
			malha.rotation.z = 0.0
	var tw2 := create_tween()
	var y0 := no.rotation.y
	tw2.tween_method(func(t: float) -> void: no.rotation.y = lerp_angle(y0, giro_fim, t), 0.0, 1.0, 0.25)
	await tw2.finished


func _animar(n: Dictionary, anim: String) -> void:
	var m: MeshInstance3D = n["malha"]
	if m == null or caixa.pulando:
		return
	var tw := create_tween()
	match anim:
		"pular":
			tw.tween_property(m, "position:y", 0.4, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(m, "position:y", 0.0, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		"girar":
			tw.tween_property(m, "rotation:y", m.rotation.y + TAU, 0.6).set_trans(Tween.TRANS_SINE)
			tw.tween_callback(func() -> void: m.rotation.y = PI)
		"tremer":
			for k in 6:
				tw.tween_property(m, "position:x", 0.04 if k % 2 == 0 else -0.04, 0.05)
			tw.tween_property(m, "position:x", 0.0, 0.05)
		"acenar":
			for k in 4:
				tw.tween_property(m, "rotation:z", 0.14 if k % 2 == 0 else -0.14, 0.14)
			tw.tween_property(m, "rotation:z", 0.0, 0.12)
		"sim":
			for k in 2:
				tw.tween_property(m, "rotation:x", -0.18, 0.12)
				tw.tween_property(m, "rotation:x", 0.0, 0.12)
		"nao":
			for k in 4:
				tw.tween_property(m, "rotation:y", PI + (0.25 if k % 2 == 0 else -0.25), 0.1)
			tw.tween_property(m, "rotation:y", PI, 0.1)
	await tw.finished


## @camera ponto [alvo] [seg]: a câmera do jogador sai da cabeça dele e vai até o ponto de cena,
## olhando para o alvo (ou para onde o ponto olha). @camera jogador volta.
func _camera(p: Dictionary) -> void:
	var k := Roteiro.normalizar(p["ponto"])
	if k in ["jogador", "voce", "volta", "voltar"]:
		if _camera_solta:
			await _soltar_camera(true, p["seg"])
		return
	if not pontos.has(k):
		var msg := "linha %d: não tem Ponto de cena \"%s\" no mapa" % [p["linha"], p["ponto"]]
		if not msg in avisos:
			_avisar(msg)
		return
	var cam := jogador.camera
	if not _camera_solta:
		_camera_local = cam.transform
		_camera_solta = true
		# o jogador gira a câmera e ajusta a altura dela todo quadro; parado, ela fica livre
		jogador.set_process(false)
		jogador.set_physics_process(false)
		cam.top_level = true
	var pos: Vector3 = pontos[k]["pos"] + Vector3(0, 1.6, 0)
	var alvo := pos + Vector3(sin(pontos[k]["giro"]), -0.1, cos(pontos[k]["giro"]))
	if String(p["alvo"]) != "":
		alvo = _posicao_alvo(p["alvo"], p["linha"])
	var fim := Transform3D(Basis(), pos).looking_at(alvo, Vector3.UP)
	if caixa.pulando or p["seg"] <= 0.0:
		cam.global_transform = fim
		return
	var ini := cam.global_transform
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		cam.global_transform = ini.interpolate_with(fim, smoothstep(0.0, 1.0, t)), 0.0, 1.0, p["seg"])
	await tw.finished


func _soltar_camera(suave: bool, seg: float = 0.8) -> void:
	var cam := jogador.camera
	if suave and not caixa.pulando and seg > 0.0:
		var ini := cam.global_transform
		var fim := jogador.global_transform * _camera_local
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void:
			cam.global_transform = ini.interpolate_with(fim, smoothstep(0.0, 1.0, t)), 0.0, 1.0, seg)
		await tw.finished
	cam.top_level = false
	cam.transform = _camera_local
	_camera_solta = false
	jogador.set_process(true)
	jogador.set_physics_process(true)


func _avisar(msg: String) -> void:
	avisos.append(msg)
	avisou.emit(msg)


func _tocar_som(nome: String) -> void:
	for ext in ["wav", "ogg", "mp3"]:
		var c := "res://dados/sons/%s.%s" % [nome, ext]
		if ResourceLoader.exists(c):
			_som.stream = load(c)
			_som.play()
			return
	var msg := "som \"%s\" não existe em dados/sons" % nome
	if not msg in avisos:
		_avisar(msg)
