local ns = { IsPublic = function(value) return value ~= 'secret' end }
assert(loadfile('TitanGatheredForever_EquipAssistant/Gear.lua'))('EquipAssistant', ns)
assert(loadfile('TitanGatheredForever_EquipAssistant/LiveSearch.lua'))('EquipAssistant', ns)
local gear, live = ns.EquipAssistant, ns.EquipAssistant.Live
-- These checks cover the item group requests: suffix items whose built links this session has not confirmed.
live.suffixTrust = false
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
    ItemArmorSubclass = { Cloth = 1, Leather = 2, Mail = 3, Plate = 4 },
    AuctionHouseFilter = { UsableOnly = 2 }, AuctionHouseSortOrder = { Price = 0 },
}
gear.Client.Equipped = function() return {[5] = { stats = { agility = 8 } }} end
gear.Client.Character = function() return { level = 24 } end
gear.LiveChanged = function(snapshot) if snapshot then published = snapshot end end
local cheap = { itemID = 10, itemLevel = 30, itemSuffix = 3 }
local better = { itemID = 20, itemLevel = 31, itemSuffix = 4 }
local high = { itemID = 30, itemLevel = 80, itemSuffix = 0 }
local fullBrowse, ready = false, false
C_Item = { GetItemStats = function(link) return { ITEM_MOD_AGILITY_SHORT = link == 'item:20' and 12 or 2 } end }
C_AuctionHouse = {
    IsThrottledMessageSystemReady = function() return ready end,
    SendBrowseQuery = function(query)
        assert(#query.itemClassFilters == 8 and query.filters[1] == 2)
        assert(query.minLevel == 0 and query.maxLevel == 24)
        for i, filter in ipairs(query.itemClassFilters) do
            assert(filter.classID == 4 and filter.subClassID == math.ceil(i / 2))
            assert(filter.inventoryType == (i % 2 == 1 and 5 or 20))
        end
        browseCount = browseCount + 1
    end,
    GetBrowseResults = function()
        local rows = { { itemKey = cheap, minPrice = 10 }, { itemKey = high, minPrice = 50 } }
        if fullBrowse then rows[#rows + 1] = { itemKey = better, minPrice = 20 } end
        return rows
    end,
    HasFullBrowseResults = function() return fullBrowse end,
    RequestMoreBrowseResults = function() browseCount = browseCount + 1 end,
    GetItemKeyRequiredLevel = function(key) return key == high and 60 or 20 end,
    GetItemKeySampleLink = function(key) return 'item:' .. key.itemID end,
    SendSearchQuery = function(key, _, _, minLevel, maxLevel)
        assert(minLevel == 0 and maxLevel == 24)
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
live.OnEvent('AUCTION_HOUSE_BROWSE_RESULTS_ADDED', {{ itemKey = better, minPrice = 20 }})
runUntil(2.2)
assert(detailCount == 1 and live.Status():find('1 of 2'))
live.OnEvent('ITEM_SEARCH_RESULTS_UPDATED', cheap)
assert(live.active and not published)
live.OnEvent('ITEM_SEARCH_RESULTS_ADDED', better)
runUntil(3.2)
assert(detailCount == 2)
live.OnEvent('ITEM_SEARCH_RESULTS_UPDATED', cheap)
assert(not live.active and published and published.source == 'live' and published.slot == 5)
assert(published.partial and published.nativeUsable and published.missingLinks == 1 and #published.listings == 3)
local counts = published.diagnostics
assert(counts.browse == 3 and counts.groups == 2 and counts.checked == 2 and counts.listings == 4 and counts.variants == 3)
assert(published.listings[1].variant == 'item:20:0:1' and published.listings[2].variant == 'item:20:0:2')
assert(published.listings[1].required == 20)

live.Start(5, 'agility')
live.OnEvent('AUCTION_HOUSE_CLOSED')
runUntil(12)
assert(not live.active and live.snapshot == published)
live.Start(5, 'agility')
runUntil(22)
assert(not live.active and live.Status():find('did not return', 1, true) and live.snapshot == published)
-- A missing first detail response leaves the search able to recover the next item group.
detailCount = 0
live.Start(5, 'agility')
live.OnEvent('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
runUntil(24)
assert(detailCount == 1 and live.active)
runUntil(32)
assert(detailCount == 2 and live.active)
live.OnEvent('AUCTION_HOUSE_NEW_RESULTS_RECEIVED', cheap)
assert(not live.active and live.snapshot.partial and live.snapshot.diagnostics.timeouts == 1)
assert(#live.snapshot.listings == 1 and live.snapshot.listings[1].itemID == 10)
-- An empty exact browse retries without Usable Only and then widens inventory filters, all via normal queries.
local attempts = {}
C_AuctionHouse.SendBrowseQuery = function(query)
    attempts[#attempts + 1] = { usable = query.filters[1], categories = #query.itemClassFilters,
        inventoryType = query.itemClassFilters[1].inventoryType }
    assert(query.minLevel == 0 and query.maxLevel == 24)
end
C_AuctionHouse.GetBrowseResults = function()
    if #attempts < 3 then return {} end
    return {{ itemKey = cheap, minPrice = 10 }}
end
live.Start(5, 'agility')
assert(#attempts == 1 and attempts[1].usable == 2 and attempts[1].categories == 8)
live.OnEvent('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
runUntil(33)
assert(#attempts == 2 and not attempts[2].usable and attempts[2].inventoryType == 5)
live.OnEvent('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
runUntil(34)
assert(#attempts == 3 and not attempts[3].usable and attempts[3].categories == 4 and not attempts[3].inventoryType)
live.OnEvent('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
runUntil(35)
live.OnEvent('ITEM_SEARCH_RESULTS_UPDATED', cheap)
assert(not live.active and not live.snapshot.nativeUsable and #live.snapshot.listings == 1)

-- A lost later browse page still leaves the first page usable.
fullBrowse = false
C_AuctionHouse.GetBrowseResults = function() return {{ itemKey = cheap, minPrice = 10 }} end
live.Start(5, 'agility')
runUntil(36)
live.OnEvent('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
runUntil(46)
live.OnEvent('ITEM_SEARCH_RESULTS_UPDATED', cheap)
assert(not live.active and live.snapshot.partial and #live.snapshot.listings == 1)
-- Match-equipped searches send Leather Chest and Robe categories and continue past the first batch.
local leak = { itemID = 60, itemLevel = 24, itemSuffix = 0 }
local family = { {itemKey = leak, minPrice = 1} }
for index = 1, 26 do
    family[#family + 1] = { itemKey = {itemID = 100 + index, itemLevel = 24, itemSuffix = 1}, minPrice = index * 10 }
end
gear.Client.Equipped = function() return {[5] = { armor = 'Leather', stats = { agility = 8 } }} end
gear.Client.EquipLocation = function(id) return 'INVTYPE_CHEST', id == 60 and 'Cloth' or 'Leather' end
C_AuctionHouse.SendBrowseQuery = function(query)
    assert(#query.itemClassFilters == 2 and query.itemClassFilters[1].subClassID == 2)
    assert(query.itemClassFilters[2].subClassID == 2 and query.maxLevel == 24)
end
fullBrowse = true
C_AuctionHouse.GetBrowseResults = function() return family end
C_AuctionHouse.GetItemKeySampleLink = function(key) return 'item:' .. key.itemID end
C_AuctionHouse.GetItemKeyRequiredLevel = function() return 24 end
C_Item.GetItemInfo = function(id) return 'Shoulders', 'item:' .. id end
C_Item.GetItemStats = function(link) return { ITEM_MOD_AGILITY_SHORT = link == 'item:126' and 15 or 2 } end
local sentKey, firstSentID
C_AuctionHouse.SendSearchQuery = function(key) sentKey = key; firstSentID = firstSentID or key.itemID end
C_AuctionHouse.GetNumItemSearchResults = function() return 1 end
C_AuctionHouse.HasFullItemSearchResults = function() return true end
C_AuctionHouse.GetItemSearchResultInfo = function(key) return {
    itemLink = 'item:' .. key.itemID .. ':0:0', buyoutAmount = key.itemID * 10,
} end
local function answerDetails(count)
    for _ = 1, count do
        runUntil(elapsed + 1.1)
        assert(sentKey and sentKey.itemID ~= 60, 'Expected a live Leather item group')
        local response = sentKey
        sentKey = nil
        live.OnEvent('ITEM_SEARCH_RESULTS_UPDATED', response)
    end
end
live.Start(5, 'agility', 'match')
runUntil(48)
live.OnEvent('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
answerDetails(24)
local firstBatch = live.snapshot
assert(firstSentID == 126, 'A plain item with a known stat gain must be checked before cheaper nonmatches')
assert(not live.active and live.autoContinue and firstBatch.more and #firstBatch.listings == 24)
assert(live.CanContinue(5, 'agility', 'match') and not live.CanContinue(5, 'stamina', 'match'))
answerDetails(2)
assert(not live.active and not live.snapshot.more and #live.snapshot.listings == 26 and #firstBatch.listings == 24)
print('Equip Assistant live search: slot filters, throttle, paging, variants, partial results and cancellation passed.')
