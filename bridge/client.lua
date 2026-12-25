local bridge = {}

local LOCK <const> = cache.resource
local locked = false

---@param text string
---@param kind? 'error'|'info'|'success'
function bridge.notify(text, kind)
    lib.notify({ title = locale('notify.title'), description = text, type = (kind == nil or kind == 'info') and 'inform' or kind })
end

function bridge.disarm()
    if exports.ox_inventory:getCurrentWeapon() then TriggerEvent('ox_inventory:disarm', true) end

    SetCurrentPedWeapon(cache.ped, `WEAPON_UNARMED`, true)
end

---@param busy boolean
function bridge.setBusy(busy)
    local state = LocalPlayer.state
    locked = busy

    if busy then
        if not state.invBusy then state.invBusy = LOCK end
    elseif state.invBusy == LOCK then
        state.invBusy = false
    end

end

-- When a progress bar ends, ox_lib puts back the lock it found or, before 3.37.2, clears it.
AddStateBagChangeHandler('invBusy', ('player:%s'):format(cache.serverId), function(_, _, value)
    if value and value ~= LOCK then return end

    SetTimeout(0, function() bridge.setBusy(locked) end)

end)

if LocalPlayer.state.invBusy == LOCK then bridge.setBusy(false) end

return bridge
