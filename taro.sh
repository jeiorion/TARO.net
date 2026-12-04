#!/data/data/com.termux/files/usr/bin/bash
# Descarga (o actualiza) TARO.net y abre su instalador. Pensado para pegarlo en Termux:
#   curl -fsSL https://raw.githubusercontent.com/jeiorion/TARO.net/main/taro.sh | bash
# Todo va dentro de una función: así bash lee el script entero antes de empezar, y nada de lo que se ejecuta
# después puede comerse el resto del script (llega por la misma tubería que la entrada).

principal() {
    local REPO="https://github.com/jeiorion/TARO.net"
    local DIR="$HOME/TARO.net"

    # El menú tiene que leer del teclado, no de la tubería por la que llegó este script
    exec < /dev/tty

    clear
    echo "========================================"
    echo "   TARO.net"
    echo "   Servidores para jugar con tus amigos"
    echo "========================================"
    echo ""
    echo "Primero se prepara Termux. La primera vez"
    echo "tarda unos minutos: no cierres esta app."
    echo ""

    echo "[1/2] Actualizando Termux..."
    # yes responde por ti si pregunta algo; se queda con lo que propone el paquete
    if ! yes | pkg upgrade -y > "$HOME/taro-preparar.txt" 2>&1; then
        echo ""
        echo "No se pudo actualizar Termux. Revisa tu internet y"
        echo "vuelve a pegar el comando. Si sigue fallando, prueba"
        echo "con:  termux-change-repo"
        exit 1
    fi
    yes | pkg install -y git >> "$HOME/taro-preparar.txt" 2>&1

    echo "[2/2] Descargando TARO.net..."
    if [ -d "$DIR/.git" ]; then
        git -C "$DIR" pull --ff-only >> "$HOME/taro-preparar.txt" 2>&1 || {
            echo "No se pudo actualizar TARO.net (revisa tu internet)."
            exit 1
        }
    else
        # Una carpeta TARO.net que no vino de git (copiada a mano) se aparta, no se borra
        if [ -e "$DIR" ]; then
            mv "$DIR" "$DIR.anterior-$(date +%Y%m%d-%H%M%S)"
        fi
        git clone --depth 1 "$REPO" "$DIR" >> "$HOME/taro-preparar.txt" 2>&1 || {
            echo "No se pudo descargar TARO.net (revisa tu internet)."
            exit 1
        }
    fi
    rm -f "$HOME/taro-preparar.txt"

    exec bash "$DIR/instalar-taro.sh"
}

principal "$@"
