class_name Roteiro
extends RefCounted
## Lê o arquivo de diálogos de um mapa (dialogos/<mapa>.txt) e transforma em cenas.
## O formato foi feito para escrever à mão, num bloco de notas. Resumo (o modelo completo, com
## todos os comandos explicados, está em dialogos/_modelo.txt):
##
##   # comentário (a linha é ignorada)
##   @personagem Fabiano | direita | fabiano | #8FB8F0 | 0.85
##       nome | lado do retrato (esquerda/direita) | imagem em dados/retratos (sem .png) | cor do nome | voz
##   === nome_da_cena | Texto que aparece no "E" (opcional)
##   Fabiano: Bom dia!                 fala com retrato
##   Fabiano (feliz): Que bom!         fala com o retrato fabiano_feliz.png (se existir)
##   O telefone toca.                  linha sem "Nome:" = narração (sem retrato)
##   > Aviso: a rede caiu.             "> " no começo = narração sempre (mesmo com ":")
##   ? O que você responde?            pergunta das escolhas (opcional)
##   - Tudo certo! -> cena_feliz       escolha que pula para outra cena
##   - Deixa pra lá                    escolha que só continua a cena
##   @comando ...                      comandos (marca, se, vai, olhar, mover, câmera, tela...)
##
## Cada passo vira um Dictionary {tipo, linha, ...}. Erros não travam: ficam em "erros" com o número
## da linha, e a cena segue sem aquele passo.

const COMANDOS := ["personagem", "se", "marca", "desmarca", "vai", "fim", "olhar", "virar", "mover",
	"animar", "camera", "tela", "faixas", "esperar", "som", "sumir", "aparecer", "mapa", "trocar",
	"teleportar", "efeito"]
const EFEITOS := ["matrix", "glitch", "nenhum"]
const ANIMACOES := ["pular", "girar", "tremer", "acenar", "sim", "nao"]

## nome normalizado -> {nome, lado, imagem, cor: Color, voz: float}
var personagens: Dictionary = {}
## chave normalizada -> {nome, titulo, linha, passos: Array}
var cenas: Dictionary = {}
## ["linha 12: ...", ...]
var erros: Array[String] = []
var arquivo := ""


static func normalizar(t: String) -> String:
	var s := t.strip_edges().to_lower()
	const DE := "áàâãäéèêëíìîïóòôõöúùûüçñ"
	const PARA := "aaaaaeeeeiiiiooooouuuucn"
	var r := ""
	for ch in s:
		var k := DE.find(ch)
		r += PARA[k] if k >= 0 else ch
	r = r.replace(" ", "_").replace("-", "_")
	while r.contains("__"):
		r = r.replace("__", "_")
	return r


static func carregar(caminho: String) -> Roteiro:
	var r := Roteiro.new()
	r.arquivo = caminho
	if not FileAccess.file_exists(caminho):
		return r
	r.ler(FileAccess.get_file_as_string(caminho))
	return r


func tem_cena(nome: String) -> bool:
	return cenas.has(normalizar(nome))


func cena(nome: String) -> Dictionary:
	return cenas.get(normalizar(nome), {})


## Dados do personagem (cria um padrão para quem não foi declarado com @personagem).
func personagem(nome: String) -> Dictionary:
	var k := normalizar(nome)
	if personagens.has(k):
		return personagens[k]
	var voce := k in ["voce", "eu", "jogador"]
	return {"nome": nome, "lado": "esquerda" if voce else "direita", "imagem": k,
		"cor": Color("#F7D154") if voce else Color("#C9A2D8"), "voz": 1.0}


func ler(texto: String) -> void:
	var atual: Dictionary = {}
	var pergunta := ""
	var n := 0
	for bruta in texto.split("\n"):
		n += 1
		var l := bruta.strip_edges()
		if l == "" or l.begins_with("#") or l.begins_with("//"):
			continue
		# ---------------- cena nova
		if l.begins_with("==="):
			var resto := l.trim_prefix("===").strip_edges().trim_suffix("===").strip_edges()
			var partes := resto.split("|", true, 1)
			var nome := partes[0].strip_edges()
			if nome == "":
				_erro(n, "cena sem nome depois de ===")
				atual = {}
				continue
			var chave := normalizar(nome)
			if cenas.has(chave):
				_erro(n, "a cena \"%s\" já existe (linha %d); esta substitui a outra" % [nome, cenas[chave]["linha"]])
			atual = {"nome": nome, "titulo": partes[1].strip_edges() if partes.size() > 1 else "",
				"linha": n, "passos": []}
			cenas[chave] = atual
			pergunta = ""
			continue
		# ---------------- comandos
		if l.begins_with("@"):
			var passo := _comando(l.substr(1).strip_edges(), n)
			if passo.is_empty():
				continue
			if passo["tipo"] == "personagem":
				continue
			if atual.is_empty():
				_erro(n, "comando fora de cena (falta um === nome antes)")
				continue
			atual["passos"].append(passo)
			continue
		if atual.is_empty():
			_erro(n, "texto fora de cena (falta um === nome antes): \"%s\"" % l.left(40))
			continue
		# ---------------- escolhas
		if l.begins_with("?"):
			pergunta = l.substr(1).strip_edges()
			continue
		if l.begins_with("- ") or l == "-" or (l.begins_with("-") and not l.begins_with("--")):
			var corpo := l.substr(1).strip_edges()
			var destino := ""
			var seta := corpo.rfind("->")
			if seta >= 0:
				destino = corpo.substr(seta + 2).strip_edges()
				corpo = corpo.left(seta).strip_edges()
			var passos: Array = atual["passos"]
			var ultimo: Dictionary = passos[-1] if not passos.is_empty() else {}
			if ultimo.get("tipo", "") == "escolha" and not ultimo.get("fechada", false):
				ultimo["opcoes"].append({"texto": corpo, "cena": destino, "linha": n})
			else:
				passos.append({"tipo": "escolha", "linha": n, "pergunta": pergunta,
					"opcoes": [{"texto": corpo, "cena": destino, "linha": n}]})
			pergunta = ""
			continue
		# qualquer outra linha fecha o bloco de escolhas que vinha antes
		_fechar_escolha(atual)
		# ---------------- fala ou narração ("> texto" é sempre narração, mesmo com ":")
		if l.begins_with(">"):
			atual["passos"].append({"tipo": "fala", "linha": n, "quem": "", "expr": "", "texto": l.substr(1).strip_edges()})
		else:
			atual["passos"].append(_fala(l, n))
	for c in cenas.values():
		_fechar_escolha(c)
	_validar()


func _fechar_escolha(c: Dictionary) -> void:
	if c.is_empty() or c["passos"].is_empty():
		return
	var ultimo: Dictionary = c["passos"][-1]
	if ultimo.get("tipo", "") == "escolha":
		ultimo["fechada"] = true


## "Nome: texto", "Nome (expressão): texto" ou narração.
func _fala(l: String, n: int) -> Dictionary:
	var dois := l.find(":")
	if dois > 0:
		var antes := l.left(dois).strip_edges()
		var expr := ""
		var abre := antes.find("(")
		if abre > 0 and antes.ends_with(")"):
			expr = antes.substr(abre + 1, antes.length() - abre - 2).strip_edges()
			antes = antes.left(abre).strip_edges()
		if _parece_nome(antes):
			return {"tipo": "fala", "linha": n, "quem": antes, "expr": expr, "texto": l.substr(dois + 1).strip_edges()}
	return {"tipo": "fala", "linha": n, "quem": "", "expr": "", "texto": l}


## Nome declarado, ou curto (até 3 palavras, sem pontuação de frase).
func _parece_nome(t: String) -> bool:
	if t == "":
		return false
	if personagens.has(normalizar(t)):
		return true
	if t.split(" ", false).size() > 3 or t.length() > 24:
		return false
	for ch in [".", "!", "?", ",", "\"", "…"]:
		if t.contains(ch):
			return false
	return true


func _comando(l: String, n: int) -> Dictionary:
	var palavra := l.get_slice(" ", 0)
	var cmd := normalizar(palavra)
	var resto := l.substr(palavra.length()).strip_edges()
	if not cmd in COMANDOS:
		_erro(n, "comando desconhecido: @%s" % palavra)
		return {}
	var p := {"tipo": cmd, "linha": n}
	var args := resto.split(" ", false)
	match cmd:
		"personagem":
			var c := resto.split("|")
			var nome := c[0].strip_edges()
			if nome == "":
				_erro(n, "@personagem sem nome")
				return {}
			var lado := normalizar(c[1]) if c.size() > 1 else ""
			if not lado in ["esquerda", "direita"]:
				lado = "esquerda" if normalizar(nome) in ["voce", "eu"] else "direita"
			var img := c[2].strip_edges().trim_suffix(".png") if c.size() > 2 and c[2].strip_edges() != "" else normalizar(nome)
			var cor := Color("#C9A2D8")
			if c.size() > 3 and Color.html_is_valid(c[3].strip_edges()):
				cor = Color.html(c[3].strip_edges())
			var voz := 1.0
			if c.size() > 4 and c[4].strip_edges().replace(",", ".").is_valid_float():
				voz = clampf(c[4].strip_edges().replace(",", ".").to_float(), 0.3, 3.0)
			personagens[normalizar(nome)] = {"nome": nome, "lado": lado, "imagem": img, "cor": cor, "voz": voz}
		"se":
			var seta := resto.find("->")
			if seta < 0:
				_erro(n, "@se precisa de \"-> cena\" (ex.: @se viu fabiano -> fabiano_de_novo)")
				return {}
			var cond := resto.left(seta).strip_edges()
			p["cena"] = resto.substr(seta + 2).strip_edges()
			p["nao"] = false
			for neg in ["não ", "nao ", "!"]:
				if cond.to_lower().begins_with(neg):
					p["nao"] = true
					cond = cond.substr(neg.length()).strip_edges()
			var viu := false
			for pre in ["viu ", "visto "]:
				if cond.to_lower().begins_with(pre):
					viu = true
					cond = cond.substr(pre.length()).strip_edges()
			p["marca"] = ("viu:" if viu else "") + normalizar(cond)
		"efeito":
			var ef := normalizar(resto) if resto != "" else "nenhum"
			if ef in ["nada", "desliga", "off"]:
				ef = "nenhum"
			if not ef in EFEITOS:
				_erro(n, "@efeito usa %s" % ", ".join(EFEITOS))
				return {}
			p["nome"] = ef
		"marca", "desmarca", "vai", "som", "mapa", "sumir", "aparecer", "teleportar":
			if resto == "":
				_erro(n, "@%s precisa de um nome" % cmd)
				return {}
			p["nome"] = resto
		"olhar":
			if resto == "":
				_erro(n, "@olhar precisa de um alvo (personagem ou ponto)")
				return {}
			p["alvo"] = resto
		"virar":
			# @virar Fabiano jogador | @virar Fabiano ponto_x
			if args.size() < 2:
				_erro(n, "@virar precisa de quem e para onde (ex.: @virar Fabiano jogador)")
				return {}
			p["quem"] = " ".join(args.slice(0, args.size() - 1))
			p["alvo"] = args[-1]
		"mover":
			# @mover Fabiano ponto_porta [velocidade]
			if args.size() < 2:
				_erro(n, "@mover precisa de quem e do ponto (ex.: @mover Fabiano porta)")
				return {}
			var vel := 1.6
			var fim := args.size()
			if args[-1].replace(",", ".").is_valid_float() and args.size() >= 3:
				vel = clampf(args[-1].replace(",", ".").to_float(), 0.2, 8.0)
				fim -= 1
			p["quem"] = " ".join(args.slice(0, fim - 1))
			p["ponto"] = args[fim - 1]
			p["vel"] = vel
		"animar":
			if args.size() < 2:
				_erro(n, "@animar precisa de quem e da animação (%s)" % ", ".join(ANIMACOES))
				return {}
			var anim := normalizar(args[-1])
			if not anim in ANIMACOES:
				_erro(n, "animação desconhecida \"%s\" (use %s)" % [args[-1], ", ".join(ANIMACOES)])
				return {}
			p["quem"] = " ".join(args.slice(0, args.size() - 1))
			p["anim"] = anim
		"camera":
			# @camera ponto [alvo] [segundos] | @camera jogador
			if args.is_empty():
				_erro(n, "@camera precisa de um ponto (ou \"jogador\" para voltar)")
				return {}
			var seg := 1.2
			var lista := Array(args)
			if lista.size() > 1 and String(lista[-1]).replace(",", ".").is_valid_float():
				seg = clampf(String(lista.pop_back()).replace(",", ".").to_float(), 0.0, 10.0)
			p["ponto"] = lista[0]
			p["alvo"] = lista[1] if lista.size() > 1 else ""
			p["seg"] = seg
		"tela":
			# @tela preto [s] | @tela branco [s] | @tela clarear [s]
			var modo := normalizar(args[0]) if not args.is_empty() else ""
			if not modo in ["preto", "branco", "clarear", "escurecer"]:
				_erro(n, "@tela usa preto, branco ou clarear (ex.: @tela clarear 1.5)")
				return {}
			if modo == "escurecer":
				modo = "preto"
			p["modo"] = modo
			p["seg"] = clampf(args[1].replace(",", ".").to_float(), 0.0, 10.0) if args.size() > 1 and args[1].replace(",", ".").is_valid_float() else 0.8
		"faixas":
			p["ligar"] = resto == "" or not normalizar(resto) in ["nao", "off", "desliga", "0"]
		"esperar":
			if resto.replace(",", ".").is_valid_float():
				p["seg"] = clampf(resto.replace(",", ".").to_float(), 0.0, 30.0)
			else:
				_erro(n, "@esperar precisa dos segundos (ex.: @esperar 1.5)")
				return {}
		"trocar":
			# @trocar Fabiano -> fabiano_depois  (a próxima conversa com ele toca outra cena)
			var seta := resto.find("->")
			if seta < 0:
				_erro(n, "@trocar precisa de \"Nome -> cena\"")
				return {}
			p["quem"] = resto.left(seta).strip_edges()
			p["cena"] = resto.substr(seta + 2).strip_edges()
	return p


## Avisa de cena que não existe (em @vai, @se, escolhas, @trocar).
func _validar() -> void:
	for c in cenas.values():
		for passo in c["passos"]:
			var alvos: Array = []
			match String(passo["tipo"]):
				"vai":
					alvos.append([passo["nome"], passo["linha"]])
				"se", "trocar":
					alvos.append([passo["cena"], passo["linha"]])
				"escolha":
					for o in passo["opcoes"]:
						if o["cena"] != "":
							alvos.append([o["cena"], o["linha"]])
			for a in alvos:
				if not tem_cena(a[0]):
					_erro(a[1], "a cena \"%s\" não existe" % a[0])


func _erro(n: int, t: String) -> void:
	erros.append("linha %d: %s" % [n, t])
