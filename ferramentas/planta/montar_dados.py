import json, math, collections
P = json.load(open('pecas.json')); C = json.load(open('celulas2.json')); S = json.load(open('seg.json'))
comp = S['comp']; porta_de = S['porta_de']
def nivel(y):
    if y < 2.0: return 0
    if y < 5.5: return 1
    if y < 7.9: return 2
    return 3
NIV = ["Térreo", "1º andar", "2º andar", "3º andar"]
r2 = lambda v: round(v, 2)
# ---- cômodos
rooms = collections.defaultdict(lambda: {'cel': [], 'ys': [], 'aces': 0})
for c, k in zip(C, comp):
    if k < 0: continue
    R = rooms[k]; R['cel'].append([r2(c[0]), r2(c[2])]); R['ys'].append(c[1]); R['aces'] += (c[3] == 0)
# índice de células para achar o cômodo de um ponto
grade = {}
for c, k in zip(C, comp):
    grade.setdefault((round(c[0] / .5), round(c[2] / .5)), []).append((c[1], k, c))
def comodo_em(x, y, z, raio=2):
    best = None
    for dx in range(-raio, raio + 1):
        for dz in range(-raio, raio + 1):
            for cy, k, c in grade.get((round(x / .5) + dx, round(z / .5) + dz), []):
                if k < 0 or abs(cy - y) > 1.2: continue
                d = math.hypot(c[0] - x, c[2] - z) + abs(cy - y) * 0.3
                if best is None or d < best[0]: best = (d, k)
    return best[1] if best else None
def centro(p):
    pts = [c for b in p['cx'] for c in b['c']]
    if pts: return sum(q[0] for q in pts) / len(pts), sum(q[1] for q in pts) / len(pts)
    if 'ab' in p: a = p['ab']; return (a[0] + a[3]) / 2, (a[2] + a[5]) / 2
    return p['x'], p['z']
conteudo = collections.defaultdict(collections.Counter)
cat = collections.defaultdict(collections.Counter)
spawns = []; especiais = []
for i, p in enumerate(P):
    x, z = centro(p)
    k = comodo_em(x, p['y'] + 0.1, z)
    if p['id'] == 'ponto_nascimento':
        spawns.append({'x': r2(p['x']), 'z': r2(p['z']), 'y': r2(p['y']), 'n': nivel(p['y']), 'area': p['rotulo'] or 'Início', 'room': k})
    if p['id'] in ('spawn_jogador', 'arma_parede', 'caixa_municao', 'kit_medico', 'porta_paga', 'barricada'):
        especiais.append({'t': p['id'], 'x': r2(x), 'z': r2(z), 'n': nivel(p['y'] + 0.1), 'rot': p['rotulo'], 'preco': p['preco'], 'room': k})
    if k is not None:
        conteudo[k][p['id']] += 1; cat[k][p['cat']] += 1
# nomes
def nome(k, R):
    c = conteudo[k]; xs = [q[0] for q in R['cel']]; zs = [q[1] for q in R['cel']]
    w, h = max(xs) - min(xs) + .5, max(zs) - min(zs) + .5
    if c['spawn_jogador']: return 'Escritório do início'
    if c['barricada']: return 'Recepção da rua'
    if c['vaso_sanitario']: return 'Banheiro'
    if cat[k]['Marcenaria'] >= 4: return 'Galpão da marcenaria'
    if c['video_wall_noc'] or c['rack_servidor']: return 'Sala do NOC'
    if c['mesa_copa'] or c['frigobar_copa'] or c['bancada_pia_copa']: return 'Copa'
    if c['mesa_audio'] or c['microfone_mesa']: return 'Estúdio'
    mon = c['monitor_refinado'] + c['monitor']
    if mon >= 8: return 'Sala de computadores' if c['mesa_grande_refinada'] or mon > 20 else 'Escritório'
    if mon >= 2: return 'Escritório'
    if max(w, h) / max(min(w, h), .5) > 3.2: return 'Corredor'
    if len(R['cel']) < 40: return 'Passagem'
    return 'Sala'
lista = []
for k, R in sorted(rooms.items()):
    ys = R['ys']; y = collections.Counter(round(v, 1) for v in ys).most_common(1)[0][0]
    lista.append({'k': k, 'nome': nome(k, R), 'n': nivel(y), 'y': y, 'cel': R['cel'], 'm2': len(R['cel']) * .25,
                  'aces': R['aces'] > 0, 'itens': sum(conteudo[k].values())})
# numerar nomes repetidos
cont = collections.Counter((r['nome'], r['n']) for r in lista); seq = collections.Counter()
for r in sorted(lista, key=lambda r: (min(q[1] for q in r['cel']), min(q[0] for q in r['cel']))):
    if cont[(r['nome'], r['n'])] > 1:
        seq[(r['nome'], r['n'])] += 1; r['nome'] += ' ' + str(seq[(r['nome'], r['n'])])
# área da progressão de cada cômodo (pelos spawns dentro)
for r in lista:
    ar = [s['area'] for s in spawns if s['room'] == r['k']]
    r['area'] = collections.Counter(ar).most_common(1)[0][0] if ar else ''
# ---- portas
TIPO = {'porta_vidro': 'Porta de vidro', 'porta_paga': 'Porta paga', 'escada': 'Escada', 'escada_ferro': 'Escada de ferro'}
portas = []
for pi, rs in S['lig'].items():
    p = P[int(pi)]; x, z = centro(p)
    t = TIPO.get(p['id'], {'porta': 'Porta', 'vao': 'Vão', 'vidro': 'Porta de vidro'}.get(p.get('ab_tipo', ''), 'Porta'))
    portas.append({'i': int(pi), 't': t, 'x': r2(x), 'z': r2(z), 'n': nivel(p['y'] + 0.1), 'rooms': rs, 'preco': p['preco'], 'rot': p['rotulo']})
# porta comum só liga cômodos do mesmo andar; tira cômodos fantasmas (sem acesso e pequenos)
nivel_room = {r['k']: r['n'] for r in lista}
for d in portas:
    if not d['t'].startswith('Escada'):
        d['rooms'] = [k for k in d['rooms'] if nivel_room.get(k) == d['n']]
viz = collections.defaultdict(set)
for d in portas:
    for a in d['rooms']:
        for b in d['rooms']:
            if a != b: viz[a].add(b)
vistos = {0}; fila = [0]
while fila:
    a = fila.pop()
    for b in viz[a]:
        if b not in vistos: vistos.add(b); fila.append(b)
for r in lista: r['aces'] = r['k'] in vistos
lista = [r for r in lista if r['aces'] or r['m2'] >= 12]
validos = {r['k'] for r in lista}
for d in portas: d['rooms'] = [k for k in d['rooms'] if k in validos]
portas = [d for d in portas if d['rooms']]
# portas de vidro em fila (mesmos 2 cômodos): junta numa porta larga
junt = collections.defaultdict(list)
for d in portas: junt[(d['t'], tuple(d['rooms']))].append(d)
portas2 = []
for (t, rs), ds in junt.items():
    if t == 'Porta de vidro' and len(ds) > 2:
        portas2.append(dict(ds[0], x=r2(sum(d['x'] for d in ds) / len(ds)), z=r2(sum(d['z'] for d in ds) / len(ds)), t='Fachada de vidro (%d portas)' % len(ds)))
    else: portas2 += ds
# ---- desenho por andar
def classe(p):
    if p['id'] in ('chao', 'escada', 'escada_ferro'): return 'piso'
    if p['id'] == 'laje': return None
    if p['id'] in ('parede', 'parede_perfurada', 'painel_vidro', 'porta_vidro', 'porta_paga', 'barricada'): return {'painel_vidro': 'vidro', 'porta_vidro': 'vidro', 'porta_paga': 'paga', 'barricada': 'paga'}.get(p['id'], 'parede')
    if p['cat'] == 'Iluminação': return None
    if p['id'] in ('ponto_nascimento', 'spawn_jogador'): return None
    return 'movel'
desenho = [[] for _ in NIV]
for p in P:
    cl = classe(p)
    if not cl: continue
    caixas = p['cx'] or ([{'c': [[p['ab'][0], p['ab'][2]], [p['ab'][3], p['ab'][2]], [p['ab'][3], p['ab'][5]], [p['ab'][0], p['ab'][5]]], 'y0': p['ab'][1], 'y1': p['ab'][4]}] if 'ab' in p else [])
    for b in caixas:
        for n in range(4):
            fl = [0.3, 3.1, 6.2, 9.0][n]
            if cl == 'piso':
                ok = nivel(b['y1']) == n
            elif cl in ('parede', 'vidro', 'paga'):
                # parede começa perto do chão deste andar (parede alta de baixo não aparece em cima)
                faixa = [(-1.0, 1.6), (2.4, 5.2), (5.4, 7.6), (7.6, 10.5)][n]
                ok = faixa[0] <= b['y0'] < faixa[1] and b['y1'] > b['y0'] + 0.5
            else:
                ok = nivel(b['y0'] + 0.05) == n and b['y1'] - b['y0'] > 0.05
            if ok:
                desenho[n].append([cl, [[r2(q[0]), r2(q[1])] for q in b['c']], r2(b['y1'])])
dados = {'niveis': NIV, 'rooms': lista, 'portas': portas2, 'spawns': spawns, 'esp': especiais, 'des': desenho}
json.dump(dados, open('dados.json', 'w'), separators=(',', ':'), ensure_ascii=False)
for r in lista: print(r['k'], r['nome'], NIV[r['n']], r['m2'], 'acessivel' if r['aces'] else 'SEM ACESSO', r['area'], r['itens'])
for d in portas2: print(d['t'], d['rooms'], NIV[d['n']])
import os; print(os.path.getsize('dados.json'))
