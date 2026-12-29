class_name FoneRamal
extends Node3D
## O braço de telefone do Ramal: o fio é uma corda de verdade (balança, estica, cai no chão) e o fone
## é o peso na ponta. Aqui ficam também os dois golpes dele:
##   - Ligação (de longe): gira o fone em cima da cabeça, mira onde a pessoa VAI estar (faixa e
##     círculo no chão) e lança. Pegou: puxa a pessoa até ele. Errou: o fone fica no chão, ele puxa
##     o fio de volta e leva o fone na cara (leva x1,5 enquanto isso). Andar reto não salva.
##     Desvio: voltar para o outro lado ou correr quando o aviso aparece (parar não basta), agachar ou cobertura.
##   - Pula-corda (de perto): vem para cima rodando o fone rente ao chão. Desvio: pular ou correr.
## Tiro no peito ou no fio interrompe a preparação e solta quem está preso (um amigo também solta).
## Rede: quem escolhe o golpe é o PC do dono; o golpe roda igual em todos e cada PC confere só o
## próprio jogador (como no ChefeSolto). Sem malha nova: o fio são ossos a mais no mesmo modelo.

enum Fase { SOLTO, GIRO, LANCE, PUXA, CRAVADO, VOLTA, VARRE_AVISO, VARRE, TONTO }

const NOS := ModeloZumbi.NOS_FIO
const PASSO := 1.0 / 60.0
const GRAVIDADE := 14.0

const LANCE_DE := 2.8
const LANCE_ATE := 7.0
const LANCE_FIO := 10.5  # até onde o fio estica: alcança quem recua andando
const LANCE_VEL := 22.0
const LANCE_ALTURA := 1.3  # agachado (1,05 m) passa por baixo
const LANCE_LARGO := 0.9  # meia largura da faixa
const LANCE_RAIO := 2.0  # raio de acerto em volta de onde o fone cai
const MIRA_VEL_MAX := 7.5  # mais rápido que isto (vantagem de velocidade) ele não acompanha
const LANCE_DANO := 12.0
const ESPERA_LANCE := 4.2
## Entre um lançamento e outro, contando todos os Ramais (nunca dois puxões seguidos).
const ESPERA_ENTRE := 2.4
const T_GIRO := 0.65
const T_TRAVA := 0.4
const T_CRAVADO := 1.1
const T_VOLTA := 0.28
const T_TONTO := 1.2
const PUXA_VEL := 6.5
const PUXA_PERTO := 1.7
const PUXA_MAX := 1.8

const VARRE_PERTO := 2.2
const VARRE_RAIO := 3.0
const VARRE_PASSO := 4.2  # vem atrás enquanto roda: andar para trás não basta
const VARRE_ALTURA := 0.35  # pulando, o fio passa por baixo
const VARRE_DANO := 24.0
const ESPERA_VARRE := 3.1
const T_VARRE_AVISO := 0.65
const T_VARRE := 0.5
const VARRE_VOLTA := TAU * 1.1

## Dano no peito ou no fio que corta a preparação: fração da vida cheia, com um mínimo.
const CORTA := 0.15
const CORTA_MIN := 15.0
const MULT_ABERTO := 1.5
const VERMELHO := Color("#E8485A")
const CLARO := Color("#FFD0D4")

static var _livre_em := 0.0  # relógio do próximo lançamento permitido

var z: Zumbi
var fase := Fase.SOLTO
var t := 0.0
var cortado := false
## Quem o fone pegou é o jogador deste PC.
var minha_presa := false
var _presa: Node3D
var _dir := Vector3.FORWARD
var _alvo_vel := Vector3.ZERO  # para onde e a que velocidade o alvo está indo
var _alvo_antes := Vector3.INF
var _origem := Vector3.ZERO
var _fim_lance := Vector3.ZERO
var _bateu := false  # já conferiu o golpe no meu jogador
var _na_cara := false
var _corta := 0.0
var _espera_lance := 1.0
var _espera_varre := 0.4
var _giro_de := 0.0
var _ang := 0.0

var _p := PackedVector3Array()
var _antes := PackedVector3Array()
var _resto := 0.0
var _ponta := Vector3.INF  # onde o fone tem de estar (INF = solto, cai com o peso)
var _base_fone := Basis()
var _punho_rest := Transform3D()
var _seg := 0.1
var _corpo_fone: StaticBody3D
var _corpo_fio: StaticBody3D
var _forma_fio: BoxShape3D
var _faixa: MeshInstance3D
var _circulo: MeshInstance3D
var _anel: MeshInstance3D
var _som: AudioStreamPlayer3D


func _init(criatura: Zumbi) -> void:
	z = criatura
	name = "Fone"
	var a := ModeloZumbi.FIO_DE
	_seg = a.distance_to(ModeloZumbi.FIO_ATE) / (NOS - 1)
	_punho_rest = Transform3D(Basis.looking_at(ModeloZumbi.FIO_ATE - a), a)


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_corpo_fone = _acerto(Vector3(0.36, 0.7, 0.42))
	_corpo_fio = _acerto(Vector3(0.24, 0.24, 1.0))
	_forma_fio = (_corpo_fio.get_child(0) as CollisionShape3D).shape
	_soltar_no_lugar()
	if z.so_visual:
		return
	_som = AudioStreamPlayer3D.new()
	_som.bus = Opcoes.EFEITOS
	_som.unit_size = 4.0
	_som.max_distance = 22.0
	_som.max_polyphony = 3
	add_child(_som)


## Caixa de acerto do fio e do fone: conta como o braço esquerdo.
func _acerto(tam: Vector3) -> StaticBody3D:
	var c := StaticBody3D.new()
	c.collision_layer = Zumbi.CAMADA_ACERTO
	c.collision_mask = 0
	c.set_meta("boneco", z)
	c.set_meta("parte", "braco_e")
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	f.shape = b
	c.add_child(f)
	add_child(c)
	return c


func rids() -> Array[RID]:
	var l: Array[RID] = []
	if is_instance_valid(_corpo_fone):
		l.assign([_corpo_fone.get_rid(), _corpo_fio.get_rid()])
	return l


## Dando um golpe, preso ou tonto: não anda nem dá patada.
func ocupado() -> bool:
	return fase != Fase.SOLTO


## Para onde o corpo tem de olhar agora (zero = tanto faz).
func olhar() -> Vector3:
	match fase:
		Fase.GIRO, Fase.VARRE_AVISO:
			return _ate_alvo()
		Fase.LANCE, Fase.PUXA, Fase.CRAVADO, Fase.VOLTA:
			return _dir
	return Vector3.ZERO


## Velocidade dele durante o golpe (só o pula-corda anda).
func passo() -> float:
	return VARRE_PASSO if fase in [Fase.VARRE_AVISO, Fase.VARRE] else 0.0


func _ate_alvo() -> Vector3:
	if not is_instance_valid(z.alvo):
		return Vector3.ZERO
	return (z.alvo.global_position - z.global_position) * Vector3(1, 0, 1)


func _rede() -> HordaRede:
	return z.horda as HordaRede


func _dono() -> bool:
	return is_instance_valid(z.horda) and not (z is ZumbiRemoto)


func _process(delta: float) -> void:
	if cortado or not is_instance_valid(z):
		return
	if not z.so_visual:
		_golpes(delta)
	_ponta_do_golpe()
	_braco()
	_mover_fio(delta)
	_por_ossos(delta)


# ------------------------------------------------------------------ golpes
func _golpes(delta: float) -> void:
	t += delta
	_espera_lance -= delta
	_espera_varre -= delta
	var parado := z.morto or not z.fone_ativo() or z._atordoado > 0.0 or z.na_janela != Vector3.INF \
		or z._escalando >= 0.0 or z._nascendo > 0.0 or (z.servico and z.servico.modo != ServicoChicote.Modo.NADA)
	if parado:
		if fase != Fase.SOLTO:
			comecar("", Vector3.ZERO)
			if _dono() and not z.morto:
				_passar("", Vector3.ZERO)
		return
	match fase:
		Fase.SOLTO:
			if _dono():
				_escolher()
		Fase.GIRO:
			if _dono():
				_seguir_alvo(delta)
				if t >= T_GIRO:
					_mandar("lanca", _mira())
		Fase.LANCE:
			_voar(delta)
		Fase.PUXA:
			_puxar()
		Fase.CRAVADO:
			if t >= T_CRAVADO:
				_entrar(Fase.VOLTA)
				_na_cara = true
				_origem = _p[NOS - 1]
		Fase.VOLTA:
			if t >= T_VOLTA:
				if _na_cara:
					comecar("tonto", Vector3.ZERO)
					z._flinch = 0.7
					_tocar("carimbo_tum", 1.3)
				else:
					comecar("", Vector3.ZERO)
		Fase.VARRE_AVISO:
			_mostrar_anel(VERMELHO if fmod(t, 0.2) < 0.1 else CLARO)
			if t >= T_VARRE_AVISO:
				_entrar(Fase.VARRE)
				_giro_de = z.global_rotation.y
				_ang = 0.0
				_bateu = false
				_tocar("mouse_arremesso", 0.7)
		Fase.VARRE:
			_mostrar_anel(VERMELHO)
			_varrer()
		Fase.TONTO:
			if t >= T_TONTO:
				comecar("", Vector3.ZERO)


## Só o PC do dono: qual golpe e quando.
func _escolher() -> void:
	if z._ataque >= 0.0 or not is_instance_valid(z.alvo):
		return
	var d := _ate_alvo().length()
	if absf(z.alvo.global_position.y - z.global_position.y) > 0.6:
		return
	if d < VARRE_PERTO:
		if _espera_varre <= 0.0 and linha_livre(z.alvo.global_position):
			_mandar("varre", Vector3.ZERO)
	elif d > LANCE_DE and d < LANCE_ATE and _espera_lance <= 0.0:
		var agora := Time.get_ticks_msec() * 0.001
		if agora >= _livre_em and linha_livre(z.alvo.global_position):
			_livre_em = agora + ESPERA_ENTRE
			_mandar("giro", Vector3.ZERO)


## Mede o andar do alvo pela posição: vale igual para o jogador daqui e para o amigo de outro PC.
func _seguir_alvo(delta: float) -> void:
	if not is_instance_valid(z.alvo) or delta <= 0.0:
		return
	var p := z.alvo.global_position * Vector3(1, 0, 1)
	if _alvo_antes.is_finite():
		_alvo_vel = _alvo_vel.lerp((p - _alvo_antes) / delta, 1.0 - exp(-8.0 * delta))
	_alvo_antes = p


## Onde o alvo vai estar quando o fone chegar, se continuar como está.
func _mira() -> Vector3:
	var de := z.global_position
	var d := _ate_alvo()
	var v := _alvo_vel.limit_length(MIRA_VEL_MAX)
	var ate := d
	for k in 3:
		ate = d + v * (T_TRAVA + maxf(ate.length() - 0.5, 0.0) / LANCE_VEL)
	if ate.length() < 1.0:
		ate = (ate if ate.length() > 0.1 else -z.global_basis.z).normalized()
	return de + ate.limit_length(LANCE_FIO)


## Nenhuma parede entre ele e o ponto, na altura em que o fone voa.
func linha_livre(destino: Vector3) -> bool:
	return _raio(z.global_position + Vector3.UP * LANCE_ALTURA, destino + Vector3.UP * LANCE_ALTURA).is_empty()


func _raio(de: Vector3, ate: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(de, ate, 1 | Zumbi.mascara_extra)
	# a cápsula do jogador também está na camada do mapa
	var j := _meu_jogador()
	if j:
		q.exclude = [j.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


func _meu_jogador() -> Jogador:
	return z.horda.jogador if is_instance_valid(z.horda) else null


func _vivo_aqui() -> bool:
	var h := z.horda as Horda
	var r := _rede()
	if h == null or not is_instance_valid(h.jogador) or h.jogador.voando or h._caido > 0.0:
		return false
	return r.estado == HordaRede.Estado.VIVO if r else not h.jogador.travado


func _ferir(dano: float) -> void:
	# no multiplayer é direto em mim: ferir_jogador() mandaria para o alvo da criatura
	if _rede():
		_rede().levar(dano, z)
	else:
		z.horda.ferir_jogador(dano, z)


func _mandar(nome: String, v: Vector3) -> void:
	comecar(nome, v)
	_passar(nome, v)


## Conta para os outros PCs: o dono fala com todos, o convidado fala com o dono (que repassa).
func _passar(nome: String, v: Vector3) -> void:
	var r := _rede()
	if r == null or not is_instance_valid(r.partida):
		return
	if z is ZumbiRemoto:
		r.partida.golpe((z as ZumbiRemoto).id, {"fone": [nome, v]})
	else:
		r.partida.golpe_chefe(z.get_meta("id_rede"), nome, v)


## Pedido de um convidado, chegando no dono: só vale se ainda faz sentido aqui.
func pedido(nome: String, v: Vector3) -> void:
	var vale := false
	match nome:
		"pegou":
			vale = fase in [Fase.LANCE, Fase.CRAVADO, Fase.VOLTA]
		"solta":
			vale = fase == Fase.PUXA
		"tonto":
			vale = fase in [Fase.GIRO, Fase.LANCE, Fase.PUXA, Fase.VARRE_AVISO]
	if vale and not z.morto and z.fone_ativo():
		_mandar(nome, v)


## Golpe que chegou do dono.
func de_longe(nome: String, v: Vector3) -> void:
	if (nome == "pegou" and fase == Fase.PUXA) or (nome == "tonto" and fase == Fase.TONTO):
		return  # fui eu que avisei
	comecar(nome, v)


func _entrar(f: Fase) -> void:
	fase = f
	t = 0.0
	z.mult_dano = MULT_ABERTO if f in [Fase.CRAVADO, Fase.TONTO] else 1.0
	if is_instance_valid(_faixa):
		_faixa.visible = f == Fase.LANCE
		_circulo.visible = f == Fase.LANCE
	if is_instance_valid(_anel):
		_anel.visible = f in [Fase.VARRE_AVISO, Fase.VARRE]
	if f != Fase.VARRE:
		z._visual.rotation.y = 0.0


## Começa um golpe (ou a parte dele que só um PC sabe quando vem).
func comecar(nome: String, v: Vector3) -> void:
	if cortado:
		return
	var antes := fase
	if antes == Fase.PUXA:
		minha_presa = false
		_presa = null
	_na_cara = false
	match nome:
		"":
			_entrar(Fase.SOLTO)
		"giro":
			_entrar(Fase.GIRO)
			_corta = 0.0
			_alvo_vel = Vector3.ZERO
			_alvo_antes = Vector3.INF
			_espera_lance = ESPERA_LANCE
			_tocar("ramal")
		"lanca":
			# v = o ponto do chão onde o fone cai
			_entrar(Fase.LANCE)
			var reto := (v - z.global_position) * Vector3(1, 0, 1)
			_dir = reto.normalized() if reto.length() > 0.1 else -z.global_basis.z
			_bateu = false
			_origem = z.global_position + Vector3.UP * LANCE_ALTURA + _dir * 0.5
			var fim := _origem + _dir * maxf(reto.length() - 0.5, 0.3)
			var r := _raio(_origem, fim)
			_fim_lance = fim if r.is_empty() else (r["position"] as Vector3) - _dir * 0.15
			_mostrar_faixa()
		"pegou":
			_entrar(Fase.PUXA)
			_presa = _quem_esta_em(v)
			_tocar("chicote_plugue")
		"solta":
			_entrar(Fase.VOLTA)
			_origem = _p[NOS - 1]
			_espera_varre = 0.35  # quem veio puxado pega o pula-corda em seguida
			z._espera_ataque = 1.5  # e não uma patada junto
		"tonto":
			_entrar(Fase.TONTO)
			_tocar("ramal_ocupado")
		"varre":
			_entrar(Fase.VARRE_AVISO)
			_corta = 0.0
			_espera_varre = ESPERA_VARRE
			_tocar("ramal", 1.35)


func _quem_esta_em(v: Vector3) -> Node3D:
	var lista: Array[Node3D] = [_meu_jogador()]
	if _rede():
		lista.assign(_rede().jogadores_vivos())
	var melhor: Node3D = null
	for j in lista:
		if is_instance_valid(j) and (melhor == null or j.global_position.distance_to(v) < melhor.global_position.distance_to(v)):
			melhor = j
	return melhor


## Quanto o fone já andou (0 enquanto a mira está travada e ele ainda não saiu).
func _voo() -> float:
	return maxf(t - T_TRAVA, 0.0) * LANCE_VEL


func _voar(delta: float) -> void:
	if t < T_TRAVA:
		_cor_faixa(VERMELHO if fmod(t, 0.12) < 0.06 else CLARO)
		return
	if t - delta < T_TRAVA:
		_tocar("chicote_estalo", 0.8)
	var ate := _origem.distance_to(_fim_lance)
	var a := _origem + _dir * minf(maxf(_voo() - LANCE_VEL * delta, 0.0), ate)
	var b := _origem + _dir * minf(_voo(), ate)
	if not _bateu and _vivo_aqui():
		var j := _meu_jogador()
		var pe := j.global_position
		var perto := Geometry3D.get_closest_point_to_segment(Vector3(pe.x, a.y, pe.z), a, b)
		var alto := Jogador.ALT_AGACHADO if j.agachado else Jogador.ALT_EM_PE
		var pegou := Vector2(perto.x - pe.x, perto.z - pe.z).length() < LANCE_LARGO
		if not pegou and _voo() >= ate and Vector2(b.x - pe.x, b.z - pe.z).length() < LANCE_RAIO:
			# o raio em volta de onde caiu não atravessa parede
			pegou = _raio(b, Vector3(pe.x, b.y, pe.z)).is_empty()
		if pegou and a.y > pe.y - 0.1 and a.y < pe.y + alto + 0.05:
			_bateu = true
			if not j.invulneravel():
				_ferir(LANCE_DANO)
				if _vivo_aqui():
					comecar("pegou", pe)
					minha_presa = true
					_passar("pegou", pe)
				return
	if _voo() >= ate:
		_entrar(Fase.CRAVADO)
		_tocar("teclado_impacto", 0.8)


func _puxar() -> void:
	if minha_presa:
		var j := _meu_jogador()
		var d := (z.global_position - j.global_position) * Vector3(1, 0, 1)
		if not _vivo_aqui() or j.invulneravel() or j.em_puxao_chicote() or d.length() < PUXA_PERTO or t > PUXA_MAX:
			_mandar("solta", Vector3.ZERO)
			return
		j.arrastar(d.normalized() * PUXA_VEL * smoothstep(0.0, 0.15, t))
	elif _dono() and (t > PUXA_MAX + 0.6 or not is_instance_valid(_presa)):
		_mandar("solta", Vector3.ZERO)  # quem estava preso caiu da sala
	if is_instance_valid(_presa):
		var ate := (_presa.global_position - z.global_position) * Vector3(1, 0, 1)
		if ate.length() > 0.1:
			_dir = ate.normalized()


func _varrer() -> void:
	var antes := _ang
	_ang = VARRE_VOLTA * clampf(t / T_VARRE, 0.0, 1.0)
	z._visual.rotation.y = _ang
	if not _bateu and _vivo_aqui():
		var j := _meu_jogador()
		var d := j.global_position - z.global_position
		var plano := Vector2(d.x, d.z)
		if plano.length() < VARRE_RAIO and absf(d.y) < 1.0:
			# ângulo do jogador contado a partir de onde o giro começou
			var onde := fposmod(atan2(-d.x, -d.z) - _giro_de - _lado(), TAU)
			if (onde >= antes and onde < _ang) or (onde + TAU >= antes and onde + TAU < _ang):
				if d.y < VARRE_ALTURA and not j.invulneravel() and linha_livre(j.global_position):
					_bateu = true
					j.arrastar(Vector3(d.x, 0, d.z).normalized() * 5.0, 0.18)
					_ferir(VARRE_DANO)
					_tocar("carimbo_pof")
	if t >= T_VARRE:
		_origem = _p[NOS - 1]
		_entrar(Fase.VOLTA)


## O fone começa atrás do ombro esquerdo: dá tempo de ver o fio vindo.
func _lado() -> float:
	return 1.9


## Levou tiro: no peito ou no fio, corta a preparação e solta quem está preso.
func levou(regioes: Dictionary) -> void:
	var d := float(regioes.get("tronco", 0.0)) + float(regioes.get("braco_e", 0.0))
	if d <= 0.0 or z.morto or cortado:
		return
	if fase in [Fase.GIRO, Fase.VARRE_AVISO] or (fase == Fase.LANCE and t < T_TRAVA):
		_corta += d
		if _corta < maxf(z.vida_max * CORTA, CORTA_MIN):
			return
	elif fase != Fase.PUXA:
		return
	_mandar("tonto", Vector3.ZERO)


## O braço soltou do corpo: some com os ossos do fio e devolve a malha torta como estava.
func cortar() -> ArrayMesh:
	var peca := ModeloZumbi.malha_braco_ramal(z._esq)
	comecar("", Vector3.ZERO)
	cortado = true
	for o in range(ModeloZumbi.OSSO_FIO, z._esq.get_bone_count()):
		z._esq.set_bone_pose_scale(o, Vector3.ONE * 0.001)
	for c in [_corpo_fone, _corpo_fio]:
		(c.get_child(0) as CollisionShape3D).set_deferred("disabled", true)
	return peca


func morreu() -> void:
	comecar("", Vector3.ZERO)
	for c in [_corpo_fone, _corpo_fio]:
		if is_instance_valid(c):
			(c.get_child(0) as CollisionShape3D).set_deferred("disabled", true)


func _tocar(nome: String, tom := 1.0) -> void:
	if _som == null:
		return
	_som.stream = load("res://dados/sons/%s.wav" % nome)
	_som.pitch_scale = tom
	_som.play()


# ------------------------------------------------------------------ avisos no chão
func _aviso(nome: String, malha: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nome
	m.mesh = malha
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _mostrar_faixa() -> void:
	if _faixa == null:
		_faixa = _aviso("Faixa", BoxMesh.new())
		(_faixa.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_circulo = _aviso("Circulo", _malha_anel(LANCE_RAIO))
	var comp := _origem.distance_to(_fim_lance)
	(_faixa.mesh as BoxMesh).size = Vector3(LANCE_LARGO * 2.0, 0.02, comp)
	var meio := (_origem + _fim_lance) * 0.5
	_faixa.global_transform = Transform3D(Basis.looking_at(_dir), Vector3(meio.x, z.global_position.y + 0.05, meio.z))
	_faixa.visible = true
	_circulo.global_position = Vector3(_fim_lance.x, z.global_position.y + 0.07, _fim_lance.z)
	_circulo.visible = true


func _cor_faixa(c: Color) -> void:
	(_faixa.material_override as StandardMaterial3D).albedo_color = Color(c, 0.4)
	(_circulo.material_override as StandardMaterial3D).albedo_color = c


func _malha_anel(raio: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = raio - 0.1
	m.outer_radius = raio
	m.rings = 40
	m.ring_segments = 4
	return m


func _mostrar_anel(c: Color) -> void:
	if _anel == null:
		_anel = _aviso("Anel", _malha_anel(VARRE_RAIO))
	_anel.visible = true
	_anel.global_position = z.global_position + Vector3.UP * 0.06
	(_anel.material_override as StandardMaterial3D).albedo_color = c


# ------------------------------------------------------------------ onde o fone está em cada golpe
func _ponta_do_golpe() -> void:
	_ponta = Vector3.INF
	var c := z.global_position
	match fase:
		Fase.GIRO:
			# laço em cima da cabeça, cada vez mais rápido
			var f := clampf(t / T_GIRO, 0.0, 1.0)
			var a := z.global_rotation.y + t * lerpf(6.0, 15.0, f)
			var alvo := c + Vector3(sin(a) * 0.8, 2.05, cos(a) * 0.8)
			_ponta = _p[NOS - 1].lerp(alvo, smoothstep(0.0, 0.25, t))
		Fase.LANCE:
			if t < T_TRAVA:
				# armado atrás do ombro, apontado para a faixa
				var atras := c - _dir * 0.55 + Vector3.UP * 1.75 + z.global_basis.x * -0.35
				_ponta = _p[NOS - 1].lerp(atras, 0.35)
			else:
				_ponta = _origem + _dir * minf(_voo(), _origem.distance_to(_fim_lance))
		Fase.PUXA:
			if is_instance_valid(_presa):
				_ponta = _presa.global_position + Vector3.UP * 1.05 - _dir * 0.35
		Fase.CRAVADO:
			# cai de onde bateu e fica no chão; ele puxa o fio aos trancos
			var chao := c.y + 0.16
			var y := maxf(_fim_lance.y - 0.5 * GRAVIDADE * t * t, chao)
			_ponta = Vector3(_fim_lance.x, y, _fim_lance.z)
			if y <= chao:
				_ponta -= _dir * 0.1 * absf(sin(t * 13.0))
		Fase.VOLTA:
			var f := clampf(t / T_VOLTA, 0.0, 1.0)
			var fim := c + Vector3.UP * 1.5 + _dir * 0.35 if _na_cara else c + Vector3.UP * 0.6 - z.global_basis.x * 0.5
			_ponta = _origem.lerp(fim, f * f)
		Fase.VARRE_AVISO:
			var a := z.global_rotation.y + _lado()
			var alvo := c + Vector3(-sin(a) * 1.0, 0.2, -cos(a) * 1.0)
			_ponta = _p[NOS - 1].lerp(alvo, 0.2)
		Fase.VARRE:
			var a := _giro_de + _lado() + _ang
			var r := lerpf(1.0, VARRE_RAIO - 0.3, smoothstep(0.0, 0.12, t))
			_ponta = c + Vector3(-sin(a) * r, 0.2, -cos(a) * r)


# ------------------------------------------------------------------ braço, fio e ossos
## A manga acompanha: caída e balançando andando, para cima no laço, para a frente no lançamento.
func _braco() -> void:
	if z.rastejando:
		return
	var ang := Vector3(-0.85 + sin(z._fase) * 0.3 * clampf(z._vel_atual, 0.0, 1.0) - z._flinch * 0.5, 0.45, 0.0)
	match fase:
		Fase.GIRO:
			ang = Vector3(1.35, 0.2 + sin(t * 14.0) * 0.2, 0.0)
		Fase.LANCE:
			ang = Vector3(1.2, 0.2, 0.0) if t < T_TRAVA else Vector3(0.15, -0.2, 0.0)
		Fase.PUXA, Fase.CRAVADO:
			ang = Vector3(0.05 + sin(t * 13.0) * 0.18, -0.15, 0.0)
		Fase.VARRE_AVISO, Fase.VARRE:
			ang = Vector3(-0.35, 1.3, 0.0)
	var de := z._esq.get_bone_pose_rotation(ModeloZumbi.Osso.BRACO_E)
	if _braco_de.is_finite():
		de = _braco_de
	_braco_de = de.slerp(Quaternion.from_euler(ang), 0.3)
	z._esq.set_bone_pose_rotation(ModeloZumbi.Osso.BRACO_E, _braco_de)


var _braco_de := Quaternion(INF, 0, 0, 0)


## O punho da manga no mundo (onde o fio começa).
func _punho() -> Transform3D:
	var b := z._esq.global_transform * z._esq.get_bone_global_pose(ModeloZumbi.Osso.BRACO_E)
	return b * Transform3D(Basis(), -ModeloZumbi.junta_braco_ramal()) * _punho_rest


func _soltar_no_lugar() -> void:
	var p := _punho()
	_p.resize(NOS)
	for k in NOS:
		_p[k] = p.origin + Vector3.DOWN * _seg * k
	_antes = _p.duplicate()
	_base_fone = p.basis.orthonormalized()


func _chao() -> float:
	return z.global_position.y + minf(z._visual.position.y, 0.0)


func _mover_fio(delta: float) -> void:
	var punho := _punho().origin
	if punho.distance_to(_p[0]) > 1.5:
		_soltar_no_lugar()  # teletransporte (nasceu de novo em outro lugar)
	_resto = minf(_resto + delta, PASSO * 4.0)
	var n := int(_resto / PASSO)
	_resto -= n * PASSO
	var fim := NOS - 1
	var solto := not _ponta.is_finite()
	for passo in n:
		for k in range(1, NOS):
			var v := (_p[k] - _antes[k]) * 0.985
			_antes[k] = _p[k]
			_p[k] += v.limit_length(0.5) + Vector3.DOWN * GRAVIDADE * PASSO * PASSO
		_p[0] = punho
		if not solto:
			_p[fim] = _ponta
		# o fio estica o quanto precisar, com uma barriga pequena
		var seg := maxf(_seg, punho.distance_to(_ponta) / fim * 1.04) if not solto else _seg
		for volta in 4:
			for k in fim:
				var d := _p[k + 1] - _p[k]
				var c := d.length()
				if c < 0.0001:
					continue
				var corr := d * ((c - seg) / c) * 0.9
				# o fone pesa: quem cede é o fio
				var a := 0.0 if k == 0 else (0.5 if k + 1 < fim or solto else 1.0)
				if solto and k + 1 == fim:
					a = 0.8 if k > 0 else 0.0
				_p[k] += corr * a
				_p[k + 1] -= corr * (1.0 - a)
			_p[0] = punho
			if not solto:
				_p[fim] = _ponta
		_encostar(solto)
	if n == 0:
		_p[0] = punho
		if not solto:
			_p[fim] = _ponta


## Não entra no chão nem nas pernas.
func _encostar(solto: bool) -> void:
	var chao := _chao()
	var eixo := z.global_position
	for k in range(1, NOS):
		var fone := k == NOS - 1
		if fone and not solto:
			continue
		var baixo := chao + (0.2 if fone else 0.06)
		if _p[k].y < baixo:
			_p[k].y = baixo
			_antes[k] = _antes[k].lerp(_p[k], 0.4)
		if z.morto or z.rastejando or fase == Fase.VARRE:
			continue
		var fora := Vector2(_p[k].x - eixo.x, _p[k].z - eixo.z)
		var raio := 0.42 if fone else 0.3
		if _p[k].y < eixo.y + 1.0 and fora.length() < raio and fora.length() > 0.001:
			fora = fora.normalized() * raio
			_p[k].x = eixo.x + fora.x
			_p[k].z = eixo.z + fora.y


## Passa a corda para os ossos do fio (a malha é a mesma do corpo).
func _por_ossos(delta: float) -> void:
	var esq := z._esq
	var inv := esq.global_transform.affine_inverse()
	var volta := _punho_rest.basis.inverse()
	var cima := _punho().basis.y.normalized()
	var base := Basis()
	for k in NOS:
		var tang := _p[mini(k + 1, NOS - 1)] - _p[maxi(k - 1, 0)]
		if tang.length_squared() < 1e-8:
			tang = Vector3.DOWN
		tang = tang.normalized()
		if absf(tang.dot(cima)) > 0.98:
			cima = base.z if k > 0 else z.global_basis.z
		base = Basis.looking_at(tang, cima)
		cima = base.y
		_por_osso(esq, ModeloZumbi.OSSO_FIO + k, inv, base * volta, _p[k])
	# o fone: pendurado meio torto; voando, deitado e de frente
	var quer := base * Basis(Vector3.RIGHT, 0.55)
	var rapido := 10.0
	if fase == Fase.LANCE or fase == Fase.PUXA:
		quer = Basis.looking_at(_dir, _dir.cross(Vector3.UP) + Vector3.UP * 0.25)
		rapido = 25.0
	elif fase == Fase.CRAVADO:
		quer = Basis.looking_at(Vector3.DOWN, _dir.cross(Vector3.UP) + _dir * 0.4)
	_base_fone = Basis(_base_fone.get_rotation_quaternion().slerp(quer.orthonormalized().get_rotation_quaternion(), 1.0 - exp(-rapido * delta)))
	var fim := _p[NOS - 1]
	_por_osso(esq, ModeloZumbi.OSSO_FIO + NOS, inv, _base_fone * volta, fim)
	if not _corpo_fone:
		return
	_corpo_fone.global_transform = Transform3D(_base_fone, fim + _base_fone * Vector3(0, 0, -0.18))
	var reta := fim - _p[0]
	if reta.length() > 0.05:
		var barriga := 0.0
		for k in range(1, NOS - 1):
			barriga = maxf(barriga, _p[k].distance_to(_p[0] + (_p[k] - _p[0]).project(reta)))
		_forma_fio.size = Vector3(0.24 + barriga * 2.0, 0.24 + barriga * 2.0, reta.length())
		var ref := Vector3.UP if absf(reta.normalized().y) < 0.95 else Vector3.RIGHT
		_corpo_fio.global_transform = Transform3D(Basis.looking_at(reta, ref), (_p[0] + fim) * 0.5)


func _por_osso(esq: Skeleton3D, o: int, inv: Transform3D, giro: Basis, onde: Vector3) -> void:
	esq.set_bone_pose_position(o, inv * onde)
	esq.set_bone_pose_rotation(o, (inv.basis * giro).get_rotation_quaternion())
