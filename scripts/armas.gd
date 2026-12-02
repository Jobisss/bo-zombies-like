class_name Armas
extends RefCounted
## Lê e salva os números das armas (dados/armas.json). O painel F2 mexe nesses números ao vivo.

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
	["penetracao", "Atravessa bonecos", 0, 3, 1],
	["explosao", "Raio de explosão (m)", 0.0, 6.0, 0.1],
]


static func _caminho() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://dados/armas.json")
	var usuario := OS.get_user_data_dir().path_join("armas.json")
	if FileAccess.file_exists(usuario):
		return usuario
	return "res://dados/armas.json"


static func carregar() -> Array:
	var texto := FileAccess.get_file_as_string(_caminho())
	var dados: Variant = JSON.parse_string(texto)
	var lista: Array = []
	if dados is Array:
		for a in dados:
			if a is Dictionary:
				lista.append(_completar(a))
	if lista.is_empty():
		push_warning("armas.json não encontrado ou inválido; usando pistola padrão")
		lista.append(_completar({"id": "pistola", "nome": "Pistola"}))
	return lista


static func _completar(a: Dictionary) -> Dictionary:
	var base := {
		"id": "arma", "nome": "Arma", "modo": "semi", "dano": 40, "rpm": 400, "pente": 8,
		"reserva": 80, "recarga": 1.5, "por_cartucho": false, "bagos": 1,
		"disp_quadril": 1.0, "disp_mira": 0.2, "bloom": 0.3, "recuo_v": 1.0, "recuo_h": 0.3,
		"recuperacao": 10.0, "chute": 0.04, "tremor": 0.15, "alcance": 80, "penetracao": 0,
		"explosao": 0.0, "cor": "#F2B8D2", "som": "pistola",
	}
	base.merge(a, true)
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
	f.store_string(JSON.stringify(lista, "\t", false))
	f.close()
	return caminho
