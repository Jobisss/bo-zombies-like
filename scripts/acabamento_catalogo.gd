extends RefCounted
## Acabamentos das peças do Montador. Detalhes finos são visuais e não alteram o encaixe.

const PLASTICO := Color("#77727E")
const METAL := Color("#777B82")
const BORRACHA := Color("#393640")
const MARFIM := Color("#E9DED1")
const VERDE := Color("#98BD9B")
const COBRE := Color("#BE8952")
const MADEIRA := Color("#B88763")
const MADEIRAS := ["mesa_grande", "mesa_grande_refinada", "mesa_copa", "barricada", "bau_gato",
	"janela_emparedada", "caminhonete_madeira"]
const VIDROS := ["porta_vidro", "painel_vidro", "guarda_corpo", "mesa_vidro"]
const TECIDOS := ["cortina_fechada", "cortina_meia", "cortina_aberta", "tapete_copa",
	"cadeira", "cadeira_refinada", "cadeira_couro"]
const PINTADOS := ["balcao", "balcao_armario", "bancada", "torre_pc", "frigobar_copa", "gaveteiro_copa",
	"armario_pia_copa", "armario_nichos", "rack_servidor", "rack_servidor_aberto", "interfone", "gerador", "cafe_maquina"]
const SUPERFICIES := {"chao": "ps1_terrazzo", "laje": "ps1_cimento_queimado", "parede": "ps1_reboco",
	"janela_emparedada": "ps1_reboco"}


static func aplicar(pecas: Dictionary) -> void:
	for id: String in pecas:
		var def: Dictionary = pecas[id]
		if def.has("especial") or def.get("gerar") == "trilho":
			continue
		var partes: Array = def["partes"]
		var cat: String = def["cat"]
		for parte: Dictionary in partes:
			_material(id, cat, parte)
		_detalhes(id, partes)


static func _material(id: String, cat: String, parte: Dictionary) -> void:
	var cor: Color = parte["cor"]
	var t: Vector3 = parte["tam"]
	var madeira := cor.r > cor.g * 1.08 and cor.g > cor.b * 1.12
	if parte.has("face") or parte.has("vista") or parte.get("recorte", false):
		return
	if cor.a < 0.9:
		if id in VIDROS:
			parte["cor"] = Color(0.52, 0.68, 0.72, 0.24)
		return
	if SUPERFICIES.has(id) and parte.get("var", false):
		parte["superficie"] = SUPERFICIES[id]
		return
	if parte.get("emissivo", false):
		parte["tom"] = Color("#D7D4C9") if cat == "Iluminação" else Color("#D6EBE4")
		return
	if (cat == "Marcenaria" or id in MADEIRAS) and madeira:
		parte["tom"] = Color("#EED7B8")
		if not parte.has("tex") and t.length() > 0.42:
			parte["tex"] = "laminado"
			parte["tex_escala"] = 1.25
		return
	if id in TECIDOS:
		# Fibra e costura aparecem mesmo com a luz de cima, sem desenhar uma malha por fio.
		if not parte.has("tex") and (minf(t.x, minf(t.y, t.z)) < 0.09 or id.begins_with("cortina")):
			parte["tex"] = "tela"
			parte["tex_escala"] = 3.0
		parte["tom"] = Color("#CFCCD7")
		return
	if id in PINTADOS and not parte.has("tex") and t.length() > 0.31:
		parte["tex"] = "laminado"
		parte["tex_escala"] = 1.5
	if cat == "Veículos":
		# Vidro menos saturado que a pintura e borracha fosca separada da calota.
		if cor == PecasExtras.VIDRO_CARRO:
			parte["cor"] = Color("#677785")
		elif cor == PecasExtras.PNEU:
			parte["cor"] = Color("#302D33")
			parte["radiais"] = 12
		else:
			parte["tom"] = Color("#E9DDD4")
	elif cat == "Marcenaria" or cat == "Iluminação":
		parte["tom"] = Color("#DDD5CD")
	elif cat == "Banheiro":
		parte["tom"] = Color("#E7DBCF") if cor.v > 0.6 else Color("#D6D4DA")
	elif cor.v < 0.43:
		parte["cor"] = cor.lerp(METAL, 0.14)
	else:
		parte["tom"] = Color("#E8DDDA")


static func _detalhes(id: String, p: Array) -> void:
	match id:
		"bancada":
			p[0]["tam"] = Vector3(3.0, 0.08, 0.6)
			p[0]["pos"] = Vector3(0, 0.86, 0)
			p[0]["forma"] = "tampo_chanfrado"
			for x in [-1.31, 1.31]:
				_placa(p, Vector3(0.11, 0.82, 0.55), Vector3(x, 0.41, 0), METAL, false)
			_placa(p, Vector3(2.54, 0.12, 0.07), Vector3(0, 0.69, -0.22), BORRACHA)
		"mesa_grande", "mesa_grande_refinada":
			p[0]["tex"] = "laminado"
			p[0]["tex_escala"] = 1.6
			_placa(p, Vector3(8.64, 0.033, 0.07), Vector3(0, 0.672, 0.935), BORRACHA)
			_placa(p, Vector3(7.8, 0.06, 0.16), Vector3(0, 0.455, -0.75), PLASTICO)
		"teclado":
			p[0]["forma"] = "teclado"
			p[0]["face"] = "teclado"
		"monitor":
			p[2]["forma"] = "chanfrado"
			p[3].merge({"forma": "quadro", "face": "monitor_antigo"}, true)
		"monitor_refinado":
			_placa(p, Vector3(0.014, 0.006, 0.002), Vector3(0.245, 0.218, 0.025), VERDE)
		"torre_pc":
			_placa(p, Vector3(0.165, 0.11, 0.009), Vector3(0, 0.12, 0.23), METAL, true, "tela")
			_placa(p, Vector3(0.133, 0.025, 0.006), Vector3(0, 0.33, 0.231), BORRACHA)
		"cadeira", "cadeira_refinada":
			_placa(p, Vector3(0.43, 0.028, 0.022), Vector3(0, 0.485, 0.245), PLASTICO)
			if id == "cadeira":
				p[0]["forma"] = "base_cadeira"
		"bacia_copa":
			p[0]["forma"] = "vasilha"
		"esponja_copa":
			p[1]["tex"] = "tela"
			p[1]["tex_escala"] = 21.0
		"samambaia":
			p[1]["forma"] = "folhagem"
			p[1]["pos"].y = 0.68
			p[0]["raio_topo"] = 1.08
			p[0]["tex"] = "laminado"
		"samambaia_refinada":
			p[0]["tex"] = "laminado"
		"garrafa_cafe":
			_placa(p, Vector3(0.034, 0.14, 0.03), Vector3(0, 0.19, 0.066), BORRACHA)
			_placa(p, Vector3(0.055, 0.025, 0.035), Vector3(0, 0.257, 0.057), PLASTICO)
		"roteador":
			_placa(p, Vector3(0.165, 0.013, 0.003), Vector3(0, 0.018, 0.071), BORRACHA)
			for x in [-0.045, -0.015, 0.015, 0.045]:
				_placa(p, Vector3(0.009, 0.005, 0.004), Vector3(x, 0.018, 0.073), VERDE)
		"ar_condicionado":
			_placa(p, Vector3(0.11, 0.013, 0.006), Vector3(0.28, 2.31, 0.245), PLASTICO)
		"mapa_mundi":
			p.append({"forma": "quadro", "tam": Vector3(2.92, 1.41, 0.001),
				"pos": Vector3(0, 1.8, 0.032), "cor": VERDE, "face": "mapa_mundi", "detalhe": true})
		"janela_emparedada":
			for x in [-0.67, 0.67]:
				_placa(p, Vector3(0.06, 0.9, 0.032), Vector3(x, 1.55, 0.17), MADEIRA)
		"porta_vidro":
			_placa(p, Vector3(0.08, 0.23, 0.055), Vector3(0.68, 1.02, 0.045), METAL)
			_placa(p, Vector3(0.035, 0.165, 0.035), Vector3(0.68, 1.026, 0.088), BORRACHA)
		"painel_vidro":
			_placa(p, Vector3(1.84, 0.035, 0.004), Vector3(0, 1.23, 0.024), Color(0.78, 0.79, 0.74, 0.54))
		"guarda_corpo":
			for x in [-0.95, 0.95]:
				_placa(p, Vector3(0.14, 0.018, 0.13), Vector3(x, 0.01, 0), METAL)
		"escada":
			p[0]["superficie"] = "ps1_cimento_batido"
		"porta_paga":
			_placa(p, Vector3(1.8, 0.14, 0.02), Vector3(0, 0.085, 0.091), BORRACHA)
			_placa(p, Vector3(0.12, 0.29, 0.026), Vector3(0.72, 1.1, 0.098), METAL)
			_placa(p, Vector3(0.048, 0.044, 0.006), Vector3(0.72, 1.158, 0.114), COBRE)
		"caixa_municao":
			for x in [-0.255, 0.255]:
				_placa(p, Vector3(0.046, 0.10, 0.014), Vector3(x, 0.238, 0.18), BORRACHA)
		"kit_medico":
			_placa(p, Vector3(0.17, 0.025, 0.027), Vector3(0, 0.073, 0.178), PLASTICO)
			_placa(p, Vector3(0.46, 0.012, 0.003), Vector3(0, 0.104, 0.162), BORRACHA)
		"bau_gato":
			_placa(p, Vector3(0.12, 0.13, 0.024), Vector3(0, 0.56, 0.366), COBRE)
			for x in [-0.29, 0.29]:
				_placa(p, Vector3(0.055, 0.49, 0.018), Vector3(x, 0.34, 0.353), BORRACHA)
		"cafe_maquina":
			_placa(p, Vector3(0.49, 0.51, 0.025), Vector3(0, 0.925, 0.309), BORRACHA)
			_placa(p, Vector3(0.43, 0.05, 0.11), Vector3(0, 0.705, 0.348), METAL, true, "escovado")
			_placa(p, Vector3(0.095, 0.07, 0.045), Vector3(0, 1.113, 0.325), PLASTICO)
		"gerador":
			_placa(p, Vector3(0.56, 0.30, 0.014), Vector3(-0.12, 0.43, 0.308), METAL, true, "perfurado")
			_placa(p, Vector3(0.17, 0.18, 0.02), Vector3(0.322, 0.51, 0.313), BORRACHA)
		"interfone":
			_placa(p, Vector3(0.168, 0.11, 0.008), Vector3(0, 1.569, 0.035), METAL, true, "tela")
		"spawn_jogador", "ponto_nascimento", "marcador_zona":
			var t: Vector3 = p[0]["tam"]
			var cor := MARFIM if id == "spawn_jogador" else (COBRE if id == "ponto_nascimento" else PLASTICO)
			for lado in [-1.0, 1.0]:
				var esp := t.x * 0.065
				_placa(p, Vector3(t.x * 0.86, 0.005, esp), Vector3(0, t.y + 0.003, lado * t.z * 0.42), cor)
				_placa(p, Vector3(esp, 0.005, t.z * 0.77), Vector3(lado * t.x * 0.43, t.y + 0.003, 0), cor)


static func _placa(p: Array, tam: Vector3, pos: Vector3, cor: Color, detalhe := true, tex := "") -> void:
	var parte := {"forma": "caixa", "tam": tam, "pos": pos, "cor": cor, "detalhe": detalhe}
	if not tex.is_empty():
		parte["tex"] = tex
		parte["tex_escala"] = 3.0
	p.append(parte)
