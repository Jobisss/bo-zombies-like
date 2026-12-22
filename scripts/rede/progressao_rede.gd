class_name ProgressaoRede
extends Progressao
## Portas pagas no multiplayer: os pontos são de cada um, a porta é de todos. Quem compra abre na
## hora e avisa os outros.

var partida: Partida
## número da porta -> true: comprei eu
var _comprei := {}


func comprar(p: Dictionary) -> bool:
	if not super(p):
		return false
	for k in portas.size():
		if portas[k]["i"] == p["i"]:
			_comprei[k] = true
			partida.abri_porta(k)
	return true


## Um amigo comprou a porta k.
func abrir_de_longe(k: int, quem: int) -> void:
	if k < 0 or k >= portas.size():
		return
	var p: Dictionary = portas[k]
	if p["aberta"]:
		# compramos juntos: um dos dois recebe os pontos de volta
		if _comprei.has(k) and quem < partida.rede.meu_id():
			dar_pontos(int(p["preco"]))
			_comprei.erase(k)
		return
	if liberadas.has(p["area"]):
		_abrir(p)
	else:
		liberar(p["area"])
