class_name Turbo
extends RefCounted
## Os dois níveis do Retransmissor (Pack-a-Punch). Cada nível dobra o dano; o que mais melhora
## depende da arma (MELHORIAS): grampo segura mais tempo, café queima mais, cabo fica mais longo...
## O 2º nível também libera o ataque especial da arma (tecla G, ver EspeciaisArmas).
## "efeito" no dicionário da arma multiplica a duração do que ela faz (poça do café, bônus do
## teclado, tempo do laser antes de esquentar) e encurta a espera do dash da katana.

const NIVEL_MAX := 2
const PRECO_2 := 20000
const DANO := 2.0
const PENTE := 1.5
## id -> [[texto, {chave: vezes}, {chave: soma}] do nível 1, o mesmo do nível 2]
const MELHORIAS := {
	"pistola": [["atravessa 1 criatura", {}, {"penetracao": 1}], ["atravessa 2 criaturas", {}, {"penetracao": 1}]],
	"smg": [["recarrega mais rápido", {"recarga": 0.75}, {}], ["recarrega mais rápido", {"recarga": 0.75}, {}]],
	"lutogun": [["atira mais rápido", {"rpm": 1.15}, {}], ["atira mais rápido", {"rpm": 1.15}, {}]],
	"biatrix": [["explosão maior", {"explosao": 1.25}, {}], ["explosão maior", {"explosao": 1.2}, {}]],
	"escopta": [["+2 bagos por tiro", {}, {"bagos": 2}], ["+2 bagos por tiro", {}, {"bagos": 2}]],
	"pingpong": [["a bola atravessa 1 criatura", {}, {"penetracao": 1}], ["a bola atravessa 2 criaturas", {}, {"penetracao": 1}]],
	"katana": [["o dash volta mais rápido", {"efeito": 1.4}, {}], ["o dash volta mais rápido", {"efeito": 1.4}, {}]],
	"grampeador": [["prende o dobro do tempo", {"prende": 2.0}, {}], ["prende por mais tempo ainda", {"prende": 1.5}, {}]],
	"mouse_bumerangue": [["vai mais longe", {"alcance": 1.35}, {}], ["vai mais longe", {"alcance": 1.3}, {}]],
	"cafeteira": [["queima mais forte e por mais tempo", {"efeito": 1.6, "queimadura": 1.5}, {}],
		["queima mais forte e por mais tempo", {"efeito": 1.4, "queimadura": 1.5}, {}]],
	"chicote_rede": [["cabo mais longo e volta mais rápido", {"alcance": 1.25, "rpm": 1.5}, {}],
		["cabo mais longo e volta mais rápido", {"alcance": 1.2, "rpm": 1.4}, {}]],
	"latencia_zero": [["recarrega mais rápido", {"recarga": 0.7}, {}], ["recarrega mais rápido", {"recarga": 0.75}, {}]],
	"fibra_laser": [["demora mais para esquentar", {"efeito": 1.5}, {}], ["demora mais para esquentar", {"efeito": 1.4}, {}]],
	"teclado_mecanico": [["a velocidade extra dura mais", {"efeito": 1.6}, {}], ["a velocidade extra dura mais", {"efeito": 1.5}, {}]],
	"carimbo_demitido": [["explosão maior", {"explosao": 1.3}, {}], ["explosão maior", {"explosao": 1.2}, {}]],
}
const INTEIROS := ["pente", "reserva", "bagos", "penetracao"]


static func nivel(a: Dictionary) -> int:
	return int(a.get("turbo", 0))


static func no_maximo(a: Dictionary) -> bool:
	return nivel(a) >= NIVEL_MAX


## O que o próximo nível melhora além do dano ("" se já está no máximo ou a arma não tem extra).
static func texto_do_proximo(a: Dictionary) -> String:
	var n := nivel(a)
	return "" if n >= NIVEL_MAX or not MELHORIAS.has(a["id"]) else String(MELHORIAS[a["id"]][n][0])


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
	a["dano"] = float(a["dano"]) * DANO
	if a.has("dano_carregado"):
		a["dano_carregado"] = float(a["dano_carregado"]) * DANO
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
	for k in INTEIROS:
		a[k] = int(a[k])
	return true
