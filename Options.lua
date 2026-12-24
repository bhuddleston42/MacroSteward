local _, kit = ...
local panel = CreateFrame("Frame")
panel.name = "Macro Steward"
local category, controls, rows = nil, {}, {}

local function label(parent, template, x, y, text)
    local f = parent:CreateFontString(nil, "ARTWORK", template)
    f:SetPoint("TOPLEFT", x, y)
    f:SetText(text)
    return f
end
local function button(parent, text, width, x, y, click)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 24)
    b:SetPoint("TOPLEFT", x, y)
    b:SetText(text)
    b:SetScript("OnClick", click)
    return b
end
local function check(text, x, y, onChange)
    local b = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    b:SetSize(24, 24)
    b:SetPoint("TOPLEFT", x, y)
    b.Text:SetText(text)
    b:SetScript("OnClick", function(self)
        onChange(not not self:GetChecked())
        kit.Refresh()
        kit.Draw()
    end)
    return b
end
local function tooltip(self, text)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(text or "Waiting for character data.", 1, 1, 1, 1, true)
    GameTooltip:Show()
end
local function rule(key, text, x, y)
    controls[key] = check(text, x, y, function(value) kit.options[key] = value end)
end

label(panel, "GameFontNormalLarge", 18, -18, "Macro Steward")
label(panel, "GameFontHighlight", 18, -50, "Choose macros for this character. Pick one up to place it on an action bar.")
local prefText = { first="Prefer conjured", normal="Prefer strongest", never="Skip conjured" }
local nextPref = { first="normal", normal="never", never="first" }
local pref = button(panel, "", 155, 18, -80, function()
    kit.options.conjured = nextPref[kit.options.conjured] or "first"
    kit.Refresh()
    kit.Draw()
end)
rule("classSpells", "Shift for class abilities", 18, -117)
rule("mixed", "Use health + mana items", 245, -117)
rule("buff", "Use buff food and drink", 18, -149)
rule("weak", "Use weaker meals first", 245, -149)
label(panel, "GameFontHighlightSmall", 18, -190, "Alt uses an ordinary item when the main choice is conjured. Hover a macro to see its actions.")
local function macrosForClass()
    local _, class = UnitClass("player")
    local result = {}
    for _, def in ipairs(kit.macros) do
        if kit.Applicable(def, class) then result[#result+1] = def end
    end
    return result
end
local function buildRows()
    local y = -219
    for _, def in ipairs(macrosForClass()) do
        local key = def.key
        local enabled = check(def.name, 18, y, function(value) kit.options.enabled[key] = value end)
        enabled:SetScript("OnEnter", function(self) tooltip(self, kit.rows[key] and kit.rows[key].body) end)
        enabled:SetScript("OnLeave", function() GameTooltip:Hide() end)
        local state = label(panel, "GameFontHighlightSmall", 190, y-7, "")
        local pickup = button(panel, "Pick up", 80, 350, y, function()
            local row = kit.rows[key]
            if row and row.id and not InCombatLockdown() then PickupMacro(row.id) end
        end)
        rows[key] = {enabled=enabled, state=state, pickup=pickup}
        y = y - 30
    end
    button(panel, "Enable suggested", 145, 18, y-9, function()
        for _, def in ipairs(macrosForClass()) do
            if def.key ~= "meal" and def.key ~= "gem" then kit.options.enabled[def.key] = true end
        end
        kit.Refresh()
        kit.Draw()
    end)
    button(panel, "Reset settings", 125, 175, y-9, function() kit.Reset() kit.Refresh() kit.Draw() end)
end
function kit.Draw()
    if not panel:IsShown() or not kit.options then return end
    if not next(rows) then buildRows() end
    pref:SetText(prefText[kit.options.conjured] or prefText.first)
    for key, widget in pairs(controls) do widget:SetChecked(kit.options[key]) end
    for key, widgets in pairs(rows) do
        local row = kit.rows[key]
        widgets.enabled:SetChecked(kit.options.enabled[key])
        widgets.state:SetText(InCombatLockdown() and "Updates after combat" or (row and row.status or "Opening…"))
        widgets.pickup:SetEnabled(row and row.id and kit.options.enabled[key] and not InCombatLockdown() or false)
    end
end
panel:SetScript("OnShow", function() kit.Refresh() kit.Draw() end)
-- Show what was actually written. Hovering must never rebuild a macro.
local function showKits(tip)
    if not kit.options then tip:AddLine("Waiting for character data.") return end
    local enabled = 0
    if InCombatLockdown() then tip:AddLine("Choices update after combat.", 1,.75,.25) end
    for _,def in ipairs(macrosForClass()) do
        if kit.options.enabled[def.key] then
            enabled = enabled + 1
            local row = kit.rows[def.key]
            if not row or row.status ~= "Ready" then
                tip:AddDoubleLine(def.name, row and row.status or "Opening…", 1,1,1, 1,.72,.28)
            else
                local label = def.name
                for _,choice in ipairs(row.choices or {}) do
                    local id = choice.id
                    local name = (C_Item.GetItemNameByID or C_Item.GetItemInfo)(id) or ("Item "..id)
                    local count = C_Item.GetItemCount(id)
                    if issecretvalue and issecretvalue(count) then count = nil end
                    local value = name.." × "..(count or "?")
                    tip:AddDoubleLine(choice.alternate and "   Alt" or label, value, 1,1,1,
                        count==0 and 1 or .55, count==0 and .55 or 1, .55)
                    if not choice.alternate then label = "" end
                end
                if label ~= "" then tip:AddDoubleLine(label,"Shift ability only",1,1,1,1,.72,.28) end
            end
        end
    end
    if enabled == 0 then tip:AddLine("No macros enabled.", .8,.85,.9) end
end

function kit.RegisterOptions()
    if kit.ShowProfiles then button(panel,"Profiles",110,320,-16,kit.ShowProfiles) end
    if kit.ShowWhatsNew then button(panel,"What's New",110,202,-16,kit.ShowWhatsNew) end
    category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(category)

    SLASH_MACROSTEWARD1 = "/macrosteward"
    SlashCmdList.MACROSTEWARD = MacroSteward_Open
    LibStub("LibDataBroker-1.1"):NewDataObject(panel.name, {
        type = "launcher", label = panel.name, text = panel.name,
        icon = "Interface\\Icons\\INV_Potion_51",
        OnClick = MacroSteward_Open,
        OnTooltipShow = function(tip)
            if not tip.NumLines or tip:NumLines()==0 then tip:AddLine(panel.name) end
            if tip.AddDoubleLine then showKits(tip) end
            tip:AddLine("Click to choose your consumable macros.", 1, 1, 1)
        end,
    })
    EventUtil.ContinueOnAddOnLoaded("Blizzard_MacroUI", function()
        local open = CreateFrame("Button", nil, MacroFrame, "UIPanelButtonTemplate")
        open:SetSize(128, 24)
        open:SetPoint("TOPLEFT", MacroFrame, "TOPRIGHT", 4, -4)
        open:SetClampedToScreen(true)
        open:SetText(panel.name)
        open:SetScript("OnClick", MacroSteward_Open)
    end)
end
function MacroSteward_Open()
    if category then Settings.OpenToCategory(category:GetID()) end
end
