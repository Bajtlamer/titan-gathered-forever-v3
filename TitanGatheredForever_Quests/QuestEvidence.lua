-- Part of the Quests module (TitanGatheredForever_Quests): it runs on the shared core namespace, so switching the
-- module off in the AddOns list switches the quest features off and keeps the saved data.
local ns = TitanGatheredForever or select(2, ...)
-- Who takes a quest back, weighed from several sources instead of the first one that answers. Each source names
-- candidate NPCs; a source is trusted as much as it was right before (measured at every turn-in against the NPC
-- that really took the quest), agreeing sources add up, and a disagreement is kept and shown, never dropped.
-- Only observations and the source records are saved; the best answer is worked out from them when asked.
local Ev = {}
ns.QuestEvidence = Ev

-- seen: the NPC of the reward window at a turn-in. listed: an NPC that listed the quest among its active quests
-- (gossip or greeting) or opened its progress window. database: the Classic quest database. log: a known NPC named
-- in the quest log text.
Ev.ORDER = { 'seen', 'listed', 'database', 'log' }
-- Trust of a source before it has a record, and how many turn-ins that guess weighs.
Ev.PRIOR = { seen = 0.99, listed = 0.9, database = 0.8, log = 0.6 }
Ev.PRIOR_WEIGHT = 5
-- A listing made this close to the turn-in is the same visit, so it does not count as a prediction.
Ev.SAME_VISIT = 300
Ev.LABELS = { seen = 'Seen at a turn-in', listed = 'Listed by the NPC', database = 'Classic quest database',
    log = 'Named in the quest text' }
-- Older callers read target.source.
local LEGACY = { seen = 'learned', listed = 'listed', database = 'database', log = 'log' }

local function realmTable(key) return ns.QuestIncome.RealmTable(key) end
local function now() return time and time() or 0 end

local function integer(value)
    return type(value) == 'number' and value >= 0 and value < math.huge and value == math.floor(value)
end

local function scores()
    if not ns.db then return {} end
    if type(ns.db.questSourceScore) ~= 'table' then ns.db.questSourceScore = {} end
    return ns.db.questSourceScore
end

-- NPCs seen taking each quest, from the realm's recorded turn-ins: { [questID] = { [npcID] = name } }.
local seenCache
local function seenEnders()
    if seenCache then return seenCache end
    seenCache = {}
    for npcID, entry in pairs(realmTable('questEnders') or {}) do
        if type(entry) == 'table' and type(entry.quests) == 'table' then
            for questID in pairs(entry.quests) do
                seenCache[questID] = seenCache[questID] or {}
                seenCache[questID][npcID] = entry.name or true
            end
        end
    end
    local name = GetRealmName and GetRealmName()
    local characters = ns.db and type(ns.db.questIncome) == 'table' and ns.db.questIncome[name]
    for _, quests in pairs(type(characters) == 'table' and characters or {}) do
        for questID, entry in pairs(type(quests) == 'table' and quests or {}) do
            if type(entry) == 'table' and type(entry.turnInNpc) == 'number' then
                seenCache[questID] = seenCache[questID] or {}
                if seenCache[questID][entry.turnInNpc] == nil then seenCache[questID][entry.turnInNpc] = entry.turnInName or true end
            end
        end
    end
    return seenCache
end

function Ev.Invalidate() seenCache = nil end

local function takers(questID)
    local quest = ns.QuestSeed and ns.QuestSeed.quests and ns.QuestSeed.quests[questID]
    return type(quest) == 'table' and type(quest[4]) == 'table' and quest[4] or nil
end

-- The record of a source: right and checked. The database is measured over all recorded turn-ins every time (its
-- answer never changes); the other sources are counted at each turn-in, from what they said before it.
function Ev.Record(source)
    if source == 'database' then
        local checked, right = 0, 0
        for questID, npcs in pairs(seenEnders()) do
            local list = takers(questID)
            if list then
                checked = checked + 1
                for _, id in ipairs(list) do if npcs[id] then right = right + 1; break end end
            end
        end
        return right, checked
    end
    local record = scores()[source]
    if type(record) == 'table' and integer(record.right) and integer(record.checked) then return record.right, record.checked end
    return 0, 0
end

function Ev.Trust(source)
    if source == 'seen' then return Ev.PRIOR.seen end
    local right, checked = Ev.Record(source)
    return (right + Ev.PRIOR[source] * Ev.PRIOR_WEIGHT) / (checked + Ev.PRIOR_WEIGHT)
end

-- Candidates of every source: { [npcID] = { npcID, name, sources = { [source] = true } } }.
function Ev.Candidates(questID, before)
    local list = {}
    local function add(npcID, name, source)
        if type(npcID) ~= 'number' then return end
        local c = list[npcID]
        if not c then c = { npcID = npcID, sources = {} }; list[npcID] = c end
        if type(name) == 'string' and not c.name then c.name = name end
        c.sources[source] = true
    end
    for npcID, name in pairs(seenEnders()[questID] or {}) do add(npcID, name, 'seen') end
    for npcID, entry in pairs(realmTable('questListed') or {}) do
        local at = type(entry) == 'table' and type(entry.quests) == 'table' and entry.quests[questID]
        if at and (not before or (type(at) == 'number' and at < before)) then add(npcID, entry.name, 'listed') end
    end
    local places = ns.QuestSeed and ns.QuestSeed.places or {}
    for _, id in ipairs(takers(questID) or {}) do add(id, type(places[id]) == 'table' and places[id].n, 'database') end
    local Q = ns.QuestIncome
    if Q.LogIndex(questID) then
        local description, objectives = Q.LogText(questID)
        local named = Q.NameIn(objectives) or Q.NameIn(description)
        if named then add(named.npcID, named.name, 'log') end
    end
    return list
end

-- What each source other than a turn-in says, kept at the reward window to be checked against the real NPC.
function Ev.Predictions(questID)
    local predicted = {}
    for npcID, c in pairs(Ev.Candidates(questID, now() - Ev.SAME_VISIT)) do
        for source in pairs(c.sources) do
            if source ~= 'seen' and source ~= 'database' then
                predicted[source] = predicted[source] or {}
                predicted[source][npcID] = true
            end
        end
    end
    return predicted
end

-- A turn-in to npc: each source that named someone is counted right or wrong.
function Ev.Learn(questID, npc)
    Ev.Invalidate()
    local predicted = type(npc) == 'table' and npc.predicted
    if type(predicted) ~= 'table' then return end
    local all = scores()
    for source, npcs in pairs(predicted) do
        if Ev.PRIOR[source] and source ~= 'seen' and source ~= 'database' then
            local record = all[source]
            if type(record) ~= 'table' or not integer(record.right) or not integer(record.checked) then
                record = { right = 0, checked = 0 }; all[source] = record
            end
            record.checked = record.checked + 1
            if npcs[npc.npcID] then record.right = record.right + 1 end
        end
    end
end

local function confidence(sources)
    local miss = 1
    for source in pairs(sources) do miss = miss * (1 - Ev.Trust(source)) end
    return 1 - miss
end

local function primary(sources)
    for _, source in ipairs(Ev.ORDER) do if sources[source] then return source end end
end

local function ordered(sources)
    local list = {}
    for _, source in ipairs(Ev.ORDER) do if sources[source] then list[#list + 1] = source end end
    return list
end

-- The quality of the best candidate: confirmed (seen at a turn-in, or two sources agreeing with high confidence),
-- likely, estimate; conflict when another NPC is about as credible and nobody saw the turn-in.
function Ev.Quality(best, second)
    local count = #ordered(best.sources)
    local quality = 'estimate'
    if best.sources.seen or (count >= 2 and best.confidence >= 0.97) then quality = 'confirmed'
    elseif best.confidence >= 0.75 then quality = 'likely' end
    local conflict = not best.sources.seen and second ~= nil and second.confidence >= 0.5
    return quality, conflict
end

-- The best turn-in NPC and its place, or nil when no source names one. The place is the one the addon recorded for
-- that NPC, else its Classic spawn, else the client's way point. Fields: npcID, name, mapID, x, y, source (the
-- strongest source, in the older names), sources (all of them, strongest first), confidence, quality, conflict,
-- others (the other candidates), confirmed (the place was recorded by the addon), object (a game object).
function Ev.Best(questID)
    local list = {}
    for _, c in pairs(Ev.Candidates(questID)) do
        c.confidence = confidence(c.sources)
        list[#list + 1] = c
    end
    table.sort(list, function(a, b)
        if a.confidence ~= b.confidence then return a.confidence > b.confidence end
        return a.npcID < b.npcID
    end)
    local Q = ns.QuestIncome
    local inLog = Q.LogIndex(questID) ~= nil
    local best = list[1]
    if not best then
        return inLog and Q.Waypoint(questID) or nil
    end
    local quality, conflict = Ev.Quality(best, list[2])
    local target = { npcID = best.npcID, name = best.name, source = LEGACY[primary(best.sources)], sources = ordered(best.sources),
        confidence = best.confidence, quality = quality, conflict = conflict, object = best.npcID < 0, others = {} }
    for i = 2, #list do
        target.others[#target.others + 1] = { npcID = list[i].npcID, name = list[i].name, sources = ordered(list[i].sources),
            confidence = list[i].confidence }
    end
    local name, mapID, x, y = Q.NpcSpot(best.npcID)
    if mapID then
        target.mapID, target.x, target.y, target.confirmed = mapID, x, y, true
    else
        local seedName, seedMap, sx, sy = Q.SeedPlace(best.npcID)
        name = name or seedName
        target.mapID, target.x, target.y, target.confirmed = seedMap, sx, sy, false
    end
    target.name = target.name or name
    -- the client's own way point is the better place unless the turn-in was seen
    if inLog and quality ~= 'confirmed' then
        local waypoint = Q.Waypoint(questID)
        if waypoint then target.mapID, target.x, target.y, target.source = waypoint.mapID, waypoint.x, waypoint.y, 'waypoint' end
    end
    return target
end

-- GOSSIP_SHOW, QUEST_GREETING and QUEST_PROGRESS: the quests an NPC takes back. The active quests an NPC lists, and
-- the progress window it opens, are those it ends. Saved per realm (questListed) with the time and the place.
function Ev.Listed(event)
    local unit = event == 'QUEST_PROGRESS' and 'questnpc' or 'npc'
    local ok, guid = pcall(UnitGUID, unit)
    local npcID = ok and ns.Kills and ns.Kills.NpcID(guid)
    if not npcID then return end
    local okName, name = pcall(UnitName, unit)
    if not okName or not ns.IsPublic(name) or type(name) ~= 'string' or name == '' then return end
    local ids = {}
    local function add(id) if ns.IsPublic(id) and integer(id) and id > 0 then ids[#ids + 1] = id end end
    if event == 'QUEST_PROGRESS' then
        if GetQuestID then local okID, id = pcall(GetQuestID); if okID then add(id) end end
    elseif event == 'GOSSIP_SHOW' then
        local getter = C_GossipInfo and C_GossipInfo.GetActiveQuests
        local okList, list = false, nil
        if type(getter) == 'function' then okList, list = pcall(getter) end
        if okList and ns.IsPublic(list) and type(list) == 'table' then
            for _, info in ipairs(list) do if type(info) == 'table' then add(info.questID) end end
        end
    else
        local okCount, count = false, nil
        if type(GetNumActiveQuests) == 'function' then okCount, count = pcall(GetNumActiveQuests) end
        if okCount and ns.IsPublic(count) and integer(count) and type(GetActiveQuestID) == 'function' then
            for i = 1, count do local okID, id = pcall(GetActiveQuestID, i); if okID then add(id) end end
        end
    end
    if #ids == 0 then return end
    local listed = realmTable('questListed')
    if not listed then return end
    local entry = listed[npcID]
    if type(entry) ~= 'table' then entry = { quests = {} }; listed[npcID] = entry end
    if type(entry.quests) ~= 'table' then entry.quests = {} end
    entry.name, entry.lastAt = name, now()
    for _, id in ipairs(ids) do
        if type(entry.quests[id]) ~= 'number' then entry.quests[id] = now() end   -- the first time counts for predictions
    end
    if ns.ListWindow then
        local mapID, x, y = ns.ListWindow.PlayerSpot()
        if mapID and x then entry.mapID, entry.x, entry.y = mapID, x, y end
    end
    if ns.JournalPins then ns.JournalPins.Redraw() end
end

