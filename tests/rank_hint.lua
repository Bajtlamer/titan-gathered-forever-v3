-- The hint where to learn the next profession rank, once the skill reaches 90 % of the cap.
local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end
local function strip(text)
    text = tostring(text):gsub('|r', '')
    for _, color in ipairs({ 'gold', 'white', 'green', 'gray' }) do text = text:gsub('|c' .. color, '') end
    return text
end

local function fresh(where)
    local ns = { characterID = 'C1', settings = {}, db = {}, printed = {} }
    ns.Print = function(text) ns.printed[#ns.printed + 1] = text end
    ns.Style = { gray = 'gray' }
    dofile('tests/style_stub.lua')(ns.Style)
    ns.NpcSources = { Label = function(kind) return ({ FirstAid = 'First Aid' })[kind] or kind end,
        RANK_BOOK_NAMES = { [16072] = 'Expert Cookbook' },
        NextRankSources = function(kind) ns.walked = (ns.walked or 0) + 1; return where[kind] end,
        NextRank = function(kind) return where[kind] end }
    ns.Professions = { Rows = function()
        local rows = {}
        for kind, entry in pairs(where) do rows[#rows + 1] = { kind = kind, rank = entry.rank, maxRank = entry.maxRank } end
        table.sort(rows, function(a, b) return a.kind < b.kind end)
        return rows
    end }
    UnitLevel = function() return 30 end
    assert(loadfile('TitanGatheredForever/RankHint.lua'))('TitanGatheredForever', ns)
    return ns, ns.RankHint
end

local function trainer(name, zone) return { name = name, role = 'Trainer', zone = zone, x = 32.6, y = 43.8 } end

test('below 90 % of the cap there is no hint; from 90 % the nearest trainer and how many more', function()
    local where = { Alchemy = { tier = 'Expert', cap = 225, rank = 134, maxRank = 150, level = 20,
        sources = { trainer('Kylanna', 'Feralas'), trainer('Other', 'Stranglethorn Vale'), trainer('Third', 'Tanaris') } } }
    local ns, H = fresh(where)
    eq(H.Line('Alchemy'), nil)                                         -- 134 of 150 is below 135
    eq(ns.walked, nil)                                                 -- the NPCs are not walked below the share
    where.Alchemy.rank = 135
    eq(strip(H.Line('Alchemy')), 'Next: Expert (225) at Kylanna, Feralas 32.6, 43.8 (+2 more)')
    where.Alchemy.sources = { trainer('Kylanna', 'Feralas') }
    eq(strip(H.Line('Alchemy')), 'Next: Expert (225) at Kylanna, Feralas 32.6, 43.8')
end)

test('a rank from a book names the book and its vendor; a missing level or source says so', function()
    local where = { Cooking = { tier = 'Expert', cap = 225, rank = 150, maxRank = 150, level = 20,
        sources = { { name = 'Shandrina', role = 'Vendor', itemID = 16072, zone = 'Ashenvale', x = 50, y = 67 } } } }
    local _, H = fresh(where)
    eq(strip(H.Line('Cooking')), 'Next: Expert (225): the book Expert Cookbook from Shandrina, Ashenvale 50.0, 67.0')
    UnitLevel = function() return 15 end
    eq(strip(H.Line('Cooking')), 'Next: Expert (225) needs character level 20')
    UnitLevel = function() return 30 end
    where.Cooking.sources = {}
    eq(strip(H.Line('Cooking')), 'Next: Expert (225), no known trainer or book yet')
    where.Cooking.sources = { { name = 'Dirge', role = 'Quest', title = 'Clamlette Surprise', zone = 'Tanaris', x = 52, y = 28 } }
    eq(strip(H.Line('Cooking')), 'Next: Expert (225): the quest Clamlette Surprise from Dirge, Tanaris 52.0, 28.0')
    where.Cooking.sources = { { name = 'Somebody', role = 'Trainer' } }
    eq(strip(H.Line('Cooking')), 'Next: Expert (225) at Somebody')     -- position unknown
end)

test('the alert comes once per character, profession and rank, and the option hides hint and alert', function()
    local where = { Alchemy = { tier = 'Expert', cap = 225, rank = 140, maxRank = 150, level = 20,
        sources = { trainer('Kylanna', 'Feralas') } },
        Mining = { tier = 'Artisan', cap = 300, rank = 100, maxRank = 225, level = 35, sources = {} } }
    local ns, H = fresh(where)
    local shown = {}
    UIErrorsFrame = { AddMessage = function(_, text) shown[#shown + 1] = text end }
    H.Check()
    eq(#ns.printed, 1); eq(#shown, 1)
    eq(strip(ns.printed[1]), 'Alchemy 140/150: Next: Expert (225) at Kylanna, Feralas 32.6, 43.8')
    H.Check(); eq(#ns.printed, 1)                                       -- once
    eq(ns.db.rankHints.C1.Alchemy, 225)
    where.Alchemy = { tier = 'Artisan', cap = 300, rank = 220, maxRank = 225, level = 35, sources = {} }
    H.Check(); eq(#ns.printed, 2)                                       -- the next rank alerts again
    ns.settings.rankHints = false
    where.Mining.rank = 220
    H.Check(); eq(#ns.printed, 2); eq(H.Line('Mining'), nil)
    UIErrorsFrame = nil
end)

test('the tooltip gets a line under each profession that is due', function()
    local where = { Alchemy = { tier = 'Expert', cap = 225, rank = 140, maxRank = 150, level = 20,
        sources = { trainer('Kylanna', 'Feralas') } } }
    local _, H = fresh(where)
    local tip = { lines = {} }
    function tip:AddLine(text) self.lines[#self.lines + 1] = text end
    H.AddTooltipLine(tip, 'Alchemy'); H.AddTooltipLine(tip, 'Mining')
    eq(#tip.lines, 1)
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS rank hint ' .. #tests .. ' checks')
