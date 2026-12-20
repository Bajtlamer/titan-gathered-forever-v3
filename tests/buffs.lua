-- The buff counter: buffs cast on players outside the group, in the open world.
local tests, failed = {}, 0
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end

local wall, units, inside, kind
local NAMES = { [1244] = 'Power Word: Fortitude', [99999] = 'Power Word: Fortitude', [591] = 'Smite' }

local function newNs()
    wall, inside, kind = 1000000, false, 'none'
    units = { player = { name = 'Bajtprimus', player = true },
              target = { name = 'Redbull Coco', player = true } }
    _G.time = function() return wall end
    _G.date = os.date
    _G.GetRealmName = function() return 'Realm' end
    _G.UnitName = function(unit) local u = units[unit]; if u then return u.name, u.realm end end
    _G.UnitIsPlayer = function(unit) local u = units[unit]; return u and u.player or false end
    _G.UnitInParty = function(unit) local u = units[unit]; return u and u.party or false end
    _G.UnitInRaid = function(unit) local u = units[unit]; return u and u.raid or nil end
    _G.UnitCanAssist = function(_, unit) local u = units[unit]; return u ~= nil and not u.enemy end
    _G.IsInInstance = function() return inside, kind end
    _G.C_Map = { GetBestMapForUnit = function() return 1426 end }
    _G.C_Spell = { GetSpellInfo = function(id) return NAMES[id] and { name = NAMES[id] } or nil end }
    _G.GetSpellInfo = nil
    local ns = { characterID = 'Player-A', db = {}, IsPublic = function() return true end }
    assert(loadfile('TitanGatheredForever/Buffs.lua'))('TitanGatheredForever', ns)
    return ns
end
local function spells(ns) return ns.db.buffs and ns.db.buffs.Realm['Player-A'].spells or {} end
local function cast(ns, name, guid, spellID, result)
    ns.Buffs.Sent('player', name, guid, spellID)
    ns.Buffs.Cast(result or 'UNIT_SPELLCAST_SUCCEEDED', 'player', guid, spellID)
end

test('a buff on a stranger outside the group is counted once it succeeds', function()
    local ns = newNs()
    ns.Buffs.Sent('player', 'Redbull Coco', 'Cast-1', 1244)
    eq(spells(ns)[1244], nil)
    ns.Buffs.Cast('UNIT_SPELLCAST_SUCCEEDED', 'player', 'Cast-1', 1244)
    local entry = spells(ns)[1244]
    eq(entry.casts, 1); eq(entry.players['Redbull Coco'].n, 1); eq(entry.players['Redbull Coco'].lastAt, wall)
    eq(entry.maps[1426], 1); eq(entry.lastAt, wall)
    eq(ns.db.buffs.Realm['Player-A'].days[os.date('%Y-%m-%d', wall)], 1)
end)

test('with Debug mode a buff that is not counted leaves its reason in the debug log', function()
    local ns = newNs()
    local log = {}
    ns.DebugLog = { Add = function(category, text) log[#log + 1] = category .. ' ' .. text end }
    units.target.party = true; cast(ns, 'Redbull Coco', 'Cast-1', 1244)
    assert(log[#log]:find('buffs 1244 Redbull Coco: in your group', 1, true), log[#log])
    units.target.party = false; inside, kind = true, 'party'; cast(ns, 'Redbull Coco', 'Cast-2', 1244)
    assert(log[#log]:find('not the open world (true, party)', 1, true), log[#log])
    inside, kind = false, 'none'; units.target = { name = 'Someone Else', player = true }; cast(ns, 'Redbull Coco', 'Cast-3', 1244)
    assert(log[#log]:find('neither your target nor mouseover (target Someone Else)', 1, true), log[#log])
    units.target = { name = 'Redbull Coco', player = true }; cast(ns, 'Redbull Coco', 'Cast-4', 1244)
    assert(log[#log]:find('buffs 1244 Redbull Coco: counted', 1, true), log[#log])
    local count = #log
    ns.Buffs.Cast('UNIT_SPELLCAST_SUCCEEDED', 'player', 'Cast-5', 1244)
    assert(log[#log]:find('succeeded without a sent event', 1, true), log[#log])
    cast(ns, 'Redbull Coco', 'Cast-6', 591); eq(#log, count + 1)          -- other spells stay out of the log
end)

test('a failed cast is an attempt, not a cast', function()
    local ns = newNs()
    cast(ns, 'Redbull Coco', 'Cast-1', 1244, 'UNIT_SPELLCAST_FAILED')
    eq(spells(ns)[1244].failed, 1); eq(spells(ns)[1244].casts, nil)
    cast(ns, 'Redbull Coco', 'Cast-2', 1244, 'UNIT_SPELLCAST_INTERRUPTED')
    eq(spells(ns)[1244].failed, 2)
end)

test('casts on group members, self, creatures, and inside instances are not counted', function()
    local ns = newNs()
    units.target.party = true; cast(ns, 'Redbull Coco', 'Cast-1', 1244); eq(spells(ns)[1244], nil)
    units.target.party = false; units.target.raid = 3; cast(ns, 'Redbull Coco', 'Cast-2', 1244); eq(spells(ns)[1244], nil)
    units.target = units.player; cast(ns, 'Bajtprimus', 'Cast-3', 1244); eq(spells(ns)[1244], nil)
    units.target = { name = 'Kobold Miner', player = false }; cast(ns, 'Kobold Miner', 'Cast-4', 1244); eq(spells(ns)[1244], nil)
    units.target = { name = 'Redbull Coco', player = true }
    for _, place in ipairs({ 'party', 'raid', 'pvp', 'arena' }) do
        inside, kind = true, place
        cast(ns, 'Redbull Coco', 'Cast-' .. place, 1244)
        eq(spells(ns)[1244], nil)
    end
end)

test('a player the character cannot assist is not counted (a self-cast while an enemy is targeted)', function()
    local ns = newNs()
    units.target = { name = 'Horde Rogue', player = true, enemy = true }
    cast(ns, 'Horde Rogue', 'Cast-1', 1244)
    eq(ns.db.buffs, nil)
end)

test('an unknown instance state is not the open world', function()
    local ns = newNs()
    _G.IsInInstance = function() error('not available') end
    cast(ns, 'Redbull Coco', 'Cast-1', 1244)
    eq(ns.db.buffs, nil)
    _G.IsInInstance = nil
    cast(ns, 'Redbull Coco', 'Cast-2', 1244)
    eq(ns.db.buffs, nil)
end)

test('a cast whose target unit does not match the name is not counted', function()
    local ns = newNs()
    units.target = { name = 'Someone Else', player = true }
    cast(ns, 'Redbull Coco', 'Cast-1', 1244)
    eq(spells(ns)[1244], nil)
    units.mouseover = { name = 'Redbull Coco', player = true }
    cast(ns, 'Redbull Coco', 'Cast-2', 1244)
    eq(spells(ns)[1244].casts, 1)
end)

test('player keys keep the realm of cross-realm players', function()
    local ns = newNs()
    eq(ns.Buffs.PlayerKey('Stef', 'Sidors'), 'Stef-Sidors')
    eq(ns.Buffs.PlayerKey('Stef', 'Realm'), 'Stef')
    eq(ns.Buffs.PlayerKey('Stef', ''), 'Stef'); eq(ns.Buffs.PlayerKey('Stef', nil), 'Stef')
    eq(ns.Buffs.PlayerKey('Stef-Sidors', nil), 'Stef-Sidors')
    units.target = { name = 'Stef', realm = 'Sidors', player = true }
    cast(ns, 'Stef-Sidors', 'Cast-1', 1244)
    eq(spells(ns)[1244].players['Stef-Sidors'].n, 1)
end)

test('results without a pending cast are ignored', function()
    local ns = newNs()
    ns.Buffs.Cast('UNIT_SPELLCAST_SUCCEEDED', 'player', 'Cast-unknown', 1244)
    ns.Buffs.Cast('UNIT_SPELLCAST_SUCCEEDED', 'party1', 'Cast-x', 1244)
    eq(ns.db.buffs, nil)
end)

test('an unlisted rank counts by the spell name', function()
    local ns = newNs()
    eq(ns.Buffs.IsBuff(99999), true); eq(ns.Buffs.IsBuff(591), false)
    cast(ns, 'Redbull Coco', 'Cast-1', 99999)
    eq(spells(ns)[99999].casts, 1)
end)

test('non-buff spells are ignored', function()
    local ns = newNs()
    cast(ns, 'Redbull Coco', 'Cast-1', 591)
    eq(ns.db.buffs, nil)
end)

test('stale pending casts are dropped', function()
    local ns = newNs()
    ns.Buffs.Sent('player', 'Redbull Coco', 'Cast-1', 1244)
    wall = wall + 11
    ns.Buffs.Sent('player', 'Redbull Coco', 'Cast-2', 1244)
    ns.Buffs.Cast('UNIT_SPELLCAST_SUCCEEDED', 'player', 'Cast-1', 1244)
    eq(spells(ns)[1244], nil)
    ns.Buffs.Cast('UNIT_SPELLCAST_SUCCEEDED', 'player', 'Cast-2', 1244)
    eq(spells(ns)[1244].casts, 1)
end)

test('rows list each buff with distinct players and the zone used most', function()
    local ns = newNs()
    cast(ns, 'Redbull Coco', 'Cast-1', 1244)
    cast(ns, 'Redbull Coco', 'Cast-2', 1244)
    units.target = { name = 'Stef', realm = 'Sidors', player = true }
    C_Map.GetBestMapForUnit = function() return 1432 end
    cast(ns, 'Stef-Sidors', 'Cast-3', 1244)
    cast(ns, 'Stef-Sidors', 'Cast-4', 1244, 'UNIT_SPELLCAST_FAILED')
    local rows = ns.Buffs.Rows('Realm')
    eq(#rows, 1)
    local row = rows[1]
    eq(row.character, 'Player-A'); eq(row.spellID, 1244); eq(row.name, 'Power Word: Fortitude')
    eq(row.casts, 3); eq(row.players, 2); eq(row.failed, 1); eq(row.topMap, 1426); eq(row.lastAt, wall)
    eq(#ns.Buffs.Rows('Realm', 'Player-B'), 0)
end)

for _, t in ipairs(tests) do
    local ok, problem = pcall(t[2])
    if ok then print('PASS ' .. t[1]) else failed = failed + 1; print('FAIL ' .. t[1] .. ': ' .. tostring(problem)) end
end
if failed > 0 then error(failed .. ' buff counter test(s) failed') end
