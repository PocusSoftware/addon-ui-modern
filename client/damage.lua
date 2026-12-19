local ClientConfig = require('addons.ui_modern.config.client')

local DAMAGE_DISPLAY_MS <const> = ClientConfig.Damage.displayDuration
local TEXT_SCALE <const> = ClientConfig.Damage.textScale
local TEXT_FONT <const> = ClientConfig.Damage.textFont
local HIT_COLORS <const> = ClientConfig.Damage.hitColors

---@class ModernDamageText
---@field text string
---@field color { r: integer, g: integer, b: integer, a: integer }
---@field coords vector3
---@field endsAt integer

---@type ModernDamageText[]
local shown = {}
local count = 0
local drawing = false

---@param now integer
---@return false?
local function drawDamageTexts(now)
    local scale = TEXT_SCALE * (tonumber(lib.cache.uiScale) or 1.0)
    local i = 1
    while i <= count do
        local entry = shown[i]
        if now >= entry.endsAt then
            shown[i] = shown[count]
            shown[count] = nil
            count = count - 1
        else
            local coords, color = entry.coords, entry.color
            SetDrawOrigin(coords.x, coords.y, coords.z)
            SetTextScale(scale, scale)
            SetTextFont(TEXT_FONT)
            SetTextColour(color.r, color.g, color.b, color.a)
            SetTextOutline()
            SetTextCentre(true)
            BeginTextCommandDisplayText('STRING')
            AddTextComponentSubstringPlayerName(entry.text)
            EndTextCommandDisplayText(0.0, 0.0)
            ClearDrawOrigin()
            i = i + 1
        end
    end

    if count == 0 then return false end
end

local function stopDrawing()
    drawing = false
end

---@param damage number
---@param hitType 'armor'|'health'
---@param hitCoords vector3
local function damageNumber(damage, hitType, hitCoords)
    count = count + 1
    shown[count] = { text = tostring(damage), color = HIT_COLORS[hitType], coords = hitCoords, endsAt = GetGameTimer() + DAMAGE_DISPLAY_MS }

    if drawing then return end
    drawing = true
    lib.tick.add(drawDamageTexts, 0, stopDrawing)
end

return damageNumber
