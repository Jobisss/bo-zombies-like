"""Faz o "uuuh" dos espíritos da LutoGun (dados/sons/fantasma.wav): três vozes que sobem, tremem e caem.
Uso: python3 ferramentas/gerar_som_fantasma.py
"""
from pathlib import Path
import math
import struct
import wave

TAXA = 22050
DURACAO = 0.95
# (vezes a nota, atraso em s, volume)
VOZES = ((1.0, 0.00, 0.60), (1.26, 0.05, 0.36), (0.5, 0.0, 0.30))

n = int(TAXA * DURACAO)
som = [0.0] * n
for vezes, atraso, volume in VOZES:
    fase = 0.0
    for i in range(int(atraso * TAXA), n):
        t = i / TAXA - atraso
        u = t / (DURACAO - atraso)
        nota = (330 + 250 * math.sin(math.pi * min(u * 1.25, 1.0)) - 90 * u) * vezes
        fase += math.tau * (nota * (1 + 0.022 * math.sin(math.tau * 7.0 * t))) / TAXA
        envelope = min(t / 0.10, 1.0) * (1 - u) ** 1.3
        # quase só a nota, com um pouco de "boca" (parciais) e sopro
        som[i] += volume * envelope * (math.sin(fase) + 0.22 * math.sin(2 * fase) + 0.10 * math.sin(3 * fase))
pico = max(map(abs, som))
quadros = b"".join(struct.pack("<h", int(s / pico * 0.55 * 32767)) for s in som)
saida = Path(__file__).resolve().parent.parent / "dados" / "sons" / "fantasma.wav"
with wave.open(str(saida), "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(TAXA)
    w.writeframes(quadros)
print(saida, saida.stat().st_size)
