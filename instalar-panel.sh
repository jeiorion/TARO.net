#!/data/data/com.termux/files/usr/bin/bash
# Compila el panel web de TARO.net (carpeta panel/) en ~/taro-panel. Ejecútalo dentro de la app de Termux.
set -e

AQUI="$(cd "$(dirname "$0")" && pwd)"
DIR="$HOME/taro-panel"

echo "== 1/2 Instalando Go =="
command -v go > /dev/null || pkg install -y golang

echo "== 2/2 Compilando el panel =="
mkdir -p "$DIR"
cp "$AQUI"/panel/*.go "$AQUI"/panel/go.mod "$AQUI"/panel/index.html "$AQUI"/panel/nombres-ds.tsv "$DIR/"
cd "$DIR"
# Sin cgo, como el servidor de Monster Hunter; se pone en su lugar con un renombrado, por si está encendido
CGO_ENABLED=0 go build -o taro-panel.nuevo .
mv -f taro-panel.nuevo taro-panel

echo ""
echo "Listo. Para arrancar el panel:  encender panel"
echo "(Si ya estaba encendido, apágalo y vuelve a encenderlo para usar el nuevo.)"
