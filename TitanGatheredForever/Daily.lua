local _, ns = ...
-- The daily recorder: one record per character per calendar day (the computer's local date), for the trends.
--   daily[realm][character] = { lastMoney, lastAt, lastLevel, days = { ['2026-12-12'] = day } }
--   day = { moneyFirst, moneyLast, gained, spent, offline, income = { loot, quest, vendor, auction },
--           spend = { repair }, xp = { kill, quest, other }, xpBonus = { group, rested } (part of xp.kill), levelFirst, levelLast, played, kills (own and group), quests, deaths,
--           items = { [itemID] = quantity } }
-- Every day is kept, for the lifetime trends (a day is a few hundred bytes); only malformed keys are removed.
-- gained and spent are the balance changes seen while logged in; offline is the difference found at login against
-- the last balance read (mail taken elsewhere, another client) and is in neither. The income and spend sources are
-- the part the addon can name; the rest of gained is "other" when read. Only what was recorded is present: a missing
-- field is unknown or zero events, never invented. The places that already know each fact call this module.
local Daily = {}
ns.Daily = Daily

local INCOME = { loot = true, quest = true, vendor = true, auction = true }
local SPEND = { repair = true }
local XP = { kill = true, quest = true, other = true }
local COUNTS = { kills = true, quests = true, deaths = true }

local function public(value) return ns.IsPublic == nil or ns.IsPublic(value) end
local function integer(value)
    return public(value) and type(value) == 'number' and value >= 0 and value < math.huge and value == math.floor(value)
end
local function now() return time and time() or 0 end
local function keyOf(at) return date('%Y-%m-%d', at) end

-- The record of this character, created on demand; nil when the realm or the character cannot be told.
local function own()
    local realm, character = GetRealmName and GetRealmName(), ns.characterID
    if not (public(realm) and type(realm) == 'string' and public(character) and type(character) == 'string') then return end
    if not ns.db then return end
    local store = ns.db.daily
    if type(store) ~= 'table' then store = {}; ns.db.daily = store end
    if type(store[realm]) ~= 'table' then store[realm] = {} end
    local entry = store[realm][character]
    if type(entry) ~= 'table' then entry = {}; store[realm][character] = entry end
    if type(entry.days) ~= 'table' then entry.days = {} end
    return entry
end

local function dayOf(at)
    local entry = own()
    if not entry then return end
    local key = keyOf(at or now())
    local day = entry.days[key]
    if type(day) ~= 'table' then
        -- A day that begins during a session starts at the level the character already had.
        day = {}
        entry.days[key] = day
        if integer(entry.lastLevel) and entry.lastLevel > 0 then day.levelFirst, day.levelLast = entry.lastLevel, entry.lastLevel end
    end
    return day, entry
end

local function add(day, field, amount)
    day[field] = (integer(day[field]) and day[field] or 0) + amount
end
local function addTo(day, group, name, amount)
    if type(day[group]) ~= 'table' then day[group] = {} end
    add(day[group], name, amount)
end

function Daily.Days(realm, character)
    local store = ns.db and ns.db.daily
    local entry = type(store) == 'table' and type(store[realm]) == 'table' and store[realm][character]
    return type(entry) == 'table' and entry.days or nil
end

function Daily.Prune()
    local entry = own()
    if not entry then return end
    for key, day in pairs(entry.days) do
        if type(key) ~= 'string' or not key:match('^%d%d%d%d%-%d%d%-%d%d$') or type(day) ~= 'table' then
            entry.days[key] = nil
        end
    end
end

-- A balance read (PLAYER_MONEY). The first reading of a day starts it with the balance carried over.
function Daily.Money(balance, at)
    if not integer(balance) then return end
    if not Daily.started then return Daily.Login(balance, at) end
    at = at or now()
    local day, entry = dayOf(at)
    if not day then return end
    local last = integer(entry.lastMoney) and entry.lastMoney or balance
    if not integer(day.moneyFirst) then day.moneyFirst = last end
    if balance > last then add(day, 'gained', balance - last)
    elseif balance < last then add(day, 'spent', last - balance) end
    day.moneyLast, entry.lastMoney, entry.lastAt = balance, balance, at
end

-- The first balance of a login: the difference against the last session is offline, not gained or spent.
function Daily.Login(balance, at)
    if not integer(balance) then return end
    at = at or now()
    local day, entry = dayOf(at)
    if not day then return end
    if not Daily.started then
        Daily.started = true
        Daily.Prune()
        if integer(entry.lastMoney) and entry.lastMoney ~= balance then
            day.offline = (type(day.offline) == 'number' and day.offline or 0) + balance - entry.lastMoney
        end
        entry.lastMoney = balance
    end
    Daily.Money(balance, at)
end

function Daily.Income(source, copper, at)
    if not INCOME[source] or not integer(copper) or copper == 0 then return end
    local day = dayOf(at)
    if day then addTo(day, 'income', source, copper) end
end

function Daily.Spend(source, copper, at)
    if not SPEND[source] or not integer(copper) or copper == 0 then return end
    local day = dayOf(at)
    if day then addTo(day, 'spend', source, copper) end
end

function Daily.Experience(source, amount, at)
    if not XP[source] or not integer(amount) or amount == 0 then return end
    local day = dayOf(at)
    if day then addTo(day, 'xp', source, amount) end
end

-- The group or rested bonus inside the kill experience (already counted in xp.kill), kept apart for the tooltip.
local BONUS = { group = true, rested = true }
function Daily.ExperienceBonus(kind, amount, at)
    if not BONUS[kind] or not integer(amount) or amount == 0 then return end
    local day = dayOf(at)
    if day then addTo(day, 'xpBonus', kind, amount) end
end

function Daily.Count(key, at)
    if not COUNTS[key] then return end
    local day = dayOf(at)
    if day then add(day, key, 1) end
end

function Daily.Level(level, at)
    if not integer(level) or level == 0 then return end
    local day, entry = dayOf(at)
    if not day then return end
    if not integer(day.levelFirst) then day.levelFirst = level end
    day.levelLast, entry.lastLevel = level, level
end

-- Time played that ended at endAt, split at each local midnight it crossed.
function Daily.Played(seconds, endAt)
    if not integer(seconds) or seconds == 0 then return end
    local finish = endAt or now()
    local start = finish - seconds
    while finish > start do
        local t = date('*t', finish - 1)
        local midnight = finish - 1 - (t.hour * 3600 + t.min * 60 + t.sec)
        local from = math.max(start, midnight)
        local day = dayOf(finish - 1)
        if not day then return end
        add(day, 'played', finish - from)
        finish = from
    end
end

-- Looted items: { [itemID] = quantity }.
function Daily.Items(items, at)
    if type(items) ~= 'table' then return end
    local day
    for itemID, quantity in pairs(items) do
        if integer(itemID) and itemID > 0 and integer(quantity) and quantity > 0 then
            day = day or dayOf(at)
            if not day then return end
            addTo(day, 'items', itemID, quantity)
        end
    end
end

-- Chat messages ------------------------------------------------------------------------------------------------------

-- A pattern from a format string of the client (any language): %s is any text, %d a number.
local function pattern(format, anchored)
    if type(format) ~= 'string' then return end
    local text = format:gsub('%%%d%$', '%%'):gsub('[%(%)%.%+%-%*%?%[%]%^%$]', '%%%0')
    text = text:gsub('%%s', '(.+)'):gsub('%%d', '(%%d+)')
    return anchored == false and text or '^' .. text .. '$'
end
local function patterns(names)
    local list = {}
    for _, name in ipairs(names) do
        local found = pattern(_G[name])
        if found then list[#list + 1] = found end
    end
    return list
end

-- "You receive loot: [item]x3.": corpses, gathering, chests and won rolls. Bought, rewarded and created items
-- ("You receive item", "You create") are not loot.
function Daily.LootMessage(text, at)
    if not public(text) or type(text) ~= 'string' then return end
    Daily.lootPatterns = Daily.lootPatterns or patterns({ 'LOOT_ITEM_SELF_MULTIPLE', 'LOOT_ITEM_SELF' })
    for _, found in ipairs(Daily.lootPatterns) do
        local link, quantity = text:match(found)
        if link then
            local itemID = tonumber(link:match('item:(%d+)'))
            if itemID then Daily.Items({ [itemID] = tonumber(quantity) or 1 }, at) end
            return
        end
    end
end

-- "1 Gold, 2 Silver, 5 Copper" in copper, from the client's own coin words; nil when nothing is readable.
local function copperOf(text)
    local total, found = 0, false
    for _, part in ipairs({ { 'GOLD_AMOUNT', 10000 }, { 'SILVER_AMOUNT', 100 }, { 'COPPER_AMOUNT', 1 } }) do
        local word = pattern(_G[part[1]], false)
        local amount = word and tonumber(text:match(word))
        if amount then total, found = total + amount * part[2], true end
    end
    return found and total or nil
end

-- "Your share of the loot is 2 Silver.": coin split by the group. LootIncome counts a pickup that is all yours (its
-- amount is the one on the corpse); a share is less than that amount, so only this message knows it.
function Daily.MoneyMessage(text, at)
    if not public(text) or type(text) ~= 'string' then return end
    Daily.moneyPatterns = Daily.moneyPatterns or patterns({ 'LOOT_MONEY_SPLIT_GUILD', 'LOOT_MONEY_SPLIT' })
    for _, found in ipairs(Daily.moneyPatterns) do
        local share = text:match(found)
        if share then
            local copper = copperOf(share)
            if copper then Daily.Income('loot', copper, at) end
            return
        end
    end
end
