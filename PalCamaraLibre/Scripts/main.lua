-- ============================================================
--  PalCamaraLibre v1.0.0  ·  parte de "Palworld Técnico"
--  Cámara libre con velocidad ajustable y HUD oculto, para
--  grabar cinemáticas. Usa la cámara de depuración del motor y el
--  sistema de capas de HUD del juego.
--
--  Licencia MIT. Requiere UE4SS y CheatManagerEnablerMod
--  (viene incluido con UE4SS).
-- ============================================================

local MOD = "[PalCamaraLibre]"

local ok_cfg, cfg = pcall(require, "config")
if not ok_cfg or type(cfg) ~= "table" then cfg = {} end
local function def(k, v) if cfg[k] == nil then cfg[k] = v end end
def("tecla_camara", "F8")
def("tecla_hud", "F4")
def("tecla_mas_rapido", "PAGE_UP")
def("tecla_mas_lento", "PAGE_DOWN")
def("tecla_reset_vel", "HOME")
def("ocultar_hud_al_entrar", true)
def("velocidad_inicial", 5)
def("paso_velocidad", 1.25)
def("velocidad_min", 0.2)
def("velocidad_max", 200)
def("segundos_aceleracion", 1.0)
def("segundos_frenado", 1.0)
def("avisos_en_juego", true)
def("metodo_hud", "capas") -- "capas", "widgets" o "ambos"

-- ------------------------------------------------------------
-- Utilidades
-- ------------------------------------------------------------
local function log(msg) print(MOD .. " " .. tostring(msg) .. "\n") end

local function valid(o)
    if o == nil then return false end
    local ok, r = pcall(function() return o:IsValid() end)
    return ok and r == true
end

local function getPC()
    local pc = FindFirstOf("PalPlayerController")
    if valid(pc) then return pc end
    return nil
end

local palUtility = nil
local function aviso(msg)
    log(msg)
    if not cfg.avisos_en_juego then return end
    pcall(function()
        if not valid(palUtility) then palUtility = StaticFindObject("/Script/Pal.Default__PalUtility") end
        palUtility:SendSystemAnnounce(getPC(), "[Cámara] " .. msg)
    end)
end

local function getCheat(pc)
    local ok, cm = pcall(function() return pc.CheatManager end)
    if ok and valid(cm) then return cm end
    return nil
end

local function getSpectateComp(pc)
    local ok, c = pcall(function() return pc.SpectateComponent end)
    if ok and valid(c) then return c end
    ok, c = pcall(function() return pc:GetPalSpectateComponent() end)
    if ok and valid(c) then return c end
    return nil
end

local function getSpectatorPawn(pc)
    local comp = getSpectateComp(pc)
    if comp then
        local ok, p = pcall(function() return comp.SpectatorPawn end)
        if ok and valid(p) then return p end
    end
    for _, clase in ipairs({ "PalSpectatorPawn", "SpectatorPawn" }) do
        local p = FindFirstOf(clase)
        if valid(p) then return p end
    end
    return nil
end

-- ------------------------------------------------------------
-- Estado
-- ------------------------------------------------------------
local hudOculto = false
local metodoCamara = nil  -- nil = cámara desactivada
local velocidad = cfg.velocidad_inicial -- m/s

-- ------------------------------------------------------------
-- HUD
-- ------------------------------------------------------------
local RAZON_HUD = "PalCamaraLibre"
local widgetsOcultados = {}  -- widgets que ocultamos nosotros (para restaurarlos)

local function capasHUD()
    local capas = {}
    local def = StaticFindObject("/Script/Pal.Default__PalDefine")
    if not valid(def) then return capas end
    for _, f in ipairs({ "UILayerTag_Game", "UILayerTag_GameMenu", "UILayerTag_GameMenu2", "UILayerTag_GameMenu3",
                         "UILayerTag_GameMenu4", "UILayerTag_GameMenu5", "UILayerTag_GameMenu6", "UILayerTag_GameMenu7" }) do
        local ok, tag = pcall(function() return def[f](def) end)
        if ok and tag then table.insert(capas, { nombre = f, tag = tag }) end
    end
    return capas
end

-- Vía 1: el sistema de capas de HUD del juego
local function hudPorCapas(ocultar)
    local pc = getPC()
    local ok, svc = pcall(function()
        if not valid(palUtility) then palUtility = StaticFindObject("/Script/Pal.Default__PalUtility") end
        return palUtility:GetHUDService(pc)
    end)
    if not ok or not valid(svc) then log("No encuentro el HUDService") return false end
    local n = 0
    for _, c in ipairs(capasHUD()) do
        local okc, err = pcall(function() svc:SetHUDLayerHideFlag(c.tag, FName(RAZON_HUD), ocultar) end)
        if okc then n = n + 1 else log("SetHUDLayerHideFlag " .. c.nombre .. " falló: " .. tostring(err)) end
    end
    log(string.format("Capas de HUD %s: %d", ocultar and "ocultas" or "visibles", n))
    return n > 0
end

-- Vía 2 (respaldo): ocultar todos los widgets que hay en pantalla
local function hudPorWidgets(ocultar)
    if ocultar then
        widgetsOcultados = {}
        for _, w in ipairs(FindAllOf("UserWidget") or {}) do
            pcall(function()
                if valid(w) and w:IsInViewport() and w:IsVisible() then
                    table.insert(widgetsOcultados, { w = w, vis = w:GetVisibility() })
                    w:SetVisibility(2) -- Hidden
                end
            end)
        end
        log("Widgets ocultados: " .. #widgetsOcultados)
    else
        for _, e in ipairs(widgetsOcultados) do
            pcall(function() if valid(e.w) then e.w:SetVisibility(e.vis) end end)
        end
        log("Widgets restaurados: " .. #widgetsOcultados)
        widgetsOcultados = {}
    end
end

local function ponerHUD(ocultar, forzar)
    if hudOculto == ocultar and not forzar then return end
    if cfg.metodo_hud ~= "widgets" then hudPorCapas(ocultar) end
    if cfg.metodo_hud ~= "capas" then hudPorWidgets(ocultar) end
    hudOculto = ocultar
end

-- ------------------------------------------------------------
-- Velocidad
-- ------------------------------------------------------------
local function aplicarVelocidad()
    local pc = getPC()
    if not pc then return false end
    local pawn = getSpectatorPawn(pc)
    if not pawn then return false end
    local ok, err = pcall(function()
        local mv = pawn.MovementComponent
        local cms = velocidad * 100
        mv.MaxSpeed = cms
        mv.Acceleration = cfg.segundos_aceleracion > 0 and (cms / cfg.segundos_aceleracion) or 1e7
        mv.Deceleration = cfg.segundos_frenado > 0 and (cms / cfg.segundos_frenado) or 1e7
    end)
    if not ok then log("No pude ajustar la velocidad: " .. tostring(err)) return false end
    -- Quitar el límite de distancia del espectador (solo afecta a la cámara)
    pcall(function() pawn.MaxDistanceFromLimitedLocation = 1e9 end)
    return true
end

local function cambiarVelocidad(factor)
    if not metodoCamara then return end
    if factor then
        velocidad = math.max(cfg.velocidad_min, math.min(cfg.velocidad_max, velocidad * factor))
    else
        velocidad = cfg.velocidad_inicial
    end
    if aplicarVelocidad() then
        aviso(string.format("Velocidad: %.2f m/s", velocidad))
    end
end

-- ------------------------------------------------------------
-- Cámara libre
-- ------------------------------------------------------------
local function camaraDepuracion()
    local dcc = FindFirstOf("DebugCameraController")
    if valid(dcc) then return dcc end
    return nil
end

-- La cámara de depuración no se destruye al salir: está activa solo si controla al jugador local
local function depuracionActiva()
    local dcc = camaraDepuracion()
    if not dcc then return false end
    local ok, activa = pcall(function() return valid(dcc.Player) end)
    return ok and activa
end

local function espectadorActivo(pc)
    local ok, r = pcall(function() return pc:IsSpectating() end)
    return ok and r == true
end

local function camaraActiva()
    local pc = getPC()
    return depuracionActiva() or (pc ~= nil and espectadorActivo(pc))
end

local function ejecutarComando(cmd, pc)
    return pcall(function()
        local ksl = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
        ksl:ExecuteConsoleCommand(pc, cmd, pc)
    end)
end

local function prepararCamaraDepuracion()
    local dcc = camaraDepuracion()
    if not dcc then return end
    pcall(function() dcc.bShowSelectedInfo = false end)
    pcall(function() if valid(dcc.MyHUD) then dcc.MyHUD.bShowHUD = false end end)
end

local function entrarCamara()
    local pc = getPC()
    if not pc then return end
    local cm = getCheat(pc)
    metodoCamara = nil

    -- Vía 1: cámara de depuración del motor
    if cm then pcall(function() cm:ToggleDebugCamera() end) end
    if depuracionActiva() then metodoCamara = "depuracion" end

    -- Vía 2: la misma cámara por comando de consola
    if not metodoCamara then
        ejecutarComando("ToggleDebugCamera", pc)
        if depuracionActiva() then metodoCamara = "depuracion" end
    end

    -- Vía 3: modo espectador del juego
    if not metodoCamara then
        if cm then pcall(function() cm:BeginSpectate(true) end) end
        local comp = getSpectateComp(pc)
        if comp then pcall(function() comp:BeginSpectate(true) end) end
        pcall(function() pc:SpectateFreely() end)
        if espectadorActivo(pc) then metodoCamara = "espectador" end
    end

    if not metodoCamara then
        aviso("No he podido activar la cámara libre (mira el log de UE4SS)")
        return
    end

    log("Cámara libre activada (" .. metodoCamara .. ")")
    if cfg.ocultar_hud_al_entrar then ponerHUD(true) end
    ExecuteWithDelay(300, function()
        ExecuteInGameThread(function()
            prepararCamaraDepuracion()
            if aplicarVelocidad() then
                log(string.format("Velocidad: %.2f m/s", velocidad))
            end
        end)
    end)
end

local function salirCamara()
    local pc = getPC()

    -- Cada intento solo se hace si la cámara sigue activa, para no volver a encenderla
    local intentos = {
        function() local dcc = camaraDepuracion(); dcc.CheatManager:ToggleDebugCamera() end,
        function() ejecutarComando("ToggleDebugCamera", camaraDepuracion()) end,
        function() getCheat(pc):ToggleDebugCamera() end,
        function() local dcc = camaraDepuracion(); dcc.Player:SwitchController(dcc.OriginalControllerRef) end,
    }
    if depuracionActiva() then
        for i, f in ipairs(intentos) do
            if not depuracionActiva() then break end
            local ok, err = pcall(f)
            log(string.format("Salir, intento %d: %s", i, ok and "ok" or tostring(err)))
        end
    end
    if pc and espectadorActivo(pc) then
        local comp = getSpectateComp(pc)
        if comp then pcall(function() comp:EndSpectate() end) end
        if espectadorActivo(pc) then pcall(function() pc:EndSpectate() end) end
    end

    local sigue = camaraActiva()
    metodoCamara = nil
    -- El HUD se restaura siempre al salir, pase lo que pase
    ponerHUD(false, true)
    if sigue then
        aviso("No he podido desactivar la cámara. Abre la consola (F10) y escribe: ToggleDebugCamera")
    else
        log("Cámara libre desactivada")
    end
end

local function alternarCamara()
    -- Se decide por el estado real del juego, no por lo que recuerda el mod
    if camaraActiva() then salirCamara() else entrarCamara() end
end

-- Algunos sistemas del juego pueden restablecer la velocidad: la volvemos a imponer.
LoopAsync(1000, function()
    ExecuteInGameThread(function()
        if metodoCamara then pcall(aplicarVelocidad) end
    end)
    return false
end)

-- ------------------------------------------------------------
-- Teclas
-- ------------------------------------------------------------
local function bindKey(nombre, fn)
    local k = Key[nombre]
    if not k then log("Tecla desconocida en config: " .. tostring(nombre)) return end
    RegisterKeyBind(k, function()
        ExecuteInGameThread(function()
            local ok, err = pcall(fn)
            if not ok then log("Error: " .. tostring(err)) end
        end)
    end)
end
bindKey(cfg.tecla_camara, alternarCamara)
bindKey(cfg.tecla_hud, function() ponerHUD(not hudOculto) end)
bindKey(cfg.tecla_mas_rapido, function() cambiarVelocidad(cfg.paso_velocidad) end)
bindKey(cfg.tecla_mas_lento, function() cambiarVelocidad(1 / cfg.paso_velocidad) end)
bindKey(cfg.tecla_reset_vel, function() cambiarVelocidad(nil) end)

log(string.format("v1.0.0 cargado. %s cámara · %s HUD · %s/%s velocidad · %s reset",
    cfg.tecla_camara, cfg.tecla_hud, cfg.tecla_mas_rapido, cfg.tecla_mas_lento, cfg.tecla_reset_vel))
