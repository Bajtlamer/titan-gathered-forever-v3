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
    return { listings = {}, byVariant = {}, equipment = {}, missingLinks = 0 }
end

-- Classification by ID is cheap and independent of the auction item's suffix. Only equipment needs a full link.
function Gear.Capture(snapshot, index, itemID, buyout, api)
    api = api or Gear.Client
    local equipment = snapshot.equipment[itemID]
    if equipment == nil then
        local equip = api.EquipLocation(itemID)
        if equip then
            equipment = slotsByEquip[equip] ~= nil
            snapshot.equipment[itemID] = equipment
        end
    end
    if equipment == false then return end
    local link = api.AuctionLink(index)
    local variant = Gear.Variant(link)
    if not variant then
        snapshot.missingLinks = snapshot.missingLinks + 1
        return
    end
    Gear.AddListing(snapshot, itemID, link, buyout)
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

function Gear.Publish(snapshot, at)
    snapshot.at = at
    snapshot.byVariant, snapshot.equipment = nil, nil
    Gear.snapshot = snapshot
    if Gear.Changed then Gear.Changed() end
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

local function compare(stat, candidate, current, extra, delta)
    local incoming, outgoing = candidate.stats[stat], current.stats[stat]
    local displaced = extra and extra.stats[stat] or 0
    if incoming == nil or outgoing == nil or (extra and extra.stats[stat] == nil) then return end
    local previous = outgoing + displaced
    delta[stat] = incoming - previous
    return delta[stat], previous, incoming
end

function Gear.Evaluate(candidate, equipped, character, stat, selectedSlot, price, auctionRequired, armorChoice)
    local slots = slotsByEquip[candidate.equip]
    local required = math.max(candidate.required, auctionRequired or 0)
    if not slots or not candidate.usable or required > character.level then return end
    local best, unknown
    for _, slot in ipairs(slots) do
        local current = equipped[slot]
        local offHand = equipped[17]
        local twoHand = candidate.equip == 'INVTYPE_2HWEAPON'
        local mainHand = equipped[16]
        local allowed = slot ~= 17 or (mainHand ~= false and (not mainHand or mainHand.equip ~= 'INVTYPE_2HWEAPON')
            and (candidate.equip ~= 'INVTYPE_WEAPON' and candidate.equip ~= 'INVTYPE_WEAPONOFFHAND' or character.dualWield))
        if (not selectedSlot or selectedSlot == slot) and allowed and current ~= nil then
            local armor = Gear.ArmorType(slot, armorChoice, current)
            if current == false or (twoHand and offHand == false) then
                unknown = true
            elseif (not armor or candidate.armor == armor)
                and not conflicts(candidate, equipped, slot, twoHand and 17 or nil) then
                local extra = twoHand and offHand or nil
                local delta, gain, before, after = {}, nil, nil, nil
                if stat then
                    gain, before, after = compare(stat, candidate, current, extra, delta)
                    if gain == nil then unknown = true
                    elseif after <= 0 then gain = nil end
                else
                    local total, valid = 0, true
                    for _, tracked in ipairs(Gear.stats) do
                        local difference = compare(tracked.value, candidate, current, extra, delta)
                        if difference == nil then unknown = true; valid = false; break end
                        if difference < 0 then valid = false; break end
                        total = total + difference
                    end
                    if valid then gain = total end
                end
                if gain and gain > 0 and (not best or gain > best.gain) then
                    best = { slot = slot, item = candidate, current = current, extra = extra,
                        price = price, required = required, gain = gain, before = before, after = after, delta = delta }
                end
            end
        end
    end
    return best, unknown
end

local Client = {}
Gear.Client = Client

function Client.EquipLocation(itemID)
    local ok, _, _, _, equip, _, classID, subclassID = call(C_Item and C_Item.GetItemInfoInstant, itemID)
    if not ok then return end
    if public(classID, 'number') and public(subclassID, 'number') then
        return public(equip, 'string'), armorKind(classID, subclassID)
    end
    return public(equip, 'string')
end

function Client.AuctionLink(index)
    local ok, link = call(C_AuctionHouse and C_AuctionHouse.GetReplicateItemLink, index)
    if ok then return public(link, 'string') end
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
    local ok, name, fullLink, _, level, required, _, _, _, equip, _, _, classID, subclassID =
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
    local item = { itemID = itemID, link = link, name = displayName, level = level, required = required, equip = equip, stats = {} }
    if public(classID, 'number') and public(subclassID, 'number') then
        item.armor = armorKind(classID, subclassID)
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
    local uniqueOK, unique = call(C_Item.GetItemUniquenessByID, itemID)
    local categoryOK, category, limit = call(C_Item.GetItemUniqueness, link)
    item.unique = uniqueOK and public(unique, 'boolean') or false
    if categoryOK and public(category, 'number') and category > 0 and public(limit, 'number') and limit > 0 then
        item.category, item.limit = category, limit
    end
    return item
end

function Client.Usable(link)
    local ok, usable = call(C_Item and C_Item.IsUsableItem, link)
    if ok then return public(usable, 'boolean') end
end

function Client.Character(equipped)
    local ok, dual = call(CanDualWield)
    local off = equipped[17]
    local usingOffHandWeapon = off and (off.equip == 'INVTYPE_WEAPON' or off.equip == 'INVTYPE_WEAPONOFFHAND')
    return { level = public(UnitLevel('player'), 'number') or 0,
        dualWield = (ok and public(dual, 'boolean') == true) or usingOffHandWeapon == true }
end

function Client.Equipped()
    local equipped, loading = {}, {}
    for slot in pairs(Gear.slots) do
        local itemID = public(GetInventoryItemID('player', slot), 'number')
        local link = public(GetInventoryItemLink('player', slot), 'string')
        if link then equipped[slot] = Client.Item(link) or false
        elseif itemID then equipped[slot] = false end
        if equipped[slot] == false and itemID then loading[#loading + 1] = itemID end
    end
    return equipped, loading
end
