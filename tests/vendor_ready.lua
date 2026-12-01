-- Recipes that are ready after a vendor trip: which goods the character's side can buy, how many crafts the other
-- materials allow, and what to buy.
local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end

local CLOTH, THREAD, DYE = 2589, 2320, 2324

local function bags(counts, state, bank)
    return { Get = function(_, id)
        if state == 'unknown' then return { bagsState = 'unknown', bankState = 'unknown' } end
        return { bags = counts[id] or 0, bagsState = 'current', bank = bank and bank[id] or 0, bankState = bank and 'cached' or 'unknown' }
    end }
end

local function fresh(npcs, seed)
    local ns = { IsPublic = function() return true end, db = { npcs = npcs or {}, knownRecipes = {} }, characterID = 'C1' }
    ns.VendorSeed = { items = seed or {} }
    ns.Style = { gold = 'gold', white = 'white', gray = 'gray', Small = function() end,
        Note = function(tip, text) tip:AddLine(text) end }
    dofile('tests/style_stub.lua')(ns.Style)
    ns.Style.ItemLabel = function(id) return 'Item ' .. id end
    ns.Economy = { Coin = function(c) return c .. 'c' end }
    ns.NpcSources = { Location = function(id) return { zone = 'Zone ' .. id } end, Label = function(k) return k end }
    assert(loadfile('TitanGatheredForever/VendorReady.lua'))('TitanGatheredForever', ns)
    return ns, ns.VendorReady
end

local alliance = { [1] = { name = 'Tailor', side = 'Alliance', goods = { { itemID = THREAD, price = 10, stack = 1 } } } }
local reagents = { { CLOTH, 2 }, { THREAD, 1 } }

test('crafts after buying the vendor goods: the other materials set the limit', function()
    local _, V = fresh(alliance)
    local r = V.Recipe(reagents, bags({ [CLOTH] = 10 }), 'Alliance', false)
    eq(r.now, 0); eq(r.after, 5)
    eq(#r.buy, 1); eq(r.buy[1].itemID, THREAD); eq(r.buy[1].need, 5); eq(r.buy[1].perCraft, 1); eq(r.buy[1].source, 'seen')
    eq(r.buy[1].vendor.name, 'Tailor'); eq(r.cost, 50); eq(r.estimated, false)
end)

test('a vendor of the other side does not count', function()
    local _, V = fresh(alliance)
    eq(V.Recipe(reagents, bags({ [CLOTH] = 10 }), 'Horde', false).after, nil)
end)

test('a vendor seen before sides were recorded does not count, the Classic seed does', function()
    local old = { [1] = { name = 'Tailor', goods = { { itemID = THREAD, price = 10, stack = 1 } } } }
    local _, V = fresh(old)
    eq(V.Recipe(reagents, bags({ [CLOTH] = 10 }), 'Alliance', false).after, nil)
    _, V = fresh(old, { [THREAD] = { 1, 12 } })
    local r = V.Recipe(reagents, bags({ [CLOTH] = 10 }), 'Alliance', false)
    eq(r.after, 5); eq(r.buy[1].source, 'classic')
    eq(r.buy[1].unit, nil); eq(r.cost, nil)                           -- a Classic price is not a WoW Forever price
    eq(V.Recipe(reagents, bags({ [CLOTH] = 10 }), 'Horde', false).after, nil)   -- the seed says Alliance only
end)

test('a neutral vendor counts for both sides', function()
    local _, V = fresh({ [1] = { name = 'Goblin', side = 'Neutral', goods = { { itemID = THREAD, price = 10, stack = 1 } } } })
    eq(V.Recipe(reagents, bags({ [CLOTH] = 10 }), 'Horde', false).after, 5)
end)

test('limited stock and goods paid with something else do not count', function()
    local _, V = fresh({ [1] = { name = 'T', side = 'Alliance', goods = { { itemID = THREAD, price = 10, stack = 1, stock = 3 } } } })
    eq(V.Recipe(reagents, bags({ [CLOTH] = 10 }), 'Alliance', false).after, nil)
    _, V = fresh({ [1] = { name = 'T', side = 'Alliance', goods = { { itemID = THREAD, stack = 1, extendedCost = true } } } })
    eq(V.Recipe(reagents, bags({ [CLOTH] = 10 }), 'Alliance', false).after, nil)
end)

test('a recipe made only of vendor goods is left out', function()
    local _, V = fresh(alliance)
    eq(V.Recipe({ { THREAD, 1 } }, bags({}), 'Alliance', false).after, nil)
end)

test('unknown bags give no numbers', function()
    local _, V = fresh(alliance)
    local r = V.Recipe(reagents, bags({}, 'unknown'), 'Alliance', false)
    eq(r.now, nil); eq(r.after, nil)
end)

test('nothing is shown when the bags already allow as many crafts', function()
    local _, V = fresh(alliance)
    local r = V.Recipe(reagents, bags({ [CLOTH] = 10, [THREAD] = 5 }), 'Alliance', false)
    eq(r.now, 5); eq(r.after, nil)
end)

test('a missing reagent that no vendor sells blocks the number', function()
    local _, V = fresh(alliance)
    eq(V.Recipe({ { CLOTH, 2 }, { THREAD, 1 }, { DYE, 1 } }, bags({ [CLOTH] = 10 }), 'Alliance', false).after, nil)
end)

test('the bank always counts: what to take from it and what is left to buy; a missing price leaves the cost unknown', function()
    local _, V = fresh({ [1] = { name = 'T', side = 'Alliance', goods = { { itemID = THREAD, stack = 1 } } } })
    local r = V.Recipe(reagents, bags({ [CLOTH] = 2 }, nil, { [CLOTH] = 4, [THREAD] = 1 }), 'Alliance')
    eq(r.now, 0)                                                     -- the game's own count: the bags only
    eq(r.after, 3)                                                   -- six cloth in bags and bank
    eq(#r.take, 2); eq(r.take[1].itemID, CLOTH); eq(r.take[1].take, 4); eq(r.take[2].itemID, THREAD); eq(r.take[2].take, 1)
    eq(#r.buy, 1); eq(r.buy[1].itemID, THREAD); eq(r.buy[1].need, 2); eq(r.cost, nil)
end)

test('everything in bags and bank: craftable after a bank trip, nothing to buy', function()
    local _, V = fresh(alliance)
    local r = V.Recipe(reagents, bags({}, nil, { [CLOTH] = 4, [THREAD] = 5 }), 'Alliance')
    eq(r.now, 0); eq(r.after, 2); eq(#r.buy, 0); eq(#r.take, 2); eq(r.take[1].take, 4); eq(r.take[2].take, 2)
    eq(r.cost, 0)
end)

test('a reagent no vendor sells, missing from bags and bank, still blocks the number', function()
    local _, V = fresh(alliance)
    eq(V.Recipe({ { CLOTH, 2 }, { THREAD, 1 }, { DYE, 1 } }, bags({ [CLOTH] = 10 }, nil, { [CLOTH] = 4 }), 'Alliance').after, nil)
    eq(V.Recipe({ { CLOTH, 2 }, { THREAD, 1 }, { DYE, 1 } }, bags({ [CLOTH] = 10 }, nil, { [DYE] = 3 }), 'Alliance').after, 3)
end)

test('the index counts learned recipes ready after a vendor trip and is dropped on invalidate', function()
    local ns, V = fresh(alliance)
    local learned = { [11] = true, [12] = true, [13] = false }
    ns.Catalog = { Book = function() return {
        [11] = { 100, 'Tailoring', { { CLOTH, 2 }, { THREAD, 1 } }, 'Tailoring' },
        [12] = { 101, 'Tailoring', { { CLOTH, 20 }, { THREAD, 1 } }, 'Tailoring' },
        [13] = { 102, 'Tailoring', { { CLOTH, 1 }, { THREAD, 1 } }, 'Tailoring' },
        [14] = { 103, 'Alchemy', { { CLOTH, 1 }, { THREAD, 1 } }, 'Alchemy' } } end,
        ExtraRecipes = function() return {} end }
    ns.Profit = { Learned = function(_, _, id) return learned[id] end, Name = function(id) return 'R' .. id end }
    ns.inventory = bags({ [CLOTH] = 10 })
    V.Side = function() return 'Alliance' end
    eq(V.Count('C1', 'Tailoring'), 1)
    eq(V.Index('C1')[11].after, 5); eq(V.Index('C1')[12].after, nil); eq(V.Index('C1')[13], nil)
    ns.inventory = bags({ [CLOTH] = 8 })
    eq(V.Index('C1')[11].after, 5)                                   -- cached
    V.Invalidate()
    eq(V.Index('C1')[11].after, 4)
end)

test('the tooltip section lists what to buy with prices, the source and the total', function()
    local _, V = fresh(nil, { [THREAD] = { 1, 12 } })
    local lines = {}
    local tip = { AddLine = function(_, text) lines[#lines + 1] = text end,
        AddDoubleLine = function(_, left, right) lines[#lines + 1] = left .. ' | ' .. right end }
    V.TooltipSection(tip, V.Recipe(reagents, bags({ [CLOTH] = 10 }, nil, { [THREAD] = 2 }), 'Alliance', false))
    local text = table.concat(lines, '\n')
    assert(text:find('buy from a vendor', 1, true), text)
    assert(text:find('Item 2320', 1, true) and text:find('5', 1, true), text)
    assert(text:find('price unknown', 1, true) and not text:find('12c', 1, true), text)   -- no Classic price
    assert(text:find('Classic data', 1, true), text)
    assert(text:find('Take from the bank', 1, true), text)
    assert(text:find('Item 2320 | |cgold x|r|cwhite2|r', 1, true) or text:find('Item 2320|cgold x|r|cwhite2|r', 1, true), text)
    assert(text:find('|cgold x|r|cwhite3|r', 1, true), text)              -- five crafts: two from the bank, three to buy
    lines = {}
    _, V = fresh(alliance)
    V.TooltipSection(tip, V.Recipe(reagents, bags({ [CLOTH] = 10 }), 'Alliance', false))
    text = table.concat(lines, '\n')
    assert(text:find('|cwhiteTailor, Zone 1|r', 1, true), text)       -- the vendor and the zone are data
end)

test('a change clears the index and refreshes the open views once, after the bags were read', function()
    local ns, V = fresh(alliance)
    local refreshed = 0
    ns.ProfitBrowser = { Refresh = function() refreshed = refreshed + 1 end, window = { IsShown = function() return true end } }
    local calls = 0
    ns.Catalog = { Book = function() calls = calls + 1 return {} end, ExtraRecipes = function() return {} end }
    ns.Profit = { Learned = function() return true end, Name = function() return 'R' end }
    ns.inventory = bags({}); V.Side = function() return 'Alliance' end
    V.Index('C1'); V.Index('C1'); eq(calls, 1)
    local queue = {}
    C_Timer = { After = function(_, fn) queue[#queue + 1] = fn end }
    V.Changed(); V.Changed()
    eq(#queue, 1); eq(refreshed, 0)                                   -- one refresh on the next frame for a burst
    queue[1]()
    eq(refreshed, 1)
    V.Index('C1'); eq(calls, 2)
    ns.ProfitBrowser.window = nil                                     -- nothing open: nothing to draw, no timer
    V.Changed(); eq(#queue, 1)
    C_Timer = nil
end)

test('what a vendor sells is read once per item and side until the next change', function()
    local ns, V = fresh(alliance)
    eq(V.Sold(THREAD, 'Alliance').unit, 10)
    ns.db.npcs[1].goods[1].price = 20
    eq(V.Sold(THREAD, 'Alliance').unit, 10)                           -- cached
    V.Invalidate()
    eq(V.Sold(THREAD, 'Alliance').unit, 20)
end)

test('the count of one profession comes from the one index of the character', function()
    local ns, V = fresh(alliance)
    local built = 0
    ns.Catalog = { Book = function() built = built + 1 return {
        [11] = { 100, 'Tailoring', { { CLOTH, 2 }, { THREAD, 1 } } }, [14] = { 103, 'Alchemy', { { CLOTH, 1 }, { THREAD, 1 } } } } end,
        ExtraRecipes = function() return {} end }
    ns.Profit = { Learned = function() return true end, Name = function() return 'R' end }
    ns.inventory = bags({ [CLOTH] = 10 }); V.Side = function() return 'Alliance' end
    eq(V.Count('C1', 'Tailoring'), 1); eq(V.Count('C1', 'Alchemy'), 1); eq(V.Count('C1', 'Cooking'), 0)
    eq(V.Index('C1')[14].after, 10)
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS vendor ready ' .. #tests .. ' checks')
