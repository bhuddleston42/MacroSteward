local _, kit = ...
local defaults = {}
for key, value in pairs(kit.defaults) do defaults[key] = value end
for _, def in ipairs(kit.macros) do defaults[def.key] = false end
kit.RegisterProfiles({
    title="Macro Steward", note="Rules and enabled macros transfer. Macro Steward rebuilds enabled macros from this character's supplies.",
    defaults=defaults, rules={conjured={"first","normal","never"}},
    ready=function() return kit.options and kit.options.enabled end,
    read=function()
        local v={}
        for k in pairs(kit.defaults) do v[k]=kit.options[k] end
        for _, def in ipairs(kit.macros) do v[def.key]=kit.options.enabled[def.key] == true end
        return v
    end,
    write=function(v)
        for k in pairs(kit.defaults) do kit.options[k]=v[k] end
        for _, def in ipairs(kit.macros) do kit.options.enabled[def.key]=v[def.key] end
        kit.Refresh()
    end,
})
