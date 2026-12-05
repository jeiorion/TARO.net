# Origen de esta carpeta

El hub server de MHGURecomp, copiado sin cambios (salvo los finales de línea, aquí de Unix, y lo añadido que se explica abajo) de la carpeta `server/` de
[khorne-hub/gu-native](https://github.com/khorne-hub/gu-native) en la versión **0.1.6** (etiqueta `v0.1.6`, commit
`9a1aef780271288a969905581281a68fa3c1e10d`), publicada con la **licencia MIT** (Copyright (c) 2026 Rokk). La licencia
está en `LICENSE`, tal como venía en esa versión.

Las versiones 0.1.7 y posteriores de gu-native tienen otra licencia, que no permite redistribuirlas. Esta carpeta
solo contiene la 0.1.6. Funcionalmente es igual a la actual: en `server.go` solo cambian un comentario y un mensaje
del registro, y los hubs de MH4U para Android ya funcionan con ella (el servidor separa los hubs de cada juego por
su protocolo).

Sirve a MHGU for Android, MH4U for Android y MHGURecomp, que usan este protocolo de hubs.

## Cambios de TARO.net

Lo único añadido es una página de estado para el panel web de TARO.net:

- `estado.go` (nuevo): cuenta hubs, jugadores y equipos conectados (nunca da direcciones IP) y la sirve en JSON
  en `/status`.
- `main.go`: la opción `-status <dirección>` la enciende (apagada si no se da). `iniciar-mh.sh` la usa en
  `127.0.0.1:39511`, así que solo se puede leer desde el mismo celular.

El resto del código está como venía.
