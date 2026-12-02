local ns = TitanGatheredForever or select(2, ...)
local Gear = ns.EquipAssistant
local Live = {}
Gear.Live = Live

-- Build the same class, subclass and inventory type triples as the native Classic armor categories.
local armorTypes = {
    [1] = 'Head', [3] = 'Shoulder', [5] = 'Chest', [6] = 'Waist',
    [7] = 'Legs', [8] = 'Feet', [9] = 'Wrist', [10] = 'Hand', [15] = 'Cloak',
}
local miscTypes = {
    [1] = 'Head', [2] = 'Neck', [11] = 'Finger', [12] = 'Finger',
    [13] = 'Trinket', [14] = 'Trinket', [17] = 'Holdable',
}
local armorSubclasses = {'Cloth', 'Leather', 'Mail', 'Plate'}
local meleeSubclasses = {'Axe1H', 'Axe2H', 'Dagger', 'Mace1H', 'Mace2H', 'Polearm',
    'Sword1H', 'Sword2H', 'Staff', 'Unarmed', 'Generic', 'Fishingpole'}
local rangedSubclasses = {'Bows', 'Guns', 'Crossbow', 'Thrown', 'Wand'}
local MAX_KEYS, MAX_BROWSE_PAGES = 24, 3
local SEND_INTERVAL, WAIT_LIMIT = 0.8, 8

local function public(value, kind)
    return ns.IsPublic(value) and type(value) == kind
end

local function keyID(key)
    if not public(key, 'table') or not public(key.itemID, 'number')
        or not public(key.itemLevel, 'number') or not public(key.itemSuffix, 'number') then return end
    return key.itemID .. ':' .. key.itemLevel .. ':' .. key.itemSuffix
end

function Live.Query(slot)
    local enums = Enum
    if not (enums and enums.InventoryType and enums.ItemClass and enums.AuctionHouseFilter
        and enums.AuctionHouseSortOrder) then return end
    local filters = {}
    local function add(classID, subclasses, subclass, name)
        local id = subclasses and subclasses[subclass]
        local kind = name and enums.InventoryType['Index' .. name .. 'Type']
        if classID ~= nil and id ~= nil and (not name or kind ~= nil) then
            filters[#filters + 1] = { classID = classID, subClassID = id, inventoryType = kind }
        end
    end
    local function addArmor(subclass, name)
        add(enums.ItemClass.Armor, enums.ItemArmorSubclass, subclass, name)
    end
    local armorType = armorTypes[slot]
    if armorType then
        for _, subclass in ipairs(armorType == 'Cloak' and {'Cloth'} or armorSubclasses) do
            addArmor(subclass, armorType)
            if armorType == 'Chest' then addArmor(subclass, 'Robe') end
        end
    end
    if miscTypes[slot] then addArmor('Generic', miscTypes[slot]) end
    if slot == 17 then addArmor('Shield') end
    if slot == 18 then
        for _, subclass in ipairs({'Libram', 'Idol', 'Totem', 'Relic'}) do addArmor(subclass) end
    end
    local weapons = ((slot == 16 or slot == 17) and meleeSubclasses) or (slot == 18 and rangedSubclasses)
    for _, subclass in ipairs(weapons or {}) do add(enums.ItemClass.Weapon, enums.ItemWeaponSubclass, subclass) end
    if #filters == 0 then return end
    return {
        searchString = '', minLevel = 0, maxLevel = 0, itemClassFilters = filters,
        filters = { enums.AuctionHouseFilter.UsableOnly },
        sorts = { { sortOrder = enums.AuctionHouseSortOrder.Price, reverseSort = false } },
    }
end

local function changed(snapshot)
    if Gear.LiveChanged then Gear.LiveChanged(snapshot) end
end

function Live.Cancel(message)
    local job = Live.active
    if job and (job.phase == 'browse' or job.phase == 'browsePage' or job.phase == 'detail') then
        local key = job.keys[job.index]
        Live.retired = { phase = job.phase, key = key and key.id, untilTime = GetTime() + WAIT_LIMIT }
    end
    Live.active = nil
    Live.message = message
    changed()
end

local function complete(job)
    if Live.active ~= job then return end
    Live.active, Live.message = nil, nil
    job.snapshot.at = time()
    local stats = job.snapshot.diagnostics
    stats.groups = #job.keys
    stats.variants = #job.snapshot.listings
    job.snapshot.byVariant, job.snapshot.equipment = nil, nil
    Live.snapshot = job.snapshot
    changed(Live.snapshot)
end

local nextKey, prepareKeys

-- Wait until the normal AH request queue is ready. This delay is shared across searches.
local function send(job, phase, fn, ...)
    local args = {...}
    local retired = Live.retired
    local deadline = math.max(GetTime(), retired and retired.untilTime or 0) + WAIT_LIMIT
    local function attempt()
        if Live.active ~= job then return end
        if GetTime() >= deadline then
            Live.Cancel('The Auction House is busy. Try Search live again.')
            return
        end
        local scan = ns.AuctionScan and ns.AuctionScan.instance
        if scan and scan.scanning then Live.Cancel('Live search stopped for the full Auction House scan.'); return end
        local ready = C_AuctionHouse.IsThrottledMessageSystemReady()
        local waitingForReply = Live.retired and Live.retired.untilTime > GetTime()
        if waitingForReply or (Live.nextSend or 0) > GetTime() or not public(ready, 'boolean') or ready ~= true then
            C_Timer.After(0.2, attempt)
            return
        end
        Live.retired = nil
        Live.nextSend = GetTime() + SEND_INTERVAL
        job.phase = phase
        job.request = job.request + 1
        local request = job.request
        if not pcall(fn, unpack(args)) then
            job.phase = nil
            Live.Cancel('This client could not run the live Auction House query.')
            return
        end
        C_Timer.After(WAIT_LIMIT, function()
            if Live.active ~= job or job.request ~= request or job.phase ~= phase then return end
            job.phase = nil
            if phase == 'detail' then
                job.snapshot.partial = true
                job.snapshot.diagnostics.timeouts = job.snapshot.diagnostics.timeouts + 1
                job.consecutiveTimeouts = job.consecutiveTimeouts + 1
                if job.consecutiveTimeouts < 3 then nextKey(job) else complete(job) end
            elseif phase == 'browsePage' and #job.browseRows > 0 then
                prepareKeys(job, false)
            else
                Live.Cancel('The Auction House did not return results. Try Search live again.')
            end
        end)
    end
    job.phase = 'waiting'
    attempt()
end

nextKey = function(job)
    job.index = job.index + 1
    local key = job.keys[job.index]
    if job.index > MAX_KEYS or not key then complete(job); return end
    changed()
    send(job, 'detail', C_AuctionHouse.SendSearchQuery, key.itemKey, job.query.sorts, false,
        job.query.minLevel, job.query.maxLevel)
end

prepareKeys = function(job, full)
    local rows = job.browseRows
    job.snapshot.partial = not full
    job.snapshot.diagnostics.browse = #rows
    local seen = {}
    for _, row in ipairs(rows) do
        if public(row, 'table') and public(row.itemKey, 'table') then
            local key = row.itemKey
            local id = keyID(key)
            if id and not seen[id] then
                seen[id] = true
                local levelOK, level = pcall(C_AuctionHouse.GetItemKeyRequiredLevel, key)
                local required = levelOK and public(level, 'number') and level or nil
                local equip = Gear.Client.EquipLocation(key.itemID)
                local slotOK = equip == nil or Gear.SlotMatches(equip, job.slot)
                if slotOK and (not required or required <= job.query.maxLevel) then
                    local priority = 1
                    -- Sample links can prioritize requests, but only actual listing links supply results.
                    local linkOK, link = pcall(C_AuctionHouse.GetItemKeySampleLink, key)
                    if linkOK and public(link, 'string') then
                        local statOK, values = pcall(C_Item and C_Item.GetItemStats, link)
                        local before = job.equipped[job.slot].stats[job.stat]
                        if statOK and public(values, 'table') and before ~= nil then
                            local amount = values[job.token]
                            if public(amount, 'number') then priority = amount > before and 0 or 2 end
                        end
                    end
                    job.keys[#job.keys + 1] = { itemKey = key, id = id, priority = priority, required = required,
                        price = public(row.minPrice, 'number') and row.minPrice or math.huge }
                end
            else
                if not id then job.snapshot.partial = true end
            end
        else
            job.snapshot.partial = true
        end
    end
    table.sort(job.keys, function(a, b)
        if a.priority ~= b.priority then return a.priority < b.priority end
        if a.price ~= b.price then return a.price < b.price end
        return a.id < b.id
    end)
    if #job.keys > MAX_KEYS then job.snapshot.partial = true end
    nextKey(job)
end

-- The native browse frame appends the payload of the Added event. Keep earlier pages even if a later request times out.
local function receiveBrowse(job, added)
    if added and public(added, 'table') then
        for _, row in ipairs(added) do job.browseRows[#job.browseRows + 1] = row end
    else
        local rows = C_AuctionHouse.GetBrowseResults()
        if not public(rows, 'table') then Live.Cancel('Live browse results could not be read.'); return end
        job.browseRows = {}
        for _, row in ipairs(rows) do job.browseRows[#job.browseRows + 1] = row end
    end
    local full = C_AuctionHouse.HasFullBrowseResults() == true
    if #job.browseRows == 0 then
        if job.snapshot.nativeUsable then
            job.query.filters = {}
            job.snapshot.nativeUsable = false
        elseif not job.broad then
            job.broad = true
            local seen, subclasses = {}, {}
            for _, filter in ipairs(job.query.itemClassFilters) do
                local id = filter.classID .. ':' .. filter.subClassID
                if not seen[id] then
                    seen[id] = true
                    subclasses[#subclasses + 1] = { classID = filter.classID, subClassID = filter.subClassID }
                end
            end
            job.query.itemClassFilters = subclasses
        else
            prepareKeys(job, full)
            return
        end
        job.pages = 1
        changed()
        send(job, 'browse', C_AuctionHouse.SendBrowseQuery, job.query)
    elseif not full and job.pages < MAX_BROWSE_PAGES and C_AuctionHouse.RequestMoreBrowseResults then
        job.pages = job.pages + 1
        send(job, 'browsePage', C_AuctionHouse.RequestMoreBrowseResults)
    else
        prepareKeys(job, full)
    end
end

local function receiveDetail(job, itemKey)
    local key = job.keys[job.index]
    if keyID(itemKey) ~= key.id then return end
    local count = C_AuctionHouse.GetNumItemSearchResults(key.itemKey)
    if not public(count, 'number') then return end
    local full = C_AuctionHouse.HasFullItemSearchResults(key.itemKey) == true
    if count == 0 and not full then return end
    job.consecutiveTimeouts = 0
    local stats = job.snapshot.diagnostics
    stats.checked, stats.listings = stats.checked + 1, stats.listings + count
    if not full then job.snapshot.partial = true end
    for index = 1, count do
        local listing = C_AuctionHouse.GetItemSearchResultInfo(key.itemKey, index)
        if not public(listing, 'table') or not ns.IsPublic(listing.buyoutAmount) then
            job.snapshot.partial = true
        elseif public(listing.buyoutAmount, 'number') and listing.buyoutAmount > 0 then
            if public(listing.itemLink, 'string') and Gear.Variant(listing.itemLink) then
                Gear.AddListing(job.snapshot, key.itemKey.itemID, listing.itemLink, listing.buyoutAmount, key.required)
            else
                job.snapshot.missingLinks = job.snapshot.missingLinks + 1
            end
        end
    end
    nextKey(job)
end

function Live.Start(slot, stat)
    if Live.active then return end
    local query = Live.Query(slot)
    local ah = C_AuctionHouse
    if not (query and ah and ah.SendBrowseQuery and ah.GetBrowseResults and ah.HasFullBrowseResults
        and ah.SendSearchQuery and ah.GetNumItemSearchResults and ah.GetItemSearchResultInfo
        and ah.HasFullItemSearchResults and ah.IsThrottledMessageSystemReady) then
        Live.Cancel('Live search is unavailable for this slot on this client.')
        return
    end
    local equipped = Gear.Client.Equipped()
    if equipped[slot] == nil then Live.Cancel('Equip an item in this slot to look for an upgrade.'); return end
    if equipped[slot] == false then Live.Cancel('The equipped item is still loading. Try again shortly.'); return end
    local token
    for _, definition in ipairs(Gear.stats) do if definition.value == stat then token = definition.token; break end end
    if not token then return end
    local character = Gear.Client.Character(equipped)
    if character.level <= 0 then Live.Cancel('Your character level is still loading. Try again shortly.'); return end
    query.maxLevel = character.level
    local snapshot = Gear.NewSnapshot()
    snapshot.slot, snapshot.source = slot, 'live'
    snapshot.nativeUsable = query.filters[1] ~= nil
    snapshot.diagnostics = { browse = 0, groups = 0, checked = 0, listings = 0, variants = 0, timeouts = 0 }
    local job = { slot = slot, stat = stat, token = token, equipped = equipped,
        query = query, snapshot = snapshot, browseRows = {}, keys = {}, index = 0, pages = 1, request = 0, consecutiveTimeouts = 0 }
    Live.active, Live.message = job, nil
    changed()
    send(job, 'browse', ah.SendBrowseQuery, query)
end

function Live.Status()
    local job = Live.active
    if not job then return Live.message end
    if job.index == 0 then
        if job.broad then return 'Retrying with broader Auction House categories...' end
        if not job.snapshot.nativeUsable then return 'Retrying with local equipment checks...' end
        return 'Searching the live Auction House for ' .. Gear.slots[job.slot] .. ' gear...'
    end
    return string.format('Checking live listings: %d of %d item groups', job.index, math.min(MAX_KEYS, #job.keys))
end

function Live.OnEvent(event, itemKey)
    local detailResponse = event == 'ITEM_SEARCH_RESULTS_UPDATED' or event == 'ITEM_SEARCH_RESULTS_ADDED'
        or (event == 'AUCTION_HOUSE_NEW_RESULTS_RECEIVED' and public(itemKey, 'table'))
    local browseResponse = event == 'AUCTION_HOUSE_BROWSE_RESULTS_UPDATED'
        or event == 'AUCTION_HOUSE_BROWSE_RESULTS_ADDED' or event == 'AUCTION_HOUSE_BROWSE_FAILURE'
    local retired = Live.retired
    if retired and (((retired.phase == 'browse' or retired.phase == 'browsePage') and browseResponse)
        or (retired.phase == 'detail' and detailResponse and keyID(itemKey) == retired.key)) then
        Live.retired = nil
        return
    end
    local job = Live.active
    if not job then return end
    if event == 'AUCTION_HOUSE_CLOSED' then Live.Cancel()
    elseif (job.phase == 'browse' or job.phase == 'browsePage') and browseResponse then
        if event == 'AUCTION_HOUSE_BROWSE_FAILURE' then
            job.phase = nil
            Live.Cancel('Live browse failed. Try Search live again.')
        else
            receiveBrowse(job, event == 'AUCTION_HOUSE_BROWSE_RESULTS_ADDED' and itemKey)
        end
    elseif job.phase == 'detail' and detailResponse then receiveDetail(job, itemKey) end
end
