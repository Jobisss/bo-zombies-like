# Sons

Sons das cenas em `dados/sons/cenas` (320 KB no total). `ferramentas/gerar_sons_cenas.py` refaz todos. Quem toca é `scripts/sons_cenas.gd`; os volumes estão na tabela `VOLUME`, no começo dele.

## Prontos

| Som | Quando toca | De onde vem |
|---|---|---|
| `voz_1` a `voz_3` | sílabas enquanto a fala aparece; cada personagem tem um tom (`"voz"` no `personagens.json`) | criado |
| `teclado` | colega digitando, só de perto | criado |
| `cadeira` | colega gira ou senta | criado |
| `passo_1` a `passo_4` | seus passos e os do Coronel | criado |
| `ambiente_escritorio` | o tempo todo no mapa 1, baixinho | criado |
| `servidores` | perto dos racks do NOC | criado |
| `acordar` | intro | criado |
| `glitch` e `matrix` | sala do Fabiano | criado |
| `luz_branca` | ida para o mapa 2 | criado |
| `porta_trancada` | peça "Porta trancada" sem a chave (hoje nenhuma na história) | criado |
| `porta_abre` | porta destrancada | baixado |
| `chave` | Renatinho te dá a chave | baixado |
| `miau` | o gato fala "Miau" | baixado |
| `ronronar` | carinho no gato | criado (`ferramentas/gerar_sons_gato.py`) |
| `passar`, `escolher`, `confirmar` | botões do diálogo | baixado |

Para tocar um som num diálogo, ponha `@som chave` na linha de cima da fala.

## Faltam

| Som | Onde |
|---|---|
| Música calma da história e música do mapa 2 | falta escolher o estilo |
| Criaturas: gemido, ataque, dano, queda | mapa 2 |
| Tábua da janela quebrando e sendo consertada | mapa 2 |
| Comprar arma, abrir porta paga, ganhar pontos | mapa 2 |
| Começo e fim de rodada | mapa 2 |
| Você levando dano e coração batendo com pouca vida | mapa 2 |
| Caneca, porta de vidro, descarga | mapa 1, detalhes |
