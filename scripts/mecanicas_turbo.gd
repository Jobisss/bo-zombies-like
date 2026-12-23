class_name MecanicasTurbo
extends Node
## O que cada arma passa a fazer com o 2º turbo (a parte que não é o especial da tecla G).
## O Atirador chama antes() e depois() em volta de cada dano (_aplicar_alvos). O dano extra sai
## pelo mesmo _aplicar_alvos com "extra" ligado, para uma mecânica não disparar outra sem fim.
## Os desenhos vão por _mostrar_a_todos, então os amigos também veem.

const MARCA_TEMPO := 5.0
const MARCA_VEZES := 1.4
const VIDA_POR_CORTE := 3.0
const VIDA_MAX_CORTE := 12.0
## Com a Onda de Fibra (G) cada criatura cortada devolve mais.
const VIDA_POR_ONDA := 6.0
const VIDA_MAX_ONDA := 40.0
const FEBRE_VEZES := 1.5
const ALMA_ALCANCE := 11.0
const ALMA_DANO := 4.0
const QUIQUE_ALCANCE := 7.0
const QUIQUE_DANO := 0.6
const ELO_ALCANCE := 12.0
const ELO_DANO := 0.3
const ECO_ATRASO := 0.9
const ECO_DANO := 0.6
const FEIXE_ALCANCE := 6.0
const FEIXE_DANO := 0.5
const TECLA_ALCANCE := 14.0
const TECLA_DANO := 0.5
## O buraco negro da BIATRIX fica aberto isto antes de estourar, puxando a cada SUCCAO_PASSO.
const SUCCAO_ATRASO := 0.75
const SUCCAO_PASSO := 0.15
const POCA_CURA := 5.0
const POCA_VEL := 1.25
## Demissão mata na hora: poucos por carimbada para não limpar a sala.
const MAX_CONTAGIO := 2
const LETRAS := ["W", "A", "S", "D", "Q", "E", "R", "F"]

var atirador: Atirador
## Dano que veio de uma mecânica ou de um especial: não gera mais efeitos.
var extra := false
## Multiplicador de velocidade por pisar no próprio café.
var vel := 1.0
var _marcados := {}  # criatura -> segundos que faltam
var _t := 0.0
var _t_elo := 0.0
var _t_poca := 0.0
var _almas := 0
var _cura_onda := 0.0


func limpar() -> void:
	_marcados.clear()
	vel = 1.0
	_almas = 0


func _tem(id: String) -> bool:
	var i := atirador.indice_de(id)
	return i >= 0 and Turbo.no_maximo(atirador.armas[i])


func _process(dt: float) -> void:
	_t += dt
	for z in _marcados.keys():
		_marcados[z] -= dt
		if _marcados[z] <= 0.0 or not is_instance_valid(z):
			_marcados.erase(z)
	_no_cafe(dt)


static func _vezes(info: Dictionary, v: float) -> void:
	info["dano"] *= v
	for r in info["regioes"]:
		info["regioes"][r] *= v


# ------------------------------------------------------------------ ganchos do Atirador
func antes(id: String, alvos: Dictionary) -> void:
	var febre := id == "pistola" and atirador.especiais.ativo("pistola")
	for z in alvos:
		if febre:
			_vezes(alvos[z], FEBRE_VEZES)
		if _marcados.has(z):
			_vezes(alvos[z], MARCA_VEZES)


## mortes: pontos de quem morreu neste golpe.
func depois(id: String, alvos: Dictionary, mortes: Array) -> void:
	if alvos.is_empty() or not _tem(id):
		return
	if id == "pistola":
		for p in mortes:
			_fx("moedas", p, p, 0.0, Color.WHITE)
		if not mortes.is_empty():
			atirador._tocar("moedas", randf_range(0.95, 1.08), -5.0)
		return
	if id == "pingpong" and atirador._turbinada is ModeloPingpongTurbo and not mortes.is_empty():
		atirador._turbinada.pontuar(mortes.size())
	if id == "lutogun":
		if not extra:
			for p in mortes:
				_soltar_alma(p)
		return
	if id == "mouse_bumerangue":
		_marcar(alvos)
		return
	if extra:
		return
	match id:
		"katana":
			_beber(alvos)
			_roubar_vida(minf(VIDA_POR_CORTE * alvos.size(), VIDA_MAX_CORTE))
		"pingpong": _quicar(alvos)
		"grampeador": _elo(alvos)
		"chicote_rede": _dividir_cabo(alvos)
		"latencia_zero": _eco(alvos)
		"fibra_laser": _dividir_feixe(alvos)


# ------------------------------------------------------------------ ajudantes
func _fx(tipo: String, a: Vector3, b: Vector3, valor: float, cor: Color, texto := "") -> void:
	atirador._mostrar_a_todos("_fx_especial", [tipo, a, b, valor, cor, texto])


func _cor(id: String) -> Color:
	return EspeciaisArmas.FICHAS[id]["cor"]


## Criaturas vivas até "raio" m do ponto, com caminho livre, das mais perto para as mais longe.
func perto(ponto: Vector3, raio: float, maximo: int, menos: Array = []) -> Array:
	var achados := []
	for b in get_tree().get_nodes_in_group("bonecos"):
		if b in menos or not EspeciaisArmas._vale(b):
			continue
		var d: float = b.centro().distance_to(ponto)
		if d < raio:
			achados.append([d, b])
	achados.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var lista := []
	for x in achados:
		if lista.size() >= maximo:
			break
		if atirador.especiais._livre(ponto, x[1].centro() + Vector3.UP * 0.25):
			lista.append(x[1])
	return lista


func bater(id: String, z: Variant, dano: float, de: Vector3, membro := 0.0) -> void:
	if not EspeciaisArmas._vale(z) or dano <= 0.0:
		return
	var alvos := {}
	var c: Vector3 = z.centro() + Vector3.UP * 0.2
	Atirador._somar_alvo(alvos, z, "tronco", dano, c, de.direction_to(c))
	aplicar_extra(alvos, de, membro, id)


func aplicar_extra(alvos: Dictionary, de: Vector3, membro: float, id: String) -> void:
	var antes_era := extra
	extra = true
	atirador._aplicar_alvos(alvos, de, membro, id)
	extra = antes_era


# ------------------------------------------------------------------ uma por arma
## LutoGun: a alma de quem morreu voa até a criatura mais perto.
func _soltar_alma(ponto: Vector3) -> void:
	if _almas >= 14:
		return
	var lista := perto(ponto, ALMA_ALCANCE, 1)
	if lista.is_empty():
		return
	var alvo: Variant = lista[0]
	var destino: Vector3 = alvo.centro() + Vector3.UP * 0.2
	var tempo := clampf(ponto.distance_to(destino) / 14.0, 0.18, 0.6)
	_almas += 1
	_fx("alma", ponto + Vector3.UP * 0.4, destino, tempo, _cor("lutogun"))
	var dano := float(atirador.armas[atirador.indice_de("lutogun")]["dano"]) * ALMA_DANO
	atirador.especiais._depois(tempo, func() -> void:
		_almas = maxi(_almas - 1, 0)
		bater("lutogun", alvo, dano, ponto))


## Mouse: a criatura fica selecionada e sofre mais de qualquer arma sua.
func _marcar(alvos: Dictionary) -> void:
	for z in alvos:
		if not EspeciaisArmas._vale(z):
			continue
		if not _marcados.has(z):
			_fx("palavra", z.centro() + Vector3.UP * 0.85, Vector3.ZERO, 1.0, _cor("mouse_bumerangue"), "☑")
			var l := Label3D.new()
			l.name = "Selecionada"
			l.text = "[     ]"
			l.font_size = 96
			l.outline_size = 20
			l.pixel_size = 0.0055
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = true
			l.modulate = Color("#FF66C4")
			l.outline_modulate = EfeitoEspecial.TINTA
			z.add_child(l)
			l.global_position = z.centro() + Vector3.UP * 0.15
			l.create_tween().tween_interval(MARCA_TEMPO).finished.connect(l.queue_free)
		_marcados[z] = MARCA_TEMPO


## Katana: cada criatura cortada devolve um pouco de vida.
func _roubar_vida(qtd: float) -> void:
	var h: Horda = atirador.horda
	if h == null:
		return
	var ganhou := h.curar(qtd)
	if ganhou >= 1.0:
		var cam := atirador.jogador.camera
		atirador._fx_especial("palavra", cam.global_position - cam.global_basis.z * 2.6 + cam.global_basis * Vector3(-0.9, -0.55, 0),
			Vector3.ZERO, 1.0, Color("#FF8FA0"), "+%d" % roundi(ganhou))


## O sangue de quem foi cortado voa para a lâmina e o coração do cabo pulsa. Só visual.
func _beber(alvos: Dictionary) -> void:
	var cam := atirador.jogador.camera
	var lamina := cam.global_position + cam.global_basis * Vector3(0.12, -0.12, -0.75)
	for b in alvos:
		_fx("gotas", alvos[b]["ponto"], lamina, 0.0, _cor("katana"))
	if atirador._turbinada is ModeloKatanaTurbo:
		atirador._turbinada.beber()


func comecar_onda() -> void:
	_cura_onda = VIDA_MAX_ONDA


func cortou_na_onda(quantas: int) -> void:
	var qtd := minf(VIDA_POR_ONDA * quantas, _cura_onda)
	_cura_onda -= qtd
	_roubar_vida(qtd)


## Ping & Pong: a bola que acertou quica em arco para outra criatura.
func _quicar(alvos: Dictionary) -> void:
	var z: Variant = alvos.keys()[-1]
	var info: Dictionary = alvos[z]
	var ponto: Vector3 = info["ponto"]
	var lista := perto(ponto, QUIQUE_ALCANCE, 1, alvos.keys())
	if lista.is_empty():
		return
	var alvo: Variant = lista[0]
	var dano: float = float(atirador.arma()["dano"]) * QUIQUE_DANO
	var qual := 1 - atirador.mao_da_vez()  # quem atirou; a vez já passou para a outra
	var chega := atirador._cano.global_position.distance_to(ponto) / BolaQuique.VELOCIDADE
	atirador.especiais._depois(chega, func() -> void:
		if not EspeciaisArmas._vale(alvo):
			return
		var voo := clampf(ponto.distance_to(alvo.centro()) * 0.035, 0.09, 0.2)
		_fx("quique", ponto, alvo.centro() + Vector3.UP * 0.2, voo, Color.WHITE, "%d|0|%.2f|%d|0.3" % [qual, voo * 2.5, qual])
		atirador._tocar("pp_quica", 0.9 if qual else 1.1, -5.0)
		atirador.especiais._depois(voo, func() -> void: bater("pingpong", alvo, dano, ponto, 1.0)))


## Grampeador: quem está preso divide o dano com os outros presos.
func _elo(alvos: Dictionary) -> void:
	for z in alvos:
		var ponto: Vector3 = alvos[z]["ponto"]
		var n := 0
		for b in get_tree().get_nodes_in_group("zumbis"):
			if n >= 4:
				break
			if alvos.has(b) or not EspeciaisArmas._vale(b) or b.grampeado <= 0.0 or b.centro().distance_to(ponto) > ELO_ALCANCE:
				continue
			n += 1
			if _t >= _t_elo:
				_fx("raio", ponto, b.centro(), 0.025, Color("#D8DCE6"))
			bater("grampeador", b, float(alvos[z]["dano"]) * ELO_DANO, ponto)
		if n > 0 and _t >= _t_elo:
			_t_elo = _t + 0.2


## Chicote: o cabo se divide em mais dois.
func _dividir_cabo(alvos: Dictionary) -> void:
	var z: Variant = alvos.keys()[0]
	var ponto: Vector3 = alvos[z]["ponto"]
	for outro in perto(ponto, 4.5, 2, alvos.keys()):
		_fx("raio", ponto, outro.centro(), 0.05, _cor("chicote_rede"))
		bater("chicote_rede", outro, float(alvos[z]["dano"]) * 0.7, ponto)
		if EspeciaisArmas._vale(outro) and outro is Zumbi and not EspeciaisArmas._chefe(outro):
			outro.iniciar_puxao_chicote(atirador.jogador)


## Latência Zero: o pacote perdido chega de novo.
func _eco(alvos: Dictionary) -> void:
	for alvo in alvos:
		if not EspeciaisArmas._vale(alvo):
			continue
		var z: Variant = alvo
		var info: Dictionary = alvos[z]
		var dano: float = float(info["dano"]) * ECO_DANO
		var de: Vector3 = info["ponto"] - info["dir"]
		atirador.especiais._depois(ECO_ATRASO, func() -> void:
			if EspeciaisArmas._vale(z):
				var c: Vector3 = z.centro() + Vector3.UP * 0.2
				_fx("raio", c - (info["dir"] as Vector3) * 2.5, c, 0.06, _cor("latencia_zero"))
				_fx("palavra", c + Vector3.UP * 0.6, Vector3.ZERO, 1.0, _cor("latencia_zero"), "ECO")
				bater("latencia_zero", z, dano, de, 1.0))


## Fibra Laser: o prisma manda o feixe para mais duas criaturas.
func _dividir_feixe(alvos: Dictionary) -> void:
	var z: Variant = alvos.keys()[0]
	var ponto: Vector3 = alvos[z]["ponto"]
	var valor: float = float(alvos[z]["dano"]) * FEIXE_DANO / (2.0 if alvos[z]["cabeca"] else 1.0)
	var cores := [Color("#FFE06B"), Color("#63E6FF")]
	var i := 0
	for outro in perto(ponto, FEIXE_ALCANCE, 2, [z]):
		_fx("raio", ponto, outro.centro() + Vector3.UP * 0.2, 0.03, cores[i])
		bater("fibra_laser", outro, valor, ponto, float(atirador.arma().get("membro", 1.0)))
		i += 1


## Teclado: a cada pancada saem três teclas na direção de quem está longe.
func soltar_teclas() -> void:
	if not _tem("teclado_mecanico"):
		return
	var a := atirador.arma()
	var de := atirador.jogador.camera.global_position - atirador.jogador.camera.global_basis.z * 0.7 - Vector3.UP * 0.15
	var i := 0
	for alvo in atirador.especiais._alvos(TECLA_ALCANCE, 0.55, 12).filter(func(b: Node3D) -> bool:
			return b.centro().distance_to(de) > float(a["alcance"])).slice(0, 3):
		var z: Variant = alvo
		var c: Vector3 = z.centro() + Vector3.UP * 0.25
		var tempo := clampf(de.distance_to(c) / 26.0, 0.08, 0.6)
		_fx("tecla", de, c, tempo, Color("#FFB03C"), LETRAS[(randi() + i) % LETRAS.size()])
		atirador.especiais._depois(tempo, func() -> void: bater("teclado_mecanico", z, float(a["dano"]) * TECLA_DANO, de))
		i += 1


## BIATRIX: a bola preta voa até o ponto, vira um buraco negro que suga quem está em volta e só então explode.
func implodir(ponto: Vector3, raio: float, dano: float) -> void:
	var voo := abrir_buraco(ponto, raio * 1.8, SUCCAO_ATRASO, 0.42)
	atirador._tocar("buraco_abre", 1.0, -3.0)
	for i in int(SUCCAO_ATRASO / SUCCAO_PASSO):
		atirador.especiais._depois(voo + SUCCAO_PASSO * i, puxar.bind(ponto, raio * 1.8, 7.0, 0.55))
	atirador.especiais._depois(voo + SUCCAO_ATRASO, func() -> void:
		var alvos := {}
		atirador._explodir(ponto, raio, dano, alvos, Atirador.COR_BIATRIX)
		atirador._tocar("buraco_estoura")
		aplicar_extra(alvos, ponto, 1.0, "biatrix"))


## Mostra o buraco negro para todos e devolve quanto a bola demora para chegar. O desenho fica um
## pouco para fora da parede e longe do chão, para o disco não entrar neles.
func abrir_buraco(ponto: Vector3, raio: float, dura: float, tam: float) -> float:
	var de := atirador._cano.global_position
	var meio := ponto + ponto.direction_to(atirador.jogador.camera.global_position) * tam
	var q := PhysicsRayQueryParameters3D.create(meio, meio - Vector3.UP * 5.0, Atirador.MASCARA_GOLPE, [atirador.jogador.get_rid()])
	var r := atirador.get_world_3d().direct_space_state.intersect_ray(q)
	var chao := 0.0
	if not r.is_empty() and not (r["collider"] as Object).has_meta("boneco"):
		meio.y = maxf(meio.y, r["position"].y + tam * 2.0)
		chao = r["position"].y - meio.y
	_fx("buraco", meio, de, raio, Atirador.COR_BIATRIX, "%.2f|%.2f|%.2f" % [dura, chao, tam])
	return BuracoNegro.voo(de, meio)


## giro = quanto do puxão vai para o lado: as criaturas entram em caracol.
func puxar(ponto: Vector3, raio: float, forca: float, giro := 0.0) -> void:
	for z in perto(ponto, raio, 24):
		if z.get("empurrao") == null or EspeciaisArmas._chefe(z):
			continue
		var d: Vector3 = (ponto - z.global_position).slide(Vector3.UP)
		if d.length() > 0.5:
			var lado := d.normalized()
			z.empurrao = (lado + lado.cross(Vector3.UP) * giro).normalized() * minf(forca, 2.0 + d.length() * 3.0)


## Carimbo: quem levou a explosão e sobrou também é demitido (só uma vez, para não ser infinito).
func contagiar(alvos: Dictionary, dano: float, raio: float) -> void:
	if not _tem(Atirador.ID_CARIMBO):
		return
	var n := 0
	for z in alvos:
		if n < MAX_CONTAGIO and EspeciaisArmas._vale(z) and z is Zumbi and not EspeciaisArmas._chefe(z) \
				and atirador.demitir(z, z.centro() + Vector3.UP * 0.2, Vector3.UP, "tronco", dano, raio, 0.1 * n - 0.8, false):
			n += 1


## Cafeteira: em cima da própria poça você se cura e corre mais.
func _no_cafe(dt: float) -> void:
	vel = 1.0
	var cafe: EfeitoCafe = atirador._efeito_cafe
	if cafe == null or atirador.horda == null or not _tem(Atirador.ID_CAFE):
		return
	if not cafe.pisando(atirador.jogador.global_position):
		_t_poca = 0.0
		return
	vel = POCA_VEL
	_t_poca += dt
	if _t_poca >= 1.0:
		_t_poca -= 1.0
		_roubar_vida(POCA_CURA)
