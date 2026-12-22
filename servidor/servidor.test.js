'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { WebSocket } = require('ws');
const { criarServidor } = require('./servidor.js');

// Cliente de teste: guarda o que chega e deixa esperar pela próxima mensagem.
function ligar(porta) {
  return new Promise((ok, erro) => {
    const ws = new WebSocket(`ws://127.0.0.1:${porta}`);
    const fila = [];
    const esperando = [];
    const chegou = (m) => (esperando.length ? esperando.shift()(m) : fila.push(m));
    ws.on('message', (d, bin) => chegou(bin ? d : JSON.parse(d)));
    ws.on('close', (codigo) => chegou({ t: 'fechou', codigo }));
    ws.on('error', erro);
    ws.on('open', () => ok({
      ws,
      dizer: (o) => ws.send(JSON.stringify(o)),
      pacote: (para, texto) => {
        const b = Buffer.alloc(4 + texto.length);
        b.writeInt32LE(para, 0);
        b.write(texto, 4);
        ws.send(b);
      },
      proxima: () => (fila.length ? Promise.resolve(fila.shift()) : new Promise((r) => { esperando.push(r); })),
      quantas: () => fila.length,
    }));
  });
}

async function comSala(opcoes, corpo) {
  const s = criarServidor(opcoes);
  const porta = await s.abrir();
  try {
    const dono = await ligar(porta);
    dono.dizer({ t: 'criar', v: 1 });
    const sala = await dono.proxima();
    await corpo({ s, porta, dono, codigo: sala.codigo, sala });
  } finally {
    await s.fechar();
  }
}

async function convidado(porta, codigo) {
  const c = await ligar(porta);
  c.dizer({ t: 'entrar', v: 1, codigo });
  return { c, resposta: await c.proxima() };
}

test('cria sala, entra pelo código (minúsculo também) e repassa pacotes', () => comSala({}, async ({ porta, dono, codigo, sala }) => {
  assert.match(codigo, /^[A-Z2-9]{5}$/);
  assert.equal(sala.id, 1);
  const a = await convidado(porta, codigo.toLowerCase());
  const b = await convidado(porta, codigo);
  assert.equal(a.resposta.t, 'entrou');
  assert.deepEqual(await dono.proxima(), { t: 'chegou', id: a.resposta.id });
  assert.deepEqual(await dono.proxima(), { t: 'chegou', id: b.resposta.id });

  a.c.pacote(1, 'oi');
  const noDono = await dono.proxima();
  assert.equal(noDono.readInt32LE(0), a.resposta.id);
  assert.equal(noDono.toString('utf8', 4), 'oi');

  dono.pacote(0, 'todos');
  assert.equal((await a.c.proxima()).toString('utf8', 4), 'todos');
  assert.equal((await b.c.proxima()).readInt32LE(0), 1);
  dono.pacote(-a.resposta.id, 'menos a');
  assert.equal((await b.c.proxima()).toString('utf8', 4), 'menos a');
  dono.pacote(a.resposta.id, 'so a');
  assert.equal((await a.c.proxima()).toString('utf8', 4), 'so a');
  assert.equal(b.c.quantas(), 0);
}));

test('recusa código errado, sala cheia, sala que começou e versão diferente', () => comSala({ maxPorSala: 2 }, async ({ porta, dono, codigo }) => {
  assert.equal((await convidado(porta, 'ZZZZZ')).resposta.motivo, 'nao_achei');
  await convidado(porta, codigo);
  assert.equal((await convidado(porta, codigo)).resposta.motivo, 'cheia');
  dono.dizer({ t: 'trancar', sim: true });
  await dono.proxima();
  await new Promise((r) => { setTimeout(r, 30); });
  assert.equal((await convidado(porta, codigo)).resposta.motivo, 'comecou');
  const velho = await ligar(porta);
  velho.dizer({ t: 'criar', v: 99 });
  assert.equal((await velho.proxima()).motivo, 'versao');
}));

test('avisa quem saiu e fecha a sala quando o dono sai', () => comSala({}, async ({ s, porta, dono, codigo }) => {
  const a = await convidado(porta, codigo);
  const b = await convidado(porta, codigo);
  await dono.proxima();
  await dono.proxima();
  a.c.ws.close();
  assert.deepEqual(await dono.proxima(), { t: 'saiu', id: a.resposta.id });
  dono.ws.close();
  assert.deepEqual(await b.c.proxima(), { t: 'fechou', codigo: 4003 });
  assert.equal(s.salas.size, 0);
}));

test('pedido quebrado e conexões demais não derrubam o servidor', () => comSala({ maxPorIp: 3 }, async ({ porta }) => {
  const ruim = await ligar(porta);
  ruim.ws.send('{isso nao e json');
  assert.equal((await ruim.proxima()).motivo, 'pedido');
  const nulo = await ligar(porta);
  nulo.ws.send('null');
  assert.equal((await nulo.proxima()).motivo, 'pedido');
  await nulo.proxima();
  const abertas = [await ligar(porta), await ligar(porta)];
  const demais = await ligar(porta);
  assert.equal((await demais.proxima()).motivo, 'lotado');
  assert.equal(abertas.length, 2);
}));
