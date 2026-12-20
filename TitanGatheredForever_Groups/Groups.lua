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

local function realmName()
    local realm = call(GetRealmName)
    if public(realm) and type(realm) == 'string' and realm ~= '' then return realm end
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

-- 'Name-Realm' for every member: the member's realm, or the character's for a player of the same realm. Nil for a name
-- the client hides or has not loaded yet.
function Groups.MemberKey(name, realm)
    if not public(name) or type(name) ~= 'string' or name == '' or name == 'Unknown' or name == _G.UNKNOWNOBJECT then return end
    if not public(realm) or type(realm) ~= 'string' or realm == '' then realm = realmName() end
    if not realm then return end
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

-- The other members by key: class, level, GUID. Nil when the character is not in a group.
local function roster()
    if not call(IsInGroup) then return end
    local own = call(UnitGUID, 'player')
    local list, raid = {}, call(IsInRaid) == true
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
                end
            end
        end
    end
    return list, raid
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

local function open(db, realm, character, at)
    local group = { id = tostring(at) .. ':' .. character, realm = realm, character = character, startAt = at, lastAt = at,
        active = 0, activeFrom = at, maxSize = 1, members = {}, zones = {}, visits = {} }
    db.list[#db.list + 1] = group
    db.current[realm .. '/' .. character] = #db.list
    addZone(group, at)
    return group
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
    if not (realm and db) then return end
    local where = place()
    if not where then return end
    local group = Groups.Current()
    if where == 'pvp' or where == 'arena' then
        if group then pause(group, at) end
        return
    end
    local members, raid = roster()
    if not members then
        if not group then return end
        if group.pausedAt and settled == false then
            if C_Timer and C_Timer.After then
                C_Timer.After(Groups.SETTLE, function() pcall(Groups.Sync, now(), true) end)
            else
                close(db, group, group.pausedAt)
            end
            return
        end
        close(db, group, group.pausedAt or at)
        return
    end
    if not group then group = open(db, realm, character, at) end
    if group.pausedAt then resume(group, at) end
    local count = 1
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
        people('Seen', key, info, at)
    end
    for key, member in pairs(group.members) do
        local stint = openStint(member)
        if stint and not members[key] then stint.to = at; addTime(member, key, stint, at) end
    end
    group.maxSize = math.max(group.maxSize or 1, count)
    group.raid = group.raid or raid
    group.lastAt = at
end

-- Events --------------------------------------------------------------------------------------------------------------

local handlers = {}
Groups.handlers = handlers

function handlers.GROUP_ROSTER_UPDATE() Groups.Sync(now()) end

function handlers.GROUP_LEFT()
    local group, db = Groups.Current()
    if group then close(db, group, group.pausedAt or now()) end
end

function handlers.PLAYER_ENTERING_WORLD()
    Groups.Sync(now(), false)
    local group = Groups.Current()
    if group and not group.pausedAt then addZone(group, now()) end
end

function handlers.PLAYER_LOGOUT()
    local group = Groups.Current()
    if group then pause(group, now()) end
end

function handlers.ZONE_CHANGED_NEW_AREA()
    local group = Groups.Current()
    if group and not group.pausedAt then addZone(group, now()) end
end

function Groups.Handle(event, ...)
    local handler = handlers[event]
    if handler then handler(...) end
end

if CreateFrame then
    local frame = CreateFrame('Frame')
    Groups.frame = frame
    for event in pairs(handlers) do pcall(frame.RegisterEvent, frame, event) end
    frame:SetScript('OnEvent', function(_, event, ...)
        local ok, problem = pcall(Groups.Handle, event, ...)
        if not ok and ns.DebugLog and ns.DebugLog.Add then pcall(ns.DebugLog.Add, 'groups', tostring(problem)) end
    end)
end
