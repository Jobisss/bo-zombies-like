class_name Chefes
extends Node
## Os dois chefes do térreo (etapa 4). Cada um é uma criatura da Horda (Zumbi) com este nó por
## filho, que troca o visual e dá o golpe especial:
##   - Encarregado (43, Galpão): Pesado maior, colete laranja refletivo, ombreiras e crachá. Faz a
##     investida: bate o pé (aviso), corre muito rápido na direção do jogador e fica tonto.
##   - Nó Fantasma (44, Arena): a Pong corrompida. Monitor CRT com rosto + 3 servidores + cabos,
##     flutuando em cima do pedestal (não anda). Aqui ficam o modelo e o rosto; a luta em 3 fases
##     está em luta_no_fantasma.gd. Vencido, mostra o rosto da Pong e some num brilho.
## Custo: Encarregado +3 desenhos; Nó Fantasma ~4 (malha única com cores no vértice + tela + anel).

const LARANJA := Color("#F28C28")
const REFLETIVO := Color("#E8EEF2")
const AMEIXA := Color("#6E4A6B")
const GRAFITE := Color("#423749")
const LILAS := Color("#B9A0D6")
const CIANO := Color("#7FE8E0")
const VERMELHO := Color("#FF5A6A")

## Encarregado: luta de toureiro em 3 fases (fase 1 > 66% da vida > fase 2 > 33% > fase 3).
## Investida em linha reta: se bater em parede/pilha fica PRESO (dano x2). Bolsa nas costas: x2.
## Fase 2: apito (ajudantes de colete, soltam munição), paletes caindo do alto, agarrão (QTE).
## Fase 3: 3 investidas seguidas + pisão (pule) e fica CANSADO (x2); com a vida no fim ajoelha
## e vem a cena final em 1ª pessoa (CenaEncarregado). Errou: levanta com 20% e continua.
## Cada golpe tem a sua pose (PosesEncarregado).
const ESCALA_ENCARREGADO := 1.18
const INVESTIDA_ESPERA := [4.5, 4.0, 3.2]
const INVESTIDA_AVISO := 0.75
const INVESTIDA_AVISO_SEGUIDA := 0.45
const INVESTIDA_VEL := 11.0
const INVESTIDA_MAX := 1.5
const INVESTIDA_DANO := 30.0
const TONTO := 1.4
const PRESO := 3.0
const CANSADO := 2.5
const RUGIDO := 2.0
const LIMIARES := [0.66, 0.33]
const AGARRAO_VEZES := 9
const AGARRAO_TEMPO := 2.4
const AGARRAO_DANO := 40.0
## No agarrão os dois ficam cara a cara a esta distância.
const AGARRAO_DIST := 1.15
const FINAL_VOLTA := 0.2
const PALETE_ESPERA := [6.0, 4.2]
const PALETE_AVISO := 1.0
const PALETE_DANO := 40.0
const PALETE_ALTURA := 7.0
const PALETES_MAX := 6
const AJUDANTES := 3
const AJUDANTE_ESPERA := 15.0
const PISAO_AVISO := 0.6
const PISAO_RAIO := 8.0
const PISAO_TEMPO := 0.9
const PISAO_DANO := 25.0
## Onde os ajudantes entram (cantos do Galpão; vão para a navmesh mais perto).
const PONTOS_AJUDANTE := [Vector3(41.5, 0, 20), Vector3(62.5, 0, 22), Vector3(52, 0, 14), Vector3(50, 0, 30)]
const ZONA_ENCARREGADO := "Galpão"

## Nó Fantasma
const ALTURA_FLUTUA := 0.18
const ESCALA_NO := 1.35

var qual := ""
var z: Zumbi
var horda: Horda
## estado do golpe: "", "aviso", "golpe", "tonto"
var golpe := ""
var t_golpe := 0.0
var pulsos := 0  # quantos pulsos já saíram (para os testes)

var _espera := 3.0
var _visual: Node3D
var _tela: MeshInstance3D
var _rosto := ""
var _rosto_base := "bravo"
var _t_rosto := 0.0
var _anel: MeshInstance3D
var _anel_mat: StandardMaterial3D
var _acertou := false
var _folga_pisao := -INF
var _t := 0.0
var _vida_antes := 0.0
var _dir := Vector3.ZERO
var _fim := false

## Luta: o chefe espera parado (acordado = false) até o jogador entrar na zona dele.
var acordado := true
var missao: Node
var qte: Qte
var fase_luta := 1
var agarroes := 0  # para os testes
var finais := 0
var paletes_soltos := 0
var _seguidas := 0
var _acertos_jogador := 0
var _ritmo_base := 1.0
var _apitando := false
var cena: CenaEncarregado
var _ajudantes: Array[Zumbi] = []
var _caindo: Array[Dictionary] = []
var _t_palete := 2.0
var _t_ajudante := 0.0
var _rotulo_x2: Label3D
## Golpes do Nó Fantasma (só no chefe "no_fantasma").
var luta: LutaNoFantasma
var _nav_pendente := false
var _giro_travado := INF

static var _faces := {}


static func vestir(criatura: Zumbi, nome: String, h: Horda) -> Chefes:
	var c := Chefes.new()
	c.name = "Chefe"
	c.qual = nome
	c.z = criatura
	c.horda = h
	criatura.add_child(c)
	return c


func _ready() -> void:
	_vida_antes = z.vida
	match qual:
		"encarregado":
			_vestir_encarregado()
		"ajudante":
			_vestir_encarregado(false)
		"no_fantasma":
			_montar_no_fantasma()
		"copia_no":
			_montar_no_fantasma(false)
			z.fixo = true
			surgir()


func _process(delta: float) -> void:
	if not is_instance_valid(z):
		return
	_t += delta
	if z.morto:
		if not _fim:
			_fim = true
			_acabar()
		_atualizar_caindo(delta)  # palete que estava no ar termina de cair
		return
	match qual:
		"encarregado":
			_encarregado(delta)
		"no_fantasma":
			_flutuar(delta)
			if acordado:
				luta.atualizar(delta)
		"copia_no":
			_flutuar(delta)
			_tremer_copia()
	_vida_antes = z.vida


func _som(nome: String) -> void:
	var s := SonsCenas.de(self)
	if s:
		s.tocar(nome)


func _jogador() -> Node3D:
	return z.alvo if is_instance_valid(z.alvo) else null


# ------------------------------------------------------------------ Encarregado
func _vestir_encarregado(chefe := true) -> void:
	var v: Node3D = z.get_node("Visual")
	if chefe:
		z.inteiro = true  # nunca perde membro: as poses e a cena final precisam do corpo todo
		z.poses = PosesEncarregado.new(z)
		v.scale = Vector3.ONE * ESCALA_ENCARREGADO
		_rotulo_x2 = Label3D.new()
		_rotulo_x2.text = "x2"
		_rotulo_x2.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_rotulo_x2.no_depth_test = true
		_rotulo_x2.font_size = 64
		_rotulo_x2.outline_size = 14
		_rotulo_x2.pixel_size = 0.004
		_rotulo_x2.modulate = Color("#F27BAE")
		_rotulo_x2.outline_modulate = Color("#211C2B")
		_rotulo_x2.position = Vector3.UP * 3.0
		_rotulo_x2.visible = false
		z.add_child(_rotulo_x2)
	var tronco := ModeloZumbi.caixa_osso(z.tipo, ModeloZumbi.Osso.TRONCO)
	if tronco.size == Vector3.ZERO:
		tronco = AABB(Vector3(-0.3, 0.0, -0.2), Vector3(0.6, 0.6, 0.4))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# colete: frente e costas laranja, faixas refletivas, alças
	var c := tronco.get_center()
	var s := tronco.size * Vector3(1.08, 0.72, 1.12)
	var y0 := tronco.position.y + tronco.size.y * 0.22
	var cv := Vector3(c.x, y0 + s.y * 0.5, c.z)
	_caixa(st, cv + Vector3(0, 0, -s.z * 0.5), Vector3(s.x, s.y, 0.04), LARANJA)
	_caixa(st, cv + Vector3(0, 0, s.z * 0.5), Vector3(s.x, s.y, 0.04), LARANJA)
	_caixa(st, cv + Vector3(-s.x * 0.5, 0, 0), Vector3(0.04, s.y, s.z), LARANJA.darkened(0.1))
	_caixa(st, cv + Vector3(s.x * 0.5, 0, 0), Vector3(0.04, s.y, s.z), LARANJA.darkened(0.1))
	for fy in [-0.22, 0.12]:
		for fz in [-1.0, 1.0]:
			_caixa(st, cv + Vector3(0, s.y * fy, fz * (s.z * 0.5 + 0.022)), Vector3(s.x * 1.01, s.y * 0.1, 0.012), REFLETIVO)
	# crachá no peito (frente = -Z)
	_caixa(st, cv + Vector3(s.x * 0.22, s.y * 0.3, -s.z * 0.5 - 0.035), Vector3(0.1, 0.13, 0.015), Color("#F6EBDD"))
	_caixa(st, cv + Vector3(s.x * 0.22, s.y * 0.36, -s.z * 0.5 - 0.045), Vector3(0.07, 0.03, 0.006), Color("#3F6390"))
	_caixa(st, cv + Vector3(s.x * 0.22, s.y * 0.48, -s.z * 0.5 - 0.03), Vector3(0.012, 0.12, 0.01), LILAS)
	if chefe:
		# bolsa de ferramentas nas costas (+Z): o ponto fraco (tiro pelas costas vale x2)
		var b := cv + Vector3(0, -s.y * 0.05, s.z * 0.5 + 0.13)
		_caixa(st, b, Vector3(s.x * 0.62, s.y * 0.55, 0.2), Color("#5B6B7A"))
		_caixa(st, b + Vector3(0, s.y * 0.3, 0), Vector3(s.x * 0.5, 0.05, 0.16), Color("#3B4752"))
		_caixa(st, b + Vector3(0, -s.y * 0.05, 0.105), Vector3(s.x * 0.5, s.y * 0.14, 0.012), Color("#F7D154"))
		_caixa(st, b + Vector3(-s.x * 0.18, s.y * 0.36, 0), Vector3(0.03, 0.14, 0.03), Color("#C9CFD6"))
		_caixa(st, b + Vector3(s.x * 0.15, s.y * 0.38, 0.02), Vector3(0.05, 0.1, 0.05), Color("#D9534F"))
	z._anexo(ModeloZumbi.Osso.TRONCO).add_child(_malha(st, "Colete"))
	# ombreiras (no começo de cada braço) com rebite
	for osso in [ModeloZumbi.Osso.BRACO_E, ModeloZumbi.Osso.BRACO_D]:
		var b := ModeloZumbi.caixa_osso(z.tipo, osso)
		var lado := b.size.x if b.size != Vector3.ZERO else 0.2
		var so := SurfaceTool.new()
		so.begin(Mesh.PRIMITIVE_TRIANGLES)
		_caixa(so, Vector3(0, 0.05, 0), Vector3(lado * 1.5, 0.1, lado * 1.4), GRAFITE)
		_caixa(so, Vector3(0, 0.1, 0), Vector3(lado * 1.2, 0.06, lado * 1.1), LARANJA)
		_caixa(so, Vector3(0, 0.15, 0), Vector3(0.04, 0.03, 0.04), REFLETIVO)
		z._anexo(osso).add_child(_malha(so, "Ombreira"))


## O jogador entrou na zona: começa a luta.
func acordar() -> void:
	acordado = true
	if qual == "encarregado":
		z.fixo = false
		z.ritmo = 1.0
	_espera = 2.0
	_t_palete = 3.0
	if qual == "encarregado":
		_som("pisada")


## Vida (0..1) em que a fase atual começa: ao cair na luta, o chefe volta com ela.
func inicio_da_fase() -> float:
	match qual:
		"encarregado":
			return 1.0 if fase_luta <= 1 else float(LIMIARES[fase_luta - 2])
		"no_fantasma":
			return 1.0 if fase_luta <= 1 else float(LIMIARES[fase_luta - 2])
	return 1.0


## Volta numa fase já começada (sem rugido nem ajudantes de novo).
func comecar_na_fase(f: int) -> void:
	fase_luta = f
	if qual == "encarregado" and f >= 3:
		_entrar_fase3()
	if qual == "no_fantasma":
		luta.preparar_fase(f)


func _fase_pela_vida() -> int:
	var r := z.vida / maxf(z.vida_max, 1.0)
	if r > LIMIARES[0]:
		return 1
	return 2 if r > LIMIARES[1] else 3


func _encarregado(delta: float) -> void:
	_atualizar_caindo(delta)
	_vigiar_ajudantes()
	if not acordado:
		return
	var j := _jogador()
	if j == null:
		return
	_atualizar_pose()
	var plano := Vector3(j.global_position.x - z.global_position.x, 0, j.global_position.z - z.global_position.z)
	var dist := plano.length()
	_atualizar_x2(j)
	# preso/tonto/cansado/ajoelhado não gira para o jogador: dá para dar a volta e acertar a bolsa
	if golpe in ["preso", "tonto", "cansado", "final"]:
		if _giro_travado == INF:
			_giro_travado = z.rotation.y
		z.rotation.y = _giro_travado
	else:
		_giro_travado = INF
	if not golpe in ["rugido", "final", "agarrao"]:
		var f := _fase_pela_vida()
		if f > fase_luta:
			_mudar_fase(f)
			return
		if fase_luta >= 3 and z.vida <= z.vida_minima + 0.5:
			_comecar_final()
			return
	if fase_luta >= 2 and not golpe in ["final", "agarrao", "rugido"]:
		_paletes(delta, j)
		_t_ajudante -= delta
		if _t_ajudante <= 0.0:
			_t_ajudante = AJUDANTE_ESPERA
			_chamar_ajudantes()
	match golpe:
		"":
			z.ritmo = _ritmo_base
			_espera -= delta
			if _espera <= 0.0 and dist > 3.0 and dist < 18.0 and absf(j.global_position.y - z.global_position.y) < 1.3:
				_preparar_investida(INVESTIDA_AVISO)
		"aviso":
			# raspa o pé no chão e abaixa o ombro
			t_golpe -= delta
			if dist > 0.5:
				_dir = plano / dist
				z.rotation.y = lerp_angle(z.rotation.y, atan2(-_dir.x, -_dir.z), 1.0 - exp(-10.0 * delta))
			if t_golpe <= 0.0:
				golpe = "golpe"
				t_golpe = 0.0
				_acertou = false
				z.vel_forcada = _dir * INVESTIDA_VEL
		"golpe":
			t_golpe += delta
			z.vel_forcada = _dir * INVESTIDA_VEL
			if not _acertou and dist < 1.6 and absf(j.global_position.y - z.global_position.y) < 1.3:
				_acertou = true
				_acertos_jogador += 1
				# na fase 2 em diante, uma investida sim, outra não, ele agarra (QTE)
				if fase_luta >= 2 and _acertos_jogador % 2 == 0 and qte != null and j is Jogador:
					_comecar_agarrao(j as Jogador)
					return
				horda.ferir_jogador(INVESTIDA_DANO, z)
				_fim_investida(false)
				return
			if t_golpe > 0.2 and z._vel_atual < INVESTIDA_VEL * 0.3:
				_fim_investida(true)  # bateu em parede, pilar ou pilha
			elif t_golpe > INVESTIDA_MAX:
				_fim_investida(false)
		"preso", "tonto", "cansado", "rugido":
			z.ritmo = 0.0
			t_golpe -= delta
			if t_golpe <= 0.0:
				golpe = ""
				_espera = INVESTIDA_ESPERA[fase_luta - 1]
				z.ritmo = _ritmo_base
				_apitando = false
		"pisao_aviso":
			t_golpe -= delta
			_mostrar_anel(z.global_position, 1.2, VERMELHO if fmod(_t, 0.2) < 0.1 else Color("#FFD0D4"))
			if t_golpe <= 0.0:
				golpe = "pisao"
				_folga_pisao = -INF
				t_golpe = 0.0
				_acertou = false
				_som("pisada")
		"pisao":
			t_golpe += delta
			var r := lerpf(1.2, PISAO_RAIO, clampf(t_golpe / PISAO_TEMPO, 0.0, 1.0))
			_mostrar_anel(z.global_position, r, VERMELHO)
			var dj := Vector2(j.global_position.x - z.global_position.x, j.global_position.z - z.global_position.z).length()
			# só conta no instante em que o anel cruza o jogador: o pulo salva em qualquer distância
			var folga := r - dj
			# (quem já está colado nele, dentro do anel, não leva: ali a cabeça dele segura o pulo)
			var cruzou := is_finite(_folga_pisao) and _folga_pisao < 0.0 and folga >= 0.0
			_folga_pisao = folga
			if not _acertou and cruzou and j.global_position.y - z.global_position.y < LutaNoFantasma.ALTURA_PULO:
				_acertou = true
				horda.ferir_jogador(PISAO_DANO, z)
			if t_golpe >= PISAO_TEMPO:
				if is_instance_valid(_anel):
					_anel.visible = false
				golpe = "cansado"
				t_golpe = CANSADO


const POSE := {"aviso": "aviso", "golpe": "golpe", "corre": "golpe", "preso": "preso", "tonto": "tonto",
	"cansado": "cansado", "rugido": "rugido", "pisao_aviso": "pisao_aviso", "pisao": "pisao", "agarrao": "agarrao"}
## A pose segue o golpe (na cena final quem manda é a CenaEncarregado).
func _atualizar_pose() -> void:
	if z.poses == null or golpe == "final":
		return
	z.poses.usar("apito" if _apitando and golpe == "rugido" else String(POSE.get(golpe, "")))
	if golpe == "agarrao" and qte:
		z.poses.abertura = float(qte.feitos) / maxf(qte.vezes, 1.0)


func _preparar_investida(aviso: float) -> void:
	golpe = "aviso"
	t_golpe = aviso
	_som("pisada")
	z.ritmo = 0.0
	z.vel_forcada = Vector3.INF


func _fim_investida(bateu: bool) -> void:
	z.vel_forcada = Vector3.INF
	z.velocity = Vector3.ZERO
	if bateu:
		golpe = "preso"
		t_golpe = PRESO
		_som("pisada")
		_seguidas = 0
		return
	if fase_luta >= 3:
		_seguidas += 1
		if _seguidas < 3:
			_preparar_investida(INVESTIDA_AVISO_SEGUIDA)
			return
		_seguidas = 0
		golpe = "pisao_aviso"
		t_golpe = PISAO_AVISO
		z.ritmo = 0.0
		return
	golpe = "tonto"
	t_golpe = TONTO


func _mudar_fase(f: int) -> void:
	fase_luta = f
	z.vel_forcada = Vector3.INF
	golpe = "rugido"
	t_golpe = RUGIDO
	_seguidas = 0
	z.ritmo = 0.0
	_som("pisada")
	if f == 2:
		horda._anunciar("HORA EXTRA!")
		_apitando = true
		_chamar_ajudantes()  # o apito
		_t_ajudante = AJUDANTE_ESPERA
		_t_palete = RUGIDO + 1.0
	else:
		horda._anunciar("DEMISSÃO!")
		_entrar_fase3()


func _entrar_fase3() -> void:
	fase_luta = 3
	_ritmo_base = 1.3
	z.vida_minima = z.vida_max * 0.01
	var v: Node3D = z.get_node("Visual")
	v.scale = Vector3.ONE * ESCALA_ENCARREGADO * 1.08


## Tiro pelas costas (bolsa de ferramentas) ou com ele preso/tonto/cansado: dano x2.
func _atualizar_x2(j: Node3D) -> void:
	var x2 := golpe in ["preso", "tonto", "cansado"]
	if not x2 and golpe != "final":
		var frente := -z.global_basis.z
		var para_j := Vector3(j.global_position.x - z.global_position.x, 0, j.global_position.z - z.global_position.z).normalized()
		x2 = frente.dot(para_j) < -0.35
	z.mult_dano = 2.0 if x2 else 1.0
	if _rotulo_x2:
		_rotulo_x2.visible = golpe in ["preso", "tonto", "cansado"]


# --- agarrão (QTE: aperte E várias vezes)
func _segurar_arma(j: Jogador, sim: bool) -> void:
	var at := j.camera.get_node_or_null("Atirador") as Atirador
	if at:
		at.maos_ocupadas = sim


func _comecar_agarrao(j: Jogador) -> void:
	golpe = "agarrao"
	agarroes += 1
	z.vel_forcada = Vector3.INF
	z.velocity = Vector3.ZERO
	z.fixo = true
	z.ritmo = 0.0
	j.travado = true
	j.parar_impulsos()
	_segurar_arma(j, true)
	# cara a cara, venha ele de onde vier
	var lugar := CenaEncarregado.lugar_livre(j, z, AGARRAO_DIST)
	if lugar == Vector3.INF:
		lugar = j.global_position
	var d := (lugar - z.global_position) * Vector3(1, 0, 1)
	if d.length() > 0.05:
		z.rotation.y = atan2(-d.x, -d.z)
	j.enquadrar(z.global_position + Vector3.UP * 1.3, lugar)
	_som("pisada")
	qte.mash(KEY_E, AGARRAO_VEZES, AGARRAO_TEMPO, "AGARRÃO!")
	qte.acabou.connect(_fim_agarrao, CONNECT_ONE_SHOT)


func _fim_agarrao(ok: bool) -> void:
	var j := _jogador() as Jogador
	if j:
		j.travado = false
		_segurar_arma(j, false)
	if not is_instance_valid(z) or z.morto:
		return
	z.fixo = false
	var para_j := Vector3.FORWARD
	if j:
		para_j = Vector3(j.global_position.x - z.global_position.x, 0, j.global_position.z - z.global_position.z)
		para_j = para_j.normalized() if para_j.length() > 0.01 else Vector3.FORWARD
	if ok:
		# soltou-se e empurrou: ele cambaleia para trás e fica tonto (x2)
		z.empurrao -= para_j * 7.0
		golpe = "cansado"
		t_golpe = CANSADO
	else:
		horda._t_dano = 99.0  # o agarrão sempre machuca, mesmo logo depois de outro hit
		horda.ferir_jogador(AGARRAO_DANO, z)
		if j:
			j.dar_dash(para_j * 9.0, 0.22)  # arremessado
		golpe = "tonto"
		t_golpe = TONTO * 0.6


# --- golpe final (CenaEncarregado)
func _comecar_final() -> void:
	golpe = "final"
	finais += 1
	z.vel_forcada = Vector3.INF
	z.velocity = Vector3.ZERO
	z.fixo = true
	z.ritmo = 0.0
	if is_instance_valid(_anel):
		_anel.visible = false
	for a in _ajudantes:
		_tirar_ajudante(a)
	_ajudantes.clear()
	z._ataque = -1.0
	# os paletes que ainda eram só sombra não caem no meio da cena
	for c in _caindo.duplicate():
		if c["caixa"] == null:
			_caindo.erase(c)
			(c["aviso"] as Node).queue_free()
	var j := _jogador() as Jogador
	if qte == null or j == null:
		_fim_final(true)
		return
	cena = CenaEncarregado.comecar(self, j)


## A CenaEncarregado chama: true no tiro que acaba a luta, false quando o jogador erra.
func _fim_final(ok: bool) -> void:
	if not is_instance_valid(z) or z.morto:
		return
	if ok:
		z.vida_minima = 0.0
		z.mult_dano = 1.0
		z.levar_dano(z.vida + 1.0)
		return
	# errou: ele levanta com um pouco de vida e a fase 3 continua
	z.vida = z.vida_max * FINAL_VOLTA
	z.fixo = false
	golpe = "rugido"
	t_golpe = 1.2
	horda._anunciar("Ele levantou!")


# --- ajudantes (apito): Errantes de colete; cada um que cai devolve munição
func _chamar_ajudantes() -> void:
	var vivos := 0
	for a in _ajudantes:
		if is_instance_valid(a) and not a.morto:
			vivos += 1
	var mapa := z.get_world_3d().navigation_map
	var pontos := PONTOS_AJUDANTE.duplicate()
	pontos.shuffle()
	for p in pontos:
		if vivos >= AJUDANTES:
			break
		var pos: Vector3 = p
		if NavigationServer3D.map_get_iteration_id(mapa) > 0:
			pos = NavigationServer3D.map_get_closest_point(mapa, p)
		var a := horda.nascer(ModeloZumbi.Tipo.ERRANTE, false, pos, 0.0)
		Chefes.vestir(a, "ajudante", horda)
		_ajudantes.append(a)
		vivos += 1


func _vigiar_ajudantes() -> void:
	var ficam: Array[Zumbi] = []
	for a in _ajudantes:
		if not is_instance_valid(a):
			continue
		if a.morto:
			_dar_municao()
			continue
		ficam.append(a)
	_ajudantes = ficam


func _dar_municao() -> void:
	var main := horda.get_parent()
	var at: Variant = main.get("atirador") if main else null
	if at is Atirador:
		(at as Atirador).encher_municao()


func _tirar_ajudante(a: Variant) -> void:
	if not is_instance_valid(a) or a.morto:
		return
	horda.vivos.erase(a)
	if horda.interativos:
		horda.interativos.empurradores.erase(a)
	a.queue_free()


# --- paletes caindo do teto: sombra vermelha 1 s antes; ficam no chão como cobertura
func _paletes(delta: float, j: Node3D) -> void:
	_t_palete -= delta
	if _t_palete > 0.0:
		return
	_t_palete = PALETE_ESPERA[mini(fase_luta - 2, 1)]
	var p := lugar_do_palete(j.global_position + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)))
	if p != Vector3.INF:
		soltar_palete(p)


## Vaga livre no chão do Galpão, em p ou ali perto (INF = não tem). A altura é a do chão, nunca a do
## chefe: com ele em cima de uma pilha, o palete parava no ar.
func lugar_do_palete(p: Vector3) -> Vector3:
	p.y = (Missao.CHEFES["encarregado"]["pos"] as Vector3).y
	var forma := BoxShape3D.new()
	forma.size = Vector3(1.25, 0.8, 1.25)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.collision_mask = 1
	var j := _jogador() as CollisionObject3D
	q.exclude = [z.get_rid(), j.get_rid()] if j else [z.get_rid()]
	for k in 17:  # no lugar e depois em dois anéis em volta
		var c := p
		if k > 0:
			c += Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 8.0) * (1.4 if k <= 8 else 2.4)
		if missao and missao.progressao and missao.progressao.zona_em(c) != ZONA_ENCARREGADO:
			continue
		q.transform = Transform3D(Basis(), c + Vector3.UP * 0.55)
		if z.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return c
	return Vector3.INF


func soltar_palete(p: Vector3) -> void:
	var aviso := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 1.1
	cil.bottom_radius = 1.1
	cil.height = 0.02
	cil.radial_segments = 24
	cil.rings = 1
	aviso.mesh = cil
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(VERMELHO, 0.5)
	aviso.material_override = m
	aviso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	horda.add_child(aviso)
	aviso.global_position = p + Vector3.UP * 0.04
	_caindo.append({"aviso": aviso, "mat": m, "t": PALETE_AVISO, "pos": p, "caixa": null, "y": 0.0, "v": 0.0})
	paletes_soltos += 1


func _atualizar_caindo(delta: float) -> void:
	for c in _caindo.duplicate():
		c["t"] -= delta
		var aviso: MeshInstance3D = c["aviso"]
		if c["caixa"] == null and z.morto:
			_caindo.erase(c)  # a luta acabou antes de este cair
			aviso.queue_free()
			continue
		if c["caixa"] == null:
			(c["mat"] as StandardMaterial3D).albedo_color.a = 0.35 + 0.3 * absf(sin(_t * 14.0))
			if c["t"] <= 0.0:
				var cx := _caixa_palete()
				horda.add_child(cx)
				c["caixa"] = cx
				c["y"] = PALETE_ALTURA
				cx.global_position = (c["pos"] as Vector3) + Vector3.UP * PALETE_ALTURA
			continue
		c["v"] += 30.0 * delta
		c["y"] = maxf(float(c["y"]) - float(c["v"]) * delta, 0.0)
		var cx2: Node3D = c["caixa"]
		cx2.global_position = (c["pos"] as Vector3) + Vector3.UP * float(c["y"])
		if c["y"] <= 0.0:
			_caindo.erase(c)
			aviso.queue_free()
			_palete_caiu(cx2, c["pos"])


func _palete_caiu(cx: Node3D, p: Vector3) -> void:
	_som("pisada")
	for b in cx.find_children("*", "CollisionShape3D", true, false):
		(b as CollisionShape3D).set_deferred("disabled", false)
	var j := _jogador()
	if j and not z.morto and not golpe in ["final", "agarrao"]:
		var d := Vector2(j.global_position.x - p.x, j.global_position.z - p.z)
		if d.length() < 1.3 and j.global_position.y - p.y < 1.2:
			horda.ferir_jogador(PALETE_DANO, z)
			# tira o jogador de baixo da caixa
			var fora := d.normalized() if d.length() > 0.05 else Vector2(1, 0)
			j.global_position = Vector3(p.x + fora.x * 1.35, j.global_position.y, p.z + fora.y * 1.35)
	# caiu no Encarregado: fica preso (x2)
	var dz := Vector2(z.global_position.x - p.x, z.global_position.z - p.z).length()
	if dz < 1.6 and not z.morto and not golpe in ["final", "agarrao"]:
		z.vel_forcada = Vector3.INF
		golpe = "preso"
		t_golpe = PRESO
	# no máximo PALETES_MAX no chão: a mais velha some
	var todas := get_tree().get_nodes_in_group("palete_chefe")
	if todas.size() > PALETES_MAX:
		(todas[0] as Node).queue_free()
	if not _nav_pendente and horda.has_method("_montar_nav"):
		_nav_pendente = true
		get_tree().create_timer(0.6).timeout.connect(func() -> void:
			_nav_pendente = false
			if is_instance_valid(horda):
				horda._montar_nav())


## Palete com caixa de papelão em cima (uma malha) + colisão (camada 1, desligada até cair).
func _caixa_palete() -> Node3D:
	var corpo := StaticBody3D.new()
	corpo.name = "PaleteChefe"
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	corpo.add_to_group("palete_chefe")
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.2, 1.0, 1.2)
	cs.shape = bx
	cs.position = Vector3(0, 0.5, 0)
	cs.disabled = true
	corpo.add_child(cs)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var madeira := Color("#9A6A44")
	for x in [-0.5, 0.0, 0.5]:
		_caixa(st, Vector3(x, 0.05, 0), Vector3(0.16, 0.1, 1.2), madeira.darkened(0.15))
	for zz in [-0.5, -0.17, 0.17, 0.5]:
		_caixa(st, Vector3(0, 0.13, zz), Vector3(1.2, 0.04, 0.18), madeira)
	_caixa(st, Vector3(0, 0.55, 0), Vector3(1.1, 0.8, 1.1), Color("#D9A86C"))
	_caixa(st, Vector3(0, 0.955, 0), Vector3(1.11, 0.012, 0.22), Color("#F2E3B3"))
	_caixa(st, Vector3(0, 0.6, -0.556), Vector3(0.42, 0.26, 0.01), Color("#F6EBDD"))
	_caixa(st, Vector3(0, 0.64, -0.562), Vector3(0.3, 0.05, 0.006), Color("#D9534F"))
	corpo.add_child(_malha(st, "Caixa"))
	return corpo


func _mostrar_anel(centro: Vector3, r: float, cor: Color) -> void:
	if _anel == null:
		_criar_anel()
	var t := _anel.mesh as TorusMesh
	t.inner_radius = maxf(r - 0.18, 0.1)
	t.outer_radius = r + 0.18
	_anel_mat.albedo_color = cor
	_anel.visible = true
	_anel.global_position = centro + Vector3.UP * 0.08


func _criar_anel() -> void:
	_anel = MeshInstance3D.new()
	_anel.name = "Pulso"
	var t := TorusMesh.new()
	t.rings = 48
	t.ring_segments = 4
	_anel.mesh = t
	_anel_mat = StandardMaterial3D.new()
	_anel_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_anel_mat.albedo_color = VERMELHO
	_anel.material_override = _anel_mat
	_anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_anel.visible = false
	z.add_child(_anel)
	_anel.top_level = true


## Sai de cena (morreu ou a criatura foi tirada): limpa sombras, ajudantes e o QTE.
func _exit_tree() -> void:
	for c in _caindo:
		if is_instance_valid(c["aviso"]):
			(c["aviso"] as Node).queue_free()
		if c["caixa"] != null and is_instance_valid(c["caixa"]):
			(c["caixa"] as Node).queue_free()
	_caindo.clear()
	if is_instance_valid(cena) and (z == null or not z.morto):
		cena.queue_free()  # devolve os controles
	if qte and qte.em_andamento():
		qte.cancelar()
		var j := _jogador() as Jogador
		if j:
			j.travado = false
			_segurar_arma(j, false)


# ------------------------------------------------------------------ Nó Fantasma
func _montar_no_fantasma(com_luta := true) -> void:
	z.fixo = com_luta
	(z.get_node("Visual") as Node3D).visible = false
	_visual = Node3D.new()
	_visual.name = "NoFantasma"
	_visual.scale = Vector3.ONE * ESCALA_NO
	z.add_child(_visual)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 3 servidores empilhados (de baixo para cima), com LEDs menta e frisos
	for k in 3:
		var y := 0.18 + k * 0.32
		var lar := 0.9 - k * 0.04
		_caixa(st, Vector3(0, y, 0), Vector3(lar, 0.26, 0.62), Color("#C9B8DE"))
		_caixa(st, Vector3(0, y, -0.315), Vector3(lar * 0.92, 0.18, 0.01), AMEIXA)
		_caixa(st, Vector3(0, y - 0.15, 0), Vector3(lar * 0.8, 0.04, 0.5), GRAFITE)
		for l in 3:
			_caixa(st, Vector3(0.18 + l * 0.08, y, -0.325), Vector3(0.045, 0.045, 0.01), Color("#7FE0B0"))
		_caixa(st, Vector3(-0.22, y, -0.325), Vector3(0.22, 0.03, 0.01), LILAS)
	# monitor CRT em cima: caixa funda, moldura e as abas de "brilho" em volta
	_caixa(st, Vector3(0, 1.38, 0.08), Vector3(0.86, 0.66, 0.62), Color("#B9A0D6"))
	_caixa(st, Vector3(0, 1.38, 0.42), Vector3(0.6, 0.48, 0.2), Color("#A48BC4"))
	_caixa(st, Vector3(0, 1.38, -0.24), Vector3(0.9, 0.7, 0.04), Color("#8E6FB0"))
	# cabos laranja: dois de cada lado, saindo do monitor e voltando nos servidores
	for lado in [-1.0, 1.0]:
		for k in 2:
			var y0: float = 1.25 - k * 0.42
			var y1: float = 0.5 - k * 0.3
			var pts := []
			for i in 7:
				var t := i / 6.0
				var x: float = lado * (0.45 + sin(t * PI) * 0.32)
				pts.append(Vector3(x, lerpf(y0, y1, t), 0.0))
			for i in 6:
				_tubo(st, pts[i], pts[i + 1], 0.055, Color("#F2A65A"))
	_visual.add_child(_malha(st, "Corpo"))
	# tela do rosto (textura trocável)
	_tela = MeshInstance3D.new()
	_tela.name = "Tela"
	var q := QuadMesh.new()
	q.size = Vector2(0.72, 0.54)
	_tela.mesh = q
	_tela.position = Vector3(0, 1.38, -0.265)
	_tela.rotation.y = PI  # o quadro olha para +Z; a frente da criatura é -Z
	_tela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(_tela)
	_trocar_rosto("bravo")
	# raios de "sinal" em volta da tela, como no concept
	var raios := SurfaceTool.new()
	raios.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 7:
		var a := deg_to_rad(-70.0 + k * 23.3)
		var p := Vector3(sin(a) * 0.78, 1.42 + cos(a) * 0.62, -0.1)
		_caixa(raios, p, Vector3(0.14, 0.07, 0.02), CIANO, a)
	var mr := _malha(raios, "Raios")
	mr.material_override = Catalogo.material(CIANO, true)
	_visual.add_child(mr)
	# o monitor é a cabeça: tiro ali vale o dobro (mesma camada da cabeça da criatura)
	var cab := StaticBody3D.new()
	cab.collision_layer = Zumbi.CAMADA
	cab.collision_mask = 0
	cab.set_meta("boneco", z)
	cab.set_meta("parte", "cabeca")
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.9, 0.7, 0.7)
	cs.shape = bx
	cs.position = Vector3(0, 1.38, 0.06)
	cab.add_child(cs)
	_visual.add_child(cab)
	z.add_collision_exception_with(cab)
	# corpo de servidores: tiro conta no tronco
	var srv := StaticBody3D.new()
	srv.collision_layer = Zumbi.CAMADA_ACERTO
	srv.collision_mask = 0
	srv.set_meta("boneco", z)
	srv.set_meta("parte", "tronco")
	var cs2 := CollisionShape3D.new()
	var bx2 := BoxShape3D.new()
	bx2.size = Vector3(0.95, 1.0, 0.7)
	cs2.shape = bx2
	cs2.position = Vector3(0, 0.5, 0)
	srv.add_child(cs2)
	_visual.add_child(srv)
	z.add_collision_exception_with(srv)
	if com_luta:
		luta = LutaNoFantasma.new(self)
		add_child(luta)


func _flutuar(delta: float) -> void:
	_visual.position.y = ALTURA_FLUTUA + sin(_t * 1.6) * 0.08
	_visual.rotation.y = sin(_t * 0.5) * 0.12
	var j := _jogador()
	if j:
		var d := j.global_position - z.global_position
		z.rotation.y = lerp_angle(z.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-6.0 * delta))
	# rosto: "dano" um instante quando leva tiro (sem tapar o aviso do próximo golpe)
	if z.vida < _vida_antes - 0.01 and _rosto_base == "bravo":
		_trocar_rosto("dano")
		_t_rosto = 0.25
	if _t_rosto > 0.0:
		_t_rosto -= delta
		if _t_rosto <= 0.0:
			_trocar_rosto(_rosto_base)


## Aparece num piscar (cópia nova, ou o Nó que trocou de lugar com ela): igual para os dois.
func surgir() -> void:
	var cheio := _visual.scale.y
	_visual.scale = Vector3(cheio * 0.05, cheio * 1.3, cheio * 0.05)
	_visual.create_tween().tween_property(_visual, "scale", Vector3.ONE * cheio, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## O que entrega a cópia: de tempos em tempos a imagem dela falha para os lados.
func _tremer_copia() -> void:
	var falha := fmod(_t + 0.4, 1.5) < 0.18
	_visual.position.x = sin(_t * 90.0) * 0.12 if falha else 0.0


## A cópia estoura: encolhe numa linha e some.
func _sumir_copia() -> void:
	_visual.position.x = 0.0
	_trocar_rosto("dano")
	for b in _visual.find_children("*", "StaticBody3D", true, false):
		b.queue_free()
	var tw := _visual.create_tween()
	tw.tween_property(_visual, "scale", Vector3(1.6, 0.02, 1.6), 0.16)
	tw.tween_property(_visual, "scale", Vector3(0.01, 0.02, 0.01), 0.1)
	tw.tween_callback(_visual.hide)


## Rosto que fica na tela (a luta usa para avisar o próximo golpe).
func mostrar_rosto(nome: String) -> void:
	_rosto_base = nome
	_t_rosto = 0.0
	_trocar_rosto(nome)


## Tecla E perto do chefe (golpe final do Nó Fantasma). true = usou a tecla.
func usar() -> bool:
	return luta != null and luta.usar()


## Vencido: a tela mostra o rosto da Pong, o corpo sobe, encolhe e some num brilho ciano.
func _acabar() -> void:
	if qual == "encarregado":
		for a in _ajudantes:
			_tirar_ajudante(a)
		_ajudantes.clear()
		if is_instance_valid(_anel):
			_anel.visible = false
		if _rotulo_x2:
			_rotulo_x2.visible = false
	if qual == "copia_no":
		_sumir_copia()
		return
	if qual != "no_fantasma" or _visual == null:
		return
	if luta:
		luta.acabar()
	_trocar_rosto("pong" if luta else "dano")
	var mundo := z.get_parent()
	var g := _visual.global_transform
	_visual.get_parent().remove_child(_visual)
	mundo.add_child(_visual)
	_visual.global_transform = g
	for b in _visual.find_children("*", "StaticBody3D", true, false):
		b.queue_free()
	var vis := _visual
	var tw := vis.create_tween()
	tw.tween_property(vis, "position:y", vis.position.y + 0.6, 2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(vis, "scale", Vector3(1.3, 0.02, 1.3), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(vis.queue_free)


# ------------------------------------------------------------------ rostos do CRT
func _trocar_rosto(nome: String) -> void:
	if _tela == null or _rosto == nome:
		return
	_rosto = nome
	if not _faces.has(nome):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.albedo_texture = ImageTexture.create_from_image(rosto(nome))
		_faces[nome] = m
	_tela.material_override = _faces[nome]


## Rosto pixelado da tela: "bravo" (olhos laranja de sobrancelha baixa, sorriso torto), "dano"
## (olhos de X) e "pong" (a Pong de volta: olhos lilás grandes, bochecha rosa, orelhinhas).
## "golpe_*" são os desenhos que avisam o próximo golpe: anel, cabos, raio, caixas e coração (trava).
static func rosto(nome: String) -> Image:
	var img := Image.create_empty(48, 36, false, Image.FORMAT_RGB8)
	var fundo := Color("#3B2A4A") if nome != "pong" else Color("#2E4A52")
	img.fill(fundo)
	for y in range(0, 36, 3):  # linhas do CRT
		img.fill_rect(Rect2i(0, y, 48, 1), fundo.darkened(0.25))
	var olho := Color("#FFB347")
	match nome:
		"bravo":
			for lado in [0, 1]:
				var x: int = 12 if lado == 0 else 30
				img.fill_rect(Rect2i(x, 13, 7, 6), olho)
				img.fill_rect(Rect2i(x + 2, 15, 3, 3), Color("#3B2A4A"))
				for k in 7:  # sobrancelha em V
					var dy := k if lado == 0 else 6 - k
					img.fill_rect(Rect2i(x + k, 7 + dy / 2, 1, 2), olho)
			for k in 12:  # sorriso torto
				img.fill_rect(Rect2i(18 + k, 26 + int(abs(k - 6) / 3.0) - (1 if k > 8 else 0), 1, 2), olho)
		"dano":
			var c := Color("#FF5A6A")
			for lado in [0, 1]:
				var x: int = 12 if lado == 0 else 30
				for k in 7:
					img.fill_rect(Rect2i(x + k, 11 + k, 2, 2), c)
					img.fill_rect(Rect2i(x + 6 - k, 11 + k, 2, 2), c)
			img.fill_rect(Rect2i(19, 25, 10, 4), c)
		"pong":
			var l := Color("#D8C8FF")
			for x in [9, 33]:  # orelhinhas em cima
				img.fill_rect(Rect2i(x, 1, 5, 6), Color("#F2B8C6"))
			for lado in [0, 1]:
				var x: int = 13 if lado == 0 else 28
				img.fill_rect(Rect2i(x, 11, 7, 9), l)
				img.fill_rect(Rect2i(x + 3, 13, 3, 4), Color("#2E4A52"))
				img.fill_rect(Rect2i(x + 4, 13, 1, 1), Color.WHITE)
				img.fill_rect(Rect2i(x - 2 + lado * 6, 22, 5, 2), Color("#F28FA8"))
			for k in 8:  # sorriso
				img.fill_rect(Rect2i(20 + k, 26 + (1 if k in [0, 7] else 2) - (1 if k in [0, 7] else 0), 1, 1), l)
			img.fill_rect(Rect2i(23, 23, 2, 1), Color("#F28FA8"))
		"golpe_pulso":  # anéis
			for y in 36:
				for x in 48:
					var d := Vector2(x - 23.5, (y - 17.5) * 1.5).length()
					if absf(d - 9.0) < 1.7 or absf(d - 19.0) < 1.7:
						img.set_pixel(x, y, Color("#FF5A6A"))
		"golpe_cabos":  # X de cabos com o miolo
			for k in 28:
				img.fill_rect(Rect2i(10 + k, 4 + k, 3, 2), olho)
				img.fill_rect(Rect2i(37 - k, 4 + k, 3, 2), olho)
			img.fill_rect(Rect2i(20, 14, 9, 8), Color("#FF5A6A"))
		"golpe_raio":  # raio
			var amarelo := Color("#F7D154")
			for k in 14:
				img.fill_rect(Rect2i(28 - k / 2, 3 + k, 6, 1), amarelo)
				img.fill_rect(Rect2i(26 - k / 2, 18 + k, 5, 1), amarelo)
			img.fill_rect(Rect2i(18, 16, 14, 3), amarelo)
		"golpe_pacotes":  # 3 caixas
			for x in [5, 19, 33]:
				img.fill_rect(Rect2i(x, 12, 10, 12), olho)
				img.fill_rect(Rect2i(x, 17, 10, 2), Color("#FF5A6A"))
		"golpe_apoio":  # escudo com uma cruz: vai ajudar os outros
			var lil := Color("#C79BFF")
			for y in range(5, 31):
				var meia := 13 if y < 17 else maxi(13 - (y - 17), 0)
				img.fill_rect(Rect2i(24 - meia, y, meia * 2, 1), lil)
			img.fill_rect(Rect2i(22, 9, 4, 14), Color("#3B2A4A"))
			img.fill_rect(Rect2i(17, 13, 14, 4), Color("#3B2A4A"))
		"golpe_copias":  # três telinhas iguais
			for x in [3, 18, 33]:
				img.fill_rect(Rect2i(x, 11, 12, 13), Color("#C79BFF"))
				img.fill_rect(Rect2i(x + 2, 15, 3, 3), Color("#3B2A4A"))
				img.fill_rect(Rect2i(x + 7, 15, 3, 3), Color("#3B2A4A"))
		"golpe_trava":  # coração piscando: a Pong vem aí
			for y in 36:
				for x in 48:
					var h := Vector2((x - 23.5) / 11.0, (17.0 - y) / 11.0)
					var c0 := h.x * h.x + h.y * h.y - 1.0
					if c0 * c0 * c0 - h.x * h.x * h.y * h.y * h.y < 0.0:
						img.set_pixel(x, y, Color("#F28FA8"))
	return img


# ------------------------------------------------------------------ malhas
func _malha(st: SurfaceTool, nome: String) -> MeshInstance3D:
	return malha_de(st, nome)


static func malha_de(st: SurfaceTool, nome: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Caixa com cor no vértice e uma sombra simples por face (cima claro, lados médios, baixo escuro).
static func _caixa(st: SurfaceTool, c: Vector3, t: Vector3, cor: Color, giro_z: float = 0.0) -> void:
	var h := t * 0.5
	var b := Basis(Vector3.BACK, giro_z)
	var faces := [
		[Vector3.UP, 1.0], [Vector3.DOWN, 0.62], [Vector3.RIGHT, 0.86], [Vector3.LEFT, 0.8], [Vector3.BACK, 0.92], [Vector3.FORWARD, 0.9]]
	for f in faces:
		var n: Vector3 = f[0]
		var u := Vector3(n.y, n.z, n.x)
		var v := n.cross(u)
		var cc := Color(cor.r * f[1], cor.g * f[1], cor.b * f[1])
		var q := []
		for s in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			q.append(c + b * ((n + u * s[0] + v * s[1]) * h))
		st.set_color(cc)
		for i in [0, 2, 1, 0, 3, 2]:
			st.add_vertex(q[i])


## Tubo de 4 lados entre dois pontos (cabos).
static func _tubo(st: SurfaceTool, a: Vector3, b: Vector3, grossura: float, cor: Color) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.BACK).normalized() if absf(d.z) < 0.9 else d.cross(Vector3.UP).normalized()
	var v := d.cross(u)
	var r := grossura * 0.5
	var lados := [u, v, -u, -v]
	for k in 4:
		var n1: Vector3 = lados[k]
		var n2: Vector3 = lados[(k + 1) % 4]
		var tom := 0.75 + 0.25 * maxf(((n1 + n2) * 0.5).y, 0.0) + 0.1 * float(k % 2)
		st.set_color(Color(cor.r * tom, cor.g * tom, cor.b * tom))
		for p in [a + n1 * r, b + n1 * r, b + n2 * r, a + n1 * r, b + n2 * r, a + n2 * r]:
			st.add_vertex(p)
