-- Part of the Instances module (TitanGatheredForever_Instances): it runs on the shared core namespace, so switching the
-- module off in the AddOns list switches the instance features off and keeps the saved data.
local ns = TitanGatheredForever or select(2, ...)
-- The recorder: one run per visit of a dungeon or raid, from entering it to leaving it. Coming back to the same instance
-- within 30 minutes (a corpse run, a disconnect) continues the run; a loading screen inside does not split it.
--   instances = { runs = { run, ... }, current = { ['realm/character'] = index }, entrances = { [map] = spot },
--                 cleared = { ['map:wing'] = true } }
--   run = { realm, character, map, name, kind ('party' or 'raid'), difficulty, size, startAt, endAt, inside (seconds),
--           enteredAt (while inside), lastAt, reset, back (the counters at the last re-entry, see split),
--           bosses = { { id, name, at, unknown } }, kills, wipes, deaths, xp, groupBonus, restedBonus, gained, spent,
--           items = { [itemID] = quantity }, offered, wins = { { itemID, quantity, kind (1 need, 2 greed), roll } } }
-- Only what was seen is stored: a missing field is zero events or unknown. A boss the seed does not list is kept and
-- marked unknown, so a live run corrects the table; a total is confirmed once a run has killed every boss it counts.
local Instances = {}
ns.Instances = Instances

local CONTINUE, PENDING, NEAR, DUPLICATE = 1800, 60, 0.01, 60

local function public(value) return ns.IsPublic == nil or ns.IsPublic(value) end
local function integer(value)
    return public(value) and type(value) == 'number' and value >= 0 and value < math.huge and value == math.floor(value)
end
local function now() return time and time() or 0 end
local function seedOf(map)
    local seed = ns.InstanceSeed and ns.InstanceSeed.instances
    return seed and seed[map]
end

local function store()
    if not ns.db then return end
    local db = ns.db.instances
    if type(db) ~= 'table' then db = {}; ns.db.instances = db end
    for _, key in ipairs({ 'runs', 'current', 'entrances', 'cleared' }) do
        if type(db[key]) ~= 'table' then db[key] = {} end
    end
    db.probe = nil                                        -- the copy probe of 0.6.139 to 0.6.140, no longer kept
    return db
end

local function who()
    local realm, character = GetRealmName and GetRealmName(), ns.characterID
    if public(realm) and type(realm) == 'string' and public(character) and type(character) == 'string' then
        return realm, character
    end
end

local function current()
    local db, realm, character = store(), who()
    if not (db and realm) then return end
    local index = db.current[realm .. '/' .. character]
    local run = index and db.runs[index]
    if type(run) == 'table' then return run, db end
end

local function add(run, field, amount)
    if integer(amount) and amount > 0 then run[field] = (integer(run[field]) and run[field] or 0) + amount end
end

-- What the client says about the place: map ID, name, 'party' or 'raid', difficulty; nil outside instances.
local function place()
    if not GetInstanceInfo then return end
    local name, kind, difficulty, _, _, _, _, map = GetInstanceInfo()
    if not (public(kind) and (kind == 'party' or kind == 'raid') and integer(map) and map > 0) then return end
    return map, public(name) and type(name) == 'string' and name or nil, kind, integer(difficulty) and difficulty or nil
end

-- Bosses ------------------------------------------------------------------------------------------------------------

-- The bosses of a map for a difficulty: Normal (1) and 0 count the rows of difficulty 0 and 1; another difficulty
-- counts its own rows, or those of 0 when it has none.
local function rowsOf(seed, difficulty)
    local rows, own = {}, {}
    for _, row in ipairs(seed.b or {}) do
        local d = row[2]
        if (difficulty == 0 or difficulty == 1 or difficulty == nil) and (d == 0 or d == 1) then rows[#rows + 1] = row end
        if d == difficulty then own[#own + 1] = row end
    end
    if difficulty ~= nil and difficulty ~= 0 and difficulty ~= 1 then
        if #own > 0 then return own end
        for _, row in ipairs(seed.b or {}) do if row[2] == 0 then rows[#rows + 1] = row end end
    end
    return rows
end

local function wingOf(seed, id)
    for _, wing in ipairs(seed.w or {}) do
        for _, boss in ipairs(wing[2]) do if boss == id then return wing end end
    end
end

-- The total of a run: killed of total (optional bosses apart), the wing, cleared, unknown kills and the names of
-- the counted bosses still alive (remaining). total is nil when it
-- cannot be told yet (a wing instance before its first kill) or the instance is not in the seed.
function Instances.Total(run)
    local result = { killed = 0, optional = 0, unknown = 0 }
    local seed = seedOf(run.map)
    for _, boss in ipairs(run.bosses or {}) do if boss.unknown then result.unknown = result.unknown + 1 end end
    if not seed then return result end
    local optional = {}
    for _, id in ipairs(seed.o or {}) do optional[id] = true end
    local scope
    if seed.w then
        local wings, count = {}, 0
        for _, boss in ipairs(run.bosses or {}) do
            local wing = wingOf(seed, boss.id)
            if wing and not wings[wing] then wings[wing] = true; count = count + 1 end
        end
        if count == 0 then return result end
        if count == 1 then
            local wing = next(wings)
            result.wing = wing[1]
            scope = {}
            for _, id in ipairs(wing[2]) do scope[id] = true end
        end
    end
    local counted = {}
    result.total = 0
    for _, row in ipairs(rowsOf(seed, run.difficulty)) do
        if (not scope or scope[row[1]]) and not optional[row[1]] then
            counted[row[1]] = true
            result.total = result.total + 1
        end
    end
    local killed = {}
    for _, boss in ipairs(run.bosses or {}) do
        killed[boss.id] = true
        if counted[boss.id] then result.killed = result.killed + 1
        elseif optional[boss.id] and (not scope or scope[boss.id]) then result.optional = result.optional + 1 end
    end
    result.remaining = {}
    for _, row in ipairs(rowsOf(seed, run.difficulty)) do
        if counted[row[1]] and not killed[row[1]] then result.remaining[#result.remaining + 1] = row[3] end
    end
    result.cleared = result.total > 0 and result.killed >= result.total
    return result
end

local function clearKey(map, wing) return tostring(map) .. ':' .. (wing or '') end

-- A total of the seed is confirmed when a run has killed every boss it counts.
function Instances.Confirmed(map, wing)
    local db = store()
    return db and db.cleared[clearKey(map, wing)] == true or false
end

-- Runs ----------------------------------------------------------------------------------------------------------------

local function leave(run, at)
    if not run or not integer(run.enteredAt) then return end
    add(run, 'inside', math.max(0, at - run.enteredAt))
    run.enteredAt, run.endAt, run.lastAt = nil, at, at
end

local snapshot = {}
local function measure()
    snapshot.money = GetMoney and GetMoney()
    snapshot.xp, snapshot.xpMax = UnitXP and UnitXP('player'), UnitXPMax and UnitXPMax('player')
    snapshot.level = UnitLevel and UnitLevel('player')
end

local function groupSize(run)
    local members = GetNumGroupMembers and GetNumGroupMembers()
    if integer(members) then run.size = math.max(integer(run.size) and run.size or 1, math.max(1, members)) end
end

-- The spot outside, taken just before a loading screen; an entrance is learned from it when an instance follows.
local pending
local function learn(db, map, at)
    local seed = seedOf(map)
    if seed and seed.e then return end
    if not pending or at - pending.at > PENDING then return end
    local spot, known = pending, db.entrances[map]
    if type(known) == 'table' and known.mapID == spot.mapID and math.abs(known.x - spot.x) <= NEAR
        and math.abs(known.y - spot.y) <= NEAR then
        known.seen = (integer(known.seen) and known.seen or 1) + 1
    elseif type(known) ~= 'table' or not integer(known.seen) or known.seen < 2 then
        db.entrances[map] = { mapID = spot.mapID, x = spot.x, y = spot.y, at = at, seen = 1 }
        Instances.EntranceChanged()
    end
end

-- The entrance pins keep their places per map until an entrance changes.
Instances.version = 0
function Instances.EntranceChanged() Instances.version = Instances.version + 1 end

-- Normal: the client reports 0 in a 5-player dungeon, and 1 (Normal) for a moment after a /reload inside it.
local function sameDifficulty(a, b)
    local function normal(d) return (d == nil or d == 0) and 1 or d end
    return normal(a) == normal(b)
end

local function newRun(db, realm, character, map, name, kind, difficulty, at)
    local run = { realm = realm, character = character, map = map, name = name, kind = kind, difficulty = difficulty,
                  startAt = at, enteredAt = at, lastAt = at, bosses = {} }
    db.runs[#db.runs + 1] = run
    db.current[realm .. '/' .. character] = #db.runs
    return run
end

-- Back within 30 minutes is the same run: players leave after a wipe, for a quest outside, and come and go in the
-- group while the copy of the dungeon stays (it stays with the leader even when the group falls apart). The proof of a
-- new copy is a boss of this run dying again; the new run then starts at the last entry, so the counters are kept at
-- each re-entry and what came after it moves to the new run.
local COUNTERS = { 'kills', 'wipes', 'deaths', 'xp', 'groupBonus', 'restedBonus', 'gained', 'spent', 'offered' }
local function snapshotOf(run, at)
    local back = { at = at, bosses = #run.bosses, wins = type(run.wins) == 'table' and #run.wins or 0, items = {} }
    for _, field in ipairs(COUNTERS) do back[field] = integer(run[field]) and run[field] or 0 end
    for itemID, quantity in pairs(type(run.items) == 'table' and run.items or {}) do back.items[itemID] = quantity end
    return back
end

-- Moves what happened since the last entry from run to a new run that starts at that entry.
local function split(db, run, realm, character)
    local back = run.back
    local fresh = newRun(db, realm, character, run.map, run.name, run.kind, run.difficulty, back.at)
    fresh.size = run.size
    for _, field in ipairs(COUNTERS) do
        local moved = (integer(run[field]) and run[field] or 0) - back[field]
        if moved > 0 then fresh[field] = moved end
        run[field] = back[field] > 0 and back[field] or nil
    end
    for itemID, quantity in pairs(type(run.items) == 'table' and run.items or {}) do
        local moved = quantity - (back.items[itemID] or 0)
        if moved > 0 then
            if type(fresh.items) ~= 'table' then fresh.items = {} end
            fresh.items[itemID] = moved
            run.items[itemID] = back.items[itemID]
        end
    end
    if type(run.wins) == 'table' then
        while #run.wins > back.wins do
            if type(fresh.wins) ~= 'table' then fresh.wins = {} end
            table.insert(fresh.wins, 1, table.remove(run.wins))
        end
        if #run.wins == 0 then run.wins = nil end
    end
    while #run.bosses > back.bosses do table.insert(fresh.bosses, 1, table.remove(run.bosses)) end
    -- The old run ends where it ended before this entry; its time inside loses nothing it had then.
    run.enteredAt, run.back, run.lastAt = nil, nil, run.endAt
    fresh.enteredAt, fresh.lastAt = back.at, back.at
    return fresh
end

local function enter(map, name, kind, difficulty)
    local db, realm, character = store(), who()
    if not (db and realm) then return end
    local at = now()
    local run = current()
    if run and integer(run.enteredAt) then
        if run.map == map then return end                 -- a loading screen inside the same instance
        leave(run, at)
    end
    learn(db, map, at)
    pending = nil
    if run and run.map == map and sameDifficulty(run.difficulty, difficulty) and not run.reset and integer(run.endAt)
        and at - run.endAt <= CONTINUE then
        run.enteredAt, run.lastAt = at, at
        run.back = snapshotOf(run, at)
    else
        run = newRun(db, realm, character, map, name, kind, difficulty, at)
    end
    groupSize(run)
    measure()
end

-- The run while inside, or nil.
local function inside()
    local run = current()
    if run and integer(run.enteredAt) then return run end
end

-- Runs split by a /reload inside (0.6.122 to 0.6.142: difficulty 1 after the reload, 0 otherwise) are joined once, by
-- the rules of a continued run: the same character and instance, back within 30 minutes, no reset, no boss killed again.
local function joinable(first, second, last)
    if not (type(first) == 'table' and type(second) == 'table') then return false end
    if first.realm ~= second.realm or first.character ~= second.character or first.map ~= second.map then return false end
    if last == second.difficulty or not sameDifficulty(last, second.difficulty) then return false end
    if first.reset or integer(first.enteredAt) or not (integer(first.endAt) and integer(second.startAt)) then return false end
    if second.startAt < first.endAt or second.startAt - first.endAt > CONTINUE then return false end
    for _, a in ipairs(type(first.bosses) == 'table' and first.bosses or {}) do
        for _, b in ipairs(type(second.bosses) == 'table' and second.bosses or {}) do
            if a.id == b.id then return false end
        end
    end
    return true
end
local function join(first, second)
    for _, field in ipairs(COUNTERS) do add(first, field, second[field]) end
    add(first, 'inside', second.inside)
    if type(second.items) == 'table' then
        first.items = type(first.items) == 'table' and first.items or {}
        for itemID, quantity in pairs(second.items) do add(first.items, itemID, quantity) end
    end
    for _, key in ipairs({ 'bosses', 'wins' }) do
        if type(second[key]) == 'table' and #second[key] > 0 then
            first[key] = type(first[key]) == 'table' and first[key] or {}
            for _, row in ipairs(second[key]) do first[key][#first[key] + 1] = row end
        end
    end
    if integer(second.size) and second.size > (integer(first.size) and first.size or 0) then first.size = second.size end
    first.endAt, first.lastAt, first.enteredAt, first.reset = second.endAt, second.lastAt, second.enteredAt, second.reset
    first.back = second.back
end
local function repair()
    local db = store()
    if not db or db.joined then return end
    local index, last = 1, nil
    while index <= #db.runs do
        local run = db.runs[index]
        if last == nil then last = run.difficulty end
        local nextIndex
        for later = index + 1, #db.runs do
            local other = db.runs[later]
            if type(other) == 'table' and other.realm == run.realm and other.character == run.character then
                nextIndex = later; break
            end
        end
        if nextIndex and joinable(run, db.runs[nextIndex], last) then
            last = db.runs[nextIndex].difficulty
            join(run, db.runs[nextIndex])
            local total = Instances.Total(run)
            if total.cleared then db.cleared[clearKey(run.map, total.wing)] = true end
            table.remove(db.runs, nextIndex)
            for key, value in pairs(db.current) do
                if value == nextIndex then db.current[key] = index elseif value > nextIndex then db.current[key] = value - 1 end
            end
        else
            index, last = index + 1, nil
        end
    end
    db.joined = 1
end

-- A run left open by a crash (no logout) ends at its last event.
local function recover()
    local run = current()
    if run and integer(run.enteredAt) then leave(run, integer(run.lastAt) and run.lastAt or run.enteredAt) end
end

-- Loot messages ---------------------------------------------------------------------------------------------------

-- A pattern from a format string of the client (any language): %s is the item link, %d the quantity.
local function pattern(format)
    if type(format) ~= 'string' then return end
    local text = format:gsub('%%%d%$', '%%'):gsub('[%(%)%.%+%-%*%?%[%]%^%$]', '%%%0')
    text = text:gsub('%%s', '(.+)'):gsub('%%d', '(%%d+)')
    return '^' .. text .. '$'
end
local patterns
local function lootPatterns()
    if patterns then return patterns end
    patterns = {}
    for _, name in ipairs({ 'LOOT_ITEM_SELF_MULTIPLE', 'LOOT_ITEM_PUSHED_SELF_MULTIPLE', 'LOOT_ITEM_SELF', 'LOOT_ITEM_PUSHED_SELF' }) do
        local found = pattern(_G[name])
        if found then patterns[#patterns + 1] = found end
    end
    return patterns
end
local function itemOf(text) return tonumber(type(text) == 'string' and text:match('item:(%d+)')) end

-- Events --------------------------------------------------------------------------------------------------------------

local handlers = {}

function handlers.PLAYER_ENTERING_WORLD()
    if not Instances.started then Instances.started = true; pcall(repair); recover() end
    local map, name, kind, difficulty = place()
    if map then enter(map, name, kind, difficulty)
    else leave(inside(), now()) end
end

function handlers.PLAYER_LEAVING_WORLD()
    if place() then pending = nil; return end
    local ok, mapID, x, y = pcall(function()
        local id = C_Map.GetBestMapForUnit('player')
        local position = id and C_Map.GetPlayerMapPosition(id, 'player')
        if position then return id, position:GetXY() end
    end)
    if ok and integer(mapID) and public(x) and public(y) and type(x) == 'number' and type(y) == 'number' then
        pending = { mapID = mapID, x = x, y = y, at = now() }
    else
        pending = nil
    end
end

function handlers.PLAYER_LOGOUT() leave(inside(), now()) end

function handlers.GROUP_ROSTER_UPDATE()
    local run = inside()
    if run then groupSize(run) end
end

function handlers.ENCOUNTER_END(id, name, _, _, success)
    local run = inside()
    if not run or not integer(id) or not public(success) then return end
    local at = now()
    run.lastAt = at
    if success ~= 1 then add(run, 'wipes', 1); return end
    -- A boss this run already killed: the same event again within a minute is the same kill; later, the boss is alive
    -- again because the instance was reset, so this is a new run.
    for _, boss in ipairs(run.bosses) do
        if boss.id == id then
            if not integer(boss.at) or at - boss.at < DUPLICATE then return end
            local realm, character = who()
            if not realm then return end
            local db = store()
            if type(run.back) == 'table' and integer(run.back.at) and run.back.at > boss.at then
                run = split(db, run, realm, character)
            else
                leave(run, at)
                run = newRun(db, realm, character, run.map, run.name, run.kind, run.difficulty, at)
            end
            groupSize(run)
            break
        end
    end
    local seed, listed = seedOf(run.map), false
    for _, row in ipairs(seed and seed.b or {}) do if row[1] == id then listed = true end end
    run.bosses[#run.bosses + 1] = { id = id, name = public(name) and type(name) == 'string' and name or nil, at = at,
        unknown = not listed or nil }
    local total = Instances.Total(run)
    if total.cleared then store().cleared[clearKey(run.map, total.wing)] = true end
end

-- Every kill inside, hidden identities too: the count of the run (Kills.lua names them).
function handlers.PARTY_KILL()
    local run = inside()
    if run then add(run, 'kills', 1); run.lastAt = now() end
end

-- "Hamhock dies, you gain 52 experience. (+13 group bonus)": the run keeps its group and rested bonus (the core reads
-- the message; the experience itself comes from the bar, PLAYER_XP_UPDATE).
function handlers.CHAT_MSG_COMBAT_XP_GAIN(text)
    local run = inside()
    local parsed = run and ns.Kills and ns.Kills.ParseExperience and ns.Kills.ParseExperience(text)
    if not parsed then return end
    if integer(parsed.group) and parsed.group > 0 then add(run, 'groupBonus', parsed.group) end
    if integer(parsed.rested) and parsed.rested > 0 then add(run, 'restedBonus', parsed.rested) end
end

function handlers.PLAYER_DEAD()
    local run = inside()
    if run then add(run, 'deaths', 1); run.lastAt = now() end
end

function handlers.PLAYER_MONEY()
    local run = inside()
    local balance = GetMoney and GetMoney()
    if not run or not integer(balance) then return end
    local last = snapshot.money
    snapshot.money = balance
    if not integer(last) then return end
    if balance > last then add(run, 'gained', balance - last) elseif balance < last then add(run, 'spent', last - balance) end
    run.lastAt = now()
end

function handlers.PLAYER_XP_UPDATE()
    local run = inside()
    local xp, xpMax, level = UnitXP and UnitXP('player'), UnitXPMax and UnitXPMax('player'), UnitLevel and UnitLevel('player')
    if not run or not (integer(xp) and integer(xpMax) and integer(level)) then return end
    local lastXP, lastMax, lastLevel = snapshot.xp, snapshot.xpMax, snapshot.level
    snapshot.xp, snapshot.xpMax, snapshot.level = xp, xpMax, level
    if not (integer(lastXP) and integer(lastMax) and integer(lastLevel)) then return end
    -- The bar rolled over (a level-up): the rest of the old bar plus the new XP. The client may reset the bar before it
    -- raises the level, so the rollover is told by the XP going down, not by the level.
    local gained = xp < lastXP and (lastMax - lastXP) + xp or xp - lastXP
    add(run, 'xp', gained)
    run.lastAt = now()
end

function handlers.CHAT_MSG_LOOT(text)
    local run = inside()
    if not run or not public(text) or type(text) ~= 'string' then return end
    for _, found in ipairs(lootPatterns()) do
        local item, quantity = text:match(found)
        if item then
            local itemID = itemOf(item)
            if itemID then
                if type(run.items) ~= 'table' then run.items = {} end
                add(run.items, itemID, tonumber(quantity) or 1)
                run.lastAt = now()
            end
            return
        end
    end
end

-- "Stormwind Stockade has been reset.": the next entry is a new run, even within 30 minutes.
function handlers.CHAT_MSG_SYSTEM(text)
    if not public(text) or type(text) ~= 'string' then return end
    local found = pattern(_G.INSTANCE_RESET_SUCCESS)
    local run = current()
    if found and run and not integer(run.enteredAt) and text:match(found) then run.reset = true end
end

function handlers.START_LOOT_ROLL()
    local run = inside()
    if run then add(run, 'offered', 1) end
end

function handlers.LOOT_ITEM_ROLL_WON(itemLink, quantity, kind, roll)
    local run = inside()
    local itemID = run and public(itemLink) and itemOf(itemLink)
    if not itemID then return end
    if type(run.wins) ~= 'table' then run.wins = {} end
    run.wins[#run.wins + 1] = { itemID = itemID, quantity = integer(quantity) and quantity or 1,
        kind = integer(kind) and kind or nil, roll = integer(roll) and roll or nil }
end

function Instances.Handle(event, ...)
    local handler = handlers[event]
    if handler then handler(...) end
end

-- Summary of an instance for the map pin: runs on this realm (all characters and this one), the last run, the fastest
-- full clear and the items looted there.
function Instances.Summary(map)
    local summary = { runs = 0, mine = 0, items = {} }
    local db, realm, character = store(), who()
    if not db then return summary end
    for _, run in ipairs(db.runs) do
        if type(run) == 'table' and run.map == map and (not realm or run.realm == realm) then
            summary.runs = summary.runs + 1
            if run.character == character then summary.mine = summary.mine + 1 end
            if not summary.last or (run.startAt or 0) > (summary.last.startAt or 0) then summary.last = run end
            if integer(run.inside) and Instances.Total(run).cleared
                and (not summary.fastest or run.inside < summary.fastest.inside) then summary.fastest = run end
            for itemID, quantity in pairs(type(run.items) == 'table' and run.items or {}) do
                summary.items[itemID] = (summary.items[itemID] or 0) + quantity
            end
        end
    end
    return summary
end

if CreateFrame then
    local frame = CreateFrame('Frame')
    for event in pairs(handlers) do pcall(frame.RegisterEvent, frame, event) end
    frame:SetScript('OnEvent', function(_, event, ...)
        local ok, problem = pcall(Instances.Handle, event, ...)
        if not ok and ns.DebugLog and ns.DebugLog.Add then pcall(ns.DebugLog.Add, 'instances', tostring(problem)) end
    end)
end
