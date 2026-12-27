-- Gear upgrades: every slot can be searched (an empty one compares with nothing), and the main and off hand search
-- the weapon type the player picks from the types the character has learned.
local ns = { IsPublic = function(value) return value ~= 'secret' end }
Enum = {
    InventoryType = { IndexHoldableType = 23 },
    ItemClass = { Armor = 4, Weapon = 2 },
    ItemArmorSubclass = { Generic = 0, Cloth = 1, Leather = 2, Mail = 3, Plate = 4, Shield = 6, Libram = 7, Idol = 8, Totem = 9 },
    ItemWeaponSubclass = { Axe1H = 0, Axe2H = 1, Bows = 2, Guns = 3, Mace1H = 4, Mace2H = 5, Polearm = 6, Sword1H = 7,
        Sword2H = 8, Staff = 10, Unarmed = 13, Generic = 14, Dagger = 15, Thrown = 16, Crossbow = 18, Wand = 19 },
    AuctionHouseFilter = { UsableOnly = 2 }, AuctionHouseSortOrder = { Price = 0 },
}
assert(loadfile('TitanGatheredForever_EquipAssistant/Gear.lua'))('TitanGatheredForever_EquipAssistant', ns)
assert(loadfile('TitanGatheredForever_EquipAssistant/LiveSearch.lua'))('TitanGatheredForever_EquipAssistant', ns)
local gear, live = ns.EquipAssistant, ns.EquipAssistant.Live
local passed = 0
local function test(name, fn) fn(); passed = passed + 1; assert(name) end
local function item(equip, agility, kind)
    return { equip = equip, kind = kind, itemID = 1, usable = true, required = 10,
        stats = { agility = agility, stamina = 0, strength = 0, intellect = 0, spirit = 0, armor = 0, dps = 0, ap = 0, rap = 0, spell = 0 } }
end
local function values(list) local out = {} for _, entry in ipairs(list) do out[#out + 1] = entry.value end return table.concat(out, ',') end
local rogue = { level = 28, class = 'ROGUE', dualWield = true }
-- The rogue of the owner's saved file: one-handed axes, maces and swords, daggers, fist weapons, guns, thrown.
local known = { axe1 = true, mace1 = true, sword1 = true, dagger = true, fist = true, gun = true, thrown = true }

test('an empty slot is read as an item with nothing on it', function()
    GetInventoryItemID = function(_, slot) return slot == 5 and 100 or nil end
    GetInventoryItemLink = function(_, slot) return slot == 5 and 'item:100' or nil end
    local saved = gear.Client.Item
    gear.Client.Item = function() return item('INVTYPE_CHEST', 5) end
    local equipped = gear.Client.Equipped()
    gear.Client.Item = saved
    assert(equipped[1] and equipped[1].empty, 'Head with nothing on it')
    assert(equipped[1].stats.agility == 0 and equipped[1].stats.dps == 0)
    assert(equipped[2].empty and equipped[13].empty and equipped[14].empty, 'Neck and trinkets too')
    assert(not equipped[5].empty, 'the worn chest stays')
end)

test('any helmet is an upgrade over an empty Head', function()
    local row = gear.Evaluate(item('INVTYPE_HEAD', 3), { [1] = gear.Empty() }, rogue, 'agility', 1, 100)
    assert(row and row.gain == 3 and row.before == 0)
end)

test('the main hand offers the learned one- and two-handed types', function()
    assert(values(gear.WeaponChoices(16, known, rogue)) == 'axe1,mace1,sword1,dagger,fist', values(gear.WeaponChoices(16, known, rogue)))
    local warrior = { axe1 = true, axe2 = true, sword1 = true, sword2 = true, polearm = true, shield = true }
    assert(values(gear.WeaponChoices(16, warrior, { dualWield = false })) == 'axe1,axe2,sword1,sword2,polearm')
end)

test('the off hand offers one-handed types only with dual wield, shields when learned, held items always', function()
    assert(values(gear.WeaponChoices(17, known, rogue)) == 'axe1,mace1,sword1,dagger,fist,held')
    assert(values(gear.WeaponChoices(17, { sword1 = true, shield = true }, { dualWield = false })) == 'shield,held')
end)

test('the ranged slot offers the learned bows, crossbows, guns, thrown and wands, and the class relic', function()
    assert(values(gear.WeaponChoices(18, known, rogue)) == 'gun,thrown', values(gear.WeaponChoices(18, known, rogue)))
    assert(values(gear.WeaponChoices(18, { staff = true, wand = true }, { class = 'MAGE' })) == 'wand')
    assert(values(gear.WeaponChoices(18, {}, { class = 'PALADIN' })) == 'libram')
    assert(values(gear.WeaponChoices(18, {}, { class = 'DRUID' })) == 'idol')
    assert(values(gear.WeaponChoices(18, { bow = true }, { class = 'SHAMAN' })) == 'bow,totem')
    local thrown = item('INVTYPE_THROWN', 2, '2:16')
    assert(gear.WantedKinds(18, 'match', thrown, known, rogue)['2:16'], 'like the worn one')
    local kinds = gear.WantedKinds(18, 'gun', thrown, known, rogue)
    assert(kinds['2:3'] and not kinds['2:16'], 'guns')
    kinds = gear.WantedKinds(18, 'any', thrown, known, rogue)
    assert(kinds['2:3'] and kinds['2:16'] and not kinds['2:2'], 'every learned ranged type')
    kinds = gear.WantedKinds(18, 'match', gear.Empty(), known, rogue)
    assert(kinds['2:3'] and kinds['2:16'], 'an empty ranged slot: every learned type')
    local query = live.Query(18, nil, { ['2:3'] = true })
    assert(#query.itemClassFilters == 1 and query.itemClassFilters[1].subClassID == 3)
end)

test('wands count as learned with the Wands spell or for a caster class', function()
    ns.WeaponMasters = { KnownSkills = function() return { staff = true } end }
    IsSpellKnown = function(id) return id == 5009 end
    assert(gear.Client.KnownWeapons().wand == true, 'the Wands spell')
    IsSpellKnown = function() return false end
    UnitClass = function() return 'Priest', 'PRIEST' end
    assert(gear.Client.KnownWeapons().wand == true, 'a priest always has wands')
    UnitClass = function() return 'Rogue', 'ROGUE' end
    assert(gear.Client.KnownWeapons().wand == false)
    ns.WeaponMasters, IsSpellKnown, UnitClass = nil, nil, nil
end)

test('the chosen type decides which weapons are searched and compared', function()
    local dagger = item('INVTYPE_WEAPON', 2, '2:15')
    local equipped = { [16] = dagger, [17] = item('INVTYPE_WEAPON', 1, '2:15') }
    local kinds = gear.WantedKinds(16, 'match', dagger, known, rogue)
    assert(kinds['2:15'] and not kinds['2:7'], 'like the worn one: daggers')
    -- A tool (Miscellaneous: skinning knife, mining pick) or a fishing pole names no weapon type: like an empty hand.
    for _, tool in ipairs({ item('INVTYPE_WEAPON', 0, '2:14'), item('INVTYPE_2HWEAPON', 0, '2:20') }) do
        assert(gear.IsTool(tool), 'a tool')
        local toolKinds = gear.WantedKinds(16, 'match', tool, known, rogue)
        assert(toolKinds and toolKinds['2:15'] and toolKinds['2:7'] and not toolKinds['2:14'], 'like the worn tool: every learned type')
        local toolRow = gear.Evaluate(item('INVTYPE_WEAPON', 3, '2:15'), { [16] = tool }, rogue, 'agility', 16, 100, nil, 'match', toolKinds)
        assert(toolRow and toolRow.gain == 3, 'a dagger replaces the tool')
    end
    assert(not gear.IsTool(dagger) and not gear.IsTool(gear.Empty()))
    kinds = gear.WantedKinds(16, 'sword1', dagger, known, rogue)
    assert(kinds['2:7'] and not kinds['2:15'], 'swords')
    local sword = item('INVTYPE_WEAPON', 6, '2:7')
    assert(not gear.Evaluate(sword, equipped, rogue, 'agility', 16, 100, nil, 'match'), 'without a choice: daggers only')
    local row = gear.Evaluate(sword, equipped, rogue, 'agility', 16, 100, nil, 'match', kinds)
    assert(row and row.slot == 16 and row.gain == 4, 'a sword replaces the dagger')
    kinds = gear.WantedKinds(16, 'any', dagger, known, rogue)
    assert(kinds['2:15'] and kinds['2:7'] and kinds['2:0'] and kinds['2:4'] and kinds['2:13'] and not kinds['2:8'])
    kinds = gear.WantedKinds(16, 'match', gear.Empty(), known, rogue)
    assert(kinds['2:15'] and kinds['2:7'], 'an empty hand: every learned type')
    kinds = gear.WantedKinds(17, 'held', dagger, known, rogue)
    assert(kinds['4:0'] and not kinds['2:15'])
    assert(gear.WantedKinds(17, 'sword2', dagger, known, rogue) == nil or gear.WantedKinds(17, 'sword2', dagger, known, rogue)['2:15'],
        'a type that is not offered falls back to the worn one')
end)

test('the search asks for every chosen type, a held item by its inventory type', function()
    local query = live.Query(16, nil, { ['2:15'] = true, ['2:7'] = true })
    assert(#query.itemClassFilters == 2)
    local asked = {}
    for _, filter in ipairs(query.itemClassFilters) do asked[filter.classID .. ':' .. filter.subClassID] = true end
    assert(asked['2:7'] and asked['2:15'], 'both types')
    query = live.Query(17, nil, { ['4:0'] = true, ['4:6'] = true })
    local held
    for _, filter in ipairs(query.itemClassFilters) do if filter.subClassID == 0 then held = filter end end
    assert(held and held.classID == 4 and held.inventoryType == 23, 'held in off hand, not every necklace')
    assert(#live.Query(16, nil, '2:15').itemClassFilters == 1, 'one kind as text still works')
end)

test('a changed weapon choice does not continue the old search', function()
    live.continuation = { slot = 16, stat = 'damage', ahead = 0, kindsKey = '2:15', snapshot = { armorChoice = 'match' } }
    assert(live.CanContinue(16, 'damage', 'match', 0, '2:15'))
    assert(not live.CanContinue(16, 'damage', 'match', 0, '2:7'))
    assert(gear.KindsKey({ ['2:7'] = true, ['2:15'] = true }) == '2:15,2:7')
    live.continuation = nil
end)

print('PASS ' .. passed .. ' Equip Assistant slot and weapon type checks')
