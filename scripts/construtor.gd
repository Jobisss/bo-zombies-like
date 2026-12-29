class_name Construtor
extends Node3D
## Montador de Mapa: vista 3D (câmera que gira) ou de cima, com grade e andares.
##
## Ferramentas:
##   Colocar     — clique coloca, arrastar repete, Shift+arrastar preenche uma área/fila.
##   Selecionar  — clique escolhe peças (Shift soma), arrastar move, arrastar no vazio faz caixa de seleção.
##   Sala        — arraste um retângulo: cria piso + paredes em volta.
## Tudo pode ser desfeito (Ctrl+Z) e refeito (Ctrl+Y).
##
## O mapa é uma lista de dicionários salvos em JSON:
##   id, x, y, z, giro (graus), rot (giro em quartos de volta, para mapas antigos),
##   variante, preco, rotulo, sx, sy, sz (escala), cor ("" = cor normal).

signal estado_mudou
signal aviso(texto: String)

enum Ferramenta { COLOCAR, SELECIONAR, SALA }

## Grade em metros. 0 = livre (sem encaixe).
const PASSOS: Array[float] = [1.0, 0.5, 0.25, 0.1, 0.05, 0.0, 2.0]
const TAM_GRADE := 40
## Altura de um andar (parede 3 m). Andar 0 = térreo, andar 1 começa em 3 m...
## Andares negativos são subsolos: -1 começa em -3 m, -2 em -6 m.
const ALTURA_ANDAR := 3.0
const FOLGA_CABECA := 2.3  # m: escada com topo acima disso (abaixo do terreno) abre o terreno
const MAX_ANDARES := 10  # térreo + 9 andares
const MIN_ANDAR := -3
const MAX_HISTORICO := 120
const MAX_PREENCHER := 600
const COR_FANTASMA := Color(0.3, 0.8, 1.0, 0.5)
const COR_SELECAO := Color(1.0, 0.82, 0.2, 0.45)
const COR_SOBRE := Color(1.0, 1.0, 1.0, 0.25)
const COR_APAGAR := Color(1.0, 0.25, 0.3, 0.45)

var camera: Camera3D
var raiz_mapa: Node3D
var ativo := true
var ferramenta := Ferramenta.COLOCAR

# ---- pincel (o que a ferramenta Colocar põe no mapa)
var peca_atual := "parede"
var variante := 0
var giro := 0.0
var escala := Vector3.ONE
var cor := ""
var preco := 0
var rotulo := ""

var elevacao := 0.0
## Textura do pincel ("" = cor lisa).
var textura := ""
## Quantos degraus a escada do pincel tem (vale para o tamanho que ela tiver).
var degraus := 12
## Cor da parte de baixo da laje (o teto de quem está embaixo). "" = igual ao resto da laje.
var cor_teto := ""
## Vão/porta do pincel de parede (ab_tipo "" = parede inteira)
var ab_tipo := ""
var ab_w := 0.9
var ab_h := 2.1
var ab_off := 0.0
var ab_y := 0.0
## Andar de cima no Montador: 0 = escondido, 1 = fantasma fraco, 2 = fantasma forte (tecla U).
var ver_andar_cima := 0
const OPACIDADE_ANDAR_CIMA: Array[float] = [0.0, 0.15, 0.4]
var _mat_andar_cima: StandardMaterial3D
## Câmera livre (tecla M): voa por dentro das salas. Botão do meio olha, WASD anda, Z/C desce/sobe.
var camera_livre := false
var _olho := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.0
const VEL_LIVRE := 5.0
## Paredes entre a câmera e o centro da vista ficam transparentes e não pegam clique (tecla K).
var cortar_paredes := true
## Altura mínima (m) para uma peça contar como "parede" no corte.
const ALTURA_CORTE := 1.6
var _cortadas: Dictionary = {}
var _mat_corte: StandardMaterial3D
var passo := 1.0
## Quando ligado, a peça pousa em cima da peça que está sob o mouse (teclado na mesa, monitor na bancada...).
var empilhar := true
## Ímã (tecla J): a peça encosta sozinha nas bordas e cantos das peças vizinhas (até IMA_DIST).
var ima := true
const IMA_DIST := 0.5
var _ima_cache: Array = []  # [{r: Rect2, y0, y1}] das peças, refeito quando o mapa muda
var _ima_versao := -1
## Passo do giro (tecla R). Shift+R gira para o outro lado.
var passo_giro := 90.0
const PASSOS_GIRO: Array[float] = [90.0, 45.0, 15.0, 5.0, 1.0]
## Carimbo: peças copiadas que viram o pincel (cada clique coloca o grupo todo de novo).
var grupo: Array = []
var grupo_giro := 0.0
var _fantasma_grupo: Node3D
var _giro_txt := ""
var _giro_txt_t := 0.0
## Altura onde a peça vai pousar agora (mostrada no rodapé).
var altura_pouso := 0.0
var pecas: Array[Dictionary] = []
var estilo_ps1 := false
## Mapa de cenário (cenas.gd): no teste só anda e conversa, sem armas, pontos nem criaturas.
var modo_cena := false
var selecao: Array[int] = []
## true quando há mudança não salva.
var sujo := false
## true quando há mudança desde o último salvamento automático.
var sujo_auto := false
## Aumenta a cada mudança no mapa ou na visibilidade (as sombras se refazem quando muda).
var versao := 0

## true = vista 3D em perspectiva; false = vista de cima.
var vista_3d := true
var alvo := Vector3.ZERO
var orbita := deg_to_rad(35.0)
var inclinacao := deg_to_rad(50.0)
var distancia := 22.0
## Preenchido pelo main: devolve true quando o mouse está sobre o painel.
var mouse_sobre_ui: Callable = func() -> bool: return false

var _nos: Array[Node3D] = []
var _fantasma: Node3D
var _grade: MeshInstance3D
## Grade vertical desenhada na face da parede quando a peça é de parede (ar-condicionado, cortina...).
var _grade_parede: MeshInstance3D
var _grade_parede_chave := ""
var _mat_fantasma: StandardMaterial3D
var _mat_selecao: StandardMaterial3D
var _mat_sobre: StandardMaterial3D
var _mat_apagar: StandardMaterial3D
var _caixa_previa: MeshInstance3D
var _overlay: Control
var _historico: Array = []
var _refazer: Array = []
var _ultima_marca := ""
var _ultima_marca_t := -10.0
var _area_copia: Array = []
var _sobre := -1

# ---- arrastos
enum Arrasto { NADA, PINTAR, APAGAR, PREENCHER, SALA, MOVER, CAIXA, ALCA }
var _arrasto := Arrasto.NADA
var _ini_celula := Vector3.ZERO
var _ini_tela := Vector2.ZERO
var _ultimo_clique := Vector2(-1000, -1000)
var _ultima_celula := Vector3(INF, INF, INF)
var _mover_origens: Array = []
## Alças de tamanho (peça selecionada sozinha): cantos e meio das bordas mudam largura/fundo,
## a alça de cima muda a altura. A borda do outro lado fica parada.
var _alca: Dictionary = {}
var _alca_sobre := -1
const ALCA_RAIO := 11.0
var _mover_plano_y := 0.0
var _previa: Array = []


func _ready() -> void:
	raiz_mapa = Node3D.new()
	raiz_mapa.name = "Mapa"
	add_child(raiz_mapa)

	camera = Camera3D.new()
	camera.size = 24.0
	camera.far = 300.0
	camera.fov = 55.0
	add_child(camera)
	camera.make_current()

	_mat_fantasma = _mat_translucido(COR_FANTASMA)
	_mat_selecao = _mat_translucido(COR_SELECAO)
	_mat_sobre = _mat_translucido(COR_SOBRE)
	_mat_apagar = _mat_translucido(COR_APAGAR)
	_mat_andar_cima = _mat_translucido(Color(0.55, 0.75, 1.0, 0.15))
	_mat_andar_cima.no_depth_test = false
	_mat_corte = _mat_translucido(Color(0.8, 0.85, 0.95, 0.12))

	_caixa_previa = MeshInstance3D.new()
	_caixa_previa.mesh = BoxMesh.new()
	_caixa_previa.material_override = _mat_translucido(Color(0.3, 0.8, 1.0, 0.25))
	_caixa_previa.visible = false
	add_child(_caixa_previa)

	var camada := CanvasLayer.new()
	camada.layer = -1
	add_child(camada)
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_desenhar_overlay)
	camada.add_child(_overlay)

	_criar_grade()
	_grade_parede = MeshInstance3D.new()
	_grade_parede.name = "GradeParede"
	var mat_gp := StandardMaterial3D.new()
	mat_gp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_gp.albedo_color = Color(0.3, 0.85, 1.0, 0.75)
	mat_gp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_gp.no_depth_test = true
	_grade_parede.material_override = mat_gp
	_grade_parede.visible = false
	add_child(_grade_parede)
	_posicionar_camera()
	escolher_peca(peca_atual)


func _mat_translucido(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _criar_grade() -> void:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in range(-TAM_GRADE, TAM_GRADE + 1):
		im.surface_add_vertex(Vector3(i, 0, -TAM_GRADE))
		im.surface_add_vertex(Vector3(i, 0, TAM_GRADE))
		im.surface_add_vertex(Vector3(-TAM_GRADE, 0, i))
		im.surface_add_vertex(Vector3(TAM_GRADE, 0, i))
	im.surface_end()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.45, 0.5, 0.6, 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_grade = MeshInstance3D.new()
	_grade.name = "Grade"
	_grade.mesh = im
	_grade.material_override = mat
	add_child(_grade)


# ================================================================ pincel
func escolher_peca(id: String) -> void:
	if not Catalogo.pecas().has(id):
		return
	sair_do_carimbo()
	peca_atual = id
	variante = 0
	escala = Vector3.ONE
	cor = ""
	textura = ""
	var def: Dictionary = Catalogo.pecas()[id]
	# "degraus" também guarda a quantidade das peças com "qtd" (ex.: spots no trilho)
	degraus = int(def["qtd"]["padrao"]) if def.has("qtd") else 12
	cor_teto = ""
	preco = int(def.get("preco_padrao", 0))
	rotulo = String(def.get("rotulo_padrao", ""))
	if ferramenta != Ferramenta.COLOCAR and ferramenta != Ferramenta.SALA:
		set_ferramenta(Ferramenta.COLOCAR)
	_refazer_fantasma()
	estado_mudou.emit()


func escolher_variante(i: int) -> void:
	aplicar_prop("variante", i)


func ciclar_variante() -> void:
	var id := _id_alvo()
	if id == "":
		return
	var def: Dictionary = Catalogo.pecas()[id]
	if def.has("variantes"):
		var atual: int = pecas[selecao[0]]["variante"] if not selecao.is_empty() else variante
		aplicar_prop("variante", (atual + 1) % def["variantes"].size())


func _refazer_fantasma() -> void:
	if _fantasma:
		_fantasma.queue_free()
	_fantasma = Catalogo.criar_no(peca_atual, variante, false, escala, _cor_ou_null(cor), textura, degraus)
	if cor_teto != "" and Catalogo.pecas()[peca_atual].get("teto", false):
		_por_teto(_fantasma, peca_atual, escala, cor_teto)
	if ab_tipo != "" and peca_atual == "parede":
		Catalogo.abrir_vao(_fantasma, escala, ab_tipo, ab_w, ab_h, ab_off, false, ab_y)
	for filho in _fantasma.find_children("*", "MeshInstance3D", true, false):
		(filho as MeshInstance3D).material_override = _mat_fantasma
	for filho in _fantasma.find_children("*", "Label3D", true, false):
		(filho as Label3D).visible = false
	_fantasma.visible = false
	add_child(_fantasma)


## Pinta a parte de baixo da laje (o teto visto do andar de baixo) com outra cor.
static func _por_teto(no: Node3D, id: String, esc: Vector3, cor_hex: String) -> void:
	var caixa := Catalogo.aabb(id, esc)
	var mi := MeshInstance3D.new()
	mi.name = "Teto"
	var m := BoxMesh.new()
	m.size = Vector3(caixa.size.x, 0.01, caixa.size.z)
	mi.mesh = m
	mi.position = Vector3(caixa.get_center().x, caixa.position.y - 0.004, caixa.get_center().z)
	mi.material_override = Catalogo.material(Color(cor_hex))
	mi.set_meta("luz_ignorar_caixa", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(mi)


static func _cor_ou_null(c: String) -> Variant:
	return Color(c) if c != "" and Color.html_is_valid(c) else null


func set_ferramenta(f: int) -> void:
	if f != Ferramenta.COLOCAR:
		sair_do_carimbo()
	ferramenta = f
	if f != Ferramenta.SELECIONAR:
		_set_selecao([])
	_arrasto = Arrasto.NADA
	_caixa_previa.visible = false
	estado_mudou.emit()


# ================================================================ câmera
func _posicionar_camera() -> void:
	alvo.y = elevacao
	if _grade:
		_grade.position.y = elevacao + 0.02
	if vista_3d and camera_livre:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.position = _olho
		camera.rotation = Vector3(_pitch, _yaw, 0)
		_atualizar_corte()
		return
	if vista_3d:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		var off := Vector3(sin(orbita) * cos(inclinacao), sin(inclinacao), cos(orbita) * cos(inclinacao)) * distancia
		camera.position = alvo + off
		camera.look_at(alvo, Vector3.UP)
		_atualizar_corte()
	else:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.position = Vector3(alvo.x, elevacao + 60.0, alvo.z)
		camera.rotation_degrees = Vector3(-90, 0, 0)


func _frente_livre() -> Vector3:
	return Basis.from_euler(Vector3(_pitch, _yaw, 0)) * Vector3.FORWARD


## Liga/desliga a câmera livre. Começa onde a câmera está, olhando para o mesmo lugar.
func alternar_camera_livre() -> void:
	if not vista_3d:
		vista_3d = true
		_posicionar_camera()
	camera_livre = not camera_livre
	if camera_livre:
		_olho = camera.position
		_yaw = orbita
		_pitch = -inclinacao
	else:
		# volta a girar em volta de um ponto 6 m à frente
		var frente := _frente_livre()
		distancia = 6.0
		alvo = _olho + frente * distancia
		orbita = _yaw
		inclinacao = clampf(-_pitch, deg_to_rad(8), deg_to_rad(89))
		elevacao_para_alvo()
	_posicionar_camera()
	aviso.emit("Câmera livre: botão do meio olha, WASD anda, Z/C desce/sobe, roda vai para a frente. M sai." if camera_livre else "Câmera girando em volta do centro.")
	estado_mudou.emit()


## Ao sair da câmera livre o centro fica na altura do andar atual.
func elevacao_para_alvo() -> void:
	alvo.y = elevacao


## Paredes (peças altas) que cortam a linha entre a câmera e o centro da vista.
func _calcular_corte() -> Dictionary:
	var r := {}
	if not cortar_paredes or not ativo or not vista_3d or camera_livre or camera == null:
		return r
	var origem := camera.position
	var fim := alvo + Vector3(0, 1.0, 0)
	for i in pecas.size():
		var d := pecas[i]
		if not _visivel_no_editor(d):
			continue
		var caixa := Catalogo.aabb(d["id"], _esc(d))
		if caixa.size.y < ALTURA_CORTE:
			continue
		var inv := _transform(d).affine_inverse()
		if caixa.grow(0.3).intersects_segment(inv * origem, inv * fim) != null:
			r[i] = true
	return r


func _atualizar_corte() -> void:
	var novo := _calcular_corte()
	if novo == _cortadas:
		return
	var mudaram := {}
	for i in novo:
		mudaram[i] = true
	for i in _cortadas:
		mudaram[i] = true
	_cortadas = novo
	for i in mudaram:
		if i < _nos.size():
			_aplicar_vis(_nos[i], pecas[i], _cortadas.has(i))


func alternar_corte() -> void:
	cortar_paredes = not cortar_paredes
	_atualizar_corte()
	aviso.emit("Paredes na frente da câmera: %s" % ("transparentes" if cortar_paredes else "normais"))
	estado_mudou.emit()


func alternar_vista() -> void:
	vista_3d = not vista_3d
	_posicionar_camera()
	estado_mudou.emit()


## Q / E sobem 25 cm; com grade fina (menor que 25 cm), sobem 5 cm.
func _passo_altura() -> float:
	return 0.25 if passo >= 0.25 or passo == 2.0 else 0.05


func set_passo(p: float) -> void:
	passo = p
	estado_mudou.emit()


func _zoom(f: float) -> void:
	if vista_3d and camera_livre:
		_olho += _frente_livre() * (0.8 if f < 1.0 else -0.8)
	elif vista_3d:
		distancia = clampf(distancia * f, 1.5, 120.0)
	else:
		camera.size = clampf(camera.size * f, 4.0, 90.0)
	_posicionar_camera()


func _eixos() -> Array:
	if vista_3d:
		return [Vector3(cos(orbita), 0, -sin(orbita)), Vector3(-sin(orbita), 0, -cos(orbita))]
	return [Vector3.RIGHT, Vector3.FORWARD]


## Centraliza a câmera na seleção (ou no cursor).
func focar() -> void:
	if camera_livre and not selecao.is_empty():
		var c := Vector3.ZERO
		for i in selecao:
			c += _pos(pecas[i])
		c /= selecao.size()
		c.y += 1.0
		_olho = c - _frente_livre() * 3.5
		_posicionar_camera()
		return
	if not selecao.is_empty():
		var c := Vector3.ZERO
		for i in selecao:
			c += _pos(pecas[i])
		alvo = c / selecao.size()
	else:
		var p: Variant = _ponto_no_plano()
		if p != null:
			alvo = p
	_posicionar_camera()


## Depois de abrir um mapa: vai para o andar com mais peças e mira a câmera no meio delas.
func enquadrar_mapa() -> void:
	if pecas.is_empty():
		return
	var conta := {}
	for d in pecas:
		var n := int(floor(d["y"] / ALTURA_ANDAR + 0.001))
		conta[n] = conta.get(n, 0) + 1
	var melhor: int = conta.keys()[0]
	for n in conta:
		if conta[n] > conta[melhor]:
			melhor = n
	var soma := Vector3.ZERO
	var qtd := 0
	for d in pecas:
		if int(floor(d["y"] / ALTURA_ANDAR + 0.001)) == melhor:
			soma += Vector3(d["x"], 0, d["z"])
			qtd += 1
	elevacao = clampi(melhor, MIN_ANDAR, MAX_ANDARES - 1) * ALTURA_ANDAR
	alvo = Vector3(soma.x / qtd, elevacao, soma.z / qtd)
	_posicionar_camera()
	_atualizar_visibilidade()
	estado_mudou.emit()


# ================================================================ andares
func andar() -> int:
	return int(floor(elevacao / ALTURA_ANDAR + 0.001))


## Vai para o andar n (altura = n × 3 m). O que fica acima desse andar some no Montador.
func ir_para_andar(n: int) -> void:
	elevacao = clampi(n, MIN_ANDAR, MAX_ANDARES - 1) * ALTURA_ANDAR
	_posicionar_camera()
	_atualizar_visibilidade()
	estado_mudou.emit()


## Sobe (n > 0) ou desce o mapa inteiro n andares (3 m cada). A câmera vai junto. Dá para desfazer.
func mover_mapa_andares(n: int) -> void:
	if n == 0 or pecas.is_empty():
		return
	var d := n * ALTURA_ANDAR
	var menor := INF
	var maior := -INF
	for p in pecas:
		menor = minf(menor, p["y"])
		maior = maxf(maior, p["y"])
	if menor + d < MIN_ANDAR * ALTURA_ANDAR - 0.01 or maior + d > (MAX_ANDARES - 1) * ALTURA_ANDAR + ALTURA_ANDAR:
		aviso.emit("Não dá: o mapa passaria do limite de andares.")
		return
	_marcar()
	var nova := pecas.duplicate(true)
	for p in nova:
		p["y"] = snappedf(p["y"] + d, 0.0001)
	_restaurar(nova)
	elevacao = clampf(elevacao + d, MIN_ANDAR * ALTURA_ANDAR, (MAX_ANDARES - 1) * ALTURA_ANDAR)
	alvo.y += d
	_posicionar_camera()
	_atualizar_visibilidade()
	estado_mudou.emit()
	aviso.emit("Mapa inteiro %s %d andar(es)." % ["subiu" if n > 0 else "desceu", absi(n)])


func _mudar_altura(d: float) -> void:
	var antes := andar()
	elevacao = clampf(elevacao + d, MIN_ANDAR * ALTURA_ANDAR, MAX_ANDARES * ALTURA_ANDAR - 0.25)
	_posicionar_camera()
	if andar() != antes:
		_atualizar_visibilidade()
	estado_mudou.emit()


func _limite_visivel() -> float:
	return (andar() + 1) * ALTURA_ANDAR - 0.01


## Buracos no terreno (o chão de grama em 0 m): em cima de cada escada que vem do subsolo
## e chega no térreo. Retângulos no plano XZ (x, z, largura, profundidade).
## Também fura em cima de piso rebaixado: piso ou laje entre 0 e -3 m (um "fosso" no térreo).
## Um subsolo inteiro (piso em -3 m) não fura: o terreno vira o teto dele.
## Cada buraco: {"r": Rect2 no plano XZ, "fundo": profundidade da parede de terra em volta
## (0 = sem parede, quando embaixo é um subsolo de verdade)}.
func buracos_no_terreno() -> Array:
	var por_fundo := {}
	for d in pecas:
		if d["y"] > -0.01:
			continue
		var caixa := Catalogo.aabb(d["id"], _esc(d))
		if Catalogo.pecas()[d["id"]].get("colisao", "") == "rampa":
			# fura quando quem está no topo da escada bateria a cabeça no terreno (topo a menos de
			# FOLGA_CABECA abaixo do 0). Escada inteira lá embaixo, entre dois subsolos: não fura.
			if d["y"] + caixa.end.y < -FOLGA_CABECA:
				continue
		elif d["id"] in ["chao", "laje"]:
			if d["y"] <= -ALTURA_ANDAR + 0.01:
				continue
		else:
			continue
		var fundo := 0.0 if d["y"] <= -ALTURA_ANDAR + 0.01 else snappedf(-d["y"], 0.01)
		if not por_fundo.has(fundo):
			por_fundo[fundo] = [] as Array[Rect2]
		por_fundo[fundo].append(_pegada(d, caixa))
	var lista: Array = []
	var fundos := por_fundo.keys()
	fundos.sort()
	for fundo in fundos:
		for r in _juntar_retangulos(por_fundo[fundo]):
			lista.append({"r": r, "fundo": fundo})
	return lista


## Retângulo que a peça ocupa no chão (plano XZ), já girada.
func _pegada(d: Dictionary, caixa: AABB) -> Rect2:
	var t := _transform(d)
	var menor := Vector2(INF, INF)
	var maior := Vector2(-INF, -INF)
	for cx in [caixa.position.x, caixa.end.x]:
		for cz in [caixa.position.z, caixa.end.z]:
			var p := t * Vector3(cx, 0, cz)
			menor = menor.min(Vector2(p.x, p.z))
			maior = maior.max(Vector2(p.x, p.z))
	return Rect2(menor, maior - menor)


## Junta retângulos vizinhos que formam um retângulo maior (menos pedaços de terreno).
static func _juntar_retangulos(lista: Array[Rect2]) -> Array[Rect2]:
	var r: Array[Rect2] = []
	for b in lista:
		var nova := Rect2(snappedf(b.position.x, 0.01), snappedf(b.position.y, 0.01),
			snappedf(b.size.x, 0.01), snappedf(b.size.y, 0.01))
		if not r.has(nova):
			r.append(nova)
	var mudou := true
	while mudou:
		mudou = false
		for i in r.size():
			for j in range(i + 1, r.size()):
				var a := r[i]
				var b := r[j]
				var lado_x := is_equal_approx(a.position.y, b.position.y) and is_equal_approx(a.end.y, b.end.y) \
					and (is_equal_approx(a.end.x, b.position.x) or is_equal_approx(b.end.x, a.position.x))
				var lado_z := is_equal_approx(a.position.x, b.position.x) and is_equal_approx(a.end.x, b.end.x) \
					and (is_equal_approx(a.end.y, b.position.y) or is_equal_approx(b.end.y, a.position.y))
				if lado_x or lado_z or a.encloses(b) or b.encloses(a):
					r[i] = a.merge(b)
					r.remove_at(j)
					mudou = true
					break
			if mudou:
				break
	return r


func _visivel_no_editor(d: Dictionary) -> bool:
	return d["y"] < _limite_visivel()


## Peça do andar logo acima do atual (aparece como fantasma quando ver_andar_cima > 0).
func _no_andar_de_cima(d: Dictionary) -> bool:
	return d["y"] >= _limite_visivel() and d["y"] < _limite_visivel() + ALTURA_ANDAR


func _fantasma_de_cima(d: Dictionary) -> bool:
	return ativo and ver_andar_cima > 0 and _no_andar_de_cima(d)


## Mostra a peça normal ou como fantasma azul translúcido (só no Montador).
func _aplicar_vis(no: Node3D, d: Dictionary, cortada: bool = false) -> void:
	var normal := (not ativo) or _visivel_no_editor(d)
	var modo := ""
	if not normal and _fantasma_de_cima(d):
		modo = "cima"
	elif normal and cortada and ativo:
		modo = "corte"
	no.visible = normal or modo != ""
	if String(no.get_meta("fantasma", "")) == modo:
		return
	no.set_meta("fantasma", modo)
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if modo != "":
			if not m.has_meta("mat"):
				m.set_meta("mat", m.material_override)
			m.material_override = _mat_andar_cima if modo == "cima" else _mat_corte
		elif m.has_meta("mat"):
			m.material_override = m.get_meta("mat")
			m.remove_meta("mat")
	for l in no.find_children("*", "Label3D", true, false):
		(l as Label3D).visible = modo == ""


func ciclar_andar_cima() -> void:
	definir_andar_cima((ver_andar_cima + 1) % OPACIDADE_ANDAR_CIMA.size())
	aviso.emit("Andar de cima: %s" % ["escondido", "fantasma fraco", "fantasma forte"][ver_andar_cima])


func definir_andar_cima(n: int) -> void:
	ver_andar_cima = clampi(n, 0, OPACIDADE_ANDAR_CIMA.size() - 1)
	_mat_andar_cima.albedo_color.a = OPACIDADE_ANDAR_CIMA[ver_andar_cima]
	_atualizar_visibilidade()
	estado_mudou.emit()


func _atualizar_visibilidade() -> void:
	versao += 1
	_cortadas = _calcular_corte()
	for i in _nos.size():
		_aplicar_vis(_nos[i], pecas[i], _cortadas.has(i))
	var nova: Array[int] = []
	for i in selecao:
		if _visivel_no_editor(pecas[i]):
			nova.append(i)
	if nova.size() != selecao.size():
		_set_selecao(nova)


# ================================================================ loop
func _process(delta: float) -> void:
	if not ativo:
		return
	if not _digitando() and not Input.is_key_pressed(KEY_CTRL):
		var v := Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
			v.x -= 1.0
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
			v.x += 1.0
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
			v.y += 1.0
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
			v.y -= 1.0
		if vista_3d and camera_livre:
			var sobe := 0.0
			if Input.is_physical_key_pressed(KEY_C):
				sobe += 1.0
			if Input.is_physical_key_pressed(KEY_Z):
				sobe -= 1.0
			if v != Vector2.ZERO or sobe != 0.0:
				var rapido := VEL_LIVRE * (2.5 if Input.is_key_pressed(KEY_SHIFT) else 1.0) * delta
				var base := Basis.from_euler(Vector3(_pitch, _yaw, 0))
				_olho += (base * Vector3.RIGHT * v.x + _frente_livre() * v.y + Vector3.UP * sobe) * rapido
				_posicionar_camera()
			v = Vector2.ZERO
		if v != Vector2.ZERO:
			var vel := (distancia * 0.7 if vista_3d else camera.size * 0.8) * delta
			if Input.is_key_pressed(KEY_SHIFT):
				vel *= 2.5
			var e := _eixos()
			alvo += (e[0] * v.x + e[1] * v.y) * vel
			_posicionar_camera()

	var sobre_ui: bool = mouse_sobre_ui.call()
	_fantasma.visible = false
	if _fantasma_grupo:
		_fantasma_grupo.visible = false
	_giro_txt_t -= delta
	var novo_sobre := -1
	if not sobre_ui and _arrasto == Arrasto.NADA:
		if ferramenta == Ferramenta.SELECIONAR or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			novo_sobre = pegar_na_tela(get_viewport().get_mouse_position())
	if ferramenta == Ferramenta.COLOCAR and not sobre_ui \
			and _arrasto in [Arrasto.NADA, Arrasto.PINTAR]:
		var encaixe := _encaixe(get_viewport().get_mouse_position()) if grupo.is_empty() else {}
		var pouso: Variant = null if not encaixe.is_empty() else _ponto_colocar()
		if not encaixe.is_empty():
			_fantasma.visible = true
			_fantasma.position = encaixe["pos"] + Vector3(0, encaixe["alt"], 0)
			_fantasma.rotation.y = deg_to_rad(encaixe["giro"])
		elif pouso != null and _fantasma_grupo != null:
			_fantasma_grupo.visible = true
			_fantasma_grupo.position = pouso
			_fantasma_grupo.rotation.y = deg_to_rad(grupo_giro)
			if not is_equal_approx(altura_pouso, (pouso as Vector3).y):
				altura_pouso = (pouso as Vector3).y
				estado_mudou.emit()
		elif pouso != null:
			_fantasma.visible = true
			_fantasma.position = pouso
			_fantasma.rotation.y = deg_to_rad(giro)
			if not is_equal_approx(altura_pouso, (pouso as Vector3).y):
				altura_pouso = (pouso as Vector3).y
				estado_mudou.emit()
	_grade_parede.visible = ferramenta == Ferramenta.COLOCAR and not sobre_ui and _fantasma.visible \
			and _grade_parede_chave != "" and (_peca_de_parede() or _peca_de_teto()) and grupo.is_empty() \
			and not _encaixe(get_viewport().get_mouse_position()).is_empty()
	var alca_agora := -1
	if not sobre_ui and _arrasto == Arrasto.NADA:
		alca_agora = _alca_na_tela(get_viewport().get_mouse_position())
		if alca_agora != -1:
			novo_sobre = -1
	if alca_agora != _alca_sobre:
		_alca_sobre = alca_agora
		Input.set_default_cursor_shape(Input.CURSOR_DRAG if alca_agora != -1 else Input.CURSOR_ARROW)
	if novo_sobre != _sobre:
		_sobre = novo_sobre
		_atualizar_destaques()
	_overlay.queue_redraw()


func _ponto_no_plano(altura: float = NAN) -> Variant:
	var mp := get_viewport().get_mouse_position()
	var origem := camera.project_ray_origin(mp)
	var dir := camera.project_ray_normal(mp)
	return Plane(Vector3.UP, elevacao if is_nan(altura) else altura).intersects_ray(origem, dir)


func _celula(p: Vector3) -> Vector3:
	return Vector3(snappedf(p.x, passo), elevacao, snappedf(p.z, passo))


## Onde a ferramenta Colocar põe a peça: em cima da peça sob o mouse (se "empilhar" estiver ligado
## e o mouse estiver sobre o tampo dela) ou no chão do andar.
func _ponto_colocar(tela: Variant = null) -> Variant:
	var mp: Vector2 = tela if tela != null else get_viewport().get_mouse_position()
	if empilhar:
		var r := _raio_pecas(mp, true)
		if r["i"] != -1 and r["topo"]:
			var p: Vector3 = r["ponto"]
			return _com_ima(Vector3(snappedf(p.x, passo), r["y_topo"], snappedf(p.z, passo)))
	var plano: Variant = Plane(Vector3.UP, elevacao).intersects_ray(camera.project_ray_origin(mp), camera.project_ray_normal(mp))
	if plano == null:
		return null
	return _com_ima(_celula(plano))


## Ímã: puxa a peça do pincel para encostar (ou alinhar) as bordas com a peça vizinha mais perto,
## em X e em Z separados. Parede encostando em parede fecha o canto certinho.
func _com_ima(pos: Vector3) -> Vector3:
	if not ima or not grupo.is_empty() or Catalogo.pecas()[peca_atual].get("especial", "") != "":
		return pos
	var d := _pincel(pos)
	var caixa := Catalogo.aabb(peca_atual, _esc(d))
	var desl := _ima_desl(_pegada(d, caixa), pos.y + caixa.position.y, pos.y + caixa.end.y, caixa.size.y < 0.3, [])
	return pos + Vector3(desl.x, 0, desl.y)


## Caixas (no chão) de todas as peças, para o ímã. Piso/laje guarda quais bordas são "de fora"
## (sem outro piso encostado): só essas puxam paredes e móveis.
func _ima_lista() -> Array:
	if _ima_versao == versao:
		return _ima_cache
	_ima_versao = versao
	_ima_cache.clear()
	for i in pecas.size():
		var o := pecas[i]
		if o["id"] in ["marcador_zona", "spawn_jogador", "ponto_nascimento"]:
			continue
		var c := Catalogo.aabb(o["id"], _esc(o))
		var base: float = o["y"] + float(o.get("alt", 0.0))
		_ima_cache.append({"i": i, "r": _pegada(o, c), "y0": base + c.position.y, "y1": base + c.end.y,
			"chato": c.size.y < 0.3, "bordas": [true, true, true, true]})
	# bordas de dentro dos pisos (emendas): outro piso na mesma altura encostado do outro lado
	var chatos := _ima_cache.filter(func(e: Dictionary) -> bool: return e["chato"])
	for e in chatos:
		var r: Rect2 = e["r"]
		for f in chatos:
			if f == e or absf(float(f["y1"]) - float(e["y1"])) > 0.05:
				continue
			var q: Rect2 = f["r"]
			var sobre_z := minf(r.end.y, q.end.y) - maxf(r.position.y, q.position.y) > 0.1
			var sobre_x := minf(r.end.x, q.end.x) - maxf(r.position.x, q.position.x) > 0.1
			if sobre_z and absf(q.end.x - r.position.x) < 0.03:
				e["bordas"][0] = false
			if sobre_z and absf(q.position.x - r.end.x) < 0.03:
				e["bordas"][1] = false
			if sobre_x and absf(q.end.y - r.position.y) < 0.03:
				e["bordas"][2] = false
			if sobre_x and absf(q.position.y - r.end.y) < 0.03:
				e["bordas"][3] = false
	return _ima_cache


## Bordas (valores no eixo 0 = X ou 1 = Z) das peças perto do retângulo, que o ímã pode usar.
func _ima_bordas(minha: Rect2, y0: float, y1: float, sou_chato: bool, ignorar: Array, eixo: int) -> Array:
	var lista: Array = []
	var perto := minha.grow(IMA_DIST)
	for o in _ima_lista():
		if o["i"] in ignorar:
			continue
		if o["y1"] < y0 - 0.05 or o["y0"] > y1 + 0.05:
			continue  # outro andar / outra altura
		var r: Rect2 = o["r"]
		if not perto.intersects(r) or r.is_equal_approx(minha):
			continue
		var bordas: Array = o["bordas"]
		var usa_todas: bool = sou_chato or not o["chato"]
		if usa_todas or bordas[eixo * 2]:
			lista.append(r.position[eixo])
		if usa_todas or bordas[eixo * 2 + 1]:
			lista.append(r.end[eixo])
	return lista


## Ímã ao arrastar a seleção: o grupo todo encosta nas vizinhas (as peças do grupo não contam).
func _ima_mover(desl: Vector3) -> Vector3:
	var uniao := Rect2()
	var y0 := INF
	var y1 := -INF
	var chato := true
	for k in selecao.size():
		var d := pecas[selecao[k]]
		var c := Catalogo.aabb(d["id"], _esc(d))
		var o: Vector3 = _mover_origens[k] + desl
		var r := _pegada({"x": o.x, "y": d["y"], "z": o.z, "giro": d["giro"], "alt": d.get("alt", 0.0)}, c)
		uniao = r if k == 0 else uniao.merge(r)
		y0 = minf(y0, o.y + c.position.y)
		y1 = maxf(y1, o.y + c.end.y)
		chato = chato and c.size.y < 0.3
	var v := _ima_desl(uniao, y0, y1, chato, selecao)
	return Vector3(v.x, 0, v.y)


## Quanto mover (X, Z) para a borda mais perto encostar/alinhar. Zero quando não tem nada perto.
func _ima_desl(minha: Rect2, y0: float, y1: float, sou_chato: bool, ignorar: Array) -> Vector2:
	var res := Vector2.ZERO
	for eixo in 2:
		var melhor := INF
		var deles := _ima_bordas(minha, y0, y1, sou_chato, ignorar, eixo)
		for a in [minha.position[eixo], minha.end[eixo]]:
			for b in deles:
				var dl: float = b - a
				if absf(dl) <= IMA_DIST and absf(dl) < absf(melhor):
					melhor = dl
		if melhor != INF:
			res[eixo] = melhor
	return res


## Raio do mouse contra as peças. Devolve {i, ponto, topo (acertou a face de cima), y_topo}.
## sem_pisos: no modo de empilhar, pisos e lajes contam como chão normal.
func _raio_pecas(mp: Vector2, sem_pisos: bool = false) -> Dictionary:
	var origem := camera.project_ray_origin(mp)
	var dir := camera.project_ray_normal(mp)
	var res := {"i": -1, "ponto": Vector3.ZERO, "topo": false, "y_topo": 0.0}
	var melhor_d := INF
	var todos: Array = []
	for i in pecas.size():
		var d := pecas[i]
		if not _visivel_no_editor(d) or _cortadas.has(i):
			continue
		if sem_pisos and d["id"] in ["chao", "laje", "marcador_zona", "spawn_jogador", "ponto_nascimento"]:
			continue
		var t := _transform(d)
		var inv := t.affine_inverse()
		var caixa := Catalogo.aabb(d["id"], _esc(d))
		var hit: Variant = caixa.grow(0.01).intersects_ray(inv * origem, inv.basis * dir)
		if hit == null:
			continue
		var mundo: Vector3 = t * (hit as Vector3)
		# a caixa inteira só filtra: quem decide são as partes de verdade. Assim o clique passa
		# pelo vão entre os pés da mesa e pega o gaveteiro embaixo dela.
		var parte: Variant = _raio_partes(i, origem, dir)
		if parte is bool:
			continue  # tem partes e o raio passou entre elas
		if parte is Vector3:
			mundo = parte
			hit = inv * mundo
		var dist := mundo.distance_to(origem)
		if not sem_pisos and d["id"] in ["chao", "laje", "marcador_zona"]:
			dist += 0.5
		todos.append([dist, i])
		if dist < melhor_d:
			melhor_d = dist
			res = {"i": i, "ponto": mundo, "topo": (hit as Vector3).y >= caixa.end.y - 0.02,
				"y_topo": snappedf(d["y"] + float(d.get("alt", 0.0)) + caixa.end.y, 0.001)}
	todos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	res["todos"] = todos.map(func(a: Array) -> int: return a[1])
	return res

## Raio contra as malhas da peça i, cada uma na sua caixa. Devolve o ponto mais perto (mundo),
## false se a peça tem malhas e o raio não acerta nenhuma, ou null se ela não tem malha.
func _raio_partes(i: int, origem: Vector3, dir: Vector3) -> Variant:
	if i >= _nos.size() or not is_instance_valid(_nos[i]):
		return null
	var achou := false
	var melhor := INF
	var ponto := Vector3.ZERO
	for mi: MeshInstance3D in _nos[i].find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not (mi.visible or mi.has_meta("agrupada")):
			continue
		achou = true
		var inv := mi.global_transform.affine_inverse()
		var h: Variant = mi.get_aabb().grow(0.01).intersects_ray(inv * origem, inv.basis * dir)
		if h == null:
			continue
		var m: Vector3 = mi.global_transform * (h as Vector3)
		var dd := m.distance_to(origem)
		if dd < melhor:
			melhor = dd
			ponto = m
	if not achou:
		return null
	return ponto if melhor < INF else false


## Índice da peça sob o ponto da tela (a mais próxima da câmera), ou -1.
func pegar_na_tela(mp: Vector2) -> int:
	return _raio_pecas(mp)["i"]


## Clique para selecionar: clicar de novo no mesmo lugar, com uma peça só selecionada, passa para
## a peça de trás (o gaveteiro dentro da mesa, a cadeira atrás do vidro). Volta à primeira no fim.
func pegar_clique(mp: Vector2) -> int:
	var r := _raio_pecas(mp)
	var i: int = r["i"]
	var todos: Array = r.get("todos", [])
	if i != -1 and selecao.size() == 1 and mp.distance_to(_ultimo_clique) < 6.0 and todos.size() > 1:
		var k := todos.find(selecao[0])
		if k != -1:
			i = todos[(k + 1) % todos.size()]
	_ultimo_clique = mp
	return i



# ================================================================ entrada
## Só um campo de texto (nome, busca, número) segura o teclado. Botão ou lista clicada não trava o WASD.
func _digitando() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit


func _unhandled_input(event: InputEvent) -> void:
	if not ativo:
		return
	# mexeu ou clicou no mapa: solta o campo de texto do painel (o WASD volta na hora)
	if (event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed)) \
			and get_viewport().gui_get_focus_owner() != null:
		get_viewport().gui_release_focus()
	if event is InputEventMouseButton:
		_mouse_botao(event)
	elif event is InputEventMouseMotion:
		_mouse_movimento(event)
	elif event is InputEventKey and event.pressed:
		_tecla(event)


func _mouse_botao(event: InputEventMouseButton) -> void:
	if event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				var lado := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
				if event.shift_pressed:
					girar(15.0 * lado)
				elif event.ctrl_pressed:
					girar(1.0 * lado)
				else:
					_zoom(0.9 if lado > 0.0 else 1.1)
				get_viewport().set_input_as_handled()
				estado_mudou.emit()
				return
	if event.button_index == MOUSE_BUTTON_LEFT and event.alt_pressed:
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if mouse_sobre_ui.call():
				return
			get_viewport().gui_release_focus()
			_inicio_esquerdo(event)
		else:
			_fim_esquerdo()
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			if mouse_sobre_ui.call():
				return
			get_viewport().gui_release_focus()
			_marcar()
			_arrasto = Arrasto.APAGAR
			_apagar_sob_mouse()
		elif _arrasto == Arrasto.APAGAR:
			_arrasto = Arrasto.NADA


func _inicio_esquerdo(event: InputEventMouseButton) -> void:
	var ponto: Variant = _ponto_no_plano()
	match ferramenta:
		Ferramenta.COLOCAR:
			if grupo.is_empty():
				var encaixe := _encaixe(event.position)
				if not encaixe.is_empty():
					colocar_na_parede(encaixe)
					return
			var pouso: Variant = _ponto_colocar()
			if pouso == null:
				return
			if not grupo.is_empty():
				adicionar_varias(_lista_grupo(pouso))
				return
			_ini_celula = pouso
			if event.shift_pressed:
				_arrasto = Arrasto.PREENCHER
				_atualizar_previa()
			else:
				_marcar()
				_arrasto = Arrasto.PINTAR
				_ultima_celula = _ini_celula
				colocar(_ini_celula, false)
		Ferramenta.SALA:
			if ponto == null:
				return
			_ini_celula = _celula_sala(ponto)
			_arrasto = Arrasto.SALA
			_atualizar_previa()
		Ferramenta.SELECIONAR:
			var k_alca := _alca_na_tela(event.position)
			if k_alca != -1:
				_comecar_alca(k_alca)
				return
			var i := pegar_clique(event.position)
			if i == -1:
				if not event.shift_pressed:
					_set_selecao([])
				_arrasto = Arrasto.CAIXA
				_ini_tela = event.position
				return
			if event.shift_pressed or event.ctrl_pressed:
				var nova := selecao.duplicate()
				if i in nova:
					nova.erase(i)
				else:
					nova.append(i)
				_set_selecao(nova)
				return
			if not i in selecao:
				_set_selecao([i])
			# começa a mover
			_mover_plano_y = pecas[i]["y"]
			var p: Variant = _ponto_no_plano(_mover_plano_y)
			if p == null:
				return
			_ini_celula = p
			_mover_origens.clear()
			for j in selecao:
				_mover_origens.append(_pos(pecas[j]))
			_arrasto = Arrasto.MOVER
			_marcar()


func _fim_esquerdo() -> void:
	match _arrasto:
		Arrasto.PREENCHER:
			adicionar_varias(_previa)
		Arrasto.SALA:
			adicionar_varias(_previa)
		Arrasto.CAIXA:
			_selecionar_caixa(_ini_tela, get_viewport().get_mouse_position())
		Arrasto.MOVER:
			_mover_origens.clear()
		Arrasto.ALCA:
			_alca.clear()
			_atualizar_destaques()
	_arrasto = Arrasto.NADA
	_previa.clear()
	_caixa_previa.visible = false
	estado_mudou.emit()


func _mouse_movimento(event: InputEventMouseMotion) -> void:
	var girar: bool = (event.button_mask & MOUSE_BUTTON_MASK_MIDDLE) or \
		((event.button_mask & MOUSE_BUTTON_MASK_LEFT) and event.alt_pressed)
	if girar:
		if vista_3d and camera_livre:
			_yaw -= event.relative.x * 0.005
			_pitch = clampf(_pitch - event.relative.y * 0.005, -1.5, 1.5)
		elif vista_3d and not event.shift_pressed:
			orbita -= event.relative.x * 0.006
			inclinacao = clampf(inclinacao + event.relative.y * 0.006, deg_to_rad(8), deg_to_rad(89))
		else:
			var escala_pan := (distancia if vista_3d else camera.size) * 0.0016
			var e := _eixos()
			alvo += (-e[0] * event.relative.x + e[1] * event.relative.y) * escala_pan
		_posicionar_camera()
		return
	match _arrasto:
		Arrasto.PINTAR:
			var p: Variant = _ponto_colocar()
			if p != null:
				var cel: Vector3 = p
				if not cel.is_equal_approx(_ultima_celula):
					_ultima_celula = cel
					colocar(cel, false)
		Arrasto.APAGAR:
			_apagar_sob_mouse()
		Arrasto.PREENCHER, Arrasto.SALA:
			_atualizar_previa()
		Arrasto.ALCA:
			_arrastar_alca(event.position, event.alt_pressed)
		Arrasto.MOVER:
			var p: Variant = _ponto_no_plano(_mover_plano_y)
			if p == null:
				return
			var desl: Vector3 = (p as Vector3) - _ini_celula
			desl = Vector3(snappedf(desl.x, passo), 0, snappedf(desl.z, passo))
			if ima and not event.alt_pressed:
				desl += _ima_mover(desl)
			for k in selecao.size():
				var i: int = selecao[k]
				var o: Vector3 = _mover_origens[k] + desl
				pecas[i]["x"] = o.x
				pecas[i]["z"] = o.z
				_nos[i].position = o
			_sujar()


func _tecla(event: InputEventKey) -> void:
	var ctrl := event.ctrl_pressed or event.meta_pressed
	if ctrl:
		match event.keycode:
			KEY_Z:
				if event.shift_pressed:
					refazer()
				else:
					desfazer()
			KEY_Y:
				refazer()
			KEY_C:
				copiar()
			KEY_V:
				colar()
			KEY_D:
				duplicar()
			KEY_A:
				selecionar_tudo()
			_:
				return
		get_viewport().set_input_as_handled()
		return
	if event.echo and not event.keycode in [KEY_Q, KEY_E, KEY_PAGEUP, KEY_PAGEDOWN]:
		return
	match event.keycode:
		KEY_1:
			set_ferramenta(Ferramenta.COLOCAR)
		KEY_2:
			set_ferramenta(Ferramenta.SELECIONAR)
		KEY_3:
			set_ferramenta(Ferramenta.SALA)
		KEY_R:
			girar(-passo_giro if event.shift_pressed else passo_giro)
		KEY_T:
			ciclar_variante()
		KEY_G:
			passo = PASSOS[(PASSOS.find(passo) + 1) % PASSOS.size()]
		KEY_E, KEY_PAGEUP:
			if event.shift_pressed:
				ir_para_andar(andar() + 1)
			elif not selecao.is_empty():
				mover_selecao(Vector3(0, _passo_altura(), 0))
			else:
				_mudar_altura(_passo_altura())
		KEY_Q, KEY_PAGEDOWN:
			if event.shift_pressed:
				ir_para_andar(andar() - 1)
			elif not selecao.is_empty():
				mover_selecao(Vector3(0, -_passo_altura(), 0))
			else:
				_mudar_altura(-_passo_altura())
		KEY_V:
			alternar_vista()
		KEY_Z:
			if not camera_livre:
				orbita -= PI / 4.0
				_posicionar_camera()
		KEY_C:
			if not camera_livre:
				orbita += PI / 4.0
				_posicionar_camera()
		KEY_M:
			alternar_camera_livre()
		KEY_K:
			alternar_corte()
		KEY_F:
			focar()
		KEY_U:
			ciclar_andar_cima()
		KEY_J:
			ima = not ima
			aviso.emit("Ímã (encostar nas peças vizinhas): %s" % ("ligado" if ima else "desligado"))
			estado_mudou.emit()
		KEY_H:
			empilhar = not empilhar
			aviso.emit("Empilhar em cima de outras peças: %s" % ("ligado" if empilhar else "desligado"))
		KEY_P:
			conta_gotas()
		KEY_DELETE, KEY_BACKSPACE, KEY_X:
			apagar_selecao()
		KEY_ESCAPE:
			if _arrasto != Arrasto.NADA:
				_arrasto = Arrasto.NADA
				_caixa_previa.visible = false
				_previa.clear()
			elif not selecao.is_empty():
				_set_selecao([])
			elif not grupo.is_empty():
				sair_do_carimbo()
			else:
				return
		_:
			return
	get_viewport().set_input_as_handled()
	estado_mudou.emit()


# ================================================================ histórico
## Guarda o mapa antes de uma mudança. Mudanças seguidas com a mesma etiqueta
## (ex.: arrastar um controle de tamanho) viram um passo só.
func _marcar(etiqueta: String = "") -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	if etiqueta != "" and etiqueta == _ultima_marca and agora - _ultima_marca_t < 1.5:
		_ultima_marca_t = agora
		return
	_ultima_marca = etiqueta
	_ultima_marca_t = agora
	_historico.append(pecas.duplicate(true))
	if _historico.size() > MAX_HISTORICO:
		_historico.pop_front()
	_refazer.clear()


func desfazer() -> void:
	if _historico.is_empty():
		aviso.emit("Nada para desfazer.")
		return
	_refazer.append(pecas.duplicate(true))
	_restaurar(_historico.pop_back())


func refazer() -> void:
	if _refazer.is_empty():
		aviso.emit("Nada para refazer.")
		return
	_historico.append(pecas.duplicate(true))
	_restaurar(_refazer.pop_back())


## Refaz todos os nós das peças (por exemplo depois de trocar o tipo de luz, que troca os materiais).
func reconstruir_tudo() -> void:
	var sel := selecao.duplicate()
	var tinha_edicao := sujo
	var aguardava_autosave := sujo_auto
	_restaurar(pecas.duplicate(true))
	sujo = tinha_edicao
	sujo_auto = aguardava_autosave
	_set_selecao(sel)


func _restaurar(lista: Array) -> void:
	_ultima_marca = ""
	_set_selecao([])
	_limpar_nos()
	for d in lista:
		_adicionar(d)
	_sujar()
	estado_mudou.emit()


func pode_desfazer() -> bool:
	return not _historico.is_empty()


func pode_refazer() -> bool:
	return not _refazer.is_empty()


func _sujar() -> void:
	versao += 1
	sujo = true
	sujo_auto = true


# ================================================================ editar o mapa
func _pos(d: Dictionary) -> Vector3:
	# "alt": altura extra de peça de parede (o "y" continua sendo o chão do andar dela)
	return Vector3(d["x"], d["y"] + float(d.get("alt", 0.0)), d["z"])


func _esc(d: Dictionary) -> Vector3:
	return Vector3(d["sx"], d["sy"], d["sz"])


func _transform(d: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(d["giro"])), _pos(d))


func _pincel(pos: Vector3) -> Dictionary:
	return _normalizar({
		"id": peca_atual, "x": pos.x, "y": pos.y, "z": pos.z, "giro": giro,
		"variante": variante, "preco": preco, "rotulo": rotulo,
		"sx": escala.x, "sy": escala.y, "sz": escala.z, "cor": cor,
		"textura": textura if Catalogo.aceita_textura(peca_atual) else "",
		"degraus": degraus,
		"cor_teto": cor_teto if Catalogo.pecas()[peca_atual].get("teto", false) else "",
		"ab_tipo": ab_tipo, "ab_w": ab_w, "ab_h": ab_h, "ab_off": ab_off, "ab_y": ab_y,
	})


func _existe_igual(d: Dictionary) -> bool:
	for outro in pecas:
		if outro["id"] == d["id"] and is_equal_approx(outro["x"], d["x"]) \
				and is_equal_approx(outro["y"], d["y"]) and is_equal_approx(outro["z"], d["z"]) \
				and is_equal_approx(float(outro.get("alt", 0.0)), float(d.get("alt", 0.0))) \
				and is_equal_approx(fposmod(outro["giro"] - d["giro"], 360.0), 0.0):
			return true
	return false


# ================================================================ peças de parede
func _peca_de_parede() -> bool:
	return Catalogo.pecas()[peca_atual].has("parede")


func _peca_de_teto() -> bool:
	return Catalogo.pecas()[peca_atual].get("no_teto", false)


## Encaixe da peça do pincel: na parede (ar-condicionado...) ou embaixo da laje (luminárias). {} = chão normal.
func _encaixe(mp: Vector2) -> Dictionary:
	if _peca_de_teto():
		return _encaixe_teto(mp)
	return _encaixe_parede(mp)


## Luminária gruda no teto: embaixo da peça chata que estiver em cima (laje, piso usado como teto...),
## mesmo escondida no Montador, em qualquer altura. Sem teto em cima, usa um teto "imaginário" a 2,8 m
## do andar. O ponto segue a grade do teto. Devolve o mesmo formato de _encaixe_parede.
func _encaixe_teto(mp: Vector2) -> Dictionary:
	var origem := camera.project_ray_origin(mp)
	var dir := camera.project_ray_normal(mp)
	if absf(dir.y) < 0.0001:
		return {}
	var base_andar := andar() * ALTURA_ANDAR
	var melhor := INF
	var achou := {}
	for i in pecas.size():
		var d := pecas[i]
		var def: Dictionary = Catalogo.pecas()[d["id"]]
		if def.has("parede") or def.get("no_teto", false) or def.get("especial", "") != "":
			continue
		var caixa := Catalogo.aabb(d["id"], _esc(d))
		# só peça chata e larga (laje, piso, forro)
		if caixa.size.y > 0.6 or caixa.size.x < 0.9 or caixa.size.z < 0.9:
			continue
		var t := _transform(d)
		var y_baixo := t.origin.y + caixa.position.y
		if y_baixo < base_andar + 1.5 or y_baixo > base_andar + ALTURA_ANDAR + 1.5:
			continue
		var k := (y_baixo - origem.y) / dir.y
		if k <= 0.0 or k >= melhor:
			continue
		var ponto := origem + dir * k
		var local := t.affine_inverse() * ponto
		if local.x < caixa.position.x - 0.001 or local.x > caixa.end.x + 0.001 \
				or local.z < caixa.position.z - 0.001 or local.z > caixa.end.z + 0.001:
			continue
		melhor = k
		achou = {"i": i, "ponto": ponto, "y": y_baixo}
	if achou.is_empty():
		# teto imaginário na altura padrão das luminárias
		var y_padrao := base_andar + 2.8
		var k := (y_padrao - origem.y) / dir.y
		if k <= 0.0:
			return {}
		achou = {"i": -1, "ponto": origem + dir * k, "y": y_padrao}
	var passo_p := _passo_parede()
	var p: Vector3 = achou["ponto"]
	if passo_p > 0.0:
		p.x = snappedf(p.x, passo_p)
		p.z = snappedf(p.z, passo_p)
	var topo := Catalogo.aabb(peca_atual, escala).end.y
	var y_teto: float = achou["y"]
	_desenhar_grade_teto(Vector3(p.x, y_teto, p.z), passo_p)
	return {"pos": Vector3(snappedf(p.x, 0.001), base_andar, snappedf(p.z, 0.001)),
		"alt": snappedf(y_teto - topo - base_andar, 0.001), "giro": giro, "parede": achou["i"]}


## Grade de 6 × 6 m no teto, em volta do mouse (reaproveita o nó da grade da parede).
func _desenhar_grade_teto(centro: Vector3, passo_p: float) -> void:
	var p := passo_p if passo_p > 0.0 else 0.25
	var meio := Vector3(snappedf(centro.x, 1.0), centro.y - 0.01, snappedf(centro.z, 1.0))
	var chave := "teto_%s_%s" % [meio, p]
	if chave == _grade_parede_chave:
		return
	_grade_parede_chave = chave
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	var r := 3.0
	var n := roundi(r * 2.0 / p)
	for k in n + 1:
		var a := -r + k * p
		im.surface_add_vertex(meio + Vector3(a, 0, -r))
		im.surface_add_vertex(meio + Vector3(a, 0, r))
		im.surface_add_vertex(meio + Vector3(-r, 0, a))
		im.surface_add_vertex(meio + Vector3(r, 0, a))
	im.surface_end()
	_grade_parede.mesh = im
	_grade_parede.transform = Transform3D.IDENTITY


## Passo da grade na parede: o passo do Montador, mas no máximo 25 cm (livre se o passo for 0).
func _passo_parede() -> float:
	return minf(passo, 0.25) if passo > 0.0 else 0.0


## Se a peça do pincel é de parede e o mouse está sobre a lateral de uma peça (parede, vidro...),
## devolve onde ela gruda: {pos (chão do andar), alt, giro, parede (índice)}. Senão, {}.
## A peça fica com as costas na face, virada para fora, presa na grade vertical da face.
func _encaixe_parede(mp: Vector2) -> Dictionary:
	if not _peca_de_parede():
		return {}
	var info: Dictionary = Catalogo.pecas()[peca_atual]["parede"]
	var origem := camera.project_ray_origin(mp)
	var dir := camera.project_ray_normal(mp)
	var melhor := INF
	var achou := {}
	for i in pecas.size():
		var d := pecas[i]
		if not _visivel_no_editor(d) or _cortadas.has(i):
			continue
		var def: Dictionary = Catalogo.pecas()[d["id"]]
		if def.has("parede") or def.get("especial", "") != "" \
				or d["id"] in ["chao", "laje", "marcador_zona", "spawn_jogador", "ponto_nascimento"]:
			continue
		var t := _transform(d)
		var inv := t.affine_inverse()
		var caixa := Catalogo.aabb(d["id"], _esc(d))
		if caixa.size.y < 1.0:
			continue  # móvel baixo não é parede
		var hit: Variant = caixa.intersects_ray(inv * origem, inv.basis * dir)
		if hit == null:
			continue
		var h: Vector3 = hit
		var dist := (t * h).distance_to(origem)
		if dist >= melhor:
			continue
		# qual face lateral foi atingida (a de cima/baixo não serve)
		var faces := [
			[absf(h.z - caixa.end.z), Vector3.BACK], [absf(h.z - caixa.position.z), Vector3.FORWARD],
			[absf(h.x - caixa.end.x), Vector3.RIGHT], [absf(h.x - caixa.position.x), Vector3.LEFT],
			[absf(h.y - caixa.end.y), Vector3.UP], [absf(h.y - caixa.position.y), Vector3.DOWN],
		]
		faces.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var n_local: Vector3 = faces[0][1]
		melhor = dist
		if absf(n_local.y) > 0.5:
			achou = {}
			continue
		achou = {"i": i, "h": h, "n": n_local, "caixa": caixa}
	if achou.is_empty():
		return {}
	var d := pecas[achou["i"]]
	var caixa: AABB = achou["caixa"]
	var n_local: Vector3 = achou["n"]
	var h: Vector3 = achou["h"]
	# eixo ao longo da face (no espaço da parede) e encaixe na grade dela
	var tan_local := Vector3.UP.cross(n_local)
	var meio := caixa.get_center()
	var passo_p := _passo_parede()
	var u := (h - meio).dot(tan_local)
	var v := h.y - caixa.position.y
	if passo_p > 0.0:
		u = snappedf(u, passo_p)
		v = snappedf(v, passo_p)
	var face := meio + n_local * (absf(n_local.x) * caixa.size.x * 0.5 + absf(n_local.z) * caixa.size.z * 0.5)
	var ponto_local := Vector3(face.x, caixa.position.y, face.z) + tan_local * u
	var t := _transform(d)
	var n := (t.basis * n_local).normalized()
	var ponto := t * ponto_local
	var giro_novo := fposmod(rad_to_deg(atan2(n.x, n.z)), 360.0)
	var fundo: float = float(info["fundo"]) * escala.z
	var ancora: float = float(info["ancora"]) * escala.y
	var base_y: float = d["y"]
	var pos := Vector3(ponto.x, 0.0, ponto.z) - n * fundo
	pos.y = base_y
	# altura da âncora = pé da parede + v (na grade); a peça guarda só a diferença em "alt"
	var alt := snappedf(float(d.get("alt", 0.0)) + caixa.position.y + v - ancora, 0.001)
	_desenhar_grade_parede(d, caixa, n_local, passo_p)
	return {"pos": Vector3(snappedf(pos.x, 0.001), base_y, snappedf(pos.z, 0.001)), "alt": alt,
		"giro": giro_novo, "parede": achou["i"]}


## Linhas da grade na face da parede (refeita só quando muda a face ou o passo).
func _desenhar_grade_parede(d: Dictionary, caixa: AABB, n_local: Vector3, passo_p: float) -> void:
	var chave := "%s_%s_%s_%s_%s_%s" % [d["x"], d["y"], d["z"], d["giro"], n_local, passo_p]
	if chave == _grade_parede_chave:
		return
	_grade_parede_chave = chave
	var p := passo_p if passo_p > 0.0 else 0.25
	var tan_local := Vector3.UP.cross(n_local)
	var largura := absf(tan_local.x) * caixa.size.x + absf(tan_local.z) * caixa.size.z
	var meio := caixa.get_center()
	var face := meio + n_local * (absf(n_local.x) * caixa.size.x * 0.5 + absf(n_local.z) * caixa.size.z * 0.5 + 0.01)
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	var y0 := caixa.position.y
	var y1 := caixa.end.y
	var k := 0
	var u := -largura * 0.5
	while u <= largura * 0.5 + 0.001 and k < 400:
		im.surface_add_vertex(Vector3(face.x, y0, face.z) + tan_local * u)
		im.surface_add_vertex(Vector3(face.x, y1, face.z) + tan_local * u)
		u += p
		k += 1
	var y := y0
	while y <= y1 + 0.001 and k < 800:
		im.surface_add_vertex(Vector3(face.x, y, face.z) - tan_local * largura * 0.5)
		im.surface_add_vertex(Vector3(face.x, y, face.z) + tan_local * largura * 0.5)
		y += p
		k += 1
	im.surface_end()
	_grade_parede.mesh = im
	_grade_parede.transform = _transform(d)


## Coloca a peça de parede no encaixe calculado por _encaixe_parede.
func colocar_na_parede(encaixe: Dictionary, marcar: bool = true) -> bool:
	var d := _pincel(encaixe["pos"])
	d["giro"] = encaixe["giro"]
	d["alt"] = encaixe["alt"]
	d = _normalizar(d)
	if _existe_igual(d):
		return false
	if marcar:
		_marcar()
	_adicionar(d)
	_sujar()
	estado_mudou.emit()
	return true


## Coloca a peça do pincel. marcar=false quando faz parte de um arrasto (um passo só no desfazer).
func colocar(pos: Vector3, marcar: bool = true) -> bool:
	var d := _pincel(pos)
	if _existe_igual(d):
		return false
	if marcar:
		_marcar()
	_tirar_unica(d["id"])
	_adicionar(d)
	_sujar()
	estado_mudou.emit()
	return true


func _tirar_unica(id: String) -> void:
	if Catalogo.pecas()[id].get("unica", false):
		for i in range(pecas.size() - 1, -1, -1):
			if pecas[i]["id"] == id:
				_remover(i)


## Adiciona várias peças de uma vez (preencher, sala, colar). Devolve quantas entraram.
func adicionar_varias(lista: Array) -> int:
	if lista.is_empty():
		return 0
	_marcar()
	var n := 0
	var novos: Array[int] = []
	for item in lista:
		var d := _normalizar(item)
		if not Catalogo.pecas().has(d["id"]) or _existe_igual(d):
			continue
		_tirar_unica(d["id"])
		_adicionar(d)
		novos.append(pecas.size() - 1)
		n += 1
	_sujar()
	if ferramenta == Ferramenta.SELECIONAR:
		_set_selecao(novos)
	aviso.emit("%d peças colocadas." % n)
	estado_mudou.emit()
	return n


## Apaga a peça que está no ponto do chão (usado por testes e atalhos).
func apagar_em(ponto: Vector3) -> bool:
	var melhor := -1
	for i in pecas.size():
		var d := pecas[i]
		if not _visivel_no_editor(d):
			continue
		var caixa := Catalogo.aabb(d["id"], _esc(d))
		var local := _transform(d).affine_inverse() * Vector3(ponto.x, d["y"], ponto.z)
		var meio := caixa.get_center()
		if absf(local.x - meio.x) > caixa.size.x * 0.5 + 0.05:
			continue
		if absf(local.z - meio.z) > caixa.size.z * 0.5 + 0.05:
			continue
		if melhor == -1 or d["y"] > pecas[melhor]["y"] \
				or (is_equal_approx(d["y"], pecas[melhor]["y"]) and _area(d) < _area(pecas[melhor])):
			melhor = i
	if melhor == -1:
		return false
	_marcar()
	_set_selecao([])
	_remover(melhor)
	_sujar()
	estado_mudou.emit()
	return true


func _apagar_sob_mouse() -> void:
	var i := pegar_na_tela(get_viewport().get_mouse_position())
	if i == -1:
		return
	_set_selecao([])
	_remover(i)
	_sobre = -1
	_sujar()
	estado_mudou.emit()


func _area(d: Dictionary) -> float:
	var s := Catalogo.aabb(d["id"], _esc(d)).size
	return s.x * s.z


func apagar_selecao() -> void:
	if selecao.is_empty():
		return
	_marcar()
	var ordem := selecao.duplicate()
	ordem.sort()
	ordem.reverse()
	_set_selecao([])
	for i in ordem:
		_remover(i)
	_sujar()
	estado_mudou.emit()


## Limpa tudo (dá para desfazer).
func limpar() -> void:
	if not pecas.is_empty():
		_marcar()
	_set_selecao([])
	_limpar_nos()
	_sujar()
	estado_mudou.emit()


func _limpar_nos() -> void:
	for no in _nos:
		# sai da árvore já: quem lê o mapa neste mesmo quadro (ex.: a malha de navegação ao abrir
		# o estande) não pode ver as peças do mapa anterior
		if no.get_parent():
			no.get_parent().remove_child(no)
		no.queue_free()
	_nos.clear()
	pecas.clear()
	_sobre = -1


func _remover(i: int) -> void:
	_nos[i].queue_free()
	_nos.remove_at(i)
	pecas.remove_at(i)


static func _normalizar(d: Dictionary) -> Dictionary:
	var g: float = float(d["giro"]) if d.has("giro") else int(d.get("rot", 0)) * 90.0
	g = fposmod(g, 360.0)
	var c := String(d.get("cor", ""))
	if c != "" and not Color.html_is_valid(c):
		c = ""
	var n := {
		"id": String(d.get("id", "")),
		"x": float(d.get("x", 0.0)), "y": float(d.get("y", 0.0)), "z": float(d.get("z", 0.0)),
		"giro": g,
		"rot": posmod(roundi(g / 90.0), 4),
		"variante": int(d.get("variante", 0)),
		"preco": int(d.get("preco", 0)),
		"rotulo": String(d.get("rotulo", "")),
		"sx": clampf(float(d.get("sx", 1.0)), 0.05, 50.0),
		"sy": clampf(float(d.get("sy", 1.0)), 0.05, 50.0),
		"sz": clampf(float(d.get("sz", 1.0)), 0.05, 50.0),
		"cor": c,
		"textura": String(d.get("textura", "")),
		"degraus": clampi(int(d.get("degraus", 12)), 1, 60),
	}
	if String(d.get("grafite", "")) != "":
		n["grafite"] = String(d["grafite"])
		n["g_lado"] = 1 if int(d.get("g_lado", 1)) >= 0 else -1
		n["g_off"] = float(d.get("g_off", 0.0))
		n["g_y"] = float(d.get("g_y", 1.5))
		n["g_w"] = clampf(float(d.get("g_w", 2.0)), 0.1, 100.0)
		n["g_h"] = clampf(float(d.get("g_h", 2.0)), 0.1, 100.0)
	var ct := String(d.get("cor_teto", ""))
	if ct != "" and Color.html_is_valid(ct):
		n["cor_teto"] = ct
	if absf(float(d.get("alt", 0.0))) > 0.0001:
		n["alt"] = clampf(float(d["alt"]), -10.0, 10.0)
	var ab := String(d.get("ab_tipo", ""))
	if ab in Catalogo.TIPOS_ABERTURA and ab != "" and n["id"] == "parede":
		n["ab_tipo"] = ab
		n["ab_w"] = clampf(float(d.get("ab_w", 0.9)), 0.3, 50.0)
		n["ab_h"] = clampf(float(d.get("ab_h", 2.1)), 0.5, 50.0)
		n["ab_off"] = float(d.get("ab_off", 0.0))
		if float(d.get("ab_y", 0.0)) > 0.001:
			n["ab_y"] = clampf(float(d["ab_y"]), 0.0, 50.0)
	return n


func _criar_no_de(d: Dictionary) -> Node3D:
	var no := Catalogo.criar_no(d["id"], d["variante"], true, _esc(d), _cor_ou_null(d["cor"]), d["textura"], d["degraus"])
	PessoaNpc.vestir(no, d["id"], String(d["rotulo"]).strip_edges(), int(d["variante"]))  # quem tem modelo 3D
	if d.has("ab_tipo"):
		Catalogo.abrir_vao(no, _esc(d), d["ab_tipo"], d["ab_w"], d["ab_h"], d["ab_off"], true, float(d.get("ab_y", 0.0)))
	if d.has("grafite"):
		_por_grafite(no, d)
	if d.has("cor_teto"):
		_por_teto(no, d["id"], _esc(d), d["cor_teto"])
	no.position = _pos(d)
	no.rotation.y = deg_to_rad(d["giro"])
	if d["rotulo"] != "" or d["preco"] > 0:
		var etiqueta := Label3D.new()
		etiqueta.text = (d["rotulo"] + "  " + str(d["preco"])).strip_edges() if d["preco"] > 0 else d["rotulo"]
		etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		etiqueta.pixel_size = 0.006
		etiqueta.font_size = 56
		etiqueta.outline_size = 10
		etiqueta.position = Vector3(0, Catalogo.aabb(d["id"], _esc(d)).end.y + 0.4, 0)
		var placa: Dictionary = Catalogo.pecas()[d["id"]].get("placa", {})
		if not placa.is_empty():
			# placa (ex.: saída do Salão): o rótulo fica escrito na frente da placa, sem girar
			etiqueta.text = String(d["rotulo"]).to_upper()
			etiqueta.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			etiqueta.pixel_size = 0.0035
			etiqueta.font_size = int(placa.get("tam", 30))
			etiqueta.outline_size = 0  # a placa já é escura atrás; contorno = mais um desenho por placa
			etiqueta.modulate = Color("#FFF5E4")
			etiqueta.outline_modulate = Color("#2A1B2E")
			etiqueta.position = Vector3(float(placa.get("x", 0.0)), float(placa["y"]), float(placa["z"]))
			etiqueta.set_meta("placa", true)
		no.add_child(etiqueta)
	_aplicar_vis(no, d)
	return no


# ================================================================ agrupar (menos draw calls)
## Tamanho do quadrado (m) de cada lote: lotes menores deixam o Godot cortar o que está fora da tela.
## (era 16 m: o escritório caía em 4 quadrados e cada material virava 4 desenhos; o mapa todo cabe
## em 64 m e a GT 710 aguenta os triângulos, o que pesa nela é o número de desenhos)
const TAM_LOTE := 64.0
## Os lotes também são separados por andar (faixa de 3 m): no teste só aparecem o andar do jogador e
## os vizinhos (ver mostrar_andares_perto). Do 3º andar não dá para ver o térreo, então nem desenha.
var _lotes_andar: Dictionary = {}  # MeshInstance3D -> faixa
var _faixa_visivel := 999
var _lotes: Node3D
## Onde cada malha escondida está dentro dos lotes: id da MeshInstance -> [[lote, início, qtd], ...]
## (um item por superfície). Serve para tirar do lote só a peça que começou a se mexer.
var _faixas_lote: Dictionary = {}
var _lotes_sujos: Dictionary = {}
## Visibilidade por zona (térreo expandido): com zonas aqui ANTES de agrupar, os lotes são separados
## por zona em vez do quadrado de 64 m, e mostrar_zonas() esconde as zonas longe do jogador.
## Cada item: {"nome": String, "r": Rect2 (x, z)}. Vazio = como antes.
var zonas_vis: Array = []
## Lotes de cor lisa num material só (cor no UV2). false = um material por cor, como antes.
var usar_paleta := true
var _lotes_zona: Dictionary = {}  # MeshInstance3D -> nome da zona ("" = fora de todas, sempre aparece)
var _zonas_visiveis: Dictionary = {}


## No teste, junta as peças paradas que usam o mesmo material numa malha só por quadrado de 16 m.
## Ex.: 28 monitores iguais viram 1 desenho por material em vez de 28. A colisão continua por peça.
## Desligar volta tudo ao normal (o Montador precisa das peças separadas para selecionar).
func agrupar_malhas(ligar: bool) -> void:
	_faixas_lote.clear()
	_lotes_sujos.clear()
	_lotes_andar.clear()
	_lotes_zona.clear()
	_zonas_visiveis = {}
	if _lotes:
		_lotes.queue_free()
		_lotes = null
		for no in _nos:
			for mi in no.find_children("*", "MeshInstance3D", true, false):
				if mi.has_meta("agrupada"):
					mi.visible = true
					mi.remove_meta("agrupada")
	if not ligar:
		return
	_lotes = Node3D.new()
	_lotes.name = "Lotes"
	add_child(_lotes)
	var grupos := {}  # chave -> [SurfaceTool, Material]
	var contagem := {}  # chave -> vértices já juntados
	var faixas := {}  # id da MeshInstance -> [[chave, início, qtd], ...]
	for i in _nos.size():
		var no := _nos[i]
		if not no.visible or Catalogo.pecas()[pecas[i]["id"]].get("especial", "") != "":
			continue  # bonecos se mexem: ficam de fora
		for filho in no.find_children("*", "MeshInstance3D", true, false):
			var mi := filho as MeshInstance3D
			if mi.mesh == null or not mi.visible or mi.material_override == null or mi.has_meta("pessoa"):
				continue
			var mat := mi.material_override
			# cor lisa: todas no mesmo material, com a cor no UV2 (paleta)
			var cor_paleta: Variant = mat.get_meta("paleta_cor") if usar_paleta and mat.has_meta("paleta_cor") else null
			if cor_paleta != null:
				mat = Catalogo.material_paleta(mat)
			var p := mi.global_position
			for s in mi.mesh.get_surface_count():
				# só junta malhas do mesmo formato (normal/UV/tangente/índice): misturar faz partes sumirem
				var arr := mi.mesh.surface_get_arrays(s)
				var formato := ""
				for k in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
					formato += "1" if arr[k] != null and arr[k].size() > 0 else "0"
				var faixa := faixa_andar(float(pecas[i]["y"]))
				if Catalogo.pecas()[pecas[i]["id"]].get("teto", false):
					# laje = teto de quem está embaixo e piso de quem está em cima: fica na faixa de baixo,
					# assim aparece para os dois andares (galpão alto: teto a 9,7 m sobre piso de 3,8 m)
					faixa -= 1
				var lx := floori(p.x / TAM_LOTE)
				var lz := floori(p.z / TAM_LOTE)
				if not zonas_vis.is_empty():
					var c := Vector3(float(pecas[i]["x"]), 0.0, float(pecas[i]["z"]))
					lx = _zona_lote(c)
					lz = 0
					# peça muito alta (torre de antena) aparece de longe, por cima dos muros: fica
					# fora das zonas, sempre visível
					if Catalogo.aabb(pecas[i]["id"], _esc(pecas[i])).size.y > 7.0:
						lx = -1
				var fonte: Mesh = mi.mesh
				var sup := s
				if cor_paleta != null:
					var n: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
					var uv2 := PackedVector2Array()
					uv2.resize(n)
					uv2.fill(Catalogo.uv2_da_cor(cor_paleta))
					arr[Mesh.ARRAY_TEX_UV2] = uv2
					var tmp := ArrayMesh.new()
					tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
					fonte = tmp
					sup = 0
					formato += "p"
				var chave := "%d_%d_%d_%s_%d" % [mat.get_instance_id(), lx, lz, formato, faixa]
				if not grupos.has(chave):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					grupos[chave] = [st, mat]
				(grupos[chave][0] as SurfaceTool).append_from(fonte, sup, mi.global_transform)
				var qtd: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				var ini: int = contagem.get(chave, 0)
				contagem[chave] = ini + qtd
				if not faixas.has(mi.get_instance_id()):
					faixas[mi.get_instance_id()] = []
				faixas[mi.get_instance_id()].append([chave, ini, qtd])
			mi.visible = false
			mi.set_meta("agrupada", true)
	var lote_de := {}
	for chave in grupos:
		var lote := MeshInstance3D.new()
		lote.mesh = (grupos[chave][0] as SurfaceTool).commit()
		lote.material_override = grupos[chave][1]
		lote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lotes.add_child(lote)
		lote_de[chave] = lote
		_lotes_andar[lote] = int(String(chave).get_slice("_", 4))
		if not zonas_vis.is_empty():
			var zi := int(String(chave).get_slice("_", 1))
			_lotes_zona[lote] = String(zonas_vis[zi]["nome"]) if zi >= 0 else ""
	_faixa_visivel = 999
	for id_mi in faixas:
		var lista: Array = []
		for f in faixas[id_mi]:
			lista.append([lote_de[f[0]], f[1], f[2]])
		_faixas_lote[id_mi] = lista


## Tira as malhas de uma peça (ou de parte dela, ex.: a folha da porta) dos lotes, para ela poder se
## mexer: os vértices dela no lote viram um ponto (somem) e a malha própria volta a aparecer, levando
## a luz assada que estava no lote. Os lotes mexidos são refeitos uma vez só, no fim do quadro.
func soltar_malhas(no: Node3D) -> void:
	var cores_lote := {}  # ler a malha do lote é caro (vem da placa de vídeo): uma vez por lote, não por pedacinho
	for filho in no.find_children("*", "MeshInstance3D", true, false):
		var mi := filho as MeshInstance3D
		if not mi.has_meta("agrupada"):
			continue
		mi.remove_meta("agrupada")
		mi.visible = true
		var lista: Array = _faixas_lote.get(mi.get_instance_id(), [])
		_faixas_lote.erase(mi.get_instance_id())
		var nova: ArrayMesh = null
		for s in lista.size():
			var lote: MeshInstance3D = lista[s][0]
			if not is_instance_valid(lote):
				continue
			var ini: int = lista[s][1]
			var qtd: int = lista[s][2]
			var ocultas: Array = lote.get_meta("faixas_ocultas", [])
			ocultas.append([ini, qtd])
			lote.set_meta("faixas_ocultas", ocultas)
			_lotes_sujos[lote] = true
			# a luz assada do lote vai junto para a malha da peça
			if not cores_lote.has(lote):
				cores_lote[lote] = lote.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
			var cores: Variant = cores_lote[lote]
			if s < mi.mesh.get_surface_count() and cores is PackedColorArray and (cores as PackedColorArray).size() >= ini + qtd:
				if nova == null:
					nova = ArrayMesh.new()
				var arr := mi.mesh.surface_get_arrays(s)
				arr[Mesh.ARRAY_COLOR] = (cores as PackedColorArray).slice(ini, ini + qtd)
				nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		if nova != null and nova.get_surface_count() == mi.mesh.get_surface_count():
			mi.mesh = nova
	if not _lotes_sujos.is_empty():
		_refazer_lotes_sujos.call_deferred()


## Esconde nos lotes as faixas de vértices das peças soltas (vértice vira ponto: triângulo sem área).
static func ocultar_faixas(arr: Array, ocultas: Array) -> void:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for f in ocultas:
		var ini: int = f[0]
		var fim: int = mini(ini + int(f[1]), v.size())
		if ini >= v.size():
			continue
		var ponto := v[ini]
		for k in range(ini, fim):
			v[k] = ponto
	arr[Mesh.ARRAY_VERTEX] = v


func _refazer_lotes_sujos() -> void:
	for lote in _lotes_sujos:
		if not is_instance_valid(lote) or (lote as MeshInstance3D).mesh == null:
			continue
		var mi := lote as MeshInstance3D
		var arr := mi.mesh.surface_get_arrays(0)
		ocultar_faixas(arr, mi.get_meta("faixas_ocultas", []))
		var nova := ArrayMesh.new()
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mi.mesh = nova
	_lotes_sujos.clear()


## Andar (faixa de 3 m) de uma altura: 9,0 m (3º andar) = 3; 8,0 m (anexo meio andar abaixo) = 2.
static func faixa_andar(y: float) -> int:
	return floori((y + 0.5) / ALTURA_ANDAR)


## No teste: mostra só os lotes do andar onde o jogador está e dos andares logo acima e abaixo.
func mostrar_andares_perto(y_jogador: float) -> void:
	var f := faixa_andar(y_jogador)
	if f == _faixa_visivel:
		return
	_faixa_visivel = f
	for lote in _lotes_andar:
		if is_instance_valid(lote):
			var z: String = _lotes_zona.get(lote, "")
			(lote as Node3D).visible = absi(int(_lotes_andar[lote]) - f) <= 1 and (z == "" or _zonas_visiveis.is_empty() or _zonas_visiveis.has(z))


## Índice da zona onde fica o centro da peça (-1 = fora de todas).
func _zona_lote(c: Vector3) -> int:
	for k in zonas_vis.size():
		if (zonas_vis[k]["r"] as Rect2).has_point(Vector2(c.x, c.z)):
			return k
	return -1


## Mostra só os lotes das zonas em "vis" (nome -> true) e os de fora das zonas.
func mostrar_zonas(vis: Dictionary) -> void:
	if _lotes_zona.is_empty() or vis == _zonas_visiveis:
		return
	_zonas_visiveis = vis.duplicate()
	for lote in _lotes_zona:
		if not is_instance_valid(lote):
			continue
		var z: String = _lotes_zona[lote]
		var andar_ok := _faixa_visivel == 999 or absi(int(_lotes_andar.get(lote, 0)) - _faixa_visivel) <= 1
		(lote as Node3D).visible = andar_ok and (z == "" or vis.has(z))


func mostrar_todos_andares() -> void:
	if _faixa_visivel == 999:
		return
	_faixa_visivel = 999
	for lote in _lotes_andar:
		if is_instance_valid(lote):
			(lote as Node3D).visible = true


## Zona de um lote ("" = fora de todas, ou mapa sem zonas).
func zona_do_lote(lote: Node) -> String:
	return String(_lotes_zona.get(lote, ""))


func qtd_lotes() -> int:
	return _lotes.get_child_count() if _lotes else 0


# ================================================================ grafite
## Põe o grafite na face da parede: um quadrado de imagem (g_w × g_h, centro em g_off / g_y),
## cortado no pedaço que cai nesta parede. Assim um grafite grande atravessa várias paredes.
## g_off é medido no eixo "direita de quem olha" (lado × X local da parede).
func _por_grafite(no: Node3D, d: Dictionary) -> void:
	var caixa := Catalogo.aabb(d["id"], _esc(d))
	var lado: int = d["g_lado"]
	var w: float = d["g_w"]
	var h: float = d["g_h"]
	# faixa da parede no eixo "direita de quem olha"
	var r0 := caixa.position.x if lado > 0 else -caixa.end.x
	var r1 := caixa.end.x if lado > 0 else -caixa.position.x
	var a0 := maxf(r0, d["g_off"] - w * 0.5)
	var a1 := minf(r1, d["g_off"] + w * 0.5)
	var y0 := maxf(caixa.position.y, d["g_y"] - h * 0.5)
	var y1 := minf(caixa.end.y, d["g_y"] + h * 0.5)
	if a1 - a0 < 0.001 or y1 - y0 < 0.001:
		return
	var z := (caixa.end.z + 0.006) if lado > 0 else (caixa.position.z - 0.006)
	var esq: float = d["g_off"] - w * 0.5
	var baixo: float = d["g_y"] - h * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0, 0, lado))
	# na luz assada a luz fica nos vértices: o grafite ganha a mesma malha da parede atrás dele
	# (senão só os 4 cantos, perto do chão e do teto, dariam a luz do desenho inteiro)
	var nx := 1
	var ny := 1
	if Catalogo.luz_assada:
		nx = clampi(ceili((a1 - a0) / Catalogo.PASSO_VERTICE), 1, 40)
		ny = clampi(ceili((y1 - y0) / Catalogo.PASSO_VERTICE), 1, 40)
	for i in nx:
		for j in ny:
			var xa := lerpf(a0, a1, float(i) / nx)
			var xb := lerpf(a0, a1, float(i + 1) / nx)
			var ya := lerpf(y0, y1, float(j) / ny)
			var yb := lerpf(y0, y1, float(j + 1) / ny)
			for c in [Vector2(xa, ya), Vector2(xb, yb), Vector2(xb, ya), Vector2(xa, ya), Vector2(xa, yb), Vector2(xb, yb)]:
				st.set_uv(Vector2((c.x - esq) / w, 1.0 - (c.y - baixo) / h))
				st.add_vertex(Vector3(c.x * lado, c.y, z))
	var mi := MeshInstance3D.new()
	mi.name = "Grafite"
	mi.mesh = st.commit()
	mi.material_override = Catalogo.material_grafite(d["grafite"])
	mi.set_meta("luz_ignorar_caixa", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(mi)


## Tamanhos do grafite: 1 m, 2 m ou "preencher" (estica em todas as paredes selecionadas).
const TAMANHOS_GRAFITE: Array[String] = ["1 m", "2 m", "Preencher"]


## Põe o grafite nas paredes selecionadas. Paredes em fila (paralelas) dividem um grafite só.
## nome "" tira o grafite. O lado é o que está virado para a câmera.
func aplicar_grafite(nome: String, tamanho: int = 1) -> void:
	var paredes: Array[int] = []
	for i in selecao:
		if pecas[i]["id"] in Catalogo.ACEITA_GRAFITE:
			paredes.append(i)
	if paredes.is_empty():
		aviso.emit("Selecione uma ou mais paredes para pôr grafite.")
		return
	_marcar()
	if nome == "":
		for i in paredes:
			for k in ["grafite", "g_lado", "g_off", "g_y", "g_w", "g_h"]:
				pecas[i].erase(k)
			_refazer_no(i)
		_atualizar_destaques()
		_sujar()
		estado_mudou.emit()
		return
	var feitas: Array[int] = []
	for i in paredes:
		if i in feitas:
			continue
		# junta as paredes paralelas a esta (a fila)
		var ref := pecas[i]
		var eixo := Basis(Vector3.UP, deg_to_rad(ref["giro"])) * Vector3.RIGHT
		var normal := Basis(Vector3.UP, deg_to_rad(ref["giro"])) * Vector3.BACK
		var centro_ref := _transform(ref) * Catalogo.aabb(ref["id"], _esc(ref)).get_center()
		if normal.dot(camera.global_position - centro_ref) < 0.0:
			normal = -normal
		var direita := eixo if normal.dot(Basis(Vector3.UP, deg_to_rad(ref["giro"])) * Vector3.BACK) > 0 else -eixo
		var fila: Array[int] = []
		var t0 := INF
		var t1 := -INF
		var altura := 0.0
		var base_y := INF
		for j in paredes:
			if j in feitas:
				continue
			var dj := pecas[j]
			var ej := Basis(Vector3.UP, deg_to_rad(dj["giro"])) * Vector3.RIGHT
			if absf(ej.dot(eixo)) < 0.99:
				continue
			var cx := Catalogo.aabb(dj["id"], _esc(dj))
			var cj := _transform(dj) * cx.get_center()
			# só entra na fila se estiver na mesma linha (até 30 cm de distância do plano)
			if absf(normal.dot(cj - centro_ref)) > 0.3:
				continue
			var t := direita.dot(cj)
			t0 = minf(t0, t - cx.size.x * 0.5)
			t1 = maxf(t1, t + cx.size.x * 0.5)
			altura = maxf(altura, cx.end.y)
			base_y = minf(base_y, dj["y"])
			fila.append(j)
		var largura := t1 - t0
		var w: float
		var h: float
		match tamanho:
			0:
				w = minf(1.0, largura)
			1:
				w = minf(2.0, largura)
			_:
				w = largura
		# respeita a proporção da imagem (letreiro largo não estica)
		var img := Catalogo.imagem(Catalogo.PASTA_GRAFITES, nome)
		var prop := 1.0 if img == null else float(img.get_height()) / maxf(1.0, float(img.get_width()))
		var h_max := altura * (0.85 if tamanho == 2 else 0.9)
		h = w * prop
		if h > h_max:
			h = h_max
			if tamanho != 2:
				w = h / prop
		var meio := (t0 + t1) * 0.5
		for j in fila:
			var dj := pecas[j]
			var nj := Basis(Vector3.UP, deg_to_rad(dj["giro"])) * Vector3.BACK
			var lado := 1 if nj.dot(normal) > 0 else -1
			var cj := _transform(dj) * Catalogo.aabb(dj["id"], _esc(dj)).get_center()
			var ex := Basis(Vector3.UP, deg_to_rad(dj["giro"])) * Vector3.RIGHT
			# posição do centro do grafite medida a partir da origem da parede, no eixo "direita"
			var origem := _pos(dj)
			dj["grafite"] = nome
			dj["g_lado"] = lado
			dj["g_off"] = meio - direita.dot(origem) if (ex * lado).dot(direita) > 0 else direita.dot(origem) - meio
			dj["g_y"] = base_y + altura * 0.5 - dj["y"]
			dj["g_w"] = w
			dj["g_h"] = h
			_refazer_no(j)
			feitas.append(j)
	_atualizar_destaques()
	_sujar()
	estado_mudou.emit()


## Passa o grafite para o outro lado das paredes selecionadas.
## Ajuste fino do grafite das paredes selecionadas: move (m, para a direita/cima de quem olha)
## e muda o tamanho (fator), mantendo o centro. Paredes em fila andam juntas.
func ajustar_grafite(dx: float, dy: float, fator: float = 1.0) -> void:
	var mudou := false
	for i in selecao:
		var d := pecas[i]
		if not d.has("grafite"):
			continue
		if not mudou:
			_marcar()
		mudou = true
		d["g_off"] = float(d["g_off"]) + dx
		d["g_y"] = float(d["g_y"]) + dy
		d["g_w"] = clampf(float(d["g_w"]) * fator, 0.1, 100.0)
		d["g_h"] = clampf(float(d["g_h"]) * fator, 0.1, 100.0)
		_refazer_no(i)
	if mudou:
		_atualizar_destaques()
		_sujar()
		estado_mudou.emit()


## Largura exata do grafite (a altura acompanha, sem esticar).
func definir_largura_grafite(largura: float) -> void:
	for i in selecao:
		if pecas[i].has("grafite"):
			var atual := float(pecas[i]["g_w"])
			if absf(atual - largura) > 0.001:
				ajustar_grafite(0.0, 0.0, largura / atual)
			return


func virar_grafite() -> void:
	var mudou := false
	for i in selecao:
		if pecas[i].has("grafite"):
			if not mudou:
				_marcar()
			mudou = true
			pecas[i]["g_lado"] = -pecas[i]["g_lado"]
			pecas[i]["g_off"] = -pecas[i]["g_off"]
			_refazer_no(i)
	if mudou:
		_atualizar_destaques()
		_sujar()
		estado_mudou.emit()


func _adicionar(d: Dictionary) -> void:
	var no := _criar_no_de(d)
	raiz_mapa.add_child(no)
	pecas.append(d)
	_nos.append(no)


## Recria o visual de uma peça depois de mudar cor, tamanho, variante...
func _refazer_no(i: int) -> void:
	var novo := _criar_no_de(pecas[i])
	_nos[i].queue_free()
	_nos[i] = novo
	raiz_mapa.add_child(novo)


# ================================================================ seleção
func _set_selecao(lista: Array) -> void:
	var limpa: Array[int] = []
	for i in lista:
		if int(i) >= 0 and int(i) < pecas.size() and not limpa.has(int(i)):
			limpa.append(int(i))
	selecao = limpa
	_atualizar_destaques()
	estado_mudou.emit()


func selecionar(lista: Array) -> void:
	if ferramenta != Ferramenta.SELECIONAR:
		set_ferramenta(Ferramenta.SELECIONAR)
	_set_selecao(lista)


func selecionar_tudo() -> void:
	var todos: Array[int] = []
	for i in pecas.size():
		if _visivel_no_editor(pecas[i]) and pecas[i]["y"] >= andar() * ALTURA_ANDAR - 0.01:
			todos.append(i)
	selecionar(todos)


func _selecionar_caixa(a: Vector2, b: Vector2) -> void:
	var r := Rect2(a, Vector2.ZERO).expand(b)
	if r.size.length() < 6.0:
		return
	var nova := selecao.duplicate()
	for i in pecas.size():
		var d := pecas[i]
		if not _visivel_no_editor(d) or _cortadas.has(i):
			continue
		var centro := _transform(d) * Catalogo.aabb(d["id"], _esc(d)).get_center()
		if camera.is_position_behind(centro):
			continue
		if r.has_point(camera.unproject_position(centro)) and not nova.has(i):
			nova.append(i)
	_set_selecao(nova)


func _atualizar_destaques() -> void:
	for i in _nos.size():
		var mat: Material = null
		if i in selecao:
			mat = _mat_selecao
		elif i == _sobre:
			mat = _mat_apagar if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or ferramenta != Ferramenta.SELECIONAR else _mat_sobre
		for mi in _nos[i].find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = mat


func _centro_selecao() -> Vector3:
	var c := Vector3.ZERO
	for i in selecao:
		c += _pos(pecas[i])
	return c / maxf(selecao.size(), 1)


func mover_selecao(desl: Vector3) -> void:
	_marcar("mover_teclado")
	for i in selecao:
		pecas[i]["x"] += desl.x
		var def_m: Dictionary = Catalogo.pecas()[pecas[i]["id"]]
		if (def_m.has("parede") or def_m.get("no_teto", false)) and absf(desl.y) < ALTURA_ANDAR:
			# peça de parede sobe/desce na parede, sem mudar de andar
			pecas[i]["alt"] = snappedf(float(pecas[i].get("alt", 0.0)) + desl.y, 0.001)
		else:
			pecas[i]["y"] = maxf(pecas[i]["y"] + desl.y, MIN_ANDAR * ALTURA_ANDAR)
		pecas[i]["z"] += desl.z
		_nos[i].position = _pos(pecas[i])
	_sujar()


## Gira o pincel ou a seleção (em volta do centro dela).
func girar(graus: float) -> void:
	if selecao.is_empty() and not grupo.is_empty():
		grupo_giro = fposmod(grupo_giro + graus, 360.0)
		_mostrar_giro(grupo_giro)
		return
	if selecao.is_empty():
		giro = fposmod(giro + graus, 360.0)
		_mostrar_giro(giro)
		return
	_mostrar_giro(fposmod(pecas[selecao[0]]["giro"] + graus, 360.0))
	_marcar("girar")
	var c := _centro_selecao()
	var b := Basis(Vector3.UP, deg_to_rad(graus))
	for i in selecao:
		var d := pecas[i]
		var p := c + b * (_pos(d) - c)
		d["x"] = snappedf(p.x, 0.01)
		d["z"] = snappedf(p.z, 0.01)
		d["giro"] = fposmod(d["giro"] + graus, 360.0)
		d["rot"] = posmod(roundi(d["giro"] / 90.0), 4)
		_nos[i].position = _pos(d)
		_nos[i].rotation.y = deg_to_rad(d["giro"])
	_sujar()


func _mostrar_giro(g: float) -> void:
	_giro_txt = "giro %d°" % roundi(g)
	_giro_txt_t = 1.2


## Copia a seleção. As peças ficam guardadas em relação ao centro e à base delas
## (a mais baixa), e viram um carimbo: cada clique coloca o grupo de novo.
func copiar() -> void:
	if selecao.is_empty():
		aviso.emit("Selecione peças para copiar (ferramenta Selecionar, tecla 2).")
		return
	var c := _centro_selecao()
	var base := INF
	for i in selecao:
		base = minf(base, pecas[i]["y"])
	_area_copia.clear()
	for i in selecao:
		var d: Dictionary = pecas[i].duplicate()
		d["x"] -= c.x
		d["z"] -= c.z
		d["y"] -= base
		_area_copia.append(d)
	usar_carimbo()


## O que foi copiado vira o pincel: o grupo segue o mouse, clique coloca, R / Shift+roda gira.
func usar_carimbo() -> void:
	if _area_copia.is_empty():
		aviso.emit("Nada copiado ainda: selecione peças e aperte Ctrl+C.")
		return
	set_ferramenta(Ferramenta.COLOCAR)
	grupo = _area_copia.duplicate(true)
	grupo_giro = 0.0
	if _fantasma_grupo:
		_fantasma_grupo.queue_free()
	_fantasma_grupo = Node3D.new()
	for d in grupo:
		var no := Catalogo.criar_no(d["id"], d["variante"], false, _esc(d), _cor_ou_null(d["cor"]), d["textura"], d["degraus"])
		no.position = Vector3(d["x"], d["y"] + float(d.get("alt", 0.0)), d["z"])
		no.rotation.y = deg_to_rad(d["giro"])
		for mi in no.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = _mat_fantasma
		for l in no.find_children("*", "Label3D", true, false):
			(l as Label3D).visible = false
		_fantasma_grupo.add_child(no)
	_fantasma_grupo.visible = false
	add_child(_fantasma_grupo)
	aviso.emit("Carimbo com %d peças: clique para colocar quantas vezes quiser. R ou Shift+roda gira. Esc sai." % grupo.size())
	estado_mudou.emit()


func sair_do_carimbo() -> void:
	if grupo.is_empty() and _fantasma_grupo == null:
		return
	grupo.clear()
	if _fantasma_grupo:
		_fantasma_grupo.queue_free()
		_fantasma_grupo = null
	estado_mudou.emit()


## As peças do carimbo colocadas no ponto "base" (já girado com grupo_giro).
func _lista_grupo(base: Vector3) -> Array:
	var b := Basis(Vector3.UP, deg_to_rad(grupo_giro))
	var lista: Array = []
	for d in grupo:
		var n: Dictionary = d.duplicate()
		var p := b * Vector3(d["x"], 0, d["z"])
		n["x"] = snappedf(base.x + p.x, 0.001)
		n["y"] = snappedf(base.y + d["y"], 0.001)
		n["z"] = snappedf(base.z + p.z, 0.001)
		n["giro"] = fposmod(d["giro"] + grupo_giro, 360.0)
		n.erase("rot")
		lista.append(n)
	return lista


## Ctrl+V: coloca o que foi copiado uma vez, onde está o mouse.
func colar() -> void:
	if _area_copia.is_empty():
		aviso.emit("Nada copiado ainda (Ctrl+C).")
		return
	if grupo.is_empty():
		usar_carimbo()
	var p: Variant = _ponto_colocar()
	if p == null:
		return
	adicionar_varias(_lista_grupo(p))


## Ctrl+D: copia a seleção e já entra no carimbo.
func duplicar() -> void:
	copiar()


## Conta-gotas: o pincel vira a peça que está sob o mouse (tamanho, cor, giro...).
func conta_gotas() -> void:
	var i := pegar_na_tela(get_viewport().get_mouse_position())
	if i == -1:
		return
	var d := pecas[i]
	set_ferramenta(Ferramenta.COLOCAR)
	peca_atual = d["id"]
	variante = d["variante"]
	giro = d["giro"]
	escala = _esc(d)
	cor = d["cor"]
	preco = d["preco"]
	rotulo = d["rotulo"]
	textura = d["textura"]
	degraus = d["degraus"]
	_refazer_fantasma()
	aviso.emit("Pincel copiado de: %s" % Catalogo.pecas()[peca_atual]["nome"])
	estado_mudou.emit()


# ================================================================ propriedades
## O id da peça que o painel está editando ("" se a seleção mistura peças diferentes).
func _id_alvo() -> String:
	if selecao.is_empty():
		return peca_atual
	var id: String = pecas[selecao[0]]["id"]
	for i in selecao:
		if pecas[i]["id"] != id:
			return ""
	return id


## O que o painel mostra: o pincel ou a seleção.
func props_alvo() -> Dictionary:
	if selecao.is_empty() and not grupo.is_empty():
		return {"tipo": "grupo", "id": "", "qtd": grupo.size(), "variante": 0, "escala": Vector3.ONE,
			"cor": "", "preco": 0, "rotulo": "", "giro": grupo_giro}
	if selecao.is_empty():
		return {"tipo": "pincel", "id": peca_atual, "qtd": 1, "variante": variante, "escala": escala,
			"cor": cor, "preco": preco, "rotulo": rotulo, "giro": giro,
			"textura": textura, "pode_textura": Catalogo.aceita_textura(peca_atual), "grafite": "", "pode_grafite": false,
			"degraus": degraus, "cor_teto": cor_teto, "pode_teto": Catalogo.pecas()[peca_atual].get("teto", false),
			"pode_abertura": peca_atual == "parede", "ab_tipo": ab_tipo, "ab_w": ab_w, "ab_h": ab_h, "ab_off": ab_off, "ab_y": ab_y}
	var d := pecas[selecao[0]]
	var pode_textura := true
	var pode_grafite := false
	var pode_teto := false
	var pode_abertura := true
	for i in selecao:
		pode_abertura = pode_abertura and pecas[i]["id"] == "parede"
		pode_teto = pode_teto or Catalogo.pecas()[pecas[i]["id"]].get("teto", false)
		pode_textura = pode_textura and Catalogo.aceita_textura(pecas[i]["id"])
		pode_grafite = pode_grafite or pecas[i]["id"] in Catalogo.ACEITA_GRAFITE
	return {"tipo": "selecao", "id": _id_alvo(), "qtd": selecao.size(), "variante": d["variante"],
		"escala": _esc(d), "cor": d["cor"], "preco": d["preco"], "rotulo": d["rotulo"], "giro": d["giro"],
		"textura": d["textura"], "pode_textura": pode_textura, "degraus": d["degraus"],
		"grafite": String(d.get("grafite", "")), "pode_grafite": pode_grafite, "g_w": float(d.get("g_w", 0.0)),
		"cor_teto": String(d.get("cor_teto", "")), "pode_teto": pode_teto,
		"pode_abertura": pode_abertura, "ab_tipo": String(d.get("ab_tipo", "")), "ab_w": float(d.get("ab_w", 0.9)),
		"ab_h": float(d.get("ab_h", 2.1)), "ab_off": float(d.get("ab_off", 0.0)), "ab_y": float(d.get("ab_y", 0.0))}


## Muda uma propriedade do pincel ou de todas as peças selecionadas.
## chave: variante, escala (Vector3), cor (String), preco, rotulo, giro.
func aplicar_prop(chave: String, valor: Variant) -> void:
	if selecao.is_empty() and not grupo.is_empty():
		if chave == "giro":
			grupo_giro = fposmod(float(valor), 360.0)
		return
	if selecao.is_empty():
		match chave:
			"variante":
				var def: Dictionary = Catalogo.pecas()[peca_atual]
				variante = clampi(int(valor), 0, def["variantes"].size() - 1) if def.has("variantes") else 0
			"escala":
				escala = valor
			"cor":
				cor = valor
			"preco":
				preco = int(valor)
			"rotulo":
				rotulo = String(valor)
			"giro":
				giro = fposmod(float(valor), 360.0)
			"textura":
				textura = String(valor)
			"degraus":
				degraus = clampi(int(valor), 1, 60)
			"cor_teto":
				cor_teto = String(valor)
			"abertura":
				var a: Dictionary = valor
				ab_tipo = String(a.get("tipo", ab_tipo))
				ab_w = float(a.get("w", ab_w))
				ab_h = float(a.get("h", ab_h))
				ab_off = float(a.get("off", ab_off))
				ab_y = maxf(float(a.get("y", ab_y)), 0.0)
		_refazer_fantasma()
		estado_mudou.emit()
		return
	_marcar("prop_" + chave)
	for i in selecao:
		var d := pecas[i]
		match chave:
			"variante":
				var def: Dictionary = Catalogo.pecas()[d["id"]]
				if def.has("variantes"):
					d["variante"] = clampi(int(valor), 0, def["variantes"].size() - 1)
			"escala":
				var e: Vector3 = valor
				d["sx"] = e.x
				d["sy"] = e.y
				d["sz"] = e.z
			"cor":
				d["cor"] = String(valor)
			"preco":
				d["preco"] = int(valor)
			"rotulo":
				d["rotulo"] = String(valor)
			"giro":
				d["giro"] = fposmod(float(valor), 360.0)
				d["rot"] = posmod(roundi(d["giro"] / 90.0), 4)
			"textura":
				if Catalogo.aceita_textura(d["id"]):
					d["textura"] = String(valor)
			"degraus":
				d["degraus"] = clampi(int(valor), 1, 60)
			"abertura":
				if d["id"] == "parede":
					var a: Dictionary = valor
					var t := String(a.get("tipo", d.get("ab_tipo", "")))
					if t == "":
						for k in ["ab_tipo", "ab_w", "ab_h", "ab_off", "ab_y"]:
							d.erase(k)
					else:
						d["ab_tipo"] = t
						d["ab_w"] = clampf(float(a.get("w", d.get("ab_w", 0.9))), 0.3, 50.0)
						d["ab_h"] = clampf(float(a.get("h", d.get("ab_h", 2.1))), 0.5, 50.0)
						d["ab_off"] = float(a.get("off", d.get("ab_off", 0.0)))
						var ay := maxf(float(a.get("y", d.get("ab_y", 0.0))), 0.0)
						if ay > 0.001:
							d["ab_y"] = ay
						else:
							d.erase("ab_y")
			"cor_teto":
				if Catalogo.pecas()[d["id"]].get("teto", false):
					if String(valor) == "":
						d.erase("cor_teto")
					else:
						d["cor_teto"] = String(valor)
		_refazer_no(i)
	_atualizar_destaques()
	_sujar()


# ================================================================ preencher / sala
func _celula_sala(p: Vector3) -> Vector3:
	return Vector3(snappedf(p.x, 2.0), elevacao, snappedf(p.z, 2.0))


func _atualizar_previa() -> void:
	var p: Variant = _ponto_no_plano()
	if p == null:
		return
	if _arrasto == Arrasto.SALA:
		_previa = _lista_sala(_ini_celula, _celula_sala(p))
	else:
		var fim := _celula(p)
		fim.y = _ini_celula.y
		_previa = _lista_preencher(_ini_celula, fim)
	if _previa.is_empty():
		_caixa_previa.visible = false
		return
	var a := Vector3(INF, INF, INF)
	var b := Vector3(-INF, -INF, -INF)
	for d in _previa:
		var t := _transform(_normalizar(d))
		var cx := Catalogo.aabb(d["id"], Vector3(d.get("sx", 1.0), d.get("sy", 1.0), d.get("sz", 1.0)))
		for k in 8:
			var q: Vector3 = t * cx.get_endpoint(k)
			a = a.min(q)
			b = b.max(q)
	_caixa_previa.visible = true
	(_caixa_previa.mesh as BoxMesh).size = (b - a).max(Vector3(0.05, 0.05, 0.05))
	_caixa_previa.position = (a + b) * 0.5


## Preencher com Shift+arrastar: área para peças largas (pisos, mesas); fila para peças finas (paredes).
func _lista_preencher(a: Vector3, b: Vector3) -> Array:
	var cx := Catalogo.aabb(peca_atual, escala)
	var g := giro
	var lx := cx.size.x
	var lz := cx.size.z
	if is_equal_approx(fposmod(g, 180.0), 90.0):
		var tmp := lx
		lx = lz
		lz = tmp
	var d := b - a
	var lista: Array = []
	if minf(lx, lz) < 0.6:
		# fila: gira a peça para o lado comprido acompanhar o arrasto
		var comprido := maxf(lx, lz)
		var ao_longo_x := absf(d.x) >= absf(d.z)
		if ao_longo_x != (lx >= lz):
			g = fposmod(g + 90.0, 360.0)
		var total := absf(d.x) if ao_longo_x else absf(d.z)
		var n := int(floor(total / comprido + 0.001)) + 1
		var sinal := signf(d.x if ao_longo_x else d.z)
		if sinal == 0.0:
			sinal = 1.0
		for i in mini(n, MAX_PREENCHER):
			var p := a + (Vector3(sinal * i * comprido, 0, 0) if ao_longo_x else Vector3(0, 0, sinal * i * comprido))
			var item := _pincel(p)
			item["giro"] = g
			lista.append(item)
		return lista
	var px := maxf(lx, passo)
	var pz := maxf(lz, passo)
	var nx := int(floor(absf(d.x) / px + 0.001)) + 1
	var nz := int(floor(absf(d.z) / pz + 0.001)) + 1
	var sx := 1.0 if d.x >= 0.0 else -1.0
	var sz := 1.0 if d.z >= 0.0 else -1.0
	for ix in nx:
		for iz in nz:
			if lista.size() >= MAX_PREENCHER:
				return lista
			lista.append(_pincel(a + Vector3(sx * ix * px, 0, sz * iz * pz)))
	return lista


## Sala: piso (ou laje, se não for o térreo) por dentro + paredes em volta. Medidas de 2 em 2 m.
func _lista_sala(a: Vector3, b: Vector3) -> Array:
	var x0 := minf(a.x, b.x)
	var x1 := maxf(a.x, b.x)
	var z0 := minf(a.z, b.z)
	var z1 := maxf(a.z, b.z)
	if x1 - x0 < 2.0 or z1 - z0 < 2.0:
		return []
	var y := elevacao
	var var_parede := variante if peca_atual == "parede" else 0
	var cor_parede := cor if peca_atual == "parede" else ""
	# fora do térreo (andar de cima ou subsolo) o piso precisa ser laje, que é sólida
	var piso := "chao" if absf(y) < 0.01 else "laje"
	var var_piso := variante if peca_atual in ["chao", "laje"] else (1 if piso == "laje" else 0)
	var lista: Array = []
	var x := x0 + 1.0
	while x < x1:
		var z := z0 + 1.0
		while z < z1:
			lista.append({"id": piso, "x": x, "y": y, "z": z, "variante": var_piso})
			z += 2.0
		lista.append({"id": "parede", "x": x, "y": y, "z": z0, "giro": 0.0, "variante": var_parede, "cor": cor_parede})
		lista.append({"id": "parede", "x": x, "y": y, "z": z1, "giro": 0.0, "variante": var_parede, "cor": cor_parede})
		x += 2.0
	var z2 := z0 + 1.0
	while z2 < z1:
		lista.append({"id": "parede", "x": x0, "y": y, "z": z2, "giro": 90.0, "variante": var_parede, "cor": cor_parede})
		lista.append({"id": "parede", "x": x1, "y": y, "z": z2, "giro": 90.0, "variante": var_parede, "cor": cor_parede})
		z2 += 2.0
	return lista


func _desenhar_overlay() -> void:
	if not ativo:
		return
	var mp := get_viewport().get_mouse_position()
	if _giro_txt_t > 0.0:
		var f := ThemeDB.fallback_font
		_overlay.draw_string_outline(f, mp + Vector2(18, 26), _giro_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0.1, 0.1, 0.12))
		_overlay.draw_string(f, mp + Vector2(18, 26), _giro_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#F7D154"))
	_desenhar_alcas()
	if _arrasto == Arrasto.CAIXA:
		var r := Rect2(_ini_tela, Vector2.ZERO).expand(mp)
		_overlay.draw_rect(r, Color(1, 0.82, 0.2, 0.15), true)
		_overlay.draw_rect(r, Color(1, 0.82, 0.2, 0.9), false, 1.5)
	elif _arrasto in [Arrasto.PREENCHER, Arrasto.SALA] and not _previa.is_empty():
		var fonte := ThemeDB.fallback_font
		var txt := "%d peças" % _previa.size()
		if _arrasto == Arrasto.SALA:
			var sz: Vector3 = (_caixa_previa.mesh as BoxMesh).size
			txt = "Sala %d × %d m (%d peças)" % [roundi(sz.x), roundi(sz.z), _previa.size()]
		_overlay.draw_string_outline(fonte, mp + Vector2(16, -10), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0.1, 0.1, 0.12))
		_overlay.draw_string(fonte, mp + Vector2(16, -10), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)


# ================================================================ alças de tamanho
## Lados das alças: (x, y, z) com -1/0/1. y = 1 é a alça da altura.
const _LADOS_ALCA: Array[Vector3] = [
	Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1),
	Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0),
	Vector3(0, 1, 0),
]


func _alca_peca() -> int:
	if ferramenta != Ferramenta.SELECIONAR or selecao.size() != 1 or camera == null:
		return -1
	var d := pecas[selecao[0]]
	if Catalogo.pecas()[d["id"]].get("especial", "") != "":
		return -1
	return selecao[0]


## Pontos das alças no mundo (em cima da peça). Vazio sem peça certa selecionada.
func _alcas_mundo() -> Array:
	var i := _alca_peca()
	if i == -1:
		return []
	var d := pecas[i]
	var t := _transform(d)
	var c := Catalogo.aabb(d["id"], _esc(d))
	var y := c.end.y
	var meio := c.get_center()
	var lista: Array = []
	for l in _LADOS_ALCA:
		if l.y > 0.5:
			lista.append(t * Vector3(meio.x, y + 0.35, meio.z))
			continue
		var x := meio.x if l.x == 0 else (c.end.x if l.x > 0 else c.position.x)
		var z := meio.z if l.z == 0 else (c.end.z if l.z > 0 else c.position.z)
		lista.append(t * Vector3(x, y, z))
	return lista


func _alca_na_tela(mp: Vector2) -> int:
	var pts := _alcas_mundo()
	var melhor := -1
	var melhor_d := ALCA_RAIO
	for k in pts.size():
		if camera.is_position_behind(pts[k]):
			continue
		var dist := camera.unproject_position(pts[k]).distance_to(mp)
		if dist <= melhor_d:
			melhor_d = dist
			melhor = k
	return melhor


func _comecar_alca(k: int) -> void:
	var i := _alca_peca()
	var d := pecas[i]
	_marcar()
	_alca = {"i": i, "lado": _LADOS_ALCA[k], "t": _transform(d), "caixa": Catalogo.aabb(d["id"], _esc(d)),
		"base": Catalogo.aabb(d["id"]), "esc": _esc(d), "topo": _alcas_mundo()[k].y}
	if _LADOS_ALCA[k].y > 0.5:
		_alca["topo"] = (_alca["t"] as Transform3D).origin.y + (_alca["caixa"] as AABB).end.y
	_arrasto = Arrasto.ALCA


func _arrastar_alca(mp: Vector2, sem_ima: bool) -> void:
	if _alca.is_empty():
		return
	var i: int = _alca["i"]
	var d := pecas[i]
	var t: Transform3D = _alca["t"]
	var c: AABB = _alca["caixa"]
	var base: AABB = _alca["base"]
	var lado: Vector3 = _alca["lado"]
	var esc: Vector3 = _alca["esc"]
	var minimo := maxf(passo, 0.05) if passo > 0.0 else 0.05
	var origem := camera.project_ray_origin(mp)
	var dir := camera.project_ray_normal(mp)
	if lado.y > 0.5:
		# altura: plano de pé, virado para a câmera
		var n := Vector3(dir.x, 0, dir.z).normalized()
		if n.length() < 0.1:
			return
		var hit: Variant = Plane(n, n.dot(t.origin)).intersects_ray(origem, dir)
		if hit == null:
			return
		var alt := (hit as Vector3).y - t.origin.y - 0.35 - c.position.y
		alt = maxf(snappedf(alt, minimo) if passo > 0.0 else alt, minimo)
		esc.y = alt / maxf(base.size.y, 0.01)
	else:
		var hit: Variant = Plane(Vector3.UP, float(_alca["topo"])).intersects_ray(origem, dir)
		if hit == null:
			return
		var q := t.affine_inverse() * (hit as Vector3)
		var desl_local := Vector3.ZERO
		for eixo in [0, 2]:
			var sinal: float = lado[eixo]
			if sinal == 0.0:
				continue
			var fixo: float = c.position[eixo] if sinal > 0 else c.end[eixo]
			var tam := maxf(sinal * (q[eixo] - fixo), minimo)
			if passo > 0.0:
				tam = maxf(snappedf(tam, passo), minimo)
			var alvo_local := fixo + sinal * tam
			# ímã: a borda que anda gruda na borda da peça vizinha
			if ima and not sem_ima:
				var eixo_mundo := _eixo_mundo(t, eixo)
				if eixo_mundo != -1:
					var outro: int = 2 - eixo
					var p1 := t * _vec_eixo(eixo, alvo_local, outro, c.position[outro])
					var p2 := t * _vec_eixo(eixo, alvo_local, outro, c.end[outro])
					var w: float = p1[eixo_mundo * 2]
					var faixa := Rect2(Vector2(p1.x, p1.z), Vector2.ZERO).expand(Vector2(p2.x, p2.z))
					var melhor := INF
					for b in _ima_bordas(faixa.grow(0.01), t.origin.y + c.position.y, t.origin.y + c.end.y, c.size.y < 0.3, [i], eixo_mundo):
						if absf(b - w) <= IMA_DIST and absf(b - w) < absf(melhor):
							melhor = b - w
					if melhor != INF:
						var sentido := t.basis[eixo][eixo_mundo * 2]
						var novo := alvo_local + melhor * sentido
						if sinal * (novo - fixo) >= minimo:
							alvo_local = novo
			tam = sinal * (alvo_local - fixo)
			esc[eixo] = tam / maxf(base.size[eixo], 0.01)
			# a borda do outro lado fica onde estava
			var base_fixa: float = base.position[eixo] if sinal > 0 else base.end[eixo]
			desl_local[eixo] = fixo - base_fixa * esc[eixo]
		var nova := t * desl_local
		d["x"] = snappedf(nova.x, 0.0001)
		d["z"] = snappedf(nova.z, 0.0001)
	d["sx"] = snappedf(esc.x, 0.0001)
	d["sy"] = snappedf(esc.y, 0.0001)
	d["sz"] = snappedf(esc.z, 0.0001)
	_refazer_no(i)
	_sujar()
	estado_mudou.emit()


## Com a peça girada de 90 em 90°, o eixo local (0 = x, 2 = z) vira qual eixo do mundo no chão (0 = X, 1 = Z).
static func _eixo_mundo(t: Transform3D, eixo: int) -> int:
	var v: Vector3 = t.basis[eixo]
	if absf(v.x) > 0.99:
		return 0
	if absf(v.z) > 0.99:
		return 1
	return -1


static func _vec_eixo(eixo: int, valor: float, outro: int, valor_outro: float) -> Vector3:
	var v := Vector3.ZERO
	v[eixo] = valor
	v[outro] = valor_outro
	return v


func _desenhar_alcas() -> void:
	var pts := _alcas_mundo()
	if pts.is_empty():
		return
	var tela: Array[Vector2] = []
	for p in pts:
		if camera.is_position_behind(p):
			return
		tela.append(camera.unproject_position(p))
	var amarelo := Color("#F7D154")
	for k in 4:
		_overlay.draw_line(tela[k], tela[(k + 1) % 4], Color(1, 0.82, 0.2, 0.7), 1.5)
	_overlay.draw_line(tela[8], (tela[0] + tela[2]) / 2.0, Color(1, 0.82, 0.2, 0.7), 1.5)
	var ativa := -1
	if _arrasto == Arrasto.ALCA and not _alca.is_empty():
		ativa = _LADOS_ALCA.find(_alca["lado"])
	for k in tela.size():
		var destaque := k == _alca_sobre or k == ativa
		var r := 8.0 if destaque else 6.0
		var cor := Color.WHITE if destaque else (Color("#7FD8FF") if k == 8 else amarelo)
		if k < 4:
			_overlay.draw_rect(Rect2(tela[k] - Vector2(r, r), Vector2(r, r) * 2), cor, true)
			_overlay.draw_rect(Rect2(tela[k] - Vector2(r, r), Vector2(r, r) * 2), Color(0.1, 0.1, 0.12), false, 1.5)
		else:
			_overlay.draw_circle(tela[k], r, Color(0.1, 0.1, 0.12))
			_overlay.draw_circle(tela[k], r - 1.5, cor)
	if _arrasto == Arrasto.ALCA and not _alca.is_empty():
		var d := pecas[int(_alca["i"])]
		var tam := Catalogo.aabb(d["id"], _esc(d)).size
		var txt := "%.2f × %.2f × %.2f m" % [tam.x, tam.y, tam.z]
		var f := ThemeDB.fallback_font
		var mp := get_viewport().get_mouse_position() + Vector2(18, -12)
		_overlay.draw_string_outline(f, mp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0.1, 0.1, 0.12))
		_overlay.draw_string(f, mp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)


# ================================================================ salvar / abrir
func exportar() -> Dictionary:
	var dados := {"versao": 2, "pecas": pecas}
	if estilo_ps1:
		dados["ambientacao"] = "ps1_pastel"
	if modo_cena:
		dados["modo"] = "cena"
	return dados


func importar(dados: Dictionary) -> int:
	_set_selecao([])
	_limpar_nos()
	estilo_ps1 = dados.get("ambientacao", "") == "ps1_pastel"
	modo_cena = dados.get("modo", "") == "cena"
	var lista: Array = dados.get("pecas", [])
	for item in lista:
		if item is Dictionary and Catalogo.pecas().has(String(item.get("id", ""))):
			_adicionar(_normalizar(item))
	_historico.clear()
	_refazer.clear()
	sujo = false
	sujo_auto = false
	versao += 1
	estado_mudou.emit()
	return pecas.size()


## Liga e desliga o modo cenário (Opções do Montador). Fica salvo no mapa.
func definir_modo_cena(v: bool) -> void:
	if modo_cena == v:
		return
	modo_cena = v
	sujo = true
	sujo_auto = true
	estado_mudou.emit()
	aviso.emit("Cenário de conversa: %s" % ("ligado (no teste só anda e conversa)" if v else "desligado"))


func posicao_inicio() -> Vector3:
	for d in pecas:
		if d["id"] == "spawn_jogador":
			return Vector3(d["x"], d["y"] + 0.1, d["z"])
	return Vector3(0, 0.1, 0)


## Para onde o jogador olha ao começar o teste (o giro do "Início do jogador").
func giro_inicio() -> float:
	for d in pecas:
		if d["id"] == "spawn_jogador":
			return deg_to_rad(d["giro"])
	return 0.0


func set_ativo(valor: bool) -> void:
	ativo = valor
	_grade.visible = valor
	_grade_parede.visible = false
	_fantasma.visible = false
	if _fantasma_grupo:
		_fantasma_grupo.visible = false
	_caixa_previa.visible = false
	_arrasto = Arrasto.NADA
	_overlay.visible = valor
	if not valor:
		_set_selecao([])
		_sobre = -1
		_atualizar_destaques()
	_atualizar_visibilidade()
	if valor:
		camera.make_current()


const NOMES_FERRAMENTA := ["Colocar", "Selecionar", "Sala"]


func estado_texto() -> String:
	var alvo_txt := ""
	if not selecao.is_empty():
		alvo_txt = "%d selecionada(s)" % selecao.size()
	elif not grupo.is_empty():
		alvo_txt = "Carimbo: %d peças" % grupo.size()
	else:
		alvo_txt = "Peça: %s" % Catalogo.pecas()[peca_atual]["nome"]
	var grade := "livre" if passo == 0.0 else ("%d cm" % roundi(passo * 100) if passo < 1.0 else "%d m" % roundi(passo))
	var pouso := ""
	if ferramenta == Ferramenta.COLOCAR:
		pouso = " | pousa em %.2f m" % altura_pouso
	var g_txt := grupo_giro if not grupo.is_empty() else giro
	return "%s%s | %s | Andar %d | %s | giro %d° (passo %d°) | grade %s%s%s | %d peças" % [
		"* " if sujo else "", NOMES_FERRAMENTA[ferramenta], "3D" if vista_3d else "De cima",
		andar(), alvo_txt, roundi(g_txt), roundi(passo_giro), grade, pouso, " | empilhar" if empilhar else "", pecas.size()]
