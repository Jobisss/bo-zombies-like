import json, math, collections, sys
P = json.load(open('pecas.json'))
C = json.load(open('celulas2.json'))
PASSO = 0.5

def nivel(y):
    if y < 2.0: return 0
    if y < 5.5: return 1
    if y < 7.9: return 2
    return 3
NOMES_NIVEL = ["Térreo", "1º andar", "2º andar", "3º andar"]

def hull(p):
    pts = [c for b in p['cx'] for c in b['c']]
    if not pts and 'ab' in p:
        a = p['ab']; pts = [[a[0], a[2]], [a[3], a[2]], [a[3], a[5]], [a[0], a[5]]]
    return pts

def obb(p):
    # retângulo orientado da peça: usa o giro e os pontos
    pts = hull(p)
    if not pts: return None
    g = math.radians(p.get('giro', 0.0))
    ux, uz = math.cos(g), -math.sin(g)
    vx, vz = math.sin(g), math.cos(g)
    us = [x*ux + z*uz for x, z in pts]; vs = [x*vx + z*vz for x, z in pts]
    return (ux, uz, vx, vz, min(us), max(us), min(vs), max(vs))

def dentro(o, x, z, m=0.0, mu=None):
    ux, uz, vx, vz, u0, u1, v0, v1 = o
    u = x*ux + z*uz; v = x*vx + z*vz
    mu = m if mu is None else mu
    return u0 - mu <= u <= u1 + mu and v0 - m <= v <= v1 + m

def vao_da_parede(p, o):
    # o vão é o buraco entre as caixas de baixo (batentes) ao longo da parede
    ux, uz, vx, vz, u0, u1, v0, v1 = o
    base = min(b['y0'] for b in p['cx'])
    iv = sorted((min(c[0]*ux + c[1]*uz for c in b['c']), max(c[0]*ux + c[1]*uz for c in b['c'])) for b in p['cx'] if b['y0'] <= base + 0.15)
    gaps = []
    cur = u0
    for a, b in iv:
        if a - cur > 0.5: gaps.append((cur, a))
        cur = max(cur, b)
    if u1 - cur > 0.5: gaps.append((cur, u1))
    if not gaps: return o
    a, b = max(gaps, key=lambda g: g[1] - g[0])
    return (ux, uz, vx, vz, a, b, v0, v1)

def yfaixa(p):
    ys = [b['y0'] for b in p['cx']] + [b['y1'] for b in p['cx']]
    if not ys and 'ab' in p: ys = [p['ab'][1], p['ab'][4]]
    return (min(ys), max(ys)) if ys else (p['y'], p['y'] + 2)

# conectores: portas de vidro, portas pagas, aberturas de parede, escadas
conect = []
for i, p in enumerate(P):
    tipo = None
    if p['id'] == 'porta_vidro' and not p['cx'] and p.get('sx', 1) <= 1.3: tipo = 'porta'
    elif p['id'] == 'porta_paga': tipo = 'porta_paga'
    elif p['id'] in ('parede', 'parede_perfurada') and p.get('ab_tipo') in ('porta', 'vao', 'vidro'): tipo = 'abertura'
    elif p['id'] in ('escada', 'escada_ferro'): tipo = 'escada'
    elif p['id'] == 'porta_branca_copa': tipo = 'porta'
    if tipo:
        o = obb(p)
        if o and tipo == 'abertura': o = vao_da_parede(p, o)
        if o: conect.append((i, tipo, o, yfaixa(p)))

def conector_de(c):
    x, y, z = c
    for i, tipo, o, (y0, y1) in conect:
        m = 0.3 if tipo != 'escada' else 0.0
        mu = 0.05 if tipo == 'abertura' else m
        if y0 - 0.6 <= y <= y1 + 0.2 and dentro(o, x, z, m, mu):
            return i
    return None

key = lambda c: (round(c[0] / PASSO), round(c[2] / PASSO))
cels = [(c[0], c[1], c[2]) for c in C]
idx = {}
for n, c in enumerate(cels):
    idx.setdefault(key(c), []).append(n)
def vizinhos(n):
    c = cels[n]; kx, kz = key(c)
    for dx, dz in ((1,0),(-1,0),(0,1),(0,-1)):
        for m in idx.get((kx+dx, kz+dz), []):
            if abs(cels[m][1] - c[1]) <= 0.5: yield m

porta_de = [conector_de(c) for c in cels]
# componentes sem as células de porta
comp = [-1] * len(cels); ncomp = 0
for n in range(len(cels)):
    if comp[n] >= 0 or porta_de[n] is not None: continue
    pilha = [n]; comp[n] = ncomp
    while pilha:
        a = pilha.pop()
        for b in vizinhos(a):
            if comp[b] < 0 and porta_de[b] is None:
                comp[b] = ncomp; pilha.append(b)
    ncomp += 1
tam = collections.Counter(c for c in comp if c >= 0)
# componentes minúsculos (soleira, pedaço de corredor) entram no vizinho maior
for _ in range(3):
    for n in range(len(cels)):
        if comp[n] >= 0 and tam[comp[n]] < 8:
            viz = [comp[m] for m in vizinhos(n) if comp[m] >= 0 and tam[comp[m]] >= 8]
            if viz:
                old = comp[n]; new = collections.Counter(viz).most_common(1)[0][0]
                for k in range(len(cels)):
                    if comp[k] == old: comp[k] = new
                tam = collections.Counter(c for c in comp if c >= 0)
# células de porta: liga os cômodos vizinhos
ligacoes = collections.defaultdict(set)
celulas_porta = collections.defaultdict(list)
for n in range(len(cels)):
    if porta_de[n] is None: continue
    celulas_porta[porta_de[n]].append(n)
    # flood pela porta toda até achar cômodos
for pi, ns in celulas_porta.items():
    vistos = set(ns); fila = list(ns); rooms = set()
    while fila:
        a = fila.pop()
        for b in vizinhos(a):
            if comp[b] >= 0: rooms.add(comp[b])
            elif b not in vistos and porta_de[b] is not None:
                vistos.add(b); fila.append(b)
    ligacoes[pi] = rooms
# sondas dos dois lados de cada porta (a grade de 0,5 m pode não ter célula dentro de um vão estreito)
def comodo_perto(x, z, y0, y1, raio=0.8):
    best = None
    for dx in (-1, 0, 1):
        for dz in (-1, 0, 1):
            for m in idx.get((round(x / PASSO) + dx, round(z / PASSO) + dz), []):
                c = cels[m]
                if comp[m] < 0 or not (y0 - 0.5 <= c[1] <= y1 + 0.3): continue
                d = ((c[0]-x)**2 + (c[2]-z)**2) ** .5
                if d <= raio and (best is None or d < best[0]): best = (d, comp[m])
    return best[1] if best else None
lados = {}
for i, tipo, o, (y0, y1) in conect:
    ux, uz, vx, vz, u0, u1, v0, v1 = o
    um, vm = (u0 + u1) / 2, (v0 + v1) / 2
    if tipo in ('porta', 'abertura'):
        for s_ in (-1, 1):
            v = vm + s_ * ((v1 - v0) / 2 + 0.6)
            x = um * ux + v * vx; z = um * uz + v * vz
            k = comodo_perto(x, z, y0, y0 + 0.6, 0.9)
            if k is not None:
                lados.setdefault(i, {'tipo': tipo, 'c': [um * ux + vm * vx, y0, um * uz + vm * vz], 'u': [ux, uz], 'larg': u1 - u0, 'esp': v1 - v0, 'lados': []})
                lados[i]['lados'].append({'room': k, 'p': [x, z], 'n': [s_ * vx, s_ * vz]})
    pts = []
    for s_ in (-1, 1):
        pts.append((um, vm + s_ * ((v1 - v0) / 2 + 0.55)))
        if tipo == 'escada' or tipo == 'porta_paga':
            pts.append((um + s_ * ((u1 - u0) / 2 + 0.55), vm))
    for u, v in pts:
        x = u * ux + v * vx; z = u * uz + v * vz
        k = comodo_perto(x, z, y0, y1 if tipo == 'escada' else y0 + 0.6)
        if k is not None: ligacoes.setdefault(i, set()).add(k)
print('componentes', len(tam), sorted(tam.values(), reverse=True)[:30])
print('portas', {P[k]['id'] + str(k): sorted(v) for k, v in ligacoes.items()})
json.dump({'lados': lados, 'comp': comp, 'porta_de': porta_de, 'lig': {k: sorted(v) for k, v in ligacoes.items()}}, open('seg.json', 'w'))
