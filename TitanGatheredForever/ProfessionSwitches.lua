local _, ns = ...
-- The profession switches of each character: the profession module (material list, reports), the gathering spots,
-- the trainer and vendor pins and the sparkle. A switch holds only a hand choice (true or false); without one it
-- follows the professions the character has learned, so a character sees its own professions and a profession
-- learned later turns on by itself. They hide display only; recording never asks them.
local Switches = {}
ns.ProfessionSwitches = Switches
Switches.ASPECTS = { 'module', 'spots', 'pins', 'sparkle' }
local ASPECT = { module = true, spots = true, pins = true, sparkle = true }
local SPOT_KEYS = { Mining = 'mapMining', Herbs = 'mapHerbs', Skinning = 'mapSkinning', Fishing = 'mapFishing' }
Switches.KINDS = { 'Alchemy', 'Blacksmithing', 'Cooking', 'Enchanting', 'Engineering', 'FirstAid', 'Fishing', 'Herbs',
    'Leatherworking', 'Mining', 'Skinning', 'Tailoring' }

local saved

-- The account-wide switch of 0.6.144 and earlier: false when the player had switched it off.
local function oldOff(settings, aspect, kind)
    if type(settings) ~= 'table' then return false end
    local function off(t, key) return type(t) == 'table' and t[key] == false end
    if aspect == 'module' then return off(settings.categories, kind) end
    if aspect == 'spots' then
        if SPOT_KEYS[kind] then return settings[SPOT_KEYS[kind]] == false end
        return off(settings.mapProfessions, kind)
    end
    if aspect == 'pins' then return off(settings.mapNpcProfessions, kind) end
    return settings['sparkle' .. kind] == false
end

local function record(create)
    if type(saved) ~= 'table' or not ns.characterID then return nil end
    local all = saved.characterSettings
    if type(all) ~= 'table' then
        if not create then return nil end
        all = {}; saved.characterSettings = all
    end
    local entry = all[ns.characterID]
    if type(entry) ~= 'table' then
        if not create then return nil end
        entry = {}; all[ns.characterID] = entry
    end
    if type(entry.professions) ~= 'table' then entry.professions = {} end
    for aspect in pairs(ASPECT) do
        if type(entry.professions[aspect]) ~= 'table' then entry.professions[aspect] = {} end
    end
    return entry
end

-- Prepares the record of the character; the first time, every old account-wide off becomes a hand choice off.
function Switches.Init(savedDB, characterID, settings)
    saved = savedDB
    if type(saved) ~= 'table' or not characterID then return end
    if type(saved.characterSettings) ~= 'table' then saved.characterSettings = {} end
    local entry = saved.characterSettings[characterID]
    if type(entry) ~= 'table' then entry = {}; saved.characterSettings[characterID] = entry end
    if type(entry.professions) ~= 'table' then entry.professions = {} end
    for aspect in pairs(ASPECT) do
        if type(entry.professions[aspect]) ~= 'table' then entry.professions[aspect] = {} end
    end
    if entry.carried then return end
    for aspect in pairs(ASPECT) do
        for _, kind in ipairs(Switches.KINDS) do
            if oldOff(settings, aspect, kind) and entry.professions[aspect][kind] == nil then
                entry.professions[aspect][kind] = false
            end
        end
    end
    entry.carried = true
end

-- The learned professions as a set: exactly what the game lists for the character (Professions.Rows). A character
-- with no profession has an empty set, and nothing of a profession is shown. The set is kept until the skills change
-- (Invalidate on SKILL_LINES_CHANGED), because the minimap asks for every node five times a second; an empty answer
-- is asked again after a second, so skills that load after login are seen without that event.
local cache
local function now() return GetTime and GetTime() or 0 end
function Switches.Invalidate() cache = nil end
local function learnedSet()
    if cache and (next(cache.set) ~= nil or now() - cache.at < 1) then return cache.set end
    local set = {}
    local P = ns.Professions
    if P and P.Rows then
        local ok, rows = pcall(P.Rows)
        for _, row in ipairs(ok and type(rows) == 'table' and rows or {}) do set[row.kind] = true end
    end
    cache = { set = set, at = now() }
    return set
end

local function learned(kind) return learnedSet()[kind] == true end

-- Whether the aspect of a profession is shown for the character playing.
function Switches.On(aspect, kind)
    local entry = record(false)
    if not entry then return not oldOff(ns.settings, aspect, kind) end
    local hand = entry.professions[aspect] and entry.professions[aspect][kind]
    if type(hand) == 'boolean' then return hand end
    return learned(kind)
end

-- Sets a hand choice; nil returns the switch to following the learned professions.
function Switches.Set(aspect, kind, value)
    if not ASPECT[aspect] or type(kind) ~= 'string' then return end
    local entry = record(true)
    if not entry then return end
    if value ~= nil then value = value and true or false end
    entry.professions[aspect][kind] = value
end

-- The hand choices of the character, for the settings export.
function Switches.Hand()
    local entry = record(false)
    return entry and entry.professions or nil
end

-- Replaces the hand choices of the character with those of an imported text; nil (an older export) keeps them.
function Switches.ApplyHand(hand)
    if type(hand) ~= 'table' then return end
    local entry = record(true)
    if not entry then return end
    for aspect in pairs(ASPECT) do
        local clean = {}
        if type(hand[aspect]) == 'table' then
            for kind, value in pairs(hand[aspect]) do
                if type(kind) == 'string' and type(value) == 'boolean' then clean[kind] = value end
            end
        end
        entry.professions[aspect] = clean
    end
end
