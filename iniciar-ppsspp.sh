#!/data/data/com.termux/files/usr/bin/bash
# Arranca aemu_postoffice, el servidor ad hoc con relay de PPSSPP. Ciérralo con Ctrl+C.

# Evita que Android duerma Termux mientras el servidor está encendido
termux-wake-lock 2> /dev/null || true

echo "Servidor ad hoc de PPSSPP (puertos 27312 y 27313; estado en el 8888)."
echo "En PPSSPP, pon la IP de la VPN de este teléfono (ZeroTier o Tailscale; la muestra estado) como servidor ad hoc"
echo "y activa el modo relay (ver LEEME.md)."
echo ""

# Lee config.json, game_db.json, banlist.json y social_filter.json de su carpeta
cd "$HOME/aemu_postoffice/server_cpp"
./aemu_postoffice
