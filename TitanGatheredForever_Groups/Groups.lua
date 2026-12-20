-- Part of the Groups module (TitanGatheredForever_Groups): it runs on the shared core namespace, so switching the module
-- off in the AddOns list switches the group features off and keeps the saved data.
local ns = TitanGatheredForever or select(2, ...)
-- The recorder: one group from being in a party or raid until it disbands or the character leaves; a party turned into
-- a raid is the same group. Every member gets a stint for each time in the group. Time counts only while the character
-- is logged in: a logout pauses the group, a login while still grouped resumes it (within RESUME_WINDOW, a /reload, the
-- pause is undone), and a group found disbanded at login ends at the logout time. Battlegrounds and arenas pause the
-- group and record nothing.
--   groups = { list = { group, ... }, current = { ['realm/character'] = index }, people = { ... } (People.lua) }
--   group = { id, realm, character, startAt, endAt, lastAt, active (seconds), activeFrom, pausedAt, maxSize, raid,
--             zones = { { mapID, at } }, visits = { { map, name, kind, at, leftAt } },
--             members = { ['Name-Realm'] = { class, level, levelEnd, guid, seconds, stints = { { from, to, paused, gap,
--                                                                                                 counted } } } },
--             kills, deaths, xp, gained, spent }   -- the open-world results, Task 3
-- A stint's counted is the time already added to the member and the person (at a pause); gap is the paused time inside
-- a stint that a reload reopened.
local Groups = { RESUME_WINDOW = 300, MAX = 1000, CONTINUE = 1800, SETTLE = 10 }
ns.Groups = Groups

local function public(value) return ns.IsPublic == nil or ns.IsPublic(value) end
local function integer(value)
    return public(value) and type(value) == 'number' and value >= 0 and value < math.huge and value == math.floor(value)
end
local function call(fn, ...)
    if type(fn) ~= 'function' then return end
    local ok, a, b, c, d, e, f, g, h = pcall(fn, ...)
    if ok then return a, b, c, d, e, f, g, h end
end
local function now() return time and time() or 0 end
local function people(name, ...)
    local People = ns.People
    if People and People[name] then pcall(People[name], ...) end
end

-- With Debug mode on, what each sync saw (the debug log writes nothing otherwise).
local handling
local function trace(text)
    if ns.DebugLog and ns.DebugLog.Add then pcall(ns.DebugLog.Add, 'groups', tostring(handling or 'sync') .. ': ' .. text) end
end

local function realmName()
    -- WoW Forever answers '' (the Instances module stores the same, so the runs still match): an empty realm is still
    -- the character's realm.
    local realm = call(GetRealmName)
    if public(realm) and type(realm) == 'string' then return realm end
end

local function store()
    if not ns.db then return end
    local db = ns.db.groups
    if type(db) ~= 'table' then db = {}; ns.db.groups = db end
    for _, key in ipairs({ 'list', 'current', 'people' }) do
        if type(db[key]) ~= 'table' then db[key] = {} end
    end
    return db
end

local function who()
    local realm, character = realmName(), ns.characterID
    if realm and public(character) and type(character) == 'string' then return realm, character end
end

function Groups.Current()
    local db, realm, character = store(), who()
    if not (db and realm) then return end
    local index = db.current[realm .. '/' .. character]
    local group = index and db.list[index]
    if type(group) == 'table' and not group.endAt then return group, db end
end

-- 'Name-Realm' for every member: the member's realm, or the character's for a player of the same realm; the name alone
-- when the client names no realm for the character (WoW Forever). Nil for a name the client hides or has not loaded yet.
function Groups.MemberKey(name, realm)
    if not public(name) or type(name) ~= 'string' or name == '' or name == 'Unknown' or name == _G.UNKNOWNOBJECT then return end
    if not public(realm) or type(realm) ~= 'string' or realm == '' then realm = realmName() end
    if not realm then return end
    if realm == '' then return name end
    return name .. '-' .. realm
end

-- Where the character is: 'none' outside, 'party', 'raid', 'pvp', 'arena' inside; nil when the client cannot say.
local function place()
    local inside, kind = call(IsInInstance)
    if not public(inside) or not public(kind) or inside == nil then return end
    if inside == false then return 'none' end
    return type(kind) == 'string' and kind or nil
end
Groups.Place = place

-- The other members by key: class, level, GUID; then raid, and the units whose name is not loaded yet (they keep their
-- stints). Nil when the character is not in a group of its own (a battleground raid is not one).
local function roster()
    local home = _G.LE_PARTY_CATEGORY_HOME
    if not call(IsInGroup, home) then return end
    local own = call(UnitGUID, 'player')
    local list, raid, unnamed = {}, call(IsInRaid, home) == true, 0
    for index = 1, raid and 40 or 4 do
        local unit = (raid and 'raid' or 'party') .. index
        if call(UnitExists, unit) then
            local guid = call(UnitGUID, unit)
            if not (public(guid) and guid ~= nil and guid == own) then
                local name, realm = call(UnitName, unit)
                local key = Groups.MemberKey(name, realm)
                if key then
                    local _, class = call(UnitClass, unit)
                    local level = call(UnitLevel, unit)
                    list[key] = { class = public(class) and type(class) == 'string' and class or nil,
                        level = integer(level) and level > 0 and level or nil,
                        guid = public(guid) and type(guid) == 'string' and guid or nil }
                else
                    unnamed = unnamed + 1
                end
            end
        end
    end
    return list, raid, unnamed
end

local function addTime(member, key, stint, to)
    local seconds = math.max(0, (to - stint.from) - (stint.gap or 0) - (stint.counted or 0))
    stint.counted = (stint.counted or 0) + seconds
    member.seconds = (member.seconds or 0) + seconds
    if seconds > 0 then people('AddTime', key, seconds) end
end

local function openStint(member)
    local last = member.stints[#member.stints]
    if last and not last.to then return last end
end

local function addZone(group, at)
    if place() ~= 'none' then return end
    local mapID = C_Map and call(C_Map.GetBestMapForUnit, 'player')
    if not integer(mapID) or mapID == 0 then return end
    local last = group.zones[#group.zones]
    if last and last.mapID == mapID then return end
    group.zones[#group.zones + 1] = { mapID = mapID, at = at }
end

local function trim(db)
    local excess = #db.list - Groups.MAX
    if excess <= 0 then return end
    local kept, dropped = {}, 0
    for _, group in ipairs(db.list) do
        if dropped < excess and group.endAt then dropped = dropped + 1 else kept[#kept + 1] = group end
    end
    db.list = kept
    for key, index in pairs(db.current) do db.current[key] = nil end
    for index, group in ipairs(kept) do
        if not group.endAt then db.current[group.realm .. '/' .. group.character] = index end
    end
end

local snapshot = {}
local function measure()
    snapshot.money = call(GetMoney)
    snapshot.xp, snapshot.xpMax = call(UnitXP, 'player'), call(UnitXPMax, 'player')
end

local function open(db, realm, character, at)
    local group = { id = tostring(at) .. ':' .. character, realm = realm, character = character, startAt = at, lastAt = at,
        active = 0, activeFrom = at, maxSize = 1, members = {}, zones = {}, visits = {} }
    db.list[#db.list + 1] = group
    db.current[realm .. '/' .. character] = #db.list
    trim(db)
    addZone(group, at)
    measure()
    return group
end

-- The members in the group right now (an open stint).
local function present(group)
    local list = {}
    for key, member in pairs(group.members) do
        local last = member.stints[#member.stints]
        if last and not last.to then list[#list + 1] = key end
    end
    table.sort(list)
    return list
end

local function together(group, field)
    for _, key in ipairs(present(group)) do people('Together', key, field) end
end

local function add(group, field, amount)
    if integer(amount) and amount > 0 then group[field] = (integer(group[field]) and group[field] or 0) + amount end
end

-- The visit under way: inside an instance, the last visit without leftAt.
local function openVisit(group)
    local last = group.visits[#group.visits]
    if last and not last.leftAt then return last end
end

-- A member present during a visit gets the run once, also when joining inside.
local function countRun(visit, key)
    if type(visit.members) ~= 'table' then visit.members = {} end
    if visit.members[key] then return end
    visit.members[key] = true
    people('Together', key, 'runs')
end

local function newVisit(group, map, name, kind, at)
    local current = { map = map, name = public(name) and type(name) == 'string' and name or nil, kind = kind, at = at }
    group.visits[#group.visits + 1] = current
    for _, key in ipairs(present(group)) do countRun(current, key) end
    return current
end

-- Inside a dungeon or raid: a new visit unless it is the last one again within CONTINUE (a corpse run, a quest outside)
-- and the instance was not reset since. A boss killed again starts one too (ENCOUNTER_END), as a run does in Instances.
local function visit(group, at)
    local where = place()
    if where == 'party' or where == 'raid' then
        local name, _, _, _, _, _, _, map = call(GetInstanceInfo)
        if not integer(map) or map == 0 then return end
        local last = group.visits[#group.visits]
        local current
        if last and last.map == map and not last.reset and (not last.leftAt or at - last.leftAt <= Groups.CONTINUE) then
            last.leftAt, current = nil, last
            for _, key in ipairs(present(group)) do countRun(current, key) end
        else
            newVisit(group, map, name, where, at)
        end
    elseif where == 'none' then
        local last = openVisit(group)
        if last then last.leftAt = at end
    end
end

-- The Instances run of a visit, from the saved runs (the Instances module need not be loaded): the same realm,
-- character and map, started within two minutes of entering.
function Groups.RunOf(entry, group)
    local runs = ns.db and type(ns.db.instances) == 'table' and type(ns.db.instances.runs) == 'table' and ns.db.instances.runs
    if not (runs and type(entry) == 'table' and type(group) == 'table') then return end
    for _, run in ipairs(runs) do
        if type(run) == 'table' and run.realm == group.realm and run.character == group.character and run.map == entry.map
            and integer(run.startAt) and math.abs(run.startAt - entry.at) <= 120 then return run end
    end
end

-- Pause: every open stint ends here (paused) and its time is added; the group stops counting active time.
local function pause(group, at)
    if group.pausedAt then return end
    for key, member in pairs(group.members) do
        local stint = openStint(member)
        if stint then stint.to, stint.paused = at, true; addTime(member, key, stint, at) end
    end
    if group.activeFrom then group.active = (group.active or 0) + math.max(0, at - group.activeFrom) end
    group.activeFrom, group.pausedAt = nil, at
end
Groups.Pause = pause

-- Back within RESUME_WINDOW (a /reload): the paused stints reopen, the paused time is left out. Later: the paused
-- stints stay closed and the members still there start new ones (in Sync).
local function resume(group, at)
    local pausedAt = group.pausedAt
    if not pausedAt then return end
    if at - pausedAt <= Groups.RESUME_WINDOW then
        for _, member in pairs(group.members) do
            local last = member.stints[#member.stints]
            if last and last.paused and last.to == pausedAt then
                last.to, last.paused, last.gap = nil, nil, (last.gap or 0) + math.max(0, at - pausedAt)
            end
        end
    end
    group.pausedAt, group.activeFrom = nil, at
end

local function close(db, group, at)
    for key, member in pairs(group.members) do
        local stint = openStint(member)
        if stint then stint.to = at; addTime(member, key, stint, at) end
    end
    if group.activeFrom then group.active = (group.active or 0) + math.max(0, at - group.activeFrom) end
    group.activeFrom, group.pausedAt, group.endAt, group.lastAt = nil, nil, at, at
    for key, index in pairs(db.current) do if db.list[index] == group then db.current[key] = nil end end
    trim(db)
end

-- Brings the record in line with the roster. settled = false (a login or reload) does not close a paused group yet:
-- the roster may still be loading, so the close is checked again after SETTLE seconds.
function Groups.Sync(at, settled)
    at = at or now()
    local realm, character = who()
    local db = store()
    if not (realm and db) then trace('no realm, character or saved data'); return end
    local where = place()
    if not where then trace('the client cannot say where you are'); return end
    local group = Groups.Current()
    if where == 'pvp' or where == 'arena' then
        if group then pause(group, at) end
        trace(where .. (group and ', group paused' or ', nothing to record'))
        return
    end
    local members, raid, unnamed = roster()
    if not members then
        if not group then trace(where .. ', not in a group'); return end
        if group.pausedAt and settled == false then
            trace(where .. ', not in a group yet, close checked again shortly')
            if C_Timer and C_Timer.After then
                C_Timer.After(Groups.SETTLE, function() pcall(Groups.Sync, now(), true) end)
            else
                close(db, group, group.pausedAt)
            end
            return
        end
        close(db, group, group.pausedAt or at)
        trace(where .. ', not in a group, group closed')
        return
    end
    local action = 'group continued'
    if not group then group = open(db, realm, character, at); visit(group, at); action = 'group opened' end
    if group.pausedAt then resume(group, at); action = 'group resumed' end
    local count = 1 + (unnamed or 0)
    for key, info in pairs(members) do
        count = count + 1
        local member = group.members[key]
        if not member then member = { stints = {}, seconds = 0 }; group.members[key] = member end
        member.class = info.class or member.class
        member.guid = info.guid or member.guid
        if info.level then member.level = member.level or info.level; member.levelEnd = info.level end
        if not openStint(member) then
            member.stints[#member.stints + 1] = { from = at }
            people('Joined', key, group.id)
        end
        local inside = openVisit(group)
        if inside and (where == 'party' or where == 'raid') then countRun(inside, key) end
        people('Seen', key, info, at)
    end
    -- a name not loaded yet may be any member: nobody leaves until every unit has its name
    if (unnamed or 0) == 0 then
        for key, member in pairs(group.members) do
            local stint = openStint(member)
            if stint and not members[key] then stint.to = at; addTime(member, key, stint, at) end
        end
    end
    group.maxSize = math.max(group.maxSize or 1, count)
    group.raid = group.raid or raid
    group.lastAt = at
    local named = 0
    for _ in pairs(members) do named = named + 1 end
    trace(where .. ', ' .. (raid and 'raid' or 'party') .. ', ' .. named .. ' named, ' .. (unnamed or 0) .. ' not loaded, ' .. action)
end

-- Events --------------------------------------------------------------------------------------------------------------

local handlers = {}
Groups.handlers = handlers

function handlers.GROUP_ROSTER_UPDATE() Groups.Sync(now()) end

-- Fired for a battleground group too: the roster decides whether the character's own group is gone.
function handlers.GROUP_LEFT() Groups.Sync(now()) end

-- The last moment the character was surely in the group: a crash or a lost connection sends no logout, so the first
-- login of a session pauses a group left running at this time and the offline hours are not counted.
function Groups.Beat()
    local group = Groups.Current()
    if group and not group.pausedAt then group.lastAt = now() end
end

function handlers.PLAYER_ENTERING_WORLD(isInitialLogin)
    local group = Groups.Current()
    if isInitialLogin == true and group and not group.pausedAt then pause(group, group.lastAt or group.startAt or now()) end
    Groups.Sync(now(), false)
    local group = Groups.Current()
    if group and not group.pausedAt then addZone(group, now()); visit(group, now()) end
    measure()
end

function handlers.PLAYER_LOGOUT()
    local group = Groups.Current()
    if group then pause(group, now()) end
end

function handlers.ZONE_CHANGED_NEW_AREA()
    local group = Groups.Current()
    if group and not group.pausedAt then addZone(group, now()) end
end

-- The results of the group: counted only in the open world; inside an instance the Instances module has them.
local function openWorldGroup()
    local group = Groups.Current()
    if group and not group.pausedAt and place() == 'none' then return group end
end

function handlers.PARTY_KILL()
    local group = openWorldGroup()
    if group then add(group, 'kills', 1); group.lastAt = now() end
end

function handlers.PLAYER_DEAD()
    local group = Groups.Current()
    local where = place()
    if not group or group.pausedAt or not where or where == 'pvp' or where == 'arena' then return end
    if where == 'none' then add(group, 'deaths', 1) end
    together(group, 'deaths')
end

function handlers.PLAYER_MONEY()
    local balance, last = call(GetMoney), snapshot.money
    snapshot.money = balance
    local group = openWorldGroup()
    if not (group and integer(balance) and integer(last)) then return end
    if balance > last then add(group, 'gained', balance - last) elseif balance < last then add(group, 'spent', last - balance) end
end

-- The bar rolled over (a level-up): the rest of the old bar plus the new experience (as in Instances.lua).
function handlers.PLAYER_XP_UPDATE()
    local xp, xpMax = call(UnitXP, 'player'), call(UnitXPMax, 'player')
    local lastXP, lastMax = snapshot.xp, snapshot.xpMax
    snapshot.xp, snapshot.xpMax = xp, xpMax
    local group = openWorldGroup()
    if not (group and integer(xp) and integer(lastXP) and integer(lastMax)) then return end
    add(group, 'xp', xp < lastXP and (lastMax - lastXP) + xp or xp - lastXP)
end

local function resetPattern()
    local text = _G.INSTANCE_RESET_SUCCESS
    if type(text) ~= 'string' then return end
    text = text:gsub('%%s', '\1'):gsub('([%%%(%)%.%+%-%*%?%[%]%^%$])', '%%%1'):gsub('\1', '.+')
    return '^' .. text .. '$'
end

-- "The Hall of Thanes has been reset.": the next entry is a new visit, even within CONTINUE.
function handlers.CHAT_MSG_SYSTEM(text)
    if not public(text) or type(text) ~= 'string' then return end
    local group = Groups.Current()
    local last = group and group.visits[#group.visits]
    if not (last and last.leftAt) then return end
    local found = resetPattern()
    if found and text:match(found) then last.reset = true end
end

-- A boss of a dungeon or raid: a kill (success 1) or a wipe, for the members present. The same kill reported again
-- within a minute counts once; a boss this visit already killed means a new copy of the instance, so a new visit.
function handlers.ENCOUNTER_END(id, _, _, _, success)
    local group = Groups.Current()
    local where = place()
    if not group or group.pausedAt or not (where == 'party' or where == 'raid') or not integer(id) or not public(success) then return end
    local at = now()
    if success == 1 then
        local last = group.lastBoss
        if type(last) == 'table' and last.id == id and at - (last.at or 0) < 60 then return end
        group.lastBoss = { id = id, at = at }
        local current = openVisit(group)
        if current then
            if type(current.bosses) ~= 'table' then current.bosses = {} end
            if current.bosses[id] then
                current.leftAt = at
                current = newVisit(group, current.map, current.name, current.kind, at)
                current.bosses = {}
            end
            current.bosses[id] = true
        end
        together(group, 'bosses')
    else
        together(group, 'wipes')
    end
end

function Groups.Handle(event, ...)
    local handler = handlers[event]
    if not handler then return end
    handling = event
    local ok, problem = pcall(handler, ...)
    handling = nil
    if not ok then error(problem, 0) end
end

if CreateFrame then
    local frame = CreateFrame('Frame')
    Groups.frame = frame
    for event in pairs(handlers) do pcall(frame.RegisterEvent, frame, event) end
    if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(60, function() pcall(Groups.Beat) end) end
    frame:SetScript('OnEvent', function(_, event, ...)
        local ok, problem = pcall(Groups.Handle, event, ...)
        if not ok and ns.DebugLog and ns.DebugLog.Add then pcall(ns.DebugLog.Add, 'groups', tostring(problem)) end
    end)
end
