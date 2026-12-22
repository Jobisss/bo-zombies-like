'use strict';
// Servidor de salas do Onda Final. Ele não sabe nada do jogo: cria salas com um código curto e
// repassa os pacotes entre o dono da sala (id 1) e os convidados.
//
// Mensagens de texto (JSON), só para entrar:
//   jogo -> {"t":"criar","v":1}                  servidor -> {"t":"sala","codigo":"K7PXM","id":1}
//   jogo -> {"t":"entrar","v":1,"codigo":"…"}    servidor -> {"t":"entrou","id":123}  ou  {"t":"erro","motivo":"…"}
//   jogo (dono) -> {"t":"trancar","sim":true}    ninguém mais entra (a partida começou)
//   jogo (dono) -> {"t":"tirar","id":123}
//   servidor (dono) -> {"t":"chegou","id":123} / {"t":"saiu","id":123}
// Mensagens binárias: 4 bytes (int32 LE) + pacote do Godot.
//   jogo -> servidor: para quem vai (0 = todos, negativo = todos menos esse).
//   servidor -> jogo: de quem veio.
const http = require('http');
const { randomInt } = require('crypto');
const { WebSocketServer } = require('ws');

const PROTOCOLO = 1;
const LETRAS = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; // sem 0/O, 1/I/L
const TAM_CODIGO = 5;

function criarServidor(opcoes = {}) {
  const cfg = {
    maxPorSala: 4,
    maxSalas: 200,
    maxPorIp: 12,
    maxPacote: 64 * 1024,
    maxPendente: 1024 * 1024, // conexão travada: melhor derrubar do que acumular memória
    bytesPorSegundo: 512 * 1024,
    batimento: 45000, // montar o mapa trava o jogo por vários segundos: não derrubar por isso
    espera: 10000, // tempo para dizer se cria ou entra
    // Atrás de um proxy (Render, Fly...) o endereço de verdade vem no X-Forwarded-For.
    confiarProxy: process.env.CONFIAR_PROXY === '1',
    ...opcoes,
  };
  const salas = new Map(); // codigo -> {codigo, trancada, membros: Map(id -> ws)}
  const porIp = new Map();

  const web = http.createServer((req, res) => {
    res.writeHead(200, { 'content-type': 'text/plain; charset=utf-8' });
    res.end(`Onda Final: servidor de salas no ar. Salas abertas: ${salas.size}\n`);
  });
  const wss = new WebSocketServer({ server: web, maxPayload: cfg.maxPacote, perMessageDeflate: false });

  const dizer = (ws, obj) => {
    if (ws.readyState === ws.OPEN) ws.send(JSON.stringify(obj));
  };
  const recusar = (ws, motivo) => {
    dizer(ws, { t: 'erro', motivo });
    ws.close(4000, motivo);
  };
  const novoCodigo = () => {
    for (;;) {
      let c = '';
      for (let i = 0; i < TAM_CODIGO; i++) c += LETRAS[randomInt(LETRAS.length)];
      if (!salas.has(c)) return c;
    }
  };

  function entrarNaSala(ws, sala, id) {
    clearTimeout(ws.prazo);
    ws.sala = sala;
    ws.idJogo = id;
    sala.membros.set(id, ws);
  }

  function pedido(ws, texto) {
    let m;
    try {
      m = JSON.parse(texto);
    } catch {
      return recusar(ws, 'pedido');
    }
    if (m === null || typeof m !== 'object') return recusar(ws, 'pedido');
    if (!ws.sala) {
      if (m.v !== PROTOCOLO) return recusar(ws, 'versao');
      if (m.t === 'criar') {
        if (salas.size >= cfg.maxSalas) return recusar(ws, 'lotado');
        const sala = { codigo: novoCodigo(), trancada: false, membros: new Map() };
        salas.set(sala.codigo, sala);
        entrarNaSala(ws, sala, 1);
        return dizer(ws, { t: 'sala', codigo: sala.codigo, id: 1 });
      }
      if (m.t === 'entrar') {
        const sala = salas.get(String(m.codigo || '').trim().toUpperCase());
        if (!sala) return recusar(ws, 'nao_achei');
        if (sala.trancada) return recusar(ws, 'comecou');
        if (sala.membros.size >= cfg.maxPorSala) return recusar(ws, 'cheia');
        let id;
        do id = randomInt(2, 0x7fffffff); while (sala.membros.has(id));
        entrarNaSala(ws, sala, id);
        dizer(ws, { t: 'entrou', id });
        return dizer(sala.membros.get(1), { t: 'chegou', id });
      }
      return recusar(ws, 'pedido');
    }
    if (ws.idJogo !== 1) return undefined;
    if (m.t === 'trancar') ws.sala.trancada = Boolean(m.sim);
    if (m.t === 'tirar' && m.id !== 1) ws.sala.membros.get(m.id)?.close(4001, 'tirado');
    return undefined;
  }

  function pacote(ws, dados) {
    if (!ws.sala || dados.length < 4) return;
    const agora = Date.now();
    if (agora - ws.janela >= 1000) {
      ws.janela = agora;
      ws.gasto = 0;
    }
    ws.gasto += dados.length;
    if (ws.gasto > cfg.bytesPorSegundo) {
      ws.close(4002, 'excesso');
      return;
    }
    const para = dados.readInt32LE(0);
    dados.writeInt32LE(ws.idJogo, 0);
    const { membros } = ws.sala;
    // convidado só fala com o dono; o Godot do dono é quem repassa para os outros
    const destinos = ws.idJogo !== 1 ? [1] : para > 0 ? [para] : [...membros.keys()].filter((id) => id !== 1 && id !== -para);
    for (const id of destinos) {
      const outro = membros.get(id);
      if (!outro || outro.readyState !== outro.OPEN) continue;
      if (outro.bufferedAmount > cfg.maxPendente) outro.terminate();
      else outro.send(dados, { binary: true });
    }
  }

  function saiu(ws) {
    clearTimeout(ws.prazo);
    const n = (porIp.get(ws.ip) || 1) - 1;
    if (n > 0) porIp.set(ws.ip, n);
    else porIp.delete(ws.ip);
    const { sala } = ws;
    if (!sala) return;
    ws.sala = null;
    sala.membros.delete(ws.idJogo);
    if (ws.idJogo === 1) {
      salas.delete(sala.codigo);
      for (const outro of sala.membros.values()) outro.close(4003, 'dono_saiu');
    } else {
      const dono = sala.membros.get(1);
      if (dono) dizer(dono, { t: 'saiu', id: ws.idJogo });
    }
  }

  wss.on('connection', (ws, req) => {
    const proxy = cfg.confiarProxy ? String(req.headers['x-forwarded-for'] || '').split(',')[0].trim() : '';
    ws.ip = proxy || req.socket.remoteAddress;
    ws.vivo = true;
    ws.janela = 0;
    ws.gasto = 0;
    porIp.set(ws.ip, (porIp.get(ws.ip) || 0) + 1);
    ws.on('close', () => saiu(ws));
    ws.on('error', () => ws.terminate());
    ws.on('pong', () => { ws.vivo = true; });
    if (porIp.get(ws.ip) > cfg.maxPorIp) {
      recusar(ws, 'lotado');
      return;
    }
    ws.prazo = setTimeout(() => { if (!ws.sala) ws.terminate(); }, cfg.espera);
    ws.on('message', (dados, binario) => (binario ? pacote(ws, dados) : pedido(ws, dados.toString())));
  });

  const batida = setInterval(() => {
    for (const ws of wss.clients) {
      if (!ws.vivo) {
        ws.terminate();
        continue;
      }
      ws.vivo = false;
      ws.ping();
    }
  }, cfg.batimento);

  return {
    salas,
    abrir: (porta = 0) => new Promise((ok) => { web.listen(porta, () => ok(web.address().port)); }),
    fechar: () => new Promise((ok) => {
      clearInterval(batida);
      for (const ws of wss.clients) ws.terminate();
      wss.close(() => web.close(() => ok()));
    }),
  };
}

module.exports = { criarServidor };

if (require.main === module) {
  criarServidor().abrir(Number(process.env.PORT) || 8080)
    .then((porta) => console.log(`Servidor de salas na porta ${porta}`));
}
