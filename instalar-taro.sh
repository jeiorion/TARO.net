#!/data/data/com.termux/files/usr/bin/bash
# Instalador de TARO.net: elige qué servidores instalar. Ejecútalo dentro de la app de Termux:
#   bash instalar-taro.sh              con menú
#   bash instalar-taro.sh wfc ppsspp   sin menú (wfc, ppsspp, mh)
# Se puede repetir: actualiza y recompila lo elegido. Instala también los comandos y los atajos del widget.

AQUI="$(cd "$(dirname "$0")" && pwd)"

# Fuera de la app de Termux (por ejemplo con adb run-as) PostgreSQL y Go se quedan colgados
if [ -z "$TERMUX_VERSION" ]; then
    echo "Aviso: parece que esto no se está ejecutando dentro de la app de Termux."
    echo "Así la instalación puede quedarse colgada."
    read -r -p "¿Continuar de todos modos? (s/n) " r
    [ "$r" = "s" ] || [ "$r" = "S" ] || exit 1
fi

instalado() { # nombre del servidor
    case "$1" in
        wfc)    [ -x "$HOME/wfc-server/wwfc" ] ;;
        ppsspp) [ -x "$HOME/aemu_postoffice/server_cpp/aemu_postoffice" ] ;;
        mh)     [ -x "$HOME/mhgu-hubserver/mhgurecomp-hubserver" ] ;;
    esac
}
marca() { instalado "$1" && echo "[instalado]" || echo ""; }

elegidos=""
if [ $# -gt 0 ]; then
    for s in "$@"; do
        case "$s" in
            wfc|ppsspp|mh) elegidos="$elegidos $s" ;;
            *) echo "No conozco \"$s\". Usa: wfc, ppsspp o mh"; exit 1 ;;
        esac
    done
else
    while [ -z "$elegidos" ]; do
        clear
        echo "TARO.net - instalador"
        echo ""
        echo "  1) WFC             DS en línea (melonDS LAN) $(marca wfc)"
        echo "  2) PPSSPP          multijugador de PSP $(marca ppsspp)"
        echo "  3) Monster Hunter  hubs de MHGU / MH4U $(marca mh)"
        echo "                     (necesita su código aparte, ver README)"
        echo ""
        echo "Escribe los números que quieras separados"
        echo "por espacios (por ejemplo: 1 2) y pulsa Enter."
        echo "Lo ya instalado se actualiza."
        read -r -p "> " respuesta
        for n in $respuesta; do
            case "$n" in
                1) elegidos="$elegidos wfc" ;;
                2) elegidos="$elegidos ppsspp" ;;
                3) elegidos="$elegidos mh" ;;
            esac
        done
    done
fi

# Copia un archivo sin tocar el que esté en uso: bash lee los scripts mientras los ejecuta, así que el nuevo se
# escribe aparte y se pone en su lugar con un renombrado (lo que ya corre sigue con el viejo)
poner() { # origen, destino
    cmp -s "$1" "$2" && return 0
    cp "$1" "$2.nuevo" && mv -f "$2.nuevo" "$2"
}

# Los atajos y los comandos buscan los scripts de arranque en la carpeta de inicio
if [ "$AQUI" != "$HOME" ]; then
    for f in iniciar.sh iniciar-ppsspp.sh iniciar-mh.sh; do
        poner "$AQUI/$f" "$HOME/$f"
    done
fi

resumen=""
for s in $elegidos; do
    case "$s" in
        wfc)    nombre="WFC";            script=instalar.sh ;;
        ppsspp) nombre="PPSSPP";         script=instalar-ppsspp.sh ;;
        mh)     nombre="Monster Hunter"; script=instalar-mh.sh ;;
    esac
    echo ""
    echo "######## Instalando $nombre ########"
    if bash "$AQUI/$script"; then
        resumen="$resumen\n  $nombre: listo"
    else
        resumen="$resumen\n  $nombre: FALLÓ (mira los mensajes de arriba)"
    fi
done

echo ""
echo "######## Comandos y atajos ########"
if bash "$AQUI/instalar-comandos.sh"; then
    resumen="$resumen\n  Comandos (servidores, estado...): listos"
else
    resumen="$resumen\n  Comandos: FALLARON"
fi
mkdir -p "$HOME/.shortcuts"
for f in "$AQUI"/atajos/*; do
    poner "$f" "$HOME/.shortcuts/$(basename "$f")"
done
chmod 700 "$HOME"/.shortcuts/*
resumen="$resumen\n  Atajos del widget: copiados"

echo ""
echo "######## Resumen ########"
echo -e "${resumen#\\n}"
echo ""
echo "Escribe \"servidores\" para ver los comandos,"
echo "o \"estado\" para ver qué está encendido."
