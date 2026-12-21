"""Ping 3D (modelo do Tripo feito pelo Jobiss) para o jogo: dados/npcs/ping.glb + ping.jpg.

Mantém a malha e o esqueleto do arquivo original. A textura de 2048 sai do .glb e vira
ping.jpg de 512 ao lado dele, como as pessoas da equipe (o jogo põe o material). As poses e o andar são feitos
em código (scripts/ping_npc.gd), então não precisa de animação no arquivo.

Uso: python3 ferramentas/converter_ping.py "<pasta dos modelos>/coelho 1.glb" [nome]
     (nome = ping por padrão; a Pong: python3 ferramentas/converter_ping.py ".../pong.glb" pong)
"""
import io
import json
import struct
import sys
from pathlib import Path

from PIL import Image

LADO = 512
DESTINO = Path(__file__).resolve().parent.parent / "dados" / "npcs"


def ler(caminho):
    b = Path(caminho).read_bytes()
    n_json = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n_json])
    ini = 20 + n_json
    n_bin = struct.unpack("<I", b[ini:ini + 4])[0]
    return j, b[ini + 8:ini + 8 + n_bin]


def main():
    nome = sys.argv[2] if len(sys.argv) > 2 else "ping"
    j, binario = ler(sys.argv[1])
    img_def = j["images"][0]
    vista = j["bufferViews"][img_def["bufferView"]]
    ini = vista.get("byteOffset", 0)
    foto = Image.open(io.BytesIO(binario[ini:ini + vista["byteLength"]])).convert("RGB")
    foto = foto.resize((LADO, LADO), Image.LANCZOS)
    saida = io.BytesIO()
    foto.save(saida, "JPEG", quality=88)
    novo = saida.getvalue()
    DESTINO.mkdir(parents=True, exist_ok=True)
    (DESTINO / (nome + ".jpg")).write_bytes(novo)
    # junta o binário de novo sem a imagem: as outras vistas andam para o lugar certo
    img_vista = img_def["bufferView"]
    vistas = []
    nova_ordem = {}
    partes = []
    pos = 0
    for k, v in enumerate(j["bufferViews"]):
        if k == img_vista:
            continue
        o = v.get("byteOffset", 0)
        dados = binario[o:o + v["byteLength"]]
        while pos % 4:
            partes.append(b"\0")
            pos += 1
        v["byteOffset"] = pos
        nova_ordem[k] = len(vistas)
        vistas.append(v)
        partes.append(dados)
        pos += len(dados)
    while pos % 4:
        partes.append(b"\0")
        pos += 1
    j["bufferViews"] = vistas
    for a in j["accessors"]:
        if "bufferView" in a:
            a["bufferView"] = nova_ordem[a["bufferView"]]
    for chave in ("images", "textures", "samplers"):
        j.pop(chave, None)
    j.pop("materials", None)
    for m in j["meshes"]:
        for pr in m["primitives"]:
            pr.pop("material", None)
    j["buffers"][0]["byteLength"] = pos
    corpo = b"".join(partes)
    texto = json.dumps(j, separators=(",", ":")).encode()
    texto += b" " * ((4 - len(texto) % 4) % 4)
    total = 12 + 8 + len(texto) + 8 + len(corpo)
    glb = struct.pack("<III", 0x46546C67, 2, total)
    glb += struct.pack("<I", len(texto)) + b"JSON" + texto
    glb += struct.pack("<I", len(corpo)) + b"BIN\0" + corpo
    (DESTINO / (nome + ".glb")).write_bytes(glb)
    print(nome + ".glb", len(glb) // 1024, "KB; textura", LADO)


if __name__ == "__main__":
    main()
