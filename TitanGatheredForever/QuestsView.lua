local _, ns = ...
-- The Quests view of the Journal tab: quests the selected character (or all characters of the realm) accepted, turned in or abandoned.
-- Quest names are not saved: the game provides them by quest ID, so they are asked for when the list is drawn.
local View = {}
ns.QuestsView = View

local Style, List = ns.Style, ns.ListWindow

-- A status: its label, its color and the icon before the quest name, the marks the game itself uses: the yellow
-- question mark of a quest ready to turn in, the silver one of a quest in progress, the check of a done quest and
-- the cross of an abandoned or failed one.
local statuses = {
    completed = { 'Completed', Style.white, 'Interface\\RaidFrame\\ReadyCheck-Ready' },
    ready = { 'Ready to turn in', Style.yellow, 'Interface\\GossipFrame\\ActiveQuestIcon' },
    open = { 'In progress', Style.cyan, 'Interface\\GossipFrame\\IncompleteQuestIcon' },
    abandoned = { 'Abandoned or failed', Style.orange, 'Interface\\RaidFrame\\ReadyCheck-NotReady' },
    unknown = { 'n/a', Style.gray },
}
View.statuses = statuses
local statusChoices = { { value = 'all', label = 'All quests' }, { value = 'completed', label = 'Completed' },
    { value = 'ready', label = 'Ready to turn in' }, { value = 'open', label = 'In progress' },
    { value = 'abandoned', label = 'Abandoned or failed' } }

function View.StatusIcon(status)
    local entry = statuses[status]
    return entry and entry[3] and Style.Icon and Style.Icon(entry[3], nil, true) or ''
end

local requested = {}
function View.Title(questID)
    local api = C_QuestLog
    if not api then return end
    local ok, title = pcall(api.GetTitleForQuestID, questID)
    if ok and ns.IsPublic(title) and type(title) == 'string' and title ~= '' then return title end
    if not requested[questID] and api.RequestLoadQuestByID then
        requested[questID] = true
        pcall(api.RequestLoadQuestByID, questID)
    end
end

function View.Name(row) return View.Title(row.questID) or ('Quest ' .. row.questID) end

function View.AverageTime(row)
    if row.timed > 0 then return row.timeTotal / row.timed end
end

-- A quest of this character in progress: how far its objectives are (3 of 4 done), else its status.
function View.StatusText(row)
    local status = statuses[row.status] or statuses.unknown
    if row.status == 'open' and row.objectives and #row.objectives > 0 then
        return Style.Value(row.done) .. Style.Label(' of ') .. Style.Value(#row.objectives) .. Style.Label(' done')
    end
    return Style.Text(status[2], status[1])
end

-- Still running for a quest in progress: the time since it was accepted.
function View.Running(row)
    if (row.status == 'open' or row.status == 'ready') and row.acceptedAt and time then return math.max(0, time() - row.acceptedAt) end
end

-- The zone of the turn-in: where the quest was turned in, or for a quest in progress where it goes.
function View.TurnInZone(row)
    if (row.status == 'open' or row.status == 'ready') and row.target and row.target.mapID then return List.Zone(row.target.mapID), true end
    return List.Zone(row.mapID), false
end

-- The zone of a quest in progress, colored by how sure the turn-in NPC is: white when confirmed or likely, gray
-- for an estimate, orange when sources disagree.
function View.ZoneText(zone, target)
    if type(target) == 'table' and target.conflict then return Style.Text(Style.orange, zone) end
    if type(target) == 'table' and target.quality == 'estimate' then return Style.Text(Style.gray, zone) end
    return Style.Value(zone)
end

View.QUALITY = { confirmed = 'Confirmed', likely = 'Likely', estimate = 'Estimate' }

function View.Cells(row)
    local title, average, running = View.Title(row.questID), View.AverageTime(row), View.Running(row)
    local zone, ahead = View.TurnInZone(row)
    local time
    if running then time = Style.Value(List.Duration(running))
    else time = average and Style.Value(List.Duration(average)) or List.Unknown() end
    return {
        View.StatusIcon(row.status) .. (title and Style.Value(title) or Style.Text(Style.gray, 'Quest ' .. row.questID)),
        row.level and Style.Value(row.level) or List.Unknown(),
        View.StatusText(row),
        row.turnIns > 0 and Style.Value(row.turnIns) or Style.Text(Style.gray, '0'),
        row.xpTurnIns > 0 and Style.Value(row.xp) or List.Unknown(),
        row.copper > 0 and Style.Value(ns.Economy.Coin(row.copper))
            or (row.turnIns > (row.untracked or 0) and Style.Text(Style.gray, 'None') or List.Unknown()),
        time,
        zone and View.ZoneText(zone, ahead and row.target) or List.Unknown(),
        List.Date(row.last),
    }
end

local order = { completed = 1, ready = 2, open = 3, abandoned = 4, unknown = 5 }
function View.SortValue(row, column)
    if column == 1 then return string.lower(View.Name(row)) end
    if column == 2 then return row.level end
    if column == 3 then return order[row.status] end
    if column == 4 then return row.turnIns end
    if column == 5 then return row.xpTurnIns > 0 and row.xp or nil end
    if column == 6 then return row.turnIns > 0 and row.copper or nil end
    if column == 7 then return View.Running(row) or View.AverageTime(row) end
    if column == 8 then local zone = View.TurnInZone(row); return zone and string.lower(zone) or nil end
    return row.last
end
function View.Tie(a, b)
    local nameA, nameB = string.lower(View.Name(a)), string.lower(View.Name(b))
    if nameA ~= nameB then return nameA < nameB end
    return a.questID < b.questID
end

local function realm() return GetRealmName and GetRealmName() end

-- A quest in progress whose objectives are done is ready to turn in. Only the quest log of the character that is
-- logged in can be read, so this shows for this character's quests (and in All characters when this character has it).
function View.Rows()
    local rows = ns.QuestIncome.Rows(ns.db and ns.db.questIncome, realm(), View.character or nil)
    local own = not View.character or View.character == ns.characterID
    if own and ns.JournalPins and ns.JournalPins.Ready then
        for _, row in ipairs(rows) do
            if row.status == 'open' and ns.JournalPins.Ready(row.questID) then row.status = 'ready' end
        end
    end
    -- the level of every quest (quest log, else the quest database); for this character's quests in progress also
    -- the objectives and where the quest is turned in
    local Q = ns.QuestIncome
    for _, row in ipairs(rows) do
        if Q.Level then row.level = Q.Level(row.questID) end
        if own and (row.status == 'open' or row.status == 'ready') then
            local index = Q.LogIndex and Q.LogIndex(row.questID)
            row.objectives = View.Objectives(row.questID, index)
            row.done = 0
            for _, o in ipairs(row.objectives) do if o.finished then row.done = row.done + 1 end end
            row.target = Q.TurnInTarget and Q.TurnInTarget(row.questID) or nil
        end
    end
    if View.status ~= 'all' then
        local kept = {}
        for _, row in ipairs(rows) do
            if row.status == View.status or (View.status == 'abandoned' and row.abandons > 0) then kept[#kept + 1] = row end
        end
        rows = kept
    end
    return rows
end

local function line(tip, label, value)
    tip:AddDoubleLine(Style.Label(label), value)
    Style.Small(tip)
end

function View.Tooltip(tip, row)
    local status = statuses[row.status] or statuses.unknown
    tip:AddLine(Style.Value(View.Name(row)))
    line(tip, 'Quest ID', Style.Value(row.questID))
    line(tip, 'Status', Style.Text(status[2], status[1]))
    line(tip, 'Turned in', Style.Value(row.turnIns) .. Style.Label(row.turnIns == 1 and ' time' or ' times'))
    if row.xpTurnIns > 0 then
        line(tip, 'Experience', Style.Value(row.xp) .. (row.xpTurnIns < row.turnIns
            and Style.Label(' from ') .. Style.Value(row.xpTurnIns) .. Style.Label(' of the turn-ins') or ''))
    end
    if row.turnIns > 0 then line(tip, 'Money', row.copper > 0 and Style.Value(ns.Economy.Coin(row.copper)) or Style.Value('None')) end
    if View.AverageTime(row) then
        line(tip, 'Average time taken', Style.Value(List.Duration(View.AverageTime(row))))
    end
    if row.firstAt then line(tip, 'First turn-in', List.DateTime(row.firstAt)) end
    if row.lastAt then line(tip, 'Last turn-in', List.DateTime(row.lastAt)) end
    if List.Zone(row.mapID) then line(tip, 'Turned in at', Style.Value(List.Zone(row.mapID))) end
    if row.acceptedAt then
        line(tip, 'Accepted', List.DateTime(row.acceptedAt))
        if List.Zone(row.acceptMapID) then line(tip, 'Accepted in', Style.Value(List.Zone(row.acceptMapID))) end
    end
    if row.accepts > 0 then line(tip, 'Times accepted', Style.Value(row.accepts)) end
    if row.giver then
        local name = ns.QuestIncome.GiverName(row.giver)
        line(tip, 'Given by', Style.Value(name or ('Creature ' .. row.giver)))
    end
    if row.turnInName then line(tip, 'Turned in to', Style.Value(row.turnInName)) end
    if (row.status == 'open' or row.status == 'ready') and (not View.character or View.character == ns.characterID) then
        local objectives = row.objectives
        if not objectives then
            local index = ns.QuestIncome.LogIndex and ns.QuestIncome.LogIndex(row.questID)
            objectives = View.Objectives(row.questID, index)
        end
        if #objectives > 0 then
            Style.Section(tip, 'Objectives')
            for _, o in ipairs(objectives) do
                tip:AddLine(Style.Text(o.finished and Style.green or Style.white, o.text))
                Style.Small(tip)
            end
        end
        local _, summary = ns.QuestIncome.LogText and ns.QuestIncome.LogText(row.questID)
        if summary then Style.Note(tip, Style.Label(summary)) end
    end
    local target = row.target or View.Target(row)
    if target then
        local zone = List.Zone(target.mapID)
        local who = target.name or 'n/a'
        line(tip, 'Turn in to', Style.Value(who) .. (zone and Style.Label(', ') .. Style.Value(zone) or ''))
        if target.quality then View.Evidence(tip, target)
        else Style.Note(tip, Style.Label(View.TARGET_SOURCES[target.source] or '')) end
    end
    if row.rewards and next(row.rewards) then
        Style.Section(tip, 'Items received')
        local items = {}
        for itemID, n in pairs(row.rewards) do items[#items + 1] = { itemID = itemID, n = n } end
        table.sort(items, function(a, b) return a.itemID < b.itemID end)
        for _, item in ipairs(items) do
            local name = ns.ItemName and ns.ItemName(item.itemID) or ('Item ' .. item.itemID)
            line(tip, (name or ('Item ' .. item.itemID)) .. (item.itemID == row.chosen and ' (chosen)' or ''), Style.Value(item.n))
        end
    end
    if target and target.mapID then Style.Note(tip, Style.Label('Click to show where the quest is turned in on the map.'))
    elseif row.giver then Style.Note(tip, Style.Label('Click to show the quest giver on the map.')) end
    if row.abandons > 0 then
        line(tip, 'Abandoned or failed', Style.Value(row.abandons) .. Style.Label(row.abandons == 1 and ' time' or ' times'))
        line(tip, 'Last abandoned', List.DateTime(row.abandonedAt))
    end
end

-- How sure the turn-in NPC is and which sources say so (QuestEvidence), with the NPCs other sources name.
function View.Evidence(tip, target)
    local Ev = ns.QuestEvidence
    local quality = View.QUALITY[target.quality] or 'n/a'
    local color = target.conflict and Style.orange or (target.quality == 'estimate' and Style.gray or Style.white)
    line(tip, 'Certainty', Style.Text(color, quality .. (target.conflict and ', sources disagree' or ''))
        .. Style.Label(' (') .. Style.Value(math.floor((target.confidence or 0) * 100 + 0.5) .. '%') .. Style.Label(')'))
    for _, source in ipairs(target.sources or {}) do
        local label = Ev and Ev.LABELS[source] or source
        local right, checked = 0, 0
        if Ev and source ~= 'seen' then right, checked = Ev.Record(source) end
        line(tip, label, checked > 0 and Style.Value(right) .. Style.Label(' of ') .. Style.Value(checked) .. Style.Label(' right')
            or Style.Text(Style.gray, source == 'seen' and '' or 'not yet measured'))
    end
    for _, other in ipairs(target.others or {}) do
        local labels = {}
        for _, source in ipairs(other.sources) do labels[#labels + 1] = Ev and Ev.LABELS[source] or source end
        line(tip, 'Other: ' .. (other.name or 'n/a'), Style.Text(Style.gray, table.concat(labels, ', ')))
    end
    if target.source == 'waypoint' then Style.Note(tip, Style.Label('Place from the way point of the quest log.'))
    elseif not target.confirmed and target.mapID then Style.Note(tip, Style.Label('Place from the Classic quest database, not yet seen by the addon.')) end
end

View.TARGET_SOURCES = { learned = 'Turn-in place recorded when this quest was turned in before.',
    database = 'Turn-in NPC from the Classic quest database, not yet confirmed on WoW Forever.',
    waypoint = 'Turn-in place from the way point of the quest log.',
    log = 'Turn-in NPC named in the quest log text, at the place where the addon recorded them.' }

-- Where a quest of this character still in progress is turned in (the quest log can only be read for the character
-- that is logged in); nil when unknown.
function View.Target(row)
    if row.status ~= 'open' and row.status ~= 'ready' then return end
    if View.character and View.character ~= ns.characterID then return end
    return ns.QuestIncome.TurnInTarget and ns.QuestIncome.TurnInTarget(row.questID) or nil
end

function View.Click(row)
    local target = View.Target(row)
    if target and target.mapID then
        if ns.JournalPins then
            ns.JournalPins.focus = { npcID = target.npcID or -row.questID, status = row.status, questID = row.questID, target = target }
        end
        List.ShowOnMap(target.npcID or -row.questID, target.mapID)
        return
    end
    if not row.giver then return end
    local _, giver = ns.QuestIncome.GiverName(row.giver)
    if ns.JournalPins then ns.JournalPins.focus = { npcID = row.giver, status = row.status } end
    if giver and giver.mapID then List.ShowOnMap(row.giver, giver.mapID) end
end

function View.Footer(_, rows)
    local turnIns, xp, copper = 0, 0, 0
    for _, row in ipairs(rows) do turnIns, xp, copper = turnIns + row.turnIns, xp + row.xp, copper + row.copper end
    return Style.Label('Listed: ') .. Style.Value(turnIns) .. Style.Label(' turn-ins, ') .. Style.Value(xp)
        .. Style.Label(' experience, ') .. Style.Value(ns.Economy.Coin(copper)) .. Style.Label('. ')
        .. Style.Label('Time taken runs from accepting to turning in, time logged out included. Turn-ins before 0.5.165 have no experience, zone or time.')
end

-- A quest name arrived from the server: redraw once for a burst of them.
function View.DataLoaded()
    local view = ns.JournalView and ns.JournalView.view
    if View.pending or not (view and view.window and view.window:IsShown() and view.mode == 'quests') then return end
    View.pending = true
    local function redraw() View.pending = nil; view.Refresh() end
    if C_Timer and C_Timer.After then C_Timer.After(0.2, redraw) else redraw() end
end

-- The objectives of a quest in this character's quest log, read through the game API (the game's quest log frame is
-- not changed).
local function publicNumber(value) return ns.IsPublic(value) and type(value) == 'number' end

-- { text, finished } each, by quest ID, else from the log entry.
function View.Objectives(questID, index)
    local list = {}
    local api = C_QuestLog
    local ok, objectives = pcall(function() return api and api.GetQuestObjectives and api.GetQuestObjectives(questID) end)
    if ok and ns.IsPublic(objectives) and type(objectives) == 'table' then
        for _, o in ipairs(objectives) do
            if type(o) == 'table' and ns.IsPublic(o.text) and type(o.text) == 'string' then
                list[#list + 1] = { text = o.text, finished = ns.IsPublic(o.finished) and o.finished == true }
            end
        end
    end
    if #list == 0 and index and type(GetNumQuestLeaderBoards) == 'function' and type(GetQuestLogLeaderBoard) == 'function' then
        local okCount, count = pcall(GetNumQuestLeaderBoards, index)
        for i = 1, okCount and publicNumber(count) and count or 0 do
            local okBoard, text, _, finished = pcall(GetQuestLogLeaderBoard, i, index)
            if okBoard and ns.IsPublic(text) and type(text) == 'string' then
                list[#list + 1] = { text = text, finished = ns.IsPublic(finished) and (finished == true or finished == 1) }
            end
        end
    end
    return list
end

View.status = 'all'
View.character = false

-- The window is the Journal tab's (JournalView); this is the quest view and its status filter.
View.statusFilter = { width = 170, options = function() return statusChoices end, modes = { quests = true },
    get = function() return View.status end, set = function(value) View.status = value end }

View.modes = {
    { value = 'quests', label = 'Quests',
        note = 'Quests you accepted, turned in or abandoned, with what they gave and how long they took. A yellow question '
            .. 'mark is a quest of this character ready to turn in, a silver one still in progress: Status then shows the '
            .. 'objectives done, Time taken the time since accepting and Turn-in zone where it goes. Turned in counts the '
            .. 'hand-ins of the characters shown. Hover a row for the objectives, the giver and the rewards; click it to show '
            .. 'the turn-in place or the giver on the map.',
        columns = { { 'Quest', 0, 200, 'text' }, { 'Level', 205, 40, 'number' }, { 'Status', 250, 105, 'text' },
            { 'Turned in', 360, 55, 'number' }, { 'Experience', 420, 80, 'number' }, { 'Money', 505, 105, 'number' },
            { 'Time taken', 615, 80, 'number' }, { 'Turn-in zone', 700, 115, 'text' }, { 'Last activity', 820, 90, 'number' } },
        sortKey = 'questList', default = { column = 9, descending = true },
        rows = View.Rows, cells = View.Cells, sortValue = View.SortValue, tie = View.Tie,
        search = function(row)
            return string.lower(View.Name(row) .. ' ' .. row.questID .. ' ' .. (List.Zone(row.mapID) or '')
                .. ' ' .. (List.Zone(row.acceptMapID) or '') .. ' ' .. (row.giver and ns.QuestIncome.GiverName(row.giver) or '')
                .. ' ' .. (row.turnInName or ''))
        end,
        tooltip = View.Tooltip, footer = View.Footer, what = 'quests', click = View.Click,
        empty = 'No quests recorded yet.',
        nothing = 'No quest has this status.' },
}
View.store = { quests = 'questIncome' }

local function journal() return ns.JournalView and ns.JournalView.view end
function View.Show() if journal() then journal().Show({ 'quests' }) end end
function View.Refresh() if journal() then journal().Refresh() end end
