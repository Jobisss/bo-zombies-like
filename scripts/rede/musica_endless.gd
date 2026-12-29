class_name MusicaEndless
extends MusicaTerreo
## As músicas do térreo sem a missão: "entre ondas" na pausa e "estase" com a onda correndo.

var horda: Horda


func comecar(h: Horda) -> void:
	horda = h
	for k in 2:
		var p := AudioStreamPlayer.new()
		p.bus = Opcoes.MUSICA
		p.volume_db = SILENCIO
		add_child(p)
		_tocadores.append(p)


func escolher() -> String:
	if horda.onda > 0 and (horda.faltam > 0 or not horda.vivos.is_empty()):
		_era_onda = true
		return "estase"
	if _era_onda:
		_era_onda = false
		_entre = 2 if _entre == 1 else 1
	return "entre_ondas_%d" % _entre


func _process(delta: float) -> void:
	if not is_instance_valid(horda) or _tocadores.is_empty():
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		var quer := escolher()
		if quer != atual:
			_trocar(quer)
	for i in _tocadores.size():
		var p := _tocadores[i]
		p.volume_db = move_toward(p.volume_db, VOLUME if i == _vez and atual != "" else SILENCIO, delta * -SILENCIO / TROCA)
		if i != _vez and p.playing and p.volume_db <= SILENCIO + 0.5:
			p.stop()
