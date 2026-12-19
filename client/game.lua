local shared = core.hud
local hud = lib.ui
local sounds = require('addons.ui_modern.client.sounds')

local ROUND_DURATION <const> = 3000
local WASTED_DURATION <const> = 3000
local WASTED_EFFECT <const> = 'DeathFailMPIn'
local TEAM_DURATION <const> = 3000
local TEXTS <const> = {
    starting = lib.locale('ui.hud_starting'),
    time = lib.locale('ui.hud_time'),
    round = lib.locale('ui.hud_round'),
}

---@type number?
local lobbyEndsAt

---@type TickTask?
local lobbyTask

---@param now integer
---@return false?
local function drawLobby(now)
    if not lobbyEndsAt then return false end

    local left = lobbyEndsAt - now
    hud.timerBar(1, TEXTS.starting, shared.formatTime(left))
    sounds.timerWarning('lobby', left)
end

lib.onClient(lib.CLIENT_EVENT.GAME_LOBBY, function(payload)
    lobbyEndsAt = payload.timeLeft and GetGameTimer() + payload.timeLeft or nil

    if lobbyEndsAt and not (lobbyTask and not lobbyTask.stopped) then
        lobbyTask = lib.tick.add(drawLobby)
    end
end)

---@type ClientPayload.GameQueue?
local queue
---@type number
local queuedAt = 0

local QUEUE_TITLES <const> = { players = lib.locale('ui.hud_queue_players'), wait = lib.locale('ui.hud_queue') }

---@type TickTask?
local queueTask
local queuePlayers, queueWaited, queueUpdateAt = '', '', 0
---@type ClientPayload.GameQueue?
local queueShown

---@param now integer
---@return false?
local function drawQueue(now)
    local current = queue
    if not current then return false end

    if now >= queueUpdateAt or current ~= queueShown then
        queueShown = current
        queueUpdateAt = now + 1000 - (now - queuedAt - 1) % 1000
        queuePlayers = ('%d/%d'):format(current.queued or 0, current.required or 0)
        queueWaited = shared.formatTime(now - queuedAt)
    end

    hud.timerBar(1, QUEUE_TITLES.players, queuePlayers)
    hud.timerBar(2, QUEUE_TITLES.wait, queueWaited)
end

lib.onClient(lib.CLIENT_EVENT.GAME_QUEUE, function(payload)
    local wasQueued = queue ~= nil
    queue = payload.label and payload or nil

    if queue and not wasQueued then
        queuedAt = GetGameTimer()
        hud.midsized(queue.label:upper(), lib.locale('ui.queue_joined'), shared.HUD_COLOURS.freemode, ROUND_DURATION)
        if not (queueTask and not queueTask.stopped) then
            queueShown, queueUpdateAt = nil, 0
            queueTask = lib.tick.add(drawQueue)
        end
    end
end)

---@type ClientPayload.GameState?
local game
---@type number?
local roundEndsAt
---@class ModernTeamBar
---@field title string
---@field score string
---@field rgb integer[]?

---@type ModernTeamBar[]
local teamBars = {}
---@type string?
local roundText

---@param state ClientPayload.GameState
---@return ModernTeamBar[]
local function buildTeamBars(state)
    ---@type table<string, ClientTeam>?
    local teams = state.teams
    if teams == nil then return {} end

    ---@type string[]
    local order = {}
    for id in pairs(teams) do
        order[#order + 1] = id
    end
    table.sort(order, function(a, b)
        if a == state.team or b == state.team then return a == state.team end
        return a < b
    end)

    ---@type ModernTeamBar[]
    local bars = {}
    for i = 1, #order do
        local team = teams[order[i]]
        bars[i] = {
            title = team.label:upper(),
            score = state.scoreLimit and ('%d/%d'):format(team.score, state.scoreLimit) or tostring(team.score),
            rgb = shared.HUD_RGB[team.colour or 0],
        }
    end
    return bars
end

local startHud

lib.onCache('game', function(payload, previous)
    if payload == nil then
        game, roundEndsAt, teamBars, roundText = nil, nil, {}, nil
        return
    end

    game = payload
    roundEndsAt = payload.timeLeft and GetGameTimer() + payload.timeLeft or nil
    teamBars = buildTeamBars(payload)
    roundText = payload.round and payload.rounds and ('%d/%d'):format(payload.round, payload.rounds) or nil
    startHud()

    ---@type ClientTeam?
    local team = payload.team and payload.teams and payload.teams[payload.team]
    if team and payload.team ~= (previous and previous.team) then
        sounds.play('team')
        hud.midsized(team.label:upper(), lib.locale('gamemodes.team_assigned', team.label), team.colour or shared.HUD_COLOURS.freemode, TEAM_DURATION)
    end
end)

local function drawGameHud()
    local index = 1
    if roundEndsAt then
        local left = roundEndsAt - GetGameTimer()
        hud.timerBar(index, TEXTS.time, shared.formatTime(left))
        sounds.timerWarning('round', left)
        index = index + 1
    end
    if roundText then
        hud.timerBar(index, TEXTS.round, roundText)
        index = index + 1
    end

    for i = 1, #teamBars do
        local bar = teamBars[i]
        hud.timerBar(index, bar.title, bar.score, bar.rgb)
        index = index + 1
    end
end

startHud = lib.activeLoop(function()
    return game and game.hud and game.state == 'running' and (roundEndsAt or game.rounds or game.teams)
end, drawGameHud)
startHud()

lib.onClient(lib.CLIENT_EVENT.GAME_ROUND, function(payload)
    sounds.play('roundStart')
    hud.midsized(lib.locale('ui.round', payload.round), lib.locale('ui.round_of', payload.round, payload.rounds), shared.HUD_COLOURS.freemode, ROUND_DURATION)
end)

---@param entity integer
---@return string?
local function killerName(entity)
    if entity == 0 or not IsEntityAPed(entity) or not IsPedAPlayer(entity) then return nil end

    local player = NetworkGetPlayerIndexFromPed(entity)
    if player == lib.cache.playerId then return nil end
    return GetPlayerName(player)
end

local wastedShown = false

AddEventHandler('gameEventTriggered', function(event, data)
    if event ~= 'CEventNetworkEntityDamage' then return end

    if wastedShown or data[1] ~= lib.cache.ped or not IsEntityDead(lib.cache.ped) or IsPedInAnyVehicle(lib.cache.ped, false) then
        return
    end

    wastedShown = true
    local name = killerName(data[2])
    hud.wasted(lib.locale('ui.wasted'), name and lib.locale('ui.killed_by', name) or '', WASTED_DURATION)
    AnimpostfxPlay(WASTED_EFFECT, 0, true)
    sounds.play('wasted')
end)

lib.onCache('spawned', function(spawned)
    if spawned then
        wastedShown = false
        AnimpostfxStop(WASTED_EFFECT)
    end
end)
