local _, ns = ...
-- Chests and other objects opened: every loot window of a game object that is not a gathering node or fishing, and
-- every lock picked (a chest, a door or a lockbox in the bags), with where it was, what it held, the spell that opened
-- it, the Lockpicking skill before and the skill gained.
--   chests[realm][character] = { entry, ... } newest last, at most MAX:
--     entry = { at, objectID, itemID, name, mapID, x, y, place, level, spellID, spell, lockpick, skill, maxSkill, gained,
--               requires, items = { [itemID] = quantity }, copper, failed, error }
--   objectID comes from the loot source; name from the cast target or the tooltip of the object. Inside instances only
--   the zone is kept (no map spots there). skill is the rank when the cast began and gained the rank after it, when it
--   rose. requires is the lock's skill as the object's tooltip showed it, when it did; Chests.Requires falls back on
--   the Classic lock seed (Data/LockSeed.lua). itemID is the lockbox picked in the bags, found by its name.
local Chests = { seen = {} }
ns.Chests = Chests

Chests.MAX, Chests.WINDOW, Chests.SPELL_WINDOW = 1000, 10, 3
Chests.LOCKPICK_SPELL, Chests.LOCKPICK_SKILL = 1804, 633
-- Gathering spells open nodes, not chests: their loot belongs to the gathering records.
Chests.GATHERING = { [2575] = true, [2576] = true, [3564] = true, [10248] = true, [2366] = true, [2368] = true,
    [3570] = true, [11993] = true, [8613] = true, [8617] = true, [8618] = true, [10768] = true }

local function public(value, kind) return ns.IsPublic(value) and type(value) == kind end
local function integer(value) return type(value) == 'number' and value >= 0 and value < math.huge and value == math.floor(value) end
local function call(fn, ...)
    if type(fn) ~= 'function' then return end
    local ok, a, b, c, d, e = pcall(fn, ...)
    if ok then return a, b, c, d, e end
end
local function now() return GetTime and GetTime() or 0 end

local function store()
    local realm, character = GetRealmName and GetRealmName(), ns.characterID
    if not public(realm, 'string') or not public(character, 'string') or not ns.db then return end
    if type(ns.db.chests) ~= 'table' then ns.db.chests = {} end
    local realms = ns.db.chests
    if type(realms[realm]) ~= 'table' then realms[realm] = {} end
    if type(realms[realm][character]) ~= 'table' then realms[realm][character] = {} end
    return realms[realm][character]
end

function Chests.ObjectID(guid)
    if type(guid) ~= 'string' then return end
    local id = guid:match('^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)%-')
    return id and tonumber(id)
end

local function spellName(spellID)
    if C_Spell and C_Spell.GetSpellInfo then
        local info = call(C_Spell.GetSpellInfo, spellID)
        if type(info) == 'table' and public(info.name, 'string') then return info.name end
    end
    local name = call(GetSpellInfo, spellID)
    if public(name, 'string') then return name end
end

function Chests.IsLockpick(spellID, name)
    if spellID == Chests.LOCKPICK_SPELL then return true end
    local own = spellName(Chests.LOCKPICK_SPELL) or 'Pick Lock'
    return type(name) == 'string' and name == own
end

-- The Lockpicking rank and maximum, or nil when the character has no such skill or the client does not say.
function Chests.Skill()
    if C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID then
        local info = call(C_SkillInfo.GetSkillLineInfoByID, Chests.LOCKPICK_SKILL)
        if type(info) == 'table' and public(info.rank, 'number') and info.rank > 0 then
            return info.rank, public(info.maxRank, 'number') and info.maxRank or nil
        end
    end
    if type(GetNumSkillLines) == 'function' and type(GetSkillLineInfo) == 'function' then
        local count = call(GetNumSkillLines)
        for index = 1, public(count, 'number') and count or 0 do
            local name, header, _, rank, _, _, maxRank = call(GetSkillLineInfo, index)
            if public(name, 'string') and not header and string.lower(name) == 'lockpicking' and public(rank, 'number') then
                return rank, public(maxRank, 'number') and maxRank or nil
            end
        end
    end
end

-- The object under the mouse, as the game tooltip shows it: its name and the Lockpicking it requires, when shown.
function Chests.Tooltip()
    local tip = GameTooltip
    if not tip or not call(tip.IsShown, tip) then return end
    local unit = call(UnitExists, 'mouseover')
    if unit == true then return end
    local name, requires
    for index = 1, math.min(call(tip.NumLines, tip) or 0, 10) do
        local region = _G['GameTooltipTextLeft' .. index]
        local text = region and call(region.GetText, region)
        if public(text, 'string') then
            if index == 1 then name = text end
            local skill = text:match('[Ll]ockpicking%D*(%d+)')
            if skill then requires = tonumber(skill) end
        end
    end
    return name, requires
end

local function spot()
    local mapID, x, y
    if ns.ListWindow and ns.ListWindow.PlayerSpot then mapID, x, y = ns.ListWindow.PlayerSpot() end
    if not mapID and C_Map then
        local id = call(C_Map.GetBestMapForUnit, 'player')
        if public(id, 'number') then mapID = id end
    end
    local inside, kind = call(IsInInstance)
    local place
    if ns.IsPublic(inside) and ns.IsPublic(kind) then place = inside and (type(kind) == 'string' and kind or 'instance') or 'world' end
    return mapID, x, y, place
end

local function level()
    local value = call(UnitLevel, 'player')
    if public(value, 'number') and value > 0 then return value end
end

local function add(entry)
    local list = store()
    if not list then return end
    list[#list + 1] = entry
    while #list > Chests.MAX do table.remove(list, 1) end
    Chests.Changed()
    return entry
end

function Chests.Changed()
    if ns.JournalView then ns.JournalView.Refresh() end
    if ns.JournalPins then ns.JournalPins.Redraw() end
end

-- UNIT_SPELLCAST_SENT: the start of a cast with its target's name. The skill is read here, before it can rise.
function Chests.Sent(unit, target, castGUID, spellID)
    if unit ~= 'player' or not public(spellID, 'number') then return end
    local name = spellName(spellID)
    local tipName, requires = Chests.Tooltip()
    Chests.cast = { guid = castGUID, spellID = spellID, spell = name, at = now(),
        target = public(target, 'string') and target ~= '' and target or tipName, requires = requires,
        lockpick = Chests.IsLockpick(spellID, name), skill = nil, maxSkill = nil }
    if Chests.cast.lockpick then
        Chests.cast.skill, Chests.cast.maxSkill = Chests.Skill()
        Chests.cast.itemID = Chests.BagItem(Chests.cast.target)
    end
end

-- The item in the bags with this name whose lock can be picked (a lockbox), or nil.
function Chests.BagItem(name)
    local seed = ns.LockSeed and ns.LockSeed.items
    local api = C_Container
    if type(name) ~= 'string' or not seed or not api or not api.GetContainerNumSlots or not api.GetContainerItemID then return end
    for bag = 0, 4 do
        for slot = 1, call(api.GetContainerNumSlots, bag) or 0 do
            local itemID = call(api.GetContainerItemID, bag, slot)
            if public(itemID, 'number') and seed[itemID] then
                local itemName = C_Item and C_Item.GetItemNameByID and call(C_Item.GetItemNameByID, itemID) or call(GetItemInfo, itemID)
                if itemName == name then return itemID end
            end
        end
    end
end

-- The Lockpicking an opening needed: what the object's tooltip showed, else the Classic lock seed of the object or
-- lockbox. The second value tells which: 'seen' or 'classic'.
function Chests.Requires(entry)
    if type(entry) ~= 'table' then return end
    if entry.requires then return entry.requires, 'seen' end
    local seed = ns.LockSeed
    if not seed then return end
    local skill = (entry.objectID and seed.objects[entry.objectID]) or (entry.itemID and seed.items[entry.itemID])
    if skill then return skill, 'classic' end
end

local function entryFor(cast)
    local mapID, x, y, place = spot()
    return { at = time(), name = cast and cast.target, mapID = mapID, x = x, y = y, place = place, level = level(),
        spellID = cast and cast.spellID, spell = cast and cast.spell, lockpick = cast and cast.lockpick or nil,
        skill = cast and cast.skill, maxSkill = cast and cast.maxSkill, gained = cast and cast.gained,
        requires = cast and cast.requires, itemID = cast and cast.itemID }
end

-- UNIT_SPELLCAST_SUCCEEDED, _FAILED and _INTERRUPTED of the player. A lock picked is recorded at once (a lockbox in the
-- bags gives no loot window); the loot of the chest it opened is added when the window comes.
function Chests.Cast(event, unit, castGUID, spellID)
    local cast = Chests.cast
    if unit ~= 'player' or not cast or cast.guid ~= castGUID then return end
    if event == 'UNIT_SPELLCAST_SUCCEEDED' then
        cast.done = now()
        if cast.lockpick and not cast.entry then cast.entry = add(entryFor(cast)) end
    elseif event == 'UNIT_SPELLCAST_FAILED' and cast.lockpick and not cast.entry then
        local entry = entryFor(cast)
        entry.failed = true
        if Chests.error and now() - Chests.error.at <= 1 then entry.error = Chests.error.message end
        cast.entry = add(entry)
        Chests.cast = nil
    elseif event == 'UNIT_SPELLCAST_INTERRUPTED' and not cast.done then
        Chests.cast = nil
    end
end

-- UI_ERROR_MESSAGE: why a lock could not be picked ("Skill not high enough"), kept for the failed attempt.
function Chests.Error(message)
    if public(message, 'string') then Chests.error = { at = now(), message = message } end
end

-- SKILL_LINES_CHANGED: the Lockpicking gain of the last pick.
function Chests.SkillChanged()
    local cast = Chests.cast
    if not cast or not cast.lockpick or not cast.skill or now() - cast.at > Chests.WINDOW then return end
    local rank = Chests.Skill()
    if rank and rank > cast.skill and (not cast.gained or rank > cast.gained) then
        cast.gained = rank
        if cast.entry then cast.entry.gained = rank; Chests.Changed() end
    end
end

local function moneySlot(slot)
    local moneyType = Enum and Enum.LootSlotType and Enum.LootSlotType.Money or LOOT_SLOT_MONEY
    if not moneyType or type(GetLootSlotType) ~= 'function' then return nil end
    local kind = call(GetLootSlotType, slot)
    if not ns.IsPublic(kind) then return nil end
    return kind == moneyType
end

-- The loot window of a game object (LOOT_READY and LOOT_OPENED; slots from the gathering reader). One entry per
-- object: a second read of the same window, or the window opened again, only fills in what the first read lacked.
function Chests.Loot(slots)
    if type(slots) ~= 'table' then return end
    local cast = Chests.cast
    if cast and Chests.GATHERING[cast.spellID] and now() - cast.at <= Chests.WINDOW then return end
    local objects, order = {}, {}
    for _, slot in ipairs(slots) do
        local sources = slot.sources or {}
        for _, guid in ipairs(sources) do
            local objectID = Chests.ObjectID(guid)
            if objectID then
                local object = objects[guid]
                if not object then
                    object = { objectID = objectID, items = {}, copper = 0, count = 0 }
                    objects[guid] = object; order[#order + 1] = guid
                end
                local quantity = slot.sourceQuantities and slot.sourceQuantities[guid]
                if not quantity and #sources == 1 then quantity = slot.quantity end
                local isMoney = moneySlot(slot.slot)
                if isMoney then
                    if integer(quantity) then object.copper = object.copper + quantity end
                    object.count = object.count + 1
                elseif slot.itemID and not slot.unreadableItem then
                    object.items[slot.itemID] = (object.items[slot.itemID] or 0) + (integer(quantity) and quantity > 0 and quantity or 1)
                    object.count = object.count + 1
                end
            end
        end
    end
    if #order == 0 then return end
    local recent = cast and (cast.entry or (cast.done and now() - cast.done <= Chests.SPELL_WINDOW))
        and now() - cast.at <= Chests.WINDOW and cast or nil
    local tipName = Chests.Tooltip()
    local changed = false
    for _, guid in ipairs(order) do
        local object, entry = objects[guid], Chests.seen[guid]
        if entry then
            if object.count > (entry.slots or 0) then
                entry.items, entry.copper, entry.slots = object.items, object.copper > 0 and object.copper or nil, object.count
                changed = true
            end
        else
            if recent and recent.entry and not recent.entry.objectID then
                entry = recent.entry
            else
                entry = entryFor(recent)
                entry.name = entry.name or tipName
                add(entry)
            end
            entry.objectID, entry.items, entry.slots = object.objectID, object.items, object.count
            entry.copper = object.copper > 0 and object.copper or nil
            entry.name = entry.name or tipName
            Chests.seenCount = (Chests.seenCount or 0) + 1
            if Chests.seenCount > 500 then Chests.seen, Chests.seenCount = {}, 1 end
            Chests.seen[guid] = entry
            changed = true
        end
    end
    if changed then Chests.Changed() end
end

-- Rows ---------------------------------------------------------------------------------------------------------------

function Chests.Rows(realm, character)
    local rows = {}
    local realms = ns.db and ns.db.chests
    local own = type(realms) == 'table' and realms[realm]
    if type(own) ~= 'table' then return rows end
    for id, list in pairs(own) do
        if (not character or id == character) and type(list) == 'table' then
            for index, entry in ipairs(list) do
                if type(entry) == 'table' and integer(entry.at) then
                    local items, kinds = 0, 0
                    for _, quantity in pairs(type(entry.items) == 'table' and entry.items or {}) do
                        items, kinds = items + quantity, kinds + 1
                    end
                    rows[#rows + 1] = { character = id, index = index, entry = entry, at = entry.at, items = items,
                        kinds = kinds, copper = entry.copper or 0 }
                end
            end
        end
    end
    return rows
end

-- Map spots of the opened objects of the realm, merged per object within a small radius (all characters).
function Chests.Spots(realm, mapID)
    local realms = ns.db and ns.db.chests
    local own = type(realms) == 'table' and realms[realm]
    local spots = {}
    if type(own) ~= 'table' then return spots end
    for _, list in pairs(own) do
        for _, entry in ipairs(type(list) == 'table' and list or {}) do
            if type(entry) == 'table' and entry.mapID == mapID and type(entry.x) == 'number' and type(entry.y) == 'number'
                and not entry.failed and entry.objectID then
                local found
                for _, spot in ipairs(spots) do
                    if spot.objectID == entry.objectID and (spot.x - entry.x) ^ 2 + (spot.y - entry.y) ^ 2 <= 0.004 ^ 2 then
                        found = spot; break
                    end
                end
                if found then
                    found.count = found.count + 1
                    if (entry.at or 0) > (found.lastSeen or 0) then found.lastSeen, found.entry = entry.at, entry end
                else
                    spots[#spots + 1] = { objectID = entry.objectID, mapID = mapID, x = entry.x, y = entry.y, count = 1,
                        lastSeen = entry.at, entry = entry, name = entry.name }
                end
                local requires = Chests.Requires(entry)
                if requires then
                    local spot = found or spots[#spots]
                    spot.requires = math.max(spot.requires or 0, requires)
                end
            end
        end
    end
    return spots
end
