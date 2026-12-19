-- ============================================================
--  PalCintaAuto · Configuración
--  Después de cambiar algo, reinicia el juego.
-- ============================================================
return {
    -- MODO al arrancar el juego: "manual" o "auto" (se cambia en partida con tecla_modo)
    --   manual: no se envía nada solo. Pulsas tecla_enviar en los Pals que quieras despiezar.
    --   auto:   todo lo que eclosiona va a la cola, salvo los protegidos.
    modo_inicial = "manual",

    -- MODO PRUEBA: con true el mod NO mueve ningún Pal, solo avisa de lo que haría.
    -- Útil la primera vez para comprobar que detecta bien tus Pals.
    modo_prueba = false,

    -- Teclas (nombres de UE4SS: F5, F6, END, NUM_ONE...). Antes de cambiar una,
    -- mira TECLAS.md para no pisar otra de Palworld Técnico o de UE4SS.
    tecla_enviar      = "F5",   -- envía a la cola el último Pal eclosionado (repite para los anteriores)
    tecla_estado      = "F6",   -- muestra el modo, la cola y los huecos libres
    tecla_deshacer    = "F7",   -- saca de la cola el último Pal añadido (si aún no ha entrado)
    tecla_modo        = "F9",   -- cambia entre manual y auto
    tecla_diagnostico = "END",  -- (Fin) escribe en el log de UE4SS el estado de cintas y cola

    -- Segundos tras la eclosión durante los que tecla_enviar puede enviar ese Pal.
    ventana_segundos = 180,

    -- Solo usa cintas a menos de esta distancia (metros) de ti. Así los Pals van a la
    -- cinta de la base en la que estás y no a la de otra base. 0 = sin límite.
    distancia_max_m = 100,

    -- Cada cuántos milisegundos intenta meter el siguiente Pal de la cola.
    intervalo_cola_ms = 2000,

    -- PROTECCIONES: estos Pals NUNCA entran en la cinta, ni con tecla_enviar ni en auto.
    proteger_favoritos = true,  -- marcados como favorito en el Palbox
    proteger_lucky     = true,  -- Pals brillantes (lucky)
    proteger_alfas     = true,  -- alfas / jefes

    -- Si el Pal tiene alguna de estas pasivas, se protege. Usa los IDs internos:
    -- el log de UE4SS muestra las pasivas de cada Pal que eclosiona.
    proteger_pasivas = {
        -- "Legend",
        -- "CraftSpeed_up3",
    },

    -- Mostrar avisos en el chat del juego (además del log de UE4SS).
    avisos_en_juego = true,
}
