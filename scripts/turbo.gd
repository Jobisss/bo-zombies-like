class_name Turbo
extends RefCounted
## Os dois níveis do Retransmissor (Pack-a-Punch).
## 1º: dano em dobro e uma melhoria simples da arma. 2º: dano x1,5 (sobre o dobro) e a arma passa a
## funcionar de outro jeito (MecanicasTurbo), ganha ataque especial na tecla G (EspeciaisArmas) e
## visual novo (VisualTurbo).
## "rajada" = tiros seguidos por aperto; "rpm" continua sendo a média, contando a pausa entre rajadas.
## "efeito" no dicionário da arma multiplica a duração do que ela faz (poça e cafeína da xícara, bônus do
## teclado, tempo do laser antes de esquentar) e encurta a espera do dash da katana.

const NIVEL_MAX := 2
const PRECO_2 := 25000
const DANO := [2.0, 1.5]
## Armas que fogem da regra do dano: a Metralhaping era forte demais; a EscoPTa vira automática.
const DANO_ESPECIAL := {"smg": [1.6, 1.25], "escopta": [2.0, 0.7]}
const PENTE := 1.5
## Pontos por criatura morta com a Pistola RD dourada (no lugar de 120, ou 200 na cabeça).
const PONTOS_OURO := 500
## id -> [[texto, {chave: vezes}, {chave: soma}, {chave: valor novo}] do nível 1, o mesmo do nível 2]
const MELHORIAS := {
	"pistola": [["atravessa 1 criatura", {}, {"penetracao": 1}], ["segure para atirar em rajadas de 3, e cada morte vale 500 pontos", {}, {},
		{"modo": "auto", "rajada": 3, "rpm": 520, "recuo_v": 0.8, "recuo_h": 0.35, "chute": 0.03, "tremor": 0.12}]],
	"smg": [["recarrega mais rápido", {"recarga": 0.75}, {}], ["recarrega mais rápido", {"recarga": 0.85}, {}]],
	"lutogun": [["atira mais rápido", {"rpm": 1.15}, {}], ["quem morre vira alma e caça outra criatura", {}, {}]],
	"biatrix": [["explosão maior", {"explosao": 1.25}, {}], ["o tiro abre um buraco negro que puxa todos e estoura", {}, {}]],
	"escopta": [["+2 bagos por tiro", {}, {"bagos": 2}], ["vira automática, com tambor de 30 cartuchos", {}, {},
		{"modo": "auto", "som": "grito_tiro", "rpm": 270, "pente": 30, "reserva": 180, "por_cartucho": false, "recarga": 2.6,
		"recuo_v": 1.7, "recuo_h": 0.8, "recuperacao": 10, "chute": 0.05, "tremor": 0.22}]],
	"pingpong": [["a bola atravessa 1 criatura", {}, {"penetracao": 1}], ["o raio salta para outra criatura", {}, {}]],
	"katana": [["o dash volta mais rápido", {"efeito": 1.4}, {}], ["cada corte devolve vida para você", {}, {}]],
	"lanca_chamas": [["o jato vai mais longe", {"alcance": 1.25}, {}], ["vira um dragão: quem morre em chamas explode e deixa fogo no chão", {}, {}]],
	"mouse_bumerangue": [["vai mais longe", {"alcance": 1.35}, {}], ["seleciona a criatura: ela sofre 40% a mais de qualquer arma", {}, {}]],
	"cafeteira": [["poça maior, e o café dura mais no chão e em você", {"efeito": 1.4, "poca": 1.3}, {}],
		["strike: quem escorrega derruba os vizinhos", {}, {}]],
	"chicote_rede": [["2 criaturas trabalham para você; cabo mais longo e volta mais rápido", {"alcance": 1.25, "rpm": 1.5}, {}],
		["até 5 criaturas trabalham para você, e o cabo pluga 3 de uma vez", {}, {}]],
	"latencia_zero": [["recarrega mais rápido", {"recarga": 0.7}, {}], ["vê as criaturas através das paredes, no mapa todo, e o tiro atravessa paredes", {}, {}]],
	"fibra_laser": [["demora mais para esquentar", {"efeito": 1.5}, {}], ["o feixe se divide para mais 2 criaturas", {}, {}]],
	"teclado_mecanico": [["a velocidade extra dura mais", {"efeito": 1.6}, {}], ["as teclas voam e acertam quem está longe", {}, {}]],
	"carimbo_demitido": [["explosão maior", {"explosao": 1.3}, {}], ["demissão contagiosa: a explosão carimba quem sobrou", {}, {}]],
}
const INTEIROS := ["pente", "reserva", "bagos", "penetracao"]


static func nivel(a: Dictionary) -> int:
	return int(a.get("turbo", 0))


static func no_maximo(a: Dictionary) -> bool:
	return nivel(a) >= NIVEL_MAX


## Quanto o dano multiplica ao subir do nível n para o próximo.
static func vezes_dano(id: String, n: int) -> float:
	return float((DANO_ESPECIAL.get(id, DANO) as Array)[n])


## O que o próximo nível melhora além do dano ("" se já está no máximo ou a arma não tem extra).
static func texto_do_proximo(a: Dictionary) -> String:
	var n := nivel(a)
	return "" if n >= NIVEL_MAX or not MELHORIAS.has(a["id"]) else String(MELHORIAS[a["id"]][n][0])


## "dano em dobro", "dano x1,5"...
static func texto_do_dano(a: Dictionary) -> String:
	var v := vezes_dano(a["id"], mini(nivel(a), NIVEL_MAX - 1))
	if is_equal_approx(v, 2.0):
		return "dano em dobro"
	return "bala um pouco mais fraca" if v < 1.0 else "dano x%s" % str(v).replace(".", ",")


## Sobe um nível. Mexe no próprio dicionário da arma. Devolve false se já estava no máximo.
static func subir(a: Dictionary) -> bool:
	var n := nivel(a)
	if n >= NIVEL_MAX:
		return false
	if n == 0:
		a["sem_turbo"] = a.duplicate()  # o painel F2 salva os números de fábrica, não os turbinados
	a["turbo"] = n + 1
	a["turbinada"] = true
	a["nome"] = String(a["sem_turbo"]["nome"]) + (" Turbo" if n == 0 else " Turbo 2")
	var vezes := vezes_dano(a["id"], n)
	a["dano"] = float(a["dano"]) * vezes
	if a.has("dano_carregado"):
		a["dano_carregado"] = float(a["dano_carregado"]) * vezes
	if n == 0:
		if int(a["pente"]) > 1:
			a["pente"] = ceili(int(a["pente"]) * PENTE)
		a["reserva"] = ceili(int(a["reserva"]) * PENTE)
	if MELHORIAS.has(a["id"]):
		var m: Array = MELHORIAS[a["id"]][n]
		for k in m[1]:
			a[k] = float(a.get(k, 1.0)) * float(m[1][k])
		for k in m[2]:
			a[k] = int(a.get(k, 0)) + int(m[2][k])
		if m.size() > 3:
			a.merge(m[3], true)
	for k in INTEIROS:
		a[k] = int(a[k])
	return true
