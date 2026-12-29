class_name LancaChamas
extends Node
## As regras do Lança-Chamas. Segurar o gatilho solta um jato curto que passa por todo mundo na frente
## e gasta o tanque. Quem é pego sai pegando fogo e passa o fogo para quem encostar.
## 2º turbo (o dragão): quem morre em chamas explode e deixa fogo no chão, que acende quem pisar.
## O desenho é de Fogo; o dano passa por Atirador._aplicar_alvos, então pontos e multiplayer valem
## como em qualquer arma.

const ID := "lanca_chamas"
## O jato fere a cada PULSO; o dano da arma é por décimo de segundo (a cadência dela).
const PULSO := 0.2
## Largura do jato: meio metro na boca da arma e mais isto por metro.
const MEIA_BOCA := 0.38
const ABRE := 0.13
const MAX_NO_JATO := 14
const QUEIMA := 3.0
const QUEIMA_PASSO := 0.5
## Cada passo de queimadura, em vezes o dano da arma.
const QUEIMA_DANO := 0.9
const MAX_QUEIMANDO := 30
const CONTAGIO_PASSO := 0.55
const CONTAGIO_RAIO := 1.15
## Quem pegou o fogo de outro não passa adiante; com o dragão, passa mais duas vezes.
const GERACOES := 1
const GERACOES_DRAGAO := 3
const ESTOURO_RAIO := 2.2
const ESTOURO_DANO := 4.0
const CHAO_RAIO := 0.75
const CHAO_DURA := 3.0
const MAX_CHAO := 6
## Sopro do Dragão (tecla G).
const SOPRO_ALCANCE := 1.5
const SOPRO_LARGO := 1.45
const SOPRO_EMPURRA := 1.3
## De quanto em quanto tempo cada criatura mostra o número e rende pontos.
const CONTA_PASSO := 0.6
## O fogo passa pelas frestas das tábuas e por cima dos móveis; parede e porta seguram.
const MASCARA := 1 | Interativos.CAMADA_PORTA

var atirador: Atirador
var fogo: Fogo
## Onde o jato acaba agora (a parede, ou o fim do alcance).
var ate := Vector3.ZERO
var _resta := 0.0  # segundos que o jato ainda fica ligado sem outro aperto
var _sobra := 0.0
var _pulso := 0.0
var _parede := 0.0
var _som: AudioStreamPlayer
## id da criatura -> {"alvo", "vida", "dano", "dor", "passa", "geracao"}
var _queimando := {}
var _chao: Array = []  # [{"pos", "t", "dano"}]
var _t_chao := 0.0
var _contas := {}  # id da criatura -> [dano somado, segundos até mostrar]


func _ready() -> void:
	_som = AudioStreamPlayer.new()
	_som.bus = Opcoes.EFEITOS
	_som.name = "RoncoDoFogo"
	_som.volume_db = -9.0
	add_child(_som)


func soprando() -> bool:
	return _resta > 0.0


func queimando(z: Node) -> bool:
	return z != null and _queimando.has(z.get_instance_id())


func _dragao() -> bool:
	return atirador.mecanicas._tem(ID)


func limpar() -> void:
	parar()
	_queimando.clear()
	_chao.clear()
	_contas.clear()
	if is_instance_valid(fogo):
		fogo.limpar()


func parar() -> void:
	_resta = 0.0
	_sobra = 0.0
	_pulso = 0.0
	if _som and _som.playing:
		_som.stop()


## O nó do desenho, criado na primeira labareda. O amigo usa o mesmo.
func desenho() -> Fogo:
	if not is_instance_valid(fogo) or fogo.is_queued_for_deletion():
		fogo = Fogo.new()
		atirador._efeitos.add_child(fogo)
	return fogo


# ------------------------------------------------------------------ jato
## Um décimo de segundo de gatilho.
func soprar(a: Dictionary) -> void:
	var sopro := atirador.especiais.ativo(ID)
	if _resta <= 0.0:
		atirador._tocar("fogo_acende", randf_range(0.95, 1.05), -4.0)
		_ligar_som()
	_resta = 0.17
	var cam := atirador.jogador.camera
	var olho := cam.global_position
	var frente := -cam.global_basis.z
	var alcance := float(a["alcance"]) * (SOPRO_ALCANCE if sopro else 1.0)
	var largo := SOPRO_LARGO if sopro else 1.0
	ate = olho + frente * alcance
	var bateu := atirador.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(olho, ate, MASCARA, [atirador.jogador.get_rid()]))
	if not bateu.is_empty():
		ate = (bateu["position"] as Vector3) - frente * 0.12
		_parede -= 0.1
		if _parede <= 0.0:  # chamusca a parede
			_parede = 0.3
			atirador._colocar_marca(bateu["position"], bateu["normal"], randf_range(0.30, 0.46), atirador._mat_marca)
	atirador._avisar("fogo", [ate, largo, sopro])
	_pulso += 0.1
	if _pulso < PULSO - 0.001:
		return
	_pulso = 0.0
	var alvos := {}
	for z: Node3D in _no_jato(olho, frente, olho.distance_to(ate) + 0.3, largo):
		var vezes := 2.0
		if sopro:
			vezes *= float(EspeciaisArmas.FICHAS[ID]["dano"]) * (EspeciaisArmas.DANO_CHEFE if EspeciaisArmas._chefe(z) else 1.0)
			atirador.especiais._empurrar(z, frente, SOPRO_EMPURRA)
		var ponto: Vector3 = z.centro() + Vector3.UP * 0.2
		# de baixo para cima: o fogo não dá tranco em ninguém
		Atirador._somar_alvo(alvos, z, "tronco", float(a["dano"]) * vezes, ponto, Vector3.UP)
	atirador._aplicar_alvos(alvos, olho, float(a.get("membro", 0.0)), ID)
	for z in alvos:
		if EspeciaisArmas._vale(z):
			acender(z, float(a["dano"]), 0)


## Quem está dentro do cone, das mais perto para as mais longe.
func _no_jato(olho: Vector3, frente: Vector3, alcance: float, largo: float) -> Array:
	var achados := []
	for b: Node3D in get_tree().get_nodes_in_group("bonecos"):
		if not EspeciaisArmas._vale(b):
			continue
		var meio: Vector3 = b.centro()
		# o ponto do corpo mais perto do meio do jato
		var longe := (meio - olho).dot(frente)
		if longe < -0.3 or longe > alcance + 0.4:
			continue
		var no_eixo := olho + frente * clampf(longe, 0.0, alcance)
		var alto := absf(meio.y - b.global_position.y)
		meio.y = clampf(no_eixo.y, meio.y - alto, meio.y + alto)
		if meio.distance_to(no_eixo) > (MEIA_BOCA + ABRE * maxf(longe, 0.0)) * largo + 0.15:
			continue
		if not _livre(olho, meio) and not _livre(olho, b.centro()):
			continue
		if SargentoRebote.segura(b, olho):
			continue  # atrás do escudo o fogo não pega
		achados.append([longe, b])
	achados.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	return achados.slice(0, MAX_NO_JATO).map(func(x: Array) -> Node3D: return x[1])


func _livre(de: Vector3, para: Vector3) -> bool:
	if de.distance_to(para) < 0.05:
		return true
	return atirador.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, para, MASCARA, [atirador.jogador.get_rid()])).is_empty()


# ------------------------------------------------------------------ pegar fogo
## geracao 0 = o fogo veio da arma; 1 = passou de alguém, e assim por diante.
func acender(z: Node3D, dano: float, geracao: int) -> void:
	var id := z.get_instance_id()
	var info: Dictionary = _queimando.get(id, {})
	if info.is_empty():
		if _queimando.size() >= MAX_QUEIMANDO:
			return
		info = {"alvo": weakref(z), "vida": 0.0, "dano": dano, "dor": QUEIMA_PASSO, "passa": CONTAGIO_PASSO, "geracao": geracao, "onde": z.global_position}
		_queimando[id] = info
		if geracao > 0:
			atirador._tocar("fogo_pega", randf_range(0.9, 1.15), -9.0)
	info["geracao"] = mini(info["geracao"], geracao)
	info["dano"] = maxf(info["dano"], dano)
	# só avisa de novo quando o fogo já ia apagar, ou ficou azul
	var azul := atirador.especiais.ativo(ID)
	if float(info["vida"]) < QUEIMA - 1.0 or (azul and not info.get("azul", false)):
		info["azul"] = azul
		atirador._mostrar_a_todos("_fx_fogo", ["pega", z, z.global_position, QUEIMA + 0.3, azul])
	info["vida"] = QUEIMA


func _process(dt: float) -> void:
	if _resta > 0.0:
		_resta -= dt
		if _resta <= 0.0 or not atirador.lanca_na_mao():
			parar()
			atirador._tocar("fogo_apaga", randf_range(0.95, 1.05), -8.0)
		else:
			var sopro := atirador.especiais.ativo(ID)
			_sobra = desenho().jorrar(dt, _sobra, atirador._cano.global_position, ate, SOPRO_LARGO if sopro else 1.0, sopro)
			_som.pitch_scale = 0.78 if sopro else 1.0
	for id: int in _contas.keys():
		_contas[id][1] -= dt
		if _contas[id][1] < -1.0:
			_contas.erase(id)
	if not _queimando.is_empty():
		_queimar(dt)
	if not _chao.is_empty():
		_pisar(dt)


func _queimar(dt: float) -> void:
	var passa_ate := GERACOES_DRAGAO if _dragao() else GERACOES
	for id: int in _queimando.keys():
		if not _queimando.has(id):
			continue
		var info: Dictionary = _queimando[id]
		var z := (info["alvo"] as WeakRef).get_ref() as Node3D
		if z == null or z.get("morto") or not z.is_inside_tree():
			_queimando.erase(id)
			if _dragao() and (z == null or not z is Boneco):
				_estourar(info)
			continue
		if z is Zumbi and z.na_equipe():  # o chicote plugou: agora trabalha para alguém
			_queimando.erase(id)
			atirador._mostrar_a_todos("_fx_fogo", ["apaga", z, z.global_position, 0.0, false])
			continue
		info["onde"] = z.global_position
		info["vida"] -= dt
		info["dor"] -= dt
		info["passa"] -= dt
		if info["passa"] <= 0.0:
			info["passa"] += CONTAGIO_PASSO
			if int(info["geracao"]) < passa_ate:
				for b: Node3D in get_tree().get_nodes_in_group("bonecos"):
					if b != z and not _queimando.has(b.get_instance_id()) and EspeciaisArmas._vale(b) \
							and b.global_position.distance_to(z.global_position) < CONTAGIO_RAIO:
						acender(b, info["dano"], int(info["geracao"]) + 1)
		if info["dor"] <= 0.0:
			info["dor"] += QUEIMA_PASSO
			var alvos := {}
			Atirador._somar_alvo(alvos, z, "tronco", float(info["dano"]) * QUEIMA_DANO * (EspeciaisArmas.DANO_CHEFE if EspeciaisArmas._chefe(z) else 1.0), z.centro() + Vector3.UP * 0.3, Vector3.UP)
			atirador.mecanicas.aplicar_extra(alvos, z.centro(), 0.0, ID)
		if info["vida"] <= 0.0:
			_queimando.erase(id)


## O número da criatura que está no fogo: soma os golpezinhos e mostra de vez em quando.
## Devolve 0 enquanto ainda está somando.
func conta(z: Object, dano: float, matou: bool) -> int:
	var id := z.get_instance_id()
	var c: Array = _contas.get(id, [0.0, 0.0])
	c[0] += dano
	_contas[id] = c
	if c[1] > 0.0 and not matou:
		return 0
	var soma := int(c[0])
	c[0] = 0.0
	c[1] = CONTA_PASSO
	if matou:
		_contas.erase(id)
	return soma


# ------------------------------------------------------------------ dragão
func _estourar(info: Dictionary) -> void:
	var pe: Vector3 = info["onde"]
	var meio := pe + Vector3.UP * 0.7
	atirador._mostrar_a_todos("_fx_fogo", ["estoura", null, meio, ESTOURO_RAIO, false])
	atirador._tocar("fogo_estoura", randf_range(0.9, 1.1), -5.0)
	var alvos := {}
	for b: Node3D in atirador.mecanicas.perto(meio, ESTOURO_RAIO, 8):
		var dano := float(info["dano"]) * ESTOURO_DANO * (EspeciaisArmas.DANO_CHEFE if EspeciaisArmas._chefe(b) else 1.0)
		Atirador._somar_alvo(alvos, b, "tronco", dano, b.centro() + Vector3.UP * 0.2, meio.direction_to(b.centro()))
	var dano_do_fogo := float(info["dano"])
	# um instante depois, para a explosão correr de um em um
	atirador.especiais._depois(0.09, func() -> void:
		for b in alvos.keys():
			if not EspeciaisArmas._vale(b):
				alvos.erase(b)
		atirador.mecanicas.aplicar_extra(alvos, meio, 1.0, ID)
		for b in alvos:
			if EspeciaisArmas._vale(b):
				acender(b, dano_do_fogo, 1))
	if _chao.size() < MAX_CHAO:
		_chao.append({"pos": pe, "t": CHAO_DURA, "dano": dano_do_fogo})
		atirador._mostrar_a_todos("_fx_fogo", ["chao", null, pe, CHAO_DURA, false])


func _pisar(dt: float) -> void:
	for c: Dictionary in _chao.duplicate():
		c["t"] -= dt
		if c["t"] <= 0.0:
			_chao.erase(c)
	_t_chao -= dt
	if _t_chao > 0.0:
		return
	_t_chao = 0.25
	for b: Node3D in get_tree().get_nodes_in_group("bonecos"):
		if not EspeciaisArmas._vale(b) or queimando(b):
			continue
		for c: Dictionary in _chao:
			var d: Vector3 = b.global_position - c["pos"]
			if absf(d.y) < 0.7 and Vector2(d.x, d.z).length() < CHAO_RAIO + 0.35:
				acender(b, c["dano"], 1)
				break


# ------------------------------------------------------------------ som
func _ligar_som() -> void:
	if _som.stream == null:
		_som.stream = ronco()
	if _som.stream and not _som.playing:
		_som.play()


## O ronco do jato, emendado do fim para o começo.
static func ronco() -> AudioStreamWAV:
	var wav := load("res://dados/sons/fogo_ronco.wav") as AudioStreamWAV
	if wav:
		wav = wav.duplicate()
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
	return wav
