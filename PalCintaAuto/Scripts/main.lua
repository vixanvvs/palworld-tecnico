-- ============================================================
--  PalCintaAuto v1.0.0  ·  parte de "Palworld Técnico"
--  Cola automática para la Cinta de despiece Pal.
--
--  Envía Pals recién eclosionados a una cola que alimenta la
--  cinta de despiece más cercana en cuanto se libera un hueco.
--  No cambia velocidades, huecos, probabilidades ni drops:
--  solo te ahorra entrar al menú de la cinta.
--
--  Licencia MIT. Requiere UE4SS.
-- ============================================================

local MOD = "[PalCintaAuto]"

-- ------------------------------------------------------------
-- Configuración
-- ------------------------------------------------------------
local ok_cfg, cfg = pcall(require, "config")
if not ok_cfg or type(cfg) ~= "table" then
    print(MOD .. " No se pudo cargar config.lua, uso valores por defecto\n")
    cfg = {}
end
local function def(k, v) if cfg[k] == nil then cfg[k] = v end end
def("modo_prueba", false)
def("modo_inicial", "manual")
def("tecla_enviar", "F5")
def("tecla_estado", "F6")
def("tecla_deshacer", "F7")
def("tecla_modo", "F9")
def("tecla_diagnostico", "INS")
def("ventana_segundos", 180)
def("distancia_max_m", 100)
def("intervalo_cola_ms", 2000)
def("proteger_favoritos", true)
def("proteger_lucky", true)
def("proteger_alfas", true)
def("proteger_pasivas", {})
def("avisos_en_juego", true)

local modoAuto = string.lower(tostring(cfg.modo_inicial)) == "auto"

local pasivasProtegidas = {}
for _, p in ipairs(cfg.proteger_pasivas) do pasivasProtegidas[string.lower(p)] = true end

local CLASE_CINTA = "PalMapObjectConvertCharacterToItemModel"

-- ------------------------------------------------------------
-- Utilidades
-- ------------------------------------------------------------
local function log(msg) print(MOD .. " " .. tostring(msg) .. "\n") end

local function valid(o)
    if o == nil then return false end
    local ok, r = pcall(function() return o:IsValid() end)
    return ok and r == true
end

local function guidStr(g)
    if g == nil then return nil end
    local ok, s = pcall(function()
        return string.format("%08X%08X%08X%08X",
            g.A & 0xFFFFFFFF, g.B & 0xFFFFFFFF, g.C & 0xFFFFFFFF, g.D & 0xFFFFFFFF)
    end)
    return ok and s or nil
end

local function ahora() return os.time() end

local palUtility = nil
local function getUtility()
    if not valid(palUtility) then
        palUtility = StaticFindObject("/Script/Pal.Default__PalUtility")
    end
    return palUtility
end

local function getPC()
    local pc = FindFirstOf("PalPlayerController")
    if valid(pc) then return pc end
    return nil
end

local function aviso(msg)
    log(msg)
    if not cfg.avisos_en_juego then return end
    local pc, u = getPC(), getUtility()
    if pc and valid(u) then
        pcall(function() u:SendSystemAnnounce(pc, "[Cinta] " .. msg) end)
    end
end

local function distanciaM(ax, ay, az, bx, by, bz)
    return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2 + (az - bz) ^ 2) / 100
end

-- ------------------------------------------------------------
-- Pals del jugador (Palbox + equipo)
-- ------------------------------------------------------------
local function getContainers()
    local pc = getPC()
    if not pc then return {} end
    local res = {}
    local ps = pc.PlayerState
    if not valid(ps) then return res end

    pcall(function()
        local storage = ps.PalStorage
        if valid(storage) and valid(storage.TargetContainer) then
            table.insert(res, storage.TargetContainer)
        end
    end)

    pcall(function()
        local otomo = ps.OtomoData
        local u = getUtility()
        if valid(otomo) and valid(u) then
            local mgr = u:GetCharacterContainerManager(pc)
            if valid(mgr) then
                local c = mgr:GetContainer(otomo.OtomoCharacterContainerId)
                if valid(c) then table.insert(res, c) end
            end
        end
    end)
    return res
end

-- id -> slot de todos los Pals del jugador
local function snapshotPals()
    local map = {}
    for _, container in ipairs(getContainers()) do
        pcall(function()
            container.SlotArray:ForEach(function(_, elem)
                local slot = elem:get()
                if valid(slot) and valid(slot.Handle) then
                    local id = guidStr(slot.Handle.ID.InstanceId)
                    if id then map[id] = slot end
                end
            end)
        end)
    end
    return map
end

local function infoPal(slot)
    local info = { nombre = "?", especie = "?", pasivas = {}, favorito = false, lucky = false, alfa = false }
    pcall(function()
        local p = slot.Handle:TryGetIndividualParameter()
        if not valid(p) then return end
        info.especie = p:GetCharacterID():ToString()
        info.nombre = info.especie
        pcall(function()
            local nick = p.SaveParameter.NickName:ToString()
            if nick ~= nil and nick ~= "" then info.nombre = nick end
        end)
        pcall(function() info.favorito = p:IsFavoritePal() end)
        pcall(function() info.lucky = p:IsRarePal() end)
        info.alfa = string.sub(string.upper(info.especie), 1, 5) == "BOSS_"
        pcall(function()
            p.SaveParameter.PassiveSkillList:ForEach(function(_, e)
                table.insert(info.pasivas, e:get():ToString())
            end)
        end)
    end)
    return info
end

local function motivoProteccion(info)
    if cfg.proteger_favoritos and info.favorito then return "es favorito" end
    if cfg.proteger_lucky and info.lucky then return "es lucky" end
    if cfg.proteger_alfas and info.alfa then return "es alfa" end
    for _, ps in ipairs(info.pasivas) do
        if pasivasProtegidas[string.lower(ps)] then return "tiene la pasiva " .. ps end
    end
    return nil
end

-- ------------------------------------------------------------
-- Cintas de despiece
-- ------------------------------------------------------------
local function posModelo(model)
    local ok, x, y, z = pcall(function()
        local t = model:GetTransform()
        return t.Translation.X, t.Translation.Y, t.Translation.Z
    end)
    if ok and x then return x, y, z end
    return nil
end

local function posJugador()
    local ok, x, y, z = pcall(function()
        local l = getPC().Pawn:K2_GetActorLocation()
        return l.X, l.Y, l.Z
    end)
    if ok and x then return x, y, z end
    return nil
end

local function contenedorCinta(model)
    local ok, m, c = pcall(function()
        local m = model:GetCharacterContainerModule()
        return m, m:GetContainer()
    end)
    if ok and valid(m) and valid(c) then return m, c end
    return nil
end

-- Cinta con hueco libre más cercana al jugador.
-- Devuelve: módulo, distancia en m (o nil si no se pudo calcular)
-- Si no hay ninguna dentro de distancia_max_m devuelve nil, distancia de la más cercana
local function buscarHuecoEnCinta()
    local px, py, pz = posJugador()
    local mejorModulo, mejorDist = nil, math.huge
    for _, model in ipairs(FindAllOf(CLASE_CINTA) or {}) do
        if valid(model) then
            local m, c = contenedorCinta(model)
            if m then
                local okSlot, slot = pcall(function() return c:FindEmptySlot() end)
                if okSlot and valid(slot) then
                    local d = math.huge
                    local cx, cy, cz = posModelo(model)
                    if px and cx then d = distanciaM(cx, cy, cz, px, py, pz) end
                    if d < mejorDist or not mejorModulo then
                        mejorModulo, mejorDist = m, d
                    end
                end
            end
        end
    end
    if not mejorModulo then return nil end
    if mejorDist == math.huge then return mejorModulo, nil end
    if cfg.distancia_max_m > 0 and mejorDist > cfg.distancia_max_m then
        return nil, mejorDist
    end
    return mejorModulo, mejorDist
end

-- id -> true de los Pals que hay ahora mismo dentro de alguna cinta
local function idsEnCintas()
    local res = {}
    for _, model in ipairs(FindAllOf(CLASE_CINTA) or {}) do
        local _, c = contenedorCinta(model)
        if c then
            pcall(function()
                c.SlotArray:ForEach(function(_, e)
                    local s = e:get()
                    if valid(s) and valid(s.Handle) then
                        local id = guidStr(s.Handle.ID.InstanceId)
                        if id then res[id] = true end
                    end
                end)
            end)
        end
    end
    return res
end

-- Mismo camino que usa el menú de la cinta al meter un Pal a mano
local function moverACinta(slot, module)
    local ok, err = pcall(function() module:TryMoveCharacterToContainerFrom(slot) end)
    if not ok then log("No se pudo mover el Pal: " .. tostring(err)) end
    return ok
end

-- ------------------------------------------------------------
-- Estado
-- ------------------------------------------------------------
local conocidos = {}       -- id -> true (último snapshot del Palbox/equipo)
local eclosionados = {}    -- pila de {id, t, nombre} para F5 (modo manual)
local cola = {}            -- lista de {id, nombre, intentos, enviadoEn}
local enCola = {}          -- id -> true
local ultimoAvisoLejos = 0

local function encolar(id, nombre)
    table.insert(cola, { id = id, nombre = nombre, intentos = 0 })
    enCola[id] = true
end

local function sacarDeCola(i)
    local q = table.remove(cola, i)
    if q then enCola[q.id] = nil end
    return q
end

-- ------------------------------------------------------------
-- Detección de eclosiones
-- ------------------------------------------------------------
local function procesarEclosion(baseline)
    local actual = snapshotPals()
    local anadidos, protegidos, prueba = 0, 0, 0
    for id, slot in pairs(actual) do
        if not baseline[id] and not enCola[id] then
            local info = infoPal(slot)
            log(string.format("Eclosionado: %s (%s) | pasivas: %s",
                info.nombre, info.especie, table.concat(info.pasivas, ", ")))
            if modoAuto then
                local motivo = motivoProteccion(info)
                if motivo then
                    protegidos = protegidos + 1
                    log("  -> protegido (" .. motivo .. ")")
                elseif cfg.modo_prueba then
                    prueba = prueba + 1
                else
                    encolar(id, info.nombre)
                    anadidos = anadidos + 1
                end
            else
                table.insert(eclosionados, { id = id, t = ahora(), nombre = info.nombre })
            end
        end
    end
    if anadidos + protegidos + prueba > 0 then
        local partes = {}
        if prueba > 0 then table.insert(partes, "[PRUEBA] " .. prueba .. " irían a la cola") end
        if anadidos > 0 then table.insert(partes, anadidos .. " añadidos a la cola (" .. #cola .. " en total)") end
        if protegidos > 0 then table.insert(partes, protegidos .. " protegidos") end
        aviso("Auto: " .. table.concat(partes, ", "))
    end
    conocidos = {}
    for id in pairs(actual) do conocidos[id] = true end
end

local function onHatch()
    local baseline = {}
    for k, v in pairs(conocidos) do baseline[k] = v end
    -- margen para que el Pal aparezca en el Palbox/equipo
    ExecuteWithDelay(1000, function()
        ExecuteInGameThread(function()
            local ok, err = pcall(procesarEclosion, baseline)
            if not ok then log("Error procesando eclosión: " .. tostring(err)) end
        end)
    end)
end

local hooksOk = 0
for _, fn in ipairs({
    "/Script/Pal.PalMapObjectHatchingEggModel:ObtainHatchedCharacter_ServerInternal",
    "/Script/Pal.PalMapObjectHatchingEggModelBase:ObtainHatchedCharacter_ServerInternal",
}) do
    local ok = pcall(function() RegisterHook(fn, function() onHatch() end) end)
    if ok then hooksOk = hooksOk + 1 else log("No se pudo enganchar " .. fn) end
end
if hooksOk == 0 then log("AVISO: no se pudo enganchar ninguna incubadora. ¿Versión del juego incompatible?") end

-- ------------------------------------------------------------
-- Acciones de teclado
-- ------------------------------------------------------------
local function enviarUltimo()
    local limite = ahora() - cfg.ventana_segundos
    while #eclosionados > 0 do
        local e = table.remove(eclosionados)
        if e.t >= limite and not enCola[e.id] then
            local slot = snapshotPals()[e.id]
            if not slot then
                aviso(e.nombre .. " ya no está en tu Palbox/equipo")
            else
                local info = infoPal(slot)
                local motivo = motivoProteccion(info)
                if motivo then
                    aviso(info.nombre .. " está protegido (" .. motivo .. "), no se envía")
                elseif cfg.modo_prueba then
                    aviso("[PRUEBA] Enviaría " .. info.nombre .. " a la cola")
                else
                    encolar(e.id, info.nombre)
                    aviso(info.nombre .. " añadido a la cola (" .. #cola .. " en cola)")
                end
            end
            return
        end
    end
    aviso("No hay Pals recién eclosionados para enviar")
end

local function deshacer()
    for i = #cola, 1, -1 do
        if not cola[i].enviadoEn then
            local q = sacarDeCola(i)
            aviso(q.nombre .. " sacado de la cola")
            return
        end
    end
    aviso("No hay nada que deshacer")
end

local function estado()
    local cintas = FindAllOf(CLASE_CINTA) or {}
    local total, libres = 0, 0
    for _, model in ipairs(cintas) do
        local _, c = contenedorCinta(model)
        if c then
            pcall(function()
                c.SlotArray:ForEach(function(_, e)
                    total = total + 1
                    if e:get():IsEmpty() then libres = libres + 1 end
                end)
            end)
        end
    end
    aviso(string.format("Modo %s | Cola: %d | Cintas: %d | Huecos libres: %d/%d%s",
        modoAuto and "AUTO" or "MANUAL", #cola, #cintas, libres, total,
        cfg.modo_prueba and " | MODO PRUEBA" or ""))
end

local function cambiarModo()
    modoAuto = not modoAuto
    if modoAuto then
        aviso("Modo AUTO: todo lo que eclosione irá a la cinta (salvo los protegidos)")
    else
        aviso("Modo MANUAL: pulsa " .. cfg.tecla_enviar .. " en los Pals que quieras despiezar")
    end
end

local function diagnostico()
    log("========== DIAGNOSTICO ==========")
    log(string.format("Modo %s | cola %d | modo_prueba %s | distancia_max_m %s",
        modoAuto and "AUTO" or "MANUAL", #cola, tostring(cfg.modo_prueba), tostring(cfg.distancia_max_m)))
    local px, py, pz = posJugador()
    for i, model in ipairs(FindAllOf(CLASE_CINTA) or {}) do
        local _, c = contenedorCinta(model)
        local ocupados, total = 0, 0
        if c then
            pcall(function()
                c.SlotArray:ForEach(function(_, e)
                    total = total + 1
                    if not e:get():IsEmpty() then ocupados = ocupados + 1 end
                end)
            end)
        end
        local dist = "?"
        local cx, cy, cz = posModelo(model)
        if px and cx then dist = string.format("%.0f m", distanciaM(cx, cy, cz, px, py, pz)) end
        log(string.format("Cinta %d | a %s de ti | ocupados %d/%d", i, dist, ocupados, total))
    end
    for i, q in ipairs(cola) do
        log(string.format("Cola %d: %s (intentos %d)", i, q.nombre, q.intentos))
    end
    log("=================================")
    aviso("Diagnóstico guardado en el log de UE4SS")
end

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
bindKey(cfg.tecla_enviar, enviarUltimo)
bindKey(cfg.tecla_estado, estado)
bindKey(cfg.tecla_deshacer, deshacer)
bindKey(cfg.tecla_modo, cambiarModo)
bindKey(cfg.tecla_diagnostico, diagnostico)

-- ------------------------------------------------------------
-- Bucle principal: actualiza el snapshot y alimenta la cinta
-- ------------------------------------------------------------
local function tick()
    local pals = snapshotPals()
    local nuevos = {}
    for id in pairs(pals) do nuevos[id] = true end
    conocidos = nuevos

    if #cola == 0 then return end

    local i = 1
    while i <= #cola do
        local q = cola[i]
        local slot = pals[q.id]

        if not slot then
            -- El Pal ya no está en el Palbox/equipo
            if q.enviadoEn then
                if idsEnCintas()[q.id] then
                    aviso(q.nombre .. " está dentro de la cinta")
                else
                    aviso("OJO: " .. q.nombre .. " salió del Palbox pero no está en ninguna cinta")
                end
            else
                aviso(q.nombre .. " ya no está en tu Palbox, se quita de la cola")
            end
            sacarDeCola(i)

        elseif motivoProteccion(infoPal(slot)) then
            -- Seguridad: se comprueba otra vez justo antes de moverlo
            aviso(q.nombre .. " ahora está protegido, se quita de la cola")
            sacarDeCola(i)

        elseif q.enviadoEn and (ahora() - q.enviadoEn) < 5 then
            -- Esperando a que el juego confirme el movimiento
            i = i + 1

        else
            if q.intentos >= 3 then
                aviso("No consigo meter a " .. q.nombre .. " en la cinta, se quita de la cola")
                sacarDeCola(i)
                return
            end
            local module, dist = buscarHuecoEnCinta()
            if not module then
                if dist and ahora() - ultimoAvisoLejos > 30 then
                    ultimoAvisoLejos = ahora()
                    aviso(string.format("%d en cola: la cinta libre más cercana está a %.0f m (máx. %d m)",
                        #cola, dist, cfg.distancia_max_m))
                end
                return -- cintas llenas o lejos: esperamos
            end
            if moverACinta(slot, module) then
                if dist then log(string.format("%s enviado a una cinta a %.0f m", q.nombre, dist)) end
                q.enviadoEn = ahora()
                q.intentos = q.intentos + 1
            end
            return -- un Pal por ciclo, para no saturar
        end
    end
end

LoopAsync(cfg.intervalo_cola_ms, function()
    ExecuteInGameThread(function()
        local ok, err = pcall(tick)
        if not ok then log("Error en el bucle: " .. tostring(err)) end
    end)
    return false
end)

log(string.format("v1.0.0 cargado en modo %s. %s envía · %s estado · %s deshacer · %s modo · %s diagnóstico%s",
    modoAuto and "AUTO" or "MANUAL", cfg.tecla_enviar, cfg.tecla_estado, cfg.tecla_deshacer,
    cfg.tecla_modo, cfg.tecla_diagnostico, cfg.modo_prueba and " · MODO PRUEBA ACTIVO" or ""))
