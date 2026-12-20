-- The Groups module: the group recorder (Groups.lua) and the people list (People.lua).
local tests, failed = {}, 0
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected, what)
    assert(actual == expected, (what and (what .. ': ') or '') .. 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual))
end

local wall, state, mapID, hidden, timers

local function member(name, realm, class, level) return { name = name, realm = realm, class = class, level = level, guid = 'Player-' .. name } end
local function party(...)
    state.inGroup, state.raid, state.units = true, false, {}
    for index, m in ipairs({ ... }) do state.units['party' .. index] = m end
end
local function raid(...)
    state.inGroup, state.raid, state.units = true, true, { raid1 = member('Me', nil, 'PRIEST', 20) }
    state.units.raid1.guid = 'Player-Me'
    for index, m in ipairs({ ... }) do state.units['raid' .. (index + 1)] = m end
end
local function alone() state.inGroup, state.raid, state.units = false, false, {} end

local calls
local function newNs(withPeople)
    wall, mapID, hidden, timers = 1000000, 1436, {}, {}
    state = { kind = 'none', inside = false }
    alone()
    _G.time = function() return wall end
    _G.date = os.date
    _G.GetRealmName = function() return 'Forever' end
    _G.IsInGroup = function() return state.inGroup end
    _G.IsInRaid = function() return state.raid end
    _G.GetNumGroupMembers = function() local n = 0; for _ in pairs(state.units) do n = n + 1 end; return state.inGroup and (state.raid and n or n + 1) or 0 end
    _G.UnitExists = function(unit) return unit == 'player' or state.units[unit] ~= nil end
    _G.UnitName = function(unit)
        if unit == 'player' then return 'Me' end
        local u = state.units[unit]
        if u then return hidden[u.name] and 'SECRET' or u.name, u.realm end
    end
    _G.UnitClass = function(unit) local u = state.units[unit]; if u then return u.class, u.class end end
    _G.UnitLevel = function(unit) local u = state.units[unit]; return u and u.level or 20 end
    _G.UnitGUID = function(unit) if unit == 'player' then return 'Player-Me' end local u = state.units[unit]; return u and u.guid end
    _G.IsInInstance = function() return state.inside, state.kind end
    _G.GetInstanceInfo = function() return state.instanceName, state.kind, 1, nil, 5, 0, false, state.instanceMap end
    _G.C_Map = { GetBestMapForUnit = function() return mapID end }
    _G.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    _G.INSTANCE_RESET_SUCCESS = '%s has been reset.'
    _G.GetMoney = function() return state.money or 0 end
    _G.UnitXP = function() return state.xp or 0 end
    _G.UnitXPMax = function() return state.xpMax or 1000 end
    _G.CreateFrame = function() return { RegisterEvent = function() end, SetScript = function() end } end
    local ns = { characterID = 'Player-Me', db = {}, IsPublic = function(value) return value ~= 'SECRET' end }
    _G.TitanGatheredForever = ns
    calls = { seen = {}, joined = {}, time = {}, together = {} }
    if withPeople then
        assert(loadfile('TitanGatheredForever_Groups/People.lua'))('TitanGatheredForever_Groups', ns)
    else
        ns.People = {
            Seen = function(key, info, at) calls.seen[#calls.seen + 1] = { key, info, at } end,
            Joined = function(key, groupID) calls.joined[#calls.joined + 1] = { key, groupID } end,
            AddTime = function(key, seconds) calls.time[key] = (calls.time[key] or 0) + seconds end,
            Together = function(key, field) calls.together[key .. ':' .. field] = (calls.together[key .. ':' .. field] or 0) + 1 end,
        }
    end
    assert(loadfile('TitanGatheredForever_Groups/Groups.lua'))('TitanGatheredForever_Groups', ns)
    return ns
end
local function fire(ns, event, ...) ns.Groups.Handle(event, ...) end
local function groups(ns) return ns.db.groups.list end
local function runTimers() local list = timers; timers = {}; for _, fn in ipairs(list) do fn() end end

local STEF, SOLIS, CHERNIQ = member('Stef', 'Sidors', 'WARRIOR', 24), member('Solis', 'Starfall', 'DRUID', 16), member('Cherniq', 'Fokusnik', 'WARLOCK', 14)

-- Task 2: lifecycle and stints ----------------------------------------------------------------------------------------

test('joining a party opens a group with a stint per member', function()
    local ns = newNs()
    party(STEF, SOLIS)
    fire(ns, 'GROUP_ROSTER_UPDATE')
    local group = ns.Groups.Current()
    eq(#groups(ns), 1); eq(group.startAt, wall); eq(group.realm, 'Forever'); eq(group.character, 'Player-Me')
    eq(group.maxSize, 3); eq(group.raid, false)
    local stef = group.members['Stef-Sidors']
    eq(stef.class, 'WARRIOR'); eq(stef.level, 24); eq(stef.guid, 'Player-Stef'); eq(#stef.stints, 1); eq(stef.stints[1].from, wall)
    eq(group.members['Me-Forever'], nil, 'the character is not a member')
    eq(#calls.joined, 2); eq(calls.joined[1][2], group.id)
end)

test('a member who leaves closes the stint and adds the seconds', function()
    local ns = newNs()
    party(STEF, SOLIS); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 600
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    local solis = ns.Groups.Current().members['Solis-Starfall']
    eq(solis.stints[1].to, wall); eq(solis.seconds, 600); eq(calls.time['Solis-Starfall'], 600)
    eq(ns.Groups.Current().members['Stef-Sidors'].stints[1].to, nil)
end)

test('a member who returns gets a second stint and is counted once', function()
    local ns = newNs()
    party(STEF, SOLIS); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 300; party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 100; party(STEF, SOLIS); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 200; alone(); fire(ns, 'GROUP_ROSTER_UPDATE')
    local solis = groups(ns)[1].members['Solis-Starfall']
    eq(#solis.stints, 2); eq(solis.seconds, 500); eq(calls.time['Solis-Starfall'], 500)
    local joins = 0
    for _, call in ipairs(calls.joined) do if call[1] == 'Solis-Starfall' then joins = joins + 1; eq(call[2], groups(ns)[1].id) end end
    eq(joins, 2, 'People.Joined counts the group once by its id')
end)

test('the group ends when it disbands or the character leaves', function()
    local ns = newNs()
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 900; alone(); fire(ns, 'GROUP_ROSTER_UPDATE')
    eq(groups(ns)[1].endAt, wall); eq(groups(ns)[1].active, 900); eq(ns.Groups.Current(), nil)
    eq(groups(ns)[1].members['Stef-Sidors'].seconds, 900)
    party(SOLIS); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 60
    alone(); fire(ns, 'GROUP_LEFT')
    eq(#groups(ns), 2); eq(groups(ns)[2].endAt, wall); eq(ns.Groups.Current(), nil)
end)

test('party to raid is the same group', function()
    local ns = newNs()
    party(STEF, SOLIS); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 60
    raid(STEF, SOLIS, CHERNIQ, member('Fifth', nil, 'MAGE', 20), member('Sixth', nil, 'ROGUE', 20))
    fire(ns, 'GROUP_ROSTER_UPDATE')
    eq(#groups(ns), 1)
    local group = ns.Groups.Current()
    eq(group.raid, true); eq(group.maxSize, 6); eq(#group.members['Stef-Sidors'].stints, 1)
    eq(group.members['Fifth-Forever'].class, 'MAGE', 'a same-realm member carries the realm too')
    eq(group.members['Me-Forever'], nil)
end)

test('a reload while grouped continues the group and the stints', function()
    local ns = newNs()
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 600; fire(ns, 'PLAYER_LOGOUT')
    wall = wall + 20; fire(ns, 'PLAYER_ENTERING_WORLD', false, true)
    wall = wall + 400; alone(); fire(ns, 'GROUP_ROSTER_UPDATE')
    local group = groups(ns)[1]
    local stef = group.members['Stef-Sidors']
    eq(#groups(ns), 1); eq(#stef.stints, 1); eq(stef.seconds, 1000); eq(calls.time['Stef-Sidors'], 1000)
    eq(group.active, 1000)
end)

test('a logout pauses time and a later login resumes it', function()
    local ns = newNs()
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 600; fire(ns, 'PLAYER_LOGOUT')
    wall = wall + 8 * 3600; fire(ns, 'PLAYER_ENTERING_WORLD', true, false)
    wall = wall + 300; alone(); fire(ns, 'GROUP_ROSTER_UPDATE')
    local group = groups(ns)[1]
    local stef = group.members['Stef-Sidors']
    eq(#stef.stints, 2); eq(stef.stints[1].paused, true); eq(stef.seconds, 900); eq(group.active, 900)
    eq(group.endAt, wall)
end)

test('a group found disbanded at login ends at the logout time', function()
    local ns = newNs()
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 600; fire(ns, 'PLAYER_LOGOUT')
    local logout = wall
    wall = wall + 3600; alone(); fire(ns, 'PLAYER_ENTERING_WORLD', true, false)
    eq(groups(ns)[1].endAt, nil, 'the roster may not be loaded yet: the close waits')
    runTimers()
    eq(groups(ns)[1].endAt, logout); eq(groups(ns)[1].active, 600); eq(groups(ns)[1].members['Stef-Sidors'].seconds, 600)
end)

test('a battleground raid is not recorded and the home party continues', function()
    local ns = newNs()
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 300
    state.inside, state.kind = true, 'pvp'
    raid(member('Random', 'Elsewhere', 'PALADIN', 30)); fire(ns, 'PLAYER_ENTERING_WORLD', false, false); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 1200
    state.inside, state.kind = false, 'none'
    party(STEF); fire(ns, 'PLAYER_ENTERING_WORLD', false, false)
    wall = wall + 100; alone(); fire(ns, 'GROUP_ROSTER_UPDATE')
    eq(#groups(ns), 1)
    local group = groups(ns)[1]
    eq(group.members['Random-Elsewhere'], nil); eq(group.active, 400); eq(group.members['Stef-Sidors'].seconds, 400)
end)

test('unnamed members are skipped until named', function()
    local ns = newNs()
    party(member('Unknown', nil, 'MAGE', 1), STEF)
    hidden.Stef = true
    fire(ns, 'GROUP_ROSTER_UPDATE')
    local group = ns.Groups.Current()
    eq(next(group.members), nil)
    hidden.Stef = nil
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    eq(group.members['Stef-Sidors'].class, 'WARRIOR')
    eq(ns.Groups.MemberKey('Unknown', nil), nil); eq(ns.Groups.MemberKey('', 'X'), nil); eq(ns.Groups.MemberKey('Ann', ''), 'Ann-Forever')
end)

test('zones are kept in order without repeats', function()
    local ns = newNs()
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    fire(ns, 'ZONE_CHANGED_NEW_AREA')
    mapID = 1426; wall = wall + 10; fire(ns, 'ZONE_CHANGED_NEW_AREA')
    mapID = 1436; wall = wall + 10; fire(ns, 'ZONE_CHANGED_NEW_AREA')
    local zones = ns.Groups.Current().zones
    eq(#zones, 3); eq(zones[1].mapID, 1436); eq(zones[2].mapID, 1426); eq(zones[3].mapID, 1436)
end)

-- Task 3: results, visits and together counters ---------------------------------------------------------------------

local function enter(ns, map, name)
    state.inside, state.kind, state.instanceMap, state.instanceName = true, 'party', map, name
    fire(ns, 'PLAYER_ENTERING_WORLD', false, false)
end
local function leave(ns)
    state.inside, state.kind, state.instanceMap, state.instanceName = false, 'none', nil, nil
    fire(ns, 'PLAYER_ENTERING_WORLD', false, false)
end

test('open-world kills, deaths, experience and money count, inside an instance they do not', function()
    local ns = newNs()
    state.money, state.xp, state.xpMax = 1000, 100, 1000
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    fire(ns, 'PARTY_KILL'); fire(ns, 'PARTY_KILL'); fire(ns, 'PLAYER_DEAD')
    state.money = 1500; fire(ns, 'PLAYER_MONEY')
    state.money = 1400; fire(ns, 'PLAYER_MONEY')
    state.xp = 900; fire(ns, 'PLAYER_XP_UPDATE')
    state.xp, state.xpMax = 50, 1200; fire(ns, 'PLAYER_XP_UPDATE')   -- a level-up: 100 to the end of the bar, then 50
    local group = ns.Groups.Current()
    eq(group.kills, 2); eq(group.deaths, 1); eq(group.gained, 500); eq(group.spent, 100); eq(group.xp, 950)
    enter(ns, 34, 'Stormwind Stockade')
    fire(ns, 'PARTY_KILL'); fire(ns, 'PLAYER_DEAD'); state.money = 3000; fire(ns, 'PLAYER_MONEY'); state.xp = 500; fire(ns, 'PLAYER_XP_UPDATE')
    eq(group.kills, 2); eq(group.deaths, 1); eq(group.gained, 500); eq(group.xp, 950)
    leave(ns)
    state.money = 3100; fire(ns, 'PLAYER_MONEY')
    eq(group.gained, 600, 'money changed inside is not counted after leaving either')
end)

test('an instance visit counts a run for every member present and links to the Instances run', function()
    local ns = newNs()
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 60
    enter(ns, 34, 'Stormwind Stockade')
    local group = ns.Groups.Current()
    eq(#group.visits, 1); eq(group.visits[1].map, 34); eq(group.visits[1].name, 'Stormwind Stockade'); eq(group.visits[1].at, wall)
    eq(calls.together['Stef-Sidors:runs'], 1)
    party(STEF, SOLIS); fire(ns, 'GROUP_ROSTER_UPDATE')
    eq(calls.together['Solis-Starfall:runs'], 1, 'a member who joins inside gets the run once')
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE'); party(STEF, SOLIS); fire(ns, 'GROUP_ROSTER_UPDATE')
    eq(calls.together['Solis-Starfall:runs'], 1)
    wall = wall + 600; leave(ns)
    eq(group.visits[1].leftAt, wall)
    wall = wall + 300; enter(ns, 34, 'Stormwind Stockade')
    eq(#group.visits, 1, 'back within 30 minutes is the same visit'); eq(calls.together['Stef-Sidors:runs'], 1)
    wall = wall + 600; leave(ns); wall = wall + 1801; enter(ns, 34, 'Stormwind Stockade')
    eq(#group.visits, 2); eq(calls.together['Stef-Sidors:runs'], 2)
    ns.db.instances = { runs = { { realm = 'Forever', character = 'Player-Me', map = 34, startAt = group.visits[1].at + 30 },
                                  { realm = 'Forever', character = 'Player-Other', map = 34, startAt = group.visits[1].at } } }
    eq(ns.Groups.RunOf(group.visits[1], group), ns.db.instances.runs[1])
    eq(ns.Groups.RunOf(group.visits[2], group), nil)
end)

test('boss kills and wipes count for the members present', function()
    local ns = newNs()
    party(STEF, SOLIS); fire(ns, 'GROUP_ROSTER_UPDATE')
    enter(ns, 34, 'Stormwind Stockade')
    fire(ns, 'ENCOUNTER_END', 1, 'Targorr', 1, 5, 0)
    fire(ns, 'ENCOUNTER_END', 1, 'Targorr', 1, 5, 1)
    fire(ns, 'ENCOUNTER_END', 1, 'Targorr', 1, 5, 1)                -- the same kill reported twice
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 120
    fire(ns, 'ENCOUNTER_END', 2, 'Kam', 1, 5, 1)
    eq(calls.together['Stef-Sidors:wipes'], 1); eq(calls.together['Stef-Sidors:bosses'], 2)
    eq(calls.together['Solis-Starfall:wipes'], 1); eq(calls.together['Solis-Starfall:bosses'], 1)
    leave(ns)
    fire(ns, 'ENCOUNTER_END', 3, 'World', 1, 5, 1)
    eq(calls.together['Stef-Sidors:bosses'], 2, 'not counted outside an instance')
end)

test('a death counts for the members present', function()
    local ns = newNs()
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    fire(ns, 'PLAYER_DEAD')
    enter(ns, 34, 'Stormwind Stockade'); fire(ns, 'PLAYER_DEAD')
    eq(calls.together['Stef-Sidors:deaths'], 2)
end)

test('the group list keeps the newest 1000', function()
    local ns = newNs()
    ns.Groups.MAX = 3
    for index = 1, 5 do
        party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
        wall = wall + 10; alone(); fire(ns, 'GROUP_ROSTER_UPDATE'); wall = wall + 10
    end
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    eq(#groups(ns), 3)
    eq(groups(ns)[3], ns.Groups.Current(), 'the open group is kept and still current')
    eq(groups(ns)[1].startAt, 1000000 + 60, 'the oldest closed groups were dropped')
    eq(ns.Groups.MAX, 3); ns.Groups.MAX = 1000
end)

test('with Debug mode each sync leaves what it saw in the debug log', function()
    local ns = newNs()
    local log = {}
    ns.DebugLog = { Add = function(category, text) log[#log + 1] = category .. ' ' .. text end }
    fire(ns, 'GROUP_ROSTER_UPDATE')
    eq(log[#log], 'groups GROUP_ROSTER_UPDATE: none, not in a group')
    party(STEF); hidden.Stef = nil; party(STEF, member('Hidden', 'X', 'MAGE', 3)); hidden.Hidden = true
    fire(ns, 'GROUP_ROSTER_UPDATE')
    eq(log[#log], 'groups GROUP_ROSTER_UPDATE: none, party, 1 named, 1 not loaded, group opened')
    state.inside, state.kind = true, 'pvp'; fire(ns, 'PLAYER_ENTERING_WORLD', false, false)
    eq(log[#log], 'groups PLAYER_ENTERING_WORLD: pvp, group paused')
end)

test('the realm name is empty on WoW Forever: groups and people are still recorded', function()
    local ns = newNs(true)
    _G.GetRealmName = function() return '' end
    party(STEF, member('Local', nil, 'MAGE', 18)); fire(ns, 'GROUP_ROSTER_UPDATE')
    local group = ns.Groups.Current()
    assert(group, 'a group opens')
    eq(group.realm, ''); eq(group.members['Stef-Sidors'].class, 'WARRIOR')
    eq(group.members['Local'].class, 'MAGE', 'a player of your own realm is keyed by the name alone')
    eq(ns.db.groups.people[''].Local.name, 'Local'); eq(ns.db.groups.people[''].Local.realm, nil)
    eq(ns.db.groups.people['']['Stef-Sidors'].realm, 'Sidors')
    ns.db.instances = { runs = { { realm = '', character = 'Player-Me', map = 36, startAt = wall } } }
    eq(ns.Groups.RunOf({ map = 36, at = wall }, group), ns.db.instances.runs[1], 'the Instances run of the same empty realm')
end)

-- Final review fixes -------------------------------------------------------------------------------------------------

test('a crash without logout does not count the offline time', function()
    local ns = newNs()
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 600; ns.Groups.Beat()
    local last = wall
    wall = wall + 8 * 3600; fire(ns, 'PLAYER_ENTERING_WORLD', true, false)
    wall = wall + 300; alone(); fire(ns, 'GROUP_ROSTER_UPDATE')
    eq(#groups(ns), 1)
    eq(groups(ns)[1].members['Stef-Sidors'].seconds, 900); eq(groups(ns)[1].active, 900)
end)

test('a crash with the roster not loaded yet at login neither splits nor closes the group at once', function()
    local ns = newNs()
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 600; ns.Groups.Beat()
    wall = wall + 3600; alone(); fire(ns, 'PLAYER_ENTERING_WORLD', true, false)
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE'); runTimers()
    eq(#groups(ns), 1); eq(groups(ns)[1].endAt, nil)
end)

test('leaving a battleground with GROUP_LEFT keeps the home party group', function()
    local ns = newNs()
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 300
    state.inside, state.kind = true, 'pvp'
    raid(member('Random', 'Elsewhere', 'PALADIN', 30)); fire(ns, 'PLAYER_ENTERING_WORLD', false, false)
    wall = wall + 600
    state.inside, state.kind = false, 'none'
    party(STEF); fire(ns, 'GROUP_LEFT', 2); fire(ns, 'PLAYER_ENTERING_WORLD', false, false)
    eq(#groups(ns), 1); eq(groups(ns)[1].endAt, nil)
end)

test('each run of the same dungeon is a visit of its own', function()
    local ns = newNs()
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    enter(ns, 3065, 'The Hall of Thanes')
    fire(ns, 'ENCOUNTER_END', 10, 'Faldrim', 1, 5, 1)
    wall = wall + 1200; leave(ns); wall = wall + 180; enter(ns, 3065, 'The Hall of Thanes')   -- back in: the old copy so far
    wall = wall + 120; fire(ns, 'ENCOUNTER_END', 10, 'Faldrim', 1, 5, 1)                       -- the same boss again: a new copy
    local group = ns.Groups.Current()
    eq(#group.visits, 2); eq(group.visits[2].at, wall); eq(group.visits[1].leftAt, wall)
    eq(calls.together['Stef-Sidors:runs'], 2); eq(calls.together['Stef-Sidors:bosses'], 2)
    wall = wall + 900; leave(ns)
    state.inside = false; fire(ns, 'CHAT_MSG_SYSTEM', 'The Hall of Thanes has been reset.')
    wall = wall + 60; enter(ns, 3065, 'The Hall of Thanes')
    eq(#group.visits, 3, 'a reset starts a new visit'); eq(calls.together['Stef-Sidors:runs'], 3)
    ns.db.instances = { runs = { { realm = 'Forever', character = 'Player-Me', map = 3065, startAt = group.visits[1].at },
                                  { realm = 'Forever', character = 'Player-Me', map = 3065, startAt = group.visits[2].at - 120 } } }
    eq(ns.Groups.RunOf(group.visits[1], group), ns.db.instances.runs[1])
    eq(ns.Groups.RunOf(group.visits[2], group), ns.db.instances.runs[2], 'the split run started at the re-entry')
end)

test('a reload with names not yet loaded keeps one stint per member', function()
    local ns = newNs()
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 600; fire(ns, 'PLAYER_LOGOUT')
    wall = wall + 20
    hidden.Stef = true; fire(ns, 'PLAYER_ENTERING_WORLD', false, true)
    hidden.Stef = nil; wall = wall + 5; fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 400; alone(); fire(ns, 'GROUP_ROSTER_UPDATE')
    local stef = groups(ns)[1].members['Stef-Sidors']
    eq(#stef.stints, 1); eq(stef.seconds, 1005)
end)

test('a group formed inside a dungeon gets its visit', function()
    local ns = newNs()
    enter(ns, 36, 'Deadmines')
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    local group = ns.Groups.Current()
    eq(#group.visits, 1); eq(group.visits[1].map, 36); eq(calls.together['Stef-Sidors:runs'], 1)
end)

-- Task 4: the people list ---------------------------------------------------------------------------------------------

test('a person is counted once per group and keeps the time together', function()
    local ns = newNs(true)
    party(STEF, SOLIS); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 300; party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 100; party(STEF, SOLIS); fire(ns, 'GROUP_ROSTER_UPDATE')
    wall = wall + 200; alone(); fire(ns, 'GROUP_ROSTER_UPDATE')
    local solis = ns.db.groups.people.Forever['Solis-Starfall']
    eq(solis.name, 'Solis'); eq(solis.realm, 'Starfall'); eq(solis.class, 'DRUID'); eq(solis.level, 16)
    eq(solis.groups, 1); eq(solis.seconds, 500); eq(solis.firstAt, 1000000); eq(solis.lastAt, 1000000 + 400)
    wall = wall + 60; party(SOLIS); fire(ns, 'GROUP_ROSTER_UPDATE')
    enter(ns, 34, 'Stormwind Stockade'); fire(ns, 'ENCOUNTER_END', 1, 'Targorr', 1, 5, 0); fire(ns, 'PLAYER_DEAD')
    eq(solis.groups, 2); eq(solis.runs, 1); eq(solis.wipes, 1); eq(solis.deaths, 1); eq(solis.bosses, nil)
    local azjol = ns.People.Seen('Krag-Azjol-Nerub', {}, wall)
    eq(ns.db.groups.people.Forever['Krag-Azjol-Nerub'].name, 'Krag'); eq(ns.db.groups.people.Forever['Krag-Azjol-Nerub'].realm, 'Azjol-Nerub')
end)

test('familiarity follows groups and time', function()
    local ns = newNs(true)
    local F = ns.People.Familiarity
    eq(F({ groups = 1 }), 'New'); eq(F({ groups = 2 }), 'Met'); eq(F({ groups = 3 }), 'Met'); eq(F({ groups = 4 }), 'Regular')
    eq(F({ groups = 9 }), 'Regular'); eq(F({ groups = 10 }), 'Trusted')
    eq(F({ groups = 1, seconds = 7199 }), 'New'); eq(F({ groups = 1, seconds = 7200 }), 'Regular')
    eq(F({ groups = 1, seconds = 36000 }), 'Trusted'); eq(F({}), 'New')
end)

test("stars and memo are the owner's and can be cleared", function()
    local ns = newNs(true)
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    local P, stef = ns.People, ns.db.groups.people.Forever['Stef-Sidors']
    eq(stef.stars, nil, 'unrated stays unrated')
    P.SetStars('Stef-Sidors', 4); eq(stef.stars, 4); eq(stef.ratedAt, wall)
    P.SetStars('Stef-Sidors', 0); eq(stef.stars, 4); P.SetStars('Stef-Sidors', 6); eq(stef.stars, 4); P.SetStars('Stef-Sidors', 2.5); eq(stef.stars, 4)
    P.SetStars('Stef-Sidors', nil); eq(stef.stars, nil)
    P.SetMemo('Stef-Sidors', '  great tank, stayed for the whole run  '); eq(stef.memo, 'great tank, stayed for the whole run')
    P.SetMemo('Stef-Sidors', string.rep('x', 400)); eq(#stef.memo, 300)
    P.SetMemo('Stef-Sidors', '   '); eq(stef.memo, nil)
    P.SetStars('Nobody-Here', 3); eq(ns.db.groups.people.Forever['Nobody-Here'], nil, 'only people already listed')
end)

test('the people list does not read the buff counter', function()
    local ns = newNs(true)
    party(STEF); fire(ns, 'GROUP_ROSTER_UPDATE')
    ns.db.buffs = { Forever = { ['Player-Me'] = { spells = { [1244] = { players = { ['Stef-Sidors'] = { n = 2 } } } } } } }
    local row = ns.People.Rows('Forever')[1]
    eq(row.key, 'Stef-Sidors'); eq(row.buffs, nil); eq(row.familiarity, 'New'); eq(row.person.class, 'WARRIOR')
end)

for _, t in ipairs(tests) do
    local ok, problem = pcall(t[2])
    if ok then print('PASS ' .. t[1]) else failed = failed + 1; print('FAIL ' .. t[1] .. ': ' .. tostring(problem)) end
end
if failed > 0 then error(failed .. ' groups test(s) failed') end
