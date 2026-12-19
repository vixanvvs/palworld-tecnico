# PalCamaraLibre

**Cámara libre con velocidad ajustable y HUD oculto, para grabar cinemáticas.** Parte de [Palworld Técnico](../README.md).

Pulsas una tecla, el HUD desaparece y manejas una cámara libre por el mundo. Controlas su velocidad al detalle y puedes suavizar los arranques y frenadas para que las tomas parezcan de dron.

> **No cambia el juego:** tu personaje se queda donde estaba y el mundo sigue igual. El mod solo mueve la cámara y oculta la interfaz.

## Teclas

| Tecla | Acción |
|---|---|
| `F8` | Activa o desactiva la cámara libre. Al entrar oculta el HUD y al salir lo vuelve a mostrar. |
| `F4` | Oculta o muestra el HUD por separado, sin cámara libre. |
| `Re Pág` / `Av Pág` | Sube o baja la velocidad de la cámara (un 25 % por pulsación). |
| `Inicio` | Vuelve a la velocidad inicial. |

Dentro de la cámara: `WASD` para moverte y el ratón para mirar. Para subir y bajar se usan las teclas de la cámara de depuración del motor (normalmente `E` y `Q`).

Todas las teclas se pueden cambiar en `Scripts/config.lua`. Ninguna choca con las de PalCintaAuto ni con las de UE4SS: mira [TECLAS.md](../TECLAS.md).

## Configuración

En `Scripts/config.lua`:

| Opción | Por defecto | Qué hace |
|---|---|---|
| `velocidad_inicial` | `5` | Velocidad al entrar, en m/s. |
| `paso_velocidad` | `1.25` | Cuánto cambia la velocidad en cada pulsación. |
| `velocidad_min` / `velocidad_max` | `0.2` / `200` | Límites de velocidad, en m/s. |
| `segundos_aceleracion` / `segundos_frenado` | `1.0` / `1.0` | Suavizado del movimiento. `0` = arranca y frena en seco. |
| `ocultar_hud_al_entrar` | `true` | Ocultar el HUD automáticamente al entrar en la cámara. |
| `metodo_hud` | `"capas"` | `"capas"` usa el sistema de HUD del juego. `"widgets"` oculta a la fuerza todo lo que hay en pantalla. `"ambos"` hace las dos cosas. |

La velocidad exacta aparece en el log de UE4SS cada vez que la cambias. Con el HUD oculto no verás el aviso en el chat, así que no se cuela en la grabación.

## Requisitos

- Palworld 1.0 (PC, Steam).
- [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) compatible con tu versión del juego.
- **CheatManagerEnablerMod** activado en `ue4ss\Mods\mods.txt` (viene con UE4SS y está activado por defecto).
- Partida individual. No está probado en multijugador.

## Instalación

1. Instala UE4SS en `Palworld\Pal\Binaries\Win64`.
2. Descarga la última versión desde [Releases](../../releases).
3. Copia la carpeta `PalCamaraLibre` en:
   ```
   Palworld\Pal\Binaries\Win64\ue4ss\Mods\
   ```
4. Comprueba que existe `...\Mods\PalCamaraLibre\Scripts\main.lua` y `...\Mods\PalCamaraLibre\enabled.txt`.
5. Arranca el juego. En `ue4ss\UE4SS.log` debe aparecer `[PalCamaraLibre] v1.0.0 cargado`.

## Si la cámara se queda atascada

Si al pulsar `F8` no vuelves a tu personaje, el mod te avisa. Abre la consola con `F10`, escribe `ToggleDebugCamera` y pulsa Enter. Si el HUD no vuelve, pulsa `F4`.

## Detalles técnicos

- La cámara es la cámara de depuración del motor (`CheatManager:ToggleDebugCamera`). Si no está disponible, el mod prueba el modo espectador del juego.
- El HUD se oculta con `PalHUDService:SetHUDLayerHideFlag` sobre las capas de interfaz del juego (`UILayerTag_Game` y `UILayerTag_GameMenu*`).
- La velocidad se aplica al `MaxSpeed`, la aceleración y el frenado del movimiento de la cámara, y se vuelve a imponer cada segundo por si el juego la cambia.
- Para saber si la cámara está activa, el mod pregunta al juego si la cámara de depuración controla al jugador local, en vez de fiarse de su propio estado.
