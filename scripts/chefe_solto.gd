class_name ChefeSolto
extends Chefes
## Chefe no meio da horda do Multiplayer Endless, como inimigo comum: persegue, passa por porta e
## janela, morre e conta na onda. Não para a horda, não fecha arena, não tem fases nem golpe final
## (isso é da luta da história, em Chefes e LutaNoFantasma). Usa o visual do Chefes.
##   - Encarregado: investida (saia da frente; se bater na parede fica preso e leva x2) e pisão (pule
##     o anel). Tiro na bolsa das costas vale x2.
##   - Nó Fantasma: anda flutuando; pulso (pule o anel) e raio da antena (saia do círculo; dois
##     seguidos com menos de meia vida). É o apoio da horda: com companhia fica para trás, põe escudo
##     e cura os outros (EscudoNo), e se multiplica (qual "copia_no": igual a ele, mas treme de vez em
##     quando, tem pouca vida, só solta raio fraco e some quando o verdadeiro cai).
##   - Sargento Rebote (onda 25 em diante): escudo que devolve tiro, bumerangue e salto (SargentoRebote).
## Rede: quem escolhe o golpe é o PC do dono; o golpe roda igual em todos e cada PC confere só o
## próprio jogador. Assim o pulo vale na hora em que a pessoa pula, sem o atraso da conexão.
## Parede entre o golpe e o jogador protege.

const TIPO := {"encarregado": ModeloZumbi.Tipo.PESADO, "no_fantasma": ModeloZumbi.Tipo.ERRANTE, "copia_no": ModeloZumbi.Tipo.ERRANTE, "rebote": ModeloZumbi.Tipo.REBOTE}
const NOME := {"encarregado": "ENCARREGADO", "no_fantasma": "NÓ FANTASMA", "copia_no": "NÓ FANTASMA", "rebote": "SARGENTO REBOTE"}
## Vida = tanto x a criatura comum da onda (o Pesado tem 2,2; na luta da história são mais de 40).
const VIDA := {"encarregado": 9.0, "no_fantasma": 7.0, "copia_no": 0.6, "rebote": 8.0}
const VIDA_POR_JOGADOR := 0.4
## Pontos que TODOS ganham quando ele cai (quem deu o último tiro ganha também os do abate).
const PONTOS := 500
const ESPERA := {"encarregado": 5.0, "no_fantasma": 2.2, "copia_no": 4.0, "rebote": SargentoRebote.ESPERA}
const ESCALA_NO_SOLTO := 1.1  # menor que o da Arena: passa nas portas
const CORRE_MAX := 1.3
const PISAO_PERTO := 4.0
const PISAO_ATE := 6.0
const CANSADO_SOLTO := 2.0
const PULSO_AVISO := 0.7
const PULSO_DE := 1.0
const PULSO_ATE := 11.0
const PULSO_TEMPO := 1.25
const RAIO_AVISO := 0.9
const RAIO_SOME := 0.22
## Tempo parado depois do raio.
const RAIO_FIM := 0.6
const ALCANCE_RAIO := 16.0
## Apoio e cópias do Nó: aviso no rosto e segundos entre um e outro.
const APOIO_AVISO := 0.7
const APOIO_CADA := 7.0
const APOIO_QUANTOS := 4
const COPIAS_AVISO := 0.7
const COPIAS_CADA := 16.0
const COPIAS := 2
const COPIAS_NA_HORDA := 4
const COPIA_DANO := 0.5  # do raio
## Com este tanto de companhia por perto ele não chega mais perto que isto de quem está vendo.
const COMPANHIA := 2
const FICA_LONGE := 7.0
const PAREDE := 1  # camada do mapa

## Este PC é o que move as criaturas (só ele escolhe golpes).
var dono := false
var _rede: HordaRede
var _alt := 0
var _folga := -INF
var _alvo_raio := Vector3.ZERO
var _disco: MeshInstance3D
var _disco_mat: StandardMaterial3D
var _feixe: MeshInstance3D
var _tocador: AudioStreamPlayer3D
var copias: Array[Zumbi] = []
var _t_apoio := 2.5
var _t_copias := 6.0
var _t_olhar := 0.0
var _segura := false
var _raios_mais := 0


static func soltar(criatura: Zumbi, nome: String, h: HordaRede) -> ChefeSolto:
	var c := ChefeSolto.new()
	c.name = "Chefe"
	c.qual = nome
	c.z = criatura
	c.horda = h
	c._rede = h
	c.dono = h.dono
	criatura.inteiro = true
	criatura.add_child(c)
	return c


func _ready() -> void:
	_vida_antes = z.vida
	_espera = float(ESPERA[qual]) * 0.6
	if qual == "encarregado":
		_vestir_encarregado()
	elif qual == "rebote":
		z.rebote = SargentoRebote.new(self)
		add_child(z.rebote)
	else:
		_montar_no_fantasma(false)
		_visual.scale = Vector3.ONE * ESCALA_NO_SOLTO
	_tocador = AudioStreamPlayer3D.new()
	_tocador.unit_size = 5.0
	_tocador.max_distance = 35.0
	_tocador.max_polyphony = 3
	_tocador.position.y = 1.0
	z.add_child(_tocador)
	var nome := Label3D.new()
	nome.text = NOME[qual]
	nome.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nome.font = horda._fonte
	nome.font_size = 48
	nome.outline_size = 12
	nome.pixel_size = 0.0032
	nome.modulate = Color("#E8A0A8")
	nome.outline_modulate = Color("#211C2B")
	nome.position = Vector3.UP * (2.4 if qual == "encarregado" else 2.75)
	z.add_child(nome)
	if qual == "copia_no":
		surgir()
		return
	horda._anunciar("%s apareceu!" % String(NOME[qual]).capitalize())
	_som("glitch" if qual == "no_fantasma" else "pisada")


func _som(nome: String) -> void:
	var caminho := "%s/%s.ogg" % [SonsCenas.PASTA, nome]
	if _tocador == null or not ResourceLoader.exists(caminho):
		return
	_tocador.stream = load(caminho)
	_tocador.volume_db = SonsCenas.VOLUME.get(nome, -8.0)
	_tocador.play()


func _process(delta: float) -> void:
	if not is_instance_valid(z):
		return
	_t += delta
	if z.morto:
		if not _fim:
			_fim = true
			_acabar()
		return
	if z.rebote:
		z.rebote.atualizar(delta)
		return
	if qual == "encarregado":
		_atualizar_x2(horda.jogador)  # a bolsa vale para quem está atrás dele neste PC
	else:
		_flutuar(delta)
		if qual == "copia_no":
			_tremer_copia()
		# não tem braços: a patada é uma cabeçada com o monitor
		_visual.rotation.x = -0.5 * sin(clampf(z._ataque / 0.6, 0.0, 1.0) * PI) if z._ataque >= 0.0 else 0.0
	if golpe == "":
		if dono:
			_escolher(delta)
	else:
		_rodar(delta)
	_vida_antes = z.vida


# ------------------------------------------------------------------ só o dono: qual golpe e quando
func _escolher(delta: float) -> void:
	z.ritmo = 1.0
	_espera -= delta
	var j := _jogador()
	if qual == "no_fantasma" and _ajudar(delta, j):
		return
	if _espera > 0.0 or j == null or z._nascendo > 0.0 or z._ataque >= 0.0 or z._escalando >= 0.0 \
			or z.na_janela != Vector3.INF or z.grampeado > 0.0:
		return
	var d := j.global_position - z.global_position
	if absf(d.y) > 1.3 or not ve(z.centro(), j.global_position):
		return
	d.y = 0.0
	var dist := d.length()
	if qual == "encarregado":
		if dist < PISAO_PERTO:
			_mandar("pisao_aviso")
		elif dist < 14.0:
			_mandar("aviso")
	elif dist < ALCANCE_RAIO:
		_alt += 1
		if qual == "no_fantasma" and dist < PULSO_ATE - 2.0 and _alt % 2 == 1:
			_mandar("pulso_aviso")
		else:
			_raios_mais = 1 if qual == "no_fantasma" and z.vida < z.vida_max * 0.5 else 0
			_mandar("raio", _mira(j))


## Onde a pessoa vai estar: tem de mudar de direção.
func _mira(j: Node3D) -> Vector3:
	var vel := (j as CharacterBody3D).velocity * Vector3(1, 0, 1) if j is CharacterBody3D else Vector3.ZERO
	return j.global_position + vel * 0.45


## O lado de apoio do Nó: fica atrás dos outros, ajuda e se multiplica. true = começou algo agora.
func _ajudar(delta: float, j: Node3D) -> bool:
	_t_apoio -= delta
	_t_copias -= delta
	_t_olhar -= delta
	if z._nascendo > 0.0 or z._ataque >= 0.0 or z._escalando >= 0.0 or z.na_janela != Vector3.INF or z.grampeado > 0.0:
		return false
	var vendo := false
	if _t_olhar <= 0.0:  # um raio de visão a cada 0,25 s basta
		_t_olhar = 0.25
		vendo = j != null and z.global_position.distance_to(j.global_position) < ALCANCE_RAIO and ve(z.centro(), j.global_position)
		var perto := 0
		for o: Zumbi in _rede.vivos:
			if o != z and not o.has_node("Chefe") and o.global_position.distance_to(z.global_position) < EscudoNo.ALCANCE:
				perto += 1
		_segura = vendo and perto >= COMPANHIA and z.global_position.distance_to(j.global_position) < FICA_LONGE
	if _segura:
		z.ritmo = 0.0
	if _t_apoio <= 0.0:
		_t_apoio = 1.0  # ninguém para ajudar: olha de novo daqui a pouco
		if not EscudoNo.candidatos(z, false).is_empty() or not EscudoNo.candidatos(z, true).is_empty():
			_t_apoio = APOIO_CADA
			_mandar("apoio")
			return true
	if _t_copias <= 0.0 and vendo:
		_t_copias = COPIAS_CADA
		if _cabem_copias() > 0:
			_mandar("copias")
			return true
	return false


func _cabem_copias() -> int:
	copias = copias.filter(func(c: Variant) -> bool: return is_instance_valid(c) and not c.morto)
	var todas := 0
	for o: Zumbi in _rede.vivos:
		if o.has_node("Chefe") and (o.get_node("Chefe") as Chefes).qual == "copia_no":
			todas += 1
	return mini(COPIAS - copias.size(), COPIAS_NA_HORDA - todas)


## Só o dono: nascem as cópias em volta e o verdadeiro troca de lugar com uma delas.
func _multiplicar() -> void:
	var lugares: Array[Vector3] = [z.global_position]
	var mapa := z.get_world_3d().navigation_map
	var giro := randf() * TAU
	var faltam := _cabem_copias()
	for k in 12:
		if lugares.size() > faltam:
			break
		var p := z.global_position + Vector3(randf_range(2.6, 4.5), 0, 0).rotated(Vector3.UP, giro + TAU * k * 5.0 / 12.0)
		var q := NavigationServer3D.map_get_closest_point(mapa, p)
		if Vector2(q.x - p.x, q.z - p.z).length() > 0.4 or absf(q.y - z.global_position.y) > 0.5 or not ve(z.centro(), q):
			continue
		if lugares.all(func(o: Vector3) -> bool: return o.distance_to(q) > 2.0) \
				and _rede.jogadores_vivos().all(func(o: Node3D) -> bool: return o.global_position.distance_to(q) > 1.5):
			lugares.append(q)
	if lugares.size() < 2:
		_mandar("")
		return
	var meu := randi() % lugares.size()
	for k in lugares.size():
		if k != meu:
			copias.append(_rede.nascer_chefe("copia_no", lugares[k]))
	_mandar("troca", lugares[meu])


func _mandar(nome: String, v := Vector3.ZERO) -> void:
	comecar(nome, v)
	_rede.partida.golpe_chefe(z.get_meta("id_rede"), nome, v)


# ------------------------------------------------------------------ em todos os PCs
## Começa o golpe (ou a parte dele que só o dono sabe quando vem: "corre", "preso", "tonto").
func comecar(nome: String, v: Vector3) -> void:
	if not is_instance_valid(z) or z.morto:
		return
	if z.rebote:
		z.rebote.iniciar(nome, v)
		return
	_limpar()
	golpe = nome
	t_golpe = 0.0
	_acertou = false
	_folga = -INF
	z.vel_forcada = Vector3.INF
	z.ritmo = 0.0
	match nome:
		"":
			z.ritmo = 1.0
			_espera = float(ESPERA[qual])
		"corre":
			_dir = v
		"preso":
			z.velocity = Vector3.ZERO
			_som("pisada")
		"tonto":
			z.velocity = Vector3.ZERO
		"aviso", "pisao_aviso":
			_som("pisada")
		"pulso_aviso":
			mostrar_rosto("golpe_pulso")
			_som("pulso_aviso")
		"apoio", "copias":
			mostrar_rosto("golpe_" + nome)
			_som("pulso_aviso" if nome == "apoio" else "glitch")
		"troca":
			if z is ZumbiRemoto:
				(z as ZumbiRemoto).pular_para(v)
			else:
				z.reposicionar(v)
			surgir()
			_som("glitch")
			horda._anunciar("O Nó se multiplicou!")
			golpe = ""
			z.ritmo = 1.0
			_espera = 1.0
		"raio":
			mostrar_rosto("golpe_raio")
			_som("pulso_aviso")
			_alvo_raio = v
			_marcar_raio()


func _rodar(delta: float) -> void:
	t_golpe += delta
	var v: Node3D = z.get_node("Visual")
	match golpe:
		"aviso":  # bate o pé e abaixa o ombro
			v.position.x = sin(_t * 60.0) * 0.04
			v.rotation.x = lerpf(v.rotation.x, -0.25, delta * 8.0)
			if dono:
				var j := _jogador()
				if j == null:
					_mandar("")
					return
				var d := (j.global_position - z.global_position) * Vector3(1, 0, 1)
				if d.length() > 0.5:
					_dir = d.normalized()
					z.rotation.y = lerp_angle(z.rotation.y, atan2(-_dir.x, -_dir.z), 1.0 - exp(-10.0 * delta))
				if t_golpe >= INVESTIDA_AVISO:
					_mandar("corre", _dir)
		"corre":
			if dono:
				z.vel_forcada = _dir * INVESTIDA_VEL
			_ferir_perto()
			if dono:
				if t_golpe > 0.2 and z._vel_atual < INVESTIDA_VEL * 0.3:
					_mandar("preso")
				elif t_golpe > CORRE_MAX:
					_mandar("tonto")
		"preso", "tonto", "cansado":
			if dono:
				if _giro_travado == INF:
					_giro_travado = z.rotation.y
				z.rotation.y = _giro_travado  # dá para dar a volta e acertar a bolsa
			v.rotation.z = sin(_t * 7.0) * 0.12
			if t_golpe >= {"preso": PRESO, "tonto": TONTO, "cansado": CANSADO_SOLTO}[golpe]:
				comecar("", Vector3.ZERO)
		"pisao_aviso":
			v.position.y = absf(sin(_t * 18.0)) * 0.12
			_piscar_anel(1.2)
			if t_golpe >= PISAO_AVISO:
				comecar("pisao", Vector3.ZERO)
				_som("pisada")
		"pisao":
			_crescer_anel(1.2, PISAO_ATE, PISAO_TEMPO, PISAO_DANO, "cansado")
		"pulso_aviso":
			_piscar_anel(PULSO_DE)
			if t_golpe >= PULSO_AVISO:
				comecar("pulso", Vector3.ZERO)
				_som("pulso")
		"pulso":
			_crescer_anel(PULSO_DE, PULSO_ATE, PULSO_TEMPO, LutaNoFantasma.PULSO_DANO, "")
		"apoio":
			if t_golpe >= APOIO_AVISO:
				if dono:
					EscudoNo.apoiar(z, APOIO_QUANTOS, Horda.vida_onda(maxi(_rede.onda, 1)) * HordaRede.fator_vida(_rede.partida.quantos()))
				comecar("", Vector3.ZERO)
		"copias":
			if dono and t_golpe >= COPIAS_AVISO:
				_multiplicar()
			elif t_golpe > COPIAS_AVISO + 2.0:
				comecar("", Vector3.ZERO)
		"raio":
			_mover_raio()


## Tira do corpo e da tela o que o golpe anterior deixou.
func _limpar() -> void:
	var v: Node3D = z.get_node("Visual")
	if golpe in ["aviso", "corre", "preso", "tonto", "cansado", "pisao_aviso"]:
		v.position.x = 0.0
		v.position.y = 0.0
		v.rotation.x = 0.0
		v.rotation.z = 0.0
	_giro_travado = INF
	if is_instance_valid(_anel):
		_anel.visible = false
	for n: Node3D in [_disco, _feixe]:
		if is_instance_valid(n):
			n.visible = false
	if qual != "encarregado":
		mostrar_rosto("bravo")


func _piscar_anel(r: float) -> void:
	_mostrar_anel(z.global_position, r, VERMELHO if fmod(_t, 0.2) < 0.1 else Color("#FFD0D4"))


## O anel corre pelo chão e só pega no instante em que CRUZA o jogador (mesma regra das lutas).
func _crescer_anel(de: float, ate: float, tempo: float, dano: float, depois: String) -> void:
	var r := lerpf(de, ate, clampf(t_golpe / tempo, 0.0, 1.0))
	_mostrar_anel(z.global_position, r, VERMELHO)
	var j := horda.jogador
	var d := j.global_position - z.global_position
	var folga := r - Vector2(d.x, d.z).length()
	var cruzou := is_finite(_folga) and _folga < 0.0 and folga >= 0.0
	_folga = folga
	if cruzou and not _acertou and d.y < LutaNoFantasma.ALTURA_PULO and d.y > -1.3 and ve(z.centro(), j.global_position):
		_acertou = true
		_rede.levar(dano, z)
	if t_golpe >= tempo:
		comecar(depois, Vector3.ZERO)


func _ferir_perto() -> void:
	var d := horda.jogador.global_position - z.global_position
	if not _acertou and absf(d.y) < 1.3 and Vector2(d.x, d.z).length() < 1.6 and ve(z.centro(), horda.jogador.global_position):
		_acertou = true
		_rede.levar(INVESTIDA_DANO, z)


## Nenhuma parede entre "de" e a cabeça de quem está em "pe" (mesa e balcão não protegem).
func ve(de: Vector3, pe: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(de + Vector3(0, 0.6, 0), pe + Vector3(0, 1.4, 0), PAREDE, [horda.jogador.get_rid()])
	return z.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# ------------------------------------------------------------------ raio da antena
func _marcar_raio() -> void:
	if _disco == null:
		var cil := CylinderMesh.new()
		cil.top_radius = LutaNoFantasma.RAIO_LARGO
		cil.bottom_radius = LutaNoFantasma.RAIO_LARGO
		cil.height = 0.02
		cil.radial_segments = 24
		cil.rings = 1
		_disco_mat = LutaNoFantasma._material(Color(VERMELHO, 0.5))
		_disco_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_disco = _peca_raio("RaioNo", cil, _disco_mat)
		var c := CylinderMesh.new()
		c.top_radius = 0.35
		c.bottom_radius = LutaNoFantasma.RAIO_LARGO * 0.75
		c.height = 18.0
		c.radial_segments = 8
		c.rings = 1
		_feixe = _peca_raio("FeixeNo", c, LutaNoFantasma._material(CIANO))
	_disco.global_position = _alvo_raio + Vector3.UP * 0.05
	_disco.visible = true


func _peca_raio(nome: String, malha: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nome
	m.mesh = malha
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	z.add_child(m)
	m.top_level = true
	return m


func _mover_raio() -> void:
	if t_golpe < RAIO_AVISO:
		_disco_mat.albedo_color.a = 0.3 + 0.35 * absf(sin(_t * 14.0))
		return
	if not _acertou:  # aqui: "o raio já caiu"
		_acertou = true
		_som("pulso")
		_feixe.global_position = _alvo_raio + Vector3.UP * 9.0
		_feixe.visible = true
		var d := horda.jogador.global_position - _alvo_raio
		# vem de cima: pular não salva
		if Vector2(d.x, d.z).length() < LutaNoFantasma.RAIO_LARGO + 0.15 and absf(d.y) < 2.0:
			_rede.levar(LutaNoFantasma.RAIO_DANO * (COPIA_DANO if qual == "copia_no" else 1.0), z)
	var f := clampf((t_golpe - RAIO_AVISO) / RAIO_SOME, 0.0, 1.0)
	_feixe.scale = Vector3(maxf(1.0 - f, 0.01), 1.0, maxf(1.0 - f, 0.01))
	if f >= 1.0:
		_feixe.visible = false
		_disco.visible = false
	if t_golpe >= RAIO_AVISO + RAIO_SOME + 0.05 and dono and _raios_mais > 0:
		_raios_mais -= 1
		var j := _jogador()
		if j and ve(z.centro(), j.global_position):
			_mandar("raio", _mira(j))
			return
	if t_golpe >= RAIO_AVISO + RAIO_FIM:
		comecar("", Vector3.ZERO)


## Morreu: apaga os golpes, some (o Nó) e todo mundo ganha os pontos.
func _acabar() -> void:
	_limpar()
	golpe = ""
	z.vel_forcada = Vector3.INF
	super()
	for c in copias:
		if is_instance_valid(c) and not c.morto:
			c._morrer()  # sem o verdadeiro elas somem (o dono avisa os outros)
	copias.clear()
	if qual == "copia_no":
		return
	if horda.progressao and not _rede.partida.acabou:
		horda.progressao.dar_pontos(PONTOS)
		horda._anunciar("%s derrotado! +%d" % [String(NOME[qual]).capitalize(), PONTOS])
