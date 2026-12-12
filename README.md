# TARO.net

**Un servidor de bolsillo**: dale una segunda vida a ese celular Android que ya no usas y conviértelo en un
pequeño servidor para jugar con tus amigos, sin que nadie tenga que hacer de anfitrión.

TARO.net es un proyecto modesto. No pretende competir con los servidores públicos de cada comunidad ni montar
nada grande: solo junta, en unos scripts sencillos, lo necesario para que un grupo de amigos tenga su propio
servidor en un aparato que estaba guardado en un cajón. El celular se queda encendido con
[Termux](https://github.com/termux/termux-app/releases), y todos se conectan a él a través de
[ZeroTier](https://www.zerotier.com/), que crea una red privada entre ustedes estén donde estén.

Todo el mérito de los servidores es de sus autores (ver [Licencias](#licencias)): TARO.net solo los instala y
los prepara para que funcionen en un celular.

TARO.net se hizo con asistencia de IA.

| Servidor | Para qué sirve | Funciona con |
|---|---|---|
| **WFC** ([WiiLink WFC](https://github.com/WiiLink24/wfc-server)) | El modo en línea Nintendo WFC de los juegos de DS | [melonDS N](https://github.com/jeiorion/melonDS-N/releases/latest) (ver abajo) |
| **PPSSPP** ([aemu_postoffice](https://github.com/Kethen/aemu_postoffice)) | El multijugador ad hoc de PSP, con relay | PPSSPP 1.20 o superior, el normal |
| **Monster Hunter** (hub server de MHGURecomp) | Los hubs de MHGU y MH4U para Android | MHGU/MH4U para Android y MHGURecomp |
| **Minecraft** ([Paper](https://papermc.io) con [Geyser](https://geysermc.org) y Floodgate) | Un mundo compartido de Minecraft | Minecraft Bedrock (el de celular), con cuenta de Microsoft |

Puedes instalar solo los que quieras. Todos usan muy pocos recursos y pueden estar encendidos a la vez, salvo
Minecraft, que pide bastante memoria (ver [Minecraft](#minecraft-bedrock)).

Y para verlo todo de un vistazo, la instalación incluye un **panel web**: desde el navegador de cualquier celular
o PC de tu red ZeroTier ves la memoria y la carga del celular servidor, qué servidores están encendidos, cuántos jugadores
hay y en qué salas, y puedes encenderlos o apagarlos (con un PIN).

## Instalarlo, paso a paso

> **¿Nunca has usado Termux? [Lee esto primero](SI-NUNCA-HAS-USADO-TERMUX-LEE-ESTO.md)**: una guía con
> capturas de cada pantalla y qué hacer si algo se traba.

Hazlo en el celular que va a ser el servidor (puede ser uno viejo que ya no uses). Déjalo cargando y conectado
al Wi-Fi mientras tanto.

### 1. Instala Termux

Termux es la app donde funcionan los servidores. **No la instales desde Google Play**: esa versión está
abandonada y no funciona. Descárgala de aquí:

- [Termux en GitHub](https://github.com/termux/termux-app/releases/latest): baja hasta *Assets* y descarga el
  archivo que termina en **`universal.apk`**. Ábrelo para instalarlo (si Android pregunta, permite instalar
  apps de esa fuente).

### 2. Pega el comando de instalación

Abre Termux, espera a que termine de prepararse la primera vez, y pega este comando (mantén el dedo sobre la
pantalla negra y pulsa **Paste** / **Pegar**). Luego pulsa Enter:

```
apt update && yes | apt full-upgrade -y && curl -fsSL https://raw.githubusercontent.com/jeiorion/TARO.net/main/taro.sh | bash
```

Primero actualiza Termux (unos minutos, con mucho texto en inglés: es normal).

### 3. Elige qué quieres

Aparece un menú. Escribe los números de lo que quieras y pulsa Enter (por ejemplo, para todo: `1 2 3 4`):

- **1**: juegos de DS en línea (con melonDS N)
- **2**: juegos de PSP con amigos (con PPSSPP)
- **3**: Monster Hunter (MHGU / MH4U para Android)
- **4**: Minecraft (Bedrock). Antes de empezar pregunta si aceptas el
  [EULA de Minecraft](https://aka.ms/MinecraftEULA): sin aceptarlo no se instala.

El panel web se instala siempre, elijas lo que elijas.

Ahora toca esperar. No cierres Termux ni apagues la pantalla. Los juegos de DS son lo que más tarda (unos 15
a 30 minutos). Al terminar dice **¡Listo!**, o qué falló si algo salió mal. El panel web queda ya encendido, y
el final de la instalación muestra su dirección y su PIN.

### 4. Conecta el celular con tus amigos (Tailscale o ZeroTier)

Hace falta una red privada entre el celular servidor y los de tus amigos, aunque cada uno esté en su casa. TARO.net
funciona con cualquiera de estas dos y reconoce sola cuál está conectada (`estado`, el panel y el final de la
instalación lo dicen). Android solo deja una VPN encendida a la vez: en cada celular usa una u otra, no las dos.

- **Tailscale (muy recomendada).** Se hicieron pruebas de juego durante un par de horas con resultados muy
  positivos: sin desconexiones y más estable que con ZeroTier. Cada amigo necesita su propia cuenta (Google,
  Microsoft, Apple…). Los pasos están en [Usar Tailscale](#usar-tailscale).
- **ZeroTier (más fácil de configurar).** Tus amigos no crean cuenta: solo pegan un código. Sigue siendo una buena
  opción:

  1. Uno del grupo crea una red gratis en [my.zerotier.com](https://my.zerotier.com) y comparte su **Network
     ID** (16 letras y números).
  2. Todos (el celular servidor y cada jugador) instalan **ZeroTier One** desde Google Play, pulsan **+**, pegan
     el Network ID y lo activan.
  3. Quien creó la red entra en my.zerotier.com y marca la casilla **Auth** de cada uno que se unió.

### 5. Enciende los servidores

En Termux, escribe:

| Para | Encender | Apagar |
|---|---|---|
| DS | `encender wfc` | `apagar wfc` |
| PSP | `encender ppsspp` | `apagar ppsspp` |
| Monster Hunter | `encender mh` | `apagar mh` |
| Minecraft | `encender minecraft` | `apagar minecraft` |
| Panel web | `encender panel` | `apagar panel` |

Cada servidor encendido ocupa su ventana de Termux: déjala abierta. Para escribir otra cosa, abre otra
ventana deslizando desde el borde izquierdo y pulsando **NEW SESSION**.

`estado` muestra qué está encendido y **la IP que tus amigos tienen que poner** (la de ZeroTier o Tailscale).
`servidores` muestra esta lista. Si prefieres botones en la pantalla de inicio, mira
[Botones en la pantalla de inicio](#botones-en-la-pantalla-de-inicio).

Para que Android no apague Termux, ve a *Ajustes → Apps → Termux → Batería* y elige **Sin restricciones**.

**Con el panel web** no hace falta tocar Termux para lo de cada día: abre en el navegador
`http://<IP de ZeroTier del celular servidor>:8000` (la dirección exacta y el PIN salen al terminar la instalación,
y también con `estado`). La instalación lo deja encendido; si reinicias el celular o cierras Termux, enciéndelo otra
vez con `encender panel`. Desde ahí se encienden y apagan los servidores. Ver el panel no pide nada;
encender, apagar y ver los registros piden el PIN, que el navegador recuerda.

### 6. Tus amigos

Cada uno pone la IP del celular servidor en su juego o emulador:

- **DS:** instalan [melonDS N](https://github.com/jeiorion/melonDS-N/releases/latest) (el `.apk` de la última versión) y ponen la IP en *Ajustes → Sistema → Servidor WFC
  personalizado*. Luego, en el juego, el modo Nintendo WFC.
- **PSP (PPSSPP):** *Ajustes → Red*: activa la red, pon la IP en *Servidor ad hoc* y activa *Try to use
  server-provided packet relay*. Luego, el multijugador local (ad hoc) del juego.
- **Monster Hunter:** *Ajustes → Red → Hub server*.
- **Minecraft (Bedrock):** *Jugar → Servidores → Agregar servidor*: la IP y el puerto **19132**. Entran con su
  cuenta de Microsoft, como siempre.

### Actualizar

Vuelve a pegar el comando del paso 2 y elige lo que quieras actualizar. Se puede hacer con los servidores
encendidos: después, apágalos y vuelve a encenderlos.

## Detalles técnicos

Lo que sigue es para quien quiera saber cómo funciona por dentro o instalar las cosas por separado.

### Requisitos

- Android (probado con Android 13). Termux de **GitHub** (o F-Droid); Termux:Widget, si se usa, del mismo sitio.
- ZeroTier (o Tailscale) en el celular servidor y en el de cada jugador, todos en la misma red.
- La optimización de batería de Termux desactivada, para que Android no lo duerma.

### Qué hace la instalación

`taro.sh` actualiza Termux, instala git, descarga TARO.net en `~/TARO.net` (o lo actualiza) y abre
`instalar-taro.sh`, el menú. Este ejecuta el instalador de cada servidor elegido y el del panel web, instala los
comandos y los atajos del widget, deja el panel encendido en segundo plano (o lo reinicia, si ya lo estaba) y
termina con un resumen; los mensajes técnicos van a `~/taro-registro.txt`. Sin menú:
`bash ~/TARO.net/instalar-taro.sh wfc ppsspp` (`wfc`, `ppsspp`, `mh`, `minecraft`; con solo `panel`, instala
únicamente el panel). Con `minecraft` pregunta por el EULA, salvo que se ponga `TARO_EULA=si` delante, que lo da
por aceptado. Hay que ejecutarlo **dentro de la app
de Termux**: lanzado desde fuera (por ejemplo con `adb run-as`), PostgreSQL y Go se quedan colgados.

Los instaladores descargan el código de WFC y PPSSPP de sus repositorios oficiales y lo compilan en el celular. El
de Monster Hunter viene incluido en `mh-server/` (ver Licencias), y el del panel en `panel/`. Ningún programa ya
compilado viene incluido.

Abajo está lo que hace cada instalador, por si prefieres ejecutarlos por separado (desde la carpeta de inicio,
con los `iniciar*.sh` ahí).

#### WFC (juegos de DS)

```
bash instalar.sh
```

Instala Go y PostgreSQL, crea la base de datos (con contraseñas al azar, guardadas en `~/.wfc-secretos`) y
compila el servidor. Se enciende con `bash iniciar.sh`.

Antes de compilar, aplica los arreglos de [`parches-wfc/`](parches-wfc) al servidor de WiiLink. Hoy hay uno: la
revisión de palabras (`/pr`) respondía mal y algunos juegos, como *Final Fantasy Crystal Chronicles: Echoes of
Time*, se desconectaban justo después de entrar. Si WiiLink lo corrige, el arreglo deja de aplicarse solo.

**Solo funciona con [melonDS N](https://github.com/jeiorion/melonDS-N/releases/latest)**, una versión no oficial de
melonDS para Android que tiene el ajuste *Ajustes → Sistema → Servidor WFC personalizado (IP)*. Con una IP puesta,
el emulador:

1. resuelve los nombres de Nintendo (`*.nintendowifi.net`) a esa IP;
2. manda las conexiones HTTP del puerto 80 al 8080, porque Android no deja usar puertos por debajo de 1024 sin root;
3. cambia `https://` por `http://` en las direcciones de Nintendo en la memoria del juego, para no necesitar los
   certificados de Nintendo. La ROM no se modifica.

Un melonDS normal o una DS/3DS real no hacen nada de eso, así que no pueden usar este servidor (necesitaría los
puertos 53, 80 y 443, que Android no deja usar sin root, y certificados de Nintendo). Quien use el melonDS oficial
puede jugar en línea con el servidor público de [WiiLink](https://wiilink.ca), poniendo su DNS en los ajustes WFC
de la DS emulada.

En cada teléfono que juega: pon la IP de ZeroTier (o Tailscale) del celular servidor en *Servidor WFC personalizado* y entra en
el modo Nintendo WFC del juego.

#### PPSSPP (juegos de PSP)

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

#### Monster Hunter (MHGU y MH4U para Android)

El hub server viene incluido en `mh-server/`: la versión 0.1.6 de MHGU for Android, publicada con licencia MIT
(ver `mh-server/ORIGEN.md`). Sirve a los juegos que usan ese protocolo de hubs: MHGU for Android, MH4U for Android
y MHGURecomp. Otros ports de Monster Hunter con su propio sistema de red necesitarían su propio servidor.

1. Elige *Monster Hunter* en el menú, o ejecuta `bash instalar-mh.sh`. Instala Go y compila el servidor sin cgo
   (el enlazador de C de Termux falla con él). Para compilar otra versión del código:
   `bash instalar-mh.sh <carpeta con main.go y go.mod>`.
2. Se enciende con `bash iniciar-mh.sh`. Usa el puerto 39510 (TCP y UDP), y el 39511 solo dentro del celular,
   para la página de estado que lee el panel.
3. En el juego, cada jugador pone la IP de ZeroTier del celular servidor en *Ajustes → Red → Hub server*.

#### Minecraft (Bedrock)

```
bash instalar-minecraft.sh
```

Monta en `~/minecraft` un servidor [Paper](https://papermc.io) (un servidor de Minecraft Java optimizado) con dos
plugins: [Geyser](https://geysermc.org), que traduce para que entren los jugadores de Bedrock, y Floodgate, que
les deja entrar con su cuenta de Microsoft sin tener Minecraft Java. El instalador:

1. pide aceptar el [EULA de Minecraft](https://aka.ms/MinecraftEULA) (sin eso no sigue);
2. instala Java 25 (`openjdk-25`, unos 120 MB) y `jq`;
3. descarga la última versión estable de Paper y las de Geyser y Floodgate de sus sitios oficiales, comprobando la
   suma SHA-256 de cada una (unos 120 MB);
4. la primera vez, escribe un `server.properties` pensado para un celular (distancia de visión 6, 10 jugadores) y
   la memoria máxima de Java en `~/minecraft/memoria` (`1536M`). Después respeta tus cambios en esos archivos.

Se enciende con `encender minecraft` o `bash iniciar-minecraft.sh`. La primera vez tarda unos minutos: Paper baja
el servidor de Mojang y crea el mundo. Usa el puerto **19132** (UDP, Bedrock) y el **25565** (TCP, Java: también
pueden entrar jugadores de Minecraft Java de PC). Al apagarlo guarda el mundo, que queda en `~/minecraft/world*`.
Se puede repetir el instalador para actualizar; el mundo no se toca.

**Memoria:** es el servidor más pesado. Con 3 a 4 GB de RAM en el celular va bien para unos pocos amigos, pero
mejor sin los otros servidores encendidos a la vez. Si Android lo cierra, baja la memoria en `~/minecraft/memoria`
(por ejemplo a `1G`) o reduce `view-distance` en `~/minecraft/server.properties`. Generar terreno nuevo es lo que
más cuesta: al principio puede ir a tirones.

### Encender y apagar

#### Comandos

El instalador los deja listos (también se pueden instalar solos con `bash instalar-comandos.sh`). Desde
cualquier ventana de Termux:

| Comando | Qué hace |
|---|---|
| `servidores` | muestra la lista de comandos |
| `estado` | qué servidores están encendidos, jugadores en PPSSPP, las IP del celular (ZeroTier y Wi-Fi) y la dirección y el PIN del panel |
| `encender wfc` / `mh` / `ppsspp` / `minecraft` / `panel` | enciende ese servidor (o el panel) en la ventana actual |
| `apagar wfc` / `mh` / `ppsspp` / `minecraft` / `panel` | lo apaga |

`encender` ocupa la ventana: abre otra para seguir usando Termux (desliza desde el borde izquierdo y pulsa
*NEW SESSION*). `apagar` usa los atajos de abajo, así que tienen que estar instalados.

`estado` usa un pequeño programa, `mis-ips`, que el instalador compila: dentro de Termux, Android no deja que
`ifconfig` vea las interfaces de red.

#### Panel web

```
bash instalar-panel.sh
```

Instala Go y compila `panel/` (un solo programa, con la página dentro) en `~/taro-panel`; `instalar-taro.sh` lo
hace siempre. Se enciende con `encender panel` o `bash iniciar-panel.sh` (al instalar queda encendido en segundo
plano, con su salida en `~/.taro/panel.log`), y atiende en el puerto **8000** de todas las redes del celular
(ZeroTier y Wi-Fi). Muestra:

- la memoria, la carga del procesador y el tiempo encendido del celular; la batería solo si está instalada la app
  [Termux:API](https://github.com/termux/termux-api/releases/latest) (y el paquete `termux-api`);
- cada servidor: encendido o apagado, memoria que usa (sumando la que Android le comprimió), tiempo encendido,
  jugadores y salas. WFC los da su propia API (`/api/stats` y `/api/groups`), PPSSPP su `data.json`, Monster
  Hunter una página de estado añadida por TARO.net (`mh-server/estado.go`) y Minecraft su consulta de estado (la
  de la lista de servidores, en el puerto 25565);
- en WFC, PPSSPP y Minecraft, quién está conectado.

Encender, apagar y ver el registro piden el PIN de `~/.taro/panel-pin` (6 cifras al azar, creadas al encenderlo
la primera vez; para cambiarlo, edita ese archivo y reinicia el panel). Tras 5 PIN incorrectos seguidos, esa
dirección espera 10 minutos. Los servidores encendidos desde el panel siguen funcionando aunque se apague el
panel, y escriben su registro en `~/.taro/<servidor>.log`; se encienden con los mismos `iniciar*.sh` y se apagan
con los mismos atajos que los comandos.

#### Botones en la pantalla de inicio

El instalador ya deja los botones preparados (en `~/.shortcuts/`). Solo falta:

1. Instalar [Termux:Widget](https://github.com/termux/termux-widget/releases/latest) desde GitHub, igual que
   Termux (el `.apk` de *Assets*).
2. Mantener el dedo en un hueco de la pantalla de inicio → *Widgets* → **Termux:Widget**, y ponerlo.

Hay un botón para encender y otro para apagar cada servidor y el panel. Mientras algún servidor o el panel estén
encendidos, Termux mantiene un bloqueo para que el celular no lo duerma; se suelta al apagar el último.

### Usar Tailscale

Se hicieron pruebas de juego durante un par de horas con resultados muy positivos: sin desconexiones y más estable
que con ZeroTier. Android solo deja una VPN encendida a la vez, así que en cada celular
usa una u otra, no las dos.

**En el celular servidor:**

1. Instala **Tailscale** desde Google Play, ábrelo, entra con tu cuenta (Google, Microsoft, Apple…) y actívalo.
   Android pregunta si permites la VPN: di que sí. Antes, desconecta ZeroTier si lo tenías encendido.
2. En una PC o en el navegador, entra en [login.tailscale.com/admin/machines](https://login.tailscale.com/admin/machines),
   pulsa los **⋯** del celular servidor y elige **Disable key expiry**. Si no, Tailscale pide volver a entrar cada
   pocos meses y tus amigos se quedan sin servidor hasta que lo hagas.
3. En *Ajustes → Apps → Tailscale → Batería*, elige **Sin restricciones**, igual que con Termux.
4. En Termux, `estado` muestra **Tailscale:** con una IP que empieza con `100.`: esa es la que tus amigos ponen en
   sus juegos.

**Tus amigos**, dos formas:

- **Compartirles el celular servidor** (lo recomendado): en la misma página, **⋯** del celular servidor →
  **Share…** → copia el enlace y mándaselo. Cada amigo instala Tailscale, crea su cuenta, abre el enlace y acepta.
  Solo ve tu celular servidor, nada más de lo tuyo; el servidor solo responde a quien se conecta a él, que es
  justo lo que necesitan los juegos. No hay límite de amigos.
- **Invitarlos a tu red** (*Users → Invite users*): ven todos tus dispositivos de Tailscale. El plan gratis permite
  hasta 6 personas.

### Cosas a tener en cuenta

- **La IP de ZeroTier puede cambiar** (por ejemplo, si cambias de red). `estado` muestra la de ahora: si cambia,
  hay que ponerla de nuevo en los emuladores y juegos.
- **Android 12 y posteriores pueden cerrar procesos de Termux** en segundo plano cuando hay muchos. Con los tres
  servidores encendidos son varios (WFC con PostgreSQL, MH, PPSSPP). Si un servidor se apaga solo, revisa la
  optimización de batería o enciende menos a la vez.
- **El panel lo puede abrir cualquiera de tu red ZeroTier o de tu Wi-Fi.** Ver no pide nada (incluye los nombres
  de los jugadores conectados); encender y apagar sí piden el PIN. No compartas el PIN fuera del grupo.
- Si al compilar falla el enlazado con `undefined symbol: std::__ndk1::__hash_memory`, la biblioteca `libc++` está
  más vieja que clang: `instalar-ppsspp.sh` ya la actualiza, o hazlo con `pkg install libc++`.

## Licencias

Los scripts de TARO.net (instaladores, comandos y atajos) y el panel web tienen **licencia MIT** (ver `LICENSE`): cualquiera
puede usarlos, copiarlos y modificarlos, manteniendo el aviso de copyright.

Cada servidor conserva su propia licencia y sus autores:

| Servidor | Autores | Licencia | ¿Viene incluido? |
|---|---|---|---|
| [WiiLink WFC](https://github.com/WiiLink24/wfc-server) | WiiLink24 | AGPL-3.0 | No: el instalador lo descarga de su repositorio y lo compila sin cambios |
| [aemu_postoffice](https://github.com/Kethen/aemu_postoffice) | Kethen | GPL-3.0 | No: el instalador lo descarga y lo compila, corrigiendo una línea que clang no acepta |
| [Paper](https://github.com/PaperMC/Paper) | PaperMC | GPL-3.0 (con partes MIT) | No: el instalador descarga el `.jar` oficial; el servidor de Mojang lo baja Paper al arrancar, bajo el [EULA de Minecraft](https://aka.ms/MinecraftEULA) |
| [Geyser](https://github.com/GeyserMC/Geyser) y [Floodgate](https://github.com/GeyserMC/Floodgate) | GeyserMC | MIT | No: el instalador descarga sus `.jar` oficiales |
| Hub server de Monster Hunter | Rokk ([MHGURecomp](https://github.com/morerokk/MHGURecomp)), vía [MHGU for Android](https://github.com/khorne-hub/gu-native) 0.1.6 | MIT | Sí, en `mh-server/`, con su `LICENSE`; TARO.net solo le añade una página de estado para el panel (ver `mh-server/ORIGEN.md`) |

- Las versiones 0.1.7 y posteriores de MHGU for Android tienen otra licencia que no permite redistribuirlas, y
  no se usan aquí.
- La AGPL de WiiLink WFC pide que, si alguien **modifica** su código y lo usa para dar servicio a otros, ofrezca
  ese código modificado a los jugadores. TARO.net no lo modifica: solo escribe su archivo de configuración.
- La GPL de aemu_postoffice pide que quien **comparta el programa ya compilado** comparta también su código.
  TARO.net no reparte programas compilados: cada celular compila el suyo.

Minecraft es una marca de Mojang/Microsoft; TARO.net no tiene relación con ellos. Cada jugador necesita su propia
copia del juego y su cuenta de Microsoft.

Este proyecto no incluye ni ayuda a conseguir juegos, ROMs ni claves.
