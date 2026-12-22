-- Run from the repository root with Lua 5.1.
cv, timers, SlashCmdList, events = {}, {}, {}, {}
function CreateFrame()
    return {
        RegisterUnitEvent=function(_,ev,u) assert(u=='player') events[ev]=true end,
        RegisterEvent=function(_,ev) events[ev]=true end,
        SetScript=function(_,n,f) assert(n=='OnEvent') handler=f end
    }
end
C_Timer={After=function(t,f) assert(t==35) table.insert(timers,f) end}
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

dofile('CastMix.lua')
fire('PLAYER_LOGIN')
cmd=SlashCmdList.CASTMIX
db=CastMixDB
start() stop() assert(writes==0)
cmd('fishing') assert(not db.fishing)
TheFishingLog={db={settings={loudSplash=true}}}
cmd('regular') assert(not db.regular)
TheFishingLog.db.settings={muteMusicWithPole=true}
cmd('regular') assert(not db.regular)
TheFishingLog.db.settings={}
cmd('regular') setmix(B) cmd('fishing') check(A) assert(db.enabled)
cmd('')
start('other',123) start('p',7620,'party1') check(A)
start() check(B) cmd('regular') assert(db.regular.MasterVolume==.32)
stop() check(A)
cv.Sound_MasterVolume=.25
start('z',999) check(B) stop('z',999) check(A)
cmd('live') cv.Sound_MasterVolume=.25
start() check(B) start('next') stop() check(B)
timers[#timers-1]() check(B) stop('next') assert(cv.Sound_MasterVolume==.25)
start() check(B) timers[#timers]() assert(cv.Sound_MasterVolume==.25)
cmd('fixed')
for _,event in ipairs({'UNIT_SPELLCAST_INTERRUPTED','UNIT_SPELLCAST_FAILED','PLAYER_LOGOUT','PLAYER_LEAVING_WORLD','PLAYER_DEAD'}) do
    start() check(B) fire(event,'player','cast1',7620) check(A) assert(not db.pending)
end
start() cmd('off') check(A) stop() start() check(A) stop() cmd('on')
start() cmd('restore') check(A) stop()
TheFishingLog.db.settings.loudSplash=true
start() check(A) stop()
TheFishingLog=nil
start() check(B) fire('PLAYER_LOGIN') check(A) stop()
blocked='Sound_SFXVolume' start() check(A) assert(not db.enabled) stop()
blocked=nil cmd('on') start() check(B)
blocked='Sound_SFXVolume' stop() assert(db.pending and not db.enabled)
blocked=nil cmd('restore') check(A)
cv.Sound_EnableAllSound=0 cv.Sound_EnableSFX=0 cmd('live') start() check(B) stop()
assert(cv.Sound_EnableAllSound==0 and cv.Sound_EnableSFX==0)
print('All Lua 5.1 simulations passed.')
