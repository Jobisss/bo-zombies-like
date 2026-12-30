class_name Horda
extends Node3D
## Ondas de criaturas da Estase no modo de teste (regras do documento de game design):
##   onda 1 = 6 criaturas com 100 de vida; depois 6 + 3 × onda, +40 de vida por onda (vida_onda);
##   no máximo 24 vivas ao mesmo tempo; da onda 5 em diante metade dos Errantes corre;
##   Ramal na onda 3, Corredor na 5, Curto na 6, Pesado na 8 e Gotejador na 10.
## As criaturas nascem nos "Pontos de nascimento" das áreas já liberadas (Progressao), de
## preferência fora da vista do jogador, e andam pela malha de navegação feita aqui (refeita
## quando uma área abre). Patada tira vida do jogador; a vida volta sozinha (até 60) depois de 4 s;
## o resto só com kit médico (Loja). A barra de vida fica embaixo à esquerda (HudVida).
## Se ela zera o jogador "cai", volta ao início e a onda recomeça.
## Teclas no teste: H liga/desliga as ondas, Z faz nascer uma criatura de cada tipo (em ciclo).

signal onda_mudou(n: int)
## O jogador caiu. No multiplayer um amigo ainda pode levantar.
signal caiu
## Morreu mesmo (perde as vantagens). Sozinho ninguém levanta: cair já é morrer.
signal morreu_de_vez

const MAX_VIVOS := 24
## Rede de segurança: criatura que fica PARADA_MAX s sem sair de 1,5 m do lugar, ou SEM_AVANCO s
## sem chegar 0,5 m mais perto do jogador (rodando em volta), fora de vista e sem estar
## arrancando tábua, volta a nascer num ponto ativo. Pegava rodada que não acabava porque um
## zumbi empacou no caminho do lado de fora do mapa.
const PARADA_MAX := 10.0
const SEM_AVANCO := 30.0
const VIDA_JOGADOR := 100.0
## A vida volta sozinha só até REGEN_ATE (devagar); acima disso, só com kit médico.
const REGEN_ESPERA := 4.0
## Depois de levar um hit, o jogador fica este tempo sem levar outro (num cerco não morre de uma vez).
const GRACA_HIT := 0.8
const REGEN_VEL := 12.0
const REGEN_ATE := 60.0
const TEMPO_ENTRE_ONDAS := 8.0
const PRIMEIRA_ESPERA := 4.0
const TEMPO_CAIDO := 3.0
const MAX_POCAS := 40
const VIDA_POCA := 8.0
const RAIO_POCA := 0.42
const LENTO_POCA := 0.6  # depois de sair da poça

var construtor: Construtor
var jogador: Jogador
var progressao: Progressao
var interativos: Interativos
var onda := 0
var faltam := 0
var vivos: Array[Zumbi] = []
var nav_pronta := false
var ligada := true
## Pausa da história: durante uma conversa nada nasce, a contagem para e as criaturas congelam
## (ver pausar). esperando_inicio: a 1ª onda só vem depois da 1ª conversa da missão.
var pausada := false
var esperando_inicio := false
## Luta de chefe: a onda para de nascer (só o chefe chama ajudantes) e, no fim, uma trégua.
var em_luta := false
var _tregua := 0.0
var vida_jogador := VIDA_JOGADOR
## Vida máxima (o perk Fibra aumenta).
var vida_max := VIDA_JOGADOR
## [{pos, t, esc}]
var pocas: Array = []

var _t_dano := 99.0
var _t_spawn := 0.0
var _t_pausa := PRIMEIRA_ESPERA
var _caido := 0.0
## Onde o jogador levanta depois de cair (INF = início do mapa) e para onde olha. A Missão põe a
## sala do chefe aqui quando ele cai na luta; vale para uma queda só.
var volta := Vector3.INF
var giro_volta := 0.0
var _flash_dano := 0.0
var _regiao: NavigationRegion3D
var _navmesh: NavigationMesh
var _assando := false
var _de_novo := false
var _sombras: MultiMeshInstance3D
var _mm_pocas: MultiMeshInstance3D
var _ciclo := 0
var _ramal_apresentado := false
var _curto_apresentado := false
var _txt_onda: Label
var _anuncio: Label
var _tw_anuncio: Tween
var _hud_onda: HudOnda
var _vinheta: TextureRect
var _hud_vida: HudVida
var _hud_gosma: HudGosma
var _t_gosma := 0.0
## Últimas bolas de gosma levantadas, para as Gotejadoras se revezarem: [{de, pos, alvo, t}]
var gosma_vezes: Array[Dictionary] = []
var _fonte := SystemFont.new()
var _t_vigia := 0.0
## Quantas criaturas a rede de segurança já trouxe de volta (para os testes).
var reposicionados := 0
## Onde estavam e por quê (os últimos 20), para achar lugar ruim no mapa.
var trazidos: Array = []


func ligar(c: Construtor, j: Jogador, prog: Progressao, inter: Interativos, hud: CanvasLayer, luz: LuzAssada) -> void:
	construtor = c
	jogador = j
	progressao = prog
	interativos = inter
	Zumbi.luz = luz
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 800
	_montar_hud(hud)
	_montar_sombras()
	_montar_pocas()
	_montar_nav()
	if progressao:
		# refaz a malha só depois que a porta paga afundou (antes disso ela ainda tranca a passagem)
		# (vale para TODA porta que abre, não só a 1ª de cada área: a 2ª entrada do Pátio, o portão
		# de enrolar e o da Arena abriam sem a malha saber, e as criaturas davam a volta)
		progressao.porta_aberta.connect(func(_p: Dictionary) -> void:
			# a colisão da folha já saiu no _abrir: refaz logo, sem esperar a folha terminar de afundar
			get_tree().create_timer(ESPERA_PORTA).timeout.connect(_assar))
	if progressao == null or progressao.nascimentos.is_empty():
		ligada = false  # mapa sem pontos de nascimento: nada de ondas
	_atualizar_hud()


func desligar() -> void:
	for z in get_tree().get_nodes_in_group("zumbis"):
		z.queue_free()
	vivos.clear()
	if is_instance_valid(jogador):
		jogador.lento = 0.0
	for n in [_txt_onda, _anuncio, _vinheta, _hud_vida, _hud_onda, _hud_gosma]:
		if is_instance_valid(n):
			n.queue_free()


# ------------------------------------------------------------------ malha de navegação
## Segundos entre a porta abrir e a malha começar a ser refeita.
const ESPERA_PORTA := 0.15


## Monta a região UMA vez. Chamar de novo só refaz a malha da mesma região: antes cada chamada criava
## outra região por cima das velhas (os paletes da luta do Encarregado faziam isso), as malhas
## empilhadas se embaralhavam e as criaturas paravam nas portas pelo resto da partida.
func _montar_nav() -> void:
	if is_instance_valid(_regiao):
		_assar()
		return
	var mapa := get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(mapa, 0.15)
	NavigationServer3D.map_set_cell_height(mapa, 0.1)
	_navmesh = NavigationMesh.new()
	_navmesh.cell_size = 0.15
	_navmesh.cell_height = 0.1
	_navmesh.agent_radius = 0.3
	_navmesh.agent_height = 1.4
	_navmesh.agent_max_climb = 0.4
	_navmesh.agent_max_slope = 50.0
	_navmesh.region_min_size = 4.0
	_navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	_navmesh.geometry_collision_mask = 1
	# só em volta do prédio (o terreno lá fora não acaba nunca)
	var caixa := AABB()
	var primeira := true
	for d in construtor.pecas:
		if String(d["id"]) in ["ponto_nascimento", "spawn_jogador", "porta_paga"]:
			var p := Vector3(d["x"], d["y"], d["z"])
			caixa = AABB(p, Vector3.ZERO) if primeira else caixa.expand(p)
			primeira = false
	if not primeira:
		caixa = caixa.grow(14.0)
		_navmesh.filter_baking_aabb = caixa
	_regiao = NavigationRegion3D.new()
	_regiao.name = "Navegacao"
	add_child(_regiao)
	_assar()


func _assar() -> void:
	if _assando:
		_de_novo = true
		return
	_assando = true
	var fonte := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(_navmesh, fonte, construtor.raiz_mapa)
	# paletes caídos na luta do Encarregado não são peças do mapa: entram como buraco na malha
	for n in get_tree().get_nodes_in_group("palete_chefe"):
		var pl := n as Node3D
		if pl == null or pl.is_queued_for_deletion() or pl.global_position.y > 1.5:
			continue
		var o := pl.global_position
		var m := 0.6 + _navmesh.agent_radius
		fonte.add_projected_obstruction(PackedVector3Array([o + Vector3(-m, 0, -m), o + Vector3(m, 0, -m),
			o + Vector3(m, 0, m), o + Vector3(-m, 0, m)]), o.y - 0.2, 1.4, true)
	NavigationServer3D.bake_from_source_geometry_data_async(_navmesh, fonte, func() -> void: _assou.call_deferred())


func _assou() -> void:
	_assando = false
	if not is_inside_tree():
		return
	_regiao.navigation_mesh = null
	_regiao.navigation_mesh = _navmesh
	nav_pronta = true
	if _de_novo:
		_de_novo = false
		_assar()


# ------------------------------------------------------------------ ondas
static func tamanho_onda(n: int) -> int:
	return 6 if n <= 1 else 6 + 3 * n


## Vida da criatura comum: 100 na onda 1, +20 por onda até a 10 (280); depois +6% por onda.
## (Era +100 por onda, depois +40: o Jobiss achou forte demais nas duas. Subir de nível vem depois.)
const VIDA_POR_ONDA := 20.0
static func vida_onda(n: int) -> float:
	n = maxi(n, 1)
	var v := 100.0 + VIDA_POR_ONDA * float(mini(n, 10) - 1)
	if n > 10:
		v *= pow(1.06, float(n - 10))
	return v


func _proxima_onda() -> void:
	onda += 1
	faltam = tamanho_onda(onda)
	_t_spawn = 0.5
	_anunciar("Onda %d" % onda)
	_atualizar_hud()
	onda_mudou.emit(onda)


func _sortear_tipo() -> Array:
	# A estreia ocupa uma vaga normal. Depois, só substitui parte dos Errantes.
	if onda == 3 and not _ramal_apresentado:
		_ramal_apresentado = true
		return [ModeloZumbi.Tipo.RAMAL, false]
	if onda == 6 and not _curto_apresentado:
		_curto_apresentado = true
		return [ModeloZumbi.Tipo.CURTO, false]
	var r := randf()
	if onda >= 4 and r >= 0.90:
		return [ModeloZumbi.Tipo.RAMAL, false]
	if onda >= 6 and r >= 0.82:
		return [ModeloZumbi.Tipo.CURTO, false]
	if onda >= 10 and r < 0.12:
		return [ModeloZumbi.Tipo.GOTEJADOR, false]
	if onda >= 8 and r < 0.24:
		return [ModeloZumbi.Tipo.PESADO, false]
	if onda >= 5 and r < 0.38:
		return [ModeloZumbi.Tipo.CORREDOR, true]
	return [ModeloZumbi.Tipo.ERRANTE, onda >= 5 and randf() < 0.5]


## Ponto de nascimento ativo, longe e fora da vista do jogador (se der).
func _escolher_ponto(longe_min: float = 7.0) -> Dictionary:
	if progressao == null:
		return {}
	var ativos := progressao.pontos_ativos()
	if ativos.is_empty():
		return {}
	var olho := jogador.camera.global_position
	var espaco := get_world_3d().direct_space_state
	var bons: Array = []
	var resto: Array = []
	for n in ativos:
		var p: Vector3 = n["pos"]
		var dist := p.distance_to(jogador.global_position)
		if dist < longe_min:
			continue
		var q := PhysicsRayQueryParameters3D.create(olho, p + Vector3(0, 1.0, 0), 1)
		var escondido := not espaco.intersect_ray(q).is_empty()
		(bons if escondido else resto).append([dist, n])
	var lista := bons if not bons.is_empty() else resto
	if lista.is_empty():
		return ativos.pick_random()
	lista.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return lista[randi() % mini(3, lista.size())][1]


## Congela (ou solta) todas as criaturas: conversa de história no meio da onda.
func pausar(sim: bool) -> void:
	pausada = sim
	for z in vivos:
		if is_instance_valid(z):
			z.process_mode = Node.PROCESS_MODE_DISABLED if sim else Node.PROCESS_MODE_INHERIT


## Começa a luta de chefe: as criaturas da onda vão embora (voltam para a conta da onda) e não
## nasce mais nenhuma até acabar_luta.
func comecar_luta(chefe: Node) -> void:
	em_luta = true
	for z in vivos.duplicate():
		if z == chefe or not is_instance_valid(z) or z.morto:
			continue
		vivos.erase(z)
		if interativos:
			interativos.empurradores.erase(z)
		faltam += 1
		z.queue_free()
	_atualizar_hud()


func acabar_luta(tregua: float) -> void:
	em_luta = false
	_tregua = tregua


## Depois de uma conversa entre ondas, a próxima espera o tempo inteiro de novo (dá para ler e
## se preparar).
func respiro() -> void:
	if faltam <= 0 and vivos.is_empty():
		_t_pausa = maxf(_t_pausa, TEMPO_ENTRE_ONDAS)


func nascer(tipo: int, corre: bool, pos: Vector3, giro: float = 0.0) -> Zumbi:
	var z := Zumbi.new(tipo)
	z.horda = self
	z.alvo = jogador
	z.configurar(vida_onda(maxi(onda, 1)), corre)
	add_child(z)
	z.add_collision_exception_with(jogador)  # um segura o outro só de lado (Jogador._esbarrar)
	z.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0.05, randf_range(-0.3, 0.3))
	z.rotation.y = giro
	vivos.append(z)
	if interativos:
		interativos.empurradores.append(z)
	return z


func criatura_morreu(z: Zumbi) -> void:
	vivos.erase(z)
	if interativos:
		interativos.empurradores.erase(z)
	_atualizar_hud()


func ferir_jogador(dano: float, quem: Node3D) -> void:
	if _caido > 0.0 or jogador.voando or jogador.invulneravel() or jogador.travado:
		return
	if _t_dano < GRACA_HIT:
		return
	vida_jogador -= dano
	_t_dano = 0.0
	_flash_dano = 1.0
	if is_instance_valid(_hud_vida):
		_hud_vida.indicar_ataque(quem)
	jogador.rolagem = 0.06 * (1.0 if randf() < 0.5 else -1.0)
	if vida_jogador <= 0.0:
		_cair()
	elif quem is Zumbi and (quem as Zumbi).conexao:
		(quem as Zumbi).conexao.cara.acertou()  # o Curto pode ficar agarrado na cara


## Kit médico: devolve vida (até o máximo). Devolve quanto curou.
func curar(qtd: float) -> float:
	if _caido > 0.0:
		return 0.0
	var antes := vida_jogador
	vida_jogador = minf(vida_jogador + qtd, vida_max)
	return vida_jogador - antes


func tempo_para_regenerar() -> float:
	return maxf(REGEN_ESPERA - _t_dano, 0.0)


func _cair() -> void:
	vida_jogador = 0.0
	_caido = TEMPO_CAIDO
	caiu.emit()
	morreu_de_vez.emit()
	jogador.travado = true
	_anunciar("Você caiu!")


func _levantar() -> void:
	for z in vivos.duplicate():
		z.queue_free()
	vivos.clear()
	if interativos:
		interativos.empurradores.clear()
	pocas.clear()
	vida_jogador = vida_max
	jogador.travado = false
	jogador.lento = 0.0
	_hud_gosma.limpar()
	jogador.velocity = Vector3.ZERO
	var na_sala := volta != Vector3.INF
	jogador.global_position = volta if na_sala else construtor.posicao_inicio()
	jogador.esquecer_seguro()
	jogador.rotation.y = giro_volta if na_sala else construtor.giro_inicio()
	volta = Vector3.INF
	faltam = tamanho_onda(maxi(onda, 1))  # a onda recomeça
	_t_pausa = 2.0
	if not na_sala:  # na sala do chefe quem aparece é o nome dele
		_anunciar("Onda %d de novo" % maxi(onda, 1))


func alternar() -> void:
	ligada = not ligada
	if not ligada:
		for z in vivos.duplicate():
			z.queue_free()
		vivos.clear()
		if interativos:
			interativos.empurradores.clear()
	else:
		_t_pausa = 1.0
	_anunciar("Ondas ligadas" if ligada else "Ondas desligadas (H liga)")
	_atualizar_hud()


# ------------------------------------------------------------------ cada quadro
func _process(delta: float) -> void:
	if not is_instance_valid(jogador):
		return
	vivos = vivos.filter(func(z: Zumbi) -> bool: return is_instance_valid(z) and not z.morto)
	_vida_e_tela(delta)
	_atualizar_sombras()
	_atualizar_pocas(delta)
	if not ligada or _caido > 0.0 or pausada or esperando_inicio or em_luta:
		return
	if _tregua > 0.0:
		_tregua -= delta
		return
	_t_vigia -= delta
	if _t_vigia <= 0.0:
		_t_vigia = 1.0
		_vigiar_travados(1.0)
	if faltam <= 0 and vivos.is_empty():
		_t_pausa -= delta
		if _t_pausa <= 0.0:
			_t_pausa = TEMPO_ENTRE_ONDAS
			_proxima_onda()
		return
	if faltam > 0 and vivos.size() < MAX_VIVOS:
		_t_spawn -= delta
		if _t_spawn <= 0.0:
			_t_spawn = maxf(2.0 - onda * 0.12, 0.5)
			var n := _escolher_ponto()
			if not n.is_empty():
				var t := _sortear_tipo()
				nascer(t[0], t[1], n["pos"], n.get("giro", 0.0))
				faltam -= 1
				_atualizar_hud()


## Uma vez por segundo: quem não chega mais perto do jogador há SEM_AVANCO s (ou caiu do
## mapa) e não está à vista volta a nascer num ponto ativo perto dele.
func _vigiar_travados(dt: float) -> void:
	var olho := jogador.camera.global_position
	var espaco := get_world_3d().direct_space_state
	for z in vivos:
		if z.morto or z._nascendo > 0.0 or z.so_visual or z.fixo or z.na_equipe() or z.has_node("Chefe"):
			continue  # chefe espera parado de propósito: não pode ser levado para outro ponto
		var p := z.global_position
		var d := p.distance_to(jogador.global_position)
		var caiu := p.y < jogador.global_position.y - 12.0
		var ocupada := d < 3.0 or (z.na_janela != Vector3.INF and d < 25.0)
		if ocupada or d < z.melhor_dist - 0.5:
			z.melhor_dist = d
			z.sem_avanco = 0.0
		else:
			z.sem_avanco += dt
		if ocupada or z.ancora == Vector3.INF or p.distance_to(z.ancora) > 1.5:
			z.ancora = p
			z.parada = 0.0
		else:
			z.parada += dt
		if not caiu and z.parada < PARADA_MAX and z.sem_avanco < SEM_AVANCO:
			continue
		# à vista do jogador não some do nada (a não ser que tenha caído do mapa)
		var q := PhysicsRayQueryParameters3D.create(olho, z.centro(), 1)
		if not caiu and espaco.intersect_ray(q).is_empty() and d < 30.0:
			continue
		var n := _escolher_ponto()
		if n.is_empty():
			continue
		trazidos.append({"pos": p, "motivo": "caiu" if caiu else ("parada" if z.parada >= PARADA_MAX else "sem_avanco"), "janela": z.na_janela != Vector3.INF, "dist": d})
		if trazidos.size() > 20:
			trazidos.pop_front()
		z.reposicionar(n["pos"])
		reposicionados += 1


var _posicoes := PackedVector3Array()
var _escalas := PackedFloat32Array()


func _physics_process(_delta: float) -> void:
	# empurrão macio entre as criaturas (não colidem entre si): ninguém fica dentro do outro e,
	# numa porta, quem está atrás espera a vez em vez de travar todo mundo.
	# O Pesado empurra mais forte e não é empurrado pelos menores.
	var n := vivos.size()
	if n == 0:
		return
	# A posição e a escala não mudam durante a separação. Leia cada nó uma vez.
	if _posicoes.size() != n:
		_posicoes.resize(n)
		_escalas.resize(n)
	for i in n:
		_posicoes[i] = vivos[i].global_position
		_escalas[i] = vivos[i].escala()
	var jogador_pos := jogador.global_position
	for a in n:
		var za := vivos[a]
		var pa := _posicoes[a]
		for b in range(a + 1, n):
			var d := _posicoes[b] - pa
			if absf(d.y) > 1.2:
				continue
			d.y = 0.0
			var minimo := 0.34 * (_escalas[a] + _escalas[b])
			var dist2 := d.length_squared()
			if dist2 >= minimo * minimo:
				continue
			var zb := vivos[b]
			var dist := sqrt(dist2)
			var dir := d / dist if dist > 0.01 else Vector3(randf() - 0.5, 0, randf() - 0.5).normalized()
			var forca := (minimo - dist) / minimo * 4.0
			var pesa_a := za.tipo == ModeloZumbi.Tipo.PESADO
			var pesa_b := zb.tipo == ModeloZumbi.Tipo.PESADO
			# quem está mais longe do jogador cede mais (fila: o da frente segue andando)
			var ja := pa.distance_squared_to(jogador_pos)
			var jb := _posicoes[b].distance_squared_to(jogador_pos)
			var cede_a := 0.7 if ja > jb else 0.3
			if pesa_a and not pesa_b:
				cede_a = 0.0
			elif pesa_b and not pesa_a:
				cede_a = 1.0
			za.empurrao -= dir * forca * cede_a
			zb.empurrao += dir * forca * (1.0 - cede_a)
	for z in vivos:
		if z.empurrao.length_squared() > 3.5 * 3.5:
			z.empurrao = z.empurrao.normalized() * 3.5


func _vida_e_tela(delta: float) -> void:
	if _caido > 0.0:
		_caido -= delta
		if _caido <= 0.0:
			_levantar()
	_t_dano += delta
	_t_gosma = maxf(_t_gosma - delta, 0.0)
	for v in gosma_vezes:
		v["t"] += delta
	gosma_vezes = gosma_vezes.filter(func(v: Dictionary) -> bool: return v["t"] < GosmaGotejador.ESPERA_ENTRE)
	if _t_dano > REGEN_ESPERA and vida_jogador < REGEN_ATE and _caido <= 0.0:
		vida_jogador = minf(vida_jogador + REGEN_VEL * delta, REGEN_ATE)
	_flash_dano = maxf(_flash_dano - delta * 2.5, 0.0)
	if is_instance_valid(_vinheta):
		var falta := 1.0 - vida_jogador / vida_max
		_vinheta.modulate.a = clampf(falta * 0.55 + _flash_dano * 0.4, 0.0, 1.0)
		_vinheta.visible = _vinheta.modulate.a > 0.01


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_H:
			alternar()
		KEY_Z:
			var n := _escolher_ponto(3.0)
			var pos: Vector3
			if n.is_empty():
				pos = jogador.global_position - jogador.global_basis.z * 5.0
			else:
				pos = n["pos"]
			# O atalho percorre só infectados comuns, sem chefes exclusivos do Endless.
			var t := _ciclo % (ModeloZumbi.Tipo.CURTO + 1)
			_ciclo += 1
			nascer(t, t == ModeloZumbi.Tipo.CORREDOR, pos)
			_anunciar(ModeloZumbi.NOMES[t])


# ------------------------------------------------------------------ poças do Gotejador
func soltar_poca(pos: Vector3, esc: float) -> void:
	if pocas.size() >= MAX_POCAS:
		pocas.pop_front()
	pocas.append({"pos": pos + Vector3(0, 0.025, 0), "t": VIDA_POCA, "esc": esc * randf_range(0.85, 1.2), "giro": randf() * TAU})


## Uma bola de gosma me acertou: passo lento e respingo na tela, com um fôlego até poder de novo.
func gosma_acertou(lento: float, folego: float) -> void:
	if _t_gosma > 0.0:
		return
	_t_gosma = lento + folego
	jogador.lento = maxf(jogador.lento, lento)
	if is_instance_valid(_hud_gosma):
		_hud_gosma.sujar()


func _atualizar_pocas(delta: float) -> void:
	var pe := jogador.global_position
	var mm := _mm_pocas.multimesh
	var i := 0
	for p in pocas:
		p["t"] -= delta
	pocas = pocas.filter(func(p: Dictionary) -> bool: return p["t"] > 0.0)
	for p in pocas:
		var pos: Vector3 = p["pos"]
		var k: float = clampf(p["t"] / 1.0, 0.0, 1.0) * float(p["esc"])  # some encolhendo no fim
		k *= clampf((VIDA_POCA - p["t"]) / 0.4, 0.2, 1.0)  # e abre ao cair
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, p["giro"]).scaled(Vector3(k, 1, k)), pos))
		i += 1
		if Vector2(pe.x - pos.x, pe.z - pos.z).length() < RAIO_POCA * k + 0.2 and absf(pe.y - pos.y) < 0.5 and not jogador.voando:
			jogador.lento = LENTO_POCA
	mm.visible_instance_count = i


func _montar_pocas() -> void:
	var m := CylinderMesh.new()
	m.top_radius = RAIO_POCA
	m.bottom_radius = RAIO_POCA
	m.height = 0.012
	m.radial_segments = 20
	m.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = ModeloZumbi.GOSMA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = MAX_POCAS
	mm.visible_instance_count = 0
	_mm_pocas = MultiMeshInstance3D.new()
	_mm_pocas.name = "Pocas"
	_mm_pocas.multimesh = mm
	_mm_pocas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mm_pocas)


# ------------------------------------------------------------------ sombra "bolha" (1 draw call)
func _montar_sombras() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0.13, 0.1, 0.18, 0.55))
	g.set_color(1, Color(0.13, 0.1, 0.18, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var q := PlaneMesh.new()
	q.size = Vector2(1, 1)
	q.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = MAX_VIVOS + 16
	mm.visible_instance_count = 0
	_sombras = MultiMeshInstance3D.new()
	_sombras.name = "SombrasCriaturas"
	_sombras.multimesh = mm
	_sombras.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sombras)


func _atualizar_sombras() -> void:
	var mm := _sombras.multimesh
	var i := 0
	for z in get_tree().get_nodes_in_group("zumbis"):
		if i >= mm.instance_count:
			break
		var zz := z as Zumbi
		if zz == null or not zz.is_inside_tree() or zz.so_visual:
			continue
		var t := 1.0 if not zz.morto else 1.6
		var e := zz.escala() * t * 0.95
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(e, 1, e)), zz.global_position + Vector3(0, 0.03, 0)))
		i += 1
	mm.visible_instance_count = i


# ------------------------------------------------------------------ HUD
func _montar_hud(hud: CanvasLayer) -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.72, 1.0])
	g.colors = PackedColorArray([Color(0.9, 0.2, 0.25, 0.0), Color(0.9, 0.2, 0.25, 0.0), Color(0.8, 0.1, 0.18, 0.8)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	_vinheta = TextureRect.new()
	_vinheta.name = "VinhetaDano"
	_vinheta.z_index = -1
	_vinheta.texture = tex
	_vinheta.stretch_mode = TextureRect.STRETCH_SCALE
	_vinheta.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vinheta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vinheta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vinheta.visible = false
	hud.add_child(_vinheta)
	_hud_gosma = HudGosma.new()
	_hud_gosma.name = "Gosma"
	hud.add_child(_hud_gosma)
	_hud_vida = HudVida.new()
	_hud_vida.name = "Vida"
	_hud_vida.horda = self
	hud.add_child(_hud_vida)
	_txt_onda = Label.new()
	_txt_onda.name = "Onda"
	_txt_onda.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_txt_onda.offset_left = -260
	_txt_onda.offset_right = -HudVida.MARGEM
	_txt_onda.offset_top = 46
	_txt_onda.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_estilo(_txt_onda, 20, Color("#C9F2B4"))
	hud.add_child(_txt_onda)
	_anuncio = Label.new()
	_anuncio.name = "AnuncioOnda"
	_anuncio.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_anuncio.offset_left = -400
	_anuncio.offset_right = 400
	_anuncio.offset_top = 110
	_anuncio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_estilo(_anuncio, 48, Color("#FFF0CF"))
	_anuncio.modulate.a = 0.0
	hud.add_child(_anuncio)
	# os Labels guardam texto/fade (testes leem); quem desenha é o HudOnda, em adesivo
	_txt_onda.visible = false
	_anuncio.self_modulate.a = 0.0
	_hud_onda = HudOnda.new()
	_hud_onda.name = "OndaAdesivo"
	_hud_onda.horda = self
	hud.add_child(_hud_onda)


func _estilo(l: Label, tam: int, cor: Color) -> void:
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", _fonte)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color("#211C2B"))
	l.add_theme_constant_override("outline_size", 10)


func _anunciar(txt: String) -> void:
	if not is_instance_valid(_anuncio):
		return
	_anuncio.text = txt
	# o anúncio de antes ainda sumindo apagava este
	if _tw_anuncio:
		_tw_anuncio.kill()
	var tw := _anuncio.create_tween()
	_tw_anuncio = tw
	_anuncio.modulate.a = 0.0
	_anuncio.scale = Vector2.ONE
	tw.tween_property(_anuncio, "modulate:a", 1.0, 0.25)
	tw.tween_interval(1.6)
	tw.tween_property(_anuncio, "modulate:a", 0.0, 0.6)


func _atualizar_hud() -> void:
	if not is_instance_valid(_txt_onda):
		return
	if not ligada:
		_txt_onda.text = "Ondas desligadas (H)"
	elif onda == 0:
		_txt_onda.text = "Prepare-se..."
	else:
		_txt_onda.text = "Onda %d  ·  faltam %d" % [onda, faltam + vivos.size()]
