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
local meleeSubclasses = {'Axe1H', 'Axe2H', 'Dagger', 'Mace1H', 'Mace2H', 'Polearm',
    'Sword1H', 'Sword2H', 'Staff', 'Unarmed', 'Generic', 'Fishingpole'}
local rangedSubclasses = {'Bows', 'Guns', 'Crossbow', 'Thrown', 'Wand'}
local MAX_KEYS, MAX_BROWSE_PAGES = 24, 10
local SEND_INTERVAL, WAIT_LIMIT = 0.8, 8

local function public(value, kind)
    return ns.IsPublic(value) and type(value) == kind
end

local function keyID(key)
    if not public(key, 'table') or not public(key.itemID, 'number')
        or not public(key.itemLevel, 'number') or not public(key.itemSuffix, 'number') then return end
    return key.itemID .. ':' .. key.itemLevel .. ':' .. key.itemSuffix
end

function Live.Query(slot, wantedArmor, wantedKind)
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
        local subclasses = wantedArmor and {wantedArmor} or (armorType == 'Cloak' and {'Cloth'} or Gear.armorKinds)
        for _, subclass in ipairs(subclasses) do
            addArmor(subclass, armorType)
            if armorType == 'Chest' then addArmor(subclass, 'Robe') end
        end
    end
    if miscTypes[slot] and not wantedArmor then addArmor('Generic', miscTypes[slot]) end
    if slot == 17 then addArmor('Shield') end
    if slot == 18 then
        for _, subclass in ipairs({'Libram', 'Idol', 'Totem', 'Relic'}) do addArmor(subclass) end
    end
    local weapons = ((slot == 16 or slot == 17) and meleeSubclasses) or (slot == 18 and rangedSubclasses)
    for _, subclass in ipairs(weapons or {}) do add(enums.ItemClass.Weapon, enums.ItemWeaponSubclass, subclass) end
    -- A weapon slot asks only for the kinds the comparison takes (the worn dagger, or the types picked in the panel);
    -- a held off-hand item by its inventory type, so necklaces and rings of the same class stay out.
    local kinds = type(wantedKind) == 'table' and wantedKind or (wantedKind and { [wantedKind] = true }) or nil
    if kinds and (slot == 16 or slot == 17 or slot == 18) then
        local list = {}
        for kind in pairs(kinds) do list[#list + 1] = kind end
        table.sort(list)
        local chosen = {}
        for _, kind in ipairs(list) do
            local classID, subClassID = tostring(kind):match('^(%d+):(%d+)$')
            classID, subClassID = tonumber(classID), tonumber(subClassID)
            if classID then
                local filter = { classID = classID, subClassID = subClassID }
                if classID == enums.ItemClass.Armor and enums.ItemArmorSubclass and subClassID == enums.ItemArmorSubclass.Generic then
                    filter.inventoryType = enums.InventoryType.IndexHoldableType
                end
                chosen[#chosen + 1] = filter
            end
        end
        if #chosen > 0 then filters = chosen end
    end
    if #filters == 0 then return end
    return {
        searchString = '', minLevel = 0, maxLevel = 0, itemClassFilters = filters,
        filters = { enums.AuctionHouseFilter.UsableOnly },
        sorts = { { sortOrder = enums.AuctionHouseSortOrder.Price, reverseSort = false } },
    }
end

-- A browse row names the item, its item level and a suffix number, but on WoW Forever the stats of a random item come
-- from a bonus ID in the listing link (item:7415::::::::24:1488:::1:12726), which the row does not carry. Every exact
-- listing therefore teaches which bonus a row stands for, and the pairs are saved in ns.db.equipLinks:
--   keys[itemID:itemLevel:suffix] = bonus list: that exact row, read without a request from then on;
--   suffixes[suffix] = { bonus, from, state }: shared with other items only once a second item showed the same bonus
--     ('verified'); a suffix seen with different bonuses is 'mixed' and never shared;
--   built: whether a link built from a bonus reads the same stats as the listing (checked once, before any use);
--   plain: whether a plain item's base link reads the same stats as its listing (checked once).
-- A row without a known, checked link keeps its item group request, so no result rests on a guess.
local function links()
    local db = ns.db
    if type(db) ~= 'table' then return end
    local saved = db.equipLinks
    if type(saved) ~= 'table' then saved = {}; db.equipLinks = saved end
    if type(saved.keys) ~= 'table' then saved.keys = {} end
    if type(saved.suffixes) ~= 'table' then saved.suffixes = {} end
    return saved
end

local function fields(link)
    local variant = Gear.Variant(link)
    if not variant then return end
    local list = {}
    for value in (variant .. ':'):gmatch('([^:]*):') do list[#list + 1] = value end
    return list
end

-- The bonus part of a listing link ("1:12726"), '' when it has none, nil when the link cannot be read.
local function bonusOf(link)
    local list = fields(link)
    if not list then return end
    local count = tonumber(list[14] or '') or 0
    if count == 0 then return '' end
    local bonus = { tostring(count) }
    for index = 15, 14 + count do
        if not tonumber(list[index] or '') then return end
        bonus[#bonus + 1] = list[index]
    end
    return table.concat(bonus, ':')
end

local function bonusLink(itemID, bonus)
    return 'item:' .. itemID .. '::::::::::::' .. bonus
end

local function readStats(link)
    local ok, values = pcall(C_Item and C_Item.GetItemStats, link)
    if not ok or not public(values, 'table') then return end
    local stats = {}
    for _, stat in ipairs(Gear.stats) do
        local value = values[stat.token]
        if not ns.IsPublic(value) then return end
        stats[stat.value] = type(value) == 'number' and value or 0
    end
    return stats
end

local function sameStats(a, b)
    for _, stat in ipairs(Gear.stats) do if a[stat.value] ~= b[stat.value] then return false end end
    return true
end

-- The link to read a browse row with, or nil when the row needs its item group request.
local function directLink(key)
    if key.price == math.huge then return end
    local saved = links()
    if not saved then return end
    local itemKey = key.itemKey
    if itemKey.itemSuffix == 0 then
        if saved.plain == true then return 'item:' .. itemKey.itemID end
        return
    end
    if saved.built ~= true then return end
    local known = saved.keys[key.id]
    if type(known) == 'string' and known ~= '' then return bonusLink(itemKey.itemID, known) end
    local shared = saved.suffixes[itemKey.itemSuffix]
    if type(shared) == 'table' and shared.state == 'verified' then return bonusLink(itemKey.itemID, shared.bonus) end
end

-- What one exact listing teaches about its row.
local function learn(job, key, link)
    local saved = links()
    if not saved then return end
    local itemKey = key.itemKey
    local exact = readStats(link)
    if itemKey.itemSuffix == 0 then
        if saved.plain == nil and exact then
            local base = readStats('item:' .. itemKey.itemID)
            if base then saved.plain = sameStats(exact, base); job.checks = job.checks + 1 end
        end
        return
    end
    local bonus = bonusOf(link)
    if not bonus or bonus == '' then return end
    if saved.built == nil and exact then
        local built = readStats(bonusLink(itemKey.itemID, bonus))
        if built then saved.built = sameStats(exact, built); job.checks = job.checks + 1 end
    end
    saved.keys[key.id] = bonus
    local shared = saved.suffixes[itemKey.itemSuffix]
    if type(shared) ~= 'table' then
        saved.suffixes[itemKey.itemSuffix] = { bonus = bonus, from = itemKey.itemID, state = 'learned' }
    elseif shared.state ~= 'mixed' and shared.bonus ~= bonus then
        shared.state = 'mixed'
    elseif shared.state == 'learned' and shared.from ~= itemKey.itemID then
        shared.state = 'verified'
    end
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
    Live.active, Live.autoContinue = nil, nil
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
    job.snapshot.more = job.index < #job.keys
    job.snapshot.byVariant, job.snapshot.equipment = nil, nil
    Live.continuation = job.snapshot.more and job or nil
    Live.snapshot = job.snapshot
    Live.autoContinue = job.snapshot.more and job.consecutiveTimeouts < 3 and job or nil
    changed(Live.snapshot)
    if Live.autoContinue then
        C_Timer.After(0.25, function()
            if Live.autoContinue == job then Live.More(job.slot, job.stat, job.snapshot.armorChoice, job.ahead, job.kinds) end
        end)
    end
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
    while true do
        local key = job.keys[job.index + 1]
        if not key then complete(job); return end
        local link = directLink(key)
        if link then
            job.index = job.index + 1
            job.direct = job.direct + 1
            local stats = job.snapshot.diagnostics
            stats.checked = stats.checked + 1
            Gear.AddListing(job.snapshot, key.itemKey.itemID, link, key.price, key.required)
        else
            if job.details >= job.detailLimit then complete(job); return end
            job.index = job.index + 1
            job.details = job.details + 1
            changed()
            send(job, 'detail', C_AuctionHouse.SendSearchQuery, key.itemKey, job.query.sorts, false,
                job.query.minLevel, job.query.maxLevel)
            return
        end
    end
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
                local equip, armor = Gear.Client.EquipLocation(key.itemID)
                local slotOK = equip == nil or Gear.SlotMatches(equip, job.slot)
                local armorOK = not job.wantedArmor or not armor or armor == job.wantedArmor
                if slotOK and armorOK and (not required or required <= job.query.maxLevel) then
                    local priority = 1
                    -- Sample links can prioritize requests, but only actual listing links supply results.
                    local linkOK, link = pcall(C_AuctionHouse.GetItemKeySampleLink, key)
                    if (not linkOK or not public(link, 'string')) and key.itemSuffix == 0 then
                        -- Sample data is often cold until a detail query. A plain item can use its base link to
                        -- set the request order. The exact auction hyperlink still supplies the final stats.
                        local infoOK, _, baseLink = pcall(C_Item and C_Item.GetItemInfo, key.itemID)
                        if infoOK then link = baseLink end
                    end
                    if public(link, 'string') then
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
    job.browseRows = nil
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
    local learned
    for index = 1, count do
        local listing = C_AuctionHouse.GetItemSearchResultInfo(key.itemKey, index)
        if not public(listing, 'table') or not ns.IsPublic(listing.buyoutAmount) then
            job.snapshot.partial = true
        elseif public(listing.buyoutAmount, 'number') and listing.buyoutAmount > 0 then
            if public(listing.itemLink, 'string') and Gear.Variant(listing.itemLink) then
                if not learned then learned = true; learn(job, key, listing.itemLink) end
                Gear.AddListing(job.snapshot, key.itemKey.itemID, listing.itemLink, listing.buyoutAmount, key.required)
            else
                job.snapshot.missingLinks = job.snapshot.missingLinks + 1
            end
        end
    end
    nextKey(job)
end

-- ahead (0 to 5, from the options) also lists items for that many levels above the character. The game's usable-only
-- filter hides those, so it is dropped and the panel reads the tooltip instead, skipping the level line.
-- kinds (Gear.WantedKinds): the weapon types to ask for in the main or off hand; without it the worn type.
function Live.Start(slot, stat, armorChoice, ahead, kinds)
    ahead = math.max(0, math.min(5, tonumber(ahead) or 0))
    if Live.active then return end
    local equipped = Gear.Client.Equipped()
    if equipped[slot] == nil then equipped[slot] = Gear.Empty() end
    if equipped[slot] == false then Live.Cancel('The equipped item is still loading. Try again shortly.'); return end
    local wantedArmor = Gear.ArmorType(slot, armorChoice, equipped[slot])
    local wantedKind = kinds or (armorChoice == 'match' and equipped[slot].kind or nil)
    local query = Live.Query(slot, wantedArmor, wantedKind)
    local ah = C_AuctionHouse
    if not (query and ah and ah.SendBrowseQuery and ah.GetBrowseResults and ah.HasFullBrowseResults
        and ah.SendSearchQuery and ah.GetNumItemSearchResults and ah.GetItemSearchResultInfo
        and ah.HasFullItemSearchResults and ah.IsThrottledMessageSystemReady) then
        Live.Cancel('Live search is unavailable for this slot on this client.')
        return
    end
    -- A named stat orders the item groups by a likely gain; the damage score has no single stat to order by.
    local token
    for _, definition in ipairs(Gear.stats) do if definition.value == stat then token = definition.token; break end end
    if stat == 'spell' then token = 'ITEM_MOD_SPELL_POWER_SHORT' end
    if not token and stat ~= 'damage' then return end
    local character = Gear.Client.Character(equipped)
    if character.level <= 0 then Live.Cancel('Your character level is still loading. Try again shortly.'); return end
    query.maxLevel = character.level + ahead
    if ahead > 0 then query.filters = {} end
    local snapshot = Gear.NewSnapshot()
    snapshot.slot, snapshot.source, snapshot.armorChoice, snapshot.wantedArmor = slot, 'live', armorChoice, wantedArmor
    snapshot.kindsKey = Gear.KindsKey(kinds)
    snapshot.maxLevel = query.maxLevel
    snapshot.nativeUsable = query.filters[1] ~= nil
    snapshot.diagnostics = { browse = 0, groups = 0, checked = 0, listings = 0, variants = 0, timeouts = 0 }
    local job = { slot = slot, stat = stat, token = token, ahead = ahead, equipped = equipped, wantedArmor = wantedArmor,
        kinds = kinds, kindsKey = Gear.KindsKey(kinds),
        query = query, snapshot = snapshot, browseRows = {}, keys = {}, index = 0, pages = 1, request = 0, consecutiveTimeouts = 0,
        direct = 0, details = 0, checks = 0, detailLimit = MAX_KEYS }
    Live.active, Live.message, Live.continuation, Live.autoContinue = job, nil, nil, nil
    changed()
    send(job, 'browse', ah.SendBrowseQuery, query)
end

function Live.CanContinue(slot, stat, armorChoice, ahead, kindsKey)
    local job = Live.continuation
    return not Live.active and job and job.slot == slot and job.stat == stat and job.kindsKey == kindsKey
        and job.snapshot.armorChoice == armorChoice and job.ahead == math.max(0, math.min(5, tonumber(ahead) or 0))
end

function Live.More(slot, stat, armorChoice, ahead, kinds)
    if not Live.CanContinue(slot, stat, armorChoice, ahead, Gear.KindsKey(kinds)) then return end
    local job = Live.continuation
    local equipped = Gear.Client.Equipped()
    local character = Gear.Client.Character(equipped)
    if character.level + job.ahead ~= job.query.maxLevel or Gear.ArmorType(slot, armorChoice, equipped[slot]) ~= job.wantedArmor then
        Live.Start(slot, stat, armorChoice, job.ahead, kinds)
        return
    end
    -- Publish a replacement snapshot only when this batch completes, leaving the shown rows stable.
    local previous = job.snapshot
    local snapshot = Gear.NewSnapshot()
    for key, value in pairs(previous) do
        if key ~= 'listings' and key ~= 'diagnostics' then snapshot[key] = value end
    end
    snapshot.diagnostics = {}
    for key, value in pairs(previous.diagnostics) do snapshot.diagnostics[key] = value end
    for _, listing in ipairs(previous.listings) do
        Gear.AddListing(snapshot, listing.itemID, listing.link, listing.price, listing.required)
    end
    job.snapshot, job.consecutiveTimeouts = snapshot, 0
    job.detailLimit = job.details + MAX_KEYS
    Live.active, Live.message, Live.continuation, Live.autoContinue = job, nil, nil, nil
    nextKey(job)
end

function Live.Status()
    local job = Live.active
    if not job then return Live.message end
    if job.index == 0 then
        if job.broad then return 'Retrying with broader Auction House categories...' end
        if not job.snapshot.nativeUsable then return 'Retrying with local equipment checks...' end
        return 'Searching the live Auction House for ' .. Gear.slots[job.slot] .. ' gear...'
    end
    return string.format('Checking live listings: %d of %d item groups', job.index, #job.keys)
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
    if event == 'AUCTION_HOUSE_CLOSED' then
        Live.Cancel()
        return
    end
    local job = Live.active
    if not job then return end
    if (job.phase == 'browse' or job.phase == 'browsePage') and browseResponse then
        if event == 'AUCTION_HOUSE_BROWSE_FAILURE' then
            job.phase = nil
            Live.Cancel('Live browse failed. Try Search live again.')
        else
            receiveBrowse(job, event == 'AUCTION_HOUSE_BROWSE_RESULTS_ADDED' and itemKey)
        end
    elseif job.phase == 'detail' and detailResponse then receiveDetail(job, itemKey) end
end
