-- The Instances recorder: one run per visit of a dungeon or raid, with bosses, wipes, deaths, experience, money, loot
-- and rolls, the entrance learned on the way in, and the boss totals from the seed.
local function eq(actual, expected, what)
    assert(actual == expected, (what or '') .. ': expected ' .. tostring(expected) .. ', got ' .. tostring(actual))
end

local clock = 1000000
_G.time = function() return clock end
_G.date = os.date
_G.GetRealmName = function() return 'Forever' end
_G.LOOT_ITEM_SELF = 'You receive loot: %s.'
_G.LOOT_ITEM_SELF_MULTIPLE = 'You receive loot: %sx%d.'
_G.LOOT_ITEM_PUSHED_SELF = 'You receive item: %s.'
_G.LOOT_ITEM_PUSHED_SELF_MULTIPLE = 'You receive item: %sx%d.'
_G.INSTANCE_RESET_SUCCESS = '%s has been reset.'
local instance = { 'Eastern Kingdoms', 'none', 0, '', 0, 0, false, 0 }
_G.GetInstanceInfo = function() return unpack(instance) end
local money, xp, xpMax, level, members = 5000, 100, 1000, 20, 1
_G.GetMoney = function() return money end
_G.UnitXP = function() return xp end
_G.UnitXPMax = function() return xpMax end
_G.UnitLevel = function() return level end
_G.GetNumGroupMembers = function() return members end
local spot = { 1453, 0.5, 0.6 }
_G.C_Map = {
    GetBestMapForUnit = function() return spot and spot[1] end,
    GetPlayerMapPosition = function()
        if not spot then return end
        return { GetXY = function() return spot[2], spot[3] end }
    end,
}
_G.CreateFrame = function()
    return { RegisterEvent = function() end, SetScript = function() end }
end

local ns
local function load(saved)
    ns = { db = { instances = saved }, characterID = 'Player-A', IsPublic = function(value) return value ~= 'secret' end }
    _G.TitanGatheredForever = ns
    assert(loadfile('TitanGatheredForever_Instances/InstanceSeed.lua'))('TitanGatheredForever_Instances', ns)
    assert(loadfile('TitanGatheredForever_Instances/Instances.lua'))('TitanGatheredForever_Instances', ns)
    return ns.Instances
end
local function at(name, kind, map, difficulty)
    instance = { name, kind, difficulty or 1, 'Normal', 5, 0, false, map }
end
local function outside() instance = { 'Eastern Kingdoms', 'none', 0, '', 0, 0, false, 0 } end
local function runs() return ns.db.instances.runs end
local function link(id, name) return '|cff1eff00|Hitem:' .. id .. '::::::::20:::::|h[' .. name .. ']|h|r' end

-- a Stockade run: bosses, a wipe then the kill, money, experience with a level-up, loot, rolls, deaths, group size
do
    local I = load()
    I.Handle('PLAYER_ENTERING_WORLD')                     -- login outside: nothing
    eq(#runs(), 0, 'no run outside')
    money = 5100; I.Handle('PLAYER_MONEY')                -- money outside an instance is not a run's
    I.Handle('PARTY_KILL', 'Player-1', 'Creature-0-1-2-3-299-1')   -- nor a kill outside
    I.Handle('PLAYER_LEAVING_WORLD')
    at('Stormwind Stockade', 'party', 34)
    clock = clock + 30
    I.Handle('PLAYER_ENTERING_WORLD')
    eq(#runs(), 1, 'run started')
    local run = runs()[1]
    eq(run.map, 34); eq(run.name, 'Stormwind Stockade'); eq(run.difficulty, 1); eq(run.startAt, clock)
    eq(run.character, 'Player-A'); eq(run.realm, 'Forever')
    members = 5; I.Handle('GROUP_ROSTER_UPDATE'); members = 4; I.Handle('GROUP_ROSTER_UPDATE')
    eq(run.size, 5, 'largest group')
    clock = clock + 60
    I.Handle('ENCOUNTER_END', 2756, 'Targorr the Dread', 1, 5, 0)
    I.Handle('ENCOUNTER_END', 2756, 'Targorr the Dread', 1, 5, 1)
    I.Handle('ENCOUNTER_END', 2756, 'Targorr the Dread', 1, 5, 1)
    eq(#run.bosses, 1, 'one boss'); eq(run.wipes, 1, 'one wipe'); eq(run.bosses[1].at, clock)
    money = 5350; I.Handle('PLAYER_MONEY'); money = 5300; I.Handle('PLAYER_MONEY')
    eq(run.gained, 250); eq(run.spent, 50)
    xp = 400; I.Handle('PLAYER_XP_UPDATE')
    level, xp, xpMax = 21, 100, 1200; I.Handle('PLAYER_XP_UPDATE')
    eq(run.xp, 1000, 'experience across a level-up')
    I.Handle('CHAT_MSG_LOOT', 'You receive loot: ' .. link(2589, 'Linen Cloth') .. 'x3.')
    I.Handle('CHAT_MSG_LOOT', 'You receive loot: ' .. link(2589, 'Linen Cloth') .. '.')
    I.Handle('CHAT_MSG_LOOT', 'Someone receives loot: ' .. link(9999, 'Other') .. '.')
    eq(run.items[2589], 4, 'own loot'); eq(run.items[9999], nil, 'not other players')
    I.Handle('START_LOOT_ROLL', 7, 60)
    I.Handle('START_LOOT_ROLL', 8, 60)
    I.Handle('LOOT_ITEM_ROLL_WON', link(1234, 'Shiny Sword'), 1, 1, 87)
    eq(run.offered, 2); eq(#run.wins, 1); eq(run.wins[1].itemID, 1234); eq(run.wins[1].kind, 1); eq(run.wins[1].roll, 87)
    eq(run.items[1234], nil, 'a roll win counts once, by its loot message')
    I.Handle('PLAYER_DEAD'); eq(run.deaths, 1)
    I.Handle('PARTY_KILL', 'secret', 'secret'); I.Handle('PARTY_KILL', 'Player-1', 'Creature-0-1-2-3-1717-1')
    eq(run.kills, 2, 'every kill inside, hidden or not')
    ns.Kills = { ParseExperience = function(text)
        if text == 'bonus' then return { name = 'Hamhock', base = 52, group = 13, rested = 20 } end
    end }
    I.Handle('CHAT_MSG_COMBAT_XP_GAIN', 'bonus'); I.Handle('CHAT_MSG_COMBAT_XP_GAIN', 'You gain 50 experience.')
    eq(run.groupBonus, 13, 'group bonus'); eq(run.restedBonus, 20, 'rested bonus')
    ns.Kills = nil; I.Handle('CHAT_MSG_COMBAT_XP_GAIN', 'bonus')         -- without the core parser: nothing
    eq(run.groupBonus, 13)
    I.Handle('ENCOUNTER_END', 9999, 'Unknown Boss', 1, 5, 1)
    eq(run.bosses[2].unknown, true, 'a boss not in the table is marked')
    -- a loading screen inside the same instance keeps the run
    I.Handle('PLAYER_LEAVING_WORLD'); clock = clock + 5; I.Handle('PLAYER_ENTERING_WORLD')
    eq(#runs(), 1, 'loading screen inside')
    eq(I.Total(run).killed, 1); eq(I.Total(run).total, 5); eq(I.Total(run).unknown, 1)
    eq(ns.db.instances.entrances[34], nil, 'seeded instances need no learned entrance')
end

-- leaving and coming back within 30 minutes continues the run; time inside counts both visits
do
    local I = load()
    at('Stormwind Stockade', 'party', 34); clock = 2000000
    I.Handle('PLAYER_ENTERING_WORLD')
    clock = clock + 600; outside(); I.Handle('PLAYER_ENTERING_WORLD')
    clock = clock + 300; at('Stormwind Stockade', 'party', 34); I.Handle('PLAYER_ENTERING_WORLD')
    clock = clock + 100; outside(); I.Handle('PLAYER_ENTERING_WORLD')
    eq(#runs(), 1, 'corpse run'); eq(runs()[1].inside, 700, 'time inside'); eq(runs()[1].endAt, clock)
    -- another instance within 30 minutes is a new run
    clock = clock + 60; at('Deadmines', 'party', 36); I.Handle('PLAYER_ENTERING_WORLD')
    eq(#runs(), 2, 'other instance')
    clock = clock + 60; outside(); I.Handle('PLAYER_ENTERING_WORLD')
    -- the same instance after more than 30 minutes is a new run
    clock = clock + 1801; at('Deadmines', 'party', 36); I.Handle('PLAYER_ENTERING_WORLD')
    eq(#runs(), 3, 'after 30 minutes')
end

-- players come and go, the group may even fall apart: the copy of the dungeon can stay (it stays with the leader), so
-- a group change never splits a run; only a boss of this run dying again proves a new copy. The new run then starts at
-- the last entry, and what happened since that entry moves with it.
do
    local I = load()
    _G.IsInGroup = function() return members > 1 end
    members = 5
    at('Stormwind Stockade', 'party', 34); clock = 2500000
    local first = clock
    I.Handle('PLAYER_ENTERING_WORLD')
    I.Handle('PARTY_KILL', 'secret', 'secret'); I.Handle('PARTY_KILL', 'secret', 'secret')
    clock = clock + 100; I.Handle('ENCOUNTER_END', 2756, 'Targorr the Dread', 1, 5, 1)
    I.Handle('CHAT_MSG_LOOT', 'You receive loot: ' .. link(2589, 'Linen Cloth') .. 'x2.')
    members = 4; I.Handle('GROUP_ROSTER_UPDATE'); members = 5; I.Handle('GROUP_ROSTER_UPDATE')   -- one leaves, one joins
    clock = clock + 200; outside(); I.Handle('PLAYER_ENTERING_WORLD')                           -- out after 300 s
    members = 1; I.Handle('GROUP_ROSTER_UPDATE')                                                -- disbanded
    clock = clock + 300; members = 5; I.Handle('GROUP_ROSTER_UPDATE')
    local back = clock
    at('Stormwind Stockade', 'party', 34); I.Handle('PLAYER_ENTERING_WORLD')
    eq(#runs(), 1, 'a group change alone does not split the run')
    I.Handle('PARTY_KILL', 'secret', 'secret'); I.Handle('PARTY_KILL', 'secret', 'secret'); I.Handle('PARTY_KILL', 'secret', 'secret')
    I.Handle('CHAT_MSG_LOOT', 'You receive loot: ' .. link(4306, 'Silk Cloth') .. '.')
    money = money + 500; I.Handle('PLAYER_MONEY')
    clock = clock + 400; I.Handle('ENCOUNTER_END', 2756, 'Targorr the Dread', 1, 5, 1)             -- alive again
    eq(#runs(), 2, 'a new copy')
    local old, new = runs()[1], runs()[2]
    eq(old.startAt, first); eq(old.endAt, first + 300); eq(old.inside, 300, 'the first visit only')
    eq(old.kills, 2); eq(old.items[2589], 2); eq(old.items[4306], nil); eq(old.gained, nil); eq(#old.bosses, 1)
    eq(new.startAt, back, 'from the last entry'); eq(new.enteredAt, back, 'still inside')
    eq(new.kills, 3); eq(new.items[4306], 1); eq(new.items[2589], nil); eq(new.gained, 500)
    eq(#new.bosses, 1); eq(new.bosses[1].at, clock)
    clock = clock + 100; outside(); I.Handle('PLAYER_ENTERING_WORLD')
    eq(new.inside, 500)
    -- solo, never in a group: back within 30 minutes is the same run
    _G.IsInGroup = nil; members = 1
    clock = clock + 60; at('Stormwind Stockade', 'party', 34); I.Handle('PLAYER_ENTERING_WORLD')
    eq(#runs(), 2, 'back in')
end

-- no copy probe: the client tells nothing about the copy (0.6.139 to 0.6.140 checked it); old probe data is dropped
do
    local I = load()
    ns.db.instances = { probe = { { at = 1 } } }
    at('Stormwind Stockade', 'party', 34); clock = 2700000
    I.Handle('PLAYER_ENTERING_WORLD')
    eq(ns.db.instances.probe, nil, 'no probe kept')
    I.Handle('ENCOUNTER_END', 2756, 'Targorr the Dread', 1, 5, 1)
    eq(ns.db.instances.probe, nil, 'nothing recorded after a kill')
end

-- a logout inside and a login hours later: the old run ends at the logout, a new run starts
do
    local I = load()
    at('Stormwind Stockade', 'party', 34); clock = 3000000
    I.Handle('PLAYER_ENTERING_WORLD')
    clock = clock + 120; I.Handle('PLAYER_LOGOUT')
    local saved = ns.db.instances
    clock = clock + 5 * 3600
    I = load(saved)
    I.Handle('PLAYER_ENTERING_WORLD')
    eq(#runs(), 2, 'new run after hours'); eq(runs()[1].inside, 120); eq(runs()[1].endAt, 3000120)
end

-- a /reload inside: the client reports difficulty 1 (Normal) for a moment where it otherwise reports 0; same run
do
    local I = load()
    at('The Hall of Thanes', 'party', 3065, 0); clock = 3100000
    I.Handle('PLAYER_ENTERING_WORLD')
    clock = clock + 300; I.Handle('ENCOUNTER_END', 3493, 'Faldrim Anvilmar', 0, 5, 1)
    clock = clock + 100; I.Handle('PLAYER_LOGOUT')
    local saved = ns.db.instances
    clock = clock + 2
    I = load(saved)
    at('The Hall of Thanes', 'party', 3065, 1)
    I.Handle('PLAYER_ENTERING_WORLD')
    eq(#runs(), 1, 'the reload continues the run')
    clock = clock + 600; outside(); I.Handle('PLAYER_ENTERING_WORLD')
    clock = clock + 300; at('The Hall of Thanes', 'party', 3065, 0); I.Handle('PLAYER_ENTERING_WORLD')
    eq(#runs(), 1, 'back with difficulty 0 again: still the same run')
    eq(I.Total(runs()[1]).killed, 1)
end

-- runs split by that difficulty change (0.6.122 to 0.6.142) are joined once at load
do
    local function run(fields)
        local base = { realm = 'Forever', character = 'Player-A', map = 3065, name = 'The Hall of Thanes', kind = 'party',
                       bosses = {} }
        for key, value in pairs(fields) do base[key] = value end
        return base
    end
    local saved = { current = { ['Forever/Player-A'] = 5 }, cleared = {}, entrances = {}, runs = {
        run({ map = 34, name = 'Stormwind Stockade', difficulty = 1, startAt = 1000, endAt = 2000, inside = 1000 }),
        run({ difficulty = 0, startAt = 10000, endAt = 10455, inside = 455, kills = 28, gained = 780, size = 1,
              items = { [2589] = 30, [774] = 1 }, bosses = { { id = 3493, name = 'Faldrim Anvilmar', at = 10300 } },
              back = { at = 10450 } }),
        run({ difficulty = 1, startAt = 10457, endAt = 12015, inside = 1558, kills = 38, gained = 1112, size = 1,
              items = { [2589] = 20 }, wins = { { itemID = 1, kind = 1, roll = 50 } } }),
        run({ difficulty = 0, startAt = 12357, endAt = 13516, inside = 1159, kills = 52, gained = 1546, size = 1,
              items = { [2589] = 5 }, bosses = { { id = 3495, name = 'Infurnus', at = 12460 } } }),
        run({ difficulty = 1, startAt = 13600, endAt = 13700, inside = 100, bosses = { { id = 3495, name = 'Infurnus', at = 13650 } } }),
    } }
    local I = load(saved)
    at('Ironforge', 'none', 0); outside(); I.Handle('PLAYER_ENTERING_WORLD')
    local list = runs()
    eq(#list, 3, 'three split runs joined into one; a run with a boss killed again stays apart')
    local joined = list[2]
    eq(joined.startAt, 10000); eq(joined.endAt, 13516); eq(joined.inside, 455 + 1558 + 1159)
    eq(joined.kills, 118); eq(joined.gained, 3438); eq(joined.items[2589], 55); eq(joined.items[774], 1)
    eq(#joined.bosses, 2); eq(joined.bosses[2].name, 'Infurnus'); eq(#joined.wins, 1); eq(joined.back, nil)
    eq(list[3].startAt, 13600, 'Infurnus again: a new copy')
    eq(ns.db.instances.current['Forever/Player-A'], 3, 'the current run index follows')
    eq(ns.db.instances.joined, 1)
    -- a joined full clear confirms the total
    local saved2 = { current = {}, cleared = {}, entrances = {}, runs = {
        run({ difficulty = 0, startAt = 1, endAt = 100, bosses = { { id = 3493, at = 50 } } }),
        run({ difficulty = 1, startAt = 102, endAt = 300, bosses = { { id = 3495, at = 150 }, { id = 3494, at = 200 }, { id = 3496, at = 250 } } }),
    } }
    load(saved2).Handle('PLAYER_ENTERING_WORLD')
    eq(#runs(), 1); eq(ns.db.instances.cleared['3065:'], true, 'full clear recorded')
    ns.db.instances = saved
    -- once only
    I = load(ns.db.instances); I.Handle('PLAYER_ENTERING_WORLD'); eq(#runs(), 3)
end

-- an instance reset: a boss killed again starts a new run, and so does entering after the reset message
do
    local I = load()
    at('Stormwind Stockade', 'party', 34); clock = 3500000
    I.Handle('PLAYER_ENTERING_WORLD')
    clock = clock + 100; I.Handle('ENCOUNTER_END', 2756, 'Targorr the Dread', 1, 5, 1)
    clock = clock + 100; I.Handle('ENCOUNTER_END', 2756, 'Targorr the Dread', 1, 5, 1)
    eq(#runs(), 2, 'a boss killed again is a new run'); eq(#runs()[2].bosses, 1); eq(runs()[1].inside, 200)
    eq(runs()[2].startAt, clock)
    clock = clock + 60; outside(); I.Handle('PLAYER_ENTERING_WORLD')
    I.Handle('CHAT_MSG_SYSTEM', 'Stormwind Stockade has been reset.')
    clock = clock + 60; at('Stormwind Stockade', 'party', 34); I.Handle('PLAYER_ENTERING_WORLD')
    eq(#runs(), 3, 'a reset ends the run')
end

-- experience: the bar resets before the level is raised, and the gain is counted once
do
    local I = load()
    level, xp, xpMax = 30, 900, 1000
    at('Stormwind Stockade', 'party', 34); clock = 3600000
    I.Handle('PLAYER_ENTERING_WORLD')
    xp = 50; I.Handle('PLAYER_XP_UPDATE')                 -- the bar rolled over, the level is still the old one
    level, xpMax = 31, 1100; I.Handle('PLAYER_XP_UPDATE') -- the level follows, no new experience
    eq(runs()[1].xp, 150, 'one level-up counted once')
    level = 20
end

-- a crash (no logout): the run is closed at its last known event
do
    local I = load()
    at('Stormwind Stockade', 'party', 34); clock = 4000000
    I.Handle('PLAYER_ENTERING_WORLD')
    clock = clock + 90; I.Handle('PLAYER_DEAD')
    local saved = ns.db.instances
    clock = clock + 4 * 3600; outside()
    I = load(saved)
    I.Handle('PLAYER_ENTERING_WORLD')
    eq(runs()[1].inside, 90, 'closed at the last event'); eq(runs()[1].endAt, 4000090)
end

-- an instance of Forever's own: the entrance is learned from the last outdoor position
do
    local I = load()
    outside(); spot = { 1426, 0.31, 0.42 }
    I.Handle('PLAYER_ENTERING_WORLD'); I.Handle('PLAYER_LEAVING_WORLD')
    spot = nil
    at('The Hall of Thanes', 'party', 3065); I.Handle('PLAYER_ENTERING_WORLD')
    local entrance = ns.db.instances.entrances[3065]
    eq(entrance.mapID, 1426); eq(entrance.x, 0.31); eq(entrance.y, 0.42); eq(entrance.seen, 1)
    -- a second visit from the same place confirms it, a summon from elsewhere does not move a confirmed entrance
    outside(); I.Handle('PLAYER_ENTERING_WORLD')
    clock = clock + 4000; spot = { 1426, 0.311, 0.419 }; I.Handle('PLAYER_LEAVING_WORLD'); spot = nil
    at('The Hall of Thanes', 'party', 3065); I.Handle('PLAYER_ENTERING_WORLD')
    eq(entrance.seen, 2, 'confirmed')
    outside(); I.Handle('PLAYER_ENTERING_WORLD')
    clock = clock + 4000; spot = { 1453, 0.7, 0.7 }; I.Handle('PLAYER_LEAVING_WORLD'); spot = nil
    at('The Hall of Thanes', 'party', 3065); I.Handle('PLAYER_ENTERING_WORLD')
    eq(ns.db.instances.entrances[3065].mapID, 1426, 'kept')
end

-- totals: wings, optional bosses, an unknown wing before the first kill, the confirmed clear
do
    local I = load()
    local monastery = { map = 189, difficulty = 1, bosses = {} }
    local total = I.Total(monastery)
    eq(total.total, nil, 'a wing instance before any kill'); eq(total.killed, 0)
    monastery.bosses = { { id = 444 } }
    total = I.Total(monastery)
    eq(total.wing, 'Graveyard'); eq(total.total, 2); eq(total.killed, 1)
    monastery.bosses = { { id = 444 }, { id = 448 } }
    total = I.Total(monastery)
    eq(total.wing, nil, 'kills in two wings count against the whole instance'); eq(total.total, 7)
    local spire = { map = 229, difficulty = 1, bosses = { { id = 267 }, { id = 271 } } }
    total = I.Total(spire)
    eq(total.wing, 'Lower'); eq(total.total, 8, 'Urok is optional'); eq(total.killed, 1); eq(total.optional, 1)
    local deeps = { map = 48, difficulty = 1, bosses = {} }
    eq(I.Total(deeps).total, 7, 'Normal counts the rows of difficulty 0 and 1')
    -- a full clear confirms the total
    at('Stormwind Stockade', 'party', 34); clock = 5000000; I.Handle('PLAYER_ENTERING_WORLD')
    eq(I.Confirmed(34), false)
    for id = 2756, 2760 do I.Handle('ENCOUNTER_END', id, 'Boss', 1, 5, 1) end
    eq(I.Confirmed(34), true, 'confirmed by a clear'); eq(I.Total(runs()[1]).cleared, true)
end

-- the summary of an instance for the map pin
do
    local I = load()
    clock = 6000000
    for visit = 1, 2 do
        at('Stormwind Stockade', 'party', 34); I.Handle('PLAYER_ENTERING_WORLD')
        if visit == 2 then for id = 2756, 2760 do I.Handle('ENCOUNTER_END', id, 'Boss', 1, 5, 1) end end
        I.Handle('CHAT_MSG_LOOT', 'You receive loot: ' .. link(2589, 'Linen Cloth') .. '.')
        clock = clock + 900 * visit; outside(); I.Handle('PLAYER_ENTERING_WORLD'); clock = clock + 3600
    end
    table.insert(runs(), { realm = 'Forever', character = 'Player-B', map = 34, difficulty = 1, startAt = 1, endAt = 2,
        inside = 400, bosses = {} })
    local summary = I.Summary(34)
    eq(summary.runs, 3); eq(summary.mine, 2); eq(summary.last.startAt, runs()[2].startAt)
    eq(summary.fastest.inside, 1800, 'fastest full clear'); eq(summary.items[2589], 2)
    eq(I.Summary(36).runs, 0)
end

-- secret values are skipped
do
    local I = load()
    at('Stormwind Stockade', 'party', 34); clock = 7000000; I.Handle('PLAYER_ENTERING_WORLD')
    money = 'secret'; I.Handle('PLAYER_MONEY')
    I.Handle('ENCOUNTER_END', 'secret', 'secret', 1, 5, 1)
    eq(runs()[1].gained, nil); eq(#runs()[1].bosses, 0)
end

print('instances: all checks passed')
