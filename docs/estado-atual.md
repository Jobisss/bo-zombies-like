# Estado atual e decisões depois do GDD

Atualizado em 2026-12-04. O GDD original está em [GDD.md](GDD.md). Este arquivo junta o que foi decidido e construído depois dele.
Quando os dois discordam, vale este aqui.

## Regras que não mudam

- **Roda bem numa GT 710.** Gráfico nunca é prioridade. Técnicas simples, modelos leves, sem sombras em tempo real por padrão.
- **Godot 4.3+ com o renderizador Compatibility** (OpenGL 3.3).
- **Estilo:** caricatura fofa, chibi, cores pastéis, sangue exagerado de desenho (a única cor saturada).
- **Monstros:** infectados pela **Estase**, uma infecção fictícia. A palavra "lipedema" nunca aparece no jogo. A única marca dos infectados são as perninhas gordinhas, pele verde-zumbi suave. Nada de piada com corpo.
- **Ordem do trabalho:** 1) game feel do tiro, 2) map design de sobrevivência por ondas, 3) história e cutscenes.

## História (decidida em 2026-12-01)

- **Deuses da Internet**: vilões finais, criam os zumbis com a Estase e controlam o Fabiano.
- **Fabiano**: dono da BR Connect. Vilão enquanto possuído; o jogador não o mata, acerta a cura nele. Livre, vira aliado e entrega o **poder total da BR Connect** para derrotar os Deuses.
- **Bitonet**: provedor de internet, a primeira aliada. Dá os poderes iniciais desde o Ato 1.
- **BR Connect**: sucessora da Bitonet. O poder dela é a evolução final dos poderes do jogador.
- Proposta ainda aberta: gato **Bit** como tutorial e dono do Baú do Gato.

## Como o mapa é feito

- O Claude cria os assets (peças do catálogo, texturas, grafites). O Jobiss monta o mapa no **Montador** dentro do jogo.
- As peças seguem as **fotos do escritório real** que o Jobiss manda, em versão estilizada, sem logos de empresas reais.
- O mapa principal do Jobiss, `mapas/sala1_referencia.json` (fica no PC dele), é o **3º andar** do prédio, não o térreo. Foi subido +9 m em 2026-12-03. Os andares de baixo (térreo, 1º, 2º) serão feitos depois, abaixo de y = 9.
- O Montador vai do **subsolo 3 ao 9º andar** (3 m por andar). Em ⚙ Opções, "Mapa inteiro ▼/▲" move todas as peças 1 andar.

## O que já existe no projeto (versão 0.7)

**Estande de tiro (Fase 1):** as 5 armas com feedback completo (recuo, clarão, tremor, hitmarker, sangue, micro pausa), painel F2 para ajustar números e salvar em `dados/armas.json`, bonecos de treino parados e andando.

**Montador de Mapa:**
- Vista 3D e de cima (V), andares, testar o mapa em 1ª pessoa (F1), salvar/abrir em JSON, medidor de orçamento da GT 710.
- Barra no topo, catálogo numa lista só à esquerda com busca, propriedades à direita, janelas ⚙ Opções e Teclas (F2).
- **Ímã (J):** encosta bordas e cantos nas peças vizinhas, também ao arrastar. Alt desliga na hora.
- **Alças:** puxar cantos e arestas para mudar o tamanho, alça azul para a altura.
- **Portas e vãos em paredes:** vão vazio, porta ou vidro, com largura, altura, posição e altura do chão (porta suspensa).
- Peças de parede (ar-condicionado, quadros, porta-papel) grudam na face da parede.
- Escada que desce abre o terreno sozinha quando o topo fica logo abaixo do chão.
- WASD funciona mesmo depois de clicar no painel.

**Luz (2026-12-04): luz assada por vértice (Gouraud).** A primeira versão (grade 3D com 3 faixas duras) foi rejeitada pelo Jobiss. Agora nenhuma luz de verdade: a luz das luminárias, com sombra macia, oclusão nos cantos e céu, é calculada numa thread em cada vértice das peças e guardada na cor do vértice (custo fixo por pixel, ~120 draws no pior ponto do mapa). Foi aprovada por um agente validador de imagens contra a luz clássica em 6 vistas. A luz clássica continua em ⚙ Opções > Tipo de luz.

**Parede perfurada:** mostra uma foto da cidade à noite pelos furos, simulando o lado de fora.

## Catálogo de peças

| Categoria | Peças |
| --- | --- |
| Estrutura | Piso 2×2, Parede 2×3, Janela emparedada, Parede perfurada 2×3, Laje 2×2, Escada 2×6, Guarda-corpo 2 m, Porta de vidro 2×3, Divisória de vidro 2×3 |
| Escritório | Cortinas rolô (fechada, meio aberta, aberta), Mesa grande 9×2 m, Bancada 3×0,6 m, Balcão com frigobar, Balcão com armário, Monitor, Teclado, Computador (torre), Cadeira preta de rodinha, Cadeira alta cromada, Cadeira de couro com costura, Mesa de vidro com cavaletes, Ar-condicionado split, Vaso com samambaia, Garrafa de café, Roteador wifi, Mapa-múndi com luz verde |
| Banheiro | Bancada com cuba esculpida, Vaso sanitário com caixa acoplada, Lixeira de pedal, Porta-papel higiênico, Armário de nichos 1,5×2,6 m |
| Iluminação | Luminária quadrada 60×60, Luminária redonda (spot), Trilho de spots |
| Jogabilidade | Início do jogador, Ponto de nascimento, Barricada, Porta paga 2×3, Arma na parede, Baú do Gato, Máquina de Café, Gerador, Interfone do Fabiano, Bonecos de treino, Marcador de zona |

**Texturas de parede/chão** (`dados/texturas`): 01 tijolo cinza, 02 parede cinza escuro, 03 piso porcelanato, 04 gesso branco, 05 metal escovado, 06 metal preto, 07 marmorato cinza.
São geradas por `ferramentas/gerar_texturas.py`. Para trocar uma, basta substituir o PNG mantendo o nome.

**Grafites** (`dados/grafites`): logo RD, mapa-múndi da Estase, Referência Digital, KIDS, Bitonet, Estase, gato, respingos e seta de saída.

## Mapa térreo estilo modo zumbi (2026-12-14)

- Mapa novo `mapas/referencia_terreo.json`, aberto ao iniciar o jogo. O `sala1_referencia_otimizada` continua no projeto.
- Gerado por `ferramentas/mapa_terreo.py` a partir da planta aprovada (https://claude.ai/artifact/Mfg1WAufqoeXVPR2StAes5). Depois de mexer no Montador, não rode o gerador de novo: ele sobrescreve o mapa.
- Um andar só, 64 × 44 m, 7 zonas: Salão (início), Recepção 750, Copa 1.000, Estúdio 1.000, Servidores 1.250, Galpão 1.500, Pátio 2.000. Portas pagas de 4 m; cada zona tem um loop (ilhas de mesas, balcão, cabine de vidro, racks, paletes, caminhonete).
- 19 janelas com barricada (`scripts/barricadas.gd`): a criatura nasce 2,5 m para fora, para na janela e arranca 1 tábua a cada 1,5 s; o jogador segura E do lado de dentro para pregar de volta (+10 por tábua). O jogador nunca passa pela janela, o tiro passa.
- "Marcador de zona" com o nome da área: só nascem criaturas na zona do jogador e nas vizinhas com porta aberta (`Progressao.pontos_ativos`). Mapa sem marcador funciona como antes.
- Desempenho: o mapa cabe num lote de 64 m do construtor; ~180 draws e ~200 mil triângulos na pior vista.
- Testes: `tests/teste_terreo.gd`. Fotos: `tests/_vistas_cod.gd`, `tests/_foto_janela.gd`. Simulação de ondas: `tests/_simular_terreo.gd`.
- Ainda decorativos: Baú do Gato, Máquina de Café, Gerador e interfone.

## Em aberto

- Quais 2 ou 3 coisas do Montador ainda mais incomodam (o Jobiss achou ele difícil de usar).
- Nome do protagonista e se o gato Bit entra como proposto.
- Construir os andares de baixo e a área externa.
- Próximas fases: criaturas e ondas jogáveis no mapa (Fase 2), depois história e cutscenes (Fase 3).

## Onde fica cada coisa

- Repositório: `Jobisss/bo-zombies-like`. O Jobiss faz pull nos PCs dele.
- Como usar o jogo e o Montador: [README.md](../README.md).
