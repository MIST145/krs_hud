local logger = require 'shared.logger'

local started = false

local function safeStartHUD()
    if started then return end
    started = true

    logger.info('Starting HUD...')

    startHUD()

    -- HUD_VISIBLE is defined in shared/config.lua
    loadMinimap(HUD_VISIBLE)

    -- ESX notification replacing QBX exports.qbx_core:Notify
    ESX.ShowNotification('HUD avviato')
end

-- ESX: player loaded event (replaces QBCore:Client:OnPlayerLoaded and qbx_core:client:playerLoaded)
RegisterNetEvent('esx:playerLoaded')
AddEventHandler('esx:playerLoaded', function(xPlayer, isNew, skin)
    Wait(1000)
    safeStartHUD()
end)

-- Fallback: resource restart while player is already in-game
AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    Wait(1000)
    safeStartHUD()
end)