# Animações

As pessoas têm um esqueleto leve de 22 ossos. `ferramentas/animar_npcs.py` (Blender) gera as animações de cada uma; `scripts/lugares_npc.gd` decide quando tocar. Folha com todas: `tests/_foto_animacoes.gd`.

**De onde vem:** "UAL" é a Universal Animation Library do Quaternius (CC0, ver `creditos.md`), transferida para o corpo de cada um. "Criada" foi feita por nós no script.

## Prontas

| Animação | Quem | Quando toca | De onde vem |
|---|---|---|---|
| `sentado_digitando` | Bia, João, Gustavo, Salgadinho, Coronel | trabalhando | criada |
| `sentado_lendo` | os mesmos | pausa: lê a tela | criada |
| `sentado_pensando` | os mesmos | pausa: mão no queixo | criada |
| `sentado_espreguicando` | os mesmos | pausa, mais rara | criada |
| `sentado_ouvindo` | os mesmos | conversa, quando você fala | criada |
| `sentado_falando` | os mesmos | conversa, quando ele fala | UAL 1, `Sitting_Talking` |
| `sentado_concordando` | os mesmos | fala `[feliz]` ou `[determinado]` | criada |
| `sentado_negando` | os mesmos | fala `[bravo]` | criada |
| `sentado_susto` | os mesmos | fala `[surpreso]` ou `[assustado]` | criada |
| `sentando` | Coronel (os outros sentados também têm) | fim da intro | UAL 1, `Sitting_Enter` |
| `parado` | Coronel, Gabi, Renatinho, Fabiano | esperando | UAL 1, `Idle` |
| `bracos_cruzados` | os mesmos | troca com o parado de vez em quando | UAL 2, `Idle_FoldArms` |
| `falando` | os mesmos | conversa, quando ele fala | UAL 1, `Idle_Talking` |
| `concordando` | os mesmos | fala `[feliz]` | UAL 2, `Yes` |
| `negando` | os mesmos | fala `[bravo]` | UAL 2, `Idle_No` |
| `apontando` | os mesmos | fala `[determinado]` | criada |
| `susto` | os mesmos | fala `[surpreso]` ou `[assustado]` | criada |
| `acenando` | os mesmos | Coronel te acordando, Gabi te chamando | criada |
| `entregando` | os mesmos | Renatinho te dá a chave | UAL 1, `Interact` |
| `andando` | os mesmos | Coronel indo para a mesa | UAL 1, `Walk` |

O Renatinho trabalha sentado no NOC com as animações de sentado do Gustavo (`senta_como` em `scripts/pessoa_npc.gd`). `sentado_entregando` é montada no jogo: as pernas de `sentado_ouvindo` com o braço de `entregando`.

Os 8 funcionários que só andam pelo térreo e pelo 1º andar (`scripts/transeuntes.gd`) usam `parado`, `andando`, `bracos_cruzados` e `acenando` do Coronel e da Gabi. Mais 4 trabalham sentados na recepção (`figurante` em `scripts/pessoa_npc.gd`). Os modelos saem de `ferramentas/gerar_transeuntes.py`.

Para pedir uma animação num diálogo, ponha `@gesto renatinho entregando` na linha de cima da fala.

## Gato

O gato tem esqueleto próprio e as poses são feitas em código (`scripts/modelo_gato.gd`): em pé, sentado, deitado, dormindo, espreguiçando e arrepiado, mais os gestos `lamber`, `bocejar`, `espreguicar`, `piscar_lento`, `orelha`, `miar` e `susto`. Num diálogo: `@gesto gato lamber`. O modelo, o pelo e o rosto saem de `ferramentas/gerar_gato.py`. Fotos: `tests/_foto_gato.gd`.

## Faltam

| Animação | Quem | Cena | Onde procurar |
|---|---|---|---|
| Levantar da cadeira | colegas | nenhuma usa ainda | UAL 1, `Sitting_Exit` (já baixada) |
| Beber café | colegas | pausa na mesa | UAL 2, `Consume` (já baixada), mais uma caneca |
| Falar no telefone | Gabi, Fabiano | esperando | UAL 2, `Idle_TalkingPhone` (já baixada), mais um celular |
| Mexer no telão ou no rack | Renatinho | NOC, antes de você chegar | criar |
| Mãos do jogador: acordar, pegar a chave, abrir a porta | Você | intro, NOC, porta | criar (hoje só a câmera se mexe) |
| Porta girando na dobradiça | peça "Porta trancada" | porta destrancada | criar (hoje ela desce) |
| Ping | Ping | mapa 2 | precisa do modelo |
| Criaturas: andar, arranhar, levar tiro, cair | criaturas | mapa 2 | hoje é animação por código; a UAL 2 tem andar, parar e arranhar |
