"""Faz o tilintar das moedas (dados/sons/moedas.wav): três moedinhas batendo, uma logo depois da outra.
Uso: python3 ferramentas/gerar_som_moeda.py
"""
from pathlib import Path
import math
import struct
import wave

TAXA = 22050
# (quando começa, nota em Hz, volume)
BATIDAS = ((0.00, 2093, 0.75), (0.07, 2637, 0.65), (0.155, 3136, 0.55), (0.25, 2637, 0.28), (0.31, 3136, 0.18))
# parciais de metal: (vezes a nota, volume, queda por segundo)
PARCIAIS = ((1.0, 0.6, 13.0), (1.503, 0.28, 18.0), (2.76, 0.18, 32.0))

n = int(TAXA * 0.62)
som = [0.0] * n
for inicio, nota, volume in BATIDAS:
    for i in range(int(inicio * TAXA), n):
        t = i / TAXA - inicio
        ataque = min(t / 0.0015, 1.0)
        som[i] += volume * ataque * sum(v * math.exp(-q * t) * math.sin(math.tau * nota * k * t) for k, v, q in PARCIAIS)
pico = max(map(abs, som))
fim = int(TAXA * 0.03)
quadros = b"".join(struct.pack("<h", int(s / pico * 0.6 * 32767 * min(1.0, (n - i) / fim))) for i, s in enumerate(som))
saida = Path(__file__).resolve().parent.parent / "dados" / "sons" / "moedas.wav"
with wave.open(str(saida), "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(TAXA)
    w.writeframes(quadros)
print(saida, saida.stat().st_size)
