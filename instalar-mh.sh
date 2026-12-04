#!/data/data/com.termux/files/usr/bin/bash
# Compila el hub server de Monster Hunter (MHGU y MH4U para Android) en Termux.
# Su licencia solo permite compilarlo para uso personal, así que TARO.net no lo descarga: copia antes la carpeta
# server/ del repositorio de MHGU for Android a ~/mhgu-hubserver (u otra carpeta, dada como argumento).
set -e

DIR="${1:-$HOME/mhgu-hubserver}"

if [ ! -f "$DIR/go.mod" ] || [ ! -f "$DIR/main.go" ]; then
    echo "No encuentro el código del hub server en $DIR"
    echo ""
    echo "Copia ahí el contenido de la carpeta server/ del repositorio de MHGU for Android"
    echo "(main.go, go.mod...) y vuelve a ejecutar este instalador."
    exit 1
fi

echo "== 1/2 Instalando Go =="
command -v go > /dev/null || pkg install -y golang

echo "== 2/2 Compilando el servidor =="
cd "$DIR"
# Sin cgo: el enlazador de C de Termux falla con él (y el servidor no lo necesita)
CGO_ENABLED=0 go build -o mhgurecomp-hubserver .

# iniciar-mh.sh lo busca en ~/mhgu-hubserver
if [ "$DIR" != "$HOME/mhgu-hubserver" ]; then
    mkdir -p "$HOME/mhgu-hubserver"
    cp mhgurecomp-hubserver "$HOME/mhgu-hubserver/"
fi

echo ""
echo "Listo. Para arrancar el servidor:  bash ~/iniciar-mh.sh"
