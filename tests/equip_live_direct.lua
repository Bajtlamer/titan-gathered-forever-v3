-- Search live reads plain items and verified suffix items from the browse rows, without one request per item group.
local ns = { IsPublic = function(value) return value ~= 'secret' end, db = {} }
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

local rows, details, suffixStats
local function setup()
    elapsed, timers, published, details = 0, {}, nil, {}
    live.active, live.snapshot, live.continuation, live.autoContinue, live.retired, live.nextSend = nil, nil, nil, nil, nil, nil
    gear.Client.Equipped = function() return {[5] = { armor = 'Leather', stats = { agility = 8 } }} end
    gear.Client.Character = function() return { level = 30 } end
    gear.Client.EquipLocation = function() return 'INVTYPE_CHEST', 'Leather' end
    gear.LiveChanged = function(snapshot) if snapshot then published = snapshot end end
    C_Item = {
        GetItemInfo = function() end,
        GetItemStats = function(link)
            if link:find('^item:%d+::::::%d+') or link:find('^item:%d+:0:0:0:0:0:%d+') then
                local suffix = tonumber(link:match('^item:%d+:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:(%d+)'))
                return { ITEM_MOD_AGILITY_SHORT = suffixStats(suffix) }
            end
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
        GetItemSearchResultInfo = function(key)
            return { itemLink = '|cff1eff00|Hitem:' .. key.itemID .. ':0:0:0:0:0:' .. key.itemSuffix .. ':0|h[Cloak]|h|r', buyoutAmount = 99 }
        end,
    }
end

test('plain items come straight from the browse rows with their lowest price', function()
    setup()
    live.suffixTrust = nil
    rows = { { itemKey = { itemID = 10, itemLevel = 25, itemSuffix = 0 }, minPrice = 500 },
             { itemKey = { itemID = 11, itemLevel = 25, itemSuffix = 0 }, minPrice = 700 } }
    live.Start(5, 'agility', 'match')
    runUntil(1)
    live.OnEvent('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
    runUntil(2)
    assert(#details == 0, 'no item group request for plain items')
    assert(not live.active and published and #published.listings == 2)
    assert(published.listings[1].link == 'item:10' and published.listings[1].price == 500)
    assert(published.listings[1].required == 20 and not published.more)
end)

test('the first suffix item is checked once and a match trusts built links for the session', function()
    setup()
    live.suffixTrust = nil
    suffixStats = function(suffix) return suffix end
    rows = { { itemKey = { itemID = 20, itemLevel = 25, itemSuffix = 7 }, minPrice = 300 },
             { itemKey = { itemID = 20, itemLevel = 25, itemSuffix = 9 }, minPrice = 400 },
             { itemKey = { itemID = 21, itemLevel = 25, itemSuffix = 5 }, minPrice = 450 } }
    -- the real listing agrees with the built link
    C_Item.GetItemStats = (function(built)
        return function(link) if link:find('|H') then return { ITEM_MOD_AGILITY_SHORT = tonumber(link:match('item:%d+:0:0:0:0:0:(%d+)')) } end
            return built(link) end
    end)(C_Item.GetItemStats)
    live.Start(5, 'agility', 'match')
    runUntil(1)
    live.OnEvent('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
    runUntil(2)
    assert(#details == 1, 'exactly one item group request, got ' .. #details)
    live.OnEvent('ITEM_SEARCH_RESULTS_UPDATED', details[1])
    runUntil(3)
    assert(live.suffixTrust == true)
    assert(not live.active and published and #published.listings == 3, 'listings ' .. (published and #published.listings or 0))
    local log = ns.db.equipAssistantLog
    assert(log and log[#log].trust == true and log[#log].details == 1 and log[#log].direct == 2)
end)

test('a mismatch keeps the exact item group requests for suffix items', function()
    setup()
    live.suffixTrust = nil
    suffixStats = function() return 0 end
    rows = { { itemKey = { itemID = 30, itemLevel = 25, itemSuffix = 7 }, minPrice = 300 },
             { itemKey = { itemID = 31, itemLevel = 25, itemSuffix = 8 }, minPrice = 400 },
             { itemKey = { itemID = 32, itemLevel = 25, itemSuffix = 0 }, minPrice = 50 } }
    C_Item.GetItemStats = function(link)
        if link:find('|H') then return { ITEM_MOD_AGILITY_SHORT = 6 } end
        return { ITEM_MOD_AGILITY_SHORT = 0 }
    end
    live.Start(5, 'agility', 'match')
    runUntil(1)
    live.OnEvent('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
    runUntil(2)
    live.OnEvent('ITEM_SEARCH_RESULTS_UPDATED', details[1])
    runUntil(3)
    assert(live.suffixTrust == false)
    assert(#details == 2, 'the second suffix item needs its own request')
    live.OnEvent('ITEM_SEARCH_RESULTS_UPDATED', details[2])
    runUntil(4)
    assert(not live.active and #published.listings == 3)
    assert(ns.db.equipAssistantLog[#ns.db.equipAssistantLog].trust == false)
end)

print('PASS ' .. passed .. ' Equip Assistant direct live search checks')
