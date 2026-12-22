-- CastMix for WoW Forever. All presets use WoW's own sound controls.
local _, Mix = ...
local frame = CreateFrame("Frame")
local db, cast, warned, preview
local levels = { "Master", "SFX", "Music", "Ambience", "Dialog" }
local switches = { "EnableAllSound", "EnableSFX", "EnableMusic", "EnableAmbience",
    "EnableDialog", "EnableSoundWhenGameIsInBG", "EnableErrorSpeech" }

Mix.levels, Mix.switches = levels, switches

local function say(text)
    print("|cff61d9c5CastMix|r  " .. text)
end

local function read(key)
    local ok, value = pcall(GetCVar, "Sound_" .. key)
    if not ok or (issecretvalue and issecretvalue(value)) then return end
    local n = tonumber(value)
    if n and n >= 0 and n <= 1 then return n end
end

local function capture()
    local p = {}
    for _, name in ipairs(levels) do
        local key = name .. "Volume"
        p[key] = read(key)
        if not p[key] then return end
    end
    for _, key in ipairs(switches) do p[key] = read(key) end
    return p
end

local function matches(a, b)
    return a and b and math.abs(a - b) < 0.0001
end

local function apply(p)
    local function write(key)
        local v = p[key]
        if type(v) ~= "number" or v < 0 or v > 1 then return end
        local current = read(key)
        if current and not matches(current, v) then
            pcall(SetCVar, "Sound_" .. key, tostring(v))
        end
    end
    -- Lower master before raising individual channels. Raise it last.
    if p.MasterVolume < (read("MasterVolume") or 0) then write("MasterVolume") end
    if p.EnableAllSound == 0 then write("EnableAllSound") end
    for i = 2, #levels do write(levels[i] .. "Volume") end
    -- A change to the global switch can affect individual switches.
    for _, key in ipairs(switches) do write(key) end
    write("MasterVolume")
    for key, value in pairs(p) do
        if not matches(read(key), value) then return false end
    end
    return true
end

local function restore()
    if not db or not db.pending then return true end
    if apply(db.pending) then
        db.pending = nil
        return true
    end
    db.enabled = false
    Mix.Refresh()
    say("Could not restore every setting. Switching paused. Try /castmix restore out of combat.")
    return false
end

local function finish()
    cast, preview = nil, nil
    restore()
    Mix.Refresh()
end

-- Read only. The Fishing Log remains in charge of its own settings.
function Mix.Conflict()
    local log = _G.TheFishingLog
    local s = log and log.db and log.db.settings
    return s and (s.loudSplash or s.muteMusicWithPole)
end

local function conflict()
    if Mix.Conflict() then
        if not warned then
            say("Paused. In /tfl settings > Fishing, turn off Louder splash and Mute music while you hold a fishing pole.")
            warned = true
        end
        return true
    end
    warned = nil
end

local function fishing(id)
    if id == 7620 then return true end
    if not id or not C_Spell or not C_Spell.GetSpellInfo then return false end
    local base = C_Spell.GetSpellInfo(7620)
    local info = C_Spell.GetSpellInfo(id)
    return base and info and base.name and base.name == info.name
end

-- A preview and a cast share one return snapshot. Never overwrite an
-- outstanding snapshot, including one left by a failed restore.
local function borrow(preset)
    if db.pending or conflict() then return false end
    local before = capture()
    if not before then
        say("Cannot read your audio right now. Sound left unchanged.")
        return false
    end
    for key in pairs(preset) do
        if before[key] == nil then
            say("Cannot read " .. key .. ". Sound left unchanged.")
            return false
        end
    end
    db.pending = before
    if apply(preset) then return true end
    db.enabled = false
    say("WoW did not accept the preset. Switching paused.")
    restore()
    Mix.Refresh()
    return false
end

function Mix.StopPreview()
    if not preview then return true end
    preview = nil
    local ok = restore()
    Mix.Refresh()
    return ok
end

function Mix.Preview(preset)
    if preview then return Mix.StopPreview() end
    if cast or db.pending then say("Finish the cast or restore your audio first.") return end
    warned = nil
    if not borrow(preset) then return end
    local token = {}
    preview = token
    C_Timer.After(5, function()
        if preview == token then Mix.StopPreview() end
    end)
    Mix.Refresh()
end

local function start(guid)
    Mix.StopPreview()
    local token = { guid = guid }
    cast = token
    C_Timer.After(35, function() if cast == token then finish() end end)
    if db.enabled and db.fishing and not db.pending then borrow(db.fishing) end
    Mix.Refresh()
end

function Mix.State()
    return db.enabled, db.fishing, preview ~= nil, cast ~= nil, db.pending ~= nil
end

function Mix.Current()
    return db.pending or capture()
end

function Mix.Save(preset)
    if not Mix.StopPreview() then return false end
    if db.pending and not cast then say("Try /castmix restore before saving.") return false end
    db.fishing = preset
    db.enabled = true
    warned = nil
    if not conflict() then
        say(cast and "Preset saved for your next cast." or "Casting preset saved. Switching on.")
    end
    Mix.Refresh()
    return true
end

function Mix.Toggle(on)
    if not Mix.StopPreview() then return end
    if on == nil then on = not db.enabled end
    if on and not db.fishing then
        say("Save your casting preset to enable CastMix.")
        Mix.Open()
        return
    end
    if on and db.pending and not cast then say("Try /castmix restore first.") return end
    db.enabled = on
    warned = nil
    if not on then
        restore()
        say("Switching off. Preset kept.")
    elseif not conflict() then
        say("Switching on for your next cast.")
    end
    Mix.Refresh()
end

SLASH_CASTMIX1 = "/castmix"
SlashCmdList.CASTMIX = function(message)
    local cmd = message:lower():match("^%s*(.-)%s*$")
    if cmd == "off" or cmd == "on" then
        Mix.Toggle(cmd == "on")
    elseif cmd == "restore" then
        preview = nil
        if not db.pending then say("No temporary audio to restore.")
        elseif restore() then say("Restored your previous sound settings.") end
        Mix.Refresh()
    elseif cmd == "fishing" then
        if cast or db.pending then say("Finish your cast or preview first.") return end
        local p = capture()
        if p then Mix.Save(p) else say("Could not read your sound settings.") end
    else
        Mix.Open()
    end
end

frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:RegisterEvent("PLAYER_LEAVING_WORLD")
frame:RegisterEvent("PLAYER_DEAD")
for _, event in ipairs({ "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
    "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED" }) do
    frame:RegisterUnitEvent(event, "player")
end
frame:SetScript("OnEvent", function(_, event, unit, guid, id)
    if event == "PLAYER_LOGIN" then
        CastMixDB = CastMixDB or {}
        db = CastMixDB
        -- Keep the 1.0 casting preset and any outstanding recovery, but
        -- never fall back to the obsolete fixed mix on a future cast.
        db.regular, db.live = nil, nil
        Mix.Init(db)
        finish()
    elseif not db then
        return
    elseif event == "PLAYER_LOGOUT" or event == "PLAYER_LEAVING_WORLD" or event == "PLAYER_DEAD" then
        finish()
    elseif unit == "player" then
        if issecretvalue and (issecretvalue(id) or issecretvalue(guid)) then return end
        if event == "UNIT_SPELLCAST_CHANNEL_START" then
            if fishing(id) then start(guid) elseif cast then finish() end
        elseif cast and (not guid or not cast.guid or cast.guid == guid) and (not id or fishing(id)) then
            finish()
        end
    end
end)
