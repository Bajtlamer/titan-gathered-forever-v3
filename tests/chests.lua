local tests, failed = {}, 0
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end

local clock, wall, skill, inside
local OBJECT = 'GameObject-0-1-0-1-2843-0000ABCDEF'

local function newNs()
    clock, wall, skill, inside = 100, 1000000, 75, false
    _G.GetTime = function() return clock end
    _G.time = function() return wall end
    _G.GetRealmName = function() return 'Realm' end
    _G.UnitLevel = function() return 22 end
    _G.UnitExists = function() return false end
    _G.IsInInstance = function() if inside then return true, 'party' end return false, 'none' end
    _G.GetSpellInfo = function(id) if id == 1804 then return 'Pick Lock' end if id == 3365 then return 'Opening' end end
    _G.C_Spell = nil
    _G.C_SkillInfo = { GetSkillLineInfoByID = function(id) if id == 633 then return { name = 'Lockpicking', rank = skill, maxRank = 100 } end end }
    _G.C_Map = { GetBestMapForUnit = function() return 1437 end }
    _G.Enum = { LootSlotType = { Item = 1, Money = 2 } }
    _G.GetLootSlotType = function(slot) return slot == 3 and 2 or 1 end
    _G.GameTooltip = nil
    local ns = { characterID = 'Player-1-AAA', db = {}, IsPublic = function() return true end }
    ns.ListWindow = { PlayerSpot = function() if inside then return end return 1437, 0.25, 0.5 end }
    assert(loadfile('TitanGatheredForever/Chests.lua'))('TitanGatheredForever', ns)
    return ns
end

local function list(ns) return ns.db.chests.Realm['Player-1-AAA'] end
local function slots()
    return { { slot = 1, itemID = 2589, quantity = 3, sources = { OBJECT } },
             { slot = 2, itemID = 4306, quantity = 1, sources = { OBJECT } },
             { slot = 3, quantity = 0, sources = { OBJECT }, sourceQuantities = { [OBJECT] = 157 } } }
end

test('a picked chest records place, skill before, the gain and its loot in one entry', function()
    local ns = newNs()
    ns.Chests.Sent('player', 'Battered Chest', 'cast-1', 1804)
    clock = 101
    ns.Chests.Cast('UNIT_SPELLCAST_SUCCEEDED', 'player', 'cast-1', 1804)
    skill = 76
    ns.Chests.SkillChanged()
    ns.Chests.Loot(slots())
    ns.Chests.Loot(slots())                                  -- LOOT_OPENED after LOOT_READY: still one entry
    local entries = list(ns)
    eq(#entries, 1)
    local entry = entries[1]
    eq(entry.name, 'Battered Chest'); eq(entry.objectID, 2843); eq(entry.lockpick, true)
    eq(entry.skill, 75); eq(entry.gained, 76); eq(entry.maxSkill, 100)
    eq(entry.mapID, 1437); eq(entry.x, 0.25); eq(entry.y, 0.5); eq(entry.place, 'world'); eq(entry.level, 22)
    eq(entry.items[2589], 3); eq(entry.items[4306], 1); eq(entry.copper, 157)
    local spots = ns.Chests.Spots('Realm', 1437)
    eq(#spots, 1); eq(spots[1].objectID, 2843); eq(spots[1].count, 1)
end)

test('a lockbox picked in the bags is recorded without loot; a failed pick keeps the reason', function()
    local ns = newNs()
    ns.Chests.Sent('player', 'Ornate Bronze Lockbox', 'cast-2', 1804)
    ns.Chests.Cast('UNIT_SPELLCAST_SUCCEEDED', 'player', 'cast-2', 1804)
    eq(#list(ns), 1); eq(list(ns)[1].objectID, nil); eq(list(ns)[1].items, nil)
    clock = 200
    ns.Chests.Sent('player', 'Solid Chest', 'cast-3', 1804)
    ns.Chests.Error('Skill not high enough')
    ns.Chests.Cast('UNIT_SPELLCAST_FAILED', 'player', 'cast-3', 1804)
    eq(#list(ns), 2); eq(list(ns)[2].failed, true); eq(list(ns)[2].error, 'Skill not high enough')
    eq(#ns.Chests.Spots('Realm', 1437), 0)                   -- neither has an object to pin
end)

test('a chest opened without a spell is recorded; gathering loot and other spells are not taken for it', function()
    local ns = newNs()
    ns.Chests.Sent('player', 'Copper Vein', 'cast-4', 2575)
    ns.Chests.Cast('UNIT_SPELLCAST_SUCCEEDED', 'player', 'cast-4', 2575)
    ns.Chests.Loot(slots())
    eq(ns.db.chests, nil)
    clock = 150
    ns.Chests.Sent('player', 'Wolf', 'cast-5', 133)           -- a fireball long before the chest
    ns.Chests.Cast('UNIT_SPELLCAST_SUCCEEDED', 'player', 'cast-5', 133)
    clock = 160
    ns.Chests.Loot(slots())
    local entry = list(ns)[1]
    eq(entry.spellID, nil); eq(entry.lockpick, nil); eq(entry.objectID, 2843); eq(entry.skill, nil)
end)

test('inside an instance only the zone is kept', function()
    local ns = newNs()
    inside = true
    ns.Chests.Loot(slots())
    local entry = list(ns)[1]
    eq(entry.mapID, 1437); eq(entry.x, nil); eq(entry.place, 'party')
    eq(#ns.Chests.Spots('Realm', 1437), 0)
end)

test('rows sum the items of each opening', function()
    local ns = newNs()
    ns.Chests.Loot(slots())
    local rows = ns.Chests.Rows('Realm')
    eq(#rows, 1); eq(rows[1].items, 4); eq(rows[1].copper, 157)
end)

test('the lock requirement comes from the tooltip, else from the Classic lock seed of the object or the lockbox', function()
    local ns = newNs()
    assert(loadfile('TitanGatheredForever/Data/LockSeed.lua'))('TitanGatheredForever', ns)
    eq(ns.LockSeed.objects[179487], 70)                      -- Waterlogged Footlocker
    eq(ns.LockSeed.items[4632], 1)                           -- Ornate Bronze Lockbox
    local skill, origin = ns.Chests.Requires({ objectID = 179487 })
    eq(skill, 70); eq(origin, 'classic')
    skill, origin = ns.Chests.Requires({ objectID = 179487, requires = 75 })
    eq(skill, 75); eq(origin, 'seen')
    eq(ns.Chests.Requires({ objectID = 3705 }), nil)         -- Barrel of Milk has no lock to pick
    _G.C_Container = { GetContainerNumSlots = function(bag) return bag == 0 and 2 or 0 end,
        GetContainerItemID = function(_, slot) return slot == 2 and 4632 or 2589 end }
    _G.C_Item = { GetItemNameByID = function(id) return id == 4632 and 'Ornate Bronze Lockbox' or 'Linen Cloth' end }
    ns.Chests.Sent('player', 'Ornate Bronze Lockbox', 'cast-9', 1804)
    ns.Chests.Cast('UNIT_SPELLCAST_SUCCEEDED', 'player', 'cast-9', 1804)
    local entry = list(ns)[1]
    eq(entry.itemID, 4632); eq((ns.Chests.Requires(entry)), 1)
    _G.C_Container, _G.C_Item = nil, nil
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if ok then print('PASS ' .. entry[1]) else failed = failed + 1; print('FAIL ' .. entry[1] .. ': ' .. tostring(err)) end
end
if failed > 0 then os.exit(1) end
