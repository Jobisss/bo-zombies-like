class_name Atirador
extends Node3D
## Armas do jogador: tiro hitscan, recuo, dispersão, mira (ADS), recarga, troca e faca.
## Também cuida da "sensação" do tiro: arma na mão com chute e balanço, clarão no cano,
## tremor de tela, marcas de bala, partículas, rastros, números de dano, sons e hitstop.
## Tudo leve: sem sombras, poucas partículas e objetos reaproveitados (pools).

signal arma_trocada
## tipo: "corpo", "cabeca" ou "morte"
signal acertou(tipo: String, dano: int)
## Um membro (ou a cabeça) soltou de uma criatura: "braco_e", "perna_d", "cabeca"...
signal membro_solto(regiao: String)
## Algo que os amigos também precisam ver ou ouvir (ver _avisar e scripts/rede/efeitos_amigo.gd).
signal visual(nome: String, dados: Array)

## O tiro atravessa a janela com barricada (as tábuas e o "vidro" que só segura o jogador).
const MASCARA_TIRO := 0xFFFFFFFF & ~(Barricadas.CAMADA_JANELA | Barricadas.CAMADA_TABUAS)
const POS_QUADRIL := Vector3(0.17, -0.16, -0.36)
const POS_QUADRIL_RD := Vector3(0.207, -0.139, -0.35)
const POS_QUADRIL_METRALHAPING := Vector3(0.196, -0.169, -0.34)
const POS_QUADRIL_BIATRIX := Vector3(0.246, -0.205, -0.39)
const POS_MIRA := Vector3(0.0, -0.052, -0.26)
const POS_MIRA_METRALHAPING := Vector3(0.0, -0.091, -0.34)
const POS_MIRA_BIATRIX := Vector3(0.0, -0.165, -0.39)
## Ping & Pong: Ping (menta) na mão direita, Pong (lilás) na esquerda, a SEPARACAO_PP dela.
const POS_QUADRIL_PINGPONG := Vector3(0.2, -0.165, -0.4)
const POS_MIRA_PINGPONG := Vector3(0.15, -0.13, -0.38)
const ESCALA_PINGPONG := 0.66
const SEPARACAO_PP := 0.58
## Katana Fibra: segura na direita, lâmina para cima e para a frente.
const POS_KATANA := Vector3(0.3, -0.2, -0.46)
const GIRO_KATANA := 1.15
## Giro da katana parada (mostra o lado chato da lâmina, inclinada para dentro da tela).
var ROT_KATANA := Vector3(0.0, 1.1, 0.3)
const KATANA_CARGA := 0.55
const KATANA_ALCANCE := 3.2
const KATANA_ANGULO := 75.0
const KATANA_EMPURRAO := 4.0
## Bônus no limite do membro no golpe carregado (corta o membro mirado).
const KATANA_BONUS_MEMBRO := 3.0
## Katana: a cada KATANA_COMBO cortes rápidos, o seguinte é o golpe forte (de cima, mais dano,
## mais largo e empurra longe). O combo zera se ficar KATANA_COMBO_PAUSA s sem cortar.
const KATANA_COMBO := 5
const KATANA_COMBO_PAUSA := 3.0
const KATANA_FORTE_DANO := 2.0
const KATANA_FORTE_EMPURRAO := 14.0
## Segurar e soltar = dash: avança na direção que você anda (ou para onde olha), atravessa as
## criaturas sem ser tocado e corta quem estava no caminho. Bom para sair de um cerco.
const KATANA_DASH_DIST := 5.5
const KATANA_DASH_TEMPO := 0.22
const KATANA_DASH_RECARGA := 2.5
const ID_MOUSE := "mouse_bumerangue"
const ID_CAFE := "cafeteira"
const ID_CHICOTE := "chicote_rede"
const ID_LATENCIA := "latencia_zero"
const ID_LASER := "fibra_laser"
const ID_FOGO := LancaChamas.ID
const POS_LANCA := Vector3(0.205, -0.195, -0.47)
const ESCALA_LANCA := 0.70
const ID_TECLADO := "teclado_mecanico"
const ID_DRONE := "drone_entrega"
const ID_CARIMBO := "carimbo_demitido"
const POS_CARIMBO := Vector3(0.25, -0.182, -0.49)
const GIRO_CARIMBO := Vector3(-1.10, -0.15, -0.53)
const CARIMBO_DURACAO := 0.62
const CARIMBO_IMPACTO := 0.37
const CARIMBO_ATRASO := 2.0
const CARIMBO_RECARGA := 1.0
## O drone sai e pousa atrás do ombro esquerdo, fora da vista.
const POS_DRONE := Vector3(-0.95, 0.4, 0.45)
## Quantas armas dá para carregar na sobrevivência (a Pistola RD conta e nunca sai).
const MAX_ARMAS := 5
const POS_TECLADO := Vector3(0.205, -0.306, -0.43)
const GIRO_TECLADO := Vector3(0.47, -0.83, -0.12)
const TECLADO_DURACAO := 0.58
const TECLADO_IMPACTO := 0.24
const TECLADO_BONUS_TEMPO := 5.0
const TECLADO_BONUS_MAX := 3
const TECLADO_BONUS_POR_ABATE := 0.10
const TECLADO_CONE := 0.258819  # cosseno de 75 graus
const MASCARA_GOLPE := 1 | Interativos.CAMADA_OBJETO | Interativos.CAMADA_PORTA | Barricadas.CAMADA_TABUAS
const POS_FIBRA := Vector3(0.213, -0.145, -0.48)
const FIBRA_TEMPO_QUENTE := 3.0
const FIBRA_TRAVA := 2.0
const FIBRA_PASSO := 0.10
## De quanto em quanto tempo o feixe parado num objeto empurra e estraga ele (s).
const FIBRA_EMPURRA := 0.35
const POS_LATENCIA := Vector3(0.245, -0.228, -0.45)
const POS_MIRA_LATENCIA := Vector3(0, -0.187, -0.44)
const FOV_LATENCIA := 41.0
const TRACO_LATENCIA := 0.20
## 2º turbo da Latência Zero: o tiro só enxerga criatura (parede não segura) e vai de ponta a ponta do mapa.
const MASCARA_SATELITE := Zumbi.CAMADA | Zumbi.CAMADA_ACERTO
const ALCANCE_SATELITE := 160.0
## Quanto do dano chega em quem está atrás de uma parede; no especial (G) chega tudo.
const DANO_ATRAS_DA_PAREDE := 0.5
const FOV_SATELITE := 30.0
const MAX_PACOTES := 15
const VIDA_PACOTE := 0.63
const POS_CAFE := Vector3(0.23, -0.205, -0.47)
const POS_CHICOTE := Vector3(0.253, -0.232, -0.415)
const POS_MOUSE := Vector3(0.205, -0.170, -0.42)
## O mouse deitado na palma, com a frente (e o fio) virada para o jogador.
const GIRO_MOUSE := Vector3(0.26, 2.18, 0.0)
## Duração do arremesso e da pegada na mão (s): só animação, o mouse sai no clique.
const TEMPO_ARREMESSO_MOUSE := 0.42
const TEMPO_PEGA_MOUSE := 0.24
const MODELOS := {
	"pistola": preload("res://scenes/pistola_rd.tscn"),
	"smg": preload("res://scenes/metralhaping.tscn"),
	"lutogun": preload("res://scenes/lutogun.tscn"),
	"biatrix": preload("res://scenes/biatrix.tscn"),
}
const NOMES_LUTOGUN := ["Kevin", "Yasmin", "Paulinho", "Mariana", "Ana",
	"Gotinski", "Pietra", "Ana", "Daniel", "Mike"]
const MaosArma = preload("res://scripts/maos_arma.gd")
const EfeitoEstojos = preload("res://scripts/efeito_estojos.gd")
const EnergiaBiatrix = preload("res://scripts/energia_biatrix.gd")
const GIRO_QUADRIL := 17.0
const ESCALA_MAO := 0.75
const ESCALA_METRALHAPING := 0.96
## Mirando com a arma comum: fração do campo de visão escolhido em Opções (80 vira 58).
const FOV_MIRA := 58.0 / 80.0
const TEMPO_MIRA := 0.14
const RAJADA_PASSO := 0.065  # segundos entre os tiros de uma mesma rajada
const TEMPO_TROCA := 0.3
const FACA_DANO := 150.0
const FACA_ALCANCE := 2.2
const FACA_ESPERA := 0.6
const COR_SANGUE := Color("#E8243B")
const COR_BIATRIX := Color("#74FF38")
const COR_CLARAO := Color(1, 0.85, 0.6)

var jogador: Jogador
var armas: Array = []
var municao: Array = []
var indice := 0
var bloqueado := false
## As mãos estão usando uma vantagem (InstalarPerk): a arma desce e não atira, mas dá para andar.
var maos_ocupadas := false
var _guardada := 0.0
var municao_infinita := false
## Armas que o jogador tem. No modo sobrevivência começa só com a pistola (munição infinita);
## as outras são compradas na parede (Loja). Fora dele, tem todas.
var possui: Array[bool] = []
var sobrevivencia := false
## Última arma na mão que não é a pistola: é ela que sai quando a 6ª chega com a pistola na mão.
var _anterior := -1
var especiais: EspeciaisArmas
var mecanicas: MecanicasTurbo
## Quem cuida da vida do jogador (main.gd preenche): a katana e o café do 2º turbo curam.
var horda: Horda
var _fx: EfeitoEspecial

var mira_t := 0.0
var bloom := 0.0
var recarregando := false
var abates := 0
var ultimo_dano := 0
var ultimo_cabeca := false

var _cooldown := 0.0
var _rajada := 0  # tiros que ainda faltam na rajada
var _buffer := 0.0
var _gatilho_antes := false
## Perks: Café Coado deixa a recarga mais curta, Ping Baixo atira mais rápido.
var mult_recarga := 1.0
var mult_cadencia := 1.0
var _tempo_recarga := 0.0
var _duracao_passo_recarga := 0.0
var _trocando := 0.0
var _faca_cd := 0.0
var _faca_anim := 0.0
var _trauma := 0.0
var _kick := 0.0
var _kick_lado := 0.0
var _sway := Vector2.ZERO
var _bob := 0.0
var _t := 0.0
var _ruido := FastNoiseLite.new()
var _tiro_n := 0
## Ping & Pong: as duas pistolas e o chute de cada uma.
var _pp: Array[Node3D] = []
var _pp_kick: Array[float] = [0.0, 0.0]
## Katana: tempo segurando o botão (-1 = não está carregando), golpe em andamento (1 -> 0).
var carga := -1.0
## Golpe em andamento (GolpesKatana): nome, tempo dentro dele (-1 = nenhum), se já acertou.
var golpe_nome := ""
var _golpe_t := -1.0
var _golpe_acertou := true
var _golpe_carregado := false
var _ultimo_golpe := "diagonal_sobe"
var combo_katana := 0
var _golpe_forte := false
var _t_sem_corte := 0.0
var dash_recarga := 0.0
var _dash_de := Vector3.ZERO
## Sangue na lâmina (0 a 1): suja a cada acerto e vai se limpando com o tempo.
var sujeira_katana := 0.0
var _mat_sangue_katana: ShaderMaterial
## Rastro do corte: fita entre a base e a ponta da lâmina nos últimos quadros (espaço da câmera).
var rastro_vida := 0.14  # var: as fotos do container (quadro lento) aumentam
var _rastro: MeshInstance3D
var _rastro_pts: Array = []  # [base, ponta, idade]
var _pivo_katana: Node3D
var _katana_gatilho_antes := false

var _modelo: Node3D
var _maos: MaosArma
var _nome_lutogun_i := 0
var _visores_lutogun: Array[Label3D] = []
var _energia_biatrix: EnergiaBiatrix
## Pistola RD de ouro na mão (só com o 2º turbo).
var _turbinada: ModeloTurbo
## Segundos que o modelo do 2º turbo fica aceso num especial que acontece de uma vez (Onda de Fibra).
var _febre_curta := 0.0
var _cano: Marker3D
var _flash: MeshInstance3D
var _luz: OmniLight3D
var _flash_t := 0.0

var _efeitos: Node3D
var _estojos: EfeitoEstojos
var _particulas: Array[CPUParticles3D] = []
var _part_i := 0
var _marcas: Array[MeshInstance3D] = []
var _marca_i := 0
var _mat_marca: StandardMaterial3D
var sangue: Sangue
var _tracos: Array[MeshInstance3D] = []
var _mat_traco: StandardMaterial3D
var _mat_traco_biatrix: StandardMaterial3D
var _tracos_t: Array[float] = []
var _traco_i := 0
var _sons: Array[AudioStreamPlayer] = []
var _som_i := 0
var _streams: Dictionary = {}
var _voo_mouse: VooMouse
var _mouse_mao: ModeloMouseBumerangue
var _mouse_gesto := 0.0
var _mouse_pega := 0.0
var _vista_cafe: ModeloCafeteira
var _efeito_cafe: EfeitoCafe
var _arremesso_cafe := 0.0
var _gole := -1.0  # bebendo o cafezinho: 0 a 1 (-1 = não)
var _vista_chicote: Node3D
var _chicote: ChicoteRede
var _latencia: ModeloLatencia
var _raio_x := RaioX.new()  # 2º turbo
var _mat_traco_satelite: StandardMaterial3D
var _mat_traco_latencia: StandardMaterial3D
var _pacotes: Array[Label3D] = []
var _pacotes_t: Array[float] = []
var _pacote_i := 0
var calor_fibra := 0.0
var resfriamento_fibra := 0.0
var _fibra: ModeloFibraLaser
var _som_fibra: AudioStreamPlayer
var _fibra_tick := 0.0
var _fibra_passo := 0
var _fibra_objeto: Object
var _fibra_objeto_t := 0.0
var _fibra_cortava := false
var _feixe_fibra: FeixeLaser
var corte_real := CorteReal.new(self)
## Lança-Chamas: as regras e quem está pegando fogo; o modelo na mão (normal ou dragão).
var lanca: LancaChamas
var _lanca_mao: ModeloLancaChamas
var _teclado: ModeloTecladoMecanico
var _teclado_golpe := -1.0
var _bonus_teclado: Array[float] = []
var drone: DroneEntrega
## Upgrade: o drone caça sozinho, não ocupa lugar de arma.
var tem_drone := false
var _t_drone := 0.0
var _carimbo: ModeloCarimbo
var _almofada_carimbo: Node3D
var _carimbo_golpe := -1.0
var _carimbo_recarga := 0.0
var _demitidos: Dictionary = {}
var _confetes_carimbo: Array[CPUParticles3D] = []
var _confete_i := 0


func configurar(p_jogador: Jogador) -> void:
	jogador = p_jogador


func _ready() -> void:
	_ruido.frequency = 2.0
	armas = Armas.carregar()
	for a in armas:
		municao.append({"pente": a["pente"], "reserva": a["reserva"]})
		possui.append(true)

	especiais = EspeciaisArmas.new()
	especiais.name = "Especiais"
	especiais.atirador = self
	add_child(especiais)
	mecanicas = MecanicasTurbo.new()
	mecanicas.name = "Mecanicas"
	mecanicas.atirador = self
	add_child(mecanicas)
	_cano = Marker3D.new()
	_criar_flash()
	_cano.add_child(_flash)
	_criar_efeitos()
	for i in 8:
		var s := AudioStreamPlayer.new()
		s.bus = Opcoes.EFEITOS
		add_child(s)
		_sons.append(s)
	_som_fibra = AudioStreamPlayer.new()
	_som_fibra.bus = Opcoes.EFEITOS
	_som_fibra.name = "ZumbidoDaFibra"
	_som_fibra.volume_db = -13.0
	add_child(_som_fibra)
	lanca = LancaChamas.new()
	lanca.name = "LancaChamas"
	lanca.atirador = self
	add_child(lanca)
	add_child(_raio_x)
	_montar_modelo()
	VisualTurbo.aquecer(self)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	limpar_carimbos()
	if is_instance_valid(_efeitos):
		_efeitos.queue_free()
	if jogador and is_instance_valid(jogador.camera):
		jogador.camera.fov = Opcoes.campo()
		jogador.camera.h_offset = 0.0
		jogador.camera.v_offset = 0.0


func arma() -> Dictionary:
	return armas[indice]


## Munição infinita na arma atual (painel F2, arma com "infinita" no armas.json, ou de golpe).
func infinita(i: int = -1) -> bool:
	if i < 0:
		i = indice
	return municao_infinita or bool(armas[i].get("infinita", false)) or corpo_a_corpo(i)


## Arma de golpe: sem munição, sem recarga.
func corpo_a_corpo(i: int = -1) -> bool:
	if i < 0:
		i = indice
	return armas[i]["modo"] == "corpo"


## Ping & Pong: qual pistola atira agora (0 = Ping, direita; 1 = Pong, esquerda).
## Os tiros alternam: dá para saber pelo que já saiu do pente.
func mao_da_vez() -> int:
	return (int(arma()["pente"]) - pente()) % 2


## Ping & Pong: balas de cada pistola [Ping, Pong] (cada uma tem metade do pente).
func balas_pingpong(i: int = -1) -> Array[int]:
	if i < 0:
		i = indice
	var cap := int(armas[i]["pente"])
	@warning_ignore("integer_division")
	var meio := cap / 2
	var saiu := cap - int(municao[i]["pente"])
	@warning_ignore("integer_division")
	return [maxi(cap - meio - (saiu + 1) / 2, 0), maxi(meio - saiu / 2, 0)]


func indice_de(id: String) -> int:
	for i in armas.size():
		if armas[i]["id"] == id:
			return i
	return -1


## Índices das armas que o jogador tem, na ordem das teclas.
func donas() -> Array[int]:
	var l: Array[int] = []
	for i in armas.size():
		if possui[i]:
			l.append(i)
	return l


## Começa a partida: só a pistola, com munição infinita.
func comecar_sobrevivencia() -> void:
	sobrevivencia = true
	if _voo_mouse:
		_voo_mouse.recolher()
	if _efeito_cafe:
		_efeito_cafe.limpar()
	if _chicote:
		_chicote.reiniciar()
	calor_fibra = 0.0
	resfriamento_fibra = 0.0
	_bonus_teclado.clear()
	limpar_carimbos()
	_carimbo_recarga = 0.0
	tem_drone = false
	cancelar_drone()
	especiais.reiniciar()
	mecanicas.limpar()
	lanca.limpar()
	_anterior = -1
	municao_infinita = false  # o painel F2 liga a reserva infinita; aqui só a pistola é infinita
	var p := maxi(indice_de("pistola"), 0)
	for i in armas.size():
		possui[i] = i == p
		municao[i] = {"pente": int(armas[i]["pente"]), "reserva": int(armas[i]["reserva"])}
	indice = -1
	trocar_para(p)


## Ganha (ou compra) a arma: vem cheia e já vai para a mão.
## Com MAX_ARMAS na mochila, troca por outra (ver arma_que_sai); a que saiu guarda o turbo.
func dar_arma(i: int) -> void:
	var sai := arma_que_sai(i)
	if sai >= 0:
		possui[sai] = false
		if armas[sai]["id"] == ID_MOUSE and _voo_mouse:
			_voo_mouse.recolher()
	possui[i] = true
	municao[i] = {"pente": int(armas[i]["pente"]), "reserva": int(armas[i]["reserva"])}
	trocar_para(i)


## Arma que dá lugar à arma i: a da mão ou, com a pistola na mão, a última usada (-1 = ainda cabe).
func arma_que_sai(i: int) -> int:
	if not sobrevivencia or possui[i]:
		return -1
	var lista := donas()
	if lista.size() < MAX_ARMAS:
		return -1
	var pistola := indice_de("pistola")
	if indice != pistola:
		return indice
	if _anterior >= 0 and possui[_anterior]:
		return _anterior
	lista.erase(pistola)
	return lista[-1]


## Pedaço do aviso de compra que diz qual arma sai ("" = ainda cabe).
func texto_da_troca(i: int) -> String:
	var sai := arma_que_sai(i)
	return "" if sai < 0 else "  •  no lugar de %s" % armas[sai]["nome"]


## Falta munição em alguma arma que o jogador tem?
func precisa_municao(i: int = -1) -> bool:
	for k in (donas() if i < 0 else [i]):
		if infinita(k):
			continue
		if municao[k]["reserva"] < int(armas[k]["reserva"]) or municao[k]["pente"] < int(armas[k]["pente"]):
			return true
	return false


## Enche a reserva (e o pente) das armas que o jogador tem; i >= 0 enche só aquela.
func encher_municao(i: int = -1) -> void:
	for k in (donas() if i < 0 else [i]):
		municao[k]["reserva"] = int(armas[k]["reserva"])
		if k != indice or not recarregando:
			municao[k]["pente"] = int(armas[k]["pente"])


func pente() -> int:
	return municao[indice]["pente"]


func reserva() -> int:
	return municao[indice]["reserva"]


## Progresso do pente ou do cartucho que está entrando.
func progresso_recarga() -> float:
	if not recarregando:
		return 0.0
	return clampf(1.0 - _tempo_recarga / maxf(_duracao_passo_recarga, 0.001), 0.0, 1.0)


## Dispersão atual em graus (o HUD usa para abrir a mira).
func dispersao() -> float:
	var a := arma()
	if a["id"] in [ID_MOUSE, ID_CAFE, ID_CHICOTE, ID_LASER, ID_FOGO, ID_TECLADO, ID_CARIMBO]:
		return 0.0
	if especiais.ativo(a["id"]) and a["id"] == "smg":
		return 0.3
	var d := lerpf(a["disp_quadril"], a["disp_mira"], mira_t) + bloom
	if a["id"] == ID_LATENCIA:
		return d
	if jogador:
		d += jogador.movendo() * 1.2 * (1.0 - mira_t)
		if not jogador.is_on_floor() and not jogador.voando:
			d += 2.0
	return d


# ------------------------------------------------------------------ entrada
func _unhandled_input(event: InputEvent) -> void:
	if bloqueado or (maos_ocupadas and not event is InputEventMouseMotion):
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_sway += event.relative
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var lista := donas()
		if lista.is_empty():
			return
		var pos := maxi(lista.find(indice), 0)
		var passo := -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
		trocar_para(lista[posmod(pos + passo, lista.size())])
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R:
				recarregar()
			KEY_F:
				facada()
			KEY_G:
				especiais.usar()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0:
				# tecla N = N-ésima arma que o jogador tem (0 seleciona a décima)
				var i: int = 9 if event.keycode == KEY_0 else event.keycode - KEY_1
				var lista := donas()
				if i < lista.size():
					trocar_para(lista[i])


func trocar_para(i: int) -> void:
	i = clampi(i, 0, armas.size() - 1)
	if i == indice and _modelo != null:
		return
	if not possui[i]:
		return
	if indice >= 0 and armas[indice]["id"] != "pistola":
		_anterior = indice
	indice = i
	recarregando = false
	bloom = 0.0
	_trocando = TEMPO_TROCA
	_cooldown = maxf(_cooldown, TEMPO_TROCA * 0.6)
	_tocar("troca", 0.9)
	_montar_modelo()
	arma_trocada.emit()


## Chamado quando o painel muda o tamanho do pente.
func ajustar_municao() -> void:
	for i in armas.size():
		municao[i]["pente"] = mini(municao[i]["pente"], int(armas[i]["pente"]))


func recarregar() -> void:
	var a := arma()
	var m: Dictionary = municao[indice]
	if a["id"] in [ID_MOUSE, ID_LASER] or corpo_a_corpo() or recarregando or _trocando > 0.0 or m["pente"] >= int(a["pente"]):
		return
	if m["reserva"] <= 0 and not infinita():
		return
	recarregando = true
	_duracao_passo_recarga = float(a["recarga"]) * mult_recarga * mecanicas.recarga()
	_tempo_recarga = _duracao_passo_recarga
	match a["id"]:
		ID_CAFE:
			_tocar("cafe_encher")
		ID_LATENCIA:
			_tocar("latencia_sim")
		_:
			_tocar("recarga_sai")


func _terminar_recarga_passo() -> void:
	var a := arma()
	var m: Dictionary = municao[indice]
	var falta: int = int(a["pente"]) - m["pente"]
	var qtd := 1 if a["por_cartucho"] else falta
	if not infinita():
		qtd = mini(qtd, m["reserva"])
		m["reserva"] -= qtd
	m["pente"] += qtd
	if a["id"] != ID_CAFE:
		_tocar("recarga_entra")
	if a["por_cartucho"] and m["pente"] < int(a["pente"]) and (m["reserva"] > 0 or infinita()):
		_duracao_passo_recarga = float(a["recarga"]) * mult_recarga * mecanicas.recarga()
		_tempo_recarga = _duracao_passo_recarga
	else:
		recarregando = false


# ------------------------------------------------------------------- loop
func _process(delta: float) -> void:
	if jogador == null:
		return
	# delta "de verdade", para o hitstop não congelar as animações da arma
	var real := delta / maxf(Engine.time_scale, 0.001)
	_t += real
	_cooldown -= delta
	_buffer -= real
	_faca_cd -= delta
	_trocando = maxf(_trocando - delta, 0.0)
	bloom = move_toward(bloom, 0.0, delta * 5.0)

	_raio_x.passo(real, ve_atraves(), especiais.ativo(ID_LATENCIA))

	var a := arma()
	var laser: bool = a["id"] == ID_LASER
	var ativo := not bloqueado and not maos_ocupadas and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var gatilho := ativo and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var mirar: bool = ativo and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and _trocando <= 0.0 \
		and not corpo_a_corpo() and a["id"] not in [ID_MOUSE, ID_CAFE, ID_LASER, ID_FOGO]
	if a["id"] == ID_CAFE:
		_processar_cafe(delta, ativo and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	if gatilho and not _gatilho_antes and not laser:
		_buffer = 0.12
	_gatilho_antes = gatilho
	if not ativo or recarregando or _trocando > 0.0 or pente() <= 0:
		_rajada = 0

	if recarregando:
		_tempo_recarga -= delta
		# escopeta: atirar interrompe a recarga cartucho a cartucho
		if a["por_cartucho"] and _buffer > 0.0 and pente() > 0:
			recarregando = false
		elif _tempo_recarga <= 0.0:
			_terminar_recarga_passo()

	_atualizar_bonus_teclado()
	_atualizar_carimbos(delta)
	_cuidar_do_drone(delta)
	if a["id"] == ID_CARIMBO:
		_processar_golpe_carimbo(delta)
		if ativo and _buffer > 0.0 and _carimbo_recarga <= 0.0 and _carimbo_golpe < 0.0 and _trocando <= 0.0:
			_buffer = 0.0
			_disparar()
	elif a["id"] == ID_TECLADO:
		_processar_teclado(delta)
		if ativo and _buffer > 0.0 and _cooldown <= 0.0 and _teclado_golpe < 0.0 and _trocando <= 0.0:
			_buffer = 0.0
			_disparar()
	elif corpo_a_corpo() and a["id"] != ID_CHICOTE:
		_processar_katana(delta, gatilho)
	elif not laser and not recarregando and _trocando <= 0.0 and _cooldown <= 0.0:
		var quer := _buffer > 0.0 if a["modo"] == "semi" or a["id"] == ID_CHICOTE else gatilho or _rajada > 0 or (_buffer > 0.0 and a.has("rajada"))
		if quer:
			_buffer = 0.0
			if a["id"] in [ID_MOUSE, ID_CHICOTE] or pente() > 0:
				_disparar()
			else:
				if a["id"] != ID_CAFE:
					_tocar("vazio")
				_cooldown = 0.25
				recarregar()

	# mira
	mira_t = move_toward(mira_t, 1.0 if mirar and not recarregando else 0.0, delta / TEMPO_MIRA)
	var suave := mira_t * mira_t * (3.0 - 2.0 * mira_t)
	jogador.mirando = suave
	var campo := Opcoes.campo()
	jogador.camera.fov = lerpf(campo, (FOV_SATELITE if Turbo.no_maximo(a) else FOV_LATENCIA) if a["id"] == ID_LATENCIA else campo * FOV_MIRA, suave)
	jogador.mult_vel = lerpf(1.0, 0.6, mira_t) * (1.0 + TECLADO_BONUS_POR_ABATE * bonus_teclado()) * mecanicas.vel

	# recuo volta sozinho
	jogador.recuo = jogador.recuo.lerp(Vector2.ZERO, 1.0 - exp(-float(a["recuperacao"]) * delta))

	_animar_modelo(real, suave)
	_balancar_fio(real)
	_processar_fibra(delta, laser and gatilho and _trocando <= 0.0)
	_atualizar_tremor(real)
	_atualizar_efeitos(real)


# ------------------------------------------------------------------- tiro
func _disparar() -> void:
	var a := arma()
	if a["id"] == ID_CARIMBO:
		if _carimbo_recarga <= 0.0 and _carimbo_golpe < 0.0:
			_carimbo_golpe = 0.0
			_carimbo_recarga = CARIMBO_RECARGA
			_avisar("golpe", ["cima_baixo", CARIMBO_DURACAO])
		return
	if a["id"] == ID_TECLADO:
		_teclado_golpe = 0.0
		_avisar("golpe", ["direita_esquerda", TECLADO_DURACAO])
		_cooldown = maxf(TECLADO_DURACAO, 60.0 / maxf(float(a["rpm"]) * mult_cadencia * mecanicas.cadencia(), 1.0))
		_tocar("faca", 0.89, -7.0)
		return
	if a["id"] == ID_LASER:
		return
	if a["id"] == ID_MOUSE:
		_arremessar_mouse(a)
		return
	if a["id"] == ID_CAFE:
		_arremessar_cafe(a)
		return
	if a["id"] == ID_CHICOTE:
		_usar_chicote(a)
		return
	if a["id"] == ID_FOGO:
		# conta certa mesmo com poucos quadros por segundo: o atraso de um tiro desconta do próximo
		_cooldown = maxf(_cooldown, -0.05) + 60.0 / maxf(float(a["rpm"]) * mult_cadencia, 1.0)
		if not especiais.ativo(ID_FOGO):
			municao[indice]["pente"] -= 1
		_tiro_n += 1
		lanca.soprar(a)
		jogador.recuo.y += deg_to_rad(randf_range(-0.12, 0.12))
		_trauma = maxf(_trauma, float(a["tremor"]))
		return
	var biatrix: bool = a["id"] == "biatrix"
	_cooldown = 60.0 / maxf(float(a["rpm"]) * mult_cadencia * mecanicas.cadencia(), 1.0)
	var na_rajada := int(a.get("rajada", 1))
	if na_rajada > 1:  # tiros colados e depois uma pausa, sem mudar a média de tiros por minuto
		if _rajada <= 0:
			_rajada = na_rajada
		_rajada -= 1
		_cooldown = RAJADA_PASSO if _rajada > 0 else maxf(_cooldown * na_rajada - RAJADA_PASSO * (na_rajada - 1), RAJADA_PASSO)
	_maos.bater(_cooldown)
	var pingpong: bool = a["id"] == "pingpong" and _pp.size() == 2
	var latencia: bool = a["id"] == ID_LATENCIA
	var mao := mao_da_vez()
	if pingpong:
		# o tiro sai da pistola da vez (Ping na direita, Pong na esquerda)
		_cano.position = _pp[mao].position + (_turbinada.boca() if _turbinada else ModeloPingPong.BOCA)
		_pp_kick[mao] = 1.0
		if _turbinada:
			_turbinada.vez(mao)
	if especiais.ativo("smg") and a["id"] == "smg":
		_cooldown *= 0.7  # Flood de Ping: atira mais rápido e não gasta bala
	elif not (especiais.ativo("escopta") and a["id"] == "escopta"):
		municao[indice]["pente"] -= 1
	_tiro_n += 1

	var cam := jogador.camera
	var origem := cam.global_position
	var base := cam.global_transform.basis
	var disp := deg_to_rad(dispersao())
	var alvos: Dictionary = {}
	var primeiro_ponto: Variant = null
	var primeiro_refletido := false
	var bagos := 1 if latencia else maxi(int(a["bagos"]), 1)
	var penetra := clampi(int(a["penetracao"]), 0, 4) if latencia else int(a["penetracao"])
	var gira := randf() * TAU
	var satelite := latencia and Turbo.no_maximo(a)
	var grito: bool = a["id"] == "escopta" and Turbo.no_maximo(a)
	var batidas := PackedVector3Array()
	for b in bagos:
		# Escopeta: cada bago cai num anel do cone (o 1º perto da mira), para o tiro abrir igual sempre
		var ang := sqrt((b + randf()) / bagos) * disp
		var phi := gira + b * 2.39996
		var dir := (base * Vector3(sin(ang) * cos(phi), sin(ang) * sin(phi), -cos(ang))).normalized()
		var ponto := _raio(origem, dir, ALCANCE_SATELITE if satelite else float(a["alcance"]), float(a["dano"]), penetra, alvos, b < 4,
			biatrix or latencia, 4.0 if latencia else 2.0, 1.0 if latencia else 0.5,
			MASCARA_SATELITE if satelite else MASCARA_TIRO)
		if satelite:
			var parede := _furar_paredes(origem, dir, ponto)
			if not especiais.ativo(ID_LATENCIA):
				_enfraquecer_atras(alvos, origem, parede)
		if primeiro_ponto == null:
			primeiro_ponto = ponto
			primeiro_refletido = _raio_refletido
		if grito:
			batidas.append(ponto)
		elif pingpong and _turbinada:
			_mostrar_a_todos("_fx_especial", ["descarga", _cano.global_position, ponto, 0.0, Color.WHITE, "%d|0" % mao])
		elif latencia:
			var boca := _cano.global_position
			if (boca - origem).dot(dir) >= (ponto - origem).dot(dir):
				boca = origem + dir * 0.04
			elif mira_t > 0.5:  # na luneta o traço nasce mais longe, para não tapar a mira
				boca += dir * minf(3.0, boca.distance_to(ponto) * 0.5)
			_traco(boca, ponto, false, 2 if satelite else 1)
		elif b == 0 and (biatrix or _tiro_n % 3 == 1 or bagos > 1):
			_traco(_cano.global_position, ponto, biatrix)

	if float(a["explosao"]) > 0.0 and primeiro_ponto != null and not primeiro_refletido:
		var cor_impacto := COR_BIATRIX if biatrix else Color("#F7E7A1")
		if biatrix and Turbo.no_maximo(a):
			mecanicas.implodir(primeiro_ponto, float(a["explosao"]), float(a["dano"]))
		else:
			_explodir(primeiro_ponto, float(a["explosao"]), float(a["dano"]), alvos, cor_impacto)
	if a["id"] == "escopta" and especiais.ativo("escopta"):
		especiais.empurrar_chumbo(alvos)
	if grito:
		_gritar(_cano.global_position, batidas, especiais.ativo("escopta"))

	# aplica o dano somado por boneco (escopeta soma os bagos num número só, por região)
	var matou_cabeca := _aplicar_alvos(alvos, origem, float(a.get("membro", 1.0)))
	if matou_cabeca:
		_hitstop(0.05)

	# recuo e sensação
	var reducao := lerpf(1.0, 0.6, mira_t)
	jogador.recuo.x += deg_to_rad(float(a["recuo_v"]) * reducao)
	jogador.recuo.y += deg_to_rad(randf_range(-1.0, 1.0) * float(a["recuo_h"]) * reducao)
	bloom = minf(bloom + float(a["bloom"]), 4.0)
	_kick += float(a["chute"]) * (0.4 if pingpong else 1.0)
	_kick_lado = (1.0 if mao == 0 else -1.0) if pingpong else randf_range(-1.0, 1.0)
	_trauma = minf(_trauma + float(a["tremor"]) * lerpf(1.0, 0.6, mira_t), 1.0)
	_flash_t = 0.09 if biatrix else (0.0 if pingpong and _turbinada else 0.04)
	var clarao := COR_BIATRIX if biatrix else (Color("#BDF0FF") if latencia else Color.WHITE)
	_avisar("clarao", [clarao, _flash_t])
	(_flash.material_override as StandardMaterial3D).albedo_color = clarao
	_luz.light_color = clarao if biatrix or latencia else COR_CLARAO
	_flash.rotation.z = randf() * TAU
	var esc := 0.7 + float(a["dano"]) * float(a["bagos"]) / 250.0
	_flash.scale = Vector3.ONE * clampf(esc, 0.7, 2.2) * randf_range(0.85, 1.15)
	if _turbinada:
		_turbinada.disparar()
	elif latencia:
		_latencia.disparar()
	if biatrix:
		_energia_biatrix.disparar()
	elif not latencia and not (pingpong and _turbinada):  # raio não tem cápsula
		var de := _modelo.global_transform
		if pingpong:
			de = de * _pp[mao].transform
		_estojos.ejetar("pistola" if pingpong else String(a["id"]), de, base)
	_tocar(["pp_raio_ping", "pp_raio_pong"][mao] if pingpong and _turbinada else String(a["som"]), randf_range(0.95, 1.05))


## O último raio bateu no escudo do Sargento Rebote (e voltou).
var _raio_refletido := false


## Marca as paredes que o tiro do satélite atravessou, na entrada; porta, monitor e cadeira levam o empurrão.
## Devolve a distância da primeira parede (INF se não há).
func _furar_paredes(origem: Vector3, dir: Vector3, fim: Vector3) -> float:
	const PAREDES := 8
	var primeira := INF
	var q := PhysicsRayQueryParameters3D.create(origem, fim, MASCARA_TIRO & ~MASCARA_SATELITE, [jogador.get_rid()])
	for i in PAREDES:
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if r.is_empty():
			break
		var ponto: Vector3 = r["position"]
		var col: Object = r["collider"]
		if col and col.has_meta("interativo"):
			col.get_meta("interativo").levar_tiro(col, ponto, dir, 10.0)
			q.exclude = q.exclude + [r["rid"]]
		else:
			_marca(ponto, r["normal"])
			primeira = minf(primeira, origem.distance_to(ponto))
		_poeira(ponto, r["normal"], Color("#A8FFF0"), 6)
		q.from = ponto + dir * 0.4  # passa da parede e procura a próxima
	return primeira


func _enfraquecer_atras(alvos: Dictionary, origem: Vector3, parede: float) -> void:
	for info: Dictionary in alvos.values():
		if origem.distance_to(info["ponto"]) < parede:
			continue
		info["dano"] *= DANO_ATRAS_DA_PAREDE
		for regiao in info["regioes"]:
			info["regioes"][regiao] *= DANO_ATRAS_DA_PAREDE


## Lança um raio. Devolve o ponto final. Acertos em bonecos vão para "alvos".
func _raio(origem: Vector3, dir: Vector3, alcance: float, dano: float, penetra: int,
		alvos: Dictionary, com_efeito: bool, parar_no_alvo := false,
		bonus_cabeca := 2.0, retencao := 0.5, mascara := MASCARA_TIRO) -> Vector3:
	var atirou_de := origem
	_raio_refletido = false
	var espaco := get_world_3d().direct_space_state
	var excluir: Array[RID] = [jogador.get_rid()]
	var fim := origem + dir * alcance
	for passo in penetra + 1:
		var q := PhysicsRayQueryParameters3D.create(origem, fim, mascara, excluir)
		var r := espaco.intersect_ray(q)
		if r.is_empty():
			return fim
		var col: Object = r["collider"]
		if col and col.has_meta("rebote"):
			_raio_refletido = true
			(col.get_meta("rebote") as SargentoRebote).refletir(r["position"], atirou_de, dano)
			if com_efeito:
				_poeira(r["position"], r["normal"], Color("#77FFFF"), 6)
			return r["position"]
		if col and col.has_meta("boneco"):
			var boneco: Variant = col.get_meta("boneco")
			var regiao := regiao_de(boneco, col, r["position"])
			var cabeca := regiao == "cabeca"
			var d := dano * (bonus_cabeca if cabeca else 1.0)
			_somar_alvo(alvos, boneco, regiao, d, r["position"], dir)
			if com_efeito:
				_sangue(r["position"] - dir, r["position"], 1.0, cabeca, false, boneco)
			if parar_no_alvo and passo == penetra:
				return r["position"]
			excluir.append_array(boneco.corpos_rids())
			origem = r["position"]
			dano *= retencao
		elif col and col.has_meta("interativo"):
			# porta, monitor, cadeira...: leva o empurrão do tiro (interativos.gd); sem furo de bala,
			# porque o furo ficaria flutuando quando o objeto sai voando
			var tela: bool = col.get_meta("interativo").levar_tiro(col, r["position"], dir, dano)
			if tela:
				_tocar("chicote_estalo", 1.35, -6.0)
			if com_efeito or tela:
				_poeira(r["position"], r["normal"], Color("#BFE6FF") if tela else Color("#E9E4D8"), 16 if tela else 6)
			return r["position"]
		else:
			if com_efeito:
				_poeira(r["position"], r["normal"])
				_marca(r["position"], r["normal"])
			return r["position"]
	return fim


## Região do corpo que o raio acertou (criaturas dividem em cabeça, tronco, braços e pernas;
## o boneco de treino só tem cabeça e corpo).
static func regiao_de(boneco: Variant, col: Object, ponto: Vector3) -> String:
	var parte := String(col.get_meta("parte")) if col.has_meta("parte") else "corpo"
	if parte == "cabeca":
		return "cabeca"
	if boneco.has_method("regiao_do_ponto"):
		return boneco.regiao_do_ponto(ponto, parte)
	return "tronco"


## Soma o acerto no alvo, por região (os bagos da escopeta somam e entram uma vez só na vida).
static func _somar_alvo(alvos: Dictionary, boneco: Variant, regiao: String, d: float, ponto: Vector3, dir: Vector3) -> void:
	if not alvos.has(boneco):
		alvos[boneco] = {"dano": 0.0, "cabeca": false, "ponto": ponto, "forca": 0.0, "regioes": {}, "dir": dir}
	var info: Dictionary = alvos[boneco]
	info["dano"] += d
	info["cabeca"] = info["cabeca"] or regiao == "cabeca"
	info["forca"] += 1.0
	var reg: Dictionary = info["regioes"]
	reg[regiao] = float(reg.get(regiao, 0.0)) + d


## Aplica o dano somado de cada alvo, com número, sangue, sons e o que soltou.
## Devolve true se alguma morte foi com tiro na cabeça (hitstop).
func _aplicar_alvos(alvos: Dictionary, origem: Vector3, bonus_membro: float = 1.0, id_arma: String = "") -> bool:
	var id: String = arma()["id"] if id_arma.is_empty() else id_arma
	var matou_cabeca := false
	var mortes: Array = []
	for boneco in alvos.keys():
		# protegido pelo Curto: a bolha segura, sem pontos nem número (senão renderia pontos sem fim)
		if boneco is Zumbi and is_instance_valid(boneco.protetor):
			boneco.protetor.absorver()
			_poeira(alvos[boneco]["ponto"], -alvos[boneco]["dir"], Color("#3EF6FF"), 8)
			_tocar("chicote_plugue", 1.7, -7.0)
			alvos.erase(boneco)
	mecanicas.antes(id, alvos)
	for boneco in alvos:
		var info: Dictionary = alvos[boneco]
		var dano: float = info["dano"]
		var matou: bool
		if boneco.has_method("levar_dano_regioes"):
			var reg: Dictionary = info.get("regioes", {})
			if reg.is_empty():
				reg = {"tronco": dano}
			if id == ID_LASER and boneco is Zumbi:
				matou = boneco.levar_dano_regioes(reg, info["dir"], bonus_membro, ModeloFibraLaser.CORTE)
				boneco._flash = 0.0  # quem mostra o golpe é a queimadura; ficaria branca o tempo todo
			else:
				matou = boneco.levar_dano_regioes(reg, info.get("dir", Vector3.ZERO), bonus_membro)
			_efeito_soltos(boneco, origem, ModeloFibraLaser.CORTE if id == ID_LASER else Color("#D9B8F0"))
		else:
			matou = boneco.levar_dano(dano)
		# o fogo dá muitos golpezinhos: só mostra número, som e pontos de vez em quando, já somados
		var no_fogo := id == ID_FOGO
		if no_fogo:
			if boneco is Zumbi:
				boneco._flash = 0.0  # golpe sem parar: ficaria branca o tempo todo
			dano = lanca.conta(boneco, dano, matou)
		ultimo_dano = int(dano)
		ultimo_cabeca = info["cabeca"]
		if id == ID_LATENCIA:
			_marcar_pacote(info["ponto"])
			if matou and info["cabeca"]:
				_poeira(info["ponto"], -info["dir"], Color("#FF9CCE"), 15)
		elif (id != ID_LASER and (not no_fogo or dano > 0.0)) or matou:
			_numero_dano(info["ponto"], int(dano), info["cabeca"], matou)
		if matou:
			abates += 1
			mortes.append(info["ponto"])
			if id == "lutogun":
				_nome_lutogun_i = (_nome_lutogun_i + 1) % NOMES_LUTOGUN.size()
				_atualizar_visores_lutogun()
			_sangue(origem, info["ponto"], info["forca"], info["cabeca"], true, boneco)
			_tocar("morte", 1.12 if info["cabeca"] else 1.0)
			acertou.emit("morte", int(dano))
			if info["cabeca"]:
				matou_cabeca = true
		elif not no_fogo or dano > 0.0:
			if id != ID_LASER and not no_fogo:
				_tocar("cabeca" if info["cabeca"] else "acerto", 1.0, -4.0)
			acertou.emit("cabeca" if info["cabeca"] else "corpo", int(dano))
	mecanicas.depois(id, alvos, mortes)
	return matou_cabeca


## Membro (ou cabeça) que soltou: jorro de sangue no toco e um "puf" lilás de boneco desmontando.
func _efeito_soltos(boneco: Variant, origem: Vector3, cor := Color("#D9B8F0")) -> void:
	var soltos: Array = boneco.get("ultimos_soltos") if boneco.get("ultimos_soltos") != null else []
	for s in soltos:
		var ponto: Vector3 = s["ponto"]
		_sangue(origem, ponto, 3.0, s["regiao"] == "cabeca", true, boneco)
		var p := _proxima_particula()
		p.global_position = ponto
		p.color = cor
		p.amount = 14
		p.lifetime = 0.45
		p.initial_velocity_min = 1.2
		p.initial_velocity_max = 3.0
		p.restart()
		_trauma = minf(_trauma + 0.12, 1.0)
		_tocar("morte", 1.35, -6.0)
		membro_solto.emit(String(s["regiao"]))


func _explodir(ponto: Vector3, raio: float, dano: float, alvos: Dictionary, cor: Color) -> void:
	_trauma = minf(_trauma + 0.35, 1.0)
	_tocar("explosao", randf_range(0.95, 1.05))
	_estilhacos(ponto, cor)
	get_tree().call_group("interativos", "explosao", ponto, raio, dano)
	_somar_explosao(ponto, raio, dano, alvos)


func _estilhacos(ponto: Vector3, cor: Color) -> void:
	_avisar("estilhacos", [ponto, cor])
	var p := _proxima_particula()
	p.global_position = ponto
	p.color = cor
	p.amount = 40
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 7.0
	p.restart()


func _somar_explosao(ponto: Vector3, raio: float, dano: float, alvos: Dictionary, mascara := 0) -> void:
	for b in get_tree().get_nodes_in_group("bonecos"):
		var boneco: Variant = b
		if boneco == null or not boneco.has_method("levar_dano") or alvos.has(boneco) or boneco.morto or not boneco.is_visible_in_tree():
			continue
		var centro: Vector3 = boneco.centro()
		var dist := centro.distance_to(ponto)
		if dist <= raio:
			if mascara != 0 and not centro.is_equal_approx(ponto):
				var q := PhysicsRayQueryParameters3D.create(ponto, centro, mascara, [jogador.get_rid()])
				q.hit_from_inside = true
				var r := get_world_3d().direct_space_state.intersect_ray(q)
				if not r.is_empty():
					var col: Object = r["collider"]
					if not col.has_meta("boneco") or col.get_meta("boneco") != boneco:
						continue
			var d := dano * (1.0 - 0.5 * dist / raio)
			_somar_alvo(alvos, boneco, "tronco", d, centro, ponto.direction_to(centro))
			alvos[boneco]["forca"] = 2.0


func facada() -> void:
	if _faca_cd > 0.0 or jogador == null:
		return
	_faca_cd = FACA_ESPERA
	_faca_anim = 1.0
	_avisar("golpe", ["faca", 0.25])
	recarregando = false
	_tocar("faca", randf_range(0.95, 1.08))
	var cam := jogador.camera
	var dir := -cam.global_transform.basis.z
	var espaco := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + dir * FACA_ALCANCE, MASCARA_TIRO, [jogador.get_rid()])
	var r := espaco.intersect_ray(q)
	if r.is_empty():
		return
	var col: Object = r["collider"]
	if col and col.has_meta("interativo"):
		col.get_meta("interativo").levar_tiro(col, r["position"], dir, FACA_DANO)
		_trauma = minf(_trauma + 0.15, 1.0)
	elif col and col.has_meta("boneco"):
		var boneco: Variant = col.get_meta("boneco")
		var alvos := {}
		_somar_alvo(alvos, boneco, regiao_de(boneco, col, r["position"]), FACA_DANO, r["position"], dir)
		alvos[boneco]["cabeca"] = false  # facada não conta como tiro na cabeça
		_sangue(cam.global_position, r["position"], 1.5, false, false, boneco)
		_trauma = minf(_trauma + 0.25, 1.0)
		if _aplicar_alvos(alvos, cam.global_position) or boneco.morto:
			_hitstop(0.06)
	else:
		_poeira(r["position"], r["normal"])


func _hitstop(dur: float) -> void:
	if Qte.ativo:
		return  # o QTE manda no tempo
	Engine.time_scale = 0.05
	get_tree().create_timer(dur, true, false, true).timeout.connect(func() -> void:
		if not Qte.ativo:
			Engine.time_scale = 1.0)


# ------------------------------------------------------------ arma na mão
## Troca a roupa da arma que já está na mão (acabou de subir de turbo).
func vestir_turbo() -> void:
	if _modelo:
		_montar_modelo()


func ping_latencia() -> int:
	return _latencia.ping() if _latencia else 0


## Raio X ligado: a Latência Zero do 2º turbo está na mão.
func ve_atraves() -> bool:
	return arma()["id"] == ID_LATENCIA and Turbo.no_maximo(arma())


func _montar_modelo() -> void:
	if _chicote:
		_chicote.cancelar()
	_vista_chicote = null
	_latencia = null
	_carimbo = null
	_almofada_carimbo = null
	_carimbo_golpe = -1.0
	_teclado = null
	_teclado_golpe = -1.0
	if _fibra:
		_parar_fibra()
		_fibra.hide()
		_fibra = null
	if lanca:
		lanca.parar()
	_lanca_mao = null
	if _modelo:
		_modelo.queue_free()
	_visores_lutogun.clear()
	_energia_biatrix = null
	_turbinada = null
	_febre_curta = 0.0
	_mouse_mao = null
	_mouse_gesto = 0.0
	_mouse_pega = 0.0
	_vista_cafe = null
	_arremesso_cafe = 0.0
	_gole = -1.0
	_pp.clear()
	carga = -1.0
	_golpe_t = -1.0
	_golpe_acertou = true
	var a := arma()
	var id := String(a["id"])
	_modelo = Node3D.new()
	_modelo.name = "ArmaNaMao"
	_modelo.scale = Vector3.ONE * (ESCALA_METRALHAPING if id == "smg" else (ESCALA_PINGPONG if id == "pingpong" else (ESCALA_LANCA if id == ID_FOGO else ESCALA_MAO)))
	add_child(_modelo)
	_modelo.position = POS_QUADRIL + Vector3(0, -0.3, 0)
	var cor := Color(String(a["cor"]))
	var pos_cano := Vector3(0, 0.01, -0.3)
	var apoio_movel: Node3D
	match id:
		"pistola", "smg", "lutogun", "biatrix":
			var cena: PackedScene = MODELOS[id]
			var vista := cena.instantiate() as Node3D
			_modelo.add_child(vista)
			var boca := vista.get_node("Boca") as Marker3D
			pos_cano = boca.position
			var carcaca := vista.get_node("Carcaca") as MeshInstance3D
			var pintura := carcaca.material_override as StandardMaterial3D
			if not pintura.albedo_color.is_equal_approx(cor):
				pintura = pintura.duplicate()
				pintura.albedo_color = cor
				pintura.emission = cor
				carcaca.material_override = pintura
			if id == "lutogun":
				_visores_lutogun.assign([vista.get_node("VisorEsquerdo"), vista.get_node("VisorDireito")])
				_atualizar_visores_lutogun()
			if id == "biatrix":
				_energia_biatrix = vista.get_node("Energia") as EnergiaBiatrix
		"escopta":
			_modelo.add_child(ModeloEscopta.criar())
			pos_cano = Vector3(0, 0.022, ModeloEscopta.CANO_Z)
		"pingpong":
			var ping := ModeloPingPong.criar(ModeloPingPong.PING)
			var pong := ModeloPingPong.criar(ModeloPingPong.PONG)
			pong.position = Vector3(-SEPARACAO_PP, 0, 0)
			_modelo.add_child(ping)
			_modelo.add_child(pong)
			_pp.assign([ping, pong])
			_pp_kick.assign([0.0, 0.0])
			pos_cano = ModeloPingPong.BOCA
		ID_MOUSE:
			_montar_mouse()
		ID_CAFE:
			_montar_cafe()
		ID_CHICOTE:
			_montar_chicote()
		ID_LATENCIA:
			_latencia = ModeloLatencia.criar()
			_latencia.name = "LatenciaZero"
			_modelo.add_child(_latencia)
			pos_cano = ModeloLatencia.BOCA
		ID_LASER:
			_fibra = ModeloFibraLaser.criar(true)
			_fibra.name = "FibraLaser"
			_modelo.add_child(_fibra)
			pos_cano = _fibra.boca()
			if _som_fibra.stream == null:
				var wav := load("res://dados/sons/fibra_zumbido.wav") as AudioStreamWAV
				if wav:
					wav = wav.duplicate()
					wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
					wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
					_som_fibra.stream = wav
		ID_FOGO:
			_lanca_mao = ModeloLancaChamas.criar()
			_modelo.add_child(_lanca_mao)
			pos_cano = _lanca_mao.boca()
		ID_TECLADO:
			_teclado = ModeloTecladoMecanico.criar(true)
			_teclado.name = "TecladoMecanico"
			_modelo.add_child(_teclado)
		ID_CARIMBO:
			_carimbo = ModeloCarimbo.criar()
			_carimbo.name = "CarimboDemitido"
			_carimbo.rotation = GIRO_CARIMBO
			_modelo.add_child(_carimbo)
			_almofada_carimbo = ModeloCarimbo.criar_almofada()
			_modelo.add_child(_almofada_carimbo)
			_montar_confetes_carimbo()
		"katana":
			var pivo := Node3D.new()
			pivo.name = "Katana"
			pivo.rotation.x = GIRO_KATANA
			pivo.add_child(ModeloKatana.criar())
			if _mat_sangue_katana == null:
				_mat_sangue_katana = ModeloKatana.material_sangue()
			var sangue_lamina := MeshInstance3D.new()
			sangue_lamina.name = "SangueNaLamina"
			sangue_lamina.mesh = ModeloKatana.malha_sangue()
			sangue_lamina.material_override = _mat_sangue_katana
			sangue_lamina.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pivo.add_child(sangue_lamina)
			_modelo.add_child(pivo)
			_pivo_katana = pivo
			_rastro = MeshInstance3D.new()
			_rastro.name = "RastroCorte"
			_rastro.mesh = ImmediateMesh.new()
			_rastro.material_override = _material_rastro()
			_rastro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_modelo.add_child(_rastro)
			_rastro_pts.clear()
			pos_cano = pivo.transform * ModeloKatana.PONTA
		_:
			_caixa(Vector3(0.06, 0.08, 0.3), Vector3(0, 0, -0.08), cor)
	if _cano.get_parent():
		_cano.get_parent().remove_child(_cano)
	VisualTurbo.vestir(_modelo, id, Turbo.nivel(a))
	_turbinada = _modelo.find_child("RoupaTurbo", true, false) as ModeloTurbo
	if _turbinada:
		pos_cano = _turbinada.boca()
		if _turbinada is ModeloKatanaTurbo:
			_turbinada.sujar_com(_mat_sangue_katana)
			pos_cano = _pivo_katana.transform * pos_cano
		if _turbinada is ModeloPingpongTurbo:
			_pp.assign(_turbinada.pistolas)
		if _turbinada is ModeloLatencia:
			_latencia = _turbinada
		if _turbinada is ModeloLancaChamas:
			_lanca_mao = _turbinada
		if _turbinada is ModeloFibraLaser:
			_fibra = _turbinada
		if not _turbinada.visores().is_empty():
			_visores_lutogun = _turbinada.visores().duplicate()
			_atualizar_visores_lutogun()
	_cano.position = pos_cano
	_modelo.add_child(_cano)
	_maos = MaosArma.new()
	_maos.name = "Maos"
	_modelo.add_child(_maos)
	_maos.pivo_direita = _carimbo
	_maos.montar(id, apoio_movel)
	if _almofada_carimbo:
		_almofada_carimbo.transform = _maos.montagem_almofada()
	if _fibra:
		_fibra.ajustar_punho(_maos.montagem_antebraco_direito())


## "quantos" nomes diferentes, a começar pelo que está escrito na arma.
func nomes_lutogun(quantos: int) -> Array[String]:
	var nomes: Array[String] = []
	for k in NOMES_LUTOGUN.size():
		var nome: String = NOMES_LUTOGUN[(_nome_lutogun_i + k) % NOMES_LUTOGUN.size()]
		if nome not in nomes:
			nomes.append(nome)
	return nomes.slice(0, quantos)


func _atualizar_visores_lutogun() -> void:
	for visor in _visores_lutogun:
		visor.text = NOMES_LUTOGUN[_nome_lutogun_i]


func _caixa(t: Vector3, p: Vector3, cor: Color, inclina: float = 0.0, brilha: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = t
	mi.mesh = m
	mi.position = p
	mi.rotation.x = inclina
	mi.material_override = Catalogo.material(cor, brilha)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_modelo.add_child(mi)
	return mi


func _animar_modelo(dt: float, suave: float) -> void:
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-16.0 * dt))
	_sway = _sway.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * dt))
	var mov := jogador.movendo() if jogador.is_on_floor() else 0.0
	_bob += dt * (6.0 + 5.0 * mov) * maxf(mov, 0.0)
	var mult := 1.0 - suave * 0.85
	var bob := Vector3(sin(_bob) * 0.012, -absf(cos(_bob)) * 0.01, 0) * mov * mult
	var respira := Vector3(0, sin(_t * 1.6) * 0.002, 0) * mult
	var sway := Vector3(-_sway.x, _sway.y, 0) * 0.00012 * mult
	var id: String = arma()["id"]
	var pos_quadril := POS_QUADRIL_RD if id == "pistola" else POS_QUADRIL
	if id == "smg":
		pos_quadril = POS_QUADRIL_METRALHAPING
	var pos_mira := POS_MIRA_METRALHAPING if id == "smg" else POS_MIRA
	if _turbinada:
		_febre_curta = maxf(_febre_curta - dt, 0.0)
		_turbinada.febre = 1.0 if especiais.ativo(id) or _febre_curta > 0.0 else 0.0
		_turbinada.estado(pente() > 0, recarregando)
	if id == "biatrix":
		pos_quadril = POS_QUADRIL_BIATRIX
		pos_mira = POS_MIRA_BIATRIX
	elif id == "pingpong":
		pos_quadril = POS_QUADRIL_PINGPONG
		pos_mira = POS_MIRA_PINGPONG
	elif id == "katana":
		pos_quadril = POS_KATANA
		pos_mira = POS_KATANA
	elif id == ID_MOUSE:
		pos_quadril = POS_MOUSE
		pos_mira = POS_MOUSE
	elif id == ID_CAFE:
		pos_quadril = POS_CAFE
		pos_mira = POS_CAFE
	elif id == ID_CHICOTE:
		pos_quadril = POS_CHICOTE
		pos_mira = POS_CHICOTE
	elif id == ID_LASER:
		pos_quadril = POS_FIBRA
		pos_mira = POS_FIBRA
	elif id == ID_FOGO:
		pos_quadril = POS_LANCA
		pos_mira = POS_LANCA
		if _lanca_mao:
			_lanca_mao.animar(dt, lanca.soprando(), float(pente()) / maxf(float(arma()["pente"]), 1.0), progresso_recarga(), _maos.posicao_esquerda())
			if lanca.soprando():  # o jato treme na mão
				bob += Vector3(sin(_t * 61.0), sin(_t * 47.0 + 1.0), 0.0) * 0.0022
				_kick = maxf(_kick, 0.012)
	elif id == ID_TECLADO:
		pos_quadril = POS_TECLADO
		pos_mira = POS_TECLADO
	elif id == ID_CARIMBO:
		pos_quadril = POS_CARIMBO
		pos_mira = POS_CARIMBO
	elif id == ID_LATENCIA:
		pos_quadril = POS_LATENCIA
		pos_mira = POS_MIRA_LATENCIA
		var progresso := progresso_recarga()
		_latencia.animar_sim(progresso)
		var pega_sim := smoothstep(0.10, 0.31, progresso) * (1.0 - smoothstep(0.72, 0.95, progresso))
		_maos.desloc_apoio = ModeloLatencia.APOIO.lerp(_latencia.cartao.position + ModeloLatencia.PEGA_SIM, pega_sim) \
			- ModeloLatencia.APOIO
		_modelo.visible = suave < 0.84
	if _turbinada:
		pos_mira.y -= _turbinada.desce_na_mira()
	var pos := pos_quadril.lerp(pos_mira, suave) + bob + respira + sway
	pos.z += _kick
	pos.x += _kick * _kick_lado * 0.2
	if mecanicas.cafeina > 0.0:  # mão tremendo de tanto café
		pos += Vector3(_ruido.get_noise_2d(_t * 60.0, 7.0), _ruido.get_noise_2d(_t * 60.0, 70.0), 0.0) * 0.004 * mult
	var rot := Vector3(_kick * 3.0, -_sway.x * 0.0008 * mult, _kick * _kick_lado * 0.5)
	var giro_quadril := GIRO_QUADRIL
	if id == "pingpong":
		giro_quadril = 3.0  # as duas apontam para a frente
	elif id == "katana":
		giro_quadril = 0.0
	elif id in [ID_CAFE, ID_LASER, ID_CARIMBO]:
		giro_quadril = 0.0
	elif id == ID_LATENCIA:
		giro_quadril = 24.0
	rot.y += deg_to_rad(giro_quadril) * (1.0 - suave)
	var giro_katana := Quaternion.IDENTITY
	if id == "katana":
		var k := _animar_katana(dt)
		pos += k[0]
		giro_katana = k[1]
	elif id == ID_MOUSE:
		var gesto := _animar_mao_mouse(dt)
		pos += gesto[0]
		rot = rot * 0.35 + gesto[1]
	elif id == ID_CAFE:
		_animar_cafe(dt)
	elif id == ID_CHICOTE:
		var gesto := _chicote.gesto()
		var armando := _chicote.armando()
		pos += Vector3(-0.11, 0.055, -0.19) * gesto + Vector3(0.05, 0.13, 0.10) * armando
		rot += Vector3(0.59, 0.30, 0.39) * (1.0 - gesto) + Vector3(0.45, -0.10, -0.35) * armando
		_maos.desloc_ombro = Vector3(-0.08, 0.018, -0.07) * gesto + Vector3(0.03, 0.05, 0.05) * armando
		_vista_chicote.get_node("CaboEnrolado").visible = not _chicote.ativo()
	elif id == ID_TECLADO:
		var t := _teclado_golpe
		var preparo := smoothstep(0.0, 0.11, t) * (1.0 - smoothstep(0.11, 0.23, t))
		var varrida := smoothstep(0.11, 0.31, t) * (1.0 - smoothstep(0.34, TECLADO_DURACAO, t))
		pos += Vector3(0.13, -0.04, 0.02) * preparo + Vector3(-0.39, 0.12, -0.13) * varrida
		rot = GIRO_TECLADO + rot * 0.20 + Vector3(-0.07, -0.63, -0.26) * preparo \
			+ Vector3(-0.08, 2.02, 0.31) * varrida
		_maos.desloc_ombro = Vector3(-0.13, 0.04, -0.09) * varrida
	if _pp.size() == 2:
		# cada pistola tem o seu chute (volta e sobe o cano); a mão vai junto
		for i in 2:
			_pp_kick[i] = move_toward(_pp_kick[i], 0.0, dt * 9.0)
			var kk := _pp_kick[i] * _pp_kick[i]
			_pp[i].position = Vector3(-SEPARACAO_PP * i, 0.0, 0.045 * kk)
			_pp[i].rotation.x = 0.32 * kk
		_maos.desloc_direita = _pp[0].position + Vector3(0, 0, 0)
		_maos.desloc_apoio = _pp[1].position + Vector3(SEPARACAO_PP, 0, 0)
	if recarregando:
		pos.y -= _maos.queda_recarga()
		rot += _maos.giro_recarga()
	if _trocando > 0.0:
		pos.y -= 0.3 * (_trocando / TEMPO_TROCA)
	_guardada = move_toward(_guardada, 1.0 if maos_ocupadas else 0.0, dt * 4.5)
	pos.y -= 0.75 * _guardada * _guardada
	if _faca_anim > 0.0:
		_faca_anim = maxf(_faca_anim - dt * 4.0, 0.0)
		var k := sin(_faca_anim * PI)
		pos += Vector3(-0.12, 0.02, -0.15) * k
		rot.y += 0.8 * k
	if id == "katana":
		# golpe rápido: segue quase direto (senão o atraso come o corte)
		var vel := 60.0 if _golpe_t >= 0.0 else 26.0
		_modelo.position = _modelo.position.lerp(pos, 1.0 - exp(-vel * dt))
		var alvo_q := giro_katana * Quaternion.from_euler(rot - Vector3(0, deg_to_rad(giro_quadril) * (1.0 - suave), 0))
		_modelo.quaternion = _modelo.quaternion.slerp(alvo_q, 1.0 - exp(-vel * dt))
		# o ombro acompanha a mão: o braço inteiro atravessa a tela, não só o antebraço
		_maos.desloc_ombro = (_modelo.position - POS_KATANA) * 1.0
		_atualizar_rastro(dt)
	else:
		_modelo.position = _modelo.position.lerp(pos, 1.0 - exp(-28.0 * dt))
		_modelo.rotation = _modelo.rotation.lerp(rot, 1.0 - exp(-22.0 * dt))
	if _carimbo:
		_animar_carimbo()
	_maos.atualizar(dt, recarregando and id not in [ID_CAFE, ID_LATENCIA], progresso_recarga())
	if _almofada_carimbo:
		_almofada_carimbo.transform = _maos.montagem_almofada()
		ModeloCarimbo.atualizar_tinta(_almofada_carimbo, tinta_carimbo())
	if _fibra:
		_fibra.ajustar_punho(_maos.montagem_antebraco_direito())
	if _teclado:
		_teclado.animar(dt, bonus_teclado())


func _atualizar_tremor(dt: float) -> void:
	_trauma = maxf(_trauma - dt * 1.8, 0.0)
	var s: float = _trauma * _trauma * float(Opcoes.pegar("camera/tremor"))
	var cam := jogador.camera
	cam.h_offset = 0.05 * s * _ruido.get_noise_2d(_t * 40.0, 0.0)
	cam.v_offset = 0.05 * s * _ruido.get_noise_2d(0.0, _t * 40.0)
	jogador.rolagem = deg_to_rad(3.0) * s * _ruido.get_noise_2d(_t * 40.0, 100.0)


# ------------------------------------------------------------ mouse bumerangue

func mouse_na_mao() -> bool:
	return _voo_mouse == null or not _voo_mouse.em_voo


func _montar_mouse() -> void:
	_mouse_mao = ModeloMouseBumerangue.criar()
	_mouse_mao.basis = Basis(Vector3.RIGHT, GIRO_MOUSE.x) * Basis(Vector3.UP, GIRO_MOUSE.y) * Basis.from_scale(Vector3.ONE * 0.94)
	_mouse_mao.mostrar_laco(false)
	_modelo.add_child(_mouse_mao)
	_mouse_mao.visible = mouse_na_mao()
	if _voo_mouse == null and jogador:
		_voo_mouse = VooMouse.new()
		_voo_mouse.name = "VooMouse"
		_voo_mouse.fio_na_mao = true
		add_child(_voo_mouse)
		_voo_mouse.configurar(_destino_mouse, _pulso_mouse, jogador.get_rid(), MASCARA_TIRO)
		_voo_mouse.atingiu.connect(_mouse_acertou)
		_voo_mouse.pegou.connect(_pegar_mouse)


## O modelo à vista: no 2º turbo é o rato, que mora dentro do mouse normal.
func _mouse_vista() -> ModeloMouseBumerangue:
	return _turbinada as ModeloMouseBumerangue if _turbinada is ModeloMouseBumerangue else _mouse_mao


## O fio na mão, depois que a arma já está no lugar deste quadro.
func _balancar_fio(dt: float) -> void:
	if _voo_mouse == null or _voo_mouse.em_voo:
		return
	if not is_instance_valid(_mouse_mao) or not _mouse_mao.is_visible_in_tree():
		_voo_mouse.soltar_fio()
		return
	var vista := _mouse_vista()
	var cam := jogador.camera.global_basis
	_voo_mouse.segurar(dt, _pulso_mouse(), vista.to_global(vista.saida()), (vista.global_basis * vista.rumo_do_fio()).normalized(),
		cam.x * -0.115 - cam.y * 0.030, Turbo.nivel(arma()))


## Mão do Mouse Bumerangue. Devolve [deslocamento, giro] da arma inteira.
## Arremesso: chicotada para a frente com os dedos abrindo; depois a mão espera de palma para
## cima, sobe quando o mouse chega perto e fecha com um tranco ao pegar.
func _animar_mao_mouse(dt: float) -> Array[Vector3]:
	_mouse_gesto = move_toward(_mouse_gesto, 0.0, dt / TEMPO_ARREMESSO_MOUSE)
	_mouse_pega = move_toward(_mouse_pega, 0.0, dt / TEMPO_PEGA_MOUSE)
	var mao := _maos.mao_mouse
	var desloc := Vector3.ZERO
	var giro := Vector3.ZERO
	var chicote := 0.0
	if mouse_na_mao():
		var fecha := smoothstep(0.0, 0.45, 1.0 - _mouse_pega)
		mao.mostrar(MaoMouse.Pose.ESPERA, MaoMouse.Pose.SEGURA, fecha)
		var tranco := sin(_mouse_pega * PI * 0.8)
		desloc = Vector3(0.012, -0.030, 0.045) * tranco
		giro = Vector3(-0.12, 0.0, -0.10) * tranco
	else:
		var t := 1.0 - _mouse_gesto
		# sai rápido, segura um instante no fim do movimento e volta devagar
		chicote = smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.42, 1.0, t))
		if t < 0.45:
			mao.mostrar(MaoMouse.Pose.SEGURA, MaoMouse.Pose.SOLTA, t / 0.14)
		else:
			mao.mostrar(MaoMouse.Pose.SOLTA, MaoMouse.Pose.ESPERA, (t - 0.45) / 0.50)
		var chega := _voo_mouse.chegando()
		if chega > 0.0 and t >= 1.0:
			mao.mostrar(MaoMouse.Pose.ESPERA, MaoMouse.Pose.SOLTA, chega * 0.6)
		desloc = Vector3(-0.100, 0.050, -0.130) * chicote + Vector3(-0.015, 0.030, -0.040) * chega \
			+ Vector3(0.0, -0.010 + sin(_t * 5.0) * 0.003, 0.0) * smoothstep(0.6, 1.0, t)
	_maos.giro_extra_direita = Vector3(-0.30, 0.34, 0.30) * chicote
	_maos.desloc_ombro = Vector3(-0.09, 0.02, -0.06) * chicote
	return [desloc, giro]


func _destino_mouse() -> Vector3:
	if is_instance_valid(_mouse_mao):
		return _mouse_mao.global_position
	return jogador.camera.to_global(POS_MOUSE)


func _pulso_mouse() -> Vector3:
	return _maos.posicao_pulso_direito()


func _arremessar_mouse(a: Dictionary) -> void:
	if not mouse_na_mao() or _voo_mouse == null:
		return
	var cam := jogador.camera
	var frente := -cam.global_basis.z.normalized()
	var alcance := float(a["alcance"])
	var consulta := PhysicsRayQueryParameters3D.create(cam.global_position,
		cam.global_position + frente * alcance, MASCARA_TIRO, [jogador.get_rid()])
	var espaco := get_world_3d().direct_space_state
	var mira := espaco.intersect_ray(consulta)
	# O clique mira a trajetória, mas é o mouse em movimento que dá o dano.
	var origem := _destino_mouse()
	var alvo: Vector3 = mira.get("position", cam.global_position + frente * alcance)
	consulta.to = origem
	var obstaculo := espaco.intersect_ray(consulta)
	if not obstaculo.is_empty():
		origem = (obstaculo["position"] as Vector3).move_toward(cam.global_position, 0.05)
	var direcao := (alvo - origem).normalized() if alvo.distance_squared_to(origem) > 0.09 else frente
	_mouse_mao.hide()
	_mouse_gesto = 1.0
	_cooldown = 60.0 / maxf(float(a["rpm"]) * mult_cadencia * mecanicas.cadencia(), 1.0)
	_voo_mouse.lancar(origem, direcao, alcance, float(a["dano"]), _mouse_mao.global_rotation.y, Turbo.nivel(a))
	_avisar("mouse", [direcao, alcance, Turbo.nivel(a)])
	_tocar(String(a["som"]))


func _pegar_mouse() -> void:
	_avisar("mouse_volta", [])
	if is_instance_valid(_mouse_mao):
		_mouse_mao.show()
		_mouse_vista().clicar(0)
		_mouse_vista().clicar(1)
		_mouse_pega = 1.0
	_tocar("mouse_clique")


func _mouse_acertou(alvo: Node3D, colisao: Object, ponto: Vector3, normal: Vector3,
			direcao: Vector3, dano: float) -> void:
	var regiao := regiao_de(alvo, colisao, ponto)
	var alvos: Dictionary = {}
	_somar_alvo(alvos, alvo, regiao, dano * (2.0 if regiao == "cabeca" else 1.0), ponto, direcao)
	if _mouse_vista() is ModeloMouseTurbo:
		_aplicar_alvos(alvos, ponto - direcao, 0.0, ID_MOUSE)
		return  # a caixa de seleção já mostra quem foi clicado
	var cursor := Label3D.new()
	cursor.text = "➤"
	cursor.font_size = 52
	cursor.pixel_size = 0.003
	cursor.modulate = ModeloMouseBumerangue.CREME
	cursor.outline_modulate = ModeloMouseBumerangue.TINTA
	cursor.outline_size = 8
	(colisao as Node3D).add_child(cursor)
	var fora := normal if not normal.is_zero_approx() else -direcao
	cursor.global_position = ponto + fora * 0.045
	cursor.look_at(cursor.global_position - fora, Vector3.RIGHT if absf(fora.y) > 0.98 else Vector3.UP)
	cursor.rotate_object_local(Vector3.BACK, 2.25)
	cursor.create_tween().tween_interval(0.34).finished.connect(cursor.queue_free)
	_aplicar_alvos(alvos, ponto - direcao, 0.0, ID_MOUSE)


# -------------------------------------------------------------- cafeteira

func _montar_cafe() -> void:
	_vista_cafe = ModeloCafeteira.new()
	_vista_cafe.name = "Cafeteira"
	_modelo.add_child(_vista_cafe)
	if _efeito_cafe == null:
		_efeito_cafe = EfeitoCafe.new()
		_efeito_cafe.name = "EfeitoCafe"
		_efeito_cafe.configurar(jogador.get_rid(), MASCARA_TIRO)
		add_child(_efeito_cafe)
		_efeito_cafe.dano.connect(_dano_cafe)
		_efeito_cafe.espirrou.connect(_cafe_quebrou)
		_efeito_cafe.escorregou.connect(_cafe_escorregou)
		_efeito_cafe.strike.connect(_cafe_strike)


func _arremessar_cafe(a: Dictionary) -> void:
	if pente() <= 0 or recarregando or _vista_cafe == null or _gole >= 0.0:
		return
	var cam := jogador.camera
	var espaco := get_world_3d().direct_space_state
	var direcao := -cam.global_basis.z.normalized()
	var fim := cam.global_position + direcao * float(a["alcance"])
	var consulta := PhysicsRayQueryParameters3D.create(cam.global_position, fim, MASCARA_TIRO, [jogador.get_rid()])
	var mira := espaco.intersect_ray(consulta)
	var origem := _vista_cafe.copo.global_position
	consulta.to = origem
	var obstaculo := espaco.intersect_ray(consulta)
	if not obstaculo.is_empty():
		origem = (obstaculo["position"] as Vector3).move_toward(cam.global_position, 0.045)
	municao[indice]["pente"] -= 1
	_cooldown = 60.0 / maxf(float(a["rpm"]) * mult_cadencia * mecanicas.cadencia(), 1.0)
	_arremesso_cafe = 1.0
	_vista_cafe.copo.hide()
	_lancar_copo(origem, mira.get("position", fim), float(a["dano"]))
	if _turbinada:
		_turbinada.disparar()
	_tocar(String(a["som"]), 1.22, -9.0)


func _lancar_copo(origem: Vector3, alvo: Vector3, impacto: float) -> void:
	if _efeito_cafe == null:
		return
	_ajustar_cafe()
	_efeito_cafe.lancar(origem, alvo, impacto, _efeito_cafe.nobre)
	_avisar("cafe", [alvo, _efeito_cafe.duracao, _efeito_cafe.tamanho, _efeito_cafe.nobre])


## Passa o turbo da xícara para a poça.
func _ajustar_cafe() -> void:
	var a: Dictionary = armas[indice_de(ID_CAFE)]
	_efeito_cafe.duracao = _efeito(ID_CAFE)
	_efeito_cafe.tamanho = float(a.get("poca", 1.0))
	_efeito_cafe.nobre = Turbo.no_maximo(a)


func poca_da_onda(ponto: Vector3) -> void:
	_ajustar_cafe()
	_efeito_cafe.deixar_poca(ponto + Vector3.UP * 0.3, true, null, 1.1)
	_avisar("cafe_poca", [ponto + Vector3.UP * 0.3, _efeito_cafe.duracao, _efeito_cafe.tamanho])


func _cafe_quebrou() -> void:
	_tocar("cafe_quebra", randf_range(0.95, 1.08), -3.0)
	_trauma = minf(_trauma + 0.12, 1.0)


var _t_escorrega := 0.0


func _cafe_escorregou(_z: Zumbi) -> void:
	if _t >= _t_escorrega:  # caem vários juntos: um apito só
		_t_escorrega = _t + 0.12
		_tocar("cafe_escorrega", randf_range(0.9, 1.15), -6.0)


func _cafe_strike(quantas: int, onde: Vector3) -> void:
	if not Turbo.no_maximo(armas[indice_de(ID_CAFE)]):
		return
	_mostrar_a_todos("_fx_especial", ["palavra", onde + Vector3.UP * 1.0, Vector3.ZERO, 1.0, Color("#FFD35C"), "STRIKE x%d!" % quantas])
	_tocar("carimbo_pof", 0.8, -4.0)


## Botão direito com a xícara cheia: bebe em vez de jogar. A cafeína entra no meio do gole e vale para
## qualquer arma. Vazia, a xícara enche sozinha.
func _processar_cafe(delta: float, quer_beber: bool) -> void:
	if _gole >= 0.0:
		var antes := _gole
		_gole += delta / 0.75
		if antes < 0.55 and _gole >= 0.55:
			municao[indice]["pente"] = maxi(pente() - 1, 0)
			mecanicas.beber(mecanicas.CAFEINA_DURA * _efeito(ID_CAFE))
			_tocar("cafe_ligou", 1.0, -3.0)
			if _turbinada:
				_turbinada.disparar()
		if _gole >= 1.0:
			_gole = -1.0
	elif quer_beber and pente() > 0 and not recarregando and _trocando <= 0.0 and _arremesso_cafe <= 0.2 and mecanicas.cafeina < 1.0:
		_gole = 0.0
		_tocar("perk_gole", 1.05, -4.0)
	elif pente() <= 0 and not recarregando and _arremesso_cafe <= 0.0 and _trocando <= 0.0 and (reserva() > 0 or infinita()):
		recarregar()


func _animar_cafe(dt: float) -> void:
	_arremesso_cafe = move_toward(_arremesso_cafe, 0.0, dt * 2.9)
	var gesto := sin(pow(_arremesso_cafe, 0.72) * PI * 0.86)
	var progresso := progresso_recarga()
	var nivel := 1.0 if pente() > 0 else smoothstep(0.34, 0.78, progresso)
	gesto *= 1.0 - smoothstep(0.0, 0.25, progresso)
	var bebe := 0.0
	if _gole >= 0.0:
		bebe = smoothstep(0.0, 0.32, _gole) * (1.0 - smoothstep(0.74, 1.0, _gole))
		nivel = 1.0 - smoothstep(0.30, 0.66, _gole)
	# no gole a xícara vem para perto da boca e vira; a mão gira junto com a asa
	var desloc := Vector3(-0.030, 0.145, -0.155) * gesto + Vector3(-0.150, 0.085, 0.140) * bebe
	# para servir a xícara desce: a cafeteira vem por cima dela sem tapar a mira
	desloc += Vector3(0.035, -0.115, 0.0) * ModeloCafeteira.servindo(progresso)
	var vira := Vector3(1.05, 0.0, 0.0) * bebe
	var repouso := Transform3D(Basis(Vector3.UP, ModeloCafeteira.GIRO_COPO), ModeloCafeteira.POS_COPO)
	var lugar := Transform3D(Basis.from_euler(vira) * repouso.basis, repouso.origin + desloc)
	var pega := ModeloCafeteira.PEGA_COPO
	_maos.desloc_direita = desloc + Basis.from_euler(vira) * pega - pega
	_maos.giro_extra_direita = vira
	_maos.desloc_ombro = Vector3(0, 0.028, -0.035) * gesto
	_maos.abertura_direita = smoothstep(0.24, 0.60, _arremesso_cafe)
	_vista_cafe.animar(_t, progresso, nivel, _arremesso_cafe, lugar)
	_maos.desloc_apoio = _vista_cafe.chaleira.transform * ModeloCafeteira.PEGA_CHALEIRA \
		- (ModeloCafeteira.POS_CHALEIRA + ModeloCafeteira.PEGA_CHALEIRA)


func _dano_cafe(alvo: Node3D, valor: float, origem: Vector3) -> void:
	if not is_instance_valid(alvo) or alvo.morto or (alvo is Boneco and not Boneco.ativos):
		return
	var alvos: Dictionary = {}
	_somar_alvo(alvos, alvo, "tronco", valor, alvo.centro(), Vector3.ZERO)
	_aplicar_alvos(alvos, origem, 0.0, ID_CAFE)


# ------------------------------------------------------------ chicote de rede

func carga_chicote() -> float:
	return _chicote.carga() if _chicote else 1.0


## Criaturas trabalhando para mim agora.
func equipe_chicote() -> Array[Zumbi]:
	return ServicoChicote.equipe(horda, ServicoChicote.eu(horda)) if horda else ([] as Array[Zumbi])


func _montar_chicote() -> void:
	_vista_chicote = ModeloChicote.criar()
	_modelo.add_child(_vista_chicote)
	if _chicote == null:
		_chicote = ChicoteRede.new()
		_chicote.name = "ChicoteRede"
		_chicote.configurar(jogador, _saida_chicote)
		add_child(_chicote)
		_chicote.acertou.connect(_plugar_chicote)
		_chicote.conectou.connect(_tocar.bind("chicote_plugue", 1.0, -3.0))
		_chicote.estalou.connect(func() -> void: _tocar(String(arma()["som"])))
		_chicote.mudou.connect(func(nome: String, dados: Array) -> void: _avisar(nome, dados))


func _saida_chicote() -> Vector3:
	return _vista_chicote.to_global(ModeloChicote.SAIDA)


func _usar_chicote(a: Dictionary) -> void:
	var cam := jogador.camera
	var recarga := 60.0 / maxf(float(a["rpm"]) * mult_cadencia * mecanicas.cadencia(), 1.0)
	if _chicote.lancar(cam.global_position, -cam.global_basis.z, float(a["alcance"]), float(a["dano"]), recarga):
		_cooldown = 0.28
		_tocar("mouse_arremesso", 0.85, -4.0)  # o zunido; o estalo vem quando a ponta chega


## O plugue encaixou: com vaga na equipe a criatura passa a trabalhar para o jogador. Sem vaga (ou
## num chefe) é uma chicotada comum, que também manda a equipe pegar aquele alvo.
func _plugar_chicote(alvo: Node3D, ponto: Vector3, valor: float) -> void:
	if not is_instance_valid(alvo) or alvo.morto or (alvo is Boneco and not Boneco.ativos):
		return
	if alvo is Zumbi and horda:
		var nivel := Turbo.nivel(arma())
		var vagas: int = ServicoChicote.LIMITE[nivel] - equipe_chicote().size()
		if vagas > 0 and ServicoChicote.pode(alvo):
			var novos := [alvo]
			if Turbo.no_maximo(arma()):
				novos.append_array(mecanicas.dividir_cabo(alvo, ponto, vagas - 1))
			_mostrar_a_todos("_fx_especial", ["palavra", (alvo as Zumbi).centro() + Vector3.UP * 0.9, Vector3.ZERO, 1.0,
				ServicoChicote.VERDE, "CONTRATADO!" if novos.size() == 1 else "%d CONTRATADOS!" % novos.size()])
			for z: Zumbi in novos:
				ServicoChicote.pedir(z, ServicoChicote.Modo.TRABALHO, nivel)
			acertou.emit("corpo", 0)
			return
		if not equipe_chicote().is_empty():
			_mostrar_a_todos("_fx_especial", ["palavra", ponto + Vector3.UP * 0.7, Vector3.ZERO, 1.0, ServicoChicote.AMARELO, "PEGA!"])
			ServicoChicote.pedir(alvo, ServicoChicote.Modo.ORDEM, nivel)
	var alvos: Dictionary = {}
	_somar_alvo(alvos, alvo, "tronco", valor, ponto, Vector3.ZERO)
	_aplicar_alvos(alvos, _saida_chicote(), 0.0, ID_CHICOTE)


# ----------------------------------------------------------------- fibra laser
func _processar_fibra(delta: float, gatilho: bool) -> void:
	var ligado := false
	var ef := _efeito(ID_LASER)
	var quente := FIBRA_TEMPO_QUENTE * ef
	var trava := FIBRA_TRAVA / ef
	var corta: bool = _fibra != null and _trocando <= 0.0 and especiais.ativo(ID_LASER)
	if corta:
		# Corte Real: sempre ligado, sem esquentar
		if not _fibra_cortava:
			corte_real.comecar()
		calor_fibra = 0.0
		resfriamento_fibra = 0.0
		ligado = true
		var fim := corte_real.passo(delta, arma())
		_desenhar_feixe(_fibra.to_global(_fibra.boca()), fim, true)
		_fibra_tick += delta
		if _fibra_tick >= FIBRA_PASSO:
			_fibra_tick = 0.0
			_avisar("laser", [fim, true])
	elif resfriamento_fibra > 0.0:
		resfriamento_fibra = maxf(0.0, resfriamento_fibra - delta)
		if is_zero_approx(resfriamento_fibra):
			resfriamento_fibra = 0.0
		calor_fibra = minf(resfriamento_fibra / trava, 1.0)
	elif _fibra and gatilho:
		var ativo := minf(delta, (1.0 - calor_fibra) * quente)
		if not _feixe_ligado():
			_tocar("laser_liga", randf_range(0.96, 1.06), -6.0)
		_fibra_tick += ativo
		var passos := int((_fibra_tick + 0.000001) / FIBRA_PASSO)
		_fibra_tick = maxf(0.0, _fibra_tick - passos * FIBRA_PASSO)
		_apontar_fibra(passos * FIBRA_PASSO)
		calor_fibra = minf(1.0, calor_fibra + ativo / quente)
		if calor_fibra >= 0.999999:
			calor_fibra = 1.0
			resfriamento_fibra = trava
		else:
			ligado = true
	else:
		calor_fibra = move_toward(calor_fibra, 0.0, delta * 0.65)
	_fibra_cortava = corta
	if _fibra:
		_fibra.atualizar(delta, calor_fibra, resfriamento_fibra > 0.0, ligado)
		if ligado:
			_som_fibra.pitch_scale = 1.75 if corta else lerpf(0.8, 1.55, calor_fibra)
			if _som_fibra.stream and not _som_fibra.playing:
				_som_fibra.play()
		else:
			_parar_fibra()


func _feixe_ligado() -> bool:
	return _feixe_fibra != null and _feixe_fibra.visible


func _parar_fibra() -> void:
	_fibra_tick = 0.0
	_fibra_objeto = null
	if _feixe_ligado():
		_feixe_fibra.apagar()
		CorteLaser.de(self).levantar(self)
	if _som_fibra.playing:
		_som_fibra.stop()


func _apontar_fibra(tempo_dano: float) -> void:
	var a := arma()
	var cam := jogador.camera
	var origem := cam.global_position
	var dir := -cam.global_basis.z
	var fim := origem + dir * float(a["alcance"])
	var fonte := _fibra.to_global(_fibra.boca())
	var excluir: Array[RID] = [jogador.get_rid()]
	var espaco := get_world_3d().direct_space_state
	var consulta := PhysicsRayQueryParameters3D.create(origem, fim, MASCARA_TIRO, excluir)
	var hit := espaco.intersect_ray(consulta)
	if not hit.is_empty():
		fim = hit["position"]
	# Paredes entre a ponteira e o alvo também bloqueiam o feixe ao espiar uma quina.
	if (fim - fonte).dot(dir) > 0.0:
		consulta.from = fonte
		consulta.to = fim
		var obstrucao := espaco.intersect_ray(consulta)
		# a mesma criatura vista da ponteira daria outro ponto da pele, e a marca sairia tremida
		if not obstrucao.is_empty() and (hit.is_empty() or not _mesmo_corpo(obstrucao["collider"], hit["collider"])):
			hit = obstrucao
			fim = hit["position"]
	_desenhar_feixe(fonte, fim, false)
	if tempo_dano > 0.0:
		_avisar("laser", [fim, false])
	var marcas := CorteLaser.de(self)
	var col: Object = hit.get("collider")
	var alvo: Node3D = col.get_meta("boneco") if col and col.has_meta("boneco") else null
	if col and alvo == null and not col.has_meta("rebote"):
		_queimar_cenario(marcas, col, hit, dir, tempo_dano)
	else:
		marcas.levantar(self)
		_fibra_objeto = null
	if is_instance_valid(alvo) and not alvo.morto:
		marcas.queimar(alvo, fim, dir)
	if tempo_dano <= 0.0:
		return
	_fibra_passo = (_fibra_passo + 1) % 3
	if col == null:
		return
	marcas.faiscar(fim, hit["normal"], 2, 1.0, 1 if _fibra_passo == 0 else 0)
	if col.has_meta("rebote"):
		(col.get_meta("rebote") as SargentoRebote).refletir(fim, origem, float(a["dano"]) * tempo_dano)
		return
	if not is_instance_valid(alvo) or alvo.morto or (alvo is Boneco and not Boneco.ativos):
		return
	var regiao := regiao_de(alvo, col, fim)
	var cabeca := regiao == "cabeca"
	var valor := float(a["dano"]) * tempo_dano * (2.0 if cabeca else 1.0)
	var alvos: Dictionary = {}
	_somar_alvo(alvos, alvo, regiao, valor, fim, dir)
	if _fibra_passo == 0:
		# o calor fecha a ferida: chia muito e sangra pouco
		_sangue(fonte, fim, 1.0, false, false, alvo)
		_tocar("fibra_chia", randf_range(0.9, 1.15), -11.0)
	_aplicar_alvos(alvos, fonte, float(a.get("membro", 1.0)), ID_LASER)


static func _mesmo_corpo(a: Object, b: Object) -> bool:
	return a == b or (a.has_meta("boneco") and b.has_meta("boneco") and is_same(a.get_meta("boneco"), b.get_meta("boneco")))


## O feixe na parede risca em brasa; no que se mexe ou quebra, empurra e estraga aos poucos.
func _queimar_cenario(marcas: CorteLaser, col: Object, hit: Dictionary, dir: Vector3, tempo: float) -> void:
	var solto: bool = col.has_meta("interativo") and not (col.has_meta("reacao") and col.get_meta("reacao")["tipo"] not in ["vidro", "lampada"])
	if solto:
		marcas.levantar(self)  # o risco ficaria no ar quando ele saísse do lugar
	else:
		marcas.riscar(self, hit["position"], hit["normal"])
	if not col.has_meta("interativo"):
		_fibra_objeto = null
		return
	if _fibra_objeto != col:
		_fibra_objeto = col
		_fibra_objeto_t = 0.0
	_fibra_objeto_t += tempo
	if _fibra_objeto_t >= FIBRA_EMPURRA:
		col.get_meta("interativo").levar_tiro(col, hit["position"], dir, float(arma()["dano"]) * _fibra_objeto_t)
		_fibra_objeto_t = 0.0


func _desenhar_feixe(de: Vector3, ate: Vector3, corta: bool) -> void:
	_raio_fibra().mostrar(de, ate, 0.0 if corta else calor_fibra, _fibra is ModeloFibraLaserTurbo, corta)


func _raio_fibra() -> FeixeLaser:
	if _feixe_fibra == null:
		_feixe_fibra = FeixeLaser.new()
		add_child(_feixe_fibra)
	return _feixe_fibra


## 2º turbo: feixe que sai do ponto de impacto para outra criatura (MecanicasTurbo).
func _fx_ramo(i: int, ate: Vector3) -> void:
	_raio_fibra().ramificar(i, ate)


## Corte Real: "corta" (criatura z no plano que passa por ponto) e "varre" (objetos entre as direções
## b e c, a partir do olho a). Roda também no PC dos amigos.
func _fx_laser(tipo: String, z: Variant, ponto: Vector3, b: Vector3, c: Vector3) -> void:
	if not is_inside_tree():
		return
	match tipo:
		"corta":
			if is_instance_valid(z):
				CorteLaser.de(self).condenar(z, ponto, b, c)
		"varre":
			for i in get_tree().get_nodes_in_group("interativos"):
				if i is Interativos and i.corte:
					i.corte.passar(ponto, b, c, b.cross(c).normalized())


# ----------------------------------------------------------------- carimbo demitido
func tinta_carimbo() -> float:
	return 1.0 - clampf(_carimbo_recarga / CARIMBO_RECARGA, 0.0, 1.0)


func _processar_golpe_carimbo(delta: float) -> void:
	if _carimbo_golpe < 0.0:
		return
	var antes := _carimbo_golpe
	_carimbo_golpe += delta
	if antes < 0.12 and _carimbo_golpe >= 0.12:
		_tocar("carimbo_tum", 1.35, -16.0)
	if antes < CARIMBO_IMPACTO and _carimbo_golpe >= CARIMBO_IMPACTO:
		_acertar_carimbo()
	if _carimbo_golpe >= CARIMBO_DURACAO:
		_carimbo_golpe = -1.0


func _animar_carimbo() -> void:
	var reposo := Transform3D(Basis.from_euler(GIRO_CARIMBO), Vector3.ZERO)
	var ombro := Vector3(0.086, 0.054, 0)
	var t := _carimbo_golpe
	if t < 0.0:
		_carimbo.transform = reposo
		_maos.desloc_ombro = ombro
		return
	var pulso := _maos.montagem_almofada()
	var alinha := Basis(pulso.basis.x, pulso.basis.z, -pulso.basis.y)
	var tinta := Transform3D(alinha, pulso * ModeloCarimbo.TINTA - alinha * ModeloCarimbo.MATRIZ)
	var alto := Transform3D(Basis.from_euler(Vector3(0.20, -0.21, -0.44)), Vector3(-0.105, 0.33, -0.05))
	var pancada := Transform3D(Basis.from_euler(Vector3(0.94, -0.12, -0.17)), Vector3(-0.212, 0.005, -0.25))
	if t < 0.15:
		_carimbo.transform = reposo.interpolate_with(tinta, smoothstep(0.0, 0.11, t))
	elif t < 0.28:
		_carimbo.transform = tinta.interpolate_with(alto, smoothstep(0.15, 0.28, t))
	elif t < CARIMBO_IMPACTO:
		_carimbo.transform = alto.interpolate_with(pancada, smoothstep(0.28, CARIMBO_IMPACTO, t))
	else:
		_carimbo.transform = pancada.interpolate_with(reposo, smoothstep(CARIMBO_IMPACTO + 0.035, CARIMBO_DURACAO, t))
	_maos.desloc_ombro = ombro + Vector3(-0.17, 0.03, -0.08) * smoothstep(0.25, 0.37, t) \
		* (1.0 - smoothstep(0.42, CARIMBO_DURACAO, t))


func _acertar_carimbo() -> void:
	var cam := jogador.camera
	var dir := -cam.global_basis.z
	var a := arma()
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + dir * float(a["alcance"]),
		MASCARA_GOLPE | Zumbi.CAMADA | Zumbi.CAMADA_ACERTO, [jogador.get_rid()])
	q.hit_from_inside = true
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	_tocar(String(a["som"]), 1.0, -12.0 if r.is_empty() else -2.0)
	if r.is_empty():
		return
	_trauma = minf(0.16 + _trauma, 1.0)
	var col: Object = r["collider"]
	var z := col.get_meta("boneco") as Zumbi if col.has_meta("boneco") else null
	if not is_instance_valid(z):
		return
	var pos: Vector3 = r["position"]
	var normal: Vector3 = r["normal"]
	demitir(z, pos, -dir if normal.is_zero_approx() else normal, regiao_de(z, col, pos), float(a["dano"]), float(a["explosao"]))


## Carimba a criatura: ela infla e estoura depois de CARIMBO_ATRASO (+ atraso) s.
func demitir(alvo: Node3D, pos: Vector3, normal: Vector3, regiao: String, dano: float, raio: float, atraso := 0.0, contagia := true) -> bool:
	var z := alvo as Zumbi
	if z == null or z.morto or z.so_visual or z.escudo or z._nascendo > 0.6 or _demitidos.has(z):
		return false
	z.marcar_demitido(pos, normal, regiao)
	_avisar("demitido", [z, pos - z.global_position, normal, regiao])
	_demitidos[z] = {"t": CARIMBO_ATRASO + atraso, "dano": dano, "raio": raio, "contagia": contagia}
	return true


func _atualizar_carimbos(delta: float) -> void:
	_carimbo_recarga = move_toward(_carimbo_recarga, 0.0, delta)
	for z in _demitidos.keys():
		if not is_instance_valid(z):
			_demitidos.erase(z)
			continue
		var info: Dictionary = _demitidos[z]
		info["t"] -= delta
		if info["t"] <= 0.000001:
			_demitidos.erase(z)
			_estourar_carimbo(z, info["raio"], info["dano"], info["contagia"])
		else:
			z.inflar_demitido(maxf(1.0 - info["t"] / CARIMBO_ATRASO, 0.0))


func limpar_carimbos() -> void:
	for z in _demitidos:
		if is_instance_valid(z):
			z.limpar_demitido()
	_demitidos.clear()
	_carimbo_golpe = -1.0


func _estourar_carimbo(z: Zumbi, raio: float, dano: float, contagia := false) -> void:
	var ponto := z.centro()
	var origem := ponto + Vector3.DOWN * 0.3
	var alvos := {}
	if not z.morto:
		# Chefes recebem o dano da explosão e continuam usando seus escudos e fases.
		var direto := dano if z.has_node("Chefe") else maxf(dano, z.vida + 1.0)
		_somar_alvo(alvos, z, "tronco", direto, ponto, Vector3.UP)
	else:
		_sangue(origem, ponto, 2.0, false, true, z)
	_somar_explosao(ponto, raio, dano, alvos, MASCARA_GOLPE)
	_aplicar_alvos(alvos, origem, 0.0, ID_CARIMBO)
	if contagia:
		mecanicas.contagiar(alvos, dano, raio)
	z.limpar_demitido(true)
	_avisar("demitido_pof", [z])
	_confete(ponto)
	_tocar("carimbo_pof", randf_range(0.94, 1.08))


func _confete(ponto: Vector3) -> void:
	_avisar("confete", [ponto])
	_montar_confetes_carimbo()
	var p := _confetes_carimbo[_confete_i]
	_confete_i = (_confete_i + 1) % _confetes_carimbo.size()
	p.global_position = ponto
	p.restart()


func _montar_confetes_carimbo() -> void:
	if not _confetes_carimbo.is_empty():
		return
	var papel := QuadMesh.new()
	papel.size = Vector2(0.038, 0.069)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	papel.material = mat
	var paleta := Gradient.new()
	paleta.offsets = PackedFloat32Array([0.0, 0.17, 0.34, 0.5, 0.67, 0.84, 1.0])
	paleta.colors = PackedColorArray([Color("#FF6B9D"), Color("#FFE2A0"), Color("#7DE3CB"),
		Color("#A68EE6"), Color("#FD8F55"), Color("#FFF1DA"), Color("#92ABF7")])
	paleta.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	for i in 3:
		var p := CPUParticles3D.new()
		p.name = "ConfeteDemitido%d" % i
		p.mesh = papel
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 1.0
		p.amount = 56
		p.lifetime = 1.1
		p.color_initial_ramp = paleta
		p.direction = Vector3.UP
		p.spread = 102.0
		p.gravity = Vector3(0, -7.0, 0)
		p.initial_velocity_min = 2.3
		p.initial_velocity_max = 6.1
		p.angular_velocity_min = -480.0
		p.angular_velocity_max = 530.0
		p.angle_max = 360.0
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_efeitos.add_child(p)
		_confetes_carimbo.append(p)


# ----------------------------------------------------------------- drone de entrega
## O upgrade do drone: ele decola sozinho quando tem criatura, caça até acabar a bateria, volta para
## o ombro, recarrega e decola de novo.
func dar_drone() -> void:
	tem_drone = true
	if not drone:
		drone = DroneEntrega.new()
		drone.name = "DroneEmMissao"
		drone.configurar(jogador, _ombro_do_drone)
		drone.atingiu.connect(_dano_drone)
		_efeitos.add_child(drone)
	_t_drone = 0.4


func _ombro_do_drone() -> Vector3:
	return jogador.camera.to_global(POS_DRONE)


func _cuidar_do_drone(delta: float) -> void:
	if not tem_drone or drone.fase != DroneEntrega.Fase.PRONTO or bloqueado or jogador.travado:
		return
	_t_drone -= delta
	if _t_drone > 0.0:
		return
	_t_drone = 0.4
	if drone.tem_alvo() and drone.lancar(_ombro_do_drone(), -jogador.global_basis.z):
		_tocar("drone_entrega", 1.0, -8.0)


## Quem cai continua dono do drone: ele só volta e decola de novo depois.
func cancelar_drone() -> void:
	if drone:
		drone.reiniciar()


func _dano_drone(alvo: Zumbi, ponto: Vector3, dir: Vector3, dano: float) -> void:
	var alvos := {}
	_somar_alvo(alvos, alvo, "tronco", dano, ponto, dir)
	_poeira(ponto, -dir, ModeloDroneEntrega.LARANJA, 4)
	_sangue(ponto - dir, ponto, 1.0, false, false, alvo)
	var antes := abates
	_aplicar_alvos(alvos, ponto - dir, 0.0, ID_DRONE)
	if abates > antes:
		_tocar("drone_entrega")


# ----------------------------------------------------------------- teclado mecânico
func bonus_teclado() -> int:
	return _bonus_teclado.size()


func _atualizar_bonus_teclado() -> void:
	while not _bonus_teclado.is_empty() and _bonus_teclado[0] <= _t:
		_bonus_teclado.pop_front()


## Ctrl + Alt + Del: a velocidade extra vai direto para o máximo.
func encher_bonus_teclado() -> void:
	_bonus_teclado.clear()
	for i in TECLADO_BONUS_MAX:
		_bonus_teclado.append(_t + TECLADO_BONUS_TEMPO * _efeito(ID_TECLADO))


func _processar_teclado(delta: float) -> void:
	if _teclado_golpe < 0.0:
		return
	var antes := _teclado_golpe
	_teclado_golpe += delta
	if antes < TECLADO_IMPACTO and _teclado_golpe >= TECLADO_IMPACTO:
		_acertar_teclado()
	if _teclado_golpe >= TECLADO_DURACAO:
		_teclado_golpe = -1.0


func _acertar_teclado() -> void:
	_teclado.soltar_teclas()
	mecanicas.soltar_teclas()
	var cam := jogador.camera
	var origem := cam.global_position
	var frente := -jogador.global_basis.z.slide(Vector3.UP).normalized()
	var alcance := float(arma()["alcance"])
	var dano := float(arma()["dano"])
	var espaco := get_world_3d().direct_space_state
	var excluir: Array[RID] = [jogador.get_rid()]
	var criaturas := get_tree().get_nodes_in_group("bonecos")
	# Bonecos de treino dividem a camada do cenário, mas a varrida atravessa os alvos.
	for boneco in criaturas:
		if boneco is Boneco:
			excluir.append_array(boneco.corpos_rids())
	var alvos := {}
	for boneco in criaturas:
		if boneco.morto or not boneco.is_visible_in_tree() or (boneco is Boneco and not Boneco.ativos):
			continue
		if boneco is Zumbi and boneco._nascendo > 0.6:
			continue
		var centro: Vector3 = boneco.centro()
		var dif := centro - origem
		var plano := dif.slide(Vector3.UP)
		if absf(dif.y) > 1.6 or plano.length_squared() > alcance * alcance or plano.dot(frente) < plano.length() * TECLADO_CONE:
			continue
		if SargentoRebote.segura(boneco, origem):
			continue
		var q := PhysicsRayQueryParameters3D.create(origem, centro + Vector3.UP * 0.34, MASCARA_GOLPE, excluir)
		q.hit_from_inside = true
		if not espaco.intersect_ray(q).is_empty():
			continue
		var dir := plano.normalized()
		_somar_alvo(alvos, boneco, "tronco", dano, centro + Vector3.UP * 0.34, dir)
		if boneco is Zumbi:
			boneco.marcar_teclado()
			_avisar("teclado", [boneco])
			boneco.empurrao += dir * 2.6
		_sangue(origem, centro + Vector3.UP * 0.34, 1.0, false, false, boneco)
	if alvos.is_empty():
		_tocar(String(arma()["som"]), 1.08, -14.0)
		return
	_tocar(String(arma()["som"]), 1.0, -4.0)
	var antes := abates
	_aplicar_alvos(alvos, origem, 0.0, ID_TECLADO)
	for i in abates - antes:
		if _bonus_teclado.size() == TECLADO_BONUS_MAX:
			_bonus_teclado.pop_front()
		_bonus_teclado.append(_t + TECLADO_BONUS_TEMPO * _efeito(ID_TECLADO))
	_trauma = minf(_trauma + 0.22, 1.0)


# ----------------------------------------------------------------- katana
## Clique rápido = varrida curta (vários alvos, empurra para longe). Segurar KATANA_CARGA s e soltar
## = golpe carregado: mais lento, um alvo, favorece o membro mirado (bônus no limite do membro).
func _processar_katana(delta: float, gatilho: bool) -> void:
	dash_recarga = maxf(dash_recarga - delta, 0.0)
	_t_sem_corte += delta
	if _t_sem_corte > KATANA_COMBO_PAUSA and _golpe_t < 0.0:
		combo_katana = 0
	if _dash_de != Vector3.ZERO and jogador and not jogador.em_dash():
		_cortar_no_caminho(_dash_de, jogador.global_position)
		_dash_de = Vector3.ZERO
	if _golpe_t >= 0.0:
		_golpe_t += delta
		var dur: float = GolpesKatana.DURACAO[golpe_nome]
		if not _golpe_acertou and _golpe_t / dur >= float(GolpesKatana.IMPACTO[golpe_nome]):
			_acertar_katana(_golpe_carregado)
		if _golpe_t >= dur:
			_golpe_t = -1.0
	if gatilho and not _katana_gatilho_antes and _cooldown <= 0.0 and _trocando <= 0.0:
		carga = 0.0
	if carga >= KATANA_CARGA and dash_recarga > 0.0:
		carga = KATANA_CARGA * 0.99  # dash ainda recarregando: não fica pronto
	if carga >= 0.0:
		if gatilho:
			var antes := carga
			carga = minf(carga + delta, 2.0)
			if antes < KATANA_CARGA and carga >= KATANA_CARGA:
				_tocar("troca", 1.4, -4.0)  # "tlim": carregou
		else:
			if carga >= KATANA_CARGA:
				katana_dash()
			else:
				golpe_katana(false)
			carga = -1.0
	_katana_gatilho_antes = gatilho


## Progresso da carga da katana (0 a 1), ou -1 quando não está carregando.
func progresso_carga() -> float:
	return -1.0 if carga < 0.0 else clampf(carga / KATANA_CARGA, 0.0, 1.0)


## Começa um golpe: a animação anda e o dano entra quando a lâmina passa na frente
## (GolpesKatana.IMPACTO). imediato = acerta já (testes).
func golpe_katana(carregado: bool, imediato := false) -> void:
	if jogador == null:
		return
	_golpe_forte = false
	if not carregado:
		combo_katana += 1
		_t_sem_corte = 0.0
		if combo_katana >= KATANA_COMBO:
			_golpe_forte = true
			combo_katana = 0
	golpe_nome = "cima_baixo" if carregado or _golpe_forte else GolpesKatana.proximo(_ultimo_golpe)
	if not carregado and not _golpe_forte:
		_ultimo_golpe = golpe_nome
	var dur: float = GolpesKatana.DURACAO[golpe_nome]
	_cooldown = dur * (0.95 if carregado else 0.8)
	# o carregado já está com a lâmina lá em cima (pose de carregar): começa dali
	_golpe_t = dur * 0.25 if carregado else 0.0
	_golpe_carregado = carregado
	_avisar("golpe", [golpe_nome, dur])
	_golpe_acertou = false
	if _turbinada:
		_turbinada.disparar()
	_tocar("faca", 0.75 if carregado else randf_range(1.0, 1.12))
	if imediato:
		_acertar_katana(carregado)


func _acertar_katana(carregado: bool) -> void:
	_golpe_acertou = true
	if jogador == null:
		return
	var a := arma()
	var cam := jogador.camera
	var origem := cam.global_position
	var frente := -cam.global_basis.z
	var alvos := {}
	if carregado:
		var alvo := _alvo_mirado(origem, frente, KATANA_ALCANCE + 0.4)
		if not alvo.is_empty():
			var d := float(a.get("dano_carregado", 170.0)) * (2.0 if alvo["regiao"] == "cabeca" else 1.0)
			_somar_alvo(alvos, alvo["boneco"], alvo["regiao"], d, alvo["ponto"], frente)
	else:
		var plano := Vector3(frente.x, 0, frente.z).normalized()
		if plano.length() < 0.1:
			plano = -cam.global_basis.z.slide(Vector3.UP).normalized()
		var espaco := get_world_3d().direct_space_state
		# o que está na mira sempre entra (mesmo se a conta do cone falhar)
		var mirado := _alvo_mirado(origem, frente, KATANA_ALCANCE)
		if not mirado.is_empty():
			var dm: Vector3 = (mirado["ponto"] - origem).slide(Vector3.UP).normalized()
			_somar_alvo(alvos, mirado["boneco"], "tronco", float(a["dano"]), mirado["ponto"], dm if dm.length() > 0.1 else plano)
		for b in get_tree().get_nodes_in_group("bonecos"):
			var boneco: Variant = b
			if alvos.has(boneco) or alvos.size() >= (8 if _golpe_forte else 5):
				continue
			if not boneco.has_method("levar_dano") or boneco.morto or not boneco.is_visible_in_tree():
				continue
			var c: Vector3 = boneco.centro()
			var d := c - origem
			var dp := Vector3(d.x, 0, d.z)
			if absf(d.y) > 2.0 or dp.length() > KATANA_ALCANCE + (0.8 if _golpe_forte else 0.0):
				continue
			if dp.length() > 0.6 and dp.normalized().dot(plano) < cos(deg_to_rad(105.0 if _golpe_forte else KATANA_ANGULO)):
				continue
			if SargentoRebote.segura(boneco, origem):
				continue
			# parede no meio? testa peito, cabeça e joelho: basta um livre
			var livre := dp.length() < 1.2
			if not livre:
				for alt in [0.0, 0.5, -0.45]:
					var q := PhysicsRayQueryParameters3D.create(origem, c + Vector3(0, alt, 0), 1, [jogador.get_rid()])
					if espaco.intersect_ray(q).is_empty():
						livre = true
						break
			if not livre:
				continue
			var dir := dp.normalized() if dp.length() > 0.05 else plano
			_somar_alvo(alvos, boneco, "tronco", float(a["dano"]), c, dir)
		for boneco in alvos:
			if _golpe_forte:
				var info_f: Dictionary = alvos[boneco]
				info_f["dano"] = float(info_f["dano"]) * KATANA_FORTE_DANO
				for r in info_f["regioes"]:
					info_f["regioes"][r] = float(info_f["regioes"][r]) * KATANA_FORTE_DANO
			if boneco.get("empurrao") != null:
				boneco.empurrao += (alvos[boneco]["dir"] as Vector3) * (KATANA_FORTE_EMPURRAO if _golpe_forte else KATANA_EMPURRAO)
	if alvos.is_empty():
		_trauma = minf(_trauma + 0.05, 1.0)
		return
	for boneco in alvos:
		var info: Dictionary = alvos[boneco]
		info["cabeca"] = info["cabeca"] and carregado
		_sangue(origem, info["ponto"], 2.0 if carregado else 1.2, false, false, boneco)
	_aplicar_alvos(alvos, origem, KATANA_BONUS_MEMBRO if carregado else 1.0)
	sujar_katana(0.55 if carregado or _golpe_forte else 0.3 * alvos.size())
	_trauma = minf(_trauma + (0.4 if carregado or _golpe_forte else 0.18), 1.0)
	if carregado or _golpe_forte:
		_hitstop(0.05)


## Dash da katana (segurar e soltar): o jogador dispara para a frente (ou para onde anda) e
## atravessa as criaturas; no fim, quem estava no caminho leva o corte e é jogado para o lado.
func katana_dash() -> void:
	if jogador == null or dash_recarga > 0.0:
		return
	var dir := jogador.direcao_andando()
	if dir.length() < 0.1:
		dir = -jogador.camera.global_basis.z
	dir.y = 0.0
	dir = dir.normalized()
	_dash_de = jogador.global_position
	jogador.dar_dash(dir * KATANA_DASH_DIST / KATANA_DASH_TEMPO, KATANA_DASH_TEMPO)
	dash_recarga = KATANA_DASH_RECARGA / _efeito("katana")
	golpe_nome = "esquerda_direita"
	_avisar("golpe", [golpe_nome, KATANA_DASH_TEMPO + 0.12])
	_golpe_t = 0.0
	if _turbinada:
		_turbinada.disparar()
	_golpe_acertou = true  # o dano vem do caminho (_cortar_no_caminho), não do cone
	_golpe_forte = false
	_cooldown = KATANA_DASH_TEMPO + 0.15
	_tocar("faca", 0.7)
	_trauma = minf(_trauma + 0.25, 1.0)


func _cortar_no_caminho(de: Vector3, ate: Vector3) -> void:
	var a := arma()
	var alvos := {}
	var lado := (ate - de).cross(Vector3.UP).normalized()
	for b in get_tree().get_nodes_in_group("bonecos"):
		var boneco: Variant = b
		if not boneco.has_method("levar_dano") or boneco.morto or not boneco.is_visible_in_tree():
			continue
		var c: Vector3 = boneco.centro()
		var p := Geometry3D.get_closest_point_to_segment(Vector3(c.x, de.y, c.z), de, ate)
		if Vector3(c.x, de.y, c.z).distance_to(p) > 1.5 or absf(c.y - de.y - 0.9) > 1.6:
			continue
		var fora: Vector3 = lado * signf((c - p).dot(lado) + 0.001)
		_somar_alvo(alvos, boneco, "tronco", float(a.get("dano_carregado", 170.0)), c, fora)
		if boneco.get("empurrao") != null:
			boneco.empurrao += fora * KATANA_FORTE_EMPURRAO * 0.6
	if alvos.is_empty():
		return
	for boneco in alvos:
		_sangue(de, alvos[boneco]["ponto"], 1.6, false, false, boneco)
	_aplicar_alvos(alvos, de, 1.5)
	sujar_katana(0.5)
	_hitstop(0.04)


## Alvo do golpe carregado: o que a mira acerta, ou (com folga) a criatura mais perto da linha da
## mira. A região é a do ponto da mira mais perto dela: assim o membro mirado é o que leva o golpe.
func _alvo_mirado(origem: Vector3, frente: Vector3, alcance: float) -> Dictionary:
	var espaco := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origem, origem + frente * alcance, MASCARA_TIRO, [jogador.get_rid()])
	var r := espaco.intersect_ray(q)
	if not r.is_empty():
		var col: Object = r["collider"]
		if col and col.has_meta("rebote"):
			(col.get_meta("rebote") as SargentoRebote)._bater(r["position"])
			return {}
		if col and col.has_meta("boneco"):
			var boneco: Variant = col.get_meta("boneco")
			var regiao := regiao_de(boneco, col, r["position"])
			if boneco.has_method("regiao_da_linha"):
				regiao = boneco.regiao_da_linha(origem, frente)
			return {"boneco": boneco, "regiao": regiao, "ponto": r["position"]}
		alcance = origem.distance_to(r["position"])
	var melhor := {}
	var md := 0.75
	for b in get_tree().get_nodes_in_group("bonecos"):
		var boneco: Variant = b
		if not boneco.has_method("levar_dano") or boneco.morto or not boneco.is_visible_in_tree():
			continue
		var c: Vector3 = boneco.centro()
		var t := clampf((c - origem).dot(frente), 0.3, alcance)
		var p := origem + frente * t
		var dist := p.distance_to(c) - 0.35
		if dist < md:
			md = dist
			var regiao := "tronco"
			if boneco.has_method("regiao_da_linha"):
				regiao = boneco.regiao_da_linha(origem, frente)
			melhor = {"boneco": boneco, "regiao": regiao, "ponto": p}
	return melhor


## Animação da katana: [deslocamento, giro] somados na arma na mão.
## Animação da katana: [deslocamento da mão, giro] (GolpesKatana). Carregando, vai para o
## começo do corte de cima para baixo (lâmina lá em cima) e treme quando está pronta.
func _animar_katana(dt: float) -> Array:
	var parado := Quaternion.from_euler(ROT_KATANA)
	sujeira_katana = maxf(sujeira_katana - dt * 0.07, 0.0)  # limpa sozinha em ~10 s
	if is_instance_valid(_mat_sangue_katana):
		_mat_sangue_katana.set_shader_parameter("sujeira", sujeira_katana)
	if _turbinada is ModeloKatanaTurbo:
		_turbinada.medir(1.0 if _golpe_forte and _golpe_t >= 0.0 else float(combo_katana) / (KATANA_COMBO - 1))
	if _golpe_t >= 0.0:
		var dur: float = GolpesKatana.DURACAO[golpe_nome]
		return GolpesKatana.pose(golpe_nome, _golpe_t / dur, parado, GIRO_KATANA)
	var k := progresso_carga()
	if k > 0.0:
		var s := k * k * (3.0 - 2.0 * k)
		var p := GolpesKatana.pose("cima_baixo", 0.25 * s, parado, GIRO_KATANA)
		if k >= 1.0:
			p[0] += Vector3(sin(_t * 70.0) * 0.003, 0, 0)
		return p
	return [Vector3.ZERO, parado]


func _material_rastro() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


## Guarda onde a lâmina passou e desenha a fita (some em rastro_vida s). Só existe no golpe.
func _atualizar_rastro(dt: float) -> void:
	if not is_instance_valid(_rastro) or not is_instance_valid(_pivo_katana):
		return
	for p in _rastro_pts:
		p[2] += dt
	while not _rastro_pts.is_empty() and _rastro_pts[0][2] > rastro_vida:
		_rastro_pts.pop_front()
	var gg := _golpe_t / float(GolpesKatana.DURACAO.get(golpe_nome, 0.34)) if _golpe_t >= 0.0 else -1.0
	if gg > 0.22 and gg < 0.72:  # só a parte que corta (sem a preparação nem a volta)
		var t := _modelo.transform * _pivo_katana.transform
		var ponta := _turbinada.boca() if _turbinada else ModeloKatana.PONTA
		_rastro_pts.append([t * Vector3(0, 0.01, -0.2), t * ponta, 0.0])
		if _rastro_pts.size() > 24:
			_rastro_pts.pop_front()
	# a fita fica no espaço da câmera: desfaz o transform do modelo
	_rastro.transform = _modelo.transform.affine_inverse()
	var im: ImmediateMesh = _rastro.mesh
	im.clear_surfaces()
	if _rastro_pts.size() < 2:
		return
	var carregado := golpe_nome == "cima_baixo" or (jogador != null and jogador.em_dash())
	var cor_ponta := Color("#7FE3B6") if not carregado else Color("#F4E4C1")
	var cor_base := Color("#A9B0F2")
	if _turbinada:
		cor_ponta = Color("#FF4A60") if not carregado else Color("#FFD0C8")
		cor_base = Color("#B0163A")
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for p in _rastro_pts:
		var a := clampf(1.0 - float(p[2]) / rastro_vida, 0.0, 1.0)
		var b: Vector3 = p[0]
		var c: Vector3 = p[1]
		im.surface_set_color(Color(cor_base, 0.0))
		im.surface_add_vertex(b.lerp(c, 0.35))
		im.surface_set_color(Color(cor_ponta, 0.75 * a * a))
		im.surface_add_vertex(c)
	im.surface_end()


## Suja a lâmina (acerto). O sangue some aos poucos (manchas vão sumindo, as maiores por último).
func sujar_katana(qtd: float) -> void:
	sujeira_katana = minf(sujeira_katana + qtd, 1.0)


# --------------------------------------------------------------- turbo e ataque especial
## Quanto o turbo estica o efeito da arma (Turbo.MELHORIAS; 1 = sem turbo).
## O gatilho do Lança-Chamas ainda vale: ele está na mão, com fogo e sem recarregar.
func lanca_na_mao() -> bool:
	return arma()["id"] == ID_FOGO and not recarregando and _trocando <= 0.0 and (pente() > 0 or lanca.soprando())


func _efeito(id: String) -> float:
	var i := indice_de(id)
	return 1.0 if i < 0 else float(armas[i].get("efeito", 1.0))


func _criar_fx() -> void:
	_fx = EfeitoEspecial.new()
	_fx.name = "EfeitoEspecial"
	_efeitos.add_child(_fx)


## Desenho dos ataques especiais (EfeitoEspecial.mostrar). Só visual: roda igual no PC dos amigos.
func _fx_especial(tipo: String, a: Vector3, b: Vector3, valor: float, cor: Color, texto: String) -> void:
	if not is_instance_valid(_efeitos) or not _efeitos.is_inside_tree():
		return
	if _fx == null:
		_criar_fx()
	_fx.mostrar(tipo, a, b, valor, cor, texto)


## Fogo do Lança-Chamas: "pega" (em z, por valor s), "estoura" (raio valor) e "chao" (por valor s).
func _fx_fogo(tipo: String, z: Variant, ponto: Vector3, valor: float, azul: bool) -> void:
	if not is_instance_valid(_efeitos) or not _efeitos.is_inside_tree():
		return
	match tipo:
		"pega":
			if is_instance_valid(z):
				lanca.desenho().acender(z, valor, azul)
		"apaga":
			if is_instance_valid(z):
				lanca.desenho().apagar(z)
		"estoura":
			lanca.desenho().estourar(ponto, valor, azul)
		"chao":
			lanca.desenho().no_chao(ponto + Vector3.UP * 0.03, LancaChamas.CHAO_RAIO, valor, azul)


## Efeitos do rato (SelecaoMouse): "marca" (em z, por medida.x s), "arrasta" (meia largura e meia altura),
## "janela" (largura medida.x) e "apaga".
func _fx_mouse(tipo: String, z: Variant, ponto: Vector3, medida: Vector3) -> void:
	if not is_inside_tree():
		return
	var tela := SelecaoMouse.de(self)
	match tipo:
		"marca":
			if is_instance_valid(z):
				tela.marcar(z, medida.x)
		"arrasta":
			tela.arrastar(ponto, Vector2(medida.x, medida.y))
		"janela":
			tela.abrir_janela(ponto, medida.x)
		"apaga":
			tela.apagar(z, ponto)


# --------------------------------------------------------------- efeitos
func _criar_flash() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.97, 0.85, 1))
	g.set_color(1, Color(1, 0.7, 0.3, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.no_depth_test = true
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	_flash = MeshInstance3D.new()
	_flash.mesh = q
	_flash.material_override = mat
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.visible = false
	_luz = OmniLight3D.new()
	_luz.light_color = COR_CLARAO
	_luz.omni_range = 5.0
	_luz.light_energy = 0.0
	_luz.shadow_enabled = false
	_luz.position = Vector3(0, 0, -0.6)
	add_child(_luz)


func _criar_efeitos() -> void:
	_efeitos = Node3D.new()
	_efeitos.name = "EfeitosDoTiro"
	# fica no mundo, fora da câmera, para as marcas não andarem junto com o jogador
	(jogador.get_parent() if jogador else get_tree().current_scene).add_child.call_deferred(_efeitos)
	_estojos = EfeitoEstojos.new()
	_estojos.name = "Estojos"
	_efeitos.add_child(_estojos)

	var cubinho := BoxMesh.new()
	cubinho.size = Vector3(0.05, 0.05, 0.05)
	var mat_p := StandardMaterial3D.new()
	mat_p.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_p.vertex_color_use_as_albedo = true
	cubinho.material = mat_p
	for i in 10:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 1.0
		p.amount = 10
		p.lifetime = 0.5
		p.mesh = cubinho
		p.direction = Vector3.UP
		p.spread = 70.0
		p.gravity = Vector3(0, -12, 0)
		p.initial_velocity_min = 1.5
		p.initial_velocity_max = 4.0
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.4
		p.local_coords = false
		_efeitos.add_child(p)
		_particulas.append(p)

	_mat_marca = _mat_redondo(Color("#3A3D42"))
	sangue = Sangue.new()
	sangue.ignorar([jogador.get_rid()] as Array[RID] if jogador else [] as Array[RID])
	_efeitos.add_child(sangue)
	for i in 32:
		var mi := MeshInstance3D.new()
		mi.mesh = QuadMesh.new()
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_efeitos.add_child(mi)
		_marcas.append(mi)

	_mat_traco = StandardMaterial3D.new()
	_mat_traco.albedo_color = Color(1, 0.95, 0.7, 0.8)
	_mat_traco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_traco.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_traco.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat_traco_biatrix = _mat_traco.duplicate()
	_mat_traco_biatrix.albedo_color = COR_BIATRIX
	_mat_traco_latencia = _mat_traco.duplicate()
	_mat_traco_latencia.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_mat_traco_latencia.albedo_color = Color(0.72, 0.95, 1.0, 0.97)
	# o do satélite aparece através das paredes
	_mat_traco_satelite = _mat_traco_latencia.duplicate()
	_mat_traco_satelite.albedo_color = Color(0.55, 1.0, 0.86, 0.85)
	_mat_traco_satelite.no_depth_test = true
	_mat_traco_satelite.render_priority = 102
	var caixa_t := BoxMesh.new()
	caixa_t.size = Vector3(0.012, 0.012, 1.0)
	for i in 6:
		var t := MeshInstance3D.new()
		t.mesh = caixa_t
		t.material_override = _mat_traco
		t.visible = false
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_efeitos.add_child(t)
		_tracos.append(t)
		_tracos_t.append(0.0)


## Material de círculo (textura de 32 px gerada em código, alpha scissor: barato na GT 710).
func _mat_redondo(cor: Color) -> StandardMaterial3D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.8, 0.85])
	g.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 32
	tex.height = 32
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.albedo_texture = tex
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	return m


func _atualizar_efeitos(dt: float) -> void:
	_flash_t -= dt
	_flash.visible = _flash_t > 0.0
	_luz.light_energy = 1.5 if _flash_t > 0.0 else 0.0
	_estojos.atualizar(dt, jogador.camera.global_basis)
	for i in _tracos.size():
		if _tracos_t[i] > 0.0:
			_tracos_t[i] -= dt
			_tracos[i].visible = _tracos_t[i] > 0.0
	for i in _pacotes.size():
		if _pacotes_t[i] <= 0.0:
			continue
		_pacotes_t[i] -= dt
		var pacote := _pacotes[i]
		pacote.visible = _pacotes_t[i] > 0.0
		pacote.position.y += dt * 0.71
		pacote.modulate.a = clampf(_pacotes_t[i] / 0.22, 0.0, 1.0)


func _proxima_particula() -> CPUParticles3D:
	var p := _particulas[_part_i]
	_part_i = (_part_i + 1) % _particulas.size()
	p.amount = 10
	p.lifetime = 0.5
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.direction = Vector3.UP
	return p


## Sangue reativo: usa a direção do tiro (origem -> ponto). Ver scripts/sangue.gd.
func _sangue(origem: Vector3, ponto: Vector3, forca: float, cabeca: bool, morte: bool, boneco: Variant) -> void:
	if boneco is Zumbi and is_instance_valid(boneco.protetor):
		return  # o escudo do Curto segurou
	_avisar("sangue", [origem, ponto, forca, cabeca, morte, boneco])
	if is_instance_valid(sangue):
		sangue.acerto(origem, ponto, maxf(forca, 1.0), cabeca, morte, boneco.corpos_rids())


func _poeira(ponto: Vector3, normal: Vector3, cor := Color("#E9E4D8"), qtd := 6) -> void:
	_avisar("poeira", [ponto, normal, cor, qtd])
	if not is_instance_valid(_efeitos) or not _efeitos.is_inside_tree():
		return
	var p := _proxima_particula()
	p.global_position = ponto + normal * 0.02
	p.direction = normal
	p.color = cor
	p.amount = qtd
	p.lifetime = 0.35
	p.restart()


func _colocar_marca(ponto: Vector3, normal: Vector3, tam: float, mat: Material) -> void:
	if not is_instance_valid(_efeitos) or not _efeitos.is_inside_tree():
		return
	var mi := _marcas[_marca_i]
	_marca_i = (_marca_i + 1) % _marcas.size()
	(mi.mesh as QuadMesh).size = Vector2(tam, tam)
	mi.material_override = mat
	var cima := Vector3.RIGHT if absf(normal.y) > 0.99 else Vector3.UP
	mi.global_transform = Transform3D(Basis.looking_at(-normal, cima), ponto + normal * 0.006)
	mi.rotate_object_local(Vector3.FORWARD, randf() * TAU)
	mi.visible = true


func _marca(ponto: Vector3, normal: Vector3) -> void:
	_avisar("marca", [ponto, normal])
	_colocar_marca(ponto, normal, 0.07, _mat_marca)


## Tiro da EscoPTa turbinada: aqui cada estrelinha vai onde o chumbo bateu; o amigo recebe só a mira.
func _gritar(de: Vector3, batidas: PackedVector3Array, forte: bool) -> void:
	_avisar("_fx_especial", ["grito", de, batidas[0], 2.0 if forte else 1.0, COR_CLARAO, ""])
	if not is_instance_valid(_efeitos) or not _efeitos.is_inside_tree():
		return
	if _fx == null:
		_criar_fx()
	_fx.gritar(de, batidas, forte)


## latencia: 0 = outra arma, 1 = Latência Zero, 2 = a do 2º turbo.
func _traco(de: Vector3, ate: Vector3, biatrix := false, latencia := 0) -> void:
	_avisar("traco", [ate, biatrix, latencia])
	if not is_instance_valid(_efeitos) or not _efeitos.is_inside_tree():
		return
	var comp := de.distance_to(ate)
	if comp < (0.08 if latencia else 1.0):
		return
	var t := _tracos[_traco_i]
	_tracos_t[_traco_i] = TRACO_LATENCIA if latencia else (0.12 if biatrix else 0.05)
	_traco_i = (_traco_i + 1) % _tracos.size()
	var meio := (de + ate) * 0.5
	var cima := Vector3.RIGHT if absf((ate - de).normalized().y) > 0.99 else Vector3.UP
	t.global_transform = Transform3D(Basis.looking_at(ate - de, cima), meio)
	var largura := 1.7 if latencia else (1.65 if biatrix else 1.0)
	t.material_override = _mat_traco_satelite if latencia == 2 else _mat_traco_latencia if latencia else (_mat_traco_biatrix if biatrix else _mat_traco)
	t.scale = Vector3(largura, largura, comp)
	t.visible = true


func _marcar_pacote(ponto: Vector3) -> void:
	if not is_instance_valid(_efeitos) or not _efeitos.is_inside_tree():
		return
	if _pacotes.is_empty():
		for i in MAX_PACOTES:
			var l := Label3D.new()
			l.text = "+1"
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.fixed_size = true
			l.pixel_size = 0.00086
			l.font_size = 38
			l.outline_size = 9
			l.outline_modulate = ModeloLatencia.TINTA
			l.modulate = Color("#B2F5EE")
			l.hide()
			_efeitos.add_child(l)
			_pacotes.append(l)
			_pacotes_t.append(0.0)
	var l := _pacotes[_pacote_i]
	var i := _pacote_i % 5
	_pacotes_t[_pacote_i] = VIDA_PACOTE
	_pacote_i = (_pacote_i + 1) % _pacotes.size()
	var lado := jogador.camera.global_basis.x
	l.global_position = ponto + Vector3.UP * (0.16 + i * 0.045) + lado * (0.12 * (i - 2))
	l.modulate.a = 1.0
	l.show()


func _numero_dano(ponto: Vector3, valor: int, cabeca: bool, matou: bool) -> void:
	if not is_instance_valid(_efeitos) or not _efeitos.is_inside_tree():
		return
	var l := Label3D.new()
	l.text = str(valor)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0009
	l.font_size = 40 if not matou else 54
	l.outline_size = 12
	l.modulate = Color("#E8505B") if matou else (Color("#F7D154") if cabeca else Color.WHITE)
	_efeitos.add_child(l)
	l.global_position = ponto + Vector3(randf_range(-0.15, 0.15), 0.1, 0)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y + 0.6, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.6).set_delay(0.25)
	tw.chain().tween_callback(l.queue_free)


# ------------------------------------------------------------------ para os amigos (multiplayer)
## Repetindo aqui o efeito de um amigo: não avisa de volta.
var de_longe := false
## No efeito de um amigo o som sai de onde ele está, não dos meus ouvidos.
var som_de_longe := Callable()


## Toda função que só desenha ou toca avisa por aqui; no PC do amigo ela roda de novo com os mesmos
## dados (EfeitosAmigo). Sem multiplayer ninguém escuta. dados: números, textos, Color, Vector3, Zumbi.
func _avisar(nome: String, dados: Array) -> void:
	if not de_longe:
		visual.emit(nome, dados)


## Ataque especial (função "_fx_..." que só desenha e toca): roda aqui e no PC de cada amigo.
func _mostrar_a_todos(funcao: String, dados: Array) -> void:
	_avisar(funcao, dados)
	var antes := de_longe
	de_longe = true
	callv(funcao, dados)
	de_longe = antes


# ------------------------------------------------------------------ sons
func _tocar(nome: String, tom: float = 1.0, volume: float = 0.0) -> void:
	_avisar("som", [nome, tom, volume])
	if som_de_longe.is_valid():
		som_de_longe.call(nome, tom, volume)
		return
	if not _streams.has(nome):
		var caminho := "res://dados/sons/%s.wav" % nome
		_streams[nome] = load(caminho) if ResourceLoader.exists(caminho) else null
	var st: AudioStream = _streams[nome]
	if st == null:
		return
	var s := _sons[_som_i]
	_som_i = (_som_i + 1) % _sons.size()
	s.stream = st
	s.pitch_scale = tom
	s.volume_db = volume
	s.play()
