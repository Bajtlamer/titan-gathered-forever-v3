-- Titan Gathered Forever: Discovery, milestone 4: the comparison of observations with the baseline.
local FOLDER = 'TitanGatheredForever_Discovery'
local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end
local function has(text, part) assert(tostring(text):find(part, 1, true), 'missing "' .. part .. '" in: ' .. tostring(text)) end

local function readAll(path)
    local file = assert(io.open(path, 'r')); local text = file:read('*a'); file:close(); return text
end
local function manifestFiles()
    local files = {}
    for line in readAll(FOLDER .. '/' .. FOLDER .. '.toc'):gmatch('[^\r\n]+') do
        if line:match('%.lua$') then files[#files + 1] = (line:gsub('\\', '/')) end
    end
    return files
end
local styleStub = dofile('tests/style_stub.lua')

-- A small stand-in for the core: a catalogue with two items, a seed with a trainer and a vendor.
local function fakeCore()
    local core = { Style = {} }
    styleStub(core.Style)
    core.Items = { [765] = { professions = { 'Herbs' } }, [2770] = { professions = { 'Mining' } }, [4603] = { professions = { 'Cooking' } } }
    core.Catalog = { Get = function(id) return core.Items[id] end, Modules = function() return { { id = 'Herbalism' }, { id = 'Mining' } } end }
    core.NpcSeed = { npcs = {
        [223] = { n = 'Dan Golthas', m = 0, x = 1, y = 2, p = 'Leatherworking',
            t = { { 2338, 'Handstitched Leather Pants', 50, 15, 0 }, { 3782, 'Handstitched Leather Belt', 75, 25, 0 } } },
        [340] = { n = 'Kendor Kabonka', m = 0, x = 3, y = 4, v = { { 728, 'Cooking', 200, 75 }, { 2697, 'Cooking', 400, 50 } } },
        [999] = { n = 'Never Met', m = 0, x = 5, y = 6, v = { { 1, 'Cooking', 10, 1 } } },
    } }
    core.DataMetadata = { targetBuild = '70790' }
    return core
end

local function load(withCore)
    _G.TitanGatheredForeverV3 = withCore == false and { Style = {} } or fakeCore()
    styleStub(_G.TitanGatheredForeverV3.Style)
    local ns = { printed = {} }
    for _, file in ipairs(manifestFiles()) do
        if file ~= 'Start.lua' then assert(loadfile(FOLDER .. '/' .. file))(FOLDER, ns) end
    end
    ns.Print = function(message) ns.printed[#ns.printed + 1] = message end
    local clock = { ms = 0 }
    ns.clock = clock
    ns.env = { now = function() return 5000 end, build = function() return '1.60.1', '70862', 'Nov 3 2026', 16001 end,
        date = function() return 'D' end, coreVersion = function() return '0.5.108' end, moduleVersion = '0.1.0',
        clock = function() return clock.ms end, inCombat = function() return false end }
    ns.db = ns.Database.Init(nil, '0.1.0', 1000)
    ns.runtime = {}
    ns.state.build = '70862'
    return ns
end

local function plain(text) return (tostring(text):gsub('|cgold', ''):gsub('|cwhite', ''):gsub('|cgreen', ''):gsub('|r', '')) end
local function printed(ns)
    local lines = {}
    for _, line in ipairs(ns.printed) do lines[#lines + 1] = plain(line) end
    return table.concat(lines, '\n')
end

local function baselineOf(ns) return assert(ns.Baseline.FromCore()) end

test('the baseline reads the catalogue, the NPC seed, the professions, the target build and the modules from the core', function()
    local ns = load()
    local baseline = baselineOf(ns)
    eq(baseline.item(765), true); eq(baseline.item(1), false)
    eq(baseline.npc(223).n, 'Dan Golthas'); eq(baseline.npc(1), nil)
    eq(baseline.professions['Mining'], true); eq(baseline.professions['First Aid'], true); eq(baseline.professions['Herbalism'], true)
    eq(baseline.professions['Inscription'], nil)
    eq(baseline.build, '70790'); eq(baseline.version, '0.5.108')
    eq(table.concat(baseline.modules, ','), 'Herbalism,Mining')
end)

test('without the core there is no baseline and the reason says so', function()
    local ns = load(false)
    local baseline, reason = ns.Baseline.FromCore()
    eq(baseline, nil); has(reason, 'core')
    _G.TitanGatheredForeverV3 = nil
    baseline, reason = ns.Baseline.FromCore()
    eq(baseline, nil); has(reason, 'core')
end)

test('loot is new when the item is not in the installed catalogue and unchanged when it is', function()
    local ns = load(); ns.ClassicSeed = nil; local baseline = baselineOf(ns)
    local known = ns.Compare.Classify('loot', 765, { name = 'Silverleaf', seen = 3, firstBuild = '70862', lastBuild = '70862' }, baseline)
    eq(known.state, 'unchanged'); eq(known.name, 'Silverleaf'); eq(known.seen, 3); eq(known.category, 'loot'); eq(known.key, 765)
    local new = ns.Compare.Classify('loot', 12345, { name = 'Strange Herb', seen = 1 }, baseline)
    eq(new.state, 'new'); has(new.why, 'catalogue')
end)

test('an NPC in the seed is unchanged or different by name; one outside the seed has no baseline', function()
    local ns = load(); ns.ClassicSeed = nil; local baseline = baselineOf(ns)
    eq(ns.Compare.Classify('npcs', 223, { name = 'Dan Golthas' }, baseline).state, 'unchanged')
    local different = ns.Compare.Classify('npcs', 223, { name = 'Dan Golthas the Elder' }, baseline)
    eq(different.state, 'different'); eq(#different.details, 1); eq(different.details[1].field, 'name')
    eq(different.details[1].baseline, 'Dan Golthas'); eq(different.details[1].observed, 'Dan Golthas the Elder')
    local outside = ns.Compare.Classify('npcs', 777, { name = 'Hogger', services = { vendor = 1 } }, baseline)
    eq(outside.state, 'unbaselined'); has(outside.why, 'seed')
end)

test('vendor goods are compared with the seed by price and by what is offered', function()
    local ns = load(); local baseline = baselineOf(ns)
    local same = ns.Compare.Classify('vendors', 340, { goods = { [728] = { price = 200 }, [2697] = { price = 400 } }, taught = {} }, baseline)
    eq(same.state, 'unchanged')
    local row = ns.Compare.Classify('vendors', 340, { goods = { [728] = { price = 250 } }, taught = {} }, baseline)
    eq(row.state, 'different'); eq(#row.details, 2)
    eq(row.details[1].field, 'price'); eq(row.details[1].itemID, 728); eq(row.details[1].baseline, 200); eq(row.details[1].observed, 250)
    eq(row.details[2].field, 'notOffered'); eq(row.details[2].itemID, 2697)
end)

test('a price or a training cost lowered by a reputation discount is not a difference', function()
    local ns = load(); local baseline = baselineOf(ns)
    -- Honored (10 %) and Exalted (20 %) discounts of the seed prices 200 and 400
    eq(ns.Compare.Classify('vendors', 340, { goods = { [728] = { price = 180 }, [2697] = { price = 320 } }, taught = {} }, baseline).state, 'unchanged')
    -- more than 20 % lower, or any higher price, still differs
    eq(ns.Compare.Classify('vendors', 340, { goods = { [728] = { price = 150 }, [2697] = { price = 400 } }, taught = {} }, baseline).state, 'different')
    local taught = { ['Handstitched Leather Pants'] = { cost = 45, skillName = 'Leatherworking', skillRank = 15 },
        ['Handstitched Leather Belt'] = { cost = 68, skillName = 'Leatherworking', skillRank = 25 } }
    eq(ns.Compare.Classify('vendors', 223, { goods = {}, taught = taught }, baseline).state, 'unchanged')
    eq(ns.Compare.WithinDiscount(100, 100), true); eq(ns.Compare.WithinDiscount(80, 100), true)
    eq(ns.Compare.WithinDiscount(79, 100), false); eq(ns.Compare.WithinDiscount(101, 100), false)
end)

test('totems, wards, minions and warlock demons are not compared by level', function()
    local ns = load()
    eq(ns.Compare.Summoned({ creatureType = 'Totem', name = 'Searing Totem II' }), true)
    eq(ns.Compare.Summoned({ name = 'Healing Ward' }), true)
    eq(ns.Compare.Summoned({ name = 'Imp Minion', family = 'Imp' }), true)
    eq(ns.Compare.Summoned({ name = 'Voidwalker', family = 'Voidwalker' }), true)
    eq(ns.Compare.Summoned({ name = 'Kobold Vermin', creatureType = 'Humanoid' }), false)
    eq(ns.Compare.Summoned({ name = 'Timber Wolf', family = 'Wolf' }), false)
end)

test('a vendor window that was never read as a vendor is not compared as one', function()
    local ns = load(); local baseline = baselineOf(ns)
    eq(ns.Compare.Classify('vendors', 340, { goods = {}, taught = {} }, baseline).state, 'unchanged')
end)

test('trainer lessons are compared with the seed by cost, requirement and by what is taught', function()
    local ns = load(); local baseline = baselineOf(ns)
    local taught = { ['Handstitched Leather Pants'] = { cost = 50, skillName = 'Leatherworking', skillRank = 15 },
        ['Handstitched Leather Belt'] = { cost = 75, skillName = 'Leatherworking', skillRank = 25 } }
    eq(ns.Compare.Classify('vendors', 223, { goods = {}, taught = taught }, baseline).state, 'unchanged')
    taught['Handstitched Leather Belt'].cost = 90
    taught['Handstitched Leather Vest'] = { cost = 10, skillName = 'Leatherworking', skillRank = 5 }
    local row = ns.Compare.Classify('vendors', 223, { goods = {}, taught = taught }, baseline)
    eq(row.state, 'different')
    local fields = {}
    for _, detail in ipairs(row.details) do fields[#fields + 1] = detail.field .. ':' .. tostring(detail.name) end
    eq(table.concat(fields, ','), 'cost:Handstitched Leather Belt,notInSeed:Handstitched Leather Vest')
end)

test('a profession trainer outside the seed is new; other goods and lessons have no baseline', function()
    local ns = load(); ns.ClassicSeed = nil; local baseline = baselineOf(ns)
    local trainer = ns.Compare.Classify('vendors', 5000, { goods = {}, taught = { Smelting = { cost = 5, skillName = 'Mining', skillRank = 1 } } }, baseline)
    eq(trainer.state, 'new'); has(trainer.why, 'seed')
    local other = ns.Compare.Classify('vendors', 5001, { goods = { [1] = { price = 1 } }, taught = {} }, baseline)
    eq(other.state, 'unbaselined')
end)

test('a profession is new when it is not one of the twelve known ones', function()
    local ns = load(); local baseline = baselineOf(ns)
    eq(ns.Compare.Classify('skills', 'Mining', { rank = 5 }, baseline).state, 'unchanged')
    eq(ns.Compare.Classify('skills', 'First Aid', { rank = 5 }, baseline).state, 'unchanged')
    local new = ns.Compare.Classify('skills', 'Inscription', { rank = 1 }, baseline)
    eq(new.state, 'new'); has(new.why, 'twelve')
end)

test('areas and entities have no baseline in the game and say so; quests need the Quests module', function()
    local ns = load(); local baseline = baselineOf(ns)
    ns.ClassicSeed = nil; baseline = baselineOf(ns)                 -- without the Classic data of the module
    for _, category in ipairs({ 'areas', 'entities' }) do
        local row = ns.Compare.Classify(category, 'x', { title = 'A', seen = 1 }, baseline)
        eq(row.state, 'unbaselined'); has(row.why, 'offline')
    end
    local quest = ns.Compare.Classify('quests', 86614, { title = 'Silver of the Waves', seen = 1 }, baseline)
    eq(quest.state, 'unbaselined'); has(quest.why, 'Quests module')
end)

test('quests are compared with the Classic quest database: new, different giver or taker, unchanged', function()
    local ns = load()
    _G.TitanGatheredForeverV3.QuestSeed = { quests = { [416] = { 10, 8, { 1682 }, { 1682 } }, [1054] = { 20, 18, { 3691 }, { -1234 } } } }
    local baseline = baselineOf(ns)
    eq(baseline.questsLoaded, true)
    local own = ns.Compare.Classify('quests', 86614, { title = 'Silver of the Waves', giver = 'GameObject:665289', seen = 1 }, baseline)
    eq(own.state, 'new'); has(own.why, "WoW Forever's own")
    local same = ns.Compare.Classify('quests', 416, { title = 'Rat Catching', giver = 'Creature:1682', taker = 'Creature:1682' }, baseline)
    eq(same.state, 'unchanged')
    local moved = ns.Compare.Classify('quests', 1054, { title = 'Culling the Threat', giver = 'Creature:3691', taker = 'Creature:5000' }, baseline)
    eq(moved.state, 'different'); eq(moved.details[1].field, 'taker'); eq(moved.details[1].observed, 'Creature:5000')
    local object = ns.Compare.Classify('quests', 1054, { title = 'Culling the Threat', taker = 'GameObject:1234' }, baseline)
    eq(object.state, 'unchanged')                                            -- an object taker matches its negative ID
    _G.TitanGatheredForeverV3.QuestSeed = nil
end)

test('a row says when it was last seen on another build than the current client and on more than one build', function()
    local ns = load(); local baseline = baselineOf(ns)
    baseline.clientBuild = '70790'
    local other = ns.Compare.Classify('loot', 12345, { firstBuild = '70862', lastBuild = '70862' }, baseline)
    eq(other.otherBuild, true); eq(other.severalBuilds, false)
    local same = ns.Compare.Classify('loot', 12345, { firstBuild = '70790', lastBuild = '70790' }, baseline)
    eq(same.otherBuild, false)
    local several = ns.Compare.Classify('loot', 12345, { firstBuild = '70790', lastBuild = '70862' }, baseline)
    eq(several.severalBuilds, true); eq(several.otherBuild, true)
    baseline.clientBuild = nil
    eq(ns.Compare.Classify('loot', 12345, { firstBuild = '1', lastBuild = '1' }, baseline).otherBuild, false)
end)

local function populated(ns)
    local data = ns.db.data
    data.loot[765] = { name = 'Silverleaf', seen = 2, firstBuild = '70862', lastBuild = '70862' }
    data.loot[12345] = { name = 'Strange Herb', seen = 1 }
    data.npcs[223] = { name = 'Dan Golthas' }
    data.npcs[777] = { name = 'Hogger' }
    data.vendors[340] = { goods = { [728] = { price = 200 }, [2697] = { price = 400 } }, taught = {} }
    data.skills.Inscription = { rank = 1 }
    data.areas['1|A|A||'] = { zone = 'A' }
end

test('a run counts every category and lists the rows in a fixed order', function()
    local ns = load(); ns.ClassicSeed = nil; populated(ns)
    local results = ns.Compare.Run(ns.db, baselineOf(ns))
    eq(results.counts.loot.new, 1); eq(results.counts.loot.unchanged, 1); eq(results.counts.loot.total, 2)
    eq(results.counts.npcs.unchanged, 1); eq(results.counts.npcs.unbaselined, 1)
    eq(results.counts.vendors.unchanged, 1)
    eq(results.counts.skills.new, 1)
    eq(results.counts.areas.unbaselined, 1)
    eq(results.counts.quests.total, 0)
    eq(results.totals.new, 2); eq(results.totals.different, 0)
    eq(results.rows.loot[1].key, 765); eq(results.rows.loot[2].key, 12345)
end)

test('what the baseline holds and was never observed is counted and can be listed', function()
    local ns = load(); populated(ns)
    local baseline = baselineOf(ns)
    local results = ns.Compare.Run(ns.db, baseline)
    eq(results.notSeen.npcs, 1)                    -- 223 was met as an NPC, 340 as a vendor, only 999 never
    eq(results.notSeen.items, 2)                   -- of the three catalogue items only 765 was looted
end)

test('not seen lists the seed NPCs and catalogue items that no observation touched', function()
    local ns = load(); populated(ns)
    local baseline = baselineOf(ns)
    local npcs = ns.Compare.NotSeen(ns.db, baseline, 'npcs')
    eq(table.concat(npcs, ','), '999')
    local items = ns.Compare.NotSeen(ns.db, baseline, 'loot')
    eq(table.concat(items, ','), '2770,4603')
    eq(#ns.Compare.NotSeen(ns.db, baseline, 'areas'), 0)
end)

test('the compare operation shows its phases, fills the results and saves a summary', function()
    local ns = load(); ns.ClassicSeed = nil; populated(ns)
    local spec = ns.Compare.Spec(ns.db, baselineOf(ns))
    eq(ns.Runner.Start(spec), true)
    local guard = 0
    while ns.Runner.Active() do ns.Runner.Tick(); guard = guard + 1; assert(guard < 100) end
    local text = printed(ns)
    has(text, 'Comparison'); has(text, 'Loot'); has(text, 'Professions'); has(text, 'Finished')
    assert(ns.results and ns.results.counts.loot.new == 1)
    local saved = ns.db.compare
    eq(saved.ranAt, 5000); eq(saved.baselineVersion, '0.5.108'); eq(saved.targetBuild, '70790'); eq(saved.clientBuild, '70862')
    eq(saved.counts.loot.new, 1); eq(saved.totals.new, 2)
    eq(saved.rows, nil)                             -- only the counts are saved, the rows are rebuilt on demand
end)

test('an empty database still produces a summary', function()
    local ns = load()
    ns.Runner.Start(ns.Compare.Spec(ns.db, baselineOf(ns)))
    while ns.Runner.Active() do ns.Runner.Tick() end
    eq(ns.db.compare.totals.new, 0); eq(ns.results.counts.loot.total, 0)
end)

test('the compare command starts the operation, needs the core and the summary appears in the status', function()
    local without = load(false)
    without.Commands.Handle('compare')
    has(printed(without), 'core'); eq(without.Runner.Active(), false)
    local ns = load(); populated(ns)
    ns.Commands.Handle('compare')
    eq(ns.Runner.Active(), true); has(printed(ns), 'Comparison')
    local guard = 0
    while ns.Runner.Active() do ns.Runner.Tick(); guard = guard + 1; assert(guard < 100) end
    ns.printed = {}
    ns.Commands.Handle('status')
    has(printed(ns), 'Last comparison'); has(printed(ns), 'new')
    ns.printed = {}
    ns.Consent.Accept(ns.db, ns.runtime, 1)
    ns.Commands.Handle('help')
    has(printed(ns), '/tgfd compare')
end)

test('the Classic data of the module: NPCs, objects, items and vendor goods new or different against Classic', function()
    local ns = load()
    ns.ClassicSeed = { creatures = { [1684] = { 'Khara Deepwater', 20, 20 }, [500] = { 'Remy', 10, 12 } },
        objects = { [1617] = 'Silverleaf' }, items = { [6256] = { 'Fishing Pole', 23 }, [6529] = { 'Shiny Bauble', 100 },
            [5000] = { 'Old Name', 0 } },
        vendors = { [1684] = { 6256, 6529 } } }
    local baseline = baselineOf(ns)
    eq(baseline.classicLoaded, true)
    -- NPCs
    eq(ns.Compare.Classify('npcs', 1684, { name = 'Khara Deepwater', minLevel = 20, maxLevel = 20 }, baseline).state, 'unchanged')
    local own = ns.Compare.Classify('npcs', 267118, { name = 'Forever Fisher' }, baseline)
    eq(own.state, 'new'); has(own.why, "WoW Forever's own")
    local renamed = ns.Compare.Classify('npcs', 500, { name = 'Remy Two Times', minLevel = 15, maxLevel = 15 }, baseline)
    eq(renamed.state, 'different'); eq(renamed.details[1].field, 'name'); eq(renamed.details[2].field, 'level')
    eq(renamed.details[2].baseline, '10-12'); eq(renamed.details[2].observed, '15')
    -- objects
    eq(ns.Compare.Classify('entities', 'GameObject:1617', { name = 'Silverleaf' }, baseline).state, 'unchanged')
    eq(ns.Compare.Classify('entities', 'GameObject:665289', { name = 'Monogrammed Clip' }, baseline).state, 'new')
    eq(ns.Compare.Classify('entities', 'GameObject:1617', { name = 'Silver Leaf' }, baseline).state, 'different')
    -- loot outside the catalogue
    eq(ns.Compare.Classify('loot', 6529, { name = 'Shiny Bauble' }, baseline).state, 'unchanged')
    eq(ns.Compare.Classify('loot', 248682, { name = 'Forever Item' }, baseline).state, 'new')
    eq(ns.Compare.Classify('loot', 5000, { name = 'New Name' }, baseline).state, 'different')
    -- a vendor: Classic goods, a discount within 20 percent, a new item, a missing one, a price above Classic
    local same = ns.Compare.Classify('vendors', 1684, { goods = { [6256] = { price = 19 }, [6529] = { price = 100 } } }, baseline)
    eq(same.state, 'unchanged')
    local changed = ns.Compare.Classify('vendors', 1684, { goods = { [6256] = { price = 40 }, [7000] = { price = 5 } } }, baseline)
    eq(changed.state, 'different')
    local fields = {}
    for _, d in ipairs(changed.details) do fields[#fields + 1] = d.field end
    eq(table.concat(fields, ','), 'notOfferedClassic,classicPrice,notInClassic')
    eq(ns.Compare.Classify('vendors', 998, { goods = { [6256] = { price = 23 } } }, baseline).state, 'new')
end)

test('areas against the Classic Era client tables; rare and elite ranks against the Classic creature data', function()
    local ns = load()
    ns.ClassicSeed = { creatures = { [1756] = { 'Stormwind Royal Guard', 55, 55 }, [61] = { 'Thuros Lightfingers', 14, 14, 4 } },
        objects = {}, items = {}, vendors = {}, maps = { [1432] = 'Loch Modan', [1453] = 'Stormwind City' },
        areas = { ['Loch Modan'] = true, ['Thelsamar'] = true, ['Stormwind City'] = true }, clientBuild = '1.15.9.70576' }
    local baseline = baselineOf(ns)
    eq(ns.Compare.Classify('areas', 'k1', { mapID = 1432, zone = 'Loch Modan', subZone = 'Thelsamar' }, baseline).state, 'unchanged')
    local harbor = ns.Compare.Classify('areas', 'k2', { mapID = 1453, zone = 'Stormwind City', subZone = 'Stormwind Harbor' }, baseline)
    eq(harbor.state, 'new'); eq(harbor.details[1].observed, 'Stormwind Harbor')
    local skyborne = ns.Compare.Classify('areas', 'k3', { mapID = 2521, zone = 'Loch Modan' }, baseline)
    eq(skyborne.state, 'new'); eq(skyborne.details[1].field, 'mapID')
    eq(ns.Compare.Classify('areas', 'k4', { mapID = 1581, instanceType = 'party', instanceName = 'Stormwind City' }, baseline).state, 'unchanged')
    -- ranks
    local guard = ns.Compare.Classify('npcs', 1756, { name = 'Stormwind Royal Guard', classification = 'elite' }, baseline)
    eq(guard.state, 'different'); eq(guard.details[1].field, 'rank'); eq(guard.details[1].baseline, 'normal')
    eq(ns.Compare.Classify('npcs', 61, { name = 'Thuros Lightfingers', classification = 'rare' }, baseline).state, 'unchanged')
    local lost = ns.Compare.Classify('npcs', 61, { name = 'Thuros Lightfingers', classification = 'normal' }, baseline)
    eq(lost.state, 'different'); eq(lost.details[1].baseline, 'rare')
    local rare = ns.Compare.Classify('npcs', 270001, { name = 'Forever Rare', classification = 'rareelite' }, baseline)
    eq(rare.state, 'new'); has(rare.why, 'rare')
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS discovery compare ' .. #tests .. ' checks')
