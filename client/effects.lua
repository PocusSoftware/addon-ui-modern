local LOAD_TIMEOUT <const> = 2000

---@class ModernEffect
---@field asset string
---@field name string
---@field scale number

---@type table<string, ModernEffect>
local EFFECTS <const> = {
    goal = { asset = 'scr_xs_props', name = 'scr_xs_ball_explosion', scale = 1.5 },
    confetti = { asset = 'scr_xs_celebration', name = 'scr_xs_confetti_burst', scale = 1.2 },
    appear = { asset = 'scr_rcbarry2', name = 'scr_clown_appears', scale = 1.0 },
    firework = { asset = 'scr_indep_fireworks', name = 'scr_indep_firework_starburst', scale = 1.0 },
    nitrous = { asset = 'veh_xs_vehicle_mods', name = 'veh_nitrous', scale = 1.0 },
    steam = { asset = 'core', name = 'ent_sht_steam', scale = 1.5 },
}

---@param asset string
---@return boolean
local function loadAsset(asset)
    if HasNamedPtfxAssetLoaded(asset) then return true end

    RequestNamedPtfxAsset(asset)
    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not HasNamedPtfxAssetLoaded(asset) and GetGameTimer() < timeout do
        Wait(0)
    end
    return HasNamedPtfxAssetLoaded(asset)
end

---@param effect ModernEffect
---@param coords vector3
---@param rgb integer[]?
local function fireBurst(effect, coords, rgb)
    UseParticleFxAsset(effect.asset)
    if rgb then
        SetParticleFxNonLoopedColour(rgb[1] / 255, rgb[2] / 255, rgb[3] / 255)
    end
    StartParticleFxNonLoopedAtCoord(effect.name, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, effect.scale, false, false, false)
end

---@param key string a key of `EFFECTS`
---@param coords vector3
---@param rgb integer[]? tint, for effects that take one
local function burst(key, coords, rgb)
    local effect = EFFECTS[key]
    if effect == nil then return end

    local asset = effect.asset
    if HasNamedPtfxAssetLoaded(asset) then
        fireBurst(effect, coords, rgb)
        return
    end

    RequestNamedPtfxAsset(asset)
    local giveUpAt = GetGameTimer() + LOAD_TIMEOUT
    lib.tick.add(function(now)
        if HasNamedPtfxAssetLoaded(asset) then
            fireBurst(effect, coords, rgb)
            return false
        end
        if now >= giveUpAt then return false end
    end)
end

---@param key string a key of `EFFECTS`
---@param entity integer
---@param offset vector3
---@param rotation vector3? degrees, defaults to none
---@return integer? handle for `stop`
local function attach(key, entity, offset, rotation)
    local effect = EFFECTS[key]
    if effect == nil or not loadAsset(effect.asset) then return nil end

    rotation = rotation or vec3(0.0, 0.0, 0.0)
    UseParticleFxAsset(effect.asset)
    return StartNetworkedParticleFxLoopedOnEntity(effect.name, entity, offset.x, offset.y, offset.z, rotation.x, rotation.y, rotation.z, effect.scale, false, false, false)
end

---@param handle integer
local function stop(handle)
    StopParticleFxLooped(handle, false)
end

return {
    burst = burst,
    attach = attach,
    stop = stop,
}
