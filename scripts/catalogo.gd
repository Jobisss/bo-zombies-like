class_name Catalogo
extends RefCounted
## Catálogo de peças do Montador de Mapa.
## Cada peça é feita de caixas, cilindros e esferas (placeholders low-poly, 1 material por cor).
## Quando os assets finais ficarem prontos, só é preciso trocar as "partes" de uma peça
## por um modelo .glb: o resto do Montador continua igual.

const CATEGORIAS: Array[String] = ["Estrutura", "Escritório", "Banheiro", "Iluminação", "Marcenaria", "Veículos", "Jogabilidade", "Cena"]
const ModelosCopa = preload("res://scripts/modelos_copa.gd")
const ModelosSalao = preload("res://scripts/modelos_salao.gd")
const ModelosRecepcao = preload("res://scripts/modelos_recepcao.gd")
const ModelosCopaTerreo = preload("res://scripts/modelos_copa_terreo.gd")
const ModelosEstudio = preload("res://scripts/modelos_estudio.gd")
const ModelosNoc = preload("res://scripts/modelos_noc.gd")
const ModelosGalpao = preload("res://scripts/modelos_galpao.gd")
const ModelosPatio = preload("res://scripts/modelos_patio.gd")
const ModelosArena = preload("res://scripts/modelos_arena.gd")
const ModelosRetorno = preload("res://scripts/modelos_retorno.gd")
const ModelosComodos = preload("res://scripts/modelos_comodos.gd")
const ModelosPlantas = preload("res://scripts/modelos_plantas.gd")
const ModelosComida = preload("res://scripts/modelos_comida.gd")
const ModelosEstacionamento = preload("res://scripts/modelos_estacionamento.gd")
const EscadaFerro = preload("res://scripts/escada_ferro.gd")
const AcabamentoCatalogo = preload("res://scripts/acabamento_catalogo.gd")

static var _pecas: Dictionary = {}
static var _materiais: Dictionary = {}
static var _imagens: Dictionary = {}

# Perfil lateral da mesa de áudio (profundidade, altura) em frações da caixa.
const PERFIL_MESA_AUDIO: Array[Vector2] = [
	Vector2(-0.47, -0.5), Vector2(0.46, -0.5), Vector2(0.5, -0.41),
	Vector2(0.47, -0.24), Vector2(-0.15, -0.04), Vector2(-0.43, 0.5),
	Vector2(-0.49, 0.41),
]
const TAM_MESA_AUDIO := Vector3(0.36, 0.15, 0.34)
const ALTURAS_FADERS: Array[int] = [97, 89, 108, 94, 102, 87, 103, 93]
## Luz calculada por pixel (mais bonita, mostra o círculo de luz das luminárias) ou por vértice (mais leve).
static var por_pixel := false
## As peças usam o shader que lê a luz das luminárias já calculada na grade 3D.
static var luz_assada := false

## Texturas de parede/piso e grafites. Qualquer .png que você puser nessas pastas aparece no painel.
const PASTA_TEXTURAS := "res://dados/texturas"
const PASTA_GRAFITES := "res://dados/grafites"
## Texturas fixas usadas pelas próprias peças (laminado, pedra, metal...). Cinza neutro: a cor vem da peça.
const PASTA_TEXTURAS_PECAS := "res://dados/texturas_pecas"
## Peças de parede ("parede": {fundo, ancora}): no Montador elas grudam na face da parede sob o mouse.
## fundo = distância da origem até as costas da peça (eixo Z); ancora = altura que segue a grade vertical.
## Peças que aceitam grafite por cima.
const ACEITA_GRAFITE: Array[String] = ["parede", "janela_emparedada"]
const EXTENSOES_IMAGEM: Array[String] = ["png", "jpg", "jpeg", "webp"]


static func pecas() -> Dictionary:
	if _pecas.is_empty():
		_montar()
	return _pecas


## Uma parte visual da peça. forma: "caixa", "cilindro", "esfera", "escada" ou "planta"
## (caixa vista de cima com o canto da frente-direita arredondado; extra "raio").
## extra "giro": rotação da parte em graus (Vector3), para pernas inclinadas e afins.
## extra "tex": textura fixa da pasta texturas_pecas (ex.: "laminado"), pintada com a cor da parte.
## tam = tamanho (para cilindro/esfera: diâmetro, altura, diâmetro). pos = centro da parte.
static func _p(tam: Vector3, pos: Vector3, cor: Color, extra: Dictionary = {}) -> Dictionary:
	var d := {"forma": "caixa", "tam": tam, "pos": pos, "cor": cor}
	d.merge(extra, true)
	return d


static func _montar() -> void:
	# Paleta pastel baseada nas fotos do escritório.
	var cinza := Color("#C9CDD3")
	var cinza_escuro := Color("#8E949C")
	var tijolo := Color("#9AA3A8")
	var perfurado := Color("#3A3D42")
	var menta := Color("#A8E6C3")
	var preto := Color("#2B2D31")
	var madeira := Color("#C98F5A")
	var rosa := Color("#F2B8D2")
	var lilas := Color("#C9B6F2")
	var amarelo := Color("#F7E7A1")
	var azul := Color("#9CC9F2")
	var vermelho := Color("#E8505B")
	var branco := Color("#F4F4F4")
	var creme := Color("#EFE7D6")
	var verde := Color("#7CCB7A")
	var vidro := Color(0.7, 0.85, 0.95, 0.35)
	var cores_parede: Array = [
		{"nome": "Cinza texturizado", "cor": cinza},
		{"nome": "Tijolo cinza", "cor": tijolo},
		{"nome": "Painel perfurado", "cor": perfurado},
		{"nome": "Verde menta", "cor": menta},
	]
	var cores_porta: Array = [
		{"nome": "Moldura preta", "cor": preto},
		{"nome": "Moldura branca", "cor": branco},
	]

	# ---------------------------------------------------------------- Estrutura
	_pecas["chao"] = {
		"nome": "Piso 2×2", "cat": "Estrutura", "solido": true,
		"variantes": [
			{"nome": "Cinza claro", "cor": Color("#D9D7D2")},
			{"nome": "Creme", "cor": creme},
			{"nome": "Carpete preto", "cor": perfurado},
		],
		"partes": [_p(Vector3(2, 0.05, 2), Vector3(0, 0.025, 0), creme, {"var": true})],
	}
	_pecas["parede"] = {
		"nome": "Parede 2×3", "cat": "Estrutura", "solido": true,
		"variantes": cores_parede,
		"partes": [_p(Vector3(2, 3, 0.2), Vector3(0, 1.5, 0), cinza, {"var": true})],
	}
	_pecas["janela_emparedada"] = {
		"nome": "Janela emparedada", "cat": "Estrutura", "solido": true,
		"variantes": cores_parede,
		"partes": [
			_p(Vector3(2, 3, 0.2), Vector3(0, 1.5, 0), cinza, {"var": true}),
			_p(Vector3(1.6, 0.14, 0.06), Vector3(0, 1.2, 0.13), madeira),
			_p(Vector3(1.6, 0.14, 0.06), Vector3(0, 1.55, 0.13), madeira),
			_p(Vector3(1.6, 0.14, 0.06), Vector3(0, 1.9, 0.13), madeira),
		],
	}
	_pecas["parede_perfurada"] = {
		"nome": "Parede perfurada 2×3", "cat": "Estrutura", "solido": true,
		"variantes": [
			{"nome": "Preta", "cor": Color("#3A3D42")},
			{"nome": "Cinza", "cor": Color("#9EA3A8")},
			{"nome": "Branca", "cor": Color("#E8E8E6")},
		],
		"partes": [
			# furos de 8 cm a cada 10 cm (a imagem cobre 80 cm)
			_p(Vector3(1.96, 2.96, 0.04), Vector3(0, 1.5, 0), perfurado, {"var": true, "tex": "perfurado", "tex_escala": 1.0 / 0.8, "recorte": true}),
			# "lado de fora": foto da cidade no meio da parede, vista pelos furos (dos dois lados)
			_p(Vector3(1.96, 2.96, 0.002), Vector3(0, 1.5, 0), Color.WHITE, {"vista": "vista_cidade_noite"}),
			_p(Vector3(2, 0.04, 0.06), Vector3(0, 2.98, 0), preto),
			_p(Vector3(2, 0.04, 0.06), Vector3(0, 0.02, 0), preto),
			_p(Vector3(0.04, 3, 0.06), Vector3(-0.98, 1.5, 0), preto),
			_p(Vector3(0.04, 3, 0.06), Vector3(0.98, 1.5, 0), preto),
		],
	}
	var cores_cortina: Array = [
		{"nome": "Cinza", "cor": Color("#8C9096")},
		{"nome": "Preta", "cor": Color("#33363B")},
		{"nome": "Bege", "cor": Color("#D8CDBB")},
		{"nome": "Branca", "cor": Color("#EEEDEA")},
	]
	_pecas["cortina_fechada"] = {
		"nome": "Cortina rolô fechada", "cat": "Escritório", "solido": false, "parede": {"fundo": 0.11, "ancora": 2.96},
		"variantes": cores_cortina, "partes": _partes_cortina(1.0),
	}
	_pecas["cortina_meia"] = {
		"nome": "Cortina rolô meio aberta", "cat": "Escritório", "solido": false, "parede": {"fundo": 0.11, "ancora": 2.96},
		"variantes": cores_cortina, "partes": _partes_cortina(0.5),
	}
	_pecas["cortina_aberta"] = {
		"nome": "Cortina rolô aberta", "cat": "Escritório", "solido": false, "parede": {"fundo": 0.11, "ancora": 2.96},
		"variantes": cores_cortina, "partes": _partes_cortina(0.0),
	}
	_pecas["laje"] = {
		"nome": "Laje 2×2 (piso de andar)", "cat": "Estrutura", "solido": true, "teto": true,
		"variantes": [
			{"nome": "Cinza claro", "cor": Color("#D9D7D2")},
			{"nome": "Creme", "cor": creme},
			{"nome": "Carpete preto", "cor": perfurado},
		],
		# o topo da laje fica na altura onde ela é colocada (ex.: 3 m = piso do 1º andar)
		"partes": [_p(Vector3(2, 0.2, 2), Vector3(0, -0.1, 0), creme, {"var": true})],
	}
	_pecas["escada"] = {
		"nome": "Escada 2×6 (sobe 3 m)", "cat": "Estrutura", "solido": true, "colisao": "rampa",
		"variantes": [
			{"nome": "Cinza", "cor": cinza},
			{"nome": "Madeira", "cor": madeira},
			{"nome": "Preta", "cor": preto},
		],
		# sobe para o lado -Z (a "frente" da peça). 12 degraus de 25 cm.
		"partes": [_p(Vector3(2, 3, 6), Vector3(0, 1.5, 0), cinza, {"forma": "escada", "var": true})],
	}
	var chapa := Color("#82798E")
	_pecas["escada_ferro"] = {
		"nome": "Escada de ferro 2×6 (sobe 3 m)", "cat": "Estrutura", "solido": true,
		"colisao": "rampa", "rampa_aberta": true,
		"variantes": [
			{"nome": "Corrimão à direita", "cor": chapa, "corrimaos": EscadaFerro.DIREITA},
			{"nome": "Corrimão à esquerda", "cor": chapa, "corrimaos": EscadaFerro.ESQUERDA},
			{"nome": "Corrimão dos dois lados", "cor": chapa, "corrimaos": EscadaFerro.DIREITA | EscadaFerro.ESQUERDA},
			{"nome": "Sem corrimão", "cor": chapa, "corrimaos": 0},
		],
		# As dimensões no Montador medem o percurso, sem incluir o corrimão acima dos degraus.
		"partes": [
			_p(Vector3(2, 3, 6), Vector3(0, 1.5, 0), chapa,
				{"forma": "degraus_ferro", "var": true, "tex": "ps1_chapa_xadrez", "tex_escala": 5.0}),
			_p(Vector3(2, 3, 6), Vector3(0, 1.5, 0), Color("#50445A"), {"forma": "estrutura_escada_ferro"}),
		],
	}
	_pecas["guarda_corpo"] = {
		"nome": "Guarda-corpo 2 m", "cat": "Estrutura", "solido": true,
		"variantes": cores_porta,
		"partes": [
			_p(Vector3(2, 0.06, 0.06), Vector3(0, 1.0, 0), preto, {"var": true}),
			_p(Vector3(0.05, 1.0, 0.05), Vector3(-0.95, 0.5, 0), preto, {"var": true}),
			_p(Vector3(0.05, 1.0, 0.05), Vector3(0.95, 0.5, 0), preto, {"var": true}),
			_p(Vector3(1.84, 0.9, 0.03), Vector3(0, 0.5, 0), vidro),
		],
	}
	_pecas["porta_vidro"] = {
		"nome": "Porta de vidro 2×3", "cat": "Estrutura", "solido": false,
		"variantes": cores_porta,
		"partes": [
			_p(Vector3(0.08, 3, 0.12), Vector3(-0.96, 1.5, 0), preto, {"var": true}),
			_p(Vector3(0.08, 3, 0.12), Vector3(0.96, 1.5, 0), preto, {"var": true}),
			_p(Vector3(2, 0.08, 0.12), Vector3(0, 2.96, 0), preto, {"var": true}),
			_p(Vector3(1.84, 2.88, 0.04), Vector3(0, 1.44, 0), vidro),
		],
	}
	_pecas["painel_vidro"] = {
		"nome": "Divisória de vidro 2×3", "cat": "Estrutura", "solido": true,
		"variantes": cores_porta,
		"partes": [
			_p(Vector3(0.08, 3, 0.12), Vector3(-0.96, 1.5, 0), preto, {"var": true}),
			_p(Vector3(0.08, 3, 0.12), Vector3(0.96, 1.5, 0), preto, {"var": true}),
			_p(Vector3(2, 0.08, 0.12), Vector3(0, 2.96, 0), preto, {"var": true}),
			_p(Vector3(2, 0.08, 0.12), Vector3(0, 0.04, 0), preto, {"var": true}),
			_p(Vector3(1.84, 2.84, 0.04), Vector3(0, 1.5, 0), vidro),
		],
	}

	# --------------------------------------------------------------- Escritório
	_pecas["mesa_grande"] = {
		"nome": "Mesa grande 9×2 m", "cat": "Escritório", "solido": true,
		"partes": [
			_p(Vector3(9, 0.06, 2), Vector3(0, 0.72, 0), cinza_escuro),
			_p(Vector3(0.08, 0.69, 1.9), Vector3(-4.4, 0.345, 0), preto),
			_p(Vector3(0.08, 0.69, 1.9), Vector3(4.4, 0.345, 0), preto),
			_p(Vector3(8.7, 0.4, 0.04), Vector3(0, 0.5, -0.9), cinza),
		],
	}
	_pecas["bancada"] = {
		"nome": "Bancada 3×0,6 m", "cat": "Escritório", "solido": true,
		"partes": [_p(Vector3(3, 0.9, 0.6), Vector3(0, 0.45, 0), cinza)],
	}
	_pecas["balcao"] = {
		"nome": "Balcão com frigobar", "cat": "Escritório", "solido": true,
		"variantes": [
			{"nome": "Bege acinzentado", "cor": Color("#C6BCAC")},
			{"nome": "Cinza claro", "cor": Color("#C9CBCD")},
			{"nome": "Branco gelo", "cor": Color("#ECE8E1")},
		],
		"partes": _partes_balcao(true),
	}
	_pecas["balcao_armario"] = {
		"nome": "Balcão com armário", "cat": "Escritório", "solido": true,
		"variantes": _pecas["balcao"]["variantes"],
		"partes": _partes_balcao(false),
	}
	_pecas["monitor"] = {
		"nome": "Monitor", "cat": "Escritório", "solido": false,
		"luz_tela": Vector3(0, 0.38, 0.065),
		"partes": [
			_p(Vector3(0.25, 0.02, 0.18), Vector3(0, 0.01, 0), preto),
			_p(Vector3(0.04, 0.2, 0.04), Vector3(0, 0.12, 0), preto),
			_p(Vector3(0.6, 0.35, 0.04), Vector3(0, 0.38, 0), preto),
			_p(Vector3(0.56, 0.31, 0.01), Vector3(0, 0.38, 0.025), azul, {"emissivo": true}),
		],
	}
	_pecas["teclado"] = {
		"nome": "Teclado", "cat": "Escritório", "solido": false,
		"partes": [_p(Vector3(0.45, 0.025, 0.15), Vector3(0, 0.0125, 0), preto)],
	}
	_pecas["torre_pc"] = {
		"nome": "Computador (torre)", "cat": "Escritório", "solido": false,
		"partes": [
			_p(Vector3(0.22, 0.45, 0.45), Vector3(0, 0.225, 0), preto),
			_p(Vector3(0.03, 0.03, 0.02), Vector3(0.05, 0.36, 0.23), verde, {"emissivo": true}),
		],
	}
	_pecas["cadeira"] = {
		"nome": "Cadeira preta de rodinha", "cat": "Escritório", "solido": false,
		"partes": [
			_p(Vector3(0.55, 0.04, 0.55), Vector3(0, 0.03, 0), cinza_escuro, {"forma": "cilindro"}),
			_p(Vector3(0.06, 0.4, 0.06), Vector3(0, 0.25, 0), cinza_escuro),
			_p(Vector3(0.5, 0.07, 0.5), Vector3(0, 0.47, 0), preto),
			_p(Vector3(0.46, 0.5, 0.06), Vector3(0, 0.78, -0.22), preto),
		],
	}
	_montar_mobiliario_refinado(preto, cinza_escuro)
	_montar_equipamentos_audio()
	PecasExtras.montar(_pecas)
	_pecas.merge(ModelosCopa.pecas(_p))
	_pecas.merge(ModelosSalao.pecas(_p))
	_pecas.merge(ModelosRecepcao.pecas(_p))
	_pecas.merge(ModelosCopaTerreo.pecas(_p))
	_pecas.merge(ModelosEstudio.pecas(_p))
	_pecas.merge(ModelosNoc.pecas(_p))
	_pecas.merge(ModelosGalpao.pecas(_p))
	_pecas.merge(ModelosPatio.pecas(_p))
	_pecas.merge(ModelosEstacionamento.pecas(_p))
	_pecas.merge(ModelosArena.pecas(_p))
	_pecas.merge(ModelosRetorno.pecas(_p))
	_pecas.merge(ModelosComodos.pecas(_p))
	# monitor do SOS (Salão): o mesmo monitor de borda fina com a tela do sinal âmbar
	var sos: Dictionary = _pecas["monitor_refinado"].duplicate(true)
	sos["nome"] = "Monitor do SOS (tela âmbar)"
	sos["cat"] = "Salão"
	for parte in sos["partes"]:
		if parte.get("face", "") == "monitor":
			parte["face"] = "sos"
	_pecas["monitor_sos"] = sos
	_pecas["cadeira_cromada"] = {
		"nome": "Cadeira alta cromada", "cat": "Escritório", "solido": false,
		"partes": _partes_cadeira_cromada(),
	}
	_pecas["cadeira_couro"] = {
		"nome": "Cadeira de couro com costura", "cat": "Escritório", "solido": false,
		"partes": _partes_cadeira_couro(),
	}
	_pecas["mesa_vidro"] = {
		"nome": "Mesa de vidro com cavaletes", "cat": "Escritório", "solido": true,
		"partes": _partes_mesa_vidro(),
	}
	_pecas["ar_condicionado"] = {
		"nome": "Ar-condicionado split", "cat": "Escritório", "solido": false, "parede": {"fundo": 0.1, "ancora": 2.36},
		"partes": _partes_ar_condicionado(),
	}
	_pecas.merge(ModelosPlantas.pecas(_p))
	_pecas["garrafa_cafe"] = {
		"nome": "Garrafa de café", "cat": "Escritório", "solido": false,
		"partes": [
			_p(Vector3(0.12, 0.3, 0.12), Vector3(0, 0.15, 0), preto, {"forma": "cilindro"}),
			_p(Vector3(0.13, 0.04, 0.13), Vector3(0, 0.32, 0), vermelho, {"forma": "cilindro"}),
		],
	}
	_pecas["roteador"] = {
		"nome": "Roteador wifi", "cat": "Escritório", "solido": false,
		"partes": [
			_p(Vector3(0.2, 0.04, 0.14), Vector3(0, 0.02, 0), branco),
			_p(Vector3(0.012, 0.2, 0.012), Vector3(-0.07, 0.14, 0), branco),
			_p(Vector3(0.012, 0.2, 0.012), Vector3(0.07, 0.14, 0), branco),
		],
	}
	_pecas["rack_servidor"] = {
		"nome": "Rack de servidores", "cat": "Escritório", "solido": true,
		"variantes": _cores_rack(),
		"partes": _partes_rack(false),
	}
	_pecas["rack_servidor_aberto"] = {
		"nome": "Rack de servidores (aberto)", "cat": "Escritório", "solido": true,
		"variantes": _cores_rack(),
		"partes": _partes_rack(true),
	}
	_pecas["mapa_mundi"] = {
		"nome": "Mapa-múndi com luz verde", "cat": "Escritório", "solido": false, "parede": {"fundo": -0.03, "ancora": 1.8},
		"partes": [
			_p(Vector3(3.1, 1.6, 0.02), Vector3(0, 1.8, -0.02), menta, {"emissivo": true}),
			_p(Vector3(3, 1.5, 0.04), Vector3(0, 1.8, 0.01), perfurado),
		],
	}

	# ----------------------------------------------------------------- Banheiro
	# Frente das peças = +Z. As de chão encostam na parede pelo fundo (-Z).
	var grafite := Color("#3E4146")
	var cores_armario: Array = [
		{"nome": "Cinza grafite", "cor": grafite},
		{"nome": "Preto fosco", "cor": Color("#24262A")},
		{"nome": "Branco", "cor": Color("#E9E7E2")},
	]
	_pecas["bancada_banheiro"] = {
		"nome": "Bancada com cuba esculpida", "cat": "Banheiro", "solido": true,
		"variantes": cores_armario,
		"partes": _partes_bancada_banheiro(grafite),
	}
	_pecas["vaso_sanitario"] = {
		"nome": "Vaso sanitário com caixa acoplada", "cat": "Banheiro", "solido": true,
		"partes": _partes_vaso(),
	}
	_pecas["lixeira_pedal"] = {
		"nome": "Lixeira de pedal", "cat": "Banheiro", "solido": false,
		"partes": [
			_p(Vector3(0.22, 0.27, 0.22), Vector3(0, 0.145, 0), Color("#26282C"), {"forma": "cilindro", "tex": "escovado"}),
			_p(Vector3(0.225, 0.025, 0.225), Vector3(0, 0.29, 0), Color("#1B1C1F"), {"forma": "cilindro"}),
			_p(Vector3(0.23, 0.012, 0.23), Vector3(0, 0.006, 0), Color("#1B1C1F"), {"forma": "cilindro"}),
			_p(Vector3(0.08, 0.02, 0.05), Vector3(0, 0.02, 0.125), Color("#1B1C1F")),
		],
	}
	_pecas["porta_papel"] = {
		"nome": "Porta-papel higiênico", "cat": "Banheiro", "solido": false, "parede": {"fundo": -0.01, "ancora": 0.7},
		"partes": _partes_porta_papel(),
	}
	_pecas["armario_nichos"] = {
		"nome": "Armário de nichos 1,5×2,6 m", "cat": "Banheiro", "solido": true,
		"variantes": cores_armario,
		"partes": _partes_armario_nichos(grafite),
	}

	# --------------------------------------------------------------- Iluminação
	# Luminárias ficam no teto (2,8 m = embaixo da laje). "luzes": de onde sai a luz (ver iluminacao.gd).
	# Selecionada, Q / E sobe e desce a luminária (pé-direito diferente).
	var luz_quente := Color("#FFE2B8")
	_pecas["luz_quadrada"] = {
		"nome": "Luminária quadrada 60×60 (teto)", "cat": "Iluminação", "solido": false, "no_teto": true,
		"variantes": [{"nome": "Moldura branca", "cor": branco}, {"nome": "Moldura preta", "cor": preto}],
		"partes": [
			# moldura saltada do teto e, dentro dela, o difusor com os dois tubos acesos
			_p(Vector3(0.66, 0.055, 0.66), Vector3(0, 2.7725, 0), branco, {"var": true}),
			_p(Vector3(0.58, 0.58, 0.001), Vector3(0, 2.744, 0), Color.WHITE,
				{"forma": "quadro", "giro": Vector3(90, 0, 0), "emissivo": true, "acesa": "luminaria", "detalhe": true}),
		],
		"luzes": [{"pos": Vector3(0, 2.7, 0), "tipo": "omni", "alcance": 5.5, "energia": 1.6, "cor": luz_quente, "placa": 0.29}],
	}
	_pecas["luz_redonda"] = {
		"nome": "Luminária redonda (spot de teto)", "cat": "Iluminação", "solido": false, "no_teto": true,
		"variantes": [{"nome": "Branca", "cor": branco}, {"nome": "Preta", "cor": preto}],
		"partes": [
			_p(Vector3(0.2, 0.025, 0.2), Vector3(0, 2.7875, 0), branco, {"forma": "cilindro", "var": true}),
			_p(Vector3(0.14, 0.01, 0.14), Vector3(0, 2.77, 0), Color("#FFF1DC"), {"forma": "cilindro", "emissivo": true}),
		],
		"luzes": [{"pos": Vector3(0, 2.72, 0), "tipo": "spot", "alcance": 4.5, "energia": 2.4, "angulo": 38.0,
			"cor": luz_quente}],
	}
	var trilho := _gerar_trilho(4, 2.0)
	_pecas["trilho_spots"] = {
		"nome": "Trilho de spots (escolha quantos)", "cat": "Iluminação", "solido": false, "no_teto": true,
		"gerar": "trilho", "qtd": {"rotulo": "Spots", "min": 1, "max": 12, "padrao": 4},
		"variantes": [{"nome": "Preto", "cor": preto}, {"nome": "Branco", "cor": branco}],
		"partes": trilho["partes"], "luzes": trilho["luzes"],
	}
	var trilho_refinado := _gerar_trilho(4, 2.0, true)
	_pecas["trilho_spots_refinado"] = _pecas["trilho_spots"].merged({
		"nome": "Trilho de spots com lente embutida", "compacto": true,
		"partes": trilho_refinado["partes"], "luzes": trilho_refinado["luzes"],
	}, true)

	# ------------------------------------------------------------- Jogabilidade
	_pecas["spawn_jogador"] = {
		"nome": "Início do jogador", "cat": "Jogabilidade", "solido": false, "unica": true,
		"partes": [_p(Vector3(1, 0.05, 1), Vector3(0, 0.025, 0), azul, {"emissivo": true})],
	}
	_pecas["ponto_nascimento"] = {
		"nome": "Ponto de nascimento (criaturas)", "cat": "Jogabilidade", "solido": false,
		"rotulo_padrao": "Zona",
		"partes": [_p(Vector3(1, 0.05, 1), Vector3(0, 0.025, 0), Color(0.91, 0.31, 0.36, 0.7), {"emissivo": true})],
	}
	# janela com tábuas: 1,6 × 2,2 m, encaixa num vão de parede (o +Z aponta para DENTRO).
	# No jogo vira a janela que as criaturas arrancam e o jogador conserta (barricadas.gd).
	var tabuas_barricada: Array = [
		_p(Vector3(0.1, 2.2, 0.12), Vector3(-0.85, 1.1, 0), madeira),
		_p(Vector3(0.1, 2.2, 0.12), Vector3(0.85, 1.1, 0), madeira),
		# peitoril (0,9 m): é janela, não porta. No jogo vira a parede baixa da própria parede.
		_p(Vector3(1.6, 0.9, 0.14), Vector3(0, 0.45, 0), Color("#E9E1D6")),
	]
	for k in 6:
		tabuas_barricada.append(_p(Vector3(1.8, 0.17, 0.05), Vector3(0, 1.04 + k * 0.188, 0.02), madeira,
			{"giro": Vector3(0, 0, 5.7 if k % 2 == 0 else -5.7)}))
	_pecas["barricada"] = {
		"nome": "Barricada (janela 1,6 × 2,2)", "cat": "Jogabilidade", "solido": false,
		"partes": tabuas_barricada,
	}
	_pecas["porta_paga"] = {
		"nome": "Porta paga 2×3", "cat": "Jogabilidade", "solido": true,
		"preco_padrao": 750, "rotulo_padrao": "Zona",
		"partes": _partes_porta_paga(lilas, amarelo),
	}
	_pecas["arma_parede"] = {
		"nome": "Arma na parede", "cat": "Jogabilidade", "solido": false, "parede": {"fundo": -0.025, "ancora": 1.3},
		"preco_padrao": 1000, "rotulo_padrao": "LutoGun",
		# rótulo = nome (ou id) da arma; no jogo a arma de verdade aparece pendurada (loja.gd)
		"partes": [
			_p(Vector3(1.1, 0.84, 0.05), Vector3(0, 1.3, 0), azul),
			_p(Vector3(1.18, 0.06, 0.07), Vector3(0, 1.75, 0.005), Color("#5B6E8C")),
			_p(Vector3(1.18, 0.06, 0.07), Vector3(0, 0.85, 0.005), Color("#5B6E8C")),
			_p(Vector3(0.06, 0.84, 0.07), Vector3(-0.56, 1.3, 0.005), Color("#5B6E8C")),
			_p(Vector3(0.06, 0.84, 0.07), Vector3(0.56, 1.3, 0.005), Color("#5B6E8C")),
			_p(Vector3(0.92, 0.12, 0.012), Vector3(0, 0.99, 0.03), amarelo),
			_p(Vector3(0.03, 0.08, 0.03), Vector3(-0.22, 1.22, 0.05), branco, {"forma": "cilindro", "giro": Vector3(90, 0, 0)}),
			_p(Vector3(0.03, 0.08, 0.03), Vector3(0.22, 1.22, 0.05), branco, {"forma": "cilindro", "giro": Vector3(90, 0, 0)}),
		],
	}
	# no jogo estes dois viram os modelos de ModeloPostos (loja.gd); aqui no Montador é o rascunho
	_pecas["caixa_municao"] = {
		"nome": "Posto de munição (parede)", "cat": "Jogabilidade", "solido": false, "parede": {"fundo": 0.0, "ancora": 1.3},
		"partes": [
			_p(Vector3(0.92, 0.86, 0.03), Vector3(0, 1.23, 0.015), Color("#3F6242")),
			_p(Vector3(0.05, 0.86, 0.2), Vector3(-0.435, 1.23, 0.1), Color("#6E9A5E")),
			_p(Vector3(0.05, 0.86, 0.2), Vector3(0.435, 1.23, 0.1), Color("#6E9A5E")),
			_p(Vector3(0.82, 0.06, 0.2), Vector3(0, 0.83, 0.1), amarelo),
			_p(Vector3(0.82, 0.02, 0.15), Vector3(0, 1.24, 0.1), Color("#A9B3B8")),
			_p(Vector3(0.74, 0.13, 0.11), Vector3(0, 1.316, 0.1), Color("#B5713C")),
			_p(Vector3(0.62, 0.17, 0.09), Vector3(0, 0.95, 0.1), Color("#E3B04B")),
			_p(Vector3(0.98, 0.22, 0.215), Vector3(0, 1.78, 0.1075), Color("#3B3A48")),
			_p(Vector3(0.7, 0.1, 0.01), Vector3(0, 1.78, 0.22), amarelo),
		],
	}
	_pecas["kit_medico"] = {
		"nome": "Posto de cura (parede)", "cat": "Jogabilidade", "solido": false, "parede": {"fundo": 0.0, "ancora": 1.3},
		"partes": [
			_p(Vector3(0.8, 0.86, 0.03), Vector3(0, 1.23, 0.015), Color("#CFEDE6")),
			_p(Vector3(0.05, 0.86, 0.19), Vector3(-0.375, 1.23, 0.095), Color("#F6ECD6")),
			_p(Vector3(0.05, 0.86, 0.19), Vector3(0.375, 1.23, 0.095), Color("#F6ECD6")),
			_p(Vector3(0.7, 0.06, 0.19), Vector3(0, 0.83, 0.095), Color("#F6ECD6")),
			_p(Vector3(0.1, 0.6, 0.1), Vector3(0.09, 1.25, 0.1), Color("#FF7FA3"), {"forma": "cilindro"}),
			_p(Vector3(0.1, 0.6, 0.1), Vector3(0.25, 1.25, 0.1), Color("#FF7FA3"), {"forma": "cilindro"}),
			_p(Vector3(0.27, 0.25, 0.12), Vector3(-0.19, 0.985, 0.095), vermelho),
			_p(Vector3(0.86, 0.22, 0.205), Vector3(0, 1.78, 0.1025), vermelho),
			_p(Vector3(0.16, 0.05, 0.01), Vector3(0, 1.78, 0.21), branco),
			_p(Vector3(0.05, 0.16, 0.01), Vector3(0, 1.78, 0.21), branco),
		],
	}
	_pecas["bau_gato"] = {
		"nome": "Baú do Gato", "cat": "Jogabilidade", "solido": true,
		"preco_padrao": 950,
		"partes": [
			_p(Vector3(0.9, 0.6, 0.7), Vector3(0, 0.3, 0), Color("#D9A66B")),
			_p(Vector3(0.94, 0.05, 0.74), Vector3(0, 0.62, 0), madeira),
		],
	}
	_pecas["cafe_maquina"] = {
		"nome": "Máquina de Café", "cat": "Jogabilidade", "solido": true,
		"preco_padrao": 2000, "rotulo_padrao": "Expresso",
		"partes": [
			_p(Vector3(0.8, 1.8, 0.6), Vector3(0, 0.9, 0), rosa),
			_p(Vector3(0.5, 0.2, 0.02), Vector3(0, 1.4, 0.31), amarelo, {"emissivo": true}),
		],
	}
	_pecas["gerador"] = {
		"nome": "Gerador", "cat": "Jogabilidade", "solido": true,
		"partes": [
			_p(Vector3(1, 0.8, 0.6), Vector3(0, 0.4, 0), lilas),
			_p(Vector3(1.04, 0.05, 0.64), Vector3(0, 0.82, 0), amarelo),
			_p(Vector3(0.06, 0.4, 0.06), Vector3(0.3, 1.0, 0.2), vermelho),
		],
	}
	# etapa 2 do térreo: vantagens (perks) e Pack-a-Punch (ver perks.gd)
	_pecas["roteador_perk"] = {
		"nome": "Roteador da Bitonet (vantagem)", "cat": "Jogabilidade", "solido": true,
		"preco_padrao": 2000, "rotulo_padrao": "Fibra Blindada",
		"partes": [
			_p(Vector3(0.62, 0.95, 0.46), Vector3(0, 0.475, 0), Color("#F1E6C8"), {"forma": "chanfrado"}),
			_p(Vector3(0.66, 0.05, 0.5), Vector3(0, 0.975, 0), Color("#5BA8C9")),
			_p(Vector3(0.56, 0.14, 0.38), Vector3(0, 1.07, 0), Color("#F7F3EC"), {"forma": "tampo_chanfrado"}),
			_p(Vector3(0.4, 0.03, 0.01), Vector3(0, 1.07, 0.195), Color("#7FE0B0"), {"emissivo": true}),
			_p(Vector3(0.035, 0.42, 0.035), Vector3(-0.22, 1.35, -0.12), Color("#3A3F48"), {"forma": "cilindro", "radiais": 6, "aneis": 0}),
			_p(Vector3(0.035, 0.42, 0.035), Vector3(0, 1.35, -0.14), Color("#3A3F48"), {"forma": "cilindro", "radiais": 6, "aneis": 0}),
			_p(Vector3(0.035, 0.42, 0.035), Vector3(0.22, 1.35, -0.12), Color("#3A3F48"), {"forma": "cilindro", "radiais": 6, "aneis": 0}),
			_p(Vector3(0.44, 0.3, 0.02), Vector3(0, 0.62, 0.235), Color("#5BA8C9")),
			_p(Vector3(0.3, 0.08, 0.01), Vector3(0, 0.66, 0.247), Color("#F7D154"), {"emissivo": true}),
		],
	}
	# pack_a_punch (Retransmissor, modelo 22) fica em modelos_estudio.gd
	_pecas["interfone"] = {
		"nome": "Interfone do Fabiano", "cat": "Jogabilidade", "solido": false, "parede": {"fundo": -0.03, "ancora": 1.5},
		"partes": [
			_p(Vector3(0.25, 0.35, 0.06), Vector3(0, 1.5, 0), lilas),
			_p(Vector3(0.04, 0.04, 0.01), Vector3(0, 1.4, 0.035), verde, {"emissivo": true}),
		],
	}
	_pecas["boneco"] = {
		"nome": "Boneco de treino (parado)", "cat": "Jogabilidade", "solido": false, "especial": "boneco",
		"partes": [_p(Vector3(0.8, 1.85, 0.75), Vector3(0, 0.925, 0), verde)],
	}
	_pecas["boneco_movel"] = {
		"nome": "Boneco de treino (anda)", "cat": "Jogabilidade", "solido": false, "especial": "boneco", "movel": true,
		"partes": [_p(Vector3(0.8, 1.85, 0.75), Vector3(0, 0.925, 0), verde)],
	}
	_pecas["marcador_zona"] = {
		"nome": "Marcador de zona (custo)", "cat": "Jogabilidade", "solido": false,
		"preco_padrao": 1000, "rotulo_padrao": "Nova zona",
		"variantes": [
			{"nome": "Azul-céu", "cor": Color(0.61, 0.79, 0.95, 0.45)},
			{"nome": "Amarelo", "cor": Color(0.97, 0.91, 0.63, 0.45)},
			{"nome": "Lilás", "cor": Color(0.79, 0.71, 0.95, 0.45)},
			{"nome": "Menta", "cor": Color(0.66, 0.9, 0.76, 0.45)},
			{"nome": "Rosa", "cor": Color(0.95, 0.72, 0.82, 0.45)},
		],
		"partes": [_p(Vector3(2, 0.03, 2), Vector3(0, 0.015, 0), azul, {"var": true})],
	}
	_montar_cena()
	AcabamentoCatalogo.aplicar(_pecas)
	LuzObjetos.aplicar(_pecas)


## Peças de cena (cenas.gd): o rótulo de cada uma é o nome do diálogo, um arquivo
## dados/dialogos/<rótulo>.txt. Pessoa e gato: E perto deles abre a conversa.
## Área de cena: entrar nela abre a conversa. Objeto de cena: E perto dele abre (põe em cima de qualquer coisa).
static func _montar_cena() -> void:
	var pele := Color("#E8B796")
	var cabelo := Color("#3B2A2A")
	var calca := Color("#4A4E6B")
	var sapato := Color("#2A2630")
	_pecas["npc"] = {
		"nome": "Pessoa (conversa com E)", "cat": "Cena", "solido": true, "rotulo_padrao": "fabiano",
		"variantes": [
			{"nome": "Camisa azul", "cor": Color("#6F9FD8")},
			{"nome": "Camisa vinho", "cor": Color("#9C4F63")},
			{"nome": "Camisa verde", "cor": Color("#6FAE8C")},
			{"nome": "Camisa amarela", "cor": Color("#E2C15B")},
			{"nome": "Jaleco branco", "cor": Color("#ECE8E0")},
		],
		"partes": [
			_p(Vector3(0.16, 0.08, 0.26), Vector3(-0.11, 0.04, 0.03), sapato),
			_p(Vector3(0.16, 0.08, 0.26), Vector3(0.11, 0.04, 0.03), sapato),
			_p(Vector3(0.17, 0.8, 0.2), Vector3(-0.11, 0.48, 0), calca),
			_p(Vector3(0.17, 0.8, 0.2), Vector3(0.11, 0.48, 0), calca),
			_p(Vector3(0.48, 0.62, 0.26), Vector3(0, 1.17, 0), Color("#6F9FD8"), {"var": true}),
			_p(Vector3(0.12, 0.6, 0.14), Vector3(-0.31, 1.16, 0), Color("#6F9FD8"), {"var": true}),
			_p(Vector3(0.12, 0.6, 0.14), Vector3(0.31, 1.16, 0), Color("#6F9FD8"), {"var": true}),
			_p(Vector3(0.1, 0.12, 0.12), Vector3(-0.31, 0.8, 0), pele),
			_p(Vector3(0.1, 0.12, 0.12), Vector3(0.31, 0.8, 0), pele),
			_p(Vector3(0.12, 0.08, 0.12), Vector3(0, 1.52, 0), pele),
			_p(Vector3(0.3, 0.32, 0.3), Vector3(0, 1.71, 0), pele),
			_p(Vector3(0.32, 0.1, 0.32), Vector3(0, 1.88, -0.01), cabelo),
			_p(Vector3(0.32, 0.18, 0.06), Vector3(0, 1.78, -0.15), cabelo),
			_p(Vector3(0.05, 0.05, 0.01), Vector3(-0.07, 1.74, 0.151), sapato),
			_p(Vector3(0.05, 0.05, 0.01), Vector3(0.07, 1.74, 0.151), sapato),
		],
	}
	var longo: Dictionary = _pecas["npc"].duplicate(true)
	longo["nome"] = "Pessoa de cabelo comprido (conversa com E)"
	longo["rotulo_padrao"] = "gabi"
	(longo["partes"] as Array).append(_p(Vector3(0.34, 0.5, 0.1), Vector3(0, 1.58, -0.14), cabelo))
	(longo["partes"] as Array).append(_p(Vector3(0.06, 0.34, 0.26), Vector3(-0.17, 1.66, -0.02), cabelo))
	(longo["partes"] as Array).append(_p(Vector3(0.06, 0.34, 0.26), Vector3(0.17, 1.66, -0.02), cabelo))
	_pecas["npc_cabelo_longo"] = longo
	# sentada trabalhando, já com a cadeira (não use a cadeira do mapa: ela é solta e sai rolando)
	var camisa := Color("#6F9FD8")
	var cadeira := Color("#2E2B36")
	_pecas["npc_sentado"] = {
		"nome": "Pessoa sentada trabalhando (conversa com E)", "cat": "Cena", "solido": true, "rotulo_padrao": "colega_1",
		"variantes": _pecas["npc"]["variantes"],
		"partes": [
			# cadeira (o +Z da peça aponta para a mesa)
			_p(Vector3(0.06, 0.38, 0.06), Vector3(0, 0.21, -0.02), cadeira, {"forma": "cilindro"}),
			_p(Vector3(0.56, 0.05, 0.56), Vector3(0, 0.025, -0.02), cadeira, {"forma": "base_cadeira"}),  # pé com rodinhas no piso
			_p(Vector3(0.48, 0.07, 0.46), Vector3(0, 0.42, -0.02), cadeira),
			_p(Vector3(0.46, 0.55, 0.06), Vector3(0, 0.78, -0.26), cadeira, {"giro": Vector3(-8, 0, 0)}),
			# pessoa
			_p(Vector3(0.17, 0.15, 0.46), Vector3(-0.11, 0.53, 0.1), calca),
			_p(Vector3(0.17, 0.15, 0.46), Vector3(0.11, 0.53, 0.1), calca),
			_p(Vector3(0.15, 0.46, 0.16), Vector3(-0.11, 0.25, 0.3), calca),
			_p(Vector3(0.15, 0.46, 0.16), Vector3(0.11, 0.25, 0.3), calca),
			_p(Vector3(0.16, 0.08, 0.26), Vector3(-0.11, 0.04, 0.36), sapato),
			_p(Vector3(0.16, 0.08, 0.26), Vector3(0.11, 0.04, 0.36), sapato),
			_p(Vector3(0.48, 0.6, 0.26), Vector3(0, 0.9, -0.08), camisa, {"var": true}),
			_p(Vector3(0.12, 0.34, 0.14), Vector3(-0.31, 0.98, -0.06), camisa, {"var": true}),
			_p(Vector3(0.12, 0.34, 0.14), Vector3(0.31, 0.98, -0.06), camisa, {"var": true}),
			_p(Vector3(0.11, 0.11, 0.36), Vector3(-0.28, 0.8, 0.14), camisa, {"var": true}),
			_p(Vector3(0.11, 0.11, 0.36), Vector3(0.28, 0.8, 0.14), camisa, {"var": true}),
			_p(Vector3(0.1, 0.07, 0.1), Vector3(-0.26, 0.8, 0.36), pele),
			_p(Vector3(0.1, 0.07, 0.1), Vector3(0.26, 0.8, 0.36), pele),
			_p(Vector3(0.12, 0.08, 0.12), Vector3(0, 1.24, -0.06), pele),
			_p(Vector3(0.3, 0.32, 0.3), Vector3(0, 1.43, -0.04), pele),
			_p(Vector3(0.32, 0.1, 0.32), Vector3(0, 1.6, -0.05), cabelo),
			_p(Vector3(0.32, 0.18, 0.06), Vector3(0, 1.5, -0.19), cabelo),
			_p(Vector3(0.05, 0.05, 0.01), Vector3(-0.07, 1.46, 0.111), sapato),
			_p(Vector3(0.05, 0.05, 0.01), Vector3(0.07, 1.46, 0.111), sapato),
		],
	}
	# porta que só abre com uma "marca" (ex.: a chave que um personagem dá). Rótulo = nome da marca.
	var madeira_porta := Color("#7A5236")
	_pecas["porta_trancada"] = {
		"nome": "Porta trancada (abre com a chave do rótulo)", "cat": "Cena", "solido": true, "rotulo_padrao": "chave",
		"partes": [
			_p(Vector3(1.0, 2.1, 0.08), Vector3(0, 1.05, 0), madeira_porta, {"var": true}),
			_p(Vector3(0.8, 0.8, 0.012), Vector3(0, 1.45, 0.045), madeira_porta.darkened(0.15)),
			_p(Vector3(0.8, 0.7, 0.012), Vector3(0, 0.5, 0.045), madeira_porta.darkened(0.15)),
			_p(Vector3(0.07, 0.07, 0.07), Vector3(0.38, 1.02, 0.07), Color("#E2C15B")),
			_p(Vector3(0.07, 0.07, 0.07), Vector3(0.38, 1.02, -0.07), Color("#E2C15B")),
			_p(Vector3(0.05, 0.05, 0.012), Vector3(0.38, 1.16, 0.046), Color("#E0525F"), {"emissivo": true}),
			_p(Vector3(0.36, 0.1, 0.012), Vector3(0, 1.92, 0.046), Color("#ECE8E0")),
		],
	}
	var pelo := Color("#E59A4E")
	var listra := Color("#B86A2A")
	_pecas["npc_gato"] = {
		"nome": "Gato (conversa com E)", "cat": "Cena", "solido": true, "rotulo_padrao": "gato",
		"variantes": [
			{"nome": "Laranja", "cor": pelo},
			{"nome": "Preto", "cor": Color("#35313B")},
			{"nome": "Cinza", "cor": Color("#9A98A6")},
			{"nome": "Branco", "cor": Color("#F1EDE6")},
		],
		"partes": [
			_p(Vector3(0.22, 0.2, 0.46), Vector3(0, 0.24, -0.02), pelo, {"var": true}),
			_p(Vector3(0.06, 0.14, 0.06), Vector3(-0.07, 0.07, 0.14), pelo, {"var": true}),
			_p(Vector3(0.06, 0.14, 0.06), Vector3(0.07, 0.07, 0.14), pelo, {"var": true}),
			_p(Vector3(0.06, 0.14, 0.06), Vector3(-0.07, 0.07, -0.18), pelo, {"var": true}),
			_p(Vector3(0.06, 0.14, 0.06), Vector3(0.07, 0.07, -0.18), pelo, {"var": true}),
			_p(Vector3(0.2, 0.18, 0.18), Vector3(0, 0.4, 0.25), pelo, {"var": true}),
			_p(Vector3(0.05, 0.07, 0.03), Vector3(-0.06, 0.52, 0.24), pelo, {"var": true}),
			_p(Vector3(0.05, 0.07, 0.03), Vector3(0.06, 0.52, 0.24), pelo, {"var": true}),
			_p(Vector3(0.04, 0.03, 0.01), Vector3(-0.045, 0.42, 0.341), Color("#3D6B3A")),
			_p(Vector3(0.04, 0.03, 0.01), Vector3(0.045, 0.42, 0.341), Color("#3D6B3A")),
			_p(Vector3(0.05, 0.05, 0.3), Vector3(0, 0.38, -0.36), listra, {"giro": Vector3(-35, 0, 0)}),
		],
	}
	_pecas["gatilho_cena"] = {
		"nome": "Área de cena (entrar abre o diálogo)", "cat": "Cena", "solido": false, "rotulo_padrao": "intro",
		"partes": [_p(Vector3(2, 2, 2), Vector3(0, 1, 0), Color(0.98, 0.84, 0.36, 0.28), {"emissivo": true})],
	}
	_pecas["objeto_cena"] = {
		"nome": "Objeto de cena (E examina)", "cat": "Cena", "solido": false, "rotulo_padrao": "objeto",
		"partes": [
			_p(Vector3(0.22, 0.22, 0.22), Vector3(0, 0.25, 0), Color(0.55, 0.9, 0.98, 0.75),
				{"emissivo": true, "giro": Vector3(45, 0, 45)}),
			_p(Vector3(0.04, 0.14, 0.04), Vector3(0, 0.07, 0), Color(0.55, 0.9, 0.98, 0.75), {"emissivo": true}),
		],
	}


static func _montar_mobiliario_refinado(preto: Color, cinza_escuro: Color) -> void:
	_pecas["monitor_refinado"] = {
		"nome": "Monitor de borda fina", "cat": "Escritório", "solido": false,
		"luz_tela": Vector3(0, 0.386, 0.065),
		"partes": [
			_p(Vector3(0.25, 0.017, 0.18), Vector3(0, 0.0085, 0), preto, {"forma": "tampo_chanfrado"}),
			_p(Vector3(0.042, 0.23, 0.044), Vector3(0, 0.126, -0.021), preto),
			_p(Vector3(0.6, 0.35, 0.041), Vector3(0, 0.38, 0), preto, {"forma": "chanfrado"}),
			_p(Vector3(0.568, 0.308, 0.001), Vector3(0, 0.386, 0.021), Color.WHITE, {"forma": "quadro", "face": "monitor"}),
		],
	}
	_pecas["teclado_refinado"] = {
		"nome": "Teclado com teclas de baixo perfil", "cat": "Escritório", "solido": false,
		"partes": [
			_p(Vector3(0.45, 0.022, 0.15), Vector3(0, 0.011, 0), preto, {"forma": "teclado", "face": "teclado"}),
		],
	}
	var partes_cadeira := [
		_p(Vector3(0.064, 0.39, 0.064), Vector3(0, 0.245, 0), cinza_escuro),
		_p(Vector3(0.5, 0.085, 0.48), Vector3(0, 0.463, 0.008), preto, {"forma": "tampo_chanfrado"}),
		_p(Vector3(0.46, 0.5, 0.058), Vector3(0, 0.777, -0.22), preto, {"forma": "encosto", "giro": Vector3(-9, 0, 0)}),
		_p(Vector3(0.085, 0.19, 0.035), Vector3(0, 0.548, -0.21), preto),
	]
	for i in 5:
		var ang := i * 72.0
		var frente := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(ang))
		partes_cadeira.append(_p(Vector3(0.043, 0.032, 0.26), frente * 0.13 + Vector3.UP * 0.092, cinza_escuro,
			{"giro": Vector3(0, ang, 0)}))
		partes_cadeira.append(_p(Vector3(0.05, 0.052, 0.037), frente * 0.255 + Vector3.UP * 0.074, preto,
			{"giro": Vector3(0, ang, 0)}))
	_pecas["cadeira_refinada"] = {
		"nome": "Cadeira de rodinhas com encosto inclinado", "cat": "Escritório", "solido": false,
		"partes": partes_cadeira,
	}
	var partes_mesa: Array = _pecas["mesa_grande"]["partes"].duplicate(true)
	partes_mesa[0]["forma"] = "tampo_chanfrado"
	partes_mesa[3]["tam"].y = 0.26
	partes_mesa[3]["pos"].y = 0.56
	_pecas["mesa_grande_refinada"] = {
		"nome": "Mesa grande com tampo chanfrado", "cat": "Escritório", "solido": true,
		"partes": partes_mesa,
	}


static func _montar_equipamentos_audio() -> void:
	var ameixa := Color("#41344B")
	var cinza := Color("#B8A9C1")
	var rosa := Color("#B66C80")
	var centro := Vector3.UP * (TAM_MESA_AUDIO.y * 0.5)
	var mesa := [
		_p(TAM_MESA_AUDIO, centro, ameixa, {"forma": "gabinete_audio"}),
		_p(TAM_MESA_AUDIO, centro, Color.WHITE, {"forma": "painel_audio", "face": "mesa_audio"}),
	]
	for canal in ALTURAS_FADERS.size():
		var u := (9.0 + canal * 13.0) / 128.0
		var v := (ALTURAS_FADERS[canal] - 52.0) / 76.0
		var pos := _ponto_painel_audio(TAM_MESA_AUDIO, 3, u, v) + centro + Vector3.UP * 0.0035
		mesa.append(_p(Vector3(0.021, 0.005, 0.013), pos, rosa if canal == 7 else cinza,
			{"giro": Vector3(8, 0, 0)}))
	_pecas["mesa_audio"] = {
		"nome": "Mesa de som digital", "cat": "Escritório", "solido": false,
		"partes": mesa,
	}
	var giro := Vector3(63, 0, 0)
	var eixo := Vector3.UP.rotated(Vector3.RIGHT, deg_to_rad(giro.x))
	var suporte := Vector3(0, 0.115, -0.006)
	_pecas["microfone_mesa"] = {
		"nome": "Microfone de mesa", "cat": "Escritório", "solido": false,
		"partes": [
			_p(Vector3(0.14, 0.017, 0.14), Vector3(0, 0.0085, 0), ameixa, {"forma": "cilindro", "aneis": 0}),
			_p(Vector3(0.127, 0.024, 0.127), Vector3(0, 0.029, 0), ameixa,
				{"forma": "cilindro", "raio_topo": 0.53, "aneis": 0}),
			_p(Vector3(0.029, 0.080, 0.029), Vector3(0, 0.078, -0.006), ameixa, {"forma": "cilindro", "aneis": 0}),
			_p(Vector3(0.049, 0.127, 0.049), suporte - eixo * 0.015, ameixa,
				{"forma": "cilindro", "giro": giro, "raio_topo": 1.17, "aneis": 0}),
			_p(Vector3(0.058, 0.008, 0.058), suporte + eixo * 0.046, cinza,
				{"forma": "cilindro", "giro": giro, "aneis": 0}),
			_p(Vector3(0.064, 0.055, 0.064), suporte + eixo * 0.073, Color("#514759"),
				{"forma": "esfera", "giro": giro, "tex": "tela", "tex_escala": 19.0}),
			_p(Vector3(0.019, 0.021, 0.019), suporte - eixo * 0.084, ameixa,
				{"forma": "cilindro", "giro": giro, "aneis": 0}),
		],
	}


## Mesa 1,4 × 0,7 m de tampo de vidro sobre dois cavaletes pretos com 2 prateleiras cada.
static func _partes_mesa_vidro() -> Array:
	var preto := Color("#1E1F22")
	var prateleira := Color("#3B3C40")
	var vidro := Color(0.78, 0.9, 0.92, 0.3)
	var p: Array = []
	p.append(_p(Vector3(1.4, 0.012, 0.7), Vector3(0, 0.756, 0), vidro))
	# borda do vidro um pouco mais verde (vidro de verdade fica assim na quina)
	p.append(_p(Vector3(1.4, 0.012, 0.004), Vector3(0, 0.756, 0.348), Color(0.55, 0.78, 0.72, 0.6)))
	p.append(_p(Vector3(1.4, 0.012, 0.004), Vector3(0, 0.756, -0.348), Color(0.55, 0.78, 0.72, 0.6)))
	var ang := rad_to_deg(atan2(0.17, 0.72))
	for cx in [-0.48, 0.48]:
		p.append(_p(Vector3(0.07, 0.04, 0.62), Vector3(cx, 0.73, 0), preto))
		for lado in [-1, 1]:
			for z in [-0.27, 0.27]:
				# perna inclinada: embaixo abre 0,2 m para o lado, em cima encosta na viga
				p.append(_p(Vector3(0.035, 0.74, 0.035), Vector3(cx + lado * 0.115, 0.36, z), preto, {"giro": Vector3(0, 0, lado * ang)}))
		p.append(_p(Vector3(0.36, 0.02, 0.58), Vector3(cx, 0.2, 0), prateleira))
		p.append(_p(Vector3(0.26, 0.02, 0.58), Vector3(cx, 0.44, 0), prateleira))
		# pezinhos de metal
		for lado in [-1, 1]:
			for z in [-0.27, 0.27]:
				p.append(_p(Vector3(0.03, 0.015, 0.03), Vector3(cx + lado * 0.2, 0.0075, z), Color("#B9BDC2"), {"forma": "cilindro"}))
	return p


## Cadeira de escritório de encosto alto, couro preto com gomos e base cromada de 5 pés.
static func _partes_cadeira_cromada() -> Array:
	var couro := Color("#202124")
	var gomo := Color("#2C2D31")
	var cromo := Color("#DDE1E6")
	var roda := Color("#141416")
	var met := {"tex": "escovado"}
	var p: Array = []
	for i in 5:
		var a := i * 72.0
		var d := Vector3(sin(deg_to_rad(a)), 0, cos(deg_to_rad(a)))
		p.append(_p(Vector3(0.045, 0.03, 0.3), d * 0.15 + Vector3(0, 0.075, 0), cromo, {"giro": Vector3(0, a, 0), "tex": "escovado"}))
		p.append(_p(Vector3(0.055, 0.035, 0.055), d * 0.29 + Vector3(0, 0.03, 0), roda, {"forma": "cilindro", "giro": Vector3(0, a, 90)}))
	p.append(_p(Vector3(0.07, 0.05, 0.07), Vector3(0, 0.09, 0), cromo, {"forma": "cilindro", "tex": "escovado"}))
	p.append(_p(Vector3(0.05, 0.3, 0.05), Vector3(0, 0.26, 0), cromo, {"forma": "cilindro", "tex": "escovado"}))
	p.append(_p(Vector3(0.2, 0.03, 0.2), Vector3(0, 0.42, 0), roda))
	# assento com gomos (frente = +Z)
	p.append(_p(Vector3(0.48, 0.05, 0.47), Vector3(0, 0.46, 0.01), couro, {"tex": "couro"}))
	for k in 5:
		p.append(_p(Vector3(0.44, 0.012, 0.05), Vector3(0, 0.488, -0.17 + k * 0.085), gomo, {"tex": "couro"}))
	# encosto alto, inclinado para trás
	var inc := Vector3(-10, 0, 0)
	p.append(_p(Vector3(0.46, 0.66, 0.04), Vector3(0, 0.83, -0.27), couro, {"giro": inc, "tex": "couro"}))
	for k in 7:
		var y := 0.56 + k * 0.08
		p.append(_p(Vector3(0.42, 0.045, 0.012), Vector3(0, y, -0.244 - (y - 0.83) * 0.176), gomo, {"giro": inc, "tex": "couro"}))
	# lâminas cromadas dos lados do encosto e do assento
	for lado in [-1, 1]:
		p.append(_p(Vector3(0.015, 0.68, 0.045), Vector3(lado * 0.235, 0.83, -0.27), cromo, {"giro": inc, "tex": "escovado"}))
		p.append(_p(Vector3(0.015, 0.03, 0.47), Vector3(lado * 0.245, 0.45, 0.01), cromo, met))
		# braço: suporte cromado em arco + apoio preto
		p.append(_p(Vector3(0.025, 0.2, 0.025), Vector3(lado * 0.27, 0.57, 0.1), cromo, met))
		p.append(_p(Vector3(0.025, 0.025, 0.08), Vector3(lado * 0.26, 0.475, 0.08), cromo, met))
		p.append(_p(Vector3(0.05, 0.035, 0.3), Vector3(lado * 0.27, 0.68, -0.02), couro, {"tex": "couro"}))
		p.append(_p(Vector3(0.025, 0.14, 0.025), Vector3(lado * 0.255, 0.62, -0.17), cromo, met))
	return p


## Cadeira de couro preto gasto, tipo concha, com costura clara na borda e base de trenó preta.
static func _partes_cadeira_couro() -> Array:
	var couro := Color("#26272B")
	var costura := Color("#BDB6A8")
	var ferro := Color("#18191B")
	var tex := {"tex": "couro"}
	var p: Array = []
	# base de trenó: um "U" deitado de cada lado
	for lado in [-1, 1]:
		var x: float = lado * 0.2
		p.append(_p(Vector3(0.022, 0.022, 0.48), Vector3(x, 0.011, 0.0), ferro))
		p.append(_p(Vector3(0.022, 0.44, 0.022), Vector3(x, 0.22, 0.23), ferro))
		p.append(_p(Vector3(0.022, 0.46, 0.022), Vector3(x, 0.22, -0.2), ferro, {"giro": Vector3(8, 0, 0)}))
		p.append(_p(Vector3(0.022, 0.022, 0.46), Vector3(x, 0.43, 0.01), ferro))
	p.append(_p(Vector3(0.4, 0.02, 0.022), Vector3(0, 0.43, 0.23), ferro))
	# assento
	p.append(_p(Vector3(0.46, 0.05, 0.46), Vector3(0, 0.465, 0.02), couro, tex))
	p.append(_p(Vector3(0.462, 0.008, 0.462), Vector3(0, 0.445, 0.02), costura))
	# encosto em concha: meio + duas abas viradas para a frente, emendadas na quina do meio
	var inc := Vector3(-12, 0, 0)
	var centro := Vector3(0, 0.72, -0.24)
	var meia := 0.17
	p.append(_p(Vector3(meia * 2, 0.42, 0.04), centro, couro, {"giro": inc, "tex": "couro"}))
	p.append(_p(Vector3(meia * 2, 0.008, 0.042), centro + Basis.from_euler(Vector3(deg_to_rad(-12), 0, 0)) * Vector3(0, 0.21, 0), costura, {"giro": inc}))
	for lado in [-1, 1]:
		var giro := Vector3(-12, lado * -35, 0)
		var b := Basis.from_euler(giro * (PI / 180.0))
		var dobra := centro + Basis.from_euler(Vector3(deg_to_rad(-12), 0, 0)) * Vector3(lado * meia, 0, 0)
		var aba := dobra + b * Vector3(lado * 0.055, 0, 0)
		p.append(_p(Vector3(0.11, 0.42, 0.04), aba, couro, {"giro": giro, "tex": "couro"}))
		# costura na quina de fora e em cima da aba
		p.append(_p(Vector3(0.006, 0.42, 0.042), aba + b * Vector3(lado * 0.055, 0, 0), costura, {"giro": giro}))
		p.append(_p(Vector3(0.11, 0.008, 0.042), aba + b * Vector3(0, 0.21, 0), costura, {"giro": giro}))
	return p


## Cortina rolô de 2 m para pôr no mesmo lugar da parede/vidro: fica na face da frente (+Z),
## presa a 2,9 m. descida: 1 = fechada até o chão, 0 = toda enrolada.
static func _partes_cortina(descida: float) -> Array:
	var tecido := Color("#8C9096")
	var branco := Color("#E9EAEA")
	var metal := Color("#B9BDC2")
	var z := 0.16
	var topo := 2.86
	var p: Array = []
	# caixa do rolo e tampas dos lados
	p.append(_p(Vector3(1.96, 0.1, 0.1), Vector3(0, topo + 0.05, z), branco))
	for lado in [-1, 1]:
		p.append(_p(Vector3(0.02, 0.11, 0.11), Vector3(lado * 0.985, topo + 0.05, z), metal))
	# rolo enrolado (fica mais grosso quanto mais aberta)
	var grosso := 0.045 + (1.0 - descida) * 0.03
	p.append(_p(Vector3(grosso, 1.9, grosso), Vector3(0, topo - grosso * 0.5 + 0.005, z + 0.01), tecido,
		{"forma": "cilindro", "giro": Vector3(0, 0, 90), "var": true, "tex": "tela", "tex_escala": 4.0}))
	var fim := topo - 0.02 - descida * (topo - 0.06)
	var altura := topo - 0.02 - fim
	if altura > 0.01:
		p.append(_p(Vector3(1.9, altura, 0.006), Vector3(0, fim + altura * 0.5, z + 0.03), tecido,
			{"var": true, "tex": "tela", "tex_escala": 4.0}))
	# barra de peso embaixo e a correntinha do lado direito
	p.append(_p(Vector3(1.9, 0.025, 0.02), Vector3(0, fim - 0.0125, z + 0.03), metal, {"tex": "escovado"}))
	p.append(_p(Vector3(0.008, 1.3, 0.008), Vector3(0.97, topo - 0.65, z + 0.035), branco))
	return p


## Trilho preso no teto com n spots iguais espalhados (como o da foto: corpo cilíndrico preto
## inclinado para a frente). comprimento = tamanho do trilho em metros (largura da peça).
static func _gerar_trilho(n: int, comprimento: float, compacto: bool = false) -> Dictionary:
	var preto := Color("#353138")
	var luz := Color("#DECAB2")
	var teto := 2.8
	var p: Array = []
	var luzes: Array = []
	if compacto:
		p.append(_p(Vector3(comprimento + 0.04, 0.04, 0.045), Vector3(0, teto - 0.02, 0), preto, {"var": true}))
	else:
		p.append(_p(Vector3(comprimento, 0.035, 0.04), Vector3(0, teto - 0.0175, 0), preto, {"var": true}))
		for lado in [-1, 1]:
			p.append(_p(Vector3(0.02, 0.04, 0.045), Vector3(lado * (comprimento * 0.5 + 0.01), teto - 0.02, 0), preto, {"var": true}))
	var inclina := 30.0  # graus para a frente (+Z)
	var dir := Vector3(0, -cos(deg_to_rad(inclina)), sin(deg_to_rad(inclina)))
	var eixo_giro := Vector3(-inclina, 0, 0)
	for k in n:
		var x := (k + 0.5) / n * comprimento - comprimento * 0.5
		var junta := Vector3(x, teto - 0.15, 0.0)
		var corpo := junta + dir * 0.08
		if compacto:
			p.append(_p(Vector3(0.026, 0.119, 0.025), Vector3(x, teto - 0.098, 0), preto, {"var": true}))
			p.append(_p(Vector3(0.081, 0.165, 0.081), corpo, preto,
				{"var": true, "tom": Color("#CAD1D8"), "forma": "cilindro", "giro": eixo_giro, "raio_topo": 0.84, "aneis": 0, "radiais": 10}))
			p.append(_p(Vector3(0.061, 0.001, 0.061), junta + dir * 0.1635, luz,
				{"forma": "lente", "giro": eixo_giro, "emissivo": true}))
		else:
			p.append(_p(Vector3(0.035, 0.03, 0.035), Vector3(x, teto - 0.05, 0), preto, {"var": true}))
			p.append(_p(Vector3(0.012, 0.08, 0.012), Vector3(x, teto - 0.1, 0), preto, {"var": true, "forma": "cilindro"}))
			p.append(_p(Vector3(0.075, 0.17, 0.075), corpo, preto,
				{"var": true, "tom": Color("#D3CDD6"), "forma": "cilindro", "giro": eixo_giro, "raio_topo": 0.89, "aneis": 0, "radiais": 10}))
			p.append(_p(Vector3(0.06, 0.006, 0.06), junta + dir * 0.166, luz, {"forma": "cilindro", "giro": eixo_giro, "emissivo": true}))
		luzes.append({"pos": junta + dir * 0.18, "tipo": "spot", "alcance": 5.5, "energia": 2.4, "angulo": 26.0,
			"cor": Color("#FFE2B8"), "dir": dir})
	return {"partes": p, "luzes": luzes}


## Split de parede, 0,9 m de largura, preso a 2,2 m do chão. Ponha no mesmo lugar da parede:
## as costas (-Z) já ficam encostadas na face da parede (20 cm de espessura).
static func _partes_ar_condicionado() -> Array:
	var branco := Color("#F2F2EF")
	var frente := Color("#FAFAF8")
	var cinza := Color("#C9CCCF")
	var escuro := Color("#2E3135")
	var p: Array = []
	var y := 2.36
	var z := 0.21
	# corpo e tampa da frente
	p.append(_p(Vector3(0.9, 0.28, 0.2), Vector3(0, y, z - 0.01), branco))
	p.append(_p(Vector3(0.88, 0.2, 0.02), Vector3(0, y + 0.03, z + 0.1), frente))
	# parte de baixo arredondada (cilindro deitado) com a saída de ar escura
	p.append(_p(Vector3(0.12, 0.9, 0.12), Vector3(0, y - 0.1, z + 0.04), branco, {"forma": "cilindro", "giro": Vector3(0, 0, 90)}))
	p.append(_p(Vector3(0.74, 0.035, 0.1), Vector3(0, y - 0.15, z + 0.03), escuro))
	# aleta que direciona o ar, um pouco aberta
	p.append(_p(Vector3(0.74, 0.008, 0.07), Vector3(0, y - 0.165, z + 0.085), cinza, {"giro": Vector3(25, 0, 0)}))
	# grade de entrada de ar em cima
	for k in 6:
		p.append(_p(Vector3(0.8, 0.006, 0.012), Vector3(0, y + 0.142, z - 0.07 + k * 0.03), cinza))
	# visor com temperatura e luz de ligado
	p.append(_p(Vector3(0.1, 0.035, 0.004), Vector3(0.3, y - 0.04, z + 0.112), escuro))
	p.append(_p(Vector3(0.045, 0.018, 0.002), Vector3(0.29, y - 0.04, z + 0.115), Color("#7FD8F0"), {"emissivo": true}))
	p.append(_p(Vector3(0.012, 0.012, 0.002), Vector3(0.335, y - 0.04, z + 0.115), Color("#7CE08A"), {"emissivo": true}))
	# cano e canaleta descendo pela parede do lado direito
	p.append(_p(Vector3(0.06, 0.04, 0.05), Vector3(0.42, y - 0.17, 0.13), branco))
	return p


## Bancada de banheiro 1,2 × 0,5 m: armário de 2 portas, tampo de pedra preta grosso com a cuba
## cavada nele, torneira preta de parede e uma bandejinha espelhada com difusor e sabonete.
## Porta paga: porta dupla de segurança (batente de aço, 2 folhas com almofadas, visor de vidro
## aramado, barra antipânico, chapa de chute e placa da zona), igual dos dois lados. A placa lisa
## de antes lia como um bloco de massinha, ainda mais esticada a 4 m (sx 2) nas portas grandes.
## Fica dentro de ±10 cm em z: a porta mora na linha da parede (divisa de lote x = 64 do térreo).
static func _partes_porta_paga(lilas: Color, amarelo: Color) -> Array:
	var folha := lilas.darkened(0.12)
	var almofada := lilas.lightened(0.1)
	var aco := Color("#4B4459")
	var aco_claro := Color("#9CA0AA")
	var vidro := Color("#33405F")
	var arame := Color("#5E6C8C")
	var zebra := Color("#E8B83A")
	var p: Array = []
	# folha de 12 cm; com os detalhes a porta fica dentro de ±10 cm (cabe na linha da parede)
	p.append(_p(Vector3(2, 3, 0.12), Vector3(0, 1.5, 0), folha))
	for lado in [1.0, -1.0]:
		var z: float = 0.06 * lado
		var e: float = 0.006 * lado
		# batente (moldura de aço em volta) e fresta do meio
		p.append(_p(Vector3(0.1, 3.0, 0.02), Vector3(-0.95, 1.5, z + e * 1.6), aco, {"detalhe": true}))
		p.append(_p(Vector3(0.1, 3.0, 0.02), Vector3(0.95, 1.5, z + e * 1.6), aco, {"detalhe": true}))
		p.append(_p(Vector3(2.0, 0.12, 0.02), Vector3(0, 2.94, z + e * 1.6), aco, {"detalhe": true}))
		p.append(_p(Vector3(0.035, 2.82, 0.014), Vector3(0, 1.44, z + e), aco, {"detalhe": true}))
		for x in [-0.46, 0.46]:
			# almofadas (de baixo e de cima) e visor de vidro aramado com moldura
			p.append(_p(Vector3(0.66, 0.82, 0.012), Vector3(x, 0.78, z + e), almofada, {"detalhe": true}))
			p.append(_p(Vector3(0.66, 0.5, 0.012), Vector3(x, 2.48, z + e), almofada, {"detalhe": true}))
			p.append(_p(Vector3(0.4, 0.62, 0.012), Vector3(x, 1.8, z + e), aco, {"detalhe": true}))
			p.append(_p(Vector3(0.32, 0.54, 0.012), Vector3(x, 1.8, z + e * 1.5), vidro, {"detalhe": true}))
			p.append(_p(Vector3(0.32, 0.012, 0.01), Vector3(x, 1.8, z + e * 2.2), arame, {"detalhe": true}))
			p.append(_p(Vector3(0.012, 0.54, 0.01), Vector3(x, 1.8, z + e * 2.2), arame, {"detalhe": true}))
			# barra antipânico com os dois suportes
			p.append(_p(Vector3(0.7, 0.055, 0.024), Vector3(x, 1.08, z + e * 4.2), aco_claro, {"detalhe": true}))
			for sp in [-0.32, 0.32]:
				p.append(_p(Vector3(0.06, 0.12, 0.036), Vector3(x + sp, 1.08, z + e * 3.0), aco, {"detalhe": true}))
			# chapa de chute escovada com faixa zebrada
			p.append(_p(Vector3(0.82, 0.24, 0.012), Vector3(x, 0.16, z + e), aco_claro, {"detalhe": true, "tex": "escovado"}))
			p.append(_p(Vector3(0.82, 0.04, 0.012), Vector3(x, 0.3, z + e * 1.5), zebra, {"detalhe": true}))
		# placa da zona no meio, em cima
		p.append(_p(Vector3(0.5, 0.2, 0.012), Vector3(0, 2.62, z + e * 2.0), amarelo, {"detalhe": true}))
	return p


static func _partes_bancada_banheiro(armario: Color) -> Array:
	var pedra := Color("#1C1D20")
	var fundo_cuba := Color("#141517")
	var fresta := Color("#16171A")
	var torneira := Color("#1E1F22")
	var mov := {"var": true, "tex": "laminado"}
	var pd := {"tex": "pedra", "tex_escala": 2.0}
	var p: Array = []
	# armário (rodapé recuado, corpo, 2 portas com frestinha no meio)
	p.append(_p(Vector3(1.16, 0.74, 0.46), Vector3(0, 0.45, -0.02), armario, mov))
	p.append(_p(Vector3(1.1, 0.08, 0.4), Vector3(0, 0.04, -0.04), fresta))
	p.append(_p(Vector3(0.574, 0.7, 0.02), Vector3(-0.29, 0.45, 0.22), armario, mov))
	p.append(_p(Vector3(0.574, 0.7, 0.02), Vector3(0.29, 0.45, 0.22), armario, mov))
	p.append(_p(Vector3(0.012, 0.7, 0.01), Vector3(0, 0.45, 0.213), fresta))
	# tampo de pedra com a cuba cavada (4 bordas em volta do buraco e o fundo inclinado)
	var y0 := 0.82
	var alt := 0.12
	var yc := y0 + alt * 0.5
	var cw := 0.62
	var cd := 0.3
	var cz := 0.02
	p.append(_p(Vector3(1.2, alt, 0.25 - cd * 0.5 + cz), Vector3(0, yc, (-0.25 + cz - cd * 0.5) * 0.5), pedra, pd))
	p.append(_p(Vector3(1.2, alt, 0.25 - cd * 0.5 - cz), Vector3(0, yc, (0.25 + cz + cd * 0.5) * 0.5), pedra, pd))
	p.append(_p(Vector3((1.2 - cw) * 0.5, alt, cd), Vector3(-(cw * 0.5 + (1.2 - cw) * 0.25), yc, cz), pedra, pd))
	p.append(_p(Vector3((1.2 - cw) * 0.5, alt, cd), Vector3(cw * 0.5 + (1.2 - cw) * 0.25, yc, cz), pedra, pd))
	p.append(_p(Vector3(cw, 0.03, cd), Vector3(0, y0 + 0.015, cz), fundo_cuba, {"giro": Vector3(-4, 0, 0)}))
	p.append(_p(Vector3(0.05, 0.004, 0.05), Vector3(0, y0 + 0.035, cz - 0.1), Color("#3A3C40"), {"forma": "cilindro"}))
	# torneira de parede (sai do fundo, por cima da cuba)
	var yt := y0 + alt + 0.2
	p.append(_p(Vector3(0.07, 0.004, 0.07), Vector3(0, yt, -0.248), torneira, {"forma": "cilindro", "giro": Vector3(90, 0, 0)}))
	p.append(_p(Vector3(0.024, 0.17, 0.024), Vector3(0, yt, -0.165), torneira, {"forma": "cilindro", "giro": Vector3(90, 0, 0)}))
	p.append(_p(Vector3(0.05, 0.004, 0.05), Vector3(0.14, yt, -0.248), torneira, {"forma": "cilindro", "giro": Vector3(90, 0, 0)}))
	p.append(_p(Vector3(0.016, 0.07, 0.016), Vector3(0.14, yt, -0.215), torneira, {"forma": "cilindro", "giro": Vector3(90, 0, 0)}))
	# bandeja espelhada com difusor de varetas e frasco de sabonete
	var yb := y0 + alt
	p.append(_p(Vector3(0.24, 0.012, 0.13), Vector3(0.43, yb + 0.006, -0.12), Color("#C9CED6"), {"tex": "escovado"}))
	p.append(_p(Vector3(0.06, 0.1, 0.06), Vector3(0.38, yb + 0.062, -0.12), Color("#2A2422"), {"forma": "cilindro"}))
	for i in 3:
		p.append(_p(Vector3(0.004, 0.2, 0.004), Vector3(0.375 + i * 0.006, yb + 0.2, -0.12 + (i - 1) * 0.008), Color("#3B2C22"),
			{"giro": Vector3((i - 1) * 9, 0, (i - 1) * 7)}))
	p.append(_p(Vector3(0.06, 0.13, 0.06), Vector3(0.47, yb + 0.077, -0.12), Color("#E9E4DC"), {"forma": "cilindro"}))
	p.append(_p(Vector3(0.02, 0.04, 0.02), Vector3(0.47, yb + 0.162, -0.12), Color("#1E1F22"), {"forma": "cilindro"}))
	return p


## Vaso branco com caixa acoplada e assento quadradinho (0,38 × 0,66 m). Fundo encosta na parede.
static func _partes_vaso() -> Array:
	var louca := Color("#F3F3F0")
	var sombra := Color("#DCDCD8")
	var p: Array = []
	p.append(_p(Vector3(0.24, 0.3, 0.36), Vector3(0, 0.15, -0.04), louca))
	p.append(_p(Vector3(0.36, 0.12, 0.48), Vector3(0, 0.33, 0.06), louca, {"forma": "cilindro"}))
	p.append(_p(Vector3(0.3, 0.02, 0.4), Vector3(0, 0.39, 0.07), Color("#9FB3BC"), {"forma": "cilindro"}))
	# assento e tampa fechada (quase quadrados, cantos da frente arredondados)
	p.append(_p(Vector3(0.37, 0.025, 0.44), Vector3(0, 0.405, 0.08), sombra, {"forma": "planta", "raio": 0.08}))
	p.append(_p(Vector3(0.36, 0.025, 0.43), Vector3(0, 0.43, 0.08), louca, {"forma": "planta", "raio": 0.08}))
	# caixa acoplada
	p.append(_p(Vector3(0.36, 0.36, 0.17), Vector3(0, 0.56, -0.245), louca))
	p.append(_p(Vector3(0.38, 0.03, 0.19), Vector3(0, 0.755, -0.245), louca))
	p.append(_p(Vector3(0.05, 0.008, 0.05), Vector3(0, 0.774, -0.245), Color("#C4C8CE"), {"forma": "cilindro", "tex": "escovado"}))
	return p


## Porta-papel preto de parede com o rolo (fundo encostado na parede).
static func _partes_porta_papel() -> Array:
	var preto := Color("#1E1F22")
	var y := 0.7
	var p: Array = []
	p.append(_p(Vector3(0.06, 0.06, 0.012), Vector3(-0.07, y, -0.004), preto))
	p.append(_p(Vector3(0.016, 0.016, 0.07), Vector3(-0.07, y, 0.035), preto))
	p.append(_p(Vector3(0.14, 0.014, 0.014), Vector3(0.0, y, 0.068), preto))
	p.append(_p(Vector3(0.11, 0.1, 0.11), Vector3(0.0, y - 0.035, 0.06), Color("#F5F4EF"), {"forma": "cilindro", "giro": Vector3(0, 0, 90)}))
	p.append(_p(Vector3(0.045, 0.102, 0.045), Vector3(0.0, y - 0.035, 0.06), Color("#C9B9A0"), {"forma": "cilindro", "giro": Vector3(0, 0, 90)}))
	return p


## Armário alto de 3 colunas × 6 linhas (1,5 × 2,6 × 0,42 m): nichos abertos em cima e embaixo,
## duas linhas de portas com fechadurinha no meio.
static func _partes_armario_nichos(cor: Color) -> Array:
	var mov := {"var": true, "tex": "laminado"}
	var fundo := Color("#2A2C30")
	var metal := Color("#B8BDC4")
	var larg := 1.5
	var prof := 0.42
	var e := 0.025
	var base := 0.08
	var lin := 0.42
	var linhas := 6
	var topo := base + lin * linhas
	var p: Array = []
	p.append(_p(Vector3(larg - 0.04, base, prof - 0.04), Vector3(0, base * 0.5, -0.02), fundo))
	p.append(_p(Vector3(larg, topo - base, 0.012), Vector3(0, (topo + base) * 0.5, -prof * 0.5 + 0.006), fundo))
	for lado in [-1, 1]:
		p.append(_p(Vector3(e, topo, prof), Vector3(lado * (larg - e) * 0.5, topo * 0.5, 0), cor, mov))
	var col := (larg - e) / 3.0
	for i in 2:
		var x := -larg * 0.5 + e * 0.5 + col * (i + 1)
		p.append(_p(Vector3(e, topo - base, prof - 0.01), Vector3(x, (topo + base) * 0.5, 0.005), cor, mov))
	for j in linhas + 1:
		var y := base + lin * j
		p.append(_p(Vector3(larg, e, prof), Vector3(0, minf(y, topo - e * 0.5), 0), cor, mov))
	# portas nas linhas 3 e 4 (contando de baixo, a partir de 0: 2 e 3)
	for j in [2, 3]:
		var yc: float = base + lin * (j + 0.5)
		for c in 3:
			var xc := -larg * 0.5 + e * 0.5 + col * (c + 0.5)
			p.append(_p(Vector3(col - e - 0.006, lin - e - 0.006, 0.02), Vector3(xc, yc, prof * 0.5 + 0.01), cor, mov))
			p.append(_p(Vector3(0.018, 0.006, 0.018), Vector3(xc + col * 0.32, yc + lin * 0.32, prof * 0.5 + 0.02), metal,
				{"forma": "cilindro", "giro": Vector3(90, 0, 0), "tex": "escovado"}))
	return p


## Balcão 2,2 × 0,92 × 0,62 m: frigobar preto (ou porta de armário) à esquerda, 3 gavetas no meio, porta à direita
## e a ponta direita arredondada. A frente da peça é +Z.
static func _partes_balcao(com_frigobar: bool) -> Array:
	var bege := Color("#C6BCAC")
	var tampo := Color("#E9E3DA")
	var rodape := Color("#5F5A54")
	var fresta := Color("#6B645C")
	var preto := Color("#1F2023")
	var preto_brilho := Color("#34363B")
	var metal := Color("#C4C8CE")
	var lam := {"var": true, "tex": "laminado"}
	var met := {"tex": "escovado"}
	var p: Array = []
	# corpo, rodapé recuado e tampo de pedra que sobra um pouco
	p.append(_p(Vector3(2.2, 0.8, 0.6), Vector3(0, 0.48, 0), bege, {"forma": "planta", "raio": 0.32, "var": true, "tex": "laminado"}))
	p.append(_p(Vector3(2.12, 0.08, 0.54), Vector3(-0.02, 0.04, -0.02), rodape, {"forma": "planta", "raio": 0.28}))
	p.append(_p(Vector3(2.26, 0.04, 0.66), Vector3(0, 0.9, 0), tampo, {"forma": "planta", "raio": 0.35, "tex": "pedra"}))
	# frestas escuras atrás das frentes (aparecem entre gavetas e portas)
	p.append(_p(Vector3(1.82, 0.74, 0.01), Vector3(-0.16, 0.48, 0.302), fresta))
	if com_frigobar:
		# frigobar
		p.append(_p(Vector3(0.56, 0.72, 0.03), Vector3(-0.78, 0.48, 0.315), preto))
		p.append(_p(Vector3(0.5, 0.06, 0.005), Vector3(-0.78, 0.17, 0.333), preto_brilho))
		p.append(_p(Vector3(0.025, 0.3, 0.03), Vector3(-0.54, 0.62, 0.345), metal, met))
		p.append(_p(Vector3(0.06, 0.02, 0.005), Vector3(-0.97, 0.79, 0.333), Color("#7FD1E8"), {"emissivo": true}))
	else:
		# porta de armário no lugar do frigobar (puxador perto do meio)
		p.append(_p(Vector3(0.56, 0.72, 0.025), Vector3(-0.78, 0.48, 0.3125), bege, lam))
		p.append(_p(Vector3(0.02, 0.26, 0.025), Vector3(-0.54, 0.6, 0.338), metal, met))
	# 3 gavetas
	for i in 3:
		var y := 0.235 + i * 0.245
		p.append(_p(Vector3(0.6, 0.23, 0.025), Vector3(-0.16, y, 0.3125), bege, lam))
		p.append(_p(Vector3(0.22, 0.02, 0.025), Vector3(-0.16, y + 0.07, 0.338), metal, met))
	# porta da direita
	p.append(_p(Vector3(0.56, 0.72, 0.025), Vector3(0.46, 0.48, 0.3125), bege, lam))
	p.append(_p(Vector3(0.02, 0.26, 0.025), Vector3(0.22, 0.6, 0.338), metal, met))
	return p


static func _cores_rack() -> Array:
	return [
		{"nome": "Preto", "cor": Color("#2B2D31")},
		{"nome": "Grafite", "cor": Color("#4A4E55")},
		{"nome": "Branco gelo", "cor": Color("#E6E4DF")},
	]


## Rack 19" de servidores (como a foto): armação com 4 colunas, fundo perfurado, gavetas de
## servidor com grade, fechadura e luzinha pastel, porta de vidro com moldura, rodinhas e pés.
## aberto = porta girada para a direita e uma gaveta puxada para fora nos trilhos.
## Frente = +Z. Só as partes da armação trocam de cor (variante).
static func _partes_rack(aberto: bool) -> Array:
	var armacao := Color("#2B2D31")
	var fundo := Color("#3A3D42")
	var corpo := Color("#2E3035")
	var frente := Color("#383B41")
	var grade := Color("#5B6068")
	var trava := Color("#767C86")
	var metal := Color("#C4C8CE")
	var roda := Color("#8E949C")
	var vidro := Color(0.7, 0.85, 0.95, 0.2)
	var leds: Array = [Color("#A8E6C3"), Color("#9CC9F2"), Color("#F2B8D2"), Color("#F7E7A1")]
	var arm := {"var": true}
	var p: Array = []
	# base, tampo (sobra um pouco, fica mais "fofo") e as 4 colunas
	p.append(_p(Vector3(0.64, 0.08, 0.92), Vector3(0, 0.12, 0), armacao, arm))
	p.append(_p(Vector3(0.68, 0.06, 0.96), Vector3(0, 1.97, 0), armacao, arm))
	for x in [-0.295, 0.295]:
		for z in [-0.435, 0.435]:
			p.append(_p(Vector3(0.05, 1.78, 0.05), Vector3(x, 1.05, z), armacao, arm))
		# travessas dos lados (o lado é aberto, dá pra ver as gavetas)
		for y in [0.62, 1.48]:
			p.append(_p(Vector3(0.035, 0.04, 0.82), Vector3(x, y, 0), armacao, arm))
		# trilho de parafusar da frente (19")
		p.append(_p(Vector3(0.035, 1.78, 0.03), Vector3(signf(x) * 0.258, 1.05, 0.36), armacao, arm))
	# fundo perfurado (furinhos de verdade, sem transparência)
	p.append(_p(Vector3(0.54, 1.76, 0.02), Vector3(0, 1.05, -0.43), fundo, {"tex": "perfurado", "tex_escala": 3.0, "recorte": true}))
	# gavetas de servidor, de baixo para cima (altura em metros; 0 = espaço vazio)
	var alturas: Array = [0.09, 0.09, 0.13, 0.13, 0.18, 0.18, 0.0, 0.18, 0.0, 0.18]
	var puxada := 7  # a gaveta que sai no rack aberto
	var y0 := 0.18
	for i in alturas.size():
		var h: float = alturas[i]
		if h <= 0.0:
			y0 += 0.08
			continue
		var dz := 0.3 if (aberto and i == puxada) else 0.0
		var yc := y0 + h * 0.5
		p.append(_p(Vector3(0.48, h - 0.006, 0.72), Vector3(0, yc, 0.03 + dz), corpo))
		p.append(_p(Vector3(0.54, h - 0.008, 0.02), Vector3(0, yc, 0.4 + dz), frente))
		for gx in [-0.13, 0.13]:
			p.append(_p(Vector3(0.18, h * 0.62, 0.006), Vector3(gx, yc, 0.413 + dz), grade, {"tex": "perfurado", "tex_escala": 4.0, "recorte": true}))
		p.append(_p(Vector3(0.05, h * 0.78, 0.008), Vector3(0, yc, 0.414 + dz), trava))
		p.append(_p(Vector3(0.022, 0.012, 0.022), Vector3(0, yc, 0.424 + dz), metal, {"forma": "cilindro", "giro": Vector3(90, 0, 0)}))
		p.append(_p(Vector3(0.036, 0.016, 0.006), Vector3(0, y0 + 0.018, 0.42 + dz), leds[i % leds.size()], {"emissivo": true}))
		if h >= 0.13:
			for hx in [-0.25, 0.25]:
				p.append(_p(Vector3(0.018, h * 0.6, 0.03), Vector3(hx, yc, 0.425 + dz), metal, {"tex": "escovado"}))
		if dz > 0.0:
			# trilhos aparecendo embaixo da gaveta puxada
			for rx in [-0.235, 0.235]:
				p.append(_p(Vector3(0.015, 0.025, 0.5), Vector3(rx, y0 + 0.02, 0.38), metal, {"tex": "escovado"}))
		y0 += h + 0.004
	# porta de vidro com moldura (dobradiça na direita; no aberto gira ~100° para fora)
	var giro := 100.0 if aberto else 0.0
	var dobradica := Vector3(0.31, 0, 0.475)
	var porta: Array = [
		# [tamanho, centro no espaço da porta (x vai da dobradiça para a esquerda), cor, extra]
		[Vector3(0.06, 1.76, 0.03), Vector3(-0.03, 1.05, 0), armacao, arm],
		[Vector3(0.06, 1.76, 0.03), Vector3(-0.59, 1.05, 0), armacao, arm],
		[Vector3(0.5, 0.07, 0.03), Vector3(-0.31, 1.895, 0), armacao, arm],
		[Vector3(0.5, 0.07, 0.03), Vector3(-0.31, 0.205, 0), armacao, arm],
		[Vector3(0.52, 1.64, 0.01), Vector3(-0.31, 1.05, 0), vidro, {}],
		[Vector3(0.035, 0.16, 0.03), Vector3(-0.585, 1.1, 0.025), metal, {"tex": "escovado"}],
		[Vector3(0.02, 0.025, 0.012), Vector3(-0.585, 1.06, 0.045), leds[0], {"emissivo": true}],
		[Vector3(0.025, 0.08, 0.04), Vector3(0.005, 1.6, -0.005), metal, {}],
		[Vector3(0.025, 0.08, 0.04), Vector3(0.005, 0.5, -0.005), metal, {}],
	]
	var r := deg_to_rad(giro)
	for d in porta:
		var l: Vector3 = d[1]
		var pos := dobradica + Vector3(l.x * cos(r) + l.z * sin(r), l.y, -l.x * sin(r) + l.z * cos(r))
		var extra: Dictionary = (d[3] as Dictionary).duplicate()
		if giro != 0.0:
			extra["giro"] = Vector3(0, giro, 0)
		p.append(_p(d[0], pos, d[2], extra))
	# rodinhas (meio escondidas) e pés niveladores nos cantos
	for x in [-0.22, 0.22]:
		for z in [-0.32, 0.32]:
			p.append(_p(Vector3(0.05, 0.03, 0.05), Vector3(x, 0.065, z), armacao, arm))
			p.append(_p(Vector3(0.07, 0.035, 0.07), Vector3(x, 0.035, z), roda, {"forma": "cilindro", "giro": Vector3(0, 0, 90)}))
	for x in [-0.29, 0.29]:
		for z in [-0.43, 0.43]:
			p.append(_p(Vector3(0.02, 0.07, 0.02), Vector3(x, 0.045, z), metal, {"forma": "cilindro"}))
			p.append(_p(Vector3(0.055, 0.015, 0.055), Vector3(x, 0.0075, z), armacao, {"forma": "cilindro"}))
	return p


## Caixa envolvente (no espaço local da peça, sem rotação), já com a escala da peça.
static func aabb(id: String, escala: Vector3 = Vector3.ONE) -> AABB:
	var b := _aabb_base(id)
	return AABB(b.position * escala, b.size * escala)


## A cor "principal" da peça (a que a cor personalizada substitui).
static func cor_principal(id: String, variante: int = 0) -> Color:
	var def: Dictionary = pecas()[id]
	if def.has("variantes"):
		var lista: Array = def["variantes"]
		return lista[clampi(variante, 0, lista.size() - 1)]["cor"]
	return def["partes"][0]["cor"]


static func _aabb_base(id: String, com_detalhes: bool = false) -> AABB:
	var menor := Vector3(INF, INF, INF)
	var maior := Vector3(-INF, -INF, -INF)
	for parte in pecas()[id]["partes"]:
		if parte.get("detalhe", false) and not com_detalhes:
			continue
		var t: Vector3 = parte["tam"]
		var c: Vector3 = parte["pos"]
		menor = menor.min(c - t * 0.5)
		maior = maior.max(c + t * 0.5)
	if menor.x == INF and not com_detalhes:
		return _aabb_base(id, true)  # peça só de detalhes (céu, anel do chão): usa elas mesmas
	return AABB(menor, maior - menor)


static func material(cor: Color, emissivo: bool = false) -> Material:
	var chave := "%s_%s" % [cor.to_html(true), emissivo]
	if _materiais.has(chave):
		return _materiais[chave]
	if luz_assada:
		var defs: Array[String] = []
		if emissivo:
			defs.append("EMISSIVO")
		if cor.a < 1.0:
			defs.append("ALPHA")
		_materiais[chave] = material_assado(defs, cor)
		return _materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 1.0
	m.shading_mode = _sombreamento()
	if cor.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissivo:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = 0.8
	_materiais[chave] = m
	return m


static func _sombreamento() -> BaseMaterial3D.ShadingMode:
	return BaseMaterial3D.SHADING_MODE_PER_PIXEL if por_pixel else BaseMaterial3D.SHADING_MODE_PER_VERTEX


## Troca a qualidade da luz de todos os materiais já criados (na hora, sem recriar o mapa).
static func definir_por_pixel(v: bool) -> void:
	por_pixel = v
	for m in _materiais.values():
		if m is StandardMaterial3D and (m as StandardMaterial3D).shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
			(m as StandardMaterial3D).shading_mode = _sombreamento()


## A peça tem partes "principais" (as que trocam de cor) que podem receber textura.
static func aceita_textura(id: String) -> bool:
	if not pecas().has(id):
		return false
	for parte in pecas()[id]["partes"]:
		if parte.get("var", false):
			return true
	return false


## Nomes (sem extensão) das imagens de uma pasta, em ordem alfabética.
static func listar_imagens(pasta: String) -> Array[String]:
	var nomes: Array[String] = []
	for arquivo in DirAccess.get_files_at(pasta):
		var n := arquivo.trim_suffix(".import").trim_suffix(".remap")
		if n.get_extension().to_lower() in EXTENSOES_IMAGEM and not nomes.has(n.get_basename()):
			nomes.append(n.get_basename())
	nomes.sort()
	return nomes


static func imagem(pasta: String, nome: String) -> Texture2D:
	var chave := pasta + "/" + nome
	if _imagens.has(chave):
		return _imagens[chave]
	var tex: Texture2D = null
	for ext in EXTENSOES_IMAGEM:
		var caminho := "%s/%s.%s" % [pasta, nome, ext]
		if ResourceLoader.exists(caminho):
			tex = load(caminho)
			break
		if FileAccess.file_exists(caminho):
			# imagem nova que o Godot ainda não importou: lê direto do arquivo
			var img := Image.load_from_file(ProjectSettings.globalize_path(caminho))
			if img:
				img.generate_mipmaps()
				tex = ImageTexture.create_from_image(img)
			break
	_imagens[chave] = tex
	return tex


## Com mipmap mesmo quando a importação veio sem (de longe o desenho não pode chuviscar).
## Guarda o resultado: quem pede a mesma textura divide a mesma (e o mesmo lote).
static func com_mipmap(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var chave := "mip_%d" % tex.get_instance_id()
	if _imagens.has(chave):
		return _imagens[chave]
	var pronta := tex
	var img := tex.get_image()
	if img != null and not img.has_mipmaps():
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
		pronta = ImageTexture.create_from_image(img)
	_imagens[chave] = pronta
	return pronta


## Material com textura que se repete a cada 2 m no mundo (não estica quando a parede cresce).
static func material_textura(nome: String, tinta: Color = Color.WHITE) -> Material:
	var chave := "tex_%s_%s" % [nome, tinta.to_html(true)]
	if _materiais.has(chave):
		return _materiais[chave]
	var tex := imagem(PASTA_TEXTURAS, nome)
	if tex == null:
		return material(tinta)
	if luz_assada:
		var defs: Array[String] = ["TEX_MUNDO"]
		if nome.begins_with("ps1_"):
			defs.append("NEAREST")
		if tinta.a < 1.0:
			defs.append("ALPHA")
		_materiais[chave] = material_assado(defs, tinta, tex, 0.5)
		return _materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = tinta
	m.roughness = 1.0
	m.shading_mode = _sombreamento()
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.5, 0.5, 0.5)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS if nome.begins_with("ps1_") else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_materiais[chave] = m
	return m


## Material com uma textura fixa de peça (repete a cada 1 m, preso à peça).
## escala: quantas vezes a imagem se repete por metro. recorte: partes transparentes da imagem viram buraco.
static func material_peca(nome: String, cor: Color, escala: float = 1.0, recorte: bool = false) -> Material:
	var chave := "peca_%s_%s_%s_%s" % [nome, cor.to_html(true), escala, recorte]
	if _materiais.has(chave):
		return _materiais[chave]
	var tex := imagem(PASTA_TEXTURAS_PECAS, nome)
	if tex == null:
		return material(cor)
	if luz_assada:
		var defs: Array[String] = ["TEX_OBJ"]
		if nome.begins_with("ps1_"):
			defs.append("NEAREST")
		if recorte:
			defs.append("RECORTE")
		elif cor.a < 1.0:
			defs.append("ALPHA")
		var tinta := Color(minf(cor.r * 1.06, 1.0), minf(cor.g * 1.06, 1.0), minf(cor.b * 1.06, 1.0), cor.a)
		_materiais[chave] = material_assado(defs, tinta, tex, escala)
		return _materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	# as texturas são cinza claro (~226): clareia a cor para o tom final bater com a cor escolhida
	m.albedo_color = Color(minf(cor.r * 1.06, 1.0), minf(cor.g * 1.06, 1.0), minf(cor.b * 1.06, 1.0), cor.a)
	m.roughness = 1.0
	m.shading_mode = _sombreamento()
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(escala, escala, escala)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS if nome.begins_with("ps1_") else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if recorte:
		# furo de verdade, sem custo de transparência (bom para placa de vídeo fraca)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		# sem CULL_DISABLED: as faces de dentro não são desenhadas (menos trabalho para a placa)
	_materiais[chave] = m
	return m


## Material de peça com UV próprio num atlas (ModelosPlantas). Dois lados: folha não tem avesso.
## recorte: as partes transparentes do atlas viram buraco (folha de coqueiro, tinta no chão).
static func material_atlas(nome: String, cor: Color, recorte: bool = false) -> Material:
	var chave := "atlas_%s_%s_%s" % [nome, cor.to_html(true), recorte]
	if _materiais.has(chave):
		return _materiais[chave]
	var tex := com_mipmap(imagem(PASTA_TEXTURAS_PECAS, nome))
	if tex == null:
		return material(cor)
	if luz_assada:
		var defs: Array[String] = ["TEX_UV", "DOIS_LADOS"]
		if nome == "plantas" and cor == Color.WHITE:
			defs.append("PLANTA")  # só as folhas (o vaso tem cor própria e não balança)
		if recorte:
			defs.append("RECORTE")
		_materiais[chave] = material_assado(defs, cor, tex)
		return _materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = cor
	m.roughness = 1.0
	m.shading_mode = _sombreamento()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if recorte:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_materiais[chave] = m
	return m


## Vão na parede (com ou sem porta). A parede vira 3 caixas (esquerda, direita e em cima do vão),
## no tamanho real (não estica com a escala), e a colisão também: dá para passar pelo buraco.
## tipo: "vao" (só o buraco), "porta" (porta branca entreaberta) ou "vidro" (porta de vidro entreaberta).
## Janelas ("janela", "janela_aluminio", "janela_grade"): vão suspenso fechado por vidro (não deixa passar).
const TIPOS_ABERTURA: Array[String] = ["", "vao", "porta", "vidro", "janela", "janela_aluminio", "janela_grade"]
const NOMES_ABERTURA: Array[String] = ["Nenhum (parede inteira)", "Vão (só o buraco)", "Porta branca", "Porta de vidro",
	"Janela de madeira", "Janela de alumínio", "Janela de madeira com grade"]


static func abrir_vao(no: Node3D, escala: Vector3, tipo: String, largura: float, altura: float, desl: float, com_colisao: bool, do_chao: float = 0.0) -> void:
	var W := 2.0 * escala.x
	var H := 3.0 * escala.y
	var D := 0.2 * escala.z
	var w := clampf(largura, 0.3, W - 0.1)
	var h := clampf(altura, 0.3, H - 0.05)
	var y0 := clampf(do_chao, 0.0, H - h - 0.05)  # vão suspenso: parede embaixo também
	var y1 := y0 + h
	var cx := clampf(desl, -W / 2.0 + w / 2.0 + 0.05, W / 2.0 - w / 2.0 - 0.05)
	var mat: Material = null
	for filho in no.get_children():
		if filho is MeshInstance3D and mat == null:
			mat = (filho as MeshInstance3D).material_override
			no.remove_child(filho)
			filho.free()
		elif filho is StaticBody3D:
			no.remove_child(filho)
			filho.free()
	var corpo: StaticBody3D = null
	if com_colisao:
		corpo = StaticBody3D.new()
		no.add_child(corpo)
	var x0 := cx - w / 2.0
	var x1 := cx + w / 2.0
	var blocos := [
		[Vector3(x0 + W / 2.0, H, D), Vector3((-W / 2.0 + x0) / 2.0, H / 2.0, 0)],
		[Vector3(W / 2.0 - x1, H, D), Vector3((x1 + W / 2.0) / 2.0, H / 2.0, 0)],
		[Vector3(w, H - y1, D), Vector3(cx, (y1 + H) / 2.0, 0)],
		[Vector3(w, y0, D), Vector3(cx, y0 / 2.0, 0)],
	]
	for b in blocos:
		var tam: Vector3 = b[0]
		if tam.x < 0.005 or tam.y < 0.005:
			continue
		var mi := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = tam
		subdividir(m)
		mi.mesh = m
		mi.position = b[1]
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.add_child(mi)
		if corpo:
			var forma := CollisionShape3D.new()
			var caixa := BoxShape3D.new()
			caixa.size = tam
			forma.shape = caixa
			forma.position = b[1]
			corpo.add_child(forma)
	if tipo == "vao":
		return
	if tipo.begins_with("janela"):
		_janela(no, corpo, tipo, cx, y0, w, h, D)
		return
	# batente (moldura) e folha da porta entreaberta (não bloqueia a passagem)
	var cor_batente := Color("#E9E6DF") if tipo == "porta" else Color("#1E1F22")
	var batente := [
		[Vector3(0.06, h, D + 0.03), Vector3(x0 + 0.03, y0 + h / 2.0, 0)],
		[Vector3(0.06, h, D + 0.03), Vector3(x1 - 0.03, y0 + h / 2.0, 0)],
		[Vector3(w, 0.06, D + 0.03), Vector3(cx, y1 - 0.03, 0)],
	]
	if y0 > 0.01:
		batente.append([Vector3(w, 0.06, D + 0.03), Vector3(cx, y0 + 0.03, 0)])
	for b in batente:
		_caixa_simples(no, b[0], b[1], material(cor_batente))
	var dobradica := Node3D.new()
	dobradica.name = "Dobradica"  # no modo de teste vira porta de verdade (interativos.gd)
	dobradica.set_meta("folha_porta", true)
	dobradica.position = Vector3(x0 + 0.06, y0 + (0.06 if y0 > 0.01 else 0.0), -D / 2.0 + 0.02)
	dobradica.rotation_degrees.y = 70.0  # abre para o lado de -Z
	no.add_child(dobradica)
	var fw := w - 0.12
	var fh := h - (0.13 if y0 > 0.01 else 0.07)
	if tipo == "porta":
		_caixa_simples(dobradica, Vector3(fw, fh, 0.04), Vector3(fw / 2.0, fh / 2.0, 0), material(Color("#F4F2EC")))
		_caixa_simples(dobradica, Vector3(0.12, 0.03, 0.07), Vector3(fw - 0.12, minf(1.0, fh * 0.5), 0), material(Color("#8C8F96")))
	else:
		_caixa_simples(dobradica, Vector3(fw, fh, 0.02), Vector3(fw / 2.0, fh / 2.0, 0), material(Color(0.72, 0.86, 0.95, 0.35)))
		_caixa_simples(dobradica, Vector3(0.05, fh, 0.04), Vector3(0.025, fh / 2.0, 0), material(Color("#1E1F22")))
		_caixa_simples(dobradica, Vector3(0.05, fh, 0.04), Vector3(fw - 0.025, fh / 2.0, 0), material(Color("#1E1F22")))
		_caixa_simples(dobradica, Vector3(0.03, minf(0.5, fh * 0.5), 0.06), Vector3(fw - 0.1, minf(1.0, fh * 0.5), 0), material(Color("#C9CDD3")))


## Janela estilo PS1 dentro do vão: batente, peitoril, vidro e caixilhos (madeira, alumínio ou com grade).
static func _janela(no: Node3D, corpo: StaticBody3D, tipo: String, cx: float, y0: float, w: float, h: float, D: float) -> void:
	var aluminio := tipo == "janela_aluminio"
	var c_moldura := Color("#C3C8CE") if aluminio else Color("#8A5A3A")
	var c_caixilho := Color("#AEB4BB") if aluminio else Color("#9E6A42")
	var m_moldura := material(c_moldura)
	var m_caixilho := material(c_caixilho)
	var y1 := y0 + h
	var e := 0.06  # batente
	for b in [
		[Vector3(e, h, D + 0.02), Vector3(cx - w / 2.0 + e / 2.0, y0 + h / 2.0, 0)],
		[Vector3(e, h, D + 0.02), Vector3(cx + w / 2.0 - e / 2.0, y0 + h / 2.0, 0)],
		[Vector3(w, e, D + 0.02), Vector3(cx, y1 - e / 2.0, 0)],
		[Vector3(w, e, D + 0.02), Vector3(cx, y0 + e / 2.0, 0)],
	]:
		_caixa_simples(no, b[0], b[1], m_moldura)
	# peitoril para fora (+Z) e para dentro, um pouco mais largo que o vão
	_caixa_simples(no, Vector3(w + 0.12, 0.04, D + 0.12), Vector3(cx, y0 - 0.01, 0), material(c_moldura.lightened(0.1)))
	var iw := w - 2.0 * e
	var ih := h - 2.0 * e
	var yc := y0 + h / 2.0
	var vidro := Color(0.62, 0.8, 0.86, 0.4) if aluminio else Color(0.72, 0.86, 0.95, 0.35)
	if aluminio:
		# duas folhas de correr, uma na frente da outra
		for k in 2:
			var z := 0.02 if k == 0 else -0.02
			var x := cx - iw / 4.0 + k * iw / 2.0
			var fw := iw / 2.0 + 0.02
			_caixa_simples(no, Vector3(fw - 0.06, ih - 0.06, 0.008), Vector3(x, yc, z), material(vidro))
			for s in [-1.0, 1.0]:
				_caixa_simples(no, Vector3(0.035, ih, 0.03), Vector3(x + s * (fw / 2.0 - 0.0175), yc, z), m_caixilho)
				_caixa_simples(no, Vector3(fw, 0.035, 0.03), Vector3(x, yc + s * (ih / 2.0 - 0.0175), z), m_caixilho)
		_caixa_simples(no, Vector3(0.015, 0.1, 0.02), Vector3(cx - 0.05, yc, 0.045), material(Color("#3A3D42")))  # puxador
	else:
		# duas folhas de abrir, cada uma com 4 quadros (cruz de madeira)
		_caixa_simples(no, Vector3(iw, ih, 0.008), Vector3(cx, yc, 0), material(vidro))
		_caixa_simples(no, Vector3(0.06, ih, 0.05), Vector3(cx, yc, 0), m_caixilho)
		for s in [-1.0, 1.0]:
			_caixa_simples(no, Vector3(0.03, ih, 0.035), Vector3(cx + s * iw / 4.0, yc, 0), m_caixilho)
		_caixa_simples(no, Vector3(iw, 0.03, 0.035), Vector3(cx, yc, 0), m_caixilho)
		_caixa_simples(no, Vector3(0.02, 0.06, 0.03), Vector3(cx + 0.045, yc - 0.06, 0.035), material(Color("#C9B35A")))  # tranqueta
	if tipo == "janela_grade":
		var ferro := material(Color("#2E2E33"))
		var zg := D / 2.0 + 0.03
		var n := maxi(int(round(iw / 0.12)), 2)
		for k in n + 1:
			var x := cx - iw / 2.0 + k * iw / n
			_caixa_simples(no, Vector3(0.016, ih + 0.04, 0.016), Vector3(x, yc, zg), ferro)
		for s in [-1.0, 0.0, 1.0]:
			_caixa_simples(no, Vector3(iw + 0.04, 0.03, 0.01), Vector3(cx, yc + s * (ih / 2.0 - 0.02), zg + 0.012), ferro)
	if corpo:
		# janela fechada: ninguém passa (nem o jogador, nem as criaturas)
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(w, h, 0.08)
		forma.shape = caixa
		forma.position = Vector3(cx, yc, 0)
		corpo.add_child(forma)


static func _caixa_simples(pai: Node3D, tam: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = tam
	subdividir(m)
	mi.mesh = m
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)


## ---------------------------------------------------------------- luz assada (por vértice)
## Um shader só para todas as peças (variações por #define). Sem luz de verdade: a cor final é
##   albedo × luz do vértice. A luz de cada vértice (ambiente, luminárias com sombra, cantos escuros)
## é calculada uma vez em luz_assada.gd e guardada na cor do vértice, como nos jogos antigos
## (PS1, Half-Life). Por pixel só sobra 1 multiplicação: o mais barato possível.
const _SHADER_ASSADO := """
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled#MODO#;
#DEFS#
global uniform float luz_brilho;
// luz de quem não foi assado (mão e arma do jogador): a luz do lugar onde o jogador está
global uniform vec3 luz_jogador;
// telas dos monitores acesas perto da câmera (telas.gd): por linha, pos+alcance, direção+cos do
// cone, cor já com a força (alfa 1 = queda ao quadrado). Ao vivo: a luz anda com o monitor.
global uniform sampler2D luz_telas : filter_nearest;
global uniform int luz_telas_n;
global uniform vec3 telas_min;
global uniform vec3 telas_max;
// estilo HQ (Contorno): 0 = luz macia de antes; 1 = luz em 3 tons com pontinhos de meio-tom na sombra
global uniform float cel;
// último tranco no mapa (tiro, explosão): lugar e força (reacoes.gd)
global uniform vec4 abalo;
// salas distantes escurecem e perdem o foco (salas_longe.gd): 1 ponto por metro, R = antes, G = depois
global uniform sampler2D salas_mapa : filter_nearest, repeat_disable;
global uniform vec4 salas_ret;
global uniform vec3 salas_cor;
global uniform float salas_t;
varying float v_escuro;
uniform vec4 cor : source_color = vec4(1.0);
#ifdef V_NEAREST
uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_enable;
#else
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
#endif
uniform float escala = 1.0;
varying vec3 v_luz;
varying float v_canto;
varying vec3 v_mundo;
varying vec3 v_n;
varying vec3 v_local;
varying vec3 v_n_local;
#ifdef V_PALETA
varying vec3 v_cor;
#endif

void vertex() {
#ifdef V_PLANTA
	// folha viva: balança sozinha, abre caminho para quem passa perto (a câmera) e treme com tiro e
	// explosão. UV2.x = quanto este ponto mexe (0 no vaso, 1 na ponta da folha)
	{
		vec3 raiz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float fase = dot(raiz.xz, vec2(1.7, 2.3));
		vec3 anda = vec3(sin(TIME * 1.3 + fase), 0.0, cos(TIME * 1.1 + fase * 1.3)) * 0.012;
		vec2 fuga = raiz.xz - CAMERA_POSITION_WORLD.xz;
		float dc = length(fuga);
		float perto = smoothstep(1.15, 0.35, dc) * step(abs(raiz.y - CAMERA_POSITION_WORLD.y), 2.2);
		anda.xz += fuga / max(dc, 0.05) * perto * 0.3;
		anda.y -= perto * 0.09;
		vec3 da = raiz - abalo.xyz;
		float t = abalo.w * smoothstep(2.4, 0.2, length(da));
		anda += vec3(sin(TIME * 31.0 + fase * 3.0), 0.35 * sin(TIME * 37.0 + fase), cos(TIME * 27.0 + fase * 2.0)) * t * 0.09;
		VERTEX += (inverse(mat3(MODEL_MATRIX)) * anda) * UV2.x;
	}
#endif
#ifdef V_PALETA
	v_cor = vec3(floor(UV2.x) / 255.0, floor(fract(UV2.x) * 256.0 + 0.5) / 255.0, UV2.y);
#endif
	v_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	// meio metro para o lado da face: a parede entre duas salas escurece só do lado da sala escura
	vec2 e = textureLod(salas_mapa, (v_mundo.xz + v_n.xz * 0.6 - salas_ret.xy) * salas_ret.zw, 0.0).rg;
	v_escuro = mix(e.r, e.g, salas_t);
	v_local = VERTEX;
	v_n_local = NORMAL;
	// alfa 0: luz já assada (guardada pela metade, para caber o estouro até 2x);
	// alfa 1: peça nova que ainda não foi assada, fica com uma luz neutra
	v_luz = (COLOR.a < 0.5 ? COLOR.rgb * 2.0 : luz_jogador) * luz_brilho;
	// canto escuro (oclusão) guardado no alfa: 0 = nada, 0,5 = preto
	v_canto = COLOR.a < 0.5 ? 1.0 - COLOR.a * 2.0 : 1.0;
#ifndef V_EMISSIVO
	// Fora do volume de todas as telas, nenhuma amostra pode contribuir.
	bool perto = all(greaterThanEqual(v_mundo, telas_min)) && all(lessThanEqual(v_mundo, telas_max));
	int telas = perto ? luz_telas_n : 0;
	for (int i = 0; i < telas; i++) {
		vec4 a = texelFetch(luz_telas, ivec2(0, i), 0);
		vec3 dv = a.xyz - v_mundo;
		float d2 = dot(dv, dv);
		if (d2 > a.w * a.w || d2 < 1e-6) {
			continue;
		}
		vec4 b = texelFetch(luz_telas, ivec2(1, i), 0);
		vec4 c = texelFetch(luz_telas, ivec2(2, i), 0);
		vec3 l = dv * inversesqrt(d2);
		float lamb = clamp((dot(v_n, l) + 0.3) / 1.3, 0.0, 1.0);
		float q = 1.0 - d2 / (a.w * a.w);
		q = c.a > 0.5 ? q * q : q;
		float cone = clamp((-dot(l, b.xyz) - b.w + 0.1) / 0.2, 0.0, 1.0);
		// sombra barata: a tela não ilumina o que está bem abaixo dela (chão debaixo da mesa)
		// (cos menor que -1,5 = luz para todo lado: porta da geladeira, farol, luz da porta, faísca)
		float baixo = b.w < -1.5 ? 1.0 : clamp((0.85 - (a.y - v_mundo.y)) / 0.25, 0.0, 1.0);
		v_luz += c.rgb * (q * lamb * cone * baixo) * luz_brilho;
	}
#endif
}

// luz em tons (estilo HQ): a luz por vértice vira 3 degraus com a passagem curta e lisa.
// (o meio-tom de pontinhos foi tirado em 2026-12-15: à noite cobria tudo e sujava a imagem)
vec3 luz_cel(vec3 l, vec3 p, vec3 n) {
	if (cel <= 0.0) {
		return l;
	}
	float y = max(dot(l, vec3(0.3, 0.59, 0.11)), 1e-3);
	// degraus na escala de "quantas vezes mais clara" (dobro de luz = 2 degraus): funciona de dia e
	// de noite, sem achatar a noite inteira num tom só
	float e = log2(y) * 2.0;
	float fl = floor(e);
	float k = clamp(fwidth(e), 0.04, 0.5);
	float t = exp2((fl + smoothstep(0.5 - k, 0.5 + k, e - fl)) * 0.5);
	vec3 lc = l * (t / y);
	// só parte do degrau: o tom de HQ aparece, mas a poça de luz some macia
	return mix(l, lc, cel * 0.55);
}

vec4 triplanar(vec3 p, vec3 n) {
	// igual ao triplanar do StandardMaterial3D (mesma orientação das texturas)
	vec3 w = abs(n);
	w /= max(w.x + w.y + w.z, 1e-4);
	p *= vec3(1.0, -1.0, 1.0);
	float b = v_escuro * 5.0;  // fora de foco
	return texture(tex, p.xy, b) * w.z + texture(tex, p.xz, b) * w.y + texture(tex, p.zy * vec2(-1.0, 1.0), b) * w.x;
}

void fragment() {
	vec4 c = cor;
#ifdef V_PALETA
	c = vec4(v_cor, 1.0);
	// PALETA_SRGB
#endif
#ifdef V_TEX_UV
	c *= texture(tex, UV, v_escuro * 5.0);
#endif
#ifdef V_TEX_OBJ
	c *= triplanar(v_local * escala, v_n_local);
#endif
#ifdef V_TEX_MUNDO
	c *= triplanar(v_mundo * escala, v_n);
#endif
	// preto puro vira "quase preto": com luz por vértice não tem brilho especular para
	// mostrar a forma, então só as cores bem escuras ganham um piso (degraus e quinas de peça
	// preta aparecem; as cores claras quase não mudam)
	vec3 e = 1.0 - c.rgb;
	vec3 rgb = c.rgb + 0.12 * (e * e) * (e * e);
#ifndef V_EMISSIVO
	rgb *= luz_cel(v_luz, v_mundo, v_n);
	// ombro suave: branco bem iluminado chega perto de 1 devagar, sem virar uma mancha chapada
	float mx = max(rgb.r, max(rgb.g, rgb.b));
	if (mx > 0.96) {
		rgb *= (0.96 + 0.04 * (1.0 - exp((0.96 - mx) / 0.04))) / mx;
	}
	// o canto escuro vem depois do ombro: o contato aparece até no chão mais claro
	rgb *= v_canto;
#else
	// luminária acesa: um pouco acima da cor, para brilhar mais que o teto em volta
	rgb = min(rgb * 1.2, vec3(1.0));
#endif
	ALBEDO = mix(rgb, salas_cor, v_escuro);
#ifdef V_ALPHA
	ALPHA = c.a;
#ifndef V_EMISSIVO
	if (c.a < 0.5) {
		// vidro de HQ: corpo azulado que dá para ver, reflexos diagonais que escorregam quando a câmera
		// anda, borda clara e mais espelho de lado. Continua dando para ver as criaturas do outro lado.
		vec3 nv = normalize(v_n);
		bool em_pe = abs(nv.y) < 0.7;
		vec3 tg = em_pe ? normalize(vec3(-nv.z, 0.0, nv.x)) : vec3(1.0, 0.0, 0.0);
		vec2 q = vec2(dot(v_mundo, tg), em_pe ? v_mundo.y : v_mundo.z);
		float s = (q.x + q.y * 0.62 + dot(CAMERA_POSITION_WORLD, tg) * 0.4) / 2.3;
		float x = fract(s);
		float aa = max(fwidth(s), 0.0015);
		float faixa = smoothstep(0.10 - aa, 0.10 + aa, x) - smoothstep(0.25 - aa, 0.25 + aa, x);
		faixa += 0.7 * (smoothstep(0.30 - aa, 0.30 + aa, x) - smoothstep(0.345 - aa, 0.345 + aa, x));
		// some devagar para baixo: reflexo de luz que vem do teto
		faixa *= em_pe ? smoothstep(0.1, 2.4, q.y) * 0.75 + 0.25 : 1.0;
		vec2 uvf = fract(UV * vec2(3.0, 2.0));
		vec2 pb = min(uvf, 1.0 - uvf) / max(fwidth(uvf), vec2(1e-5));
		float borda = 1.0 - smoothstep(1.5, 3.5, min(pb.x, pb.y));
		float lado = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
		float espelho = lado * lado * lado;
		float claro = clamp(dot(v_luz, vec3(0.3, 0.59, 0.11)) * 1.1 + 0.18, 0.2, 1.0);
		vec3 corpo = vec3(0.40, 0.72, 0.82) * claro;
		vec3 brilho_v = vec3(0.86, 0.97, 1.0) * claro;
		float k = clamp(faixa * 0.8 + borda * 0.9 + espelho * 0.45, 0.0, 1.0);
		ALBEDO = mix(mix(corpo, brilho_v, k), salas_cor, v_escuro);
		ALPHA = clamp(0.2 + c.a * 0.25 + faixa * 0.2 + borda * 0.4 + espelho * 0.38, 0.0, 0.8);
	}
#endif
#endif
#ifdef V_RECORTE
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
#endif
}
"""
static var _shaders_assados: Dictionary = {}


## Material da luz assada. defs: TEX_UV, TEX_OBJ, TEX_MUNDO, NEAREST, ALPHA, RECORTE, EMISSIVO, DOIS_LADOS.
static func material_assado(defs: Array[String], cor: Color, textura: Texture2D = null, escala: float = 1.0) -> ShaderMaterial:
	registrar_globais_luz()
	var chave := ",".join(defs)
	if not _shaders_assados.has(chave):
		var modo := ""
		if defs.has("DOIS_LADOS"):
			modo += ", cull_disabled"
		if defs.has("ALPHA"):
			modo += ", depth_draw_opaque"
		var linhas := ""
		for d in defs:
			linhas += "#define V_%s\n" % d
		var sh := Shader.new()
		sh.code = _SHADER_ASSADO.replace("#MODO#", modo).replace("#DEFS#", linhas)
		_shaders_assados[chave] = sh
	var m := ShaderMaterial.new()
	m.shader = _shaders_assados[chave]
	m.set_shader_parameter("cor", cor)
	if textura:
		m.set_shader_parameter("tex", textura)
	m.set_shader_parameter("escala", escala)
	if not defs.has("ALPHA") and not defs.has("PALETA") and not defs.has("PLANTA"):
		# nos lotes, peças com o mesmo shader e a mesma textura dividem um material só; a cor
		# (que aqui é o "cor" do material) vai no UV2 de cada vértice (ver Construtor.agrupar_malhas)
		m.set_meta("paleta_cor", cor)
		m.set_meta("paleta_base", [defs.duplicate(), textura, escala])
	return m


## Material único dos lotes para todas as peças de cor lisa: a cor de cada vértice vai no UV2
## (ver Construtor.agrupar_malhas). 200 cores viravam 200 desenhos; assim viram 1 por lote.
static var _mats_paleta: Dictionary = {}
static func material_paleta(de: Material) -> ShaderMaterial:
	var base: Array = de.get_meta("paleta_base")
	var defs: Array[String] = []
	defs.assign(base[0])
	var tex: Texture2D = base[1]
	var chave := "%s|%d|%s" % [",".join(defs), tex.get_instance_id() if tex else 0, base[2]]
	if not _mats_paleta.has(chave):
		defs.append("PALETA")
		_mats_paleta[chave] = material_assado(defs, Color.WHITE, tex, float(base[2]))
	return _mats_paleta[chave]


## Cor guardada no UV2: x = R + G/256 (R, G de 0 a 255), y = B (0 a 1).
static func uv2_da_cor(c: Color) -> Vector2:
	return Vector2(float(c.r8) + float(c.g8) / 256.0, c.b)


static var _globais_ok := false


static func registrar_globais_luz() -> void:
	if _globais_ok:
		return
	_globais_ok = true
	RenderingServer.global_shader_parameter_add("luz_brilho", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 1.0)
	RenderingServer.global_shader_parameter_add("luz_jogador", RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3(0.85, 0.85, 0.85))
	RenderingServer.global_shader_parameter_add("cel", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 1.0)
	RenderingServer.global_shader_parameter_add("abalo", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0, -100, 0, 0))
	Telas.registrar()
	SalasLonge.registrar()


## O material usa a luz assada por vértice (e não é emissivo, que não recebe luz)?
static func shader_com_luz(m: Material) -> bool:
	if not (m is ShaderMaterial):
		return false
	var sh := (m as ShaderMaterial).shader
	for chave in _shaders_assados:
		if _shaders_assados[chave] == sh:
			return not String(chave).contains("EMISSIVO")
	return false


## Caixas grandes ganham cortes a cada ~0,75 m: a luz por vértice precisa de vértices para desenhar
## a poça de luz no chão e a sombra embaixo da mesa (só na luz assada; a clássica não precisa).
const PASSO_VERTICE := 0.75


static func subdividir(m: BoxMesh) -> void:
	if not luz_assada:
		return
	m.subdivide_width = clampi(int(m.size.x / PASSO_VERTICE), 0, 40)
	m.subdivide_height = clampi(int(m.size.y / PASSO_VERTICE), 0, 40)
	m.subdivide_depth = clampi(int(m.size.z / PASSO_VERTICE), 0, 40)


## Resto da luz em grade (antiga): a luz por vértice não usa textura 3D, então não há o que limpar.
static func neutralizar_volume_luz() -> void:
	pass


## Troca entre luz assada e clássica. Os materiais são recriados; quem chama refaz as peças.
static func definir_luz_assada(v: bool) -> void:
	if v == luz_assada:
		return
	luz_assada = v
	_materiais.clear()


## "Janela para fora": a foto fica longe (VISTA_DISTANCIA m atrás) e mexe com a câmera, como paisagem
## de verdade. Tudo no mundo, então continua certo quando as malhas são agrupadas. Sem luz, 1 leitura de textura.
const VISTA_DISTANCIA := 30.0
const VISTA_LARGURA := 90.0
const _SHADER_VISTA := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;
uniform sampler2D foto : source_color, filter_linear_mipmap, repeat_disable;
uniform float distancia = 30.0;
uniform float largura = 70.0;
uniform float altura = 52.0;
uniform float horizonte = 0.53;
varying vec3 pos_mundo;
varying vec3 normal_mundo;
// TRECHO_ESCURO
void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	v_escuro = escuro_no_ponto(pos_mundo, normalize(normal_mundo));
}
void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 n = normalize(vec3(normal_mundo.x, 0.0, normal_mundo.z) + vec3(0.0, 0.0, 1e-4));
	if (dot(n, cam - pos_mundo) < 0.0) { n = -n; }
	vec3 r = normalize(pos_mundo - cam);
	float t = distancia / max(dot(r, -n), 0.05);
	vec3 alvo = pos_mundo + r * t;
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), n));
	float u = dot(alvo, lado) / largura + 0.5;
	u = 1.0 - abs(mod(u, 2.0) - 1.0);  // repete espelhado: sem emenda
	float v = clamp(horizonte - (alvo.y - cam.y) / altura, 0.002, 0.998);
	ALBEDO = mix(texture(foto, vec2(u, v)).rgb, salas_cor, v_escuro);
}
"""


static func material_vista(nome: String) -> Material:
	var chave := "vista_" + nome
	if _materiais.has(chave):
		return _materiais[chave]
	var tex := imagem(PASTA_TEXTURAS_PECAS, nome)
	var m: Material
	if tex == null:
		m = material(Color("#1B2233"))
	else:
		SalasLonge.registrar()
		var sh := Shader.new()
		sh.code = _SHADER_VISTA.replace("// TRECHO_ESCURO", SalasLonge.TRECHO)
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("foto", tex)
		var rua := nome == "vista_rua"  # logo ali em frente, não a cidade lá embaixo
		var larg := 24.0 if rua else VISTA_LARGURA
		sm.set_shader_parameter("distancia", 10.0 if rua else VISTA_DISTANCIA)
		sm.set_shader_parameter("largura", larg)
		if rua:
			sm.set_shader_parameter("horizonte", 0.52)
		sm.set_shader_parameter("altura", larg * float(tex.get_height()) / float(tex.get_width()))
		m = sm
	_materiais[chave] = m
	return m


## Difusor de luminária: desenho aceso (dados/texturas_pecas), sem receber luz.
static func material_aceso(nome: String, cor: Color) -> Material:
	var chave := "aceso_%s_%s" % [nome, cor.to_html(true)]
	if _materiais.has(chave):
		return _materiais[chave]
	var tex := com_mipmap(imagem(PASTA_TEXTURAS_PECAS, nome))
	if tex == null or not luz_assada:
		return material(cor, true)
	var defs: Array[String] = ["TEX_UV", "EMISSIVO"]
	_materiais[chave] = material_assado(defs, cor, tex)
	return _materiais[chave]


static func _material_face(nome: String) -> Material:
	var chave := "face_" + nome
	if _materiais.has(chave):
		return _materiais[chave]
	var imagem_face: Image
	var m := StandardMaterial3D.new()
	m.shading_mode = _sombreamento()
	if nome == "ceu":
		# faixa de céu do entardecer com cidade e coqueiros (dados/texturas_pecas/ceu_cidade.png)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_texture = imagem(PASTA_TEXTURAS_PECAS, "ceu_cidade")
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		m.disable_fog = true
		_materiais[chave] = m
		return m
	if nome == "mesa_audio":
		imagem_face = _textura_mesa_audio()
	elif nome == "noc":
		imagem_face = PecasExtras.textura_noc()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif nome == "mapa_mundi":
		imagem_face = _textura_mapa_mundi()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif nome == "enrolar":
		# ripas do portão de enrolar: laranja com sombra embaixo de cada ripa
		imagem_face = Image.create_empty(64, 128, false, Image.FORMAT_RGB8)
		imagem_face.fill(Color("#F2A65A"))
		for y in range(0, 128, 8):
			imagem_face.fill_rect(Rect2i(0, y + 5, 64, 2), Color("#C9773A"))
			imagem_face.fill_rect(Rect2i(0, y + 7, 64, 1), Color("#7A4A2E"))
			imagem_face.fill_rect(Rect2i(0, y, 64, 1), Color("#F8C48A"))
	elif nome == "leds_rack":
		imagem_face = _textura_leds_rack()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif nome == "andar_elevador":
		imagem_face = _textura_andar_elevador()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif nome == "rele":
		imagem_face = _textura_rele()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif nome == "registro":
		imagem_face = _textura_registro()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif nome == "sos":
		imagem_face = _textura_sos()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif nome == "teclado":
		imagem_face = Image.create_empty(256, 96, false, Image.FORMAT_RGB8)
		imagem_face.fill(Color("#39353F"))
		for linha in 5:
			for coluna in 16:
				if linha == 4 and coluna >= 3 and coluna < 10:
					continue
				var pos := Vector2i(3 + coluna * 16, 4 + linha * 18)
				var tecla := Color("#71717C") if coluna < 13 else Color("#555766")
				imagem_face.fill_rect(Rect2i(pos, Vector2i(13, 14)), tecla.darkened(0.24))
				imagem_face.fill_rect(Rect2i(pos + Vector2i(0, 1), Vector2i(12, 11)), tecla)
				imagem_face.fill_rect(Rect2i(pos + Vector2i(3, 4), Vector2i(3, 2)), Color("#D5D0C9"))
		imagem_face.fill_rect(Rect2i(51, 76, 109, 14), Color("#71717C"))
	else:
		imagem_face = Image.create_empty(256, 144, false, Image.FORMAT_RGB8)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var antigo := nome == "monitor_antigo"
		var painel := Color("#263D36") if antigo else Color("#24364C")
		var linha_cor := Color("#7CA993") if antigo else Color("#749FBD")
		imagem_face.fill(painel.darkened(0.16))
		imagem_face.fill_rect(Rect2i(0, 0, 256, 13), painel.lightened(0.13))
		imagem_face.fill_rect(Rect2i(0, 13, 47, 131), painel.darkened(0.26))
		imagem_face.fill_rect(Rect2i(55, 22, 190, 112), painel)
		for linha in 4:
			imagem_face.fill_rect(Rect2i(9, 25 + linha * 15, 28, 3), linha_cor.darkened(0.24))
			imagem_face.fill_rect(Rect2i(65, 30 + linha * 14, 64 + (linha % 3) * 22, 4), linha_cor)
		for coluna in 6:
			var altura: int = [15, 21, 17, 27, 24, 32][coluna]
			imagem_face.fill_rect(Rect2i(66 + coluna * 18, 122 - altura, 10, altura), linha_cor.darkened(0.14))
	imagem_face.generate_mipmaps()
	m.albedo_texture = ImageTexture.create_from_image(imagem_face)
	if TelasVivas.SHADERS.has(nome):
		_materiais[chave] = TelasVivas.material(nome, m.albedo_texture)
		return _materiais[chave]
	m.roughness = 1.0
	m.texture_repeat = false
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	_materiais[chave] = m
	return m


## Porta do rack do NOC: fundo escuro com fileiras de LEDs azuis (alguns verdes e âmbar).
static func _textura_leds_rack() -> Image:
	var img := Image.create_empty(64, 160, false, Image.FORMAT_RGB8)
	img.fill(Color("#2B2540"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 710
	for y in range(6, 154, 10):
		img.fill_rect(Rect2i(4, y - 2, 56, 8), Color("#352E4E"))
		for x in range(8, 58, 7):
			var r := rng.randf()
			var c := Color("#6FB8FF") if r < 0.78 else (Color("#7FE0B0") if r < 0.92 else Color("#FFB347"))
			if rng.randf() < 0.15:
				c = Color("#3E4F7A")
			img.fill_rect(Rect2i(x, y, 3, 3), c)
	return img


## Painel de andar do elevador: fundo escuro, seta para cima e "T" (térreo) em âmbar de LED.
static func _textura_andar_elevador() -> Image:
	var img := Image.create_empty(96, 32, false, Image.FORMAT_RGB8)
	img.fill(Color("#1E1A26"))
	var led := Color("#FFB347")
	for k in 7:  # seta para cima
		img.fill_rect(Rect2i(26 - k, 8 + k, 1 + k * 2, 2), led)
	img.fill_rect(Rect2i(23, 22, 7, 4), led)
	img.fill_rect(Rect2i(50, 7, 20, 4), led)  # T
	img.fill_rect(Rect2i(58, 7, 4, 19), led)
	for x in [78, 84]:
		img.fill_rect(Rect2i(x, 14, 3, 3), led.darkened(0.5))
	return img


## Tela do relé da Arena: fundo verde-escuro, onda de sinal e barrinhas, como no concept.
static func _textura_rele() -> Image:
	var img := Image.create_empty(128, 72, false, Image.FORMAT_RGB8)
	img.fill(Color("#1F3A36"))
	img.fill_rect(Rect2i(4, 4, 120, 64), Color("#27504A"))
	for x in range(8, 120):
		var y := int(26.0 + sin(x * 0.19) * 9.0 * sin(x * 0.031 + 0.6))
		img.fill_rect(Rect2i(x, y, 1, 3), Color("#7FE8C8"))
	for k in 6:
		var h: int = [10, 16, 7, 20, 13, 18][k]
		img.fill_rect(Rect2i(12 + k * 18, 62 - h, 10, h), Color("#A8F0B8").darkened(0.1 * (k % 2)))
	return img


## Materiais com shader próprio (por nome).
static func _material_shader(nome: String) -> Material:
	var chave := "shader_" + nome
	if _materiais.has(chave):
		return _materiais[chave]
	var sh := Shader.new()
	match nome:
		"radar":
			# anéis azuis concêntricos com um pulso que sai do centro a cada 1 s; ponto laranja no meio
			sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	vec2 q = (UV - 0.5) * vec2(1.0, 1.38);
	float r = length(q);
	vec3 c = vec3(0.07, 0.16, 0.42);
	float aneis = smoothstep(0.035, 0.0, abs(fract(r * 7.0) - 0.5) - 0.42);
	c = mix(c, vec3(0.25, 0.62, 1.0), aneis * 0.8);
	float pulso = fract(TIME);
	float onda = smoothstep(0.05, 0.0, abs(r - pulso * 0.7));
	c = mix(c, vec3(0.55, 0.95, 1.0), onda * (1.0 - pulso));
	c = mix(c, vec3(1.0, 0.62, 0.25), smoothstep(0.06, 0.045, r));
	c *= 1.0 - smoothstep(0.62, 0.72, r) * 0.45;
	ALBEDO = c;
}
"""
		"anel_arena":
			# anel amarelo grande e anel interno pintados no chão; brilho ciano em volta do pedestal com
			# um pulso que sai dele a cada 2 s (o "batimento" da rede). Fora dos anéis é furo.
			sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	float r = length(UV - 0.5) * 20.0;
	float amarelo = step(abs(r - 8.6), 0.2) + step(abs(r - 4.3), 0.14);
	float pulso = fract(TIME * 0.5);
	float raio_p = 1.7 + pulso * 3.0;
	float onda = step(abs(r - raio_p), 0.08) * (1.0 - pulso);
	float brilho = step(abs(r - 1.75), 0.12) + step(abs(r - 2.2), 0.04);
	if (amarelo + onda + brilho < 0.05) { discard; }
	vec3 c = vec3(0.97, 0.82, 0.33);
	vec3 ciano = vec3(0.5, 0.95, 0.9);
	c = mix(c, ciano, clamp(onda + brilho, 0.0, 1.0) * (1.0 - amarelo));
	ALBEDO = c;
}
"""
	# sala distante no escuro: estes brilham sozinhos e precisam apagar junto com ela
	SalasLonge.registrar()
	sh.code = sh.code.replace("void fragment() {", SalasLonge.TRECHO + """void vertex() {
	v_escuro = escuro_no_ponto((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(MODEL_NORMAL_MATRIX * NORMAL));
}
void fragment() {""").replace("	ALBEDO = c;", "	ALBEDO = mix(c, salas_cor, v_escuro);")
	var m := ShaderMaterial.new()
	m.shader = sh
	_materiais[chave] = m
	return m


## Livro de registro aberto: duas páginas pautadas, uma frequência circulada duas vezes em vermelho.
static func _textura_registro() -> Image:
	var img := Image.create_empty(256, 176, false, Image.FORMAT_RGB8)
	img.fill(Color("#F6EBDD"))
	img.fill_rect(Rect2i(126, 0, 4, 176), Color("#C9B49A"))  # dobra do meio
	var tinta := Color("#5B4A6E")
	for pagina in 2:
		var x0 := 10 + pagina * 128
		for lin in 9:
			var y := 16 + lin * 17
			img.fill_rect(Rect2i(x0, y + 9, 108, 1), Color("#B9CDE6"))
			var w := 40 + ((lin * 37 + pagina * 13) % 60)
			img.fill_rect(Rect2i(x0 + 2, y + 2, w, 4), tinta)
	# a frequência: um bloco de "números" com dois círculos vermelhos em volta
	var c := Vector2(186, 100)
	img.fill_rect(Rect2i(166, 96, 40, 6), Color("#2A1B2E"))
	for raio in [24.0, 29.0]:
		for t in 90:
			var a := t * TAU / 90.0
			var q := c + Vector2(cos(a) * raio * 1.3, sin(a) * raio * 0.75)
			img.fill_rect(Rect2i(int(q.x) - 1, int(q.y) - 1, 3, 3), Color("#E8505B"))
	return img


## Tela do SOS do Salão: fundo marrom-escuro, grade, pulso âmbar e as letras SOS em blocos.
static func _textura_sos() -> Image:
	var img := Image.create_empty(256, 144, false, Image.FORMAT_RGB8)
	var fundo := Color("#3A1E22")
	var ambar := Color("#FFB347")
	img.fill(fundo)
	for x in range(0, 256, 32):
		img.fill_rect(Rect2i(x, 0, 1, 144), fundo.lightened(0.08))
	for y in range(0, 144, 24):
		img.fill_rect(Rect2i(0, y, 256, 1), fundo.lightened(0.08))
	# pulso (batimento): linha reta, pico, vale, linha reta
	var pts := [Vector2(10, 80), Vector2(90, 80), Vector2(104, 50), Vector2(118, 112), Vector2(132, 30), Vector2(146, 92), Vector2(158, 80), Vector2(246, 80)]
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var n := int(a.distance_to(b))
		for t in n + 1:
			var q := a.lerp(b, float(t) / maxf(n, 1))
			img.fill_rect(Rect2i(int(q.x) - 3, int(q.y) - 3, 7, 7), ambar.darkened(0.55))
			img.fill_rect(Rect2i(int(q.x) - 1, int(q.y) - 1, 3, 3), ambar)
	# letras S O S (grade 3x5, bloco de 5 px)
	var letras := {"S": ["111", "100", "111", "001", "111"], "O": ["111", "101", "101", "101", "111"]}
	var x0 := 14
	for ch in "SOS":
		var g: Array = letras[ch]
		for lin in 5:
			for col in 3:
				if String(g[lin])[col] == "1":
					img.fill_rect(Rect2i(x0 + col * 5, 10 + lin * 5, 5, 5), ambar)
		x0 += 20
	img.fill_rect(Rect2i(232, 10, 12, 12), Color("#E8505B"))  # luz de gravação
	return img


## Silhuetas num mapa de 160×80 pixels. O contorno faz parte da própria textura.
static func _textura_mapa_mundi() -> Image:
	var img := Image.create_empty(160, 80, false, Image.FORMAT_RGB8)
	img.fill(Color("#293B40"))
	for x in range(0, 160, 16):
		img.fill_rect(Rect2i(x, 0, 1, 80), Color("#364A4B"))
	for y in range(0, 80, 16):
		img.fill_rect(Rect2i(0, y, 160, 1), Color("#364A4B"))
	var continentes := [
		PackedVector2Array([Vector2(8, 14), Vector2(37, 9), Vector2(48, 18), Vector2(39, 25), Vector2(35, 38), Vector2(30, 40), Vector2(20, 31), Vector2(13, 28)]),
		PackedVector2Array([Vector2(38, 39), Vector2(53, 44), Vector2(60, 55), Vector2(54, 65), Vector2(47, 73), Vector2(43, 62), Vector2(40, 50)]),
		PackedVector2Array([Vector2(54, 8), Vector2(67, 6), Vector2(65, 19), Vector2(58, 22)]),
		PackedVector2Array([Vector2(69, 22), Vector2(84, 12), Vector2(102, 12), Vector2(113, 17), Vector2(140, 14), Vector2(154, 22), Vector2(139, 30), Vector2(137, 42), Vector2(127, 44), Vector2(118, 52), Vector2(108, 44), Vector2(99, 38), Vector2(91, 31), Vector2(78, 34)]),
		PackedVector2Array([Vector2(69, 35), Vector2(87, 33), Vector2(99, 43), Vector2(93, 56), Vector2(83, 66), Vector2(76, 54), Vector2(68, 47)]),
		PackedVector2Array([Vector2(126, 60), Vector2(144, 56), Vector2(151, 65), Vector2(144, 73), Vector2(125, 70)]),
	]
	for y in range(6, 75):
		for x in range(7, 155):
			for contorno: PackedVector2Array in continentes:
				if Geometry2D.is_point_in_polygon(Vector2(x, y), contorno):
					var tom := Color("#789987") if (x + y * 3) % 9 == 0 else Color("#8EAD94")
					img.set_pixel(x, y, tom)
					break
	return img


## O visor, os botões e as escalas dos faders usam o mesmo atlas de 128 px.
static func _textura_mesa_audio() -> Image:
	var img := Image.create_empty(128, 128, false, Image.FORMAT_RGB8)
	var fundo := Color("#50435A")
	var moldura := Color("#302739")
	var tela := Color("#253745")
	var menta := Color("#9BDCC4")
	var ambar := Color("#E5B483")
	var lilas := Color("#B6A8C5")
	img.fill(fundo)
	img.fill_rect(Rect2i(4, 4, 97, 43), moldura)
	img.fill_rect(Rect2i(7, 7, 91, 37), tela)
	img.fill_rect(Rect2i(10, 9, 63, 2), lilas)
	for y in [18, 24, 30, 36]:
		img.fill_rect(Rect2i(10, y, 69, 1), Color("#425765"))
	var ganhos := [10, 16, 13, 20, 17, 12, 15, 19]
	for canal in ALTURAS_FADERS.size():
		var x := 9 + canal * 13
		var medida: int = ganhos[canal]
		img.fill_rect(Rect2i(13 + canal * 8, 38 - medida, 4, medida), menta)
		img.fill_rect(Rect2i(13 + canal * 8, 38 - medida, 4, 2), ambar)
		img.fill_rect(Rect2i(x - 4, 58, 8, 5), lilas)
		img.fill_rect(Rect2i(x - 4, 67, 8, 4), menta if canal % 3 == 0 else ambar)
		img.fill_rect(Rect2i(x - 1, 76, 3, 43), moldura)
		for y in range(79, 119, 6):
			img.fill_rect(Rect2i(x - 4, y, 2, 1), lilas)
			img.fill_rect(Rect2i(x + 3, y, 2, 1), lilas)
	img.fill_rect(Rect2i(82, 15, 4, 23), Color("#4F7281"))
	img.fill_rect(Rect2i(83, 22, 2, 15), menta)
	img.fill_rect(Rect2i(89, 15, 4, 23), Color("#4F7281"))
	img.fill_rect(Rect2i(90, 19, 2, 18), menta)
	img.fill_rect(Rect2i(106, 17, 15, 15), moldura)
	img.fill_rect(Rect2i(109, 20, 9, 9), lilas)
	img.fill_rect(Rect2i(113, 20, 2, 5), moldura)
	img.fill_rect(Rect2i(110, 39, 7, 2), menta)
	for y in [65, 77, 89, 104, 114]:
		img.fill_rect(Rect2i(110, y, 13, 7), moldura)
		img.fill_rect(Rect2i(113, y + 2, 7, 3), ambar if y >= 104 else lilas)
	return img


static func material_grafite(nome: String) -> Material:
	var chave := "grafite_" + nome
	if _materiais.has(chave):
		return _materiais[chave]
	if luz_assada:
		var defs: Array[String] = ["TEX_UV", "ALPHA", "DOIS_LADOS"]
		if nome.begins_with("ps1_"):
			defs.append("NEAREST")
		_materiais[chave] = material_assado(defs, Color.WHITE, imagem(PASTA_GRAFITES, nome))
		return _materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_texture = imagem(PASTA_GRAFITES, nome)
	m.roughness = 1.0
	m.shading_mode = _sombreamento()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS if nome.begins_with("ps1_") else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_materiais[chave] = m
	return m


## Degraus num único mesh (1 draw call). Sobe em direção a -Z.
static func _malha_escada(tam: Vector3, degraus: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# normais "retas" por face (sem isto as laterais ficavam pretas)
	st.set_smooth_group(-1)
	var hx := tam.x * 0.5
	var passo := tam.z / degraus
	var alto := tam.y / degraus
	# centrada na altura, como as outras partes (a peça põe a parte em pos.y = metade da altura)
	var base := -tam.y * 0.5
	for i in degraus:
		var z0 := tam.z * 0.5 - i * passo
		var z1 := z0 - passo
		var y1 := base + (i + 1) * alto
		_caixa_st(st, Vector3(-hx, base, z1), Vector3(hx, y1, z0))
	st.generate_normals()
	return st.commit()


## Caixa vista de cima com o canto da frente-direita (+X, +Z) arredondado. Centrada na parte.
static func _malha_planta(tam: Vector3, raio: float) -> ArrayMesh:
	var hx := tam.x * 0.5
	var hy := tam.y * 0.5
	var hz := tam.z * 0.5
	var r := clampf(raio, 0.0, minf(hx, hz))
	# contorno em XZ (sentido anti-horário visto de cima) e normal de cada ponto
	var pts: Array[Vector2] = [Vector2(-hx, -hz), Vector2(hx, -hz)]
	var nrm: Array[Vector2] = [Vector2(-1, -1).normalized(), Vector2(1, -1).normalized()]
	var seg := 8
	var c := Vector2(hx - r, hz - r)
	for i in seg + 1:
		var a := float(i) / seg * PI * 0.5
		var d := Vector2(cos(a), sin(a))
		pts.append(c + d * r)
		nrm.append(d)
	pts.append(Vector2(-hx, hz))
	nrm.append(Vector2(-1, 1).normalized())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var meio := Vector3(0, 0, 0)
	for q in pts:
		meio += Vector3(q.x, 0, q.y)
	meio /= pts.size()
	var n := pts.size()
	for i in n:
		var a2: Vector2 = pts[i]
		var b2: Vector2 = pts[(i + 1) % n]
		# tampa de cima e de baixo (leque a partir do centro)
		_tri(st, Vector3(meio.x, hy, meio.z), Vector3(a2.x, hy, a2.y), Vector3(b2.x, hy, b2.y), Vector3.UP, Vector3.UP, Vector3.UP)
		_tri(st, Vector3(meio.x, -hy, meio.z), Vector3(b2.x, -hy, b2.y), Vector3(a2.x, -hy, a2.y), Vector3.DOWN, Vector3.DOWN, Vector3.DOWN)
		# lateral: na curva a normal é suave; nas retas é a da própria face
		var na: Vector2 = nrm[i]
		var nb: Vector2 = nrm[(i + 1) % n]
		var curva := i >= 2 and i < 2 + seg
		if not curva:
			var f := (b2 - a2).normalized()
			na = Vector2(f.y, -f.x)
			nb = na
		var va := Vector3(na.x, 0, na.y)
		var vb := Vector3(nb.x, 0, nb.y)
		var A := Vector3(a2.x, -hy, a2.y)
		var B := Vector3(b2.x, -hy, b2.y)
		var At := Vector3(a2.x, hy, a2.y)
		var Bt := Vector3(b2.x, hy, b2.y)
		_tri(st, A, B, Bt, va, vb, vb)
		_tri(st, A, Bt, At, va, vb, va)
	st.generate_tangents()
	st.index()
	return st.commit()


## Triângulo com normais por vértice; acerta o sentido para a face ficar virada para fora.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	# no Godot a face da frente é a de sentido horário: o produto vetorial aponta para dentro
	if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:
		var t := b
		b = c
		c = t
		var tn := nb
		nb = nc
		nc = tn
	# UV simples (x + z, y): o mesmo formato das caixas, para o agrupamento juntar tudo
	st.set_normal(na)
	st.set_uv(Vector2(a.x + a.z, a.y))
	st.add_vertex(a)
	st.set_normal(nb)
	st.set_uv(Vector2(b.x + b.z, b.y))
	st.add_vertex(b)
	st.set_normal(nc)
	st.set_uv(Vector2(c.x + c.z, c.y))
	st.add_vertex(c)


static func _caixa_st(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var v := [
		Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z),
		Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z),
	]
	var faces := [[4, 5, 6, 7], [1, 0, 3, 2], [5, 1, 2, 6], [0, 4, 7, 3], [7, 6, 2, 3], [0, 1, 5, 4]]
	for f in faces:
		# sentido horário = face da frente no Godot
		for k in [0, 2, 1, 0, 3, 2]:
			st.add_vertex(v[f[k]])


## Extrude um perfil convexo chanfrado. A largura na base do encosto deixa o apoio lombar mais estreito.
static func _malha_perfil(tam: Vector3, base_estreita: bool = false) -> ArrayMesh:
	var meia := Vector2(tam.x, tam.y) * 0.5
	var chanfro := minf(0.028, minf(meia.x, meia.y) * 0.25)
	var base := meia.x * (0.75 if base_estreita else 1.0)
	var perfil := PackedVector2Array([
		Vector2(-base + chanfro, -meia.y), Vector2(base - chanfro, -meia.y),
		Vector2(base, -meia.y + chanfro), Vector2(meia.x, meia.y - chanfro),
		Vector2(meia.x - chanfro, meia.y), Vector2(-meia.x + chanfro, meia.y),
		Vector2(-meia.x, meia.y - chanfro), Vector2(-base, -meia.y + chanfro),
	])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frente := PackedVector3Array()
	var fundo := PackedVector3Array()
	for p in perfil:
		frente.append(Vector3(p.x, p.y, tam.z * 0.5))
		fundo.append(Vector3(p.x, p.y, -tam.z * 0.5))
	st.set_tangent(Plane(Vector3.RIGHT, 1.0))
	for i in range(1, perfil.size() - 1):
		_tri(st, frente[0], frente[i], frente[i + 1], Vector3.BACK, Vector3.BACK, Vector3.BACK)
		_tri(st, fundo[0], fundo[i], fundo[i + 1], Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
	for i in perfil.size():
		var j := (i + 1) % perfil.size()
		var borda := (frente[j] - frente[i]).normalized()
		var normal := borda.cross(Vector3.BACK)
		st.set_tangent(Plane(borda, 1.0))
		_tri(st, frente[i], fundo[i], fundo[j], normal, normal, normal)
		_tri(st, frente[i], fundo[j], frente[j], normal, normal, normal)
	st.index()
	return st.commit()


## Peça "perfil": silhueta vista de lado (pontos z, y relativos ao centro da parte, no tamanho
## original) puxada na largura tam.x. Usada nos carros. Escala junto com a peça.
static func _malha_perfil_lateral(pts: Array, tam: Vector3, tam_base: Vector3, chanfro: float) -> ArrayMesh:
	var ez := tam.z / maxf(tam_base.z, 0.0001)
	var ey := tam.y / maxf(tam_base.y, 0.0001)
	var lista: Array = []
	for q in pts:
		var v: Vector2 = q
		lista.append(Vector2(v.x * ez, v.y * ey))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	ModeloEscopta._perfil(st, lista, tam.x * 0.5, chanfro)
	return st.commit()


static func _malha_lente(raio: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_tangent(Plane(Vector3.RIGHT, 1.0))
	for i in 8:
		var p := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8.0) * raio
		var q := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 8.0) * raio
		_tri(st, Vector3.ZERO, p, q, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN)
	st.index()
	return st.commit()


## O tampo e as laterais do teclado compartilham uma textura e um único lote.
static func _malha_teclado(tam: Vector3) -> ArrayMesh:
	var perfil := _malha_perfil(Vector3(tam.x, tam.z, tam.y))
	var dados := perfil.surface_get_arrays(0)
	var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var normais: PackedVector3Array = dados[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = dados[Mesh.ARRAY_TEX_UV]
	for i in pontos.size():
		if normais[i].z > 0.99:
			uv[i] = Vector2(pontos[i].x / tam.x + 0.5, 0.5 - pontos[i].y / tam.z)
		else:
			uv[i] = Vector2(0.998, 0.995)
	dados[Mesh.ARRAY_TEX_UV] = uv
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	return malha


## Perfil aberto de uma vasilha moldada, com borda grossa e fundo plano.
static func _malha_vasilha(tam: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var perfil := [Vector2(0.0, -0.5), Vector2(0.64, -0.5), Vector2(1.0, 0.44),
		Vector2(0.94, 0.50), Vector2(0.85, 0.39), Vector2(0.54, -0.33), Vector2(0.0, -0.33)]
	var escala := tam * Vector3(0.5, 1.0, 0.5)
	for i in 10:
		var a := Vector3(cos(i * TAU / 10.0), 0, sin(i * TAU / 10.0))
		var b := Vector3(cos((i + 1) * TAU / 10.0), 0, sin((i + 1) * TAU / 10.0))
		for j in perfil.size() - 1:
			var p: Vector2 = perfil[j]
			var q: Vector2 = perfil[j + 1]
			var a0 := (a * p.x + Vector3.UP * p.y) * escala
			var b0 := (b * p.x + Vector3.UP * p.y) * escala
			var a1 := (a * q.x + Vector3.UP * q.y) * escala
			var b1 := (b * q.x + Vector3.UP * q.y) * escala
			var n := ((a + b).normalized() * (q.y - p.y) + Vector3.DOWN * (q.x - p.x)).normalized()
			if p.x > 0.0:
				_tri(st, a0, b0, a1, n, n, n)
			if q.x > 0.0:
				_tri(st, b0, b1, a1, n, n, n)
	st.index()
	return st.commit()


static func _malha_base_cadeira(tam: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var h := tam * 0.5
	_caixa_st(st, Vector3(0.054 - h.x, 0, -0.028), Vector3(h.x - 0.054, h.y, 0.028))
	_caixa_st(st, Vector3(-0.028, 0, 0.054 - h.z), Vector3(0.028, h.y, -0.028))
	_caixa_st(st, Vector3(-0.028, 0, 0.028), Vector3(0.028, h.y, h.z - 0.054))
	for centro in [Vector3(h.x - 0.027, 0, 0), Vector3(0.027 - h.x, 0, 0),
			Vector3(0, 0, h.z - 0.027), Vector3(0, 0, 0.027 - h.z)]:
		_caixa_st(st, centro + Vector3(-0.027, -h.y, -0.027), centro + Vector3(0.027, h.y, 0.027))
	st.generate_normals()
	st.index()
	return st.commit()


static func _ponto_painel_audio(tam: Vector3, face: int, u: float, v: float) -> Vector3:
	var p: Vector2 = PERFIL_MESA_AUDIO[face + 1].lerp(PERFIL_MESA_AUDIO[face], lerpf(0.045, 0.955, v))
	return Vector3((u - 0.5) * 0.91 * tam.x, p.y * tam.y + 0.0009, p.x * tam.z)


static func _malha_painel_audio(tam: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var divisao := 52.0 / 128.0
	for face in [3, 4]:
		var pontos := [_ponto_painel_audio(tam, face, 0, 0), _ponto_painel_audio(tam, face, 1, 0),
			_ponto_painel_audio(tam, face, 1, 1), _ponto_painel_audio(tam, face, 0, 1)]
		var normal: Vector3 = (pontos[3] - pontos[0]).cross(pontos[1] - pontos[0]).normalized()
		var v0 := divisao if face == 3 else 0.0
		var v1 := 1.0 if face == 3 else divisao
		var uv := [Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v1)]
		st.set_normal(normal)
		st.set_tangent(Plane(Vector3.RIGHT, 1.0))
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uv[k])
			st.add_vertex(pontos[k])
	st.index()
	return st.commit()


static func _malha_gabinete_audio(tam: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var esquerda := PackedVector3Array()
	var direita := PackedVector3Array()
	for p in PERFIL_MESA_AUDIO:
		esquerda.append(Vector3(-0.5, p.y, p.x) * tam)
		direita.append(Vector3(0.5, p.y, p.x) * tam)
	st.set_tangent(Plane(Vector3.UP, 1.0))
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(PERFIL_MESA_AUDIO))
	for k in range(0, tris.size(), 3):
		var a := tris[k]
		var b := tris[k + 1]
		var c := tris[k + 2]
		_tri(st, esquerda[a], esquerda[b], esquerda[c], Vector3.LEFT, Vector3.LEFT, Vector3.LEFT)
		_tri(st, direita[a], direita[b], direita[c], Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT)
	st.set_tangent(Plane(Vector3.RIGHT, 1.0))
	for i in PERFIL_MESA_AUDIO.size():
		var j := (i + 1) % PERFIL_MESA_AUDIO.size()
		var lado := esquerda[j] - esquerda[i]
		var n := Vector3(0, -lado.z, lado.y).normalized()
		_tri(st, esquerda[i], direita[i], direita[j], n, n, n)
		_tri(st, esquerda[i], direita[j], esquerda[j], n, n, n)
	st.index()
	return st.commit()


## Monta o nó 3D de uma peça. A origem fica no chão, no centro da peça.
## escala: multiplica o tamanho (ex.: parede de 4 m = escala x 2).
## cor_livre: se não for null, pinta as partes principais com essa cor.
static func criar_no(id: String, variante: int = 0, com_colisao: bool = true,
		escala: Vector3 = Vector3.ONE, cor_livre: Variant = null, textura: String = "",
		degraus: int = 12) -> Node3D:
	var def: Dictionary = pecas()[id]
	if def.get("especial", "") == "boneco":
		return Boneco.new(def.get("movel", false), com_colisao)
	var raiz := Node3D.new()
	raiz.name = id
	var cor_variante: Variant = null
	var corrimaos := 0
	if def.has("variantes"):
		var lista: Array = def["variantes"]
		var opcao: Dictionary = lista[clampi(variante, 0, lista.size() - 1)]
		cor_variante = opcao["cor"]
		corrimaos = opcao.get("corrimaos", 0)
	var partes: Array = def["partes"]
	var luzes: Array = def.get("luzes", [])
	if def.has("luz_tela"):
		# Fonte fraca à frente da tela, usada só no cálculo da luz assada.
		# telão: "luz_tela_k" = {alcance, energia, tam} multiplica a luz de monitor comum
		var k: Dictionary = def.get("luz_tela_k", {})
		var e_tela := maxf(escala.x, escala.y)
		luzes = [{"pos": def["luz_tela"], "dir": Vector3(0, -0.42, 1), "tipo": "tela",
			"alcance": 1.25 * e_tela * float(k.get("alcance", 1.0)), "energia": 0.33 * float(k.get("energia", 1.0)),
			"angulo": 64.0, "cor": Color("#A6D7FF"), "tam": e_tela * float(k.get("tam", 1.0))}]
	var esc_partes := escala
	if def.get("gerar", "") == "trilho":
		# o trilho cresce com a largura; os spots não esticam, só se espalham
		var g := _gerar_trilho(clampi(degraus, 1, 12), 2.0 * escala.x, def.get("compacto", false))
		partes = g["partes"]
		luzes = g["luzes"]
		esc_partes = Vector3.ONE
	var tem_var := false
	for parte in partes:
		tem_var = tem_var or parte.get("var", false)
	var cor_base: Color = partes[0]["cor"]
	for parte in partes:
		var cor: Color = parte["cor"]
		var principal: bool = parte.get("var", false) if tem_var else cor == cor_base
		if parte.get("var", false) and cor_variante != null:
			cor = cor_variante
		if principal and cor_livre != null:
			var c: Color = cor_livre
			cor = Color(c.r, c.g, c.b, cor.a)
		else:
			cor *= parte.get("tom", Color.WHITE)
		var tam: Vector3 = parte["tam"] * esc_partes
		var mi := MeshInstance3D.new()
		match parte.get("forma", "caixa"):
			"chanfrado", "encosto":
				mi.mesh = _malha_perfil(tam, parte["forma"] == "encosto")
			"tampo_chanfrado":
				mi.mesh = _malha_perfil(Vector3(tam.x, tam.z, tam.y))
				mi.rotation_degrees.x = -90.0
			"quadro":
				var m := QuadMesh.new()
				m.size = Vector2(tam.x, tam.y)
				mi.mesh = m
			"perfil":
				mi.mesh = _malha_perfil_lateral(parte["pts"], tam, parte["tam"], parte.get("chanfro", 0.0))
			"teclado":
				mi.mesh = _malha_teclado(tam)
				mi.rotation_degrees.x = -90.0
			"lente":
				mi.mesh = _malha_lente(tam.x * 0.5)
			"comida":
				mi.mesh = ModelosComida.malha(parte["conjunto"])
				mi.set_meta("luz_ignorar_caixa", true)  # fica dentro da geladeira: não faz sombra fora dela
			"patio":
				mi.mesh = ModelosEstacionamento.malha(parte["conjunto"], tam)
				if parte.get("vazado", false):
					mi.set_meta("luz_ignorar_caixa", true)  # folha, tinta no chão: não faz sombra
			"comodos":
				mi.mesh = ModelosComodos.malha(parte["conjunto"], tam)
				if parte.get("vazado", false):
					mi.set_meta("luz_ignorar_caixa", true)  # tinta e tapete: não fazem sombra
			"folhagem":
				mi.mesh = ModelosPlantas.malha_folhas(tam, parte["especie"])
				mi.set_meta("luz_ignorar_caixa", true)  # a luz passa entre as folhas
			"vaso_planta":
				mi.mesh = ModelosPlantas.malha_vaso(tam, parte["especie"])
			"vasilha":
				mi.mesh = _malha_vasilha(tam)
			"base_cadeira":
				mi.mesh = _malha_base_cadeira(tam)
			"gabinete_audio":
				mi.mesh = _malha_gabinete_audio(tam)
			"painel_audio":
				mi.mesh = _malha_painel_audio(tam)
			"cilindro":
				var m := CylinderMesh.new()
				m.top_radius = tam.x * 0.5 * float(parte.get("raio_topo", 1.0))
				m.bottom_radius = tam.x * 0.5
				m.height = tam.y
				m.radial_segments = parte.get("radiais", 8)
				m.rings = parte.get("aneis", 1)
				mi.mesh = m
				if tam.x > 0.0 and absf(tam.z - tam.x) > 0.001:
					mi.scale = Vector3(1, 1, tam.z / tam.x)  # cilindro oval (ex.: bacia do vaso)
			"escada":
				mi.mesh = _malha_escada(tam, clampi(degraus, 1, 60))
			"degraus_ferro":
				var caixas := EscadaFerro.caixas_degraus(tam, clampi(degraus, 1, 60))
				mi.mesh = EscadaFerro.degraus(caixas)
				mi.set_meta("luz_caixas_vazadas", caixas)
			"estrutura_escada_ferro":
				mi.mesh = EscadaFerro.estrutura(tam, clampi(degraus, 1, 60), corrimaos)
				mi.set_meta("luz_ignorar_caixa", true)
			"planta":
				var e := minf(esc_partes.x, esc_partes.z)
				mi.mesh = _malha_planta(tam, parte.get("raio", 0.3) * e)
			"esfera":
				var m := SphereMesh.new()
				m.radius = tam.x * 0.5
				m.height = tam.y
				m.radial_segments = 8
				m.rings = 4
				mi.mesh = m
			_:
				var m := BoxMesh.new()
				m.size = tam
				if not parte.get("detalhe", false):
					subdividir(m)
				mi.mesh = m
		mi.position = parte["pos"] * esc_partes
		# a caixa envolvente desta parte serve de bloqueio na luz assada (a escada não: a caixa dela
		# é o "bloco" inteiro, e cobriria os degraus)
		if parte.get("forma", "caixa") != "escada" and not parte.get("detalhe", false):
			mi.set_meta("bloqueia_luz", true)
		if parte.get("emissivo", false) or parte.get("face", "") in ["monitor", "monitor_antigo", "noc"]:
			mi.set_meta("tela", true)  # monitor: apaga quando leva tiro (interativos.gd)
		if parte.has("meta"):
			mi.set_meta(String(parte["meta"]), true)  # parte que um sistema acha depois (ex.: porta_abre)
		if parte.has("giro"):
			var esc_mi := mi.scale
			mi.rotation_degrees = parte["giro"]
			mi.scale = esc_mi
		if textura != "" and parte.get("var", false):
			mi.material_override = material_textura(textura, cor if cor_livre != null else Color.WHITE)
		elif parte.has("acesa"):
			mi.material_override = material_aceso(parte["acesa"], cor)
		elif parte.has("face"):
			mi.material_override = _material_face(parte["face"])
		elif parte.has("vista"):
			mi.material_override = material_vista(parte["vista"])
		elif parte.has("shader"):
			mi.material_override = _material_shader(parte["shader"])
		elif parte.has("atlas"):
			mi.material_override = material_atlas(parte["atlas"], cor, parte.get("recorte", false))
		elif parte.has("tex"):
			mi.material_override = material_peca(parte["tex"], cor, parte.get("tex_escala", 1.0), parte.get("recorte", false))
		elif parte.has("superficie"):
			mi.material_override = material_textura(parte["superficie"], cor)
		else:
			mi.material_override = material(cor, parte.get("emissivo", false))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)
	# pontos de luz: quem acende é a Iluminacao (luz de verdade nas mais perto + círculo no chão)
	# "luz_objeto": brilho colorido que sai do próprio objeto (rack, placa, tela): só na luz assada
	for l in luzes + (def.get("luz_objeto", []) as Array):
		var marca := Node3D.new()
		marca.name = "Luz%d" % raiz.get_child_count()
		marca.position = (l["pos"] as Vector3) * esc_partes
		var dir: Vector3 = l.get("dir", Vector3.DOWN)
		# a luz aponta para -Z do nó
		marca.basis = Basis.looking_at(dir.normalized(), Vector3.FORWARD if absf(dir.y) > 0.99 else Vector3.UP)
		for k in ["tipo", "alcance", "energia", "cor", "angulo", "tam", "placa", "parede"]:
			if l.has(k):
				marca.set_meta(k, l[k])
		raiz.add_child(marca)
	if com_colisao and def.get("colisao", "") == "rampa":
		# rampa lisa por baixo dos degraus: o jogador sobe sem tropeçar
		var t: Vector3 = def["partes"][0]["tam"] * escala
		var corpo := StaticBody3D.new()
		if def.get("rampa_aberta", false):
			EscadaFerro.adicionar_colisao(corpo, t, corrimaos)
		else:
			var forma := CollisionShape3D.new()
			var cv := ConvexPolygonShape3D.new()
			var hx := t.x * 0.5
			var hz := t.z * 0.5
			cv.points = PackedVector3Array([
				Vector3(-hx, 0, hz), Vector3(hx, 0, hz),
				Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz),
				Vector3(-hx, t.y, -hz), Vector3(hx, t.y, -hz),
			])
			forma.shape = cv
			corpo.add_child(forma)
		raiz.add_child(corpo)
	elif com_colisao and def.has("colisoes"):
		# várias caixas (carros: capô + cabine; não dá para subir num "telhado" invisível)
		var corpo := StaticBody3D.new()
		for c in def["colisoes"]:
			var cx: AABB = c
			var forma := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = cx.size * escala
			forma.shape = box
			forma.position = cx.get_center() * escala
			corpo.add_child(forma)
		raiz.add_child(corpo)
	elif com_colisao and def.get("solido", false):
		var caixa := aabb(id, escala)
		var corpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = caixa.size
		forma.shape = box
		forma.position = caixa.get_center()
		corpo.add_child(forma)
		raiz.add_child(corpo)
	return raiz
