-- Search live learns which bonus each browse row stands for and reads known rows without an item group request.
local ns = { IsPublic = function(value) return value ~= 'secret' end }
assert(loadfile('TitanGatheredForever_EquipAssistant/Gear.lua'))('EquipAssistant', ns)
assert(loadfile('TitanGatheredForever_EquipAssistant/LiveSearch.lua'))('EquipAssistant', ns)
local gear, live = ns.EquipAssistant, ns.EquipAssistant.Live
local elapsed, timers, published = 0, {}, nil
GetTime = function() return elapsed end
time = function() return 1000 end
C_Timer = { After = function(delay, callback) timers[#timers + 1] = { at = elapsed + delay, callback = callback } end }
local function runUntil(at)
    while true do
        table.sort(timers, function(a, b) return a.at < b.at end)
        if not timers[1] or timers[1].at > at then break end
        local timer = table.remove(timers, 1)
        elapsed = timer.at
        timer.callback()
    end
    elapsed = at
end
Enum = {
    InventoryType = { IndexChestType = 5, IndexRobeType = 20 },
    ItemClass = { Armor = 4, Weapon = 2 },
    ItemArmorSubclass = { Cloth = 1, Leather = 2, Mail = 3, Plate = 4 },
    AuctionHouseFilter = { UsableOnly = 2 }, AuctionHouseSortOrder = { Price = 0 },
}
local passed = 0
local function test(name, fn) local ok, err = pcall(fn); if not ok then error(name .. ': ' .. tostring(err)) end; passed = passed + 1 end

-- bonusOf[itemID .. ':' .. suffix] is the bonus the server puts on a real listing; agility[bonus] its stat.
local rows, details, bonusOf, agility, plainLink, builtWorks
local function exactLink(key)
    local bonus = bonusOf[key.itemID .. ':' .. key.itemSuffix]
    if bonus then return '|cff1eff00|Hitem:' .. key.itemID .. '::::::::24:1488:::1:' .. bonus .. '::::::|h[Item]|h|r' end
    return '|cffffffff|Hitem:' .. key.itemID .. '::::::::24:1488::::::::|h[Item]|h|r'
end
local function setup()
    elapsed, timers, published, details = 0, {}, nil, {}
    live.active, live.snapshot, live.continuation, live.autoContinue, live.retired, live.nextSend = nil, nil, nil, nil, nil, nil
    bonusOf, agility, plainLink, builtWorks = {}, {}, true, true
    gear.Client.Equipped = function() return {[5] = { armor = 'Leather', stats = { agility = 8 } }} end
    gear.Client.Character = function() return { level = 30 } end
    gear.Client.EquipLocation = function() return 'INVTYPE_CHEST', 'Leather' end
    gear.LiveChanged = function(snapshot) if snapshot then published = snapshot end end
    C_Item = {
        GetItemInfo = function() end,
        GetItemStats = function(link)
            local exact = link:find('|H', 1, true) ~= nil
            local bonus = tonumber(link:match(':1:(%d+)'))
            if bonus then
                if not exact and not builtWorks then return { ITEM_MOD_AGILITY_SHORT = 0 } end
                return { ITEM_MOD_AGILITY_SHORT = agility[bonus] }
            end
            if not exact and not plainLink then return { ITEM_MOD_AGILITY_SHORT = 0 } end
            return { ITEM_MOD_AGILITY_SHORT = 1 }
        end,
    }
    C_AuctionHouse = {
        IsThrottledMessageSystemReady = function() return true end,
        SendBrowseQuery = function() end,
        GetBrowseResults = function() return rows end,
        HasFullBrowseResults = function() return true end,
        GetItemKeyRequiredLevel = function() return 20 end,
        GetItemKeySampleLink = function() end,
        SendSearchQuery = function(key) details[#details + 1] = key end,
        GetNumItemSearchResults = function() return 1 end,
        HasFullItemSearchResults = function() return true end,
        GetItemSearchResultInfo = function(key) return { itemLink = exactLink(key), buyoutAmount = 99 } end,
    }
end
local function row(id, suffix, price) return { itemKey = { itemID = id, itemLevel = 25, itemSuffix = suffix }, minPrice = price } end
-- Runs one search, answering every item group request; returns how many requests it sent.
local function search()
    live.Start(5, 'agility', 'match')
    runUntil(elapsed + 1)
    live.OnEvent('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
    local answered = 0
    for _ = 1, 50 do
        runUntil(elapsed + 1)
        if #details > answered then answered = answered + 1; live.OnEvent('ITEM_SEARCH_RESULTS_UPDATED', details[answered]) end
        if not live.active and not live.autoContinue then break end
    end
    return #details
end

test('the first plain item is checked once and the rest come from the browse rows', function()
    setup(); ns.db = {}
    rows = { row(10, 0, 500), row(11, 0, 700), row(12, 0, 900) }
    assert(search() == 1, 'one check request')
    assert(ns.db.equipLinks.plain == true)
    assert(#published.listings == 3)
    details = {}
    assert(search() == 0, 'the saved check needs no request next time')
end)

test('plain items keep their requests when the built link reads different stats', function()
    setup(); ns.db = {}; plainLink = false
    rows = { row(10, 0, 500), row(11, 0, 700) }
    assert(search() == 2)
    assert(ns.db.equipLinks.plain == false and #published.listings == 2)
end)

test('a learned browse row is read without a request in the next search', function()
    setup(); ns.db = {}
    ns.db.equipLinks = { plain = true }
    bonusOf['20:14306'] = 12726; agility[12726] = 5
    rows = { row(20, 14306, 300) }
    assert(search() == 1)
    assert(ns.db.equipLinks.built == true, 'the built bonus link read the same stats')
    assert(ns.db.equipLinks.keys['20:25:14306'] == '1:12726')
    details = {}
    assert(search() == 0, 'known row, no request')
    local listing = published.listings[1]
    assert(listing.price == 300, listing.price)
    local list = {}
    for value in (listing.link .. ':'):gmatch('([^:]*):') do list[#list + 1] = value end
    assert(list[2] == '20' and list[14] == '1' and list[15] == '12726', 'bonus in the listing link position: ' .. listing.link)
end)

test('a suffix number shared by two items with the same bonus is trusted for a third item', function()
    setup(); ns.db = { equipLinks = { plain = true } }
    for id = 30, 32 do bonusOf[id .. ':500'] = 900 end
    agility[900] = 7
    rows = { row(30, 500, 100), row(31, 500, 200), row(32, 500, 300) }
    assert(search() == 2, 'two requests: one to learn, one to confirm the suffix')
    assert(ns.db.equipLinks.suffixes[500].state == 'verified')
    assert(#published.listings == 3)
end)

test('a suffix number that means different bonuses is never shared', function()
    setup(); ns.db = { equipLinks = { plain = true } }
    bonusOf['40:600'] = 901; bonusOf['41:600'] = 902; bonusOf['42:600'] = 903
    agility[901], agility[902], agility[903] = 3, 4, 5
    rows = { row(40, 600, 100), row(41, 600, 200), row(42, 600, 300) }
    assert(search() == 3)
    assert(ns.db.equipLinks.suffixes[600].state == 'mixed')
end)

test('built bonus links that read other stats are never used', function()
    setup(); ns.db = { equipLinks = { plain = true } }; builtWorks = false
    bonusOf['50:700'] = 950; agility[950] = 6
    rows = { row(50, 700, 100) }
    assert(search() == 1)
    assert(ns.db.equipLinks.built == false)
    details = {}
    assert(search() == 1, 'still a request next time')
end)

test('searches keep no test records in the saved file, only the learned links', function()
    setup(); ns.db = { equipLinks = { plain = true } }
    bonusOf['60:800'] = 960; agility[960] = 4
    rows = { row(60, 800, 100), row(61, 0, 50) }
    search()
    live.Cancel('Live search cancelled.')
    assert(ns.db.equipAssistantLog == nil, 'no search log')
    assert(ns.db.equipLinks.keys['60:25:800'] == '1:960', 'the learned link stays')
end)

test('a damage search for the main hand asks only for the worn weapon type', function()
    setup(); ns.db = { equipLinks = { plain = true } }
    Enum.ItemWeaponSubclass = { Dagger = 15, Sword1H = 7 }
    Enum.ItemArmorSubclass.Shield = 6
    gear.Client.Equipped = function() return {[16] = { kind = '2:15', equip = 'INVTYPE_WEAPON', stats = { dps = 10 } }} end
    local sent
    C_AuctionHouse.SendBrowseQuery = function(query) sent = query end
    rows = { row(70, 0, 100) }
    live.Start(16, 'damage', 'match')
    runUntil(elapsed + 1)
    assert(live.active, 'the damage score starts a search')
    assert(sent and #sent.itemClassFilters == 1, 'one weapon type')
    assert(sent.itemClassFilters[1].classID == 2 and sent.itemClassFilters[1].subClassID == 15)
    live.Cancel()
end)

test('levels ahead raise the level limit and drop the usable-only filter', function()
    setup(); ns.db = { equipLinks = { plain = true } }
    local sent
    C_AuctionHouse.SendBrowseQuery = function(query) sent = query end
    rows = { row(80, 0, 100) }
    live.Start(5, 'agility', 'match', 2)
    runUntil(elapsed + 1)
    assert(live.active and live.active.query.maxLevel == 32, 'level 30 plus two')
    assert(sent and #sent.filters == 0, 'the game filter would hide items above your level')
    assert(live.active.snapshot.maxLevel == 32 and live.active.snapshot.nativeUsable == false)
    live.Cancel(); live.retired = nil
    live.Start(5, 'agility', 'match')
    runUntil(elapsed + 1)
    assert(live.active.query.maxLevel == 30 and #sent.filters == 1, 'no levels ahead: usable only, as before')
    live.Cancel()
end)

print('PASS ' .. passed .. ' Equip Assistant learned live search checks')
