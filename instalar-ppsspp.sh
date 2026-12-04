#!/data/data/com.termux/files/usr/bin/bash
# Instala aemu_postoffice (https://github.com/Kethen/aemu_postoffice), el servidor ad hoc con relay de PPSSPP,
# en Termux. Hay que ejecutarlo dentro de la app de Termux. Se puede repetir: actualiza y recompila.
set -e

DIR="$HOME/aemu_postoffice"

echo "== 1/3 Instalando el compilador (clang) y git =="
# libc++ tiene que ir a la par de clang: si es más vieja, el enlazado falla (__hash_memory)
pkg install -y clang git libc++

echo "== 2/3 Descargando aemu_postoffice =="
if [ -d "$DIR/.git" ]; then
    # Deshace la corrección de abajo antes de actualizar, para que git no choque con ella
    git -C "$DIR" checkout -- adhocctl/server_cpp/client.cpp
    git -C "$DIR" pull --ff-only
    git -C "$DIR" submodule update --init --depth 1
else
    git clone --depth 1 --recurse-submodules --shallow-submodules https://github.com/Kethen/aemu_postoffice "$DIR"
fi

echo "== 3/3 Compilando el servidor (puede tardar varios minutos) =="
cd "$DIR/server_cpp"
# Corrige un fallo del original que clang no acepta: pasa un std::string a printf en vez de un char*
sed -i 's/please fix this\\n", __func__, ip);/please fix this\\n", __func__, ip.c_str());/' ../adhocctl/server_cpp/client.cpp
SRC="log native_socket_linux session server semaphore main enet enet_impl ../adhocctl/server_cpp/log common ../adhocctl/server_cpp/client ../adhocctl/server_cpp/server ../adhocctl/server_cpp/snapshot file_util ../adhocctl/server_cpp/game_db ../adhocctl/server_cpp/banlist ../adhocctl/server_cpp/social_filter config snapshot http_status_server"
built=""
for f in $SRC; do
    echo "  compilando $f"
    clang++ -O2 -fPIC --std=c++20 -c "$f.cpp" -o "$f.o"
    built="$built $f.o"
done
clang++ $built -lpthread -o aemu_postoffice

echo ""
echo "Listo. Para arrancar el servidor:  bash ~/iniciar-ppsspp.sh"
