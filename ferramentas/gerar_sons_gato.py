"""Ronronar do Gato: dados/sons/cenas/ronronar.ogg. Ruído grave que pulsa 25 vezes por segundo, mais
forte ao soltar o ar do que ao puxar.

Uso: pip install numpy scipy && python3 ferramentas/gerar_sons_gato.py   (precisa do ffmpeg)
"""
import subprocess
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
SAIDA = Path(__file__).resolve().parent.parent / "dados" / "sons" / "cenas" / "ronronar.ogg"

rng = np.random.default_rng(3)
t = np.arange(int(SR * 3.2)) / SR
folego = np.where(t % 1.6 < 0.85, 1.0, 0.55)
folego = sosfilt(butter(1, 6, fs=SR, output="sos"), folego)
pulso = 0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(23 + 3 * folego) / SR)
ruido = rng.standard_normal(len(t))
corpo = sosfilt(butter(2, [60, 420], "bandpass", fs=SR, output="sos"), ruido)
ar = sosfilt(butter(2, [900, 2600], "bandpass", fs=SR, output="sos"), ruido)
s = (corpo * pulso ** 3 + 0.10 * ar * pulso ** 2) * folego
s *= np.clip(t / 0.25, 0, 1) * np.clip((t[-1] - t) / 0.5, 0, 1)
s = s / np.abs(s).max() * 0.8
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                "-c:a", "libvorbis", "-q:a", "3", str(SAIDA)], input=s.astype("<f4").tobytes(), check=True)
