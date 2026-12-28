#!/usr/bin/env bash
# Gera o jogo de Windows e o ZIP da release: ferramentas/gerar_release.sh v0.2.0 <pasta de saída>
# Precisa do Godot 4.7 no PATH ("godot") e dos modelos de exportação dele. O robô
# .github/workflows/release.yml usa este mesmo script.
set -euo pipefail

versao=${1:?"diga a versão, por exemplo v0.2.0"}
saida=${2:?"diga a pasta de saída"}
[[ $versao =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Versão inválida: use o formato v0.2.0" >&2; exit 1; }

raiz=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$saida/OndaFinal"
saida=$(cd "$saida" && pwd)
cd "$raiz"

# Para se o Godot reclamar de script quebrado, mesmo quando ele termina com código 0.
conferir() {
	if grep -E "SCRIPT ERROR|Parse Error|Failed to load script" "$1"; then
		echo "O jogo tem script com erro: nada foi gerado." >&2
		exit 1
	fi
}

echo "Importando os arquivos do jogo..."
godot --headless --path . --import > "$saida/importar.log" 2>&1 || { tail -30 "$saida/importar.log" >&2; exit 1; }
conferir "$saida/importar.log"

echo "Abrindo o menu por alguns quadros..."
timeout 120 godot --headless --path . --quit-after 120 > "$saida/abrir.log" 2>&1 || { tail -30 "$saida/abrir.log" >&2; exit 1; }
conferir "$saida/abrir.log"

echo "Exportando para Windows..."
godot --headless --path . --export-release Windows "$saida/OndaFinal/OndaFinal.exe" > "$saida/exportar.log" 2>&1 || { tail -30 "$saida/exportar.log" >&2; exit 1; }
conferir "$saida/exportar.log"
# O jogo vai em um OndaFinal.pck ao lado: dentro do .exe, antivírus acusa vírus à toa. Assim o .exe
# fica igual, byte a byte, ao que o Godot publica.
modelo=$(ls "${XDG_DATA_HOME:-$HOME/.local/share}"/godot/export_templates/4.7*/windows_release_x86_64.exe | head -1)
cmp "$modelo" "$saida/OndaFinal/OndaFinal.exe" || { echo "OndaFinal.exe saiu diferente do oficial do Godot" >&2; exit 1; }
tamanho=$(stat -c %s "$saida/OndaFinal/OndaFinal.pck")
(( tamanho > 30000000 )) || { echo "OndaFinal.pck saiu pequeno demais ($tamanho bytes)" >&2; exit 1; }

echo "Abrindo o jogo exportado por alguns quadros..."
(cd "$saida" && timeout 120 godot --headless --main-pack OndaFinal/OndaFinal.pck --quit-after 120) > "$saida/abrir_pck.log" 2>&1 || { tail -30 "$saida/abrir_pck.log" >&2; exit 1; }
conferir "$saida/abrir_pck.log"

sed "s/@VERSAO@/$versao/g" release/LEIA-ME.txt > "$saida/OndaFinal/LEIA-ME.txt"
sed "s/@VERSAO@/$versao/g" release/notas.md > "$saida/notas.md"
cp release/LICENCA-GODOT.txt "$saida/OndaFinal/"

rm -f "$saida/OndaFinal-$versao-windows.zip"
(cd "$saida" && zip -qr "OndaFinal-$versao-windows.zip" OndaFinal)
echo "Pronto: $saida/OndaFinal-$versao-windows.zip"
