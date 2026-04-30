local logger = require 'shared.logger'
local config = require 'shared.config'

-- ESX is available globally via @es_extended/imports.lua in shared_scripts.
-- The ESX global is initialised automatically by imports.lua on both
-- client and server; no manual TriggerEvent fetch is required.

-- ---------------------------------------------------------------------------
-- Stress system
-- ---------------------------------------------------------------------------
-- Stress is stored in the player's FiveM state bag (server-authoritative).
-- Client-side: status.lua reads LocalPlayer.state.stress (synced automatically).
-- This approach requires no external database schema changes and is compatible
-- with any ESX-Legacy version.
-- ---------------------------------------------------------------------------

RegisterNetEvent('hud:server:addStress')
AddEventHandler('hud:server:addStress', function(data)
    local src = source

    -- Basic anti-exploit validation
    if type(data) ~= 'table' or type(data.weapon) ~= 'number' then
        logger.warn('Exploit attempt (stress) from:', src)
        return
    end

    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then
        logger.warn('[HUD] Player not found for stress event:', src)
        return
    end

    local weaponHash = data.weapon

    -- Look up the configured stress amount for this weapon
    local amount = config.WeaponStress.weapons[weaponHash]
    if not amount then
        print('[HUD] Weapon not configured for stress:', weaponHash)
        return
    end

    -- Read current stress from state bag (defaults to 0 if never set)
    local currentStress = Player(src).state.stress or 0
    local newStress = math.min(100, currentStress + amount)

    -- Write back to state bag — broadcast=true so the owning client receives it
    Player(src).state:set('stress', newStress, true)

    -- Optional: persist to ESX metadata if your ESX-Legacy version supports it.
    -- Uncomment the block below if you want stress to survive disconnects:
    --[[
    local ok, err = pcall(function()
        xPlayer.setMeta('stress', newStress)
    end)
    if not ok then
        logger.warn('[HUD] setMeta not available on this ESX version:', err)
    end
    --]]

    logger.debug(('[HUD] Stress updated for %s: %s -> %s'):format(src, currentStress, newStress))
end)

-- ---------------------------------------------------------------------------
-- Bank balance fetch
-- ---------------------------------------------------------------------------
-- Called by client/info.lua on a configurable interval to push the current
-- bank balance into the HUD.  ESX stores bank as an account named "bank".
-- ---------------------------------------------------------------------------

RegisterNetEvent('hud:server:requestPlayerInfo')
AddEventHandler('hud:server:requestPlayerInfo', function()
    local src = source
    if not src then return end

    logger.debug('[HUD] Request player info from:', src)

    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then
        logger.warn('[HUD] Player not found for info request:', src)
        return
    end

    -- ESX-Legacy account API: xPlayer.getAccount('bank').money
    local bankAccount = xPlayer.getAccount('bank')
    local bankBalance = bankAccount and bankAccount.money or 0

    logger.debug('[HUD] Bank balance for', src, ':', bankBalance)

    TriggerClientEvent('hud:client:setPlayerInfo', src, {
        bank = bankBalance
    })
end)