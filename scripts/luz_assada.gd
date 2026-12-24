class_name LuzAssada
extends Node
## Luz assada por vértice, do jeito dos jogos antigos (PS1, Half-Life, Quake 3 nos modelos):
## nenhuma luz de verdade na cena. Cada vértice de cada peça ganha uma cor de luz calculada uma vez:
##   - ambiente: mais claro para quem olha para cima, mais escuro para quem olha para baixo;
##   - cantos escuros: perto de parede, embaixo de mesa e balcão o vértice escurece (oclusão);
##   - luminárias: cada uma ilumina os vértices no alcance, virados para ela, se nada sólido estiver
##     no meio (sombra de paredes, mesas, balcões);
##   - luz rebatida (noite): onde a luminária bate no chão ou na parede nasce uma luz fraca e larga, que
##     clareia o teto, os cantos e a sala do lado (passa pelo vidro);
##   - céu: o que não tem nada em cima ganha a luz azulada de fora.
## O shader (catalogo.gd) só multiplica a cor da peça pela luz do vértice, e a placa de vídeo
## mistura de um vértice para o outro: gradiente liso, sem "escadinha" e sem custo por pixel.
## As caixas grandes têm cortes a cada 0,75 m (Catalogo.subdividir) para a luz ter onde desenhar.
## Roda numa thread separada e só depois que o mapa para de mudar por um instante: o jogo não trava.

const CELULA := 0.25
## As camadas da grade começam no topo do piso (5 cm acima do andar): o piso não "come" a sala.
const BASE_Y := 0.05
const MAX_CELULAS := 3_000_000
const ESPERA := 0.4  # segundos sem mudar o mapa antes de recalcular
const PASSO := 0.25  # metros entre os testes do raio de sombra
const SAIDA_LUZ := 0.35  # o raio ignora o que está colado na luminária (laje, a própria peça)
const SAIDA_VERTICE := 0.3  # e o que está colado no vértice (a própria peça)
## Peças menores que isto (maior lado, em metros) não fazem sombra de luminária.
const MIN_BLOQUEIO := 1.0
const SEM_BLOQUEIO := ["spawn_jogador", "ponto_nascimento", "marcador_zona"]

var construtor: Construtor
## Luz de todo lado (0,1 a 1). Vem do painel ("Luz do ambiente").
var ambiente := 0.42
## Cores do ambiente: de cima (teto claro, um pouco frio) e de baixo (chão, mais quente e escuro).
var ambiente_cima := Color(0.86, 0.86, 0.87)
## O teto (face virada para baixo) recebe a luz que volta do chão: bem claro, para o painel aceso
## se destacar sem o teto ficar cinza.
var ambiente_baixo := Color(0.88, 0.88, 0.89)
## Paredes (faces em pé): um pouco menos, para dar volume entre chão, parede e teto.
var ambiente_lado := Color(0.78, 0.78, 0.79)
var ceu := Color(0.16, 0.18, 0.24)
## Força das luminárias.
var forca := 0.5
## Quanto os cantos escurecem (0 = nada, 1 = preto).
var oclusao := 0.45
## O alcance das luminárias no cálculo é maior que o da luz clássica: a poça de luz chega no chão
## mesmo com teto alto, e a borda dela some devagar.
var alcance_extra := 1.4
## Spot de trilho: luz concentrada que lava a parede; mais fraco que o painel, senão a parede
## com grafite satura e o desenho perde contraste.
## Parede em pé: luz direta até aqui entra inteira; o excesso entra multiplicado por RASPAO_EXCESSO.
const RASPAO_PAREDE := 0.4
const RASPAO_EXCESSO := 0.35
## Altura comum de luminária até o chão (m). Mais alta que isso, a luminária ganha força.
const ALTURA_NORMAL := 2.75
## Quanto da cor quente da luminária fica (o resto vira branco): chão branco não vira bege.
var tom_luz := 0.4
## Cor das luminárias no clima escolhido (alfa 0 = a cor de cada luminária).
var cor_luz := Color(1, 1, 1, 0)
## Força dos spots de trilho.
var forca_spot := 0.25
## Daqui para cima a luz satura devagar até TETO_LUZ (branco não estoura chapado).
const JOELHO := 1.0
const TETO_LUZ := 1.4
## Parede (face em pé) satura antes: parede clara com várias luminárias perto não lava (o grafite
## branco continua se destacando). Em sala de teto alto o limite sobe junto com a força das luminárias.
const JOELHO_PAREDE := 0.9
const TETO_PAREDE := 1.04
## Último cálculo: quanto tempo levou (ms), quantas luminárias e quantos vértices.
## A noite mantém luz fria no ambiente e focos âmbar nos balcões, portas e caminhos.
## O preenchimento difuso mantém móveis baixos e bordas de degraus visíveis nas sombras.
const CLIMAS := {
	"dia": {"cima": Color(0.86, 0.86, 0.87), "baixo": Color(0.88, 0.88, 0.89), "lado": Color(0.78, 0.78, 0.79),
		"ceu": Color(0.16, 0.18, 0.24), "forca": 0.5, "alcance": 1.4, "tom": 0.4, "cor": Color(1, 1, 1, 0), "spot": 0.25, "meia": 0.0, "rebote": 0.0},
	"noite": {"cima": Color(0.31, 0.27, 0.44), "baixo": Color(0.38, 0.33, 0.45), "lado": Color(0.41, 0.36, 0.52),
		"ceu": Color(0.10, 0.09, 0.22), "forca": 0.92, "alcance": 1.6, "tom": 0.85, "cor": Color(1.0, 0.74, 0.43), "spot": 0.85, "meia": 1.8, "rebote": 0.26},
}
## Queda da luz. 0 = curva antiga (1 - d²/r²). Maior que 0: queda natural, a luz cai pela metade a esta
## distância (m) e depois some bem devagar até o alcance, sem borda cortada.
var meia_luz := 0.0
## Quanto da luz que bate no chão e nas paredes volta para a sala (0 = nada).
var rebote := 0.0
## Cor do que rebate (madeira e parede rosada), alcance (m) e tamanho da mancha (m).
const COR_REBOTE := Color(1.0, 0.78, 0.62)
const ALCANCE_REBOTE := 8.0
const MEIA_REBOTE := 2.2
## Rebotes mais perto que isto (m) e na mesma face viram um só.
const JUNTA_REBOTE := 1.5
## Quanto da luz de um lado do tecido aparece do outro lado (cortina).
const TRANSLUCIDO := 0.8
## Vértices por tarefa: o cálculo é dividido entre os núcleos do processador.
const LOTE_VERTICES := 192
## Luz mais fraca que isto nem é calculada (queda natural).
const CORTE := 0.01
var clima := "dia"


## Troca o clima (cores do ambiente e das luminárias) e recalcula.
func definir_clima(nome: String) -> void:
	if not CLIMAS.has(nome):
		nome = "dia"
	clima = nome
	var c: Dictionary = CLIMAS[nome]
	ambiente_cima = c["cima"]
	ambiente_baixo = c["baixo"]
	ambiente_lado = c["lado"]
	ceu = c["ceu"]
	forca = c["forca"]
	alcance_extra = c["alcance"]
	tom_luz = c["tom"]
	cor_luz = c["cor"]
	forca_spot = c["spot"]
	meia_luz = c["meia"]
	rebote = c["rebote"]
	recalcular()


var ultimo_ms := 0
var ultimo_luzes := 0
var ultimo_vertices := 0

var _versao := -1
var _espera := -1.0
## Luz por zona (mapa com zonas: Construtor.zonas_vis). Ligado, cada cálculo só assa os lotes das
## zonas pedidas que ainda faltam (pedir_zonas): a área do jogador primeiro, antes do jogo começar,
## e as vizinhas depois, aos poucos, antes de ele conseguir chegar lá.
var por_zona := false
var _zonas_pedidas: Dictionary = {}
var _zonas_feitas: Dictionary = {}
var _zonas_no_calculo: Dictionary = {}
var _fora_feito := false  # lotes fora de todas as zonas e peças soltas (vão no 1º cálculo)
## Com pressa (tela de carregamento): começa o cálculo sem esperar o mapa "parar de mudar".
var pressa := false
## Progresso do cálculo que está rodando (tarefas prontas / total), para a tela de carregamento.
var _tarefas_total := 0
var _tarefas_feitas := 0
var _thread: Thread
var _cancelar := false
var _inicio := 0
var _lotes := -1
## O mapa mudou enquanto a thread calculava: quando ela terminar, calcula de novo.
var _pendente := false

## Opções do Montador (painel, "Sombras e luz"), gravadas em user://opcoes.cfg:
## - no_montador: calcula a luz também no modo de edição. Desligado, a luz só é calculada
##   quando você entra para testar (F1); no Montador as peças novas ficam com uma luz neutra.
## - com_rebote: a luz rebatida (a parte mais pesada da Noite quente).
var no_montador := true
var com_rebote := true
const OPCOES := "user://opcoes.cfg"
## No Montador espera mais antes de recalcular (arrastar, girar, ajustar várias peças seguidas).
const ESPERA_MONTADOR := 1.0


func _ready() -> void:
	Catalogo.registrar_globais_luz()
	var cfg := ConfigFile.new()
	cfg.load(OPCOES)
	no_montador = cfg.get_value("luz_montador", "calcular", true)
	com_rebote = cfg.get_value("luz_montador", "rebote", true)
	_montar_opcoes.call_deferred()


## Põe as duas caixinhas no painel, embaixo de "Luz do ambiente" (só aparecem com a luz assada).
func _montar_opcoes() -> void:
	var painel: Node = get_parent().get("painel") if get_parent() else null
	var caixa: Variant = painel.get("_caixa_assada") if painel else null
	if not (caixa is VBoxContainer):
		return
	var c1 := CheckBox.new()
	c1.text = "Calcular a luz no Montador"
	c1.tooltip_text = "Desligado: a luz só é calculada quando você entra para testar (F1).\nNo Montador as peças novas ficam com uma luz neutra. Bem mais leve para montar o mapa."
	c1.focus_mode = Control.FOCUS_NONE
	c1.button_pressed = no_montador
	c1.toggled.connect(func(v: bool) -> void:
		no_montador = v
		_gravar_opcoes()
		if v:
			recalcular())
	(caixa as VBoxContainer).add_child(c1)
	var c2 := CheckBox.new()
	c2.text = "Luz rebatida (Noite quente)"
	c2.tooltip_text = "A luz que bate no chão e nas paredes volta fraquinha para a sala e passa pelo vidro.\nDesligado: a luz fica um pouco mais seca e o cálculo fica bem mais rápido."
	c2.focus_mode = Control.FOCUS_NONE
	c2.button_pressed = com_rebote
	c2.toggled.connect(func(v: bool) -> void:
		com_rebote = v
		_gravar_opcoes()
		recalcular())
	(caixa as VBoxContainer).add_child(c2)


func _gravar_opcoes() -> void:
	var cfg := ConfigFile.new()
	cfg.load(OPCOES)
	cfg.set_value("luz_montador", "calcular", no_montador)
	cfg.set_value("luz_montador", "rebote", com_rebote)
	cfg.save(OPCOES)


## No Montador (não testando).
func _editando() -> bool:
	return construtor.ativo


## Arrastando algo no Montador (alça de tamanho, mover, pintar, apagar): não calcula no meio.
func _arrastando() -> bool:
	if not _editando():
		return false
	var a: Variant = construtor.get("_arrasto")
	return (a is int and a != 0) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
		or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)


func _exit_tree() -> void:
	_parar_thread()


func _process(delta: float) -> void:
	if construtor == null or not Catalogo.luz_assada:
		return
	# a thread terminou: pega o resultado (não trava: ela já acabou)
	if _thread and _thread.is_started() and not _thread.is_alive():
		var r: Variant = _thread.wait_to_finish()
		_thread = null
		_cancelar = false
		if r is Dictionary and not (r as Dictionary).is_empty() and not _pendente:
			_aplicar(r)
			if por_zona and not _parcial:
				_zonas_feitas.merge(_zonas_no_calculo)
				_fora_feito = true
		_parcial = false
		_zonas_no_calculo = {}
		if not _mudaram.is_empty():
			_espera = maxf(_espera, 0.02)
		if por_zona and not _pendente and not _faltam().is_empty():
			_espera = maxf(_espera, 0.02)  # ainda tem zona pedida esperando: a próxima
		if _pendente:
			_pendente = false
			_espera = maxf(_espera, 0.05)
	if not _entregar.is_empty():
		_entregar_um()
		if _entregar.is_empty() and not _mudaram.is_empty():
			_espera = maxf(_espera, 0.02)
	# Montador com a luz desligada: não calcula; ao entrar para testar a versão é outra e calcula
	if _editando() and not no_montador:
		_espera = -1.0
		return
	# juntar as malhas (modo de teste) troca as malhas sem mudar a versão do mapa
	if construtor.versao != _versao or construtor.qtd_lotes() != _lotes:
		_versao = construtor.versao
		_lotes = construtor.qtd_lotes()
		_espera = ESPERA_MONTADOR if _editando() else (0.02 if pressa else ESPERA)
		_zonas_feitas.clear()
		_fora_feito = false
		_entregar.clear()  # o mapa mudou: tudo vai ser calculado de novo
		_mudaram.clear()
		# o cálculo que está rodando já ficou velho: avisa para ele parar (sem esperar por ele)
		if _thread:
			_cancelar = true
			_pendente = true
	if _espera > 0.0:
		if _arrastando():
			_espera = maxf(_espera, ESPERA_MONTADOR * 0.5)
			return
		_espera -= delta
		if _espera <= 0.0 and _thread == null:
			_comecar()


## Está calculando agora (para o painel mostrar "assando a luz...").
func assando() -> bool:
	return _thread != null or _espera > 0.0 or _pendente


## Pede a luz destas zonas (nomes de Construtor.zonas_vis). Elas entram na fila do próximo cálculo.
func pedir_zonas(nomes: Array) -> void:
	var novas := false
	for n in nomes:
		if not _zonas_pedidas.has(n):
			_zonas_pedidas[n] = true
			novas = true
	if novas and _thread == null and _espera <= 0.0:
		_espera = 0.02


## Zonas pedidas que ainda não foram assadas (nem estão no cálculo de agora).
func _faltam() -> Array:
	var lista: Array = []
	for n in _zonas_pedidas:
		if not _zonas_feitas.has(n) and not _zonas_no_calculo.has(n):
			lista.append(n)
	return lista


## As zonas já têm luz (e os lotes de fora das zonas também).
func zonas_prontas(nomes: Array) -> bool:
	if not por_zona:
		return not assando()
	if not _fora_feito or _versao != construtor.versao or _lotes != construtor.qtd_lotes():
		return false
	for n in nomes:
		if not _zonas_feitas.has(n):
			return false
	return true


## 0 a 1: quanto do cálculo de agora já foi feito.
func progresso() -> float:
	if _thread == null:
		return 0.0
	return clampf(float(_tarefas_feitas) / maxf(float(_tarefas_total), 1.0), 0.0, 1.0)


## Recalcula já (sem esperar), por exemplo ao abrir um mapa ou mudar a luz do ambiente.
func recalcular() -> void:
	_versao = -1


func _parar_thread() -> void:
	if _thread:
		_cancelar = true
		_thread.wait_to_finish()
		_thread = null
		_cancelar = false


func _comecar() -> void:
	if _thread:
		# ainda calculando o anterior: pede para parar e começa quando ele terminar (sem travar o jogo)
		_cancelar = true
		_pendente = true
		return
	var zonas := {}
	if por_zona:
		for n in _faltam():
			zonas[n] = true
		if zonas.is_empty() and _fora_feito:
			_comecar_parcial()  # nenhuma zona nova: só as lâmpadas que mudaram
			return
	elif not _mudaram.is_empty() and _comecar_parcial():
		return
	var d := _coletar(zonas)
	_zonas_no_calculo = zonas
	if d.is_empty():
		_zonas_feitas.merge(zonas)
		_zonas_no_calculo = {}
		_fora_feito = true
		return
	_inicio = Time.get_ticks_msec()
	_thread = Thread.new()
	_thread.start(_assar.bind(d), Thread.PRIORITY_LOW)


## Quem recebe luz: as malhas das peças (ou os lotes, quando juntas) e o que estiver no grupo "luz_vertice".
## Por zona: só os lotes das "zonas" (e, no 1º cálculo, os de fora das zonas e as peças soltas).
## tudo: também as peças soltas (cálculo parcial, depois que elas já foram assadas).
func _alvos(zonas: Dictionary = {}, tudo := false) -> Array[MeshInstance3D]:
	var lista: Array[MeshInstance3D] = []
	var candidatos: Array = []
	var com_soltas := tudo or not por_zona or not _fora_feito
	if com_soltas:
		for no in construtor._nos:
			if is_instance_valid(no):
				candidatos.append_array(no.find_children("*", "MeshInstance3D", true, false))
	var lotes := construtor.get_node_or_null("Lotes")
	if lotes:
		for lote in lotes.get_children():
			if por_zona:
				var z: String = construtor.zona_do_lote(lote)
				if not (zonas.has(z) or (z == "" and com_soltas)):
					continue
			candidatos.append(lote)
	if com_soltas:
		candidatos.append_array(get_tree().get_nodes_in_group("luz_vertice"))
	for c in candidatos:
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null or mi.has_meta("agrupada") or not mi.is_inside_tree():
			continue
		if Catalogo.shader_com_luz(mi.material_override):
			lista.append(mi)
	return lista


## Junta (na thread principal) as caixas sólidas, as luminárias e os vértices de todas as peças.
func _coletar(zonas: Dictionary = {}) -> Dictionary:
	var caixas := PackedFloat32Array()
	var luzes: Array = []
	var tecidos := {}
	var menor := Vector3(INF, INF, INF)
	var maior := Vector3(-INF, -INF, -INF)
	for i in construtor._nos.size():
		var no := construtor._nos[i]
		if not is_instance_valid(no) or not no.is_inside_tree():
			continue
		var id: String = construtor.pecas[i]["id"]
		var def: Dictionary = Catalogo.pecas()[id]
		if id.begins_with("cortina_"):
			for filho in no.find_children("*", "MeshInstance3D", true, false):
				# só o pano (a peça grande); o cano e a barra são opacos
				var cx: AABB = (filho as MeshInstance3D).global_transform * (filho as MeshInstance3D).get_aabb()
				if cx.size.y > 0.3:
					tecidos[filho] = cx.grow(0.02)
		if (def.has("luzes") or def.has("luz_tela") or def.has("luz_objeto")):
			for filho in no.get_children():
				if filho is Node3D and filho.has_meta("tipo"):
					if String(filho.get_meta("tipo")) == "tela":
						continue  # a tela do monitor ilumina ao vivo (telas.gd): ele voa com tiro
					var m := filho as Node3D
					var t := m.global_transform
					luzes.append({
						"pos": t.origin, "dir": (-t.basis.z).normalized(), "tipo": String(m.get_meta("tipo", "omni")),
						"alcance": float(m.get_meta("alcance", 5.0)), "energia": float(m.get_meta("energia", 1.0)),
						"cor": m.get_meta("cor", Color.WHITE), "angulo": float(m.get_meta("angulo", 35.0)),
						"parede": m.get_meta("parede", false), "no": no.get_instance_id(),
					})
			if def.has("luzes"):
				continue  # a própria luminária não faz sombra (a carcaça do monitor faz)
		if id in SEM_BLOQUEIO or def.get("especial", "") != "":
			continue
		for filho in no.find_children("*", "MeshInstance3D", true, false):
			var mi := filho as MeshInstance3D
			if mi.mesh == null or mi.has_meta("luz_ignorar_caixa") or mi.has_meta("luz_caixas_vazadas") or _transparente(mi.material_override):
				continue
			# só o que é grande faz sombra de luminária: banqueta, monitor, teclado ficam com a
			# sombra de contato (sombras.gd). Sombra pequena por vértice vira borrão no chão.
			if not (mi.mesh is BoxMesh or mi.has_meta("bloqueia_luz")):
				continue
			var caixa: AABB = mi.global_transform * mi.get_aabb()
			if maxf(caixa.size.x, maxf(caixa.size.y, caixa.size.z)) < MIN_BLOQUEIO:
				continue
			caixas.append_array([caixa.position.x, caixa.position.y, caixa.position.z, caixa.end.x, caixa.end.y, caixa.end.z])
			menor = menor.min(caixa.position)
			maior = maior.max(caixa.end)
	for l in luzes:
		menor = menor.min(l["pos"])
		maior = maior.max(l["pos"])
	# vértices de quem recebe luz (cópias: a thread não mexe nas malhas)
	var alvos := _alvos(zonas)
	var malhas: Array = []
	var vertices := 0
	for mi in alvos:
		var sup: Array = []
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			sup.append(arr)
			vertices += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var caixa_mi: AABB = mi.global_transform * mi.get_aabb()
		var tecido := false
		for cx in tecidos.values():
			tecido = tecido or caixa_mi.intersects(cx)
		malhas.append({"mi": mi, "malha": mi.mesh, "xf": mi.global_transform, "sup": sup, "tecido": tecido})
	if malhas.is_empty():
		return {}
	if caixas.is_empty():
		menor = Vector3.ZERO
		maior = Vector3.ONE
	var c := CELULA
	var ox := floorf(menor.x / c) * c - 2.0 * c
	var oz := floorf(menor.z / c) * c - 2.0 * c
	var oy := BASE_Y + floorf((menor.y - BASE_Y) / c) * c - c
	var nx := int(ceil((maior.x - ox) / c)) + 2
	var nz := int(ceil((maior.z - oz) / c)) + 2
	var ny := int(ceil((maior.y - oy) / c)) + 2
	if nx * ny * nz > MAX_CELULAS:
		c *= pow(float(nx * ny * nz) / MAX_CELULAS, 1.0 / 3.0)
		ox = floorf(menor.x / c) * c - 2.0 * c
		oz = floorf(menor.z / c) * c - 2.0 * c
		nx = int(ceil((maior.x - ox) / c)) + 2
		nz = int(ceil((maior.z - oz) / c)) + 2
		ny = int(ceil((maior.y - oy) / c)) + 2
	return {"caixas": caixas, "luzes": luzes, "c": c, "o": Vector3(ox, oy, oz), "n": Vector3i(nx, ny, nz),
		"malhas": malhas, "vertices": vertices, "ambiente": ambiente, "tecidos": tecidos.values(),
		"apagadas": _apagadas.duplicate()}


static func _transparente(m: Material) -> bool:
	if m is ShaderMaterial:
		var cor: Variant = (m as ShaderMaterial).get_shader_parameter("cor")
		return cor is Color and (cor as Color).a < 0.99
	if m is StandardMaterial3D:
		return (m as StandardMaterial3D).albedo_color.a < 0.99
	return false


# ---------------------------------------------------------------- thread
var _solido := PackedByteArray()
var _o := Vector3.ZERO
var _n := Vector3i.ZERO
var _c := CELULA
var _esc_amb := 1.0


## Luminárias do último cálculo (com o reforço de teto alto), para amostrar a luz num ponto.
var _luzes_amostra: Array = []


## Luz num ponto do mapa, para o que se mexe (mão e arma do jogador), como o "light grid" dos jogos
## antigos: {"ambiente": Color, "direta": Color, "dir": direção de onde a luz vem}.
## Só lê a grade quando a thread não está mexendo nela; senão devolve {}.
func amostrar(p: Vector3) -> Dictionary:
	if (assando() and not _parcial) or _solido.is_empty():
		return {}
	var amb := (ambiente_cima.lerp(ambiente_lado, 0.5)) * _esc_amb
	var q := p
	var aberto := true
	while q.y < _o.y + _n.y * _c:
		if _cheio(q):
			aberto = false
			break
		q.y += _c
	if aberto:
		amb += ceu * 0.5
	var direta := Color(0, 0, 0)
	var dir := Vector3.ZERO
	for l in _luzes_amostra:
		var lp: Vector3 = l["pos"]
		var dv := lp - p
		var d2 := dv.length_squared()
		var r := _raio(l)
		if d2 > r * r or d2 < 0.0001:
			continue
		var ldir := dv / sqrt(d2)
		var att := _queda(d2, r, l) * float(l["energia"]) * forca
		var ca := -ldir.dot(l["dir"])
		if l["tipo"] in ["spot", "tela"]:
			var cc := cos(deg_to_rad(float(l["angulo"])))
			att *= clampf((ca - cc + 0.1) / 0.2, 0.0, 1.0)
			att *= forca_spot if l["tipo"] == "spot" else 1.0
		else:
			att *= 0.4 + 0.6 * maxf(ca, 0.0)
		if att < 0.01 or _bloqueado(p, lp if l["tipo"] in ["rebote", "objeto"] else lp - ldir * SAIDA_LUZ):
			continue
		var lc: Color = l["cor"] if l["tipo"] in ["tela", "rebote", "objeto"] else Color.WHITE.lerp(cor_luz if cor_luz.a > 0.0 else l["cor"], tom_luz)
		direta += lc * att
		dir += ldir * att
	# sala distante no escuro: quem está lá dentro escurece junto
	var claro := 1.0 - SalasLonge.escuro_em(p) * 0.85
	amb *= claro
	direta *= claro
	return {"ambiente": amb, "direta": direta, "dir": dir.normalized() if dir.length() > 0.001 else Vector3.UP}


## Até onde a luz chega (m). O rebote já nasce com o alcance certo; a tela do monitor continua curta.
func _raio(l: Dictionary) -> float:
	if l["tipo"] in ["rebote", "objeto"]:
		return l["alcance"]
	if l["tipo"] == "tela" and meia_luz > 0.0:
		return float(l["alcance"]) * 1.4
	return float(l["alcance"]) * alcance_extra


## Quanto da luz sobra à distância (ao quadrado) d2. r = alcance.
func _queda(d2: float, r: float, l: Dictionary) -> float:
	var x := d2 / (r * r)
	if meia_luz <= 0.0:
		return 1.0 - x
	if l["tipo"] in ["tela", "objeto"]:
		return (1.0 - x) * (1.0 - x)
	# luminária de teto alto ("k") espalha mais: a metade fica mais longe
	var meia := MEIA_REBOTE if l["tipo"] == "rebote" else meia_luz * float(l.get("k", 1.0))
	var janela := 1.0 - x * x
	return janela * janela / (1.0 + d2 / (meia * meia))


## Onde a luz das luminárias bate (chão, parede, mesa) nasce uma luz fraca virada para a sala: é o que
## clareia o teto e os cantos. 5 raios por painel, 1 por spot; os que caem juntos viram um só.
func _criar_rebotes(luzes: Array) -> Array:
	var grupos := {}
	for l in luzes:
		if l["tipo"] in ["tela", "objeto"]:
			continue
		var dirs: Array = [l["dir"]]
		var parte := rebote * float(l["energia"])
		if l["tipo"] == "spot":
			parte *= forca_spot * 0.3  # facho estreito: pouca luz no total
		else:
			dirs = [Vector3.DOWN, Vector3(1, -0.8, 0), Vector3(-1, -0.8, 0), Vector3(0, -0.8, 1), Vector3(0, -0.8, -1)]
			parte /= dirs.size()
		for d in dirs:
			var dir: Vector3 = (d as Vector3).normalized()
			var p: Vector3 = (l["pos"] as Vector3) + dir * SAIDA_LUZ
			var passo := dir * 0.125
			var andou := 0.0
			while andou < 9.0 and not _cheio(p):
				p += passo
				andou += 0.125
			if andou <= 0.0 or andou >= 9.0:
				continue
			var antes := p - passo
			var n := -dir
			for eixo in 3:
				var q := antes
				q[eixo] = p[eixo]
				if _cheio(q):
					n = Vector3.ZERO
					n[eixo] = -signf(dir[eixo])
					break
			var lugar := antes + n * 0.3
			if _cheio(lugar):
				lugar = antes
			var chave := [Vector3i((lugar / JUNTA_REBOTE).floor()), Vector3i(n.round())]
			var e := parte / (1.0 + andou * andou / 36.0)
			if grupos.has(chave):
				var g: Dictionary = grupos[chave]
				g["energia"] += e
			else:
				grupos[chave] = {"pos": lugar, "dir": n, "tipo": "rebote", "alcance": ALCANCE_REBOTE,
					"energia": e, "cor": COR_REBOTE, "angulo": 90.0, "k": 1.0}
	return grupos.values()


func _cheio(p: Vector3) -> bool:
	var ix := int(floorf((p.x - _o.x) / _c))
	var iy := int(floorf((p.y - _o.y) / _c))
	var iz := int(floorf((p.z - _o.z) / _c))
	if ix < 0 or iy < 0 or iz < 0 or ix >= _n.x or iy >= _n.y or iz >= _n.z:
		return false
	return _solido[(iy * _n.z + iz) * _n.x + ix] != 0


## Anda de a até b (em passos de PASSO) e diz se bateu em algo sólido.
func _bloqueado(a: Vector3, b: Vector3) -> bool:
	var d := b - a
	var dist := d.length()
	if dist < 0.001:
		return false
	var passos := int(dist / PASSO) + 1
	var dp := d / passos
	var p := a + dp * 0.5
	# caminho rápido (o raio inteiro dentro da grade): sem chamar função a cada passo
	var g := (p - _o) / _c
	var gd := dp / _c
	var gf := g + gd * (passos - 1)
	var mn := g.min(gf)
	var mx := g.max(gf)
	if mn.x >= 0.0 and mn.y >= 0.0 and mn.z >= 0.0 and mx.x < _n.x - 0.01 and mx.y < _n.y - 0.01 and mx.z < _n.z - 0.01:
		var nx := _n.x
		var nz := _n.z
		for _k in passos:
			if _solido[(int(g.y) * nz + int(g.z)) * nx + int(g.x)] != 0:
				return true
			g += gd
		return false
	for _k in passos:
		if _cheio(p):
			return true
		p += dp
	return false


## Roda na thread. Devolve {cores, ...} ou {} se foi cancelado.
func _assar(d: Dictionary) -> Dictionary:
	_c = d["c"]
	_o = d["o"]
	_n = d["n"]
	var c := _c
	var nx := _n.x
	var ny := _n.y
	var nz := _n.z
	_solido = PackedByteArray()
	_solido.resize(nx * ny * nz)
	var cx: PackedFloat32Array = d["caixas"]
	for k in range(0, cx.size(), 6):
		var a := _faixa(cx[k], cx[k + 3], _o.x, c, nx)
		var b := _faixa(cx[k + 2], cx[k + 5], _o.z, c, nz)
		var e := _faixa(cx[k + 1], cx[k + 4], _o.y, c, ny)
		for y in range(e.x, e.y + 1):
			for z in range(b.x, b.y + 1):
				var base := (y * nz + z) * nx
				for x in range(a.x, a.y + 1):
					_solido[base + x] = 1
	var luzes: Array = d["luzes"]
	# luminária em teto alto (recepção, pé-direito duplo) fica mais forte e alcança mais longe,
	# como um projetista faria: a sala alta não fica mais escura que a baixa
	for l in luzes:
		if l["tipo"] == "objeto":
			continue
		var lp: Vector3 = l["pos"]
		# altura até o chão: a menor de 5 medidas em volta (um buraco de escada logo embaixo não
		# conta como "teto alto")
		var h := 8.0
		for desvio in [Vector3.ZERO, Vector3(0.75, 0, 0), Vector3(-0.75, 0, 0), Vector3(0, 0, 0.75), Vector3(0, 0, -0.75)]:
			var hi := 0.0
			var q: Vector3 = lp + desvio + Vector3.DOWN * SAIDA_LUZ
			while hi < h and not _cheio(q):
				q.y -= _c
				hi += _c
			h = minf(h, hi)
		var k := clampf((h + SAIDA_LUZ) / ALTURA_NORMAL, 1.0, 1.6)
		l["alcance"] = float(l["alcance"]) * k
		l["energia"] = float(l["energia"]) * k
		l["k"] = k
	var esc_amb: float = float(d["ambiente"]) / 0.42
	_esc_amb = esc_amb
	_luzes_base = luzes
	var apagadas: Dictionary = d["apagadas"]
	var todas := _com_rebotes(luzes.filter(func(l: Dictionary) -> bool: return not apagadas.has(l["no"])))
	return _assar_malhas(d, todas, [])


## Calcula a luz das malhas. esferas: se não for vazia, só mexe nos vértices dentro delas.
func _assar_malhas(d: Dictionary, todas: Array, esferas: Array) -> Dictionary:
	var amb_cima := ambiente_cima * _esc_amb
	var amb_baixo := ambiente_baixo * _esc_amb
	var topo := _o.y + _n.y * _c
	# divide os vértices em tarefas e espalha pelos núcleos (sobram 2 para o jogo não engasgar)
	var tarefas: Array = []
	var malhas: Array = d["malhas"]
	var tecidos: Array = d.get("tecidos", [])
	for im in malhas.size():
		var sup: Array = malhas[im]["sup"]
		for s in sup.size():
			var total := (sup[s][Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			for ini in range(0, total, LOTE_VERTICES):
				tarefas.append([im, s, ini, mini(ini + LOTE_VERTICES, total)])
	var saida: Array = []
	saida.resize(tarefas.size())
	_tarefas_total = tarefas.size()
	_tarefas_feitas = 0
	var fazer := func(k: int) -> void:
		if not _cancelar:
			saida[k] = _assar_parte(malhas, tarefas[k], todas, tecidos, amb_cima, amb_baixo, topo, esferas)
			_tarefas_feitas += 1  # só para a barra de carregamento (corrida entre núcleos não importa)
	if not tarefas.is_empty():
		var grupo := WorkerThreadPool.add_group_task(fazer, tarefas.size(), maxi(OS.get_processor_count() - 2, 1), false, "luz assada")
		WorkerThreadPool.wait_for_group_task_completion(grupo)
	if _cancelar:
		return {}
	var resultado: Array = []
	for m in malhas:
		var cores_sup: Array = []
		for _s in m["sup"]:
			cores_sup.append(PackedColorArray())
		resultado.append(cores_sup)
	for k in tarefas.size():
		var junta: PackedColorArray = resultado[tarefas[k][0]][tarefas[k][1]]
		junta.append_array(saida[k])
		resultado[tarefas[k][0]][tarefas[k][1]] = junta
	return {"cores": resultado, "malhas": malhas, "luzes": _luzes_base.size(), "vertices": d["vertices"],
		"lista_luzes": todas}


## As luminárias acesas de agora, mais as luzes rebatidas delas, com o alcance útil de cada uma.
func _com_rebotes(luzes: Array) -> Array:
	var todas := luzes.duplicate()
	if rebote > 0.0 and com_rebote:
		todas.append_array(_criar_rebotes(luzes))
	# até onde cada luz ainda faz diferença (passou disso, nem entra na conta)
	for l in todas:
		var rl := _raio(l)
		var util := rl
		if meia_luz > 0.0:
			var pico := float(l["energia"]) * forca * (forca_spot if l["tipo"] == "spot" else 1.0)
			while util > 0.5 and pico * _queda(util * util, rl, l) < CORTE:
				util -= 0.25
			util = minf(util + 0.25, rl)
		l["util2"] = util * util
	return todas


# ---------------------------------------------------------------- lâmpada que quebrou ou voltou
## Só os vértices em volta da lâmpada são refeitos, na thread, e os lotes voltam um por quadro.
var _luzes_base: Array = []
var _apagadas: Dictionary = {}  # id do nó da peça -> true
var _mudaram: Array = []  # [posição, raio] esperando o próximo cálculo
var _parcial := false
var _entregar: Array = []  # [malha, cores, {MeshInstance3D: tentativas}]


## Apaga (ou acende de novo) a luz de uma peça: chame depois de pôr a meta "luz_apagada" no nó.
func mudar_lampada(no: Node3D) -> void:
	if no.has_meta("luz_apagada"):
		_apagadas[no.get_instance_id()] = true
	else:
		_apagadas.erase(no.get_instance_id())
	for f in no.get_children():
		if f is Node3D and f.has_meta("tipo"):
			var r := float(f.get_meta("alcance", 5.0)) * alcance_extra
			# até onde ela muda alguma coisa que se veja (a sobra do alcance é quase nada)
			_mudaram.append([(f as Node3D).global_position, minf(r, 7.5)])
	if _thread == null and _espera <= 0.0:
		_espera = 0.02


func _comecar_parcial() -> bool:
	if _mudaram.is_empty() or _luzes_base.is_empty() or not _entregar.is_empty():
		return false
	var esferas := _mudaram
	_mudaram = []
	var malhas: Array = []
	var vertices := 0
	for mi in _alvos(_zonas_feitas, true):
		var cx: AABB = mi.global_transform * mi.get_aabb()
		if not _toca(cx, esferas):
			continue
		var sup: Array = []
		var assada := true
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			assada = assada and arr[Mesh.ARRAY_COLOR] != null and (arr[Mesh.ARRAY_COLOR] as PackedColorArray).size() > 0
			sup.append(arr)
			vertices += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if assada:
			malhas.append({"mi": mi, "malha": mi.mesh, "xf": mi.global_transform, "sup": sup, "tecido": false})
	if malhas.is_empty():
		return false
	var acesas: Array = _luzes_base.filter(func(l: Dictionary) -> bool: return not _apagadas.has(l.get("no", 0)))
	_parcial = true
	_inicio = Time.get_ticks_msec()
	_thread = Thread.new()
	_thread.start(_assar_perto.bind({"malhas": malhas, "vertices": vertices, "esferas": esferas, "acesas": acesas}), Thread.PRIORITY_LOW)
	return true


static func _toca(cx: AABB, esferas: Array) -> bool:
	for e in esferas:
		if (e[0] as Vector3).distance_squared_to((e[0] as Vector3).clamp(cx.position, cx.end)) < float(e[1]) * float(e[1]):
			return true
	return false


func _assar_perto(d: Dictionary) -> Dictionary:
	return _assar_malhas(d, _com_rebotes(d["acesas"]), d["esferas"])


## Um lote por quadro volta para a tela (refazer todos juntos daria um tranco).
func _entregar_um() -> void:
	var item: Array = _entregar.pop_back()
	if is_instance_valid(item[0]["mi"]) and not _por_malha(item[0], item[1]):
		# o lote mudou no meio (outra peça saiu dele): refaz esse pedaço
		var mi: MeshInstance3D = item[0]["mi"]
		if int(item[2]) < 4:
			var cx: AABB = mi.global_transform * mi.get_aabb()
			_mudaram.append([cx.get_center(), minf(cx.size.length() * 0.5, 7.5)])
			_espera = maxf(_espera, 0.05)


## Uma tarefa: a luz de um pedaço dos vértices de uma malha (roda em qualquer núcleo).
func _assar_parte(malhas: Array, t: Array, luzes: Array, tecidos: Array, amb_cima: Color, amb_baixo: Color, topo: float, esferas: Array = []) -> PackedColorArray:
	var m: Dictionary = malhas[t[0]]
	var arr: Array = m["sup"][t[1]]
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var xf: Transform3D = m["xf"]
	var nb := xf.basis.inverse().transposed()
	var ini: int = t[2]
	var fim: int = t[3]
	var caixa := AABB(xf * vs[ini], Vector3.ZERO)
	for i in range(ini + 1, fim):
		caixa = caixa.expand(xf * vs[i])
	if not esferas.is_empty() and not _toca(caixa, esferas):
		return (arr[Mesh.ARRAY_COLOR] as PackedColorArray).slice(ini, fim)
	# só as luminárias e as cortinas que alcançam este pedaço
	var perto: Array = []
	for l in luzes:
		var q: Vector3 = (l["pos"] as Vector3).clamp(caixa.position, caixa.end)
		if q.distance_squared_to(l["pos"]) < float(l["util2"]):
			perto.append(l)
	var panos: Array = []
	if meia_luz > 0.0 and m.get("tecido", false):
		panos = tecidos
	var cores := PackedColorArray()
	cores.resize(fim - ini)
	for i in range(ini, fim):
		var p := xf * vs[i]
		var n := Vector3.UP
		if i < ns.size():
			n = (nb * ns[i]).normalized()
		var col := _luz_vertice(p, n, perto, amb_cima, amb_baixo, topo)
		for pano: AABB in panos:
			if pano.has_point(p):
				# tecido: a luz que bate do outro lado atravessa um pouco (a cortina acende por trás)
				var outro := _luz_vertice(p, -n, perto, amb_cima, amb_baixo, topo) * TRANSLUCIDO
				col = Color(maxf(col.r, outro.r), maxf(col.g, outro.g), maxf(col.b, outro.b), col.a)
				break
		# rgb: luz pela metade (cabe até 2x). alfa: o quanto o canto escurece, pela metade
		# (sempre abaixo de 0,5, que é o sinal de "já assado" para o shader)
		cores[i - ini] = Color(col.r * 0.5, col.g * 0.5, col.b * 0.5, (1.0 - col.a) * 0.5)
	return cores


func _luz_vertice(p: Vector3, n: Vector3, luzes: Array, amb_cima: Color, amb_baixo: Color, topo: float) -> Color:
	var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var t2 := n.cross(t1)
	# ponto de onde o vértice "olha" o mundo: na frente da face. Vértice enterrado em outra peça
	# (canto de parede com parede, pé de mesa no chão) procura um ponto livre ali perto, senão vira
	# uma mancha escura que a mistura entre vértices espalha pela face.
	var fora := p + n * SAIDA_VERTICE
	var enterrado := _cheio(fora)
	if enterrado:
		for desvio in [n * 0.55, n * 0.3 + t1 * 0.35, n * 0.3 - t1 * 0.35, n * 0.3 + t2 * 0.35, n * 0.3 - t2 * 0.35, n * 0.8]:
			if not _cheio(p + desvio):
				fora = p + desvio
				enterrado = false
				break
	# --- cantos escuros: pontinhos em volta, na frente da face; quantos caem dentro de algo sólido
	var cheios := 0.0
	for amostra in [n * 0.4 + t1 * 0.35, n * 0.4 - t1 * 0.35, n * 0.4 + t2 * 0.35, n * 0.4 - t2 * 0.35]:
		if _cheio(p + amostra):
			cheios += 1.0
	# o que está na frente da face, até 1,2 m (embaixo da mesa, do balcão)
	var tampa := 0.0
	var k := 0.4
	while k < 1.2:
		if _cheio(fora + n * (k - SAIDA_VERTICE)):
			tampa = 1.0 - (k - 0.4) / 0.8
			break
		k += 0.2
	var ao := 1.0 - oclusao * clampf(cheios / 4.0 * 0.6 + tampa * 0.7, 0.0, 1.0)
	if enterrado:
		ao = 1.0 - oclusao
	# --- ambiente: chão, paredes e teto, cada um com a sua claridade
	var lado := ambiente_lado * _esc_amb
	var col := lado.lerp(amb_cima, n.y) if n.y >= 0.0 else lado.lerp(amb_baixo, -n.y)
	# --- céu: nada em cima até o topo do mapa
	if n.y > -0.5:
		var aberto := true
		var q := fora
		while q.y < topo:
			if _cheio(q):
				aberto = false
				break
			q.y += _c
		if aberto:
			col += ceu * (0.5 + 0.5 * n.y)
	# --- luminárias
	# média do "teto alto" das luminárias que chegam aqui, pesada pela luz de cada uma:
	# parede de sala alta pode ficar mais clara
	var soma_k := 0.0
	var soma_luz := 0.0
	var direta := Color(0, 0, 0, 0)
	var natural := meia_luz > 0.0
	for l in luzes:
		var lp: Vector3 = l["pos"]
		var dv := lp - p
		var d2 := dv.length_squared()
		if d2 > float(l["util2"]) or d2 < 0.0001:
			continue
		var r := _raio(l)
		var dist := sqrt(d2)
		var ldir := dv / dist
		var ndl := n.dot(ldir)
		# "embrulha" um pouco: a luz passa da borda da face sem cortar seco
		var lamb := clampf((ndl + 0.3) / 1.3, 0.0, 1.0)
		if lamb <= 0.0:
			continue
		var att := _queda(d2, r, l) * lamb
		var dir: Vector3 = l["dir"]
		var ca := -ldir.dot(dir)
		var spot: bool = l["tipo"] in ["spot", "tela"]
		var volta: bool = l["tipo"] == "rebote"
		var objeto: bool = l["tipo"] == "objeto"
		if volta:
			att *= 0.25 + 0.75 * maxf(ca, 0.0)
		elif spot:
			var cc := cos(deg_to_rad(float(l["angulo"])))
			att *= clampf((ca - cc + 0.1) / 0.2, 0.0, 1.0)
			att *= forca_spot if l["tipo"] == "spot" else 1.0
		elif objeto:
			att *= 0.3 + 0.7 * maxf(ca, 0.0)
		elif absf(n.y) < 0.5:
			# parede: a luz desce da altura da luminária, mais forte perto dela e sumindo para baixo.
			# (antes o meio da parede ficava mais claro que o topo: uma mancha solta, longe da lâmpada)
			if l.get("parede", false) and absf(ndl * dist) < 1.0:
				continue  # arandela: o facho na própria parede é desenhado por pixel (brilhos.gd)
			att *= 0.62 * clampf((lp.y + 0.7 - p.y) / 0.5, 0.0, 1.0)
		else:
			# painel de teto: joga mais luz para baixo que para os lados, e nada para cima (o teto
			# em volta da luminária fica na sombra dela: assim o painel aceso se destaca)
			att *= (0.4 + 0.6 * maxf(ca, 0.0)) * clampf((lp.y - p.y) / 0.4, 0.0, 1.0)
		att *= float(l["energia"]) * forca
		if natural:
			# o restinho da cauda não vale um raio; desconta para não aparecer degrau
			att -= CORTE
		if att < 0.004:
			continue
		# sombra macia: a luminária é uma placa, testa os cantos dela (spot: 1 raio)
		var vis := 0.0
		var saida := lp - ldir * SAIDA_LUZ
		if volta or objeto:
			vis = 0.0 if _bloqueado(fora, lp) else 1.0
		elif spot:
			vis = 0.0 if _bloqueado(fora, saida) else 1.0
		elif natural and att < 0.06:
			vis = 0.0 if _bloqueado(fora, saida) else 1.0  # longe e fraca: 1 raio basta
		else:
			# 2 cantos opostos da placa: meia-sombra na borda pela metade do custo de 4 raios
			for canto in [Vector3(0.25, 0, 0.25), Vector3(-0.25, 0, -0.25)]:
				if not _bloqueado(fora, saida + canto):
					vis += 0.5
		if vis <= 0.0:
			continue
		var lc: Color = l["cor"] if volta or objeto or l["tipo"] == "tela" else Color.WHITE.lerp(cor_luz if cor_luz.a > 0.0 else l["cor"], tom_luz)
		direta += lc * (att * vis)
		var parte := att * vis
		soma_k += float(l.get("k", 1.0)) * parte
		soma_luz += parte
	# parede em pé: a luz de raspão de UMA luminária entra inteira (coluna, mureta e frente de mesa
	# ficam brancas); o que passa de RASPAO_PAREDE (várias luminárias somadas, como no mural) entra
	# pela metade, e o desenho branco continua se destacando do tijolo
	if absf(n.y) < 0.5:
		var dm := maxf(direta.r, maxf(direta.g, direta.b))
		if dm > RASPAO_PAREDE:
			direta = direta * ((RASPAO_PAREDE + (dm - RASPAO_PAREDE) * RASPAO_EXCESSO) / dm)
	col += direta
	# satura devagar pelo brilho (não por canal, que muda a cor): várias luminárias não estouram
	var m := maxf(col.r, maxf(col.g, col.b))
	var em_pe := absf(n.y) < 0.5
	var k_sala := soma_k / soma_luz if soma_luz > 0.001 else 1.0
	var joelho := JOELHO_PAREDE * k_sala if em_pe else JOELHO
	var teto := TETO_PAREDE * k_sala if em_pe else TETO_LUZ
	if m > joelho:
		var nm := joelho + (teto - joelho) * (1.0 - exp(-(m - joelho) / (teto - joelho)))
		col = col * (nm / m)
	# o canto escuro vai à parte (no alfa): o shader escurece depois do ombro, então o contato
	# aparece até no chão mais iluminado
	col.a = ao
	return col


## Índices das células que a caixa ocupa num eixo: as células cujo centro está dentro da caixa;
## caixa fina (menor que a célula) ocupa só a célula do seu centro.
static func _faixa(mn: float, mx: float, o: float, c: float, n: int) -> Vector2i:
	var a := ceili((mn - o) / c - 0.5)
	var b := floori((mx - o) / c - 0.5)
	if a > b:
		a = floori(((mn + mx) * 0.5 - o) / c)
		b = a
	return Vector2i(clampi(a, 0, n - 1), clampi(b, 0, n - 1))


func _aplicar(r: Dictionary) -> void:
	var malhas: Array = r["malhas"]
	var cores: Array = r["cores"]
	for i in malhas.size():
		if _parcial:
			_entregar.append([malhas[i], cores[i], 0])
		else:
			_por_malha(malhas[i], cores[i])
	_luzes_amostra = r.get("lista_luzes", [])
	ultimo_ms = Time.get_ticks_msec() - _inicio
	ultimo_luzes = r["luzes"]
	ultimo_vertices = r["vertices"]


## Põe as cores novas na malha. false = a malha mudou enquanto a thread calculava.
func _por_malha(m: Dictionary, cores: Array) -> bool:
	var mi: MeshInstance3D = m["mi"] if is_instance_valid(m["mi"]) else null
	# lote de onde saiu uma peça que se mexe (interativos.gd): recebe a luz e esconde a peça de novo
	var ocultas: Array = mi.get_meta("faixas_ocultas", []) if mi else []
	# a peça mudou enquanto a thread calculava: fica para o próximo cálculo
	if mi == null or (mi.mesh != m["malha"] and ocultas.is_empty()):
		return false
	var nova := ArrayMesh.new()
	var sup: Array = m["sup"]
	for s in sup.size():
		var arr: Array = sup[s]
		arr[Mesh.ARRAY_COLOR] = cores[s]
		if not ocultas.is_empty():
			Construtor.ocultar_faixas(arr, ocultas)
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if mi.mesh is BoxMesh:
		mi.set_meta("bloqueia_luz", true)  # continua fazendo sombra depois de virar ArrayMesh
	mi.mesh = nova
	return true
