local framework = 'standalone'
local QBCore, ESX = nil, nil

local needs = { hunger = 100, thirst = 100, stress = 0 }
local hudVisible = true
local seatbelt = false
local externalSeatbelt = false
local lastPayload = ''

local function clamp(v, min, max)
    if v < min then return min end
    if v > max then return max end
    return v
end

---------------------------------------------------------------------
-- Framework
---------------------------------------------------------------------
local function detectFramework()
    if Config.Framework ~= 'auto' then return Config.Framework end
    if GetResourceState('qbx_core') == 'started' then return 'qbx' end
    if GetResourceState('qb-core') == 'started' then return 'qb' end
    if GetResourceState('es_extended') == 'started' then return 'esx' end
    return 'standalone'
end

local function applyMetadata(pd)
    if not pd or not pd.metadata then return end
    local m = pd.metadata
    if m.hunger then needs.hunger = m.hunger end
    if m.thirst then needs.thirst = m.thirst end
    if m.stress then needs.stress = m.stress end
end

local function loadPlayerData()
    if framework == 'qb' and QBCore then
        applyMetadata(QBCore.Functions.GetPlayerData())
    elseif framework == 'qbx' then
        local ok, pd = pcall(function() return exports.qbx_core:GetPlayerData() end)
        if ok then applyMetadata(pd) end
    end
end

-- QBCore / Qbox
RegisterNetEvent('QBCore:Player:SetPlayerData', function(pd) applyMetadata(pd) end)
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function() Wait(500) loadPlayerData() end)
RegisterNetEvent('hud:client:UpdateNeeds', function(hunger, thirst)
    needs.hunger = hunger or needs.hunger
    needs.thirst = thirst or needs.thirst
end)
RegisterNetEvent('hud:client:UpdateStress', function(stress)
    needs.stress = stress or needs.stress
end)

-- ESX (esx_status)
AddEventHandler('esx_status:onTick', function(data)
    for _, s in pairs(data) do
        if s.name == 'hunger' then needs.hunger = s.percent
        elseif s.name == 'thirst' then needs.thirst = s.percent
        elseif s.name == 'stress' then needs.stress = s.percent end
    end
end)

---------------------------------------------------------------------
-- Emniyet kemeri
---------------------------------------------------------------------
local noBeltClasses = { [8] = true, [13] = true, [14] = true } -- motor, bisiklet, tekne

local function vehicleHasBelt(veh)
    return veh ~= 0 and not noBeltClasses[GetVehicleClass(veh)]
end

local function setSeatbelt(state)
    seatbelt = state
    if not externalSeatbelt then
        -- 32 = ped camdan firlayabilir mi
        SetPedConfigFlag(PlayerPedId(), 32, not state)
    end
end

-- qb-smallresources kemeri bu event'i tetikler
RegisterNetEvent('seatbelt:client:ToggleSeatbelt', function()
    seatbelt = not seatbelt
end)

RegisterCommand('kemer', function()
    if externalSeatbelt or not Config.Seatbelt.enabled then return end
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if vehicleHasBelt(veh) then setSeatbelt(not seatbelt) end
end, false)

---------------------------------------------------------------------
-- Yardimcilar
---------------------------------------------------------------------
local function getFuel(veh)
    local state = Entity(veh).state
    if state and state.fuel then return state.fuel end -- ox_fuel
    for _, res in ipairs({ 'LegacyFuel', 'cdn-fuel', 'ps-fuel', 'lj-fuel' }) do
        if GetResourceState(res) == 'started' then
            local ok, fuel = pcall(function() return exports[res]:GetFuel(veh) end)
            if ok and fuel then return fuel end
        end
    end
    return GetVehicleFuelLevel(veh)
end

local directions = { 'K', 'KD', 'D', 'GD', 'G', 'GB', 'B', 'KB' }

local function getHeading()
    local camZ = GetGameplayCamRot(0).z
    return (360 - ((camZ + 360) % 360)) % 360
end

local function getLocation(ped)
    local c = GetEntityCoords(ped)
    local s1, s2 = GetStreetNameAtCoord(c.x, c.y, c.z)
    local street = GetStreetNameFromHashKey(s1)
    local cross = s2 ~= 0 and GetStreetNameFromHashKey(s2) or ''
    local zone = GetLabelText(GetNameOfZone(c.x, c.y, c.z))
    if cross ~= '' then street = street .. ' / ' .. cross end
    return street, zone
end

local function getVoice()
    local prox = LocalPlayer.state.proximity
    local talking = NetworkIsPlayerTalking(PlayerId())
    if prox and prox.index then
        return clamp(math.floor(prox.index / 3 * 100), 0, 100), talking, prox.mode
    end
    return 66, talking, nil
end

---------------------------------------------------------------------
-- Ana dongu
---------------------------------------------------------------------
CreateThread(function()
    framework = detectFramework()
    if framework == 'qb' then
        QBCore = exports['qb-core']:GetCoreObject()
    elseif framework == 'esx' then
        ESX = exports['es_extended']:getSharedObject()
    end

    externalSeatbelt = GetResourceState('qb-smallresources') == 'started'
    if not externalSeatbelt and Config.Seatbelt.enabled then
        RegisterKeyMapping('kemer', 'Emniyet kemeri tak / cikar', 'keyboard', Config.Seatbelt.key)
    end

    loadPlayerData()

    SendNUIMessage({ action = 'config', data = {
        show = Config.Show,
        unit = Config.SpeedUnit,
        low = Config.LowThreshold,
        hideArmor = Config.HideArmorWhenEmpty,
        hideStress = Config.HideStressWhenZero,
        framework = framework,
    } })

    local wasInVeh = false

    while true do
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        local inVeh = veh ~= 0

        if not inVeh and wasInVeh then setSeatbelt(false) end
        wasInVeh = inVeh

        DisplayRadar(inVeh or not Config.MinimapOnlyInVehicle)

        -- Qbox statebag'leri
        if framework == 'qbx' then
            local st = LocalPlayer.state
            if st.hunger then needs.hunger = st.hunger end
            if st.thirst then needs.thirst = st.thirst end
            if st.stress then needs.stress = st.stress end
        end

        local maxHp = GetEntityMaxHealth(ped) - 100
        if maxHp <= 0 then maxHp = 100 end
        local hp = IsEntityDead(ped) and 0 or clamp(math.floor((GetEntityHealth(ped) - 100) / maxHp * 100), 0, 100)

        local underwater = IsPedSwimmingUnderWater(ped)
        local oxygen = clamp(math.floor(GetPlayerUnderwaterTimeRemaining(PlayerId()) / 10 * 100), 0, 100)

        local voice, talking, voiceMode = getVoice()
        local street, zone = getLocation(ped)

        local data = {
            visible = hudVisible and not IsPauseMenuActive(),
            health = hp,
            armor = GetPedArmour(ped),
            hunger = math.floor(needs.hunger),
            thirst = math.floor(needs.thirst),
            stress = math.floor(needs.stress),
            underwater = underwater,
            oxygen = oxygen,
            voice = voice,
            talking = talking,
            voiceMode = voiceMode,
            heading = math.floor(getHeading()),
            street = street,
            zone = zone,
            inVehicle = inVeh,
        }

        if inVeh then
            local mult = Config.SpeedUnit == 'mph' and 2.236936 or 3.6
            local gear = GetVehicleCurrentGear(veh)
            data.speed = math.floor(GetEntitySpeed(veh) * mult)
            data.rpm = math.floor(GetVehicleCurrentRpm(veh) * 100)
            data.gear = gear == 0 and 'R' or tostring(gear)
            data.fuel = clamp(math.floor(getFuel(veh)), 0, 100)
            data.seatbelt = seatbelt
            data.hasBelt = vehicleHasBelt(veh)
            data.engineOn = GetIsVehicleEngineRunning(veh)
        end

        local payload = json.encode(data)
        if payload ~= lastPayload then
            lastPayload = payload
            SendNUIMessage({ action = 'update', data = data })
        end

        Wait(inVeh and 100 or 150)
    end
end)

-- Her frame: varsayilan HUD parcalarini gizle, kemerliyken inmeyi engelle
CreateThread(function()
    local minimap
    if Config.HideDefaultHealthBars then
        minimap = RequestScaleformMovie('minimap')
        while not HasScaleformMovieLoaded(minimap) do Wait(0) end
        SetRadarBigmapEnabled(true, false)
        Wait(0)
        SetRadarBigmapEnabled(false, false)
    end

    while true do
        HideHudComponentThisFrame(6)  -- arac adi
        HideHudComponentThisFrame(7)  -- bolge adi
        HideHudComponentThisFrame(8)  -- arac sinifi
        HideHudComponentThisFrame(9)  -- sokak adi

        if minimap then
            BeginScaleformMovieMethod(minimap, 'SETUP_HEALTH_ARMOUR')
            ScaleformMovieMethodAddParamInt(3)
            EndScaleformMovieMethod()
        end

        if seatbelt and Config.Seatbelt.blockExit and not externalSeatbelt then
            DisableControlAction(0, 75, true)
        end

        Wait(0)
    end
end)

---------------------------------------------------------------------
-- Komut ve export'lar
---------------------------------------------------------------------
RegisterCommand('hud', function()
    hudVisible = not hudVisible
end, false)

exports('SetHudVisible', function(state) hudVisible = state end)
exports('IsSeatbeltOn', function() return seatbelt end)
