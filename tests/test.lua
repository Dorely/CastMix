-- Run from the repository root with Lua 5.1.
cv, timers, SlashCmdList, events, UISpecialFrames = {}, {}, {}, {}, {}
local widget = {}
local function noop() end
for method in ("SetSize SetFrameStrata SetFrameLevel SetTexture SetPoint ClearAllPoints SetHighlightTexture " ..
    "RegisterForClicks RegisterForDrag SetWidth SetClampedToScreen SetMovable EnableMouse " ..
    "SetColorTexture SetJustifyH SetAlpha SetOrientation SetMinMaxValues SetValueStep SetObeyStepOnDrag " ..
    "SetThumbTexture EnableMouseWheel Raise AddLine HookScript"):gmatch("%S+") do
    widget[method] = noop
end
function CreateFrame(kind, name)
    local f = setmetatable({scripts={}, shown=true, enabled=true}, {__index=widget})
    if name then _G[name]=f end
    return f
end
function widget:CreateTexture() return CreateFrame() end
widget.CreateFontString, widget.GetThumbTexture = widget.CreateTexture, widget.CreateTexture
function widget:SetScript(event, fn)
    self.scripts[event]=fn
    if event=="OnEvent" then handler=fn end
end
function widget:run(event,...)
    if self.scripts[event] then self.scripts[event](self,...) end
end
function widget:RegisterUnitEvent(ev,u) assert(u=='player') events[ev]=true end
function widget:RegisterEvent(ev) events[ev]=true end
function widget:Hide() self.shown=false self:run('OnHide') end
function widget:Show() self.shown=true end
function widget:IsShown() return self.shown end
function widget:SetValue(v) self.value=v self:run('OnValueChanged',v) end
function widget:GetValue() return self.value end
function widget:SetEnabled(v) self.enabled=v end
function widget:SetChecked(v) self.checked=v end
function widget:GetChecked() return self.checked end
function widget:SetDesaturated(v) self.gray=v end
function widget:SetText(v) self.text=v end
function widget:GetWidth() return 140 end
widget.GetHeight=widget.GetWidth
function widget:GetFrameLevel() return 2 end
function widget:GetEffectiveScale() return 1 end
function widget:GetCenter() return 100,100 end
function GetCursorPosition() return 100,180 end
function widget:IsOwned(owner) return self.owner==owner end
function widget:SetOwner(owner) self.owner=owner end
function widget:click(button) assert(self.enabled) self:run("OnClick",button or "LeftButton") end
Minimap, GameTooltip, UIParent=CreateFrame(), CreateFrame(), CreateFrame()
C_Timer={After=function(t,f) assert(t==35 or t==5) table.insert(timers,f) end}
C_Spell={GetSpellInfo=function(i) return {name=(i==7620 or i==999) and 'Angeln' or 'Other'} end}
function GetCVar(k) if cv[k] then return tostring(cv[k]) end end
writes=0
function SetCVar(k,v)
    if blocked==k then return false end
    writes=writes+1
    assert(cv[k] and tonumber(v)>=0 and tonumber(v)<=1)
    cv[k]=tonumber(v)
    if k=='Sound_EnableAllSound' then cv.Sound_EnableSFX=tonumber(v) end
end
function fire(e,...) assert(events[e],e) handler(nil,e,...) end
function start(g,id,u) fire('UNIT_SPELLCAST_CHANNEL_START',u or 'player',g or 'cast1',id or 7620) end
function stop(g,id) fire('UNIT_SPELLCAST_CHANNEL_STOP','player',g or 'cast1',id or 7620) end
function setmix(m)
    for k,v in pairs(m) do cv['Sound_'..k]=v end
end
function check(m)
    for k,v in pairs(m) do assert(cv['Sound_'..k]==v,k..' incorrect') end
end
A={MasterVolume=.32,SFXVolume=.4,MusicVolume=.23,AmbienceVolume=.1,DialogVolume=.8,
    EnableAllSound=1,EnableSFX=1,EnableMusic=1,EnableAmbience=1,EnableDialog=1,EnableErrorSpeech=1,EnableSoundWhenGameIsInBG=0}
B={MasterVolume=.19,SFXVolume=.9,MusicVolume=0,AmbienceVolume=.03,DialogVolume=.1,
    EnableAllSound=1,EnableSFX=1,EnableMusic=0,EnableAmbience=0,EnableDialog=1,EnableErrorSpeech=0,EnableSoundWhenGameIsInBG=1}
setmix(A)

local Mix={}
local function loadAddon(file)
    assert(loadfile((ADDON_DIR or "") .. file))("CastMix",Mix)
end
loadAddon('CastMix.lua')
loadAddon('Editor.lua')
fire('PLAYER_LOGIN')
local cmd, db, pin=SlashCmdList.CASTMIX, CastMixDB, CastMixMinimapButton
start() stop() assert(writes==0)
pin:run('OnEnter') pin:run('OnLeave')
pin:run('OnDragStart') pin:run('OnUpdate') pin:run('OnDragStop')
assert(math.abs(db.angle-math.pi/2)<.0001 and not pin.scripts.OnUpdate)
pin:click('RightButton')
local panel=CastMixEditor
assert(panel:IsShown() and not db.enabled and not panel.toggle.enabled)
local rows=panel.rows
for i,name in ipairs(Mix.levels) do
    local slider=rows[i].slider
    assert(slider:GetValue()==math.floor(A[name..'Volume']*100+.5))
    slider:SetValue(B[name..'Volume']*100)
end
for i,key in ipairs(Mix.switches) do
    rows[i].check:SetChecked(B[key]==1)
    rows[i].check:click()
end
assert(writes==0)
panel.preview:click() check(B)
timers[#timers]() check(A)
panel.preview:click() check(B) panel.preview:click() check(A)
panel.save:click() check(A)
assert(db.enabled and not panel:IsShown() and not pin.icon.gray)
cmd('') rows[1].slider:SetValue(75) panel.preview:click()
assert(cv.Sound_MasterVolume==.75)
panel:Hide() check(A)
pin:click()
assert(rows[1].slider:GetValue()==19)
panel.copy:click() assert(rows[1].slider:GetValue()==32)
panel:Hide() check(A)
pin:click() rows[1].slider:SetValue(52) panel.preview:click()
local expire=timers[#timers]
start() check(B) expire() check(B) panel:Hide() stop() check(A)

-- Upgrade a legacy fixed-return profile. Changes between casts must survive.
db.regular={MasterVolume=.99}
db.live=false
fire('PLAYER_LOGIN')
assert(not db.regular and db.live==nil and db.fishing and db.enabled)
start('other',123) start('p',7620,'party1') check(A)
start() check(B) stop() check(A)
cv.Sound_MasterVolume=.25
start('z',999) check(B) stop('z',999) assert(cv.Sound_MasterVolume==.25)
start() check(B) start('next') stop() check(B)
timers[#timers-1]() check(B) stop('next') assert(cv.Sound_MasterVolume==.25)
start() check(B) timers[#timers]() assert(cv.Sound_MasterVolume==.25)
cmd('restore') assert(cv.Sound_MasterVolume==.25)
setmix(A)
for _,event in ipairs({'UNIT_SPELLCAST_INTERRUPTED','UNIT_SPELLCAST_FAILED','PLAYER_LOGOUT','PLAYER_LEAVING_WORLD','PLAYER_DEAD'}) do
    start() check(B) fire(event,'player','cast1',7620) check(A) assert(not db.pending)
end
start() pin:click('RightButton') check(A) assert(pin.icon.gray)
stop() start() check(A) stop() pin:click('RightButton')
start() check(B) cmd('off') check(A) stop() cmd('on')
start() cmd('restore') check(A) stop()
TheFishingLog={db={settings={loudSplash=true}}}
start() check(A) stop()
TheFishingLog.db.settings={muteMusicWithPole=true}
start() check(A) stop()
TheFishingLog=nil
start() check(B) fire('PLAYER_LOGIN') check(A) stop()
blocked='Sound_SFXVolume' start() check(A) assert(not db.enabled) stop()
blocked=nil cmd('on') start() check(B)
blocked='Sound_SFXVolume' stop() assert(db.pending and not db.enabled)
blocked=nil cmd('restore') check(A)
cv.Sound_EnableAllSound=0 cv.Sound_EnableSFX=0 cmd('on') start() check(B) stop()
assert(cv.Sound_EnableAllSound==0 and cv.Sound_EnableSFX==0)
setmix(A) cmd('fishing') check(A)
assert(db.fishing.MasterVolume==.32 and not db.pending)
print('All Lua 5.1 simulations passed.')
