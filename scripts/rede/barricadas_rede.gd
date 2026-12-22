class_name BarricadasRede
extends Barricadas
## Janelas no multiplayer: só o PC do dono decide quando uma criatura arranca uma tábua; pregar vale
## na hora para quem está pregando. De vez em quando o dono manda a conta de tábuas de cada janela,
## para ninguém ficar diferente.

const ESPERA_CORRIGIR := 1000  # ms depois de mexer numa janela em que a conta do dono não vale

var partida: Partida
var _da_rede := false
var _mexi := {}


func arrancar(jan: Dictionary) -> int:
	if _da_rede:
		return super(jan)
	if not partida.dono():
		return int(jan["tabuas"])
	var antes := int(jan["tabuas"])
	var n := super(jan)
	if n != antes:
		partida.mexi_janela(_numero(jan), false)
	return n


func pregar(jan: Dictionary) -> bool:
	if not super(jan):
		return false
	if not _da_rede:
		partida.mexi_janela(_numero(jan), true)
	return true


func _numero(jan: Dictionary) -> int:
	for k in janelas.size():
		if is_same(janelas[k], jan):
			_mexi[k] = Time.get_ticks_msec()
			return k
	return -1


func mexer_de_longe(k: int, prega: bool) -> void:
	if k < 0 or k >= janelas.size():
		return
	var prog := progressao
	progressao = null  # os pontos da tábua são de quem pregou
	_da_rede = true
	if prega:
		pregar(janelas[k])
	else:
		arrancar(janelas[k])
	_da_rede = false
	progressao = prog


func contas() -> PackedByteArray:
	var c := PackedByteArray()
	for jan in janelas:
		c.append(int(jan["tabuas"]))
	return c


func corrigir(c: PackedByteArray) -> void:
	for k in mini(c.size(), janelas.size()):
		if Time.get_ticks_msec() - int(_mexi.get(k, -ESPERA_CORRIGIR)) < ESPERA_CORRIGIR:
			continue
		var falta := c[k] - int(janelas[k]["tabuas"])
		for n in absi(falta):
			mexer_de_longe(k, falta > 0)
