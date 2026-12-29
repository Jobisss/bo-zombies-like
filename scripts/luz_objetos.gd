class_name LuzObjetos
extends RefCounted
## Luz que sai dos próprios objetos: rack, placa acesa, radar, calha verde... Cada um clareia em volta
## com a cor dele. É assada junto com as luminárias (luz_assada.gd, tipo "objeto"), então não custa
## nada por quadro. A luz que muda jogando (porta, geladeira aberta, farol) é ao vivo: telas.gd.
## "pos" fica um pouco na frente da parte acesa; "dir" é para onde ela ilumina.

const AZUL := Color("#62ACFF")
const VERDE := Color("#6FF0B8")
const VERMELHO := Color("#FF5A60")
const CIANO := Color("#5FE3F0")
const MENTA := Color("#9CF0D0")

const LISTA := {
	"rack_servidor_fileira": [
		{"pos": Vector3(0, 1.05, 0.62), "dir": Vector3(0, -0.25, 1), "alcance": 4.0, "energia": 0.85, "cor": AZUL},
		{"pos": Vector3(0, 1.05, -0.62), "dir": Vector3(0, -0.25, -1), "alcance": 4.0, "energia": 0.85, "cor": AZUL}],
	"cano_cobre_noc": [{"pos": Vector3(0, 2.38, 0), "dir": Vector3.DOWN, "alcance": 3.2, "energia": 0.5, "cor": VERDE}],
	"janela_radar_noc": [{"pos": Vector3(0, 1.75, 0.3), "dir": Vector3(0, -0.3, 1), "alcance": 4.0, "energia": 0.95, "cor": AZUL}],
	"placa_no_ar_estudio": [{"pos": Vector3(0, 2.45, 0.22), "dir": Vector3(0, -0.6, 1), "alcance": 3.2, "energia": 0.95, "cor": VERMELHO}],
	"letreiro_recepcao": [{"pos": Vector3(0, 2.4, 0.35), "dir": Vector3(0, -0.6, 1), "alcance": 3.0, "energia": 0.55, "cor": MENTA}],
	"pedestal_no_fantasma": [{"pos": Vector3(0, 0.75, 0), "dir": Vector3.DOWN, "alcance": 4.2, "energia": 0.95, "cor": CIANO}],
	"gerador_noc": [{"pos": Vector3(1.35, 0.95, 0.8), "dir": Vector3(0, -0.3, 1), "alcance": 2.4, "energia": 0.6, "cor": VERDE}],
	"impressora_salao": [{"pos": Vector3(0.26, 0.85, 0.45), "dir": Vector3(0, 0.2, 1), "alcance": 1.5, "energia": 0.4, "cor": MENTA}],
	"carro_servico": [{"pos": Vector3(0, 0.75, 2.3), "dir": Vector3(0, -0.22, 1), "alcance": 9.0, "energia": 1.5, "cor": Color("#FFE2A0")},
		{"pos": Vector3(0, 0.7, -2.2), "dir": Vector3(0, -0.4, -1), "alcance": 2.4, "energia": 0.6, "cor": VERMELHO}],
	"rele_arena": [{"pos": Vector3(0, 1.12, 0.7), "dir": Vector3(0, -0.3, 1), "alcance": 2.6, "energia": 0.6, "cor": VERDE}],
	"maquina_lanche": [{"pos": Vector3(-0.1, 1.2, 0.6), "dir": Vector3(0, -0.35, 1), "alcance": 3.6, "energia": 0.8, "cor": Color("#FFC9A0")}],
	"elevador_retorno": [{"pos": Vector3(0, 2.4, 1.1), "dir": Vector3.DOWN, "alcance": 5.0, "energia": 1.0, "cor": Color("#FFE2B8")}],
}


static func aplicar(pecas: Dictionary) -> void:
	for id: String in LISTA:
		if not pecas.has(id):
			continue
		var lista: Array = []
		for l: Dictionary in LISTA[id]:
			lista.append(l.merged({"tipo": "objeto"}))
		(pecas[id] as Dictionary)["luz_objeto"] = lista
