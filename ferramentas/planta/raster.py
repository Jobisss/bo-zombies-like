import json, math
P = json.load(open('pecas.json')); C = json.load(open('celulas.json'))
PASSO = 0.5
def dist_poly(px, pz, poly):
    # 0 se dentro; senão distância até a borda
    dentro = True; best = 1e9
    n = len(poly)
    for i in range(n):
        ax, az = poly[i]; bx, bz = poly[(i+1) % n]
        cr = (bx-ax)*(pz-az) - (bz-az)*(px-ax)
        if cr < 0: dentro = False
        dx, dz = bx-ax, bz-az; L = dx*dx+dz*dz or 1e-9
        t = max(0, min(1, ((px-ax)*dx+(pz-az)*dz)/L))
        best = min(best, math.hypot(px-ax-t*dx, pz-az-t*dz))
    if not dentro:
        # tenta orientação inversa
        dentro = all(((poly[(i+1)%n][0]-poly[i][0])*(pz-poly[i][1]) - (poly[(i+1)%n][1]-poly[i][1])*(px-poly[i][0])) >= 0 for i in range(n)) or \
                 all(((poly[(i+1)%n][0]-poly[i][0])*(pz-poly[i][1]) - (poly[(i+1)%n][1]-poly[i][1])*(px-poly[i][0])) <= 0 for i in range(n))
    return 0.0 if dentro else best
caixas = [(b['c'], b['y0'], b['y1']) for p in P for b in p['cx']]
pisos = [(b['c'], b['y1']) for p in P if p['id'] in ('chao',) for b in p['cx']]
bfs = {}
for c in C: bfs.setdefault((round(c[0]/PASSO), round(c[2]/PASSO)), []).append(c[1])
x0off = C[0][0] % PASSO; z0off = C[0][2] % PASSO
novas = []
for poly, top in pisos:
    xs = [q[0] for q in poly]; zs = [q[1] for q in poly]
    gx = math.ceil((min(xs)-x0off)/PASSO); 
    while gx*PASSO+x0off <= max(xs):
        x = gx*PASSO+x0off
        gz = math.ceil((min(zs)-z0off)/PASSO)
        while gz*PASSO+z0off <= max(zs):
            z = gz*PASSO+z0off; gz += 1
            if dist_poly(x, z, poly) > 0: continue
            k = (round(x/PASSO), round(z/PASSO))
            if any(abs(y-top) < 0.5 for y in bfs.get(k, [])): continue
            # mais alto chão aqui? (peça de chão em cima de outra)
            livre = True
            for cp, y0, y1 in caixas:
                if y1 > top + 0.3 and y0 < top + 1.7 and dist_poly(x, z, cp) < 0.3:
                    livre = False; break
            if livre:
                bfs.setdefault(k, []).append(top); novas.append([x, top, z, 1])
        gx += 1
print('novas', len(novas))
json.dump([c + [0] for c in C] + novas, open('celulas2.json', 'w'))
