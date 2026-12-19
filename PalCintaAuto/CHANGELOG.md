# Changelog

## v1.0.1 — 2026-12-19

- La tecla de diagnóstico pasa de `Insert` a `Fin`: `Insert` ya la usa BPModLoaderMod, incluido con UE4SS.

## v1.0.0 — 2026-12-19

Primera versión pública.

- Cola de despiece: los Pals se meten en la cinta automáticamente cuando se libera un hueco.
- Modo **manual** (`F5` para elegir qué Pals despiezar) y modo **auto** (todos), alternables con `F9`.
- Usa la **cinta más cercana** al jugador, con un límite de distancia configurable (`distancia_max_m`), para no enviar Pals a cintas de otras bases.
- Mete los Pals con la misma función que el menú de la cinta (`TryMoveCharacterToContainerFrom`), así que la animación y los objetos se ven igual que a mano.
- Verifica que cada Pal está dentro de la cinta antes de darlo por enviado.
- Protecciones: favoritos, lucky, alfas (opcional) y pasivas configurables.
- `F7` deshacer, `F6` estado, `Insert` diagnóstico en el log (cambiada a `Fin` en v1.0.1).
- Modo prueba opcional que solo avisa sin mover nada.
