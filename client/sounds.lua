---@type table<string, { name: string, set: string }>
local SOUNDS <const> = {
    countdown = { name = '3_2_1', set = 'HUD_MINI_GAME_SOUNDSET' },
    go = { name = 'GO', set = 'HUD_MINI_GAME_SOUNDSET' },
    timerWarning = { name = '10_SEC_WARNING', set = 'HUD_MINI_GAME_SOUNDSET' },
    timerTick = { name = 'TIMER', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    winner = { name = 'WINNER', set = 'CELEBRATION_SOUNDSET' },
    loser = { name = 'LOSER', set = 'CELEBRATION_SOUNDSET' },
    flash = { name = 'SCREEN_FLASH', set = 'CELEBRATION_SOUNDSET' },
    wasted = { name = 'MP_Flash', set = 'WastedSounds' },
    kill = { name = 'Enemy_Killed_1p', set = 'dlc_xm_hata_Sounds' },
    rankUp = { name = 'RANK_UP', set = 'HUD_AWARDS' },
    upgrade = { name = 'MEDAL_UP', set = 'HUD_MINI_GAME_SOUNDSET' },
    team = { name = 'CHARACTER_SELECT', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    role = { name = 'MP_AWARD', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    scoreboard = { name = 'LEADER_BOARD', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    banner = { name = 'Shard_Disappear', set = 'GTAO_FM_Events_Soundset' },
    roundStart = { name = 'Round_Start', set = 'DLC_LOW2_Sumo_Soundset' },
    roundEnd = { name = 'Round_End', set = 'DLC_LOW2_Sumo_Soundset' },
    pickup = { name = 'PICK_UP', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    navUpDown = { name = 'NAV_UP_DOWN', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    navLeftRight = { name = 'NAV_LEFT_RIGHT', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    select = { name = 'SELECT', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
    back = { name = 'BACK', set = 'HUD_FRONTEND_DEFAULT_SOUNDSET' },
}

---@param key string a key of `SOUNDS`, or of a sound registered with lib.sounds.register
local function play(key)
    local sound = SOUNDS[key] or lib.sounds.get(key)
    if sound then
        PlaySoundFrontend(-1, sound.name, sound.set, true)
    end
end

---@type table<string, integer>
local lastWarned = {}

---@param timer string
---@param msLeft number
local function timerWarning(timer, msLeft)
    local seconds = math.ceil(msLeft / 1000)
    if seconds == lastWarned[timer] or seconds <= 0 then return end
    lastWarned[timer] = seconds

    if seconds == 10 then
        play('timerWarning')
    elseif seconds <= 5 then
        play('timerTick')
    end
end

return {
    play = play,
    timerWarning = timerWarning,
}
