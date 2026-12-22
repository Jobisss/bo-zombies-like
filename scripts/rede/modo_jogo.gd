class_name ModoJogo
extends RefCounted
## O que o menu principal escolheu, para o main.tscn saber o que abrir. "" = main.tscn aberto direto
## (editor, testes): cai no Montador, como sempre.

const HISTORIA := "historia"
const ENDLESS := "endless"
const MENU := "res://scenes/menu.tscn"
const JOGO := "res://scenes/main.tscn"
const MAPA_ENDLESS := "terreo_expandido"

static var atual := ""
## Aviso que o menu mostra ao abrir ("O dono da sala saiu.").
static var recado := ""


static func endless() -> bool:
	return atual == ENDLESS


## Abre o jogo no modo escolhido.
static func abrir(arvore: SceneTree, modo: String) -> void:
	atual = modo
	arvore.change_scene_to_file(JOGO)


static func voltar_ao_menu(arvore: SceneTree) -> void:
	atual = ""
	arvore.paused = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	arvore.change_scene_to_file(MENU)
