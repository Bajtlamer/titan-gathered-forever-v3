-- Titan Gathered Forever: Discovery, milestone 6: the scans that only a /tgfd command starts (recipes and maps).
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

local function fakeCore()
    local core = { Style = {} }
    styleStub(core.Style)
    core.Items = {}
    -- core.Recipes holds only the recipes tied to gathered materials; the comparison must use the full books
    core.Recipes = { [2657] = { profession = 'Mining' } }
    local books = {
        Mining = { [2657] = { 2840, { { 2770, 1 } } } },
        Blacksmithing = { [3292] = { 3469, { { 2840, 2 } } } },
        FirstAid = { [7000] = { 1251, { { 2589, 1 } } } },
    }
    local labels = { Mining = 'Mining', Blacksmithing = 'Blacksmithing', FirstAid = 'First Aid' }
    local modules = { { id = 'Skinning', label = 'Skinning' } }
    for id, book in pairs(books) do modules[#modules + 1] = { id = id, label = labels[id], book = book } end
    core.Catalog = {
        Get = function(id) return core.Items[id] end,
        Modules = function() return modules end,
        Installed = function() return true end,
        Book = function()
            local result = {}
            for id, book in pairs(books) do
                for recipeID, r in pairs(book) do result[recipeID] = { r[1], id, r[2], labels[id] } end
            end
            return result
        end,
    }
    core.NpcSeed = { npcs = {} }
    core.DataMetadata = { targetBuild = '70790' }
    return core
end

local recipeTable = {
    [2657] = { recipeID = 2657, name = 'Smelt Copper', profession = 'Mining', professionID = 186, outputItemID = 2840, quantityMin = 1, quantityMax = 1,
        reagents = { { quantity = 1, items = { 2770 } } } },
    [9999] = { recipeID = 9999, name = 'Scribe Something', profession = 'Inscription', professionID = 773, parentProfessionID = 773,
        reagents = {} },
}

local function fakeApi(over)
    local api = {
        Now = function() return 1000 end,
        Build = function() return '1.60.1', '70862', 'Nov 3 2026', 16001 end,
        Locale = function() return 'enUS' end,
        Zone = function() return {} end, Position = function() return nil end, Unit = function() return nil end,
        Loot = function() return {} end, Merchant = function() return {} end, Trainer = function() return {} end,
        CanRepair = function() return false end, Quest = function() return nil end, QuestChoices = function() return {} end,
        Skills = function() return {} end,
        RecipeIDs = function() return { 2657, 9999, 12345 } end,
        Recipe = function(id) return recipeTable[id] end,
        Map = function(id)
            if id == 1 then return { id = 1, name = 'Kalimdor', mapType = 2, parentMapID = 0 } end
            if id == 5 then return { id = 5, name = 'Mount Hyjal', mapType = 3, parentMapID = 1 } end
            return nil
        end,
    }
    for key, value in pairs(over or {}) do api[key] = value end
    return api
end

local function load(over)
    _G.TitanGatheredForeverV3 = fakeCore()
    styleStub(_G.TitanGatheredForeverV3.Style)
    local ns = { printed = {} }
    for _, file in ipairs(manifestFiles()) do
        if file ~= 'Start.lua' then assert(loadfile(FOLDER .. '/' .. file))(FOLDER, ns) end
    end
    ns.Print = function(message) ns.printed[#ns.printed + 1] = message end
    ns.api = fakeApi(over)
    ns.env = { now = function() return 5000 end, build = ns.api.Build, date = function() return 'D' end,
        coreVersion = function() return '0.5.108' end, moduleVersion = '0.1.0',
        clock = function() return 0 end, inCombat = function() return false end }
    ns.db = ns.Database.Init(nil, '0.1.0', 1000)
    ns.runtime = {}
    ns.state.build = '70862'
    ns.frame = { RegisterEvent = function() end, UnregisterEvent = function() end }
    return ns
end

local function accepted(over)
    local ns = load(over)
    ns.Consent.Accept(ns.db, ns.runtime, 1)
    ns.printed = {}
    return ns
end

local function plain(text) return (tostring(text):gsub('|cgold', ''):gsub('|cwhite', ''):gsub('|cgreen', ''):gsub('|r', '')) end
local function printed(ns)
    local lines = {}
    for _, line in ipairs(ns.printed) do lines[#lines + 1] = plain(line) end
    return table.concat(lines, '\n')
end
local function runAll(ns)
    local guard = 0
    while ns.Runner.Active() do ns.Runner.Tick(); guard = guard + 1; assert(guard < 1000, 'operation never ended') end
end

test('recipes and maps are categories with labels, and the notice mentions the scans', function()
    local ns = load()
    local found = {}
    for _, category in ipairs(ns.Database.CATEGORIES) do found[category] = true end
    assert(found.recipes and found.maps)
    eq(ns.Compare.LABELS.recipes, 'Recipes'); eq(ns.Compare.LABELS.maps, 'Maps')
    eq(type(ns.db.data.recipes), 'table'); eq(type(ns.db.data.maps), 'table')
    has(table.concat(ns.Consent.Notice(), '\n'), '/tgfd scan')
end)

test('the recipe scan reads every listed recipe with its reagents and keeps unknown professions as they are', function()
    local ns = accepted()
    local spec, reason = ns.Scans.RecipeSpec()
    assert(spec, tostring(reason))
    eq(spec.name, 'Recipe scan')
    eq(ns.Runner.Start(spec), true); runAll(ns)
    local record = ns.db.data.recipes[2657]
    eq(record.name, 'Smelt Copper'); eq(record.profession, 'Mining'); eq(record.professionID, 186)
    eq(record.outputItemID, 2840); eq(record.quantityMin, 1); eq(record.quantityMax, 1)
    eq(record.reagents[1].quantity, 1); eq(record.reagents[1].items[1], 2770); eq(record.seen, 1)
    local other = ns.db.data.recipes[9999]
    eq(other.profession, 'Inscription'); eq(other.professionID, 773)
    eq(ns.db.data.recipes[12345], nil)             -- the client gave nothing for this one
    local text = printed(ns)
    has(text, 'Recorded 2 recipes'); has(text, '1 skipped'); has(text, 'Inscription'); has(text, 'Mining')
end)

test('a second recipe scan counts the recipes again instead of duplicating them', function()
    local ns = accepted()
    ns.Runner.Start(ns.Scans.RecipeSpec()); runAll(ns)
    ns.Runner.Start(ns.Scans.RecipeSpec()); runAll(ns)
    eq(ns.db.data.recipes[2657].seen, 2)
    eq(ns.Database.CategoryCount(ns.db, 'recipes'), 2)
end)

test('without an open profession window there is nothing to scan and the module does not open one', function()
    local ns = accepted({ RecipeIDs = function() return nil end })
    local spec, reason = ns.Scans.RecipeSpec()
    eq(spec, nil); eq(reason, 'nowindow')
    ns.Commands.Handle('scan recipes')
    has(printed(ns), 'profession window'); eq(ns.Runner.Active(), false)
end)

test('the map scan reads the map IDs in a range and records the ones the client knows', function()
    local ns = accepted()
    local spec = ns.Scans.AreaSpec(10)
    eq(spec.name, 'Map scan')
    eq(ns.Runner.Start(spec), true); runAll(ns)
    local hyjal = ns.db.data.maps[5]
    eq(hyjal.name, 'Mount Hyjal'); eq(hyjal.mapType, 3); eq(hyjal.parentMapID, 1); eq(hyjal.seen, 1)
    eq(ns.db.data.maps[1].name, 'Kalimdor')
    eq(ns.Database.CategoryCount(ns.db, 'maps'), 2)
    has(printed(ns), 'Recorded 2 maps'); has(printed(ns), '2 new')
    ns.Runner.Start(ns.Scans.AreaSpec(10)); runAll(ns)
    eq(ns.db.data.maps[5].seen, 2); has(printed(ns), '0 new')
end)

test('the map scan range has a default and sane limits', function()
    local ns = accepted()
    eq(ns.Scans.AreaSpec().phases[1].total(), ns.Scans.DEFAULT_MAPS)
    eq(ns.Scans.AreaSpec(0).phases[1].total(), 1)
    eq(ns.Scans.AreaSpec(10 ^ 9).phases[1].total(), ns.Scans.MAX_MAPS)
    eq(ns.Scans.AreaSpec('abc').phases[1].total(), ns.Scans.DEFAULT_MAPS)
end)

test('scan commands need the notice accepted, name their targets and explain a busy runner', function()
    local ns = load()
    ns.Commands.Handle('scan areas')
    has(printed(ns), 'accept'); eq(ns.Runner.Active(), false)
    ns.Consent.Accept(ns.db, ns.runtime, 1)
    ns.printed = {}
    ns.Commands.Handle('scan')
    has(printed(ns), '/tgfd scan recipes'); has(printed(ns), '/tgfd scan areas')
    ns.printed = {}
    ns.Commands.Handle('scan nonsense')
    has(printed(ns), 'Unknown scan')
    ns.printed = {}
    ns.Commands.Handle('scan areas 20')
    eq(ns.Runner.Active(), true); eq(ns.Runner.Progress().total, 20)
    ns.printed = {}
    ns.Commands.Handle('scan recipes')
    has(printed(ns), 'already running')
    ns.Runner.Cancel('test')
end)

test('a paused module does not scan', function()
    local ns = accepted()
    ns.Consent.Stop(ns.db, ns.runtime)
    ns.Commands.Handle('scan areas')
    has(printed(ns), '/tgfd start'); eq(ns.Runner.Active(), false)
end)

test('opening a profession window reads its recipes quietly, once per profession and client build', function()
    local ns = accepted()
    C_Timer = nil
    ns.Manager.HANDLERS.TRADE_SKILL_SHOW()
    eq(ns.Runner.Active(), true)
    eq(ns.Runner.Progress().quiet, true)
    runAll(ns)
    eq(ns.db.data.recipes[2657].name, 'Smelt Copper')
    eq(ns.db.scanned.recipes.Mining, '70862')
    eq(printed(ns), '')                                                  -- no chat lines for a scan nobody asked for
    -- the same profession on the same build is not read again; a new build reads it again
    ns.Manager.HANDLERS.TRADE_SKILL_DATA_SOURCE_CHANGED()
    eq(ns.Runner.Active(), false)
    ns.state.build = '70900'
    ns.Manager.HANDLERS.TRADE_SKILL_SHOW()
    eq(ns.Runner.Active(), true)
    runAll(ns)
    eq(ns.db.scanned.recipes.Mining, '70900')
    -- the run is measured and marked as started by the module
    local runs = ns.db.timings.runs
    eq(runs[#runs].name, 'Recipe scan'); eq(runs[#runs].auto, true); eq(runs[#runs].result, 'finish'); eq(runs[#runs].items, 3)
end)

test('the automatic recipe read waits for combat, a running operation, an empty window and recording', function()
    local ns = accepted({ RecipeIDs = function() return nil end })
    eq(ns.Scans.AutoRecipes(), false)                                     -- no recipes listed
    ns = accepted()
    ns.env.inCombat = function() return true end
    eq(ns.Scans.AutoRecipes(), false)
    ns.env.inCombat = function() return false end
    ns.Runner.Start(ns.Scans.AreaSpec(10))
    eq(ns.Scans.AutoRecipes(), false)                                     -- another operation is running
    runAll(ns)
    ns.Consent.Stop(ns.db, ns.runtime)
    eq(ns.Scans.AutoRecipes(), false)
    eq(ns.db.scanned, nil)
end)

test('every run is measured: wall time, work time, frames, the longest frame and the frame rate', function()
    local ns = accepted()
    local now, fps = 0, 60
    ns.env.clock = function() now = now + 1; return now end               -- every reading of the clock is 1 ms later
    ns.env.framerate = function() fps = fps - 5; return fps end
    ns.Runner.Start(ns.Scans.AreaSpec(20))
    runAll(ns)
    local run = ns.db.timings.runs[#ns.db.timings.runs]
    eq(run.name, 'Map scan'); eq(run.result, 'finish'); eq(run.items, 20); eq(run.auto, nil)
    assert(run.ticks >= 2, 'spread over several frames')
    assert(run.wallMs >= run.workMs and run.workMs > 0, 'work is part of the wall time')
    assert(run.maxTickMs >= ns.Runner.BUDGET_MS, 'a frame works up to the budget')
    eq(run.fpsStart, 55); assert(run.fpsMin < run.fpsStart, 'the lowest frame rate during the run')
    local op = ns.db.timings.operations['Map scan']
    eq(op.count, 1); eq(op.finished, 1); eq(op.items, 20)
    -- /tgfd timings prints the summary and reset clears it
    ns.printed = {}
    ns.Commands.Handle('timings')
    has(printed(ns), 'Map scan: 1 runs')
    ns.Commands.Handle('timings reset')
    eq(next(ns.db.timings.operations), nil)
end)

test('every handled event and login step is measured, and a slow one is kept with the zone', function()
    local ns = accepted()
    local now = 0
    ns.env.clock = function() return now end
    ns.state.areaKey = '1453|Stormwind City|Stormwind City|Trade District|'
    ns.Manager.HANDLERS.TEST_EVENT = function() now = now + 3 end      -- 3 ms: above SLOW_MS
    ns.Manager.Handle('TEST_EVENT')
    ns.Manager.HANDLERS.TEST_EVENT = function() now = now + 1 end
    ns.Manager.Handle('TEST_EVENT')
    local entry = ns.db.timings.events.TEST_EVENT
    eq(entry.count, 2); eq(entry.totalMs, 4); eq(entry.maxMs, 3); eq(entry.lastMs, 1)
    eq(entry.maxZone, ns.state.areaKey)
    local slow = ns.db.timings.slow
    eq(#slow, 1); eq(slow[1].event, 'TEST_EVENT'); eq(slow[1].ms, 3); eq(slow[1].build, '70862')
    ns.Manager.Begin()
    assert(ns.db.timings.events['login: client'], 'login steps are measured')
    ns.Timings.Login(1.5, 12.25, 99)
    local login = ns.db.timings.logins[#ns.db.timings.logins]
    eq(login.loadMs, 1.5); eq(login.loginMs, 12.25); eq(login.records, 99)
    ns.Manager.HANDLERS.TEST_EVENT = nil
end)

test('the help lists both scans', function()
    local ns = accepted()
    ns.Commands.Handle('help')
    has(printed(ns), '/tgfd scan recipes'); has(printed(ns), '/tgfd scan areas')
end)

test('a recipe is compared with the full recipe books: profession, product and reagents', function()
    local ns = accepted()
    local baseline = assert(ns.Baseline.FromCore())
    local function state(id, record) return ns.Compare.Classify('recipes', id, record, baseline) end
    local copper = { name = 'Smelt Copper', profession = 'Mining', outputItemID = 2840, reagents = { { quantity = 1, items = { 2770 } } } }
    eq(state(2657, copper).state, 'unchanged')
    -- 7000 is in the First Aid book only, not in core.Recipes: still known
    eq(state(7000, { name = 'Bandage', profession = 'First Aid', outputItemID = 1251, reagents = { { quantity = 1, items = { 2589 } } } }).state, 'unchanged')
    -- a slot listing several items matches when one of them is the book's reagent
    eq(state(2657, { profession = 'Mining', reagents = { { quantity = 1, items = { 2771, 2770 } } } }).state, 'unchanged')
    local new = state(8888, { name = 'Smelt Forever', profession = 'Mining' })
    eq(new.state, 'new'); has(new.why, 'recipe book')
    eq(state(9996, { name = 'Camp Chair', profession = 'Skinning' }).state, 'new')            -- Classic Skinning had no recipes
    eq(state(9999, { name = 'Scribe', profession = 'Inscription' }).state, 'unbaselined')
    eq(state(9998, { name = 'Instant Poison', profession = 'Poisons' }).state, 'unbaselined')
    local different = state(3292, { name = 'X', profession = 'Engineering' })
    eq(different.state, 'different'); eq(different.details[1].field, 'profession')
    eq(different.details[1].baseline, 'Blacksmithing'); eq(different.details[1].observed, 'Engineering')
    local reagents = state(2657, { profession = 'Mining', outputItemID = 2841, reagents = { { quantity = 2, items = { 2770 } } } })
    eq(reagents.state, 'different'); eq(reagents.details[1].field, 'output'); eq(reagents.details[2].field, 'reagent')
    eq(reagents.details[2].baseline[1][1], 2770); eq(reagents.details[2].observed[1][2], 2)
    eq(state(2657, { name = 'Smelt Copper' }).state, 'unchanged')   -- profession, product and reagents unknown
    -- maps against the Classic Era client: a zone map it lacks is new, its own maps are unchanged, dungeon maps have no baseline
    eq(ns.Compare.Classify('maps', 5, { name = 'Mount Hyjal', mapType = 3 }, baseline).state, 'new')
    eq(ns.Compare.Classify('maps', 1432, { name = 'Loch Modan', mapType = 3 }, baseline).state, 'unchanged')
    eq(ns.Compare.Classify('maps', 1432, { name = 'Loch Modan Valley', mapType = 3 }, baseline).state, 'different')
    eq(ns.Compare.Classify('maps', 1581, { name = 'The Deadmines', mapType = 4 }, baseline).state, 'unbaselined')
end)

test('a product or reagent difference reads well in the detail text', function()
    local ns = accepted()
    local text = plain(table.concat(ns.View.DetailText({ why = 'x', details = {
        { field = 'output', baseline = 2840, observed = 2841 },
        { field = 'reagent', baseline = { { 2770, 1 } }, observed = { { 2770, 2 }, { 2771, 1 } } } } }), '\n'))
    has(text, 'Product: catalogue item 2840, observed item 2841')
    has(text, 'Reagents: catalogue 1x item 2770; observed 2x item 2770, 1x item 2771')
end)

test('a profession difference reads well in the detail text', function()
    local ns = accepted()
    local text = plain(table.concat(ns.View.DetailText({ why = 'x', details = { { field = 'profession', baseline = 'Blacksmithing', observed = 'Engineering' } } }), '\n'))
    has(text, 'Profession'); has(text, 'Blacksmithing'); has(text, 'Engineering')
end)

test('the real client adapter reads recipes, schematics and maps in the shape the core relies on', function()
    _G.issecretvalue = function() return false end
    _G.C_TradeSkillUI = {
        GetAllRecipeIDs = function() return { 2657, 9999 } end,
        GetRecipeInfo = function(id) return { recipeID = id, name = id == 2657 and 'Smelt Copper' or 'Scribe', learned = false } end,
        GetProfessionInfoByRecipeID = function(id)
            if id == 2657 then return { professionID = 186, parentProfessionID = 186 } end
            return { professionID = 773, parentProfessionID = 773, professionName = 'Inscription' }
        end,
        GetRecipeSchematic = function(id)
            return { recipeID = id, outputItemID = 2840, quantityMin = 1, quantityMax = 2, reagentSlotSchematics = {
                { reagentType = 1, quantityRequired = 2, slotIndex = 1, reagents = { { itemID = 2770 }, { itemID = 2771 } } },
                { reagentType = 0, quantityRequired = 1, slotIndex = 2, reagents = { { itemID = 99 } } } } }
        end,
    }
    _G.C_Map = { GetMapInfo = function(id) if id == 5 then return { mapID = 5, name = 'Mount Hyjal', mapType = 3, parentMapID = 1 } end end }
    local ns = load()
    local api = ns.Api.Default()
    local ids = api.RecipeIDs()
    eq(#ids, 2); eq(ids[1], 2657)
    local copper = api.Recipe(2657)
    eq(copper.name, 'Smelt Copper'); eq(copper.profession, 'Mining'); eq(copper.professionID, 186)
    eq(copper.outputItemID, 2840); eq(copper.quantityMax, 2)
    eq(#copper.reagents, 1); eq(copper.reagents[1].quantity, 2); eq(copper.reagents[1].items[2], 2771)
    local unknown = api.Recipe(9999)
    eq(unknown.profession, 'Inscription'); eq(unknown.professionID, 773)
    local map = api.Map(5)
    eq(map.id, 5); eq(map.name, 'Mount Hyjal'); eq(map.mapType, 3); eq(map.parentMapID, 1)
    eq(api.Map(6), nil)
    _G.C_TradeSkillUI.GetAllRecipeIDs = function() return {} end
    eq(api.RecipeIDs(), nil)
    _G.C_TradeSkillUI.GetRecipeInfo = function() error('boom') end
    eq(api.Recipe(2657), nil)
    _G.C_TradeSkillUI, _G.C_Map = nil, nil
    eq(api.RecipeIDs(), nil); eq(api.Map(5), nil)
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS discovery scans ' .. #tests .. ' checks')
