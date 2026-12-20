local _, ns = ...
-- The buff counter: every buff the character casts on a player who is not in its group, in the open world (cities
-- included). Buffs inside a group are expected and not counted; nor are casts inside dungeons, raids, battlegrounds and
-- arenas, on the character itself, on creatures or pets. A cast counts when it succeeds: UNIT_SPELLCAST_SENT names the
-- target and the cast GUID, UNIT_SPELLCAST_SUCCEEDED confirms it; FAILED and INTERRUPTED are attempts, kept apart.
--   buffs[realm][character] = { spells = { [spellID] = { casts, failed, lastAt, players = { [key] = { n, lastAt } },
--                                                         maps = { [mapID] = n } } },
--                               days = { ['YYYY-MM-DD'] = casts } }   -- the newest MAX_DAYS days
-- A player key is the name, with "-Realm" for a player of another realm. A target that cannot be confirmed as a player
-- (the target and mouseover units do not carry its name) is not counted: unknown stays unknown.
local Buffs = { pending = {}, skipped = {} }
ns.Buffs = Buffs

Buffs.WINDOW, Buffs.MAX_DAYS = 10, 60

-- Every rank of the buffs counted. Only 1244 is confirmed on the live client (probe of 2026-12-20); the others are
-- Classic IDs, so a rank missing here still counts when its name is the name of a listed spell.
Buffs.SPELLS = {}
for _, id in ipairs({
    1243, 1244, 1245, 2791, 10937, 10938,                 -- Power Word: Fortitude
    14752, 14818, 14819, 27841,                           -- Divine Spirit
    976, 10957, 10958,                                    -- Shadow Protection
    6346,                                                 -- Fear Ward
    1459, 1460, 1461, 10156, 10157,                       -- Arcane Intellect
    1008, 8455, 10169, 10170,                             -- Amplify Magic
    604, 8450, 8451, 10173, 10174,                        -- Dampen Magic
    1126, 5232, 6756, 5234, 8907, 9884, 9885,             -- Mark of the Wild
    467, 782, 1075, 8914, 9756, 9910,                     -- Thorns
    19740, 19834, 19835, 19836, 19837, 19838, 25291,      -- Blessing of Might
    19742, 19850, 19852, 19853, 19854, 25290,             -- Blessing of Wisdom
    20217,                                                -- Blessing of Kings
    1038,                                                 -- Blessing of Salvation
    19977, 19978, 19979,                                  -- Blessing of Light
    20911, 20912, 20913, 20914,                           -- Blessing of Sanctuary
    5697,                                                 -- Unending Breath
}) do Buffs.SPELLS[id] = true end

local function public(value, kind) return ns.IsPublic(value) and type(value) == kind end
local function call(fn, ...)
    if type(fn) ~= 'function' then return end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
end
local function now() return time and time() or 0 end
-- With Debug mode on, why a listed buff was or was not counted (the debug log writes nothing otherwise).
local function trace(spellID, target, text)
    if ns.DebugLog and ns.DebugLog.Add then pcall(ns.DebugLog.Add, 'buffs', tostring(spellID) .. ' ' .. tostring(target) .. ': ' .. text) end
end

local function spellName(spellID)
    if C_Spell and C_Spell.GetSpellInfo then
        local info = call(C_Spell.GetSpellInfo, spellID)
        if type(info) == 'table' and public(info.name, 'string') then return info.name end
    end
    local name = call(GetSpellInfo, spellID)
    if public(name, 'string') then return name end
end
Buffs.SpellName = spellName

local names
function Buffs.IsBuff(spellID)
    if Buffs.SPELLS[spellID] then return true end
    if not names then
        names = {}
        for id in pairs(Buffs.SPELLS) do local name = spellName(id); if name then names[name] = true end end
    end
    local name = spellName(spellID)
    return name ~= nil and names[name] == true
end

local function ownRealm()
    local realm = call(GetRealmName)
    if public(realm, 'string') then return realm end
end

function Buffs.PlayerKey(name, realm)
    if not public(name, 'string') or name == '' then return end
    if name:find('-', 1, true) then return name end
    if not public(realm, 'string') or realm == '' or realm == ownRealm() then return name end
    return name .. '-' .. realm
end

-- The unit that carries the target's name: the target or the mouseover (a cast on a unit frame or by mouseover).
local function unitOf(target)
    for _, unit in ipairs({ 'target', 'mouseover' }) do
        local name, realm = call(UnitName, unit)
        if public(name, 'string') and (name == target or Buffs.PlayerKey(name, realm) == target) then return unit, name, realm end
    end
end

-- Only a known open world: a client that cannot say where the character is counts nothing.
local function openWorld()
    local inside, kind = call(IsInInstance)
    if not ns.IsPublic(inside) or not ns.IsPublic(kind) then return false end
    return inside == false and (kind == nil or kind == 'none')
end

local function store()
    local realm, character = ownRealm(), ns.characterID
    if not realm or not public(character, 'string') or not ns.db then return end
    if type(ns.db.buffs) ~= 'table' then ns.db.buffs = {} end
    local realms = ns.db.buffs
    if type(realms[realm]) ~= 'table' then realms[realm] = {} end
    local own = realms[realm][character]
    if type(own) ~= 'table' then own = {}; realms[realm][character] = own end
    if type(own.spells) ~= 'table' then own.spells = {} end
    if type(own.days) ~= 'table' then own.days = {} end
    return own
end

local function entryOf(own, spellID)
    local entry = own.spells[spellID]
    if type(entry) ~= 'table' then entry = {}; own.spells[spellID] = entry end
    if type(entry.players) ~= 'table' then entry.players = {} end
    if type(entry.maps) ~= 'table' then entry.maps = {} end
    return entry
end

local function trimDays(days)
    local list = {}
    for day in pairs(days) do list[#list + 1] = day end
    if #list <= Buffs.MAX_DAYS then return end
    table.sort(list)
    for index = 1, #list - Buffs.MAX_DAYS do days[list[index]] = nil end
end

function Buffs.Sent(unit, target, castGUID, spellID)
    if unit ~= 'player' or not public(castGUID, 'string') or not public(spellID, 'number') then return end
    local at = now()
    for guid, cast in pairs(Buffs.pending) do if at - cast.at > Buffs.WINDOW then Buffs.pending[guid] = nil end end
    if not Buffs.IsBuff(spellID) then return end
    Buffs.skipped[castGUID] = at
    for guid, seen in pairs(Buffs.skipped) do if at - seen > Buffs.WINDOW then Buffs.skipped[guid] = nil end end
    if not public(target, 'string') or target == '' then trace(spellID, target, 'no target name'); return end
    if not openWorld() then
        local inside, kind = call(IsInInstance)
        trace(spellID, target, 'not the open world (' .. tostring(inside) .. ', ' .. tostring(kind) .. ')'); return
    end
    local found, name, realm = unitOf(target)
    if not found then
        trace(spellID, target, 'neither your target nor mouseover (target ' .. tostring(call(UnitName, 'target')) .. ')'); return
    end
    if not call(UnitIsPlayer, found) then trace(spellID, target, 'not a player'); return end
    -- A player the character cannot assist (an enemy, a duel opponent): the buff went elsewhere, by self-cast.
    if not call(UnitCanAssist, 'player', found) then trace(spellID, target, 'cannot assist'); return end
    local own = call(UnitName, 'player')
    if public(own, 'string') and name == own and Buffs.PlayerKey(name, realm) == name then trace(spellID, target, 'yourself'); return end
    if call(UnitInParty, found) or call(UnitInRaid, found) then trace(spellID, target, 'in your group'); return end
    local key = Buffs.PlayerKey(name, realm)
    if not key then trace(spellID, target, 'no player key'); return end
    local mapID = C_Map and call(C_Map.GetBestMapForUnit, 'player')
    Buffs.pending[castGUID] = { spellID = spellID, key = key, at = at, mapID = public(mapID, 'number') and mapID or nil }
end

function Buffs.Cast(event, unit, castGUID, spellID)
    if unit ~= 'player' then return end
    local cast = Buffs.pending[castGUID]
    if not cast then
        if event == 'UNIT_SPELLCAST_SUCCEEDED' and Buffs.IsBuff(spellID) and not Buffs.skipped[castGUID] then
            trace(spellID, '?', 'succeeded without a sent event')
        end
        Buffs.skipped[castGUID] = nil
        return
    end
    if event == 'UNIT_SPELLCAST_SUCCEEDED' then
        Buffs.pending[castGUID] = nil
        local own = store()
        if not own then trace(cast.spellID, cast.key, 'no place to store it'); return end
        trace(cast.spellID, cast.key, 'counted')
        local at, entry = now(), entryOf(own, cast.spellID)
        entry.casts = (entry.casts or 0) + 1
        entry.lastAt = at
        local player = entry.players[cast.key]
        if type(player) ~= 'table' then player = { n = 0 }; entry.players[cast.key] = player end
        player.n, player.lastAt = (player.n or 0) + 1, at
        if cast.mapID then entry.maps[cast.mapID] = (entry.maps[cast.mapID] or 0) + 1 end
        local day = date('%Y-%m-%d', at)
        own.days[day] = (own.days[day] or 0) + 1
        trimDays(own.days)
    elseif event == 'UNIT_SPELLCAST_FAILED' or event == 'UNIT_SPELLCAST_INTERRUPTED' then
        Buffs.pending[castGUID] = nil
        local own = store()
        if not own then return end
        local entry = entryOf(own, cast.spellID)
        entry.failed = (entry.failed or 0) + 1
    end
end

-- One row per character and buff: casts, distinct players, failed casts, the zone with the most casts, the last cast.
function Buffs.Rows(realm, character)
    local rows = {}
    local realms = ns.db and type(ns.db.buffs) == 'table' and ns.db.buffs
    local characters = realms and type(realms[realm]) == 'table' and realms[realm] or {}
    for id, own in pairs(characters) do
        if (not character or id == character) and type(own) == 'table' and type(own.spells) == 'table' then
            for spellID, entry in pairs(own.spells) do
                if type(entry) == 'table' then
                    local players, topMap, top = 0, nil, 0
                    for _ in pairs(type(entry.players) == 'table' and entry.players or {}) do players = players + 1 end
                    for mapID, n in pairs(type(entry.maps) == 'table' and entry.maps or {}) do
                        if n > top or (n == top and topMap and mapID < topMap) then topMap, top = mapID, n end
                    end
                    rows[#rows + 1] = { character = id, spellID = spellID, name = spellName(spellID), casts = entry.casts or 0,
                        players = players, failed = entry.failed or 0, topMap = topMap, lastAt = entry.lastAt, entry = entry }
                end
            end
        end
    end
    return rows
end
