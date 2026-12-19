# PalCintaAuto

**Cola automática para la Cinta de despiece Pal.** Parte de [Palworld Técnico](../README.md).

Eclosionas una tanda de huevos, pulsas una tecla y los Pals van entrando solos en la cinta de despiece a medida que se liberan huecos. Ya no tienes que entrar al menú de la cinta una y otra vez.

> **No cambia el juego:** la cinta tarda lo mismo, tiene los mismos huecos y suelta los mismos objetos. El mod solo hace por ti los clics del menú.

## Cómo funciona

1. Eclosionas un huevo (o una tanda en la incubadora múltiple).
2. En **modo manual** pulsas `F5` en los Pals que quieras despiezar. En **modo auto** van todos.
3. Los Pals entran en una cola.
4. Cada 2 segundos, si la **cinta más cercana a ti** tiene un hueco libre, el mod mete al siguiente Pal, por el mismo camino que usa el menú de la cinta.
5. La cinta lo procesa y suelta el botín como siempre.

## Teclas

| Tecla | Acción |
|---|---|
| `F5` | Envía a la cola el último Pal eclosionado. Pulsa varias veces para los anteriores. |
| `F6` | Estado: modo, Pals en cola y huecos libres. |
| `F7` | Deshacer: saca de la cola el último Pal añadido, si todavía no ha entrado. |
| `F9` | Cambia entre modo **manual** y **auto**. |
| `Fin` | Diagnóstico: escribe en el log de UE4SS el estado de cintas y cola. |

Todas se pueden cambiar en `Scripts/config.lua`. Mira [TECLAS.md](../TECLAS.md) para ver todas las teclas de Palworld Técnico y de UE4SS juntas.

## Modos

- **Manual** (por defecto): no se envía nada solo. Eliges con `F5` qué Pals despiezar y el resto se quedan en tu Palbox, por ejemplo para condensar.
- **Auto**: todo lo que eclosiona va a la cola, salvo los protegidos. Pensado para tandas que vas a despiezar enteras.

## Protecciones

Estos Pals **nunca** entran en la cinta, ni con `F5` ni en modo auto:

- Favoritos (truco: si dudas de un Pal, márcalo como favorito).
- Lucky.
- Alfas (desactivable con `proteger_alfas = false`).
- Pals con alguna de las pasivas de `proteger_pasivas`.

Además, el mod solo usa cintas a menos de `distancia_max_m` (100 m por defecto), para que los Pals vayan a la cinta de la base en la que estás y no a la de otra base.

## Requisitos

- Palworld 1.0 (PC, Steam).
- [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) compatible con tu versión del juego.
- Partida individual. No está probado en multijugador ni en servidores dedicados.

## Instalación

1. Instala UE4SS en `Palworld\Pal\Binaries\Win64`.
2. Descarga la última versión desde [Releases](../../releases).
3. Copia la carpeta `PalCintaAuto` en:
   ```
   Palworld\Pal\Binaries\Win64\ue4ss\Mods\
   ```
   Si tu UE4SS no tiene carpeta `ue4ss`, cópiala en `Win64\Mods\`.
4. Comprueba que existe `...\Mods\PalCintaAuto\Scripts\main.lua` y `...\Mods\PalCintaAuto\enabled.txt`.
5. Arranca el juego. En el log de UE4SS (`ue4ss\UE4SS.log`) debe aparecer `[PalCintaAuto] v1.0.1 cargado`.

> ⚠️ **El despiece es permanente.** Haz una copia de tu partida (`%LOCALAPPDATA%\Pal\Saved\SaveGames`) antes de usarlo por primera vez. Si quieres comprobar primero que detecta bien tus Pals, pon `modo_prueba = true`: así solo avisa de lo que haría.

## Problemas conocidos

- **No veo la animación ni los objetos:** revisa que no tengas otra cinta más cerca o dentro del radio de `distancia_max_m` en otra base. Pulsa `Fin` y mira en el log a qué distancia está cada cinta.
- **Los Pals no entran:** pulsa `F6`. Si no hay huecos libres, esperan en la cola. Si la cinta libre más cercana está demasiado lejos, el mod te avisa en el chat.

## Detalles técnicos

- Detecta las eclosiones enganchándose a `ObtainHatchedCharacter_ServerInternal` y comparando el Palbox y el equipo antes y después.
- Mete los Pals con `PalMapObjectCharacterContainerModule:TryMoveCharacterToContainerFrom`, la misma función que usa el menú de la cinta.
- Comprueba que cada Pal ha entrado de verdad en la cinta (`PalMapObjectConvertCharacterToItemModel`) antes de darlo por enviado.
