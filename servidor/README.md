# Servidor de salas

Programa pequeno que liga os jogadores do **Multiplayer Endless** pelo código da sala. Ele não sabe nada do jogo: cria a sala, dá um código de 5 letras e repassa os pacotes. Assim ninguém precisa abrir porta no roteador. Quem comanda a partida é o PC de quem criou a sala.

Para jogar na mesma rede (mesma casa, LAN) ele **não é necessário**: use "Na rede local".

## Rodar

Precisa do Node 18 ou mais novo.

```
cd servidor
npm ci
npm start        # porta 8080; mude com a variável PORT
npm test         # testes do servidor
```

Ou com Docker: `docker build -t salas . && docker run -p 8080:8080 salas`.

Abrir `http://<endereço>:8080` no navegador mostra "servidor de salas no ar".

## Dizer ao jogo onde ele está

Ponha o endereço em `dados/rede.json` (vale para todo mundo que baixar o jogo):

```json
{ "servidor": "wss://meu-servidor.exemplo.com" }
```

`ws://` sem criptografia, `wss://` quando a hospedagem dá HTTPS. Para testar só no seu PC, sem mexer no projeto, use a variável de ambiente `ONDA_SERVIDOR`, ou `[rede]` `servidor="ws://..."` no arquivo `user://opcoes.cfg`.

Atrás de um proxy (Render, Fly...) ligue `CONFIAR_PROXY=1`: sem isso todos os jogadores parecem vir do mesmo endereço e o limite de 12 conexões por endereço vale para o grupo todo. Não ligue se o servidor recebe as conexões direto.

## Limites

4 jogadores por sala, 200 salas, 12 conexões por endereço, 512 KB/s por jogador. O código fica no começo do `servidor.js`. O servidor não guarda nada: fechou, as salas somem.

## Onde está no ar

`wss://salas.joaoschianti.com`: contêiner `onda-salas` na VPS, só em `127.0.0.1:3030`, atrás do nginx (certificado do certbot). Para atualizar depois de mudar o `servidor.js`:

```
sudo docker build -t onda-salas "https://github.com/Jobisss/bo-zombies-like.git#main:servidor"
sudo docker rm -f onda-salas
sudo docker run -d --name onda-salas --restart unless-stopped --memory 256m -e CONFIAR_PROXY=1 -p 127.0.0.1:3030:8080 onda-salas
```

Reiniciar derruba as salas abertas.
