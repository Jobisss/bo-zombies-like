class_name Cenas
extends Node
## Cenas de diálogo no modo de teste (vale em qualquer mapa; no "Cenário de conversa" é a única coisa).
## Peças da categoria Cena do Montador. O RÓTULO de cada uma é o nome do diálogo:
##   - Pessoa / Pessoa sentada / Gato: chegou perto e olhou para ele, aparece "E: falar com <nome>".
##     A pessoa em pé vira para você enquanto conversa; a sentada gira a cadeira.
##     A sentada trabalha sozinha no lugar dela e a em pé com o mesmo rótulo de uma sentada vai
##     sentar no fim da conversa (lugares_npc.gd).
##   - Objeto de cena: mesma coisa, "E: examinar" (ponha em cima ou na frente de qualquer móvel).
##     No jogo ele some; fica só a conversa.
##   - Área de cena: entrou nela, a conversa abre sozinha (no jogo ela some).
##   - Porta trancada: o rótulo é a MARCA que abre (ex.: chave_fabiano). Sem a marca, toca
##     dados/dialogos/<marca>_trancada.txt (se existir); com ela, a porta abre.
## Cada diálogo é um arquivo de texto em dados/dialogos/<rótulo>.txt (formato em ler_texto e no README).
## Marcas (@marca) guardam o que já aconteceu na história (falou com a Gabi, pegou a chave...) e
## @se / @se_nao escolhem outra cena conforme elas. Valem até sair do teste.
## Personagens (nome bonito, cor e lado) ficam em dados/dialogos/personagens.json; os retratos em
## dados/retratos/<personagem>.png (ou <personagem>_<expressão>.png).
## Um PNG com o mesmo nome seguido de _falando anima a boca enquanto a fala aparece.

## Uma cena terminou com "@depois mapa <nome>": o main troca de mapa e começa o teste lá.
signal pediu_mapa(nome: String)
signal cena_comecou(id: String)
signal cena_acabou(id: String)

const PASTA := "res://dados/dialogos"
const RETRATOS := "res://dados/retratos"
const IDS_PESSOA := ["npc", "npc_cabelo_longo", "npc_sentado", "npc_gato"]
const IDS_CONVERSA := ["npc", "npc_cabelo_longo", "npc_sentado", "npc_gato", "objeto_cena", "porta_trancada"]
const IDS_SOMEM := ["gatilho_cena", "objeto_cena"]
## Até quantos metros do olho dá para falar/examinar.
const DIST_USAR := 2.4
## Altura do ponto que o jogador precisa olhar (m acima da base da peça).
const ALTURA_ALVO := {"npc": 1.45, "npc_cabelo_longo": 1.45, "npc_sentado": 1.2, "npc_gato": 0.35, "objeto_cena": 0.25, "porta_trancada": 1.1,
	"bancada_banheiro": 0.95}
const PALETA := ["#6F9FD8", "#D88FB0", "#7FC29B", "#E2C15B", "#B49BE0", "#E39A6B"]
const SHADER_MATRIX := """
shader_type canvas_item;
// chuva de letras verdes (procedural, sem textura)
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 tela = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 cel = vec2(14.0, 18.0);
	vec2 px = UV * tela;
	vec2 id = floor(px / cel);
	float linhas = tela.y / cel.y;
	float vel = 0.12 + h(vec2(id.x, 3.0)) * 0.35;
	float cabeca = fract(TIME * vel + h(vec2(id.x, 9.0)));
	float y = id.y / linhas;
	float atras = cabeca - y;
	if (atras < 0.0) atras += 1.0;
	float brilho = exp(-atras * 7.0);
	vec2 sub = floor(fract(px / cel) * vec2(3.0, 5.0));
	vec2 dentro = fract(px / cel);
	float borda = step(0.12, dentro.x) * step(dentro.x, 0.88) * step(0.08, dentro.y) * step(dentro.y, 0.92);
	float troca = floor(TIME * (2.0 + h(id) * 6.0));
	float bit = step(0.42, h(id * 7.0 + sub + troca)) * borda;
	vec3 cor = mix(vec3(0.25, 1.0, 0.45), vec3(0.85, 1.0, 0.9), step(atras, 0.015));
	float a = bit * brilho;
	COLOR = vec4(mix(vec3(0.0, 0.12, 0.04), cor, a), max(0.42, a * 0.95));
}
"""

## Entrar no próximo mapa vindo de branco (fim de cena com @depois mapa).
static var _chegar_branco := false
## "@depois mapa <nome> <cena>": cena que toca assim que o próximo mapa abre. O jogador aparece
## na frente de quem fala nela (a peça com o rótulo do 1º personagem) e as cenas de área do
## começo do mapa contam como vistas (a história já passou por elas).
static var _cena_chegada := ""
## Marcas da história levadas de um mapa para o outro (@depois mapa). Sem isso, cada mapa novo
## começava do zero e os colegas repetiam tudo na volta da Estase. Só vale na troca: o menu e o
## Montador (F1) começam limpos.
static var _marcas_levadas: Dictionary = {}
## Pia do banheiro: qualquer bancada_banheiro do mapa vira um lugar de lavar as mãos.
const ID_PIA := "bancada_banheiro"
const CENA_PIA := "pia"

var construtor: Construtor
var jogador: Jogador
var atirador: Atirador
var dialogo: Dialogo
## [{i, no, tipo, pos: Vector3, id, aviso}]
var alvos: Array = []
## [{i, r: Rect2, y0, y1, id, dentro}]
var areas: Array = []
## Cenas que já tocaram (as de "uma vez" não repetem).
var vistas: Dictionary = {}
## Marcas da história (@marca). Valem até sair do teste.
var marcas: Dictionary = {}
## Cena tocando agora ("" = nenhuma).
var atual := ""

var _cena: Dictionary = {}
var _quem: Dictionary = {}  # alvo com quem está conversando (para virar a pessoa)
var _aviso: Label
var _t_aviso := 0.0
var _perto: Dictionary = {}
var _personagens: Dictionary = {}
var _texturas: Dictionary = {}
var _fonte := SystemFont.new()
var _tela: ColorRect  # preto/branco por cima de tudo (acordar, teletransporte)
var _matrix: ColorRect
var _tw_tela: Tween
var _soltas: Dictionary = {}  # i -> true: peças que saíram do lote (portas abertas, pessoas que viram)
var _ocupado := false  # transição de tela em andamento
## Colegas nos lugares deles (digitar, olhar em volta, ir sentar).
var lugares: LugaresNpc
var sons: SonsCenas


## Some com as peças que só existem no Montador ANTES de juntar as malhas.
static func esconder(c: Construtor) -> void:
	for i in c.pecas.size():
		var id := String(c.pecas[i]["id"])
		if id in IDS_SOMEM:
			c._nos[i].visible = false
		elif id in IDS_CONVERSA:
			for e in c._nos[i].find_children("*", "Label3D", true, false):
				e.visible = false  # a etiqueta com o nome do diálogo é só do Montador
	LugaresNpc.preparar(c)  # cabeça e braços dos sentados ficam fora dos lotes (eles se mexem)


static func tem_cenas(c: Construtor) -> bool:
	for d in c.pecas:
		if String(d["id"]) in IDS_CONVERSA or String(d["id"]) == "gatilho_cena":
			return true
	return false


func ligar(c: Construtor, j: Jogador, at: Atirador, hud: CanvasLayer) -> void:
	construtor = c
	jogador = j
	atirador = at
	_carregar_personagens()
	for i in c.pecas.size():
		var d: Dictionary = c.pecas[i]
		var id := String(d["id"])
		var rotulo := String(d["rotulo"]).strip_edges()
		if id == ID_PIA:
			_por_pia(i, d, rotulo)
			continue
		if not (id in IDS_CONVERSA or id == "gatilho_cena"):
			continue
		if rotulo == "":
			push_warning("Peça de cena sem rótulo (sem diálogo): %s em %s" % [id, c._nos[i].global_position])
			continue
		if id == "gatilho_cena":
			var esc := c._esc(d)
			areas.append({"i": i, "r": c._pegada(d, Catalogo.aabb(id, esc)), "y0": float(d["y"]) - 0.5,
				"y1": float(d["y"]) + 2.0 * esc.y, "id": rotulo, "dentro": false})
			continue
		var no := c._nos[i]
		var aviso := "E: examinar"
		if id == "porta_trancada":
			aviso = "E: abrir a porta"
		elif id in IDS_PESSOA:
			aviso = "E: falar com %s" % nome_de(rotulo)
		if id != "porta_trancada":
			var cena := carregar_cena(rotulo)
			if String(cena.get("aviso", "")) != "":
				aviso = "E: " + String(cena["aviso"])
		alvos.append({"i": i, "no": no, "tipo": id, "giro": no.rotation.y,
			"pos": no.global_position + Vector3.UP * float(ALTURA_ALVO[id]) * c._esc(d).y,
			"id": rotulo, "aviso": aviso, "aberta": false})
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 700
	# efeitos de tela embaixo da caixa de diálogo
	_matrix = ColorRect.new()
	_matrix.name = "EfeitoMatrix"
	_matrix.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_matrix.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER_MATRIX
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_matrix.material = mat
	_matrix.visible = false
	hud.add_child(_matrix)
	_tela = ColorRect.new()
	_tela.name = "TelaCena"
	_tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.color = Color(0, 0, 0, 0)
	hud.add_child(_tela)
	_aviso = Label.new()
	_aviso.name = "AvisoCena"
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_aviso.offset_left = -360
	_aviso.offset_right = 360
	_aviso.offset_top = 70
	_aviso.offset_bottom = 110
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso.add_theme_font_override("font", _fonte)
	_aviso.add_theme_font_size_override("font_size", 20)
	_aviso.add_theme_color_override("font_color", Color("#FFF0CF"))
	_aviso.add_theme_color_override("font_outline_color", Color("#211C2B"))
	_aviso.add_theme_constant_override("outline_size", 8)
	_aviso.visible = false
	hud.add_child(_aviso)
	dialogo = Dialogo.new()
	dialogo.name = "Dialogo"
	hud.add_child(dialogo)
	dialogo.acabou.connect(_ao_acabar)
	lugares = LugaresNpc.new()
	lugares.name = "LugaresNpc"
	add_child(lugares)
	sons = SonsCenas.new()
	sons.name = "SonsCenas"
	add_child(sons)
	sons.ligar(c, j, self)
	lugares.ligar(c, j, self)
	if _chegar_branco:
		_chegar_branco = false
		_tela.color = Color(1, 1, 1, 1)
		_fade(Color(1, 1, 1, 0), 1.6)
	if not _marcas_levadas.is_empty():
		marcas = _marcas_levadas
		_marcas_levadas = {}
	if _cena_chegada != "":
		var chegada := _cena_chegada
		_cena_chegada = ""
		_chegar_na_cena.call_deferred(chegada)


## Abre o mapa já dentro de uma cena (ex.: voltar da Estase direto na sala do Fabiano).
func _chegar_na_cena(id: String) -> void:
	for a in areas:
		vistas[a["id"]] = true  # o começo da história já passou
	var quem := _primeiro_que_fala(id)
	for a in alvos:
		if String(a["id"]) == quem:
			_por_jogador_na_frente(a)
			break
	tocar(id, false, true)


## Rótulo (chave) do primeiro personagem que fala na cena, "" se só tem narração.
func _primeiro_que_fala(id: String) -> String:
	var cena := carregar_cena(id)
	for f in cena.get("falas", []):
		var nome := chave_de(String((f as Dictionary).get("nome", "")))
		if nome != "" and nome != "voce":
			return nome
	return ""


## Põe o jogador a 1,7 m da pessoa, num lugar com chão e sem parede no meio, de frente para ela.
func _por_jogador_na_frente(a: Dictionary) -> void:
	var alvo: Vector3 = a["pos"]
	var no: Node3D = a["no"]
	var frente := no.global_transform.basis.z  # a frente das pessoas é +Z
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3.FORWARD
	var espaco := jogador.get_world_3d().direct_space_state
	var chao_npc := no.global_position.y
	var melhor := Vector3.INF
	var melhor_nota := INF
	for k in 16:
		var dir := frente.rotated(Vector3.UP, TAU * k / 16.0)
		var p := Vector3(alvo.x, chao_npc, alvo.z) + dir * 1.7
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 1.0, 1)
		var chao := espaco.intersect_ray(q)
		if chao.is_empty():
			continue
		var olho := Vector3(alvo.x, chao_npc + 1.2, alvo.z)
		var pe := Vector3(p.x, (chao["position"] as Vector3).y + 1.2, p.z)
		var livre := PhysicsRayQueryParameters3D.create(olho, pe, 1)
		if not espaco.intersect_ray(livre).is_empty():
			continue
		var forma := PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.3
		cap.height = 1.2
		forma.shape = cap
		forma.collision_mask = 1
		forma.transform = Transform3D(Basis(), (chao["position"] as Vector3) + Vector3.UP * 0.9)
		if not espaco.intersect_shape(forma, 1).is_empty():
			continue
		var nota := absf(TAU * k / 16.0 - (TAU if k > 8 else 0.0))  # perto da frente da pessoa
		if nota < melhor_nota:
			melhor_nota = nota
			melhor = chao["position"]
	if melhor == Vector3.INF:
		return
	jogador.global_position = melhor + Vector3.UP * 0.05
	jogador.velocity = Vector3.ZERO
	var para := alvo - jogador.global_position
	jogador.rotation.y = atan2(-para.x, -para.z)
	var olho := jogador.global_position.y + 1.6
	jogador.definir_inclinacao(atan2(alvo.y - olho, Vector2(para.x, para.z).length()))


func desligar() -> void:
	for n in [dialogo, _aviso, _tela, _matrix]:
		if is_instance_valid(n):
			n.queue_free()
	if is_instance_valid(jogador):
		jogador.travado = false
		jogador.sentado = false
	if construtor:
		for i in _soltas:
			if int(i) < construtor._nos.size():
				construtor._refazer_no(int(i))  # portas abertas e pessoas viradas voltam como eram
		for i in construtor.pecas.size():
			var id := String(construtor.pecas[i]["id"])
			if id in IDS_SOMEM or id in IDS_CONVERSA:
				var no := construtor._nos[i]
				no.visible = true
				for e in no.find_children("*", "Label3D", true, false):
					e.visible = true
				construtor._aplicar_vis(no, construtor.pecas[i])


func _process(delta: float) -> void:
	if not is_instance_valid(jogador) or dialogo == null:
		return
	if _t_aviso > 0.0:
		_t_aviso -= delta
		if _t_aviso <= 0.0:
			_aviso.visible = false
		return
	if dialogo.ativo or _ocupado:
		_aviso.visible = false
		return
	var p := jogador.global_position
	for a in areas:
		var dentro: bool = (a["r"] as Rect2).has_point(Vector2(p.x, p.z)) and p.y >= float(a["y0"]) and p.y <= float(a["y1"])
		if dentro and not a["dentro"]:
			a["dentro"] = true
			if tocar(String(a["id"]), true):
				return
		elif not dentro:
			a["dentro"] = false
	_perto = _alvo_na_frente()
	_aviso.visible = not _perto.is_empty()
	if _aviso.visible:
		_aviso.text = String(_perto["aviso"])


## O alvo mais perto que está na frente da câmera.
func _alvo_na_frente() -> Dictionary:
	var cam := jogador.camera
	if cam == null:
		return {}
	var olho := cam.global_position
	var frente := -cam.global_basis.z
	var melhor: Dictionary = {}
	var melhor_d := DIST_USAR
	for a in alvos:
		if a["aberta"] or a.get("oculto", false):
			continue
		var para: Vector3 = (a["pos"] as Vector3) - olho
		var dist := para.length()
		if dist > melhor_d or dist < 0.01:
			continue
		# bem perto vale olhar mais de lado
		var minimo := 0.55 if dist > 1.0 else 0.2
		if frente.dot(para / dist) < minimo:
			continue
		if not _da_para_ver(olho, a["pos"], dist):
			continue
		melhor = a
		melhor_d = dist
	return melhor


## Nada (parede, porta) entre o olho e o alvo. O próprio alvo pode bater: vale até 0,6 m antes dele.
func _da_para_ver(olho: Vector3, alvo: Vector3, dist: float) -> bool:
	var q := PhysicsRayQueryParameters3D.create(olho, alvo, 1, [jogador.get_rid()])
	var r := jogador.get_world_3d().direct_space_state.intersect_ray(q)
	return r.is_empty() or olho.distance_to(r["position"]) > dist - 0.6


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_E and not _perto.is_empty() and dialogo and not dialogo.ativo and not _ocupado:
		if usar(_perto):
			get_viewport().set_input_as_handled()


## E num alvo: conversa, examina ou tenta abrir a porta.
func usar(a: Dictionary) -> bool:
	if a["tipo"] == "porta_trancada":
		var marca := String(a["id"])
		if marcas.has(marca):
			_abrir_porta(a)
			return true
		sons.tocar("porta_trancada")
		if not tocar(marca + "_trancada", false, true, true):
			_avisar("Trancada.")
		return true
	_quem = a
	if not tocar(String(a["id"]), false):
		_quem = {}
		return false
	if a["tipo"] == ID_PIA:
		_abrir_torneira(a)
	return true


## A pia entra como alvo (sem rótulo = cena "pia"). A peça não some nem sai do lote.
func _por_pia(i: int, d: Dictionary, rotulo: String) -> void:
	var cena_id := rotulo if rotulo != "" else CENA_PIA
	var cena := carregar_cena(cena_id)
	if cena.is_empty():
		return
	var no := construtor._nos[i]
	var aviso := "E: lavar as mãos"
	if String(cena.get("aviso", "")) != "":
		aviso = "E: " + String(cena["aviso"])
	alvos.append({"i": i, "no": no, "tipo": ID_PIA, "giro": no.rotation.y,
		"pos": no.global_transform * Vector3(0, float(ALTURA_ALVO[ID_PIA]), 0),
		"id": cena_id, "aviso": aviso, "aberta": false})


var _agua: MeshInstance3D

## Filete de água saindo da torneira (Catalogo._partes_bancada_banheiro) até o fundo da cuba.
func _abrir_torneira(a: Dictionary) -> void:
	_fechar_torneira()
	var no: Node3D = a["no"]
	var cil := CylinderMesh.new()
	cil.top_radius = 0.012
	cil.bottom_radius = 0.016
	cil.height = 0.27
	cil.radial_segments = 6
	cil.rings = 1
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.72, 0.9, 1.0, 0.75)
	cil.material = mat
	_agua = MeshInstance3D.new()
	_agua.name = "AguaPia"
	_agua.mesh = cil
	_agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(_agua)
	_agua.position = Vector3(0, 0.995, -0.08)
	_agua.scale = Vector3(1, 0.05, 1)
	var tw := _agua.create_tween()
	tw.tween_property(_agua, "scale", Vector3.ONE, 0.25)
	tw.tween_property(_agua, "scale:x", 0.8, 0.18)
	tw.tween_property(_agua, "scale:x", 1.0, 0.18)
	tw.set_loops(0)
	# respingo no fundo da cuba (aparece mesmo olhando de cima, quando o filete some atrás da bica)
	var disco := CylinderMesh.new()
	disco.top_radius = 0.06
	disco.bottom_radius = 0.075
	disco.height = 0.012
	disco.radial_segments = 8
	disco.rings = 1
	disco.material = mat
	var resp := MeshInstance3D.new()
	resp.name = "Respingo"
	resp.mesh = disco
	resp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_agua.add_child(resp)
	resp.position = Vector3(0, -0.13, 0)
	var tr := resp.create_tween().set_loops(0)
	tr.tween_property(resp, "scale", Vector3(1.25, 1, 1.25), 0.16)
	tr.tween_property(resp, "scale", Vector3(0.85, 1, 0.85), 0.16)
	if sons:
		sons.tocar("agua")


func _fechar_torneira() -> void:
	if is_instance_valid(_agua):
		_agua.queue_free()
	_agua = null


## Toca o diálogo "id". de_area: veio de uma Área de cena (aí, sem @repetir, toca só uma vez).
## forcar: toca mesmo se já tocou. quieto: não avisa se o arquivo não existe. Devolve true se começou.
func tocar(id: String, de_area: bool = false, forcar: bool = false, quieto: bool = false, _fundo: int = 0) -> bool:
	var cena := carregar_cena(id)
	if cena.is_empty():
		if not quieto:
			_avisar("Diálogo não encontrado: dados/dialogos/%s.txt" % id)
		return false
	# @se / @se_nao: outra cena conforme as marcas
	if _fundo < 8:
		for cond in cena["condicoes"]:
			if marcas.has(String(cond["marca"])) == bool(cond["tem"]):
				return tocar(String(cond["vai"]), de_area, true, quieto, _fundo + 1)
	var uma_vez: bool = cena["uma_vez"] if cena["uma_vez"] is bool else de_area
	if uma_vez and vistas.has(id) and not forcar:
		return false
	if (cena["falas"] as Array).is_empty() and (cena["depois"] as Dictionary).is_empty():
		if not quieto:
			_avisar("Diálogo vazio: dados/dialogos/%s.txt" % id)
		return false
	vistas[id] = true
	for m in cena["marcar"]:
		marcas[m] = true
	for m in cena["desmarcar"]:
		marcas.erase(m)
	atual = id
	_cena = cena
	_travar(true)
	_aviso.visible = false
	_aplicar_efeitos(cena)
	_virar_quem_fala(true)
	cena_comecou.emit(id)
	if (cena["falas"] as Array).is_empty():
		_ao_acabar.call_deferred("")
	else:
		dialogo.tocar(cena["falas"])
	return true


func _aplicar_efeitos(cena: Dictionary) -> void:
	var ef: Array = cena["efeitos"]
	_matrix.visible = ef.has("matrix")
	if ef.has("acordar"):
		# acordando: tela preta, pisca e abre; o jogador está sentado olhando para a mesa
		jogador.sentado = true
		jogador.definir_inclinacao(-0.55)
		_tela.color = Color(0, 0, 0, 1)
		if _tw_tela:
			_tw_tela.kill()
		_tw_tela = create_tween()
		_tw_tela.tween_interval(0.6)
		_tw_tela.tween_property(_tela, "color:a", 0.25, 0.9)
		_tw_tela.tween_property(_tela, "color:a", 0.85, 0.35)
		_tw_tela.tween_property(_tela, "color:a", 0.0, 1.2)
	var olhar := String(cena.get("olhar", ""))
	if olhar != "":
		for a in alvos:
			if String(a["id"]) == olhar and not a.get("oculto", false):
				_virar_jogador_para(a["pos"])
				break


func _ao_acabar(proxima: String) -> void:
	var cena := _cena
	var id := atual
	atual = ""
	_cena = {}
	_matrix.visible = false
	_fechar_torneira()
	cena_acabou.emit(id)
	if lugares:
		lugares.depois_da_cena(cena)
	if proxima != "" and proxima.to_lower() != "fim":
		if tocar(proxima, false, true):
			return
	var depois: Dictionary = cena.get("depois", {})
	if String(depois.get("tipo", "")) == "cena" and tocar(String(depois["valor"]), false, true):
		return
	_virar_quem_fala(false)
	_quem = {}
	jogador.sentado = false  # levanta (se estava sentado acordando)
	match String(depois.get("tipo", "")):
		"mapa":
			# teletransporte: tela fica branca e o main troca de mapa
			_ocupado = true
			sons.tocar("luz_branca")
			_fade(Color(1, 1, 1, 1), 1.4, func() -> void:
				_chegar_branco = true
				_cena_chegada = String(depois.get("cena", ""))
				_marcas_levadas = marcas.duplicate()
				_ocupado = false
				pediu_mapa.emit(String(depois["valor"])))
		"inicio":
			# volta para o Início do jogador (ex.: "voltar para a mesa e fingir que nada aconteceu")
			_ocupado = true
			_fade(Color(0, 0, 0, 1), 0.9, func() -> void:
				jogador.global_position = construtor.posicao_inicio()
				jogador.rotation.y = construtor.giro_inicio()
				jogador.velocity = Vector3.ZERO
				_fade(Color(0, 0, 0, 0), 1.0, func() -> void:
					_ocupado = false
					_travar(false)))
		_:
			_travar(false)


func _fade(cor: Color, tempo: float, depois: Callable = Callable()) -> void:
	if _tw_tela:
		_tw_tela.kill()
	_tw_tela = create_tween()
	_tw_tela.tween_property(_tela, "color", cor, tempo)
	if depois.is_valid():
		_tw_tela.tween_callback(depois)


## A pessoa em pé vira para o jogador enquanto conversa e depois volta (a sentada gira a cadeira).
func _virar_quem_fala(virar: bool) -> void:
	if _quem.is_empty() or String(_quem["tipo"]) not in ["npc", "npc_cabelo_longo", "npc_gato", "npc_sentado"]:
		return
	var no: Node3D = _quem["no"]
	if not is_instance_valid(no) or not is_instance_valid(jogador):
		return
	if lugares and lugares.controla(no):
		lugares.conversar(no, virar)
		return
	if String(_quem["tipo"]) == "npc_sentado":
		return
	if not _soltas.has(_quem["i"]):
		_soltas[_quem["i"]] = true
		construtor.soltar_malhas(no)  # sai do lote para poder girar
	var alvo_giro: float = _quem["giro"]
	if virar:
		var para := jogador.global_position - no.global_position
		alvo_giro = atan2(para.x, para.z)  # o +Z da peça é a frente
	var atual_giro := no.rotation.y
	var tw := no.create_tween()
	tw.tween_property(no, "rotation:y", atual_giro + wrapf(alvo_giro - atual_giro, -PI, PI), 0.35)


func _virar_jogador_para(p: Vector3) -> void:
	var para := p - jogador.global_position
	var giro := atan2(-para.x, -para.z)  # a frente do jogador é -Z
	var tw := jogador.create_tween()
	tw.tween_interval(2.6)  # depois de abrir os olhos
	tw.tween_property(jogador, "rotation:y", jogador.rotation.y + wrapf(giro - jogador.rotation.y, -PI, PI), 0.9) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_method(jogador.definir_inclinacao, jogador.inclinacao(), 0.08, 0.9)


func _abrir_porta(a: Dictionary) -> void:
	a["aberta"] = true
	sons.tocar("porta_abre")
	var no: Node3D = a["no"]
	_soltas[a["i"]] = true
	construtor.soltar_malhas(no)
	for f in no.find_children("*", "CollisionShape3D", true, false):
		(f as CollisionShape3D).set_deferred("disabled", true)
	var tw := no.create_tween()
	tw.tween_property(no, "position:y", no.position.y - 2.4, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: no.visible = false)
	_avisar("A porta abriu.")


func _travar(v: bool) -> void:
	if is_instance_valid(jogador):
		jogador.travado = v
	if is_instance_valid(atirador):
		atirador.bloqueado = v


func _avisar(texto: String) -> void:
	if texto.begins_with("Diálogo"):
		push_warning(texto)
	if is_instance_valid(_aviso):
		_aviso.text = texto
		_aviso.visible = true
		_t_aviso = 2.5


# ------------------------------------------------------------------ arquivos
## Lê dados/dialogos/<id>.txt. Devolve {} se não existe.
func carregar_cena(id: String) -> Dictionary:
	var caminho := PASTA.path_join(id + ".txt")
	if not FileAccess.file_exists(caminho):
		return {}
	return ler_texto(FileAccess.get_file_as_string(caminho))


## Formato (uma fala por linha; linhas com # são comentário):
##   Fabiano: Oi.                       fala (o lado vem do personagens.json)
##   Fabiano (direita): Oi.             fala do lado direito
##   Fabiano [bravo]: Oi.               usa o retrato fabiano_bravo.png
##   : Choveu a noite toda.             narração (sem retrato)
##   - Vamos -> outra_cena              opção da fala de cima (vai para dados/dialogos/outra_cena.txt)
##   - Agora não                        opção que só continua
##   @uma_vez   @repetir                toca uma vez só / toda vez
##   @marca chave_fabiano               guarda uma marca da história (quando a cena começa)
##   @desmarca chave_fabiano            tira a marca
##   @se chave_fabiano -> outra         se tem a marca, toca "outra" no lugar desta
##   @se_nao falou_gabi -> outra        se NÃO tem a marca, toca "outra"
##   @depois mapa referencia_terreo     no fim, tela branca e troca de mapa (e começa o jogo lá)
##   @depois cena outra_cena            no fim, emenda outra cena
##   @depois inicio                     no fim, tela preta e volta para o Início do jogador
##   @efeito matrix                     chuva de letras verdes durante a cena
##   @efeito acordar                    começa de olho fechado, sentado, e abre os olhos
##   @olhar coronel                     vira o jogador para a peça com esse rótulo
##   @gesto renatinho entregando        a pessoa faz a animação junto com a PRÓXIMA fala (docs/animacoes.md)
##   @som chave                         toca o som junto com a PRÓXIMA fala (docs/sons.md)
##   @aviso olhar a tela                texto do "E: ..." quando chega perto
func ler_texto(texto: String) -> Dictionary:
	var cena := {"falas": [], "uma_vez": null, "depois": {}, "aviso": "", "marcar": [], "desmarcar": [],
		"condicoes": [], "efeitos": [], "olhar": ""}
	var falas: Array = cena["falas"]
	var juntos := {}  # @gesto e @som esperando a próxima fala
	var re := RegEx.new()
	re.compile("^([^:\\[\\(]+?)\\s*(?:\\[([^\\]]*)\\])?\\s*(?:\\(([^)]*)\\))?\\s*:\\s*(.*)$")
	for bruta in texto.split("\n"):
		if not juntos.is_empty() and int(juntos["n"]) < falas.size():
			(falas[juntos["n"]] as Dictionary).merge(juntos["o_que"], true)
			juntos = {}
		var l := bruta.strip_edges()
		if l == "" or l.begins_with("#") or l.begins_with("//"):
			continue
		if l.begins_with("@"):
			var partes := l.substr(1).replace("->", " -> ").replace(":", " ").strip_edges().split(" ", false)
			if partes.is_empty():
				continue
			match partes[0].to_lower():
				"uma_vez", "umavez", "uma":
					cena["uma_vez"] = true
				"repetir", "sempre":
					cena["uma_vez"] = false
				"depois":
					if partes.size() >= 4:
						cena["depois"] = {"tipo": partes[1].to_lower(), "valor": partes[2], "cena": partes[3]}
					elif partes.size() >= 3:
						cena["depois"] = {"tipo": partes[1].to_lower(), "valor": partes[2]}
					elif partes.size() == 2:
						cena["depois"] = {"tipo": partes[1].to_lower(), "valor": ""}
				"aviso":
					cena["aviso"] = " ".join(partes.slice(1))
				"marca", "marcar":
					for m in partes.slice(1):
						(cena["marcar"] as Array).append(m)
				"desmarca", "desmarcar":
					for m in partes.slice(1):
						(cena["desmarcar"] as Array).append(m)
				"se", "se_nao", "senao":
					var seta := partes.find("->")
					if seta == 2 and partes.size() >= 4:
						(cena["condicoes"] as Array).append({"marca": partes[1], "tem": partes[0].to_lower() == "se",
							"vai": partes[3]})
				"efeito":
					for e in partes.slice(1):
						(cena["efeitos"] as Array).append(e.to_lower())
				"gesto", "som":
					if juntos.is_empty():
						juntos = {"n": falas.size(), "o_que": {}}
					if partes[0].to_lower() == "som" and partes.size() >= 2:
						juntos["o_que"]["som"] = partes[1]
					elif partes.size() >= 3:
						juntos["o_que"]["gesto"] = [partes[1], partes[2]]
				"olhar":
					if partes.size() >= 2:
						cena["olhar"] = partes[1]
			continue
		if l.begins_with("- ") or l.begins_with("* ") or l == "-":
			if falas.is_empty():
				continue
			var o := l.substr(1).strip_edges()
			var vai := ""
			var seta := o.rfind("->")
			if seta >= 0:
				vai = o.substr(seta + 2).strip_edges()
				o = o.substr(0, seta).strip_edges()
			var ultima: Dictionary = falas[falas.size() - 1]
			if not ultima.has("opcoes"):
				ultima["opcoes"] = []
			(ultima["opcoes"] as Array).append({"texto": o, "vai": vai})
			continue
		if l.begins_with(":"):
			falas.append({"nome": "", "lado": "", "texto": l.substr(1).strip_edges(), "retrato": null})
			continue
		var m := re.search(l)
		if m == null or m.get_string(1).length() > 24:
			falas.append({"nome": "", "lado": "", "texto": l, "retrato": null})
			continue
		falas.append(_fala(m.get_string(1).strip_edges(), m.get_string(2).strip_edges(),
			m.get_string(3).strip_edges(), m.get_string(4)))
	if not juntos.is_empty() and int(juntos["n"]) < falas.size():
		(falas[juntos["n"]] as Dictionary).merge(juntos["o_que"], true)
	return cena


func _fala(quem: String, expressao: String, lado_txt: String, texto: String) -> Dictionary:
	var chave := chave_de(quem)
	var p := _personagem(chave, quem)
	var lado := String(p["lado"])
	match lado_txt.to_lower():
		"esquerda", "esq", "e":
			lado = "esquerda"
		"direita", "dir", "d":
			lado = "direita"
	var tex: Texture2D = null
	var falando: Texture2D = null
	if not (p["retrato"] is bool and p["retrato"] == false):
		var caminho := ""
		if expressao != "":
			caminho = RETRATOS.path_join("%s_%s.png" % [chave, chave_de(expressao)])
			tex = _textura(caminho)
		if tex == null and p["retrato"] is String and String(p["retrato"]) != "":
			caminho = String(p["retrato"])
			tex = _textura(caminho)
		if tex == null:
			caminho = RETRATOS.path_join(chave + ".png")
			tex = _textura(caminho)
		if tex != null and caminho.get_extension().to_lower() == "png":
			falando = _textura(caminho.get_basename() + "_falando.png")
	return {"nome": p["nome"], "cor": p["cor"], "lado": lado, "texto": texto.strip_edges(),
		"retrato": tex, "retrato_falando": falando, "expressao": chave_de(expressao), "voz": p["voz"]}


## "Você" -> "voce", "Dona Maria" -> "dona_maria".
static func chave_de(nome: String) -> String:
	var s := nome.strip_edges().to_lower()
	var de := "áàâãäéèêëíìîïóòôõöúùûüç"
	var para := "aaaaaeeeeiiiiooooouuuuc"
	for k in de.length():
		s = s.replace(de[k], para[k])
	return s.replace(" ", "_")


## Nome bonito de quem tem o diálogo "rotulo": o personagem com esse nome (bia) ou
## com o começo dele (fabiano_2 -> fabiano).
func nome_de(rotulo: String) -> String:
	if _personagens.is_empty():
		_carregar_personagens()
	var chave := chave_de(rotulo)
	if _personagens.has(chave):
		return String(_personagens[chave].get("nome", rotulo))
	var base := chave.get_slice("_", 0)
	return String(_personagens.get(base, {}).get("nome", base.capitalize()))


func _carregar_personagens() -> void:
	var caminho := PASTA.path_join("personagens.json")
	if not FileAccess.file_exists(caminho):
		return
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	if dados is Dictionary:
		for k in dados:
			if dados[k] is Dictionary:
				_personagens[chave_de(String(k))] = dados[k]


## {nome, cor: Color, lado, retrato (caminho, "" ou false)} do personagem.
func _personagem(chave: String, nome_escrito: String) -> Dictionary:
	if _personagens.is_empty():
		_carregar_personagens()
	var p: Dictionary = _personagens.get(chave_de(chave), {})
	var padrao_cor := Color(PALETA[absi(hash(chave_de(chave))) % PALETA.size()])
	var cor := padrao_cor
	if p.has("cor"):
		cor = Color.from_string(String(p["cor"]), padrao_cor)
	var lado := String(p.get("lado", "direita" if chave_de(chave) in ["voce", "eu"] else "esquerda"))
	return {"nome": String(p.get("nome", nome_escrito)), "cor": cor, "lado": lado,
		"retrato": p.get("retrato", ""),
		"voz": float(p.get("voz", 0.85 + absi(hash(chave_de(chave))) % 5 * 0.08))}


## Carrega uma imagem: importada pelo Godot ou, se acabou de ser posta na pasta, direto do PNG.
func _textura(caminho: String) -> Texture2D:
	if _texturas.has(caminho):
		return _texturas[caminho]
	var tex: Texture2D = null
	if ResourceLoader.exists(caminho):
		tex = load(caminho) as Texture2D
	elif FileAccess.file_exists(caminho):
		var img := Image.load_from_file(ProjectSettings.globalize_path(caminho))
		if img:
			tex = ImageTexture.create_from_image(img)
	_texturas[caminho] = tex
	return tex
