class_name ServicoChicote
extends Node3D
## A criatura plugada pelo Cabo de Rede Chicote muda de lado (nó "Servico" dentro dela):
##   TRABALHO  põe capacete e, por TEMPO segundos, caça as outras criaturas para quem a plugou. As
##             armas passam por ela. No fim o cabo queima e ela morre (conta como morte do jogador).
##   BRIGA     especial da tecla G: bate em qualquer criatura por perto; depois volta ao normal.
##   REVIDE    levou um golpe de quem trabalha: larga o jogador e bate de volta por alguns segundos.
## Chefes não mudam de lado, mas apanham. Andar, escalar e bater continuam no Zumbi: aqui só se
## escolhe o alvo. Rede: só o PC do dono decide; os outros recebem o começo e mostram a roupa.

enum Modo { NADA, TRABALHO, BRIGA, REVIDE, ORDEM }

## Por nível do turbo (0, 1 e 2): quantas trabalham ao mesmo tempo, por quantos segundos, e o golpe
## delas (fração da vida de uma criatura comum da onda).
const LIMITE := [1, 2, 5]
const TEMPO := [15.0, 18.0, 20.0]
const GOLPE := [0.4, 0.55, 0.8]
const TEMPO_BRIGA := 10.0
const GOLPE_BRIGA := 0.35
const TEMPO_REVIDE := 3.0
const GOLPE_REVIDE := 0.2
const GOLPE_CHEFE := 0.5
const TEMPO_ORDEM := 8.0
## Até onde procura serviço: dela, e do jogador (para não se perder pelo mapa).
const ALCANCE := 16.0
const LONGE_DO_DONO := 22.0
const VEL := 3.2
const PERTO_DO_DONO := 2.4
const ESPERA_GOLPE := 0.15
## Sem acertar o mesmo alvo por este tempo (está atrás de uma parede ou janela): tenta outro.
const DESISTE := 5.0
## Só sobraram elas na onda: acabam logo, para a onda seguinte não ficar esperando.
const SOBROU := 2.5
const VERDE := Color("#92F898")
const VERMELHO := Color("#FF5D5D")
const AMARELO := Color("#FFCD59")

static var _capacete: ArrayMesh

var z: Zumbi
var modo := Modo.NADA
var nivel := 0
var quem := 0
var resta := 0.0
## Alvo que o jogador mandou pegar (chicotada com todas as vagas cheias).
var ordem: Zumbi
var _t_ordem := 0.0
var _t_alvo := 0.0
var _t_golpe := 0.0
var _evitar := {}
var _aceita := false
var _letreiro: Label3D
var _chapeu: MeshInstance3D


# ------------------------------------------------------------------ quem pode e quantas
static func pode(alvo: Variant) -> bool:
	if not is_instance_valid(alvo) or not (alvo is Zumbi):
		return false
	var c := alvo as Zumbi
	if c.morto or c.so_visual or c._nascendo > 0.0 or c.fixo or c.rebote or c.has_node("Chefe") or c.na_equipe():
		return false
	if c.escudo or is_instance_valid(c.protetor) or (c.escudo_no and c.escudo_no.ligado()):
		return false
	return not (c.conexao and c.conexao.cara.grudado())


## Número do jogador deste PC (0 fora do multiplayer).
static func eu(horda: Horda) -> int:
	var r := horda as HordaRede
	return r.partida.rede.meu_id() if r else 0


## Criaturas trabalhando para este jogador agora.
static func equipe(horda: Horda, de: int) -> Array[Zumbi]:
	var l: Array[Zumbi] = []
	if horda:
		for c in horda.vivos:
			if is_instance_valid(c) and not c.morto and c.na_equipe() and c.servico.quem == de:
				l.append(c)
	return l


# ------------------------------------------------------------------ pedidos do jogador deste PC
static func pedir(alvo: Zumbi, p_modo: Modo, p_nivel: int) -> void:
	if alvo is ZumbiRemoto:
		(alvo as ZumbiRemoto).partida.golpe((alvo as ZumbiRemoto).id, {"servico": [p_modo, p_nivel]})
	else:
		atender(alvo, eu(alvo.horda), p_modo, p_nivel)


## Só no PC que move as criaturas: confere e põe para valer.
static func atender(alvo: Zumbi, de: int, p_modo: int, p_nivel: int) -> void:
	p_nivel = clampi(p_nivel, 0, Turbo.NIVEL_MAX)
	match p_modo:
		Modo.ORDEM:
			for c in equipe(alvo.horda, de):
				c.servico.ordem = alvo
				c.servico._t_ordem = TEMPO_ORDEM
				c.servico._t_alvo = 0.0
			return
		Modo.TRABALHO:
			if not pode(alvo) or equipe(alvo.horda, de).size() >= LIMITE[p_nivel]:
				return
		Modo.BRIGA:
			if not pode(alvo):
				return
		_:
			return
	comecar(alvo, p_modo, p_nivel, de)
	var r := alvo.horda as HordaRede
	if r:
		r.partida.mudou_de_lado(alvo.get_meta("id_rede"), p_modo, p_nivel, de)


static func comecar(alvo: Zumbi, p_modo: int, p_nivel: int, de: int, foco: Zumbi = null) -> void:
	if alvo.servico == null:
		alvo.servico = ServicoChicote.new()
		alvo.servico.name = "Servico"
		alvo.servico.z = alvo
		alvo.add_child(alvo.servico)
	alvo.servico._entrar(p_modo, p_nivel, de, foco)


func _entrar(p_modo: int, p_nivel: int, de: int, foco: Zumbi) -> void:
	if modo == Modo.TRABALHO or (modo == Modo.BRIGA and p_modo == Modo.REVIDE):
		return
	set_physics_process(true)
	modo = p_modo as Modo
	nivel = p_nivel
	quem = de
	_evitar.clear()
	_t_alvo = 0.0
	_t_golpe = 0.0
	z.grampeado = 0.0
	if z._x_grampos:
		z._x_grampos.visible = false
	z.na_janela = Vector3.INF
	z._ataque = -1.0
	match modo:
		Modo.TRABALHO:
			resta = TEMPO[nivel]
			z.vida = z.vida_max
			z.correndo = true
			if z.conexao:
				z.conexao._parar_bote()
				z.conexao.desligar(false)
			# as armas (e as explosões) do jogador não enxergam mais esta criatura
			z.remove_from_group("bonecos")
			for r in z.corpos_rids():
				PhysicsServer3D.body_set_collision_layer(r, 0)
			_vestir()
			_escrever("", VERDE)
			_tingir(VERDE, 0.42)
		Modo.BRIGA:
			resta = TEMPO_BRIGA
			_escrever("#@!%", VERMELHO)
			_tingir(VERMELHO, 0.4)
		Modo.REVIDE:
			resta = TEMPO_REVIDE
			ordem = foco
			z.alvo = foco


func trabalhando() -> bool:
	return modo == Modo.TRABALHO


## Sem ninguém para pegar: anda atrás do jogador, sem bater nele.
func seguindo() -> bool:
	return not (z.alvo is Zumbi)


## Quem trabalha só leva dano de outra criatura (ver Zumbi.levar_dano).
func aceita_golpe() -> bool:
	return _aceita or modo != Modo.TRABALHO


# ------------------------------------------------------------------ cada quadro
func _physics_process(delta: float) -> void:
	if modo == Modo.NADA or not is_instance_valid(z) or z.morto:
		if _letreiro:
			_letreiro.hide()
		set_physics_process(false)
		return
	resta -= delta
	_atualizar_letreiro()
	if z is ZumbiRemoto:
		if modo == Modo.BRIGA and resta <= 0.0:
			_acabar()  # o fim do trabalho é a morte, e essa o dono avisa
		return
	if modo == Modo.TRABALHO and z.horda.faltam <= 0 and _so_a_equipe():
		resta = minf(resta, SOBROU)
	if resta <= 0.0:
		_acabar()
		return
	_t_ordem -= delta
	_t_golpe += delta
	_t_alvo -= delta
	if not _serve(z.alvo) or _t_golpe > DESISTE:
		if _t_golpe > DESISTE and _serve(z.alvo):
			_evitar[z.alvo.get_instance_id()] = resta - DESISTE  # olha para ele de novo mais tarde
			_t_alvo = 0.0
		if _t_alvo <= 0.0 or not seguindo():
			_escolher()
	elif _t_alvo <= 0.0 and _t_ordem > 0.0 and z.alvo != ordem:
		_escolher()


func _so_a_equipe() -> bool:
	for c in z.horda.vivos:
		if is_instance_valid(c) and not c.morto and not c.na_equipe():
			return false
	return true


func _serve(alvo: Variant) -> bool:
	return is_instance_valid(alvo) and alvo is Zumbi and alvo != z and not alvo.morto and alvo._nascendo <= 0.0 \
		and not alvo.is_queued_for_deletion() and (modo == Modo.REVIDE or not alvo.na_equipe())


func _escolher() -> void:
	_t_alvo = 0.35 + randf() * 0.1
	_t_golpe = 0.0
	if modo == Modo.REVIDE:
		_acabar()  # quem ele estava revidando já era
		return
	if modo == Modo.TRABALHO and _t_ordem > 0.0 and _serve(ordem):
		z.alvo = ordem
		return
	var dono := _dono_dela()
	var melhor: Zumbi = null
	var menor := INF
	for c in z.horda.vivos:
		if not _serve(c):
			continue
		var d := z.global_position.distance_to(c.global_position)
		if d > ALCANCE or float(_evitar.get(c.get_instance_id(), INF)) < resta:
			continue
		if modo == Modo.TRABALHO and dono and dono.global_position.distance_to(c.global_position) > LONGE_DO_DONO:
			continue
		d += 4.0 * absf(z.global_position.y - c.global_position.y)
		if c.escudo or is_instance_valid(c.protetor):
			d += 30.0  # golpe à toa: só se não tiver outro
		if d < menor:
			menor = d
			melhor = c
	z.alvo = melhor if melhor or modo == Modo.BRIGA else dono


func _dono_dela() -> Node3D:
	var r := z.horda as HordaRede
	if r and quem != eu(r):
		var amigo: Variant = r.partida.remotos.get(quem)
		return amigo if is_instance_valid(amigo) else null
	return z.horda.jogador


## A patada dela acertou (Zumbi chama no meio do golpe).
func bater() -> void:
	var c := z.alvo as Zumbi
	if not _serve(c):
		return
	_t_golpe = 0.0
	var forca: float = GOLPE[nivel]
	if modo != Modo.TRABALHO:
		forca = GOLPE_BRIGA if modo == Modo.BRIGA else GOLPE_REVIDE
	if c.has_node("Chefe"):
		forca *= GOLPE_CHEFE
	var de := z.centro()
	var ponto := c.centro() + Vector3.UP * 0.15
	var at := z.horda.jogador.camera.get_node_or_null("Atirador") as Atirador
	if at:
		at._sangue(de, ponto, 1.0, false, false, c)
	if not c.has_node("Chefe"):
		c.empurrao += ((c.global_position - z.global_position) * Vector3(1, 0, 1)).normalized() * 1.5
	if c.servico:
		c.servico._aceita = true
	var matou := c.levar_dano(z.horda.vida_onda(maxi(z.horda.onda, 1)) * forca)
	if c.servico:
		c.servico._aceita = false
	if matou:
		if modo != Modo.REVIDE:
			_creditar()
	elif modo == Modo.TRABALHO and pode(c):
		comecar(c, Modo.REVIDE, 0, quem, z)


## A morte vale para quem usou o chicote.
func _creditar() -> void:
	var r := z.horda as HordaRede
	if r and quem != eu(r):
		if r.partida.remotos.has(quem):
			r.partida.dar_abate(quem)
		return
	var at := z.horda.jogador.camera.get_node_or_null("Atirador") as Atirador
	if at:
		at.abates += 1
	if z.horda.progressao:
		z.horda.progressao.dar_pontos(Progressao.PONTOS_ABATE)


func _acabar() -> void:
	var era := modo
	if era == Modo.TRABALHO:
		var at := z.horda.jogador.camera.get_node_or_null("Atirador") as Atirador
		if at:
			at._mostrar_a_todos("_fx_especial", ["palavra", z.centro() + Vector3.UP * 0.9, Vector3.ZERO, 1.0, AMARELO, "FIM DO TURNO"])
			at._tocar("latencia_piu", 0.6, -8.0)
		_creditar()
		z._morrer()
		return
	modo = Modo.NADA
	ordem = null
	_tingir(VERDE, 0.0)
	if _letreiro:
		_letreiro.hide()
	if z.horda is HordaRede:
		z.alvo = null  # a HordaRede escolhe o jogador mais perto
	else:
		z.alvo = z.horda.jogador


# ------------------------------------------------------------------ roupa
func _tingir(cor: Color, quanto: float) -> void:
	z._mat.set_shader_parameter("lado", Color(cor, quanto))


func _escrever(texto: String, cor: Color) -> void:
	if _letreiro == null:
		_letreiro = Label3D.new()
		_letreiro.font = EfeitoEspecial.fonte()
		_letreiro.font_size = 56
		_letreiro.outline_size = 18
		_letreiro.pixel_size = 0.0042
		_letreiro.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_letreiro.outline_modulate = EfeitoEspecial.TINTA
		add_child(_letreiro)
	_letreiro.text = texto
	_letreiro.modulate = cor
	_letreiro.show()


func _atualizar_letreiro() -> void:
	if _letreiro == null or modo == Modo.REVIDE:
		return
	var alto := 1.75 * z.escala() if not z.rastejando else 1.1
	_letreiro.position = Vector3(0, alto, 0)
	if modo == Modo.TRABALHO:
		var s := "%d s" % ceili(maxf(resta, 0.0))
		if _letreiro.text != s:
			_letreiro.text = s
			_letreiro.modulate = VERDE if resta > 4.0 else AMARELO
	else:
		_letreiro.position.x = sin(resta * 31.0) * 0.05


## Capacete de obra amarelo com o plugue aceso em cima da cabeça.
func _vestir() -> void:
	if _capacete == null:
		_capacete = _montar_capacete()
	_chapeu = MeshInstance3D.new()
	_chapeu.name = "Capacete"
	_chapeu.mesh = _capacete
	_chapeu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	z._anexo(ModeloZumbi.Osso.CABECA).add_child(_chapeu)
	var raio := float(ModeloZumbi.parametros(z.tipo)["cabeca"]) * z.escala()
	var cx := ModeloZumbi.caixa_osso(z.tipo, ModeloZumbi.Osso.CABECA)
	var topo := raio * 1.75
	var meio := Vector3.ZERO
	if cx.size != Vector3.ZERO:
		topo = cx.end.y
		meio = cx.get_center() * Vector3(1, 0, 1)
		raio = minf(cx.size.x, cx.size.z) * 0.5
	_chapeu.position = meio + Vector3.UP * (topo - raio * 0.62)
	_chapeu.scale = Vector3.ONE * raio * 1.02
	_chapeu.rotation.x = 0.1


## Raio 1: casco, aba, friso e a luz do plugue. Uma malha só, ~300 triângulos.
static func _montar_capacete() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const VOLTA := 16
	const ANDARES := 5
	var ponto := func(a: float, h: float) -> Vector3:
		return Vector3(sin(a) * cos(h), sin(h) * 0.86, -cos(a) * cos(h) * 1.08)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor: Color) -> void:
		var n := (c - a).cross(b - a).normalized()
		for p: Vector3 in [a, b, c, a, c, d]:
			st.set_color(cor.darkened(0.3 * clampf(0.75 - n.y, 0.0, 1.0)))
			st.set_normal(n)
			st.add_vertex(p)
	for i in VOLTA:
		var a0 := TAU * i / VOLTA
		var a1 := TAU * (i + 1) / VOLTA
		for k in ANDARES:
			var h0 := PI * 0.5 * k / ANDARES
			var h1 := PI * 0.5 * (k + 1) / ANDARES
			quad.call(ponto.call(a0, h0), ponto.call(a0, h1), ponto.call(a1, h1), ponto.call(a1, h0), AMARELO)
		# aba: maior na frente
		var f0 := 1.16 + 0.24 * maxf(cos(a0), 0.0)
		var f1 := 1.16 + 0.24 * maxf(cos(a1), 0.0)
		var p0: Vector3 = ponto.call(a0, 0.0)
		var p1: Vector3 = ponto.call(a1, 0.0)
		var b0 := p0 * f0 - Vector3.UP * 0.09
		var b1 := p1 * f1 - Vector3.UP * 0.09
		quad.call(b0, p0, p1, b1, AMARELO.darkened(0.08))
		quad.call(b1, p1 - Vector3.UP * 0.1, p0 - Vector3.UP * 0.1, b0, AMARELO.darkened(0.4))
	# friso de trás para a frente
	for k in 10:
		var h0 := PI * (0.1 + 0.8 * k / 10.0)
		var h1 := PI * (0.1 + 0.8 * (k + 1) / 10.0)
		var c0 := Vector3(0, sin(h0) * 0.96, -cos(h0) * 1.16)
		var c1 := Vector3(0, sin(h1) * 0.96, -cos(h1) * 1.16)
		var l := Vector3(0.13, 0, 0)
		var baixo := Vector3.UP * 0.14
		quad.call(c0 - l, c0 + l, c1 + l, c1 - l, Color("#FFF0CF"))
		quad.call(c0 + l, c0 + l - baixo, c1 + l - baixo, c1 + l, AMARELO.darkened(0.25))
		quad.call(c1 - l, c1 - l - baixo, c0 - l - baixo, c0 - l, AMARELO.darkened(0.25))
	# luz verde de "conectado" na testa
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.36, 0.26, 0.2)
	var m := caixa.get_mesh_arrays()
	for i: int in m[Mesh.ARRAY_INDEX]:
		st.set_color(VERDE)
		st.set_normal(m[Mesh.ARRAY_NORMAL][i])
		st.add_vertex(m[Mesh.ARRAY_VERTEX][i] + Vector3(0, 0.36, -1.08))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var malha := st.commit()
	malha.surface_set_material(0, mat)
	return malha
