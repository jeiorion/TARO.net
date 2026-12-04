#!/data/data/com.termux/files/usr/bin/bash
# Instala los comandos servidores, estado, encender y apagar en Termux.
# Ejecútalo dentro de la app de Termux, con la carpeta comandos/ al lado de este script.
set -e
cd "$(dirname "$0")/comandos"
cp servidores estado encender apagar "$PREFIX/bin/"
chmod 755 "$PREFIX/bin/servidores" "$PREFIX/bin/estado" "$PREFIX/bin/encender" "$PREFIX/bin/apagar"
# Ayudante para ver las IP (ifconfig no funciona dentro de Termux)
command -v clang > /dev/null || pkg install -y clang
clang -O2 mis-ips.c -o "$PREFIX/bin/mis-ips"
echo "Listo. Escribe: servidores"
