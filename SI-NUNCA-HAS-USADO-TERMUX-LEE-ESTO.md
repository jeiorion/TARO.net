# Si nunca has usado Termux, lee esto

**Guía paso a paso para instalar TARO.net en tu celular, sin saber nada de Termux.**

Esta guía es para quien nunca ha usado Termux. Sigue los pasos en orden y no te saltes ninguno: así no
te topas con sorpresas. Se probó desde cero en un Samsung Galaxy S21 con Android 15.

Todo se hace **en el celular** que va a ser el servidor. No necesitas computadora.

**Antes de empezar:**

- Conecta el celular al cargador y a una Wi-Fi.
- Ten unos 2 GB libres (la instalación de DS ocupa más que las otras).
- Calcula entre 5 minutos (un servidor sencillo) y 30 minutos (los juegos de DS).

---

## Paso 1. Instala Termux (de GitHub, no de Google Play)

Termux es la app donde viven los servidores.

> **Trampa número 1:** la Termux de **Google Play** está vieja y no sirve. Si ya la tienes de ahí,
> desinstálala primero.

1. Abre en el celular [github.com/termux/termux-app/releases/latest](https://github.com/termux/termux-app/releases/latest).
2. Baja hasta **Assets** (si no ves la lista, tócala para abrirla).
3. Descarga el archivo que termina en **`universal.apk`**.
4. Ábrelo desde las descargas. Android te dirá que no deja instalar apps de esa fuente: toca **Ajustes**,
   activa **Permitir de esta fuente**, regresa y toca **Instalar**.

## Paso 2. Abre Termux por primera vez y espera

La primera vez, Termux se prepara solo durante unos segundos. Cuando termina, se ve así: un texto en inglés
que empieza con *Welcome to Termux!* y, abajo, un `~ $` con un cuadrito parpadeando. Ahí es donde se escribe.

![Termux listo para usarse](guia/1-termux-listo.png)

Si la pantalla dice *Installing...* o algo parecido, espera a que salga el `~ $`.

## Paso 3. Pega el comando de instalación

1. Copia este comando completo (en GitHub hay un botón para copiarlo, a la derecha del recuadro):

   ```
   apt update && yes | apt full-upgrade -y && curl -fsSL https://raw.githubusercontent.com/jeiorion/TARO.net/main/taro.sh | bash
   ```

2. En Termux, **mantén el dedo sobre la pantalla negra** hasta que salga un menú y toca **Paste** (Pegar).
3. Toca la pantalla para que salga el teclado y pulsa **Enter** (la flecha ↵ del teclado).

Ahora va a pasar mucho texto en inglés durante unos minutos: es Termux actualizándose. **Es normal**: no
toques nada.

> **Trampa número 2: pegar solo una parte del comando.** Si te falta un pedazo, verás errores raros como
> `command not found`. Revisa que lo pegado termine en `| bash` antes de pulsar Enter.

> **Trampa número 3: que el celular se duerma.** Si la pantalla se apaga, Android puede pausar Termux y la
> instalación se queda parada. Mientras instala, toca la pantalla de vez en cuando o sube el tiempo de
> apagado de pantalla en *Ajustes → Pantalla*.

## Paso 4. Elige qué quieres instalar

Al terminar de actualizarse aparece este menú:

![Menú de TARO.net](guia/2-menu.png)

Escribe los números de lo que quieras, **separados por espacios**, y pulsa Enter. Por ejemplo:

- solo Monster Hunter: `3`
- DS y PSP: `1 2`
- todo: `1 2 3 4`

Si eliges Minecraft (4), primero pregunta si aceptas su licencia (EULA): escribe `s` y Enter.

El **panel web** se instala siempre, elijas lo que elijas.

## Paso 5. Espera al «¡Listo!»

Verás cada cosa con un indicador girando y, al terminar, **listo**. No cierres Termux mientras tanto.

| Lo que elegiste | Tiempo aproximado |
|---|---|
| Monster Hunter (con el panel) | unos 5 minutos |
| PSP | unos 5 a 10 minutos |
| Minecraft | unos 10 minutos (descarga unos 250 MB) |
| Juegos de DS | 15 a 30 minutos |

Al final se ve algo así:

![Instalación terminada](guia/3-listo.png)

Ahí salen:

- **Cómo encender** lo que instalaste (por ejemplo `encender mh`).
- **La dirección del panel web** y su **PIN** de 6 números. Anótalo; también lo vuelves a ver con `estado`.

Si en lugar de «¡Listo!» dice **«Algo no salió bien»**, casi siempre es el internet: revisa tu Wi-Fi y vuelve
a pegar el mismo comando del paso 3. Se puede repetir sin miedo: no borra nada.

## Paso 6. Conecta ZeroTier

ZeroTier hace que tus amigos lleguen a tu celular aunque estén en otra casa. Si al final de la instalación
dice **«Aún no veo la VPN conectada»**, es este paso:

1. Uno del grupo crea una red gratis en [my.zerotier.com](https://my.zerotier.com) y comparte el **Network
   ID** (16 letras y números).
2. En el celular servidor y en el de cada jugador: instala **ZeroTier One** desde Google Play, toca **+**,
   pega el Network ID y actívalo. Android pregunta si permites la conexión VPN: di que sí. Arriba aparece
   una llavecita 🔑.
3. Quien creó la red entra en my.zerotier.com y marca **Auth** en cada celular que se unió.

Luego escribe `estado` en Termux. En **IP DEL TELÉFONO** aparece la de ZeroTier (empieza distinto que la de tu
Wi-Fi): **esa es la que pones en los juegos de tus amigos**.

> **¿Quieres más estabilidad?** Tailscale es otra opción, muy recomendada: en pruebas de un par de horas de juego
> no hubo ni una desconexión. Es un poco más laboriosa (cada amigo crea su cuenta), por eso aquí usamos
> ZeroTier, que es más fácil. Los pasos de Tailscale están en el [README](README.md#usar-tailscale).

## Paso 7. Que Android no apague Termux

Ve a *Ajustes → Aplicaciones → Termux → Batería* y elige **Sin restricciones**. Sin esto, Android puede
cerrar los servidores cuando la pantalla lleva un rato apagada.

## Paso 8. Enciende un servidor

En Termux escribe, por ejemplo, `encender mh` y Enter. Ese servidor se queda ocupando la ventana: **no la
cierres**. Para escribir otra cosa, desliza desde el borde izquierdo y toca **NEW SESSION**.

O, más fácil, abre el **panel web** en el navegador (`http://<IP>:8000`) y enciende o apaga desde ahí con el
PIN.

---

## Si algo se traba

**Sale `CANNOT LINK EXECUTABLE "curl": cannot locate symbol ...`**

![Error de curl](guia/error-curl.png)

Pasa cuando en un Termux recién instalado se actualiza solo un pedazo (por ejemplo, con un comando viejo que
empezaba con `pkg install -y curl`). Se arregla pegando el comando del paso 3 tal cual: primero actualiza todo
Termux con `apt` y después sigue con TARO.net.

**Sale `No mirror or mirror group selected`**

Es solo un aviso de Termux. Si después sigue avanzando, ignóralo. Si se queda parado o falla al descargar,
escribe `termux-change-repo`, elige el primero de la lista con las flechas y Enter, y vuelve a pegar el
comando.

**Pregunta algo en inglés con `[Y/n]` o `(Y/I/N/O/D/Z)`**

El comando del paso 3 ya contesta solo. Si aun así se queda esperando, escribe `y` y Enter.

**La instalación parece congelada**

Algunos pasos (sobre todo DS) tardan varios minutos sin mostrar nada nuevo: el indicador sigue girando.
Si de plano no se mueve y la pantalla se había apagado, cierra Termux, ábrelo otra vez y pega el comando de
nuevo: repetirlo no borra nada.

**Dice «Aún no veo la VPN conectada» y sí tengo ZeroTier**

Abre ZeroTier One y revisa que la red esté activada (el interruptor encendido y la llavecita arriba). Luego
escribe `estado`.

**Mis amigos no entran**

- Revisa con `estado` o en el panel que el servidor diga **encendido**.
- Comprueben que todos están en la misma red de ZeroTier y con **Auth** marcado.
- Usen la IP de ZeroTier, no la de la Wi-Fi.

**No me acuerdo de los comandos**

Escribe `servidores`.

¿Quieres más detalle técnico? Está en el [README](README.md).
