local ns = TitanGatheredForever or select(2, ...)
local Gear = {}
ns.EquipAssistant = Gear

Gear.stats = {
    { value = 'agility', label = 'Agility', token = 'ITEM_MOD_AGILITY_SHORT' },
    { value = 'stamina', label = 'Stamina', token = 'ITEM_MOD_STAMINA_SHORT' },
    { value = 'strength', label = 'Strength', token = 'ITEM_MOD_STRENGTH_SHORT' },
    { value = 'intellect', label = 'Intellect', token = 'ITEM_MOD_INTELLECT_SHORT' },
    { value = 'spirit', label = 'Spirit', token = 'ITEM_MOD_SPIRIT_SHORT' },
    { value = 'armor', label = 'Armor', token = 'RESISTANCE0_NAME' },
}
Gear.slots = {
    [1] = 'Head', [2] = 'Neck', [3] = 'Shoulder', [5] = 'Chest', [6] = 'Waist',
    [7] = 'Legs', [8] = 'Feet', [9] = 'Wrist', [10] = 'Hands', [11] = 'Ring 1',
    [12] = 'Ring 2', [13] = 'Trinket 1', [14] = 'Trinket 2', [15] = 'Back',
    [16] = 'Main hand', [17] = 'Off hand', [18] = 'Ranged',
}
local slotsByEquip = {
    INVTYPE_HEAD = {1}, INVTYPE_NECK = {2}, INVTYPE_SHOULDER = {3},
    INVTYPE_CHEST = {5}, INVTYPE_ROBE = {5}, INVTYPE_WAIST = {6}, INVTYPE_LEGS = {7},
    INVTYPE_FEET = {8}, INVTYPE_WRIST = {9}, INVTYPE_HAND = {10}, INVTYPE_FINGER = {11, 12},
    INVTYPE_TRINKET = {13, 14}, INVTYPE_CLOAK = {15}, INVTYPE_WEAPON = {16, 17},
    INVTYPE_WEAPONMAINHAND = {16}, INVTYPE_2HWEAPON = {16}, INVTYPE_WEAPONOFFHAND = {17},
    INVTYPE_SHIELD = {17}, INVTYPE_HOLDABLE = {17}, INVTYPE_RANGED = {18},
    INVTYPE_RANGEDRIGHT = {18}, INVTYPE_THROWN = {18}, INVTYPE_RELIC = {18},
}

function Gear.SlotMatches(equip, slot)
    for _, target in ipairs(slotsByEquip[equip] or {}) do
        if target == slot then return true end
    end
    return false
end

Gear.armorKinds = { 'Cloth', 'Leather', 'Mail', 'Plate' }
local armorSlots = { [1] = true, [3] = true, [5] = true, [6] = true, [7] = true, [8] = true,
    [9] = true, [10] = true, [15] = true }
function Gear.IsArmorSlot(slot) return armorSlots[slot] == true end

function Gear.ArmorType(slot, choice, equipped)
    if not Gear.IsArmorSlot(slot) or choice == 'any' then return end
    if choice == 'match' then return equipped and equipped.armor end
    return choice
end

local function armorKind(classID, subclassID)
    if not (Enum and Enum.ItemClass and Enum.ItemArmorSubclass) or classID ~= Enum.ItemClass.Armor then return end
    for _, kind in ipairs(Gear.armorKinds) do
        if Enum.ItemArmorSubclass[kind] == subclassID then return kind end
    end
end

local function public(value, kind)
    if ns.IsPublic(value) and type(value) == kind then return value end
end

local function call(fn, ...)
    if not fn then return end
    return pcall(fn, ...)
end

function Gear.Variant(link)
    return type(link) == 'string' and (link:match('|H(item:[^|]+)|h') or link:match('^(item:[^|]+)$')) or nil
end

function Gear.NewSnapshot()
    return { listings = {}, byVariant = {}, missingLinks = 0 }
end

function Gear.AddListing(snapshot, itemID, link, buyout, required)
    local variant = Gear.Variant(link)
    if not variant then return end
    local existing = snapshot.byVariant[variant]
    if existing then
        if required and (not existing.required or required > existing.required) then existing.required = required end
        if buyout < existing.price then existing.price, existing.link = buyout, link end
    else
        local listing = { itemID = itemID, link = link, variant = variant, price = buyout, required = required }
        snapshot.listings[#snapshot.listings + 1] = listing
        snapshot.byVariant[variant] = listing
    end
end

-- false means an occupied slot whose link or item data is still unavailable.
local function conflicts(candidate, equipped, slot, second)
    if not candidate.unique and not candidate.category then return false end
    local count = 0
    for other, item in pairs(equipped) do
        if other ~= slot and other ~= second then
            if not item then return true end
            if candidate.unique and item.itemID == candidate.itemID then return true end
            if candidate.category and item.category == candidate.category then count = count + 1 end
        end
    end
    return candidate.category ~= nil and count >= candidate.limit
end

-- One damage score per item, the uncalibrated core of Titan Approx DPS: damage per second = weapon DPS + attack power
-- / 14, attack power from Strength and Agility by class (its ItemEffects rules). Casters count spell damage, a wand its
-- DPS. In the off hand weapon DPS counts half; a melee class's ranged weapon adds only its stats. Crit and hit are not
-- counted. nil when a stat the score needs cannot be read.
local MELEE = { WARRIOR = { strength = 2 }, PALADIN = { strength = 2 }, SHAMAN = { strength = 2 }, DRUID = { strength = 2 },
    ROGUE = { strength = 1, agility = 1 } }
local CASTERS = { MAGE = true, PRIEST = true, WARLOCK = true }
Gear.MELEE, Gear.CASTERS = MELEE, CASTERS

-- A caster fighting in melee gets 1 attack power per Strength (the class table of Titan Approx DPS).
local CASTER_MELEE = { strength = 1 }

-- What the worn weapons suggest (owner, 2026-12-27): the main hand and off hand together; spell power, or more Intellect
-- than Strength and Agility, says 'spells'; Strength, Agility or attack power says 'melee'. nil when they say nothing
-- (no such stat, an empty or unreadable hand) and for a hunter, whose damage is ranged.
function Gear.WeaponFocus(equipped, character)
    if type(equipped) ~= 'table' or (character and character.class == 'HUNTER') then return end
    local spell, intellect, melee = 0, 0, 0
    for _, slot in ipairs({ 16, 17 }) do
        local item = equipped[slot]
        local s = type(item) == 'table' and item.stats
        if s then
            spell = spell + (s.spell or 0)
            intellect = intellect + (s.intellect or 0)
            melee = melee + (s.strength or 0) + (s.agility or 0) + (s.ap or 0)
        end
    end
    if spell > 0 or intellect > melee then return 'spells' end
    if melee > 0 then return 'melee' end
end

-- Where the character's damage comes from, the 'Damage from' choice in Options: 'melee' or 'spells' as chosen; Auto
-- (nil or 'auto') from the worn weapons (character.weaponFocus, Client.Character), else by class: spells for mage,
-- priest and warlock, melee for the rest. Second value: 'choice', 'weapon' or 'class'.
function Gear.Focus(character, focus)
    if focus == 'melee' or focus == 'spells' then return focus, 'choice' end
    if character.weaponFocus == 'melee' or character.weaponFocus == 'spells' then return character.weaponFocus, 'weapon' end
    return CASTERS[character.class] and 'spells' or 'melee', 'class'
end

function Gear.DamageKind(character, slot, focus)
    local chosen = Gear.Focus(character, focus)
    if CASTERS[character.class] then
        if slot == 18 then return 'wand' end
        return chosen == 'melee' and 'melee' or 'spell'
    end
    if chosen == 'spells' then return 'spell' end
    if character.class == 'HUNTER' then return 'ranged' end
    if MELEE[character.class] then return 'melee' end
end

-- Whether the weapon's own DPS is part of the score in this slot (as in Gear.Damage): a melee class's main and off hand,
-- a hunter's ranged weapon, a wand.
function Gear.CountsWeaponDPS(character, slot, focus)
    local kind = Gear.DamageKind(character, slot, focus)
    return kind == 'wand' or (kind == 'melee' and (slot == 16 or slot == 17)) or (kind == 'ranged' and slot == 18)
end

-- The primary stat of each class. Shaman and druid follow the melee rules of the damage score (Strength).
Gear.PRIMARY = { ROGUE = 'agility', HUNTER = 'agility', WARRIOR = 'strength', PALADIN = 'strength',
    SHAMAN = 'strength', DRUID = 'strength', MAGE = 'intellect', PRIEST = 'intellect', WARLOCK = 'intellect' }

-- The stats a player may prefer in the options instead of the automatic choice.
Gear.PREFERRED = { 'agility', 'strength', 'intellect', 'stamina', 'spirit' }

-- What a search of this slot compares: a preferred stat from the options in every slot; with Spells chosen in Damage from,
-- 'spell' (spell power, then Intellect) in every slot, and the same with Auto for a spell caster except the wand slot,
-- ranked by wand DPS (owner, 2026-12-20); otherwise the damage score (shown as DPS) where the weapon's own
-- DPS counts and the class's primary stat everywhere else. nil while the class is unknown.
function Gear.SearchStat(character, slot, preferred, focus)
    for _, stat in ipairs(Gear.PREFERRED) do if stat == preferred then return stat end end
    if not Gear.PRIMARY[character.class] then return end
    if focus == 'spells' then return 'spell' end
    if Gear.CountsWeaponDPS(character, slot, focus) then return 'damage' end
    if Gear.Focus(character, focus) == 'spells' then return 'spell' end
    return Gear.PRIMARY[character.class]
end

function Gear.StatLabel(stat)
    if stat == 'spell' then return 'spell power' end
    for _, entry in ipairs(Gear.stats) do if entry.value == stat then return entry.label end end
    return stat
end

local function whole(value) return value >= 0 and math.floor(value + 0.5) or -math.floor(-value + 0.5) end

-- The gain as the list shows it: +1.2 DPS for a weapon, +3 Agility for the rest; spell power and Intellect for the
-- 'spell' ranking (row.spellGain, row.intellectGain), the spell power first.
function Gear.FormatGain(stat, gain, row)
    if stat == 'damage' then return string.format('+%.1f DPS', gain) end
    if stat == 'spell' and row then
        local parts = {}
        if (row.spellGain or 0) ~= 0 then parts[#parts + 1] = string.format('%+d spell power', whole(row.spellGain)) end
        if (row.intellectGain or 0) ~= 0 then parts[#parts + 1] = string.format('%+d Intellect', whole(row.intellectGain)) end
        return table.concat(parts, ', ')
    end
    return '+' .. tostring(math.floor(gain + 0.5)) .. ' ' .. Gear.StatLabel(stat)
end

-- The gain for the narrow Gain column: { { text, up } } in short words, what is gained first, so a weapon trading spell
-- power for Intellect reads "+5 Int" "-8 SP" (green, red). Every other stat: Gear.FormatGain as one part.
function Gear.ShortGain(row)
    if row.stat ~= 'spell' then return { { text = Gear.FormatGain(row.stat, row.gain, row), up = true } } end
    local parts, spell, intellect = {}, whole(row.spellGain or 0), whole(row.intellectGain or 0)
    if spell > 0 then parts[#parts + 1] = { text = '+' .. spell .. ' SP', up = true } end
    if intellect ~= 0 then parts[#parts + 1] = { text = string.format('%+d Int', intellect), up = intellect > 0 } end
    if spell < 0 then parts[#parts + 1] = { text = spell .. ' SP', up = false } end
    return parts
end

function Gear.Damage(item, slot, character, focus)
    local s, kind = item.stats, Gear.DamageKind(character, slot, focus)
    if kind == 'spell' then return s.spell end
    if kind == 'wand' then return s.dps end
    if kind == 'ranged' then
        if s.rap == nil or s.agility == nil or (slot == 18 and s.dps == nil) then return end
        return (slot == 18 and s.dps or 0) + (s.rap + 2 * s.agility) / 14
    end
    local rule = MELEE[character.class] or (CASTERS[character.class] and CASTER_MELEE)
    if not rule or s.ap == nil or s.strength == nil or s.agility == nil then return end
    local hand = slot == 16 and 1 or slot == 17 and 0.5 or 0
    if hand > 0 and s.dps == nil then return end
    return hand * (s.dps or 0) + (s.ap + (rule.strength or 0) * s.strength + (rule.agility or 0) * s.agility) / 14
end

-- What an upgrade does to the character, by the class table of Titan Approx DPS (ref-item-stat-effects.md, from the
-- Forever data overview): 10 health per Stamina and 15 mana per Intellect above the first 20 points, melee and ranged
-- attack power from Strength and Agility by class (a druid's Agility only in Cat Form), crit from Agility and
-- Intellect at level 60 only. Damage is the score in DPS (attack power / 14 plus weapon DPS), melee and ranged.
-- Dodge, parry, block, defense, hit and the like have no documented conversion: an item that lists them shows them as
-- they are. Spirit is shown as its share of your Spirit. totals is the character sheet (Client.Totals); percent is nil
-- where a total is unknown. Returns entries {key, label, amount, percent} in a fixed order, only for changed values.
local EFFECT_RULES = {
    WARRIOR = { meleeStr = 2, rangedAgi = 2, agiPerCrit = 20 },
    PALADIN = { meleeStr = 2, agiPerCrit = 19.8, intPerCrit = 59.9 },
    HUNTER = { meleeStr = 1, meleeAgi = 1, rangedAgi = 2, agiPerCrit = 52.9, intPerCrit = 60.6 },
    ROGUE = { meleeStr = 1, meleeAgi = 1, rangedAgi = 2, agiPerCrit = 29 },
    SHAMAN = { meleeStr = 2, agiPerCrit = 19.7, intPerCrit = 59.2 },
    DRUID = { meleeStr = 2, catAgi = 1, agiPerCrit = 20, intPerCrit = 59.9 },
    MAGE = { meleeStr = 1, agiPerCrit = 19.5, intPerCrit = 59.5 },
    PRIEST = { meleeStr = 1, agiPerCrit = 20, intPerCrit = 59.5 },
    WARLOCK = { meleeStr = 1, agiPerCrit = 20, intPerCrit = 60.6 },
}
Gear.EFFECT_RULES = EFFECT_RULES
local CRIT_LEVEL = 60
local FREE_POINTS = 20
local function pool(total, delta, per)
    local function value(points) points = math.max(points, 0); return math.min(points, FREE_POINTS) + per * math.max(points - FREE_POINTS, 0) end
    if not total then return per * delta end
    return value(total + delta) - value(total)
end

-- Dodge from Agility, in percent points per point of Agility. A rate measured on this class and level (LearnRates)
-- comes first; at level 60 the class table gives it (the Agility for 1% dodge is half that for 1% crit for rogues and
-- hunters, the same for the other classes). nil below 60 until one is measured.
function Gear.DodgeRate(character)
    local learned = type(ns.db) == 'table' and type(ns.db.equipRates) == 'table' and ns.db.equipRates.dodge
    local rate = type(learned) == 'table' and learned[tostring(character.class) .. ':' .. tostring(character.level)]
    if type(rate) == 'number' then return rate end
    local rule = EFFECT_RULES[character.class]
    if character.level ~= CRIT_LEVEL or not (rule and rule.agiPerCrit) then return end
    local half = (character.class == 'ROGUE' or character.class == 'HUNTER') and 0.5 or 1
    return 1 / (rule.agiPerCrit * half)
end

-- Measures the dodge rate from the character sheet: two readings at the same level and Defense whose Agility differs
-- (a gear swap, a buff) give dodge change / Agility change. A change no Agility explains (Evasion) is ignored.
function Gear.LearnRates(character, totals)
    if type(ns.db) ~= 'table' or not character.class or not character.level then return end
    if type(totals.agility) ~= 'number' or type(totals.dodge) ~= 'number' then return end
    local store = ns.db.equipRates
    if type(store) ~= 'table' then store = { samples = {}, dodge = {} }; ns.db.equipRates = store end
    local id = ns.characterID or 'player'
    local last = store.samples[id]
    local now = { level = character.level, agility = totals.agility, dodge = totals.dodge, defense = totals.defense }
    if last and last.level == now.level and last.defense == now.defense and math.abs(now.agility - last.agility) >= 2 then
        local rate = (now.dodge - last.dodge) / (now.agility - last.agility)
        if rate > 0 and rate < 0.25 then store.dodge[character.class .. ':' .. character.level] = rate end
    end
    store.samples[id] = now
end

-- A readable name for an item stat key: the game's own text, else the key without ITEM_MOD_ and _SHORT.
local function statName(key)
    local name = _G[key]
    if type(name) == 'string' and name ~= '' then return name end
    local words = key:gsub('^ITEM_MOD_', ''):gsub('_SHORT$', ''):gsub('_RATING$', ''):lower():gsub('_', ' ')
    return (words:gsub('^%l', string.upper))
end

-- Effects shown in percent points of a chance, not as amounts with a share.
local PERCENT_KEYS = { crit = true, spellCrit = true, critEquip = true, dodge = true, parry = true, block = true, hit = true }
Gear.PERCENT_KEYS = PERCENT_KEYS

function Gear.Effects(row, character, totals)
    totals = totals or {}
    local item, current, extra, slot = row.item, row.current, row.extra, row.slot
    local function d(key)
        local a, b, c = item.stats[key], current.stats[key], extra and extra.stats[key] or 0
        if a == nil or b == nil or c == nil then return end
        return a - b - c
    end
    local list = {}
    local function add(key, label, amount, total)
        if amount == nil or math.abs(amount) < ((key == 'damage' or key == 'rangedDamage') and 0.05 or PERCENT_KEYS[key] and 0.005 or 0.5) then return end
        list[#list + 1] = { key = key, label = label, amount = amount,
            percent = type(total) == 'number' and total > 0 and amount / total * 100 or nil }
    end
    local rule = EFFECT_RULES[character.class] or {}
    local agility, strength = d('agility'), d('strength')
    local kind = Gear.DamageKind(character, slot, row.focus)
    -- The damage score of the search: melee for a melee class, ranged for a hunter, a wand for a caster.
    if kind == 'melee' or kind == 'ranged' or kind == 'wand' then
        local after, before = Gear.Damage(item, slot, character, row.focus), Gear.Damage(current, slot, character, row.focus)
        local displaced = extra and Gear.Damage(extra, 17, character, row.focus) or 0
        if after and before and displaced then
            local label = kind == 'melee' and 'Melee damage' or kind == 'wand' and 'Wand damage' or 'Ranged damage'
            add('damage', label, after - before - displaced, kind == 'melee' and totals.dps or totals.rangedDps)
        end
    end
    local rangedPower = rule.rangedAgi and d('rap') and agility and d('rap') + rule.rangedAgi * agility or nil
    -- A melee class with a ranged weapon (bow, gun, thrown): its ranged DPS, when the game reports one.
    if kind == 'melee' and rangedPower and totals.rangedDps then
        add('rangedDamage', 'Ranged damage', rangedPower / 14 + (slot == 18 and d('dps') or 0), totals.rangedDps)
    end
    local agilityPower = rule.meleeAgi or (rule.catAgi and totals.catForm and rule.catAgi) or 0
    if d('ap') and agility and strength then
        add('ap', 'Attack power', d('ap') + (rule.meleeStr or 0) * strength + agilityPower * agility, totals.ap)
    end
    add('rap', 'Ranged attack power', rangedPower, totals.rap)
    if CASTERS[character.class] then add('spell', 'Spell damage', d('spell'), totals.spell) end
    local intellect = d('intellect')
    if character.level == CRIT_LEVEL then
        if rule.agiPerCrit and agility then add('crit', 'Crit chance', agility / rule.agiPerCrit) end
        if rule.intPerCrit and intellect then add('spellCrit', 'Spell crit chance', intellect / rule.intPerCrit) end
    end
    -- Dodge: Agility at the known rate plus Equip bonuses; parry, block and the rest from Equip lines only.
    local function bonus(key)
        local function value(source) return source and source.bonus and source.bonus[key] or 0 end
        return value(item) - value(current) - value(extra)
    end
    local fromAgility = totals.dodgeRate and agility and agility * totals.dodgeRate or 0
    add('dodge', 'Dodge chance', fromAgility + bonus('dodge'))
    if fromAgility ~= 0 and list[#list].key == 'dodge' then list[#list].approx = true end
    add('parry', 'Parry chance', bonus('parry'))
    add('block', 'Block chance', bonus('block'))
    add('blockValue', 'Block value', bonus('blockValue'))
    add('defense', 'Defense', bonus('defense'))
    add('hit', 'Hit chance', bonus('hit'))
    add('critEquip', 'Crit chance (Equip)', bonus('crit'))
    local stamina = d('stamina')
    if stamina and stamina ~= 0 then add('health', 'Health', pool(totals.stamina, stamina, 10), totals.health) end
    if totals.mana and intellect and intellect ~= 0 then add('mana', 'Mana', pool(totals.intellect, intellect, 15), totals.mana) end
    add('armor', 'Armor', d('armor'), totals.armor)
    add('spirit', 'Spirit (regeneration)', d('spirit'), totals.spirit)
    -- Stats the items list themselves without a known conversion, sorted by name.
    local keys, seen = {}, {}
    for _, source in ipairs({ item, current, extra or {} }) do
        for key in pairs(source.other or {}) do if not seen[key] then seen[key] = true; keys[#keys + 1] = key end end
    end
    table.sort(keys)
    for _, key in ipairs(keys) do
        local function value(source) return source and source.other and source.other[key] or 0 end
        add('other:' .. key, statName(key), value(item) - value(current) - value(extra))
    end
    return list
end

-- +0.2 DPS (+0.5%), -40 (-5.0%), +40 without a known total.
function Gear.FormatEffect(entry)
    local amount
    if entry.key == 'damage' or entry.key == 'rangedDamage' then amount = string.format('%+.1f DPS', entry.amount)
    elseif PERCENT_KEYS[entry.key] then return (entry.approx and 'about ' or '') .. string.format('%+.2f%%', entry.amount)
    else
        local whole = entry.amount >= 0 and math.floor(entry.amount + 0.5) or -math.floor(-entry.amount + 0.5)
        amount = (whole > 0 and '+' or '') .. whole
    end
    if entry.percent then amount = amount .. string.format(' (%+.1f%%)', entry.percent) end
    return amount
end

local WEAPON_SLOTS = { [16] = true, [17] = true, [18] = true }
-- The items with a weapon DPS: a shield, an off-hand item and a relic are not weapons.
local WEAPONS = { INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true, INVTYPE_WEAPONOFFHAND = true, INVTYPE_2HWEAPON = true,
    INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true }

-- A weapon must have at least the weapon DPS of the one worn in the slot (owner, 2026-12-20): true when it has, false when
-- it has less, nil when either DPS cannot be read. Anything else passes.
-- The damage stat of the class that no upgrade may lower, in any slot (owner, 2026-12-20): spell power for casters,
-- ranged attack power for hunters, attack power for melee classes. nil for a class not known yet.
function Gear.PowerStat(character, focus)
    local chosen = Gear.Focus(character, focus)
    if chosen == 'spells' then return 'spell' end
    if character.class == 'HUNTER' then return 'rap' end
    if MELEE[character.class] or CASTERS[character.class] then return 'ap' end
end
Gear.POWER_LABELS = { spell = 'spell power', rap = 'ranged attack power', ap = 'attack power' }

-- true when the item keeps the class's damage stat (against the worn item, plus the off hand a two-hand weapon
-- displaces), false when it loses some, nil when a value cannot be read.
-- No item may lower the damage stat, weapons included: a weapon trading spell power for Intellect was tried and undone
-- (owner, 2026-12-27), as Intellect gives mana and spell crit, not spell damage.
local function keepsPower(candidate, current, extra, character, focus)
    local key = Gear.PowerStat(character, focus)
    if not key then return true end
    local incoming, outgoing = candidate.stats[key], current.stats[key]
    local displaced = extra and extra.stats[key] or 0
    if incoming == nil or outgoing == nil or displaced == nil then return nil end
    return incoming >= outgoing + displaced
end

local function reachesDPS(candidate, current, slot)
    if not (WEAPON_SLOTS[slot] and WEAPONS[candidate.equip]) then return true end
    local own, worn = candidate.stats.dps, current.stats.dps
    if own == nil or worn == nil then return nil end
    return own >= worn
end
Gear.DAMAGE_KEYS = { dps = { 'ITEM_MOD_DAMAGE_PER_SECOND_SHORT' }, ap = { 'ITEM_MOD_ATTACK_POWER_SHORT' },
    rap = { 'ITEM_MOD_RANGED_ATTACK_POWER_SHORT' }, spell = { 'ITEM_MOD_SPELL_POWER_SHORT', 'ITEM_MOD_SPELL_DAMAGE_DONE_SHORT' } }

local function compare(stat, candidate, current, extra, delta)
    local incoming, outgoing = candidate.stats[stat], current.stats[stat]
    local displaced = extra and extra.stats[stat] or 0
    if incoming == nil or outgoing == nil or (extra and extra.stats[stat] == nil) then return end
    local previous = outgoing + displaced
    delta[stat] = incoming - previous
    return delta[stat], previous, incoming
end

-- Why an item is no upgrade, the check it came closest to passing last: 'usable', 'level', 'type' (armor or weapon
-- type, or the slot it would conflict with), 'dps' (below the worn weapon DPS), 'power' (less of the class's damage
-- stat), 'stat' (not more of the compared stat). Gear.Evaluate returns it third when there is no upgrade.
local REASON_RANK = { type = 1, dps = 2, power = 3, stat = 4 }

-- kinds (Gear.WantedKinds): the weapon types the main or off hand may take; without it a weapon slot keeps the worn type.
-- Only the item against what it replaces: no off-hand item is added to a one-hand weapon (owner, 2026-12-27). focus:
-- Damage from in Options ('auto', 'melee', 'spells'); spell damage (Spells, or Auto for a caster) has no DPS floor.
function Gear.Evaluate(candidate, equipped, character, stat, selectedSlot, price, auctionRequired, armorChoice, kinds, focus)
    local slots = slotsByEquip[candidate.equip]
    local required = math.max(candidate.required, auctionRequired or 0)
    if not slots then return nil, nil, 'type' end
    if not candidate.usable then return nil, nil, 'usable' end
    if required > character.level then return nil, nil, 'level' end
    local best, unknown, why
    local function note(reason) if not why or REASON_RANK[reason] > REASON_RANK[why] then why = reason end end
    -- The candidate against what it replaces in the slot.
    local function judge(item, slot, current, extra, itemPrice)
        -- Spell damage, chosen or Auto for a caster, needs no minimum weapon DPS (owner rule, 2026-12-20).
        local floor = Gear.Focus(character, focus) == 'spells' or reachesDPS(item, current, slot)
        if floor == nil then unknown = true; return end
        if floor == false then note('dps'); return end
        local delta, gain, before, after = {}, nil, nil, nil
        local keeps = keepsPower(item, current, extra, character, focus)
        if keeps == nil then unknown = true end
        local spellGain, intellectGain
        if stat == 'damage' then
            after, before = Gear.Damage(item, slot, character, focus), Gear.Damage(current, slot, character, focus)
            local displaced = extra and Gear.Damage(extra, 17, character, focus) or 0
            if after == nil or before == nil or displaced == nil then unknown = true
            else
                before = before + displaced
                gain = after - before
                for _, tracked in ipairs(Gear.stats) do compare(tracked.value, item, current, extra, delta) end
            end
        elseif stat == 'spell' then
            -- Spell power first; the same spell power with more Intellect is an upgrade too.
            spellGain, before, after = compare('spell', item, current, extra, delta)
            intellectGain = compare('intellect', item, current, extra, delta)
            if spellGain == nil or intellectGain == nil then unknown = true
            else
                if spellGain > 0 or (spellGain == 0 and intellectGain > 0) then gain = spellGain + intellectGain / 1000 else gain = 0 end
                for _, tracked in ipairs(Gear.stats) do compare(tracked.value, item, current, extra, delta) end
            end
        elseif stat then
            gain, before, after = compare(stat, item, current, extra, delta)
            if gain == nil then unknown = true
            elseif after <= 0 then gain = nil
            else
                for _, tracked in ipairs(Gear.stats) do compare(tracked.value, item, current, extra, delta) end
            end
        else
            local total, valid = 0, true
            for _, tracked in ipairs(Gear.stats) do
                local difference = compare(tracked.value, item, current, extra, delta)
                if difference == nil then unknown = true; valid = false; break end
                if difference < 0 then valid = false; break end
                total = total + difference
            end
            if valid then gain = total end
        end
        local enough = gain and gain > (stat == 'damage' and 0.005 or 0)
        if keeps and enough and (not best or gain > best.gain) then
            best = { slot = slot, item = candidate, current = current, extra = extra, focus = focus,
                price = itemPrice, required = required, gain = gain, before = before, after = after, delta = delta,
                spellGain = spellGain, intellectGain = intellectGain }
        elseif keeps == false then note('power')
        elseif keeps and not enough and (gain ~= nil or not unknown) then note('stat') end
    end
    for _, slot in ipairs(slots) do
        local current = equipped[slot]
        local offHand = equipped[17]
        local twoHand = candidate.equip == 'INVTYPE_2HWEAPON'
        local mainHand = equipped[16]
        local allowed = slot ~= 17 or (mainHand ~= false and (not mainHand or mainHand.equip ~= 'INVTYPE_2HWEAPON')
            and (candidate.equip ~= 'INVTYPE_WEAPON' and candidate.equip ~= 'INVTYPE_WEAPONOFFHAND' or character.dualWield))
        if (not selectedSlot or selectedSlot == slot) and allowed and current ~= nil then
            local armor = Gear.ArmorType(slot, armorChoice, current)
            local fits = current and (not armor or candidate.armor == armor)
                and not (WEAPON_SLOTS[slot] and kinds and not kinds[candidate.kind])
                and not (WEAPON_SLOTS[slot] and not kinds and armorChoice == 'match' and current.kind and candidate.kind ~= current.kind)
                and not conflicts(candidate, equipped, slot, twoHand and 17 or nil)
            if current == false or (twoHand and offHand == false) then
                unknown = true
            elseif not fits then
                note('type')
            else
                local extra = twoHand and offHand or nil
                judge(candidate, slot, current, extra, price)
            end
        end
    end
    return best, unknown, not best and why or nil
end

-- Rows ({ gain, price }) without those that cost more than another row and gain less, or cost the same and gain less,
-- or gain the same and cost more: such an item is never the better buy (owner, 2026-12-27). The same gain at the same
-- price stays. Returns the kept rows in their order and how many went.
function Gear.DropDearer(rows)
    local kept, dropped = {}, 0
    for _, row in ipairs(rows) do
        local beaten = false
        for _, other in ipairs(rows) do
            if other ~= row and other.gain >= row.gain and other.price <= row.price
                and (other.gain > row.gain or other.price < row.price) then beaten = true; break end
        end
        if beaten then dropped = dropped + 1 else kept[#kept + 1] = row end
    end
    return kept, dropped
end

-- A slot with nothing on it: every stat 0, so any item that adds something is an upgrade.
function Gear.Empty()
    local stats = { dps = 0, ap = 0, rap = 0, spell = 0 }
    for _, stat in ipairs(Gear.stats) do stats[stat.value] = 0 end
    return { empty = true, stats = stats, bonus = {}, other = {} }
end

-- The weapon types the main hand, off hand and ranged slot can search, by the skill that allows them (WeaponMasters ids;
-- shield is the Shield skill, wand the Wands skill). hands: 16 main hand, 17 off hand ('dual' only with dual wield), 18
-- ranged. Held in the off hand needs no skill; a relic only the class that uses it.
Gear.WEAPON_TYPES = {
    { id = 'axe1', label = 'One-handed axes', class = 'Weapon', subclass = 'Axe1H', hands = { [16] = true, [17] = 'dual' } },
    { id = 'axe2', label = 'Two-handed axes', class = 'Weapon', subclass = 'Axe2H', hands = { [16] = true } },
    { id = 'mace1', label = 'One-handed maces', class = 'Weapon', subclass = 'Mace1H', hands = { [16] = true, [17] = 'dual' } },
    { id = 'mace2', label = 'Two-handed maces', class = 'Weapon', subclass = 'Mace2H', hands = { [16] = true } },
    { id = 'sword1', label = 'One-handed swords', class = 'Weapon', subclass = 'Sword1H', hands = { [16] = true, [17] = 'dual' } },
    { id = 'sword2', label = 'Two-handed swords', class = 'Weapon', subclass = 'Sword2H', hands = { [16] = true } },
    { id = 'dagger', label = 'Daggers', class = 'Weapon', subclass = 'Dagger', hands = { [16] = true, [17] = 'dual' } },
    { id = 'fist', label = 'Fist weapons', class = 'Weapon', subclass = 'Unarmed', hands = { [16] = true, [17] = 'dual' } },
    { id = 'staff', label = 'Staves', class = 'Weapon', subclass = 'Staff', hands = { [16] = true } },
    { id = 'polearm', label = 'Polearms', class = 'Weapon', subclass = 'Polearm', hands = { [16] = true } },
    { id = 'shield', label = 'Shields', class = 'Armor', subclass = 'Shield', hands = { [17] = true } },
    { id = 'held', label = 'Held in off hand', class = 'Armor', subclass = 'Generic', hands = { [17] = true }, always = true },
    { id = 'bow', label = 'Bows', class = 'Weapon', subclass = 'Bows', hands = { [18] = true } },
    { id = 'crossbow', label = 'Crossbows', class = 'Weapon', subclass = 'Crossbow', hands = { [18] = true } },
    { id = 'gun', label = 'Guns', class = 'Weapon', subclass = 'Guns', hands = { [18] = true } },
    { id = 'thrown', label = 'Thrown', class = 'Weapon', subclass = 'Thrown', hands = { [18] = true } },
    { id = 'wand', label = 'Wands', class = 'Weapon', subclass = 'Wand', hands = { [18] = true } },
    { id = 'libram', label = 'Librams', class = 'Armor', subclass = 'Libram', hands = { [18] = true }, onlyClass = 'PALADIN' },
    { id = 'idol', label = 'Idols', class = 'Armor', subclass = 'Idol', hands = { [18] = true }, onlyClass = 'DRUID' },
    { id = 'totem', label = 'Totems', class = 'Armor', subclass = 'Totem', hands = { [18] = true }, onlyClass = 'SHAMAN' },
}

local function kindOf(entry)
    local enums = Enum
    local classID = enums and enums.ItemClass and enums.ItemClass[entry.class]
    local subclasses = enums and (entry.class == 'Weapon' and enums.ItemWeaponSubclass or enums.ItemArmorSubclass)
    local subclassID = subclasses and subclasses[entry.subclass]
    if classID and subclassID then return classID .. ':' .. subclassID end
end

-- The types the slot can search for this character. known: skill id -> true (Client.KnownWeapons), nil when the client
-- cannot tell (then every type of the slot is offered; the game's usable filter still hides the rest).
function Gear.WeaponChoices(slot, known, character)
    local list = {}
    if slot ~= 16 and slot ~= 17 and slot ~= 18 then return list end
    for _, entry in ipairs(Gear.WEAPON_TYPES) do
        local hand = entry.hands[slot]
        local learned = entry.always or (not entry.onlyClass and (not known or known[entry.id]))
            or (entry.onlyClass and character and character.class == entry.onlyClass)
        if hand and learned and (hand ~= 'dual' or (character and character.dualWield)) and kindOf(entry) then
            list[#list + 1] = { value = entry.id, label = entry.label, kind = kindOf(entry) }
        end
    end
    return list
end

-- The weapon types a search of the slot takes, as a set of 'classID:subclassID', from the choice: a type id, 'any'
-- (every type offered) or 'match' (the worn one; every type when the hand is empty). A type no longer offered counts as
-- 'match'. nil means no restriction (an armor slot, or a weapon slot without any type to offer).
-- A tool in the weapon hand (Miscellaneous weapons: skinning knife, mining pick, blacksmith hammer) or a fishing pole:
-- it names no weapon type, so 'Like the worn one' searches every learned type, as for an empty hand.
function Gear.IsTool(item)
    local kind = type(item) == 'table' and item.kind
    local sub = Enum and Enum.ItemWeaponSubclass
    local generic, pole = sub and sub.Generic or 14, sub and (sub.Fishingpole or sub.FishingPole) or 20
    return kind == ('2:' .. generic) or kind == ('2:' .. pole)
end

function Gear.WantedKinds(slot, choice, current, known, character)
    local worn = type(current) == 'table' and not Gear.IsTool(current) and current.kind or nil
    if slot ~= 16 and slot ~= 17 and slot ~= 18 then return end
    local choices, kinds = Gear.WeaponChoices(slot, known, character), {}
    for _, entry in ipairs(choices) do
        if entry.value == choice then kinds[entry.kind] = true; return kinds end
    end
    if choice ~= 'any' and worn then return { [worn] = true } end
    for _, entry in ipairs(choices) do kinds[entry.kind] = true end
    if next(kinds) then return kinds end
end

-- One text for a set of kinds, sorted, to tell whether two searches looked for the same types.
function Gear.KindsKey(kinds)
    if type(kinds) ~= 'table' then return kinds end
    local list = {}
    for kind in pairs(kinds) do list[#list + 1] = kind end
    table.sort(list)
    return table.concat(list, ',')
end

local Client = {}
Gear.Client = Client

-- The weapon skills of the character (WeaponMasters reads the spell book and the skill lines) and the Shield skill.
-- nil when the client cannot tell.
function Client.KnownWeapons()
    local masters = ns.WeaponMasters
    local ok, known = call(masters and masters.KnownSkills)
    if not ok or type(known) ~= 'table' then return end
    local result = {}
    for id, has in pairs(known) do result[id] = has == true end
    local spell = (C_SpellBook and C_SpellBook.IsSpellKnown) or IsPlayerSpell or IsSpellKnown
    local shieldOK, shield = call(spell, 9116)
    result.shield = shieldOK and shield == true
    local wandOK, wand = call(spell, 5009)
    local classOK, _, class = call(UnitClass, 'player')
    result.wand = (wandOK and wand == true) or (classOK and CASTERS[class] == true) or false
    return result
end

function Client.EquipLocation(itemID)
    local ok, _, _, _, equip, _, classID, subclassID = call(C_Item and C_Item.GetItemInfoInstant, itemID)
    if not ok then return end
    if public(classID, 'number') and public(subclassID, 'number') then
        return public(equip, 'string'), armorKind(classID, subclassID)
    end
    return public(equip, 'string')
end

local function armorFromTooltip(link)
    local ok, tooltip = call(C_TooltipInfo and C_TooltipInfo.GetHyperlink, link)
    local label = _G.RESISTANCE0_NAME or _G.ARMOR
    if not ok or not public(tooltip, 'table') or not public(tooltip.lines, 'table')
        or type(label) ~= 'string' or #tooltip.lines == 0 then return end
    local word = label:gsub('(%W)', '%%%1')
    for _, line in ipairs(tooltip.lines) do
        if not public(line, 'table') or not ns.IsPublic(line.leftText) then return end
        local text = public(line.leftText, 'string')
        if text then
            local amount = text:match('^([%d,%.]+)%s+' .. word .. '$')
                or text:match('^' .. word .. '%s+([%d,%.]+)$')
            if amount then return tonumber((amount:gsub('[^%d]', ''))) end
        end
    end
    return 0
end

function Client.Item(link)
    local variant = Gear.Variant(link)
    if not variant then return end
    local ok, name, fullLink, quality, level, required, _, subType, _, equip, _, _, classID, subclassID =
        call(C_Item and C_Item.GetItemInfo, link)
    if not ok or not public(name, 'string') or not public(level, 'number') or not public(required, 'number')
        or not public(equip, 'string') then return end
    if not slotsByEquip[equip] then return false end
    local read, stats = call(C_Item and C_Item.GetItemStats, link)
    if not read or not public(stats, 'table') then return end
    local itemID = tonumber(variant:match('^item:(%d+)'))
    -- A link built from a live browse row is bare; the game's own link shows the item in chat and in tooltips.
    if not link:find('|H', 1, true) and public(fullLink, 'string') and fullLink:find('|H', 1, true) then link = fullLink end
    local displayName = link:match('|h%[(.-)%]|h') or name
    local item = { itemID = itemID, link = link, name = displayName, level = level, required = required, equip = equip, stats = {},
        quality = public(quality, 'number') }
    if public(classID, 'number') and public(subclassID, 'number') then
        item.armor = armorKind(classID, subclassID)
        -- Weapon slots compare the same kind only (a dagger with daggers, a shield with shields).
        item.kind = classID .. ':' .. subclassID
        item.subType = public(subType, 'string')
    else
        local _, armor = Client.EquipLocation(itemID)
        item.armor = armor
    end
    for _, stat in ipairs(Gear.stats) do
        local value = stats[stat.token]
        if ns.IsPublic(value) then
            if value == nil and stat.value == 'armor' then
                value = stats.ITEM_MOD_ARMOR_SHORT
                if ns.IsPublic(value) and value == nil then value = armorFromTooltip(link) end
            elseif value == nil then value = 0 end
            item.stats[stat.value] = public(value, 'number')
        end
    end
    item.bonus = Client.EquipBonuses(link)
    -- Other stats the item lists (defense, dodge, parry, block, hit and the like) for the tooltip, never for the score.
    local known = { ITEM_MOD_ARMOR_SHORT = true, RESISTANCE0_NAME = true }
    for _, stat in ipairs(Gear.stats) do known[stat.token] = true end
    for _, keys in pairs(Gear.DAMAGE_KEYS) do for _, key in ipairs(keys) do known[key] = true end end
    item.other = {}
    for key, value in pairs(stats) do
        if type(key) == 'string' and key:find('^ITEM_MOD_') and not known[key] and public(value, 'number') then item.other[key] = value end
    end
    -- What the damage score reads; absent means 0, a hidden value unknown.
    for field, keys in pairs(Gear.DAMAGE_KEYS) do
        local value = 0
        for _, key in ipairs(keys) do
            local raw = stats[key]
            if not ns.IsPublic(raw) then value = nil; break end
            if type(raw) == 'number' then value = raw; break end
        end
        item.stats[field] = value
    end
    local uniqueOK, unique = call(C_Item.GetItemUniquenessByID, itemID)
    local categoryOK, category, limit = call(C_Item.GetItemUniqueness, link)
    item.unique = uniqueOK and public(unique, 'boolean') or false
    if categoryOK and public(category, 'number') and category > 0 and public(limit, 'number') and limit > 0 then
        item.category, item.limit = category, limit
    end
    return item
end

-- Whether the character can wear the item: the game prints what blocks it (armor or weapon type, level, class) in red
-- in the item tooltip. IsUsableItem is not used: it answers whether an item can be clicked, false for all armor.
-- nil when the tooltip cannot be read.
local function red(color)
    if type(color) ~= 'table' then return false end
    local r, g, b = color.r, color.g, color.b
    if not (ns.IsPublic(r) and ns.IsPublic(g) and ns.IsPublic(b)) then return false end
    return type(r) == 'number' and type(g) == 'number' and type(b) == 'number' and r > 0.9 and g < 0.3 and b < 0.3
end

-- The tooltip line of the required level (Requires Level 26), as a pattern from the game's own text.
local function levelLine(text)
    local format = _G.ITEM_MIN_LEVEL
    if type(format) ~= 'string' or not public(text, 'string') then return false end
    local pattern = '^' .. format:gsub('([%(%)%.%+%-%*%?%[%]%^%$])', '%%%1'):gsub('%%d', '%%d+') .. '$'
    return text:match(pattern) ~= nil
end

-- ignoreLevel (levels ahead in the options): a red required-level line does not block; the panel checks the level.
function Client.Usable(link, ignoreLevel)
    local ok, tooltip = call(C_TooltipInfo and C_TooltipInfo.GetHyperlink, link)
    if not ok or not public(tooltip, 'table') or not public(tooltip.lines, 'table') or #tooltip.lines == 0 then return end
    for _, line in ipairs(tooltip.lines) do
        if not public(line, 'table') then return end
        if red(line.rightColor) then return false end
        if red(line.leftColor) and not (ignoreLevel and levelLine(line.leftText)) then return false end
    end
    return true
end

function Client.Character(equipped)
    local ok, dual = call(CanDualWield)
    local off = equipped[17]
    local usingOffHandWeapon = off and (off.equip == 'INVTYPE_WEAPON' or off.equip == 'INVTYPE_WEAPONOFFHAND')
    local classOK, _, class = call(UnitClass, 'player')
    local character = { level = public(UnitLevel('player'), 'number') or 0, class = classOK and public(class, 'string') or nil,
        dualWield = (ok and public(dual, 'boolean') == true) or usingOffHandWeapon == true }
    character.weaponFocus = Gear.WeaponFocus(equipped, character)
    return character
end

-- Old items carry parry, dodge, block, hit, crit and Defense as green Equip lines, which GetItemStats leaves out.
local EQUIP_LINES = {
    { 'parry', 'chance to parry an attack by (%d+)%%' },
    { 'dodge', 'chance to dodge an attack by (%d+)%%' },
    { 'block', 'chance to block attacks with a shield by (%d+)%%' },
    { 'blockValue', 'block value of your shield by (%d+)' },
    { 'hit', 'chance to hit by (%d+)%%' },
    { 'crit', 'chance to get a critical strike by (%d+)%%' },
    { 'defense', 'Increased Defense %+(%d+)' },
}
function Client.EquipBonuses(link)
    local ok, tooltip = call(C_TooltipInfo and C_TooltipInfo.GetHyperlink, link)
    if not ok or not public(tooltip, 'table') or not public(tooltip.lines, 'table') then return {} end
    local bonus = {}
    for _, line in ipairs(tooltip.lines) do
        local text = public(line, 'table') and public(line.leftText, 'string')
        if text and text:find('^Equip:') then
            for _, rule in ipairs(EQUIP_LINES) do
                local value = tonumber(text:match(rule[2]))
                if value then bonus[rule[1]] = (bonus[rule[1]] or 0) + value end
            end
        end
    end
    return bonus
end

-- The character sheet the effects are measured against. Unreadable values stay nil.
function Client.Totals()
    local function number(value) return public(value, 'number') end
    local function read(fn, ...)
        if type(fn) ~= 'function' then return end
        local result = { pcall(fn, ...) }
        if not result[1] then return end
        for index = 2, #result do if not ns.IsPublic(result[index]) then return end end
        return unpack(result, 2)
    end
    local totals = { health = number(read(UnitHealthMax, 'player')) }
    if read(UnitPowerType, 'player') == 0 then totals.mana = number(read(UnitPowerMax, 'player', 0)) end
    for index, key in ipairs({ 'strength', 'agility', 'stamina', 'intellect', 'spirit' }) do
        totals[key] = number(select(2, read(UnitStat, 'player', index)))
    end
    totals.armor = number(select(2, read(UnitArmor, 'player')))
    local function power(fn)
        local base, plus, minus = read(fn, 'player')
        if number(base) then return base + (number(plus) or 0) + (number(minus) or 0) end
    end
    totals.ap, totals.rap = power(UnitAttackPower), power(UnitRangedAttackPower)
    for school = 2, 7 do
        local bonus = number(read(GetSpellBonusDamage, school))
        if bonus and (not totals.spell or bonus > totals.spell) then totals.spell = bonus end
    end
    local low, high, offLow, offHigh = read(UnitDamage, 'player')
    local speed, offSpeed = read(UnitAttackSpeed, 'player')
    if number(low) and number(high) and number(speed) and speed > 0 then
        totals.dps = (low + high) / 2 / speed
        if number(offLow) and number(offHigh) and number(offSpeed) and offSpeed > 0 then
            totals.dps = totals.dps + (offLow + offHigh) / 2 / offSpeed
        end
    end
    totals.catForm = read(GetShapeshiftFormID) == 1
    totals.dodge, totals.parry, totals.block = number(read(GetDodgeChance)), number(read(GetParryChance)), number(read(GetBlockChance))
    local defenseBase, defenseBonus = read(UnitDefense, 'player')
    if number(defenseBase) then totals.defense = defenseBase + (number(defenseBonus) or 0) end
    local rangedSpeed, rangedLow, rangedHigh = read(UnitRangedDamage, 'player')
    if number(rangedSpeed) and rangedSpeed > 0 and number(rangedLow) and number(rangedHigh) then
        totals.rangedDps = (rangedLow + rangedHigh) / 2 / rangedSpeed
    end
    return totals
end

function Client.Equipped()
    local equipped, loading = {}, {}
    for slot in pairs(Gear.slots) do
        local itemID = public(GetInventoryItemID('player', slot), 'number')
        local link = public(GetInventoryItemLink('player', slot), 'string')
        if link then equipped[slot] = Client.Item(link) or false
        elseif itemID then equipped[slot] = false
        else equipped[slot] = Gear.Empty() end
        if equipped[slot] == false and itemID then loading[#loading + 1] = itemID end
    end
    return equipped, loading
end
