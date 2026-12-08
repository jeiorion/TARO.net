#!/data/data/com.termux/files/usr/bin/bash
# Instalador de TARO.net: elige qué servidores instalar. Ejecútalo dentro de la app de Termux:
#   bash instalar-taro.sh              con menú
#   bash instalar-taro.sh wfc ppsspp   sin menú (wfc, ppsspp, mh, minecraft; "panel" solo para instalar únicamente
#                                      el panel). Con minecraft, TARO_EULA=si da por aceptado el EULA de Minecraft
# Se puede repetir: actualiza y recompila lo elegido. Siempre instala también el panel web, los comandos y los
# atajos del widget, y al terminar deja el panel encendido.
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
        minecraft) [ -f "$HOME/minecraft/paper.jar" ] ;;
        panel)  [ -x "$HOME/taro-panel/taro-panel" ] ;;
    esac
}
marca() { instalado "$1" && echo "(ya instalado)" || echo ""; }

elegidos=""
if [ $# -gt 0 ]; then
    for s in "$@"; do
        case "$s" in
            wfc|ppsspp|mh|minecraft|panel) elegidos="$elegidos $s" ;;
            *) echo "No conozco \"$s\". Usa: wfc, ppsspp, mh, minecraft o panel"; exit 1 ;;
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
        echo "  4) Minecraft (Bedrock, el de celular)"
        echo "     Pide bastante memoria $(marca minecraft)"
        echo ""
        echo "Escribe los números que quieras, separados"
        echo "por espacios, y pulsa Enter."
        echo "Por ejemplo, para todo:  1 2 3 4"
        echo ""
        echo "(El panel web, para ver y manejar todo"
        echo "desde el navegador, se instala siempre.)"
        echo ""
        read -r -p "> " respuesta
        for n in $respuesta; do
            case "$n" in
                1) elegidos="$elegidos wfc" ;;
                2) elegidos="$elegidos ppsspp" ;;
                3) elegidos="$elegidos mh" ;;
                4) elegidos="$elegidos minecraft" ;;
            esac
        done
        if [ -z "$elegidos" ]; then
            echo ""
            echo "Escribe al menos un número (del 1 al 4)."
            sleep 2
        fi
    done
fi

# Minecraft pide aceptar su EULA: se pregunta ahora, antes de empezar (la instalación corre sin teclado)
case " $elegidos " in
    *" minecraft "*)
        if [ "$TARO_EULA" != "si" ] && ! grep -q "^eula=true" "$HOME/minecraft/eula.txt" 2> /dev/null; then
            echo ""
            echo "Minecraft: para usar su servidor hay que"
            echo "aceptar el EULA (la licencia) de Mojang:"
            echo "   https://aka.ms/MinecraftEULA"
            read -r -p "¿Lo aceptas? (s/n) " r
            if [ "$r" = "s" ] || [ "$r" = "S" ]; then
                TARO_EULA=si
            else
                echo "Entonces Minecraft no se instala."
                sin_mc=""
                for s in $elegidos; do [ "$s" = minecraft ] || sin_mc="$sin_mc $s"; done
                elegidos="$sin_mc"
                sleep 2
            fi
        fi ;;
esac
export TARO_EULA

# El panel web va siempre, al final (después de los servidores)
sin_panel=""
for s in $elegidos; do [ "$s" = panel ] || sin_panel="$sin_panel $s"; done
elegidos="$sin_panel panel"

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
echo "tarda (unos 15-30 minutos); Minecraft"
echo "descarga unos 250 MB."
echo ""
: > "$REGISTRO"

# Los atajos y los comandos buscan los scripts de arranque en la carpeta de inicio
if [ "$AQUI" != "$HOME" ]; then
    for f in iniciar.sh iniciar-ppsspp.sh iniciar-mh.sh iniciar-minecraft.sh iniciar-panel.sh; do
        poner "$AQUI/$f" "$HOME/$f"
    done
fi

fallos=""
for s in $elegidos; do
    case "$s" in
        wfc)    nombre="Juegos de DS (WFC)";     script=instalar.sh ;;
        ppsspp) nombre="Juegos de PSP (PPSSPP)"; script=instalar-ppsspp.sh ;;
        mh)     nombre="Monster Hunter";         script=instalar-mh.sh ;;
        minecraft) nombre="Minecraft";           script=instalar-minecraft.sh ;;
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

# Deja el panel encendido en segundo plano (sin ocupar esta ventana). Si ya estaba encendido, se reinicia para
# usar el recién compilado; los servidores no se tocan
if pgrep -f "taro-panel -addr" > /dev/null; then
    SIN_PAUSA=1 bash "$HOME/.shortcuts/Apagar panel" > /dev/null 2>&1
fi
mkdir -p "$HOME/.taro"
nohup bash "$HOME/iniciar-panel.sh" > "$HOME/.taro/panel.log" 2>&1 < /dev/null &
disown
for i in 1 2 3 4 5 6; do
    sleep 1
    pgrep -f "taro-panel -addr" > /dev/null && break
done

ips=$(mis-ips 2> /dev/null)
zt=$(echo "$ips" | awk '$1 ~ /^(tun|zt)/ {print $2; exit}')
wifi=$(echo "$ips" | awk '$1 == "wlan0" {print $2; exit}')
# La IP de la VPN: Tailscale da direcciones 100.64.x.x a 100.127.x.x; cualquier otra es de ZeroTier
case "$zt" in 100.6[4-9].*|100.[7-9][0-9].*|100.1[01][0-9].*|100.12[0-7].*) red=Tailscale ;; *) red=ZeroTier ;; esac
echo "========================================"
echo "   ¡Listo!"
echo "========================================"
echo ""
[ "$elegidos" != " panel" ] && echo "Para encender un servidor, escribe:"
for s in $elegidos; do
    case "$s" in
        wfc)    echo "   encender wfc      (DS)" ;;
        ppsspp) echo "   encender ppsspp   (PSP)" ;;
        mh)     echo "   encender mh       (Monster Hunter)" ;;
        minecraft) echo "   encender minecraft  (Minecraft)" ;;
    esac
done
echo "Para apagarlo: lo mismo con  apagar"
echo "Para ver qué está encendido:  estado"
echo ""
if [ -n "$zt" ]; then
    echo "La IP que tus amigos tienen que poner"
    echo "(de $red):"
    echo "   $zt"
else
    echo "Aún no veo la VPN conectada (ZeroTier o"
    echo "Tailscale). Si no la tienes, instálala y"
    echo "únete a la red de tu grupo; si ya la"
    echo "tienes, ábrela y actívala. Luego escribe"
    echo "estado  para ver la IP que tus amigos"
    echo "tienen que poner."
fi
echo ""
if pgrep -f "taro-panel -addr" > /dev/null; then
    echo "PANEL WEB (ya está encendido): ábrelo en"
    echo "el navegador de un celular o PC de tu red"
    if [ -n "$zt" ]; then
        echo "   http://$zt:8000"
    elif [ -n "$wifi" ]; then
        echo "   http://$wifi:8000   (en esta Wi-Fi)"
    fi
    echo "PIN para encender y apagar desde ahí:"
    echo "   $(cat "$HOME/.taro/panel-pin" 2> /dev/null)"
else
    echo "El panel web no arrancó. Prueba con:"
    echo "   encender panel"
fi
echo ""
echo "¿No te acuerdas de nada? Escribe:  servidores"
