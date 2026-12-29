extends Node3D
## Cena principal: monta o ambiente leve, o Montador de Mapa e o modo de teste
## (andar pelo mapa, atirar nos bonecos, ajustar armas com F2, voo livre com N).
## Sombras falsas e leves (sem sombra de luz de verdade): "contato" (mancha embaixo das peças) e
## "sol" (sombra esticada na direção do sol). As duas compartilham a malha estática (ver sombras.gd).

const OPCOES := "user://opcoes.cfg"
const TelaPS1 = preload("res://scripts/tela_ps1.gd")

var construtor: Construtor
var painel: Painel
var jogador: Jogador
var atirador: Atirador
var em_teste := false
var _dica: Label
var _aviso_hud: Label
var _tela_ps1: TelaPS1
var _hud_tiro: HudTiro
var _hud_armas: HudArmas
var _medidor: Label
var _ajuste: AjusteArmas
var sol: DirectionalLight3D
var sombras: Sombras
var iluminacao: Iluminacao
var luz_assada: LuzAssada
## Portas, cadeiras e monitores que se mexem no modo de teste (ver interativos.gd).
var interativos: Interativos
## Áreas trancadas que vão sendo compradas com pontos, e pontos de nascimento ativos (progressao.gd).
var progressao: Progressao
## Ondas de criaturas da Estase (horda.gd, zumbi.gd, modelo_zumbi.gd).
var horda: Horda
var loja: Loja
## Janelas com tábuas que as criaturas arrancam e o jogador conserta (barricadas.gd).
var barricadas: Barricadas
## Conversas com pessoas, gato, objetos e áreas de cena (cenas.gd, dialogo.gd).
var cenas: Cenas
## Passos da história do térreo, energia, chefes e fuga (missao.gd) e vantagens/Pack-a-Punch (perks.gd).
var missao: Missao
var perks: Perks
var segredos: Segredos
var radial: RadialArmas
## Céu em camadas, cidade em volta e aves (ceu_cidade.gd). Só no jogo, fora do cenário de conversa.
var ceu_cidade: CeuCidade
## "assada" (por vértice, ver luz_assada.gd), "noite" (assada com clima de noite quente) ou "classica"
var tipo_luz := "assada"
var brilhos: Brilhos
var telas: Telas
## Terreno em 0 m (o "chão de fora"). Ganha buracos em cima das escadas que descem para o subsolo.
var _terreno: MeshInstance3D
var _terreno_forma: StaticBody3D
var _versao_terreno := -1
var _buracos_feitos: Array = []
var _faixas_terreno: Array[Rect2] = []
const TAM_TERRENO := 240.0  # 160 deixava o lado de fora do térreo expandido (x > 80) sem chão


## O jogo abre no cenário de conversa; a última conversa leva ao mapa térreo (@depois mapa).
const MAPA_INICIAL := "sala1_referencia_otimizada"
const MAPA_JOGO := "referencia_terreo"
## Peças que no cenário de conversa não aparecem (além dos marcadores, munição, kit e janelas).
## As portas pagas ficam abertas (não tem pontos para comprar).
const SO_COMBATE := ["arma_parede", "porta_paga"]
const ESTANDE := "estande"
## Pontos ao entrar no estande (dá para abrir a Caixa da Bitonet várias vezes).
const PONTOS_ESTANDE := 200000

func _ready() -> void:
	var cfg := ConfigFile.new()
	cfg.load(OPCOES)
	tipo_luz = _tipo_valido(cfg.get_value("luz4", "tipo", "noite"))
	Opcoes.aplicar_tudo()
	Opcoes.aplicar("tela/altura")
	estilo_contorno = cfg.get_value("estilo", "contorno", true)
	estilo_cel = cfg.get_value("estilo", "cel", true)
	# antes de criar qualquer peça: os materiais nascem do tipo certo
	Catalogo.definir_luz_assada(tipo_luz != "classica")
	_criar_ambiente()

	construtor = Construtor.new()
	construtor.name = "Construtor"
	add_child(construtor)

	sombras = Sombras.new()
	sombras.construtor = construtor
	sombras.direcao_sol = -sol.basis.z
	sombras.definir_terreno(_faixas_terreno)
	add_child(sombras)

	iluminacao = Iluminacao.new()
	iluminacao.name = "Iluminacao"
	iluminacao.construtor = construtor
	add_child(iluminacao)

	luz_assada = LuzAssada.new()
	luz_assada.name = "LuzAssada"
	luz_assada.construtor = construtor
	luz_assada.process_mode = Node.PROCESS_MODE_ALWAYS  # calcula durante a tela de carregamento (pausa)
	add_child(luz_assada)
	brilhos = Brilhos.new()
	brilhos.construtor = construtor
	add_child(brilhos)
	telas = Telas.new()
	telas.name = "Telas"
	telas.construtor = construtor
	telas.luz_assada = luz_assada
	telas.brilhos = brilhos
	add_child(telas)

	painel = Painel.new()
	painel.name = "Painel"
	painel.construtor = construtor
	painel.listar_mapas = listar_mapas
	add_child(painel)
	construtor.mouse_sobre_ui = painel.mouse_sobre

	var hud := CanvasLayer.new()
	hud.name = "Hud"
	add_child(hud)
	_hud_tiro = HudTiro.new()
	_hud_tiro.name = "HudTiro"
	_hud_tiro.visible = false
	_hud_tiro.add_child(EspiralMira.new())
	hud.add_child(_hud_tiro)
	_medidor = Label.new()
	_medidor.set_script(load("res://scripts/medidor.gd"))
	_medidor.name = "Medidor"
	hud.add_child(_medidor)
	_dica = Label.new()
	_dica.text = "Esc ou F1: voltar ao Montador | WASD: andar | Shift: correr | Espaço: pular"
	_dica.position = Vector2(12, 8)
	_dica.visible = false
	hud.add_child(_dica)
	_aviso_hud = Label.new()
	_aviso_hud.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_aviso_hud.position.y = 40
	_aviso_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_hud.add_theme_font_size_override("font_size", 18)
	_aviso_hud.add_theme_color_override("font_color", Color("#F7D154"))
	_aviso_hud.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.12))
	_aviso_hud.add_theme_constant_override("outline_size", 6)
	hud.add_child(_aviso_hud)
	_ajuste = AjusteArmas.new()
	_ajuste.name = "AjusteArmas"
	_ajuste.fechou.connect(_fechar_ajuste)
	hud.add_child(_ajuste)

	construtor.aviso.connect(painel.mostrar_aviso)
	painel.pediu_salvar.connect(salvar)
	painel.pediu_carregar.connect(carregar)
	painel.pediu_limpar.connect(construtor.limpar)
	painel.pediu_testar.connect(alternar_teste)
	painel.pediu_tela_cheia.connect(alternar_tela_cheia)
	painel.pediu_estande.connect(abrir_estande)
	painel.definir_nitidez(TelaPS1.altura)
	painel.pediu_nitidez.connect(func(a: int) -> void:
		Opcoes.mudar("tela/altura", a)
		if _tela_ps1:
			_tela_ps1.definir_altura(a)
		_salvar_opcoes())
	painel.definir_estilo_hq(estilo_contorno, estilo_cel)
	painel.pediu_estilo_hq.connect(func(c: bool, t: bool) -> void:
		aplicar_estilo_hq(c, t)
		_salvar_opcoes())
	aplicar_estilo_hq(estilo_contorno, estilo_cel)
	painel.pediu_andar.connect(func(d: int) -> void: construtor.ir_para_andar(construtor.andar() + d))
	painel.pediu_vista.connect(construtor.alternar_vista)
	painel.pediu_sombras.connect(func(c: bool, s: bool) -> void:
		aplicar_sombras(c, s)
		_salvar_opcoes())
	aplicar_sombras(cfg.get_value("sombras", "contato", true), cfg.get_value("sombras", "sol", true))
	painel.pediu_luz.connect(func(px: bool, n: int, circ: bool) -> void:
		aplicar_luz(px, n, circ)
		_salvar_opcoes())
	# "luz2": o padrão mudou para o modo leve (sem luz de verdade, luz por vértice)
	aplicar_luz(cfg.get_value("luz2", "por_pixel", false), cfg.get_value("luz2", "reais", 0), cfg.get_value("luz2", "circulos", true))
	painel.pediu_tipo_luz.connect(func(t: String, amb: float) -> void:
		aplicar_tipo_luz(t, amb)
		_salvar_opcoes())
	# "luz4": a luz nova (24/12) começa do padrão; o ambiente baixo salvo antes deixaria tudo escuro
	aplicar_tipo_luz(tipo_luz, cfg.get_value("luz4", "ambiente", 0.42))
	construtor.estado_mudou.connect(_atualizar_painel)

	_atualizar_painel()
	painel.atualizar_lista_mapas()
	# mapa principal (o único além do estande desde 2026-12-11)
	var mapa := ModoJogo.MAPA_ENDLESS if ModoJogo.endless() else MAPA_INICIAL
	if FileAccess.file_exists(_caminho(mapa)):
		carregar(mapa)
		if ModoJogo.atual != "":
			_entrar_no_teste()  # veio do menu principal: direto para o jogo, sem o Montador


## Dentro de casa (tem teto em cima da câmera) o sol e o céu quase não entram: as luminárias mandam.
## Truque barato no lugar de sombra de verdade: um raio para cima a cada poucos quadros.
const SOL_FORA := 0.7
const SOL_DENTRO := 0.25
const AMBIENTE_FORA := 0.6
const AMBIENTE_DENTRO := 0.55
var _env: Environment
var _dentro := 0.0
var _tempo_dentro := 0.0
var _alvo_dentro := 0.0


func _atualizar_dentro(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	_tempo_dentro -= delta
	if _tempo_dentro <= 0.0 and cam:
		_tempo_dentro = 0.1
		_alvo_dentro = 0.0
		if em_teste:
			var raio := PhysicsRayQueryParameters3D.create(cam.global_position + Vector3.UP * 0.3, cam.global_position + Vector3.UP * 40.0)
			_alvo_dentro = 1.0 if not get_world_3d().direct_space_state.intersect_ray(raio).is_empty() else 0.0
	_dentro = move_toward(_dentro, _alvo_dentro, delta * 2.0)
	if construtor.estilo_ps1:
		sol.light_energy = lerpf(0.62, 0.34, _dentro)
		_env.ambient_light_energy = 0.62
	else:
		sol.light_energy = lerpf(SOL_FORA, SOL_DENTRO, _dentro)
		_env.ambient_light_energy = lerpf(AMBIENTE_FORA, AMBIENTE_DENTRO, _dentro)


func _aplicar_ambientacao() -> void:
	var ps1 := construtor.estilo_ps1
	_env.background_color = Color("#9D9ACB") if ps1 else Color("#CFE8F5")
	_env.ambient_light_color = Color("#DBD7F7") if ps1 else Color(0.86, 0.86, 0.92)
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR if Catalogo.luz_assada else Environment.TONE_MAPPER_FILMIC
	_env.tonemap_exposure = 1.0 if ps1 or Catalogo.luz_assada else 1.15
	sol.light_color = Color("#FFE5D0") if ps1 else Color.WHITE
	if tipo_luz == "noite":
		_env.background_color = Color("#2A2340")
	iluminacao.forca_circulos = 0.54 if ps1 else 1.0


## Visto de baixo (subsolo), o terreno vira teto.
func _material_terreno() -> Material:
	var cor := Color("#E9E4D8")
	if Catalogo.luz_assada:
		return Catalogo.material_assado(["DOIS_LADOS"], cor)
	var mat: StandardMaterial3D = Catalogo.material(cor).duplicate()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _criar_ambiente() -> void:
	var env := Environment.new()
	_env = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#CFE8F5")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.86, 0.92)
	env.ambient_light_energy = 0.6
	# tonemap suaviza o estouro de branco quando várias luzes somam (custo quase zero)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.15
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sol = DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-55, -30, 0)
	sol.light_energy = 0.7
	# sem sombra de luz de verdade (pesada): as sombras são falsas, feitas em sombras.gd
	sol.shadow_enabled = false
	add_child(sol)

	_terreno = MeshInstance3D.new()
	_terreno.name = "Terreno"
	_terreno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_terreno.material_override = _material_terreno()
	add_child(_terreno)
	_terreno_forma = StaticBody3D.new()
	_terreno_forma.name = "TerrenoColisao"
	add_child(_terreno_forma)
	_montar_terreno([])


## Monta o terreno em 0 m: um plano de 160 × 160 m, com buracos nos retângulos dados.
## Corta em faixas (poucas caixas) e junta tudo numa malha só (1 draw call).
func _montar_terreno(buracos: Array) -> void:
	_buracos_feitos = buracos
	var m := TAM_TERRENO * 0.5
	var xs: Array[float] = [-m, m]
	var zs: Array[float] = [-m, m]
	for bur in buracos:
		var b: Rect2 = bur["r"]
		for v in [b.position.x, b.end.x]:
			xs.append(clampf(v, -m, m))
		for v in [b.position.y, b.end.y]:
			zs.append(clampf(v, -m, m))
	xs = _unicos(xs)
	zs = _unicos(zs)
	# grade de células: true = buraco
	var nx := xs.size() - 1
	var nz := zs.size() - 1
	var buraco: Array[bool] = []
	buraco.resize(nx * nz)
	var fundo: Array[float] = []
	fundo.resize(nx * nz)
	for j in nz:
		for i in nx:
			var c := Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5)
			for bur in buracos:
				if (bur["r"] as Rect2).has_point(c):
					buraco[j * nx + i] = true
					fundo[j * nx + i] = maxf(fundo[j * nx + i], bur["fundo"])
	var retangulos: Array[Rect2] = []
	for j in nz:
		var inicio := -1
		for i in nx + 1:
			var cheio := i < nx and not buraco[j * nx + i]
			if cheio and inicio < 0:
				inicio = i
			elif not cheio and inicio >= 0:
				retangulos.append(Rect2(xs[inicio], zs[j], xs[i] - xs[inicio], zs[j + 1] - zs[j]))
				inicio = -1
	_faixas_terreno = retangulos
	if sombras:
		sombras.definir_terreno(_faixas_terreno)
	# barranco: parede de terra na beira de cada buraco (sem isto dava para ver o vazio embaixo)
	# (só em buraco raso, "fosso": em cima de subsolo de verdade, as paredes são as que você fez)
	var barrancos: Array = []  # [ponto_a, ponto_b, fundo] no plano XZ
	for j in nz:
		for i in nx:
			var f := fundo[j * nx + i]
			if not buraco[j * nx + i] or f <= 0.0:
				continue
			if i == 0 or not buraco[j * nx + i - 1]:
				barrancos.append([Vector2(xs[i], zs[j]), Vector2(xs[i], zs[j + 1]), f])
			if i == nx - 1 or not buraco[j * nx + i + 1]:
				barrancos.append([Vector2(xs[i + 1], zs[j]), Vector2(xs[i + 1], zs[j + 1]), f])
			if j == 0 or not buraco[(j - 1) * nx + i]:
				barrancos.append([Vector2(xs[i], zs[j]), Vector2(xs[i + 1], zs[j]), f])
			if j == nz - 1 or not buraco[(j + 1) * nx + i]:
				barrancos.append([Vector2(xs[i], zs[j + 1]), Vector2(xs[i + 1], zs[j + 1]), f])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	# no jogo quem desenha o chão é o ChaoRua; aqui ficam a colisão e os barrancos
	for r in ([] if ceu_cidade else retangulos):
		var a := Vector3(r.position.x, 0, r.position.y)
		var b := Vector3(r.end.x, 0, r.position.y)
		var c := Vector3(r.end.x, 0, r.end.y)
		var d := Vector3(r.position.x, 0, r.end.y)
		for v in [a, b, c, a, c, d]:
			st.add_vertex(v)
	for par in barrancos:
		var p: Vector2 = par[0]
		var q: Vector2 = par[1]
		var n := Vector3(q.y - p.y, 0, p.x - q.x).normalized()
		st.set_normal(n)
		var a := Vector3(p.x, 0, p.y)
		var b := Vector3(q.x, 0, q.y)
		var c := Vector3(q.x, -float(par[2]), q.y)
		var d := Vector3(p.x, -float(par[2]), p.y)
		for v in [a, b, c, a, c, d]:
			st.add_vertex(v)
	_terreno.mesh = st.commit()
	for filho in _terreno_forma.get_children():
		filho.queue_free()
	for r in retangulos:
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		# fino (20 cm) para não invadir o subsolo
		caixa.size = Vector3(r.size.x, 0.2, r.size.y)
		forma.shape = caixa
		forma.position = Vector3(r.get_center().x, -0.1, r.get_center().y)
		_terreno_forma.add_child(forma)
	for par in barrancos:
		var p: Vector2 = par[0]
		var q: Vector2 = par[1]
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		# começa embaixo da placa do terreno (-0,2 m): não faz quina na boca do buraco
		var f: float = par[2] - 0.2
		if f <= 0.01:
			continue
		caixa.size = Vector3(maxf(absf(q.x - p.x), 0.1), f, maxf(absf(q.y - p.y), 0.1))
		forma.shape = caixa
		forma.position = Vector3((p.x + q.x) * 0.5, -0.2 - f * 0.5, (p.y + q.y) * 0.5)
		_terreno_forma.add_child(forma)


static func _unicos(v: Array[float]) -> Array[float]:
	v.sort()
	var r: Array[float] = []
	for x in v:
		if r.is_empty() or x - r[-1] > 0.001:
			r.append(x)
	return r


func _atualizar_terreno() -> void:
	# no Montador, num subsolo, o terreno some para dar para ver lá embaixo
	_terreno.visible = em_teste or construtor.andar() >= 0
	if construtor.versao == _versao_terreno:
		return
	_versao_terreno = construtor.versao
	var buracos := construtor.buracos_no_terreno()
	if buracos != _buracos_feitos:
		_montar_terreno(buracos)


## Liga/desliga cada tipo de sombra.
func aplicar_sombras(contato: bool, com_sol: bool) -> void:
	sombras.contato = contato
	sombras.do_sol = com_sol
	painel.definir_sombras(contato, com_sol)


## Qualidade da luz: por pixel ou por vértice, quantas luminárias acendem luz de verdade, brilho no chão.
func aplicar_luz(por_pixel: bool, reais: int, circulos: bool) -> void:
	Catalogo.definir_por_pixel(por_pixel)
	iluminacao.definir(reais, circulos)
	iluminacao.desligada = Catalogo.luz_assada
	painel.definir_luz(por_pixel, reais, circulos)


## Assada (dura ou suave) ou clássica. Trocar entre assada e clássica refaz as peças (outros materiais).
static func _tipo_valido(t: String) -> String:
	return t if t in ["assada", "noite", "classica"] else "assada"


func aplicar_tipo_luz(tipo: String, ambiente: float) -> void:
	tipo_luz = _tipo_valido(tipo)
	var assada := tipo_luz != "classica"
	if assada != Catalogo.luz_assada:
		Catalogo.definir_luz_assada(assada)
		construtor.reconstruir_tudo()
		_terreno.material_override = _material_terreno()
		luz_assada.recalcular()
	iluminacao.desligada = assada
	var a := clampf(ambiente, 0.05, 1.0)
	luz_assada.ambiente = a
	var noite := tipo_luz == "noite"
	luz_assada.definir_clima("noite" if noite else "dia")
	brilhos.ligar(noite)
	if ceu_cidade:
		ceu_cidade.definir_noite(noite)
	_aplicar_ambientacao()
	painel.definir_tipo_luz(tipo_luz, a)


func _salvar_opcoes() -> void:
	var cfg := ConfigFile.new()
	cfg.load(OPCOES)
	cfg.set_value("luz2", "por_pixel", Catalogo.por_pixel)
	cfg.set_value("luz4", "tipo", tipo_luz)
	cfg.set_value("luz4", "ambiente", luz_assada.ambiente)
	cfg.set_value("luz2", "reais", iluminacao.reais)
	cfg.set_value("luz2", "circulos", iluminacao.circulos)
	cfg.set_value("sombras", "contato", sombras.contato)
	cfg.set_value("sombras", "sol", sombras.do_sol)
	cfg.set_value("tela", "altura", TelaPS1.altura)
	cfg.set_value("estilo", "contorno", estilo_contorno)
	cfg.set_value("estilo", "cel", estilo_cel)
	cfg.save(OPCOES)


## Luz na mão e na arma (luz assada): nada disso é assado, porque se mexe. A cada 0,1 s a luz do lugar
## onde o jogador está é lida da luz assada e vira o ambiente e o "sol" que só eles usam (as peças do
## mapa não usam luz de verdade). Custo: um punhado de raios por décimo de segundo.
var _t_mao := 0.0
var _alvo_mao := {}
var _amb_mao := Color(0.85, 0.85, 0.85)
var _dir_mao := Color(0, 0, 0)
var _vem_mao := Vector3.UP
var _mao_ligada := false


func _atualizar_luz_mao(delta: float) -> void:
	var ativo := Catalogo.luz_assada and em_teste and jogador != null and jogador.camera != null
	if not ativo:
		if _mao_ligada:
			_mao_ligada = false
			_alvo_mao = {}
			sol.rotation_degrees = Vector3(-55, -30, 0)
			sol.light_energy = 0.7
			_env.ambient_light_energy = 0.6
			_aplicar_ambientacao()
			RenderingServer.global_shader_parameter_set("luz_jogador", Vector3(0.85, 0.85, 0.85))
		return
	_t_mao -= delta
	if _t_mao <= 0.0:
		_t_mao = 0.1
		var a := luz_assada.amostrar(jogador.camera.global_position)
		if not a.is_empty():
			_alvo_mao = a
	if _alvo_mao.is_empty():
		return
	var k := 1.0 if not _mao_ligada else 1.0 - exp(-8.0 * delta)
	_mao_ligada = true
	_amb_mao = _amb_mao.lerp(_alvo_mao["ambiente"], k)
	_dir_mao = _dir_mao.lerp(_alvo_mao["direta"], k)
	_vem_mao = _vem_mao.lerp(_alvo_mao["dir"], k).normalized()
	_env.ambient_light_color = _amb_mao
	_env.ambient_light_energy = 0.75
	var m := maxf(_dir_mao.r, maxf(_dir_mao.g, _dir_mao.b))
	sol.light_color = _dir_mao / m if m > 0.001 else Color.WHITE
	sol.light_energy = minf(m, 1.6)
	if absf(_vem_mao.y) < 0.99:
		sol.look_at(sol.global_position - _vem_mao, Vector3.UP)
	else:
		sol.rotation_degrees = Vector3(-89, 0, 0) if _vem_mao.y > 0.0 else Vector3(89, 0, 0)
	var t := _amb_mao + _dir_mao * 0.6
	RenderingServer.global_shader_parameter_set("luz_jogador", Vector3(t.r, t.g, t.b))


## Salvamento automático a cada 2 minutos em mapas/_autosave.json (só se mudou algo).
var _tempo_autosave := 0.0

## Estilo HQ: contorno grosso de nanquim (Contorno) e luz em tons com meio-tom (global "cel").
var estilo_contorno := true
var estilo_cel := true
var _contorno: Contorno
var _t_contorno := 0.0


func aplicar_estilo_hq(contorno: bool, cel: bool) -> void:
	estilo_contorno = contorno
	estilo_cel = cel
	Catalogo.registrar_globais_luz()
	RenderingServer.global_shader_parameter_set("cel", 1.0 if cel else 0.0)
	if contorno and _contorno == null:
		_contorno = Contorno.new()
		add_child(_contorno)
	if _contorno:
		_contorno.visible = contorno
	_t_contorno = 0.0


## A grossura do contorno acompanha a altura em que o mundo é desenhado (nitidez PS1 ou tela cheia).
func _ajustar_contorno(delta: float) -> void:
	if _contorno == null or not _contorno.visible:
		return
	_t_contorno -= delta
	if _t_contorno > 0.0:
		return
	_t_contorno = 0.5
	var h := float(get_window().size.y)
	if _tela_ps1 and _tela_ps1.visible and _tela_ps1.ativo():
		h = float(_tela_ps1.altura_visor())
	Contorno.ajustar_altura(h)


func _process(delta: float) -> void:
	if em_teste and jogador and luz_assada.por_zona:
		_t_zonas -= delta
		if _t_zonas <= 0.0:
			_t_zonas = 0.25
			_atualizar_zonas(false)
	if em_teste and jogador:
		# voando dá para sair do prédio: aí mostra tudo
		if jogador.voando:
			construtor.mostrar_todos_andares()
		else:
			construtor.mostrar_andares_perto(jogador.global_position.y)
	_atualizar_terreno()
	_atualizar_dentro(delta)
	_atualizar_luz_mao(delta)  # depois do "dentro": na luz assada a mão manda no sol e no ambiente
	_ajustar_contorno(delta)
	_tempo_autosave += delta
	if _tempo_autosave >= 120.0:
		_tempo_autosave = 0.0
		if construtor.sujo_auto and not construtor.pecas.is_empty():
			_gravar(_pasta().path_join("_autosave.json"))
			construtor.sujo_auto = false


func _gravar(caminho: String) -> bool:
	DirAccess.make_dir_recursive_absolute(caminho.get_base_dir())
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		return false
	arquivo.store_string(JSON.stringify(construtor.exportar(), "\t"))
	arquivo.close()
	return true


func _atualizar_painel() -> void:
	painel.atualizar()
	painel.atualizar_estado(construtor.estado_texto())
	painel.atualizar_andar(construtor.andar(), construtor.vista_3d)


## Jogo aberto pelo menu: as teclas de teste (voar, pontos, ondas, criaturas, ajustes) só valem no Montador.
func _input(event: InputEvent) -> void:
	if ModoJogo.atual != "" and event is InputEventKey and event.keycode in Partida.TECLAS_DE_TESTE:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			alternar_teste()
		elif event.keycode == KEY_F2 and em_teste and atirador:
			if _ajuste.visible:
				_fechar_ajuste()
			else:
				_abrir_ajuste()
		elif event.keycode == KEY_F3 and em_teste:
			_medidor.visible = not _medidor.visible
		elif event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			alternar_tela_cheia()
		elif event.keycode == KEY_S and (event.ctrl_pressed or event.meta_pressed) and not em_teste:
			salvar(painel.nome_mapa())


# ------------------------------------------------------------------ tela cheia
## Quando o jogo roda dentro da aba "Game" do editor (Godot 4.4+), a janela é do editor
## e não dá para ir para tela cheia. Aí avisamos como rodar em janela separada.
func _embutido_no_editor() -> bool:
	if not OS.has_feature("editor"):
		return false
	var w := get_window()
	if w.has_method("is_embedded") and w.call("is_embedded"):
		return true
	if Engine.has_method("is_embedded_in_editor") and Engine.call("is_embedded_in_editor"):
		return true
	return false


func alternar_tela_cheia() -> void:
	if _embutido_no_editor():
		avisar("Tela cheia não funciona com o jogo dentro da aba Game do editor.\nNa aba Game, desligue \"Embed Game on Next Play\" (menu ⋮) ou rode com F5 em janela própria.", 8.0)
		return
	Opcoes.alternar_tela()


func avisar(texto: String, tempo: float = 4.0) -> void:
	_aviso_hud.text = texto
	_aviso_hud.position.x = (get_viewport().get_visible_rect().size.x - _aviso_hud.get_minimum_size().x) * 0.5
	get_tree().create_timer(tempo, true, false, true).timeout.connect(func() -> void:
		if _aviso_hud.text == texto:
			_aviso_hud.text = "")
	if not em_teste:
		painel.mostrar_aviso(texto)


# ------------------------------------------------------------------ modo de teste
func alternar_teste() -> void:
	if em_teste:
		_sair_do_teste()
	else:
		_entrar_no_teste()


func abrir_estande() -> void:
	if em_teste:
		return
	if construtor.pecas.size() > 0 and painel.nome_mapa() != "estande":
		salvar("_antes_do_estande")
	painel.definir_nome("estande")
	carregar("estande")
	_entrar_no_teste()


func _entrar_no_teste() -> void:
	em_teste = true
	construtor.set_ativo(false)
	interativos = Interativos.new()
	interativos.name = "Interativos"
	interativos.sombras = sombras
	add_child(interativos)
	interativos.preparar(construtor)  # fecha as portas antes de juntar as malhas
	Progressao.esconder_marcadores(construtor)  # marcadores do Montador não vão para os lotes
	Loja.esconder(construtor)  # postos de munição e de cura viram modelos próprios
	Barricadas.esconder(construtor)  # as tábuas das janelas viram um MultiMesh próprio
	Cenas.esconder(construtor)  # áreas e objetos de cena só existem no Montador
	if not construtor.modo_cena:
		CeuCidade.esconder(construtor)  # painéis de céu antigos: no lugar deles entra o CeuCidade
	# mapa com zonas: lotes separados por zona (some o que está longe) e luz assada por zona
	construtor.zonas_vis = [] if construtor.modo_cena or not zonas_ligadas else _zonas_do_mapa()
	luz_assada.por_zona = not construtor.zonas_vis.is_empty()
	luz_assada._zonas_pedidas = {}
	luz_assada.pressa = true
	_t_zonas = 0.0
	if construtor.modo_cena:
		for i in construtor.pecas.size():
			if construtor.pecas[i]["id"] in SO_COMBATE:
				construtor._nos[i].visible = false
				for f in construtor._nos[i].find_children("*", "CollisionShape3D", true, false):
					(f as CollisionShape3D).disabled = true
	construtor.agrupar_malhas(true)
	if not construtor.zonas_vis.is_empty():
		salas_longe = SalasLonge.new()
		salas_longe.name = "SalasLonge"
		add_child(salas_longe)
		salas_longe.ligar(construtor)
	iluminacao._versao = -1
	painel.visible = false
	_dica.visible = false
	Boneco.ativos = true
	jogador = Jogador.new()
	jogador.name = "Jogador"
	add_child(jogador)
	jogador.position = construtor.posicao_inicio()
	jogador.rotation.y = construtor.giro_inicio()
	jogador.pediu_sair.connect(_esc_no_teste)
	interativos.ligar(jogador)
	if construtor.modo_cena:
		_entrar_no_cenario()
		return
	ceu_cidade = CeuCidade.new()
	add_child(ceu_cidade)
	ceu_cidade.montar(CeuCidade.area_do_mapa(construtor), sol.global_basis.z, _faixas_terreno)
	_montar_terreno(_buracos_feitos)  # de novo, sem o plano liso: o chão agora é o da rua (ChaoRua)
	ceu_cidade.definir_noite(tipo_luz == "noite")
	jogador.camera.far = CeuCidade.ALCANCE_CAMERA
	atirador = Atirador.new()
	atirador.name = "Atirador"
	atirador.configurar(jogador)
	jogador.camera.add_child(atirador)
	_hud_tiro.ligar(atirador)
	_hud_armas = HudArmas.new()
	_hud_armas.name = "HudArmas"
	get_node("Hud").add_child(_hud_armas)
	_hud_armas.ligar(atirador)
	_medidor.hide()
	_ajuste.ligar(atirador)
	var partida := Rede.partida_de(self)
	progressao = partida.nova_progressao() if partida else Progressao.new()
	progressao.name = "Progressao"
	progressao.com_bonecos = false  # as criaturas de verdade (Horda) nascem nos pontos
	add_child(progressao)
	progressao.ligar(construtor, jogador, atirador, get_node("Hud") as CanvasLayer)
	horda = partida.nova_horda() if partida else Horda.new()
	horda.name = "Horda"
	add_child(horda)
	horda.ligar(construtor, jogador, progressao, interativos, get_node("Hud") as CanvasLayer, luz_assada)
	horda.caiu.connect(atirador.cancelar_drone)
	horda.caiu.connect(atirador.limpar_carimbos)
	horda.caiu.connect(atirador.especiais.limpar)
	atirador.horda = horda
	barricadas = partida.novas_barricadas() if partida else Barricadas.new()
	barricadas.name = "Barricadas"
	add_child(barricadas)
	barricadas.ligar(construtor, jogador, progressao, horda, get_node("Hud") as CanvasLayer)
	# sobrevivência (mapa com pontos de nascimento): começa só com a pistola, munição infinita;
	# o resto se compra na parede. No estande e em mapas sem criaturas, todas as armas.
	if painel.nome_mapa() == ESTANDE:
		# estande de teste: todas as armas, muitos pontos (para a Caixa da Bitonet) e as
		# criaturas nascem no fundo do corredor; as faixas "5 m".."30 m" não filtram os pontos
		progressao.zonas.clear()
		progressao.ligacoes.clear()
		progressao.dar_pontos(PONTOS_ESTANDE - progressao.pontos)
		atirador.dar_drone()
	elif not progressao.nascimentos.is_empty():
		atirador.comecar_sobrevivencia()
	loja = Loja.new()
	loja.name = "Loja"
	add_child(loja)
	loja.ligar(construtor, jogador, atirador, progressao, horda, get_node("Hud") as CanvasLayer)
	if construtor.estilo_ps1:
		if _tela_ps1 == null:
			_tela_ps1 = TelaPS1.new()
			_tela_ps1.name = "TelaPS1"
			add_child(_tela_ps1)
		_tela_ps1.ligar(jogador.camera)
	if partida == null:  # o Multiplayer Endless não tem história nem segredos
		_ligar_cenas()
		missao = Missao.new()
		missao.name = "Missao"
		add_child(missao)
		missao.ligar(construtor, jogador, cenas, horda, progressao, get_node("Hud") as CanvasLayer)
	perks = Perks.new()
	perks.name = "Perks"
	add_child(perks)
	perks.ligar(construtor, jogador, atirador, progressao, horda, missao, get_node("Hud") as CanvasLayer)
	if partida == null:
		segredos = Segredos.new()
		segredos.name = "Segredos"
		add_child(segredos)
		segredos.ligar(construtor, jogador, atirador, progressao, horda, missao, cenas, get_node("Hud") as CanvasLayer)
	radial = RadialArmas.new()
	radial.name = "RadialArmas"
	radial.atirador = atirador
	radial.jogador = jogador
	get_node("Hud").add_child(radial)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if is_instance_valid(salas_longe):
		salas_longe.juntar_soltas([construtor, loja, perks])
	_atualizar_zonas(true)
	_tela_de_carregamento()
	if partida:
		partida.ligar(self)


## Cenário de conversa: só anda e conversa. Sem armas, pontos, criaturas, loja nem janelas.
func _entrar_no_cenario() -> void:
	Progressao.esconder_marcadores(construtor)
	_medidor.hide()
	if construtor.estilo_ps1:
		if _tela_ps1 == null:
			_tela_ps1 = TelaPS1.new()
			_tela_ps1.name = "TelaPS1"
			add_child(_tela_ps1)
		_tela_ps1.ligar(jogador.camera)
	_ligar_cenas()
	var gente := Transeuntes.new()  # funcionários andando pelos andares
	gente.name = "Transeuntes"
	cenas.add_child(gente)
	gente.ligar(construtor, jogador, cenas, interativos)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_tela_de_carregamento()


func _ligar_cenas() -> void:
	Zumbi.luz = luz_assada  # as pessoas leem a luz do lugar, como as criaturas
	cenas = Cenas.new()
	cenas.name = "Cenas"
	add_child(cenas)
	cenas.ligar(construtor, jogador, atirador, get_node("Hud") as CanvasLayer)
	cenas.pediu_mapa.connect(func(nome: String) -> void: _trocar_mapa.call_deferred(nome))


## Fim de uma cena com "@depois mapa <nome>": abre o mapa e já começa o teste nele.
func _trocar_mapa(nome: String) -> void:
	if not FileAccess.file_exists(_caminho(nome)):
		avisar("Mapa não encontrado: %s" % nome)
		return
	_sair_do_teste()
	carregar(nome)
	_entrar_no_teste()


func _esc_no_teste() -> void:
	if _ajuste.visible:
		_fechar_ajuste()
	elif ModoJogo.atual != "":
		_abrir_pausa()
	else:
		_sair_do_teste()


## Esc no jogo aberto pelo menu principal (no Montador, Esc volta para ele).
var _pausa: MenuPausa
var _antes_da_pausa := {}


func _abrir_pausa() -> void:
	var partida := Rede.partida_de(self)
	if is_instance_valid(_pausa) or (partida and partida.acabou):
		return
	_antes_da_pausa = {"travado": jogador.travado, "bloqueado": atirador.bloqueado if atirador else false,
		"mouse": Input.mouse_mode}
	if radial:
		radial.fechar(false)
	_pausa = MenuPausa.new()
	if partida:
		partida.menu_aberto = true
		_pausa.texto_sair = "Sair da partida"
		_pausa.aviso = "A partida continua!"
		_pausa.perde = "Você é o dono da sala: se sair, a partida acaba para todos." if partida.dono() and partida.quantos() > 1 \
			else "Você perde os pontos e as armas desta partida."
		jogador.travado = true
		atirador.bloqueado = true
		_pausa.sair.connect(partida.rede.sair)
	else:
		if is_instance_valid(missao) and missao.ativa and missao.objetivo != "":
			_pausa.objetivo = missao.objetivo
		get_tree().paused = true
		_pausa.sair.connect(func() -> void: ModoJogo.voltar_ao_menu(get_tree()))
	if is_instance_valid(horda) and is_instance_valid(progressao):
		_pausa.resumo = [["Onda", str(horda.onda) if horda.onda > 0 else "—"], ["Pontos", HudOnda._milhar(progressao.pontos)]]
	if atirador:
		for i in atirador.donas():
			_pausa.armas.append(atirador.armas[i])
		_pausa.arma_atual = atirador.donas().find(atirador.indice)
	_pausa.opcao_mudou.connect(_ao_mudar_opcao)
	_pausa.continuar.connect(fechar_pausa)
	add_child(_pausa)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## O jogo está parado na pausa: mostra a mudança atrás do painel na hora.
func _ao_mudar_opcao(chave: String) -> void:
	match chave:
		"camera/campo":
			if is_instance_valid(jogador):
				jogador.camera.fov = Opcoes.campo()
		"tela/altura":
			if _tela_ps1:
				_tela_ps1.definir_altura(int(Opcoes.pegar(chave)))
			painel.definir_nitidez(int(Opcoes.pegar(chave)))


func fechar_pausa() -> void:
	if not is_instance_valid(_pausa):
		return
	_pausa.queue_free()
	_pausa = null
	Input.mouse_mode = _antes_da_pausa["mouse"]
	var partida := Rede.partida_de(self)
	if partida == null:
		get_tree().paused = false
		return
	partida.menu_aberto = false
	# no meio tempo posso ter caído ou sido levantado
	var solto: bool = (horda as HordaRede).estado == HordaRede.Estado.VIVO and not partida.acabou
	jogador.travado = not solto
	atirador.bloqueado = not solto


func _exit_tree() -> void:
	Boneco.ativos = false
	Engine.time_scale = 1.0


func _abrir_ajuste() -> void:
	_ajuste.atualizar()
	_ajuste.visible = true
	atirador.bloqueado = true
	jogador.travado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _fechar_ajuste() -> void:
	_ajuste.visible = false
	if em_teste:
		atirador.bloqueado = false
		jogador.travado = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _sair_do_teste() -> void:
	if not em_teste:
		return
	em_teste = false
	_ajuste.visible = false
	Engine.time_scale = 1.0
	Boneco.ativos = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hud_tiro.desligar()
	if is_instance_valid(_hud_armas):
		_hud_armas.queue_free()
	_medidor.show()
	if _tela_ps1:
		_tela_ps1.desligar()
	if jogador:
		jogador.queue_free()
		jogador = null
		atirador = null
	if ceu_cidade:
		ceu_cidade.queue_free()
		ceu_cidade = null
		_montar_terreno(_buracos_feitos)
		CeuCidade.esconder(construtor, false)
	construtor.agrupar_malhas(false)
	if is_instance_valid(salas_longe):
		salas_longe.queue_free()
		salas_longe = null
	construtor.zonas_vis = []
	luz_assada.por_zona = false
	luz_assada.pressa = false
	Barricadas.tirar_peitoris(construtor)
	if interativos:
		interativos.desligar()  # as peças que mexeram voltam para o lugar
		interativos.queue_free()
		interativos = null
	if radial:
		radial.fechar(false)
		radial.queue_free()
		radial = null
	if segredos:
		segredos.desligar()
		segredos.queue_free()
		segredos = null
	if perks:
		perks.desligar()
		perks.queue_free()
		perks = null
	if missao:
		missao.desligar()
		missao.queue_free()
		missao = null
	if loja:
		loja.desligar()
		loja.queue_free()
		loja = null
	if cenas:
		cenas.desligar()
		cenas.queue_free()
		cenas = null
	if construtor.modo_cena:
		# no cenário a Progressao não existe: os marcadores escondidos voltam aqui
		for i in construtor.pecas.size():
			if construtor.pecas[i]["id"] in Progressao.MARCADORES or construtor.pecas[i]["id"] in Loja.IDS_ITENS \
					or construtor.pecas[i]["id"] in SO_COMBATE or construtor.pecas[i]["id"] == "barricada":
				if construtor.pecas[i]["id"] in SO_COMBATE:
					construtor._refazer_no(i)  # volta com a colisão ligada
				construtor._nos[i].visible = true
				construtor._aplicar_vis(construtor._nos[i], construtor.pecas[i])
	if barricadas:
		barricadas.desligar()
		barricadas.queue_free()
		barricadas = null
	if horda:
		horda.desligar()
		horda.queue_free()
		horda = null
	if progressao:
		progressao.desligar()  # portas pagas voltam, marcadores reaparecem
		progressao.queue_free()
		progressao = null
	iluminacao._versao = -1
	construtor.set_ativo(true)
	painel.visible = true


# ------------------------------------------------------------ salvar / abrir
## Rodando pelo editor do Godot, os mapas ficam na pasta mapas/ do projeto.
func _pasta() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://mapas")
	return OS.get_user_data_dir().path_join("mapas")


func _caminho(nome: String) -> String:
	if ModoJogo.endless():
		return "res://mapas/%s.json" % nome  # o que veio com o jogo: igual em todos os PCs
	var proprio := _pasta().path_join(nome + ".json")
	# Mapas que vêm com o jogo (ex.: estande) também são lidos de res://mapas no jogo exportado.
	if not FileAccess.file_exists(proprio) and FileAccess.file_exists("res://mapas/%s.json" % nome):
		return "res://mapas/%s.json" % nome
	return proprio


## Nomes dos mapas salvos (sem .json): os do jogador primeiro, cópias automáticas (_...) no fim.
func listar_mapas() -> Array:
	var nomes: Array = []
	for pasta in [_pasta(), "res://mapas"]:
		var dir := DirAccess.open(pasta)
		if dir == null:
			continue
		for arq in dir.get_files():
			if arq.get_extension() == "json":
				var n := arq.get_basename()
				if not nomes.has(n):
					nomes.append(n)
	var normais := nomes.filter(func(n: String) -> bool: return not n.begins_with("_"))
	var copias := nomes.filter(func(n: String) -> bool: return n.begins_with("_"))
	normais.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	copias.sort()
	return normais + copias


func salvar(nome: String) -> void:
	var caminho := _pasta().path_join(nome + ".json")
	if not _gravar(caminho):
		painel.mostrar_aviso("Não consegui salvar em %s" % caminho)
		return
	construtor.sujo = false
	_atualizar_painel()
	painel.atualizar_lista_mapas()
	painel.mostrar_aviso("Salvo: %s (%d peças)" % [caminho, construtor.pecas.size()])


func carregar(nome: String) -> void:
	var caminho := _caminho(nome)
	if not FileAccess.file_exists(caminho):
		painel.mostrar_aviso("Mapa não encontrado: %s" % caminho)
		return
	if construtor.sujo and not construtor.pecas.is_empty():
		_gravar(_pasta().path_join("_antes_de_abrir.json"))
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	if not (dados is Dictionary):
		painel.mostrar_aviso("Arquivo de mapa inválido: %s" % caminho)
		return
	var qtd := construtor.importar(dados)
	_aplicar_ambientacao()
	construtor.enquadrar_mapa()
	painel.definir_nome(nome)
	painel.mostrar_aviso("Aberto: %s (%d peças)" % [nome, qtd])


# ------------------------------------------------------------ zonas (o que aparece e o que tem luz)
var _t_zonas := 0.0
var _tela_carregando: TelaCarregando
## Troca suave das zonas: escurecem e viram silhueta em vez de sumir.
var salas_longe: SalasLonge
## Desligado: como antes (lotes de 64 m, luz do mapa inteiro de uma vez). Para comparar nos testes.
static var zonas_ligadas := true


## Zonas do mapa (Marcador de zona), com o mesmo nome das áreas da Progressão.
func _zonas_do_mapa() -> Array:
	var zs: Array = []
	for i in construtor.pecas.size():
		var d: Dictionary = construtor.pecas[i]
		if String(d["id"]) == "marcador_zona":
			zs.append({"nome": Progressao.nome_area(String(d["rotulo"])),
				"r": construtor._pegada(d, Catalogo.aabb("marcador_zona", construtor._esc(d)))})
	return zs


static func _encostam(a: Rect2, b: Rect2) -> bool:
	return a.grow(0.3).intersects(b.grow(0.3))


## Zonas onde o jogador pode estar agora: a dele e as áreas já liberadas (portas abertas).
func _zonas_liberadas() -> Array:
	var lista: Array = []
	for z in construtor.zonas_vis:
		var n: String = z["nome"]
		if (progressao and (progressao.liberadas.has(n) or progressao.zona_jogador == n)) and not lista.has(n):
			lista.append(n)
	if lista.is_empty() and not construtor.zonas_vis.is_empty():
		var z0 := _zona_em(jogador.global_position)
		if z0 != "":
			lista.append(z0)
	return lista


func _zona_em(p: Vector3) -> String:
	for z in construtor.zonas_vis:
		if (z["r"] as Rect2).has_point(Vector2(p.x, p.z)):
			return z["nome"]
	return ""


## Vizinhas (encostadas) das zonas da lista.
func _vizinhas(nomes: Array) -> Array:
	var lista: Array = []
	for a in construtor.zonas_vis:
		if not nomes.has(a["nome"]):
			continue
		for b in construtor.zonas_vis:
			if not nomes.has(b["nome"]) and not lista.has(b["nome"]) and _encostam(a["r"], b["r"]):
				lista.append(b["nome"])
	return lista


## Pede a luz das zonas liberadas e das vizinhas (as vizinhas são assadas aos poucos, jogando: quando
## o jogador abrir a porta, já estão prontas) e mostra só a zona do jogador e as encostadas nela.
func _atualizar_zonas(_inicio: bool) -> void:
	if not luz_assada.por_zona or jogador == null:
		return
	var lib := _zonas_liberadas()
	luz_assada.pedir_zonas(lib)
	# as vizinhas só depois que as liberadas estiverem prontas (a tela de carregamento espera só estas)
	if luz_assada.zonas_prontas(lib):
		luz_assada.pedir_zonas(_vizinhas(lib))
	var aqui := _zona_em(jogador.global_position)
	if aqui == "" or jogador.voando:
		var todas := {}
		for z in construtor.zonas_vis:
			todas[z["nome"]] = true
		salas_longe.mostrar(todas)
		return
	var vis := {aqui: true}
	for n in _vizinhas([aqui]):
		vis[n] = true
	salas_longe.mostrar(vis)


## Pausa o jogo com uma tela "Acendendo as luzes..." até a luz das áreas liberadas ficar pronta.
func _tela_de_carregamento() -> void:
	if not Catalogo.luz_assada or DisplayServer.get_name() == "headless":
		return
	if is_instance_valid(_tela_carregando):
		_tela_carregando.queue_free()
	var zonas: Array = _zonas_liberadas() if luz_assada.por_zona else []
	_tela_carregando = TelaCarregando.new(luz_assada, zonas)
	_tela_carregando.name = "TelaCarregando"
	add_child(_tela_carregando)
