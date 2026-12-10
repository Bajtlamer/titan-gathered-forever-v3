local _, ns = ...
-- The baseline of the comparison: what the Titan Gathered Forever core and its installed modules already know. It is
-- read through the exported namespace of the core and holds only what the core keeps in memory, never the full recipe
-- records. Anything the baseline cannot answer is reported as "no baseline", not as new. Beside the core, the Classic
-- data of this module (creatures, objects, items, vendor goods) and the quest database of the Quests module say what
-- Classic already had, so what WoW Forever added or changed shows as new or different.
local Baseline = {}
ns.Baseline = Baseline

Baseline.PROFESSIONS = { 'Alchemy', 'Blacksmithing', 'Enchanting', 'Engineering', 'Herbalism', 'Leatherworking',
    'Mining', 'Skinning', 'Tailoring', 'Cooking', 'Fishing', 'First Aid' }

-- The baseline, or nil and the reason.
function Baseline.FromCore()
    local core = _G.TitanGatheredForeverV3
    if type(core) ~= 'table' or type(core.Catalog) ~= 'table' or type(core.Catalog.Get) ~= 'function' then
        return nil, 'The Titan Gathered Forever core is not loaded, so there is nothing to compare with.'
    end
    local seed = type(core.NpcSeed) == 'table' and core.NpcSeed.npcs or {}
    local professions = {}
    for _, name in ipairs(Baseline.PROFESSIONS) do professions[name] = true end
    local modules, bookProfessions = {}, {}
    for _, module in ipairs(type(core.Catalog.Modules) == 'function' and core.Catalog.Modules() or {}) do
        modules[#modules + 1] = type(module) == 'table' and module.id or tostring(module)
        if type(module) == 'table' and type(module.book) == 'table' and type(module.label) == 'string'
            and (type(core.Catalog.Installed) ~= 'function' or core.Catalog.Installed(module.id)) then
            bookProfessions[module.label:lower():gsub('%s+', '')] = true
        end
    end
    -- every recipe of the installed professions: { product, module id, { { item, quantity }, ... }, label }
    local book = type(core.Catalog.Book) == 'function' and core.Catalog.Book() or {}
    local function recipe(id)
        local entry = book[id]
        if type(entry) == 'table' then return { product = entry[1], reagents = entry[3], profession = entry[4] } end
        return nil
    end
    -- the Classic quest database of the Quests module (TitanGatheredForever_Quests), when it is installed
    local questSeed = type(core.QuestSeed) == 'table' and type(core.QuestSeed.quests) == 'table' and core.QuestSeed.quests or nil
    -- the Classic baseline of this module (Data/ClassicSeed.lua): creatures, objects, items and vendor goods
    local classic = type(ns.ClassicSeed) == 'table' and ns.ClassicSeed or {}
    return {
        classicCreature = function(id) return classic.creatures and classic.creatures[id] or nil end,
        classicObject = function(id) return classic.objects and classic.objects[id] or nil end,
        classicItem = function(id) return classic.items and classic.items[id] or nil end,
        classicVendor = function(id) return classic.vendors and classic.vendors[id] or nil end,
        classicMap = function(id) return classic.maps and classic.maps[id] or nil end,
        classicArea = function(name) return classic.areas and classic.areas[name] == true end,
        classicMapsLoaded = classic.maps ~= nil and next(classic.maps) ~= nil,
        classicBuild = classic.clientBuild,
        classicLoaded = classic.creatures ~= nil,
        quest = function(id) return questSeed and questSeed[id] or nil end,
        questsLoaded = questSeed ~= nil,
        item = function(id) return core.Catalog.Get(id) ~= nil end,
        items = function() return core.Items or {} end,
        recipe = recipe,
        recipeProfession = function(name) return bookProfessions[(tostring(name):lower():gsub('%s+', ''))] == true end,
        npc = function(id) return seed[id] end,
        npcs = function() return seed end,
        professions = professions,
        build = type(core.DataMetadata) == 'table' and core.DataMetadata.targetBuild or nil,
        clientBuild = ns.state and ns.state.build or nil,
        version = ns.env.coreVersion and ns.env.coreVersion() or nil,
        modules = modules,
    }
end
