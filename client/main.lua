if not lib.ui.isSelected('modern') then
    RegisterNUICallback('modernReady', function(_, reply) reply({}) end)
    return
end

local menu = require('addons.ui_modern.client.menu')
local sounds = require('addons.ui_modern.client.sounds')
local effects = require('addons.ui_modern.client.effects')

local TEXT_CONTROLS <const> = {
    CONTEXT = 38,
    COVER = 44,
    DETONATE = 47,
    VEH_DUCK = 73,
    VEH_HORN = 86,
}

---@param name string
---@return string?
local function keyLabel(name)
    local control = TEXT_CONTROLS[name]
    if not control then return nil end
    local button = GetControlInstructionalButton(0, control, true)
    local key = button and button:match('^t_+(.+)$')
    if key then return '[' .. key .. ']' end
    return nil
end

---@param text string
---@return string
local function withKeys(text)
    return (text:gsub('~INPUT_([A-Z_]+)~', keyLabel))
end

---@param text string
local function helpText(text)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(withKeys(text))
    EndTextCommandDisplayHelp(0, false, false, -1)
end

local ready = false
---@type table<string, table>
local pending = {}

---@param action string
---@param data any
local function send(action, data)
    local packet = { pocus = 'modern', action = action, data = data }
    if ready then SendNUIMessage(packet) else pending[action] = packet end
end

RegisterNUICallback('modernReady', function(_, reply)
    ready = true
    reply({})
    for _, packet in pairs(pending) do SendNUIMessage(packet) end
    pending = {}
end)

---@param kind string
---@param title string
---@param sub string
---@param duration integer
---@param color? string
---@param detail? string
local function notice(kind, title, sub, duration, color, detail)
    send('notice', { kind = kind, title = title, sub = sub, duration = duration, color = color, detail = detail })
end

---@param from integer
---@param step integer
---@param cancelled? fun():boolean
local function countdown(from, step, cancelled)
    for i = from, 1, -1 do
        sounds.play('countdown')
        notice('count', tostring(i), '', step)
        local ends = GetGameTimer() + step
        while GetGameTimer() < ends do
            if cancelled and cancelled() then
                send('notice', false)
                return
            end
            Wait(0)
        end
    end
    sounds.play('go')
    notice('count', 'GO', '', 650)
end

local lastPage, lastSelected, nextMenu = nil, 0, 0
local VISIBLE_ROWS <const> = 12
---@type {title:string,total:integer,offset:integer,selected:integer,rows:{label:string,value?:string,adjust:boolean}[]}?
local lastMenu
---@param options? MenuOptions
---@param selected? integer
local function render(options, selected)
    if not options or not selected then
        lastPage, lastMenu = nil, nil
        send('menu', false)
        return
    end
    local now = GetGameTimer()
    if lastPage == options and lastSelected == selected and now < nextMenu then return end
    lastPage, lastSelected, nextMenu = options, selected, now + 80
    local total = #options.rows
    local offset = math.max(0, math.min(selected - 7, total - VISIBLE_ROWS))
    local state = lastMenu
    local changed = not state or state.title ~= options.title or state.selected ~= selected or state.total ~= total
    if not state or state.offset ~= offset or state.total ~= total then
        state = { title = options.title, rows = {}, selected = selected, total = total, offset = offset }
        lastMenu = state
    end
    state.title, state.selected = options.title, selected
    for i = 1, math.min(total, VISIBLE_ROWS) do
        local row = options.rows[offset + i]
        local value = row.value and row.value()
        local adjust = row.change ~= nil
        local old = state.rows[i]
        if not old or old.label ~= row.label or old.value ~= value or old.adjust ~= adjust then
            state.rows[i] = { label = row.label, value = value, adjust = adjust }
            changed = true
        end
    end
    if changed then send('menu', state) end
end

menu.setRenderer(render)

---@type table<integer, {title:string,value:string,rgb?:integer[],color?:string,role?:string}>
local bars = {}
---@type table<integer, integer>
local seen = {}
local hints, hintFrame, hintRefresh = nil, -2, 0
local dirty, watching = false, false

local function watch()
    if watching then return end
    watching = true
    CreateThread(function()
        repeat
            Wait(40)
            local cutoff = GetFrameCount() - 1
            if hints and hintFrame < cutoff then
                hints = nil
                send('keys', false)
            end
            for index, frame in pairs(seen) do
                if frame < cutoff then
                    seen[index], bars[index], dirty = nil, nil, true
                end
            end
            if dirty then
                ---@type table[]
                local list = {}
                ---@type integer[]
                local order = {}
                for index in pairs(bars) do order[#order + 1] = index end
                table.sort(order)
                for i = #order, 1, -1 do list[#list + 1] = bars[order[i]] end
                send('bars', list)
                dirty = false
            end
        until not hints and not next(bars)
        watching = false
    end)
end

---@param index integer
---@param title string
---@param value string
---@param rgb? integer[]
local function timerBar(index, title, value, rgb)
    seen[index] = GetFrameCount()
    local old = bars[index]
    if old and old.title == title and old.value == value then
        local prev = old.rgb
        if prev == rgb or (prev and rgb and prev[1] == rgb[1] and prev[2] == rgb[2] and prev[3] == rgb[3]) then return end
    end
    ---@type string?
    local role
    if title == lib.locale('ui.hud_time') then
        role = 'time'
    elseif title == lib.locale('ui.hud_round') then
        role = 'round'
    elseif rgb and value:match('^%d+/?%d*$') then
        role = 'team'
    end
    bars[index] = { title = title, value = value, rgb = rgb and { rgb[1], rgb[2], rgb[3] }, role = role, color = rgb and ('rgb(%d,%d,%d)'):format(rgb[1], rgb[2], rgb[3]) }
    dirty = true
    watch()
end

---@type {label:string,value:string}[]
local lastKeys = {}
---@type integer[]
local controls = {}
---@param buttons InstructionalButton[]
local function instructional(buttons)
    hintFrame = GetFrameCount()
    local now = GetGameTimer()
    local changed = not hints or #buttons ~= #lastKeys
    if not changed and now < hintRefresh then
        local same = true
        for i, button in ipairs(buttons) do
            if controls[i] ~= button.control or lastKeys[i].label ~= button.label then
                same = false
                break
            end
        end
        if same then return end
    end
    hints, hintRefresh = buttons, now + 500
    for i = #lastKeys, #buttons + 1, -1 do
        lastKeys[i], controls[i] = nil, nil
    end
    for i, button in ipairs(buttons) do
        local key = GetControlInstructionalButton(2, button.control, true) or '?'
        local value = key:gsub('^t_+', '')
        controls[i] = button.control
        local old = lastKeys[i]
        if not old or old.label ~= button.label or old.value ~= value then
            lastKeys[i] = { label = button.label, value = value }
            changed = true
        end
    end
    if changed then send('keys', lastKeys) end
    watch()
end

---@type ScoreboardData?
local board
---@type string?
local lastTime
lib.ui.register({
    scoreboard = function(data, time)
        if board == data and time == lastTime then return end
        board, lastTime = data, time
        send('board', data and { data = data, countdown = time, me = lib.cache.serverId } or false)
    end,
    timerBar = timerBar,
    shard = function(title, text, duration) notice('shard', title, text, duration) end,
    wasted = function(title, text, duration) notice('wasted', title, text, duration, '#ff7583') end,
    midsized = function(title, text, colour, duration)
        local r, g, b = GetHudColour(colour)
        notice('midsized', title, text, duration, ('rgb(%d,%d,%d)'):format(r, g, b))
    end,
    instructional = instructional,
    helpText = helpText,
    feed = function(text) send('feed', text) end,
    sound = sounds.play,
    timerWarning = sounds.timerWarning,
    effect = effects.burst,
    attachEffect = effects.attach,
    stopEffect = effects.stop,
    openMenu = menu.open,
    menuBack = menu.back,
    closeMenu = menu.close,
    isMenuOpen = menu.isOpen,
    progress = function(active, label, duration)
        send('progress', active and duration and duration > 0 and { title = label, duration = duration } or false)
    end,
    countdown = countdown,
    damageNumber = require('addons.ui_modern.client.damage'),
})

require('addons.ui_modern.client.game')

lib.onClient(lib.CLIENT_EVENT.KILL_CONFIRMED, function(payload)
    sounds.play('kill')
    send('kill', { killer = GetPlayerName(lib.cache.playerId), victim = payload.victim })
end)

lib.onClient(lib.CLIENT_EVENT.GAME_RESULT, function(payload)
    local won = payload.outcome == 'won'
    local draw = payload.outcome == 'draw'
    ---@type {xp?:number, money?:number}
    local rewards = payload.extensions and payload.extensions.economy or {}
    ---@type string[]
    local items = {}
    if (rewards.xp or 0) > 0 then items[#items + 1] = '+' .. rewards.xp .. ' XP' end
    if (rewards.money or 0) > 0 then items[#items + 1] = '+$' .. rewards.money end
    local detail = payload.label .. (payload.position and '  /  #' .. payload.position or '')
    sounds.play(draw and 'flash' or won and 'winner' or 'loser')
    notice('result', draw and lib.locale('ui.draw') or won and 'Victory' or 'Defeat', table.concat(items, '   ·   '), 5000, not draw and not won and '#ff7583' or nil, detail)
end)

local function rank()
    ---@type ClientPayload.XpUpdated?
    local current = lib.cache.progression
    ---@type {wallet?:string,money?:number}?
    local wallet = lib.cache.wallet
    local percent = 0
    ---@type number?
    local nextXp
    if current and core.economy then
        local floor = core.economy.levelFloor(current.level)
        nextXp = core.economy.levelFloor(current.level + 1)
        percent = math.min(100, math.max(0, 100 * (current.xp - floor) / math.max(1, nextXp - floor)))
    end
    send('rank', { level = current and current.level, percent = percent, xp = current and current.xp, nextXp = nextXp, money = wallet and wallet.wallet and wallet.money, duration = not lib.cache.infoHeld and 3000 or nil })
end

lib.onCache('infoHeld', function(held)
    lib.cache.set('hudInfo', held)
    if held then rank() else send('rank', false) end
end)
lib.onCache('wallet', function()
    if lib.cache.infoHeld then rank() end
end)
lib.onCache('progression', function(current, previous)
    if current and previous and current.level > previous.level then sounds.play('rankUp') end
    if lib.cache.infoHeld or (current and previous and current.xp ~= previous.xp) then rank() end
end)
