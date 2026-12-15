local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end

local function strip(text) return (tostring(text):gsub('<[^>]*>', '')) end
local function newNs()
    local ns = { IsPublic = function() return true end, characterID = 'C1', settings = {},
        db = { npcs = {}, knownRecipes = {} },
        Style = { gold = 'gold', gray = 'gray', green = 'green', white = 'white', red = 'red',
            Text = function(color, text) return '<' .. color .. '>' .. text .. '</>' end },
        ItemName = function(id) return 'Item ' .. id end }
    ns.NpcSeed = { npcs = {
        [1] = { n = 'Alchemy Trainer', m = 0, x = 10, y = 20, p = 'Alchemy', t = { { 3101, 'Lesser Healing Potion', 500, 50, 0 } } },
        [2] = { n = 'Mining Trainer', m = 0, x = 11, y = 21, p = 'Mining', t = { { 2575, 'Mining', 100, 1, 0 } } },
        [3] = { n = 'Another Alchemist', m = 1, x = 12, y = 22, p = 'Alchemy', t = { { 3101, 'Lesser Healing Potion', 500, 50, 0 } } },
        [4] = { n = 'Recipe Vendor', m = 0, x = 11, y = 21, v = { { 100, 'Alchemy', 12000, 225 } } },
    } }
    dofile('tests/style_stub.lua')(ns.Style)
    assert(loadfile('TitanGatheredForever/KnownRecipes.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/NpcSources.lua'))('TitanGatheredForever', ns)
    return ns
end

local function installFrames()
    local function frame()
        return setmetatable({}, { __index = function(_, key)
            if key == 'SetScript' then
                return function(self, name, fn)
                    local scripts = rawget(self, 'scripts') or {}
                    scripts[name] = fn; rawset(self, 'scripts', scripts)
                end
            end
            return function(self)
                if key:match('^Create') then return frame() end
                if key == 'GetNumPoints' then return 0 end
                return self
            end
        end })
    end
    CreateFrame = function() local f = frame(); f.TitleText = frame(); return f end
    local tip = { lines = {} }
    function tip:SetOwner() end
    function tip:AddLine(text) self.lines[#self.lines + 1] = text end
    function tip:AddDoubleLine(left, right) self.lines[#self.lines + 1] = left .. ' ' .. right end
    function tip:Show() self.visible = true end
    function tip:Hide() self.visible = false end
    UIParent, UISpecialFrames, GameTooltip = frame(), {}, tip
    return tip
end
local function scriptsOf(f) return rawget(f, 'scripts') or {} end

CreateVector2D = function(x, y) return { x = x, y = y, GetXY = function() return x, y end } end
C_Map = { GetMapPosFromWorldPos = function(continent, v) return continent == 0 and 1429 or 1411, CreateVector2D(v.x / 100, v.y / 100) end,
    GetMapInfo = function(id) return { name = 'Zone ' .. id } end }

test('trainers are listed by status and profession, with zone and coordinates', function()
    local ns = newNs()
    local rows = ns.NpcSources.Trainers('unvisited')
    eq(#rows, 3)                                          -- the vendor is not a trainer
    eq(rows[1].name, 'Another Alchemist'); eq(rows[1].zone, 'Zone 1411')   -- profession, then zone, then name
    eq(rows[2].name, 'Alchemy Trainer'); eq(rows[2].zone, 'Zone 1429'); eq(rows[2].visited, false)
    eq(string.format('%.0f %.0f', rows[2].x, rows[2].y), '10 20')
    eq(rows[3].kind, 'Mining')
    ns.db.npcs[1] = { name = 'Alchemy Trainer', mapID = 1429, x = 0.5, y = 0.5, lastSeen = 1000, trainer = {} }
    eq(#ns.NpcSources.Trainers('unvisited'), 2)
    eq(#ns.NpcSources.Trainers('visited'), 1); eq(ns.NpcSources.Trainers('visited')[1].lastSeen, 1000)
    eq(#ns.NpcSources.Trainers('all'), 3)
    eq(#ns.NpcSources.Trainers('all', 'Alchemy'), 2)
    ns.db.npcs[3] = { name = 'Another Alchemist', mapID = 1411, x = 0.1, y = 0.1, lastSeen = 5 } -- merchant visit only
    eq(#ns.NpcSources.Trainers('unvisited'), 2)           -- its trainer window was never recorded
end)

test('only trainers of the character side are listed: seed side, then the side seen at a visit', function()
    local ns = newNs()
    ns.NpcSeed.npcs[1].s, ns.NpcSeed.npcs[3].s, ns.NpcSeed.npcs[2].s = 2, 3, 1   -- Horde, both, Alliance
    UnitFactionGroup = function() return 'Alliance' end
    local function names(rows) local out = {} for i, r in ipairs(rows) do out[i] = r.name end return table.concat(out, ',') end
    eq(names(ns.NpcSources.Trainers('all')), 'Another Alchemist,Mining Trainer')
    ns.db.npcs[3] = { name = 'Another Alchemist', side = 'Horde', lastSeen = 1, trainer = {} }
    ns.db.npcs[1] = { name = 'Alchemy Trainer', side = 'Neutral', lastSeen = 1, trainer = {} }
    eq(names(ns.NpcSources.Trainers('all')), 'Alchemy Trainer,Mining Trainer')   -- what the visit saw wins
    UnitFactionGroup = nil
    eq(#ns.NpcSources.Trainers('all'), 3)                                          -- side unknown: nothing hidden
end)

test('my professions lists the trainers of the professions the character has now', function()
    local ns = newNs()
    ns.Professions = { Rows = function() return { { kind = 'Mining', rank = 10, maxRank = 75 } } end }
    eq(#ns.NpcSources.Trainers('all', 'mine'), 1); eq(ns.NpcSources.Trainers('all', 'mine')[1].kind, 'Mining')
    ns.Professions = { Rows = function() return {} end }
    eq(#ns.NpcSources.Trainers('all', 'mine'), 0)                                  -- no profession: no trainer
end)

test('each trainer row says the highest rank it teaches and whether it is the character next rank', function()
    local ns = newNs()
    installFrames()
    ns.NpcSeed.npcs[1].t[2] = { 3464, 'Journeyman Alchemist', 500, 50, 0 }
    ns.NpcSeed.npcs[3].t[2] = { 3465, 'Expert Alchemist', 5000, 125, 0 }
    ns.NpcSeed.npcs[3].t[3] = { 3464, 'Journeyman Alchemist', 500, 50, 0 }
    ns.Professions = { Rows = function() return { { kind = 'Alchemy', rank = 140, maxRank = 150 } } end }
    assert(loadfile('TitanGatheredForever/Navigation.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/TrainerBrowser.lua'))('TitanGatheredForever', ns)
    local B = ns.TrainerBrowser
    local byName = {}
    for _, row in ipairs(ns.NpcSources.Trainers('all')) do byName[row.name] = row end
    eq(byName['Another Alchemist'].top.tier, 'Expert'); eq(byName['Another Alchemist'].top.cap, 225)
    eq(byName['Another Alchemist'].next, true)                    -- 150 now: Expert is next
    eq(byName['Alchemy Trainer'].top.tier, 'Journeyman'); eq(byName['Alchemy Trainer'].next, false)
    eq(byName['Mining Trainer'].top, nil)                         -- 'Mining' alone is the profession, not a rank
    eq(B.Cells(byName['Another Alchemist'])[6], '<green>Expert (225)</>')
    eq(B.Cells(byName['Alchemy Trainer'])[6], 'Journeyman (150)')
    eq(B.Cells(byName['Mining Trainer'])[6], '<gray>Recipes only</>')
    eq(B.SortValue(byName['Another Alchemist'], 6), 225); eq(B.SortValue(byName['Mining Trainer'], 6), nil)
    -- a visit lists only what the character has not learned: the ranks of the Classic data still count
    ns.db.npcs[1] = { name = 'Alchemy Trainer', profession = 'Alchemy', lastSeen = 1,
        trainer = { { name = 'Lesser Healing Potion', skill = 50, cost = 500 } } }
    for _, row in ipairs(ns.NpcSources.Trainers('all')) do byName[row.name] = row end
    eq(byName['Alchemy Trainer'].top.tier, 'Journeyman'); eq(byName['Alchemy Trainer'].visited, true)
end)

test('book vendors and quest givers of the ranks no trainer teaches are rows of the list', function()
    local ns = newNs()
    local tip = installFrames()
    ns.NpcSeed.npcs[5] = { n = 'Dirge', m = 1, x = 5, y = 6, s = 3 }
    ns.NpcSeed.npcs[6] = { n = 'Book Seller', m = 1, x = 5, y = 6, s = 3, v = { { 16072, 'Cooking', 10000, 125 } } }
    ns.NpcSeed.npcs[7] = { n = 'Cook', m = 0, x = 5, y = 6, s = 3, p = 'Cooking', t = { { 2551, 'Journeyman Cook', 500, 50, 0 } } }
    ns.NpcSeed.npcs[8] = { n = 'Horde Doctor', m = 0, x = 5, y = 6, s = 2 }
    ns.NpcSeed.rankQuests = { { 6610, 'Clamlette Surprise', 'Cooking', 'Artisan', 225, 35, { 5 } },
        { 6622, 'Triage', 'FirstAid', 'Artisan', 225, 35, { 8 } } }
    ns.Professions = { Rows = function() return { { kind = 'Cooking', rank = 140, maxRank = 150 } } end }
    UnitFactionGroup = function() return 'Alliance' end
    dofile('tests/style_stub.lua')(ns.Style)
    assert(loadfile('TitanGatheredForever/RankHint.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/Navigation.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/TrainerBrowser.lua'))('TitanGatheredForever', ns)
    local B = ns.TrainerBrowser
    local byName = {}
    for _, row in ipairs(ns.NpcSources.Trainers('all', 'Cooking')) do byName[row.name] = row end
    local book, quest = byName['Book Seller'], byName['Dirge']
    eq(book.via, 'book'); eq(book.top.tier, 'Expert'); eq(book.next, true); eq(book.itemID, 16072)
    eq(book.skill, 125); eq(book.level, 20); eq(book.kind, 'Cooking')
    eq(quest.via, 'quest'); eq(quest.top.tier, 'Artisan'); eq(quest.next, false); eq(quest.title, 'Clamlette Surprise')
    eq(quest.skill, 225); eq(quest.level, 35)
    eq(byName['Cook'].via, nil)
    eq(B.Cells(book)[6], '<green>Expert (225), book</>'); eq(B.Cells(quest)[6], 'Artisan (300), quest')
    eq(B.SortValue(quest, 6), 300)
    eq(#ns.NpcSources.Trainers('all', 'FirstAid'), 0)               -- the Horde giver is not listed
    eq(#ns.NpcSources.Trainers('all', 'Alchemy'), 2)                -- no book, no quest: trainers only
    eq(#ns.NpcSources.Trainers('unvisited', 'Cooking'), 3)
    ns.db.npcs[6] = { name = 'Book Seller', lastSeen = 9, vendor = { { itemID = 16072, kind = 'Cooking', price = 10000, skill = 125 } } }
    eq(#ns.NpcSources.Trainers('visited', 'Cooking'), 1)            -- visiting the vendor makes it visited
    B.Show(); B.kind = 'Cooking'; B.Refresh()
    local line
    for i = 1, B.total do if B.window.lines[i].row.name == 'Dirge' then line = B.window.lines[i] end end
    tip.lines = {}
    scriptsOf(line).OnEnter(line)
    eq(strip(table.concat(tip.lines, '|')), 'Dirge|Quest: Clamlette Surprise|Teaches Artisan Cooking (300)|Needs Cooking 225 and character level 35')
end)

test('the list shows status, search and the profession filter', function()
    local ns = newNs()
    installFrames()
    assert(loadfile('TitanGatheredForever/Navigation.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/TrainerBrowser.lua'))('TitanGatheredForever', ns)
    local B = ns.TrainerBrowser
    B.kind = nil                                                     -- All professions
    B.Show()
    eq(B.total, 3)
    local cells = B.Cells(ns.NpcSources.Trainers('unvisited')[2])
    eq(cells[1], '<green>Alchemy Trainer</>'); eq(cells[3], 'Zone 1429'); eq(cells[4], '10.0, 20.0'); eq(cells[5], 'Not visited')
    B.searchText = 'mining'; B.Refresh(); eq(B.total, 1)
    B.searchText = 'zone 1411'; B.Refresh(); eq(B.total, 1)  -- the zone is searchable too
    B.searchText = nil; B.kind = 'Alchemy'; B.Refresh(); eq(B.total, 2)
    B.kind = nil; B.status = 'visited'; B.Refresh(); eq(B.total, 0); eq(B.RangeText(0, 0), 'No trainers')
    eq(B.Cells({ npcID = 9, name = 'X', kind = 'Mining', visited = true, lastSeen = nil })[5], '<gold>Visited</>')
    eq(B.Cells({ npcID = 9, name = 'X', kind = 'Mining' })[4], 'n/a')
end)

test('a click on a header sorts the trainers, a second click reverses it, and the order is saved', function()
    local ns = newNs()
    installFrames()
    assert(loadfile('TitanGatheredForever/Navigation.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/ColumnSort.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/TrainerBrowser.lua'))('TitanGatheredForever', ns)
    local B = ns.TrainerBrowser
    B.kind = nil                                                     -- All professions
    B.Show()
    assert(B.sorter, 'the header is sortable')
    local function names() local out = {} for i = 1, B.total do out[i] = B.window.lines[i].row.name end return table.concat(out, ',') end
    scriptsOf(B.sorter.buttons[4]).OnClick()                                  -- Coordinates, a number: the highest first
    eq(names(), 'Another Alchemist,Mining Trainer,Alchemy Trainer')
    scriptsOf(B.sorter.buttons[4]).OnClick()
    eq(names(), 'Alchemy Trainer,Mining Trainer,Another Alchemist')
    scriptsOf(B.sorter.buttons[1]).OnClick()                                  -- Trainer, a text: a to z
    eq(names(), 'Alchemy Trainer,Another Alchemist,Mining Trainer')
    scriptsOf(B.sorter.buttons[3]).OnClick()                                  -- Zone, a text
    eq(B.window.lines[1].row.name, 'Another Alchemist')
    B.kind = 'Alchemy'; B.Refresh()                                           -- the order survives a filter
    eq(B.window.lines[1].row.name, 'Another Alchemist'); eq(B.total, 2)
    eq(ns.settings.columnSort.trainers.column, 3); eq(ns.settings.columnSort.trainers.descending, false)
end)

test('clicking a row opens the map at the trainer and marks it', function()
    local ns = newNs()
    local tip = installFrames()
    GetTime = function() return 100 end
    local opened, updates = {}, 0
    OpenWorldMap = function(id) opened[#opened + 1] = id end
    ns.Map = { Update = function() updates = updates + 1 end }
    assert(loadfile('TitanGatheredForever/Navigation.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/TrainerBrowser.lua'))('TitanGatheredForever', ns)
    local B = ns.TrainerBrowser
    B.kind = nil                                                     -- All professions
    B.Show()
    local line = B.window.lines[2]                        -- Alchemy Trainer (the first row is Another Alchemist)
    scriptsOf(line).OnClick(line)
    eq(opened[1], 1429); eq(ns.NpcSources.IsHighlighted(1), true); eq(updates, 1)
    scriptsOf(line).OnClick(line)                         -- the same trainer again clears the mark
    eq(ns.NpcSources.HasHighlight(), false); eq(#opened, 2)
    scriptsOf(line).OnEnter(line)                         -- hover shows what the trainer teaches
    eq(tip.visible, true); eq(tip.lines[1], '<gold>Alchemy Trainer</>')
    C_Map = nil                                           -- without a position the continent is the fallback
    B.Refresh(); line = B.window.lines[1]                 -- all zones unknown: sorted by name
    scriptsOf(line).OnClick(line)
    eq(opened[#opened], 1415)
end)

test('the Trainers window opens on My professions', function()
    local ns = newNs()
    assert(loadfile('TitanGatheredForever/TrainerBrowser.lua'))('TitanGatheredForever', ns)
    eq(ns.TrainerBrowser.kind, 'mine')
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS trainer browser ' .. #tests .. ' checks')
