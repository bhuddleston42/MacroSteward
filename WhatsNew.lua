-- Generated from CHANGELOG.md by tools/release-notes.cjs --write.
local addon, ns = ...
local notes = {
    {"version", "0.3.1"},
    {"heading", "New"},
    {"item", "Open What's New in settings to read recent changes in game."},
    {"version", "0.3.0"},
    {"item", "Hover over Macro Steward to check the items selected for each enabled kit, bag counts, alternate choices and problems with supplies or macros."},
}
function ns.ShowWhatsNew()
    LibStub("StewardProfiles-1.0"):ShowNews(addon, "Macro Steward", notes)
end
