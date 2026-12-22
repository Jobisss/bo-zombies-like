class_name EspeciaisArmas
extends Node
## Ataques especiais (tecla G): cada arma com o 2º turbo tem o seu, com espera própria.
## O dano passa sempre pelo Atirador (_aplicar_alvos), então pontos, sangue e multiplayer valem
## como em qualquer tiro. O desenho passa por Atirador._mostrar_a_todos("_fx_especial", ...).
## Chefes levam DANO_CHEFE do dano e não são presos, puxados nem congelados.

const DANO_CHEFE := 0.5
## Quanto do dano da arma cada golpe do especial dá, a espera (s) e o que ele faz.
const FICHAS := {
	"pistola": {"nome": "Rajada RD", "desc": "8 tiros na cabeça de quem está na frente", "espera": 20.0, "dano": 5.0, "cor": Color("#9ED9B0")},
	"smg": {"nome": "Flood de Ping", "desc": "5 s atirando em dobro sem gastar bala", "espera": 30.0, "dano": 1.0, "cor": Color("#8DB8F2")},
	"lutogun": {"nome": "Último Adeus", "desc": "por 7 s, quem morre explode", "espera": 30.0, "dano": 6.0, "cor": Color("#CDBFE0")},
	"biatrix": {"nome": "Tempestade Verde", "desc": "6 explosões em linha reta", "espera": 35.0, "dano": 0.4, "cor": Color("#74FF38")},
	"escopta": {"nome": "Volta Completa", "desc": "tiro em volta que joga todo mundo longe", "espera": 20.0, "dano": 6.0, "cor": Color("#F59A9E")},
	"pingpong": {"nome": "Partida Relâmpago", "desc": "a bola quica em 14 criaturas", "espera": 22.0, "dano": 4.0, "cor": Color("#74D4AA")},
	"katana": {"nome": "Onda de Fibra", "desc": "corte que voa 16 m e atravessa tudo", "espera": 18.0, "dano": 5.0, "cor": Color("#A9B0F2")},
	"grampeador": {"nome": "Tudo Grampeado", "desc": "prende todo mundo em volta", "espera": 25.0, "dano": 4.0, "cor": Color("#A6CCF4")},
	"mouse_bumerangue": {"nome": "Selecionar Tudo", "desc": "seleciona até 12 e deleta", "espera": 25.0, "dano": 8.0, "cor": Color("#C59BE8")},
	"cafeteira": {"nome": "Bule Cheio", "desc": "6 copos de uma vez", "espera": 25.0, "dano": 1.5, "cor": Color("#DAB38A")},
	"chicote_rede": {"nome": "Puxão Geral", "desc": "puxa e deixa tonto quem está na frente", "espera": 22.0, "dano": 4.0, "cor": Color("#91CFEB")},
	"latencia_zero": {"nome": "Lag Geral", "desc": "congela todo mundo em volta por 4,5 s", "espera": 30.0, "dano": 1.5, "cor": Color("#A7E3CC")},
	"fibra_laser": {"nome": "Varredura", "desc": "giro de laser que corta as pernas", "espera": 25.0, "dano": 1.7, "cor": Color("#FF94C9")},
	"teclado_mecanico": {"nome": "Ctrl + Alt + Del", "desc": "3 ondas de choque para a frente", "espera": 22.0, "dano": 1.2, "cor": Color("#B9A6DA")},
	"carimbo_demitido": {"nome": "Demissão em Massa", "desc": "demite até 12 de uma vez", "espera": 40.0, "dano": 1.0, "cor": Color("#E65761")},
}
const T_FLOOD := 5.0
const T_ADEUS := 7.0
const CONGELA := 4.5
const TONTO_PUXAO := 2.5
const MAX_ADEUS := 12

var atirador: Atirador
## id -> segundos que faltam para usar de novo
var esperas: Dictionary = {}
## Especial com duração (Metralhaping e LutoGun): id e quanto falta.
var modo_id := ""
var modo_t := 0.0
## Golpes marcados para daqui a pouco: [{t, f}]
var _fila: Array = []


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
		"pistola": saiu = _rajada(a)
		"smg": _flood(a)
		"lutogun": _adeus()
		"biatrix": _tempestade(a)
		"escopta": _volta_completa(a)
		"pingpong": saiu = _partida(a)
		"katana": _onda_de_fibra(a)
		"grampeador": _grampear_tudo(a)
		"mouse_bumerangue": saiu = _selecionar(a)
		"cafeteira": _bule_cheio(a)
		"chicote_rede": saiu = _puxao(a)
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
func _rajada(a: Dictionary) -> bool:
	var lista := _alvos(30.0, 0.35, 8)
	if lista.is_empty():
		return false
	_fx("palavra", _olho() + _frente() * 3.0 + Vector3.UP * 0.85, Vector3.ZERO, 1.0, FICHAS["pistola"]["cor"], "RAJADA RD!")
	for i in 8:
		var alvo: Variant = lista[i % lista.size()]
		_depois(0.07 * i, func() -> void:
			if not _vale(alvo):
				return
			var alvos := {}
			_somar(alvos, alvo, _dano(a, alvo), "cabeca")
			_fx("raio", atirador._cano.global_position, alvos[alvo]["ponto"], 0.05, FICHAS["pistola"]["cor"])
			atirador._kick += 0.03
			atirador._tocar("pistola", 1.0 + 0.05 * i)
			atirador._aplicar_alvos(alvos, _olho(), 1.0, "pistola"))
	return true


func _flood(a: Dictionary) -> void:
	modo_id = "smg"
	modo_t = T_FLOOD
	atirador.municao[atirador.indice]["pente"] = int(a["pente"])
	_fx("palavra", _olho() + _frente() * 3.0 + Vector3.UP * 0.85, Vector3.ZERO, 1.0, FICHAS["smg"]["cor"], "FLOOD!")
	atirador._tocar("latencia_piu", 0.8)


func _adeus() -> void:
	modo_id = "lutogun"
	modo_t = T_ADEUS
	_fx("palavra", _olho() + _frente() * 3.0 + Vector3.UP * 0.85, Vector3.ZERO, 1.0, FICHAS["lutogun"]["cor"], "ADEUS!")
	atirador._tocar("carimbo_tum", 0.6)


## O Atirador avisa cada abate da LutoGun: durante o Último Adeus o corpo explode, e quem morre na
## explosão explode também.
func abateu(id: String, ponto: Vector3) -> void:
	if id != "lutogun" or not ativo("lutogun") or _fila.size() >= MAX_ADEUS:
		return
	var a: Dictionary = atirador.armas[atirador.indice_de("lutogun")]
	_depois(0.12, func() -> void:
		var raio := 3.0
		_fx("anel", ponto, Vector3.ZERO, raio, FICHAS["lutogun"]["cor"])
		_explodir(ponto, raio, float(a["dano"]) * float(FICHAS["lutogun"]["dano"]), Atirador.COR_CLARAO, "lutogun"))


func _explodir(ponto: Vector3, raio: float, dano: float, cor: Color, id: String) -> void:
	var alvos := {}
	atirador._explodir(ponto, raio, dano, alvos, cor)
	for z in alvos:
		if _chefe(z):
			alvos[z]["dano"] *= DANO_CHEFE
			for r in alvos[z]["regioes"]:
				alvos[z]["regioes"][r] *= DANO_CHEFE
	atirador._aplicar_alvos(alvos, ponto, 1.0, id)


func _tempestade(a: Dictionary) -> void:
	var dir := _frente_plana()
	var de := _chao() + Vector3.UP * 0.7
	var cor: Color = FICHAS["biatrix"]["cor"]
	_fx("palavra", _olho() + _frente() * 3.0 + Vector3.UP * 0.85, Vector3.ZERO, 1.0, cor, "TEMPESTADE!")
	var antes := de
	for i in 6:
		var p := de + dir * (3.0 + 2.6 * i)
		if not _livre(antes, p):
			break
		antes = p
		_depois(0.13 * i, func() -> void:
			_fx("raio", p + Vector3.UP * 5.0, p, 0.18, cor)
			_fx("anel", p - Vector3.UP * 0.6, Vector3.ZERO, 3.0, cor)
			_explodir(p, 3.5, float(a["dano"]) * float(FICHAS["biatrix"]["dano"]), cor, "biatrix"))


func _volta_completa(a: Dictionary) -> void:
	const RAIO := 7.5
	var cor: Color = FICHAS["escopta"]["cor"]
	_fx("anel", _chao() + Vector3.UP * 0.8, Vector3.ZERO, RAIO, cor)
	_fx("palavra", _olho() + _frente() * 3.0 + Vector3.UP * 0.85, Vector3.ZERO, 1.0, cor, "BLAM!")
	atirador._tocar("escopeta", 0.8)
	atirador._tocar("explosao", 1.2, -4.0)
	atirador._kick += 0.15
	var alvos := {}
	for z in _alvos(RAIO):
		var fora: Vector3 = z.centro() - _olho()
		_somar(alvos, z, _dano(a, z) * (1.0 - 0.5 * fora.length() / RAIO))
		_empurrar(z, fora, 14.0)
	_sangrar(alvos)
	atirador._aplicar_alvos(alvos, _olho(), 1.5, "escopta")


func _partida(a: Dictionary) -> bool:
	var lista := _alvos(18.0, 0.2, 1)
	if lista.is_empty():
		return false
	_quicar(a, atirador._cano.global_position, lista[0], 0, {})
	return true


## A bola vai para a criatura menos acertada por perto; sem outra por perto, volta para a raquete e bate de novo.
func _quicar(a: Dictionary, de: Vector3, alvo: Variant, n: int, vezes: Dictionary) -> void:
	if n >= 14:
		return
	var cor := Color("#74D4AA") if n % 2 == 0 else Color("#C8A2EA")
	var ponto := _olho() + _frente() * 0.6 - Vector3.UP * 0.2
	if _vale(alvo):
		var alvos := {}
		_somar(alvos, alvo, _dano(a, alvo), "tronco", de)
		ponto = alvos[alvo]["ponto"]
		atirador._aplicar_alvos(alvos, de, 1.0, "pingpong")
		vezes[alvo.get_instance_id()] = int(vezes.get(alvo.get_instance_id(), 0)) + 1
	_fx("raio", de, ponto, 0.06, cor)
	atirador._tocar("pistola", 1.5 if n % 2 == 0 else 1.25, -3.0)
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
	_depois(0.09, func() -> void: _quicar(a, ponto, melhor, n + 1, vezes))


func _onda_de_fibra(a: Dictionary) -> void:
	const PASSOS := 8
	const PASSO := 2.0
	const T := 0.07
	var dir := _frente_plana()
	var de := _chao() + Vector3.UP * 0.75
	var cor: Color = FICHAS["katana"]["cor"]
	var fim := de
	var cortados := {}
	atirador.golpe_nome = "esquerda_direita"
	atirador._golpe_t = 0.0
	atirador._golpe_acertou = true
	for i in PASSOS:
		var p := de + dir * PASSO * (i + 1)
		if not _livre(fim, p):
			break
		var ini := fim
		fim = p
		_depois(T * i, func() -> void: _cortar_trecho(a, ini, p, dir, cortados))
	_fx("onda", de, fim, maxf(de.distance_to(fim) / PASSO * T, 0.1), cor)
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
	atirador._aplicar_alvos(alvos, de, 1.0, "katana")


func _grampear_tudo(a: Dictionary) -> void:
	const RAIO := 11.0
	var cor: Color = FICHAS["grampeador"]["cor"]
	_fx("anel", _chao(), Vector3.ZERO, RAIO, cor)
	_fx("palavra", _olho() + _frente() * 3.0 + Vector3.UP * 0.85, Vector3.ZERO, 1.0, cor, "TCHAC!")
	atirador._tchac = 1.0
	atirador._tocar("grampo", 0.7)
	var alvos := {}
	for z in _alvos(RAIO):
		_somar(alvos, z, _dano(a, z))
		atirador._soltar_grampo(atirador._cano.global_position, z.global_position + Vector3.UP * 0.1)
	_sangrar(alvos)
	atirador._aplicar_alvos(alvos, _olho(), 0.0, "grampeador")
	for z in alvos:
		if is_instance_valid(z) and z.has_method("grampear") and not z.morto and not _chefe(z):
			z.grampear(float(a.get("prende", 1.5)) * 1.8)


func _selecionar(a: Dictionary) -> bool:
	var lista := _alvos(20.0, 0.45, 12)
	if lista.is_empty():
		return false
	var cor: Color = FICHAS["mouse_bumerangue"]["cor"]
	for i in lista.size():
		var alvo: Variant = lista[i]
		_depois(0.04 * i, func() -> void:
			if _vale(alvo):
				_fx("palavra", alvo.centro() + Vector3.UP * 0.7, Vector3.ZERO, 1.0, cor, "✓")
				atirador._tocar("mouse_clique", 1.0 + 0.04 * i, -4.0))
	_depois(0.75, func() -> void:
		var alvos := {}
		for z in lista:
			if _vale(z):
				_somar(alvos, z, _dano(a, z))
				_fx("raio", alvos[z]["ponto"] + Vector3.UP * 2.5, alvos[z]["ponto"], 0.09, cor)
		_fx("palavra", _olho() + _frente() * 4.0 + Vector3.UP * 1.1, Vector3.ZERO, 1.0, Color("#FF8E97"), "DELETE!")
		atirador._tocar("explosao", 1.5, -5.0)
		_sangrar(alvos)
		atirador._aplicar_alvos(alvos, _olho(), 0.0, "mouse_bumerangue"))
	return true


func _bule_cheio(a: Dictionary) -> void:
	var olho := _olho()
	var fim := olho + _frente() * float(a["alcance"])
	var q := PhysicsRayQueryParameters3D.create(olho, fim, Atirador.MASCARA_TIRO, [atirador.jogador.get_rid()])
	var r := atirador.get_world_3d().direct_space_state.intersect_ray(q)
	var centro: Vector3 = r.get("position", fim)
	var de := olho + _frente() * 0.4 - Vector3.UP * 0.15
	_fx("palavra", olho + _frente() * 3.0 + Vector3.UP * 0.85, Vector3.ZERO, 1.0, FICHAS["cafeteira"]["cor"], "SPLASH!")
	atirador._arremesso_cafe = 1.0
	atirador._tocar("cafe_apito", 1.2, -8.0)
	for i in EfeitoCafe.MAX_COPOS:
		var volta := Vector3.ZERO if i == 0 else Vector3.FORWARD.rotated(Vector3.UP, TAU * i / float(EfeitoCafe.MAX_COPOS - 1)) * 2.1
		_depois(0.06 * i, func() -> void:
			atirador._lancar_copo(de, centro + volta, float(a["dano"]) * float(FICHAS["cafeteira"]["dano"]), float(a["queimadura"])))


func _puxao(a: Dictionary) -> bool:
	var lista := _alvos(12.0, 0.4, 8)
	if lista.is_empty():
		return false
	var cor: Color = FICHAS["chicote_rede"]["cor"]
	var de: Vector3 = atirador._saida_chicote()
	var alvos := {}
	for z in lista:
		_somar(alvos, z, _dano(a, z))
		_fx("raio", de, alvos[z]["ponto"], 0.05, cor)
	_fx("palavra", _olho() + _frente() * 3.0 + Vector3.UP * 0.85, Vector3.ZERO, 1.0, cor, "CONECTA!")
	atirador._tocar("chicote_estalo", 0.8)
	atirador._tocar("chicote_plugue", 0.9)
	atirador._aplicar_alvos(alvos, _olho(), 0.0, "chicote_rede")
	for z in lista:
		if _vale(z) and z is Zumbi and not _chefe(z):
			z.iniciar_puxao_chicote(atirador.jogador)
			_atordoar(z, TONTO_PUXAO)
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
	atirador._aplicar_alvos(alvos, _olho(), 0.0, "latencia_zero")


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
			atirador._aplicar_alvos(alvos, _olho(), 2.0, "fibra_laser"))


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
			atirador._aplicar_alvos(alvos, _olho(), 0.0, "teclado_mecanico"))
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
