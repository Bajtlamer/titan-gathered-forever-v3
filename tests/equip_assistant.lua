local ns = { IsPublic = function(value) return value ~= 'secret' end }
assert(loadfile('TitanGatheredForever_EquipAssistant/Gear.lua'))('TitanGatheredForever_EquipAssistant', ns)
local gear = ns.EquipAssistant
local function item(equip, agility, stamina, itemID)
    return {
        equip = equip, itemID = itemID or 1, usable = true, required = 10,
        stats = { agility = agility, stamina = stamina, strength = 0, intellect = 0, spirit = 0, armor = 0, dps = 0, ap = 0, rap = 0, spell = 0 },
    }
end
local character = { level = 30, dualWield = true }
local head = item('INVTYPE_HEAD', 8, 4)
local better = item('INVTYPE_HEAD', 12, 4)
local row = gear.Evaluate(better, {[1] = head}, character, 'agility', nil, 500)
assert(row and row.delta.agility == 4 and row.before == 8 and row.after == 12 and row.price == 500)
assert(gear.Evaluate(better, {[1] = head}, character, nil).gain == 4)
assert(not gear.Evaluate(head, {[1] = head}, character, 'agility'))
assert(not gear.Evaluate(better, {[1] = head}, character, 'agility', 10))
assert(not gear.Evaluate(better, {}, character, 'agility'))

local zeroAgility = item('INVTYPE_HEAD', 0, 40)
assert(not gear.Evaluate(zeroAgility, {[1] = head}, character, 'agility'))
assert(not gear.Evaluate(zeroAgility, {[1] = item('INVTYPE_HEAD', -5, 0)}, character, 'agility'))
assert(gear.Evaluate(zeroAgility, {[1] = head}, character, 'stamina').gain == 36)

-- Respect the stricter level reported by the auction group or the exact item.
assert(not gear.Evaluate(better, {[1] = head}, character, 'agility', 1, 500, 31))
assert(gear.Evaluate(better, {[1] = head}, character, 'agility', 1, 500, 30).required == 30)
better.required = 31
assert(not gear.Evaluate(better, {[1] = head}, character, 'agility', 1, 500, 20))
better.required = 10

better.stats.stamina = 3
assert(gear.Evaluate(better, {[1] = head}, character, 'agility'))
assert(not gear.Evaluate(better, {[1] = head}, character, nil))
better.stats.stamina = 4
better.stats.armor = nil
local missing
row, missing = gear.Evaluate(better, {[1] = head}, character, nil)
assert(not row and missing)
assert(gear.Evaluate(better, {[1] = head}, character, 'agility'))
better.required = 31
assert(not gear.Evaluate(better, {[1] = head}, character, 'agility'))
better.required, better.usable = 10, false
assert(not gear.Evaluate(better, {[1] = head}, character, 'agility'))

local equippedChest = item('INVTYPE_CHEST', 8, 8)
local leatherChest = item('INVTYPE_CHEST', 12, 8)
local clothRobe = item('INVTYPE_ROBE', 15, 8)
equippedChest.armor, leatherChest.armor, clothRobe.armor = 'Leather', 'Leather', 'Cloth'
assert(gear.Evaluate(leatherChest, {[5] = equippedChest}, character, 'agility', 5, 500, 20, 'match').gain == 4)
assert(not gear.Evaluate(clothRobe, {[5] = equippedChest}, character, 'agility', 5, 500, 20, 'match'))
assert(gear.Evaluate(clothRobe, {[5] = equippedChest}, character, 'agility', 5, 500, 20, 'any').gain == 7)
assert(gear.Evaluate(clothRobe, {[5] = equippedChest}, character, 'agility', 5, 500, 20, 'Cloth').gain == 7)
assert(not gear.Evaluate(clothRobe, {[5] = equippedChest}, character, 'agility', 5, 500, 31, 'Cloth'))

local weaker = item('INVTYPE_FINGER', 3, 0, 20)
local stronger = item('INVTYPE_FINGER', 9, 0, 21)
local ring = item('INVTYPE_FINGER', 10, 0, 21)
assert(gear.Evaluate(ring, {[11] = weaker, [12] = stronger}, character, 'agility').slot == 11)
ring.unique = true
assert(gear.Evaluate(ring, {[11] = weaker, [12] = stronger}, character, 'agility').slot == 12)
ring.unique, ring.category, ring.limit = false, 9, 1
stronger.category = 9
assert(gear.Evaluate(ring, {[11] = weaker, [12] = stronger}, character, 'agility').slot == 12)
assert(not gear.Evaluate(ring, {[11] = weaker, [12] = false}, character, 'agility'))

local sword, shield = item('INVTYPE_WEAPON', 7, 0), item('INVTYPE_SHIELD', 4, 0)
local weapon = item('INVTYPE_2HWEAPON', 10, 0)
assert(not gear.Evaluate(weapon, {[16] = sword, [17] = shield}, character, 'agility'))
weapon.stats.agility = 13
row = gear.Evaluate(weapon, {[16] = sword, [17] = shield}, character, 'agility')
assert(row and row.gain == 2 and row.extra == shield and row.before == 11)
local offhand = item('INVTYPE_WEAPONOFFHAND', 9, 0)
assert(not gear.Evaluate(offhand, {[16] = sword, [17] = shield}, {level = 30, dualWield = false}, 'agility'))
assert(not gear.Evaluate(offhand, {[16] = weapon, [17] = shield}, character, 'agility'))
assert(gear.Evaluate(offhand, {[16] = sword, [17] = shield}, character, 'agility').slot == 17)


-- One damage score: weapon DPS plus attack power / 14 by the class rules of Titan Approx DPS; spell damage for casters.
local function gearItem(equip, kind, fields)
    local stats = { agility = 0, stamina = 0, strength = 0, intellect = 0, spirit = 0, armor = 0, dps = 0, ap = 0, rap = 0, spell = 0 }
    for key, value in pairs(fields or {}) do stats[key] = value end
    return { equip = equip, kind = kind, itemID = 1, usable = true, required = 10, stats = stats }
end
local function near(a, b) return math.abs(a - b) < 0.001 end
local rogue = { level = 30, class = 'ROGUE', dualWield = true }
local worn = gearItem('INVTYPE_SHOULDER', '4:2', { stamina = 5 })
local function score(candidate, equipped, who, slot) return gear.Evaluate(candidate, equipped, who, 'damage', slot, 100, nil, 'match') end
local r = score(gearItem('INVTYPE_SHOULDER', '4:2', { agility = 5 }), { [3] = worn }, rogue, 3)
assert(r and near(r.gain, 5 / 14), 'rogue: Agility is attack power')
assert(r.delta.stamina == -5 and r.delta.agility == 5, 'the trade-off is kept for the tooltip')
assert(near(score(gearItem('INVTYPE_SHOULDER', '4:2', { ap = 14 }), { [3] = worn }, rogue, 3).gain, 1))
assert(not score(gearItem('INVTYPE_SHOULDER', '4:2', { stamina = 12 }), { [3] = worn }, rogue, 3), 'Stamina adds no damage')
local dagger = gearItem('INVTYPE_WEAPON', '2:15', { dps = 10 })
r = score(gearItem('INVTYPE_WEAPON', '2:15', { dps = 12, agility = 2 }), { [16] = dagger, [17] = dagger }, rogue, 16)
assert(r and near(r.gain, 2 + 2 / 14), 'main hand: weapon DPS in full')
assert(not score(gearItem('INVTYPE_WEAPON', '2:7', { dps = 20 }), { [16] = dagger, [17] = dagger }, rogue, 16), 'same weapon type only')
r = score(gearItem('INVTYPE_WEAPON', '2:15', { dps = 12 }), { [16] = dagger, [17] = dagger }, rogue, 17)
assert(r and near(r.gain, 1), 'off hand: weapon DPS counts half')
local warrior = { level = 30, class = 'WARRIOR', dualWield = false }
assert(near(score(gearItem('INVTYPE_SHOULDER', '4:4', { strength = 7 }), { [3] = gearItem('INVTYPE_SHOULDER', '4:4') }, warrior, 3).gain, 1))
local hunter = { level = 30, class = 'HUNTER', dualWield = true }
local bow = gearItem('INVTYPE_RANGED', '2:2', { dps = 8 })
assert(near(score(gearItem('INVTYPE_RANGED', '2:2', { dps = 11, agility = 1 }), { [18] = bow }, hunter, 18).gain, 3 + 2 / 14))
assert(near(score(gearItem('INVTYPE_SHOULDER', '4:3', { agility = 7 }), { [3] = gearItem('INVTYPE_SHOULDER', '4:3') }, hunter, 3).gain, 1))
local mage = { level = 30, class = 'MAGE', dualWield = false }
local robe = gearItem('INVTYPE_ROBE', '4:1')
assert(score(gearItem('INVTYPE_ROBE', '4:1', { spell = 10 }), { [5] = robe }, mage, 5).gain == 10, 'casters: spell damage')
assert(not score(gearItem('INVTYPE_ROBE', '4:1', { agility = 10 }), { [5] = robe }, mage, 5))
local wand = gearItem('INVTYPE_RANGEDRIGHT', '2:19', { dps = 9 })
assert(score(gearItem('INVTYPE_RANGEDRIGHT', '2:19', { dps = 12 }), { [18] = wand }, mage, 18).gain == 3, 'wand DPS')
local unreadable = gearItem('INVTYPE_SHOULDER', '4:2'); unreadable.stats.ap = nil
local none, unknownScore = score(unreadable, { [3] = worn }, rogue, 3)
assert(not none and unknownScore, 'an unreadable damage stat is unknown, not zero')
-- A weapon is an upgrade only with at least the weapon DPS of the one worn; then its stats count (owner, 2026-12-20).
local priest = { level = 18, class = 'PRIEST', dualWield = false }
local stave = gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 11.9, spell = 18 })
local function byStat(candidate, equipped, who, slot, stat, focus) return gear.Evaluate(candidate, equipped, who, stat, slot, 100, nil, 'any', nil, focus) end
-- The minimum weapon DPS holds for melee damage: Melee in Options, or Auto for a class that is not a spell caster.
assert(not byStat(gearItem('INVTYPE_WEAPONMAINHAND', '2:4', { dps = 7.3, intellect = 1, spell = 18 }), { [16] = stave }, priest, 16, 'intellect', 'melee'),
    'a weapon below the worn weapon DPS is no upgrade, whatever its stats')
assert(byStat(gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 11.9, intellect = 2, spell = 18 }), { [16] = stave }, priest, 16, 'intellect', 'melee').gain == 2,
    'the same weapon DPS is the minimum, then the stat counts')
assert(byStat(gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 14, intellect = 1, spell = 18 }), { [16] = stave }, priest, 16, 'spirit', 'melee') == nil,
    'with enough DPS the stat chosen in Options must still rise')
local unreadableDPS = gearItem('INVTYPE_2HWEAPON', '2:10', { intellect = 3 }); unreadableDPS.stats.dps = nil
local _, dpsUnknown = byStat(unreadableDPS, { [16] = stave }, priest, 16, 'intellect', 'melee')
assert(dpsUnknown, 'an unreadable weapon DPS is unknown, not zero')
assert(not score(gearItem('INVTYPE_WEAPON', '2:15', { dps = 9, ap = 42 }), { [16] = dagger, [17] = dagger }, rogue, 16),
    'melee: a weapon with less DPS is out even when attack power lifts the damage score')
assert(score(gearItem('INVTYPE_WEAPON', '2:15', { dps = 10, ap = 14 }), { [16] = dagger, [17] = dagger }, rogue, 16),
    'melee: the same DPS with more attack power is an upgrade')
local orb = gearItem('INVTYPE_HOLDABLE', '4:0', { intellect = 1 })
assert(byStat(gearItem('INVTYPE_HOLDABLE', '4:0', { intellect = 3 }), { [16] = gearItem('INVTYPE_WEAPONMAINHAND', '2:4', { dps = 7 }), [17] = orb }, priest, 17, 'intellect').gain == 2,
    'an off-hand item without DPS is not a weapon: stats only')
assert(byStat(gearItem('INVTYPE_WEAPONMAINHAND', '2:4', { dps = 5, intellect = 1 }), { [16] = gear.Empty() }, priest, 16, 'intellect'),
    'an empty hand takes any weapon')
assert(byStat(gearItem('INVTYPE_HEAD', '4:1', { intellect = 1 }), { [1] = gearItem('INVTYPE_HEAD', '4:1', { spirit = 3 }) }, priest, 1, 'intellect'),
    'other slots: no weapon DPS, the stat decides (other stats such as Spirit may drop)')
-- Every item is checked on the damage stats before it is offered: spell power for casters, attack power for melee
-- classes, ranged attack power for hunters must not go down, in any slot (owner, 2026-12-20).
local sp = function(n, more) local f = { spell = n }; for k, v in pairs(more or {}) do f[k] = v end; return f end
assert(not byStat(gearItem('INVTYPE_2HWEAPON', '2:10', sp(0, { dps = 12, spirit = 4 })), { [16] = stave }, priest, 16, 'spirit'),
    'a caster weapon that loses spell power without more Intellect is not offered')
assert(byStat(gearItem('INVTYPE_2HWEAPON', '2:10', sp(18, { dps = 12, intellect = 1 })), { [16] = stave }, priest, 16, 'intellect').gain == 1,
    'the same spell power and more Intellect is an upgrade')
local ring = gearItem('INVTYPE_FINGER', '4:0', sp(5))
assert(not byStat(gearItem('INVTYPE_FINGER', '4:0', sp(0, { intellect = 2 })), { [11] = ring, [12] = ring }, priest, 11, 'intellect'),
    'other slots too: a ring losing spell power is not offered')
local apRing = gearItem('INVTYPE_FINGER', '4:0', { ap = 10 })
assert(not gear.Evaluate(gearItem('INVTYPE_FINGER', '4:0', { agility = 8 }), { [11] = apRing, [12] = apRing }, rogue, 'damage', 11, 100, nil, 'any'),
    'melee: losing attack power is not offset by Agility')
assert(not gear.Evaluate(gearItem('INVTYPE_FINGER', '4:0', { stamina = 8 }), { [11] = apRing, [12] = apRing }, rogue, 'stamina', 11, 100, nil, 'any'),
    'melee with Stamina chosen in Options: attack power must still not drop')
local rapCloak = gearItem('INVTYPE_CLOAK', '4:1', { rap = 12 })
assert(not gear.Evaluate(gearItem('INVTYPE_CLOAK', '4:1', { agility = 3 }), { [15] = rapCloak }, hunter, 'agility', 15, 100, nil, 'any'),
    'hunters: ranged attack power must not drop')
local blind = gearItem('INVTYPE_FINGER', '4:0', { intellect = 2 }); blind.stats.spell = nil
local noRow, spellUnknown = byStat(blind, { [11] = ring, [12] = ring }, priest, 11, 'intellect')
assert(not noRow and spellUnknown, 'an unreadable spell power is unknown, not zero')
-- Why an item is no upgrade, for the empty list: the check closest to passing.
local function why(...) return select(3, gear.Evaluate(...)) end
assert(why(gearItem('INVTYPE_WEAPONMAINHAND', '2:4', { dps = 7.3, intellect = 1 }), { [16] = stave }, priest, 'intellect', 16, 100, nil, 'any', nil, 'melee') == 'dps')
assert(why(gearItem('INVTYPE_WEAPONMAINHAND', '2:4', { dps = 7.3, spirit = 1 }), { [16] = stave }, priest, 'intellect', 16, 100, nil, 'any') == 'power',
    'Auto for a priest: no DPS minimum, the lost spell power is the reason')
assert(why(gearItem('INVTYPE_WEAPONMAINHAND', '2:4', { dps = 14, strength = 3 }), { [16] = stave }, priest, 'intellect', 16, 100, nil, 'any') == 'power')
assert(why(gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 14, spell = 18 }), { [16] = stave }, priest, 'intellect', 16, 100, nil, 'any') == 'stat')
local tooHigh = gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 14, spell = 30, intellect = 5 }); tooHigh.required = 25
assert(why(tooHigh, { [16] = stave }, priest, 'intellect', 16, 100, nil, 'any') == 'level')
local unusable = gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 14, spell = 30, intellect = 5 }); unusable.usable = false
assert(why(unusable, { [16] = stave }, priest, 'intellect', 16, 100, nil, 'any') == 'usable')
assert(why(gearItem('INVTYPE_2HWEAPON', '2:7', { dps = 14, spell = 30, intellect = 5 }), { [16] = stave }, priest, 'intellect', 16, 100, nil, 'any', { ['2:10'] = true }) == 'type')
assert(why(gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 14, spell = 30, intellect = 5 }), { [16] = stave }, priest, 'intellect', 16, 100, nil, 'any') == nil,
    'an upgrade has no reason')
-- Damage from (Options): Auto by class, Melee (weapon DPS and attack power) or Spells (spell power, then Intellect).
assert(gear.Focus(priest) == 'spells' and gear.Focus(rogue) == 'melee' and gear.Focus(priest, 'melee') == 'melee' and gear.Focus(rogue, 'spells') == 'spells')
-- Auto guesses from the worn weapons (main hand and off hand) and falls back to the class (owner, 2026-12-27).
local paladin = { level = 20, class = 'PALADIN' }
assert(gear.WeaponFocus({ [16] = gearItem('INVTYPE_2HWEAPON', '2:10', { spell = 6 }) }, paladin) == 'spells', 'spell power on the weapon: spells')
assert(gear.WeaponFocus({ [16] = gearItem('INVTYPE_WEAPONMAINHAND', '2:4', { intellect = 4, strength = 1 }), [17] = gearItem('INVTYPE_HOLDABLE', '4:0', { intellect = 3 }) }, paladin) == 'spells',
    'more Intellect than Strength and Agility on the weapon and the off-hand item: spells')
assert(gear.WeaponFocus({ [16] = gearItem('INVTYPE_2HWEAPON', '2:1', { strength = 5, intellect = 2 }) }, priest) == 'melee', 'Strength on the weapon: melee, even for a priest')
assert(gear.WeaponFocus({ [16] = gearItem('INVTYPE_2HWEAPON', '2:1', { ap = 10 }) }, priest) == 'melee', 'attack power on the weapon: melee')
assert(gear.WeaponFocus({ [16] = gearItem('INVTYPE_2HWEAPON', '2:1', { stamina = 5 }) }, priest) == nil, 'a weapon without either says nothing')
assert(gear.WeaponFocus({ [16] = gear.Empty() }, priest) == nil and gear.WeaponFocus({ [16] = false }, priest) == nil, 'an empty or unreadable hand says nothing')
assert(gear.WeaponFocus({ [16] = gearItem('INVTYPE_2HWEAPON', '2:8', { intellect = 6 }) }, hunter) == nil, 'a hunter stays on ranged damage')
local guessed = { level = 20, class = 'PALADIN', weaponFocus = 'spells' }
assert(gear.Focus(guessed) == 'spells' and select(2, gear.Focus(guessed)) == 'weapon', 'Auto follows the worn weapon')
assert(gear.Focus(guessed, 'melee') == 'melee', 'the choice in Options always wins')
assert(gear.Focus(paladin) == 'melee' and select(2, gear.Focus(paladin)) == 'class', 'no guess: by class')
assert(gear.SearchStat(guessed, 16) == 'spell', 'a paladin with a spell weapon is ranked by spell power')
do
    local saved = { UnitClass, UnitLevel, CanDualWield }
    UnitClass, UnitLevel, CanDualWield = function() return 'Paladin', 'PALADIN' end, function() return 20 end, function() return false end
    local who = gear.Client.Character({ [16] = gearItem('INVTYPE_2HWEAPON', '2:10', { spell = 6 }) })
    assert(who.class == 'PALADIN' and who.weaponFocus == 'spells', 'the character carries the guess from the worn weapons')
    UnitClass, UnitLevel, CanDualWield = saved[1], saved[2], saved[3]
end
assert(gear.SearchStat(priest, 16, nil, 'spells') == 'spell' and gear.SearchStat(priest, 5, nil, 'spells') == 'spell', 'Spells ranks every slot by spell power')
assert(gear.SearchStat(priest, 16, nil, 'melee') == 'damage' and gear.SearchStat(priest, 5, nil, 'melee') == 'intellect', 'Melee: the weapon by damage, the rest by the primary stat')
assert(gear.SearchStat(priest, 16, 'stamina', 'spells') == 'stamina', 'a stat chosen in Options still decides the ranking')
assert(gear.SearchStat(priest, 16) == 'spell' and gear.SearchStat(priest, 5) == 'spell' and gear.SearchStat(mage, 1) == 'spell',
    'Auto for a spell caster ranks by spell power, as Spells does (owner, 2026-12-20)')
assert(gear.SearchStat(priest, 18) == 'damage', 'Auto for a caster: the wand slot is still ranked by wand DPS')
assert(gear.SearchStat(rogue, 1) == 'agility', 'Auto for a melee class: the primary stat')
assert(gear.PowerStat(priest, 'melee') == 'ap' and gear.PowerStat(rogue, 'spells') == 'spell' and gear.PowerStat(priest) == 'spell')
local function focused(candidate, equipped, who, slot, stat, focus) return gear.Evaluate(candidate, equipped, who, stat, slot, 100, nil, 'any', nil, focus) end
r = focused(gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 6, spell = 22 }), { [16] = stave }, priest, 16, 'spell', 'spells')
assert(r and near(r.gain, 4) and gear.FormatGain('spell', r.gain, r) == '+4 spell power', 'Spells: no DPS floor, more spell power wins')
r = focused(gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 6, spell = 18, intellect = 2 }), { [16] = stave }, priest, 16, 'spell', 'spells')
assert(r and gear.FormatGain('spell', r.gain, r) == '+2 Intellect', 'Spells: the same spell power and more Intellect')
assert(not focused(gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 20, spell = 18 }), { [16] = stave }, priest, 16, 'spell', 'spells'), 'Spells: DPS alone is nothing')
r = focused(gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 14, strength = 3 }), { [16] = gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 11.9 }) }, priest, 16, 'damage', 'melee')
assert(r and near(r.gain, 2.1 + 3 / 14), 'Melee for a priest: weapon DPS plus 1 attack power per Strength')
assert(not focused(gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 14, strength = 3 }), { [16] = stave }, priest, 16, 'damage', 'spells') , 'the damage score is not offered with Spells')

-- No item lowers spell power, weapons included: Intellect does not make up for it (owner, 2026-12-27, after the live
-- list offered 60 weapons that each lost all 18 spell power of the staff).
local intWeapon = gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 9, spell = 10, intellect = 5 })
local _, _, tradeWhy = gear.Evaluate(intWeapon, { [16] = stave }, priest, 'spell', 16, 100, nil, 'any')
assert(tradeWhy == 'power', 'a weapon trading spell power for Intellect is not offered')
assert(not gear.Evaluate(intWeapon, { [16] = stave }, priest, 'intellect', 16, 100, nil, 'any'), 'nor with Intellect chosen in Options')
r = gear.Evaluate(gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 9, spell = 21, intellect = 2 }), { [16] = stave }, priest, 'spell', 16, 100, nil, 'any')
r.stat = 'spell'; local short = gear.ShortGain(r)
assert(#short == 2 and short[1].text == '+3 SP' and short[1].up and short[2].text == '+2 Int' and short[2].up,
    'the Gain column in short words')
short = gear.ShortGain({ stat = 'agility', gain = 4 })
assert(#short == 1 and short[1].text == '+4 Agility', 'other stats as before')

-- Only the chosen weapon against the worn one: no off-hand item is added (owner, 2026-12-27).
local smasher = gearItem('INVTYPE_WEAPONMAINHAND', '2:4', { dps = 14, strength = 3, stamina = 3 })
local r1, _, smasherWhy = gear.Evaluate(smasher, { [16] = stave }, priest, 'intellect', 16, 500, nil, 'any')
assert(not r1 and smasherWhy == 'power', 'a one-hand weapon against the staff alone')
local slowMace = gearItem('INVTYPE_WEAPONMAINHAND', '2:4', { dps = 8, spell = 12 })
local _, _, why = gear.Evaluate(slowMace, { [16] = stave }, priest, 'intellect', 16, 500, nil, 'any', nil, 'melee')
assert(why == 'dps', 'Melee: a weapon below the worn DPS')
r = gear.Evaluate(gearItem('INVTYPE_2HWEAPON', '2:10', { dps = 6, spell = 18, intellect = 3 }), { [16] = stave }, priest, 'intellect', 16, 500, nil, 'any')
assert(r and r.gain == 3, 'Auto for a spell caster: no minimum weapon DPS (owner rule)')
local twoHander = gearItem('INVTYPE_2HWEAPON', '2:1', { dps = 15 })
r = score(gearItem('INVTYPE_WEAPON', '2:15', { dps = 15 }), { [16] = twoHander }, rogue, 16)
assert(not r, 'a rogue: the same DPS in one hand alone adds nothing')

-- What the search compares, from the class and the slot: DPS only where the weapon's own DPS counts, the class's primary
-- stat everywhere else (armor, neck, rings, trinkets, back, a weapon that counts only for its stats).
local function searches(who, slot, expected) assert(gear.SearchStat(who, slot) == expected, who.class .. ' slot ' .. slot .. ': ' .. tostring(gear.SearchStat(who, slot))) end
searches(rogue, 5, 'agility'); searches(rogue, 10, 'agility'); searches(rogue, 11, 'agility')
searches(rogue, 16, 'damage'); searches(rogue, 17, 'damage'); searches(rogue, 18, 'agility')
searches(warrior, 5, 'strength'); searches(warrior, 16, 'damage'); searches(warrior, 18, 'strength')
searches({ class = 'PALADIN' }, 1, 'strength'); searches({ class = 'SHAMAN' }, 1, 'strength'); searches({ class = 'DRUID' }, 1, 'strength')
searches(hunter, 5, 'agility'); searches(hunter, 16, 'agility'); searches(hunter, 18, 'damage')
-- A spell caster: spell power (then Intellect), the wand by wand DPS.
searches(mage, 5, 'spell'); searches(mage, 16, 'spell'); searches(mage, 18, 'damage')
searches({ class = 'PRIEST' }, 5, 'spell'); searches({ class = 'WARLOCK' }, 5, 'spell')
assert(gear.SearchStat({}, 5) == nil, 'no class yet, no search')
-- A preferred stat set in the options replaces the automatic one in every slot, weapons included; auto keeps it.
assert(gear.SearchStat(rogue, 5, 'stamina') == 'stamina' and gear.SearchStat(rogue, 16, 'stamina') == 'stamina')
assert(gear.SearchStat(rogue, 16, 'auto') == 'damage' and gear.SearchStat(rogue, 5, 'auto') == 'agility')
assert(gear.SearchStat(mage, 5, 'spirit') == 'spirit' and gear.SearchStat({}, 5, 'stamina') == 'stamina')
assert(gear.SearchStat(rogue, 5, 'armor') == 'agility', 'only the offered stats override')

-- What an upgrade does to the character, against the character's current totals (the Titan Approx DPS rules:
-- 10 health per Stamina and 15 mana per Intellect above the first 20 points, attack power by class).
local function effects(who, candidate, current, slot, totals)
    local list = {}
    for _, entry in ipairs(gear.Effects({ item = candidate, current = current, slot = slot }, who, totals)) do list[entry.key] = entry end
    return list
end
local totals = { stamina = 60, health = 800, ap = 200, dps = 40, armor = 1000, spirit = 30, intellect = 20 }
local e = effects(rogue, gearItem('INVTYPE_CHEST', '4:2', { agility = 8, stamina = 2, armor = 110 }),
    gearItem('INVTYPE_CHEST', '4:2', { agility = 5, stamina = 6, armor = 100 }), 5, totals)
assert(near(e.damage.amount, 3 / 14) and near(e.damage.percent, 3 / 14 / 40 * 100), 'DPS and its share of your DPS')
assert(e.ap.amount == 3 and near(e.ap.percent, 1.5) and e.ap.label == 'Attack power')
assert(e.health.amount == -40 and near(e.health.percent, -5), 'four Stamina less is 40 health less')
assert(e.armor.amount == 10 and near(e.armor.percent, 1))
assert(not e.mana and not e.spirit and not e.spell, 'no mana for a rogue, nothing unchanged')
assert(e.damage.label == 'Melee damage' and e.rap.amount == 6 and e.rap.percent == nil, 'a rogue: 2 ranged attack power per Agility')
assert(not e.rangedDamage, 'no ranged weapon read: no ranged DPS')
e = effects(rogue, gearItem('INVTYPE_CHEST', '4:2', { agility = 8 }), gearItem('INVTYPE_CHEST', '4:2', { agility = 5 }), 5,
    { rap = 100, rangedDps = 10 })
assert(near(e.rangedDamage.amount, 6 / 14) and near(e.rangedDamage.percent, 6 / 14 / 10 * 100) and e.rangedDamage.label == 'Ranged damage')
assert(near(e.rap.percent, 6))
-- Every class by the table of Titan Approx DPS (ref-item-stat-effects.md).
e = effects(warrior, gearItem('INVTYPE_CHEST', '4:4', { agility = 5, strength = 3 }), gearItem('INVTYPE_CHEST', '4:4'), 5, {})
assert(e.ap.amount == 6 and e.rap.amount == 10, 'a warrior: 2 melee attack power per Strength, 2 ranged per Agility')
local paladin = { level = 30, class = 'PALADIN' }
e = effects(paladin, gearItem('INVTYPE_CHEST', '4:4', { agility = 5 }), gearItem('INVTYPE_CHEST', '4:4'), 5, {})
assert(not e.ap and not e.rap, 'a paladin gets no attack power from Agility')
local druid = { level = 30, class = 'DRUID' }
e = effects(druid, gearItem('INVTYPE_CHEST', '4:2', { agility = 4 }), gearItem('INVTYPE_CHEST', '4:2'), 5, { catForm = true })
assert(e.ap and e.ap.amount == 4, 'a druid in Cat Form: 1 attack power per Agility')
e = effects(druid, gearItem('INVTYPE_CHEST', '4:2', { agility = 4 }), gearItem('INVTYPE_CHEST', '4:2'), 5, { catForm = false })
assert(not e.ap, 'outside Cat Form Agility gives a druid no attack power')
e = effects(mage, gearItem('INVTYPE_ROBE', '4:1', { strength = 2 }), gearItem('INVTYPE_ROBE', '4:1'), 5, {})
assert(e.ap and e.ap.amount == 2, 'a mage: 1 melee attack power per Strength')
e = effects(hunter, gearItem('INVTYPE_SHOULDER', '4:3', { agility = 7 }), gearItem('INVTYPE_SHOULDER', '4:3'), 3, {})
assert(e.ap.amount == 7 and e.rap.amount == 14 and e.damage.label == 'Ranged damage', 'a hunter: 1 melee and 2 ranged per Agility')
-- Crit is known at level 60 only.
local rogue60 = { level = 60, class = 'ROGUE' }
e = effects(rogue60, gearItem('INVTYPE_CHEST', '4:2', { agility = 29 }), gearItem('INVTYPE_CHEST', '4:2'), 5, {})
assert(e.crit and near(e.crit.amount, 1) and e.crit.percent == nil, 'a rogue at 60: 29 Agility per 1% crit')
assert(not effects(rogue, gearItem('INVTYPE_CHEST', '4:2', { agility = 29 }), gearItem('INVTYPE_CHEST', '4:2'), 5, {}).crit)
e = effects({ level = 60, class = 'MAGE' }, gearItem('INVTYPE_ROBE', '4:1', { intellect = 119 }), gearItem('INVTYPE_ROBE', '4:1'), 5, {})
assert(e.spellCrit and near(e.spellCrit.amount, 2), 'a mage at 60: 59.5 Intellect per 1% spell crit')
assert(gear.FormatEffect({ key = 'crit', amount = 1 }) == '+1.00%')
-- Dodge from Agility: a rate measured on this character (gear swaps, buffs), else at level 60 the class table (half
-- the crit rate's Agility for rogues and hunters). Always marked as about.
e = effects(rogue, gearItem('INVTYPE_CHEST', '4:2', { agility = 10 }), gearItem('INVTYPE_CHEST', '4:2'), 5, { dodgeRate = 0.05 })
assert(e.dodge and near(e.dodge.amount, 0.5) and e.dodge.approx and e.dodge.percent == nil)
assert(gear.FormatEffect(e.dodge) == 'about +0.50%')
assert(not effects(rogue, gearItem('INVTYPE_CHEST', '4:2', { agility = 10 }), gearItem('INVTYPE_CHEST', '4:2'), 5, {}).dodge, 'no rate, no guess')
assert(near(gear.DodgeRate(rogue60), 1 / 14.5) and near(gear.DodgeRate({ level = 60, class = 'WARRIOR' }), 1 / 20))
assert(gear.DodgeRate(rogue) == nil)
ns.db = {}; ns.characterID = 'Me'
gear.LearnRates(rogue, { agility = 50, dodge = 5, defense = 120 })
assert(gear.DodgeRate(rogue) == nil, 'one reading is not a rate')
gear.LearnRates(rogue, { agility = 60, dodge = 5.4, defense = 120 })
assert(near(gear.DodgeRate(rogue), 0.04), 'ten Agility more, 0.4% dodge more')
gear.LearnRates(rogue, { agility = 70, dodge = 15, defense = 120 })
assert(near(gear.DodgeRate(rogue), 0.04), 'a jump no Agility explains (Evasion) is ignored')
gear.LearnRates(rogue, { agility = 80, dodge = 16, defense = 125 })
assert(near(gear.DodgeRate(rogue), 0.04), 'a Defense change spoils the reading')
gear.LearnRates({ level = 31, class = 'ROGUE' }, { agility = 90, dodge = 17, defense = 125 })
assert(gear.DodgeRate({ level = 31, class = 'ROGUE' }) == nil, 'a new level starts again')
ns.db = nil
-- Equip lines: parry, dodge, block, block value, hit, crit and defense bonuses the stats list leaves out.
local parryItem = gearItem('INVTYPE_CHEST', '4:4'); parryItem.bonus = { parry = 1, hit = 1 }
local oldParry = gearItem('INVTYPE_CHEST', '4:4'); oldParry.bonus = { hit = 2, defense = 3 }
e = effects(warrior, parryItem, oldParry, 5, {})
assert(e.parry.amount == 1 and e.parry.label == 'Parry chance' and e.hit.amount == -1 and e.defense.amount == -3)
assert(gear.FormatEffect(e.parry) == '+1.00%' and gear.FormatEffect(e.defense) == '-3')
local dodgeItem = gearItem('INVTYPE_CHEST', '4:2', { agility = 10 }); dodgeItem.bonus = { dodge = 1 }
e = effects(rogue, dodgeItem, gearItem('INVTYPE_CHEST', '4:2'), 5, { dodgeRate = 0.05 })
assert(near(e.dodge.amount, 1.5) and e.dodge.approx, 'Equip dodge adds to the Agility part')
-- Stats the item lists itself (defense, dodge, parry, block, hit) are shown as they are, never converted.
ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = 'Defense'
local guard = gearItem('INVTYPE_SHIELD', '4:6'); guard.other = { ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = 5, ITEM_MOD_BLOCK_VALUE_SHORT = 8 }
local oldShield = gearItem('INVTYPE_SHIELD', '4:6'); oldShield.other = { ITEM_MOD_BLOCK_VALUE_SHORT = 10 }
e = effects(warrior, guard, oldShield, 17, {})
assert(e['other:ITEM_MOD_DEFENSE_SKILL_RATING_SHORT'].label == 'Defense' and e['other:ITEM_MOD_DEFENSE_SKILL_RATING_SHORT'].amount == 5)
assert(e['other:ITEM_MOD_BLOCK_VALUE_SHORT'].amount == -2 and e['other:ITEM_MOD_BLOCK_VALUE_SHORT'].label == 'Block value', 'a name from the key when the game has none')
local order = gear.Effects({ item = gearItem('INVTYPE_CHEST', '4:2', { agility = 8, stamina = 2, armor = 110 }),
    current = gearItem('INVTYPE_CHEST', '4:2', { agility = 5, stamina = 6, armor = 100 }), slot = 5 }, rogue, totals)
assert(order[1].key == 'damage' and order[#order].key == 'armor', 'damage first')
e = effects(hunter, gearItem('INVTYPE_SHOULDER', '4:3', { agility = 7 }), gearItem('INVTYPE_SHOULDER', '4:3'), 3,
    { rap = 140, rangedDps = 20 })
assert(e.rap.amount == 14 and near(e.rap.percent, 10) and e.rap.label == 'Ranged attack power')
assert(near(e.damage.amount, 1) and near(e.damage.percent, 5))
e = effects(mage, gearItem('INVTYPE_ROBE', '4:1', { intellect = 10, spirit = 5, spell = 10 }), gearItem('INVTYPE_ROBE', '4:1'), 5,
    { intellect = 15, mana = 800, spirit = 50, spell = 50 })
assert(e.mana.amount == 80 and near(e.mana.percent, 10), 'five points to 20 give 1 mana each, five above give 15: ' .. e.mana.amount)
assert(e.spirit.amount == 5 and near(e.spirit.percent, 10) and e.spirit.label:find('regeneration', 1, true))
assert(e.spell.amount == 10 and near(e.spell.percent, 20) and not e.damage and not e.ap)
e = effects(rogue, gearItem('INVTYPE_CHEST', '4:2', { stamina = 4 }), gearItem('INVTYPE_CHEST', '4:2'), 5, {})
assert(e.health and e.health.percent == nil and e.health.amount == 40, 'unknown totals: the amount without a share')
e = effects(rogue, gearItem('INVTYPE_WEAPON', '2:15', { dps = 12 }), gearItem('INVTYPE_WEAPON', '2:15', { dps = 10 }), 16, { dps = 50 })
assert(near(e.damage.amount, 2) and near(e.damage.percent, 4), 'a weapon adds its DPS')
assert(gear.FormatEffect({ amount = -40, percent = -5 }) == '-40 (-5.0%)' and gear.FormatEffect({ amount = 3 / 14, percent = 0.5, key = 'damage' }) == '+0.2 DPS (+0.5%)')
assert(gear.FormatEffect({ amount = 40 }) == '+40')

-- The totals come from the character sheet; unreadable values stay nil.
UnitHealthMax = function() return 900 end
UnitPowerType = function() return 0 end
UnitPowerMax = function() return 600 end
UnitStat = function(_, index) return 0, ({ 10, 20, 30, 40, 50 })[index] end
UnitArmor = function() return 700, 750 end
UnitAttackPower = function() return 180, 20, -5 end
UnitRangedAttackPower = function() return 60, 0, 0 end
UnitDamage = function() return 20, 30, 10, 14 end
UnitAttackSpeed = function() return 2.5, 2 end
UnitRangedDamage = function() return 3, 30, 42 end
GetSpellBonusDamage = function(school) return school == 3 and 15 or 4 end
local sheet = gear.Client.Totals()
assert(sheet.health == 900 and sheet.mana == 600 and sheet.stamina == 30 and sheet.intellect == 40 and sheet.spirit == 50)
assert(sheet.armor == 750 and sheet.ap == 195 and sheet.rap == 60 and sheet.spell == 15)
assert(near(sheet.dps, 25 / 2.5 + 12 / 2) and near(sheet.rangedDps, 12), 'main and off hand, ranged')
UnitPowerType = function() return 3 end
assert(gear.Client.Totals().mana == nil, 'energy is not mana')
UnitHealthMax = function() return 'secret' end
assert(gear.Client.Totals().health == nil)
GetDodgeChance = function() return 6.5 end
GetParryChance = function() return 5 end
GetBlockChance = function() return 0 end
UnitDefense = function() return 120, 5 end
local defenseSheet = gear.Client.Totals()
assert(defenseSheet.dodge == 6.5 and defenseSheet.parry == 5 and defenseSheet.block == 0 and defenseSheet.defense == 125)
GetShapeshiftFormID = function() return 1 end
assert(gear.Client.Totals().catForm == true)
GetShapeshiftFormID = function() return nil end
assert(gear.Client.Totals().catForm == false)
assert(gear.FormatGain('agility', 3) == '+3 Agility' and gear.FormatGain('intellect', 2) == '+2 Intellect')
assert(gear.FormatGain('strength', 4) == '+4 Strength' and gear.FormatGain('damage', 1.234) == '+1.2 DPS')
-- An armor search lists only items with more of the primary stat; other stats never make an item an upgrade.
local chest = gearItem('INVTYPE_CHEST', '4:2', { agility = 5, stamina = 2 })
local function primary(candidate) return gear.Evaluate(candidate, { [5] = chest }, rogue, 'agility', 5, 100, nil, 'match') end
r = primary(gearItem('INVTYPE_CHEST', '4:2', { agility = 8 }))
assert(r and r.gain == 3 and r.delta.stamina == -2, 'three more Agility, the Stamina loss kept for the tooltip')
assert(not primary(gearItem('INVTYPE_CHEST', '4:2', { agility = 5, strength = 9 })), 'Strength alone is not an Agility upgrade')
assert(not primary(gearItem('INVTYPE_CHEST', '4:2', { ap = 40 })), 'attack power alone is not an Agility upgrade')

-- The client reads the exact variant link and distinguishes unavailable data from an absent stat.
Enum = { ItemClass = { Armor = 4 }, ItemArmorSubclass = { Cloth = 1, Leather = 2, Mail = 3, Plate = 4 } }
C_Item = {
    GetItemInfo = function() return 'Helmet', nil, 2, 20, 15, nil, nil, nil, 'INVTYPE_HEAD', nil, nil, 4, 2 end,
    GetItemInfoInstant = function() return 25, nil, nil, 'INVTYPE_HEAD', nil, 4, 2 end,
    GetItemStats = function(link) if link == 'item:25:0:1' then return { ITEM_MOD_AGILITY_SHORT = 4 } end end,
    GetItemUniquenessByID = function() return false end, GetItemUniqueness = function() return 0, 0 end,
}
C_TooltipInfo = { GetHyperlink = function() return { lines = {{ leftText = '64 Armor' }} } end }
RESISTANCE0_NAME = 'Armor'
local metadata = gear.Client.Item('item:25:0:1')
assert(metadata.required == 15 and metadata.level == 20 and metadata.stats.agility == 4)
assert(metadata.quality == 2, 'the quality of this exact item')
assert(metadata.stats.stamina == 0 and metadata.stats.armor == 64 and metadata.armor == 'Leather')
local equipLocation, armorType = gear.Client.EquipLocation(25)
assert(equipLocation == 'INVTYPE_HEAD' and armorType == 'Leather')
assert(not gear.Client.Item('item:25:0:2'))
assert(metadata.kind == '4:2' and metadata.stats.dps == 0 and metadata.stats.ap == 0 and metadata.stats.spell == 0)
C_Item.GetItemStats = function() return { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 12.5, ITEM_MOD_ATTACK_POWER_SHORT = 20,
    ITEM_MOD_RANGED_ATTACK_POWER_SHORT = 6, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 9 } end
local weaponData = gear.Client.Item('item:25:0:1')
assert(weaponData.stats.dps == 12.5 and weaponData.stats.ap == 20 and weaponData.stats.rap == 6 and weaponData.stats.spell == 9)
C_Item.GetItemStats = function() return { ITEM_MOD_AGILITY_SHORT = 4, ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = 3,
    ITEM_MOD_STAMINA_SHORT = 2, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5, RESISTANCE0_NAME = 60, ITEM_MOD_BLOCK_VALUE_SHORT = 'secret' } end
local otherData = gear.Client.Item('item:25:0:1')
assert(otherData.other.ITEM_MOD_DEFENSE_SKILL_RATING_SHORT == 3, 'other listed stats are kept')
assert(otherData.other.ITEM_MOD_AGILITY_SHORT == nil and otherData.other.ITEM_MOD_DAMAGE_PER_SECOND_SHORT == nil and otherData.other.RESISTANCE0_NAME == nil)
assert(otherData.other.ITEM_MOD_BLOCK_VALUE_SHORT == nil, 'a hidden value is left out')
C_TooltipInfo = { GetHyperlink = function() return { lines = {
    { leftText = '64 Armor' },
    { leftText = 'Equip: Increases your chance to parry an attack by 1%.' },
    { leftText = 'Equip: Increases your chance to dodge an attack by 2%.' },
    { leftText = 'Equip: Increases your chance to block attacks with a shield by 3%.' },
    { leftText = 'Equip: Increases the block value of your shield by 15.' },
    { leftText = 'Equip: Improves your chance to hit by 1%.' },
    { leftText = 'Equip: Improves your chance to get a critical strike by 1%.' },
    { leftText = 'Equip: Increased Defense +7.' } } } end }
local bonusData = gear.Client.Item('item:25:0:1')
local b = bonusData.bonus
assert(b.parry == 1 and b.dodge == 2 and b.block == 3 and b.blockValue == 15 and b.hit == 1 and b.crit == 1 and b.defense == 7)
C_Item.GetItemStats = function(link) if link == 'item:25:0:1' then return { ITEM_MOD_AGILITY_SHORT = 4 } end end
-- Wearable means no red line in the item tooltip (armor or weapon type, level, class): IsUsableItem answers
-- whether an item can be clicked, which is false for armor.
local lines = {}
C_TooltipInfo = { GetHyperlink = function() return { lines = lines } end }
C_Item.IsUsableItem = function() return false end
lines = { { leftText = 'Dervish Spaulders of the Monkey', leftColor = { r = 0.1, g = 1, b = 0 } },
          { leftText = 'Shoulder', rightText = 'Leather', leftColor = { r = 1, g = 1, b = 1 }, rightColor = { r = 1, g = 1, b = 1 } },
          { leftText = 'Requires Level 24', leftColor = { r = 1, g = 1, b = 1 } } }
assert(gear.Client.Usable('item:7415') == true, 'white tooltip: wearable')
lines[2].rightColor = { r = 1, g = 0.125, b = 0.125 }
assert(gear.Client.Usable('item:7415') == false, 'red armor type: not wearable')
lines[2].rightColor = { r = 1, g = 1, b = 1 }; lines[3].leftColor = { r = 1, g = 0.125, b = 0.125 }
assert(gear.Client.Usable('item:7415') == false, 'red level: not wearable')
ITEM_MIN_LEVEL = 'Requires Level %d'
assert(gear.Client.Usable('item:7415', true) == true, 'levels ahead: a red level line alone does not block')
lines[2].rightColor = { r = 1, g = 0.125, b = 0.125 }
assert(gear.Client.Usable('item:7415', true) == false, 'levels ahead: a red armor type still blocks')
lines[2].rightColor = { r = 1, g = 1, b = 1 }
ITEM_MIN_LEVEL = nil
assert(gear.Client.Usable('item:7415', true) == false, 'without the level text the red line blocks')
lines = {}
assert(gear.Client.Usable('item:7415') == nil, 'no tooltip: unknown')
C_TooltipInfo = nil
assert(gear.Client.Usable('item:7415') == nil)
-- An item that costs more than another upgrade and gains less is never the better buy (owner, 2026-12-27): hidden.
local cheapSmall, dearBig, dearSmall, same = { gain = 0.6, price = 2443 }, { gain = 3.3, price = 42000 }, { gain = 2.4, price = 49500 }, { gain = 3.3, price = 42000 }
local kept, dropped = gear.DropDearer({ dearSmall, cheapSmall, dearBig, same })
assert(#kept == 3 and dropped == 1 and kept[1] == cheapSmall and kept[2] == dearBig and kept[3] == same,
    'the dearer item with less gain goes; the same gain at the same price stays')
kept, dropped = gear.DropDearer({})
assert(#kept == 0 and dropped == 0)
print('Equip Assistant: eligible replacements, client item data and level, armor and slot rules passed.')

-- The small panel beside the Auction House: stat, slot, Find upgrades, and a short list of real upgrades.
assert(loadfile('TitanGatheredForever/Style.lua'))('TitanGatheredForever', ns)
assert(loadfile('TitanGatheredForever/ColumnSort.lua'))('TitanGatheredForever', ns)
ns.settings = {}
ns.Economy = { Coin = function(copper) return 'coin' .. copper end }
local printed, searchText, searches = {}, nil, 0
local queue, now = {}, 100
ns.Print = function(message) printed[#printed + 1] = message end
time = function() return now end
date = os.date
C_Timer = { After = function(_, callback) queue[#queue + 1] = callback end }
local function drain() while #queue > 0 do table.remove(queue, 1)() end end
local function plain(text) return ((text or ''):gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', ''):gsub('|T.-|t', '')) end
local function frame()
    local self = { events = {}, hidden = false, points = {} }
    function self:SetPoint(...) self.point = {...}; self.points = self.points or {}; self.points[#self.points + 1] = {...} end
    function self:ClearAllPoints() self.points = {} end
    function self:GetHeight() return rawget(self, 'height') or 520 end
    function self:SetText(text) self.text = text end
    function self:GetText() return self.text end
    function self:SetFrameLevel(level) self.level = level end
    function self:GetFrameLevel() return 1 end
    function self:SetShown(shown) self.hidden = not shown end
    function self:Show() self.hidden = false end
    function self:SetChecked(value) self.checked = value end
    function self:GetChecked() return self.checked end
    function self:Hide() self.hidden = true end
    function self:IsShown() return not self.hidden end
    function self:IsVisible() return not self.hidden end
    function self:SetScript(name, fn) self[name] = fn end
    function self:HookScript(name, fn) self[name] = fn end
    function self:RegisterEvent(name) self.events[name] = true end
    function self:CreateFontString() return frame() end
    function self:CreateTexture() return frame() end
    return setmetatable(self, { __index = function() return function() end end })
end
CreateFrame = function(_, _, parent) local result = frame(); result.parent = parent; return result end
hooksecurefunc = function(object, method, handler)
    local original = object[method]
    object[method] = function(...) original(...); handler(...) end
end
ns.Nav = { Dropdown = function(_, _, _, _, options, get, set)
        local drop = frame(); drop.options, drop.get, drop.set, drop.Sync = options, get, set, function() end
        return drop
    end,
    Scrollbar = function(_, _, _, _, scrollTo, wheel)
        local slider = frame()
        slider.OnValueChanged = function(_, value) scrollTo(value) end
        slider.OnMouseWheel = function(_, delta) wheel(delta) end
        return slider
    end,
    SyncScrollbar = function(slider, offset, last) slider.max, slider.value = last, offset; slider:SetShown(last > 0) end }
GameTooltip = frame()
AuctionHouseFrameDisplayMode = { Buy = 1, Sell = 2, ItemBuy = 3 }
AuctionHouseFrame = frame()
AuctionHouseFrame.SetDisplayMode = function(self, mode) self.mode = mode end
AuctionHouseFrame.GetDisplayMode = function(self) return self.mode end
AuctionHouseFrame:SetDisplayMode(1)
AuctionHouseFrame.SetSearchText = function(_, value) searchText = value; return true end
AuctionHouseFrame.SearchBar = { SearchButton = { IsEnabled = function() return true end, Click = function() searches = searches + 1 end } }
ns.AuctionScan = { instance = { api = { Ready = function() return true end } } }
local helmet = item('INVTYPE_HEAD', 8, 3)
helmet.name, helmet.link = 'Old helmet', 'item:25'
local function upgrade(agility, link)
    local result = item('INVTYPE_HEAD', agility, 3)
    result.name, result.link = 'Helmet +' .. agility, link
    return result
end
local items = { ['item:26'] = upgrade(12, 'item:26'), ['item:27'] = upgrade(10, 'item:27'), ['item:28'] = upgrade(6, 'item:28') }
gear.Client.Equipped = function() return { [1] = helmet }, {} end
character.class = 'ROGUE'
gear.Client.Character = function() return character end
gear.Client.Item = function(link) return items[link] end
gear.Client.Usable = function() return true end
local started
gear.Live = { Status = function() return gear.Live.message end, OnEvent = function() end,
    Cancel = function(message) gear.Live.message = message end,
    Start = function(slot, stat, armor, ahead, kinds)
        gear.Live.message = nil; started = { slot = slot, stat = stat, armor = armor, ahead = ahead, kinds = kinds }
    end }
assert(loadfile('TitanGatheredForever_EquipAssistant/View.lua'))('TitanGatheredForever_EquipAssistant', ns)
gear.Initialize()
gear.frame:OnEvent('AUCTION_HOUSE_SHOW')
assert(gear.button and gear.button.parent == AuctionHouseFrame and gear.button:IsShown())
AuctionHouseFrame:SetDisplayMode(AuctionHouseFrameDisplayMode.Sell)
assert(not gear.button:IsShown(), 'the button belongs to Buy')
AuctionHouseFrame:SetDisplayMode(AuctionHouseFrameDisplayMode.ItemBuy)
assert(not gear.button:IsShown(), 'the listings of one item keep their own Buyout button free')
AuctionHouseFrame:SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)

-- The button opens one small panel docked to the right of the Auction House.
gear.button:OnClick()
local panel = gear.panel
assert(panel and panel:IsShown())
local top, bottom = panel.points[1], panel.points[2]
assert(top[1] == 'TOPLEFT' and top[2] == AuctionHouseFrame and top[3] == 'TOPRIGHT', 'docked to the right')
assert(bottom and bottom[1] == 'BOTTOMLEFT' and bottom[2] == AuctionHouseFrame and bottom[3] == 'BOTTOMRIGHT', 'full height')
assert(panel.width and panel.width <= 380, 'small panel')
assert(not rawget(panel, 'modes') and not rawget(panel, 'armor') and not rawget(panel, 'more') and not rawget(panel, 'stat'),
    'no modes, stat or armor choice, no Search more')
-- The header says where the help comes from and what it looks for.
assert(plain(panel.title:GetText()) == 'Gathered Equip Assistant' and plain(panel.subtitle:GetText()) == 'Gear upgrades')
-- Every slot, Head first; a slot with nothing on it says so (any item there is an upgrade).
local options = panel.slot.options()
assert(#options == 17 and options[1].value == 1 and plain(options[1].label) == 'Head', 'every slot')
assert(options[2].value == 2 and plain(options[2].label) == 'Neck (empty)', plain(options[2].label))
assert(plain(panel.status:GetText()):find('Pick a slot', 1, true), plain(panel.status:GetText()))

-- Find upgrades without a slot asks for one; with a slot it searches with the worn armor type.
panel.find:OnClick()
assert(not started and plain(panel.status:GetText()):find('slot', 1, true))
panel.slot.set(1)
assert(ns.settings.equipAssistantSlot == 1)
local criteria = plain(panel.criteria:GetText())
assert(criteria:find('Head', 1, true) and criteria:find('level 30', 1, true) and criteria:find('more Agility', 1, true) and not criteria:find('DPS', 1, true), criteria)
panel.find:OnClick()
assert(started.slot == 1 and started.stat == 'agility' and started.armor == 'match' and started.kinds == nil)
-- No weapon type choice outside the main and off hand.
assert(panel.weapon and not panel.weapon:IsShown(), 'no weapon choice for Head')

-- Main and off hand: the weapon type is a choice among the types the character has learned.
Enum = { ItemClass = { Armor = 4, Weapon = 2 }, ItemArmorSubclass = { Generic = 0, Shield = 6 },
    ItemWeaponSubclass = { Axe1H = 0, Axe2H = 1, Mace1H = 4, Mace2H = 5, Polearm = 6, Sword1H = 7, Sword2H = 8,
        Staff = 10, Unarmed = 13, Dagger = 15 } }
ns.WeaponMasters = { KnownSkills = function() return { dagger = true, sword1 = true, fist = true, bow = false } end }
local dagger = item('INVTYPE_WEAPON', 2, 0); dagger.kind, dagger.subType, dagger.name = '2:15', 'Dagger', 'Old dagger'
gear.Client.Equipped = function() return { [1] = helmet, [16] = dagger }, {} end
panel.slot.set(16)
assert(panel.weapon:IsShown(), 'a weapon choice for the main hand')
local weaponLabels = {}
for _, option in ipairs(panel.weapon.options()) do weaponLabels[#weaponLabels + 1] = plain(option.label) end
assert(table.concat(weaponLabels, ', ') == 'Like the worn one (Dagger), Any learned type, One-handed swords, Daggers, Fist weapons',
    table.concat(weaponLabels, ', '))
assert(panel.weapon.get() == 'match')
panel.find:OnClick()
assert(started.slot == 16 and started.kinds and started.kinds['2:15'] and not started.kinds['2:7'], 'like the worn one')
panel.weapon.set('sword1')
assert(ns.settings.equipAssistantPrefs[ns.characterID].weapon16 == 'sword1', 'saved per character and hand')
assert(plain(panel.criteria:GetText()):find('One-handed swords for level 30', 1, true), plain(panel.criteria:GetText()))
dagger.stats.dps = 10; panel.slot.set(16)
assert(plain(panel.criteria:GetText()):find('with at least 10.0 weapon DPS (yours) that adds damage', 1, true), plain(panel.criteria:GetText()))
ns.settings.equipAssistantPrefs[ns.characterID].stat = 'stamina'; panel.slot.set(16)
assert(plain(panel.criteria:GetText()):find('with at least 10.0 weapon DPS (yours) and more Stamina, your choice in Options. Nothing with less attack power.', 1, true), plain(panel.criteria:GetText()))
ns.settings.equipAssistantPrefs[ns.characterID].stat = nil; dagger.stats.dps = nil; panel.slot.set(16)
panel.find:OnClick()
assert(started.kinds['2:7'] and not started.kinds['2:15'], 'swords only')
panel.weapon.set('any')
panel.find:OnClick()
assert(started.kinds['2:7'] and started.kinds['2:15'] and started.kinds['2:13'] and not started.kinds['2:8'], 'every learned type')
-- A search for other types than now chosen is searched again.
local weaponSnapshot = gear.NewSnapshot()
weaponSnapshot.slot, weaponSnapshot.source, weaponSnapshot.at, weaponSnapshot.kindsKey = 16, 'live', now, '2:15'
gear.Live.snapshot = weaponSnapshot
gear.LiveChanged(weaponSnapshot); drain()
assert(plain(panel.status:GetText()):find('Press Find upgrades', 1, true), plain(panel.status:GetText()))
panel.weapon.set('match')
-- A worn tool (a skinning knife) names no type: like the worn one is every learned type, and the header says so.
local toolKnife = item('INVTYPE_WEAPON', 0, 0); toolKnife.kind, toolKnife.subType = '2:14', 'Miscellaneous'
gear.Client.Equipped = function() return { [1] = helmet, [16] = toolKnife }, {} end
panel.slot.set(16)
assert(plain(panel.weapon.options()[1].label) == 'Like the worn one (a tool: any type)', plain(panel.weapon.options()[1].label))
assert(plain(panel.criteria:GetText()):find('^Any learned weapon for level'), plain(panel.criteria:GetText()))
panel.find:OnClick()
assert(started.kinds['2:15'] and started.kinds['2:7'] and not started.kinds['2:14'], 'the search takes every learned type')
gear.Client.Equipped = function() return { [1] = helmet, [16] = dagger }, {} end
-- Ranged too: the learned bows, crossbows, guns, thrown weapons and wands.
Enum.ItemWeaponSubclass.Guns, Enum.ItemWeaponSubclass.Thrown = 3, 16
ns.WeaponMasters = { KnownSkills = function() return { dagger = true, gun = true, thrown = true } end }
local knife = item('INVTYPE_THROWN', 1, 0); knife.kind, knife.subType = '2:16', 'Thrown'
gear.Client.Equipped = function() return { [1] = helmet, [18] = knife }, {} end
panel.slot.set(18)
assert(panel.weapon:IsShown(), 'a weapon choice for the ranged slot')
weaponLabels = {}
for _, option in ipairs(panel.weapon.options()) do weaponLabels[#weaponLabels + 1] = plain(option.label) end
assert(table.concat(weaponLabels, ', ') == 'Like the worn one (Thrown), Any learned type, Guns, Thrown', table.concat(weaponLabels, ', '))
panel.weapon.set('gun')
assert(ns.settings.equipAssistantPrefs[ns.characterID].weapon18 == 'gun')
panel.find:OnClick()
assert(started.slot == 18 and started.kinds['2:3'] and not started.kinds['2:16'], 'guns only')
panel.weapon.set('match')
gear.Client.Equipped = function() return { [1] = helmet }, {} end
panel.slot.set(1)
gear.Live.snapshot = nil

-- Results: only items with more Agility than the worn one, cheapest first, as item, gain and price.
local snapshot = gear.NewSnapshot()
snapshot.slot, snapshot.source, snapshot.armorChoice, snapshot.at, snapshot.missingLinks = 1, 'live', 'match', now, 0
snapshot.listings = {
    { itemID = 26, link = 'item:26', variant = 'item:26', price = 900 },
    { itemID = 27, link = 'item:27', variant = 'item:27', price = 300 },
    { itemID = 28, link = 'item:28', variant = 'item:28', price = 100 },
}
gear.Live.snapshot = snapshot
gear.LiveChanged(snapshot)
drain()
local first, second = panel.rows[1], panel.rows[2]
-- Names keep the item's own quality color: from its quality, from a |cnIQ tag of a newer link, or white.
ITEM_QUALITY_COLORS = { [1] = { hex = '|cffffffff' }, [2] = { hex = '|cff1eff00' }, [3] = { hex = '|cff0070dd' } }
items['item:27'].quality = 2
items['item:26'].quality = nil; items['item:26'].link = '|cnIQ3:|Hitem:26|h[Helmet +12]|h|r'
gear.LiveChanged(snapshot); drain()
assert(first.name:GetText():find('^|cff1eff00Helmet %+10'), first.name:GetText())
assert(second.name:GetText():find('^|cff0070ddHelmet %+12'), second.name:GetText())
items['item:26'].link = 'item:26'
assert(plain(first.name:GetText()) == 'Helmet +10' and plain(first.gain:GetText()) == '+2 Agility', plain(first.gain:GetText()))
assert(first.price:GetText() == 'coin300')
assert(plain(second.name:GetText()) == 'Helmet +12' and plain(second.gain:GetText()) == '+4 Agility')
assert(panel.rows[3]:IsShown() == false, 'the weaker item is not an upgrade')
assert(plain(panel.status:GetText()):find('2 upgrades', 1, true), plain(panel.status:GetText()))

-- The list fills the height of the Auction House.
panel.height = 520
local many = {}
for index = 1, 30 do
    local link = 'item:9' .. index
    items[link] = upgrade(9 + index, link)
    many[index] = { itemID = 900 + index, link = link, variant = link, price = 1000 + index }
end
local saved = snapshot.listings
snapshot.listings = many
gear.LiveChanged(snapshot)
drain()
local shown = 0
for _, line in ipairs(panel.rows) do if line:IsShown() then shown = shown + 1 end end
assert(shown == math.floor((520 - 172) / 20), 'rows that fit below the header and column titles: ' .. shown)
-- More results than rows: a scrollbar shows and the status says which part is shown.
assert(panel.scroll and panel.scroll:IsShown() and panel.scroll.max == 30 - shown, 'scrollbar for the rest')
assert(plain(panel.status:GetText()):find('Showing 1-' .. shown .. ' of 30 upgrades', 1, true), plain(panel.status:GetText()))
panel.scroll:OnValueChanged(5)
assert(plain(panel.rows[1].name:GetText()) == 'Helmet +15', plain(panel.rows[1].name:GetText()))
assert(plain(panel.status:GetText()):find('Showing 6-' .. (5 + shown) .. ' of 30', 1, true))
panel.scroll:OnMouseWheel(1)
assert(panel.scroll.value == 2, 'the wheel moves the bar too')
snapshot.listings = saved
gear.LiveChanged(snapshot)
drain()
assert(not panel.scroll:IsShown(), 'no scrollbar when everything fits')

-- Headers sort the list with the shared column rules: Buyout cheapest first by default, a number column starts from
-- the highest, a second click reverses, the order is saved.
local headers = panel.headers
assert(headers and headers.name and headers.gain and headers.price)
assert(plain(headers.price.label:GetText()) == 'Buyout' and plain(headers.gain.label:GetText()) == 'Gain')
assert(plain(panel.rows[1].name:GetText()) == 'Helmet +10', 'cheapest first by default')
headers.price:OnClick()
assert(plain(panel.rows[1].name:GetText()) == 'Helmet +12', 'most expensive first')
assert(plain(panel.status:GetText()):find('most expensive first', 1, true), plain(panel.status:GetText()))
assert(ns.settings.columnSort.equipAssistant.column == 3 and ns.settings.columnSort.equipAssistant.descending == true)
headers.price:OnClick()
assert(plain(panel.rows[1].name:GetText()) == 'Helmet +10' and plain(panel.status:GetText()):find('cheapest first', 1, true))
headers.gain:OnClick()
assert(plain(panel.rows[1].gain:GetText()) == '+4 Agility' and plain(panel.status:GetText()):find('biggest gain first', 1, true))
headers.name:OnClick()
assert(plain(panel.rows[1].name:GetText()) == 'Helmet +10' and plain(panel.status:GetText()):find('by name', 1, true))
headers.price:OnClick(); headers.price:OnClick()
assert(plain(panel.status:GetText()):find('cheapest first', 1, true))

-- A row opens its item in Buy.
first:OnClick()
assert(searchText == 'Helmet +10' and searches == 1)

-- An item still loading shows up when it arrives, and the status says so meanwhile.
local loading = upgrade(14, 'item:29')
snapshot.listings[4] = { itemID = 29, link = 'item:29', variant = 'item:29', price = 50 }
C_Item.RequestLoadItemDataByID = function() end
gear.button:OnClick(); gear.button:OnClick()
gear.LiveChanged(snapshot)
drain()
assert(plain(panel.status:GetText()):find('loading', 1, true), plain(panel.status:GetText()))
items['item:29'] = loading
gear.frame:OnEvent('ITEM_DATA_LOAD_RESULT', 29)
drain()
local loaded = plain(panel.status:GetText())
assert(plain(panel.rows[1].name:GetText()) == 'Helmet +14' and loaded:find('1 upgrade,', 1, true) and loaded:find('2 hidden: dearer, less gain', 1, true),
    'the cheapest and biggest gain hides the two dearer helmets: ' .. loaded)

-- No upgrades in the slot is said plainly.
snapshot.listings = { { itemID = 28, link = 'item:28', variant = 'item:28', price = 100 } }
gear.LiveChanged(snapshot)
drain()
assert(plain(panel.status:GetText()):find('No upgrades', 1, true) and not panel.rows[1]:IsShown())
assert(plain(panel.why:GetText()) == 'Checked 1 item:\n1 without more Agility', plain(panel.why:GetText()))
-- Items losing the damage stat: the most of it for sale against yours, so the player can see how far off they are.
helmet.stats.ap = 10
local weakAP, someAP = upgrade(20, 'item:31'), upgrade(15, 'item:32'); weakAP.stats.ap, someAP.stats.ap = 2, 6
items['item:31'], items['item:32'] = weakAP, someAP
snapshot.listings = { { itemID = 31, link = 'item:31', variant = 'item:31', price = 100 }, { itemID = 32, link = 'item:32', variant = 'item:32', price = 100 } }
gear.LiveChanged(snapshot)
drain()
assert(plain(panel.why:GetText()) == 'Checked 2 items:\n2 with less attack power (the most for sale: 6, yours: 10)', plain(panel.why:GetText()))
helmet.stats.ap = 0
-- No test records: a comparison saves nothing, and the records of the test builds are removed at start.
ns.db = { equipAssistantLog = { {} }, equipAssistantCheck = { rows = {} }, equipLinks = { plain = true } }
gear.Initialize()
assert(ns.db.equipAssistantLog == nil and ns.db.equipAssistantCheck == nil, 'old test records removed')
assert(ns.db.equipLinks.plain == true, 'the learned links stay')
gear.LiveChanged(snapshot)
drain()
assert(ns.db.equipAssistantCheck == nil, 'a comparison saves nothing')

-- Options: a preferred stat, levels ahead and a price limit, saved per character.
ns.characterID = 'Player-1'
local opts = panel.options
assert(options and opts:IsShown() == false, 'the options start folded')
panel.optionsButton:OnClick()
assert(opts:IsShown())
local statLabels = {}
for _, option in ipairs(opts.stat.options()) do statLabels[#statLabels + 1] = option.label end
assert(statLabels[1] == 'Auto (Agility)' and #statLabels == 6, table.concat(statLabels, ', '))
opts.stat.set('stamina')
assert(ns.settings.equipAssistantPrefs['Player-1'].stat == 'stamina')
local staminaText = plain(panel.criteria:GetText())
assert(staminaText:find('more Stamina', 1, true) and staminaText:find('your choice', 1, true), staminaText)
panel.find:OnClick()
assert(started.stat == 'stamina' and started.ahead == 0)
opts.stat.set('auto')
assert(plain(panel.criteria:GetText()):find('more Agility', 1, true))

opts.down:OnClick()
assert(ns.settings.equipAssistantPrefs['Player-1'].ahead == 0, 'never below your level')
for _ = 1, 7 do opts.up:OnClick() end
assert(ns.settings.equipAssistantPrefs['Player-1'].ahead == 5, 'at most five levels ahead')
for _ = 1, 3 do opts.down:OnClick() end
assert(plain(opts.ahead:GetText()) == '+2', plain(opts.ahead:GetText()))
assert(plain(panel.criteria:GetText()):find('level 30 to 32', 1, true), plain(panel.criteria:GetText()))
panel.find:OnClick()
assert(started.ahead == 2)
-- A search made for fewer levels than now asked for is searched again.
snapshot.maxLevel = 30
snapshot.listings = { { itemID = 27, link = 'item:27', variant = 'item:27', price = 300 } }
gear.LiveChanged(snapshot)
drain()
assert(plain(panel.status:GetText()):find('Press Find upgrades', 1, true), plain(panel.status:GetText()))
-- Items you can wear only later are listed with their level.
snapshot.maxLevel = 32
local later = upgrade(13, 'item:30'); later.required = 32
items['item:30'] = later
snapshot.listings = { { itemID = 27, link = 'item:27', variant = 'item:27', price = 300 },
    { itemID = 30, link = 'item:30', variant = 'item:30', price = 40000 } }
gear.LiveChanged(snapshot)
drain()
assert(panel.rows[2]:IsShown() and plain(panel.rows[2].name:GetText()):find('Lv 32', 1, true), plain(panel.rows[2].name:GetText()))
assert(not plain(panel.rows[1].name:GetText()):find('Lv', 1, true))

-- Items that cost more and gain less are hidden; the status line says how many and why, its tooltip explains the rule,
-- and Options turns it off.
local dearer = upgrade(9, 'item:33')
items['item:33'] = dearer
snapshot.listings = { { itemID = 27, link = 'item:27', variant = 'item:27', price = 300 },
    { itemID = 33, link = 'item:33', variant = 'item:33', price = 900 }, { itemID = 30, link = 'item:30', variant = 'item:30', price = 40000 } }
gear.LiveChanged(snapshot)
drain()
assert(plain(panel.status:GetText()):find('2 upgrades', 1, true) and plain(panel.status:GetText()):find('1 hidden: dearer, less gain', 1, true), plain(panel.status:GetText()))
local hoverLines = {}
GameTooltip.AddLine = function(_, line) hoverLines[#hoverLines + 1] = plain(line) end
GameTooltip.SetText = function(_, line) hoverLines[#hoverLines + 1] = plain(line) end
panel.statusHover.OnEnter(panel.statusHover)
local hoverText = table.concat(hoverLines, ' | ')
assert(hoverText:find('costs more than another upgrade and gains less', 1, true) and hoverText:find('Options', 1, true), hoverText)
assert(opts.dearer:GetChecked() == true, 'the rule starts on')
opts.dearer:SetChecked(false); opts.dearer.OnClick(opts.dearer)
assert(ns.settings.equipAssistantPrefs['Player-1'].keepDearer == true)
drain()
assert(plain(panel.status:GetText()):find('3 upgrades', 1, true) and not plain(panel.status:GetText()):find('hidden', 1, true), plain(panel.status:GetText()))
hoverLines = {}
panel.statusHover.OnEnter(panel.statusHover)
assert(table.concat(hoverLines, ' | '):find('shows every upgrade', 1, true), table.concat(hoverLines, ' | '))
opts.dearer:SetChecked(true); opts.dearer.OnClick(opts.dearer)
assert(ns.settings.equipAssistantPrefs['Player-1'].keepDearer == nil)
snapshot.listings = { { itemID = 27, link = 'item:27', variant = 'item:27', price = 300 }, { itemID = 30, link = 'item:30', variant = 'item:30', price = 40000 } }
gear.LiveChanged(snapshot)
drain()
-- The price limit hides dearer items and says how many.
opts.price:SetText('2')
opts.price:OnEnterPressed()
assert(ns.settings.equipAssistantPrefs['Player-1'].maxPrice == 20000)
drain()
assert(panel.rows[1]:IsShown() and not panel.rows[2]:IsShown())
local limited = plain(panel.status:GetText())
assert(limited:find('1 upgrade', 1, true) and limited:find('1 hidden above', 1, true), limited)
assert(plain(panel.criteria:GetText()):find('up to', 1, true))
opts.price:SetText('')
opts.price:OnEnterPressed()
assert(ns.settings.equipAssistantPrefs['Player-1'].maxPrice == nil)
drain()
assert(panel.rows[2]:IsShown(), 'no limit again')
-- Another character keeps its own opts.
ns.characterID = 'Player-2'
gear.Refresh(); drain()
assert(plain(panel.criteria:GetText()):find('level 30 for', 1, true) == nil and not plain(panel.criteria:GetText()):find('to 32', 1, true))
ns.characterID = 'Player-1'

-- Damage from in Options: Auto by class, Melee or Spells, saved per character.
local keptPrefs = ns.settings.equipAssistantPrefs[ns.characterID]
ns.settings.equipAssistantPrefs[ns.characterID] = {}
local focusLabels = {}
for _, option in ipairs(opts.focus.options()) do focusLabels[#focusLabels + 1] = option.label end
assert(table.concat(focusLabels, ', ') == 'Auto (Melee), Melee: weapon DPS, attack power, Spells: spell power, Intellect', table.concat(focusLabels, ', '))
character.weaponFocus = 'spells'
assert(plain(opts.focus.options()[1].label) == 'Auto (Spells, from your weapon)', plain(opts.focus.options()[1].label))
panel.slot.set(1)
assert(plain(panel.criteria:GetText()):find('as your worn weapon suggests.', 1, true), plain(panel.criteria:GetText()))
character.weaponFocus = nil
opts.focus.set('spells')
assert(ns.settings.equipAssistantPrefs[ns.characterID].focus == 'spells')
assert(plain(panel.criteria:GetText()):find('more spell power (or the same and more Intellect), Spells in Options. Nothing with less spell power.', 1, true), plain(panel.criteria:GetText()))
panel.find:OnClick()
assert(started.stat == 'spell', 'the live search ranks by spell power')
opts.focus.set('auto')
assert(ns.settings.equipAssistantPrefs[ns.characterID].focus == nil)

-- No slot may lower a caster's spell power, weapons included.
-- A melee header fits the three header lines, and a caster on Melee gets one too (it raised a Lua error).
panel.slot.set(16)
local melee = plain(panel.criteria:GetText())
assert(#melee <= 185 and melee:find('Nothing with less attack power.', 1, true), #melee .. ': ' .. melee)
character.class = 'PRIEST'; character.weaponFocus = 'melee'; panel.slot.set(16)
assert(plain(panel.criteria:GetText()):find('that adds damage', 1, true), plain(panel.criteria:GetText()))
character.weaponFocus = nil; panel.slot.set(16)
assert(plain(panel.criteria:GetText()):find('Nothing with less spell power.', 1, true), plain(panel.criteria:GetText()))
panel.slot.set(1)
assert(plain(panel.criteria:GetText()):find('Nothing with less spell power.', 1, true), plain(panel.criteria:GetText()))
character.class = 'ROGUE'

-- In place of a two-hand weapon only the main hand is searched, and a one-hand weapon is offered on its own.
local maul = item('INVTYPE_2HWEAPON', 0, 0); maul.kind, maul.subType, maul.name, maul.stats.dps = '2:1', 'Two-handed axe', 'Old maul', 15
gear.Client.Equipped = function() return { [1] = helmet, [16] = maul }, {} end
panel.slot.set(16); panel.weapon.set('any')
local mainDagger = item('INVTYPE_WEAPON', 0, 0); mainDagger.kind, mainDagger.name, mainDagger.stats.dps = '2:15', 'Main dagger', 18
items['item:40'] = mainDagger
panel.find:OnClick()
assert(started.slot == 16)
local mainHand = gear.NewSnapshot()
mainHand.slot, mainHand.source, mainHand.at, mainHand.kindsKey = 16, 'live', now, gear.KindsKey(started.kinds)
mainHand.listings = { { itemID = 40, link = 'item:40', variant = 'item:40', price = 292037 } }
started = nil
gear.Live.snapshot = mainHand; gear.LiveChanged(mainHand); drain()
assert(started == nil, 'no off-hand search follows')
assert(panel.rows[1]:IsShown() and plain(panel.rows[1].name:GetText()) == 'Main dagger', plain(panel.rows[1].name:GetText()))
assert(plain(panel.rows[1].price:GetText()) == 'coin292000', 'the Buyout column drops the copper of a price in gold')
gear.Client.Equipped = function() return { [1] = helmet }, {} end
panel.weapon.set('match'); panel.slot.set(1)
gear.Live.snapshot = snapshot
ns.settings.equipAssistantPrefs[ns.characterID] = keptPrefs

-- The row tooltip sums up what the upgrade does to the character, with the share of each total.
local tipLines = {}
GameTooltip.AddLine = function(_, line) tipLines[#tipLines + 1] = plain(line) end
gear.Client.Totals = function() return { health = 1000, stamina = 70, ap = 200, dps = 40 } end
snapshot.listings = { { itemID = 27, link = 'item:27', variant = 'item:27', price = 300 } }
gear.LiveChanged(snapshot); drain()
panel.rows[1]:OnEnter()
local tip = table.concat(tipLines, '\n')
assert(tip:find('Effect on your character', 1, true), tip)
-- The block belongs to the panel: when the panel hides (the Auction House closes) its tooltip goes with it, and a
-- tooltip owned by anything else is left alone.
GameTooltip.GetOwner = function() return panel.rows[1] end
GameTooltip.hidden = false
panel:OnHide()
assert(GameTooltip.hidden == true, 'our tooltip closes with the panel')
GameTooltip.GetOwner = function() return AuctionHouseFrame end
GameTooltip.hidden = false
panel:OnHide()
assert(GameTooltip.hidden == false, 'a game tooltip stays')
-- A divider and the module name separate the addon's lines from the item tooltip, before Replaces.
local source, replaces
for index, line in ipairs(tipLines) do
    if line == 'Gathered Equip Assistant' then source = source or index end
    if line:find('^Replaces') then replaces = replaces or index end
end
assert(source and replaces and source < replaces and tipLines[source - 1] == ' ', tip)
assert(tipLines[source + 1] == ' ', 'a small gap under the title')
local effectLine
for index, line in ipairs(tipLines) do if line == 'Effect on your character:' then effectLine = index end end
assert(effectLine and tipLines[effectLine - 1] == ' ', 'a small gap before the effect block')
-- Your current defense from the character sheet, so parry and block are always in view.
gear.Client.Totals = function() return { health = 1000, stamina = 70, ap = 200, dps = 40, dodge = 6.5, parry = 5, block = 0 } end
tipLines = {}
panel.rows[1]:OnEnter()
tip = table.concat(tipLines, '\n')
assert(tip:find('Now: Dodge 6.50%, Parry 5.00%', 1, true) and not tip:find('Block', 1, true), tip)
assert(tip:find('Attack power: +2 (+1.0%)', 1, true) and tip:find('Melee damage: +0.1 DPS (+0.4%)', 1, true), tip)

print('Equip Assistant: small panel, slot and stat choice, upgrades list, loading items and Buy handoff passed.')
