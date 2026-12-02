local ns = { IsPublic = function(value) return value ~= 'secret' end }
assert(loadfile('TitanGatheredForever_EquipAssistant/Gear.lua'))('EquipAssistant', ns)
assert(loadfile('TitanGatheredForever_EquipAssistant/LiveSearch.lua'))('EquipAssistant', ns)
local gear, live = ns.EquipAssistant, ns.EquipAssistant.Live
local elapsed, timers, browseCount, detailCount, published = 0, {}, 0, 0, nil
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
    AuctionHouseFilter = { UsableOnly = 2 }, AuctionHouseSortOrder = { Price = 0 },
}
gear.Client.Equipped = function() return {[5] = { stats = { agility = 8 } }} end
gear.Client.Character = function() return { level = 24 } end
gear.LiveChanged = function(snapshot) if snapshot then published = snapshot end end
local cheap = { itemID = 10, itemLevel = 30, itemSuffix = 0 }
local better = { itemID = 20, itemLevel = 31, itemSuffix = 4 }
local high = { itemID = 30, itemLevel = 80, itemSuffix = 0 }
local fullBrowse, ready = false, false
C_Item = { GetItemStats = function(link) return { ITEM_MOD_AGILITY_SHORT = link == 'item:20' and 12 or 2 } end }
C_AuctionHouse = {
    IsThrottledMessageSystemReady = function() return ready end,
    SendBrowseQuery = function(query)
        assert(#query.itemClassFilters == 2 and query.itemClassFilters[1].inventoryType == 5
            and query.itemClassFilters[2].inventoryType == 20 and query.filters[1] == 2)
        browseCount = browseCount + 1
    end,
    GetBrowseResults = function() return {
        { itemKey = cheap, minPrice = 10 }, { itemKey = better, minPrice = 20 }, { itemKey = high, minPrice = 50 },
    } end,
    HasFullBrowseResults = function() return fullBrowse end,
    RequestMoreBrowseResults = function() browseCount = browseCount + 1 end,
    GetItemKeyRequiredLevel = function(key) return key == high and 60 or 20 end,
    GetItemKeySampleLink = function(key) return 'item:' .. key.itemID end,
    SendSearchQuery = function(key)
        detailCount = detailCount + 1
        assert(key == (detailCount == 1 and better or cheap), 'Likely upgrades should be queried first')
    end,
    GetNumItemSearchResults = function(key) return key == better and 3 or 1 end,
    HasFullItemSearchResults = function(key) return key ~= cheap end,
    GetItemSearchResultInfo = function(key, index)
        if key == cheap then return { itemLink = 'item:10:0:1', buyoutAmount = 10 } end
        if index < 3 then return { itemLink = 'item:20:0:' .. index, buyoutAmount = 20 + index } end
        return { buyoutAmount = 25 }
    end,
}
live.Start(5, 'agility')
assert(browseCount == 0 and live.active)
ready = true
runUntil(0.3)
assert(browseCount == 1)
live.OnEvent('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
runUntil(1.2)
assert(browseCount == 2)
fullBrowse = true
live.OnEvent('AUCTION_HOUSE_BROWSE_RESULTS_ADDED')
runUntil(2.2)
assert(detailCount == 1 and live.Status():find('1 of 2'))
live.OnEvent('ITEM_SEARCH_RESULTS_UPDATED', cheap)
assert(live.active and not published)
live.OnEvent('ITEM_SEARCH_RESULTS_UPDATED', better)
runUntil(3.2)
assert(detailCount == 2)
live.OnEvent('ITEM_SEARCH_RESULTS_UPDATED', cheap)
assert(not live.active and published and published.source == 'live' and published.slot == 5)
assert(published.partial and published.missingLinks == 1 and #published.listings == 3)
assert(published.listings[1].variant == 'item:20:0:1' and published.listings[2].variant == 'item:20:0:2')

live.Start(5, 'agility')
live.OnEvent('AUCTION_HOUSE_CLOSED')
runUntil(12)
assert(not live.active and live.snapshot == published)
live.Start(5, 'agility')
runUntil(22)
assert(not live.active and live.Status():find('did not return', 1, true) and live.snapshot == published)
print('Equip Assistant live search: slot filters, throttle, paging, variants, partial results and cancellation passed.')
