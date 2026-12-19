-- ============================================================
--  PalCamaraLibre · Configuración
--  Después de cambiar algo, reinicia el juego.
-- ============================================================
return {
    -- Teclas (nombres de UE4SS: F8, F4, PAGE_UP, PAGE_DOWN, HOME...). Antes de cambiar una,
    -- mira TECLAS.md para no pisar otra de Palworld Técnico o de UE4SS.
    tecla_camara      = "F8",         -- activa/desactiva la cámara libre (oculta el HUD al entrar)
    tecla_hud         = "F4",         -- muestra/oculta el HUD por separado
    tecla_mas_rapido  = "PAGE_UP",    -- sube la velocidad de la cámara
    tecla_mas_lento   = "PAGE_DOWN",  -- baja la velocidad de la cámara
    tecla_reset_vel   = "HOME",       -- vuelve a la velocidad inicial

    -- Ocultar el HUD automáticamente al entrar en la cámara libre
    -- y volver a mostrarlo al salir.
    ocultar_hud_al_entrar = true,

    -- Cómo ocultar el HUD:
    --   "capas":   usa el sistema de capas de interfaz del juego (recomendado)
    --   "widgets": oculta a la fuerza todo lo que hay en pantalla
    --   "ambos":   las dos cosas
    metodo_hud = "capas",

    -- Velocidad inicial de la cámara, en metros por segundo.
    velocidad_inicial = 5,

    -- Cuánto cambia la velocidad en cada pulsación (1.25 = un 25% más o menos).
    paso_velocidad = 1.25,

    -- Límites de velocidad (m/s).
    velocidad_min = 0.2,
    velocidad_max = 200,

    -- Suavizado del movimiento para tomas cinematográficas.
    -- Segundos que tarda la cámara en alcanzar la velocidad y en frenar.
    -- 0 = arranca y frena en seco. 1-2 = movimiento suave, tipo dron.
    segundos_aceleracion = 1.0,
    segundos_frenado = 1.0,

    -- Avisar de la velocidad en el chat del juego (solo se ve con el HUD visible).
    avisos_en_juego = true,
}
