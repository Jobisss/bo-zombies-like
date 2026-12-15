# Gera dados/mundo/comodos.json para o jogo (cômodos, portas com os dois lados, spawns)
import json, collections, sys
S = json.load(open('seg.json')); D = json.load(open('dados.json')); P = json.load(open('pecas.json'))
C = json.load(open('celulas2.json'))
validos = {r['k'] for r in D['rooms'] if r['aces']}
rooms = []
for r in D['rooms']:
    if r['k'] not in validos: continue
    rooms.append({'id': r['k'], 'nome': r['nome'], 'andar': r['n'], 'y': r['y'], 'm2': r['m2']})
cel = collections.defaultdict(list)
for c, k in zip(C, S['comp']):
    if k in validos: cel[k].append([round(c[0] * 2), round(c[2] * 2), round(c[1], 2)])
for r in rooms: r['cel'] = cel[r['id']]
portas = []
for pi, d in S['lados'].items():
    lados = [l for l in d['lados'] if l['room'] in validos]
    if not lados: continue
    p = P[int(pi)]
    portas.append({'peca': int(pi), 'tipo': p['id'] if p['id'] != 'parede' else 'vao_' + str(p.get('ab_tipo', '')),
                   'c': [round(v, 3) for v in d['c']], 'u': [round(v, 4) for v in d['u']], 'larg': round(d['larg'], 3), 'esp': round(d['esp'], 3),
                   'lados': [{'room': l['room'], 'p': [round(l['p'][0], 3), round(l['p'][1], 3)], 'n': [round(l['n'][0], 4), round(l['n'][1], 4)]} for l in lados]})
# porta de vidro em fila entre os mesmos cômodos vira um grupo só
grupos = collections.defaultdict(list)
for i, d in enumerate(portas):
    grupos[(d['tipo'], tuple(sorted(l['room'] for l in d['lados'])))].append(i)
for (t, rs), ids in grupos.items():
    g = ids[0] if not (t == 'porta_vidro' and len(ids) > 2) else min(ids)
    for i in ids: portas[i]['grupo'] = g if (t == 'porta_vidro' and len(ids) > 2) else i
spawns = [{'x': s['x'], 'y': s['y'], 'z': s['z'], 'room': s['room'], 'area': s['area']} for s in D['spawns'] if s['room'] in validos]
out = {'versao': 1, 'mapa': 'sala1_referencia_otimizada', 'comodos': rooms, 'portas': portas, 'spawns': spawns}
json.dump(out, open(sys.argv[1], 'w'), separators=(',', ':'), ensure_ascii=False)
print('comodos', len(rooms), 'portas', len(portas), 'grupos', len(set(p['grupo'] for p in portas)), 'spawns', len(spawns))
for p in portas: print(p['peca'], p['tipo'], [ (l['room']) for l in p['lados']], p['grupo'])
