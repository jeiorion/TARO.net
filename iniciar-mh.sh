#!/data/data/com.termux/files/usr/bin/bash
# Arranca el hub server de MHGURecomp (también MHXX y MH4U para Android), compilado en ~/mhgu-hubserver. Ciérralo con Ctrl+C.

# Evita que Android duerma Termux mientras el servidor está encendido
termux-wake-lock 2> /dev/null || true

echo "Servidor de hubs de Monster Hunter (puerto 39510, TCP y UDP)."
echo "En el juego, pon la IP de la VPN de este teléfono (ZeroTier o Tailscale; la muestra estado) en:"
echo "  Ajustes → Red → Hub server"
echo ""

cd "$HOME/mhgu-hubserver"
# La página de estado (solo dentro del teléfono) es para el panel de TARO.net
./mhgurecomp-hubserver -addr :39510 -v -status 127.0.0.1:39511
