class_name LutaNoFantasma
extends Node
## Luta do Nó Fantasma em 3 fases (proposta aprovada pelo Jobiss em 18/12; feita em 21/12, porque a
## luta antiga era só um pulso e muita vida). Filho do nó Chefes, que cuida do modelo e do rosto.
##   Fase 1 "Escudo" (100 a 66%): cada relé derruba o escudo só por JANELA segundos. O escudo volta,
##     chama ajudantes e o próximo tem de ser o OUTRO relé. Golpes: pulso (pule) e raio da antena.
##   Fase 2 "Cabos" (66 a 33%): sem escudo. 4 cabos giram no chão como ponteiros e trocam de lado no
##     meio (pule), e pacotes perseguem o jogador (atire: devolvem vida).
##   Fase 3 "Pong" (33 a 0%): tudo mais rápido, pulso duplo, 3 raios seguidos e cabos. De tempos em
##     tempos a Pong trava o Nó por TRAVA segundos (dano x2).
##   Final: com 1% da vida a Pong segura o Nó. Chegar no pedestal e apertar E (QTE) puxa ela para fora;
##     demorou ou errou, ele se solta com FINAL_VOLTA da vida.
##   23/12, pedido do Jobiss (golpes mais rápidos e largos, apoio e cópias): "apoio" cura e põe escudo
##     nos ajudantes (EscudoNo); "copias" (fases 2 e 3) tira o Nó do pedestal e põe 2 iguais a ele na
##     Arena. A falsa treme de vez em quando e, ao cair, solta um pacote; ferir o verdadeiro
##     COPIAS_DANO da vida acaba com o truque e dá uma folga.
## O monitor mostra o desenho do próximo golpe antes de cada um (previa).
## A vida não passa do fim da fase num tiro só: toda fase é jogada, mesmo com arma muito forte.
## Custo: 1 desenho para os 4 cabos, 1 por anel (até 2), 2 por raio (até 3), 1 por pacote (até 3).

const Pacote = preload("res://scripts/pacote_no.gd")

const JANELA := 12.0
const RUGIDO := 2.0
const PREVIA := [0.8, 0.65, 0.5]
## Descanso depois de cada golpe, por fase.
const DESCANSO := [1.7, 1.2, 0.75]
const GOLPES := [
	["pulso", "raio", "apoio", "pulso", "pacotes"],
	["cabos", "pacotes", "copias", "pulso", "raio", "apoio", "pacotes"],
	["pulso", "raio", "copias", "cabos", "pacotes", "apoio", "pulso", "trava"],
]
const PULSO_TEMPO := 1.7
const PULSO_RAIO := 16.0
const PULSO_DANO := 22.0
const PULSO_AVISO := 0.5  # anel piscando no pedestal antes de correr
const PULSO_SEGUNDO := 0.65  # intervalo do pulso duplo da fase 3
const CABOS := 4
const CABO_DE := 1.7
const CABO_ATE := 13.0
const CABO_AVISO := 1.3
const CABO_TEMPO := 9.0
const CABO_GIRO := [0.0, 0.5, 0.66]  # rad/s
const CABO_DANO := 18.0
const RAIO_AVISO := 0.9
const RAIO_LARGO := 2.1
const RAIO_DANO := 26.0
const RAIO_ENTRE := 0.45
const RAIOS := [2, 3, 4]
const PACOTES := [2, 3, 3]
const PACOTE_DANO := 16.0
const PACOTE_CURA := 10.0
const TRAVA := 3.0
const APOIO_QUANTOS := 4
const APOIO_ALCANCE := 40.0  # a Arena toda
const COPIAS := 2
const COPIAS_TEMPO := 9.0
const COPIAS_DANO := 0.06
const COPIAS_RAIO := 1.9  # segundos entre os raios enquanto elas estão soltas
const COPIAS_FOLGA := 2.2
## Vida da cópia = tanto x a criatura comum da onda.
const COPIA_VIDA := 0.6
const LUGARES_COPIA := [Vector3(71, 0, 22), Vector3(81, 0, 22), Vector3(71, 0, 32), Vector3(81, 0, 32), Vector3(76, 0, 20), Vector3(76, 0, 34)]
const AJUDANTES := 2
const AJUDANTES_MAX := 4
const FINAL_TEMPO := 14.0
const FINAL_DIST := 3.6
const FINAL_VEZES := 12
const FINAL_QTE := 3.0
const FINAL_VOLTA := 0.12
## Em cima do pedestal o anel e os cabos não pegam: quem fica ali leva choque e é empurrado.
const CHOQUE_DIST := 1.9
const CHOQUE_ESPERA := 1.6
const CHOQUE_DANO := 15.0
## Quem está mais alto que isso acima do chão pulou o anel ou o cabo. O golpe só conta no instante em
## que a linha CRUZA o jogador (não enquanto está perto): assim o pulo salva em qualquer distância e
## direção, até correndo junto com o anel. Medido em tests/teste_pulo_chefes.gd.
const ALTURA_PULO := 0.28
const PONTOS_AJUDANTE := [Vector3(67, 0, 15), Vector3(85.5, 0, 36), Vector3(85, 0, 14.5), Vector3(67, 0, 36)]
const VERMELHO := Color("#FF5A6A")
const ROSADO := Color("#FFD0D4")
const CIANO := Color("#7FE8E0")

var ch: Chefes
var z: Zumbi
var horda: Horda
## Golpes já soltos, por nome (para os testes).
var feitos: Dictionary = {}
var janela := 0.0  # segundos que faltam para o escudo voltar (fase 1)
var ajudantes: Array[Zumbi] = []
var pacotes: Array = []
var copias: Array[Zumbi] = []
var final_pronto := false  # a Pong está segurando: dá para apertar E

var _i := 0
var _proximo := ""
var _t := 0.0
var _chao := 0.0
var _aneis: Array[Dictionary] = []  # {"no", "mat", "t", "acertou"}  t < 0 = ainda não saiu
var _raios: Array[Dictionary] = []  # {"disco", "mat", "feixe", "t", "pos", "caiu"}
var _cabos: MeshInstance3D
var _cabos_mat: StandardMaterial3D
var _cabos_t := -1.0  # -1 = guardados
var _cabos_ang := 0.0
var _cabos_lado := 1.0
var _lado_antes: Array[float] = []  # de que lado de cada cabo o jogador estava
var _rotulo: Label3D
var _t_choque := 0.0
var _t_apoio := -1.0  # falta para o apoio valer (espera os ajudantes saírem do chão)
var _deve_copias := false  # quis se multiplicar com cabo ou anel no chão: fica para depois
var _vida_copias := 0.0
var _t_raio_copias := 0.0


func _init(chefe: Chefes) -> void:
	name = "LutaNoFantasma"
	ch = chefe
	z = chefe.z
	horda = chefe.horda


func _ready() -> void:
	z.vida_minima = z.vida_max * float(Chefes.LIMIARES[0])
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.font_size = 64
	_rotulo.outline_size = 14
	_rotulo.pixel_size = 0.007
	_rotulo.modulate = Color("#F27BAE")
	_rotulo.outline_modulate = Color("#211C2B")
	_rotulo.position = Vector3.UP * 4.4
	_rotulo.visible = false
	z.add_child(_rotulo)


## Começa a fase f sem rugido (voltou depois de cair, ou início da luta).
func preparar_fase(f: int) -> void:
	_i = 0
	z.vida_minima = z.vida_max * (float(Chefes.LIMIARES[f - 1]) if f < 3 else 0.01)


func atualizar(delta: float) -> void:
	_t += delta
	_chao = float(Missao.CHEFES["no_fantasma"]["pos"].y) - 0.44
	if horda._caido > 0.0:
		return
	_vigiar_ajudantes()
	_mover_aneis(delta)
	_mover_raios(delta)
	_mover_cabos(delta)
	_escudo(delta)
	_esperar_apoio(delta)
	if ch.golpe in ["rugido", "final", "puxando"]:
		_parado(delta)
		return
	if z.vida <= z.vida_minima + 0.5:
		if ch.fase_luta < 3:
			_mudar_fase(ch.fase_luta + 1)
		else:
			_comecar_final()
		return
	if ch.golpe == "copias":
		_luta_das_copias(delta)
		return
	_choque(delta)
	match ch.golpe:
		"":
			ch._espera -= delta
			if ch._espera <= 0.0 and z._nascendo <= 0.0:
				_proximo = _sortear()
				ch.golpe = "aviso"
				ch.t_golpe = PREVIA[ch.fase_luta - 1]
				ch.mostrar_rosto("golpe_" + _proximo)
				if _proximo != "trava":
					ch._som("pulso_aviso")
		"aviso":
			ch.t_golpe -= delta
			if ch.t_golpe <= 0.0:
				ch.golpe = ""
				ch.mostrar_rosto("bravo")
				ch._espera = DESCANSO[ch.fase_luta - 1]
				soltar_golpe(_proximo)
		"trava":
			ch.t_golpe -= delta
			_rotulo.text = "x2"
			_rotulo.position = Vector3.UP * 4.4
			_rotulo.pixel_size = 0.007
			_rotulo.modulate = Color("#F27BAE")
			_rotulo.visible = true
			if ch.t_golpe <= 0.0:
				_soltar_trava()


func _sortear() -> String:
	if _deve_copias and _chao_livre():
		_deve_copias = false
		return "copias"
	var lista: Array = GOLPES[ch.fase_luta - 1]
	for k in lista.size():
		var g: String = lista[_i % lista.size()]
		_i += 1
		if g == "cabos" and _cabos_t >= 0.0:
			continue
		if g == "copias" and not _chao_livre():
			_deve_copias = true
			continue
		return g
	return "pulso"


func soltar_golpe(nome: String) -> void:
	feitos[nome] = int(feitos.get(nome, 0)) + 1
	match nome:
		"pulso":
			_soltar_anel(PULSO_AVISO)
			if ch.fase_luta >= 3:
				_soltar_anel(PULSO_AVISO + PULSO_SEGUNDO)
		"cabos":
			_soltar_cabos()
		"raio":
			for k in RAIOS[ch.fase_luta - 1]:
				_marcar_raio(k * RAIO_ENTRE)
		"pacotes":
			for k in PACOTES[ch.fase_luta - 1]:
				_soltar_pacote(k)
		"apoio":
			_apoiar()
		"copias":
			_soltar_copias()
		"trava":
			_travar()


func _choque(delta: float) -> void:
	var j := ch._jogador()
	if j == null or ch.golpe == "trava" or _dist(j) > CHOQUE_DIST:
		_t_choque = 0.0
		return
	_t_choque += delta
	if _t_choque < CHOQUE_ESPERA:
		return
	_t_choque = 0.0
	ch._som("glitch")
	horda.ferir_jogador(CHOQUE_DANO, z)
	_empurrar(j)


func _empurrar(j: Node3D) -> void:
	if j is Jogador:
		var fora := ((j.global_position - z.global_position) * Vector3(1, 0, 1)).normalized()
		(j as Jogador).dar_dash(fora * 9.0, 0.22)


# ------------------------------------------------------------------ fases
func _mudar_fase(f: int) -> void:
	ch.fase_luta = f
	limpar_golpes()
	preparar_fase(f)
	ch.golpe = "rugido"
	ch.t_golpe = RUGIDO
	z.mult_dano = 0.0
	ch.mostrar_rosto("dano")
	ch._som("glitch")
	ch._dar_municao()
	janela = 0.0
	if ch.missao:
		ch.missao.escudo_acabou()
	if f == 2:
		horda._anunciar("CABOS SOLTOS! Pule!")
	else:
		horda._anunciar("SOBRECARGA!")
	_chamar_ajudantes()


func _parado(delta: float) -> void:
	ch.t_golpe -= delta
	match ch.golpe:
		"rugido":
			ch._visual.position.x = sin(_t * 55.0) * 0.06
			if ch.t_golpe <= 0.0:
				ch._visual.position.x = 0.0
				ch.golpe = ""
				ch._espera = 0.6
				z.mult_dano = 1.0
				ch.mostrar_rosto("bravo")
		"final":
			ch._visual.position.x = sin(_t * 40.0) * 0.03
			var perto := _perto_do_pedestal()
			_rotulo.visible = true
			_rotulo.position = Vector3.UP * (1.2 if perto else 4.4)  # de perto, na altura dos olhos
			_rotulo.pixel_size = 0.0035 if perto else 0.007
			_rotulo.modulate = Color("#F7D154")
			_rotulo.text = ("E: puxar a Pong" if perto else "Corra até a Pong!") + "\n%d" % ceili(maxf(ch.t_golpe, 0.0))
			if ch.t_golpe <= 0.0:
				_fim_final(false)


## Escudo da fase 1: aberto por JANELA segundos a cada relé.
func abrir_janela() -> void:
	janela = JANELA


func _escudo(delta: float) -> void:
	if ch.fase_luta != 1 or janela <= 0.0:
		return
	janela -= delta
	if janela <= 0.0 and ch.missao and ch.missao.escudo_voltou():
		ch._som("glitch")
		_chamar_ajudantes()


# ------------------------------------------------------------------ pulso (pule)
func _soltar_anel(atraso: float) -> void:
	var livre: Dictionary = {}
	for a in _aneis:
		if not (a["no"] as MeshInstance3D).visible and is_inf(a["t"]):
			livre = a
			break
	if livre.is_empty():
		var no := MeshInstance3D.new()
		no.name = "PulsoNo"
		var t := TorusMesh.new()
		t.rings = 48
		t.ring_segments = 4
		no.mesh = t
		no.material_override = _material(VERMELHO)
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.visible = false
		horda.add_child(no)
		livre = {"no": no}
		_aneis.append(livre)
	livre["t"] = -atraso
	livre["acertou"] = false
	livre["folga"] = -INF  # raio do anel menos a distância do jogador no quadro anterior
	if atraso <= 0.0:
		ch._som("pulso")


func _mover_aneis(delta: float) -> void:
	for a in _aneis:
		if is_inf(a["t"]):
			continue
		var antes: float = a["t"]
		a["t"] += delta
		if a["t"] < 0.0:
			if a["t"] > -PULSO_AVISO:
				_por_anel(a["no"], 1.7, VERMELHO if fmod(_t, 0.2) < 0.1 else ROSADO)
			continue
		if antes < 0.0:
			ch._som("pulso")
		var no: MeshInstance3D = a["no"]
		if a["t"] >= PULSO_TEMPO:
			a["t"] = INF
			no.visible = false
			ch.pulsos += 1
			continue
		var r := lerpf(1.7, PULSO_RAIO, float(a["t"]) / PULSO_TEMPO)
		_por_anel(no, r, VERMELHO)
		var j := ch._jogador()
		if j == null:
			continue
		var folga := r - _dist(j)
		var cruzou: bool = is_finite(a["folga"]) and a["folga"] < 0.0 and folga >= 0.0
		a["folga"] = folga
		if cruzou and not a["acertou"] and no_chao(j):
			a["acertou"] = true
			horda.ferir_jogador(PULSO_DANO, z)


func _por_anel(no: MeshInstance3D, r: float, cor: Color) -> void:
	var t := no.mesh as TorusMesh
	t.inner_radius = r - 0.18
	t.outer_radius = r + 0.18
	(no.material_override as StandardMaterial3D).albedo_color = cor
	no.visible = true
	no.global_position = Vector3(z.global_position.x, _chao + 0.1, z.global_position.z)


func no_chao(j: Node3D) -> bool:
	return j.global_position.y - _chao < ALTURA_PULO


func _dist(j: Node3D) -> float:
	return Vector2(j.global_position.x - z.global_position.x, j.global_position.z - z.global_position.z).length()


# ------------------------------------------------------------------ cabos girando (pule)
func _soltar_cabos() -> void:
	if _cabos == null:
		_cabos = MeshInstance3D.new()
		_cabos.name = "CabosNo"
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in CABOS:
			var b := Basis(Vector3.UP, TAU * k / CABOS)
			# em zigue-zague de leve, para parecer cabo e não régua
			var n := 10
			for i in n:
				var r0 := lerpf(CABO_DE, CABO_ATE, i / float(n))
				var r1 := lerpf(CABO_DE, CABO_ATE, (i + 1) / float(n))
				var l0 := 0.0 if i == 0 else (0.1 if i % 2 == 0 else -0.1)
				var l1 := 0.1 if (i + 1) % 2 == 0 else -0.1
				Chefes._tubo(st, b * Vector3(r0, 0, l0), b * Vector3(r1, 0, l1), 0.17, Color.WHITE)
		_cabos.mesh = st.commit()
		_cabos_mat = _material(VERMELHO)
		_cabos_mat.vertex_color_use_as_albedo = true
		_cabos_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cabos.material_override = _cabos_mat
		_cabos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		horda.add_child(_cabos)
	_cabos_t = 0.0
	_lado_antes.clear()
	_cabos_lado = 1.0 if randf() < 0.5 else -1.0
	# começam com o jogador no meio de dois cabos
	var j := ch._jogador()
	var base := 0.0
	if j:
		base = atan2(-(j.global_position.z - z.global_position.z), j.global_position.x - z.global_position.x)
	_cabos_ang = base + PI / CABOS
	_cabos.visible = true
	ch._som("gerador_liga")


func _mover_cabos(delta: float) -> void:
	if _cabos_t < 0.0:
		return
	_cabos_t += delta
	var ligado := _cabos_t > CABO_AVISO
	var girou := _cabos_t - CABO_AVISO
	var meio := CABO_TEMPO * 0.5
	var para := ligado and absf(girou - meio) < 0.45  # para um instante e troca de lado
	if ligado and not para:
		_cabos_ang += float(CABO_GIRO[ch.fase_luta - 1]) * _cabos_lado * (1.0 if girou < meio else -1.0) * delta
	_cabos.global_position = Vector3(z.global_position.x, _chao + 0.12, z.global_position.z)
	_cabos.rotation.y = _cabos_ang
	if not ligado:
		_cabos_mat.albedo_color = VERMELHO if fmod(_t, 0.24) < 0.12 else Color("#5B3340")
	elif para:
		_cabos_mat.albedo_color = Color("#F7D154")  # amarelo: parado e sem choque
	else:
		_cabos_mat.albedo_color = Color("#FFB347") if fmod(_t, 0.16) < 0.1 else Color("#FFF3C4")
	if ligado:
		var j := ch._jogador()
		if j and cruzou_cabo(j.global_position) and not para and no_chao(j):
			horda.ferir_jogador(CABO_DANO, z)
	if girou > CABO_TEMPO:
		_cabos_t = -1.0
		_cabos.visible = false


## Algum cabo passou pelo jogador (ou ele pelo cabo) desde o quadro anterior?
func cruzou_cabo(p: Vector3) -> bool:
	var l := Basis(Vector3.UP, -_cabos_ang) * Vector3(p.x - z.global_position.x, 0, p.z - z.global_position.z)
	var agora: Array[float] = []
	var cruzou := false
	for k in CABOS:
		var q := Basis(Vector3.UP, -TAU * k / CABOS) * l
		var dentro := q.x > CABO_DE - 0.2 and q.x < CABO_ATE + 0.2
		agora.append(q.z if dentro else 0.0)
		if dentro and _lado_antes.size() == CABOS and _lado_antes[k] * q.z < 0.0:
			cruzou = true
	_lado_antes = agora
	return cruzou


# ------------------------------------------------------------------ raio da antena (saia do círculo)
func _marcar_raio(atraso: float) -> void:
	var disco := MeshInstance3D.new()
	disco.name = "RaioNo"
	var cil := CylinderMesh.new()
	cil.top_radius = RAIO_LARGO
	cil.bottom_radius = RAIO_LARGO
	cil.height = 0.02
	cil.radial_segments = 24
	cil.rings = 1
	disco.mesh = cil
	var m := _material(Color(VERMELHO, 0.5))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disco.material_override = m
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disco.visible = false
	horda.add_child(disco)
	_raios.append({"disco": disco, "mat": m, "feixe": null, "t": RAIO_AVISO + atraso, "pos": Vector3.INF, "caiu": false})


func _mover_raios(delta: float) -> void:
	for r in _raios.duplicate():
		r["t"] -= delta
		var disco: MeshInstance3D = r["disco"]
		var j := ch._jogador()
		if r["pos"] == Vector3.INF:
			if r["t"] > RAIO_AVISO or j == null:
				continue
			# mira onde o jogador VAI estar: andar sempre reto não basta, tem de mudar de direção
			var vel := Vector3.ZERO
			if j is CharacterBody3D:
				vel = (j as CharacterBody3D).velocity * Vector3(1, 0, 1)
			r["pos"] = Vector3(clampf(j.global_position.x + vel.x * 0.45, 65.0, 87.0), _chao + 0.09,
				clampf(j.global_position.z + vel.z * 0.45, 13.0, 39.0))
			disco.global_position = r["pos"]
			disco.visible = true
		if not r["caiu"]:
			(r["mat"] as StandardMaterial3D).albedo_color.a = 0.3 + 0.35 * absf(sin(_t * 14.0))
			if r["t"] <= 0.0:
				r["caiu"] = true
				var feixe := MeshInstance3D.new()
				feixe.name = "FeixeNo"
				var c := CylinderMesh.new()
				c.top_radius = 0.35
				c.bottom_radius = RAIO_LARGO * 0.75
				c.height = 18.0
				c.radial_segments = 8
				c.rings = 1
				feixe.mesh = c
				feixe.material_override = _material(CIANO)
				feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				horda.add_child(feixe)
				feixe.global_position = (r["pos"] as Vector3) + Vector3.UP * 9.0
				r["feixe"] = feixe
				ch._som("pulso")
				if j:
					var d := Vector2(j.global_position.x - r["pos"].x, j.global_position.z - r["pos"].z).length()
					if d < RAIO_LARGO + 0.15:  # vem de cima: pular ou subir na barreira não salva
						horda.ferir_jogador(RAIO_DANO, z)
			continue
		var f := clampf(-float(r["t"]) / 0.22, 0.0, 1.0)
		(r["feixe"] as Node3D).scale = Vector3(1.0 - f, 1.0, 1.0 - f).max(Vector3(0.01, 1.0, 0.01))
		if f >= 1.0:
			_apagar_raio(r)
			_raios.erase(r)


func _apagar_raio(r: Dictionary) -> void:
	for k in ["disco", "feixe"]:
		if r[k] != null and is_instance_valid(r[k]):
			(r[k] as Node).queue_free()


# ------------------------------------------------------------------ pacotes (atire neles)
func _soltar_pacote(k: int, de := Vector3.INF) -> void:
	var j := ch._jogador()
	if j == null:
		return
	var p := Pacote.new(Horda.vida_onda(maxi(horda.onda, 1)) * 0.2)
	p.alvo = j
	horda.add_child(p)
	var lado := z.global_basis.x * (float(k) - 0.5 * float(int(PACOTES[ch.fase_luta - 1]) - 1)) * 1.3
	p.global_position = z.global_position + Vector3.UP * 2.2 + lado
	if de != Vector3.INF:  # saiu de uma cópia
		lado = Vector3.ZERO
		p.global_position = de + Vector3.UP * 1.4
	p.dir = ((j.global_position - (z.global_position if de == Vector3.INF else de)) * Vector3(1, 0, 1) + lado * 2.0).normalized()
	pacotes.append(p)
	p.derrubado.connect(func() -> void:
		pacotes.erase(p)
		horda.curar(PACOTE_CURA))
	p.explodiu.connect(func(acertou: bool) -> void:
		pacotes.erase(p)
		if acertou and is_instance_valid(z) and not z.morto:
			horda.ferir_jogador(PACOTE_DANO, z))
	ch._som("ping_tiro")


# ------------------------------------------------------------------ apoio (cura e escudo nos ajudantes)
func _apoiar() -> void:
	if ajudantes.is_empty():
		_chamar_ajudantes()
		_t_apoio = 1.2
	else:
		_t_apoio = 0.01


func _esperar_apoio(delta: float) -> void:
	if _t_apoio <= 0.0:
		return
	_t_apoio -= delta
	if _t_apoio <= 0.0 and EscudoNo.apoiar(z, APOIO_QUANTOS, Horda.vida_onda(maxi(horda.onda, 1)), APOIO_ALCANCE) > 0:
		ch._som("gerador_liga")


# ------------------------------------------------------------------ cópias (ache o verdadeiro)
func _chao_livre() -> bool:
	return _cabos_t < 0.0 and _aneis.all(func(a: Dictionary) -> bool: return is_inf(a["t"]))


func _soltar_copias() -> void:
	var j := ch._jogador()
	var lugares: Array = LUGARES_COPIA.filter(func(p: Vector3) -> bool:
		return j == null or Vector2(p.x - j.global_position.x, p.z - j.global_position.z).length() > 4.0)
	lugares.shuffle()
	ch.golpe = "copias"
	ch.t_golpe = COPIAS_TEMPO
	_vida_copias = z.vida
	_t_raio_copias = 1.0
	_por_no_lugar(z, (lugares[0] as Vector3) + Vector3.UP * (_chao + 0.05))
	ch.surgir()
	for k in COPIAS:
		var c := horda.nascer(ModeloZumbi.Tipo.ERRANTE, false, lugares[k + 1], 0.0)
		c.vida_max = Horda.vida_onda(maxi(horda.onda, 1)) * COPIA_VIDA
		c.vida = c.vida_max
		c._nascendo = 0.3
		Chefes.vestir(c, "copia_no", horda)
		_por_no_lugar(c, (lugares[k + 1] as Vector3) + Vector3.UP * (_chao + 0.05))
		var placa := z.get_node_or_null("Placa")
		if placa:
			c.add_child(placa.duplicate())
		copias.append(c)
	ch._som("glitch")
	horda._anunciar("Ele se multiplicou! Ache o verdadeiro")


func _por_no_lugar(quem: Zumbi, p: Vector3) -> void:
	quem.global_position = p
	quem.velocity = Vector3.ZERO


func _luta_das_copias(delta: float) -> void:
	for c in copias.duplicate():
		if is_instance_valid(c) and not c.morto:
			continue
		copias.erase(c)
		if is_instance_valid(c):
			_soltar_pacote(0, c.global_position)  # atirou no errado
	_t_raio_copias -= delta
	if _t_raio_copias <= 0.0:
		_t_raio_copias = COPIAS_RAIO
		_marcar_raio(0.0)
	ch.t_golpe -= delta
	var achou := z.vida < _vida_copias - z.vida_max * COPIAS_DANO
	if achou or ch.t_golpe <= 0.0:
		_recolher_copias()
		ch.golpe = ""
		ch._espera = COPIAS_FOLGA if achou else 0.6
		if achou:
			ch._som("ding")
			horda._anunciar("Achou o verdadeiro!")


## Some com as cópias e põe o Nó de volta no pedestal.
func _recolher_copias() -> void:
	for c in copias:
		ch._tirar_ajudante(c)
	copias.clear()
	if ch.golpe == "copias" and is_instance_valid(z) and z.is_inside_tree() and not z.morto:
		_por_no_lugar(z, Missao.CHEFES["no_fantasma"]["pos"])
		ch.surgir()


# ------------------------------------------------------------------ a Pong trava o Nó (dano x2)
func _travar() -> void:
	limpar_golpes()
	ch.golpe = "trava"
	ch.t_golpe = TRAVA
	z.mult_dano = 2.0
	ch.mostrar_rosto("pong")
	ch._som("ding")
	horda._anunciar("A Pong travou o Nó! ATIRE!")


func _soltar_trava() -> void:
	ch.golpe = ""
	z.mult_dano = 1.0
	_rotulo.visible = false
	ch.mostrar_rosto("bravo")
	ch._espera = 0.8


# ------------------------------------------------------------------ final: puxar a Pong para fora
func _comecar_final() -> void:
	limpar_golpes()
	for a in ajudantes:
		ch._tirar_ajudante(a)
	ajudantes.clear()
	ch.golpe = "final"
	ch.t_golpe = FINAL_TEMPO
	ch.finais += 1
	final_pronto = true
	z.mult_dano = 1.0
	ch.mostrar_rosto("pong")
	ch._som("ding")
	horda._anunciar("Puxe a Pong para fora!")


func _perto_do_pedestal() -> bool:
	var j := ch._jogador()
	return j != null and _dist(j) < FINAL_DIST


## Tecla E perto do pedestal (a Missao chama). true = usou a tecla.
func usar() -> bool:
	if not final_pronto or ch.golpe != "final" or not _perto_do_pedestal():
		return false
	final_pronto = false
	ch.golpe = "puxando"
	_rotulo.visible = false
	var j := ch._jogador() as Jogador
	if ch.qte == null or j == null:
		_fim_final(true)
		return true
	j.travado = true
	j.velocity = Vector3.ZERO
	ch.qte.mash(KEY_E, FINAL_VEZES, FINAL_QTE, "PUXE A PONG!")
	ch.qte.acabou.connect(_fim_final, CONNECT_ONE_SHOT)
	return true


func _fim_final(ok: bool) -> void:
	final_pronto = false
	_rotulo.visible = false
	var j := ch._jogador() as Jogador
	if j and ch.golpe == "puxando":
		j.travado = false
	if not is_instance_valid(z) or z.morto:
		return
	if ok:
		z.vida_minima = 0.0
		z.mult_dano = 1.0
		z.levar_dano(z.vida + 1.0)
		return
	z.vida = z.vida_max * FINAL_VOLTA
	_i = 0
	ch.golpe = "rugido"
	ch.t_golpe = 1.2
	z.mult_dano = 0.0
	ch.mostrar_rosto("bravo")
	horda._anunciar("O Nó se soltou!")
	if j and _dist(j) < FINAL_DIST + 0.5:
		_empurrar(j)


# ------------------------------------------------------------------ ajudantes (cada um devolve munição)
func _chamar_ajudantes() -> void:
	var mapa := z.get_world_3d().navigation_map
	var pontos := PONTOS_AJUDANTE.duplicate()
	pontos.shuffle()
	for k in AJUDANTES:
		if ajudantes.size() >= AJUDANTES_MAX:
			return
		var pos: Vector3 = pontos[k]
		if NavigationServer3D.map_get_iteration_id(mapa) > 0:
			pos = NavigationServer3D.map_get_closest_point(mapa, pos)
		var tipo := ModeloZumbi.Tipo.CORREDOR if ch.fase_luta >= 2 and k == 0 else ModeloZumbi.Tipo.ERRANTE
		ajudantes.append(horda.nascer(tipo, tipo == ModeloZumbi.Tipo.CORREDOR, pos, 0.0))


func _vigiar_ajudantes() -> void:
	var ficam: Array[Zumbi] = []
	for a in ajudantes:
		if not is_instance_valid(a):
			continue
		if a.morto:
			ch._dar_municao()
			continue
		ficam.append(a)
	ajudantes = ficam


# ------------------------------------------------------------------ limpeza
func limpar_golpes() -> void:
	_recolher_copias()
	if ch.golpe == "copias":
		ch.golpe = ""
	_deve_copias = false
	_t_apoio = -1.0
	for a in _aneis:
		a["t"] = INF
		if is_instance_valid(a["no"]):
			(a["no"] as Node3D).visible = false
	for r in _raios:
		_apagar_raio(r)
	_raios.clear()
	_cabos_t = -1.0
	if is_instance_valid(_cabos):
		_cabos.visible = false
	for p in pacotes:
		if is_instance_valid(p):
			p.morto = true
			p.queue_free()
	pacotes.clear()


## Venceu: apaga tudo que é do golpe e tira os ajudantes.
func acabar() -> void:
	limpar_golpes()
	if is_instance_valid(_rotulo):
		_rotulo.visible = false
	for a in ajudantes:
		ch._tirar_ajudante(a)
	ajudantes.clear()


func _exit_tree() -> void:
	limpar_golpes()
	for a in _aneis:
		if is_instance_valid(a["no"]):
			(a["no"] as Node).queue_free()
	_aneis.clear()
	if is_instance_valid(_cabos):
		_cabos.queue_free()


static func _material(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = cor
	return m
