class_name Opcoes
extends RefCounted
## O que o jogador escolhe em Opções (menu principal e pausa): mouse, câmera, som e tela.
## Fica em user://opcoes.cfg, junto com o que o Montador e a Rede guardam (cada um na sua seção).
## Som: música vai no canal MUSICA e todo o resto no EFEITOS (default_bus_layout.tres).

const ARQUIVO := "user://opcoes.cfg"
const MUSICA := &"Musica"
const EFEITOS := &"Efeitos"
const TelaPS1 = preload("res://scripts/tela_ps1.gd")
## seção/chave -> valor de fábrica. Os números são os que o jogo usava antes de ter Opções.
const PADRAO := {
	"mouse/sensibilidade": 1.0,
	"mouse/mirando": 1.0,
	"mouse/inverter": false,
	"camera/campo": 80.0,
	"camera/tremor": 1.0,
	"som/geral": 1.0,
	"som/musica": 1.0,
	"som/efeitos": 1.0,
	"tela/cheia": false,
	"tela/vsync": true,
	"tela/altura": 720,
}

static var _valores := {}
## Só na memória (testes não mexem no arquivo do jogador).
static var gravar := true


static func pegar(chave: String) -> Variant:
	if _valores.is_empty():
		_ler()
	return _valores[chave]


static func _ler() -> void:
	_valores = PADRAO.duplicate()
	var cfg := ConfigFile.new()
	cfg.load(ARQUIVO)
	for chave: String in PADRAO:
		var v: Variant = cfg.get_value(chave.get_slice("/", 0), chave.get_slice("/", 1), PADRAO[chave])
		# arquivo mexido à mão: valor de outro tipo não derruba o jogo
		if typeof(v) == typeof(PADRAO[chave]) or (v is int and PADRAO[chave] is float):
			_valores[chave] = v


static func mudar(chave: String, valor: Variant) -> void:
	pegar(chave)
	_valores[chave] = valor
	aplicar(chave)


## Grava tudo. Chamado ao fechar a tela, não a cada passo do controle deslizante.
static func salvar() -> void:
	if not gravar:
		return
	pegar("som/geral")
	var cfg := ConfigFile.new()
	cfg.load(ARQUIVO)
	for chave: String in _valores:
		cfg.set_value(chave.get_slice("/", 0), chave.get_slice("/", 1), _valores[chave])
	cfg.save(ARQUIVO)


## Ao abrir o jogo: som sempre; tela só no que o jogador tirou do padrão.
static func aplicar_tudo() -> void:
	for chave: String in ["som/geral", "som/musica", "som/efeitos"]:
		aplicar(chave)
	for chave: String in ["tela/cheia", "tela/vsync"]:
		if pegar(chave) != PADRAO[chave]:
			aplicar(chave)


static func aplicar(chave: String) -> void:
	match chave:
		"som/geral":
			_volume(&"Master", pegar(chave))
		"som/musica":
			_volume(MUSICA, pegar(chave))
		"som/efeitos":
			_volume(EFEITOS, pegar(chave))
		"tela/altura":
			TelaPS1.altura = int(pegar(chave))
		"tela/cheia":
			var w := _janela()
			if w and tela_cheia() != pegar(chave):
				w.mode = Window.MODE_FULLSCREEN if pegar(chave) else Window.MODE_WINDOWED
		"tela/vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if pegar(chave) else DisplayServer.VSYNC_DISABLED)


static func _volume(canal: StringName, v: float) -> void:
	var i := AudioServer.get_bus_index(canal)
	if i < 0:
		return
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))


static func _janela() -> Window:
	var arvore := Engine.get_main_loop() as SceneTree
	return arvore.root if arvore else null


static func tela_cheia() -> bool:
	var w := _janela()
	return w != null and w.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


## F11 e Alt+Enter.
static func alternar_tela() -> void:
	mudar("tela/cheia", not tela_cheia())
	salvar()


# ------------------------------------------------------------------ contas prontas para o jogo
## Quanto a câmera gira com este movimento do mouse (radianos). mirando = 0 (quadril) a 1.
static func giro(relativo: Vector2, base: float, mirando := 0.0) -> Vector2:
	var k: float = base * float(pegar("mouse/sensibilidade")) * lerpf(1.0, pegar("mouse/mirando"), mirando)
	return Vector2(relativo.x, -relativo.y if pegar("mouse/inverter") else relativo.y) * k


static func campo() -> float:
	return pegar("camera/campo")
