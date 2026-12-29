class_name Zumbi
extends CharacterBody3D
## Criatura da Estase (Errante, Corredor, Pesado, Gotejador, Ramal e Curto). Modelo em modelo_zumbi.gd.
## Nasce saindo do chão, persegue o jogador pela malha de navegação (Horda faz a malha),
## anda balançando nas perninhas gordinhas com os braços para a frente, dá patada de perto
## e cai para trás quando morre (depois afunda no chão e some).
## Mesma "cara" do Boneco para o Atirador: grupo "bonecos", meta "boneco"/"parte" nos corpos,
## levar_dano(), corpos_rids(), centro() e morto.

const Tipo := ModeloZumbi.Tipo
const Osso := ModeloZumbi.Osso

## Camada de física das criaturas (o jogador e as criaturas esbarram nelas).
const CAMADA := 8
## Caixas de acerto presas nos ossos (tronco, braços, pernas): só o tiro enxerga essa camada.
const CAMADA_ACERTO := 512
## Desmembramento: cada membro tem um limite de dano próprio; passou, o membro solta.
const MEMBROS := {"braco_e": Osso.BRACO_E, "braco_d": Osso.BRACO_D, "perna_e": Osso.PERNA_E, "perna_d": Osso.PERNA_D}
## Quanto do dano num membro vai para a vida (o resto fica só no membro: assim ele solta antes de morrer).
const FATOR_VIDA_MEMBRO := 0.75
const PONTA_BRACO := Vector3(0, -0.05, -0.42)
const PONTA_PERNA := Vector3(0, -0.33, -0.03)
const GIRO_RASTEJO := -1.32
const GRAVIDADE := 14.0
const DEGRAU := 0.45
const ALCANCE_PATADA := 1.15
const TEMPO_AFUNDAR := 2.5

## vida (× vida da onda), velocidade (m/s), dano da patada, ritmo do passo
const DADOS := {
	Tipo.ERRANTE: {"vida": 1.0, "vel": 1.35, "dano": 34.0, "passo": 5.2},
	Tipo.CORREDOR: {"vida": 0.42, "vel": 3.2, "dano": 25.0, "passo": 10.5},  # 18/12: -30% vida, mais lento
	Tipo.PESADO: {"vida": 2.2, "vel": 1.15, "dano": 55.0, "passo": 4.0},
	Tipo.GOTEJADOR: {"vida": 1.2, "vel": 2.7, "dano": 30.0, "passo": 5.0},
	Tipo.RAMAL: {"vida": 1.0, "vel": 1.55, "dano": 24.0, "passo": 5.7},
	Tipo.REBOTE: {"vida": 1.0, "vel": 1.8, "dano": 30.0, "passo": 5.6},
	Tipo.CURTO: {"vida": 0.65, "vel": 3.8, "dano": 18.0, "passo": 17.0},
}

## Luz assada (o Zumbi pega a luz do lugar onde está, como a mão do jogador).
static var luz: LuzAssada
## Camadas a mais que seguram a criatura (Barricadas põe as tábuas das janelas aqui).
static var mascara_extra := 0
static var _malhas: Dictionary = {}
## Pedaços soltos (braço, perna, cabeça) de todas as criaturas: um pool só.
static var pecas: PecasSoltas
static var _shader: Shader

var tipo := Tipo.ERRANTE
var vida := 150.0
var vida_max := 150.0
var morto := false
## Só o modelo e a animação (fotos): sem física e sem perseguir.
var so_visual := false
## Errante que corre (da onda 5 em diante metade corre).
var correndo := false
var alvo: Node3D
var horda: Node
## Empurrão de fora (o Pesado empurra as outras criaturas).
var empurrao := Vector3.ZERO
## Plugada pelo Chicote de Rede: trabalhando para um jogador ou brigando com as outras (null = nunca foi).
var servico: ServicoChicote
## Parada numa janela com tábuas, arrancando (Barricadas): ponto da janela; INF = não está.
var na_janela := Vector3.INF
## Altura do peitoril embaixo dela agora (Barricadas): passando pela janela sem tábuas, o corpo
## sobe por cima do peitoril e desce do outro lado (só o desenho; a física continua no chão).
var altura_peitoril := 0.0
var _peitoril_aplicado := 0.0
## Membros que já soltaram ("braco_e", "perna_d", "cabeca"...).
var soltos: Dictionary = {}
## Dano acumulado em cada membro.
var dano_membro: Dictionary = {}
## Perdeu uma perna: caiu e anda rastejando.
var rastejando := false
## O que soltou no último golpe: [{regiao, ponto}] (o Atirador põe o sangue e o "puf").
var ultimos_soltos: Array = []
## Rede de segurança da Horda: melhor distância até o jogador e há quanto tempo não melhora.
var melhor_dist := INF
var sem_avanco := 0.0
## ... e onde estava quando a Horda olhou, e há quanto tempo não sai de perto dali.
var ancora := Vector3.INF
var parada := 0.0

var _visual: Node3D
var _esq: Skeleton3D
var _malha: MeshInstance3D
var _mat: ShaderMaterial
var _cabeca: StaticBody3D
var _acertos: Dictionary = {}
var _anexos: Dictionary = {}
var _marca_demitido: Label3D
var _pos_marca_demitido := Vector3.ZERO
var _forma: CollisionShape3D
var _agente: NavigationAgent3D
var _fase := 0.0
var _t := 0.0
var _flash := 0.0
var _flinch := 0.0
var _nascendo := 1.0
var _ataque := -1.0  # tempo dentro da patada (-1 = não está atacando)
var _ataque_acertou := false
var _espera_ataque := 0.0
## Ramal: o telefone (fio mole e golpes próprios).
var fone: FoneRamal
var rebote: SargentoRebote
## Encarregado: poses próprias por cima da animação comum.
var poses: PosesEncarregado
var conexao: LigacaoCurto
## Gotejador: as bolas de gosma e o jeito de manter distância.
var gosma: GosmaGotejador
var protetor: LigacaoCurto
## Escudo que o Nó Fantasma mandou (null = nunca recebeu).
var escudo_no: EscudoNo
var _t_luz := 0.0
var _t_rota := 0.0
var _vel_atual := 0.0
var _preso := 0.0
var _desvio := Vector3.ZERO
var _t_desvio := 0.0
var _ultimo_pos := Vector3.ZERO
var _rot_base: Array[Quaternion] = []
var _pos_base: Array[Vector3] = []
var _esc := 1.0
var _t_poca := 0.0
## Escalada (mesa, balcão, móvel baixo): tempo dentro do pulo, de onde e para onde.
var _escalando := -1.0
var _esc_de := Vector3.ZERO
var _esc_ate := Vector3.ZERO
var _t_escalar := 0.0
var _t_malha := 0.0
var _volta_malha := Vector3.ZERO
## Duração do pulo: parte fixa + um tanto por metro subido (mesa ~0,4 s, teto da caminhonete ~0,5 s).
const TEMPO_ESCALAR := 0.28
const TEMPO_ESCALAR_POR_M := 0.14
const ESPERA_ESCALAR := 0.15
## Até onde sobe sozinha (empacada) e até onde sobe quando o jogador está lá em cima.
const ALTURA_ESCALAR := 1.25
const ALTURA_ESCALAR_MAX := 2.1
var _esc_dura := TEMPO_ESCALAR


static func malha(t: int) -> ArrayMesh:
	if not _malhas.has(t):
		_malhas[t] = ModeloZumbi.criar_malha(t)
	return _malhas[t]


static func shader() -> Shader:
	if _shader == null:
		Catalogo.registrar_globais_luz()
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;
// marca onde a criatura está à vista: o raio X não pinta por cima (RaioX)
stencil_mode write, compare_always, 7;
// luz por vértice (como a luz assada do mapa): ambiente + direta numa direção
uniform vec3 luz_amb = vec3(0.82);
uniform vec3 luz_cor = vec3(0.32);
uniform vec3 luz_dir = vec3(0.35, 0.85, 0.4);
uniform float flash = 0.0;
uniform bool furia_rebote = false;
varying float altura_rebote;
uniform float queimando = 0.0;
uniform float tostado = 0.0; // Lança-Chamas: a pele vai virando carvão
uniform float em_chamas = 0.0; // e o fogo corre por cima dela
uniform float chama_azul = 0.0;
uniform sampler2D relevo_fogo : filter_linear_mipmap, repeat_enable;
varying vec3 v_corpo;
uniform float pressao_carimbo = 0.0;
uniform float sumir = 0.0;
uniform vec4 lado = vec4(0.0);  // plugada pelo chicote: cor de quem mudou de lado (alfa = quanto)
// estilo HQ: luz em 2 tons (lado iluminado e lado da sombra), corte curto e liso
global uniform float cel;
// modelos novos (dados/zumbis): textura; vértice com alfa 0 (encaixe lilás) fica na cor pura
uniform sampler2D pele : source_color, filter_linear_mipmap, hint_default_white;
uniform bool usa_pele = false;
varying vec3 v_luz;
varying float v_d;
varying float v_cima;
varying float v_recorte;
// Fibra Laser: por onde o feixe passou na pele (w = calor; negativo = não emenda com o anterior)
uniform int brasas = 0;
uniform vec4 brasa[6];
uniform vec3 brasa_rumo = vec3(0.0, 0.0, 1.0); // para onde ia o feixe: a caixa do tiro fica um pouco à frente da pele
// e o talho do Corte Real: plano no espaço do corpo
uniform vec4 talho = vec4(0.0);
uniform float talho_quente = 0.0;
/*PARTIDO*/
void vertex() {
	altura_rebote = VERTEX.y;
	v_corpo = VERTEX;
	if (pressao_carimbo > 0.0) {
		VERTEX.xz *= 1.0 + pressao_carimbo * 0.24;
		VERTEX.y *= 1.0 + pressao_carimbo * 0.10;
		VERTEX.x += sin(TIME * 48.0 + VERTEX.y * 5.0) * 0.035 * pressao_carimbo;
	}
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_d = dot(n, normalize(luz_dir));
	v_cima = n.y * 0.5 + 0.5;
	// Reflexo suave nas bordas da silhueta, calculado por vértice.
	float borda = 1.0 - abs(dot(normalize(MODELVIEW_NORMAL_MATRIX * NORMAL), normalize((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)));
	v_recorte = borda * borda * max(v_cima, 0.0);
	float d = max(v_d, 0.0);
	v_luz = luz_amb * (0.78 + 0.22 * v_cima) + luz_cor * d;
}
void fragment() {
	vec3 base = COLOR.rgb;
	if (usa_pele && COLOR.a > 0.5) {
		base *= texture(pele, UV).rgb;
	}
	vec3 c = base * v_luz;
	if (cel > 0.0) {
		float w = fwidth(v_d) + 0.03;
		float d = smoothstep(0.05 - w, 0.05 + w, v_d);
		vec3 cc = base * (luz_amb * (0.84 + 0.1 * step(0.5, v_cima)) * mix(0.78, 1.0, d) + luz_cor * d * 0.9);
		c = mix(c, cc, cel);
	}
	vec3 cor = min(c, base * 1.12 + 0.03);
	if (usa_pele) {
		cor += vec3(0.20, 0.16, 0.26) * v_recorte;
	}
	cor = mix(cor, cor * vec3(0.8, 0.32, 0.27) + vec3(0.31, 0.045, 0.035), queimando * 0.68);
	cor = mix(cor, cor * vec3(0.26, 0.17, 0.17) + vec3(0.035, 0.008, 0.004), tostado);
	cor = mix(cor, lado.rgb, lado.a * (0.35 + 0.65 * min(v_recorte * 2.0, 1.0)));
	if (em_chamas > 0.0) {
		// as mesmas faixas chapadas de Fogo, subindo pelo corpo; os buracos deixam ver quem é
		vec2 p = vec2(v_corpo.x + v_corpo.z, v_corpo.y);
		float r = texture(relevo_fogo, vec2(p.x * 0.90, p.y * 0.50 - TIME * 0.70)).g * 0.65
			+ texture(relevo_fogo, vec2(p.x * 2.00 + 0.3, p.y * 1.00 - TIME * 1.20)).g * 0.35;
		float v = (r - 0.505 - 0.075 * smoothstep(0.55, 0.85, p.y)) * 0.8 + v_recorte * 0.13 - (1.0 - em_chamas) * 0.6;
		cor = mix(cor, mix(vec3(0.68, 0.030, 0.014), vec3(0.10, 0.045, 0.62), chama_azul), step(0.0, v));
		cor = mix(cor, mix(vec3(1.0, 0.19, 0.012), vec3(0.060, 0.26, 1.0), chama_azul), step(0.035, v));
		cor = mix(cor, mix(vec3(1.0, 0.58, 0.045), vec3(0.16, 0.74, 1.0), chama_azul), step(0.085, v));
		cor = mix(cor, mix(vec3(1.0, 0.95, 0.60), vec3(0.86, 1.0, 1.0), chama_azul), step(0.15, v));
	}
	if (furia_rebote) {
		float pisca = 0.5 + 0.5 * sin(TIME * 16.0);
		cor += vec3(0.32, 0.015, 0.0) * v_recorte;
		cor = mix(cor, vec3(1.0, 0.02 + pisca * 0.22, 0.025), smoothstep(1.92, 1.96, altura_rebote));
	}
	if (brasas > 0) {
		float perto = 1.0;
		float calor = 0.0;
		for (int i = 0; i < brasas; i++) {
			vec3 d = v_corpo - brasa[i].xyz;
			float fundo = dot(d, brasa_rumo);
			d -= brasa_rumo * fundo;
			if (brasa[i].w > 0.0 && i > 0) {
				vec3 ab = brasa[i - 1].xyz - brasa[i].xyz;
				ab -= brasa_rumo * dot(ab, brasa_rumo);
				d -= ab * clamp(dot(d, ab) / max(dot(ab, ab), 0.000001), 0.0, 1.0);
			}
			float r = length(d) + max(abs(fundo - 0.12) - 0.32, 0.0);
			if (r < perto) { perto = r; calor = abs(brasa[i].w); }
		}
		// carvão em volta, brasa rosa e o miolo branco enquanto está quente
		cor = mix(cor, vec3(0.045, 0.016, 0.055), step(perto, 0.040));
		cor = mix(cor, vec3(0.95, 0.02, 0.24), step(perto, 0.036 * calor + 0.005));
		cor = mix(cor, vec3(1.0, 0.82, 0.90), step(perto, 0.020 * calor * step(0.25, calor)));
	}
	if (talho_quente > 0.0) {
		float d = abs(dot(v_corpo, talho.xyz) - talho.w);
		cor = mix(cor, vec3(0.045, 0.016, 0.055), step(d, 0.030));
		cor = mix(cor, vec3(0.98, 0.03, 0.26), step(d, 0.022 * talho_quente + 0.003));
		cor = mix(cor, vec3(1.0, 0.88, 0.93), step(d, 0.011 * talho_quente));
	}
	ALBEDO = mix(cor, vec3(1.0), flash);
	/*MIOLO*/
}
"""
	return _shader


func _init(p_tipo: int = Tipo.ERRANTE) -> void:
	tipo = p_tipo
	name = "Zumbi"
	_esc = float(ModeloZumbi.parametros(tipo)["escala"])
	collision_layer = CAMADA
	# só o mapa. A folha das portas não segura a criatura (ela travava na porta aberta): a porta
	# abre sozinha quando a criatura chega (Interativos.empurradores). Entre elas também não há
	# batida dura (travavam em bolo na porta): a Horda afasta uma da outra com um empurrão macio,
	# e assim elas fazem fila para passar em espaço apertado.
	collision_mask = 1 | mascara_extra
	floor_snap_length = DEGRAU
	floor_max_angle = deg_to_rad(55.0)
	safe_margin = 0.02

	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_esq = Skeleton3D.new()
	_esq.name = "Esqueleto"
	_visual.add_child(_esq)
	for b in ModeloZumbi.ossos(tipo):
		var i := _esq.add_bone(b[0])
		if int(b[1]) >= 0:
			_esq.set_bone_parent(i, int(b[1]))
		_esq.set_bone_rest(i, Transform3D(Basis(), b[2]))
		_esq.set_bone_pose_position(i, b[2])
		_rot_base.append(Quaternion())
		_pos_base.append(b[2])
	_malha = MeshInstance3D.new()
	_malha.name = "Malha"
	_malha.mesh = malha(tipo)
	_malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = shader()
	var pele := ModeloZumbi.textura(tipo)
	if pele:
		_mat.set_shader_parameter("pele", pele)
		_mat.set_shader_parameter("usa_pele", true)
	_malha.material_override = _mat
	_esq.add_child(_malha)
	_malha.skeleton = NodePath("..")
	_malha.skin = _esq.create_skin_from_rest_transforms()

	# corpo (cápsula, também é o que esbarra) e cabeça (dano × 2) que segue o osso
	var p := ModeloZumbi.parametros(tipo)
	_forma = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = minf(maxf(0.28, float((p["corpo"] as Vector3).x) * 1.05) * _esc, 0.32)  # passa nas portas de 0,9 m (malha de navegação com raio 0,3)
	cap.height = maxf(0.98 * _esc, cap.radius * 2.0 + 0.05)
	_forma.shape = cap
	_forma.position.y = cap.height * 0.5
	add_child(_forma)
	set_meta("boneco", self)
	set_meta("parte", "corpo")
	var anexo := BoneAttachment3D.new()
	anexo.bone_name = "cabeca"
	_esq.add_child(anexo)
	_cabeca = StaticBody3D.new()
	_cabeca.collision_layer = CAMADA
	_cabeca.collision_mask = 0
	_cabeca.set_meta("boneco", self)
	_cabeca.set_meta("parte", "cabeca")
	var cs := CollisionShape3D.new()
	var esf := SphereShape3D.new()
	esf.radius = float(p["cabeca"]) * 1.02 * _esc
	cs.shape = esf
	cs.position = Vector3(0, float(p["cabeca"]) * 0.92 * _esc, 0)
	_cabeca.add_child(cs)
	anexo.add_child(_cabeca)
	add_collision_exception_with(_cabeca)
	_anexos[Osso.CABECA] = anexo

	# caixas de acerto dos membros e do tronco (presas nos ossos, seguem a animação)
	var e := _esc
	var c: Vector3 = p["corpo"]
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(c.x * 2.1, c.y * 2.1, c.z * 2.0 + float(p["barriga"])) * e
	var cxt := ModeloZumbi.caixa_osso(tipo, Osso.TRONCO)
	if cxt.size != Vector3.ZERO:
		caixa.size = cxt.size
		_criar_acerto("tronco", Osso.TRONCO, caixa, cxt.get_center(), Vector3.ZERO)
	else:
		_criar_acerto("tronco", Osso.TRONCO, caixa, Vector3(0, c.y * 0.75, 0) * e, Vector3.ZERO)
	for nome in ["braco_e", "braco_d"]:
		var cxb := ModeloZumbi.caixa_osso(tipo, MEMBROS[nome])
		if tipo == Tipo.RAMAL and nome == "braco_e" and cxb.size != Vector3.ZERO:
			cxb = AABB(Vector3(-0.17, -0.18, -0.19), Vector3(0.23, 0.2, 0.19))  # só a manga; fio e fone: FoneRamal
		if cxb.size != Vector3.ZERO:
			# modelo novo: caixa do braço inteiro (até a mão), um pouco mais gorda que a malha
			var bx := BoxShape3D.new()
			bx.size = cxb.size + Vector3(0.06, 0.06, 0.04)
			_criar_acerto(nome, MEMBROS[nome], bx, cxb.get_center(), Vector3.ZERO)
			continue
		var cb := CapsuleShape3D.new()
		cb.radius = 0.13 * e
		cb.height = 0.62 * e
		_criar_acerto(nome, MEMBROS[nome], cb, Vector3(0, -0.06, -0.26) * e, Vector3(PI * 0.5, 0, 0))
	var pe: Vector3 = p["perna"]
	for nome in ["perna_e", "perna_d"]:
		var cxp := ModeloZumbi.caixa_osso(tipo, MEMBROS[nome])
		if cxp.size != Vector3.ZERO:
			var bp := BoxShape3D.new()
			bp.size = cxp.size + Vector3(0.04, 0.0, 0.04)
			_criar_acerto(nome, MEMBROS[nome], bp, cxp.get_center(), Vector3.ZERO)
			continue
		var cp := CapsuleShape3D.new()
		cp.radius = pe.x * 1.05 * e
		cp.height = maxf(0.4 * e, cp.radius * 2.0 + 0.02)
		_criar_acerto(nome, MEMBROS[nome], cp, Vector3(0, -0.18, -0.01) * e, Vector3.ZERO)

	_fase = randf() * TAU
	if tipo == Tipo.RAMAL and ModeloZumbi.tem_modelo(tipo):
		fone = FoneRamal.new(self)
		add_child(fone)
	if tipo == Tipo.CURTO:
		inteiro = true
		conexao = LigacaoCurto.new(self)
		add_child(conexao)
	if tipo == Tipo.GOTEJADOR:
		gosma = GosmaGotejador.new(self)
		add_child(gosma)


func _anexo(osso: int) -> BoneAttachment3D:
	if not _anexos.has(osso):
		var a := BoneAttachment3D.new()
		a.bone_name = ModeloZumbi.NOMES_OSSOS[osso]
		_esq.add_child(a)
		_anexos[osso] = a
	return _anexos[osso]


func _criar_acerto(parte: String, osso: int, forma: Shape3D, pos: Vector3, giro: Vector3) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "Acerto_" + parte
	corpo.collision_layer = CAMADA_ACERTO
	corpo.collision_mask = 0
	corpo.set_meta("boneco", self)
	corpo.set_meta("parte", parte)
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position = pos
	cs.rotation = giro
	corpo.add_child(cs)
	_anexo(osso).add_child(corpo)
	add_collision_exception_with(corpo)
	_acertos[parte] = corpo


func _ready() -> void:
	add_to_group("bonecos")
	add_to_group("zumbis")
	if so_visual:
		_nascendo = 0.0
		set_physics_process(false)
		return
	_agente = NavigationAgent3D.new()
	_agente.path_desired_distance = 0.7
	_agente.target_desired_distance = 0.9
	_agente.radius = 0.35
	_agente.height = 1.5
	_agente.path_max_distance = 3.0
	add_child(_agente)
	_ultimo_pos = global_position
	_visual.position.y = -1.5 * _esc  # sai do chão


func configurar(vida_onda: float, corre: bool) -> void:
	vida_max = vida_onda * float(DADOS[tipo]["vida"])
	vida = vida_max
	correndo = corre or tipo == Tipo.CORREDOR


func escala() -> float:
	return _esc


func velocidade() -> float:
	var v := float(DADOS[tipo]["vel"])
	if tipo == Tipo.ERRANTE and correndo:
		v = 2.9  # abaixo do Corredor (3,2)
	if gosma and has_node("Chefe"):
		v = GosmaGotejador.VEL_CHEFE
	if na_equipe():
		v = maxf(v, ServicoChicote.VEL)
	if rastejando:
		return clampf(v * 0.35, 0.55, 1.0)  # se arrastando no chão, até o Corredor fica lento
	return v


# ------------------------------------------------------------------ dano (mesma cara do Boneco)
func visual_queimadura(ativo: bool) -> void:
	_mat.set_shader_parameter("queimando", 1.0 if ativo else 0.0)


## 0 = normal, 1 = carvão (Lança-Chamas).
func tostar(quanto: float) -> void:
	if quanto > tostado:
		tostado = quanto
		_mat.set_shader_parameter("tostado", quanto)


## O fogo correndo pela pele, de 0 a 1 (Fogo chama a cada quadro).
func em_chamas(quanto: float, azul: bool) -> void:
	if quanto > 0.0 and _chama == 0.0:
		_mat.set_shader_parameter("relevo_fogo", preload("res://dados/efeitos/fogo.png"))
	if not is_equal_approx(quanto, _chama) or quanto == 0.0:
		_chama = maxf(quanto, 0.0)
		_mat.set_shader_parameter("em_chamas", _chama)
	_mat.set_shader_parameter("chama_azul", float(azul))


var _chama := 0.0
var tostado := 0.0
## Chefe com escudo (Nó Fantasma até ligar os relés R1 e R2 da Arena): não leva dano.
var escudo := false
## Chefes (scripts/chefes.gd): multiplica a velocidade (investida do Encarregado) e "fixo" não sai do
## lugar (o Nó Fantasma flutua em cima do pedestal).
var ritmo := 1.0
var fixo := false
## Chefes: multiplica o dano recebido (costas, tonto), não deixa a vida cair abaixo de vida_minima
## (golpe final por quick time event) e vel_forcada empurra em linha reta (investida).
var mult_dano := 1.0
var vida_minima := 0.0
var vel_forcada := Vector3.INF
## Chefe solto na horda (ChefeSolto): não perde membro (sem perna ele só se arrastaria).
var inteiro := false

func levar_dano(valor: float) -> bool:
	if morto or _nascendo > 0.6 or (servico and not servico.aceita_golpe()):
		return false
	if escudo:
		_flash = 0.04  # pisca, mas o escudo segura
		return false
	if is_instance_valid(protetor):
		protetor.absorver()
		return false
	if escudo_no and escudo_no.absorver(valor):
		return false
	vida -= valor * mult_dano
	if vida_minima > 0.0 and vida < vida_minima:
		vida = vida_minima
	_flash = 0.07
	_flinch = minf(_flinch + 0.15 + valor * 0.002, 0.5)
	if vida <= 0.0:
		_morrer()
		return true
	return false


var _atordoado := 0.0


func pulso_sonoro(origem: Vector3) -> bool:
	if morto or so_visual or _nascendo > 0.0 or has_node("Chefe") or na_janela != Vector3.INF or _escalando >= 0.0:
		return false
	var pesado := tipo == Tipo.PESADO
	_atordoado = 0.65 if pesado else 1.3
	_ataque = -1.0
	_flinch = 0.45
	_flash = 0.08
	var fora := global_position - origem
	fora.y = 0.0
	empurrao = fora.normalized() * (1.6 if pesado else 3.5)
	return true


# ------------------------------------------------------------------ escorregão
const TOMBO_DESCE := 0.34
const TOMBO_SOBE := 0.45
## Depois de levantar, este tempo sem escorregar de novo: a poça atrasa, mas não prende para sempre.
const TOMBO_FOLGA := 2.0
var _tombo := -1.0  # tempo desde que escorregou (-1 = em pé)
var _tombo_dura := 0.0
var _firme := 0.0
var _altura_em_pe := 0.0
var _tombo_y := 0.0


func caido() -> bool:
	return _tombo >= 0.0


## Escorregou no café: cai de costas esperneando e levanta. O Pesado levanta na metade do tempo; quem
## rasteja e o Curto não tombam, só ficam tontos. Chefe não escorrega. Devolve se caiu.
## copia = a xícara é de um amigo: o tranco e o aviso ao dono da sala saem do PC dele.
func escorregar(segundos: float, tranco := Vector3.ZERO, copia := false) -> bool:
	if morto or so_visual or fixo or escudo or _nascendo > 0.0 or _tombo >= 0.0 or _firme > 0.0 or rebote or has_node("Chefe") \
			or na_janela != Vector3.INF or _escalando >= 0.0 or is_instance_valid(protetor) \
			or (has_method("na_equipe") and call("na_equipe")):  # quem trabalha para o jogador (Chicote) não cai
		return false
	if tipo == Tipo.PESADO:
		segundos *= 0.5
	_firme = segundos + TOMBO_FOLGA
	_atordoado = maxf(_atordoado, segundos)
	_ataque = -1.0
	_flash = 0.05
	if not copia:
		empurrao = tranco * (0.5 if tipo == Tipo.PESADO else 1.0)
	if rastejando or conexao:
		return true
	_tombo = 0.0
	_tombo_dura = segundos
	var cap := _forma.shape as CapsuleShape3D
	_altura_em_pe = cap.height
	cap.height = cap.radius * 2.0 + 0.05
	_forma.position.y = cap.height * 0.5
	return true


func _animar_tombo(delta: float) -> void:
	_tombo += delta
	var desce := clampf(_tombo / TOMBO_DESCE, 0.0, 1.0)
	var sobe := smoothstep(_tombo_dura - TOMBO_SOBE, _tombo_dura, _tombo)
	var k := (1.0 - pow(1.0 - desce, 3.0)) * (1.0 - sobe)
	# pés para cima, um pulinho no ar, baque e quica
	var quica := absf(sin(clampf((_tombo - TOMBO_DESCE) / 0.24, 0.0, 1.0) * PI)) * 0.10
	var y := (sin(desce * PI) * 0.42 + quica + 0.10 * k) * _esc
	_visual.rotation.x = PI * 0.49 * k + sin(desce * PI) * 0.35
	_visual.position.z = -0.48 * _esc * k  # o corpo deitado fica no meio da sombra e da cápsula
	_visual.position.y += y - _tombo_y
	_tombo_y = y
	var s := sin(_t * 17.0)
	var c := cos(_t * 14.0)
	_pose(Osso.RAIZ, Vector3.ZERO, Vector3(0, 0, s * 0.10 * k))
	_pose(Osso.TRONCO, Vector3.ZERO, Vector3(-0.20 * k + _flinch, 0, -s * 0.10 * k))
	_pose(Osso.CABECA, Vector3.ZERO, Vector3(-0.35 * k, sin(_t * 9.0) * 0.35 * k, 0))
	_pose(Osso.PERNA_E, Vector3.ZERO, Vector3((1.05 + s * 0.55) * k, 0, 0.18 * k))
	_pose(Osso.PERNA_D, Vector3.ZERO, Vector3((1.05 - s * 0.55) * k, 0, -0.18 * k))
	_pose(Osso.BRACO_E, Vector3.ZERO, Vector3(0.3 + c * 0.6 * k, 0.5 * k, 0.9 * k))
	_pose(Osso.BRACO_D, Vector3.ZERO, Vector3(0.3 - c * 0.6 * k, -0.5 * k, -0.9 * k))
	if _tombo >= _tombo_dura:
		_acabar_tombo()


func _acabar_tombo(em_pe := true) -> void:
	if _tombo < 0.0:
		return
	_tombo = -1.0
	_visual.position.y -= _tombo_y
	_tombo_y = 0.0
	_visual.position.z = 0.0
	if em_pe:
		_visual.rotation.x = 0.0
		var cap := _forma.shape as CapsuleShape3D
		cap.height = _altura_em_pe
		_forma.position.y = _altura_em_pe * 0.5


## Volta a nascer em outro lugar (empacou longe do jogador): zera rota, escalada e janela.
func reposicionar(pos: Vector3) -> void:
	_acabar_tombo()
	_atordoado = 0.0
	global_position = pos + Vector3(randf_range(-0.3, 0.3), 0.05, randf_range(-0.3, 0.3))
	velocity = Vector3.ZERO
	empurrao = Vector3.ZERO
	na_janela = Vector3.INF
	_escalando = -1.0
	_preso = 0.0
	_t_rota = 0.0
	_volta_malha = Vector3.ZERO
	_ultimo_pos = global_position
	melhor_dist = INF
	sem_avanco = 0.0
	ancora = Vector3.INF
	parada = 0.0


func corpos_rids() -> Array[RID]:
	var l: Array[RID] = [get_rid(), _cabeca.get_rid()]
	for parte in _acertos:
		l.append((_acertos[parte] as StaticBody3D).get_rid())
	if fone:
		l.append_array(fone.rids())
	if rebote:
		l.append(rebote.placa.get_rid())
	return l


# ------------------------------------------------------------------ desmembramento
## Limite de dano do membro antes de soltar (cresce com a vida da onda, com piso e teto).
func limite_membro(nome: String) -> float:
	# (Jobiss: "muito difícil desmembrar, principalmente a mão") - limites baixos
	if nome.begins_with("braco"):
		return clampf(vida_max * 0.2, 35.0, 120.0)
	return clampf(vida_max * 0.28, 45.0, 160.0)


## Qual região do corpo o ponto acertou: "cabeca", "tronco", "braco_e/d" ou "perna_e/d".
## "parte" é a meta do corpo de colisão atingido (caixas dos membros já dizem a região).
func regiao_do_ponto(ponto: Vector3, parte: String = "corpo") -> String:
	if parte != "corpo":
		return parte
	var sk := _esq.global_transform
	var raiz := sk * _esq.get_bone_global_pose(Osso.RAIZ).origin
	var cab := sk * _esq.get_bone_global_pose(Osso.CABECA).origin
	var melhor := "tronco"
	var md := _dist_seg(ponto, raiz, cab) - 0.22 * _esc
	for nome in MEMBROS:
		if soltos.has(nome):
			continue
		var t := sk * _esq.get_bone_global_pose(MEMBROS[nome])
		var braco: bool = nome.begins_with("braco")
		var ponta := t * ((PONTA_BRACO if braco else PONTA_PERNA) * _esc)
		var d := _dist_seg(ponto, t.origin, ponta) - (0.09 if braco else 0.12) * _esc
		if d < md:
			md = d
			melhor = nome
	return melhor


## O osso mais perto de um ponto dado no espaço do esqueleto (marcas que andam com o corpo).
func osso_do_ponto(local: Vector3) -> int:
	var raiz := _esq.get_bone_global_pose(Osso.RAIZ).origin
	var cab := _esq.get_bone_global_pose(Osso.CABECA).origin
	var melhor := Osso.CABECA if local.y > cab.y else Osso.TRONCO
	var md := 0.0 if melhor == Osso.CABECA else _dist_seg(local, raiz, cab) - 0.16 * _esc
	for nome in MEMBROS:
		if soltos.has(nome):
			continue
		var t := _esq.get_bone_global_pose(MEMBROS[nome])
		var braco: bool = nome.begins_with("braco")
		var d := _dist_seg(local, t.origin, t * ((PONTA_BRACO if braco else PONTA_PERNA) * _esc)) - (0.09 if braco else 0.12) * _esc
		if d < md:
			md = d
			melhor = MEMBROS[nome]
	return melhor


## Golpe que "escolhe" o membro (katana carregada): qual região passa mais perto da linha da
## mira. O tronco conta mais fino aqui, para o membro mirado ganhar quando a linha passa perto dele.
func regiao_da_linha(origem: Vector3, dir: Vector3) -> String:
	var sk := _esq.global_transform
	dir = dir.normalized()
	var melhor := "tronco"
	var raiz := sk * _esq.get_bone_global_pose(Osso.RAIZ).origin
	var cab_o := sk * _esq.get_bone_global_pose(Osso.CABECA).origin
	var md := _dist_linha_seg(origem, dir, raiz, cab_o) - 0.1 * _esc
	var r_cab := float(ModeloZumbi.parametros(tipo)["cabeca"]) * _esc
	var centro_cab := cab_o + (sk.basis * _esq.get_bone_global_pose(Osso.CABECA).basis) * Vector3(0, r_cab * 0.92, 0)
	var dc := _dist_linha_seg(origem, dir, centro_cab, centro_cab) - r_cab
	if dc < md:
		md = dc
		melhor = "cabeca"
	for nome in MEMBROS:
		if soltos.has(nome):
			continue
		var t := sk * _esq.get_bone_global_pose(MEMBROS[nome])
		var braco: bool = nome.begins_with("braco")
		var ponta := t * ((PONTA_BRACO if braco else PONTA_PERNA) * _esc)
		var d := _dist_linha_seg(origem, dir, t.origin, ponta) - (0.09 if braco else 0.12) * _esc
		if d < md:
			md = d
			melhor = nome
	return melhor


static func _dist_linha_seg(o: Vector3, dir: Vector3, a: Vector3, b: Vector3) -> float:
	var m := INF
	for k in 7:
		var p := a.lerp(b, k / 6.0)
		var t := maxf((p - o).dot(dir), 0.0)
		m = minf(m, p.distance_to(o + dir * t))
	return m


static func _dist_seg(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Dano por região (o tiro soma os bagos da escopeta por região e chama uma vez só).
## regioes = {regiao: dano}; a cabeça já vem com o ×2. bonus_membro multiplica o dano que vai
## para o limite do membro (golpe carregado da katana). Devolve true se matou.
func levar_dano_regioes(regioes: Dictionary, dir: Vector3 = Vector3.ZERO, bonus_membro: float = 1.0,
		cor_corte := Color.TRANSPARENT) -> bool:
	ultimos_soltos.clear()
	if morto or _nascendo > 0.6 or na_equipe():
		return false
	if escudo:
		_flash = 0.04
		return false
	if is_instance_valid(protetor):
		protetor.absorver()
		return false
	if escudo_no and escudo_no.ligado():
		var impacto_no := 0.0
		for parte in regioes:
			impacto_no += float(regioes[parte])
		escudo_no.absorver(impacto_no)
		return false
	var dano_vida := 0.0
	var arrancar: Array[String] = []
	if cor_corte.a > 0.0 and tipo == Tipo.CORREDOR:
		bonus_membro *= 2.0  # corte do laser no Corredor: membro sai bem mais fácil
	for r in regioes:
		var d: float = regioes[r]
		if MEMBROS.has(r) and not soltos.has(r):
			dano_membro[r] = float(dano_membro.get(r, 0.0)) + d * bonus_membro
			dano_vida += d * FATOR_VIDA_MEMBRO
			if dano_membro[r] >= limite_membro(r):
				arrancar.append(r)
		else:
			dano_vida += d
	if regioes.has("tronco") and cor_corte.a == 0.0:
		# tranco: o tronco recebe o impacto e a criatura dá um passo para trás
		_flinch = minf(_flinch + 0.25, 0.7)
		var plano := Vector3(dir.x, 0, dir.z)
		if plano.length() > 0.01:
			empurrao += plano.normalized() * 1.6
	if fone:
		fone.levou(regioes)
	var matou := levar_dano(dano_vida)
	for r in arrancar:
		soltar(r, dir, cor_corte)
	# a cabeça só sai quando o tiro na cabeça mata
	if matou and regioes.has("cabeca"):
		soltar("cabeca", dir, cor_corte)
	return matou


## Solta o membro (ou a cabeça): some do corpo, aparece o encaixe lilás de boneco no toco
## e o pedaço sai voando. Perna solta = cai e rasteja.
func soltar(nome: String, dir: Vector3 = Vector3.ZERO, cor_corte := Color.TRANSPARENT) -> void:
	if inteiro or soltos.has(nome):
		return
	var osso: int = Osso.CABECA if nome == "cabeca" else int(MEMBROS.get(nome, -1))
	if osso < 0:
		return
	soltos[nome] = true
	var pose := _esq.global_transform * _esq.get_bone_global_pose(osso)
	var peca_fone: ArrayMesh = fone.cortar() if fone and osso == Osso.BRACO_E else null
	_esq.set_bone_pose_scale(osso, Vector3.ONE * 0.001)
	var corpo: StaticBody3D = _cabeca if osso == Osso.CABECA else _acertos.get(nome)
	if corpo:
		for f in corpo.get_children():
			if f is CollisionShape3D:
				f.set_deferred("disabled", true)
	# encaixe de boneco no corpo, preso no osso pai (o osso do membro ficou com escala ~0)
	var info: Array = ModeloZumbi.ossos(tipo)[osso]
	var eixo := ModeloZumbi.eixo_junta(osso)
	var raio := ModeloZumbi.raio_junta(osso) * _esc
	var material_corte: Material = Catalogo.material(cor_corte, true) if cor_corte.a > 0.0 else null
	var toco := MeshInstance3D.new()
	toco.name = "Toco_" + nome
	toco.mesh = ModeloZumbi.malha_corte(eixo, raio, 0.12) if material_corte else ModeloZumbi.malha_toco(eixo, raio)
	toco.material_override = material_corte if material_corte else _mat
	toco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	toco.position = info[2]
	_anexo(int(info[1])).add_child(toco)
	ultimos_soltos.append({"regiao": nome, "ponto": pose.origin})
	if is_inside_tree():
		if pecas == null or not is_instance_valid(pecas) or not pecas.is_inside_tree():
			pecas = PecasSoltas.new()
			pecas.name = "PecasSoltas"
			get_parent().add_child(pecas)
		var peca := pecas.soltar(peca_fone if peca_fone else ModeloZumbi.malha_peca(tipo, osso), Transform3D(pose.basis.orthonormalized(), pose.origin),
			dir, _mat, 1.3 if osso == Osso.CABECA else 1.0)
		if material_corte:
			var ponta := peca.get_node("Corte") as MeshInstance3D
			ponta.mesh = ModeloZumbi.malha_corte(-eixo, raio, 0.46)
			ponta.material_override = material_corte
			ponta.show()
	if nome.begins_with("perna") and not rastejando and not morto:
		_comecar_rastejo()


func sem_bracos() -> bool:
	return soltos.has("braco_e") and soltos.has("braco_d")


func _comecar_rastejo() -> void:
	_acabar_tombo(false)
	rastejando = true
	_ataque = -1.0
	_escalando = -1.0
	# a cápsula vira baixinha (a criatura está no chão)
	var cap := _forma.shape as CapsuleShape3D
	cap.height = cap.radius * 2.0 + 0.05
	_forma.position.y = cap.height * 0.5
	var tw := create_tween()
	tw.tween_property(_visual, "rotation:x", GIRO_RASTEJO, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_visual, "position:y", 0.16 * _esc, 0.35)


func marcar_teclado() -> void:
	if soltos.has("cabeca"):
		return
	var anexo := _anexo(Osso.CABECA)
	var marca := anexo.get_node_or_null("MarcaTeclado") as Label3D
	if marca == null:
		var raio := float(ModeloZumbi.parametros(tipo)["cabeca"]) * _esc
		marca = Label3D.new()
		marca.name = "MarcaTeclado"
		marca.text = "QWERTY"
		marca.font_size = 40
		marca.outline_size = 8
		marca.pixel_size = raio / 138.0
		marca.position = Vector3(0, raio * 0.83, -raio * 1.045)
		marca.rotation.y = PI
		marca.scale.x = -1.0
		anexo.add_child(marca)
	var anterior: Tween = marca.get_meta("sumindo", null) if marca.has_meta("sumindo") else null
	if anterior and anterior.is_valid():
		anterior.kill()
	marca.show()
	marca.modulate = Color("#6C3562")
	marca.outline_modulate = Color("#FFD0B9")
	var anima := marca.create_tween()
	marca.set_meta("sumindo", anima)
	anima.tween_interval(0.32)
	anima.tween_property(marca, "modulate:a", 0.0, 0.30)
	anima.parallel().tween_property(marca, "outline_modulate:a", 0.0, 0.30)
	anima.tween_callback(marca.hide)


func marcar_demitido(ponto: Vector3, normal: Vector3, regiao: String) -> void:
	var anexo := _anexo(Osso.CABECA if regiao == "cabeca" else Osso.TRONCO)
	if not _marca_demitido:
		_marca_demitido = Label3D.new()
		_marca_demitido.name = "MarcaDemitido"
		_marca_demitido.text = "DEMITIDO"
		_marca_demitido.font_size = 42
		_marca_demitido.outline_size = 5
		_marca_demitido.pixel_size = 0.00163 * _esc
		_marca_demitido.modulate = Color("#B82846")
		_marca_demitido.outline_modulate = Color("#FFE3CB")
		anexo.add_child(_marca_demitido)
	elif _marca_demitido.get_parent() != anexo:
		_marca_demitido.reparent(anexo, false)
	var pos := ponto + normal * 0.022
	if regiao == "cabeca":
		var raio := float(ModeloZumbi.parametros(tipo)["cabeca"]) * _esc
		pos += normal * (0.08 * raio) - anexo.global_basis.y.normalized() * (0.17 * raio)
	elif regiao != "tronco":
		pos = anexo.global_position + Vector3.UP * (0.18 * _esc) + normal * (0.23 * _esc)
	_marca_demitido.global_position = pos
	var cima := Vector3.UP if absf(normal.y) < 0.9 else Vector3.FORWARD
	_marca_demitido.global_basis = Basis.looking_at(-normal, cima)
	_pos_marca_demitido = _marca_demitido.position
	_marca_demitido.show()


func inflar_demitido(progresso: float) -> void:
	var pressao := smoothstep(0.12, 1.0, progresso)
	_mat.set_shader_parameter("pressao_carimbo", pressao)
	if _marca_demitido:
		_marca_demitido.position = _pos_marca_demitido + _marca_demitido.basis.z * (0.071 * _esc * pressao) \
			+ Vector3.UP * (0.06 * _esc * pressao)


func limpar_demitido(estourou := false) -> void:
	inflar_demitido(0.0)
	if _marca_demitido:
		_marca_demitido.hide()
	if estourou and morto and not has_node("Chefe"):
		_visual.hide()


func centro() -> Vector3:
	return global_position + Vector3(0, 0.75 * _esc, 0)


func _morrer() -> void:
	if rebote:
		rebote.encerrar()
	morto = true
	if conexao:
		conexao.cara.morreu()
		conexao.desligar(true)
	if is_instance_valid(protetor):
		protetor.desligar(false)
	vida = 0.0
	_ataque = -1.0
	velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 1
	_forma.set_deferred("disabled", true)
	# só as formas: armas penduram outras coisas nas caixas de acerto (ex.: o cursor do Mouse)
	for f in _cabeca.get_children():
		if f is CollisionShape3D:
			f.set_deferred("disabled", true)
	for parte in _acertos:
		for f in (_acertos[parte] as Node).get_children():
			if f is CollisionShape3D:
				f.set_deferred("disabled", true)
	remove_from_group("bonecos")
	if fone:
		fone.morreu()
	if horda and horda.has_method("criatura_morreu"):
		horda.criatura_morreu(self)
	# cai para trás (pivô no pé), fica um pouco e afunda no chão; rastejando, só deita de cara
	var tw := create_tween()
	if conexao:
		tw.tween_interval(LigacaoCurto.T_TOMBO)  # vira de costas esperneando (LigacaoCurto)
	elif rastejando:
		tw.tween_property(_visual, "rotation:x", -PI * 0.49, 0.3)
		tw.parallel().tween_property(_visual, "position:y", 0.12 * _esc, 0.3)
	else:
		tw.tween_property(_visual, "rotation:x", PI * 0.47, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(_visual, "position:z", 0.25 * _esc, 0.45)
	tw.tween_interval(TEMPO_AFUNDAR)
	tw.tween_property(_visual, "position:y", -0.9 * _esc, 1.2)
	tw.tween_callback(queue_free)


# ------------------------------------------------------------------ cada quadro
func _process(delta: float) -> void:
	_t += delta
	if _flash > 0.0:
		_flash -= delta
		_mat.set_shader_parameter("flash", 0.85 if _flash > 0.0 else 0.0)
	_flinch = move_toward(_flinch, 0.0, delta * 2.2)
	if _nascendo > 0.0 and not so_visual:
		_nascendo = maxf(_nascendo - delta, 0.0)
		_visual.position.y = -1.5 * _esc * ease(_nascendo, 2.0)
	_atualizar_luz(delta)
	if morto or rastejando:
		_peitoril_aplicado = 0.0  # a queda e o rastejo põem a altura do desenho direto
	elif not is_equal_approx(altura_peitoril, _peitoril_aplicado):
		var alvo_pt := altura_peitoril
		var nova := move_toward(_peitoril_aplicado, alvo_pt, delta * 4.5)
		_visual.position.y += nova - _peitoril_aplicado
		_peitoril_aplicado = nova
	if not morto:
		_animar(delta)


func _atualizar_luz(delta: float) -> void:
	_t_luz -= delta
	if _t_luz > 0.0:
		return
	_t_luz = 0.25 + randf() * 0.1
	if luz == null or not Catalogo.luz_assada:
		return
	aplicar_luz(_mat, global_position + Vector3(0, 1.0, 0))


## Lê a luz assada no ponto e passa para o material (shader de Zumbi.shader()). Os itens da Loja usam também.
static func aplicar_luz(mat: ShaderMaterial, ponto: Vector3) -> void:
	if luz == null or not Catalogo.luz_assada:
		return
	var a := luz.amostrar(ponto)
	if a.is_empty():
		return
	# mesma conta da luz da mão do jogador (main._atualizar_luz_mao), com teto para não estourar
	var amb := Vector3(a["ambiente"].r, a["ambiente"].g, a["ambiente"].b) * 0.75
	var ma := maxf(amb.x, maxf(amb.y, amb.z))
	if ma > 0.95:
		amb *= 0.95 / ma
	var dc := Vector3(a["direta"].r, a["direta"].g, a["direta"].b)
	var md := maxf(dc.x, maxf(dc.y, dc.z))
	if md > 0.001:
		dc = dc / md * minf(md, 1.6) * 0.3
	mat.set_shader_parameter("luz_amb", amb.max(Vector3(0.52, 0.50, 0.58)))
	mat.set_shader_parameter("luz_cor", dc)
	var d: Vector3 = a["dir"]
	if d.length() > 0.01:
		mat.set_shader_parameter("luz_dir", d)


## Animação procedural: passo balançado nas perninhas, braços para a frente, cabeça mole,
## patada e tranco quando leva tiro.
func _animar(delta: float) -> void:
	var anda := clampf(_vel_atual / maxf(velocidade(), 0.1), 0.0, 1.0)
	if so_visual:
		anda = 1.0
	_firme = maxf(_firme - delta, 0.0)
	if rastejando:
		_animar_rastejo(delta, anda)
		return
	if _tombo >= 0.0:
		_animar_tombo(delta)
		return
	var corre := correndo
	var ritmo: float = DADOS[tipo]["passo"] * (1.0 if not (corre and tipo == Tipo.ERRANTE) else 2.1)
	_fase += delta * ritmo * maxf(anda, 0.15)
	var s := sin(_fase)
	var c2 := cos(_fase * 2.0)
	if conexao:
		conexao.animar(anda, s)
		return
	var balanco := 0.16 if tipo != Tipo.PESADO else 0.2
	if corre:
		balanco = 0.06
	# raiz: sobe e desce a cada passo e rebola de um lado para o outro
	_pose(Osso.RAIZ, Vector3(0, absf(s) * 0.045 * anda, 0),
		Vector3(_flinch * 0.5, sin(_fase) * 0.12 * anda, s * balanco * anda))
	# tronco: inclina para a frente (corredor bem mais), segura o balanço
	var incl := 0.08 + (0.26 if corre else 0.0) + (0.35 if _escalando >= 0.0 else 0.0)
	if _ataque >= 0.0 and sem_bracos():
		incl += 0.55 * sin(clampf(_ataque / 0.6, 0.0, 1.0) * PI)  # sem braços: dá uma cabeçada
	_pose(Osso.TRONCO, Vector3.ZERO, Vector3(-incl * maxf(anda, 0.3) + _flinch, 0, -s * balanco * 0.55 * anda))
	if gosma and gosma.atacando():
		_pose(Osso.TRONCO, Vector3.ZERO, Vector3(gosma.tronco() + _flinch, 0, 0))
	# cabeça mole
	var mole := sin(_t * 1.3 + _fase * 0.25) * 0.12
	_pose(Osso.CABECA, Vector3.ZERO, Vector3(-0.08 * anda + _flinch * 0.6 + c2 * 0.03 + (0.25 if corre else 0.0), mole * 0.5, mole + s * 0.05))
	# pernas: passo curtinho
	var amp := 0.42 if not corre else 0.85
	_pose(Osso.PERNA_E, Vector3.ZERO, Vector3(s * amp * anda, 0, 0.04))
	_pose(Osso.PERNA_D, Vector3.ZERO, Vector3(-s * amp * anda, 0, -0.04))
	# braços: esticados para a frente, subindo e descendo fora de ritmo; correndo balançam
	for lado in [-1.0, 1.0]:
		var ob := Osso.BRACO_E if lado < 0 else Osso.BRACO_D
		var rx: float
		var ry := 0.0
		if corre:
			rx = 0.5 + sin(_fase + (0.0 if lado < 0 else PI)) * 0.35  # braços para cima, se debatendo
			ry = -0.15 * lado
		else:
			rx = -0.12 + sin(_t * 2.1 + lado) * 0.1 + c2 * 0.05
		if _escalando >= 0.0:
			rx = 1.25  # mãos apoiadas lá em cima
		elif gosma and gosma.atacando():
			rx = gosma.braco()
		elif _ataque >= 0.0:
			# patada: levanta (0 a 0,3 s) e desce com tudo (0,3 a 0,5 s)
			var k := _ataque
			var lev := lerpf(0.0, 0.95, clampf(k / 0.3, 0.0, 1.0)) if k < 0.3 else lerpf(0.95, -0.75, clampf((k - 0.3) / 0.2, 0.0, 1.0))
			if k > 0.5:
				lev = lerpf(-0.75, 0.0, clampf((k - 0.5) / 0.3, 0.0, 1.0))
			rx = lev - (0.12 if lado > 0 else 0.0)
		_pose(ob, Vector3.ZERO, Vector3(rx - _flinch * 0.8, ry, 0))
	if rebote:
		rebote.pose()
	if poses:
		poses.aplicar(delta)


## Rastejando (perdeu perna): corpo deitado de cara, braços puxando o chão, cabeça levantada
## olhando o jogador; a perna que sobrou só arrasta. A patada é um tapa de um braço.
func _animar_rastejo(delta: float, anda: float) -> void:
	_fase += delta * 4.2 * maxf(anda, 0.25)
	var s := sin(_fase)
	_pose(Osso.RAIZ, Vector3.ZERO, Vector3(0, 0, s * 0.1 * anda))
	_pose(Osso.TRONCO, Vector3.ZERO, Vector3(_flinch * 0.5, 0, -s * 0.12 * anda))
	_pose(Osso.CABECA, Vector3.ZERO, Vector3(0.95 + sin(_t * 1.7) * 0.08, s * 0.15, 0))
	for lado in [-1.0, 1.0]:
		var ob: int = Osso.BRACO_E if lado < 0 else Osso.BRACO_D
		var rx := 1.35 + sin(_fase + (0.0 if lado < 0 else PI)) * 0.55 * maxf(anda, 0.3)
		if _ataque >= 0.0 and (lado > 0 or soltos.has("braco_d")):
			rx = 1.35 + 0.9 * sin(clampf(_ataque / 0.6, 0.0, 1.0) * PI)
		_pose(ob, Vector3.ZERO, Vector3(rx - _flinch * 0.6, -0.25 * lado, 0))
		var op: int = Osso.PERNA_E if lado < 0 else Osso.PERNA_D
		_pose(op, Vector3.ZERO, Vector3(0.15 + s * 0.12 * lado * anda, 0, 0.08 * lado))


func _pose(osso: int, desl: Vector3, ang: Vector3) -> void:
	_esq.set_bone_pose_position(osso, _pos_base[osso] + desl * _esc)
	_esq.set_bone_pose_rotation(osso, Quaternion.from_euler(ang))


## Pose parada para foto: "anda", "ataque" ou "corre".
func pose_teste(qual: String) -> void:
	_vel_atual = velocidade()
	match qual:
		"ataque":
			_ataque = 0.28
		"corre":
			correndo = true
		"sem_braco":
			soltar("braco_d", Vector3.RIGHT)
		"rastejar":
			soltar("perna_e", Vector3.LEFT)
			rastejando = true
			_visual.rotation.x = GIRO_RASTEJO
			_visual.position.y = 0.16 * _esc
	_animar(0.05)


# ------------------------------------------------------------------ andar e atacar
## Trabalhando para um jogador (ServicoChicote): não é mais alvo de ninguém do lado dele.
func na_equipe() -> bool:
	return servico != null and servico.trabalhando()


func fone_ativo() -> bool:
	return fone != null and not rastejando and not soltos.has("braco_e")


func _physics_process(delta: float) -> void:
	if rebote and not morto and rebote.controla_movimento():
		rebote.mover(delta)
		return
	if morto:
		if not is_on_floor():
			velocity.y -= GRAVIDADE * delta
			velocity.x = 0.0
			velocity.z = 0.0
			move_and_slide()
		return
	if conexao and conexao.cara.grudado():
		return  # agarrado em alguém: CurtoNaCara põe ele no lugar
	if _escalando >= 0.0:
		_animar_escalada(delta)
		return
	_t_escalar = maxf(_t_escalar - delta, 0.0)
	if not is_on_floor():
		velocity.y -= GRAVIDADE * delta
	else:
		velocity.y = 0.0
	if conexao and conexao.impulso > 0.0:
		velocity.y = conexao.impulso  # sai do chão no bote
		conexao.impulso = 0.0
	if na_janela != Vector3.INF and _nascendo <= 0.0:
		_arrancar_tabuas(delta)
		return
	var dir := Vector3.ZERO
	var acima := 0.0  # quanto o jogador está mais alto (em cima de mesa, balcão...)
	var dist := INF
	var ao_telefone := fone != null and fone.ocupado()
	var no_bote := conexao != null and conexao.no_bote()
	var jogando := gosma != null and gosma.atacando()
	var de_longe := Vector3.ZERO  # Gotejador mantendo distância
	_atordoado = maxf(0.0, _atordoado - delta)
	if _nascendo <= 0.0 and is_instance_valid(alvo) and _atordoado <= 0.0:
		var alvo_p := alvo.global_position
		var plano := Vector2(alvo_p.x - global_position.x, alvo_p.z - global_position.z)
		dist = plano.length()
		acima = alvo_p.y - global_position.y
		var mesmo_andar := absf(alvo_p.y - global_position.y) < 1.3
		if conexao and (conexao.ligada or dist >= 1.6 or not mesmo_andar):
			dir = conexao.rumo(alvo_p, delta)
		elif dist < 1.6 and mesmo_andar:
			dir = Vector3(plano.x, 0, plano.y).normalized()  # pertinho: vai direto
		else:
			dir = _rumo(alvo_p, delta)
			if gosma:
				de_longe = gosma.rumo(dist, delta)
				if de_longe != Vector3.ZERO:
					dir = de_longe.normalized()
		# patada
		_espera_ataque = maxf(_espera_ataque - delta, 0.0)
		var alcance := ALCANCE_PATADA + (0.5 * _esc if rastejando else 0.0)  # deitado, a cabeça fica lá na frente
		if _ataque < 0.0 and dist < alcance and mesmo_andar and acima < 0.45 and _espera_ataque <= 0.0 and not ao_telefone and not no_bote and not jogando \
				and not (servico and servico.trabalhando() and servico.seguindo()):
			_ataque = 0.0
			_ataque_acertou = false
		if _ataque >= 0.0:
			_ataque += delta
			if _ataque >= 0.38 and not _ataque_acertou:
				_ataque_acertou = true
				if servico and servico.modo != ServicoChicote.Modo.NADA:
					if dist < alcance + 0.35 and mesmo_andar:
						servico.bater()
				elif dist < alcance + 0.35 and mesmo_andar and horda and horda.has_method("ferir_jogador"):
					var dano := float(DADOS[tipo]["dano"])
					if sem_bracos():
						dano *= 0.5  # cabeçada/mordida
					if rastejando:
						dano *= 0.7
					horda.ferir_jogador(dano, self)
			if _ataque >= 0.8:
				_ataque = -1.0
				_espera_ataque = ServicoChicote.ESPERA_GOLPE if na_equipe() else 0.6
	var vel := velocidade()
	vel *= ritmo
	if fixo or _atordoado > 0.0 or no_bote or jogando:
		vel = 0.0
	elif de_longe != Vector3.ZERO:
		vel *= de_longe.length()
	elif ao_telefone and vel > 0.0:
		vel = fone.passo() * ritmo
	if _ataque >= 0.0:
		vel *= 0.25  # parado dando a patada
	if dist < (1.2 * _esc if rastejando else 0.75) and acima < 0.4:
		vel = 0.0  # não empurra o jogador para dentro da parede
	if na_equipe() and servico.seguindo() and dist < ServicoChicote.PERTO_DO_DONO and absf(acima) < 1.3:
		vel = 0.0  # esperando serviço ao lado do jogador
	if _t_desvio > 0.0:
		_t_desvio -= delta
		dir = (dir + _desvio * 1.5).normalized()
	var alvo_v := dir * vel + empurrao
	if vel_forcada != Vector3.INF:
		alvo_v = vel_forcada
		velocity.x = alvo_v.x
		velocity.z = alvo_v.z
	empurrao = empurrao.move_toward(Vector3.ZERO, delta * 10.0)
	velocity.x = move_toward(velocity.x, alvo_v.x, delta * 14.0)
	velocity.z = move_toward(velocity.z, alvo_v.z, delta * 14.0)
	_nao_invadir(delta)
	var no_chao := is_on_floor()
	var antes := global_position
	move_and_slide()
	var andou := Vector2(global_position.x - antes.x, global_position.z - antes.z).length()
	_vel_atual = andou / maxf(delta, 0.0001)
	# o Gotejador vai deixando poças de gosma (deixam o jogador lento)
	if tipo == Tipo.GOTEJADOR and _vel_atual > 0.3 and is_on_floor() and not na_equipe():
		_t_poca -= delta
		if _t_poca <= 0.0:
			_t_poca = 0.85 + randf() * 0.3
			if horda and horda.has_method("soltar_poca"):
				horda.soltar_poca(global_position, _esc)
	if no_chao and dir.length() > 0.1 and andou < vel * delta * 0.5:
		_subir_degrau(dir * maxf(vel * delta, 0.05))
		# bateu em mesa/móvel: escala se o jogador está lá em cima ou se empacou
		if not rastejando and _t_escalar <= 0.0 and ((acima > 0.3 and dist < 4.0) or _preso > 0.5):
			_t_escalar = ESPERA_ESCALAR
			_tentar_escalar(dir, acima)
	# vira para onde anda (ou para o jogador quando ataca)
	var olhar := dir
	if dist < (8.0 if conexao else 2.0) and is_instance_valid(alvo):  # o Curto corre de lado, encarando
		olhar = (alvo.global_position - global_position) * Vector3(1, 0, 1)
	if jogando or de_longe != Vector3.ZERO:
		olhar = (alvo.global_position - global_position) * Vector3(1, 0, 1) if is_instance_valid(alvo) else dir
	if ao_telefone:
		olhar = fone.olhar()
	if no_bote:
		olhar = conexao.dir_bote
		_preso = 0.0
	if vel_forcada != Vector3.INF and vel_forcada.length() > 0.1 and not no_bote:
		olhar = vel_forcada
	if olhar.length() > 0.05:
		var ang := atan2(-olhar.x, -olhar.z)
		rotation.y = lerp_angle(rotation.y, ang, 1.0 - exp(-8.0 * delta))
	# preso (empacou numa quina): dá um passo de lado
	if dir.length() > 0.1 and _ataque < 0.0 and dist > 1.5:
		if global_position.distance_to(_ultimo_pos) < 0.25:
			_preso += delta
		else:
			_preso = 0.0
			_ultimo_pos = global_position
		if _preso > 1.6:
			_preso = 0.0
			_ultimo_pos = global_position
			_desvio = Vector3(-dir.z, 0, dir.x) * (1.0 if randf() < 0.5 else -1.0)
			_t_desvio = 0.7


## Distância (no plano) em que esta criatura encosta no jogador; 0 = não encosta (morta, grudada na
## cara, ou um passa por cima do outro).
func raio_de_contato(j: Jogador) -> float:
	if morto or so_visual or collision_layer == 0:
		return 0.0
	var cap := _forma.shape as CapsuleShape3D
	var acima := j.global_position.y - global_position.y
	if acima > cap.height - 0.05 or acima < -Jogador.ALT_EM_PE:
		return 0.0
	return cap.radius + Jogador.RAIO


## Para ao encostar no jogador, sem empurrar nem subir nele.
func _nao_invadir(delta: float) -> void:
	var j := alvo as Jogador if is_instance_valid(alvo) else null
	if j == null:
		return
	var minimo := raio_de_contato(j)
	if minimo <= 0.0:
		return
	var d := (j.global_position - global_position) * Vector3(1, 0, 1)
	var dist := d.length()
	if dist < 0.01:
		return
	var contra := velocity.dot(d / dist) - maxf(dist - minimo, 0.0) / delta
	if contra > 0.0:
		velocity -= d / dist * contra


## Parada na janela, puxando as tábuas (quem conta o tempo e tira a tábua é a Barricadas).
func _arrancar_tabuas(delta: float) -> void:
	velocity.x = move_toward(velocity.x, empurrao.x, delta * 14.0)
	velocity.z = move_toward(velocity.z, empurrao.z, delta * 14.0)
	empurrao = empurrao.move_toward(Vector3.ZERO, delta * 10.0)
	move_and_slide()
	_vel_atual = 0.0
	var olhar := (na_janela - global_position) * Vector3(1, 0, 1)
	if olhar.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-olhar.x, -olhar.z), 1.0 - exp(-8.0 * delta))
	# braços: a mesma animação da patada, em ciclo (sem dano)
	_ataque = 0.0 if _ataque < 0.0 or _ataque >= 0.8 else _ataque + delta
	_ataque_acertou = true


## Sobe em cima do que está na frente, se lá em cima tem onde pisar. O limite é ALTURA_ESCALAR; com o
## jogador em cima de algo, vai um pouco além da altura dele (o teto da caminhonete pode estar no meio
## do caminho até o capô), sem passar de ALTURA_ESCALAR_MAX. Jogador num andar de cima não conta.
func _tentar_escalar(dir: Vector3, acima := 0.0) -> bool:
	var limite := ALTURA_ESCALAR
	if acima > 0.3 and acima < ALTURA_ESCALAR_MAX + 0.2:
		limite = clampf(acima + 0.7, ALTURA_ESCALAR, ALTURA_ESCALAR_MAX)
	var d := Vector3(dir.x, 0, dir.z).normalized()
	# recua um pouco antes de medir: a criatura pode estar com a cabeça embaixo do tampo da mesa
	var base := global_transform
	var recuo := d * -0.4
	if not test_move(base, recuo):
		base = base.translated(recuo)
	else:
		recuo = Vector3.ZERO
	var frente := d * 0.6 - recuo
	# o jogador em cima da mesa não conta como "parede" aqui: a exceção é posta em Horda.nascer
	return _medir_escalada(base, frente, limite)


func _medir_escalada(base: Transform3D, frente: Vector3, limite: float) -> bool:
	for h: float in [0.6, 0.85, 1.05, ALTURA_ESCALAR, 1.5, 1.8, ALTURA_ESCALAR_MAX]:
		if h > limite + 0.3:
			return false  # alto demais
		if test_move(base, Vector3(0, h, 0)):
			return false  # teto baixo
		var alto := base.translated(Vector3(0, h, 0))
		if test_move(alto, frente):
			continue  # ainda é parede nessa altura
		var pouso := KinematicCollision3D.new()
		if not test_move(alto.translated(frente), Vector3(0, -h - 0.1, 0), pouso):
			return false  # do outro lado é buraco
		if pouso.get_normal().y < 0.7:
			return false
		var subida: float = h - pouso.get_travel().length()
		if subida < DEGRAU * 0.8:
			return false  # é só degrau (o _subir_degrau cuida)
		if subida > limite:
			return false
		_esc_de = global_position
		_esc_ate = base.origin + frente + Vector3(0, subida + 0.02, 0)
		_escalando = 0.0
		_esc_dura = TEMPO_ESCALAR + TEMPO_ESCALAR_POR_M * subida
		_ataque = -1.0
		velocity = Vector3.ZERO
		return true
	return false


func _animar_escalada(delta: float) -> void:
	_escalando += delta
	var t := clampf(_escalando / _esc_dura, 0.0, 1.0)
	# primeiro sobe (braços apoiados em cima), depois passa a perna para a frente
	var sobe := ease(clampf(t / 0.6, 0.0, 1.0), 0.5)
	var vai := ease(clampf((t - 0.25) / 0.75, 0.0, 1.0), 1.6)
	var p := _esc_de.lerp(_esc_ate, vai)
	p.y = lerpf(_esc_de.y, _esc_ate.y + 0.04, sobe)
	global_position = p
	if t >= 1.0:
		_escalando = -1.0
		velocity = Vector3.ZERO
		_ultimo_pos = global_position
		_preso = 0.0


## Direção do próximo trecho do caminho até o alvo (malha de navegação da Horda; sem ela, reto).
func _rumo(alvo_p: Vector3, delta: float) -> Vector3:
	var pronto: bool = horda != null and horda.get("nav_pronta") == true
	if pronto:
		_t_rota -= delta
		if _t_rota <= 0.0:
			_t_rota = 0.35 + randf() * 0.2
			_agente.target_position = alvo_p
		# fora da navmesh (empurrado rente a uma parede): o ponto mais perto da malha pode estar do
		# OUTRO lado da parede, e aí o caminho atravessa a parede e a criatura empaca para sempre
		# (zumbi que não entrava no mapa). Volta para a malha do seu lado antes de seguir.
		_t_malha -= delta
		if _t_malha <= 0.0:
			_t_malha = 0.25
			_volta_malha = _voltar_para_malha()
		if _volta_malha != Vector3.ZERO:
			return _volta_malha
		var prox := _agente.get_next_path_position()
		var d := prox - global_position
		d.y = 0.0
		# o caminho não chega nele (jogador em cima de mesa, balcão...): perto, vai reto e escala
		var perto := Vector2(alvo_p.x - global_position.x, alvo_p.z - global_position.z).length() < 6.0
		if perto and _agente.get_final_position().distance_to(alvo_p) > 1.0 and absf(alvo_p.y - global_position.y) < ALTURA_ESCALAR_MAX + 0.2:
			d = Vector3.ZERO
		if d.length() > 0.05:
			return d.normalized()
	var r := alvo_p - global_position
	r.y = 0.0
	return r.normalized() if r.length() > 0.01 else Vector3.ZERO


## Segunda pintura por cima da pele (o raio X da Latência Zero); null tira.
func pintar_por_cima(tinta: Material) -> void:
	_malha.material_overlay = tinta


func tem_pintura_por_cima() -> bool:
	return _malha.material_overlay != null


## Direção para voltar para a navmesh do lado certo da parede (ZERO = está na malha).
func _voltar_para_malha() -> Vector3:
	var mapa := get_world_3d().navigation_map
	var perto := NavigationServer3D.map_get_closest_point(mapa, global_position)
	var fora := Vector3(perto.x - global_position.x, 0, perto.z - global_position.z)
	if fora.length() < 0.2 or absf(perto.y - global_position.y) > 1.0:
		return Vector3.ZERO
	var de := global_position + Vector3(0, 0.45, 0)
	var ate := Vector3(perto.x, global_position.y + 0.45, perto.z)
	var q := PhysicsRayQueryParameters3D.create(de, ate, 1, [get_rid()])
	if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return fora.normalized()  # malha logo ali, sem parede no meio: vai até ela
	# parede no meio: procura em volta um pedaço da malha do lado de cá (sem parede no caminho)
	var espaco := get_world_3d().direct_space_state
	var melhor := Vector3.ZERO
	var melhor_d := INF
	for raio: float in [1.0, 2.5, 4.5]:
		for k in 8:
			var ang := TAU * k / 8.0
			var amostra := global_position + Vector3(cos(ang), 0, sin(ang)) * raio
			var c := NavigationServer3D.map_get_closest_point(mapa, amostra)
			if absf(c.y - global_position.y) > 1.0:
				continue
			var dd := Vector2(c.x - global_position.x, c.z - global_position.z).length()
			if dd >= melhor_d or dd < 0.05:
				continue
			var q2 := PhysicsRayQueryParameters3D.create(de, Vector3(c.x, global_position.y + 0.45, c.z), 1, [get_rid()])
			if espaco.intersect_ray(q2).is_empty():
				melhor_d = dd
				melhor = Vector3(c.x - global_position.x, 0, c.z - global_position.z)
		if melhor != Vector3.ZERO:
			break
	return melhor.normalized()  # ZERO: não achou; a Horda traz de volta se empacar


## Mesmo truque do jogador: degrau baixo à frente, sobe nele.
func _subir_degrau(passo: Vector3) -> void:
	var frente := passo.normalized() * maxf(passo.length(), 0.3)
	if not test_move(global_transform, frente):
		return
	var alto := global_transform.translated(Vector3(0, DEGRAU, 0))
	if test_move(global_transform, Vector3(0, DEGRAU, 0)) or test_move(alto, frente):
		return
	var pouso := KinematicCollision3D.new()
	if not test_move(alto.translated(frente), Vector3(0, -DEGRAU - 0.05, 0), pouso):
		return
	if pouso.get_normal().y < 0.5:
		return
	var subida := DEGRAU - pouso.get_travel().length()
	if subida > 0.01:
		global_position.y += subida + 0.005
