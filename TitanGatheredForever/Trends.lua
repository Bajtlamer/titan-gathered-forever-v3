local _, ns = ...
-- The data of the Trends window: the daily records (Daily.lua) of one character or of all characters of a realm,
-- grouped into one bucket per day, per week (periods over 120 days) or per month (over 730 days), oldest first.
-- A day without a record is a gap (recorded = false), never a zero. The balance of a bucket is the last balance known
-- by its end: for all characters the sum of each character's last known balance, so a character not played that day
-- still counts. Other income is what was gained beyond the named sources, per day and never below 0.
local Trends = {}
ns.Trends = Trends

local DAY, WEEK_DAYS, MONTH_DAYS = 86400, 120, 730
local SUMS = { 'gained', 'spent', 'offline', 'played', 'kills', 'quests', 'deaths' }
local INCOME = { 'loot', 'quest', 'vendor', 'auction' }
local XP = { 'kill', 'quest', 'other' }

local function number(value) return type(value) == 'number' and value == value and value > -math.huge and value < math.huge end
local function isKey(value) return type(value) == 'string' and value:match('^%d%d%d%d%-%d%d%-%d%d$') ~= nil end

local function noonOf(at)
    local t = date('*t', at)
    return time({ year = t.year, month = t.month, day = t.day, hour = 12 })
end
local function noonOfKey(dayKey)
    local year, month, day = dayKey:match('^(%d+)%-(%d+)%-(%d+)$')
    return time({ year = tonumber(year), month = tonumber(month), day = tonumber(day), hour = 12 })
end
-- The noon of the day count days before the day of noon. Stepping by 86400 from noon stays inside the right day
-- across a daylight saving change (the shift is one hour), and noonOf brings it back to noon.
local function back(noon, count) return noonOf(noon - count * DAY) end

local function add(target, field, value)
    if number(value) then target[field] = (target[field] or 0) + value end
end
local function addTo(target, group, field, value)
    if not number(value) then return end
    if type(target[group]) ~= 'table' then target[group] = {} end
    add(target[group], field, value)
end

local function entriesOf(store, realm, character)
    local characters = type(store) == 'table' and type(store[realm]) == 'table' and store[realm] or {}
    local list = {}
    if character then
        local entry = characters[character]
        if type(entry) == 'table' and type(entry.days) == 'table' then list[1] = entry end
    else
        for _, entry in pairs(characters) do
            if type(entry) == 'table' and type(entry.days) == 'table' then list[#list + 1] = entry end
        end
    end
    return list
end

-- The last balance of an entry recorded before the day key, or nil.
local function balanceBefore(entry, first)
    local bestKey, balance
    for dayKey, day in pairs(entry.days) do
        if isKey(dayKey) and dayKey < first and type(day) == 'table' and number(day.moneyLast)
            and (not bestKey or dayKey > bestKey) then
            bestKey, balance = dayKey, day.moneyLast
        end
    end
    return balance
end

local function groupOf(unit, noon)
    if unit == 'day' then return date('%Y-%m-%d', noon) end
    if unit == 'month' then return date('%Y-%m', noon) end
    local wday = date('*t', noon).wday
    return date('%Y-%m-%d', back(noon, (wday + 5) % 7))
end

local function addDay(bucket, day, single)
    bucket.recorded = true
    for _, field in ipairs(SUMS) do add(bucket, field, day[field]) end
    local named = 0
    for _, source in ipairs(INCOME) do
        local amount = type(day.income) == 'table' and day.income[source]
        addTo(bucket, 'income', source, amount)
        if number(amount) then named = named + amount end
    end
    -- Other income per day: a day whose named income exceeds its gain (auction money dated by the mail read) must not
    -- cancel the other income of another day in the same week or month.
    if number(day.gained) and day.gained - named > 0 then addTo(bucket, 'income', 'other', day.gained - named) end
    add(bucket, 'repair', type(day.spend) == 'table' and day.spend.repair)
    for _, source in ipairs(XP) do
        local amount = type(day.xp) == 'table' and day.xp[source]
        addTo(bucket, 'xp', source, amount)
        add(bucket, 'experience', amount)
    end
    for _, kind in ipairs({ 'group', 'rested' }) do
        addTo(bucket, 'xpBonus', kind, type(day.xpBonus) == 'table' and day.xpBonus[kind])
    end
    if number(day.levelFirst) and number(day.levelLast) then
        add(bucket, 'levels', day.levelLast - day.levelFirst)
        if single then
            bucket.levelFirst = bucket.levelFirst or day.levelFirst
            bucket.levelLast = day.levelLast
        end
    end
    if type(day.items) == 'table' then
        for itemID, quantity in pairs(day.items) do
            if type(itemID) == 'number' and number(quantity) and quantity > 0 then
                addTo(bucket, 'items', itemID, quantity)
                add(bucket, 'gathered', quantity)
            end
        end
    end
end

-- period: 7, 30, 90, 365 or 'all' (from the first recorded day of the chosen characters). character: an ID, or
-- false for all characters of the realm.
function Trends.Buckets(store, realm, character, period, now)
    local entries = entriesOf(store, realm, character)
    local today = noonOf(now or time())
    local count = tonumber(period)
    if period == 'all' or not count then
        local first
        for _, entry in ipairs(entries) do
            for dayKey in pairs(entry.days) do
                if isKey(dayKey) and (not first or dayKey < first) then first = dayKey end
            end
        end
        count = 1
        if first then count = math.max(1, math.floor((today - noonOfKey(first)) / DAY + 0.5) + 1) end
    end
    local unit = count > MONTH_DAYS and 'month' or (count > WEEK_DAYS and 'week' or 'day')
    local firstNoon = back(today, count - 1)
    local firstKey = date('%Y-%m-%d', firstNoon)
    local balances = {}
    for index, entry in ipairs(entries) do balances[index] = balanceBefore(entry, firstKey) end
    local list, current = {}, nil
    for step = count - 1, 0, -1 do
        local noon = back(today, step)
        local dayKey = date('%Y-%m-%d', noon)
        local group = groupOf(unit, noon)
        if not current or current.group ~= group then
            current = { group = group, from = dayKey, at = noon, recorded = false }
            list[#list + 1] = current
        end
        current.to = dayKey
        for index, entry in ipairs(entries) do
            local day = entry.days[dayKey]
            if type(day) == 'table' then
                addDay(current, day, character and true or false)
                if number(day.moneyLast) then balances[index] = day.moneyLast end
            end
        end
        local balance
        for index = 1, #entries do
            if balances[index] then balance = (balance or 0) + balances[index] end
        end
        current.balance = balance
    end
    for _, bucket in ipairs(list) do bucket.group = nil end
    return { unit = unit, list = list }
end

function Trends.Totals(list)
    local totals = {}
    for _, bucket in ipairs(list or {}) do
        for _, field in ipairs({ 'gained', 'spent', 'experience', 'levels', 'played' }) do add(totals, field, bucket[field]) end
    end
    return totals
end
