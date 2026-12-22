"""Ícones das vantagens (perks) em adesivo de HQ: borda branca recortada, nanquim e cor chapada.
    pip install cairosvg
    python ferramentas/gerar_icones_perks.py
Saem em dados/hud/perks/*.png (256x256). O HUD, o cartão de compra e o letreiro das máquinas usam o
mesmo arquivo; para trocar um desenho, basta substituir o PNG mantendo o nome.
"""
from pathlib import Path

import cairosvg

DEST = Path(__file__).resolve().parent.parent / "dados" / "hud" / "perks"
TINTA = "#2A1B2E"
CREME = "#FFF3DC"

# Cada ícone: "formas" (silhueta: ganham borda branca e nanquim), "tracos" (linhas grossas, também
# com borda) e "detalhes" (por cima, sem borda). Tudo em 256x256.
ICONES = {
    "cafe_coado": {
        "tracos": [("M104 46 C92 36 116 28 104 14", CREME, 9), ("M150 46 C138 36 162 28 150 14", CREME, 9)],
        "formas": [
            ("M66 96 L190 96 L175 224 Q174 234 163 234 L93 234 Q82 234 81 224 Z", CREME),
            ("M71 130 L185 130 L178 196 L78 196 Z", "#C98B5A"),
            ("M62 74 H194 Q202 74 202 83 V92 Q202 100 194 100 H62 Q54 100 54 92 V83 Q54 74 62 74 Z", "#6E412E"),
            ("M82 52 H174 L182 74 H74 Z", "#8F5A3C"),
        ],
        "detalhes": f"""
            <path d="M157 100 L190 100 L175 224 Q174 234 163 234 L146 234 Z" fill="{TINTA}" opacity=".14"/>
            <path d="M66 84 H120" stroke="#fff" stroke-width="6" stroke-linecap="round" opacity=".45"/>
            <path d="M151.500 152 A26 26 0 1 0 154 166" fill="none" stroke="{TINTA}" stroke-width="20" stroke-linecap="round"/>
            <path d="M166 134 V164 H136 Z" fill="{TINTA}" stroke="{TINTA}" stroke-width="9" stroke-linejoin="round"/>
            <path d="M151.500 152 A26 26 0 1 0 154 166" fill="none" stroke="#FFE27A" stroke-width="10" stroke-linecap="round"/>
            <path d="M164 139 V162 H141 Z" fill="#FFE27A"/>""",
    },
    "fibra_blindada": {
        "tracos": [],
        "formas": [("M128 18 C156 38 186 46 218 46 V122 C218 180 178 218 128 240 C78 218 38 180 38 122 V46 C70 46 100 38 128 18 Z", "#F0607A")],
        "detalhes": f"""
            <path d="M128 18 C156 38 186 46 218 46 V122 C218 180 178 218 128 240 Z" fill="#C8405C"/>
            <path d="M128 44 C150 58 172 65 196 67 V122 C196 166 166 197 128 215 C90 197 60 166 60 122 V67 C84 65 106 58 128 44 Z" fill="none" stroke="{TINTA}" stroke-width="17"/>
            <path d="M128 44 C150 58 172 65 196 67 V122 C196 166 166 197 128 215 C90 197 60 166 60 122 V67 C84 65 106 58 128 44 Z" fill="none" stroke="#7FF0E0" stroke-width="8"/>
            <path d="M128 180 C104 160 82 142 82 118 C82 88 116 82 128 106 C140 82 174 88 174 118 C174 142 152 160 128 180 Z" fill="{CREME}" stroke="{TINTA}" stroke-width="8" stroke-linejoin="round"/>
            <path d="M128 112 V154 M107 133 H149" stroke="#E0405C" stroke-width="14" stroke-linecap="round"/>
            <path d="M52 62 V104" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".6"/>""",
    },
    "banda_larga": {
        "tracos": [],
        "formas": [
            ("M88 112 C62 74 34 66 14 72 C16 88 22 98 32 104 C22 104 18 108 18 112 C24 126 34 132 46 134 C40 136 38 140 40 144 C54 160 74 160 90 150 Z", CREME),
            ("M168 112 C194 74 222 66 242 72 C240 88 234 98 224 104 C234 104 238 108 238 112 C232 126 222 132 210 134 C216 136 218 140 216 144 C202 160 182 160 166 150 Z", CREME),
            ("M84 58 Q84 50 92 48 H164 Q172 50 172 58 V214 Q172 224 162 230 H94 Q84 224 84 214 Z", "#45A9DC"),
            ("M94 28 H162 L172 54 H84 Z", "#DCE6EE"),
            ("M84 208 H172 L162 236 H94 Z", "#B9C6D2"),
        ],
        "detalhes": f"""
            <path d="M150 58 H170 V206 H150 Z" fill="{TINTA}" opacity=".18"/>
            <path d="M98 66 V196" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".6"/>
            <g fill="none" stroke-linecap="round" stroke="{TINTA}" stroke-width="20"><path d="M104 118 Q128 92 152 118"/><path d="M114 142 Q128 128 142 142"/></g>
            <circle cx="128" cy="168" r="14" fill="{TINTA}"/>
            <g fill="none" stroke-linecap="round" stroke="#FFE27A" stroke-width="11"><path d="M104 118 Q128 92 152 118"/><path d="M114 142 Q128 128 142 142"/></g>
            <circle cx="128" cy="168" r="9" fill="#FFE27A"/>""",
    },
    "ping_baixo": {
        "tracos": [],
        "formas": [
            ("M108 22 H148 Q154 22 154 28 V44 Q154 50 148 50 H140 V70 H116 V50 H108 Q102 50 102 44 V28 Q102 22 108 22 Z", "#F0607A"),
            ("M186 62 L206 82 L194 94 L174 74 Z", "#F0607A"),
            ("M128 58 A90 90 0 1 0 128.010 58 Z", "#7CCB52"),
        ],
        "detalhes": f"""
            <path d="M128 58 A90 90 0 0 1 128 238 A104 104 0 0 0 128 58 Z" fill="{TINTA}" opacity=".2"/>
            <circle cx="128" cy="148" r="65" fill="{CREME}" stroke="{TINTA}" stroke-width="8"/>
            <path d="M128 92 V102 M128 194 V204 M72 148 H82 M174 148 H184" stroke="{TINTA}" stroke-width="9" stroke-linecap="round"/>
            <path d="M142 96 L98 156 H124 L112 202 L160 136 H133 Z" fill="#FFCF3F" stroke="{TINTA}" stroke-width="9" stroke-linejoin="round"/>
            <path d="M54 122 A78 78 0 0 1 92 78" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".6"/>""",
    },
}


def svg(ic):
    j = 'stroke-linejoin="round" stroke-linecap="round"'
    s = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="-14 -14 284 284" width="256" height="256">']
    for cor, extra, desloc in [("#000", 30, 6), ("#FFFFFF", 28, 0), (TINTA, 13, 0)]:
        s.append(f'<g transform="translate(0 {desloc})" opacity="{0.3 if desloc else 1}">')
        for d, _c, w in ic["tracos"]:
            s.append(f'<path d="{d}" fill="none" stroke="{cor}" stroke-width="{w + extra}" {j}/>')
        for d, _c in ic["formas"]:
            s.append(f'<path d="{d}" fill="{cor}" stroke="{cor}" stroke-width="{extra}" {j}/>')
        s.append("</g>")
    for d, c, w in ic["tracos"]:
        s.append(f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" {j}/>')
    for d, c in ic["formas"]:
        s.append(f'<path d="{d}" fill="{c}" stroke="{TINTA}" stroke-width="8" {j}/>')
    return "".join(s) + ic["detalhes"] + "</svg>"


if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    for nome, ic in ICONES.items():
        cairosvg.svg2png(svg(ic).encode(), write_to=str(DEST / f"{nome}.png"), output_width=256, output_height=256)
        print(nome)
