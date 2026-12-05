#!/data/data/com.termux/files/usr/bin/bash
# Instala un servidor de Minecraft para jugadores de Bedrock (el Minecraft de celular) en ~/minecraft:
# Paper (servidor Java optimizado) con Geyser, que deja entrar a Bedrock, y Floodgate, que les permite entrar con su
# cuenta de Microsoft sin tener Minecraft Java. Todo se descarga de sus sitios oficiales; TARO.net no incluye nada.
# Ejecútalo dentro de la app de Termux. Se puede repetir para actualizar (el mundo no se toca).
#
# Hay que aceptar el EULA de Minecraft (https://aka.ms/MinecraftEULA): con TARO_EULA=si ya se dio por aceptado (lo
# pregunta instalar-taro.sh); si no, se pregunta aquí.
set -e

DIR="$HOME/minecraft"
UA="TARO.net (https://github.com/jeiorion/TARO.net)"

if [ "$TARO_EULA" != "si" ] && ! grep -q "^eula=true" "$DIR/eula.txt" 2> /dev/null; then
    echo "Para usar el servidor de Minecraft hay que aceptar el EULA de Mojang:"
    echo "  https://aka.ms/MinecraftEULA"
    read -r -p "¿Lo aceptas? (s/n) " r
    [ "$r" = "s" ] || [ "$r" = "S" ] || { echo "Sin aceptar el EULA no se instala."; exit 1; }
fi

# Java, Paper y el primer mundo ocupan unos 700 MB
libre=$(df -Pk "$HOME" | awk 'NR==2 {print $4}')
if [ -n "$libre" ] && [ "$libre" -lt 900000 ]; then
    echo "Hace falta al menos 1 GB libre en el celular para Minecraft (hay $((libre / 1024)) MB)."
    exit 1
fi

echo "== 1/4 Instalando Java 25 =="
# Minecraft 26.x pide Java 25 o más nuevo
if ! java -version 2>&1 | grep -q -E 'version "(2[5-9]|[3-9][0-9])'; then
    pkg install -y openjdk-25
fi
command -v jq > /dev/null || pkg install -y jq
command -v curl > /dev/null || pkg install -y curl

mkdir -p "$DIR/plugins"
cd "$DIR"

# Descarga un archivo, comprueba su SHA-256 y lo pone en su lugar con un renombrado (por si el servidor está
# encendido: el que corre sigue con el viejo)
bajar() { # url, sha256, destino
    curl -fL --retry 3 -A "$UA" -o "$3.nuevo" "$1"
    echo "$2  $3.nuevo" | sha256sum -c - > /dev/null || { rm -f "$3.nuevo"; echo "La descarga de $3 está dañada."; exit 1; }
    mv -f "$3.nuevo" "$3"
}

echo "== 2/4 Descargando Paper =="
# La versión más nueva de Minecraft que no sea de prueba, y su última compilación de Paper
version=$(curl -fsS -A "$UA" https://fill.papermc.io/v3/projects/paper | jq -r '[.versions[][] | select(test("^[0-9.]+$"))][0]')
build=$(curl -fsS -A "$UA" "https://fill.papermc.io/v3/projects/paper/versions/$version/builds/latest")
canal=$(echo "$build" | jq -r '.channel')
if [ "$canal" != "STABLE" ]; then
    # Si la más nueva aún no tiene una compilación estable, se usa la última estable de esa versión
    build=$(curl -fsS -A "$UA" "https://fill.papermc.io/v3/projects/paper/versions/$version/builds" \
        | jq -c '[.[] | select(.channel == "STABLE")][0] // empty')
    [ -n "$build" ] || { echo "Paper aún no tiene una versión estable de Minecraft $version."; exit 1; }
fi
echo "Minecraft $version, Paper $(echo "$build" | jq -r '.id')"
bajar "$(echo "$build" | jq -r '.downloads."server:default".url')" \
      "$(echo "$build" | jq -r '.downloads."server:default".checksums.sha256')" paper.jar

echo "== 3/4 Descargando Geyser y Floodgate =="
for p in geyser floodgate; do
    info=$(curl -fsSL -A "$UA" "https://download.geysermc.org/v2/projects/$p/versions/latest/builds/latest")
    echo "$p $(echo "$info" | jq -r '.version') ($(echo "$info" | jq -r '.build'))"
    bajar "https://download.geysermc.org/v2/projects/$p/versions/latest/builds/latest/downloads/spigot" \
          "$(echo "$info" | jq -r '.downloads.spigot.sha256')" "plugins/$p.jar"
done

echo "== 4/4 Configurando =="
echo "eula=true" > eula.txt
# Ajustes para un celular: poca distancia de visión y pocos jugadores. Solo la primera vez: después se respetan los
# cambios que hagas en server.properties
if [ ! -f server.properties ]; then
    cat > server.properties << 'EOF'
motd=TARO.net
server-port=25565
max-players=10
view-distance=6
simulation-distance=4
spawn-protection=0
online-mode=true
enable-status=true
sync-chunk-writes=false
EOF
fi
# Memoria máxima para Java (se puede cambiar en este archivo: 1G, 1536M, 2G...)
[ -f memoria ] || echo "1536M" > memoria

echo ""
echo "Listo. Para arrancar el servidor:  encender minecraft"
echo "(La primera vez tarda unos minutos: descarga el servidor de Mojang y crea el mundo.)"
