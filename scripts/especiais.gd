class_name EspeciaisArmas
extends Node
## Ataques especiais (tecla G): cada arma com o 2º turbo tem o seu, com espera própria.
## O dano passa sempre pelo Atirador (_aplicar_alvos), então pontos, sangue e multiplayer valem
## como em qualquer tiro. O desenho passa por Atirador._mostrar_a_todos("_fx_especial", ...).
## Chefes levam DANO_CHEFE do dano e não são presos, puxados nem congelados.

const DANO_CHEFE := 0.5
## Quanto do dano da arma cada golpe do especial dá, a espera (s) e o que ele faz.
const FICHAS := {
	"pistola": {"nome": "Febre do Ouro", "desc": "8 s com o dano x1,5", "espera": 25.0, "dano": 1.0, "cor": Color("#FFD35C")},
	"smg": {"nome": "Flood de Ping", "desc": "3 s atirando mais rápido sem gastar bala", "espera": 35.0, "dano": 1.0, "cor": Color("#8DB8F2")},
	"lutogun": {"nome": "Último Adeus", "desc": "por 10 s, 6 espíritos caçam as criaturas em volta", "espera": 30.0, "dano": 2.0, "cor": Color("#CDBFE0")},
	"biatrix": {"nome": "Buraco Verde", "desc": "abre um buraco negro que suga todos por 6 s e explode", "espera": 35.0, "dano": 0.9, "cor": Color("#74FF38")},
	"escopta": {"nome": "Tambor Sem Fim", "desc": "4 s sem gastar cartucho e cada tiro empurra", "espera": 28.0, "dano": 1.0, "cor": Color("#FF9A3C")},
	"pingpong": {"nome": "Partida Relâmpago", "desc": "14 raios saltam entre as criaturas", "espera": 22.0, "dano": 4.0, "cor": Color("#74D4AA")},
	"katana": {"nome": "Onda de Fibra", "desc": "corte que voa 16 m e devolve muita vida", "espera": 18.0, "dano": 5.0, "cor": Color("#FF6B7C")},
	"lanca_chamas": {"nome": "Sopro do Dragão", "desc": "5 s de fogo azul, mais longe, sem gastar o tanque", "espera": 30.0, "dano": 1.5, "cor": Color("#5BC8FF")},
	"mouse_bumerangue": {"nome": "Selecionar Tudo", "desc": "seleciona até 12 e exclui os mais fracos", "espera": 25.0, "dano": 4.0, "cor": Color("#C59BE8")},
	"cafeteira": {"nome": "Onda de Café", "desc": "uma onda corre 14 m, leva todo mundo e derruba", "espera": 28.0, "dano": 1.5, "cor": Color("#DAB38A")},
	"chicote_rede": {"nome": "Briga Geral", "desc": "por 10 s as criaturas em volta se batem entre si", "espera": 35.0, "dano": 0.0, "cor": Color("#91CFEB")},
	"latencia_zero": {"nome": "Lag Geral", "desc": "congela todo mundo em volta por 4,5 s", "espera": 30.0, "dano": 1.5, "cor": Color("#A7E3CC")},
	"fibra_laser": {"nome": "Varredura", "desc": "giro de laser que corta as pernas", "espera": 25.0, "dano": 1.7, "cor": Color("#FF94C9")},
	"teclado_mecanico": {"nome": "Ctrl + Alt + Del", "desc": "3 ondas de choque para a frente", "espera": 22.0, "dano": 1.2, "cor": Color("#B9A6DA")},
	"carimbo_demitido": {"nome": "Demissão em Massa", "desc": "demite até 12 de uma vez", "espera": 40.0, "dano": 1.0, "cor": Color("#E65761")},
}
## Especiais que ligam um modo por alguns segundos.
const DURACAO := {"pistola": 8.0, "smg": 3.0, "lutogun": 10.0, "escopta": 4.0, "lanca_chamas": 5.0, "chicote_rede": ServicoChicote.TEMPO_BRIGA}
const CONGELA := 4.5
## Briga Geral: até onde pega, em volta do jogador (atravessa parede).
const RAIO_BRIGA := 14.0
## Último Adeus: quantos espíritos, até onde (do jogador) caçam e a velocidade do voo.
const ESPIRITOS := 6
const ESPIRITO_ALCANCE := 16.0
const ESPIRITO_VEL := 10.0

var atirador: Atirador
## id -> segundos que faltam para usar de novo
var esperas: Dictionary = {}
## Especial com duração ligado agora (DURACAO): id e quanto falta.
var modo_id := ""
var modo_t := 0.0
## Golpes marcados para daqui a pouco: [{t, f}]
var _fila: Array = []
## Quem cada espírito está indo pegar: número -> id da criatura (para se espalharem).
var _presas := {}


func tem(a: Dictionary) -> bool:
	return Turbo.no_maximo(a) and FICHAS.has(a["id"])


func ficha(id: String) -> Dictionary:
	return FICHAS.get(id, {})


func ativo(id: String) -> bool:
	return modo_t > 0.0 and modo_id == id


## 0 (acabou de usar) a 1 (pronto).
func carga(id: String) -> float:
	return 1.0 - clampf(float(esperas.get(id, 0.0)) / float(FICHAS[id]["espera"]), 0.0, 1.0)


func limpar() -> void:
	_fila.clear()
	_presas.clear()
	modo_id = ""
	modo_t = 0.0


func reiniciar() -> void:
	limpar()
	esperas.clear()


func _process(delta: float) -> void:
	for id in esperas.keys():
		esperas[id] -= delta
		if esperas[id] <= 0.0:
			esperas.erase(id)
			if atirador.arma()["id"] == id:
				atirador._tocar("latencia_sim", 1.25, -6.0)
	modo_t = maxf(modo_t - delta, 0.0)
	if _fila.is_empty():
		return
	var agora: Array = []
	for item in _fila:
		item["t"] -= delta
		if item["t"] <= 0.0:
			agora.append(item)
	for item in agora:
		_fila.erase(item)
	for item in agora:
		(item["f"] as Callable).call()


func _depois(t: float, f: Callable) -> void:
	_fila.append({"t": t, "f": f})


## Tecla G. Devolve true se saiu.
func usar() -> bool:
	var a := atirador.arma()
	var id: String = a["id"]
	if not tem(a) or esperas.has(id) or atirador._trocando > 0.0 or atirador.jogador.travado:
		return false
	var saiu := true
	match id:
		"pistola": _modo("pistola", "FEBRE DO OURO!", "pistola", 0.6)
		"smg": _flood(a)
		"lutogun": _ultimo_adeus(a)
		"biatrix": _buraco(a)
		"escopta": _tambor(a)
		"pingpong": saiu = _partida(a)
		"katana": _onda_de_fibra(a)
		"lanca_chamas": _sopro_do_dragao(a)
		"mouse_bumerangue": saiu = _selecionar(a)
		"cafeteira": _onda_de_cafe(a)
		"chicote_rede": saiu = _briga_geral(a)
		"latencia_zero": _lag(a)
		"fibra_laser": _varredura(a)
		"teclado_mecanico": _ctrl_alt_del(a)
		"carimbo_demitido": saiu = _demissao(a)
	if not saiu:
		atirador._tocar("vazio")  # ninguém para acertar: não gasta a espera
		return false
	esperas[id] = float(FICHAS[id]["espera"])
	atirador.recarregando = false
	atirador._cooldown = maxf(atirador._cooldown, 0.0) + 0.35
	atirador._trauma = minf(atirador._trauma + 0.35, 1.0)
	return true


# ------------------------------------------------------------------ ajudantes
func _fx(tipo: String, a: Vector3, b := Vector3.ZERO, valor := 1.0, cor := Color.WHITE, texto := "") -> void:
	atirador._mostrar_a_todos("_fx_especial", [tipo, a, b, valor, cor, texto])


func _olho() -> Vector3:
	return atirador.jogador.camera.global_position


func _frente() -> Vector3:
	return -atirador.jogador.camera.global_basis.z


func _frente_plana() -> Vector3:
	return -atirador.jogador.global_basis.z.slide(Vector3.UP).normalized()


func _chao() -> Vector3:
	return atirador.jogador.global_position + Vector3.UP * 0.12


static func _vale(z: Variant) -> bool:
	if not is_instance_valid(z) or z.morto or not z.has_method("levar_dano") or not z.is_visible_in_tree():
		return false
	if z is Boneco:
		return Boneco.ativos
	return not (z is Zumbi) or (not z.so_visual and z._nascendo <= 0.6)


static func _chefe(z: Node) -> bool:
	return z.has_node("Chefe")


func _livre(de: Vector3, ate: Vector3) -> bool:
	if de.is_equal_approx(ate):
		return true
	var q := PhysicsRayQueryParameters3D.create(de, ate, Atirador.MASCARA_GOLPE, [atirador.jogador.get_rid()])
	var r := atirador.get_world_3d().direct_space_state.intersect_ray(q)
	return r.is_empty() or (r["collider"] as Object).has_meta("boneco")


## Criaturas à vista até "raio" m, das mais perto para as mais longe. abre: cosseno do cone da
## frente (-1 = em volta toda).
func _alvos(raio: float, abre := -1.0, maximo := 24) -> Array:
	var olho := _olho()
	var frente := _frente_plana()
	var achados: Array = []
	for b in get_tree().get_nodes_in_group("bonecos"):
		if not _vale(b):
			continue
		var d: Vector3 = b.centro() - olho
		var plano := d.slide(Vector3.UP)
		var dist := plano.length()
		if dist > raio or absf(d.y) > 3.0:
			continue
		if abre > -1.0 and dist > 0.8 and plano.dot(frente) < dist * abre:
			continue
		if _livre(olho, b.centro() + Vector3.UP * 0.3):
			achados.append([dist, b])
	achados.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	return achados.slice(0, maximo).map(func(x: Array) -> Node3D: return x[1])


func _dano(a: Dictionary, z: Node) -> float:
	return float(a["dano"]) * float(FICHAS[a["id"]]["dano"]) * (DANO_CHEFE if _chefe(z) else 1.0)


func _somar(alvos: Dictionary, z: Node3D, d: float, regiao := "tronco", origem := Vector3.INF) -> void:
	var c: Vector3 = z.centro() + Vector3.UP * (0.5 if regiao == "cabeca" else 0.2)
	var de := _olho() if origem == Vector3.INF else origem
	Atirador._somar_alvo(alvos, z, regiao, d, c, de.direction_to(c))


func _empurrar(z: Node3D, dir: Vector3, forca: float) -> void:
	if z.get("empurrao") != null and not _chefe(z):
		z.empurrao += dir.slide(Vector3.UP).normalized() * forca


func _sangrar(alvos: Dictionary) -> void:
	var olho := _olho()
	for z in alvos:
		atirador._sangue(olho, alvos[z]["ponto"], 1.5, false, false, z)


## Congela ou deixa tonto. O multiplayer leva o _atordoado para o dono da sala.
static func _atordoar(z: Node3D, segundos: float) -> void:
	if z is Zumbi and not _chefe(z):
		z._atordoado = maxf(z._atordoado, segundos)
		z._ataque = -1.0


# ------------------------------------------------------------------ um por arma
## Liga um especial que dura alguns segundos.
func _modo(id: String, grito: String, som: String, tom: float) -> void:
	modo_id = id
	modo_t = DURACAO[id]
	_fx("palavra", _olho() + _frente() * 3.0 + Vector3.UP * 0.85, Vector3.ZERO, 1.0, FICHAS[id]["cor"], grito)
	_fx("anel", _chao(), Vector3.ZERO, 2.2, FICHAS[id]["cor"])
	atirador._tocar(som, tom)


func _flood(a: Dictionary) -> void:
	atirador.municao[atirador.indice]["pente"] = int(a["pente"])
	_modo("smg", "FLOOD!", "latencia_piu", 0.8)


func _tambor(a: Dictionary) -> void:
	atirador.municao[atirador.indice]["pente"] = int(a["pente"])
	_modo("escopta", "TAMBOR SEM FIM!", "grito_liga", 1.0)


## Espíritos com os nomes da arma saem do caixão e caçam sozinhos, como o drone, até o tempo acabar.
func _ultimo_adeus(a: Dictionary) -> void:
	_modo("lutogun", "ADEUS!", "carimbo_tum", 0.6)
	atirador._tocar("fantasma", 1.0)
	_presas.clear()
	var nomes := atirador.nomes_lutogun(ESPIRITOS)
	for i in ESPIRITOS:
		_depois(0.30 + 0.13 * i, func() -> void:
			# do caixão para um leque na frente, e dali cada um escolhe o seu
			var de := _olho() + _frente() * 0.75 + atirador.jogador.camera.global_basis * Vector3(0.22, -0.20, 0.0)
			var lado := (i - (ESPIRITOS - 1) * 0.5) * 0.34
			var ate := _olho() + _frente_plana().rotated(Vector3.UP, -lado) * 2.8 + Vector3.UP * (0.35 + 0.22 * (i % 2))
			_fx("espirito", de, ate, 0.55, FICHAS["lutogun"]["cor"], "%d|%s|0" % [i, nomes[i]])
			_depois(0.55, func() -> void: _espirito_cacar(a, i, nomes[i], ate)))


func _espirito_cacar(a: Dictionary, i: int, nome: String, de: Vector3) -> void:
	_presas.erase(i)
	if not ativo("lutogun"):
		return
	var cor: Color = FICHAS["lutogun"]["cor"]
	var alvo: Variant = _presa(de)
	if alvo == null:
		# ninguém por perto: roda em volta do jogador
		var volta := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / ESPIRITOS + modo_t * 1.3) * 2.3
		var ate := _olho() + volta + Vector3.UP * 0.3
		_fx("espirito", de, ate, 0.7, cor, "%d|%s|0" % [i, nome])
		_depois(0.7, func() -> void: _espirito_cacar(a, i, nome, ate))
		return
	_presas[i] = alvo.get_instance_id()
	var ponto: Vector3 = alvo.centro() + Vector3.UP * 0.3
	var tempo := clampf(de.distance_to(ponto) / ESPIRITO_VEL, 0.26, 1.2)
	if alvo is CharacterBody3D:
		ponto += alvo.velocity.slide(Vector3.UP).limit_length(4.0) * tempo  # onde a criatura vai estar
	_fx("espirito", de, ponto, tempo, cor, "%d|%s|1" % [i, nome])
	_depois(tempo, func() -> void:
		if _vale(alvo) and alvo.centro().distance_to(ponto) < 2.0:
			var alvos := {}
			_somar(alvos, alvo, _dano(a, alvo), "tronco", de)
			_empurrar(alvo, ponto - de, 2.5)
			_bater(alvos, de, 0.0, "lutogun")
			atirador._tocar("fantasma", randf_range(1.5, 1.9), -14.0)
		_depois(EspiritosLuto.RECUO, func() -> void: _espirito_cacar(a, i, nome, EspiritosLuto.recuo(de, ponto))))


## A criatura mais perto do espírito, de preferência uma que nenhum outro esteja indo pegar.
## Parede não atrapalha: eles atravessam.
func _presa(de: Vector3) -> Variant:
	var dono := atirador.jogador.global_position
	var melhor: Variant = null
	var menor := INF
	for b in get_tree().get_nodes_in_group("bonecos"):
		if not _vale(b):
			continue
		var c: Vector3 = b.centro()
		if absf(c.y - dono.y) > 4.0 or c.distance_to(dono) > ESPIRITO_ALCANCE:
			continue
		var d := c.distance_to(de) + 6.0 * _presas.values().count(b.get_instance_id())
		if d < menor:
			menor = d
			melhor = b
	return melhor


## Tambor Sem Fim: o chumbo joga para trás quem ele acerta.
func empurrar_chumbo(alvos: Dictionary) -> void:
	for z in alvos:
		if _vale(z):
			_empurrar(z, alvos[z]["dir"], 7.0)


## Dano de especial: não dispara a mecânica da própria arma de novo.
func _bater(alvos: Dictionary, de: Vector3, membro: float, id: String) -> void:
	atirador.mecanicas.aplicar_extra(alvos, de, membro, id)


func _explodir(ponto: Vector3, raio: float, dano: float, cor: Color, id: String) -> void:
	var alvos := {}
	atirador._explodir(ponto, raio, dano, alvos, cor)
	for z in alvos:
		if _chefe(z):
			alvos[z]["dano"] *= DANO_CHEFE
			for r in alvos[z]["regioes"]:
				alvos[z]["regioes"][r] *= DANO_CHEFE
	_bater(alvos, ponto, 1.0, id)


## Buraco negro onde a mira bate (até 9 m): suga por 6 s ferindo bem pouco e explode no fim.
## É mais espetáculo que força: dura bastante e dá pouco dano.
func _buraco(a: Dictionary) -> void:
	const RAIO := 7.0
	const DURA := 6.0
	const PASSO := 0.3
	var olho := _olho()
	var fim := olho + _frente() * 9.0
	var q := PhysicsRayQueryParameters3D.create(olho, fim, Atirador.MASCARA_TIRO, [atirador.jogador.get_rid()])
	var r := atirador.get_world_3d().direct_space_state.intersect_ray(q)
	var centro: Vector3 = r.get("position", fim)
	# desce até o chão
	centro += (r.get("normal", Vector3.ZERO) as Vector3) * 0.4
	q = PhysicsRayQueryParameters3D.create(centro, centro - Vector3.UP * 5.0, Atirador.MASCARA_GOLPE, [atirador.jogador.get_rid()])
	r = atirador.get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty() and not (r["collider"] as Object).has_meta("boneco"):
		centro = r["position"] + Vector3.UP * 0.7
	var cor: Color = FICHAS["biatrix"]["cor"]
	_fx("palavra", olho + _frente() * 3.0 + Vector3.UP * 0.85, Vector3.ZERO, 1.0, cor, "BURACO VERDE!")
	atirador._febre_curta = DURA
	if atirador._turbinada:
		atirador._turbinada.disparar()
	atirador._tocar("buraco_longo")
	var voo := atirador.mecanicas.abrir_buraco(centro, RAIO, DURA, 0.72)
	for i in roundi(DURA / PASSO):
		_depois(voo + PASSO * i, func() -> void:
			atirador._trauma = minf(atirador._trauma + 0.07, 0.5)
			atirador.mecanicas.puxar(centro, RAIO, 8.0, 0.7)
			var alvos := {}
			for z in atirador.mecanicas.perto(centro, 2.6, 24):
				_somar(alvos, z, _dano(a, z) * 0.02, "tronco", centro)
			_bater(alvos, centro, 0.0, "biatrix"))
	_depois(voo + DURA, func() -> void:
		atirador._tocar("buraco_estoura", 0.85, 2.0)
		_explodir(centro, 5.0, float(a["dano"]) * float(FICHAS["biatrix"]["dano"]), cor, "biatrix"))


## Partida Relâmpago: um raio salta entre as criaturas e, em cada uma, outro cai do alto.
func _partida(a: Dictionary) -> bool:
	var lista := _alvos(18.0, 0.2, 1)
	if lista.is_empty():
		return false
	_fx("palavra", _olho() + _frente() * 3.0 + Vector3.UP * 0.85, Vector3.ZERO, 1.0, FICHAS["pingpong"]["cor"], "PARTIDA RELÂMPAGO!")
	atirador._tocar("pp_carga", 1.0, -3.0)
	atirador._febre_curta = 0.6
	_depois(0.22, func() -> void: _saltar(a, atirador._cano.global_position, lista[0], 0, {}))
	return true


## O raio vai para a criatura menos acertada por perto; sem outra por perto, volta para as pistolas e
## salta de novo. n = quantos saltos já deu. A tempestade começa calma e acelera.
func _saltar(a: Dictionary, de: Vector3, alvo: Variant, n: int, vezes: Dictionary) -> void:
	const SALTOS := 14
	var pistolas := atirador._turbinada as ModeloPingpongTurbo
	var qual := n % 2
	var acertou := _vale(alvo)
	var ultima := n == SALTOS - 1
	var ponto: Vector3 = alvo.centro() + Vector3.UP * 0.2 if acertou else _olho() + _frente() * 0.6 - Vector3.UP * 0.2
	atirador._febre_curta = 0.6
	_fx("descarga", de, ponto, 0.0, Color.WHITE, "%d|1" % qual)
	if pistolas:
		pistolas.descarregar(qual)
		# as duas pistolas trocam uma faísca; só quem joga vê
		if atirador._fx:
			atirador._fx.mostrar("descarga", pistolas.pistolas[qual].to_global(pistolas.boca()),
				pistolas.pistolas[1 - qual].to_global(pistolas.boca()), 0.0, Color.WHITE, "%d|3" % qual)
	atirador._tocar("pp_raio_ping" if qual == 0 else "pp_raio_pong", 0.95 + 0.03 * n, -6.0)
	if acertou:
		_fx("descarga", _teto(ponto), ponto, 0.0, Color.WHITE, "%d|2" % qual)
		atirador._tocar("pp_trovao", 0.8 if ultima else randf_range(1.0, 1.25), 0.0 if ultima else -7.0)
		var alvos := {}
		_somar(alvos, alvo, _dano(a, alvo), "tronco", de)
		_bater(alvos, de, 1.0, "pingpong")
		vezes[alvo.get_instance_id()] = int(vezes.get(alvo.get_instance_id(), 0)) + 1
		atirador._trauma = minf(atirador._trauma + (0.3 if ultima else 0.08), 0.6)
		if ultima:
			_fx("anel", ponto, Vector3.ZERO, 2.4, Color("#C9FFF0"))
	if not ultima:
		_depois(lerpf(0.26, 0.11, float(n) / (SALTOS - 1)), func() -> void:
			_saltar(a, ponto, _proximo_do_raio(alvo, ponto, vezes), n + 1, vezes))


## De onde o raio cai: 9 m acima, ou o teto se houver um antes.
func _teto(ponto: Vector3) -> Vector3:
	var alto := ponto + Vector3(randf_range(-1.2, 1.2), 9.0, randf_range(-1.2, 1.2))
	var q := PhysicsRayQueryParameters3D.create(ponto + Vector3.UP * 1.0, alto, 1)
	var r := atirador.get_world_3d().direct_space_state.intersect_ray(q)
	return alto if r.is_empty() or (r["collider"] as Object).has_meta("boneco") else r["position"]


func _proximo_do_raio(alvo: Variant, ponto: Vector3, vezes: Dictionary) -> Variant:
	var melhor: Variant = null
	var md := INF
	for b in get_tree().get_nodes_in_group("bonecos"):
		if is_same(b, alvo) or not _vale(b):
			continue
		var d: float = b.centro().distance_to(ponto)
		if d > 9.0:
			continue
		d += 100.0 * int(vezes.get(b.get_instance_id(), 0))
		if d < md and _livre(ponto, b.centro() + Vector3.UP * 0.2):
			md = d
			melhor = b
	return melhor


func _onda_de_fibra(a: Dictionary) -> void:
	const PASSOS := 8
	const PASSO := 2.0
	const T := 0.07
	var dir := _frente_plana()
	var de := _chao() + Vector3.UP * 0.75
	var cor: Color = FICHAS["katana"]["cor"]
	var fim := de
	var cortados := {}
	atirador.mecanicas.comecar_onda()
	atirador.golpe_nome = "esquerda_direita"
	atirador._golpe_t = 0.0
	atirador._febre_curta = 1.6
	atirador._golpe_acertou = true
	for i in PASSOS:
		var p := de + dir * PASSO * (i + 1)
		if not _livre(fim, p):
			break
		var ini := fim
		fim = p
		_depois(T * i, func() -> void: _cortar_trecho(a, ini, p, dir, cortados))
	_fx("morcego", de, fim, maxf(de.distance_to(fim) / PASSO * T, 0.1), cor)
	_fx("palavra", _olho() + _frente() * 3.0 + Vector3.UP * 0.85, Vector3.ZERO, 1.0, cor, "SWISH!")
	atirador._tocar("faca", 0.6)
	atirador._tocar("latencia_piu", 0.7, -6.0)


func _cortar_trecho(a: Dictionary, de: Vector3, ate: Vector3, dir: Vector3, cortados: Dictionary) -> void:
	var alvos := {}
	for b in get_tree().get_nodes_in_group("bonecos"):
		if not _vale(b) or cortados.has(b.get_instance_id()):
			continue
		var c: Vector3 = b.centro()
		var p := Geometry3D.get_closest_point_to_segment(Vector3(c.x, de.y, c.z), de, ate)
		if Vector2(c.x - p.x, c.z - p.z).length() > 1.9 or absf(c.y - de.y) > 1.6:
			continue
		cortados[b.get_instance_id()] = true
		_somar(alvos, b, _dano(a, b), "tronco", c - dir)
		_empurrar(b, dir, 5.0)
	if alvos.is_empty():
		return
	_sangrar(alvos)
	_bater(alvos, de, 1.0, "katana")
	atirador.mecanicas._beber(alvos)
	atirador.mecanicas.cortou_na_onda(alvos.size())


## Fogo azul por alguns segundos (LancaChamas olha se o modo está ligado), e um anel de fogo em volta.
func _sopro_do_dragao(a: Dictionary) -> void:
	atirador.municao[atirador.indice]["pente"] = int(a["pente"])
	_modo("lanca_chamas", "SOPRO DO DRAGÃO!", "dragao_ruge", 1.0)
	for z in _alvos(4.0):
		_empurrar(z, z.global_position - atirador.jogador.global_position, 5.0)
		atirador.lanca.acender(z, float(a["dano"]), 0)


## O ponteiro arrasta um retângulo sobre a horda, a janela pergunta "Excluir seleção?" e ele clica em "Sim".
func _selecionar(a: Dictionary) -> bool:
	var lista := _alvos(20.0, 0.45, 12)
	if lista.is_empty():
		return false
	atirador._febre_curta = 1.2
	# o retângulo cobre todos os escolhidos, visto daqui
	var cam := atirador.jogador.camera.global_transform
	var caixa := AABB(cam.affine_inverse() * lista[0].centro(), Vector3.ZERO)
	for z in lista:
		caixa = caixa.expand(cam.affine_inverse() * z.centro())
	var meio := cam * caixa.get_center()
	var longe := maxf(-caixa.get_center().z, 1.5)
	var medida := Vector3(minf(caixa.size.x * 0.5 + 0.7, longe * 0.85), minf(caixa.size.y * 0.5 + 1.1, longe * 0.45), 0)
	atirador._mostrar_a_todos("_fx_mouse", ["arrasta", null, meio, medida])
	atirador._tocar("mouse_clique", 0.8, -3.0)
	for i in lista.size():
		var alvo: Variant = lista[i]
		_depois(0.06 + 0.022 * i, func() -> void:
			if _vale(alvo):
				atirador._mostrar_a_todos("_fx_mouse", ["marca", alvo, Vector3.ZERO, Vector3(1.0, 0, 0)])
				atirador._tocar("mouse_clique", 1.0 + 0.04 * i, -7.0))
	_depois(SelecaoMouse.ABRE_JANELA, func() -> void:
		# acima da mira, na distância da horda
		var olho := atirador.jogador.camera.global_transform
		var perto := clampf(longe, 2.5, 9.0)
		atirador._mostrar_a_todos("_fx_mouse", ["janela", null, olho * Vector3(0, perto * 0.27, -perto), Vector3(perto * 0.44, 0, 0)])
		atirador._tocar("latencia_sim", 1.25, -8.0))
	_depois(SelecaoMouse.CLICA, func() -> void: atirador._tocar("mouse_clique", 1.25, 1.0))
	_depois(SelecaoMouse.EXCLUI, func() -> void:
		var alvos := {}
		for z in lista:
			if _vale(z):
				_somar(alvos, z, _dano(a, z))
				atirador._mostrar_a_todos("_fx_mouse", ["apaga", z, z.centro() + Vector3.UP * 0.1, Vector3.ZERO])
		atirador._tocar("explosao", 1.5, -5.0)
		_sangrar(alvos)
		_bater(alvos, _olho(), 0.0, "mouse_bumerangue"))
	return true


## Uma parede de café corre 14 m pelo chão: carrega quem está na frente, larga caído e deixa poças.
func _onda_de_cafe(a: Dictionary) -> void:
	const LONGE := 14.0
	const DURA := 1.15
	const PASSO := 0.05
	var frente := _frente_plana()
	var lado := frente.cross(Vector3.UP)
	var de := atirador.jogador.global_position + frente * 1.3 + Vector3.UP * 0.03
	# para na primeira parede
	var q := PhysicsRayQueryParameters3D.create(de + Vector3.UP * 0.6 - frente * 1.3, de + Vector3.UP * 0.6 + frente * LONGE,
		Atirador.MASCARA_GOLPE, [atirador.jogador.get_rid()])
	var r := atirador.get_world_3d().direct_space_state.intersect_ray(q)
	var anda := LONGE
	if not r.is_empty() and not (r["collider"] as Object).has_meta("boneco"):
		anda = maxf(de.distance_to(r["position"] - Vector3.UP * 0.6) - 0.5, 0.6)
	var dura := maxf(DURA * anda / LONGE, 0.3)
	var ate := de + frente * anda
	_fx("palavra", _olho() + _frente() * 3.0 + Vector3.UP * 0.85, Vector3.ZERO, 1.0, FICHAS["cafeteira"]["cor"], "ONDA DE CAFÉ!")
	_fx("cafe_onda", de, ate, dura, Color.WHITE)
	atirador._tocar("cafe_onda")
	atirador._febre_curta = dura
	atirador._arremesso_cafe = 1.0
	var cafe := atirador._efeito_cafe
	var lance := cafe.novo_lance(0.0)
	lance.ate += dura
	var feridos := {}
	for i in ceili(dura / PASSO) + 1:
		_depois(PASSO * i, func() -> void:
			var meio := de.lerp(ate, minf(PASSO * i / dura, 1.0))
			var alvos := {}
			for b in get_tree().get_nodes_in_group("bonecos"):
				if not _vale(b):
					continue
				var d: Vector3 = b.global_position - meio
				if absf(d.y) > 1.2 or absf(d.dot(lado)) > OndaCafe.LARGURA * 0.5 + 0.2 or d.dot(frente) > 1.1 or d.dot(frente) < -0.9:
					continue
				if not _livre(meio + Vector3.UP * 0.6, b.centro()):
					continue
				if not _chefe(b) and b is Zumbi and not b.fixo:
					b.empurrao = frente * 9.0 + lado * d.dot(lado) * 0.6
				if not feridos.has(b):
					feridos[b] = true
					_somar(alvos, b, _dano(a, b), "tronco", meio)
			_bater(alvos, meio, 0.0, "cafeteira")
			for b in alvos:
				if _vale(b):
					cafe.derrubar(b, meio - frente, false, lance, 1)
			if i % 6 == 3 and meio.distance_to(de) > 3.0:  # nenhuma embaixo de quem soltou
				atirador.poca_da_onda(meio))


## O cabo dá curto em todo mundo em volta: param de caçar os jogadores e se batem. Quem trabalha para
## alguém continua trabalhando; chefe não entra na briga, mas apanha.
func _briga_geral(a: Dictionary) -> bool:
	var h: Horda = atirador.horda
	if h == null:
		return false
	var meu := atirador.jogador.global_position
	var lista: Array[Zumbi] = []
	var chefes := 0
	for z in h.vivos:
		if not _vale(z) or z.global_position.distance_to(meu) > RAIO_BRIGA:
			continue
		if ServicoChicote.pode(z):
			lista.append(z)
		elif _chefe(z):
			chefes += 1
	if lista.is_empty() or lista.size() + chefes < 2:
		return false  # sozinha ela não tem com quem brigar
	var cor: Color = FICHAS["chicote_rede"]["cor"]
	var de: Vector3 = atirador._saida_chicote()
	_modo("chicote_rede", "BRIGA GERAL!", "chicote_estalo", 0.7)
	_fx("anel", _chao(), Vector3.ZERO, RAIO_BRIGA, ServicoChicote.VERMELHO)
	atirador._tocar("chicote_plugue", 0.8)
	for i in lista.size():
		if i < 8:
			_fx("cabo", de, lista[i].centro(), 0.0, cor)
		ServicoChicote.pedir(lista[i], ServicoChicote.Modo.BRIGA, Turbo.nivel(a))
	return true


func _lag(a: Dictionary) -> void:
	const RAIO := 14.0
	var cor: Color = FICHAS["latencia_zero"]["cor"]
	_fx("anel", _chao() + Vector3.UP * 0.5, Vector3.ZERO, RAIO, cor)
	atirador._tocar("latencia_piu", 0.45)
	var alvos := {}
	for z in _alvos(RAIO):
		_somar(alvos, z, _dano(a, z))
		_atordoar(z, CONGELA)
		if not _chefe(z):
			_fx("palavra", z.centro() + Vector3.UP * 0.75, Vector3.ZERO, 1.0, cor, "LAG")
	_bater(alvos, _olho(), 0.0, "latencia_zero")


func _varredura(a: Dictionary) -> void:
	const RAIO := 8.5
	var cor: Color = FICHAS["fibra_laser"]["cor"]
	_fx("varredura", atirador.jogador.global_position + Vector3.UP * EfeitoEspecial.ALTURA_VARREDURA, Vector3.ZERO, RAIO, cor)
	atirador._tocar("latencia_piu", 0.6)
	var frente := _frente_plana()
	for alvo in _alvos(RAIO):
		# leva o corte quando o feixe passa por ele
		var ang := fposmod(frente.signed_angle_to((alvo.centro() - _olho()).slide(Vector3.UP), Vector3.UP), TAU)
		var z: Variant = alvo
		_depois(0.42 * ang / TAU, func() -> void:
			if not _vale(z):
				return
			var alvos := {}
			for perna in ["perna_e", "perna_d"]:
				_somar(alvos, z, _dano(a, z), perna if z is Zumbi else "tronco")
			_sangrar(alvos)
			_bater(alvos, _olho(), 2.0, "fibra_laser"))


func _ctrl_alt_del(a: Dictionary) -> void:
	var cor: Color = FICHAS["teclado_mecanico"]["cor"]
	var teclas := ["CTRL", "ALT", "DEL!"]
	for i in 3:
		_depois(0.24 * i, func() -> void:
			var raio := 5.0 + 2.0 * i
			if atirador._teclado:
				atirador._teclado.soltar_teclas()
			_fx("onda", _chao() + Vector3.UP * 0.7, _chao() + Vector3.UP * 0.7 + _frente_plana() * raio, 0.22, cor)
			_fx("palavra", _olho() + _frente() * 3.0 + Vector3(0, 1.1 - 0.27 * i, 0), Vector3.ZERO, 1.0,
				Color("#FF8E97") if i == 2 else cor, teclas[i])
			atirador._tocar("teclado_impacto", 1.2 - 0.2 * i)
			var alvos := {}
			for z in _alvos(raio, 0.35):
				_somar(alvos, z, _dano(a, z) * (2.0 if i == 2 else 1.0))
				_empurrar(z, _frente_plana(), 4.0 + 3.0 * i)
				if z is Zumbi:
					z.marcar_teclado()
			_sangrar(alvos)
			_bater(alvos, _olho(), 0.0, "teclado_mecanico"))
	atirador.encher_bonus_teclado()


func _demissao(a: Dictionary) -> bool:
	var cor: Color = FICHAS["carimbo_demitido"]["cor"]
	var n := 0
	for z in _alvos(9.0, -1.0, 12):
		if atirador.demitir(z, z.centro() + Vector3.UP * 0.2, z.centro().direction_to(_olho()), "tronco",
				float(a["dano"]) * (DANO_CHEFE if _chefe(z) else 1.0), float(a["explosao"]), 0.12 * n):
			n += 1
	if n == 0:
		return false
	_fx("anel", _chao() + Vector3.UP * 0.6, Vector3.ZERO, 9.0, cor)
	_fx("palavra", _olho() + _frente() * 3.0 + Vector3.UP * 0.85, Vector3.ZERO, 1.0, cor, "TODOS NA RUA!")
	atirador._tocar("carimbo_tum", 0.7)
	return true
