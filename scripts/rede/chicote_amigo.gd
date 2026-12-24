class_name ChicoteAmigo
extends ChicoteRede
## O cabo do Chicote de Rede de um amigo: mesmo desenho, mas quem decide onde pega é o PC dele.

const ESPERA := 1.6


func estalar(origem: Vector3, frente: Vector3, alcance: float) -> void:
	_mira_de = origem
	_mira_dir = frente
	_alcance = alcance
	_fim = origem + frente * alcance
	_mirado = true
	_alvo = null
	_ponta = _mao.call()
	_luz.hide()
	_comecar(Fase.ESTALO)


func prender(alvo: Zumbi, ponto: Vector3, na_criatura: bool) -> void:
	if na_criatura and alvo == null:
		return
	_alvo = alvo
	_ancora_local = ponto
	_fim = _alvo.to_global(ponto) if _alvo else ponto
	_ponta = _fim
	_estalar_ponta()
	_luz.show()
	_comecar(Fase.ZUMBI if alvo else Fase.BEIRADA)


func soltar(ponto: Vector3) -> void:
	_alvo = null
	_fim = ponto
	if fase == Fase.ESTALO:
		_ponta = ponto
		_estalar_ponta()  # não pegou em nada: estala no ar
	_antes = _pontos.duplicate()
	_luz.hide()
	_comecar(Fase.VOLTA)


func _comecar(f: Fase) -> void:
	fase = f
	_tempo = 0.0
	show()
	set_process(true)
	set_physics_process(true)


func cancelar() -> void:
	_alvo = null
	fase = Fase.REPOUSO
	hide()
	set_process(false)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_tempo += delta
	if fase == Fase.VOLTA:
		if _tempo >= T_VOLTA:
			cancelar()
	elif _tempo > ESPERA or (fase == Fase.ZUMBI and not _valido(_alvo)):
		soltar(_ponta)
