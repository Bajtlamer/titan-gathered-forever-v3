local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end
local function near(a, b) assert(math.abs(a - b) < 0.0001, tostring(a) .. ' != ' .. tostring(b)) end

CreateVector2D = function(x, y) return { x = x, y = y, GetXY = function(self) return self.x, self.y end } end
local player = { mapID = 1429, x = 0.1, y = 0.2 }
C_Map = {
    GetMapPosFromWorldPos = function(_, vector, mapID)
        if mapID == 9999 then return mapID, nil end
        return mapID or 1429, CreateVector2D(vector.x / 100, vector.y / 100)
    end,
    GetMapInfo = function(id) return { name = 'Zone ' .. id } end,
    GetMapRectOnMap = function() return nil end,
    GetBestMapForUnit = function() return player.mapID end,
    GetPlayerMapPosition = function() return CreateVector2D(player.x, player.y) end,
}

local function fresh()
    local ns = { IsPublic = function() return true end, characterID = 'C1',
        settings = { mapNpcProfessions = {} }, db = { npcs = {} },
        Style = { gold = 'gold', gray = 'gray', white = 'white', green = 'green', red = 'red',
            Text = function(color, text) return '<' .. color .. '>' .. text .. '</>' end,
            Separator = function(tooltip) tooltip:AddLine('---') end,
            Small = function(tooltip) tooltip.smallLines = (tooltip.smallLines or 0) + 1 end },
        ItemName = function(id) return 'Recipe: Item' .. id end }
    ns.NpcSeed = { npcs = {
        [1] = { n = 'Alchemy Trainer', m = 0, x = 10, y = 20, p = 'Alchemy',
            t = { { 2259, 'Elixir of Minor Defense', 100, 1, 0 }, { 3101, 'Lesser Healing Potion', 500, 50, 0 } } },
        [2] = { n = 'Recipe Vendor', m = 0, x = 11, y = 21,
            v = { { 100, 'Alchemy', 12000, 225 }, { 101, 'Cooking', 0, 0 } } },
    } }
    assert(loadfile('TitanGatheredForever/NpcSources.lua'))('TitanGatheredForever', ns)
    return ns
end

test('My professions: only the professions the game lists for the character, none means no row', function()
    local ns = fresh()
    ns.NpcSeed.npcs[3] = { n = 'Cook', m = 0, x = 12, y = 22, p = 'Cooking', t = { { 2538, 'Charred Wolf Meat', 10, 1, 0 } } }
    local learned = {}
    ns.Professions = { Rows = function() return learned end }
    eq(#ns.NpcSources.Trainers('all', 'mine'), 0)               -- before: every trainer
    local mine = ns.NpcSources.Mine(); eq(next(mine), nil)
    learned = { { kind = 'Cooking', rank = 10 } }
    local rows = ns.NpcSources.Trainers('all', 'mine'); eq(#rows, 1); eq(rows[1].kind, 'Cooking')
    learned = {}
    eq(#ns.NpcSources.Trainers('all', 'mine'), 0); eq(next(ns.NpcSources.Mine()), nil)   -- never "all" for My professions
    learned = { { kind = 'Cooking', rank = 10 } }
    eq(ns.NpcSources.Wanted('mine', 'Cooking'), true); eq(ns.NpcSources.Wanted('mine', 'Alchemy'), false)
    eq(ns.NpcSources.Wanted(nil, 'Alchemy'), true); eq(ns.NpcSources.Wanted('Alchemy', 'Alchemy'), true)
    local unlearned = ns.NpcSources.Unlearned('C1', false, 'mine')
    for _, row in ipairs(unlearned) do eq(row.kind, 'Cooking') end
    eq(ns.NpcSources.MineHint(0, true), nil)                    -- Cooking is learned: the list is empty for another reason
    learned = {}
    eq(ns.NpcSources.MineHint(0, true), 'This character has no profession learned. Choose All professions.')
    eq(ns.NpcSources.MineHint(0, false), nil)
    eq(ns.NpcSources.MineHint(1, true), nil)
end)

test('seed only record is unconfirmed and unknown values stay unknown', function()
    local ns = fresh()
    local trainer = ns.NpcSources.Record(1)
    eq(trainer.confirmed, false); eq(trainer.profession, 'Alchemy'); eq(#trainer.trainer, 2)
    eq(trainer.trainer[1].skill, 1); eq(trainer.trainer[1].cost, 100)
    local vendor = ns.NpcSources.Record(2)
    eq(vendor.vendor[1].price, 12000); eq(vendor.vendor[1].skill, 225)
    eq(vendor.vendor[2].price, nil); eq(vendor.vendor[2].skill, nil)
    eq(ns.NpcSources.Record(99), nil)
end)

test('observed data overrides seed data', function()
    local ns = fresh()
    ns.db.npcs[1] = { name = 'Seen Trainer', profession = 'Alchemy', mapID = 1429, x = 0.5, y = 0.6, lastSeen = 7,
        trainer = { { name = 'Elixir of Minor Defense', skill = 1, cost = 90 } } }
    local record = ns.NpcSources.Record(1)
    eq(record.confirmed, true); eq(record.name, 'Seen Trainer'); eq(#record.trainer, 1); eq(record.trainer[1].cost, 90)
    eq(ns.NpcSources.Record(2).confirmed, false)
end)

test('observed vendor stock replaces seed stock completely', function()
    local ns = fresh()
    ns.db.npcs[2] = { name = 'Recipe Vendor', mapID = 1429, x = 0.2, y = 0.3, lastSeen = 1,
        vendor = { { itemID = 100, kind = 'Alchemy', price = 11000, skill = 225 } } }
    local record = ns.NpcSources.Record(2)
    eq(#record.vendor, 1); eq(record.vendor[1].price, 11000); eq(record.vendor[1].observed, true)
end)

test('seed npcs are placed through world coordinates', function()
    local ns = fresh()
    local nodes = ns.NpcSources.Nodes(1429)
    eq(#nodes, 2)
    eq(nodes[1].kind, 'Trainer'); near(nodes[1].x, 0.1); near(nodes[1].y, 0.2)
    eq(nodes[2].kind, 'RecipeVendor'); eq(nodes[2].professions.Alchemy, true); eq(nodes[2].professions.Cooking, true)
end)

test('observed position wins and is used only on its own map', function()
    local ns = fresh()
    ns.db.npcs[1] = { name = 'T', profession = 'Alchemy', mapID = 1429, x = 0.5, y = 0.6, lastSeen = 1, trainer = {} }
    near(ns.NpcSources.Nodes(1429)[1].x, 0.5)
    for _, node in ipairs(ns.NpcSources.Nodes(1430)) do assert(node.npcID ~= 1, 'observed npc leaked to another map') end
end)

test('axis swap exchanges world coordinates', function()
    local ns = fresh()
    ns.settings.npcAxisSwap = true
    near(ns.NpcSources.Nodes(1429)[1].x, 0.2); near(ns.NpcSources.Nodes(1429)[1].y, 0.1)
end)

test('unsupported continents and failed conversions are skipped', function()
    local ns = fresh()
    ns.NpcSeed.npcs[3] = { n = 'Far', m = 489, x = 1, y = 1, p = 'Cooking', t = {} }
    eq(#ns.NpcSources.Nodes(1429), 2)
    eq(#ns.NpcSources.Nodes(9999), 0)
end)

test('toggles and profession filter control visibility', function()
    local ns = fresh()
    local nodes = ns.NpcSources.Nodes(1429)
    eq(#ns.NpcSources.List(1429), 2)
    ns.settings.mapTrainers = false
    eq(#ns.NpcSources.List(1429), 1)
    ns.settings.mapTrainers = true; ns.settings.mapRecipeVendors = false
    eq(#ns.NpcSources.List(1429), 1); eq(ns.NpcSources.List(1429)[1].kind, 'Trainer')
    ns.settings.mapRecipeVendors = true; ns.settings.mapNpcProfessions.Alchemy = false
    local visible = ns.NpcSources.List(1429)
    eq(#visible, 1); eq(visible[1].kind, 'RecipeVendor')   -- vendor still sells a Cooking recipe
    ns.settings.mapNpcProfessions.Cooking = false
    eq(#ns.NpcSources.List(1429), 0)
    assert(nodes[1] ~= nil)
end)

test('the pins follow the profession switches of the character', function()
    local ns = fresh()
    local on = { Alchemy = true, Cooking = true }
    ns.ProfessionSwitches = { On = function(aspect, kind) eq(aspect, 'pins'); return on[kind] == true end }
    ns.settings.mapNpcProfessions.Alchemy = false            -- the old account-wide key is no longer read
    eq(#ns.NpcSources.List(1429), 2)
    on.Alchemy = false
    local visible = ns.NpcSources.List(1429)
    eq(#visible, 1); eq(visible[1].kind, 'RecipeVendor')
    on.Cooking = false
    eq(#ns.NpcSources.List(1429), 0)
end)

local GOLD = '|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t'
local SILVER = '|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t'
local COPPER = '|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t'

test('coin icons follow the classic gold silver copper format', function()
    local ns = fresh()
    eq(ns.NpcSources.CoinIcons(12000), '1' .. GOLD .. ' 20' .. SILVER)
    eq(ns.NpcSources.CoinIcons(10101), '1' .. GOLD .. ' 1' .. SILVER .. ' 1' .. COPPER)
    eq(ns.NpcSources.CoinIcons(5), '5' .. COPPER)
    eq(ns.NpcSources.CoinIcons(0), '0' .. COPPER)
    eq(ns.NpcSources.CoinIcons(500), '5' .. SILVER)
end)

test('coin text', function()
    local ns = fresh()
    eq(ns.NpcSources.Coin(12000), '1g 20s'); eq(ns.NpcSources.Coin(0), '0c')
    eq(ns.NpcSources.Coin(5), '5c'); eq(ns.NpcSources.Coin(10101), '1g 1s 1c')
end)

local function tip()
    local t = { lines = {}, doubles = {} }
    function t:AddLine(text) self.lines[#self.lines + 1] = text end
    function t:AddDoubleLine(left, right) self.doubles[#self.doubles + 1] = { left, right } end
    return t
end

test('vendor tooltip lists recipes with skill and price and marks unconfirmed data', function()
    local ns = fresh()
    local t = tip()
    ns.NpcSources.FillTooltip(t, { kind = 'RecipeVendor', npcID = 2 })
    eq(t.lines[1], '<gold>Recipe Vendor</>')           -- vendor name
    eq(t.lines[2], '<gray>Recipe vendor</>')            -- additional information
    eq(t.lines[3], '<gray>Not yet confirmed in game</>')
    eq(t.lines[4], '---')                               -- separator between the header and the list
    eq(t.doubles[1][1], '<white>Recipe: Item100</> <gray>(225)</>')   -- list entry, skill in brackets after the name
    eq(t.doubles[1][2], '1' .. GOLD .. ' 20' .. SILVER)               -- right side: price only
    eq(t.doubles[2][1], '<white>Recipe: Item101</> <gray>(n/a)</>')
    eq(t.doubles[2][2], '<gray>price n/a</>')
    eq(#t.lines, 4)
    eq(t.smallLines, 4)   -- role, status and the two list rows are small; the NPC name and the rule are not
end)

test('trainer tooltip shows profession, skill and cost', function()
    local ns = fresh()
    local t = tip()
    ns.NpcSources.FillTooltip(t, { kind = 'Trainer', npcID = 1 })
    eq(t.lines[2], '<gray>Alchemy trainer</>')
    eq(t.doubles[1][1], '<white>Elixir of Minor Defense</> <gray>(1)</>'); eq(t.doubles[1][2], '1' .. SILVER)
end)

test('tooltip is capped at fifteen recipes and marks known ones', function()
    local ns = fresh()
    local rows = {}
    for id = 1, 20 do rows[id] = { 200 + id, 'Alchemy', 100, id } end
    ns.NpcSeed.npcs[5] = { n = 'Big', m = 0, x = 1, y = 1, v = rows }
    ns.KnownRecipes = { IsKnown = function(_, _, name) return name == 'Recipe: Item201' end }
    local t = tip()
    ns.NpcSources.FillTooltip(t, { kind = 'RecipeVendor', npcID = 5 })
    eq(#t.doubles, 15); eq(t.doubles[1][1], '<gray>Recipe: Item201</> <gray>(1)</> <green>learned</>')
    eq(t.doubles[2][1], '<white>Recipe: Item202</> <gray>(2)</>')
    eq(t.lines[#t.lines], '<gray>and 5 more</>')
end)

test('recipes of a profession that was never read say the learned status is unknown', function()
    local ns = fresh()
    ns.KnownRecipes = { IsKnown = function(_, kind, name)
        if kind == 'Alchemy' then return name == 'Recipe: Item100' end
        return nil
    end }
    local t = tip()
    ns.NpcSources.FillTooltip(t, { kind = 'RecipeVendor', npcID = 2 })
    eq(t.doubles[1][1], '<gray>Recipe: Item100</> <gray>(225)</> <green>learned</>')
    eq(t.doubles[2][1], '<white>Recipe: Item101</> <gray>(n/a)</>')
    assert(t.lines[#t.lines]:find('(Cooking)', 1, true) and not t.lines[#t.lines]:find('Alchemy', 1, true))   -- only Cooking was never read
    ns.KnownRecipes = { IsKnown = function() return nil end }
    t = tip()
    ns.NpcSources.FillTooltip(t, { kind = 'RecipeVendor', npcID = 2 })
    assert(t.lines[#t.lines]:find('Learned status n/a', 1, true) and t.lines[#t.lines]:find('Alchemy', 1, true))
end)

test('rank spells are known by the skill cap and never ask for a profession window', function()
    local ns = fresh()
    ns.NpcSeed.npcs[9] = { n = 'Angler', m = 0, x = 1, y = 1, p = 'Fishing',
        t = { { 7733, 'Apprentice Fishing', 100, 1, 0 }, { 7734, 'Journeyman Fishing', 500, 50, 0 }, { 7620, 'Expert Fishing', 5000, 125, 0 } } }
    ns.KnownRecipes = { IsKnown = function() return nil end }
    ns.Professions = { Rows = function() return { { kind = 'Fishing', rank = 80, maxRank = 150 } } end }
    local t = tip()
    ns.NpcSources.FillTooltip(t, { kind = 'Trainer', npcID = 9 })
    eq(t.doubles[1][1], '<gray>Apprentice Fishing</> <gray>(1)</> <green>learned</>')
    eq(t.doubles[2][1], '<gray>Journeyman Fishing</> <gray>(50)</> <green>learned</>')
    eq(t.doubles[3][1], '<white>Expert Fishing</> <red>(125)</>')   -- skill 80 is below 125
    eq(#t.lines, 4)
    ns.Professions = { Rows = function() return {} end }
    t = tip(); ns.NpcSources.FillTooltip(t, { kind = 'Trainer', npcID = 9 })
    eq(t.doubles[1][1], '<white>Apprentice Fishing</> <red>(1)</>')
end)

test('the window lists the next profession rank where it can be learned', function()
    local ns = fresh()
    ns.NpcSeed.npcs[9] = { n = 'Angler', m = 0, x = 1, y = 1, p = 'Fishing',
        t = { { 7733, 'Apprentice Fishing', 100, 1, 0 }, { 7734, 'Journeyman Fishing', 500, 50, 0 }, { 7620, 'Expert Fishing', 5000, 125, 0 } } }
    ns.NpcSeed.npcs[10] = { n = 'Other Angler', m = 0, x = 1, y = 1, p = 'Fishing',
        t = { { 7734, 'Journeyman Fishing', 400, 50, 0 } } }
    ns.KnownRecipes = { IsKnown = function() return false end, Normalize = function(n) return n:lower() end,
        Strip = function(n) return n end }
    local function rankRows(maxRank, rank)
        ns.Professions = { Rows = function() return { { kind = 'Fishing', rank = rank, maxRank = maxRank } } end }
        local rows = ns.NpcSources.Unlearned('C1', false, 'Fishing')
        return rows
    end
    local rows = rankRows(75, 75)               -- maximum reached: next is Journeyman, two trainers teach it
    eq(#rows, 1); eq(rows[1].name, 'Journeyman Fishing'); eq(rows[1].kind, 'Fishing'); eq(rows[1].trainer, true)
    eq(rows[1].rankNote, 'Your Fishing skill is 75 / 75.')
    eq(#rows[1].sources, 2); eq(rows[1].price, 400); eq(rows[1].skill, 50); eq(rows[1].canLearn, true)
    eq(#rankRows(150, 80), 0)                    -- Journeyman known, Expert needs 125, the player has 80
    eq(#rankRows(150, 130), 1); eq(rankRows(150, 130)[1].name, 'Expert Fishing')
    eq(#rankRows(75, 30), 0)                     -- Journeyman needs 50 and the player has 30
    ns.Professions = { Rows = function() return { { kind = 'Fishing', rank = 75, maxRank = 75 } } end }
    UnitLevel = function() return 9 end
    eq(#rankRows(75, 75), 0)                     -- Journeyman needs character level 10
    UnitLevel = function() return 10 end
    eq(#rankRows(75, 75), 1)
    ns.db.npcs[9] = { name = 'Angler', profession = 'Fishing', mapID = 1, x = 0.1, y = 0.1, lastSeen = 1,
        trainer = { { name = 'Journeyman Fishing', skill = 50, cost = 500, level = 15 } } }
    ns.NpcSources.Invalidate()
    eq(#rankRows(75, 75), 1)                     -- the other trainer still reports level 10
    UnitLevel = function() return 14 end
    eq(#rankRows(75, 75), 1)
    UnitLevel = nil
    ns.Professions = { Rows = function() return {} end }
    eq(#ns.NpcSources.Unlearned('C1', false, 'Fishing'), 0)   -- the player has no Fishing at all
    ns.Professions = { Rows = function() return { { kind = 'Fishing', rank = 75, maxRank = 75 } } end }
    eq(#ns.NpcSources.Unlearned('C1', true, 'Fishing'), 0)    -- trainer only rows are hidden by the vendor filter
end)

test('the next rank of a profession comes from its cap, with the character level it needs', function()
    local ns = fresh()
    local N = ns.NpcSources
    ns.Professions = { Rows = function() return { { kind = 'Fishing', rank = 70, maxRank = 75 },
        { kind = 'Mining', rank = 300, maxRank = 300 }, { kind = 'Cooking', rank = 140, maxRank = 150 } } end }
    local next = N.NextRank('Fishing')
    eq(next.tier, 'Journeyman'); eq(next.cap, 150); eq(next.rank, 70); eq(next.maxRank, 75); eq(next.level, 10)
    eq(N.NextRank('Cooking').tier, 'Expert'); eq(N.NextRank('Cooking').level, 20)
    eq(N.NextRank('Mining'), nil)                                  -- the last rank is learned
    eq(N.NextRank('Alchemy'), nil)                                 -- not a profession of the character
end)

test('where the next rank is learned: trainers that teach it and vendors of its book, the character side only', function()
    local ns = fresh()
    local N = ns.NpcSources
    ns.Professions = { Rows = function() return { { kind = 'Cooking', rank = 145, maxRank = 150 },
        { kind = 'Alchemy', rank = 140, maxRank = 150 } } end }
    UnitFactionGroup = function() return 'Alliance' end
    ns.NpcSeed.npcs[20] = { n = 'Zed Cook', m = 0, x = 1, y = 1, s = 1, v = { { 16072, 'Cooking', 10000, 125 } } }
    ns.NpcSeed.npcs[21] = { n = 'Horde Cook', m = 1, x = 1, y = 1, s = 2, v = { { 16072, 'Cooking', 10000, 125 } } }
    ns.NpcSeed.npcs[22] = { n = 'Able Cook', m = 1, x = 1, y = 1, s = 3, v = { { 16072, 'Cooking', 10000, 125 } } }
    ns.NpcSeed.npcs[23] = { n = 'City Cook', m = 0, x = 1, y = 1, s = 1, p = 'Cooking', t = { { 2551, 'Journeyman Cook', 500, 50, 0 } } }
    ns.NpcSeed.npcs[30] = { n = 'Expert Alchemist', m = 1, x = 1, y = 1, s = 3, p = 'Alchemy',
        t = { { 3465, 'Expert Alchemist', 5000, 125, 0 } } }
    ns.NpcSeed.npcs[31] = { n = 'Journeyman Alchemist', m = 0, x = 1, y = 1, s = 1, p = 'Alchemy',
        t = { { 3464, 'Journeyman Alchemist', 500, 50, 0 } } }
    local where = N.NextRankSources('Cooking')
    eq(where.tier, 'Expert'); eq(#where.sources, 2)                -- the Horde vendor and the Journeyman trainer are out
    eq(where.sources[1].name, 'Able Cook'); eq(where.sources[1].role, 'Vendor'); eq(where.sources[1].itemID, 16072)
    eq(where.sources[2].name, 'Zed Cook')
    ns.db.npcs[20] = { name = 'Zed Cook', side = 'Alliance', lastSeen = 5, mapID = 1429, x = 0.1, y = 0.1,
        vendor = { { itemID = 16072, kind = 'Cooking', price = 10000, skill = 125 } } }
    N.Invalidate()
    eq(N.NextRankSources('Cooking').sources[1].name, 'Zed Cook')   -- a visited one first
    where = N.NextRankSources('Alchemy')
    eq(#where.sources, 1); eq(where.sources[1].name, 'Expert Alchemist'); eq(where.sources[1].role, 'Trainer')
    ns.Professions = { Rows = function() return { { kind = 'FirstAid', rank = 225, maxRank = 225 } } end }
    ns.NpcSeed.npcs[40] = { n = 'Horde Doctor', m = 0, x = 1, y = 1, s = 2 }
    ns.NpcSeed.npcs[41] = { n = 'Alliance Doctor', m = 1, x = 1, y = 1, s = 1 }
    ns.NpcSeed.rankQuests = { { 6622, 'Triage', 'FirstAid', 'Artisan', 225, 35, { 40 } },
        { 6624, 'Triage', 'FirstAid', 'Artisan', 225, 35, { 41 } } }
    where = N.NextRankSources('FirstAid')
    eq(where.tier, 'Artisan'); eq(#where.sources, 1); eq(where.sources[1].name, 'Alliance Doctor')
    eq(where.sources[1].role, 'Quest'); eq(where.sources[1].title, 'Triage'); eq(where.sources[1].questID, 6624)
    UnitFactionGroup = nil
    ns.Professions = { Rows = function() return { { kind = 'Cooking', rank = 300, maxRank = 300 } } end }
    eq(N.NextRankSources('Cooking'), nil)
end)

test('a required skill above the player rank is red and unknown requirements stay neutral', function()
    local ns = fresh()
    ns.Professions = { Rows = function() return { { kind = 'Alchemy', rank = 60 } } end }
    local t = tip()
    ns.NpcSources.FillTooltip(t, { kind = 'RecipeVendor', npcID = 2 })
    eq(t.doubles[1][1], '<white>Recipe: Item100</> <red>(225)</>')   -- needs 225, the player has 60
    eq(t.doubles[2][1], '<white>Recipe: Item101</> <gray>(n/a)</>')
    t = tip()
    ns.NpcSources.FillTooltip(t, { kind = 'Trainer', npcID = 1 })
    eq(t.doubles[1][1], '<white>Elixir of Minor Defense</> <gray>(1)</>')
    eq(t.doubles[2][1], '<white>Lesser Healing Potion</> <gray>(50)</>')   -- 60 is enough for 50
    ns.Professions = { Rows = function() return {} end }                   -- the player has no profession at all
    t = tip()
    ns.NpcSources.FillTooltip(t, { kind = 'Trainer', npcID = 1 })
    eq(t.doubles[1][1], '<white>Elixir of Minor Defense</> <red>(1)</>')
end)

test('skills come from the player professions and unknown evidence stays unknown', function()
    local ns = fresh()
    eq(ns.NpcSources.Skills(), nil)                                         -- no way to read professions
    eq(ns.NpcSources.CanLearn(nil, 'Alchemy', 50), nil)
    ns.Professions = { Rows = function() return { { kind = 'Alchemy', rank = 60 }, { kind = 'Cooking', rank = 5 } } end }
    local skills = ns.NpcSources.Skills()
    eq(skills.Alchemy, 60); eq(skills.Cooking, 5)
    eq(ns.NpcSources.CanLearn(skills, 'Alchemy', 60), true); eq(ns.NpcSources.CanLearn(skills, 'Alchemy', 61), false)
    eq(ns.NpcSources.CanLearn(skills, 'Tailoring', 1), false)                -- profession not learned
    eq(ns.NpcSources.CanLearn(skills, 'Alchemy', nil), nil)                  -- requirement unknown
    ns.Professions = { Rows = function() error('client unavailable') end }
    eq(ns.NpcSources.Skills(), nil)
end)

test('confirmed data is green, extra costs are noted and an empty list says so', function()
    local ns = fresh()
    ns.db.npcs[2] = { name = 'Seen Vendor', mapID = 1429, x = 0.2, y = 0.3, lastSeen = 1,
        vendor = { { itemID = 100, kind = 'Alchemy', price = 500, skill = 225, extendedCost = true } } }
    local t = tip()
    ns.NpcSources.FillTooltip(t, { kind = 'RecipeVendor', npcID = 2 })
    eq(t.lines[1], '<gold>Seen Vendor</>'); eq(t.lines[3], '<gold>Confirmed in game</>')
    eq(t.doubles[1][2], '5' .. SILVER .. ' <gray>+ extra cost</>')
    ns.db.npcs[1] = { name = 'Empty Trainer', profession = 'Alchemy', mapID = 1429, x = 0.5, y = 0.6, lastSeen = 1, trainer = {} }
    t = tip()
    ns.NpcSources.FillTooltip(t, { kind = 'Trainer', npcID = 1 })
    eq(t.lines[#t.lines], '<gray>No recipes recorded yet.</>')
end)

test('location gives the zone and coordinates, observed first, seed through world coordinates', function()
    local ns = fresh()
    local seedLocation = ns.NpcSources.Location(1)
    eq(seedLocation.zone, 'Zone 1429'); near(seedLocation.x, 10); near(seedLocation.y, 20); eq(seedLocation.confirmed, false)
    ns.db.npcs[1] = { name = 'T', profession = 'Alchemy', mapID = 1455, x = 0.684, y = 0.545, lastSeen = 1, trainer = {} }
    local seen = ns.NpcSources.Location(1)
    eq(seen.zone, 'Zone 1455'); near(seen.x, 68.4); near(seen.y, 54.5); eq(seen.confirmed, true)
    eq(ns.NpcSources.Location(99), nil)
    ns.settings.npcAxisSwap = true
    ns.db.npcs[1] = nil
    near(ns.NpcSources.Location(1).x, 20)
end)

test('sources tooltip lists every source with colored names, location and price', function()
    local ns = fresh()
    local t = tip()
    local row = { name = 'Lesser Healing Potion', kind = 'Alchemy', trainer = true, sources = {
        { npcID = 1, name = 'Alchemy Trainer', role = 'Trainer', price = 500 },
        { npcID = 2, name = 'Recipe Vendor', role = 'Vendor', price = nil } } }
    ns.NpcSources.FillSourcesTooltip(t, row)
    eq(t.lines[1], '<white>Lesser Healing Potion</>')
    eq(t.doubles[1][1], '<green>Alchemy Trainer</> <gray>(Trainer)</>'); eq(t.doubles[1][2], '5' .. SILVER)
    eq(t.lines[2], '<gray>Zone 1429 10.0, 20.0, not yet confirmed in game</>')
    eq(t.doubles[2][1], '<green>Recipe Vendor</> <gray>(Vendor)</>'); eq(t.doubles[2][2], '<gray>price n/a</>')
    eq(t.lines[#t.lines], '<gray>Click the row to open the map and mark the NPCs; click again to clear the mark.</>')
    eq(t.smallLines, 5)
end)

local clock = 100
GetTime = function() return clock end

test('a highlighted npc is remembered for a while and overrides the visibility filters', function()
    local ns = fresh()
    clock = 100
    eq(ns.NpcSources.IsHighlighted(1), false); eq(ns.NpcSources.HasHighlight(), false)
    ns.settings.mapTrainers = false; ns.settings.mapRecipeVendors = false; ns.settings.mapRepairVendors = false
    eq(ns.NpcSources.Enabled(), false); eq(#ns.NpcSources.List(1429), 0)
    ns.NpcSources.SetHighlight({ 1 })
    eq(ns.NpcSources.IsHighlighted(1), true); eq(ns.NpcSources.IsHighlighted(2), false)
    eq(ns.NpcSources.Enabled(), true)                      -- the pin must be drawn although the toggles are off
    local list = ns.NpcSources.List(1429)
    eq(#list, 1); eq(list[1].npcID, 1)
    ns.settings.mapNpcProfessions.Alchemy = false          -- a hidden profession cannot hide it either
    eq(#ns.NpcSources.List(1429), 1)
    clock = 100 + 299; eq(ns.NpcSources.IsHighlighted(1), true)
    clock = 100 + 301; eq(ns.NpcSources.IsHighlighted(1), false); eq(ns.NpcSources.HasHighlight(), false)
    eq(#ns.NpcSources.List(1429), 0)
    clock = 100
end)

test('setting a new highlight replaces the old one and an empty list clears it', function()
    local ns = fresh()
    clock = 100
    ns.NpcSources.SetHighlight({ 1, 2 })
    eq(ns.NpcSources.IsHighlighted(1), true); eq(ns.NpcSources.IsHighlighted(2), true)
    ns.NpcSources.SetHighlight({ 2 })
    eq(ns.NpcSources.IsHighlighted(1), false); eq(ns.NpcSources.IsHighlighted(2), true)
    ns.NpcSources.SetHighlight(nil)
    eq(ns.NpcSources.HasHighlight(), false)
    ns.NpcSources.SetHighlight({ 1 }); ns.NpcSources.SetHighlight({})
    eq(ns.NpcSources.HasHighlight(), false)
end)

test('a highlight expiry redraws the pins once', function()
    local ns = fresh()
    clock = 100
    local timers, redraws = {}, 0
    C_Timer = { After = function(delay, fn) timers[#timers + 1] = { delay, fn } end }
    ns.Map = { Update = function() redraws = redraws + 1 end }
    ns.Minimap = { Update = function() redraws = redraws + 1 end }
    ns.NpcSources.SetHighlight({ 1 })
    eq(#timers, 1); eq(timers[1][1], 301)
    clock = 100 + 301
    timers[1][2](); eq(redraws, 2)
    C_Timer = nil
    clock = 100
end)

test('nearest reports the closest visible pin to the player', function()
    local ns = fresh()
    player.mapID, player.x, player.y = 1429, 0.1, 0.2
    local node, distance = ns.NpcSources.Nearest()
    eq(node.npcID, 1); assert(distance < 0.001)
end)

test('repair vendors are pins of their own: Classic flag, a visit confirms or corrects, side and switch', function()
    local ns = fresh()
    ns.NpcSeed.npcs[20] = { n = 'Armorer', m = 0, x = 12, y = 22, s = 1, r = 1 }
    ns.NpcSeed.npcs[21] = { n = 'Horde Armorer', m = 0, x = 13, y = 23, s = 2, r = 1 }
    ns.NpcSeed.npcs[22] = { n = 'Not Repairing Now', m = 0, x = 14, y = 24, s = 1, r = 1 }
    ns.NpcSeed.npcs[2].r = 1                                  -- the recipe vendor also repairs: two pins
    ns.db.npcs[22] = { name = 'Not Repairing Now', mapID = 1429, x = 0.14, y = 0.24, repairs = false }
    ns.db.npcs[23] = { name = 'Forever Smith', mapID = 1429, x = 0.15, y = 0.25, repairs = true, side = 'Alliance' }
    ns.NpcSources.Invalidate()
    eq(ns.NpcSources.Record(20).repairs, true); eq(ns.NpcSources.Record(22).repairs, false)
    eq(ns.NpcSources.Record(1).repairs, nil)
    UnitFactionGroup = function() return 'Alliance' end
    local function repairers()
        local ids = {}
        for _, node in ipairs(ns.NpcSources.List(1429)) do if node.kind == 'Repair' then ids[#ids + 1] = node.npcID end end
        table.sort(ids)
        return table.concat(ids, ',')
    end
    eq(repairers(), '2,20,23')                                -- not the Horde one, not the one a visit corrected
    assert(ns.NpcSources.Enabled())
    ns.settings.mapRepairVendors = false
    eq(repairers(), '')
    ns.settings.mapTrainers, ns.settings.mapRecipeVendors = false, false
    eq(ns.NpcSources.Enabled(), false)
    ns.settings.mapRepairVendors = true
    assert(ns.NpcSources.Enabled())
    local tip = { lines = {} }
    function tip:AddLine(text) self.lines[#self.lines + 1] = text end
    ns.NpcSources.FillTooltip(tip, { kind = 'Repair', npcID = 23 })
    eq(tip.lines[1], '<gold>Forever Smith</>')
    eq(tip.lines[2], '<gray>Repairs equipment</>')
    assert(tip.lines[3]:find('Confirmed in game', 1, true))
    tip.lines = {}
    ns.NpcSources.FillTooltip(tip, { kind = 'Repair', npcID = 20 })
    eq(tip.lines[3], '<gray>Not yet confirmed in game</>')
    UnitFactionGroup = nil
end)

test('settings defaults preserve explicit choices', function()
    local ns = {}
    assert(loadfile('TitanGatheredForever/Settings.lua'))('TitanGatheredForever', ns)
    local saved, settings = ns.Settings.Initialize({ schema = 1, settings = { mapTrainers = false } })
    eq(settings.mapTrainers, false); eq(settings.mapRecipeVendors, true); eq(settings.recordNpcs, true)
    eq(settings.npcAxisSwap, false); eq(type(settings.mapNpcProfessions), 'table'); eq(settings.mapRepairVendors, true)
    eq(type(saved.npcs), 'table'); eq(type(saved.knownRecipes), 'table')
end)

test('merchants that sell a profession item are listed cheapest unit price first, with zone and money text', function()
    local ns = fresh()
    ns.db.npcs[10] = { name = 'Dear Dan', mapID = 1429, x = 0.3, y = 0.4, lastSeen = 5,
        goods = { { itemID = 2320, price = 500, stack = 5 } } }                       -- 100 each
    ns.db.npcs[11] = { name = 'Cheap Cora', mapID = 1430, x = 0.1, y = 0.2, lastSeen = 6,
        goods = { { itemID = 2320, price = 250, stack = 5 }, { itemID = 99, price = 1, stack = 1 } } }   -- 50 each
    ns.db.npcs[12] = { name = 'Odd Ora', mapID = 1429, x = 0.5, y = 0.5, lastSeen = 7,
        goods = { { itemID = 2320, extendedCost = true, stack = 1 } } }
    ns.NpcSources.Invalidate()
    local vendors = ns.NpcSources.VendorsFor(2320)
    eq(#vendors, 3); eq(vendors[1].name, 'Cheap Cora'); eq(vendors[2].name, 'Dear Dan'); eq(vendors[3].name, 'Odd Ora')
    eq(vendors[1].zone, 'Zone 1430'); eq(vendors[1].mapID, 1430); eq(vendors[1].unit, 50)
    eq(ns.NpcSources.UnitPriceText(vendors[1]), '50' .. COPPER .. ' each'); eq(ns.NpcSources.UnitPriceText(vendors[3]), 'special cost')
    eq(#ns.NpcSources.VendorsFor(99), 1); eq(#ns.NpcSources.VendorsFor(12345), 0)
end)

test('a merchant with goods only shows on the map only while it is marked, and the tooltip lists its goods', function()
    local ns = fresh()
    ns.db.npcs[10] = { name = 'Goods Gus', mapID = 1429, x = 0.3, y = 0.4, lastSeen = 5,
        goods = { { itemID = 2320, price = 500, stack = 5 } } }
    ns.NpcSources.Invalidate()
    local found
    for _, node in ipairs(ns.NpcSources.Nodes(1429)) do if node.npcID == 10 then found = node end end
    assert(found, 'the merchant has a node'); eq(found.kind, 'RecipeVendor')
    eq(ns.NpcSources.Visible(found), false)                -- no recipes: no ordinary pin
    GetTime = function() return 100 end
    ns.NpcSources.SetHighlight({ 10 }); eq(ns.NpcSources.Visible(found), true); ns.NpcSources.SetHighlight(nil)
    local tip = { lines = {} }
    function tip:AddLine(text) self.lines[#self.lines + 1] = text end
    function tip:AddDoubleLine(left, right) self.lines[#self.lines + 1] = left .. ' | ' .. right end
    ns.NpcSources.FillTooltip(tip, found)
    local combined = table.concat(tip.lines, '\n')
    assert(combined:find('Also sells for the professions', 1, true)); assert(combined:find('Recipe: Item2320', 1, true))
    assert(not combined:find('No recipes recorded yet', 1, true))
end)

test('only the professions of installed addons have pins, trainers and unlearned recipes', function()
    local ns = fresh()
    ns.KnownRecipes = nil
    assert(loadfile('TitanGatheredForever/KnownRecipes.lua'))('TitanGatheredForever', ns)
    ns.KnownRecipes.Record('C1', 'Alchemy', {}, 1); ns.KnownRecipes.Record('C1', 'Cooking', {}, 1)
    ns.NpcSources.Invalidate()
    local installedKinds = { Alchemy = true }
    ns.Catalog = { Installed = function(kind) return installedKinds[kind] == true end }
    local function ids(nodes) local list = {} for _, node in ipairs(nodes) do list[#list + 1] = node.kind .. node.npcID end return table.concat(list, ',') end
    eq(ids(ns.NpcSources.Nodes(1429)), 'Trainer1,RecipeVendor2')
    local vendor
    for _, node in ipairs(ns.NpcSources.Nodes(1429)) do if node.kind == 'RecipeVendor' then vendor = node end end
    eq(vendor.professions.Alchemy, true); eq(vendor.professions.Cooking, nil)          -- the Cooking recipes are not carried
    local rows = ns.NpcSources.Unlearned('C1', false)
    for _, row in ipairs(rows) do eq(row.kind, 'Alchemy') end
    eq(#ns.NpcSources.Trainers('all'), 1)
    local list = ns.NpcSources.InstalledKinds(ns.NpcSources.RecipeKinds); eq(#list, 1); eq(list[1], 'Alchemy')
    installedKinds = {}                                                                -- no profession addon at all
    ns.NpcSources.Invalidate()
    eq(#ns.NpcSources.Nodes(1429), 0); eq(#ns.NpcSources.Unlearned('C1', false), 0); eq(#ns.NpcSources.Trainers('all'), 0)
    eq(#ns.NpcSources.InstalledKinds(), 0)
    ns.Catalog = nil                                                                   -- without a catalogue everything counts
    ns.NpcSources.Invalidate()
    assert(#ns.NpcSources.Nodes(1429) > 0)
end)

test('a continent point moves to the zone under it, never to a dungeon', function()
    local ns = fresh()
    local saved = { C_Map.GetMapInfoAtPosition, C_Map.GetMapPosFromWorldPos, C_Map.GetMapRectOnMap }
    local child
    C_Map.GetMapInfoAtPosition = function(mapID) if mapID == 1415 then return child end end
    C_Map.GetMapPosFromWorldPos = function(_, vector, mapID) return mapID or 1415, CreateVector2D(vector.x / 100, vector.y / 100) end
    child = { mapID = 1434, mapType = 3 }                                             -- the zone's own conversion
    local m, x, y = ns.NpcSources.WorldPlace(0, 40, 60); eq(m, 1434); eq(x, 0.4); eq(y, 0.6)
    C_Map.GetMapPosFromWorldPos = function(_, vector, mapID)                          -- off the zone: use the rectangle
        if mapID then return mapID, CreateVector2D(2, 2) end
        return 1415, CreateVector2D(0.5, 0.75)
    end
    C_Map.GetMapRectOnMap = function() return 0.25, 0.75, 0.5, 1 end
    m, x, y = ns.NpcSources.WorldPlace(0, 40, 60); eq(m, 1434); eq(x, 0.5); eq(y, 0.5)
    child = { mapID = 1583, mapType = 4 }                                             -- a dungeon is not a zone
    m, x, y = ns.NpcSources.WorldPlace(0, 40, 60); eq(m, 1415); eq(x, 0.5); eq(y, 0.75)
    child = nil                                                                       -- nothing under it
    m = ns.NpcSources.WorldPlace(0, 40, 60); eq(m, 1415)
    C_Map.GetMapInfoAtPosition, C_Map.GetMapPosFromWorldPos, C_Map.GetMapRectOnMap = saved[1], saved[2], saved[3]
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS npc sources ' .. #tests .. ' checks')
