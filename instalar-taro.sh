#!/data/data/com.termux/files/usr/bin/bash
# Instalador de TARO.net: elige qué servidores instalar. Ejecútalo dentro de la app de Termux:
#   bash instalar-taro.sh              con menú
#   bash instalar-taro.sh wfc ppsspp   sin menú (wfc, ppsspp, mh, panel)
# Se puede repetir: actualiza y recompila lo elegido. Instala también los comandos y los atajos del widget.
# Los mensajes técnicos van a ~/taro-registro.txt; en pantalla solo se ve el avance.

AQUI="$(cd "$(dirname "$0")" && pwd)"
REGISTRO="$HOME/taro-registro.txt"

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
        panel)  [ -x "$HOME/taro-panel/taro-panel" ] ;;
    esac
}
marca() { instalado "$1" && echo "(ya instalado)" || echo ""; }

elegidos=""
if [ $# -gt 0 ]; then
    for s in "$@"; do
        case "$s" in
            wfc|ppsspp|mh|panel) elegidos="$elegidos $s" ;;
            *) echo "No conozco \"$s\". Usa: wfc, ppsspp, mh o panel"; exit 1 ;;
        esac
    done
else
    while [ -z "$elegidos" ]; do
        clear
        echo "========================================"
        echo "   TARO.net - ¿Qué quieres instalar?"
        echo "========================================"
        echo ""
        echo "  1) Juegos de DS en línea"
        echo "     (con melonDS N) $(marca wfc)"
        echo ""
        echo "  2) Juegos de PSP con amigos"
        echo "     (con PPSSPP) $(marca ppsspp)"
        echo ""
        echo "  3) Monster Hunter (MHGU / MH4U"
        echo "     para Android) $(marca mh)"
        echo ""
        echo "  4) Panel web: ve y maneja todo desde"
        echo "     el navegador $(marca panel)"
        echo ""
        echo "Escribe los números que quieras, separados"
        echo "por espacios, y pulsa Enter."
        echo "Por ejemplo, para todo:  1 2 3 4"
        echo ""
        read -r -p "> " respuesta
        for n in $respuesta; do
            case "$n" in
                1) elegidos="$elegidos wfc" ;;
                2) elegidos="$elegidos ppsspp" ;;
                3) elegidos="$elegidos mh" ;;
                4) elegidos="$elegidos panel" ;;
            esac
        done
        if [ -z "$elegidos" ]; then
            echo ""
            echo "Escribe al menos un número (del 1 al 4)."
            sleep 2
        fi
    done
fi

# Copia un archivo sin tocar el que esté en uso: bash lee los scripts mientras los ejecuta, así que el nuevo se
# escribe aparte y se pone en su lugar con un renombrado (lo que ya corre sigue con el viejo)
poner() { # origen, destino
    cmp -s "$1" "$2" && return 0
    cp "$1" "$2.nuevo" && mv -f "$2.nuevo" "$2"
}

# Ejecuta un paso con su salida en el registro, mostrando un indicador mientras tanto
paso() { # texto, comando...
    local texto="$1"; shift
    echo "== $texto ==" >> "$REGISTRO"
    printf "  %s...  " "$texto"
    "$@" >> "$REGISTRO" 2>&1 < /dev/null &
    local pid=$! giro='|/-\' i=0 inicio=$SECONDS
    while kill -0 "$pid" 2> /dev/null; do
        printf "\b%s" "${giro:i++%4:1}"
        sleep 0.5
    done
    wait "$pid"
    local r=$?
    local min=$(( (SECONDS - inicio) / 60 ))
    if [ "$r" -eq 0 ]; then
        printf "\blisto"
        [ "$min" -gt 0 ] && printf " (%d min)" "$min"
        printf "\n"
    else
        printf "\bFALLÓ\n"
    fi
    return "$r"
}

clear
echo "========================================"
echo "   Instalando..."
echo "========================================"
echo ""
echo "Deja el celular cargando, con la pantalla"
echo "encendida y Termux abierto hasta que"
echo "termine. Los juegos de DS son lo que más"
echo "tarda (unos 15-30 minutos)."
echo ""
: > "$REGISTRO"

# Los atajos y los comandos buscan los scripts de arranque en la carpeta de inicio
if [ "$AQUI" != "$HOME" ]; then
    for f in iniciar.sh iniciar-ppsspp.sh iniciar-mh.sh iniciar-panel.sh; do
        poner "$AQUI/$f" "$HOME/$f"
    done
fi

fallos=""
for s in $elegidos; do
    case "$s" in
        wfc)    nombre="Juegos de DS (WFC)";     script=instalar.sh ;;
        ppsspp) nombre="Juegos de PSP (PPSSPP)"; script=instalar-ppsspp.sh ;;
        mh)     nombre="Monster Hunter";         script=instalar-mh.sh ;;
        panel)  nombre="Panel web";              script=instalar-panel.sh ;;
    esac
    paso "$nombre" bash "$AQUI/$script" || fallos="$fallos\n  - $nombre"
done

paso "Comandos y botones" bash -c '
    bash "$1/instalar-comandos.sh" || exit 1
    mkdir -p "$HOME/.shortcuts"
    for f in "$1"/atajos/*; do
        d="$HOME/.shortcuts/$(basename "$f")"
        cmp -s "$f" "$d" || { cp "$f" "$d.nuevo" && mv -f "$d.nuevo" "$d"; }
    done
    chmod 700 "$HOME"/.shortcuts/*
' _ "$AQUI" || fallos="$fallos\n  - Comandos y botones"

echo ""
if [ -n "$fallos" ]; then
    echo "========================================"
    echo "   Algo no salió bien"
    echo "========================================"
    echo ""
    echo "Falló:"
    echo -e "${fallos#\\n}"
    echo ""
    echo "Lo último que pasó:"
    echo "----------------------------------------"
    tail -n 12 "$REGISTRO"
    echo "----------------------------------------"
    echo ""
    echo "Revisa tu internet y vuelve a intentarlo."
    echo "Si sigue fallando, manda una captura de"
    echo "esta pantalla a quien te pasó TARO.net."
    echo "(Todo el detalle está en ~/taro-registro.txt)"
    exit 1
fi

zt=$(mis-ips 2> /dev/null | awk '$1 ~ /^(tun|zt)/ {print $2; exit}')
echo "========================================"
echo "   ¡Listo!"
echo "========================================"
echo ""
echo "Para encender un servidor, escribe:"
for s in $elegidos; do
    case "$s" in
        wfc)    echo "   encender wfc      (DS)" ;;
        ppsspp) echo "   encender ppsspp   (PSP)" ;;
        mh)     echo "   encender mh       (Monster Hunter)" ;;
        panel)  echo "   encender panel    (panel web)" ;;
    esac
done
echo "Para apagarlo: lo mismo con  apagar"
echo "Para ver qué está encendido:  estado"
echo ""
if [ -n "$zt" ]; then
    echo "La IP que tus amigos tienen que poner:"
    echo "   $zt"
else
    echo "Falta ZeroTier: instálalo en este celular,"
    echo "únete a la red de tu grupo y luego escribe"
    echo "estado  para ver la IP que tus amigos"
    echo "tienen que poner."
fi
case " $elegidos " in
    *" panel "*)
        echo ""
        echo "El panel se abre en el navegador, en"
        echo "   http://${zt:-<IP de ZeroTier>}:8000"
        echo "(el PIN sale al encenderlo)" ;;
esac
echo ""
echo "¿No te acuerdas de nada? Escribe:  servidores"
