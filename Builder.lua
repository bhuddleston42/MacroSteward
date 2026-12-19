local _, kit = ...

kit.macros = {
    { key = "heal", name = "Kit Heal" }, { key = "mana", name = "Kit Mana", mana = true },
    { key = "food", name = "Kit Food" }, { key = "drink", name = "Kit Drink", mana = true },
    { key = "bandage", name = "Kit Bandage" }, { key = "meal", name = "Kit Meal", mana = true },
    { key = "gem", name = "Kit Mana Gem", mage = true },
}
kit.marker = "# Macro Steward"
kit.defaults = { conjured = "first", classSpells = true, mixed = true, buff = false, weak = false }
local manaClasses = { MAGE=true, PRIEST=true, DRUID=true, PALADIN=true, SHAMAN=true, WARLOCK=true, HUNTER=true }

function kit.Applicable(def, class)
    if def.mage then return class == "MAGE" end
    return not def.mana or manaClasses[class]
end

-- Shift offers a distinct class action while keeping the ordinary press for an item.
local spells = {
    heal = {
        PRIEST={13908,19236,19238,19240,19241,19242,19243,2061},
        PALADIN={633,19750}, DRUID={5185}, SHAMAN={8004,331},
        WARRIOR={12975}, HUNTER={109304}, ROGUE={185311},
        WARLOCK={11730,11729,5699,6202,6201},
    },
    mana = { MAGE={12051}, DRUID={29166}, SHAMAN={16190,17354,17359,1325256} },
    food = { MAGE={28612,10145,10144,6129,990,597,587} },
    drink = { MAGE={10140,10139,10138,6127,5506,5505,5504} },
    gem = { MAGE={10054,10053,3552,759} },
    bandage = { ALL={1260270} },
}
function kit.ClassAction(key, class, knownName)
    local list = spells[key] and (spells[key][class] or spells[key].ALL)
    for _, id in ipairs(list or {}) do
        local name = knownName(id)
        if name then return name end
    end
end

local function better(a, b, key, opts)
    if not b then return true end
    if a.ready ~= b.ready then return a.ready end
    if opts.conjured == "first" and (not not a.data.conjured) ~= (not not b.data.conjured) then
        return a.data.conjured
    end
    if a.data[key] ~= b.data[key] then
        if opts.weak and (key == "food" or key == "drink") then return a.data[key] < b.data[key] end
        return a.data[key] > b.data[key]
    end
    return a.id < b.id
end

function kit.Select(bag, key, opts, gemsSeparate)
    local best, ordinary, reserve
    local score = key == "gem" and "mana" or key
    for _, item in ipairs(bag) do
        local d = item.data
        local allow = d[score] and d[score] > 0 and (not d.conjured or opts.conjured ~= "never")
            and (not d.buff or opts.buff) and (opts.mixed or not (d.heal and d.mana))
            and (key ~= "gem" or d.gem) and (key ~= "mana" or not (d.gem and gemsSeparate))
        -- Keep Student Fodder out of both normal and Alt rankings.
        if allow and item.id == 216619 then
            reserve = item
        elseif allow then
            if better(item, best, score, opts) then best = item end
            if not d.conjured and better(item, ordinary, score, opts) then ordinary = item end
        end
    end
    if reserve and (not best or (reserve.ready and not best.ready)) then
        return reserve, nil
    end
    return best, ordinary
end

function kit.Build(key, bag, opts, class, knownName, gemsSeparate)
    local lines, choices = {"#showtooltip", kit.marker}, {}
    local resting = key == "meal" or key == "food" or key == "drink"
    local function use(item, condition, alternate)
        if item then
            lines[#lines+1] = "/use [" .. condition .. "@player] item:" .. item.id
            local choice = {id=item.id, alternate=alternate}
            -- The Alt line comes first in the macro, but follows the primary item on hover.
            if choices[1] and choices[1].alternate then table.insert(choices,1,choice)
            else choices[#choices+1] = choice end
        end
    end
    if key == "meal" then
        local food = kit.Select(bag, "food", opts)
        local drink = kit.Select(bag, "drink", opts)
        use(food, "nocombat,")
        if drink and (not food or food.id ~= drink.id) then use(drink, "nocombat,") end
    else
        local item, ordinary = kit.Select(bag, key, opts, gemsSeparate)
        local spell = opts.classSpells and kit.ClassAction(key, class, knownName)
        local alternate = item and ordinary and item.id ~= ordinary.id
        if spell then lines[#lines+1] = "/cast [mod:shift,@player] " .. spell end
        local condition = resting and "nocombat," or ""
        if spell then condition = condition .. "nomod:shift," end
        if alternate then use(ordinary, condition .. "mod:alt,", true) end
        use(item, condition .. (alternate and "nomod:alt," or ""))
    end
    return table.concat(lines, "\n"), choices
end
