class_name Armas
extends RefCounted
## Lê e salva os números das armas (dados/armas.json). O painel F2 mexe nesses números ao vivo.

const NOME_PISTOLA := "Pistola RD"
const COR_PISTOLA := "#517B61"
const NOME_METRALHAPING := "Metralhaping"
const COR_METRALHAPING := "#355E9B"
const DADOS_PADRAO := "res://dados/armas.json"
## Armas que saíram do jogo mas podem estar no armas.json salvo pelo jogador: o drone virou upgrade
## (DroneEntrega) e o grampeador deu lugar ao lança-chamas.
const FORA_DO_JOGO := ["drone_entrega", "grampeador"]

## [chave, nome no painel, mínimo, máximo, passo]
const AJUSTAVEIS: Array = [
	["dano", "Dano", 1, 500, 1],
	["rpm", "Cadência (tiros/min)", 30, 1200, 10],
	["pente", "Pente", 1, 100, 1],
	["recarga", "Recarga (s)", 0.2, 5.0, 0.1],
	["bagos", "Bagos por tiro", 1, 16, 1],
	["disp_quadril", "Dispersão quadril (°)", 0.0, 10.0, 0.1],
	["disp_mira", "Dispersão mirando (°)", 0.0, 6.0, 0.05],
	["bloom", "Abertura por tiro (°)", 0.0, 2.0, 0.05],
	["recuo_v", "Recuo vertical (°)", 0.0, 8.0, 0.05],
	["recuo_h", "Recuo lateral (°)", 0.0, 4.0, 0.05],
	["recuperacao", "Volta do recuo", 1.0, 25.0, 0.5],
	["chute", "Chute da arma na mão", 0.0, 0.2, 0.005],
	["tremor", "Tremor da tela", 0.0, 1.0, 0.01],
	["alcance", "Alcance (m)", 5, 200, 1],
	["penetracao", "Atravessa bonecos", 0, 4, 1],
	["explosao", "Raio de explosão (m)", 0.0, 6.0, 0.1],
]


static func _caminho() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://dados/armas.json")
	var usuario := OS.get_user_data_dir().path_join("armas.json")
	if FileAccess.file_exists(usuario):
		return usuario
	return DADOS_PADRAO


static func carregar() -> Array:
	var caminho := _caminho()
	var lista := _ler(caminho)
	if lista.is_empty():
		push_warning("armas.json não encontrado ou inválido; usando pistola padrão")
		lista.append(_completar({"id": "pistola", "nome": NOME_PISTOLA}))
	elif not OS.has_feature("editor") and caminho != DADOS_PADRAO:
		_acrescentar_armas_novas(lista)
	return lista


static func _ler(caminho: String) -> Array:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	var lista: Array = []
	if dados is Array:
		for a in dados:
			if a is Dictionary and a.get("id", "") not in FORA_DO_JOGO:
				lista.append(_completar(a))
	return lista


static func _acrescentar_armas_novas(lista: Array) -> void:
	var ids := lista.map(func(a: Dictionary) -> String: return a["id"])
	for arma in _ler(DADOS_PADRAO):
		if arma["id"] in ["lutogun", "biatrix", "escopta", "pingpong", "katana", "lanca_chamas",
				"mouse_bumerangue", "cafeteira", "chicote_rede", "latencia_zero", "fibra_laser",
				"teclado_mecanico", "carimbo_demitido"] and not ids.has(arma["id"]):
			lista.append(arma)
			ids.append(arma["id"])


static func _completar(a: Dictionary) -> Dictionary:
	var base := {
		"id": "arma", "nome": "Arma", "modo": "semi", "dano": 40, "rpm": 400, "pente": 8,
		"reserva": 80, "recarga": 1.5, "por_cartucho": false, "bagos": 1,
		"disp_quadril": 1.0, "disp_mira": 0.2, "bloom": 0.3, "recuo_v": 1.0, "recuo_h": 0.3,
		"recuperacao": 10.0, "chute": 0.04, "tremor": 0.15, "alcance": 80, "penetracao": 0,
		"explosao": 0.0, "cor": "#F2B8D2", "som": "pistola",
	}
	base.merge(a, true)
	if base["id"] == "pistola":
		if not a.has("nome") or base["nome"] in ["Pistola Pombo", "Pistola"]:
			base["nome"] = NOME_PISTOLA
		if String(base["cor"]).to_upper() in ["#F2B8D2", "#68C497"]:
			base["cor"] = COR_PISTOLA
	elif base["id"] == "smg":
		if not a.has("nome") or base["nome"] == "Fura-Fila":
			base["nome"] = NOME_METRALHAPING
		if not a.has("cor") or String(base["cor"]).to_upper() == "#A8E6C3":
			base["cor"] = COR_METRALHAPING
	for k in ["pente", "reserva", "bagos", "penetracao"]:
		base[k] = int(base[k])
	return base


## Devolve o caminho onde salvou (ou "" se falhou).
static func salvar(lista: Array) -> String:
	var caminho := ProjectSettings.globalize_path("res://dados/armas.json") if OS.has_feature("editor") \
		else OS.get_user_data_dir().path_join("armas.json")
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f == null:
		return ""
	var fabrica := lista.map(func(a: Dictionary) -> Dictionary: return a.get("sem_turbo", a))
	f.store_string(JSON.stringify(fabrica, "\t", false))
	f.close()
	return caminho
