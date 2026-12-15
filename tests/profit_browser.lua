local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end

local function plain(text) return (tostring(text):gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '')) end

local function strip(text) return (tostring(text):gsub('<[^>]*>', '')) end
local function newNs()
    local ns = { IsPublic = function() return true end, characterID = 'C1', db = { recipeMakes = {}, knownRecipes = {} }, settings = {},
        Style = { gold = 'gold', gray = 'gray', green = 'green', white = 'white', red = 'red', orange = 'orange',
            Text = function(color, text) return '<' .. color .. '>' .. text .. '</>' end } }
    dofile('tests/style_stub.lua')(ns.Style)
    assert(loadfile('TitanGatheredForever/Catalog.lua'))('TitanGatheredForever', ns)
    ns.Catalog.RegisterModule({ id = 'Alchemy', label = 'Alchemy', items = {}, recipes = {}, book = {
        [101] = { 5001, { { 1, 2 }, { 2, 1 } } }, [102] = { 5002, { { 1, 1 } } } } })
    ns.Catalog.RegisterModule({ id = 'FirstAid', label = 'First Aid', items = {}, recipes = {}, book = {
        [103] = { 5003, { { 3, 1 } } } } })
    ns.AuctionScan = { Price = function(id)
        local prices = { [1] = 100, [2] = 50, [5001] = 1000, [5002] = 80 }
        return prices[id] and { min = prices[id], n = 3 } or nil
    end }
    ns.NpcSources = { VendorsFor = function() return {} end, Label = function(kind) return kind == 'FirstAid' and 'First Aid' or kind end,
        Coin = function(copper) return copper .. 'c' end }
    C_Item = { GetItemInfo = function(id) if id == 5003 then return 'Bandage', nil, 1, 1, 1, 't', 's', 1, '', 1, 200 end return 'Item' .. id end }
    C_Spell = { GetSpellInfo = function(id) return ({ [101] = { name = 'Potion A' }, [102] = { name = 'Potion B' } })[id] end }
    assert(loadfile('TitanGatheredForever/KnownRecipes.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/Economy.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/Profit.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/Navigation.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/ColumnSort.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/ProfitBrowser.lua'))('TitanGatheredForever', ns)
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
    function tip:SetItemByID(id) self.item = id end
    function tip:Show() self.visible = true end
    function tip:Hide() self.visible = false end
    UIParent, UISpecialFrames, GameTooltip = frame(), {}, tip
    return tip
end
local function scriptsOf(f) return rawget(f, 'scripts') or {} end

test('rows show the materials, the auction after the fee, the vendor, where to sell and the colored profit', function()
    local ns = newNs()
    installFrames()
    local B = ns.ProfitBrowser
    B.mine = false
    local rows = ns.Profit.Rows('C1', {})
    local cells = B.Cells(rows[1])                                   -- Potion A: profit 700, one per craft assumed
    eq(cells[1], 'Potion A'); eq(cells[2], 'Alchemy'); eq(cells[3], '250c'); eq(cells[4], '950c')
    eq(cells[5], '3'); eq(cells[6], '<gray>n/a</>'); eq(cells[7], 'Auction'); eq(cells[8], '<green>+700c</>*')
    cells = B.Cells(rows[2])                                         -- Potion B: a loss
    eq(cells[1], 'Potion B'); eq(cells[8], '<red>-24c</>*')
    cells = B.Cells(rows[3])                                         -- Bandage: a material has no price
    eq(cells[1], 'Bandage'); eq(cells[3], '<gray>n/a</>'); eq(cells[4], '<gray>n/a</>'); eq(cells[5], '<gray>n/a</>')
    eq(cells[6], '200c'); eq(cells[7], 'Vendor'); eq(cells[8], '<gray>n/a</>')
    ns.db.recipeMakes[101] = { 1, 1 }                                -- seen in the reagent window: no star any more
    rows = ns.Profit.Rows('C1', {}); eq(B.Cells(rows[1])[8], '<green>+700c</>')
    ns.db.recipeMakes[101] = { 2, 4 }                                -- a craft makes three on average: the name says so
    rows = ns.Profit.Rows('C1', {}); eq(B.Cells(rows[1])[1], 'Potion A<gray> x3</>')
    ns.db.recipeMakes[101] = { 1, 2 }; rows = ns.Profit.Rows('C1', {}); eq(B.Cells(rows[1])[1], 'Potion A<gray> x1.5</>')
end)

test('a few auctions behind a price are marked, and thin markets are hidden unless all markets are asked for', function()
    local ns = newNs()
    installFrames()
    ns.AuctionScan.Price = function(id)
        local prices = { [1] = { 100, 9 }, [2] = { 50, 9 }, [5001] = { 1000, 1 }, [5002] = { 80, 999 } }
        local p = prices[id]
        return p and { min = p[1], n = p[2] } or nil
    end
    local B = ns.ProfitBrowser
    local rows = ns.Profit.Rows('C1', {})
    eq(#rows, 3)
    eq(B.Cells(rows[1])[5], '<orange>1</>')                          -- one auction: thin
    local other
    for _, row in ipairs(rows) do if row.recipeID == 102 then other = row end end
    eq(B.Cells(other)[5], '999+')                                    -- capped number of auctions
    B.mine, B.kind = false, nil                                       -- All recipes, All professions
    B.Show()
    eq(B.minAuctions, 3); eq(B.total, 2)                              -- the one-auction product is hidden by default
    eq(B.info.thinHidden, 1)
    B.minAuctions = 0; B.Refresh(); eq(B.total, 3); eq(B.info.thinHidden, 0)
    eq(ns.Profit.Thin({ best = 'vendor', auction = { n = 1 } }, 3), false)   -- the vendor pays more: the auction does not matter
    eq(ns.Profit.Thin({ best = 'auction', auction = { n = 2 } }, 3), true)
    eq(ns.Profit.Thin({ best = 'auction', auction = { n = 3 } }, 3), false)
    eq(ns.Profit.Thin({ best = 'auction', auction = { n = 1 } }, 0), false)  -- all markets
    eq(ns.Profit.Thin(nil, 3), false)
end)

test('the window lists recipes, filters, searches and scrolls', function()
    local ns = newNs()
    installFrames()
    local B = ns.ProfitBrowser
    eq(B.kind, 'mine')                                               -- opens on My professions
    B.Show()
    eq(B.mine, true)                                                 -- opens on My recipes, read or not
    eq(B.total, 0)                                                   -- no recipe read, no profession: nothing
    B.mine, B.kind = false, nil; B.Refresh()                         -- All recipes, All professions
    eq(B.total, 3); eq(rawget(ns, 'x'), nil)
    eq(B.window.lines[1].row.recipeID, 101); eq(rawget(B.window.lines[4], 'row'), nil)
    B.kind = 'FirstAid'; B.Refresh(); eq(B.total, 1)
    B.kind = nil; B.searchText = 'potion b'; B.Refresh(); eq(B.total, 1)
    B.searchText = nil
    ns.KnownRecipes.Record('C1', 'Alchemy', {}, 1, { 101 })
    B.mine = true; B.Refresh(); eq(B.total, 1); eq(B.window.lines[1].row.recipeID, 101)
    B.rows[1].now = 2; B.Draw(); eq(B.window.lines[1].bandKind, 'craftable')   -- the row band follows the crafts
    B.rows[1].now = 0; B.Draw(); eq(rawget(B.window.lines[1], 'bandKind'), nil)
    eq(B.RangeText(0, 0), 'No recipes'); eq(strip(B.RangeText(16, 40)), 'Showing 17-32 of 40'); eq(B.Clamp(99, 20), 4)
end)

test('a click on a header sorts the recipes by that column, nothing known goes last, and the order is saved', function()
    local ns = newNs()
    installFrames()
    local B = ns.ProfitBrowser
    B.mine, B.kind = false, nil                                       -- All recipes, All professions
    B.Show()
    assert(B.sorter, 'the header is sortable')
    local function column(read) local out = {} for i = 1, B.total do out[i] = read(B.window.lines[i].row) end return out end
    local function profit(row) return row.profit end
    local function name(row) return row.name end
    scriptsOf(B.sorter.buttons[8]).OnClick()                                     -- Profit per craft: highest first
    local values = column(profit)
    for i = 2, #values do
        if values[i] ~= nil then assert(values[i - 1] ~= nil and values[i - 1] >= values[i], 'profit goes down') end
    end
    scriptsOf(B.sorter.buttons[8]).OnClick()                                     -- again: lowest first, unknown still last
    values = column(profit)
    local seenNil = false
    for i = 1, #values do
        if values[i] == nil then seenNil = true else
            assert(not seenNil, 'a row with a known profit never follows one without')
            if i > 1 and values[i - 1] ~= nil then assert(values[i - 1] <= values[i], 'profit goes up') end
        end
    end
    scriptsOf(B.sorter.buttons[1]).OnClick()                                     -- Recipe: a to z
    local names = column(name)
    for i = 2, #names do assert(names[i - 1]:lower() <= names[i]:lower(), 'names go a to z') end
    scriptsOf(B.sorter.buttons[1]).OnClick()
    names = column(name)
    for i = 2, #names do assert(names[i - 1]:lower() >= names[i]:lower(), 'names go z to a') end
    eq(B.offset, 0)
    eq(ns.settings.columnSort.profit.column, 1); eq(ns.settings.columnSort.profit.descending, true)
end)

test('the footer asks for a scan when there are no prices and says which professions were not read', function()
    local ns = newNs()
    installFrames()
    local B = ns.ProfitBrowser
    local text
    local original = B.window
    B.mine, B.kind = false, nil                                       -- All recipes, All professions
    B.Show()
    local footer = B.window.footer
    function footer:SetText(value) text = value end
    B.mine = true; B.Refresh()
    assert(strip(text):find('No auction prices yet: scan the auction house', 1, true))
    assert(strip(text):find('Not read yet for this character: Alchemy, First Aid. Open each profession window once.', 1, true))
    assert(strip(text):find('0 of 0 recipes could be priced, 0 of them earn a profit.', 1, true))
    ns.db.auction = { at = 1, items = {}, others = {} }
    ns.KnownRecipes.Record('C1', 'Alchemy', {}, 1, { 101 }); ns.KnownRecipes.Record('C1', 'FirstAid', {}, 1, {})
    B.Refresh()
    assert(not strip(text):find('No auction prices yet', 1, true)); assert(not strip(text):find('Not read yet', 1, true))
    local scan = ns.AuctionScan; ns.AuctionScan = nil; B.Refresh()                          -- without the Auction house module
    assert(strip(text):find('Auction prices need the Auction house module', 1, true)); ns.AuctionScan = scan; B.Refresh()
    assert(strip(text):find('1 of 1 recipes could be priced, 1 of them earn a profit.', 1, true)); assert(strip(text):find('* assumes one item per craft', 1, true))
    ns.db.recipeMakes[101] = { 1, 1 }; ns.db.recipeExtra = nil; B.Refresh()                  -- the number made is known: no star, no note
    assert(not strip(text):find('* assumes one item per craft', 1, true))
    assert(strip(text):find('The recipe table is a mirror of client tables', 1, true))
    ns.db.recipeMakes[101] = nil
    -- My professions on a character with no profession: the list is empty and says why
    ns.NpcSources.MineHint = function(shown, chosen)
        return shown == 0 and chosen and 'This character has no profession learned. Choose All professions.' or nil
    end
    ns.NpcSources.Mine = function() return {} end
    B.kind = 'mine'; B.Refresh()
    eq(B.total, 0)
    assert(strip(text):find('This character has no profession learned. Choose All professions.', 1, true))
    ns.NpcSources.MineHint, ns.NpcSources.Mine, B.kind = nil, nil, nil
    ns.db.recipeExtra = { [900] = { out = 5001, profession = 'Alchemy', reagents = { { 2, 1 } } } }
    ns.KnownRecipes.Record('C1', 'Alchemy', {}, 1, { 101, 900 }); B.Refresh()
    assert(strip(text):find('1 of these recipes are not in the recipe table; they were taken from your profession windows.', 1, true))
end)

test('a click opens the reagents of the recipe and hovering shows the product', function()
    local ns = newNs()
    local tip = installFrames()
    local shown = {}
    ns.CraftingView = { Show = function(id, operations) shown[#shown + 1] = { id, operations } end }
    local B = ns.ProfitBrowser
    B.mine, B.kind = false, nil                                       -- All recipes, All professions
    B.Show()
    local line = B.window.lines[2]                                   -- Potion B
    scriptsOf(line).OnClick(line); eq(shown[1][1], 102); eq(shown[1][2], 1)
    scriptsOf(line).OnEnter(line); eq(tip.item, 5002); eq(tip.visible, true)
    scriptsOf(line).OnLeave(line); eq(tip.visible, false)
end)

test('the tab strip has the profit tab and opens this window', function()
    local ns = newNs()
    installFrames()
    local found
    for _, tab in ipairs(ns.Nav.tabs) do if tab.id == 'profit' then found = tab end end
    assert(found); eq(found.label, 'Crafting profit')
    ns.Nav.Open('profit'); assert(ns.ProfitBrowser.window)
end)

test('the craft cell shows the crafts now and, in gold, the crafts after a vendor trip; it sorts by the higher', function()
    local ns = newNs()
    local B = ns.ProfitBrowser
    local rows = ns.Profit.Rows('C1', {})
    local row = rows[1]
    eq(B.Cells(row)[9], '<gray>n/a</>'); eq(B.SortValue(row, 9), nil)
    eq(B.Band(row), nil)
    row.now = 3; eq(B.Cells(row)[9], '<green>3</>'); eq(B.SortValue(row, 9), 3); eq(B.Band(row), 'craftable')
    row.now, row.after = 0, 14; eq(B.Cells(row)[9], '0 <gold>(14)</>'); eq(B.SortValue(row, 9), 14); eq(B.Band(row), 'vendor')
    row.now, row.after = 2, 5; eq(B.Cells(row)[9], '<green>2</> <gold>(5)</>'); eq(B.Band(row), 'craftable')
    row.now, row.after = 0, nil; eq(B.Cells(row)[9], '0'); eq(B.Band(row), nil)
end)

test('the vendor-ready list opens on one profession, learned recipes, vendor-ready only', function()
    local ns = newNs()
    installFrames()
    ns.VendorReady = { Index = function() return { [101] = { now = 0, after = 4 }, [103] = { now = 0, after = 2 } } end }
    local B = ns.ProfitBrowser
    B.searchText = 'zzz'
    B.ShowVendorReady('Alchemy')
    eq(B.mine, true); eq(B.kind, 'Alchemy'); eq(B.craft, 'vendor'); eq(B.searchText, nil)
end)

test('the vendor-ready list shows every market, so it matches the count of the button', function()
    local ns = newNs()
    installFrames()
    local B = ns.ProfitBrowser
    B.minAuctions = 3
    B.ShowVendorReady('Alchemy')
    eq(B.minAuctions, 0)
end)

test('the scope choice switches to gathered materials with their own columns and filters', function()
    local ns = newNs()
    installFrames()
    ns.Catalog.RegisterModule({ id = 'Herbs', label = 'Herbalism', items = { [765] = { professions = {}, recipes = {}, uses = {} } }, recipes = {} })
    ns.GatherSeed = { items = { [765] = { { 1, 'Silverleaf', 'Herbs' } } } }
    ns.history = { Rates = function() return { { itemID = 765, kind = 'Herbs', quantity = 6, trials = 2 } } end }
    ns.AuctionScan.Price = function(id) if id == 765 then return { min = 100, n = 5 } end end
    ns.NpcSources.Mine = function() return { Herbs = true } end
    local B = ns.ProfitBrowser
    local labels = {}
    for _, option in ipairs(B.Scopes()) do labels[#labels + 1] = option.label end
    eq(table.concat(labels, ','), 'My recipes,All recipes,Gathered materials')
    B.Show()
    B.SetScope('gather')
    eq(B.view, 'gathering'); eq(B.total, 1); eq(B.rows[1].itemID, 765)
    eq(table.concat(B.HeaderLabels(), ','), 'Material,Profession,Skill,Auction after fee,Auctions,Vendor pays,Sells better to,Per gather,In bags')
    local kinds = {}
    for _, option in ipairs(B.KindOptions()) do kinds[#kinds + 1] = option.label end
    eq(table.concat(kinds, ','), 'All professions,My professions,Herbalism')
    local cells = B.Cells(B.rows[1])
    eq(strip(cells[2]), 'Herbalism'); eq(strip(cells[3]), '1'); eq(strip(cells[4]), '95c'); eq(strip(cells[5]), '5')
    eq(strip(cells[6]), 'n/a'); eq(strip(cells[7]), 'Auction'); eq(strip(cells[8]), '285c'); eq(strip(cells[9]), 'n/a')
    eq(B.SortValue(B.rows[1], 8), 285); eq(B.SortValue(B.rows[1], 3), 1)
    ns.NpcSources.Mine = function() return {} end
    B.Refresh(); eq(B.total, 0)                                          -- no gathering profession: My professions is empty
    B.kind = 'Herbs'
    B.SetScope(true)
    eq(B.view, 'crafting'); eq(B.mine, true); eq(B.HeaderLabels()[1], 'Recipe')
    eq(B.kind, 'mine')                                                   -- Herbalism has no recipes: back to My professions
    B.SetScope('gather'); B.ShowVendorReady('Alchemy'); eq(B.view, 'crafting')
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS profit browser ' .. #tests .. ' checks')
