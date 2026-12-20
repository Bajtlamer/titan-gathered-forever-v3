-- Part of the Groups module (TitanGatheredForever_Groups): it runs on the shared core namespace, so switching the module
-- off in the AddOns list switches the group features off and keeps the saved data.
local ns = TitanGatheredForever or select(2, ...)
-- The people list: every player the character grouped with (open world, dungeons and raids; never battlegrounds), per
-- realm of the character and shared by all the owner's characters on it. Groups.lua feeds it; the owner adds stars and
-- a memo. Familiarity comes from the groups and the time together, apart from the stars.
--   groups.people[realm]['Name-Realm'] = { name, realm, class, level, guid, firstAt, lastAt, groups, seconds, runs,
--                                          bosses, wipes, deaths, stars (1 to 5, nil unrated), memo, ratedAt, lastGroup }
local People = { MEMO = 300 }
ns.People = People

local TIERS = { { 'Trusted', 10, 36000 }, { 'Regular', 4, 7200 }, { 'Met', 2, nil } }
local TOGETHER = { runs = true, bosses = true, wipes = true, deaths = true }

local function public(value) return ns.IsPublic == nil or ns.IsPublic(value) end
local function integer(value)
    return public(value) and type(value) == 'number' and value >= 0 and value < math.huge and value == math.floor(value)
end
local function now() return time and time() or 0 end

local function realmName()
    local ok, realm = pcall(GetRealmName)
    if ok and public(realm) and type(realm) == 'string' and realm ~= '' then return realm end
end

local function list(realm)
    if not ns.db or not realm then return end
    if type(ns.db.groups) ~= 'table' then ns.db.groups = {} end
    local db = ns.db.groups
    if type(db.people) ~= 'table' then db.people = {} end
    if type(db.people[realm]) ~= 'table' then db.people[realm] = {} end
    return db.people[realm]
end

-- The person of a key, made when create is set. The name ends at the first '-': realm names may hold one, names not.
local function personOf(key, create)
    if type(key) ~= 'string' then return end
    local people = list(realmName())
    if not people then return end
    local person = people[key]
    if type(person) ~= 'table' then
        if not create then return end
        local name, realm = key:match('^([^%-]+)%-(.+)$')
        person = { name = name or key, realm = realm }
        people[key] = person
    end
    return person
end

local function add(person, field, amount)
    if integer(amount) and amount > 0 then person[field] = (integer(person[field]) and person[field] or 0) + amount end
end

function People.Seen(key, info, at)
    local person = personOf(key, true)
    if not person then return end
    at = integer(at) and at or now()
    if type(info) == 'table' then
        person.class = info.class or person.class
        person.level = info.level or person.level
        person.guid = info.guid or person.guid
    end
    if not integer(person.firstAt) then person.firstAt = at end
    person.lastAt = at
    return person
end

-- One group counts once, however many stints the player had in it.
function People.Joined(key, groupID)
    local person = personOf(key, true)
    if not person or person.lastGroup == groupID then return end
    person.lastGroup = groupID
    add(person, 'groups', 1)
end

function People.AddTime(key, seconds)
    local person = personOf(key, true)
    if person then add(person, 'seconds', seconds) end
end

function People.Together(key, field)
    local person = TOGETHER[field] and personOf(key, true)
    if person then add(person, field, 1) end
end

-- The owner's rating: a whole number 1 to 5, or nil to clear. Only for people already listed.
function People.SetStars(key, stars)
    local person = personOf(key, false)
    if not person then return false end
    if stars == nil then person.stars, person.ratedAt = nil, nil; return true end
    if not integer(stars) or stars < 1 or stars > 5 then return false end
    person.stars, person.ratedAt = stars, now()
    return true
end

-- The owner's memo: trimmed, at most MEMO characters; empty clears it.
function People.SetMemo(key, text)
    local person = personOf(key, false)
    if not person then return false end
    text = type(text) == 'string' and text:match('^%s*(.-)%s*$') or ''
    if text == '' then person.memo = nil else person.memo = text:sub(1, People.MEMO) end
    return true
end

function People.Familiarity(person)
    local groups, seconds = integer(person.groups) and person.groups or 0, integer(person.seconds) and person.seconds or 0
    for _, tier in ipairs(TIERS) do
        if groups >= tier[2] or (tier[3] and seconds >= tier[3]) then return tier[1] end
    end
    return 'New'
end

-- Buffs given to a player by any of the owner's characters on the realm (Buffs.lua): by the key, or by the bare name
-- for a player of the same realm, as the buff counter stores it.
local function buffsGiven(realm)
    local totals = {}
    local characters = ns.db and type(ns.db.buffs) == 'table' and type(ns.db.buffs[realm]) == 'table' and ns.db.buffs[realm] or {}
    for _, own in pairs(characters) do
        for _, entry in pairs(type(own) == 'table' and type(own.spells) == 'table' and own.spells or {}) do
            for key, player in pairs(type(entry) == 'table' and type(entry.players) == 'table' and entry.players or {}) do
                if type(player) == 'table' and integer(player.n) then
                    local full = key:find('-', 1, true) and key or (key .. '-' .. realm)
                    totals[full] = (totals[full] or 0) + player.n
                end
            end
        end
    end
    return totals
end

function People.Rows(realm)
    local rows, people = {}, ns.db and type(ns.db.groups) == 'table' and type(ns.db.groups.people) == 'table'
        and ns.db.groups.people[realm]
    local buffs = buffsGiven(realm)
    for key, person in pairs(type(people) == 'table' and people or {}) do
        if type(person) == 'table' then
            rows[#rows + 1] = { key = key, person = person, familiarity = People.Familiarity(person), buffs = buffs[key] or 0 }
        end
    end
    return rows
end
