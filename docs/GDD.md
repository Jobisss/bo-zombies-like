# Game Design Document — Jogo de Sobrevivência por Ondas (Game 2)

> Cópia do GDD feito em 2026-12-01. O documento vivo está em https://claude.ai/artifact/8hcCz5XXUczkXHVsesuZwV (exportado em 2026-12-03).
> O que foi decidido depois dele está em [estado-atual.md](estado-atual.md).

## Visão geral

Um FPS de sobrevivência por ondas, em primeira pessoa, onde o jogador defende um único lugar (a Referência Digital) contra ondas cada vez mais fortes de criaturas, ganhando pontos para abrir portas, comprar armas e desvendar o que aconteceu ali. É inspirado no gênero de "zumbis por ondas", mas com nomes, mapa, regras e arte próprios.

**Título provisório:** Onda Final (a definir).

**Pilares do jogo**

1. **Tiro que dá prazer.** Cada disparo tem resposta clara de som, câmera e impacto. É a primeira coisa a ser construída e a régua de qualidade de tudo.
2. **Um lugar, muitos segredos.** Um mapa só, conhecido de cor pelo jogador, que se abre em zonas e esconde uma missão principal opcional.
3. **Leve de verdade.** Roda a 60 FPS numa GT 710 em 720p. Se uma ideia não cabe no orçamento técnico, ela muda, não o orçamento.
4. **Humor e mistério na medida.** O gato guia, o Fabiano complica, e a história se revela aos poucos entre ondas.

**Loop principal (uma partida)**

1. A onda começa e as criaturas entram por barricadas.
2. O jogador atira, ganha pontos por acerto e por abate, conserta barricadas.
3. Entre ondas (8 a 12 segundos), gasta pontos: abre portas, compra armas na parede, usa o Baú do Gato, toma Cafés (melhorias).
4. As ondas ficam mais fortes até o jogador cair. Recorde = onda alcançada.

**Plataforma e público:** PC Windows (e Linux de bônus), teclado e mouse, com suporte a controle depois. Público de 16+ anos (por causa do sangue) que gosta de FPS arcade e de partidas curtas e repetíveis. Modo solo primeiro; cooperativo fica fora do escopo inicial.

## Pontos em aberto para decidir

O documento já segue uma proposta para cada ponto abaixo, marcada como "proposta". Basta confirmar ou trocar.

| Ponto | Proposta atual | Por que importa |
| --- | --- | --- |
| O que é a "Referência Digital" | Um prédio de empresa de tecnologia (recepção, servidores, estúdio, copa, subsolo) | Define o mapa inteiro da Fase 2 e o tema visual |
| Quem é o Fabiano | Decidido em 01/12: dono da BR Connect; vilão enquanto controlado pelos Deuses da Internet, aliado depois de libertado | Define a história da Fase 3 |
| Tom do jogo | Decidido em 01/12: caricato e fofo em cores pastel, com sangue exagerado (ver Direção visual) | Muda música, falas, cores e cutscenes |
| Engine |  Decidido em 01/12: Godot 4 com renderizador Compatibility (OpenGL 3.3) | Grátis, leve e roda bem em placas antigas como a GT 710 |
| Como tratar o lipedema nos monstros | Decidido em 01/12: infecção fictícia, a Estase (ver nota abaixo) | Evitar zombar de uma condição médica real |
| Nome do gato | Bit | Ele aparece em todo o tutorial e no Baú |

**Nota sobre os monstros com lipedema.** Lipedema é uma doença crônica real, que afeta sobretudo mulheres e causa dor e acúmulo de gordura nas pernas e braços. Monstros com o nome ou o corpo de quem vive com ela podem soar como deboche e afastar jogadores. Decisão tomada:

- No jogo, o inchaço vem de uma infecção fictícia, **a Estase**, que faz os fluidos do corpo pararem e endurecerem. O nome "lipedema" não aparece no jogo.
- Decidido em 01/12: as perninhas gordinhas são a única marca visual das criaturas, no estilo chibi do jogo, e explicam o andar lento e balançado. Sem piadas sobre corpo ou peso.
- A história trata os infectados como vítimas: eram funcionários da Referência Digital, e a missão principal é achar a cura.

## Direção visual: fofo por fora, sangue exagerado

Decidido em 01/12: o jogo parece um jogo fofo em cores pastel, com tudo caricato, e o sangue entra exagerado e cartunesco. O contraste entre os dois é a assinatura visual e a principal fonte de humor.

**Caricatura**

- Estilo chibi, com proporções de desenho animado: cabeças grandes, mãos grandes, olhos simples (pontos ou círculos), formas arredondadas. Isso também ajuda o low-poly, porque formas simples precisam de poucos triângulos.
- Armas também caricatas: canos grossos, cores de brinquedo, adesivos.
- Criaturas da Estase: chibi como todo o resto, pele verde (verde-zumbi suave, dentro da paleta pastel) e as perninhas gordinhas como marca da infecção. A caricatura é do estilo do jogo, não um exagero zombeteiro do corpo.

**Paleta pastel**

- Base: rosa-bebê, azul-céu, menta, lilás, amarelo-manteiga e creme. Saturação baixa e valores claros.
- Cada zona do mapa tem uma cor pastel dominante (ex.: Recepção azul-céu, para o verde dos monstros se destacar, Copa amarelo, Estúdio lilás, Subsolo azul acinzentado).
- O sangue é a única cor saturada do jogo: um vermelho forte e brilhante. Assim ele salta na tela sem nenhum efeito caro.
- Contornos escuros opcionais com a técnica de casco invertido (o modelo duplicado, virado e escurecido), só em personagens. Custa 1 draw call a mais por modelo e pode ser desligado no menu.

**Sangue exagerado e barato**

| Efeito | Como é feito (leve) | Limite |
| --- | --- | --- |
| Jorro no acerto | 4 a 8 sprites de gota com física simples, sem colisão | dentro do limite de 200 partículas |
| Esguicho na cabeça | jato em arco de 0,5 s com 1 sprite esticado + gotas | 1 por vez por criatura |
| Poças e manchas | decalques planos no chão e nas paredes, 4 formatos | pool de 32, os mais antigos somem |
| Sangue na tela | 1 overlay 2D com 3 respingos quando o jogador está perto de um abate | some em 1 s |
| Explosão de criatura | modelo some, 3 a 5 pedaços low-poly caricatos (osso de desenho, "carne" rosa) + jorro | pedaços somem em 4 s |
| Sangue no modelo | troca de cor na paleta do vértice, sem textura nova | sem custo extra |

- Opção no menu: sangue normal, reduzido ou "confete" (troca o vermelho por confete colorido). Ajuda com a classificação indicativa e com streamers.
- Classificação indicativa: com sangue exagerado, o público-alvo sobe para 16+ (o modo confete pode ajudar a baixar).

## Orçamento técnico e arte low-spec

Meta fixa: **60 FPS em 720p na GT 710 (1 GB, versão DDR3), com 24 inimigos vivos e o jogador atirando**. Todo asset e todo sistema é medido contra a tabela abaixo antes de entrar no jogo. Os números são pontos de partida e serão calibrados na cena de benchmark da Fase 0.

**Máquina mínima de referência:** GT 710 1 GB, CPU de 4 núcleos antiga (ex.: i3 de 4ª geração), 4 GB de RAM, Windows 10.

| Recurso | Limite por quadro ou total |
| --- | --- |
| Triângulos na tela | até 120 mil |
| Draw calls | até 250 |
| Inimigos vivos ao mesmo tempo | 24 |
| Luzes dinâmicas | 1 direcional + até 4 pontuais (lanterna, clarão do tiro) |
| Sombras em tempo real | nenhuma; sombra em "bolha" (quad escuro sob o personagem) |
| Pós-processamento | nenhum por padrão; névoa de distância simples opcional |
| Decalques (marcas de tiro, manchas) | pool de 32, os mais antigos somem |
| Partículas | até 200 ao mesmo tempo, sprites de 2 a 4 quadros |
| Uso de VRAM | até 512 MB |
| Uso de RAM | até 1,5 GB |
| Tamanho do jogo instalado | até 300 MB |

**Regras de arte (valem para qualquer modelo, feito à mão ou gerado)**

- Estilo low-poly caricato em cores pastel (ver Direção visual), com sombreamento chapado ou de vértice. Nada de normal map, nada de PBR.
- Uma textura de paleta compartilhada (atlas de 256×256 com faixas de cor) para quase tudo. O modelo pinta as faces escolhendo a cor no UV. Isso deixa centenas de objetos com um único material.
- Texturas únicas só quando necessário, no máximo 256×256 (personagens) e 512×512 (paredes e chão de destaque).
- Iluminação do mapa "assada" em lightmap ou em cor de vértice. Nada de iluminação global em tempo real.
- Animações por esqueleto com até 24 ossos, gravadas a 15 quadros por segundo e interpoladas.
- LOD: inimigos têm 2 níveis (perto e longe). Longe = cerca de 40% dos triângulos.

| Tipo de modelo | Triângulos (LOD0) | Textura |
| --- | --- | --- |
| Braços + arma do jogador | 2.000 a 3.000 | paleta + 256×256 |
| Inimigo comum | 800 a 1.200 | paleta |
| Inimigo especial (chefe) | até 3.000 | paleta + 256×256 |
| Fabiano e outros NPCs | até 1.500 | paleta + rosto 128×128 |
| Gato Bit | até 600 | paleta |
| Objetos de cenário | 50 a 400 | paleta |

**Opções de qualidade no menu:** escala de resolução (50% a 100%), distância de visão, quantidade de partículas e decalques, e V-Sync. O padrão em hardware fraco é 75% de escala.

## Fase 1: game feel do tiro

Objetivo: um campo de testes onde atirar em 3 bonecos e numa onda de 10 criaturas já é divertido sem mapa, história ou menus. Tudo que dá "peso" ao tiro aqui é barato: animação procedural de câmera, sprites e som, não gráfico.

**Camadas do feedback de um disparo (em ordem de importância)**

1. **Som em 3 camadas:** estalo (ataque curto), corpo (grave da arma) e cauda (eco que muda por sala). Variação de pitch de ±5% a cada tiro para não soar repetido.
2. **Recuo da câmera:** chute para cima de 0,5° a 3° por tiro conforme a arma, com padrão fixo e aprendível (sobe e puxa levemente para um lado), voltando ao centro em 0,15 s.
3. **Recuo do modelo da arma:** a arma recua 3 a 6 cm e gira 2° a 8°, volta com mola (spring) amortecida.
4. **Clarão do cano:** 1 quad com 3 sprites aleatórios + 1 luz pontual por 1 quadro.
5. **Resposta no alvo:** hitmarker na mira (branco no corpo, vermelho na cabeça, "X" maior no abate), flash branco no inimigo por 60 ms (uniform do shader), recuo de animação (flinch) e partículas de impacto.
6. **Tremor de tela por "trauma":** cada tiro soma trauma (0 a 1), o tremor é trauma² e decai em 0,3 s. Explosões somam mais.
7. **Micro-pausa (hitstop):** 30 ms só em abate na cabeça e em golpe corpo a corpo.

**Movimento do jogador:** andar 4,5 m/s, correr 6,5 m/s (não atira correndo), agachar, pular baixo, deslizar curto opcional. Balanço da arma ao andar (bob) e atraso ao virar o mouse (sway) com no máximo 2°. Mirar (ADS) reduz o FOV de 80° para 60° em 0,15 s.

**Regras de tiro:** armas de bala usam hitscan (raio instantâneo), que é barato. Traçantes visuais em 1 a cada 3 balas. Projéteis físicos só para explosivos. Cabeça = 2× dano. Penetração: rifles atravessam 1 inimigo com 50% do dano.

**Armas iniciais (valores de partida para ajuste)**

| Arma (nome provisório) | Tipo | Dano | Tiros/min | Pente | Recarga (s) | Preço na parede |
| --- | --- | --- | --- | --- | --- | --- |
| Pistola Pombo | pistola inicial | 40 | 400 | 8 | 1,4 | inicial |
| Fura-Fila | submetralhadora | 30 | 800 | 30 | 2,0 | 1.000 |
| Escopeta da Copa | escopeta, 8 bagos | 25 por bago | 70 | 6 | 0,5 por cartucho | 1.200 |
| Rifle Firmware | rifle de assalto | 50 | 600 | 30 | 2,3 | 1.500 |
| Caça-Bug | arma maravilha (só no Baú) | 300 em área | 120 | 10 | 3,0 | Baú |

Faca corpo a corpo: 150 de dano, sempre disponível, mata inimigos das 2 primeiras ondas com 1 golpe.

**Pontos por ação:** +10 por acerto, +50 por abate, +80 por abate na cabeça, +120 por abate com faca, +10 por tábua de barricada consertada.

**Entregável da fase:** cena "Campo de Testes" com 3 bonecos, as 5 armas, um botão que solta uma onda de 10 criaturas básicas, e um painel de debug para mexer nos valores acima em tempo real.

## Fase 2: map design de sobrevivência por ondas

O mapa é o prédio da Referência Digital (proposta, aguardando sua confirmação), dividido em 7 zonas fechadas que o jogador abre com pontos. Salas fechadas com portas são ótimas para o desempenho: cada zona é uma área de oclusão, e o que está atrás de paredes não é desenhado.

**Zonas (ordem de abertura sugerida)**

| Zona | Custo para abrir | O que tem | Papel no jogo |
| --- | --- | --- | --- |
| Recepção | início | 4 barricadas, Pistola Pombo, Fura-Fila na parede | Ondas 1 a 3, aprender o básico com o Bit |
| Corredor do RH | 750 | Escopeta na parede, 2 barricadas | Primeiro gasto de pontos |
| Copa | 1.000 | Máquina de Café (1ª melhoria), Escopeta da Copa | Ponto de respiro e humor |
| Estúdio de Gravação | 1.250 | Rifle Firmware, 1º local do Baú do Gato | Sala circular boa para "rodar" as criaturas |
| Sala de Servidores | 1.500 | Fabiano no interfone, Gerador | Ligar o gerador ativa os Cafés e as portas automáticas |
| Terraço | 1.500 | Área aberta, 2º local do Baú | Risco alto, muita visão, névoa forte para esconder a distância |
| Subsolo | 2.000 | Laboratório, final da missão principal | Clímax da história |

**Regras de layout**

- Cada zona tem pelo menos 1 rota em círculo (loop) para o jogador correr e agrupar criaturas. É o coração do gênero.
- Nenhum beco sem saída com mais de 6 m antes da Onda 10.
- Barricadas: janelas e grades com 6 tábuas; criaturas arrancam 1 tábua a cada 1,5 s.
- Pontos de nascimento ficam fora da vista do jogador e só ativam nas zonas abertas.
- Medidas: corredores de 2,5 a 3 m de largura, pé-direito de 3 m, salas de no máximo 20×20 m (exceto Terraço).
- Leitura visual: cada zona tem uma cor de destaque própria na paleta para o jogador se localizar.

**Itens do mapa (nomes próprios)**

- **Armas na parede:** desenho em giz na parede, compra a arma ou munição.
- **Baú do Gato:** caixa de papelão onde o Bit dorme. Paga 950 e sai uma arma aleatória. Depois de alguns usos, o Bit pega a caixa e muda de lugar.
- **Máquina de Café:** 4 cafés de melhoria, cada um 1 vez: Expresso (recarga mais rápida), Duplo (aguenta 2 golpes a mais), Coado (corre mais e por mais tempo), Cappuccino (revive sozinho 1 vez). Só funcionam com o Gerador ligado.
- **Drops de bônus** (chance de 2% por abate): Morte Instantânea, Pontos em Dobro, Munição Cheia, Bomba (limpa a onda), Tábuas Grátis.

**Progressão das ondas (valores iniciais)**

| Onda | Criaturas na onda | Vida da criatura comum | Velocidade |
| --- | --- | --- | --- |
| 1 | 6 | 150 | andando |
| 2 a 4 | 6 + 3 × onda | +100 por onda | andando |
| 5 a 9 | idem, até 24 vivas | +100 por onda | metade passa a correr |
| 10 em diante | idem, até 24 vivas | ×1,1 por onda | quase todas correm |
| A cada 6 ondas | onda especial | só Corredores ou só Pesados | rápida |

**Entregável da fase:** Recepção, Corredor, Copa e Estúdio jogáveis com portas, barricadas, armas na parede, Baú e Cafés, ondas 1 a 15 funcionando, mantendo 60 FPS na GT 710.

## Ferramenta interna: Montador de Mapa

Decidido em 01/12: o Claude cria todos os assets do jogo, e o Jobiss monta o mapa da Referência Digital numa ferramenta interna, escolhendo onde fica cada coisa. As zonas da Fase 2 acima viram uma sugestão de partida, não o mapa final.

**Como funciona**

- É um "Modo Construção" dentro do próprio jogo (mesmo executável), então roda na mesma máquina fraca e o que você vê é exatamente o que vai para o jogo.
- Vista de cima com grade de 1 m (peças grandes encaixam em 2 m) e um botão para alternar para a vista em primeira pessoa.
- Painel lateral com o catálogo de peças, separado por categoria. Clicar e arrastar para colocar, girar de 90° em 90°, apagar, copiar.
- Botão "Testar agora": entra no mapa como jogador, com ondas, e volta para a edição com 1 tecla.
- O mapa é salvo num arquivo de texto simples (JSON), fácil de versionar e de o Claude ler para sugerir ajustes.
- Medidor de desempenho sempre visível: triângulos, draw calls e uma luz vermelha se a zona passar do orçamento da GT 710.

**Catálogo de peças que o Claude entrega**

| Categoria | Exemplos | Regras |
| --- | --- | --- |
| Estrutura modular | chão, parede, parede com janela, parede com porta, canto, escada, teto | módulos de 2 × 3 m, encaixam sem buracos |
| Móveis e objetos | mesas, cadeiras, servidores, máquina de café, plantas, roteadores, cabos | 50 a 400 triângulos, paleta pastel |
| Jogabilidade | barricada, porta paga (com preço editável), arma na parede, Baú do Gato, Café, Gerador, ponto de nascimento de criaturas, início do jogador | cada uma com propriedades editáveis no painel |
| Zonas | marcador de zona (nome, cor pastel, custo para abrir) | define área de oclusão e quais pontos de nascimento ligam |
| História | interfone do Fabiano, peça da cura, gatilho de cutscene, posição do Bit | ligados aos eventos da Fase 3 |
| Luz e clima | luz pontual, cor do ambiente, névoa | luzes são "assadas" ao salvar |

**Decisões pelas fotos do escritório (01/12).** Casei cada peça pedida com o que aparece nas 14 fotos do escritório real. As peças ficam estilizadas, com formas e cores da paleta pastel. Logos e marcas de fabricante não entram no jogo.

| Peça pedida | Fotos de referência | Decisão |
| --- | --- | --- |
| Mesa cinza grande, 9 × 2 m | fotos 5 e 12 | Bancada longa de tampo cinza claro, extremos arredondados, como o balcão da foto 5. |
| Monitores | fotos 9 e 12 | Telas planas pretas, 2 por posto. A tela fica com brilho azul-claro, sem luz real. |
| Teclado e mouse | fotos 9 e 12 | Teclado simples com teclas pintadas na paleta. Mouse pequeno. |
| Computador (torre) | foto 13 | Torre preta ao lado da mesa, com luzinha verde suave. |
| Paredes com textura trocável | fotos 4, 6 e 8 | Três texturas na lista do Montador: cinza texturizado (foto 4), tijolo cinza (foto 6) e painel perfurado preto (foto 8). |
| Vaso com samambaia | foto 13 | Vaso em tripé preto com samambaia. Folhas em planos cruzados. |
| Porta | fotos 3 e 7 | As portas das fotos são de vidro com moldura preta, não brancas. Pergunta abaixo. |
| Garrafa de café | foto 5 | Garrafa térmica preta simples. Pode servir de ícone dos Cafés. |
| Cadeira preta de rodinha | fotos 10 e 12 | Cadeira de escritório com rodinhas e base cromada, como a da foto 10. |

**Peças extras que aparecem nas fotos (opcionais):** escada preta com degraus antiderrapantes (foto 1), tapete de boas-vindas com um símbolo estilizado (foto 2), mapa-mundi com luz verde na parede (foto 6), bebedouro (foto 5) e painel perfurado externo (fotos 8 e 14). O símbolo da empresa vira uma versão estilizada, sem copiar o logo.

**Primeira leva de peças (pedido do Jobiss em 01/12).** As medidas e o visual final serão ajustados pelas fotos de referência que o Jobiss vai mandar.

| Peça | Especificação | Triângulos | Observação técnica |
| --- | --- | --- | --- |
| Mesa grande | cinza, retangular, 9 × 2 m | até 300 | um só modelo, tampo e pés simples |
| Monitor | tela plana com suporte | até 150 | tela com cor emissiva, sem luz real |
| Teclado | teclado simples | até 60 | teclas pintadas na paleta, não modeladas |
| Computador (gabinete) | torre ao lado ou embaixo da mesa | até 80 | luzinha na paleta |
| Parede com textura trocavel | módulo de 2 × 3 m | 12 | no Montador, escolhe a textura (256 ou 512 px) de uma lista |
| Vaso com samambaia | vaso + folhas em planos cruzados | até 250 | folhas com recorte alfa simples |
| Porta branca | porta com batente | até 120 | pode virar "porta paga" no Montador |
| Garrafa de café | garrafa térmica de escritório | até 80 | pode servir de ícone dos Cafés |
| Cadeira preta de rodinha | cadeira de escritório | até 300 | uma das peças mais repetidas, por isso desenhada em lote (instancing) |

**Como os assets são feitos:** o Claude gera os modelos por script (Blender em Python exportando glTF), sempre seguindo as regras de arte e o orçamento da GT 710. Cada peça nova aparece sozinha no catálogo do Montador.

**Quando entra no roadmap:** no começo da Fase 2, antes de montar o mapa. As peças de estrutura e de jogabilidade vêm primeiro; móveis e objetos de história vêm aos poucos. Atualização de 01/12: a primeira versão do Montador já existe, como projeto Godot 4.3 (zip enviado no chat), com 25 peças provisórias, mapa de exemplo, salvar e abrir em JSON e teste em 1ª pessoa.

## Fase 3: história e sistema de cutscenes

A história é contada sem tirar o jogador do loop: falas pelo interfone durante as ondas, pequenas cenas entre ondas e 3 cutscenes maiores na missão principal. Tudo feito dentro da engine com os mesmos modelos do jogo. **Nada de vídeo pré-renderizado**, que pesa no disco e na memória.

**História (proposta)**

Decidido em 01/12: o Fabiano é o vilão, mas não por vontade própria. Ele está sendo controlado pelos **Deuses da Internet**, que espalham a Estase e criam hordas de zumbis inchados para proteger o seu controle. O objetivo do jogador é sobreviver, avançar pelas fases e chegar a uma cura que liberte o Fabiano. Livre, ele entrega ao jogador o **poder total da BR Connect**, a arma para derrotar os Deuses da Internet.

**Entidades da história**

| Entidade | O que é | Papel na história |
| --- | --- | --- |
| Deuses da Internet | forças antigas que vivem na rede | vilões finais; controlam o Fabiano e criam os zumbis com a Estase |
| Fabiano | dono da BR Connect, possuído pelos Deuses | vilão visível do jogo; provoca o jogador pelo interfone e é chefe antes de ser libertado |
| BR Connect | provedor de internet | sucessora da Bitonet; o Fabiano libertado entrega o poder total dela, a evolução dos poderes da Bitonet |
| Bitonet | provedor de internet, a primeira aliada | decidido em 01/12: dá ao jogador os primeiros poderes, desde o Ato 1 |
| Gato Bit | gato do tutorial | proposta: mascote ligado à Bitonet, por isso entende o que está acontecendo |
| A Estase | infecção fictícia criada pelos Deuses | o que transforma pessoas em zumbis inchados |

1. **Ato 1, O Sinal Caiu (ondas 1 a 5).** A rede cai na Referência Digital e as pessoas começam a inchar. O gato Bit aparece, ensina o básico e conecta o jogador à Bitonet, que dá os primeiros poderes. Pelo interfone, uma voz distorcida ri: é o Fabiano, falando com o eco dos Deuses da Internet.
2. **Ato 2, Os Ingredientes da Cura (ondas 5 a 12).** O jogador liga o Gerador e coleta as peças da cura espalhadas pelas zonas, enquanto os Deuses mandam ondas cada vez piores. Os poderes da Bitonet ficam mais fortes a cada peça da cura encontrada.
3. **Ato 3, Libertar o Fabiano (Subsolo).** Luta de chefe contra o Fabiano possuído. O jogador não o mata: acerta a cura nele. Livre, o Fabiano entrega o poder total da BR Connect.
4. **Ato final, Derrubar os Deuses.** Com o poder da BR Connect, o jogador enfrenta os Deuses da Internet numa arena especial (pode reusar o Terraço com outra cor e céu, para manter o jogo leve).

**Sistema de cutscenes (data-driven e barato)**

Cada cutscene é um arquivo de dados (recurso da Godot ou JSON) com uma lista de passos em sequência. Nenhum código novo por cena.

| Passo | Parâmetros | Exemplo |
| --- | --- | --- |
| camera | posição, alvo, duração, curva de easing | câmera desliza até o interfone em 2 s |
| fala | personagem, texto, áudio (opcional), retrato | Fabiano: "Tá me ouvindo?" |
| animar | ator, animação, esperar terminar (sim/não) | Bit pula na mesa |
| mover | ator, ponto de destino, velocidade | criatura caminha até a porta |
| som | arquivo, volume | alarme toca |
| esperar | segundos | 1,5 s |
| evento | nome do gatilho do jogo | abrir a porta do Subsolo |
| tela | fade para preto/branco, faixas pretas (letterbox) | fade de 0,5 s |

- Toda cutscene pode ser pulada (segurar a tecla por 1 s).
- Retratos de fala são imagens de 128×128. Falas com áudio são opcionais; o padrão é texto com um "bip" de voz por sílaba, que é leve e combina com o tom.
- Legendas sempre ligadas, com tamanho ajustável.
- Os inimigos param ou somem durante cutscenes longas, para não gastar CPU.

**Entregável da fase:** o executor de cutscenes, as falas do interfone, as 3 cutscenes principais, os diários coletáveis e os 2 finais.

## Personagens, criaturas e o gato do tutorial

**Protagonista:** o entregador (nome e aparência a definir). Em primeira pessoa, só aparecem os braços e a voz em poucas falas. Não é o Fabiano.

**Fabiano (decidido em 01/12):** dono da BR Connect e vilão do jogo enquanto está controlado pelos Deuses da Internet. Fala pelo interfone durante as ondas com provocações, com a voz às vezes dele e às vezes dos Deuses. Quando possuído, tem olhos brilhando e cabos saindo das costas. Depois de libertado, vira aliado e dá o poder da BR Connect. Não é o protagonista.

**Bit, o gato do tutorial**

- Gato preto e branco de escritório, com crachá pendurado. 600 triângulos, 6 animações (andar, sentar, pular, miar, dormir, fugir).
- Ensina por balões de fala curtos e aponta com a pata, sem interromper o jogo: mover, atirar, recarregar, consertar barricada, comprar arma, abrir porta.
- Cada dica aparece uma vez e espera o jogador fazer a ação. Pode ser desligado no menu.
- Depois do tutorial, o Bit vira o dono do Baú do Gato e aparece em easter eggs. As criaturas nunca o atacam.

**Criaturas infectadas pela Estase**

Todas são chibi, e a marca da infecção fictícia são só as perninhas gordinhas, usando o mesmo esqueleto base para economizar animação. Variam por tamanho, cor da paleta e acessórios do trabalho (crachá, fone, avental).

| Criatura | Quando aparece | Comportamento | Como o jogador lida |
| --- | --- | --- | --- |
| Errante | desde a Onda 1 | lenta, arranca tábuas, ataca de perto | o básico, mira na cabeça |
| Corredor | a partir da Onda 5 | rápido, menos vida | prioridade, usar o loop do mapa |
| Pesado | a partir da Onda 8 | muito resistente, empurra outras criaturas, maior que as outras | explosivos e rifles com penetração |
| Gotejador | a partir da Onda 10 | mantém distância e joga bolas de gosma (3 de dano e 1,5 s lento; em grupo, uma bola a cada 4 s no total, contando todas; sozinha, a cada 3 ataques são 3 bolas em leque); também deixa poças que deixam o jogador lento por 0,6 s | mudar de direção quando o círculo aparece no chão, usar cobertura, chegar perto dele |
| Fabiano possuído (chefe) | Subsolo, fim do Ato 3 | chefe da missão principal, 3 fases | acertar a cura nele para libertá-lo, sem matá-lo |

Regra de respeito: as criaturas não são piada sobre corpo. O humor vem do escritório, do Fabiano e do Bit, não da aparência dos infectados.

## Prompts para concept art

Prompts prontos para gerar concept arts num gerador de imagem. Estão em inglês porque a maioria dos geradores entende melhor. Todos terminam com o mesmo bloco de estilo, para as artes saírem coerentes entre si. Os nomes das empresas ficam fora dos prompts; logos entram depois, à mão.

**Bloco de estilo (colar no fim de cada prompt)**

```text
stylized low-poly 3D game concept art, chibi proportions, flat shading, soft pastel color palette (baby pink, sky blue, mint, lilac, butter yellow, cream), cute and toyetic, clean simple shapes, bright exaggerated cartoon red blood as the only saturated color, playful but slightly creepy mood, game asset presentation, plain light background
```

**1. Criatura comum (Errante)**

```plain
concept art of a chibi office-worker zombie with soft green skin, big round head, dot eyes, wearing a tiny lanyard badge and a loose tie, very chubby short little legs, the rest of the body small and normal, slow wobbly walking pose, cartoon red blood splatter on the shirt, front, side and back turnaround
```

*(a concept art gerada está no GDD original)*

**2. Variantes de criaturas (Corredor, Pesado, Gotejador)**

```plain
lineup of three chibi green-skinned zombie variants side by side: a small fast runner leaning forward with headphones, a taller wide heavy one pushing forward with a stubborn face, and one dripping thick goo puddles from its shoes; all with chubby short little legs, office worker clothes
```

*(a concept art gerada está no GDD original)*

**3. Gato Bit (tutorial)**

```text
character sheet of a cute chibi black and white office cat named Bit, wearing a small badge on a lanyard, expressive big eyes, poses: sitting, pointing with paw, sleeping inside a cardboard box, running away holding the box, speech bubble icon
```

*(a concept art gerada está no GDD original)*

**4. Fabiano possuído (vilão) e libertado**

```text
character sheet of a chibi man, owner of an internet provider company, two versions side by side: left, possessed by internet gods with glowing cyan eyes, network cables sprouting from his back like tentacles, floating glitch pixels around him, menacing grin; right, freed and friendly, tired smile, holding a glowing router like a power source
```

*(a concept art gerada está no GDD original)*

**5. Deuses da Internet (chefes finais)**

```text
concept art of the Internet Gods, giant floating cute-but-creepy deities made of router antennas, cables, loading icons and pastel glitch shapes, one big eye each, halo of wifi signal arcs, towering over a rooftop arena at night, pastel sky with digital aurora
```

*(a concept art gerada está no GDD original)*

**Dica para os prompts 6 e 7 (revisados em 01/12):** na primeira tentativa a folha de props saiu escura, em azul e roxo, longe do escritório real. Os dois prompts abaixo foram refeitos com as cores e os materiais das fotos em versão pastel. Anexe as fotos do escritório no gerador como imagem de referência e, se a folha sair misturada, peça uma peça por vez.

**6. Folha de props: estrutura e jogabilidade** (peças soltas para o Montador de Mapa, não o ambiente pronto)

```text
isometric prop sheet of separate isolated game props on a plain off-white background, each prop alone with a small label, no environment, chibi cartoon low-poly style, soft pastel version of a real tech office palette: light grey textured plaster, light grey brick, pastel mint green accent, charcoal black metal frames, cream floor tile, bright cartoon red as the only saturated color. Props: modular wall segment in light grey textured plaster, wall segment in light grey brick, black perforated metal screen panel with round holes, glass door with a charcoal black frame, the same glass door with a small price sign, window boarded up with wooden planks, chalk drawing of a pistol on a grey wall panel, cardboard mystery box with paw prints, coffee machine with four cup buttons, wall intercom, power generator with a red lever, enemy spawn vent
```

*(a concept art gerada está no GDD original)*

**7. Folha de props: móveis e objetos de escritório de tecnologia**

```text
isometric prop sheet of separate isolated office props on a plain off-white background, each prop alone with a small label, no environment, chibi cartoon low-poly style, soft pastel version of a real tech office palette (light grey, charcoal black, pastel mint green accent): very long light grey rectangular desk with rounded ends, flat black monitor on a stand, black keyboard and mouse, black computer tower with a soft green light, black rolling office chair with chrome base, glass-top table with a black frame, leafy fern in a pot on a black tripod stand, black thermos coffee bottle, white wifi router, small pile of cables, wall-mounted world map with soft green backlight
```

*(a concept art gerada está no GDD original)*

**8. Arma em primeira pessoa (Pistola Pombo)**

```text
first-person view of chunky cartoon hands holding a toy-like pastel pink pistol with stickers and a thick barrel, muzzle flash, hitmarker crosshair, green chibi zombie in the background being hit with an exaggerated red blood burst
```

*(a concept art gerada está no GDD original)*

**9. Key art (cena principal)**

```text
key art for a cute comedy office adventure game, chibi low-poly 3D style, soft pastel colors, friendly mood: a tidy tech office at dusk, a black and white office cat sitting on a shelf with a lanyard badge and a happy smile, a group of silly green cartoon monsters with big round heads, sleepy eyes and chubby little legs standing in a line and waving, a smiling man on a glowing computer screen with network cables floating around him, soft cyan glowing lights in the windows, confetti in the air
```

*(a concept art gerada está no GDD original)*

Se o gerador recusar um prompt (o 9 foi recusado duas vezes pela OpenAI em 01/12 por violência, até sem sangue, por causa da cena de combate), tire também armas, tiros e monstros avançando contra o personagem, e troque "horror", "horda", "possuído", "tentáculos" e "sangue" por "engraçado", "grupo", "sorridente", "cabos" e "respingos de tinta vermelha". O sangue exagerado entra depois, como partículas e decalques no jogo, então a concept art não precisa dele. Dica: se o gerador aceitar "negative prompt", use: `realistic, photorealistic, gore realistic, detailed textures, dark gritty, obese body, fat body, mocking`.

## Roadmap e critérios de pronto

O desenvolvimento segue 4 etapas em ordem. Uma fase só termina quando passa no teste de desempenho na GT 710 (ou numa máquina limitada para simular ela).

| Etapa | O que é feito | Pronto quando |
| --- | --- | --- |
| 0. Base e benchmark | Projeto Godot, controle do jogador, cena de teste com 24 criaturas de 1.200 triângulos e a paleta | 60 FPS em 720p na máquina mínima; medidor de FPS e draw calls na tela |
| 1. Game feel do tiro | Tudo da Fase 1: 5 armas, feedback de tiro, criatura Errante, pontos | Testadores dizem que atirar é gostoso sem mapa; 60 FPS com 24 criaturas atirando |
| 2. Map design | Zonas, portas, barricadas, Baú, Cafés, drops, ondas e as outras criaturas | Ondas 1 a 15 jogáveis no mapa, sem queda abaixo de 55 FPS |
| 3. História e cutscenes | Executor de cutscenes, Fabiano, tutorial do Bit, missão principal, finais | Jogo completo do início aos 2 finais, cutscenes puláveis, sem travadas ao carregar |

**Como testar o desempenho sem uma GT 710 à mão:** limitar o jogo a 1 GB de VRAM, rodar em 720p na placa integrada mais fraca disponível, e medir sempre a mesma cena de benchmark. Se possível, testar na GT 710 real ao fim de cada fase.

