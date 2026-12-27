local _, ns = ...
-- The Journal tab: one window whose views are chosen in a combo box. Levels (time and experience per level), Quests
-- (QuestsView), Creatures, Creature drops and Rare creatures (KillsView), Deaths (where and when), Reputation (what
-- was gained per faction, today and in the last seven days), Chests (objects opened and locks picked) and Buffs (buffs
-- cast on players outside the group, Buffs.lua).
local View = {}
ns.JournalView = View

local Style, List = ns.Style, ns.ListWindow

local function realm() return GetRealmName and GetRealmName() end
local function line(tip, label, value)
    tip:AddDoubleLine(Style.Label(label), value)
    Style.Small(tip)
end
local function number(value) return value > 0 and Style.Value(value) or Style.Text(Style.gray, '0') end
local function characterLabel(id)
    if id == ns.characterID then return 'This character' end
    return List.CharacterName(id) or tostring(id)
end
local function characterTie(a, b)
    local nameA, nameB = characterLabel(a.character), characterLabel(b.character)
    if nameA ~= nameB then return nameA < nameB end
    return tostring(a.character) < tostring(b.character)
end

-- Levels --------------------------------------------------------------------------------------------------------------

function View.LevelRows() return ns.Journal.LevelRows(realm(), View.character or nil) end

local function played(row)
    local text = Style.Value(List.Duration(row.played))
    if row.partial and not row.playedExact then text = Style.Label('at least ') .. text end
    return text
end

function View.LevelCells(row)
    return {
        Style.Value(row.level) .. (row.current and Style.Label(' now') or ''),
        row.startedAt and List.Date(row.startedAt) or List.Unknown(),
        played(row),
        number(row.kill), number(row.quest), number(row.other),
        number(row.kills), number(row.quests), number(row.deaths),
        View.character and '' or Style.Value(characterLabel(row.character)),
    }
end

function View.LevelSort(row, column)
    if column == 1 then return row.level end
    if column == 2 then return row.startedAt end
    if column == 3 then return row.played end
    local keys = { [4] = 'kill', [5] = 'quest', [6] = 'other', [7] = 'kills', [8] = 'quests', [9] = 'deaths' }
    if keys[column] then return row[keys[column]] end
    return string.lower(characterLabel(row.character))
end
function View.LevelTie(a, b)
    if a.level ~= b.level then return a.level < b.level end
    return characterTie(a, b)
end

function View.LevelTooltip(tip, row)
    tip:AddLine(Style.Value('Level ' .. row.level) .. Style.Label('  ' .. characterLabel(row.character)))
    -- A level under way when recording began has no reached time: when it was first seen (only the day when it
    -- comes from the daily records), else an estimate from the next level's date minus the time played.
    if row.started == 'seen' then line(tip, 'First seen', List.DateTime(row.startedAt))
    elseif row.started == 'day' then line(tip, 'First seen', List.Date(row.startedAt))
    elseif row.started == 'estimate' then line(tip, 'Began about', List.Date(row.startedAt))
    else line(tip, 'Reached', row.startedAt and List.DateTime(row.startedAt) or List.Unknown()) end
    line(tip, 'Time logged in at this level', played(row))
    local total = row.kill + row.quest + row.other
    line(tip, 'Experience from kills', Style.Value(row.kill))
    line(tip, 'Experience from quests', Style.Value(row.quest))
    line(tip, 'Other experience', Style.Value(row.other))
    if total > 0 and row.played > 0 then
        line(tip, 'Experience per hour', Style.Value(math.floor(total / row.played * 3600 + 0.5)))
    end
    if row.partial and row.playedExact then
        Style.Note(tip, Style.Label('Recording began during this level: its time comes from the game (/played), its '
            .. 'experience is a lower bound and its date is when it was first seen.'))
    elseif row.partial then
        Style.Note(tip, Style.Label('Recording began during this level, so its time and experience are a lower bound and '
            .. 'its date is when it was first seen.'))
    end
    Style.Note(tip, Style.Label('Other experience: exploration, gathering and anything not from a kill or a quest.'))
end

-- Deaths --------------------------------------------------------------------------------------------------------------

local places = { world = 'Open world', party = 'Dungeon', raid = 'Raid', pvp = 'Battleground', arena = 'Arena' }

function View.DeathRows() return ns.Journal.DeathRows(realm(), View.character or nil) end

function View.DeathCells(row)
    local zone = List.Zone(row.mapID)
    local coordinates = List.Coordinates(row.x, row.y)
    return {
        List.DateTime(row.at),
        zone and Style.Value(zone) or List.Unknown(),
        coordinates and Style.Value(coordinates) or List.Unknown(),
        row.level and Style.Value(row.level) or List.Unknown(),
        row.place and Style.Value(places[row.place] or row.place) or List.Unknown(),
        row.killer and Style.Value(row.killer) or List.Unknown(),
        Style.Value(characterLabel(row.character)),
    }
end

function View.DeathSort(row, column)
    if column == 1 then return row.at end
    if column == 2 then local zone = List.Zone(row.mapID); return zone and string.lower(zone) or nil end
    if column == 3 then return row.x and (row.x * 1000 + row.y) or nil end
    if column == 4 then return row.level end
    if column == 5 then return row.place and string.lower(places[row.place] or row.place) or nil end
    if column == 6 then return row.killer and string.lower(row.killer) or nil end
    return string.lower(characterLabel(row.character))
end
function View.DeathTie(a, b)
    if a.at ~= b.at then return a.at > b.at end
    return characterTie(a, b)
end

function View.DeathTooltip(tip, row)
    tip:AddLine(Style.Value(row.killer or 'Killer n/a'))
    if row.spell then line(tip, 'Lethal blow', Style.Value(row.spell)) end
    line(tip, 'When', List.DateTime(row.at))
    line(tip, 'Where', Style.Value((List.Zone(row.mapID) or 'n/a') .. ' ' .. (List.Coordinates(row.x, row.y) or '')))
    if row.level then line(tip, 'Level', Style.Value(row.level)) end
    line(tip, 'Character', Style.Value(characterLabel(row.character)))
end

function View.DeathFooter(_, rows)
    local zones, top, most = {}, nil, 0
    for _, row in ipairs(rows) do
        local zone = List.Zone(row.mapID)
        if zone then
            zones[zone] = (zones[zone] or 0) + 1
            if zones[zone] > most or (zones[zone] == most and zone < top) then top, most = zone, zones[zone] end
        end
    end
    local text = Style.Label('Listed: ') .. Style.Value(#rows) .. Style.Label(#rows == 1 and ' death.' or ' deaths.')
    if top then text = text .. Style.Label(' Most deaths: ') .. Style.Value(top) .. Style.Label(' (') .. Style.Value(most) .. Style.Label(').') end
    return text .. Style.Label(' The killer is the lethal blow of the death recap when the game gives it.')
end

-- Reputation ----------------------------------------------------------------------------------------------------------

function View.ReputationRows() return ns.Journal.ReputationRows(realm(), View.character or nil) end

local function standing(reaction)
    local label = reaction and _G['FACTION_STANDING_LABEL' .. reaction]
    if type(label) == 'string' then return label end
end

local function signed(value)
    if value > 0 then return Style.Text(Style.cyan, '+' .. value) end
    if value < 0 then return Style.Text(Style.orange, tostring(value)) end
    return Style.Text(Style.gray, '0')
end

function View.ReputationCells(row)
    return {
        Style.Value(row.name or ('Faction ' .. row.factionID)),
        standing(row.reaction) and Style.Value(standing(row.reaction)) or List.Unknown(),
        number(row.gained),
        row.lost > 0 and Style.Text(Style.orange, row.lost) or Style.Text(Style.gray, '0'),
        signed(row.today), signed(row.week),
        number(row.gains),
        List.Date(row.lastAt),
    }
end

function View.ReputationSort(row, column)
    if column == 1 then return string.lower(row.name or '') end
    if column == 2 then return row.reaction end
    local keys = { [3] = 'gained', [4] = 'lost', [5] = 'today', [6] = 'week', [7] = 'gains' }
    if keys[column] then return row[keys[column]] end
    return row.lastAt
end
function View.ReputationTie(a, b)
    local nameA, nameB = string.lower(a.name or ''), string.lower(b.name or '')
    if nameA ~= nameB then return nameA < nameB end
    return a.factionID < b.factionID
end

function View.ReputationTooltip(tip, row)
    tip:AddLine(Style.Value(row.name or ('Faction ' .. row.factionID)))
    line(tip, 'Gained in total', Style.Value(row.gained) .. Style.Label(' in ') .. Style.Value(row.gains)
        .. Style.Label(row.gains == 1 and ' gain' or ' gains'))
    if row.gains > 0 then line(tip, 'Average gain', Style.Value(math.floor(row.gained / row.gains + 0.5))) end
    line(tip, 'Lost', Style.Value(row.lost))
    line(tip, 'Today', signed(row.today))
    line(tip, 'Last 7 days', signed(row.week))
    line(tip, 'Last change', List.DateTime(row.lastAt))
end

-- Chests --------------------------------------------------------------------------------------------------------------

function View.ChestRows() return ns.Chests and ns.Chests.Rows(realm(), View.character or nil) or {} end

local function chestName(entry)
    return entry.name or (entry.objectID and ('Object ' .. entry.objectID)) or 'n/a'
end

-- The client names some object spells with an internal suffix ("Opening - No Text"); the saved name is kept as it came.
local function spellLabel(entry)
    return entry.spell and (entry.spell:gsub('%s+%-%s+No Text$', '')) or nil
end

local function opener(entry)
    if entry.failed then return Style.Text(Style.orange, 'Failed') end
    if entry.lockpick then return Style.Text(Style.green, spellLabel(entry) or 'Pick Lock') end
    if entry.spell then return Style.Value(spellLabel(entry)) end
    return Style.Value('Opened')
end

local function skillText(entry)
    if not entry.skill then return List.Unknown() end
    local text = Style.Value(entry.skill)
    if entry.gained and entry.gained > entry.skill then
        text = text .. Style.Text(Style.cyan, ' +' .. (entry.gained - entry.skill))
    end
    return text
end

function View.ChestCells(row)
    local entry = row.entry
    local zone = List.Zone(entry.mapID)
    local coordinates = List.Coordinates(entry.x, entry.y)
    return {
        List.DateTime(row.at),
        Style.Value(chestName(entry)),
        zone and Style.Value(zone) or List.Unknown(),
        coordinates and Style.Value(coordinates) or List.Unknown(),
        opener(entry),
        skillText(entry),
        entry.items and number(row.items) or List.Unknown(),
        row.copper > 0 and ns.Economy.Coin(row.copper) or Style.Text(Style.gray, '0'),
        Style.Value(characterLabel(row.character)),
    }
end

function View.ChestSort(row, column)
    local entry = row.entry
    if column == 1 then return row.at end
    if column == 2 then return string.lower(chestName(entry)) end
    if column == 3 then local zone = List.Zone(entry.mapID); return zone and string.lower(zone) or nil end
    if column == 4 then return entry.x and (entry.x * 1000 + entry.y) or nil end
    if column == 5 then return entry.failed and 'zz' or string.lower(spellLabel(entry) or 'opened') end
    if column == 6 then return entry.skill end
    if column == 7 then return row.items end
    if column == 8 then return row.copper end
    return string.lower(characterLabel(row.character))
end
function View.ChestTie(a, b)
    if a.at ~= b.at then return a.at > b.at end
    return characterTie(a, b)
end

function View.ChestTooltip(tip, row)
    local entry = row.entry
    tip:AddLine(Style.Value(chestName(entry)))
    if entry.objectID then line(tip, 'Object ID', Style.Value(entry.objectID)) end
    line(tip, 'When', List.DateTime(entry.at))
    line(tip, 'Where', Style.Value((List.Zone(entry.mapID) or 'n/a') .. ' ' .. (List.Coordinates(entry.x, entry.y) or '')))
    if entry.place and entry.place ~= 'world' then line(tip, 'Place', Style.Value(places[entry.place] or entry.place)) end
    line(tip, 'Opened with', opener(entry))
    if entry.error then line(tip, 'Reason', Style.Text(Style.orange, entry.error)) end
    local requires, origin = ns.Chests.Requires(entry)
    if requires then
        line(tip, 'Lock requires', Style.Value(requires) .. Style.Label(' Lockpicking'
            .. (origin == 'classic' and ' (Classic database)' or '')))
    end
    if entry.itemID then line(tip, 'Lockbox', Style.ItemName(entry.itemID)) end
    if entry.skill then
        line(tip, 'Lockpicking before', Style.Value(entry.skill) .. (entry.maxSkill and Style.Label(' of ') .. Style.Value(entry.maxSkill) or ''))
        line(tip, 'Skill gained', entry.gained and entry.gained > entry.skill
            and Style.Text(Style.cyan, '+' .. (entry.gained - entry.skill)) .. Style.Label(' to ') .. Style.Value(entry.gained)
            or Style.Text(Style.gray, 'none'))
    end
    if entry.level then line(tip, 'Character level', Style.Value(entry.level)) end
    line(tip, 'Character', Style.Value(characterLabel(row.character)))
    if type(entry.items) == 'table' or row.copper > 0 then
        Style.Section(tip, 'Loot')
        if row.copper > 0 then line(tip, 'Money', ns.Economy.Coin(row.copper)) end
        local ids = {}
        for itemID in pairs(entry.items or {}) do ids[#ids + 1] = itemID end
        table.sort(ids)
        for _, itemID in ipairs(ids) do
            tip:AddDoubleLine(Style.ItemLabel and Style.ItemLabel(itemID) or Style.ItemName(itemID), Style.Value(entry.items[itemID]))
            Style.Small(tip)
        end
        if #ids == 0 and row.copper == 0 then Style.Note(tip, Style.Label('Nothing inside.')) end
    elseif entry.lockpick and not entry.failed then
        Style.Note(tip, Style.Label('No loot window followed: a lockbox in the bags, a door, or a chest not looted.'))
    end
    if entry.x then Style.Note(tip, Style.Label('Click to show it on the world map.')) end
end

function View.ChestClick(row)
    local entry = row.entry
    if entry.mapID and entry.x and List.ShowOnMap then List.ShowOnMap(-(entry.objectID or 0), entry.mapID) end
end

function View.ChestFooter(_, rows)
    local picked, gains, copper = 0, 0, 0
    for _, row in ipairs(rows) do
        local entry = row.entry
        if entry.lockpick and not entry.failed then picked = picked + 1 end
        if entry.gained and entry.skill and entry.gained > entry.skill then gains = gains + (entry.gained - entry.skill) end
        copper = copper + row.copper
    end
    return Style.Label('Listed: ') .. Style.Value(#rows) .. Style.Label(#rows == 1 and ' opening.' or ' openings.')
        .. Style.Label(' Locks picked: ') .. Style.Value(picked) .. Style.Label('. Lockpicking gained: ') .. Style.Value(gains)
        .. Style.Label('. Money: ') .. ns.Economy.Coin(copper)
end

-- Buffs (Buffs.lua) ---------------------------------------------------------------------------------------------------

function View.BuffRows() return ns.Buffs and ns.Buffs.Rows(realm(), View.character or nil) or {} end

local function buffName(row) return row.name or ('Spell ' .. tostring(row.spellID)) end

function View.BuffCells(row)
    local zone = List.Zone(row.topMap)
    return {
        Style.Value(buffName(row)),
        number(row.casts),
        number(row.players),
        number(row.failed),
        zone and Style.Value(zone) or List.Unknown(),
        row.lastAt and List.DateTime(row.lastAt) or List.Unknown(),
        Style.Value(characterLabel(row.character)),
    }
end

function View.BuffSort(row, column)
    if column == 1 then return string.lower(buffName(row)) end
    if column == 2 then return row.casts end
    if column == 3 then return row.players end
    if column == 4 then return row.failed end
    if column == 5 then local zone = List.Zone(row.topMap); return zone and string.lower(zone) or nil end
    if column == 6 then return row.lastAt end
    return string.lower(characterLabel(row.character))
end
function View.BuffTie(a, b)
    if a.casts ~= b.casts then return a.casts > b.casts end
    if buffName(a) ~= buffName(b) then return buffName(a) < buffName(b) end
    return characterTie(a, b)
end

local function sortedCounts(map, count)
    local list = {}
    for key, value in pairs(type(map) == 'table' and map or {}) do list[#list + 1] = { key, count(value), value } end
    table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return tostring(a[1]) < tostring(b[1]) end)
    return list
end

function View.BuffTooltip(tip, row)
    local entry = row.entry
    tip:AddLine(Style.Value(buffName(row)))
    line(tip, 'Casts', Style.Value(row.casts))
    if row.failed > 0 then line(tip, 'Failed casts', Style.Value(row.failed)) end
    line(tip, 'Players', Style.Value(row.players))
    line(tip, 'Character', Style.Value(characterLabel(row.character)))
    local players = sortedCounts(entry.players, function(player) return type(player) == 'table' and player.n or 0 end)
    if #players > 0 then
        Style.Section(tip, 'Buffed most')
        for index = 1, math.min(10, #players) do
            local player = players[index]
            local last = type(player[3]) == 'table' and player[3].lastAt
            tip:AddDoubleLine(Style.Value(player[1]), Style.Value(player[2]) .. (last and (Style.Label(', last ') .. Style.Date(date('%Y-%m-%d', last))) or ''))
            Style.Small(tip)
        end
    end
    local maps = sortedCounts(entry.maps, function(n) return n end)
    if #maps > 0 then
        Style.Section(tip, 'Zones')
        for _, map in ipairs(maps) do line(tip, List.Zone(map[1]) or ('Map ' .. map[1]), Style.Value(map[2])) end
    end
end

function View.BuffFooter(_, rows)
    local casts, players = 0, {}
    for _, row in ipairs(rows) do
        casts = casts + row.casts
        for key in pairs(type(row.entry.players) == 'table' and row.entry.players or {}) do players[key] = true end
    end
    local distinct = 0
    for _ in pairs(players) do distinct = distinct + 1 end
    return Style.Label('Listed: ') .. Style.Value(#rows) .. Style.Label(#rows == 1 and ' buff, ' or ' buffs, ')
        .. Style.Value(casts) .. Style.Label(casts == 1 and ' cast on ' or ' casts on ')
        .. Style.Value(distinct) .. Style.Label(distinct == 1 and ' player.' or ' players.')
end

List.DefaultCharacter(View)

-- One character choice for every view of the tab; each view lists the characters of its own records.
local stores = { levels = 'levels', deaths = 'deaths', reputation = 'reputation', chests = 'chests', buffs = 'buffs' }
local function storeOf(mode)
    return stores[mode] or (ns.KillsView and ns.KillsView.store[mode]) or 'levels'
end
local characterFilter = { width = 160, character = true, get = function() return View.character end,
    set = function(value)
        View.character = value
        if ns.KillsView then ns.KillsView.character = value end
    end,
    options = function()
        return List.Characters(ns.db and ns.db[storeOf(View.view and View.view.mode or 'levels')], realm())
    end }

local journalModes = {
    { value = 'levels', label = 'Levels',
        note = 'Each level since version 0.5.166: when it was reached, the time logged in at it, and where the experience came '
            .. 'from. The level that was under way when recording began shows the date it was first seen and its time as a '
            .. 'lower bound, or exact once the game\'s /played gave it at that level. Escape in the '
            .. 'search box clears it.',
        columns = { { 'Level', 0, 60, 'number' }, { 'Reached', 65, 90, 'number' }, { 'Time played', 160, 120, 'number' },
            { 'XP from kills', 285, 85, 'number' }, { 'XP from quests', 375, 90, 'number' }, { 'Other XP', 470, 70, 'number' },
            { 'Kills', 545, 50, 'number' }, { 'Quests', 600, 55, 'number' }, { 'Deaths', 660, 55, 'number' },
            { 'Character', 720, 190, 'text' } },
        sortKey = 'journalLevels', default = { column = 1, descending = true },
        rows = View.LevelRows, cells = View.LevelCells, sortValue = View.LevelSort, tie = View.LevelTie,
        search = function(row) return string.lower(row.level .. ' ' .. characterLabel(row.character)) end,
        tooltip = View.LevelTooltip, what = 'levels',
        empty = 'No level recorded yet. It starts with this version.' },
    { value = 'deaths', label = 'Deaths',
        note = 'Every death since version 0.5.166: when, where, at which level and what dealt the lethal blow. Inside '
            .. 'instances only the zone is kept. Hover a row for the spell. '
            .. 'Escape in the search box clears it.',
        columns = { { 'When', 0, 120, 'number' }, { 'Zone', 125, 170, 'text' }, { 'Coordinates', 300, 85, 'number' },
            { 'Level', 390, 45, 'number' }, { 'Place', 440, 95, 'text' }, { 'Killed by', 540, 210, 'text' },
            { 'Character', 755, 155, 'text' } },
        sortKey = 'journalDeaths', default = { column = 1, descending = true },
        rows = View.DeathRows, cells = View.DeathCells, sortValue = View.DeathSort, tie = View.DeathTie,
        search = function(row)
            return string.lower((List.Zone(row.mapID) or '') .. ' ' .. (places[row.place] or '') .. ' '
                .. characterLabel(row.character) .. ' ' .. (row.level or '') .. ' ' .. (row.killer or ''))
        end,
        footer = View.DeathFooter, what = 'deaths', tooltip = View.DeathTooltip,
        empty = 'No death recorded. Long may it last.' },
    { value = 'reputation', label = 'Reputation',
        note = 'Reputation gained and lost per faction since version 0.5.166, found by comparing the standings whenever '
            .. 'they change. Standing is the last one recorded. Escape in the search box clears it.',
        columns = { { 'Faction', 0, 220, 'text' }, { 'Standing', 225, 100, 'number' }, { 'Gained', 330, 80, 'number' },
            { 'Lost', 415, 70, 'number' }, { 'Today', 490, 75, 'number' }, { 'Last 7 days', 570, 85, 'number' },
            { 'Gains', 660, 60, 'number' }, { 'Last change', 725, 185, 'number' } },
        sortKey = 'journalReputation', default = { column = 6, descending = true },
        rows = View.ReputationRows, cells = View.ReputationCells, sortValue = View.ReputationSort,
        tie = View.ReputationTie,
        search = function(row) return string.lower(row.name or '') end,
        tooltip = View.ReputationTooltip, what = 'factions',
        empty = 'No reputation change recorded yet.' },
    { value = 'chests', label = 'Chests',
        note = 'Every chest and object opened since version 0.6.45, and every lock picked: where, what was inside, the spell '
            .. 'that opened it, the Lockpicking skill before and the skill gained. Inside instances only the zone is kept. '
            .. 'Hover a row for the loot; click it to show the place on the map. Escape in the search box clears it.',
        columns = { { 'When', 0, 115, 'number' }, { 'Object', 120, 170, 'text' }, { 'Zone', 295, 130, 'text' },
            { 'Coordinates', 430, 80, 'number' }, { 'Opened with', 515, 90, 'text' }, { 'Skill', 610, 55, 'number' },
            { 'Items', 670, 45, 'number' }, { 'Money', 720, 85, 'number' }, { 'Character', 810, 100, 'text' } },
        sortKey = 'journalChests', default = { column = 1, descending = true },
        rows = View.ChestRows, cells = View.ChestCells, sortValue = View.ChestSort, tie = View.ChestTie,
        search = function(row)
            local entry = row.entry
            return string.lower(chestName(entry) .. ' ' .. (List.Zone(entry.mapID) or '') .. ' ' .. (spellLabel(entry) or '')
                .. ' ' .. characterLabel(row.character))
        end,
        footer = View.ChestFooter, what = 'openings', tooltip = View.ChestTooltip, click = View.ChestClick,
        empty = 'No chest or object opened yet. Open one, or pick a lock, and it appears here.' },
    { value = 'buffs', label = 'Buffs',
        note = 'Buffs you cast on players outside your group, in the open world (cities included), since version 0.6.154. '
            .. 'Failed casts are counted apart. Hover a row for the players buffed most and the zones.',
        columns = { { 'Buff', 0, 200, 'text' }, { 'Casts', 205, 60, 'number' }, { 'Players', 270, 60, 'number' },
            { 'Failed', 335, 55, 'number' }, { 'Zone', 395, 170, 'text' }, { 'Last cast', 570, 115, 'number' },
            { 'Character', 690, 120, 'text' } },
        sortKey = 'journalBuffs', default = { column = 2, descending = true },
        rows = View.BuffRows, cells = View.BuffCells, sortValue = View.BuffSort, tie = View.BuffTie,
        search = function(row)
            local text = { buffName(row) }
            for key in pairs(type(row.entry.players) == 'table' and row.entry.players or {}) do text[#text + 1] = key end
            return string.lower(table.concat(text, ' '))
        end,
        footer = View.BuffFooter, what = 'buffs', tooltip = View.BuffTooltip,
        empty = 'No buff cast on another player yet. Buff a player outside your group in the open world and it appears here.' },
}

-- The views in the combo box: the character's progress first, then the kill lists, then deaths and reputation.
-- Quests have their own tab in the Quests module.
local modes, filters = { journalModes[1] }, { characterFilter }
for _, mode in ipairs(ns.KillsView and ns.KillsView.modes or {}) do modes[#modes + 1] = mode end
modes[#modes + 1] = journalModes[2]
modes[#modes + 1] = journalModes[3]
modes[#modes + 1] = journalModes[4]
if ns.Buffs then modes[#modes + 1] = journalModes[5] end
if ns.KillsView and ns.KillsView.typeFilter then filters[#filters + 1] = ns.KillsView.typeFilter end
if ns.KillsView and ns.KillsView.levelFilter then filters[#filters + 1] = ns.KillsView.levelFilter end

View.view = List.Create({
    id = 'journal', frameName = 'TitanGatheredForeverJournalWindow', title = 'Titan Gathered Forever Journal', modeWidth = 150,
    filters = filters, modes = modes,
})

function View.Show() View.view.Show() end
function View.Toggle() View.view.Toggle() end
function View.Refresh() View.view.Refresh() end
