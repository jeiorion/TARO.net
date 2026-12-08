#!/data/data/com.termux/files/usr/bin/bash
# Arranca el servidor de Minecraft (Paper con Geyser y Floodgate) instalado en ~/minecraft. Ciérralo con Ctrl+C
# (guarda el mundo antes de cerrarse).

# Evita que Android duerma Termux mientras el servidor está encendido
termux-wake-lock 2> /dev/null || true

cd "$HOME/minecraft" || exit 1
MEMORIA=$(cat memoria 2> /dev/null || echo 1536M)

# Los jugadores de Bedrock entran con su cuenta de Microsoft a través de Floodgate (sin cuenta de Java). Geyser
# crea su configuración al arrancar la primera vez: se fija aquí, para esa vez y las siguientes
GEYSER="plugins/Geyser-Spigot/config.yml"
if [ ! -f "$GEYSER" ]; then
    mkdir -p plugins/Geyser-Spigot
    printf 'java:\n  auth-type: floodgate\n' > "$GEYSER"
elif grep -q "^  auth-type: online" "$GEYSER"; then
    sed -i 's/^  auth-type: online/  auth-type: floodgate/' "$GEYSER"
fi

echo "Servidor de Minecraft para Bedrock (puerto 19132 UDP; Java en el 25565)."
echo "En Minecraft: Jugar → Servidores → Agregar servidor, con la IP de la VPN de este teléfono"
echo "(ZeroTier o Tailscale; la muestra estado) y el puerto 19132."
echo "Memoria máxima: $MEMORIA (se cambia en ~/minecraft/memoria). La primera vez tarda unos minutos."
echo ""

# Opciones de memoria para un celular: sin reservar toda la memoria al arrancar, con cabeceras de objeto compactas
# (Java 25) y el recolector G1 con pausas cortas
exec java -Xms256M -Xmx"$MEMORIA" -XX:+UseCompactObjectHeaders -XX:+UseG1GC -XX:MaxGCPauseMillis=200 \
    -XX:+ParallelRefProcEnabled -XX:+DisableExplicitGC -XX:+PerfDisableSharedMem \
    -jar paper.jar --nogui
