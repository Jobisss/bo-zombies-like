# Armas da lootbox: design de cada uma

Data: 2026-12-16. Lista tirada do doc "Onda Final: qualidade de cada arma e 10 armas de lootbox"
(https://claude.ai/artifact/7Ku1yyrkLh5xFKuxTfoL99). Hoje são 9 armas; a 10ª vaga está aberta.

## Regras que valem para todas

- **Estilo:** caricatura fofa, cores pastéis, contorno grosso de HQ (nanquim #2A1B2E), sangue exagerado.
  Peças com chanfro e partes redondas, nada de "caixinha" (regra da EscoPTa).
- **Custo (GT 710):** cada modelo na mão com no máximo ~1.500 triângulos, malha única, até 4 cores
  (= 4 draw calls). Efeitos com partículas simples (quads, MultiMesh) e pool fixo.
- **Na mão:** a arma ocupa o canto de baixo à direita, como as de hoje. As de corpo a corpo andam
  com o braço inteiro (igual à Katana Fibra), não só com a ponta.
- **HUD:** cada uma ganha um tema de adesivo no hud_tiro.gd (cor, apelido e tipo de fita).
- **Caixa:** quando sai da Caixa da Bitonet, a arma gira dentro da caixa com uma etiqueta da raridade
  (comum cinza-creme, incomum menta, rara lilás, lendária dourada).

---

## 1. Lança-Chamas (rara)

Entrou em 24/12 no lugar do Grampeador, que saiu do jogo.

**Ideia:** um extintor de incêndio que faz o contrário. Segurar o gatilho solta um jato curto (7,5 m) que
passa por todo mundo na frente. Quem é pego queima por 3 s e passa o fogo para quem encostar.

- **Forma:** extintor vermelho deitado, com a corneta na ponta, chaminha piloto e manômetro. No rótulo,
  alguém riscou o APAGA de "APAGA FOGO" e escreveu BOTA (`scripts/modelo_lanca_chamas.gd`).
- **Tiro:** o tanque dura 10 s (100 de carga). O fogo não atravessa parede nem o escudo do Sargento Rebote.
- **Recarga:** o tanque vazio cai para trás e a mão encaixa outro; o ponteiro do manômetro sobe.
- **Fogo:** o jato é feito de bolas; em quem queima, o fogo corre pela pele (shader do `Zumbi`), sobe numa capa
  atrás do corpo com um contorno só e solta línguas pequenas. Tudo opaco e sem luz, por causa da GT 710
  (`scripts/fogo.gd`). As regras ficam em `scripts/lanca_chamas.gd`.
- **HUD:** adesivo laranja, apelido "BOTA", e o gás do tanque na fita.

## 2. Mouse Bumerangue (comum)

**Ideia:** mouse com fio que você arremessa; acerta na ida e na volta e sempre volta (munição infinita).

- **Forma** (`scripts/modelo_mouse_bumerangue.gd`): um mouse antigo gordinho. Os botões são duas cunhas
  grandes encaixadas no casco, com o vão escuro em volta, e afundam no clique; a rodinha gira.
- **Fio** (`scripts/corda_mouse.gd`): corda mole de poucos pontos, a mesma na mão e no ar. Faz uma volta e
  balança na mão, sai em espiral no arremesso e cai no chão na volta.
- **Cores:** mouse lilás, botões creme, rodinha menta, fio cinza-claro.
- **Tiro:** o braço faz um arremesso lateral e o mouse vai girando, com o fio esticando atrás
  em espiral. O mouse faz uma curva e volta.
- **Volta:** a mão abre e pega o mouse com um "clique" (o botão do mouse aperta ao pegar). Se
  ricochetear numa parede, ele volta torto e mais devagar.
- **No zumbi:** cada acerto deixa a marca de um cursorzinho de seta na pele por um instante.
- **HUD:** adesivo lilás, apelido "CLIQUE". Sem número de balas: a fita mostra um mouse na mão
  ou um mouse "fora" com uma setinha indo e voltando.
- **Som:** "clique-clique" na pegada e um zunido de giro.

## 3. Xícara Escaldante (incomum, id `cafeteira`)

**Rework de 24/12**, a pedido do Jobiss (a "Cafeteira de Pressão" era sem graça no visual e na função).
A ideia dele continua: a cafeteira na esquerda enche a xícara na direita e você joga, uma dose por vez.

**A qualidade dela:** cada xícara é uma escolha, **jogar** (derruba) ou **beber** (acelera você).

- **Forma** (`scripts/louca_cafe.gd`): xícara de gato bege com sono, orelhas na borda, rabo de asa e café
  escorrendo; na outra mão, uma cafeteira italiana vermelha. 2.440 triângulos.
- **Clique, jogar** (`scripts/efeito_cafe.gd`): a louça quebra, escalda uma vez só quem está a até 2,1 m
  (dano cheio no alvo, metade na beira) e todo mundo escorrega e fica 2,2 s de costas no chão. Quem está
  caído leva 35% a mais de dano de qualquer arma. Não queima aos poucos.
- **Poça:** fica 5 s; quem pisa escorrega, sem levar dano. Depois de levantar, 2 s de folga.
- **Botão direito, beber:** cafeína por 8 s: 25% mais veloz, 30% mais cadência e recarga 30% mais rápida, com
  qualquer arma. A mão treme. O tempo aparece num adesivo à esquerda, em cima das vantagens.
- **Quem não cai:** chefes, Sargento Rebote e quem está com o escudo do Curto. O Pesado levanta na metade do
  tempo; o Curto e quem rasteja só ficam tontos.
- **Recarga:** enche sozinha em 0,9 s, com a cafeteira embaixo da mira.
- **Ponto fraco:** pouco dano e uma dose por vez.
- **Sons:** `ferramentas/gerar_sons_cafe.py`.
- **Multiplayer:** o escorregão do convidado vai para o dono da sala, e de lá para todos.

## 4. Cabo de Rede Chicote (incomum)

**Ideia:** o plugue encaixa na criatura e ela passa a trabalhar para você por um tempo (`scripts/servico_chicote.gd`). Numa beirada, o cabo puxa você até lá. Alcance de 6 m.

- **Forma:** um cabo de rede grosso, enrolado na mão, com o plugue RJ45 transparente na ponta.
  Um alicate de crimpar fica preso no cabo como cabo de chicote.
- **Cores:** cabo azul-celeste, plugue transparente com os fiozinhos coloridos à mostra (laranja,
  verde, azul, marrom), punho do alicate amarelo.
- **Ataque:** chicotada de verdade (`scripts/cabo_chicote.gd`): o braço arma, o cabo vai para trás, a volta corre
  por ele até a ponta e estala com uma estrelinha, 0,29 s depois do clique. O cabo se enrola na criatura, pulsos
  verdes de "conectado" correm até ela, e ele volta serpenteando.
- **Trabalhando:** a criatura põe um capacete amarelo e caça as outras; o tempo que falta aparece em cima
  dela. Suas armas passam por ela. Quem apanha dela larga o jogador e revida por 3 s. O que ela mata rende os
  pontos de um abate. No fim do turno ela morre (também conta). Só com a equipe viva, a rodada acaba em 2,5 s.

  | | sem turbo | 1º turbo | 2º turbo |
  |---|---|---|---|
  | Ao mesmo tempo | 1 | 2 | 5 (o cabo pluga até 3 de uma vez) |
  | Tempo | 15 s | 18 s | 20 s |
  | Golpe dela (vida de uma criatura comum da onda) | 40% | 55% | 80% |

- **Sem vaga, ou num chefe:** a chicotada só machuca, e manda a equipe atacar aquele alvo ("PEGA!"). Chefes e
  as cópias do Nó Fantasma nunca são plugados; criatura com escudo do Curto ou do Nó também não.
- **Beirada:** se o alvo for uma beirada ou um ponto alto, o cabo puxa você até lá.
- **HUD:** adesivo azul-celeste, apelido "CONECTA". A fita mostra um ícone de rede com as
  barrinhas enchendo enquanto recarrega, e ao lado há um capacetinho por vaga da equipe.
- **Som:** estalo de chicote e um "tlec" de plugue entrando.

## 5. Latência Zero (rara)

**Ideia:** rifle de precisão; atravessa 5 criaturas em linha, tiro na cabeça vale 4 vezes.

- **Forma** (`scripts/modelo_latencia.gd`): rifle gordinho com cara de roteador. O cano é uma antena
  em gomos, duas anteninhas saem dos lados, há luzes que piscam e a luneta é um medidor de ping redondo
  virado para o jogador. Coronha de borracha arredondada.
- **No tiro:** o cano entra na luva, as anteninhas balançam e o ping estoura em 999 ms; ele volta a 0
  bem na hora em que dá para atirar de novo (na mão e na luneta).
- **Cores:** corpo menta, cano branco, luneta lilás com o visor creme, detalhes dourados.
- **Mira:** botão direito aproxima, a tela ganha uma moldura redonda com o "0 ms" piscando.
- **Tiro:** um traço reto e brilhante, branco-azulado, que fica no ar por 0,2 s atravessando
  todo mundo. Coice forte, a arma sobe e volta.
- **Recarga:** o ferrolho é uma tampinha de cartão SIM que você abre e troca.
- **No zumbi:** cada criatura atravessada mostra um "+1" de "pacote entregue"; tiro na cabeça
  explode o cérebro rosa em pedaços.
- **HUD:** adesivo menta, apelido "0 MS". A fita mostra os tiros como antenas de sinal.
- **Som:** "piu" agudo e limpo, seguido de um eco.

## 6. Fibra Laser (rara)

**Ideia:** feixe contínuo de fibra óptica; corta membros com muita facilidade. Esquenta e para
2 s se segurar demais.

- **Forma:** um carretel de fibra óptica preso no antebraço, com uma ponteira tipo caneta laser
  na mão. O cabo vai do carretel até a ponteira.
- **Cores:** carretel amarelo-manteiga, ponteira lilás, fibra rosa-neon que brilha.
- **Tiro:** um feixe rosa de miolo branco, com pulsos de luz correndo para o alvo e uma estrela onde
  bate (`scripts/feixe_laser.gd`). Na parede deixa um risco em brasa que esfria e vira carvão; em
  cadeira, monitor e vidro, empurra e estraga aos poucos.
- **Esquentar:** o carretel vai ficando vermelho e soltando fumaça. Ao superaquecer, a ponteira
  apaga e o carretel gira sozinho por 2 s esfriando.
- **No zumbi:** o feixe desenha uma queimadura na pele, que anda com o corpo e vai apagando
  (`scripts/corte_laser.gd`). Braço e perna caem com corte reto e brilho rosa na borda.
- **HUD:** adesivo rosa, apelido "LUZ". A fita é um termômetro que vai do menta ao vermelho.
- **Som:** zumbido contínuo que sobe de tom quando esquenta.

## 7. Teclado Mecânico (comum)

**Ideia:** taco corpo a corpo; a pancada acerta todo mundo na frente, e cada abate deixa você
10% mais rápido por 5 s (até +30%).

- **Forma:** um teclado comprido, segurado pela ponta com as duas mãos como um taco de beisebol.
  As teclas são grandes e redondinhas.
- **Cores:** corpo cinza-lilás, teclas creme, a barra de espaço menta e uma luz RGB de arco-íris
  correndo pela borda.
- **Ataque:** varrida larga de um lado para o outro, usando o braço inteiro. A cada pancada,
  2 ou 3 teclas voam (partículas) e se encaixam de volta sozinhas depois.
- **Bônus de velocidade:** a luz RGB corre mais rápido em cada nível de bônus (1, 2, 3).
- **No zumbi:** fica com a marca de teclas na cara ("QWERTY" ao contrário) por um instante.
- **HUD:** adesivo lilás com arco-íris, apelido "TECLA". A fita mostra 3 setinhas de velocidade
  que acendem com o bônus.
- **Som:** "tlec-tlec-tlec" de tecla mecânica no impacto.

## 8. Drone de Entrega BR Connect (rara)

**Mudou em 22/12/2026 (pedido do Jobiss):** o drone é um upgrade da Caixa da Bitonet, não uma arma.
Não ocupa lugar, decola sozinho do ombro quando tem criatura por perto, voa 40 s e recarrega 20 s.
O texto abaixo é o desenho original.

**Ideia:** você solta o drone e ele anda sozinho pelo mapa caçando e matando criaturas por 40 s.
Enquanto recarrega (20 s) só o drone fica indisponível; as outras armas trocam normalmente.

- **Forma:** um drone redondinho de 4 hélices com uma caixinha de entrega da BR Connect pendurada
  embaixo. A caixinha abre um alçapão de onde sai um canhãozinho.
- **Cores:** drone branco com detalhes laranja (cores da BR Connect), hélices transparentes,
  caixinha de papelão com o logo, luz verde em cima quando está caçando.
- **Na mão:** antes de soltar, você segura o drone na palma com as hélices girando devagar.
  Clique solta ele pra cima.
- **Em ação:** voa à altura da cabeça, vai atrás da criatura mais perto, para, mira e atira
  rajadas curtas (bolinhas laranja). Quando acaba a bateria, volta voando até você e pousa na mão.
- **Bateria:** um anelzinho de luz em volta do drone vai esvaziando.
- **HUD:** adesivo laranja, apelido "ENTREGA". A fita é uma bateria que esvazia em 40 s e
  enche de novo em 20 s.
- **Som:** zumbido de hélice e um "plim" de entrega a cada abate.
- **Custo:** o drone fora da mão é um objeto só, com até 800 triângulos; a IA usa a mesma navmesh
  das criaturas, mas voando reto entre os pontos.

## 9. Carimbo DEMITIDO (incomum)

**Ideia:** carimbo gigante de escritório numa mão só; a criatura carimbada explode em confete e
sangue 2 s depois e machuca quem estiver em volta.

- **Forma:** um carimbo de madeira grande, de cabo redondo, com a base de borracha escrita
  "DEMITIDO" ao contrário. Uma almofada de tinta presa no pulso.
- **Cores:** cabo marrom-claro, base vermelha, letras creme. Almofada roxa.
- **Ataque:** o braço sobe e desce com força (de cima pra baixo). Antes do golpe, o carimbo
  encosta rápido na almofada.
- **No zumbi:** aparece um carimbo vermelho "DEMITIDO" na testa ou no peito. A criatura treme,
  infla um pouco e estoura em confete colorido, sangue e papel picado.
- **HUD:** adesivo vermelho, apelido "TCHAU". A fita mostra uma almofada de tinta que enche de
  novo depois de cada carimbo (1 por segundo).
- **Som:** "TUM" de carimbo na mesa, depois um "pof" de confete.

---

## 10ª vaga

Aberta. A ideia que entrar aqui deve resolver um problema que as outras 9 ainda não resolvem
(por exemplo, defender uma janela ou ajudar quando você está sem pontos).

## Turbos e limite de armas (22/12/2026)

- **5 armas no máximo**, contando a Pistola RD, que nunca sai. A 6ª entra no lugar da que está na mão
  (com a pistola na mão, no lugar da última usada). A arma que saiu guarda o turbo dela.
- **1º turbo** (preço da máquina, 5000): dobra o dano e melhora algo da própria arma. **2º turbo** (25000):
  dano x1,5 em cima disso, uma **mecânica nova** (abaixo) e visual novo. Tudo em `Turbo.MELHORIAS`.
- Fogem da regra do dano: Metralhaping (x1,6 e x1,25, era forte demais) e EscoPTa (x2 e x0,7, porque vira automática).
- O 2º turbo libera o **ataque especial** (tecla G, com espera por arma): `EspeciaisArmas.FICHAS`.
- Modelos próprios do 2º turbo (`ModeloTurbo`) têm que rodar numa GT 710: até uns 5 mil triângulos, quase tudo
  calculado por vértice, cores lidas de uma paleta pronta. Malha e gravura vêm montadas de `dados/armas_turbo`:
  mexeu no modelo ou na textura, rode `ferramentas/assar_armas_turbo.gd` de novo.
- Mecânicas do 2º turbo (`MecanicasTurbo`; o dano extra não dispara outra mecânica):

| Arma | O que muda | Tecla G |
|---|---|---|
| Pistola RD | vira outra arma, toda de ouro (`scripts/modelo_pistola_ouro.gd`), automática em rajadas de 3 ao segurar o gatilho, 500 pontos por morte, com moedinhas saltando de quem morre | Febre do Ouro: dano x1,5 por 8 s |
| Metralhaping | vira o próprio Ping: boné, orelhas, olhos e três canos (`scripts/modelo_metralhaping_turbo.gd`), recarrega mais rápido | Flood de Ping: 3 s sem gastar bala |
| LutoGun | vira um caixão que atira, com um fantasminha na ponta, velas e lápide (`scripts/modelo_lutogun_turbo.gd`); quem morre vira alma e caça outra criatura | Último Adeus: por 10 s, 6 espíritos com os nomes da arma caçam sozinhos em até 16 m, atravessando parede (`scripts/espiritos_luto.gd`); cada batida é 2x o dano da bala, metade em chefe |
| BIATRIX | o canhão ganha um buraco negro preso numa gaiola no meio do cano (`scripts/modelo_biatrix_turbo.gd`); o tiro lança a bola, que abre um buraco negro por 0,75 s, puxa todos em caracol e estoura (`scripts/buraco_negro.gd`) | Buraco Verde: um buraco negro maior, de 6 s, que cresce e explode no fim; dura muito e fere pouco (0,4x + 0,9x do dano) |
| EscoPTa | automática, com tambor de 30 em forma de estrela e um megafone no cano (`scripts/modelo_escopta_turbo.gd`): o tiro sai aos gritos, em ondas de estrela, com estrelinhas no lugar do chumbo (`scripts/grito_estrela.gd`) | Tambor Sem Fim: 4 s sem gastar, cada tiro empurra e solta ondas bem maiores |
| Ping & Pong | viram duas pistolas de raio, com bobina de cobre, garras na boca e uma torrinha de Tesla (`scripts/modelo_pingpong_turbo.gd`); o raio acerta e salta para outra criatura com 60% do dano (`scripts/raio_saltador.gd`) | Partida Relâmpago: um raio salta 14 vezes entre as criaturas, cada vez mais rápido, e em cada uma outro cai do alto |
| Katana Fibra | vira uma katana vampira: um morceguinho na guarda e um canal que enche de sangue até o golpe forte (`scripts/modelo_katana_turbo.gd`); 3 de vida por criatura cortada (até 12), com as gotas voando para a lâmina (`scripts/gotas_sangue.gd`) | Onda de Fibra: um morcego cortante voa 16 m, 6 de vida por criatura (até 40) |
| Lança-Chamas | o extintor vira um dragão (`scripts/modelo_lanca_chamas_turbo.gd`); quem morre em chamas explode e deixa fogo no chão, e o fogo passa mais longe | Sopro do Dragão: 5 s de fogo azul, mais largo e mais longe, sem gastar o tanque, dano x1,5 |
| Mouse Bumerangue | o mouse vira um rato: focinho, dentes de ouro, orelhas que mexem, neon que corre e o fio como rabo (`scripts/modelo_mouse_turbo.gd`); no voo deixa um rastro de ponteiros, e a acertada fica numa caixa de seleção e sofre 40% a mais de tudo por 5 s (`scripts/selecao_mouse.gd`) | Selecionar Tudo: o ponteiro arrasta um retângulo sobre a horda, a janela pergunta "Excluir seleção?" e ele clica em "Sim"; quem morre se desfaz em arquivos |
| Xícara Escaldante | o gato acorda: xícara preta de olho arregalado e cafeteira de cobre com cúpula borbulhando e relógio de pressão (`scripts/modelo_cafeteira_turbo.gd`); quem cai derruba o vizinho e assim por diante, com metade do dano: STRIKE | Onda de Café: uma onda corre 14 m, leva e derruba todo mundo e deixa poças; metade do dano em chefe, que não sai do lugar (`scripts/onda_cafe.gd`) |
| Chicote | 5 criaturas trabalham para você, e o cabo pluga até 3 de uma vez | Briga Geral: por 10 s, todas as criaturas até 14 m (menos chefes) largam os jogadores e se batem; espera de 35 s |
| Latência Zero | vira um satélite espião: folha dourada, parabólica no cano, painéis solares e visor de radar (`scripts/modelo_latencia_turbo.gd`); com ela na mão as criaturas atrás das paredes aparecem acesas no mapa inteiro (`scripts/raio_x.gd`), o tiro atravessa qualquer parede (com metade do dano) e a luneta aproxima mais | Sinal Total: por 10 s o tiro atravessa paredes com 100% do dano e o raio X fica dourado |
| Fibra Laser | o carretel vira uma serra de luz e a caneta ganha um cristal preso em garras (`scripts/modelo_fibra_laser_turbo.gd`); o feixe leva três fibras trançadas e se divide para mais 2 (50%) | Corte Real: por 4 s o feixe não esquenta, atravessa tudo até 14 m e corta no lugar exato por onde passa (`scripts/corte_real.gd`): quem morre cai partido em dois (`scripts/corpo_partido.gd`), cadeira, monitor, vaso, caixote, palete, armário e sofá são fatiados (`scripts/corte_objetos.gd`) e a parede fica com o risco em brasa; móvel cortado volta na onda seguinte; metade do dano em chefe, que não é partido |
| Teclado | 3 teclas voam em quem está longe (50%) | Ctrl + Alt + Del |
| Carimbo | a explosão demite mais 2 que sobraram | Demissão em Massa |

- Visual (`VisualTurbo`): pintura leve no 1º turbo; no 2º, pintura animada e peças novas. Os amigos veem o mesmo
  (nível do turbo nos bits 5 e 6 do estado do jogador, `Partida`).
