class_name ChicoteRede
extends Node3D
## O cabo vai para trás, a volta corre por ele até a ponta e estala; preso, ele se enrola no alvo e
## depois volta serpenteando (as contas estão em CaboChicote). As duas pontas continuam no mundo.
## Numa criatura o plugue encaixa (o que acontece com ela: Atirador._plugar_chicote e ServicoChicote);
## numa beirada o jogador é que sobe.

signal acertou(alvo: Node3D, ponto: Vector3, dano: float)
signal conectou
## A ponta estalou (pegando em algo ou no ar): hora do som.
signal estalou
## Para os amigos verem o cabo (ChicoteAmigo): "chicote" ao lançar, "chicote_prende" e "chicote_solta".
signal mudou(nome: String, dados: Array)

enum Fase { REPOUSO, ESTALO, ZUMBI, BEIRADA, VOLTA }

## Do clique ao estalo: primeiro o braço arma (T_ARMAR), depois o cabo vai.
const T_ESTALO := 0.29
const T_ARMAR := 0.09
const T_VOLTA := 0.29
const T_ENROLA := 0.15
const VOLTAS := 1.6
const T_BRILHO := 0.13
const T_PLUGADO := 0.42
const FOLGA_MIRA := 0.43

var fase := Fase.REPOUSO
var _mao: Callable
var _jogador: Jogador
var _cabo: CaboChicote
var _brilho: MeshInstance3D
var _plugue: Node3D
var _luz: MeshInstance3D
var _alvo: Node3D
var _ancora_local := Vector3.ZERO
var _fim := Vector3.ZERO
var _normal := Vector3.ZERO
var _impacto_cenario := false
var _mira_de := Vector3.ZERO
var _mira_dir := Vector3.ZERO
var _ponta := Vector3.ZERO
var _alcance := 6.0
var _dano := 0.0
var _recarregando := 0.0
var _duracao_recarga := 2.0
var _tempo := 0.0
var _mirado := false
var _pontos := CaboChicote.fila()
var _antes := CaboChicote.fila()
var _brilho_t := 1.0
var _brilho_em := Vector3.ZERO

static var _malha_brilho: ArrayMesh


func configurar(jogador: Jogador, mao: Callable) -> void:
	_jogador = jogador
	_mao = mao


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_cabo = CaboChicote.new()
	add_child(_cabo)
	_brilho = _criar_brilho()
	add_child(_brilho)
	_plugue = ModeloChicote.criar_plugue()
	add_child(_plugue)
	_luz = MeshInstance3D.new()
	_luz.name = "SinalConectado"
	var esfera := SphereMesh.new()
	esfera.radius = 0.040
	esfera.height = 0.080
	esfera.radial_segments = 8
	esfera.rings = 3
	_luz.mesh = esfera
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = ModeloChicote.CONTATO
	_luz.material_override = mat
	_luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_luz.position = Vector3(0, 0.014, -0.056)
	_plugue.add_child(_luz)
	cancelar()
	set_physics_process(false)


func _exit_tree() -> void:
	if ativo():
		cancelar()


func ativo() -> bool:
	return fase != Fase.REPOUSO


func carga() -> float:
	return clampf(1.0 - _recarregando / _duracao_recarga, 0.0, 1.0)


## O braço indo para trás antes da pancada (0 a 1).
func armando() -> float:
	if fase != Fase.ESTALO:
		return 0.0
	return smoothstep(0.0, T_ARMAR, _tempo) * (1.0 - smoothstep(T_ARMAR, T_ARMAR + 0.09, _tempo))


func gesto() -> float:
	match fase:
		Fase.ESTALO:
			return smoothstep(T_ARMAR, T_ARMAR + 0.11, _tempo)
		Fase.ZUMBI, Fase.BEIRADA:
			return lerpf(1.0, 0.54, smoothstep(0.0, 0.20, _tempo))
		Fase.VOLTA:
			return 0.54 * (1.0 - smoothstep(0.0, T_VOLTA, _tempo))
	return 0.0


func lancar(origem: Vector3, frente: Vector3, alcance: float, dano: float, recarga: float) -> bool:
	if ativo() or _recarregando > 0.0 or _jogador.voando or _jogador.travado:
		return false
	_mira_de = origem
	_mira_dir = frente.normalized()
	_alcance = alcance
	_dano = dano
	_duracao_recarga = maxf(recarga, 0.5)
	_recarregando = _duracao_recarga
	_tempo = 0.0
	_mirado = false
	_ponta = _mao.call()
	fase = Fase.ESTALO
	show()
	set_physics_process(true)
	set_process(true)
	mudou.emit("chicote", [origem, _mira_dir, alcance])
	return true


func cancelar() -> void:
	if fase == Fase.BEIRADA and is_instance_valid(_jogador):
		_jogador.cancelar_puxao_chicote()
	_alvo = null
	if ativo() and fase != Fase.VOLTA:
		mudou.emit("chicote_solta", [_ponta])
	fase = Fase.REPOUSO
	_tempo = 0.0
	_luz.hide()
	hide()
	set_process(false)


func reiniciar() -> void:
	cancelar()
	_recarregando = 0.0
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_recarregando = maxf(0.0, _recarregando - delta)
	_tempo += delta
	if ativo() and (_jogador.voando or _jogador.travado):
		cancelar()
	match fase:
		Fase.REPOUSO:
			if _recarregando <= 0.0:
				set_physics_process(false)
		Fase.ESTALO:
			if not _mirado:
				_escolher_alvo()
			if _tempo >= T_ESTALO:
				_engatar()
		Fase.ZUMBI:
			if not _valido(_alvo) or not _visivel(_alvo.to_global(_ancora_local), _alvo):
				_recolher()
			elif _tempo > T_PLUGADO:
				_recolher()
		Fase.BEIRADA:
			if not _jogador.em_puxao_chicote():
				_recolher()
		Fase.VOLTA:
			if _tempo >= T_VOLTA:
				cancelar()


func _escolher_alvo() -> void:
	_mirado = true
	_fim = _mira_de + _mira_dir * _alcance
	var r := _raio(_mira_de, _fim)
	_impacto_cenario = not r.is_empty()
	_alvo = null
	if _impacto_cenario:
		_fim = r["position"]
		_normal = r["normal"]
		_alvo = _boneco(r)
	if _alvo == null:
		var melhor := FOLGA_MIRA
		for boneco in get_tree().get_nodes_in_group("bonecos"):
			if not _valido(boneco):
				continue
			var centro: Vector3 = boneco.centro()
			var dist := (centro - _mira_de).dot(_mira_dir)
			if dist < 0.25 or centro.distance_to(_mira_de) > _alcance:
				continue
			var lateral := centro.distance_to(_mira_de + _mira_dir * dist)
			if lateral >= melhor:
				continue
			var linha := _raio(_mira_de, centro)
			if _boneco(linha) != boneco:
				continue
			melhor = lateral
			_alvo = boneco
			_fim = linha["position"]
	if _alvo:
		_ancora_local = _alvo.to_local(_fim)
		_impacto_cenario = false


func _engatar() -> void:
	_ponta = _fim
	_estalar_ponta()
	if _valido(_alvo):
		var ponto := _alvo.to_global(_ancora_local)
		if ponto.distance_to(_jogador.camera.global_position) <= _alcance + 0.10 and _visivel(ponto, _alvo):
			_tempo = 0.0
			fase = Fase.ZUMBI
			_luz.show()
			acertou.emit(_alvo, ponto, _dano)
			mudou.emit("chicote_prende", [_alvo, _ancora_local])
			conectou.emit()
			return
	elif _impacto_cenario and _tentar_beirada():
		_tempo = 0.0
		fase = Fase.BEIRADA
		_luz.show()
		mudou.emit("chicote_prende", [null, _fim])
		conectou.emit()
		return
	_recolher()


func _tentar_beirada() -> bool:
	if not _visivel(_fim, null):
		return false
	var frente := (_fim - _jogador.global_position) * Vector3(1, 0, 1)
	if frente.length_squared() < 0.16:
		return false
	var entrada := frente.normalized()
	var sondar := _fim
	if _normal.y < 0.70:
		if _normal.y < -0.1:
			return false  # a face de baixo de um teto não é beirada
		entrada = (-_normal * Vector3(1, 0, 1)).normalized()
		sondar += entrada * 0.59
	var r := _raio(sondar + Vector3.UP * 0.82, sondar + Vector3.DOWN * 0.20, true)
	if r.is_empty() or (r["normal"] as Vector3).y < 0.72:
		return false
	var chao: Vector3 = r["position"]
	if chao.y - _jogador.global_position.y < 0.45 or chao.distance_to(_mira_de) > _alcance:
		return false
	var destino := chao + Vector3.UP * 0.13
	var guia := destino - entrada * 1.25
	if _jogador.iniciar_puxao_chicote(guia, destino):
		return true
	var acima_do_jogador := Vector3(_jogador.global_position.x, destino.y, _jogador.global_position.z)
	return _jogador.iniciar_puxao_chicote(acima_do_jogador, destino)


func _visivel(ponto: Vector3, alvo: Node3D) -> bool:
	# A mira verifica a cobertura. A ponta do alicate só acompanha o braço animado na tela.
	var linha := _raio(_jogador.camera.global_position, ponto)
	if linha.is_empty():
		return true
	if alvo:
		return _boneco(linha) == alvo
	return (linha["position"] as Vector3).distance_to(ponto) < 0.09


func _raio(origem: Vector3, fim: Vector3, so_cenario := false) -> Dictionary:
	if origem.is_equal_approx(fim):
		return {}
	var mascara := 0xFFFFFFFF & ~(Zumbi.CAMADA | Zumbi.CAMADA_ACERTO) if so_cenario else 0xFFFFFFFF
	var excluir: Array[RID] = [_jogador.get_rid()]
	var espaco := get_world_3d().direct_space_state
	for i in 8:
		var q := PhysicsRayQueryParameters3D.create(origem, fim, mascara, excluir)
		q.hit_from_inside = not so_cenario
		var r := espaco.intersect_ray(q)
		if not so_cenario or r.is_empty() or _boneco(r) == null:
			return r
		excluir.append(r["rid"])
	return {}


static func _valido(alvo: Variant) -> bool:
	return is_instance_valid(alvo) and not alvo.morto and alvo.is_visible_in_tree()


static func _boneco(r: Dictionary) -> Node3D:
	var colisao: Object = r.get("collider")
	if not is_instance_valid(colisao) or not colisao.has_meta("boneco"):
		return null
	var alvo := colisao.get_meta("boneco") as Node3D
	return alvo if _valido(alvo) else null


func _recolher() -> void:
	_alvo = null
	mudou.emit("chicote_solta", [_ponta])
	_fim = _ponta
	_antes = _pontos.duplicate()
	_luz.hide()
	_tempo = 0.0
	fase = Fase.VOLTA


## A estrelinha do estalo, na ponta do cabo.
func _estalar_ponta() -> void:
	_brilho_t = 0.0
	_brilho_em = _ponta
	estalou.emit()


static func _criar_brilho() -> MeshInstance3D:
	if _malha_brilho == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for camada in [[1.0, ModeloChicote.ROXO, 0.0], [0.76, ModeloChicote.AMARELO, 0.004], [0.40, Color.WHITE, 0.008]]:
			st.set_color(camada[1])
			for i in 16:
				for j in [i + 1, i]:
					var raio: float = (0.27 if j % 4 == 0 else 0.18 if j % 2 == 0 else 0.085) * float(camada[0])
					st.add_vertex(Vector3(cos(TAU * j / 16.0) * raio, sin(TAU * j / 16.0) * raio, camada[2]))
				st.add_vertex(Vector3(0, 0, camada[2]))
		_malha_brilho = st.commit()
		_malha_brilho.surface_set_material(0, CaboChicote.pintura())
	var mi := MeshInstance3D.new()
	mi.name = "Estalo"
	mi.mesh = _malha_brilho
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _process(dt: float) -> void:
	var de: Vector3 = _mao.call()
	_cabo.pulso = 0.0
	match fase:
		Fase.ESTALO:
			# sai devagar e acelera: a ponta é a última e a mais rápida
			var k := clampf((_tempo - T_ARMAR) / (T_ESTALO - T_ARMAR), 0.0, 1.0)
			CaboChicote.bater(_pontos, de, _fim if _mirado else _mira_de + _mira_dir * _alcance,
				lerpf(k, k * k, 0.55), smoothstep(0.0, T_ARMAR, _tempo), _tempo - T_ESTALO)
		Fase.ZUMBI:
			if _valido(_alvo):
				_fim = _alvo.to_global(_ancora_local)
				var enrola := smoothstep(0.0, T_ENROLA, _tempo)
				var ultimo := CaboChicote.PONTOS - 1 - int(18.0 * enrola)
				CaboChicote.preso(_pontos, ultimo, de, _fim, _tempo, 0.20)
				if ultimo < CaboChicote.PONTOS - 1:
					CaboChicote.enrolar(_pontos, ultimo, _alvo.global_position, _fim, VOLTAS * enrola)
				_cabo.pulso = enrola
		Fase.BEIRADA:
			CaboChicote.preso(_pontos, CaboChicote.PONTOS - 1, de, _fim, _tempo, 0.0)
			_cabo.pulso = 1.0
		Fase.VOLTA:
			CaboChicote.voltar(_pontos, _antes, de, _fim, clampf(_tempo / T_VOLTA, 0.0, 1.0))
	var fim := CaboChicote.PONTOS - 1
	_ponta = _pontos[fim]
	var rumo := _pontos[fim] - _pontos[fim - 2]
	if rumo.length_squared() > 0.000001:
		rumo = rumo.normalized()
		_plugue.transform = Transform3D(Basis.looking_at(rumo, Vector3.RIGHT if absf(rumo.y) > 0.96 else Vector3.UP),
			_ponta - rumo * 0.05)
	_cabo.desenhar(_pontos, dt)
	_brilho_t += dt
	_brilho.visible = _brilho_t < T_BRILHO
	if _brilho.visible:
		var camera := get_viewport().get_camera_3d()
		if camera:
			var tam := lerpf(0.55, 1.25, _brilho_t / T_BRILHO)
			_brilho.global_position = _brilho_em.move_toward(camera.global_position, 0.30)
			_brilho.global_basis = camera.global_basis * Basis.from_scale(Vector3(tam, tam, tam))
