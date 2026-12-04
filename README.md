# TARO.net

Un servidor de juegos en un celular Android viejo, para jugar en línea con tus amigos sin que nadie tenga que
hacer de anfitrión. El celular se queda encendido con [Termux](https://github.com/termux/termux-app/releases),
y todos se conectan a él a través de [ZeroTier](https://www.zerotier.com/), que crea una red privada entre
ustedes estén donde estén.

| Servidor | Para qué sirve | Funciona con |
|---|---|---|
| **WFC** ([WiiLink WFC](https://github.com/WiiLink24/wfc-server)) | El modo en línea Nintendo WFC de los juegos de DS | melonDS LAN (ver abajo) |
| **PPSSPP** ([aemu_postoffice](https://github.com/Kethen/aemu_postoffice)) | El multijugador ad hoc de PSP, con relay | PPSSPP 1.20 o superior, el normal |
| **Monster Hunter** (hub server de MHGURecomp) | Los hubs de MHGU y MH4U para Android | Las apps de MHGU/MH4U para Android |

Puedes instalar solo los que quieras. Todos usan muy pocos recursos y pueden estar encendidos a la vez.

## Lo que necesitas

- Un celular Android que se quede encendido y conectado al Wi-Fi (probado con Android 13).
- [Termux](https://github.com/termux/termux-app/releases) y, si quieres botones en la pantalla de inicio,
  [Termux:Widget](https://github.com/termux/termux-widget/releases). Los dos de **GitHub**: la versión de Google
  Play está abandonada, y las dos apps tienen que venir del mismo sitio.
- ZeroTier en el celular servidor y en el de cada jugador, todos en la misma red. Quien crea la red en
  [my.zerotier.com](https://my.zerotier.com) tiene que aprobar a cada uno que se une.
- Desactivar la optimización de batería de Termux, para que Android no lo duerma.

## Instalación

Copia este repositorio al celular (por ejemplo a `~/TARO.net` en Termux) y ejecuta, **dentro de la app de
Termux** (lanzado desde fuera, por ejemplo con `adb run-as`, PostgreSQL y Go se quedan colgados):

```
bash ~/TARO.net/instalar-taro.sh
```

Un menú pregunta qué servidores instalar (marca los ya instalados): escribe sus números, por ejemplo `1 2`, y
pulsa Enter. También instala los comandos y los atajos del widget, y al final muestra un resumen. Se puede
repetir para actualizar, incluso con los servidores encendidos. Sin menú: `bash instalar-taro.sh wfc ppsspp`
(`wfc`, `ppsspp`, `mh`).

Los instaladores descargan el código de cada servidor de su repositorio oficial y lo compilan en el celular: este
repositorio no incluye código ni programas de otros proyectos. Abajo está lo que hace cada uno, por si prefieres
ejecutarlos por separado (desde la carpeta de inicio, con los `iniciar*.sh` ahí).

### WFC (juegos de DS)

```
bash instalar.sh
```

Instala Go y PostgreSQL, crea la base de datos (con contraseñas al azar, guardadas en `~/.wfc-secretos`) y
compila el servidor. Se enciende con `bash iniciar.sh`.

**Solo funciona con melonDS LAN**, que tiene el ajuste *Ajustes → Sistema → Servidor WFC personalizado (IP)*. Con
una IP puesta, el emulador:

1. resuelve los nombres de Nintendo (`*.nintendowifi.net`) a esa IP;
2. manda las conexiones HTTP del puerto 80 al 8080, porque Android no deja usar puertos por debajo de 1024 sin root;
3. cambia `https://` por `http://` en las direcciones de Nintendo en la memoria del juego, para no necesitar los
   certificados de Nintendo. La ROM no se modifica.

Un melonDS normal o una DS/3DS real no hacen nada de eso, así que no pueden usar este servidor.

En cada teléfono que juega: pon la IP de ZeroTier del celular servidor en *Servidor WFC personalizado* y entra en
el modo Nintendo WFC del juego.

### PPSSPP (juegos de PSP)

```
bash instalar-ppsspp.sh
```

Instala clang, descarga aemu_postoffice y lo compila (corrige de paso un fallo del original que clang no acepta).
Se puede repetir para actualizar. Se enciende con `bash iniciar-ppsspp.sh`. Usa los puertos 27312 y 27313, y
muestra una página de estado en el 8888.

En el PPSSPP de cada jugador, en *Ajustes → Red*:

- activa la red (WLAN);
- en *Servidor ad hoc*, pon la IP de ZeroTier del celular servidor;
- activa *Try to use server-provided packet relay* (al añadir el servidor a mano: *Relay server mode*). Es
  obligatorio: el servidor solo acepta partidas por relay, así nadie tiene que abrir puertos.

Luego entren todos al multijugador local (ad hoc) del juego.

### Monster Hunter (MHGU y MH4U para Android)

El hub server está en la carpeta `server/` del repositorio de MHGU for Android. Su licencia solo permite
compilarlo para uso personal, así que este repositorio no lo incluye ni lo descarga: cada quien lo obtiene de su
repositorio.

1. Copia el contenido de `server/` (main.go, go.mod...) a `~/mhgu-hubserver` y elige *Monster Hunter* en el
   menú, o ejecuta `bash instalar-mh.sh`. Instala Go y lo compila sin cgo (el enlazador de C de Termux falla con
   él). Si el código está en otra carpeta: `bash instalar-mh.sh <carpeta>`.
2. Se enciende con `bash iniciar-mh.sh`. Usa el puerto 39510 (TCP y UDP).
3. En el juego, cada jugador pone la IP de ZeroTier del celular servidor en *Ajustes → Red → Hub server*.

## Encender y apagar

### Comandos

```
bash instalar-comandos.sh
```

Después, desde cualquier ventana de Termux:

| Comando | Qué hace |
|---|---|
| `servidores` | muestra la lista de comandos |
| `estado` | qué servidores están encendidos, jugadores en PPSSPP y las IP del celular (ZeroTier y Wi-Fi) |
| `encender wfc` / `mh` / `ppsspp` | enciende ese servidor en la ventana actual |
| `apagar wfc` / `mh` / `ppsspp` | lo apaga |

`encender` ocupa la ventana: abre otra para seguir usando Termux (desliza desde el borde izquierdo y pulsa
*NEW SESSION*). `apagar` usa los atajos de abajo, así que tienen que estar instalados.

`estado` usa un pequeño programa, `mis-ips`, que el instalador compila: dentro de Termux, Android no deja que
`ifconfig` vea las interfaces de red.

### Botones en la pantalla de inicio

Con Termux:Widget instalado:

```
mkdir -p ~/.shortcuts && cp atajos/* ~/.shortcuts/ && chmod 700 ~/.shortcuts/*
```

Luego añade el widget de Termux a la pantalla de inicio. Hay un botón para encender y otro para apagar cada
servidor. Mientras algún servidor esté encendido, Termux mantiene un bloqueo para que el celular no lo duerma; se
suelta al apagar el último.

## Cosas a tener en cuenta

- **La IP de ZeroTier puede cambiar** (por ejemplo, si cambias de red). `estado` muestra la de ahora: si cambia,
  hay que ponerla de nuevo en los emuladores y juegos.
- **Android 12 y posteriores pueden cerrar procesos de Termux** en segundo plano cuando hay muchos. Con los tres
  servidores encendidos son varios (WFC con PostgreSQL, MH, PPSSPP). Si un servidor se apaga solo, revisa la
  optimización de batería o enciende menos a la vez.
- Si al compilar falla el enlazado con `undefined symbol: std::__ndk1::__hash_memory`, la biblioteca `libc++` está
  más vieja que clang: `instalar-ppsspp.sh` ya la actualiza, o hazlo con `pkg install libc++`.

## Licencias

Los scripts de este repositorio son de TARO.net. Cada servidor conserva su propia licencia y sus autores: WiiLink
WFC (WiiLink24), aemu_postoffice (Kethen) y el hub server de MHGU for Android (khorne-hub). Antes de hacer público
este repositorio, hay que revisar esas licencias y pedir permiso a khorne-hub para todo lo que toque su servidor.
Este proyecto no incluye ni ayuda a conseguir juegos, ROMs ni claves.
