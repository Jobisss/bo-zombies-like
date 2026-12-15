"""Sons das cenas de conversa (dados/sons/cenas/*.ogg). Uso:
    python ferramentas/gerar_sons_cenas.py <pasta com sfx/ ui/ e gato/ baixados>
A maioria é criada aqui (síntese); alguns são gravações CC0 convertidas (BAIXADOS). Origem de cada
um em docs/creditos.md. Precisa de numpy, scipy e ffmpeg.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt

BAIXOU = Path(sys.argv[1])
DEST = Path(__file__).resolve().parent.parent / "dados" / "sons" / "cenas"
DEST.mkdir(parents=True, exist_ok=True)
SR = 32000
rng = np.random.default_rng(11)
# nome no jogo -> arquivo baixado
BAIXADOS = {
    "passar": "ui/x/Audio/select_001.ogg", "escolher": "ui/x/Audio/tick_001.ogg", "confirmar": "ui/x/Audio/confirmation_001.ogg",
    "porta_abre": "sfx/x/door_open.ogg", "chave": "sfx/x/key_open_01.ogg",
    "miau": "gato/kitten_mew-1.wav",
}


def gravar(nome, s, pico=0.7, ponta=True):
    s = s / (np.abs(s).max() + 1e-9) * pico
    if ponta:
        k = min(200, len(s) // 20)
        s[:k] *= np.linspace(0, 1, k)
        s[-k:] *= np.linspace(1, 0, k)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "3", str(DEST / (nome + ".ogg"))], input=s.astype("<f4").tobytes(), check=True)


def ler(caminho):
    r = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(caminho), "-f", "f32le", "-ar", str(SR), "-ac", "1", "-"],
                       capture_output=True, check=True)
    return np.frombuffer(r.stdout, dtype="<f4").copy()


def faixa(x, a, b):
    return sosfilt(butter(2, [a, b], "bandpass", fs=SR, output="sos"), x)


def tempo(seg):
    return np.arange(int(SR * seg)) / SR


def ruido_ciclico(seg, curva):
    """Ruído que emenda no próprio começo (para tocar em repetição); curva(f) = força de cada frequência."""
    n = int(SR * seg)
    f = np.fft.rfftfreq(n, 1 / SR)
    e = curva(np.maximum(f, 1.0)) * np.exp(2j * np.pi * rng.random(len(f)))
    e[0] = 0
    r = np.fft.irfft(e, n)
    return r / np.abs(r).max()


def por(base, som, onde, forca=1.0):
    """Soma o som na base, dando a volta no fim (repetição sem corte)."""
    i = (int(onde * SR) + np.arange(len(som))) % len(base)
    np.add.at(base, i, som * forca)


# teclado: rajadas de teclas, cada uma com a batida e a volta
n = 8.0
teclas = np.zeros(int(SR * n))
t = 0.1
while t < n - 0.2:
    for _ in range(rng.integers(3, 12)):
        tt = tempo(0.05)
        desce = faixa(rng.standard_normal(len(tt)), 900, 3800) * np.exp(-tt / 0.006)
        desce += 0.6 * np.sin(2 * np.pi * rng.uniform(170, 240) * tt) * np.exp(-tt / 0.012)
        sobe = faixa(rng.standard_normal(len(tt)), 2200, 6000) * np.exp(-tt / 0.004)
        f = rng.uniform(0.5, 1.0)
        por(teclas, desce, t, f)
        por(teclas, sobe, t + rng.uniform(0.05, 0.08), f * 0.35)
        t += rng.uniform(0.08, 0.2)
    t += rng.uniform(0.3, 0.9)
gravar("teclado", teclas, 0.6, False)

# passos no piso
for k in range(4):
    tt = tempo(0.22)
    f = rng.uniform(85, 110)
    s = np.sin(2 * np.pi * f * tt * (1 - tt)) * np.exp(-tt / 0.03)
    s += 0.5 * faixa(rng.standard_normal(len(tt)), 500, 2400) * np.exp(-tt / 0.014)
    bico = np.zeros(len(tt))
    i = int(SR * rng.uniform(0.06, 0.08))
    bico[i:] = (faixa(rng.standard_normal(len(tt)), 700, 3000) * np.exp(-tt / 0.018))[:len(tt) - i]
    gravar("passo_%d" % (k + 1), s + 0.3 * bico, 0.6)

# cadeira de rodinha girando: rolar baixinho e um rangido
tt = tempo(0.9)
s = faixa(rng.standard_normal(len(tt)), 120, 700) * np.sin(np.pi * tt / 0.9) ** 2
f = 310 + 60 * np.sin(2 * np.pi * 1.3 * tt)
s += 0.12 * np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * np.exp(-((tt - 0.4) / 0.09) ** 2)
gravar("cadeira", faixa(s, 100, 2500), 0.5)

# voz: sílabas curtas sem palavra (o tom de cada personagem muda no jogo)
for k, (f1, f2) in enumerate([(650, 1150), (480, 1700), (420, 950)]):
    tt = tempo(0.075)
    f0 = 170 * (1 + 0.05 * np.sin(2 * np.pi * 7 * tt))
    dente = 2 * ((np.cumsum(f0) / SR) % 1) - 1
    s = faixa(dente, f1 * 0.8, f1 * 1.25) + 0.5 * faixa(dente, f2 * 0.85, f2 * 1.15) + 0.25 * np.sin(2 * np.pi * 170 * tt)
    gravar("voz_%d" % (k + 1), s * np.sin(np.pi * tt / tt[-1]) ** 0.7, 0.5)

# porta trancada: a maçaneta bate duas vezes
base = np.zeros(int(SR * 0.5))
for onde, forca in ((0.02, 1.0), (0.17, 0.8), (0.30, 0.35)):
    tt = tempo(0.1)
    s = faixa(rng.standard_normal(len(tt)), 300, 2600) * np.exp(-tt / 0.012)
    s += 0.5 * (np.sin(2 * np.pi * 820 * tt) + np.sin(2 * np.pi * 1330 * tt)) * np.exp(-tt / 0.02)
    por(base, s, onde, forca)
gravar("porta_trancada", base, 0.6)

# ambiente do escritório: ar-condicionado e um fundo grave (repetição)
s = ruido_ciclico(12, lambda f: f ** -0.9 * (f > 40) * np.exp(-f / 2600))
tt = tempo(12)
s += 0.05 * np.sin(2 * np.pi * 60 * tt) + 0.03 * np.sin(2 * np.pi * 120 * tt)
gravar("ambiente_escritorio", s, 0.45, False)

# servidores do NOC: ventoinhas (repetição)
s = ruido_ciclico(8, lambda f: np.exp(-((f - 900) / 900) ** 2) + 2.5 * np.exp(-((f - 240) / 90) ** 2))
tt = tempo(8)
for f, a in ((118, 0.16), (236, 0.12), (472, 0.06), (1180, 0.025)):
    s += a * np.sin(2 * np.pi * f * tt + a * 30) * (1 + 0.2 * np.sin(2 * np.pi * 0.5 * tt))
gravar("servidores", s, 0.45, False)

# cena Matrix: acorde grave e estranho com bits caindo (repetição)
tt = tempo(12)
s = np.zeros(len(tt))
for f, a, v in ((55, 0.5, 1), (82.5, 0.35, 2), (110.25, 0.25, 3), (155.5, 0.16, 2), (233, 0.08, 5)):
    f = round(f * 12) / 12  # número inteiro de voltas em 12 s
    s += a * np.sin(2 * np.pi * f * tt + 1.5 * np.sin(2 * np.pi * v / 12 * tt)) * (0.7 + 0.3 * np.sin(2 * np.pi * v / 12 * tt + f))
for _ in range(90):
    q = tempo(0.12)
    por(s, np.sin(2 * np.pi * rng.choice([880, 1175, 1318, 1760, 2349]) * q) * np.exp(-q / 0.02), rng.uniform(0, 12), rng.uniform(0.02, 0.09))
gravar("matrix", s, 0.55, False)

# glitch: pedaços de tom quebrado (a tela vira Matrix)
s = np.zeros(int(SR * 0.6))
for k in range(14):
    q = tempo(rng.uniform(0.015, 0.05))
    por(s, np.sign(np.sin(2 * np.pi * rng.choice([90, 180, 440, 1250, 2600]) * q)) * rng.uniform(0.3, 1), k * 0.038)
gravar("glitch", np.round(faixa(s, 80, 6000) * 6) / 6 * np.linspace(1, 0.3, len(s)), 0.45)

# luz branca (teletransporte): sobe e some
tt = tempo(2.6)
sobe = np.minimum(tt / 1.5, 1) ** 2 * np.exp(-np.maximum(tt - 1.5, 0) / 0.35)
f = 110 * 2 ** (np.minimum(tt, 1.5) * 2.2)
fase = 2 * np.pi * np.cumsum(f) / SR
s = (np.sin(fase) + 0.6 * np.sin(1.5 * fase) + 0.4 * np.sin(2.01 * fase)) * sobe * 0.5
s += faixa(rng.standard_normal(len(tt)), 800, 7000) * sobe * 0.5
gravar("luz_branca", s, 0.6)

# acordando: som abafado que abre
tt = tempo(3.0)
r = rng.standard_normal(len(tt))
abre = np.clip(tt / 2.6, 0, 1)
s = faixa(r, 60, 260) * (1 - abre) + faixa(r, 200, 3000) * abre * 0.25
for onde in (0.2, 0.42, 1.25, 1.47):
    q = tempo(0.25)
    por(s, np.sin(2 * np.pi * 52 * q) * np.exp(-q / 0.06), onde, 1.4 * (1 - onde / 3))
gravar("acordar", s * np.sin(np.pi * tt / 3.0) ** 0.5, 0.5)

for nome, arq in BAIXADOS.items():
    s = ler(BAIXOU / arq)
    ativo = np.nonzero(np.abs(s) > 0.01 * np.abs(s).max())[0]
    gravar(nome, s[max(ativo[0] - 200, 0):ativo[-1] + 400], 0.6)

total = 0
for a in sorted(DEST.glob("*.ogg")):
    s = ler(a)
    total += a.stat().st_size
    print("%-22s %5.2f s  pico %.2f  rms %.3f  %d KB" % (a.stem, len(s) / SR, np.abs(s).max(), np.sqrt((s ** 2).mean()), a.stat().st_size // 1024))
print("total %d KB" % (total // 1024))
