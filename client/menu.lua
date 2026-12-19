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

---@type ModernMenuPage[]
local pages = {}
local running = false

---@type fun(options?: MenuOptions, selected?: integer)?
local renderer

local function back()
    local page = table.remove(pages)
    if page and page.options.onClose then
        page.options.onClose()
    end
end

local repeatAt = 0

---@param row MenuRow
---@return integer
local function horizontalStep(row)
    local left = IsDisabledControlPressed(0, INPUT_FRONTEND_LEFT)
    if left == IsDisabledControlPressed(0, INPUT_FRONTEND_RIGHT) then return 0 end

    local justPressed = IsDisabledControlJustPressed(0, left and INPUT_FRONTEND_LEFT or INPUT_FRONTEND_RIGHT)
    if not row.fastStep then
        return justPressed and (left and -1 or 1) or 0
    end

    local now = GetGameTimer()
    if justPressed then
        repeatAt = now + REPEAT_DELAY
    elseif now < repeatAt then
        return 0
    else
        repeatAt = now + REPEAT_INTERVAL
    end

    local step = IsDisabledControlPressed(0, INPUT_SPRINT) and row.fastStep or 1
    return left and -step or step
end

---@param page ModernMenuPage
local function handleInput(page)
    local options = page.options
    local count = #options.rows
    if count == 0 then back() return end
    if IsDisabledControlJustPressed(0, INPUT_FRONTEND_UP) then
        sounds.play('navUpDown')
        page.selected = (page.selected - 2) % count + 1
        return
    elseif IsDisabledControlJustPressed(0, INPUT_FRONTEND_DOWN) then
        sounds.play('navUpDown')
        page.selected = page.selected % count + 1
        return
    end

    local row = options.rows[page.selected]
    local step = row.change and horizontalStep(row) or 0
    if step ~= 0 then
        sounds.play('navLeftRight')
        row.change(step)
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
    pages[#pages + 1] = { options = options, selected = 1 }
    if running then return end
    running = true

    CreateThread(function()
        while #pages > 0 do
            DisableAllControlActions(0)
            handleInput(pages[#pages])
            local page = pages[#pages]
            if page and renderer then
                renderer(page.options, page.selected)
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
