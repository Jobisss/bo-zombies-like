# Onda Final (título provisório) — projeto Godot, versão 0.7

Montador de Mapa **em 3D com andares** + **estande de tiro** com bonecos de treino e as 7 armas ajustáveis.
Feito para Godot **4.3 ou mais novo** com o renderizador **Compatibility** (OpenGL 3.3), leve o bastante para a GT 710.

## Como abrir

1. Abra o Godot e clique em **Importar**, escolha o `project.godot` desta pasta.
2. Aperte **F5** para rodar. Abre o **menu principal**: Modo História, Multiplayer Endless e, rodando pelo editor, o Montador de mapas.
3. No Montador, clique em **Estande de tiro** para ir direto atirar. Ou aperte **F1** para entrar em qualquer mapa.

Para abrir direto no Montador, como antes, abra `scenes/main.tscn` e aperte **F6** (rodar esta cena).

## Curto

O roteador amarelo abre a onda 6 na História e no Endless. A partir daí pode ocupar 8% das vagas comuns. Ele liga um cabo num aliado a até 5,5 m, de preferência o Pesado. Chefes e outros Curtos ficam de fora, e cada aliado recebe no máximo um escudo.

- **Escudo:** enquanto o Curto vive, o protegido não leva dano nenhum, e acertar a bolha não dá pontos. Tiro no cabo, porta e parede não desligam. Matou o Curto: a bolha estoura e o protegido fica tonto por 0,95 s.
- **Corrida (3,8 m/s):** nunca anda reto. Sozinho vem em zigue-zague; ligado, corre de um lado para o outro em volta do protegido.
- **Bote (de 1,5 a 4 m):** ele se abaixa tremendo por 0,45 s e pula onde você vai estar se continuar andando. Tira 18. Desvio: mudar de direção quando ele pula, ou uma parede no meio. Depois de cair, fica 0,7 s parado: é a melhor hora de acertar.
- **Na cara:** 10% dos golpes que acertam (bote ou patada) deixam ele agarrado no rosto. A arma abaixa e o passo fica lento, mas os outros continuam batendo. Apertar **E** 10 vezes em 3,5 s arranca ele, que voa e fica 1,6 s de costas. Se o tempo acabar, ele morde (25) e pula fora. Um amigo pode atirar nele. Código: `scripts/curto_na_cara.gd`.

No multiplayer, todos precisam da mesma versão do jogo (`Rede.VERSAO`). O teste local com três jogadores usa a porta 24688 em loopback, sem anunciar a sala.

O círculo em volta da mira (`scripts/espiral_mira.gd`) mostra os apertos de E e também a recarga de qualquer arma.

Testes: `tests/teste_zumbis.gd` e `tests/teste_multiplayer.gd`. Fotos: `tests/_foto_curto.gd`, `tests/_foto_curto_mapa.gd` e `tests/_foto_curto_cara.gd`.

## Ramal

O telefonista de colete vermelho abre a onda 3 na História e no Endless. Da quarta em diante, tem 10% de chance por vaga comum. O fio do telefone é uma corda de verdade (`scripts/fone_ramal.gd`): balança, estica e cai no chão.

- **Ligação (de 2,8 a 7 m):** gira o fone em cima da cabeça, mira onde você vai estar se continuar andando (faixa e círculo no chão por 0,4 s) e lança. Pega quem está na faixa ou a até 2 m de onde o fone cai: tira 12 e puxa você até ele. Desvio: voltar para o outro lado ou correr quando o aviso aparece (parar não basta), agachar ou cobertura. Errou: o fone volta na cara dele, e nesse tempo ele leva x1,5.
- **Pula-corda (até 2,2 m):** anel vermelho no chão (3 m) e ele vem atrás de você com o fone girando rente ao piso. Tira 24. Desvio: pular ou correr; andar para trás não basta. Quem foi puxado pega um em seguida.
- **Tiro no peito ou no fio** corta a preparação e solta quem está preso (um amigo também solta).
- **Desmembra como os outros:** o fio e o fone contam como braço esquerdo; sem ele, só resta a patada.

Testes: `tests/teste_ramal.gd`, `tests/teste_desmembrar.gd` e `tests/teste_multiplayer.gd`. Fotos: `tests/_foto_ramal.gd` e `tests/_foto_ramal_mapa.gd`.

## Gerar o jogo para baixar

O `export_presets.cfg` já tem o Windows pronto: no Godot, **Projeto > Exportar > Windows > Exportar projeto** (na primeira vez ele baixa os modelos de exportação). Saem dois arquivos que andam juntos: `OndaFinal.exe` (o motor) e `OndaFinal.pck` (o jogo, com mapas e falas dentro). O jogo não vai dentro do `.exe` porque isso faz antivírus acusar vírus à toa. Pelo terminal: `godot --headless --path . --export-release Windows OndaFinal.exe`.

Quem joga junto precisa da mesma versão: mudou mapa, arma ou rede, publique outra.

## Sargento Rebote

Chefe só do Endless, da onda 25 em diante. Divide as vagas de chefe com o Nó Fantasma e o Encarregado, sem mudar o tamanho da horda. Código e números em `scripts/sargento_rebote.gd` (constantes no topo).

- **Escudo**: bate duas vezes na placa, levanta e avança virando devagar para você. Tiro na placa volta para onde você vai estar (até 20 de dano a cada 0,4 s). Katana, Teclado e Mouse também batem nela pela frente. Corra em volta e acerte as costas.
- **Bumerangue** (2,5 a 12 m): a faixa âmbar no chão mostra o caminho e trava 0,35 s antes. Ele mira onde você vai estar, para girando na ponta, mostra a curva e volta. 22 de dano em cada trecho. Mude de direção ou agache. Sem o escudo, o corpo fica aberto.
- **Salto** (alvo a mais de 10 m): o círculo vermelho enche até a hora do impacto (32 de dano, raio 2,2 m). Depois corre uma onda até 5,5 m (14 de dano): pule.
- **Fúria** (30% da vida): ruge parado por 1,1 s, corre 30% mais e o intervalo entre golpes cai de 4 para 2,4 s.

Teste: `tests/teste_rebote.gd` (3 cópias do jogo). Fotos: `tests/_foto_rebote.gd` (poses) e `tests/_foto_rebote_mapa.gd` (cada golpe no térreo).

## Objetos que reagem

Tiro, facada, explosão e o E dos utilitários mexem com os objetos do mapa (`scripts/reacoes.gd`):

- **Luminária**: quebra e a luz dela some do chão e das paredes; as pendentes balançam (2 tiros). Voltam todas na onda seguinte.
- **Vidro**: trinca onde o tiro pegou e estoura com 85 de dano ou explosão. O tiro passa por cima do que sobrou; quem anda ainda esbarra. A porta da Recepção só trinca.
- **Geladeira e frigobar** abrem acesos, a **impressora** cospe papel, a **cafeteira** solta vapor, os **racks** soltam faísca, os **carros** disparam o alarme com os faróis; armário, caixa e sofá balançam.
- **Plantas** desviam do jogador (`V_PLANTA` em `catalogo.gd`) e o **vaso** quebra com tiro ou explosão. Os **monitores** passam por 16 programas diferentes, cada um no seu (`telas_vivas.gd`, desenhos em `ferramentas/textura_telas.py`).

A luz sai dos objetos: `scripts/luz_objetos.gd` tem a cor e o alcance de cada um (assada, sem custo por quadro).
No multiplayer cada PC vê as próprias quebras. Sons: `ferramentas/gerar_sons_props.py`; desenhos: `ferramentas/textura_luminaria.py`, `textura_comida.py` (geladeira) e `textura_patio.py` (estacionamento do Pátio, peças em `modelos_estacionamento.gd`).
Teste: `godot --headless --path . -s tests/teste_reacoes.gd`; fotos: `tests/_foto_props.gd`.

## Opções, controles e avisos

- **Opções** (menu e Esc): mouse, campo de visão, tremor, som, tela cheia e nitidez. `scripts/opcoes.gd` tem os valores padrão e o que cada um aplica; a tela é `tela_opcoes.gd`. Fica em `user://opcoes.cfg`.
- **Som novo**: todo `AudioStreamPlayer` precisa de `bus = Opcoes.EFEITOS` (ou `MUSICA`), senão o volume da tela não vale para ele. Canais em `default_bus_layout.tres`.
- **Aviso de "E: ..."**: `AvisoAcao` (`aviso_acao.gd`). Escreva em `text` no formato `E: fazer algo  (900 pts)` e diga em `pode` se dá para fazer; tecla, preço e moeda são desenhados sozinhos.
- **Fileira de armas** ao trocar: `hud_armas.gd`. **Teclas**: `tela_controles.gd` (tecla nova entra aqui). **Dicas** do carregamento: `tela_carregando.gd`.

Teste: `godot --headless --path . -s tests/teste_interface.gd`; fotos: `tests/_foto_interface.gd`.

## Multiplayer Endless

Até **4 jogadores** no térreo novo (`terreo_expandido`), sem história: ondas até todo mundo cair.

- **Criar a sala:** escreva seu nome e escolha *Pela internet* (dá um código para passar aos amigos; precisa do servidor de salas, ver `servidor/README.md`) ou *Na rede local* (PCs na mesma rede; a sala aparece sozinha na lista dos outros).
- **Entrar:** escreva o código, ou clique na sala da lista. Na rede local também vale o IP do dono.
- **Personagens:** Bia, João, Coronel, Gustavo, Salgadinho, Gabi, Renatinho e Fabiano, um de cada por sala. Todos ficam prontos e o dono começa. Depois que começa ninguém mais entra.
- **Vida:** quem zera a vida cai e tem 30 s para um amigo levantar (**segurar E** perto dele por 3 s). Se ninguém chega, assiste até a próxima onda. Todos no chão = fim de jogo, com placar. As vantagens só se perdem quando ninguém levanta a tempo; cair e ser levantado não tira nada.
- **De cada um:** pontos, armas, munição, vantagens e a própria abertura da Caixa da Bitonet. **De todos:** portas (quem paga abre para o grupo), tábuas das janelas, lugar da caixa e criaturas.
- **Gato:** muda de lugar a cada onda, sempre em cima de um móvel de uma área aberta, e fala só de vez em quando (no mínimo 28 s entre as falas): perto dele, onda nova, chefe, porta aberta, pouca vida. As falas ficam em `dados/dialogos/gato_endless.txt`, os tempos em `scripts/gato_endless.gd`. Não atrapalha tiro nem criatura. Teste: `tests/teste_gato.gd`.
- Cada jogador a mais aumenta a onda em 90%, a vida das criaturas em 10% e o máximo de criaturas vivas ao mesmo tempo em 5 (24 sozinho, 39 em quatro). A roda de armas não deixa o tempo lento e o Esc não pausa. As teclas de teste (H, Z, N, P, F1, F2) ficam desligadas, como no Modo História: elas só valem no jogo aberto pelo Montador.

Portas usadas na rede local: UDP 24680 (jogo) e 24681 (achar salas). Se o Windows perguntar, libere o Godot em redes privadas.

**Como funciona:** o código está em `scripts/rede/`. O PC do dono move as criaturas (`HordaRede`); nos outros elas são cópias (`ZumbiRemoto`) que aceitam o tiro na hora e contam ao dono o que mudou, então arma nova funciona sem código de rede. `Partida` tem todas as mensagens; `Rede` cuida da sala.

**Testar com 3 cópias no mesmo PC:** `godot --headless --path . -s tests/teste_multiplayer.gd`.

### Mapa Referência 1 otimizado

Abra `sala1_referencia_otimizada` na lista do Montador e aperte **F1** para começar na sala das estações. O mapa usa a ambientação PS1 pastel na sala, na copa, nas escadas e no andar inferior. No teste, o mundo 3D é renderizado a 360 px de altura e o HUD acompanha a resolução da janela. Os trilhos mantêm a posição e a abertura de cada spot com menos geometria no corpo e na lente.

Para comparar as duas versões em 1280 × 720 no renderizador Compatibility, execute no diretório do projeto com o Godot em janela:

```powershell
godot --path . --resolution 1280x720 --disable-vsync --audio-driver Dummy -s tests/medir_sala1.gd -- sala1_referencia sala1_referencia_otimizada
```

O teste mede oito pontos fixos no tipo de luz salvo em Opções. Para cada vista, informa FPS médio, o percentil 95 do tempo de quadro e os picos de draw calls e triângulos. A meta de 60 FPS corresponde a 16,67 ms por quadro. Acrescente `--capturas` depois dos nomes para salvar as imagens em `.godot/`.

## Diálogos e cenas

O jogo abre no **mapa 1** (`sala1_referencia_otimizada`), o andar da Referência Digital, que é um **cenário de conversa**: no teste (F1) você só anda e conversa, sem armas, pontos nem criaturas (as portas pagas ficam abertas).

**A história:** você acorda dormindo na mesa, com o Coronel em pé te olhando (no fim da conversa ele volta andando para a mesa dele). Os colegas trabalham sentados cada um no seu lugar da mesa comprida: do seu lado a **Bia** (regata marrom), o João e o Coronel; do outro lado, perto do ar-condicionado, o Gustavo e o Salgadinho. A **Bia** diz que a **Gabi** está te procurando no andar de baixo (passe a recepção e desça a escada de ferro). A Gabi conta que o **Fabiano** pediu para pegar uma coisa com o **Renatinho**, na sala do NOC. O Renatinho te olha, fala que o mundo está mudando e para você escolher certo, e te dá uma chave. O Fabiano fica na sala ao lado da Gabi, sem tranca: quem vai nele antes ouve "já trouxe o que eu pedi?". Com a chave entregue, a tela fica verde (cena "Matrix"): o Ping está em perigo, foi mandado para outra dimensão onde aconteceu um apocalipse zumbi lipedêmico, a Lipedemia, e o Fabiano te dá a escolha. **Aceitar** deixa a tela branca e leva para o mapa 2 (`referencia_terreo`), onde o combate começa. **Recusar** te leva de volta para a sua mesa; falando com o Fabiano de novo, a escolha volta. O gato perto das mesas ensina os controles e dá dica de para onde ir.

Na conversa: **E**, **Espaço**, **Enter** ou clique passam a fala (a primeira vez completa o texto). Nas perguntas, **↑ ↓** ou **W S** escolhem e **E** confirma, ou aperte o **número** da opção. **Esc** pula a cena.

### Montar no Montador (categoria **Cena** do catálogo)

| Peça | O que faz no jogo |
| --- | --- |
| Pessoa (conversa com E) | Personagem parado. Perto e olhando para ele: "E: falar com <nome>". Tem 5 cores de roupa (Variante). |
| Pessoa de cabelo comprido | Igual à Pessoa, com cabelo comprido. |
| Pessoa sentada trabalhando | Já vem com a cadeira (não ponha a cadeira do mapa embaixo: ela é solta e sai rolando). O +Z aponta para a mesa. |
| Porta trancada | O rótulo é a **marca** que abre (ex.: `chave_fabiano`). Sem ela, E toca `<marca>_trancada.txt`; com ela, a porta afunda e abre. |
| Gato (conversa com E) | Igual à Pessoa, no tamanho de um gato. |
| Objeto de cena (E examina) | Cubinho azul que some no jogo. Ponha em cima ou na frente de qualquer móvel: "E: examinar". |
| Área de cena | Caixa amarela que some no jogo. Entrou nela, a conversa abre sozinha (uma vez só). |

O **rótulo** da peça é o nome do diálogo: rótulo `fabiano` abre `dados/dialogos/fabiano.txt`.
Para um mapa virar cenário, marque **⚙ Opções → Cenário de conversa (sem combate)** e salve. As peças de Cena também funcionam nos mapas de combate.

### Escrever os diálogos

Cada cena é um arquivo de texto em `dados/dialogos/` (o resumo também está em `dados/dialogos/LEIA-ME.txt`):

```
Fabiano: Ainda aqui?                 fala (o lado vem do personagens.json)
Fabiano (direita): Oi.               força o lado do retrato
Fabiano [serio]: Não sei.            usa a foto dados/retratos/fabiano_serio.png
: Choveu a noite toda.               narração, sem retrato
- O que é? -> fabiano_explica        opção da fala de cima: vai para outra cena
- Deixa pra lá                       opção que só continua
@uma_vez / @repetir                  toca uma vez só / toda vez
@depois mapa referencia_terreo       no fim, abre esse mapa e começa o jogo nele
@depois cena outra_cena              no fim, emenda outra cena
@aviso olhar a tela                  troca o "E: examinar"
@marca chave_fabiano                 guarda uma marca da história (quando a cena começa)
@se chave_fabiano -> outra           se tem a marca, toca outra cena no lugar desta
@se_nao falou_gabi -> outra          se NÃO tem a marca, toca outra cena
@depois inicio                       no fim, tela preta e volta para o Início do jogador
@efeito matrix                       chuva de letras verdes durante a cena
@efeito acordar                      começa de olho fechado, sentado, e abre os olhos
@olhar coronel                       vira o jogador para a peça com esse rótulo
```

**Colegas:** Bia, João, Coronel, Gustavo e Salgadinho (`dados/dialogos/personagens.json`; rótulo e arquivo `.txt` usam a chave: `bia`, `joao`, `coronel`, `gustavo`, `salgadinho`). A Pessoa sentada trabalha sozinha no lugar dela (digita, mexe a cabeça, às vezes gira a cadeira) e gira a cadeira para você quando conversa; uma Pessoa em pé com o mesmo rótulo de uma Pessoa sentada vai andando sentar no fim da conversa em que fala (`scripts/lugares_npc.gd`). Fotos: `godot --path . --resolution 1280x720 -s tests/_foto_lugares.gd`. As pessoas usam os modelos 3D animados de `dados/npcs`, escolhidos pelo rótulo em `scripts/pessoa_npc.gd` e gerados por `ferramentas/animar_npcs.py` no Blender. Listas do que existe e do que falta: `docs/animacoes.md`, `docs/sons.md` e `docs/creditos.md`. Num diálogo, `@gesto renatinho entregando` e `@som chave` valem para a fala da linha de baixo.

**Fotos dos personagens:** ponha um PNG (quadrado, 256 × 256 por exemplo) em `dados/retratos/<nome>.png`: `fabiano.png`, `gato.png`, `voce.png`. Para expressões, use `fabiano_serio.png` e escreva `Fabiano [serio]:`. Sem foto aparece a inicial na cor do personagem.
O nome bonito, a cor e o lado padrão de cada personagem ficam em `dados/dialogos/personagens.json`.
O código está em `scripts/cenas.gd` (peças, gatilhos, leitura dos arquivos) e `scripts/dialogo.gd` (a caixa na tela). Teste automático: `godot --headless --path . -s tests/teste_cenas.gd`.

## Tela cheia (importante no Godot 4.4 ou mais novo)

Nesses Godot o jogo roda **dentro da aba Game do editor**, e aí a tela cheia não funciona (a janela é do editor).
Para usar tela cheia: na aba **Game**, abra o menu **⋮** e desligue **Embed Game on Next Play**, depois rode de novo com F5.
O jogo abre em janela própria e **F11** ou **Alt+Enter** funcionam. Se apertar F11 com o jogo embutido, aparece um aviso explicando isso.

## Estande de tiro (modo de teste)

| Tecla | O que faz |
| --- | --- |
| Botão esquerdo | Atira (semi = 1 por clique, automática = segurar) |
| Botão direito | Mira (zoom, menos dispersão, anda mais devagar) |
| R | Recarrega (a escopeta põe 1 cartucho por vez e dá para atirar no meio) |
| F | Faca (150 de dano, perto) |
| 1 a 6 ou roda | Troca de arma |
| F2 | Abre o painel de ajuste das armas (solta o mouse) |
| N | Voo livre: atravessa paredes para analisar o mapa por dentro (Espaço sobe, Ctrl desce, Shift rápido) |
| WASD, Shift, Espaço | Anda, corre, pula |
| Esc ou F1 | Volta ao Montador (Esc fecha o painel F2 primeiro) |

**Bonecos:** 150 de vida, cabeça leva dano dobrado, caem e levantam em 2 s. O boneco de calça lilás anda de um lado para o outro.
Eles também estão no catálogo (aba Jogabilidade), então dá para colocar bonecos em qualquer mapa seu.

**Sensação do tiro:** arma na mão com chute e balanço, clarão no cano, tremor de tela, rastro de bala, marcas na parede,
sangue reativo (veja abaixo), número de dano, hitmarker (branco = corpo, amarelo = cabeça, vermelho = abate) e uma micro pausa no abate com tiro na cabeça.

### Sangue reativo

Cada acerto calcula a direção do tiro (de onde você está até o ponto onde a bala pegou) e:
- lança dezenas de gotas que voam para cima e para frente, na direção da bala (umas poucas voltam para o seu lado);
- cada gota que cai vira uma manchinha no chão; se tem parede logo atrás do zumbi, o sangue gruda nela;
- deixa uma poça esticada no chão, apontando para longe de você, que cresce na hora. No abate sai o triplo e uma poça grande embaixo do corpo.

No painel **F2** tem **Sangue: 0% a 200%** (0 desliga) e **Confete no lugar do sangue**. Fica salvo no PC (`user://opcoes_sangue.cfg`).
Leve para a GT 710: as gotas e as manchas são 2 MultiMesh (2 chamadas de desenho no total), sem física de verdade, no máximo 2 raios por acerto,
até 640 gotas no ar e 512 manchas (as mais velhas somem quando passa disso). O código está em `scripts/sangue.gd`;
as formas das manchas estão em `dados/sangue/manchas.png`, geradas por `ferramentas/gerar_sangue.py`.

### Ajustar as armas (F2)

Cada arma tem dano, cadência, pente, recarga, bagos, dispersão (quadril e mirando), abertura por tiro, recuo vertical e lateral,
volta do recuo, chute da arma, tremor da tela, alcance, atravessar bonecos e raio de explosão.
Mexa nos controles e atire na hora para sentir. **Salvar armas** grava em `dados/armas.json`.
Se quiser me mandar os números para eu ajustar junto, é só mandar esse arquivo.

As 5 armas, nas teclas 1 a 5: Pistola RD, Metralhaping, LutoGun, BIATRIX e EscoPTa (escopeta de bomba vermelha com estrelas). Todas têm modelo próprio.
As armas antigas feitas de caixinhas (Escopeta da Copa, Rifle Firmware e Caça-Bug) saíram. O modelo da EscoPTa fica em `scripts/modelo_escopta.gd`.
O visor da LutoGun começa em Kevin e passa ao próximo nome da lista a cada abate dessa arma. Ela é a de pente grande (64) e pouca precisão, no estilo da PP-Bizon.
A BIATRIX dispara uma carga de energia por recarga, com dano em área e um impacto verde.
Os sons são provisórios, gerados por `ferramentas/gerar_sons.py`; troque qualquer `.wav` em `dados/sons/` mantendo o nome.

## Controles do Montador

O Montador abre na **vista 3D**. **V** troca para a vista de cima e volta.

A tela tem três partes:
- **Barra de cima**: nome do mapa, Salvar, lista de mapas salvos (escolher abre), **▶ Testar**, o andar atual com ▼ ▲, vista, Voar, **⚙ Opções** e **? Teclas (F2)**.
- **Esquerda**: ferramentas, grade, desfazer e o **catálogo** inteiro numa lista só (Estrutura, Escritório, Iluminação, Jogabilidade), com busca.
- **Direita**: propriedades da peça do pincel ou da seleção. Some quando não tem nada para editar.
- **⚙ Opções** guarda o que se usa pouco: mover o mapa inteiro de andar, limpar tudo, andar de cima fantasma, paredes transparentes, sombras, luz, estande e tela cheia. **Esc** fecha a janela.
- Ao abrir um mapa, a câmera vai sozinha para o andar com mais peças e mira o meio delas.

### Ferramentas (botões no topo do painel ou teclas 1, 2, 3)

**1 Colocar**: coloca a peça escolhida no catálogo.
- Clique coloca, arrastar repete.
- **Shift + arrastar preenche**: com piso/laje/mesa, cobre a área inteira; com parede, faz uma fila (ela gira sozinha para acompanhar o arrasto).
- Botão direito apaga (arraste para apagar várias). A peça sob o mouse fica vermelha.
- **Pousar em cima**: com o mouse sobre o tampo de uma mesa, bancada etc., a peça vai para cima dela (teclado na mesa, monitor na bancada). A linha de baixo mostra "pousa em X m". Liga e desliga com **H** ou na caixinha do painel.
- **Ímã** (caixinha no painel ou tecla **J**, ligado por padrão): a peça encosta sozinha na borda ou no canto da peça vizinha mais perto (até 50 cm), em X e em Z, ao colocar e ao arrastar (Alt segurado arrasta sem ímã). Paredes e móveis grudam na borda de fora dos pisos. Parede chegando perto de outra fecha o canto certinho. As emendas do piso embaixo não puxam paredes nem móveis.
- **Alças de tamanho**: selecione uma peça sozinha e aparecem alças em cima dela. Quadrado amarelo (canto) estica largura e fundo juntos, bolinha amarela (meio da borda) estica um lado só, bolinha azul (acima do meio) muda a altura. O lado oposto fica parado, o tamanho aparece ao lado do mouse, e a borda gruda na peça vizinha (ímã). Segure **Alt** para esticar sem ímã. Ctrl+Z desfaz.
- **Grade** (menu no painel ou tecla G): 1 m, 50 cm, 25 cm, 10 cm, 5 cm, **livre** (sem encaixe) e 2 m. Com grade fina, Q / E sobem de 5 em 5 cm.
- **P** (conta-gotas): o pincel vira a peça que está sob o mouse, com o mesmo tamanho, cor e giro.

**2 Selecionar**: mexe no que já está no mapa.
- Clique escolhe uma peça; Shift+clique soma mais. Arrastar no vazio faz uma caixa de seleção.
- Arrastar a peça selecionada move (encaixa na grade). Q / E sobe e desce.
- R gira 90°, Shift+R gira 15° (em volta do centro da seleção).
- Del ou X apaga. Ctrl+A seleciona o andar todo.
- **Carimbo:** selecione as peças (ex.: 2 monitores já angulados) e aperte **Ctrl+C** (ou o botão "Copiar (carimbo)"). O grupo vira o pincel: ele segue o mouse e **cada clique coloca o grupo de novo**, mantendo os ângulos e as distâncias entre as peças. Ele também pousa em cima das mesas. R ou Shift+roda giram o grupo inteiro. **Esc** sai do carimbo. Ctrl+V carimba uma vez.

### Girar

- **R** gira no passo escolhido no painel (90°, 45°, 15°, 5° ou 1°); **Shift+R** gira para o outro lado. Os botões ⟲ ⟳ fazem o mesmo.
- **Shift + roda do mouse** gira de 15 em 15°; **Ctrl + roda** gira de 1 em 1°. O ângulo aparece ao lado do mouse.
- No campo **Giro** do painel dá para digitar o ângulo exato.
- Vale para a peça que você vai colocar, para a seleção (gira em volta do centro dela) e para o carimbo.

**3 Sala**: arraste um retângulo e ela cria o piso por dentro e as paredes em volta (medidas de 2 em 2 m). No andar de cima, o piso vira laje. Se a peça escolhida for uma parede, a sala usa a mesma variante e cor dela.

### Propriedades (painel)

Valem para o pincel (o que você vai colocar) ou para todas as peças selecionadas:
- **Variante**, **Cor** (qualquer cor; "Normal" volta à cor original), **Giro** em graus.
- **Tamanho** em metros (largura, altura, fundo). Dá para fazer parede de 4 m, mesa comprida, piso 6×6... A colisão acompanha. "1:1" volta ao original.
- **Preço** e **rótulo** para portas, armas, Baú e máquinas.

### Segurança

- **Ctrl+Z desfaz e Ctrl+Y refaz** (até 120 passos). "Limpar tudo" também dá para desfazer.
- **Salvamento automático** a cada 2 minutos em `mapas/_autosave.json`. Ao abrir outro mapa sem salvar, o atual vai para `mapas/_antes_de_abrir.json`.
- Um `*` no começo da linha de baixo da tela quer dizer que há mudança não salva.

### Câmera e teclas gerais

| Tecla | O que faz |
| --- | --- |
| Botão do meio (ou Alt + esquerdo), arrastando | Gira a câmera |
| Shift + botão do meio, arrastando | Arrasta a vista |
| Z / C | Gira a câmera 45° |
| WASD ou setas (Shift: rápido) | Move a vista |
| Roda do mouse | Zoom |
| F | Centraliza na seleção (ou no mouse) |
| V | Vista 3D ou de cima |
| Shift+E / Shift+Q | Sobe / desce um andar |
| Q / E | Ajuste fino da altura em 0,25 m (monitor sobre a mesa = 0,75) |
| T | Troca a variante |
| G | Grade: 1 m, 50 cm, 25 cm, 10 cm, 5 cm, livre, 2 m |
| H | Liga / desliga pousar em cima de outras peças |
| F1 | Entra no mapa em primeira pessoa, com as armas (o giro do "Início do jogador" define para onde você olha) |
| F11 ou Alt+Enter | Tela cheia (veja o aviso acima) |
| Ctrl+S | Salva |

### Andares

Cada andar tem 3 m (a altura da parede). Térreo = 0 m, 1º andar = 3 m, 2º andar = 6 m, até 5 andares.
Quando você está num andar, tudo o que fica acima dele some no Montador, para dar para ver e editar por dentro. No teste (F1) aparece tudo.

Peças novas na aba Estrutura:
- **Laje 2×2**: o piso do andar de cima (também vira o teto de baixo). É sólida, dá para andar em cima.
- **Escada 2×6**: sobe 3 m (um andar) para a frente da peça. Gire com R. No andar de cima, deixe sem laje os 3 quadrados em cima da escada. Se mudar o tamanho dela, ajuste **Degraus** no painel (ele mostra a altura de cada degrau; uns 17 a 25 cm fica natural).
- **Guarda-corpo 2 m**: grade de vidro para a beira do buraco da escada.

Exemplo pronto: abra o mapa **dois_andares** (escreva o nome no campo Mapa e clique em Abrir). Tem uma sala com escada, o 1º andar e bonecos lá em cima.

#### Subsolo (escada que desce)

Do térreo, Shift+Q desce para o **Subsolo 1** (-3 m), **Subsolo 2** (-6 m) e **Subsolo 3** (-9 m). Para cima vai até o **9º andar** (27 m). Para mudar o mapa todo de andar (ex.: o que você fez no térreo vira o 3º andar), use **⚙ Opções > Mapa inteiro** (Ctrl+Z desfaz). Assim o mesmo térreo pode ter uma escada que sobe e outra que desce.
- No subsolo, o chão de fora some no Montador para dar para ver lá embaixo.
- Para descer: vá ao Subsolo 1 e coloque a **Escada** lá. Ela sobe até o térreo, e o chão de fora ganha um buraco sozinho em cima dela. Regra: a escada abre o chão de fora quando o topo dela fica a menos de 2,3 m abaixo do 0 (quem sobe bateria a cabeça). Escada inteira lá embaixo, entre dois subsolos, não abre.
- O piso do subsolo pode ser **Laje** ou **Piso**: os dois são sólidos.

O **Piso 2×2** é sólido: dá para fazer degraus com ele (suba cada um com E). O jogador sobe sozinho degraus de até 40 cm, sem pular.

### Câmera dentro das salas

- **Paredes transparentes (K, ligado de começo)**: as paredes entre a câmera e o centro da vista ficam quase invisíveis e o clique passa por elas. Centralize na sala (F ou arrastando com Shift+meio) e as paredes da frente somem.
- **Câmera livre (M)**: a câmera vira um "voo" por dentro do mapa. Segure o botão do meio (ou Alt+Esq) para olhar, WASD anda para onde você olha, Z/C desce/sobe, a roda vai para a frente/trás, Shift acelera. F leva a câmera para perto da seleção. M de novo volta à câmera que gira.
- Dá para chegar mais perto com a roda (até 1,5 m do centro).

### Ver o andar de cima

Num andar de baixo, o andar de cima some para você ver por dentro. Com **U** (ou "Andar de cima" no painel) ele aparece como um **fantasma azul translúcido**: escondido, fantasma fraco ou fantasma forte. O fantasma não pode ser clicado, e no teste (F1) tudo aparece normal.

### Balcão com frigobar

Peça nova em **Escritório**: balcão de 2,26 × 0,92 m com tampo de pedra, ponta direita arredondada,
frigobar preto à esquerda, 3 gavetas no meio e uma porta à direita. A frente é o lado das gavetas.
Cores: bege acinzentado, cinza claro e branco gelo (a textura do painel também funciona nele).
Também tem o **Balcão com armário**: igual, mas com uma porta no lugar do frigobar.

### Rack de servidores

Peça nova em **Escritório**: rack 19" de 0,68 × 0,96 × 2 m, com 4 colunas, laterais abertas, fundo perfurado,
gavetas de servidor (2U, 3U e 4U) com grade, fechadura e uma luzinha pastel cada, porta de vidro com moldura,
rodinhas e pés niveladores. A frente é o lado da porta. Cores da armação: preto, grafite e branco gelo.
O **Rack de servidores (aberto)** é igual, mas com a porta aberta para a direita e uma gaveta puxada nos trilhos.
Fotos de conferência: `tests/_foto_rack.gd` (mesmo uso do `_foto_luz.gd`).

Outros móveis em Escritório: **Mesa de vidro com cavaletes** (1,4 × 0,7 m, cavaletes pretos com 2 prateleiras),
**Cadeira alta cromada** (encosto alto de gomos, base cromada de 5 rodinhas) e **Cadeira de couro com costura**
(concha de couro gasto, base de trenó preta). **Ar-condicionado split**: passe o mouse na parede e ele gruda na face dela (veja "Peças de parede").
**Cortina rolô** (fechada, meio aberta ou aberta; cinza, preta, bege ou branca): também gruda na parede ou no vidro. Em Estrutura tem a **Parede perfurada 2×3**, com furos redondos de 8 cm a cada 10 cm; pelos furos aparece a cidade à noite "lá fora" (foto em `dados/texturas_pecas/vista_cidade_noite.png`, que mexe com a câmera como paisagem longe; troque o arquivo para mudar a vista)
que dá para ver através.

As texturas próprias das peças ficam em `dados/texturas_pecas` (laminado, pedra, metal escovado e couro).

### Iluminação

Aba **Iluminação** do catálogo: **Luminária quadrada 60×60**, **Luminária redonda** (spot de teto) e
**Trilho de spots**. No trilho, o campo **Spots** escolhe quantos spots tem na fila (1 a 12); para o trilho ficar
mais comprido, aumente a largura (os spots se espalham, não esticam). Os spots apontam para a frente da peça
(gire com R). **Fique no andar onde a luminária vai ficar** e aponte para cima: ela gruda embaixo da laje do andar de cima
ou do piso usado como teto (mesmo escondido no Montador, em qualquer altura), com uma **grade azul no teto** (até 25 cm).
Sem teto em cima, ela gruda num teto imaginário a 2,8 m do andar.
Selecionada, **Q / E** sobe ou desce.

Como a luz funciona (leve para a GT 710): **luz assada por vértice** (Gouraud, padrão, em ⚙ Opções > Tipo de luz).
- Não existe nenhuma luz de verdade na cena. A luz de todas as luminárias é calculada **uma vez**, numa thread,
  em cada vértice das peças, e fica guardada na cor do vértice. Na hora de desenhar, cada pixel só faz cor × luz:
  o custo é o mesmo com 5 ou 500 luminárias.
- Paredes e móveis grandes fazem **sombra macia** (2 raios por luminária). Cantos e o chão embaixo de mesas e
  balcões ficam mais escuros (oclusão), e as peças ganham uma sombra de contato no chão. Vidro, luminárias e
  peças pequenas não bloqueiam.
- As caixas e os grafites são subdivididos a cada 75 cm para a luz ter onde ficar. Peças pintadas de preto
  ainda mostram a forma.
- Parede iluminada por muitas luminárias somadas não estoura: o branco do grafite continua se destacando do tijolo.
- Vidro quase some visto de frente e aparece mais visto de lado, como vidro de verdade.
- O cálculo usa vários núcleos do processador (sobram 2 para o jogo). A noite quente faz mais contas e demora mais.
- Recalcula sozinha um instante depois que você para de mexer no mapa.
  No mapa do 3º andar (79 luminárias) leva cerca de 3,5 s, sem travar o jogo.
  No Montador espera 1 s parado e **não recalcula enquanto você arrasta** (alça de tamanho, mover, pintar).
  Se o mapa mudar no meio de um cálculo, o cálculo velho é largado sem esperar por ele (antes o jogo travava aí).
- **Calcular a luz no Montador** (caixinha embaixo de "Luz do ambiente"): desligada, a luz só é calculada quando
  você entra para testar (F1). No Montador as peças novas ficam com uma luz neutra. Bem mais leve para montar.
- **Luz rebatida (Noite quente)** (caixinha): desligada, a noite fica um pouco mais seca e o cálculo bem mais rápido.
  As duas caixinhas ficam gravadas em `user://opcoes.cfg`.
- **Luz do ambiente**: a claridade dos lugares sem luminária. Mais baixo = noite mais escura e luminárias mais marcadas.
- Lugar sem nada em cima (área aberta) ganha um pouco de luz do céu.
- **Noite quente**: a mesma luz assada com ambiente roxo escuro e luminárias âmbar. A luz cai de forma natural
  (forte perto, cauda longa que some devagar, sem borda cortada) e **rebate**: onde bate no chão, na mesa ou na parede
  nasce uma luz fraca que clareia os cantos e a sala ao lado, inclusive através do vidro. A cortina acende por trás.
  Para ajustar: `CLIMAS["noite"]` em `scripts/luz_assada.gd` (`forca`, `alcance`, `meia` = onde a luz cai pela metade, `rebote`).
  Tem ainda brilhos falsos: um cone transparente saindo de cada painel e spot, e um halo virado para a câmera.
  O painel ainda clareia o teto em volta dele e aparece refletido no piso (fraco no carpete); o reflexo anda com a câmera.
  Todos os brilhos do mapa são uma malha só (1 draw call). Forças no topo de `scripts/brilhos.gd`.
  É o tipo de luz padrão desde 24/12. Antes de a energia voltar, a luz fica em 80% (`BRILHO_SEM_ENERGIA` em `missao.gd`).
- **Acabamento de cor** (`acabar` em `scripts/tela_ps1.gd`): contraste, cor mais viva, sombras violeta e cantos da tela
  um pouco mais escuros, no mesmo passe que já existia (nenhuma leitura de textura a mais).
- **Clássica (luz do Godot)**: o sistema antigo (luz por vértice do Godot, brilho no chão, luzes reais opcionais).
  Trocar de tipo refaz as peças na hora.

### Teto de outra cor

A laje tem **Cor do teto**: a cor da parte de baixo dela, que é o teto de quem está no andar de baixo
(ex.: teto verde e piso cinza em cima). Vá para o andar da laje, selecione as lajes (ou escolha a laje no pincel)
e mude **Cor do teto** no painel. **Igual** volta para a cor da laje.

### Peças de parede

Ar-condicionado, cortinas, mapa-múndi, arma na parede e interfone grudam na parede: com a peça no pincel,
passe o mouse sobre uma parede (ou vidro, porta...) e aparece uma **grade vertical azul** naquela face.
A peça fica com as costas na face, virada para fora, e anda na grade (de até 25 cm; no passo 5 ou 10 cm
fica mais fina, no "livre" sem grade). Fora de uma parede, ela vai no chão como antes.
Depois de colocada, selecione e use **Q / E** para subir ou descer na parede (sem mudar de andar).

### Porta ou vão na parede

Selecione uma ou várias **Parede 2×3** (ou escolha a Parede no catálogo antes de colocar) e use **Porta/vão** no painel da direita:
- **Vão (só o buraco)**, **Porta branca** ou **Porta de vidro**. As portas aparecem entreabertas e não bloqueiam a passagem.
- **Larg · alt** do vão (padrão 0,9 × 2,1 m) e **Posição** ao longo da parede (0 = meio; ◀ ▶ andam 10 cm, Shift 50 cm). Atalhos: Porta 0,9, Dupla 1,6 e Passagem 1,2.
- **Do chão** (▼ ▲, 10 cm; Shift 50 cm): sobe o vão na parede, para porta suspensa ou janela. Embaixo dele fica parede.
- A colisão também abre: o jogador passa pelo buraco. Funciona com a parede esticada (o vão não estica junto).
- **Nenhum** volta a parede inteira.

### Textura e grafite

- **Textura**: selecione uma ou várias paredes (ou pisos, lajes, escadas) e escolha a **Textura** no painel (por enquanto: tijolo cinza). Ela cobre a peça inteira e se repete a cada 2 m, sem esticar. Também dá para escolher a textura antes de colocar a peça.
- **Grafite**: selecione uma ou várias paredes e escolha o **Grafite**. Paredes em fila dividem um grafite só. Tamanhos: 1 m, 2 m ou **Preencher** (estica por todas as paredes selecionadas). Ele vai na face virada para a câmera; **Virar lado** passa para o outro lado.
- **Ajuste livre do grafite**: com a parede (ou a fila) que tem grafite selecionada, use **Mover** (Esq, Dir, Sobe, Desce: 10 cm, ou 50 cm segurando Shift) e **Largura** (em metros, a altura acompanha sem esticar). Ctrl+Z desfaz.
- **Suas imagens**: ponha qualquer `.png` em `dados/texturas` ou `dados/grafites` (grafite com fundo transparente) e ele aparece na lista. A lista segue a ordem alfabética: um número no começo do nome (`01_tijolo_cinza.png`) põe a imagem no topo, e o número não aparece no nome. Os grafites que vieram foram feitos por `ferramentas/gerar_texturas.py`.
- Custo: cada textura ou grafite diferente é mais 1 material. Imagens pequenas (256 px textura, 512 px grafite).

### Draw calls (peças iguais juntas)

Ao entrar no teste (F1), as peças paradas que usam o mesmo material viram uma malha só a cada quadrado de 16 m. Por exemplo, todos os monitores perto uns dos outros viram poucos desenhos em vez de um por monitor. A colisão e os tiros continuam iguais, e ao voltar para o Montador as peças ficam separadas de novo. No mapa sala1_referencia, olhando para os monitores, caiu de 345 para 32 draw calls.

### Sombras

Duas caixinhas no painel (embaixo de "Estande de tiro"), as duas ligadas por padrão:
- **Sombra embaixo das peças**: mancha suave embaixo de cada peça, para nada parecer flutuando.
- **Sombra do sol**: sombra esticada no chão, na direção do sol, do tamanho da altura da peça.

As duas são simuladas. As sombras estáticas compartilham um draw call. Se houver bonecos em movimento, as sombras deles compartilham um segundo draw call.
A projeção usa as faces superiores do terreno, dos pisos, dos degraus e dos móveis sólidos. Ela termina na borda do apoio, deixa os vãos livres e pode atingir um piso próximo em outro nível. Peças penduradas e pisos não projetam essas sombras.
A escolha fica guardada em `user://opcoes.cfg` e vale também no modo de teste (F1).

## Onde as coisas ficam salvas

- Mapas: `mapas/NOME.json`. O estande é `mapas/estande.json` e dá para editar como qualquer mapa.
- Ao clicar em Estande de tiro, o mapa aberto é salvo antes em `mapas/_antes_do_estande.json`, para não perder nada.
- Armas: `dados/armas.json`.
- Mapa de exemplo com dois andares: `mapas/dois_andares.json`.
- Opções (sombras ligadas ou não): `user://opcoes.cfg`.

## Orçamento de desempenho

O canto superior direito mostra FPS, triângulos e draw calls. Fica vermelho acima de 120 mil triângulos, 250 draw calls ou abaixo de 55 FPS.
O estande atirando usa cerca de 5 mil triângulos e 170 draw calls.
As duas sombras estáticas somam um draw call para o mapa todo.

## Teste automático

```
godot --headless --path . -s tests/teste_basico.gd
```

## Próximos passos

1. Você testa e ajusta cada arma no F2 até ficar gostoso.
2. Modelos das armas na mão e sons definitivos.
3. Fase 2: zonas, ondas, barricadas e Máquina de Café funcionando.

## Céu e cidade em volta do mapa

`scripts/ceu_cidade.gd` monta o fundo ao entrar no jogo (não aparece no Montador nem no cenário de conversa):
céu pintado, sol/lua/estrelas, duas camadas de nuvens com vento, serra, duas faixas de cidade, prédios 3D com
postes e coqueiros em volta do mapa e quatro bandos de aves.

- Paralaxe: cada camada segue a câmera por uma fração (`segue`): 1 = infinito, 0 = parada no mundo.
- Chão de fora (`scripts/chao_rua.gd`): gramado, calçada de ondas, rua e cimento entre os prédios, num desenho só, plano em 0 m. A luz dos postes já vem pintada na imagem (alfa). A colisão continua sendo a do terreno do `main.gd`.
- Carros estacionados, lâmpadas dos postes, arbustos e capim entram nas malhas de prédios e coqueiros (nenhum desenho a mais, sem colisão).
- Imagens em `dados/ceu`, desenhadas por `python3 ferramentas/gerar_ceu.py` e depois `python3 ferramentas/gerar_rua.py` (Pillow e numpy).
- Os painéis antigos (`faixa_ceu`) somem no jogo, mesmo em mapas salvos que ainda os tenham.
- Teste: `tests/teste_ceu.gd`. Fotos: `tests/_foto_ceu.gd` (`NOITE=1`, `MAPA=`, `SO=`) e, do lado de fora, `tests/_foto_fora.gd`.

## Vantagens (Café Coado, Fibra Blindada, Banda Larga, Ping Baixo)

Pagar na máquina começa a instalação: o item sai dela, o jogador abaixa a arma por 1,4 s e o usa, e a vantagem passa a valer no meio do gesto. Cair antes disso devolve os pontos. Código: `scripts/perks.gd` (regras e a `LISTA`), `instalar_perk.gd` (animação), `itens_perk.gd` (modelos), `letreiro_perk.gd` (máquinas) e `hud_perks.gd` (cartão, revelação e fileira). Ícones: `dados/hud/perks/*.png`, feitos por `ferramentas/gerar_icones_perks.py`; sons por `ferramentas/gerar_sons_perks.py`. Teste: `godot --headless --fixed-fps 60 --path . -s tests/teste_compra_perks.gd`. Fotos: `tests/_foto_perks.gd`.
