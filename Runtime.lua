local addon, kit = ...
local frame = CreateFrame("Frame")
local initialized, scheduled, expiry
kit.rows = {}

local function knownName(id)
    local learned = (IsPlayerSpell and IsPlayerSpell(id)) or (IsSpellKnown and IsSpellKnown(id))
        or (C_SpellBook and C_SpellBook.IsSpellKnown and Enum and Enum.SpellBookSpellBank
            and C_SpellBook.IsSpellKnown(id, Enum.SpellBookSpellBank.Player))
    if learned then
        if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
        return GetSpellInfo(id)
    end
end

local function areaAllowed(areas)
    if not areas then return true end
    for _, id in ipairs(areas) do
        local name = C_Map.GetAreaInfo(id)
        if name and (name == GetRealZoneText() or name == GetZoneText() or name == GetSubZoneText()) then return true end
    end
    return false
end

local function inventory()
    local slots, byID = {}, {}
    local level, now = UnitLevel("player"), GetTime()
    local _, _, classID = UnitClass("player")
    local skill = C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID(2942)
    local wake
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local id = C_Container.GetContainerItemID(bag, slot)
            local d = kit.items[id]
            if d and level >= (d.level or 0) and (not d.classes or bit.band(d.classes, 2^(classID-1)) ~= 0)
                and (not d.firstAid or (skill and skill.rank >= d.firstAid)) and areaAllowed(d.areas) then
                local start, duration, enabled = C_Container.GetContainerItemCooldown(bag, slot)
                local remaining = (start or 0) + (duration or 0) - now
                local ready = enabled ~= 0 and (not start or start == 0 or remaining <= 0)
                if remaining > 0 and (not wake or remaining < wake) then wake = remaining end
                if not byID[id] then
                    byID[id] = {id=id, data=d, ready=ready}
                    slots[#slots+1] = byID[id]
                elseif ready then byID[id].ready = true end
            end
        end
    end
    return slots, wake
end

local function maintain(def, body, enabled)
    local row = {body=body}
    if not enabled then row.status = "Preview" return row end
    local id = GetMacroIndexByName(def.name)
    local constants = Constants and Constants.MacroConsts or {}
    if id and id > 0 then
        local _, _, existing = GetMacroInfo(id)
        local prefix = "#showtooltip\n" .. kit.marker
        local ours = existing and (existing == prefix or existing:sub(1, #prefix + 1) == prefix .. "\n")
        if id <= (constants.MAX_ACCOUNT_MACROS or MAX_ACCOUNT_MACROS or 120) or not ours then
            row.status = "Name in use"
            return row
        end
        if existing ~= body then
            local ok, updated = pcall(EditMacro, id, def.name, 134400, body)
            if not ok or updated == nil then row.status = "Update failed" return row end
        end
    else
        local _, count = GetNumMacros()
        if count >= (constants.MAX_CHARACTER_MACROS or MAX_CHARACTER_MACROS or 30) then
            row.status = "Character macros full"
            return row
        end
        local ok, created = pcall(CreateMacro, def.name, 134400, body, true)
        if not ok or not created then row.status = "Creation failed" return row end
        id = created
    end
    row.id = id
    row.status = body == "#showtooltip\n" .. kit.marker and "Waiting for supplies" or "Ready"
    return row
end

function kit.Reset()
    MacroStewardOptions = {enabled={}}
    for key, value in pairs(kit.defaults) do MacroStewardOptions[key] = value end
    kit.options = MacroStewardOptions
end

function kit.Refresh()
    if not initialized or InCombatLockdown() then return end
    if expiry then expiry:Cancel() expiry = nil end
    local bag, wake = inventory()
    local _, class = UnitClass("player")
    for _, def in ipairs(kit.macros) do
        if kit.Applicable(def, class) then
            local body, choices = kit.Build(def.key, bag, kit.options, class, knownName, kit.options.enabled.gem)
            local row = maintain(def, body, kit.options.enabled[def.key])
            row.choices = choices
            kit.rows[def.key] = row
        end
    end
    if wake then expiry = C_Timer.NewTimer(wake + 0.1, kit.Schedule) end
    if kit.Draw then kit.Draw() end
end

function kit.Schedule()
    if scheduled or not initialized or InCombatLockdown() then return end
    scheduled = true
    C_Timer.After(0.12, function() scheduled = false kit.Refresh() end)
end

frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" then
        if arg ~= addon then return end
        MacroStewardOptions = MacroStewardOptions or {}
        kit.options = MacroStewardOptions
        kit.options.enabled = kit.options.enabled or {}
        for key, value in pairs(kit.defaults) do
            if kit.options[key] == nil then kit.options[key] = value end
        end
        for _, e in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","BAG_UPDATE_DELAYED","BAG_UPDATE_COOLDOWN",
            "SPELLS_CHANGED","SKILL_LINES_CHANGED","PLAYER_LEVEL_UP","ZONE_CHANGED","ZONE_CHANGED_INDOORS",
            "ZONE_CHANGED_NEW_AREA","UPDATE_MACROS"}) do frame:RegisterEvent(e) end
        initialized = true
        frame:UnregisterEvent("ADDON_LOADED")
        kit.RegisterOptions()
    else kit.Schedule() end
end)
