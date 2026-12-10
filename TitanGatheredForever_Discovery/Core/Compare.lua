local _, ns = ...
-- Compares the observations with the baseline, category by category. The states are:
--   new          observed, and the baseline can say that it does not hold it
--   different    in the baseline, but name, price, cost or requirement differ (details say which)
--   unchanged    in the baseline and equal in everything that can be compared
--   unbaselined  the baseline cannot answer for this category; it is compared offline with the catalogue files
-- Quests are compared with the Classic quest database of the Quests module when it is installed.
-- A row also says whether it was last seen on another build than the client's current one and on more than one build.
-- The seed holds only profession trainers and recipe vendors, so an NPC outside it is not "new" by that alone.
local Compare = {}
ns.Compare = Compare

-- The classification of a unit as the rank of the Classic creature data; trivial and minus creatures are not compared.
Compare.RANKS = { normal = 0, elite = 1, rareelite = 2, worldboss = 3, rare = 4 }
Compare.RANK_NAMES = { [0] = 'normal', [1] = 'elite', [2] = 'rareelite', [3] = 'worldboss', [4] = 'rare' }

Compare.LABELS = { loot = 'Loot', npcs = 'NPCs', vendors = 'Vendors and trainers', entities = 'Entities',
    quests = 'Quests', areas = 'Areas', skills = 'Professions', recipes = 'Recipes', maps = 'Maps' }

local NO_BASELINE = 'No baseline in the game for this category without the Classic data of the module. It is compared offline with the catalogue files.'

local sortedKeys = ns.Util.SortedKeys

-- A vendor price or a training cost may be lower than the baseline by the reputation discount (up to 20 percent at
-- Exalted, 10 at Honored), never higher.
function Compare.WithinDiscount(observed, base)
    return observed <= base * 1.001 and observed >= base * 0.8 - 0.5
end

-- Creatures that take the level of whoever summons them (totems, wards, minions, warlock demons): their level says
-- nothing about WoW Forever, so it is not compared.
Compare.SUMMON_FAMILIES = { Imp = true, Voidwalker = true, Succubus = true, Felhunter = true, Felguard = true }
function Compare.Summoned(record, classicName)
    if record.creatureType == 'Totem' or Compare.SUMMON_FAMILIES[record.family] then return true end
    for _, name in ipairs({ record.name, classicName }) do
        if type(name) == 'string' and (name:find('Totem', 1, true) or name:find(' Minion$') or name:find(' Ward$')) then
            return true
        end
    end
    return false
end

-- A placeholder name ("Unknown") is no name, so it is never compared (see ns.RealName in Core/Api.lua).
function Compare.RealName(name) return ns.RealName(name) end

local function classifyLoot(key, record, baseline)
    if baseline.item(key) then return 'unchanged', 'In the installed catalogue.', {} end
    if not baseline.classicLoaded then
        return 'new', 'Not in the installed catalogue modules (the catalogue is not complete).', {}
    end
    local classic = baseline.classicItem(key)
    if not classic then return 'new', 'Not in the Classic item data: an item of WoW Forever\'s own.', {} end
    -- a random suffix (Carving Knife of Arcane Protection) is the same item
    if type(record.name) == 'string' and record.name ~= classic[1] and record.name:sub(1, #classic[1] + 4) ~= classic[1] .. ' of ' then
        return 'different', 'The name differs from the Classic item data.', { { field = 'name', baseline = classic[1], observed = record.name } }
    end
    return 'unchanged', 'A Classic item, outside the material catalogue.', {}
end

local function classifyNpc(key, record, baseline)
    local seed = baseline.npc(key)
    if not seed then
        if not baseline.classicLoaded then
            return 'unbaselined', 'The NPC seed holds only profession trainers and recipe vendors; see vendors and trainers.', {}
        end
        local classic = baseline.classicCreature(key)
        if not classic then
            if record.classification == 'rare' or record.classification == 'rareelite' then
                return 'new', 'A rare NPC that is not in the Classic creature data: one of WoW Forever\'s own.', {}
            end
            return 'new', 'Not in the Classic creature data: an NPC of WoW Forever\'s own.', {}
        end
        local details = {}
        local name = Compare.RealName(record.name)
        if name and name ~= classic[1] then
            details[#details + 1] = { field = 'name', baseline = classic[1], observed = name }
        end
        -- a level outside the Classic range (0 there means not set)
        local low, high = classic[2], classic[3]
        if type(record.minLevel) == 'number' and low and low > 0 and high and high > 0 and not Compare.Summoned(record, classic[1])
            and (record.minLevel < low or (record.maxLevel or record.minLevel) > high) then
            details[#details + 1] = { field = 'level', baseline = low == high and tostring(low) or (low .. '-' .. high),
                observed = record.minLevel == record.maxLevel and tostring(record.minLevel) or (record.minLevel .. '-' .. record.maxLevel) }
        end
        -- the rank: a creature that became rare (or stopped being rare), elite or a boss
        local observedRank = Compare.RANKS[record.classification]
        if observedRank and observedRank ~= (classic[4] or 0) then
            details[#details + 1] = { field = 'rank', baseline = Compare.RANK_NAMES[classic[4] or 0], observed = record.classification }
        end
        if #details > 0 then return 'different', 'The name, the level or the rank (rare, elite) differs from the Classic creature data.', details end
        return 'unchanged', 'In the Classic creature data.', details
    end
    local details = {}
    local name = Compare.RealName(record.name)
    if name and seed.n and name ~= seed.n then
        details[#details + 1] = { field = 'name', baseline = seed.n, observed = name }
    end
    if #details > 0 then return 'different', 'The name differs from the seed.', details end
    return 'unchanged', 'In the NPC seed.', details
end

-- Goods against what the NPC sells in the Classic data: items it did not sell, items it no longer sells, and a price
-- outside the Classic buy price with the reputation discounts (up to 20 percent less).
local function classicGoods(key, goods, baseline)
    local list = baseline.classicVendor(key)
    if not list then
        return 'new', 'Sells goods, but sells nothing in the Classic data: a vendor of WoW Forever\'s own.', {}
    end
    local details, sold = {}, {}
    for _, entry in ipairs(list) do
        -- a negative ID is limited or conditional in Classic: it can be sold out, so its absence says nothing
        local itemID = math.abs(entry)
        sold[itemID] = true
        if entry > 0 and not goods[itemID] then details[#details + 1] = { field = 'notOfferedClassic', itemID = itemID } end
    end
    for _, itemID in ipairs(sortedKeys(goods)) do
        if not sold[itemID] then details[#details + 1] = { field = 'notInClassic', itemID = itemID } end
        local item, classic = goods[itemID], baseline.classicItem(itemID)
        local base = classic and classic[2]
        if item.price and base and base > 0 then
            -- per item: Classic prices a stack of classic[3] items, the vendor a stack of item.stack
            local unit = base / (classic[3] or 1)
            local seen = item.price / (type(item.stack) == 'number' and item.stack > 0 and item.stack or 1)
            if not Compare.WithinDiscount(seen, unit) then
                details[#details + 1] = { field = 'classicPrice', itemID = itemID, baseline = base, observed = item.price,
                    count = classic[3], stack = item.stack }
            end
        end
    end
    if #details > 0 then return 'different', 'The goods differ from the Classic data.', details end
    return 'unchanged', 'Sells what it sold in the Classic data, at Classic prices.', details
end

local function classifyVendor(key, record, baseline)
    local goods, taught = record.goods or {}, record.taught or {}
    local seed = baseline.npc(key)
    if not seed and baseline.classicLoaded and next(goods) then return classicGoods(key, goods, baseline) end
    if not seed then
        for _, row in pairs(taught) do
            if row.skillName and baseline.professions[row.skillName] then
                return 'new', 'A profession trainer that is not in the NPC seed.', {}
            end
        end
        return 'unbaselined', 'Goods and lessons of this NPC have no baseline in the seed.', {}
    end
    local details = {}
    if seed.v and next(goods) then
        for _, row in ipairs(seed.v) do
            local item = goods[row[1]]
            if not item then
                details[#details + 1] = { field = 'notOffered', itemID = row[1] }
            elseif row[3] and row[3] > 0 and item.price and not Compare.WithinDiscount(item.price, row[3]) then
                details[#details + 1] = { field = 'price', itemID = row[1], baseline = row[3], observed = item.price }
            end
        end
    end
    if seed.t and next(taught) then
        local byName = {}
        for _, row in ipairs(seed.t) do byName[row[2]] = row end
        for _, name in ipairs(sortedKeys(taught)) do
            local row, seeded = taught[name], byName[name]
            if not seeded then
                if row.skillName and baseline.professions[row.skillName] then
                    details[#details + 1] = { field = 'notInSeed', name = name }
                end
            else
                local base = seeded[3]
                if row.cost and row.cost ~= base
                    and not (type(base) == 'number' and base > 0 and Compare.WithinDiscount(row.cost, base)) then
                    details[#details + 1] = { field = 'cost', name = name, baseline = seeded[3], observed = row.cost }
                end
                if row.skillRank and seeded[4] > 0 and row.skillRank ~= seeded[4] then
                    details[#details + 1] = { field = 'skill', name = name, baseline = seeded[4], observed = row.skillRank }
                end
            end
        end
        for _, row in ipairs(seed.t) do
            if not taught[row[2]] then details[#details + 1] = { field = 'notTaught', name = row[2] } end
        end
    end
    if #details > 0 then return 'different', 'Goods or lessons differ from the NPC seed.', details end
    return 'unchanged', 'Equal to the NPC seed in everything compared.', details
end

local function classifySkill(key, _, baseline)
    if baseline.professions[key] then return 'unchanged', 'One of the known professions.', {} end
    return 'new', 'Not one of the twelve known professions.', {}
end

local function normalize(name) return (tostring(name):lower():gsub('%s+', '')) end

-- Recipes against the recipe books of the installed profession modules (every recipe of a profession with its
-- product and reagents). A profession the catalogue does not cover (Poisons) or whose module is not installed has no
-- baseline. Skinning, Fishing and Herbalism had no recipes in Classic at all, so every recipe of theirs is new. An
-- observed reagent slot lists the items that may fill it, so a slot matches when one of them does.
Compare.NO_CLASSIC_RECIPES = { skinning = true, fishing = true, herbalism = true }
local function classifyRecipe(key, record, baseline)
    local profession = record.profession
    local seed = baseline.recipe(key)
    if not seed then
        if type(profession) == 'string' and Compare.NO_CLASSIC_RECIPES[normalize(profession)] then
            return 'new', 'Classic had no recipes for this profession: one of WoW Forever\'s own.', {}
        end
        if type(profession) == 'string' and not baseline.recipeProfession(profession) then
            return 'unbaselined', 'The catalogue has no recipe book for this profession (not covered or not installed).', {}
        end
        return 'new', 'Not in the recipe book of the installed profession module.', {}
    end
    local details = {}
    if type(profession) == 'string' and seed.profession and normalize(profession) ~= normalize(seed.profession) then
        details[#details + 1] = { field = 'profession', baseline = seed.profession, observed = profession }
    end
    if type(record.outputItemID) == 'number' and seed.product and record.outputItemID ~= seed.product then
        details[#details + 1] = { field = 'output', baseline = seed.product, observed = record.outputItemID }
    end
    if type(record.reagents) == 'table' and #record.reagents > 0 and type(seed.reagents) == 'table' and #seed.reagents > 0 then
        local base, observed, unmatched = {}, {}, false
        for _, r in ipairs(seed.reagents) do base[r[1] .. 'x' .. r[2]] = r end
        for _, slot in ipairs(record.reagents) do
            local matched = false
            for _, item in ipairs(type(slot.items) == 'table' and slot.items or {}) do
                observed[item .. 'x' .. tostring(slot.quantity)] = { item, slot.quantity }
                if base[item .. 'x' .. tostring(slot.quantity)] then matched = true end
            end
            if not matched then unmatched = true end
        end
        local missing = false
        for pair in pairs(base) do if not observed[pair] then missing = true end end
        if missing or unmatched then
            local function list(set)
                local out = {}
                for _, r in pairs(set) do out[#out + 1] = { r[1], r[2] } end
                table.sort(out, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return (a[2] or 0) < (b[2] or 0) end)
                return out
            end
            details[#details + 1] = { field = 'reagent', baseline = list(base), observed = list(observed) }
        end
    end
    if #details > 0 then return 'different', 'The profession, the product or the reagents differ from the catalogue.', details end
    return 'unchanged', 'In the recipe book of the installed profession module.', {}
end

local function unbaselined() return 'unbaselined', NO_BASELINE, {} end

-- Areas against the zone and subzone names of the Classic Era client (AreaTable) and its zone maps (UiMap).
local function classifyArea(key, record, baseline)
    if not baseline.classicMapsLoaded then return unbaselined() end
    local unknown = {}
    for _, field in ipairs({ 'realZone', 'zone', 'subZone', 'instanceName' }) do
        local name = record[field]
        if type(name) == 'string' and name ~= '' and not baseline.classicArea(name) then
            local listed = false
            for _, d in ipairs(unknown) do if d.observed == name then listed = true end end
            if not listed then unknown[#unknown + 1] = { field = 'areaName', observed = name } end
        end
    end
    local outside = record.instanceType == nil or record.instanceType == 'none' or record.instanceType == ''
    if outside and type(record.mapID) == 'number' and record.mapID > 0 and not baseline.classicMap(record.mapID) then
        unknown[#unknown + 1] = { field = 'mapID', observed = record.mapID }
    end
    if #unknown > 0 then return 'new', 'A zone, subzone or map that the Classic Era client does not have.', unknown end
    return 'unchanged', 'Every name is a zone or subzone of the Classic Era client.', {}
end

-- Maps of the map scan against the Classic Era UiMap table. Classic Era has only the world, continent and zone maps,
-- so a dungeon or micro map has nothing to compare with.
local function classifyMap(key, record, baseline)
    if not baseline.classicMapsLoaded then return unbaselined() end
    if type(record.mapType) == 'number' and record.mapType > 3 then
        return 'unbaselined', 'Classic Era has no dungeon or micro maps to compare this map with.', {}
    end
    local classic = baseline.classicMap(key)
    if not classic then return 'new', 'A world, continent or zone map that the Classic Era client does not have.', {} end
    if type(record.name) == 'string' and record.name ~= classic then
        return 'different', 'The name differs from the Classic Era map.', { { field = 'name', baseline = classic, observed = record.name } }
    end
    return 'unchanged', 'A map of the Classic Era client.', {}
end

-- Game objects (Entities, keyed GameObject:ID) against the Classic object data.
local function classifyEntity(key, record, baseline)
    if not baseline.classicLoaded then return unbaselined() end
    local id = type(key) == 'string' and tonumber(key:match('^GameObject:(%d+)$')) or nil
    if not id then return unbaselined() end
    local classic = baseline.classicObject(id)
    if not classic then return 'new', 'Not in the Classic object data: an object of WoW Forever\'s own.', {} end
    if type(record.name) == 'string' and record.name ~= classic then
        return 'different', 'The name differs from the Classic object data.', { { field = 'name', baseline = classic, observed = record.name } }
    end
    return 'unchanged', 'In the Classic object data.', {}
end

-- A giver or taker key of the observations (Creature:ID, GameObject:ID) as the quest database writes it: creatures
-- with positive IDs, objects with negative ones.
local function seedID(key)
    if type(key) ~= 'string' then return nil end
    local kind, id = key:match('^(%a+):(%d+)$')
    id = tonumber(id)
    if not id then return nil end
    return kind == 'GameObject' and -id or id
end

local function listed(list, id)
    for _, value in ipairs(type(list) == 'table' and list or {}) do if value == id then return true end end
    return false
end

-- Quests against the Classic quest database of the Quests module: a quest it does not hold is WoW Forever's own (new);
-- a giver or a taker the database does not name for that quest is a difference.
local function classifyQuest(key, record, baseline)
    if not baseline.questsLoaded then
        return 'unbaselined', 'Install the Quests module (TitanGatheredForever_Quests) to compare quests with its Classic quest database.', {}
    end
    local seed = baseline.quest(key)
    if not seed then return 'new', 'Not in the Classic quest database: a quest of WoW Forever\'s own.', {} end
    local details = {}
    for _, side in ipairs({ { 'giver', 3 }, { 'taker', 4 } }) do
        local id = seedID(record[side[1]])
        if id and type(seed[side[2]]) == 'table' and #seed[side[2]] > 0 and not listed(seed[side[2]], id) then
            details[#details + 1] = { field = side[1], baseline = seed[side[2]], observed = record[side[1]] }
        end
    end
    if #details > 0 then return 'different', 'The giver or the taker differs from the Classic quest database.', details end
    return 'unchanged', 'In the Classic quest database, with the same giver and taker as far as observed.', details
end

local CLASSIFIERS = { loot = classifyLoot, npcs = classifyNpc, vendors = classifyVendor, skills = classifySkill,
    areas = classifyArea, quests = classifyQuest, entities = classifyEntity, recipes = classifyRecipe, maps = classifyMap }

-- The readable name of an area record: the instance, or the zone and the subzone (the key is a long text with bars).
function Compare.AreaName(record, key)
    if record.instanceName and record.instanceName ~= '' then return record.instanceName end
    local zone = record.zone ~= '' and record.zone or record.realZone
    local sub = record.subZone
    if zone and zone ~= '' and sub and sub ~= '' and sub ~= zone then return zone .. ' / ' .. sub end
    if zone and zone ~= '' then return zone end
    if sub and sub ~= '' then return sub end
    return type(key) == 'string' and key or nil
end

-- One row for one observed record.
function Compare.Classify(category, key, record, baseline, db)
    local state, why, details = CLASSIFIERS[category](key, record, baseline)
    local name = record.name or record.title or (type(key) == 'string' and key) or nil
    if category == 'areas' then name = Compare.AreaName(record, key) end
    if category == 'vendors' and db and db.data.npcs[key] then name = db.data.npcs[key].name or name end
    return {
        category = category, key = key, name = name, mapID = record.mapID, state = state, why = why, details = details,
        differences = #details, seen = record.seen, first = record.first, last = record.last,
        firstBuild = record.firstBuild, lastBuild = record.lastBuild,
        -- not seen again on the client build of this comparison (it may have changed since)
        otherBuild = baseline.clientBuild ~= nil and record.lastBuild ~= nil and record.lastBuild ~= baseline.clientBuild,
        severalBuilds = record.firstBuild ~= nil and record.lastBuild ~= nil and record.firstBuild ~= record.lastBuild,
    }
end

function Compare.NewResults()
    local results = { rows = {}, counts = {}, totals = { new = 0, different = 0, unchanged = 0, unbaselined = 0, total = 0, otherBuild = 0 } }
    for _, category in ipairs(ns.Database.CATEGORIES) do
        results.rows[category] = {}
        results.counts[category] = { new = 0, different = 0, unchanged = 0, unbaselined = 0, total = 0, otherBuild = 0 }
    end
    return results
end

function Compare.Add(results, row)
    local rows = results.rows[row.category]
    rows[#rows + 1] = row
    for _, tally in ipairs({ results.counts[row.category], results.totals }) do
        tally[row.state] = tally[row.state] + 1
        tally.total = tally.total + 1
        if row.otherBuild then tally.otherBuild = tally.otherBuild + 1 end
    end
end

-- Keys of the baseline that no observation touched: seed NPCs (met as an NPC or as a vendor) and catalogue items
-- (never in a loot window). Other categories have nothing to list.
function Compare.NotSeen(db, baseline, category)
    local keys = {}
    if category == 'npcs' then
        for id in pairs(baseline.npcs()) do
            if not db.data.npcs[id] and not db.data.vendors[id] then keys[#keys + 1] = id end
        end
    elseif category == 'loot' then
        for id in pairs(baseline.items()) do
            if not db.data.loot[id] then keys[#keys + 1] = id end
        end
    end
    table.sort(keys)
    return keys
end

function Compare.Finalize(results, db, baseline)
    results.notSeen = { npcs = #Compare.NotSeen(db, baseline, 'npcs'), items = #Compare.NotSeen(db, baseline, 'loot') }
    return results
end

-- The whole comparison at once (the operation below does the same in steps).
function Compare.Run(db, baseline)
    local results = Compare.NewResults()
    for _, category in ipairs(ns.Database.CATEGORIES) do
        for _, key in ipairs(sortedKeys(db.data[category])) do
            Compare.Add(results, Compare.Classify(category, key, db.data[category][key], baseline, db))
        end
    end
    return Compare.Finalize(results, db, baseline)
end

local function copy(value)
    if type(value) ~= 'table' then return value end
    local result = {}
    for key, inner in pairs(value) do result[key] = copy(inner) end
    return result
end

-- Only the counts are saved; the rows are rebuilt by the next comparison.
local function save(results, db, baseline)
    db.compare = { ranAt = ns.env.now(), baselineVersion = baseline.version, targetBuild = baseline.build,
        clientBuild = ns.state.build, modules = copy(baseline.modules), counts = copy(results.counts),
        totals = copy(results.totals), notSeen = copy(results.notSeen) }
end

local function report(results, baseline)
    local Text = ns.Text
    ns.Print(Text.Label('Comparison against Titan Gathered Forever ') .. Text.Value(baseline.version or 'n/a')
        .. Text.Label(' (target build ') .. Text.Value(baseline.build or 'n/a') .. Text.Label(', client build ')
        .. Text.Value(ns.state.build or 'n/a') .. Text.Label('):'))
    for _, category in ipairs(ns.Database.CATEGORIES) do
        local counts = results.counts[category]
        if counts.total > 0 then
            ns.Print(Text.Value(Compare.LABELS[category]) .. Text.Label(': ') .. Text.Value(counts.new) .. Text.Label(' new, ')
                .. Text.Value(counts.different) .. Text.Label(' different, ') .. Text.Value(counts.unchanged)
                .. Text.Label(' unchanged, ') .. Text.Value(counts.unbaselined) .. Text.Label(' without baseline'))
        end
    end
    ns.Print(Text.Label('Not seen: ') .. Text.Value(results.notSeen.npcs) .. Text.Label(' seed NPCs and ')
        .. Text.Value(results.notSeen.items) .. Text.Label(' catalogue items.'))
end

-- The comparison as an operation for the runner: one phase per category, one record per step.
function Compare.Spec(db, baseline)
    local results = Compare.NewResults()
    local phases = {}
    for _, category in ipairs(ns.Database.CATEGORIES) do
        local keys
        phases[#phases + 1] = {
            label = Compare.LABELS[category],
            total = function() keys = sortedKeys(db.data[category]); return #keys end,
            step = function(index)
                local key = keys[index]
                Compare.Add(results, Compare.Classify(category, key, db.data[category][key], baseline, db))
            end,
        }
    end
    return {
        name = 'Comparison', phases = phases,
        onFinish = function()
            Compare.Finalize(results, db, baseline)
            ns.results = results
            save(results, db, baseline)
            report(results, baseline)
            if ns.Stats then ns.Stats.Refresh() end
            if ns.Window and ns.Window.window and ns.Window.window:IsShown() then pcall(ns.Window.Refresh) end
        end,
    }
end
