"""Telas dos monitores do Salão (dados/texturas_pecas/telas_monitor.png): 16 programas de 256 x 144 numa
folha 4 x 4. O shader "monitor" (scripts/telas_vivas.gd) escolhe uma para cada monitor e troca de tempos em tempos.
Uso: python3 ferramentas/textura_telas.py   (precisa de pillow)
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

PASTA = Path(__file__).resolve().parent.parent / "dados" / "texturas_pecas"
L, A, E = 256, 144, 3
B = (246, 244, 252)
T = (36, 30, 58)
AZUL, CIANO, VERDE, ROSA, AMARELO, VERMELHO, LILAS = (70, 120, 220), (96, 214, 236), (92, 206, 140), (244, 122, 168), (250, 206, 88), (232, 76, 88), (166, 140, 226)
sorte = random.Random(3)


def m(*v):
    return [int(k * E) for k in v]


class Tela:
    def __init__(self, fundo):
        self.im = Image.new("RGB", (L * E, A * E), fundo)
        self.d = ImageDraw.Draw(self.im)

    def r(self, x, y, l, a, cor, raio=0, borda=None):
        self.d.rounded_rectangle(m(x, y, x + l, y + a), raio * E, fill=cor, outline=borda, width=2 * E if borda else 0)

    def t(self, x, y, s, tam, cor, ancora="lm"):
        self.d.text(m(x, y), s, font=ImageFont.truetype("DejaVuSans-Bold.ttf", int(tam * E)), fill=cor, anchor=ancora)

    def o(self, x, y, raio, cor, borda=None):
        self.d.ellipse(m(x - raio, y - raio, x + raio, y + raio), fill=cor, outline=borda, width=2 * E if borda else 0)

    def linha(self, pts, cor, g=2):
        self.d.line(m(*pts), fill=cor, width=int(g * E), joint="curve")

    def poli(self, pts, cor):
        self.d.polygon(m(*pts), fill=cor)

    def janela(self, titulo, cor):
        self.r(0, 0, L, 18, cor)
        self.t(8, 9, titulo, 10, B)
        for k, c in enumerate((VERMELHO, AMARELO, VERDE)):
            self.o(L - 12 - k * 14, 9, 4, c)


def planilha():
    t = Tela(B)
    t.janela("Planilha final FINAL v7", (40, 140, 90))
    for i in range(6):
        for j in range(8):
            cor = (214, 240, 222) if j == 0 else ((255, 214, 220) if sorte.random() < 0.12 else B)
            t.r(6 + i * 41, 24 + j * 14.5, 40, 13.5, cor)
            t.r(10 + i * 41, 29 + j * 14.5, sorte.randint(12, 32), 4, (40, 140, 90) if j == 0 else (150, 146, 176))
    t.r(129, 67.5, 40, 13.5, None, 0, (40, 140, 90))
    return t


def correio():
    t = Tela((232, 236, 250))
    t.janela("E-mail  (999+)", AZUL)
    t.r(0, 18, 62, 126, (206, 214, 242))
    for k, s in enumerate(("Entrada", "Urgente", "+ Urgente", "Spam")):
        t.r(4, 24 + k * 17, 54, 14, AZUL if k == 2 else (206, 214, 242), 3)
        t.t(8, 31 + k * 17, s, 8, B if k == 2 else T)
    for k in range(6):
        t.r(67, 23 + k * 20, 184, 17, B, 3)
        t.o(76, 31.5 + k * 20, 5, [ROSA, CIANO, AMARELO, LILAS, VERDE, VERMELHO][k])
        t.r(86, 27 + k * 20, sorte.randint(50, 90), 4, T)
        t.r(86, 34 + k * 20, sorte.randint(90, 150), 3, (170, 170, 200))
    t.t(236, 32, "!", 12, VERMELHO, "mm")
    return t


def codigo():
    t = Tela((30, 26, 50))
    t.janela("conserta_wifi.gd", (58, 50, 92))
    cores = [ROSA, CIANO, B, AMARELO, VERDE, LILAS]
    for k in range(9):
        t.t(6, 28 + k * 13, str(k + 1), 7, (110, 100, 150))
        x = 22 + [0, 10, 10, 20, 20, 10, 0, 10, 10][k]
        for _ in range(sorte.randint(1, 4)):
            l = sorte.randint(14, 44)
            t.r(x, 25 + k * 13, l, 6, sorte.choice(cores), 2)
            x += l + 5
    return t


def grafico():
    t = Tela((250, 246, 252))
    t.janela("Vendas de internet", LILAS)
    for k in range(7):
        h = [30, 44, 38, 60, 52, 78, 96][k]
        t.r(18 + k * 23, 134 - h, 16, h, [CIANO, AZUL, LILAS, ROSA, AMARELO, VERDE, VERMELHO][k], 2, T)
    t.linha([20, 96, 60, 80, 100, 74, 140, 50, 172, 30], T, 3)
    t.poli([182, 22, 164, 26, 178, 40], T)
    t.o(214, 60, 27, CIANO, T)
    t.d.pieslice(m(187, 33, 241, 87), -90, 60, fill=ROSA, outline=T, width=2 * E)
    t.r(192, 98, 44, 6, ROSA)
    t.r(192, 110, 34, 6, CIANO)
    return t


def rede():
    t = Tela((22, 34, 66))
    t.janela("Mapa da rede", (40, 66, 120))
    pos = [(128, 78), (50, 46), (46, 112), (120, 126), (206, 116), (212, 48), (128, 36), (86, 80), (172, 82)]
    for a, b in ((0, 7), (0, 8), (7, 1), (7, 2), (8, 4), (8, 5), (0, 3), (0, 6), (6, 5), (2, 3)):
        t.linha([*pos[a], *pos[b]], VERMELHO if (a, b) == (8, 4) else CIANO, 2)
    for k, (x, y) in enumerate(pos):
        t.o(x, y, 13 if k == 0 else 8, AMARELO if k == 0 else (VERMELHO if k == 4 else VERDE), B)
    t.t(206, 134, "CAIU!", 9, VERMELHO, "mm")
    return t


def conversa():
    t = Tela((236, 224, 246))
    t.janela("Grupo: Firma sem chefe", ROSA)
    for y, l, meu, s in ((25, 110, 0, "alguém viu o Fabiano?"), (47, 74, 1, "virou zumbi"), (69, 128, 0, "tá, mas ele vem na festa?"), (91, 34, 1, "kkk"), (113, 100, 0, "e o meu relatório?")):
        x = L - 10 - l if meu else 10
        t.r(x, y, l, 17, (190, 240, 200) if meu else B, 6)
        t.t(x + 7, y + 8.5, s, 7.4, T)
    return t


def video():
    t = Tela((24, 20, 36))
    t.r(0, 0, L, 116, (120, 190, 232))
    t.r(0, 84, L, 32, (238, 178, 110))
    t.o(128, 72, 30, (250, 170, 80), T)
    for s in (-1, 1):
        t.poli([128 + s * 27, 62, 128 + s * 26, 28, 128 + s * 6, 45], (250, 170, 80))
        t.o(128 + s * 12, 68, 6, T)
        t.o(128 + s * 12 + 2, 66, 2, B)
        t.linha([128 + s * 16, 80, 128 + s * 40, 76], T, 1.5)
    t.poli([123, 77, 133, 77, 128, 83], ROSA)
    t.r(86, 92, 84, 17, B, 4, T)
    t.t(128, 100.5, "GATO TOCA PIANO", 7.4, T, "mm")
    t.r(8, 124, 240, 4, (90, 84, 120), 2)
    t.r(8, 124, 150, 4, VERMELHO, 2)
    t.o(158, 126, 5, VERMELHO)
    t.t(10, 137, "3.482.911 views", 7.5, B)
    return t


def paciencia():
    t = Tela((38, 130, 84))
    t.janela("Paciência (trabalhando)", (28, 90, 62))
    naipes = [("A", VERMELHO), ("7", T), ("Q", VERMELHO), ("K", T), ("3", T), ("10", VERMELHO)]
    for k in range(6):
        for j in range(1 + k % 4):
            t.r(9 + k * 41, 28 + j * 13, 33, 44, (92, 120, 220) if j < k % 4 else B, 4, T)
        t.t(14 + k * 41, 38 + (k % 4) * 13, naipes[k][0], 11, naipes[k][1])
        cx, cy = 25 + k * 41, 57 + (k % 4) * 13
        t.poli([cx, cy - 9, cx + 7, cy, cx, cy + 9, cx - 7, cy], naipes[k][1])
    return t


def azul():
    t = Tela((38, 84, 204))
    t.t(18, 38, ":(", 40, B)
    t.t(18, 78, "Ops! Seu PC pegou", 13, B)
    t.t(18, 94, "um resfriado.", 13, B)
    t.r(18, 110, 220, 8, (90, 130, 230), 4)
    t.r(18, 110, 66, 8, B, 4)
    t.t(18, 130, "30% espirrado", 8, B)
    return t


def cameras():
    t = Tela((16, 14, 24))
    for k in range(4):
        x, y = 3 + k % 2 * 127, 3 + k // 2 * 70
        t.r(x, y, 123, 67, (54, 78, 80))
        t.poli([x, y + 67, x + 123, y + 67, x + 86, y + 34, x + 40, y + 34], (80, 112, 110))
        t.linha([x + 40, y + 34, x + 40, y], (36, 54, 58), 2)
        t.linha([x + 86, y + 34, x + 86, y], (36, 54, 58), 2)
        t.t(x + 5, y + 8, f"CAM {k + 1}", 7, VERDE)
        t.o(x + 115, y + 8, 3, VERMELHO)
    t.o(192, 32, 7, (150, 220, 150), T)  # visita na câmera 2
    t.r(184, 39, 16, 22, (150, 220, 150), 4, T)
    t.linha([186, 44, 170, 40], (150, 220, 150), 4)
    t.r(70, 106, 24, 16, LILAS, 2, T)
    return t


def musica():
    t = Tela((44, 26, 70))
    t.r(14, 20, 88, 88, ROSA, 6, T)
    t.o(58, 64, 32, T)
    t.o(58, 64, 11, AMARELO)
    t.o(58, 64, 3, T)
    t.t(116, 34, "Lo-fi do Servidor", 10.5, B)
    t.t(116, 50, "DJ Roteador", 8.5, LILAS)
    for k in range(16):
        h = 8 + abs(math.sin(k * 1.3)) * 34
        t.r(116 + k * 8, 104 - h, 5, h, [CIANO, VERDE, AMARELO, ROSA][k % 4], 1)
    t.r(14, 118, 228, 4, (100, 80, 130), 2)
    t.r(14, 118, 96, 4, B, 2)
    t.poli([122, 128, 122, 141, 134, 134.5], B)
    t.r(98, 128, 4, 13, B)
    t.r(152, 128, 4, 13, B)
    return t


def calendario():
    t = Tela(B)
    t.janela("Dezembro", VERMELHO)
    for k in range(31):
        x, y = 7 + (k + 2) % 7 * 35, 24 + (k + 2) // 7 * 23.5
        t.r(x, y, 32, 21, (255, 226, 150) if k == 23 else (238, 236, 248), 3)
        t.t(x + 4, y + 7, str(k + 1), 7.5, VERMELHO if (k + 2) % 7 == 0 else T)
        if k in (3, 9, 16, 21):
            t.r(x + 4, y + 13, 24, 5, sorte.choice([CIANO, ROSA, LILAS]), 2)
    t.o(7 + 25 % 7 * 35 + 22, 24 + 25 // 7 * 23.5 + 11, 6, None, VERMELHO)
    return t


def velocidade():
    t = Tela((28, 24, 52))
    t.t(128, 14, "TESTE DE VELOCIDADE", 9.5, B, "mm")
    for k, c in enumerate((VERMELHO, (244, 150, 80), AMARELO, VERDE, CIANO)):
        t.d.arc(m(66, 28, 190, 152), 180 + k * 36, 214 + k * 36, fill=c, width=14 * E)
    t.linha([128, 90, 84, 66], B, 5)
    t.o(128, 90, 8, B)
    t.t(128, 113, "0,3 Mbps", 17, B, "mm")
    t.t(128, 132, "Ping: 999", 9, VERMELHO, "mm")
    return t


def planta():
    t = Tela((38, 84, 160))
    for k in range(0, L, 16):
        t.linha([k, 0, k, A], (54, 102, 180), 0.7)
        t.linha([0, k, L, k], (54, 102, 180), 0.7)
    for r in ((20, 20, 80, 50), (100, 20, 70, 50), (20, 70, 150, 54), (170, 20, 64, 104)):
        t.r(*r, None, 0, B)
    t.r(48, 66, 22, 8, (38, 84, 160))
    t.r(166, 88, 8, 20, (38, 84, 160))
    t.t(60, 44, "COPA", 9, B, "mm")
    t.t(135, 44, "NOC", 9, B, "mm")
    t.t(95, 98, "SALÃO", 11, B, "mm")
    t.t(202, 72, "GALPÃO", 9, B, "mm")
    t.o(110, 112, 4, AMARELO)
    return t


def protetor():
    t = Tela((14, 12, 30))
    for _ in range(46):
        t.o(sorte.randint(2, 254), sorte.randint(2, 142), sorte.choice([0.6, 0.9, 1.4]), sorte.choice([B, CIANO, LILAS]))
    t.r(78, 46, 104, 44, (70, 50, 150), 22, CIANO)
    t.t(130, 63, "BITONET", 17, B, "mm")
    t.t(130, 79, "sempre no ar", 8, CIANO, "mm")
    return t


def desenho():
    t = Tela(B)
    t.janela("Pintura", (90, 90, 120))
    t.r(0, 18, 24, 126, (214, 210, 228))
    for k, c in enumerate((VERMELHO, AMARELO, VERDE, CIANO, AZUL, ROSA, T)):
        t.r(5, 24 + k * 16, 14, 12, c, 2, T)
    t.r(96, 66, 70, 52, AMARELO, 0, T)
    t.poli([86, 68, 176, 68, 131, 32], VERMELHO)
    t.r(122, 88, 20, 30, (150, 90, 60), 0, T)
    t.o(218, 44, 15, AMARELO, T)
    t.linha([34, 118, 250, 118], VERDE, 5)
    t.linha([204, 116, 204, 96, 196, 84], (150, 90, 60), 4)
    t.o(200, 80, 15, VERDE, T)
    return t


folha = Image.new("RGB", (L * 4, A * 4))
for k, f in enumerate((planilha, correio, codigo, grafico, rede, conversa, video, paciencia, azul, cameras, musica, calendario, velocidade, planta, protetor, desenho)):
    folha.paste(f().im.resize((L, A), Image.LANCZOS), (k % 4 * L, k // 4 * A))
folha.save(PASTA / "telas_monitor.png")
