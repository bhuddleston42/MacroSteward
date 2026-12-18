kit={}; controls={}; saved={}; events={}; timers={}; bag={}; known={}; class="MAGE"; area="Durotar"; combat=false
local noop=function() end
local function widget()
  local w={scripts={}}
  function w:SetText(x) self.text=x; controls[x]=self end
  function w:SetChecked(x) self.checked=x end
  function w:GetChecked() return self.checked end
  function w:SetScript(k,f) self.scripts[k]=f end
  function w:RegisterEvent(e) events[e]=events[e] or {};events[e][self]=true end
  function w:UnregisterEvent(e) events[e][self]=nil end
  function w:CreateFontString() return widget() end
  function w:IsShown() return true end
  return setmetatable(w,{__index=function() return noop end})
end
function CreateFrame() local w=widget();w.Text=widget();return w end
Settings={RegisterCanvasLayoutCategory=function(p) panel=p;return {GetID=function() return 1 end} end,
 RegisterAddOnCategory=noop,OpenToCategory=function(id)assert(id==1);panel.scripts.OnShow() end}
C_Timer={After=function(_,f)timers[#timers+1]=f end,NewTimer=function()return {Cancel=noop} end}
function flush() local pending=timers;timers={};for _,f in ipairs(pending)do f() end end
function event(e,...)for frame in pairs(events[e])do frame.scripts.OnEvent(frame,e,...) end end
UnitGUID=function()return "Test-1" end
UnitName=function()return "Mage" end
GetTime=function()return 50 end;UnitLevel=function()return 60 end
UnitClass=function()return class,class,class=="MAGE" and 8 or 1 end
GetZoneText=function()return area end;GetRealZoneText=GetZoneText;GetSubZoneText=GetZoneText
C_Map={GetAreaInfo=function(id)return id==16593 and "Zephras Isle" or "Other" end}
C_SkillInfo={GetSkillLineInfoByID=function()return {rank=250} end}
bit={band=function(a,b)return math.floor(a/b)%2 end}
C_Container={GetContainerNumSlots=function(b)return b==0 and #bag or 0 end,
 GetContainerItemID=function(b,s)return bag[s] end,GetContainerItemCooldown=function(b,s)
 if cooldown==bag[s] then return 25,120,1 end return 0,0,1 end}
InCombatLockdown=function()return combat end;IsPlayerSpell=function(id)return known[id] end
C_Spell={GetSpellName=function(id)return known[id] end}
GetMacroIndexByName=function(n)for i,m in pairs(saved)do if m.name==n then return i end end return 0 end
GetMacroInfo=function(i)return saved[i].name,134400,saved[i].body end
GetNumMacros=function()return 0,full and 30 or 0 end
local nextID=121
function CreateMacro(n,_,body,char)assert(char and not combat);saved[nextID]={name=n,body=body};nextID=nextID+1;return nextID-1 end
function EditMacro(i,n,_,body)assert(not combat);saved[i].body=body;return i end
function PickupMacro(i) picked=i end
strmatch=string.match
SlashCmdList={}
EventUtil={ContinueOnAddOnLoaded=function(name,fn)
    assert(name=="Blizzard_MacroUI")
    onMacroUILoaded=fn
end}
for line in io.lines("MacroSteward.toc") do
    local path = line:match("^([^#].-%.lua)%s*$")
    if path then assert(loadfile((path:gsub("\\", "/"))))("MacroSteward", kit) end
end
event("ADDON_LOADED","MacroSteward");event("PLAYER_LOGIN");event("PLAYER_ENTERING_WORLD");flush()
assert(controls["Profiles"].scripts.OnClick==kit.ShowProfiles)
assert(MacroStewardProfilesDB.assignments["Test-1"]=="Mage")
assert(not next(saved))
bag={5205,5512,216619,1113,159,5350,1251,5514,2455};known[5504]="Conjure Water"
MacroSteward_Open()
local launcher=assert(LibStub("LibDataBroker-1.1"):GetDataObjectByName("Macro Steward"))
assert(launcher.type=="launcher" and launcher.OnClick==MacroSteward_Open)
assert(SLASH_MACROSTEWARD1=="/macrosteward" and SlashCmdList.MACROSTEWARD==MacroSteward_Open)
assert(SLASH_STEWARD_SHORT_MACROSTEWARD1=="/mstew" and SlashCmdList.STEWARD_SHORT_MACROSTEWARD==launcher.OnClick)
MacroFrame=CreateFrame()
onMacroUILoaded()
assert(controls["Macro Steward"].scripts.OnClick==MacroSteward_Open)
controls["Macro Steward"].scripts.OnClick()
controls["Enable suggested"].scripts.OnClick()
function body(key) return saved[assert(kit.rows[key].id)].body end
function has(key,str) return body(key):find(str,1,true)~=nil end
assert(has("heal","[nomod:alt,@player] item:5512") and has("heal","[mod:alt,@player] item:5205"))
assert(has("drink","Conjure Water") and has("drink","item:5350") and has("bandage","item:1251"))
assert(has("mana","item:5514") and has("mana","[mod:alt,@player] item:2455"))
assert(not has("heal","216619") and not has("mana","216619"))
kit.options.enabled.gem=true;kit.options.enabled.meal=true;kit.Refresh()
assert(has("gem","item:5514") and not has("mana","item:5514") and has("meal","item:1113") and has("meal","item:5350"))
controls["Prefer conjured"].scripts.OnClick();assert(has("heal","item:5512") and not has("heal","216619"))
assert(has("mana","item:2455") and not has("mana","216619"))
controls["Prefer strongest"].scripts.OnClick();assert(not has("gem","item:5514"))
assert(has("heal","item:5205") and not has("heal","216619"))
kit.options.conjured="first";cooldown=5512;kit.Refresh();assert(has("heal","item:5205") and not has("heal","216619"))
-- Student Fodder is the last ready option, including when supplies are cooling down.
bag={216619,5512};kit.Refresh()
assert(has("heal","item:216619") and not has("heal","item:5512") and not has("heal","mod:alt"))
assert(has("mana","item:216619"))
cooldown=nil;event("BAG_UPDATE_COOLDOWN");flush()
assert(has("heal","item:5512") and not has("heal","216619") and not has("heal","mod:alt"))
bag={858,216619,2455};cooldown=858;kit.Refresh()
assert(has("heal","item:216619") and not has("heal","item:858") and not has("heal","mod:alt"))
assert(has("mana","item:2455") and not has("mana","216619"))
cooldown=2455;event("BAG_UPDATE_COOLDOWN");flush()
assert(has("mana","item:216619") and not has("mana","item:2455") and not has("mana","mod:alt"))
assert(has("heal","item:858") and not has("heal","216619"))
cooldown=216619;kit.Refresh()
assert(has("heal","item:858") and has("mana","item:2455"))
combat=true;cooldown=858;event("BAG_UPDATE_COOLDOWN");flush()
assert(has("heal","item:858") and not has("heal","216619"))
combat=false;event("PLAYER_REGEN_ENABLED");flush()
assert(has("heal","item:216619") and not has("heal","item:858"))
cooldown=nil;bag={216619};event("BAG_UPDATE_DELAYED");flush()
assert(has("heal","item:216619") and has("mana","item:216619"))
bag={216619,858,2455};event("BAG_UPDATE_DELAYED");flush()
assert(has("heal","item:858") and has("mana","item:2455"))
assert(not has("heal","216619") and not has("mana","216619"))
bag={216619};kit.options.mixed=false;kit.Refresh()
assert(not has("heal","216619") and not has("mana","216619"))
cooldown=nil;kit.options.mixed=false;bag={5205,216619};kit.Refresh();assert(has("heal","item:5205"))
combat=true;bag={255663};event("BAG_UPDATE_DELAYED");flush();assert(has("heal","item:5205"))
combat=false;event("PLAYER_REGEN_ENABLED");flush();assert(not has("heal","item:255663"))
kit.options.mixed=true;area="Zephras Isle";event("ZONE_CHANGED_NEW_AREA");flush();assert(has("heal","item:255663"))
saved[kit.rows.heal.id].body="/say My macro";kit.Refresh();assert(kit.rows.heal.status=="Name in use")
bag={724,117};kit.options.buff=false;kit.Refresh();assert(has("food","item:117"));kit.options.buff=true;kit.Refresh();assert(has("food","item:724"))
local id=kit.rows.food.id;saved[id]=nil;full=true;kit.Refresh();assert(kit.rows.food.status=="Character macros full");full=false
assert(not kit.Applicable(kit.macros[2],"WARRIOR"));assert(kit.Applicable(kit.macros[7],"MAGE"))
known[12975]="Last Stand";assert(kit.ClassAction("heal","WARRIOR",function(i)return known[i]end)=="Last Stand")
controls["Reset settings"].scripts.OnClick();assert(not next(kit.options.enabled) and kit.options.conjured=="first" and kit.rows.food.status=="Preview")
