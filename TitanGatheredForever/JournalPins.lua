local _, ns = ...
-- Map pins from the journal: quest givers of quests in progress (gray question mark), at the place where the quest
-- was accepted, and the places where rare creatures were seen. They join the trainer and vendor pins (NpcSources.List) on the world map and the minimap. The switches
-- only hide them; recording goes on.
local Pins = {}
ns.JournalPins = Pins

local function realmStore(key)
    local realm = GetRealmName and GetRealmName()
    local store = ns.db and ns.db[key]
    local own = type(store) == 'table' and store[realm]
    return type(own) == 'table' and own or {}
end

-- The quest log changed: redraw the pins once the client has updated it (a burst of events draws once).
function Pins.Redraw()
    if Pins.pending then return end
    Pins.pending = true
    local function draw()
        Pins.pending = nil
        if ns.Map and ns.Map.Update then pcall(ns.Map.Update) end
        if ns.Minimap and ns.Minimap.Update then pcall(ns.Minimap.Update) end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0.5, draw) else draw() end
end

-- Quest pins come with the Quests module (TitanGatheredForever_Quests, since 0.6.12); rare creatures are the core's.
function Pins.QuestsLoaded() return ns.QuestsView ~= nil end

function Pins.Enabled()
    local settings = ns.settings or {}
    return (Pins.QuestsLoaded() and settings.mapQuestGivers ~= false) or settings.mapRareCreatures ~= false
        or (ns.Chests ~= nil and settings.mapChests ~= false)
end

local function highlighted(npcID) return ns.NpcSources and ns.NpcSources.IsHighlighted(npcID) end

-- A quest of this character that is in the quest log now. The quest log answers when it can; otherwise the record
-- (accepted and not yet turned in or abandoned) does.
function Pins.InProgress(questID)
    local api = C_QuestLog
    if api and api.IsOnQuest then
        local ok, on = pcall(api.IsOnQuest, questID)
        if ok and ns.IsPublic(on) and type(on) == 'boolean' then return on end
    end
    local realm = GetRealmName and GetRealmName()
    local store = ns.db and ns.db.questIncome
    local own = type(store) == 'table' and type(store[realm]) == 'table' and store[realm][ns.characterID]
    local entry = type(own) == 'table' and own[questID]
    return type(entry) == 'table' and entry.acceptedAt ~= nil
end

-- A quest in the log whose objectives are done: the game marks its turn-in with its own question mark, so the addon
-- draws none for it. Unknown (no answer from the client) counts as not done.
-- The quest log is asked first, because ReadyForTurnIn and IsComplete answered true on 1.60.1 for quests whose
-- objectives were not done: an objective that is not finished means not ready, and the complete flag of the quest's
-- log entry (the one the game's own quest log shows) decides when the entry can be read.
local function call(fn, ...)
    if type(fn) ~= 'function' then return nil end
    local ok, a, b, c, d, e, f, g = pcall(fn, ...)
    if not ok then return nil end
    return a, b, c, d, e, f, g
end

local function logIndex(api, questID)
    local index = call(GetQuestLogIndexByID, questID)
    if not (ns.IsPublic(index) and type(index) == 'number' and index > 0) then index = call(api.GetLogIndexForQuestID, questID) end
    if ns.IsPublic(index) and type(index) == 'number' and index > 0 then return index end
end

-- true when an objective is known to be unfinished
-- skipEvents: an event objective (an escort, Escort Therylune away from the Master's Glaive) stays unfinished in the
-- 1.60.1 client after it is done, so it does not count against a log entry marked complete.
local function unfinished(api, questID, index, skipEvents)
    local objectives = call(api.GetQuestObjectives, questID)
    if ns.IsPublic(objectives) and type(objectives) == 'table' then
        for _, objective in ipairs(objectives) do
            if type(objective) == 'table' and ns.IsPublic(objective.finished) and objective.finished == false
                and not (skipEvents and objective.type == 'event') then return true end
        end
    end
    if index then
        local count = call(GetNumQuestLeaderBoards, index)
        for i = 1, ns.IsPublic(count) and type(count) == 'number' and count or 0 do
            local _, kind, finished = call(GetQuestLogLeaderBoard, i, index)
            if ns.IsPublic(finished) and (finished == false or finished == nil or finished == 0)
                and not (skipEvents and kind == 'event') then return true end
        end
    end
    return false
end

-- the complete flag of the log entry: true, false, or nil when the entry cannot be read
local function logComplete(api, index)
    if not index then return nil end
    if type(GetQuestLogTitle) == 'function' then
        -- title, level, suggestedGroup, isHeader, isCollapsed, isComplete (1 done, -1 failed, nil), frequency, questID
        local title, _, _, isHeader, _, isComplete = call(GetQuestLogTitle, index)
        if ns.IsPublic(title) and title ~= nil and not isHeader then
            return ns.IsPublic(isComplete) and (isComplete == 1 or isComplete == true) or false
        end
    end
    local info = call(api.GetInfo, index)
    if ns.IsPublic(info) and type(info) == 'table' and not info.isHeader and info.isComplete ~= nil then
        return ns.IsPublic(info.isComplete) and (info.isComplete == 1 or info.isComplete == true) or false
    end
    return nil
end

function Pins.Ready(questID)
    local api = C_QuestLog
    if not api then return false end
    local index = logIndex(api, questID)
    local complete = logComplete(api, index)
    if unfinished(api, questID, index, complete == true) then return false end
    if complete ~= nil then return complete end
    for _, name in ipairs({ 'ReadyForTurnIn', 'IsComplete' }) do
        if api[name] then
            local ok, done = pcall(api[name], questID)
            if ok and ns.IsPublic(done) and done == true then return true end
        end
    end
    return false
end

-- In progress and not yet ready to turn in: the quests that get a pin.
function Pins.Pending(questID) return Pins.InProgress(questID) and not Pins.Ready(questID) end

local function openQuests(giver)
    local open = 0
    for questID in pairs(type(giver.quests) == 'table' and giver.quests or {}) do
        if type(questID) == 'number' and Pins.Pending(questID) then open = open + 1 end
    end
    return open
end

-- QUEST_LOG_UPDATE comes often: the pins are redrawn only when a quest of this character entered, left or finished
-- its objectives since the last look.
function Pins.LogChanged()
    local realm = GetRealmName and GetRealmName()
    local store = ns.db and ns.db.questIncome
    local own = type(store) == 'table' and type(store[realm]) == 'table' and store[realm][ns.characterID]
    local ids = {}
    for questID, entry in pairs(type(own) == 'table' and own or {}) do
        if type(questID) == 'number' and type(entry) == 'table' and entry.acceptedAt then ids[#ids + 1] = questID end
    end
    table.sort(ids)
    local parts = {}
    for _, questID in ipairs(ids) do parts[#parts + 1] = questID .. (Pins.Pending(questID) and 'p' or 'd') end
    local signature = table.concat(parts, ',')
    if signature ~= Pins.signature then
        local first = Pins.signature == nil
        Pins.signature = signature
        if not first then
            Pins.Redraw()
            if ns.QuestsView and ns.QuestsView.Refresh then ns.QuestsView.Refresh() end
        end
    end
end

-- A quest giver gets a pin only while this character has a quest from them in progress with objectives still open
-- (a finished quest has the game's own question mark at its turn-in): the game's silver question mark
-- with a drop shadow (PinStyle.Badge). The yellow exclamation mark is the game's own sign of a quest that can be taken: the addon never
-- draws it, because it cannot know which quests are still available. A giver shown from the Quests list
-- (highlighted) whose quests are all done gets a plain note icon.
-- The giver of a quest clicked in the Quests list shows the mark of that quest's state, as the list does.
Pins.FOCUS_KINDS = { ready = 'QuestGiverReady', open = 'QuestGiver', completed = 'QuestGiverDone', abandoned = 'QuestGiverAbandoned' }
function Pins.IsQuestKind(kind) return type(kind) == 'string' and (kind:find('^QuestGiver') or kind:find('^QuestTurnIn')) ~= nil end

-- The quests of this character in progress: the recorded ones (accepted while the addon ran) and every quest of the
-- game's quest log, so a quest accepted before the addon recorded it, or one of WoW Forever's own, is included.
function Pins.OwnQuests()
    local ids = {}
    local realm = GetRealmName and GetRealmName()
    local store = ns.db and ns.db.questIncome
    local own = type(store) == 'table' and type(store[realm]) == 'table' and store[realm][ns.characterID]
    for questID, entry in pairs(type(own) == 'table' and own or {}) do
        if type(questID) == 'number' and type(entry) == 'table' and entry.acceptedAt then ids[questID] = true end
    end
    local log = ns.QuestTracker
    if log and log.LogCount and log.LogEntry then
        for index = 1, log.LogCount() do
            local e = log.LogEntry(index)
            if e and not e.header and not e.hidden and e.questID then ids[e.questID] = true end
        end
    end
    return ids
end

function Pins.List(mapID)
    local result, settings = {}, ns.settings or {}
    local quests = Pins.QuestsLoaded()
    for npcID, giver in pairs(quests and realmStore('questGivers') or {}) do
        if type(giver) == 'table' and giver.mapID == mapID and type(giver.x) == 'number' and type(giver.y) == 'number' then
            local open = openQuests(giver)
            local kind
            local focus = Pins.focus
            if focus and focus.npcID == npcID and highlighted(npcID) and Pins.FOCUS_KINDS[focus.status] then
                kind = Pins.FOCUS_KINDS[focus.status]
            elseif open > 0 and (settings.mapQuestGivers ~= false or highlighted(npcID)) then kind = 'QuestGiver'
            elseif highlighted(npcID) then kind = 'QuestGiverPast' end
            if kind then
                result[#result + 1] = { kind = kind, npcID = npcID, mapID = mapID, x = giver.x, y = giver.y, open = open }
            end
        end
    end
    -- the place where a quest of this character is turned in: for every quest ready to turn in whose place is known,
    -- and for the quest clicked in the Quests list. It replaces the giver pin of the same NPC.
    local turnIns = {}
    local function addTurnIn(questID, target, ready)
        if type(target) ~= 'table' or target.mapID ~= mapID or type(target.x) ~= 'number' or type(target.y) ~= 'number' then return end
        local key = target.npcID or -questID
        local node = turnIns[key]
        if not node then
            node = { kind = ready and 'QuestTurnIn' or 'QuestTurnInOpen', npcID = key, mapID = mapID, x = target.x, y = target.y,
                name = target.name, quests = {} }
            turnIns[key] = node
        elseif ready then node.kind = 'QuestTurnIn' end
        node.quests[questID] = true
    end
    local focus = Pins.focus
    if quests and focus and focus.target and highlighted(focus.npcID) then addTurnIn(focus.questID, focus.target, focus.status == 'ready') end
    if quests and settings.mapQuestGivers ~= false and ns.QuestIncome and ns.QuestIncome.TurnInTarget then
        for questID in pairs(Pins.OwnQuests()) do
            if Pins.InProgress(questID) and Pins.Ready(questID) then
                addTurnIn(questID, ns.QuestIncome.TurnInTarget(questID), true)
            end
        end
    end
    if next(turnIns) then
        local kept = {}
        for _, node in ipairs(result) do if not turnIns[node.npcID] then kept[#kept + 1] = node end end
        result = kept
        for _, node in pairs(turnIns) do result[#result + 1] = node end
    end
    for npcID, rare in pairs(realmStore('rares')) do
        if type(rare) == 'table' and type(rare.spots) == 'table' and (settings.mapRareCreatures ~= false or highlighted(npcID)) then
            for _, spot in ipairs(rare.spots) do
                if spot.mapID == mapID and type(spot.x) == 'number' and type(spot.y) == 'number' then
                    result[#result + 1] = { kind = 'RareCreature', npcID = npcID, mapID = mapID, x = spot.x, y = spot.y,
                        lastSeen = spot.at, count = spot.count }
                end
            end
        end
    end
    -- Chests and objects opened: one pin per object and spot, from every character of the realm; the npcID is the
    -- negative object ID, so the Chests view can mark its pins like an NPC's.
    if ns.Chests then
        for _, spot in ipairs(ns.Chests.Spots(GetRealmName and GetRealmName(), mapID)) do
            local npcID = -spot.objectID
            if settings.mapChests ~= false or highlighted(npcID) then
                result[#result + 1] = { kind = 'Chest', npcID = npcID, objectID = spot.objectID, mapID = mapID, x = spot.x,
                    y = spot.y, count = spot.count, lastSeen = spot.lastSeen, name = spot.name, requires = spot.requires,
                    entry = spot.entry }
            end
        end
    end
    table.sort(result, function(a, b)
        if a.kind ~= b.kind then return a.kind < b.kind end
        if a.npcID ~= b.npcID then return a.npcID < b.npcID end
        return a.x < b.x
    end)
    return result
end

local statusLabels = { completed = 'Completed', open = 'In progress', abandoned = 'Abandoned or failed' }

local function questStatus(questID)
    if Pins.InProgress(questID) then return Pins.Ready(questID) and 'Ready to turn in' or statusLabels.open end
    local realm = GetRealmName and GetRealmName()
    local store = ns.db and ns.db.questIncome
    local own = type(store) == 'table' and type(store[realm]) == 'table' and store[realm][ns.characterID]
    local entry = type(own) == 'table' and own[questID]
    if type(entry) ~= 'table' then return 'Not taken by this character' end
    if (entry.turnIns or 0) > 0 then return statusLabels.completed end
    if (entry.abandons or 0) > 0 then return statusLabels.abandoned end
    return 'n/a'
end

function Pins.FillTooltip(tip, node)
    local Style = ns.Style
    local small = Style.Small or function() end
    if node.kind == 'Chest' then
        tip:AddLine(Style.Text(Style.gold, node.name or ('Object ' .. node.objectID)))
        tip:AddLine(Style.Label('Opened chest or object'))
        tip:AddDoubleLine(Style.Label('Opened'), Style.Value(node.count or 1) .. Style.Label((node.count or 1) == 1 and ' time' or ' times')); small(tip)
        local entry = node.entry or {}
        if node.requires then tip:AddDoubleLine(Style.Label('Lock requires'), Style.Value(node.requires) .. Style.Label(' Lockpicking')); small(tip) end
        if entry.lockpick and entry.skill then
            tip:AddDoubleLine(Style.Label('Picked at Lockpicking'), Style.Value(entry.skill)); small(tip)
        end
        if node.lastSeen and date then
            tip:AddDoubleLine(Style.Label('Last opened'), Style.Date(date('%Y-%m-%d %H:%M', node.lastSeen))); small(tip)
        end
        return
    end
    if node.kind == 'QuestTurnIn' or node.kind == 'QuestTurnInOpen' then
        tip:AddLine(Style.Text(Style.gold, node.name or 'Quest turn-in'))
        tip:AddLine(Style.Label('Turn in here'))
        local ids = {}
        for questID in pairs(node.quests or {}) do if type(questID) == 'number' then ids[#ids + 1] = questID end end
        table.sort(ids)
        for _, questID in ipairs(ids) do
            local title = ns.QuestsView and ns.QuestsView.Title(questID) or nil
            tip:AddDoubleLine(Style.Value(title or ('Quest ' .. questID)), Style.Label(questStatus(questID)))
            small(tip)
        end
        Style.Note(tip, Style.Label('From an earlier turn-in, the way point or the NPC named in the quest log text.'))
        return
    end
    if Pins.IsQuestKind(node.kind) then
        local giver = realmStore('questGivers')[node.npcID] or {}
        tip:AddLine(Style.Text(Style.gold, giver.name or ('Creature ' .. node.npcID)))
        local lines = { QuestGiver = 'Gave you a quest that is in progress', QuestGiverReady = 'Gave you a quest that is ready to turn in',
            QuestGiverDone = 'Gave you a quest you completed', QuestGiverAbandoned = 'Gave you a quest you abandoned' }
        tip:AddLine(Style.Label(lines[node.kind] or 'Quest giver'))
        -- Quests in progress first, then the others, each by ID.
        local quests = {}
        for questID in pairs(type(giver.quests) == 'table' and giver.quests or {}) do
            if type(questID) == 'number' then quests[#quests + 1] = { id = questID, open = Pins.Pending(questID) } end
        end
        table.sort(quests, function(a, b)
            if a.open ~= b.open then return a.open end
            return a.id < b.id
        end)
        for index = 1, math.min(10, #quests) do
            local questID = quests[index].id
            local title = ns.QuestsView and ns.QuestsView.Title(questID) or ('Quest ' .. questID)
            tip:AddDoubleLine(Style.Value(title or ('Quest ' .. questID)), Style.Label(questStatus(questID)))
            small(tip)
        end
        if #quests > 10 then Style.Note(tip, Style.Label('And ') .. Style.Value(#quests - 10) .. Style.Label(' more.')) end
        Style.Note(tip, Style.Label('Recorded where you accepted a quest from this character. Quests that can still be '
            .. 'taken are shown by the game itself.'))
        return
    end
    local rare = realmStore('rares')[node.npcID] or {}
    tip:AddLine(Style.Text(Style.violet, rare.name or ('Creature ' .. node.npcID)))
    tip:AddLine(Style.Label(rare.classification == 'rareelite' and 'Rare elite creature' or 'Rare creature'))
    if rare.level then tip:AddDoubleLine(Style.Label('Level seen'), Style.Value(rare.level)); small(tip) end
    tip:AddDoubleLine(Style.Label('Seen'), Style.Value(rare.sightings or 0) .. Style.Label(' times')); small(tip)
    if node.count then tip:AddDoubleLine(Style.Label('Seen here'), Style.Value(node.count) .. Style.Label(' times')); small(tip) end
    if node.lastSeen and date then
        tip:AddDoubleLine(Style.Label('Last seen here'), Style.Date(date('%Y-%m-%d %H:%M', node.lastSeen))); small(tip)
    end
    Style.Note(tip, Style.Label('Recorded near your position when the creature came into view.'))
end
