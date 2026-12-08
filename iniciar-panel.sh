#!/data/data/com.termux/files/usr/bin/bash
# Arranca el panel web de TARO.net, compilado en ~/taro-panel. Ciérralo con Ctrl+C.

# Evita que Android duerma Termux mientras el panel está encendido
termux-wake-lock 2> /dev/null || true

# El PIN para encender y apagar desde el navegador: se crea la primera vez
PIN_FILE="$HOME/.taro/panel-pin"
if [ ! -s "$PIN_FILE" ]; then
    mkdir -p "$HOME/.taro" && chmod 700 "$HOME/.taro"
    printf "%06d\n" $(( $(od -An -N4 -tu4 /dev/urandom) % 1000000 )) > "$PIN_FILE"
    chmod 600 "$PIN_FILE"
fi

zt=$(mis-ips 2> /dev/null | awk '$1 ~ /^(tun|zt)/ {print $2; exit}')
wifi=$(mis-ips 2> /dev/null | awk '$1 == "wlan0" {print $2; exit}')
# La IP de la VPN: Tailscale da direcciones 100.64.x.x a 100.127.x.x; cualquier otra es de ZeroTier
case "$zt" in 100.6[4-9].*|100.[7-9][0-9].*|100.1[01][0-9].*|100.12[0-7].*) red=Tailscale ;; *) red=ZeroTier ;; esac
echo "Panel de TARO.net. Ábrelo en el navegador:"
[ -n "$zt" ] && echo "  http://$zt:8000    (con $red)"
[ -n "$wifi" ] && echo "  http://$wifi:8000    (en esta Wi-Fi)"
[ -z "$zt$wifi" ] && echo "  http://<IP de la VPN de este teléfono>:8000"
echo ""
echo "PIN para encender y apagar: $(cat "$PIN_FILE")"
echo ""

cd "$HOME/taro-panel"
./taro-panel -addr :8000 -pin-file "$PIN_FILE"
