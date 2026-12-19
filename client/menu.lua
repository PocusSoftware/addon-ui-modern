local sounds = require('addons.ui_modern.client.sounds')

local INPUT_SPRINT <const> = 21
local INPUT_FRONTEND_UP <const> = 172
local INPUT_FRONTEND_DOWN <const> = 173
local INPUT_FRONTEND_LEFT <const> = 174
local INPUT_FRONTEND_RIGHT <const> = 175
local INPUT_FRONTEND_ACCEPT <const> = 191
local INPUT_FRONTEND_CANCEL <const> = 194

local REPEAT_DELAY <const> = 300
local REPEAT_INTERVAL <const> = 60

---@class ModernMenuPage
---@field options MenuOptions
---@field selected integer
---@field dirty? boolean

---@type ModernMenuPage[]
local pages = {}
local running = false
---@type integer?
local heldKey

---@type fun(options?: MenuOptions, selected?: integer, dirty?: boolean)?
local renderer

local function back()
    heldKey = nil
    local page = table.remove(pages)
    if page and page.options.onClose then
        page.options.onClose()
    end
end

local startedAt, repeatAt = 0, 0

---@param key integer
---@param repeatable boolean
---@return boolean fired, boolean repeated
local function pressed(key, repeatable)
    local now = GetGameTimer()
    if IsDisabledControlJustPressed(0, key) then
        heldKey, startedAt, repeatAt = key, now, now + REPEAT_DELAY
        return true, false
    end
    if not repeatable or key ~= heldKey or now < repeatAt then return false, false end
    repeatAt = now + (now - startedAt < 1000 and 110 or REPEAT_INTERVAL)
    return true, true
end

---@param page ModernMenuPage
local function handleInput(page)
    local options = page.options
    local count = #options.rows
    if count == 0 then back() return end
    page.selected = math.min(count, page.selected)
    local up = IsDisabledControlPressed(0, INPUT_FRONTEND_UP)
    local down = IsDisabledControlPressed(0, INPUT_FRONTEND_DOWN)
    if up ~= down then
        local fired, repeated = pressed(up and INPUT_FRONTEND_UP or INPUT_FRONTEND_DOWN, true)
        if fired then
            local index = page.selected + (up and -1 or 1)
            if not repeated or (index >= 1 and index <= count) then
                page.selected = (index - 1) % count + 1
                sounds.play('navUpDown')
                return
            end
        end
    end

    local row = options.rows[page.selected]
    local left = IsDisabledControlPressed(0, INPUT_FRONTEND_LEFT)
    local right = IsDisabledControlPressed(0, INPUT_FRONTEND_RIGHT)
    if not up and not down and left ~= right and row.change then
        if pressed(left and INPUT_FRONTEND_LEFT or INPUT_FRONTEND_RIGHT, row.fastStep ~= nil) then
            local step = row.fastStep and IsControlPressed(0, INPUT_SPRINT) and row.fastStep or 1
            sounds.play('navLeftRight')
            row.change(left and -step or step)
            page.dirty = true
        end
    elseif up == down then
        heldKey = nil
    end

    if IsDisabledControlJustPressed(0, INPUT_FRONTEND_CANCEL) then
        sounds.play('back')
        back()
    elseif IsDisabledControlJustPressed(0, INPUT_FRONTEND_ACCEPT) and row.select then
        sounds.play('select')
        row.select()
    end
end

---@param options MenuOptions
local function open(options)
    heldKey = nil
    pages[#pages + 1] = { options = options, selected = 1 }
    if running then return end
    running = true

    CreateThread(function()
        while #pages > 0 do
            DisableControlAction(0, INPUT_FRONTEND_UP, true)
            DisableControlAction(0, INPUT_FRONTEND_DOWN, true)
            DisableControlAction(0, INPUT_FRONTEND_LEFT, true)
            DisableControlAction(0, INPUT_FRONTEND_RIGHT, true)
            DisableControlAction(0, INPUT_FRONTEND_ACCEPT, true)
            DisableControlAction(0, INPUT_FRONTEND_CANCEL, true)
            handleInput(pages[#pages])
            local page = pages[#pages]
            if page and renderer then
                renderer(page.options, page.selected, page.dirty)
                page.dirty = false
            end
            Wait(0)
        end
        if renderer then renderer() end
        running = false
    end)
end

local function close()
    while #pages > 0 do
        back()
    end
end

---@return boolean
local function opened()
    return #pages > 0
end

return {
    setRenderer = function(handler) renderer = handler end,
    open = open,
    back = back,
    close = close,
    isOpen = opened,
}
