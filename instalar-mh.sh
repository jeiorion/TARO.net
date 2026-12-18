#!/data/data/com.termux/files/usr/bin/bash
# Compila el hub server de Monster Hunter (MHGU, MHXX y MH4U para Android, MHGURecomp) en Termux.
# Usa el código de mh-server/ (versión MIT, ver mh-server/ORIGEN.md). Para compilar otro, da su carpeta:
#   bash instalar-mh.sh [carpeta con main.go y go.mod]
set -e

AQUI="$(cd "$(dirname "$0")" && pwd)"
ORIGEN="${1:-$AQUI/mh-server}"
DIR="$HOME/mhgu-hubserver"

if [ ! -f "$ORIGEN/go.mod" ] || [ ! -f "$ORIGEN/main.go" ]; then
    echo "No encuentro el código del hub server en $ORIGEN (faltan main.go o go.mod)."
    exit 1
fi

echo "== 1/2 Instalando Go =="
command -v go > /dev/null || pkg install -y golang

echo "== 2/2 Compilando el servidor =="
mkdir -p "$DIR"
if [ "$(cd "$ORIGEN" && pwd)" != "$DIR" ]; then
    cp "$ORIGEN"/*.go "$ORIGEN"/go.mod "$DIR/"
    [ -f "$ORIGEN/LICENSE" ] && cp "$ORIGEN/LICENSE" "$DIR/"
fi
cd "$DIR"
# Sin cgo: el enlazador de C de Termux falla con él (y el servidor no lo necesita). Se compila aparte y se pone en
# su lugar con un renombrado, por si el servidor está encendido
CGO_ENABLED=0 go build -o mhgurecomp-hubserver.nuevo .
mv -f mhgurecomp-hubserver.nuevo mhgurecomp-hubserver

echo ""
echo "Listo. Para arrancar el servidor:  bash ~/iniciar-mh.sh"
echo "(Si ya estaba encendido, apágalo y vuelve a encenderlo para usar el nuevo.)"
