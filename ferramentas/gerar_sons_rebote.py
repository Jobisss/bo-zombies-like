"""Sons do escudo do Sargento Rebote: python3 ferramentas/gerar_sons_rebote.py
rebote_metal (batida na placa) e rebote_voo (escudo girando no ar)."""
import wave
from pathlib import Path
import numpy as np

TAXA = 22050
PASTA = Path(__file__).resolve().parent.parent / "dados" / "sons"
acaso = np.random.default_rng(25)


def salvar(nome, s):
    s = s / np.abs(s).max() * 0.8
    with wave.open(str(PASTA / f"{nome}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(TAXA)
        w.writeframes((s * 32767).astype("<i2").tobytes())


t = np.arange(int(TAXA * 0.45)) / TAXA
metal = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * q)
            for f, a, q in [(310, 1.0, 14), (743, .7, 11), (1187, .5, 13), (1930, .35, 18), (3110, .2, 26)])
metal += acaso.normal(0, 1, t.size) * np.exp(-t * 90) * 0.9
salvar("rebote_metal", metal * np.minimum(1, (t[-1] - t) / 0.05))

t = np.arange(int(TAXA * 0.6)) / TAXA
ruido = np.convolve(acaso.normal(0, 1, t.size), np.ones(9) / 9, "same")
giro = 0.55 + 0.45 * np.sin(2 * np.pi * 13 * t)
salvar("rebote_voo", (ruido * 1.5 + 0.25 * np.sin(2 * np.pi * 190 * t)) * giro * np.sin(np.pi * t / t[-1]) ** 0.8)
