-- CastMix for WoW Forever. All presets use WoW's own sound controls.
local frame = CreateFrame("Frame")
local db, cast, warned
local levels = { "Master", "SFX", "Music", "Ambience", "Dialog" }
local switches = { "EnableAllSound", "EnableSFX", "EnableMusic", "EnableAmbience",
    "EnableDialog", "EnableSoundWhenGameIsInBG", "EnableErrorSpeech" }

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
    say("Could not restore every setting. Switching paused. Try /castmix restore out of combat.")
    return false
end

local function finish()
    cast = nil
    restore()
end

-- Read only. The Fishing Log remains in charge of its own settings.
local function conflict()
    local log = _G.TheFishingLog
    local s = log and log.db and log.db.settings
    if s and (s.loudSplash or s.muteMusicWithPole) then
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

local function start(guid)
    local token = { guid = guid }
    cast = token
    C_Timer.After(35, function() if cast == token then finish() end end)
    if not db.enabled or not db.fishing or db.pending or conflict() then return end
    local before = capture()
    if not before then
        say("Could not read the sound sliders. Skipping this cast.")
        return
    end
    db.pending = db.live and before or db.regular
    if not db.pending then return end
    if not apply(db.fishing) then
        db.enabled = false
        say("WoW did not accept the fishing mix. Switching paused.")
        restore()
    end
end

local function describe(label, p)
    if not p then say(label .. " is not saved.") return end
    local parts = {}
    for i, name in ipairs(levels) do
        local value = math.floor(p[name .. "Volume"] * 100 + 0.5)
        parts[i] = name .. " " .. value .. "%" .. (p[switches[i]] == 0 and " (off)" or "")
    end
    say(label .. "  " .. table.concat(parts, ", "))
end

SLASH_CASTMIX1 = "/castmix"
SlashCmdList.CASTMIX = function(message)
    local cmd = message:lower():match("^%s*(.-)%s*$")
    if cmd == "off" then
        db.enabled = false
        restore()
        say("Automatic switching off. Presets kept.")
    elseif cmd == "restore" then
        if not db.pending then db.pending = db.regular end
        if not db.pending then say("No regular preset saved.")
        elseif restore() then say("Restored sound settings.") end
    elseif cmd == "regular" or cmd == "fishing" then
        if cast or db.pending then say("Finish fishing and restore sound before saving.") return end
        warned = nil
        if conflict() then return end
        if cmd == "fishing" and not db.regular then say("Save your normal sound with /castmix regular first.") return end
        local p = capture()
        if not p then say("Could not read the sound sliders. Presets unchanged.") return end
        db[cmd] = p
        if cmd == "regular" then
            db.live = false
            describe("Saved regular", p)
            if not db.fishing then say("Set your fishing sound, then type /castmix fishing.") end
        else
            describe("Saved fishing", p)
            db.pending = db.regular
            if restore() then
                db.enabled = true
                say("Regular sound restored. Automatic switching on.")
            end
        end
    elseif cmd == "on" or cmd == "live" or cmd == "fixed" then
        if not db.fishing or not db.regular then say("Save both presets first.") return end
        if db.pending then say("Finish the cast or use /castmix restore first.") return end
        warned = nil
        if conflict() then return end
        if cmd ~= "on" then db.live = cmd == "live" end
        db.enabled = true
        say(db.live and "On. Each cast returns to your pre-cast sound." or "On. Each cast returns to the saved regular preset.")
    else
        say((db.enabled and "On" or "Off") .. (db.live and " / live return" or " / fixed return"))
        describe("Regular", db.regular)
        describe("Fishing", db.fishing)
        say("Save current sound with /castmix regular, then /castmix fishing. Other commands: live, fixed, off, on, restore.")
        warned = nil
        conflict()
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
        restore()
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
