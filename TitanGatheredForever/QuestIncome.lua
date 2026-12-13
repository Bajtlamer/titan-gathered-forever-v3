local _, ns = ...
local Quest = {}
ns.QuestIncome = Quest

local function integer(value)
    return type(value) == 'number' and value >= 0 and value < math.huge and value == math.floor(value)
end

local function publicInteger(value)
    return ns.IsPublic(value) and integer(value)
end

function Quest.Total(store, realm, character)
    local characters = type(store) == 'table' and store[realm]
    local copper, turnIns = 0, 0
    if type(characters) ~= 'table' then return end
    for id, quests in pairs(characters) do
        if (character == nil or id == character) and type(quests) == 'table' then
            for _, entry in pairs(quests) do
                if type(entry) == 'table' and integer(entry.copper) and integer(entry.turnIns) then
                    copper, turnIns = copper + entry.copper, turnIns + entry.turnIns
                end
            end
        end
    end
    if turnIns > 0 then return copper, turnIns end
end

local function store()
    local realm, character = GetRealmName and GetRealmName(), ns.characterID
    if not ns.IsPublic(realm) or type(realm) ~= 'string' or not ns.IsPublic(character) or not character or not ns.db then return end
    local quests = ns.db.questIncome
    if type(quests) ~= 'table' then quests = {}; ns.db.questIncome = quests end
    local characters = quests[realm]
    if type(characters) ~= 'table' then characters = {}; quests[realm] = characters end
    local own = characters[character]
    if type(own) ~= 'table' then own = {}; characters[character] = own end
    return own
end

-- The entry of one quest. copper and turnIns are always integers, so Total and older versions keep reading it; an
-- entry made when a quest was accepted has no turn-in yet.
local function entryOf(questID)
    local quests = store()
    if not quests then return end
    local entry = quests[questID]
    if type(entry) ~= 'table' or not integer(entry.copper) or not integer(entry.turnIns) then
        entry = { copper = 0, turnIns = 0 }
        quests[questID] = entry
    end
    return entry
end
Quest.Entry = entryOf

local function playerMap()
    local ok, mapID = pcall(function() return C_Map and C_Map.GetBestMapForUnit('player') end)
    if ok and publicInteger(mapID) and mapID > 0 then return mapID end
end
Quest.PlayerMap = playerMap

-- QUEST_TURNED_IN carries the awarded experience and money. A repeatable quest can legitimately send this event again.
-- Unreadable experience stays unknown (xpTurnIns counts the turn-ins whose experience is known).
function Quest.TurnedIn(questID, copper, xp)
    if not publicInteger(questID) or questID == 0 or not publicInteger(copper) then return end
    if copper > 0 then
        ns.VendorSales.ExcludeWalletChanges()
        ns.LootIncome.ExcludeWalletChanges()
    end
    if ns.Kills then ns.Kills.QuestExperience(xp) end
    local entry = entryOf(questID)
    if not entry then return end
    local at = time()
    entry.copper, entry.turnIns, entry.lastAt = entry.copper + copper, entry.turnIns + 1, at
    if copper > 0 and ns.Daily then ns.Daily.Income('quest', copper) end
    entry.firstAt = integer(entry.firstAt) and entry.firstAt or at
    if publicInteger(xp) then
        entry.xp = (integer(entry.xp) and entry.xp or 0) + xp
        entry.xpTurnIns = (integer(entry.xpTurnIns) and entry.xpTurnIns or 0) + 1
    end
    entry.mapID = playerMap()
    if integer(entry.acceptedAt) and at >= entry.acceptedAt then
        entry.timeTotal = (integer(entry.timeTotal) and entry.timeTotal or 0) + (at - entry.acceptedAt)
        entry.timed = (integer(entry.timed) and entry.timed or 0) + 1
    end
    entry.acceptedAt = nil
    local npc = Quest.pendingTurnIn
    if npc and (npc.questID == questID or npc.questID == nil) and (GetTime() - npc.at) < 600 then
        entry.turnInNpc, entry.turnInName = npc.npcID, npc.name
        Quest.RecordEnder(npc, questID)
        if ns.QuestEvidence then ns.QuestEvidence.Learn(questID, npc) end
    end
    Quest.pendingTurnIn = nil
    local reward = Quest.pendingReward
    if reward and reward.questID == questID then
        if type(entry.rewards) ~= 'table' then entry.rewards = {} end
        for itemID, quantity in pairs(reward.items) do
            entry.rewards[itemID] = (integer(entry.rewards[itemID]) and entry.rewards[itemID] or 0) + quantity
        end
        if reward.choice then entry.chosen = reward.choice end
    end
    Quest.pendingReward = nil
    if ns.Journal then ns.Journal.Count('quests') end
    if ns.JournalPins then ns.JournalPins.Redraw() end
    if ns.EconomyView then ns.EconomyView.Refresh() end
    if ns.QuestsView then ns.QuestsView.Refresh() end
end

-- The game knows which quests are in the log, not when they were taken or where.
function Quest.Accepted(questID)
    if not publicInteger(questID) or questID == 0 then return end
    local entry = entryOf(questID)
    if not entry then return end
    entry.acceptedAt, entry.acceptMapID = time(), playerMap()
    entry.accepts = (integer(entry.accepts) and entry.accepts or 0) + 1
    local giver = Quest.pendingGiver
    if giver and (giver.questID == questID or giver.questID == nil) and (GetTime() - giver.at) < 600 then
        entry.giver = giver.npcID
        Quest.RecordGiver(giver, questID)
    end
    Quest.pendingGiver = nil
    if ns.JournalPins then ns.JournalPins.Redraw() end
    if ns.QuestsView then ns.QuestsView.Refresh() end
end

-- A quest left the log. A turn-in clears acceptedAt first; when the client sends the removal before the turn-in, the
-- check waits a moment, and a quest that is still open then was abandoned (or failed).
function Quest.Removed(questID, replay)
    if not publicInteger(questID) or questID == 0 or (ns.IsPublic(replay) and replay == true) then return end
    if ns.JournalPins then ns.JournalPins.Redraw() end
    local quests = store()
    local entry = quests and quests[questID]
    if type(entry) ~= 'table' or not integer(entry.acceptedAt) then return end
    local accepted, turnIns, removedAt = entry.acceptedAt, entry.turnIns, time()
    local npc = Quest.pendingTurnIn
    local function unchanged() return entry.acceptedAt == accepted and entry.turnIns == turnIns end
    local function decide()
        if not unchanged() then return end
        -- QUEST_TURNED_IN can come a minute after the removal on WoW Forever, or not at all: a quest the game marks
        -- as completed was turned in, so it waits for the event and counts the turn-in without amounts if none comes
        if Quest.FlaggedCompleted(questID) == true then
            local function late()
                if unchanged() then Quest.SilentTurnIn(questID, entry, removedAt, npc) end
            end
            if C_Timer and C_Timer.After then C_Timer.After(Quest.LATE_TURN_IN, late) else late() end
            return
        end
        entry.acceptedAt = nil
        entry.abandons = (integer(entry.abandons) and entry.abandons or 0) + 1
        entry.abandonedAt = removedAt
        if ns.QuestsView then ns.QuestsView.Refresh() end
    end
    if C_Timer and C_Timer.After then C_Timer.After(1, decide) else decide() end
end

-- Seconds to wait for a late QUEST_TURNED_IN after a removal the game marks as completed.
Quest.LATE_TURN_IN = 90

-- Whether the game marks the quest as completed by this character: true, false, or nil when it cannot say.
function Quest.FlaggedCompleted(questID)
    local fn = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted
    if type(fn) ~= 'function' then return nil end
    local ok, done = pcall(fn, questID)
    if ok and ns.IsPublic(done) and type(done) == 'boolean' then return done end
end

-- A turn-in without QUEST_TURNED_IN: counted with the time taken and the NPC, but its experience and money stay
-- unknown (untracked counts these turn-ins, so the Quests list does not show None for their money).
function Quest.SilentTurnIn(questID, entry, at, npc)
    entry.turnIns, entry.lastAt = entry.turnIns + 1, at
    entry.untracked = (integer(entry.untracked) and entry.untracked or 0) + 1
    entry.firstAt = integer(entry.firstAt) and entry.firstAt or at
    if integer(entry.acceptedAt) and at >= entry.acceptedAt then
        entry.timeTotal = (integer(entry.timeTotal) and entry.timeTotal or 0) + (at - entry.acceptedAt)
        entry.timed = (integer(entry.timed) and entry.timed or 0) + 1
    end
    entry.acceptedAt = nil
    if npc and (npc.questID == questID or npc.questID == nil) and (GetTime() - npc.at) < 600 then
        entry.turnInNpc, entry.turnInName, entry.mapID = npc.npcID, npc.name, npc.mapID
        Quest.RecordEnder(npc, questID)
        if ns.QuestEvidence then ns.QuestEvidence.Learn(questID, npc) end
    end
    if ns.Journal then ns.Journal.Count('quests') end
    if ns.JournalPins then ns.JournalPins.Redraw() end
    if ns.QuestsView then ns.QuestsView.Refresh() end
end

-- Earlier versions waited only a second for QUEST_TURNED_IN and recorded a late turn-in as abandoned. Once per
-- character: a quest recorded only as abandoned that the game marks as completed is turned into a turn-in without
-- amounts (repaired counts them). A quest still marked open that is no longer in the log is decided the same way.
function Quest.Repair()
    local quests = store()
    if not quests or Quest.repaired then return end
    local count = type(GetNumQuestLogEntries) == 'function' and select(2, pcall(GetNumQuestLogEntries))
    if not (ns.IsPublic(count) and type(count) == 'number' and count > 0) then return end   -- the log is not read yet
    Quest.repaired = true
    local changed = false
    for questID, entry in pairs(quests) do
        if type(questID) == 'number' and type(entry) == 'table' and integer(entry.turnIns) then
            if integer(entry.acceptedAt) and not Quest.LogIndex(questID) then
                local done = Quest.FlaggedCompleted(questID)
                if done == true then
                    Quest.SilentTurnIn(questID, entry, entry.acceptedAt, nil); changed = true
                elseif done == false then
                    entry.acceptedAt = nil
                    entry.abandons = (integer(entry.abandons) and entry.abandons or 0) + 1
                    entry.abandonedAt = time(); changed = true
                end
            elseif entry.turnIns == 0 and integer(entry.abandons) and entry.abandons > 0 and not integer(entry.acceptedAt)
                and not entry.repaired and Quest.FlaggedCompleted(questID) == true then
                entry.abandons = entry.abandons - 1
                if entry.abandons == 0 then entry.abandons = nil end
                entry.turnIns, entry.repaired = 1, true
                entry.untracked = (integer(entry.untracked) and entry.untracked or 0) + 1
                entry.lastAt = integer(entry.abandonedAt) and entry.abandonedAt or nil
                entry.firstAt = entry.firstAt or entry.lastAt
                if not entry.abandons then entry.abandonedAt = nil end
                changed = true
            end
        end
    end
    if changed and ns.QuestsView then ns.QuestsView.Refresh() end
end

-- The NPC of the open quest window: its creature ID and name, and the player's position (next to it).
local function questNpc()
    local ok, guid = pcall(UnitGUID, 'questnpc')
    local npcID = ok and ns.Kills and ns.Kills.NpcID(guid)
    if not npcID then return end
    local okName, name = pcall(UnitName, 'questnpc')
    if not okName or not ns.IsPublic(name) or type(name) ~= 'string' or name == '' then return end
    local questID
    if GetQuestID then
        local okID, id = pcall(GetQuestID)
        if okID and publicInteger(id) and id > 0 then questID = id end
    end
    return { npcID = npcID, name = name, questID = questID, at = GetTime() }
end

-- QUEST_DETAIL: a quest offered by an NPC. Remembered until it is accepted.
function Quest.Detail()
    local npc = questNpc()
    if npc and ns.ListWindow then
        npc.mapID, npc.x, npc.y = ns.ListWindow.PlayerSpot()
    end
    Quest.pendingGiver = npc
end

-- QUEST_COMPLETE: the reward window of an NPC; the turn-in follows. The player stands next to the NPC, so the
-- position is where the quest is turned in.
function Quest.Complete()
    local npc = questNpc()
    if npc and ns.ListWindow then npc.mapID, npc.x, npc.y = ns.ListWindow.PlayerSpot() end
    -- what the other sources said before the turn-in shows who took it, to measure them
    if npc and npc.questID and ns.QuestEvidence then npc.predicted = ns.QuestEvidence.Predictions(npc.questID) end
    Quest.pendingTurnIn = npc
end

-- Hooked after GetQuestReward(choice): the items the quest gives, with the chosen one.
function Quest.RewardChosen(choice)
    local questID
    if GetQuestID then
        local ok, id = pcall(GetQuestID)
        if ok and publicInteger(id) and id > 0 then questID = id end
    end
    if not questID then return end
    local items, chosen = {}, nil
    local function add(kind, index)
        local okLink, link = pcall(GetQuestItemLink, kind, index)
        if not okLink or not ns.IsPublic(link) or type(link) ~= 'string' then return end
        local itemID = tonumber(link:match('item:(%d+)'))
        if not itemID then return end
        local okInfo, _, _, count = pcall(GetQuestItemInfo, kind, index)
        local quantity = okInfo and publicInteger(count) and count > 0 and count or 1
        items[itemID] = (items[itemID] or 0) + quantity
        return itemID
    end
    local okRewards, rewards = pcall(GetNumQuestRewards)
    if okRewards and publicInteger(rewards) then for index = 1, rewards do add('reward', index) end end
    local okChoices, choices = pcall(GetNumQuestChoices)
    if okChoices and publicInteger(choices) and choices > 0 and publicInteger(choice) and choice >= 1 and choice <= choices then
        chosen = add('choice', choice)
    end
    Quest.pendingReward = { questID = questID, items = items, choice = chosen }
end

function Quest.HookRewards()
    if Quest.hooked or not hooksecurefunc or type(GetQuestReward) ~= 'function' then return end
    Quest.hooked = true
    hooksecurefunc('GetQuestReward', function(choice) pcall(Quest.RewardChosen, choice) end)
end

-- Quest givers of the realm, with the place where a quest was accepted from them (none inside instances).
function Quest.RecordGiver(giver, questID)
    local realm = GetRealmName and GetRealmName()
    if not ns.IsPublic(realm) or type(realm) ~= 'string' or not ns.db then return end
    local store = ns.db.questGivers
    if type(store) ~= 'table' then store = {}; ns.db.questGivers = store end
    if type(store[realm]) ~= 'table' then store[realm] = {} end
    local entry = store[realm][giver.npcID]
    if type(entry) ~= 'table' then entry = { quests = {} }; store[realm][giver.npcID] = entry end
    if type(entry.quests) ~= 'table' then entry.quests = {} end
    entry.name, entry.lastAt = giver.name, time()
    entry.quests[questID] = true
    if giver.mapID and giver.x then entry.mapID, entry.x, entry.y = giver.mapID, giver.x, giver.y end
    if ns.Map and ns.Map.Update then ns.Map.Update() end
end

local function realmTable(key)
    local realm = GetRealmName and GetRealmName()
    if not ns.IsPublic(realm) or type(realm) ~= 'string' or not ns.db then return end
    local root = ns.db[key]
    if type(root) ~= 'table' then root = {}; ns.db[key] = root end
    if type(root[realm]) ~= 'table' then root[realm] = {} end
    return root[realm]
end

Quest.RealmTable = realmTable

-- The NPCs quests were turned in to, with the place (none inside instances), shared by the characters of the realm.
function Quest.RecordEnder(npc, questID)
    local enders = realmTable('questEnders')
    if not enders or type(npc) ~= 'table' or not npc.npcID then return end
    local entry = enders[npc.npcID]
    if type(entry) ~= 'table' then entry = { quests = {} }; enders[npc.npcID] = entry end
    if type(entry.quests) ~= 'table' then entry.quests = {} end
    entry.name, entry.lastAt = npc.name, time()
    entry.quests[questID] = true
    if npc.mapID and npc.x then entry.mapID, entry.x, entry.y = npc.mapID, npc.x, npc.y end
end

-- NPCs the addon observed (NpcObserver: vendors, trainers and others it talked to), by creature ID, with a place.
local function observedNpc(npcID)
    local entry = ns.db and type(ns.db.npcs) == 'table' and ns.db.npcs[npcID]
    if type(entry) == 'table' and type(entry.name) == 'string' and entry.mapID
        and type(entry.x) == 'number' and type(entry.y) == 'number' then return entry end
end

-- Where an NPC stands, from the turn-ins and the quest givers recorded on this realm, else from the NPCs observed.
function Quest.NpcSpot(npcID)
    for _, key in ipairs({ 'questEnders', 'questGivers', 'questListed' }) do
        local entry = (realmTable(key) or {})[npcID]
        if type(entry) == 'table' and entry.mapID and type(entry.x) == 'number' and type(entry.y) == 'number' then
            return entry.name, entry.mapID, entry.x, entry.y
        end
    end
    -- an NPC the addon observed elsewhere (a vendor or a trainer it talked to), with the place it was seen
    local seen = observedNpc(npcID)
    if seen then return seen.name, seen.mapID, seen.x, seen.y end
    for _, key in ipairs({ 'questEnders', 'questGivers', 'questListed' }) do
        local entry = (realmTable(key) or {})[npcID]
        if type(entry) == 'table' and entry.name then return entry.name end
    end
end

local function call(fn, ...)
    if type(fn) ~= 'function' then return false end
    return pcall(fn, ...)
end

local function publicNumber(value) return ns.IsPublic(value) and type(value) == 'number' end
local function publicText(value) return ns.IsPublic(value) and type(value) == 'string' and value ~= '' end

-- The quest was turned in before, by any character of the realm: the NPC that took it.
function Quest.LearnedTarget(questID)
    for npcID, entry in pairs(realmTable('questEnders') or {}) do
        if type(entry) == 'table' and type(entry.quests) == 'table' and entry.quests[questID] then
            local name, mapID, x, y = Quest.NpcSpot(npcID)
            return { npcID = npcID, name = name or entry.name, mapID = mapID, x = x, y = y, source = 'learned' }
        end
    end
    local realm = GetRealmName and GetRealmName()
    local characters = ns.db and type(ns.db.questIncome) == 'table' and ns.db.questIncome[realm]
    for _, quests in pairs(type(characters) == 'table' and characters or {}) do
        local entry = type(quests) == 'table' and quests[questID]
        if type(entry) == 'table' and type(entry.turnInNpc) == 'number' then
            local name, mapID, x, y = Quest.NpcSpot(entry.turnInNpc)
            return { npcID = entry.turnInNpc, name = name or entry.turnInName, mapID = mapID, x = x, y = y, source = 'learned' }
        end
    end
end

local function logIndex(questID)
    local ok, index = call(GetQuestLogIndexByID, questID)
    if ok and publicNumber(index) and index > 0 then return index end
    ok, index = call(C_QuestLog and C_QuestLog.GetLogIndexForQuestID, questID)
    if ok and publicNumber(index) and index > 0 then return index end
end

-- The description and objectives text of a quest in the log. The classic call reads the selected entry, so the
-- entry is selected for the call and the previous selection is restored.
local texts = {}
function Quest.LogText(questID)
    if texts[questID] then return texts[questID].description, texts[questID].objectives end
    local index = logIndex(questID)
    if not index or type(GetQuestLogQuestText) ~= 'function' then return end
    local okSel, previous = call(GetQuestLogSelection)
    local selected = type(SelectQuestLogEntry) == 'function' and call(SelectQuestLogEntry, index)
    local ok, description, objectives = call(GetQuestLogQuestText, index)
    if selected and okSel and publicNumber(previous) then call(SelectQuestLogEntry, previous) end
    if not ok then return end
    description = publicText(description) and description or nil
    objectives = publicText(objectives) and objectives or nil
    if description or objectives then texts[questID] = { description = description, objectives = objectives } end
    return description, objectives
end

-- An NPC known to the addon whose name the text mentions; the longest name wins (Gryan Stoutmantle over Gryan).
function Quest.NameIn(text)
    if type(text) ~= 'string' then return end
    local best
    for _, key in ipairs({ 'questEnders', 'questGivers', 'questListed' }) do
        for npcID, entry in pairs(realmTable(key) or {}) do
            local name = type(entry) == 'table' and entry.name
            if type(name) == 'string' and #name >= 4 and (not best or #name > #best.name) then
                local from, to = text:find(name, 1, true)
                if from and not text:sub(from - 1, from - 1):match('%w') and not text:sub(to + 1, to + 1):match('%w') then
                    best = { npcID = npcID, name = name }
                end
            end
        end
    end
    -- also the NPCs observed as vendors or trainers: a quest of WoW Forever's own is often taken back by one of them
    for npcID, entry in pairs(ns.db and type(ns.db.npcs) == 'table' and ns.db.npcs or {}) do
        local name = type(entry) == 'table' and entry.name
        if type(npcID) == 'number' and type(name) == 'string' and #name >= 4 and (not best or #name > #best.name) then
            local from, to = text:find(name, 1, true)
            if from and not text:sub(from - 1, from - 1):match('%w') and not text:sub(to + 1, to + 1):match('%w') then
                best = { npcID = npcID, name = name }
            end
        end
    end
    if best then
        local _, mapID, x, y = Quest.NpcSpot(best.npcID)
        best.mapID, best.x, best.y = mapID, x, y
    end
    return best
end

-- The client's own way point for a quest, when it has one.
function Quest.Waypoint(questID)
    local ok, mapID, x, y = call(C_QuestLog and C_QuestLog.GetNextWaypoint, questID)
    if ok and publicNumber(mapID) and mapID > 0 and publicNumber(x) and publicNumber(y) and (x > 0 or y > 0) then
        return { mapID = mapID, x = x, y = y, source = 'waypoint' }
    end
end

-- What the client answers about where a quest ends, kept in the saved data (questTargetProbe) for a few quests per
-- build, so the calls that work on this client are known without asking the player to copy chat output.
local probed = {}
function Quest.Probe(questID)
    if probed[questID] or not ns.db then return end
    probed[questID] = true
    local probe = ns.db.questTargetProbe
    local build
    if GetBuildInfo then local _, b = GetBuildInfo(); build = b end
    if type(probe) ~= 'table' or probe.build ~= build then probe = { build = build, quests = {} }; ns.db.questTargetProbe = probe end
    if type(probe.quests) ~= 'table' then probe.quests = {} end
    local count = 0
    for _ in pairs(probe.quests) do count = count + 1 end
    if probe.quests[questID] or count >= 12 then return end
    local function show(ok, ...)
        if not ok then return 'error' end
        local parts = {}
        for i = 1, select('#', ...) do
            local v = select(i, ...)
            parts[#parts + 1] = not ns.IsPublic(v) and 'secret' or type(v) == 'table' and 'table' or tostring(v)
        end
        return table.concat(parts, ', ')
    end
    local q = C_QuestLog or {}
    local mapID = playerMap()
    local sample = {
        at = time(), ready = ns.JournalPins and ns.JournalPins.Ready and ns.JournalPins.Ready(questID) or false,
        apis = { GetNextWaypoint = type(q.GetNextWaypoint) == 'function', GetNextWaypointText = type(q.GetNextWaypointText) == 'function',
            GetNextWaypointForMap = type(q.GetNextWaypointForMap) == 'function', GetQuestsOnMap = type(q.GetQuestsOnMap) == 'function',
            QuestPOIGetIconInfo = type(QuestPOIGetIconInfo) == 'function', GetQuestLogQuestText = type(GetQuestLogQuestText) == 'function',
            GetQuestObjectives = type(q.GetQuestObjectives) == 'function' },
        waypoint = show(call(q.GetNextWaypoint, questID)),
        waypointText = show(call(q.GetNextWaypointText, questID)),
        waypointForMap = mapID and show(call(q.GetNextWaypointForMap, questID, mapID)) or nil,
        poi = show(call(QuestPOIGetIconInfo, questID)),
    }
    local index = logIndex(questID)
    if index then
        sample.title = show(call(GetQuestLogTitle, index))
        local okSel, previous = call(GetQuestLogSelection)
        local selected = type(SelectQuestLogEntry) == 'function' and call(SelectQuestLogEntry, index)
        sample.rewardMoney = show(call(GetQuestLogRewardMoney))
        sample.rewardXP = show(call(GetQuestLogRewardXP))
        sample.rewardItems = show(call(GetNumQuestLogRewards))
        sample.rewardChoices = show(call(GetNumQuestLogChoices))
        if selected and okSel and publicNumber(previous) then call(SelectQuestLogEntry, previous) end
    end
    local okOn, onMap = call(q.GetQuestsOnMap, mapID)
    if okOn and ns.IsPublic(onMap) and type(onMap) == 'table' then
        for _, info in ipairs(onMap) do
            if type(info) == 'table' and info.questID == questID then sample.onMap = show(true, info.x, info.y, info.isMapIndicatorQuest) end
        end
    end
    local _, objectives = Quest.LogText(questID)
    sample.objectivesText = objectives
    local okObj, list = call(q.GetQuestObjectives, questID)
    if okObj and ns.IsPublic(list) and type(list) == 'table' then
        sample.objectives = {}
        for _, o in ipairs(list) do if type(o) == 'table' then sample.objectives[#sample.objectives + 1] = show(true, o.text, o.type, o.finished) end end
    end
    probe.quests[questID] = sample
end

Quest.LogIndex = logIndex

-- The level of a quest in this character's log (GetQuestLogTitle), else of the quest database; nil when unknown.
function Quest.Level(questID)
    local index = logIndex(questID)
    -- WoW Forever answers C_QuestLog.GetInfo; GetQuestLogTitle fails there and is the fallback of other clients
    local okInfo, info = call(C_QuestLog and C_QuestLog.GetInfo, index)
    if index and okInfo and ns.IsPublic(info) and type(info) == 'table' and not info.isHeader then
        for _, level in ipairs({ info.difficultyLevel, info.level }) do
            if publicNumber(level) and level > 0 then return level, 'log' end
        end
    end
    if index and type(GetQuestLogTitle) == 'function' then
        local ok, title, level, _, isHeader = pcall(GetQuestLogTitle, index)
        if ok and ns.IsPublic(title) and not isHeader and publicNumber(level) and level > 0 then return level, 'log' end
    end
    local quest = ns.QuestSeed and ns.QuestSeed.quests and ns.QuestSeed.quests[questID]
    if type(quest) == 'table' and type(quest[1]) == 'number' and quest[1] > 0 then return quest[1], 'database', quest[2] end
end

-- A giver or taker of the quest database: the place the addon recorded for that NPC first, else its first spawn of
-- the Classic data converted to the best map. Objects have negative IDs.
function Quest.SeedPlace(id)
    local seed = ns.QuestSeed and ns.QuestSeed.places and ns.QuestSeed.places[id]
    if type(seed) ~= 'table' then return end
    if id > 0 then
        local name, mapID, x, y = Quest.NpcSpot(id)
        if mapID then return name or seed.n, mapID, x, y, true end
    end
    local mapID, x, y
    if seed.m and ns.NpcSources and ns.NpcSources.WorldPlace then mapID, x, y = ns.NpcSources.WorldPlace(seed.m, seed.x, seed.y) end
    return seed.n, mapID, x, y, false
end

-- The taker of a quest in the quest database (Classic 1.12.1 data): the first one with a place, else the first one.
function Quest.SeedTarget(questID)
    local quest = ns.QuestSeed and ns.QuestSeed.quests and ns.QuestSeed.quests[questID]
    if type(quest) ~= 'table' or type(quest[4]) ~= 'table' then return end
    local fallback
    for _, id in ipairs(quest[4]) do
        local name, mapID, x, y, seen = Quest.SeedPlace(id)
        local target = { npcID = id, name = name, mapID = mapID, x = x, y = y, source = 'database', confirmed = seen,
            object = id < 0 }
        if mapID then return target end
        fallback = fallback or (name and target)
    end
    return fallback
end

-- Where a quest is turned in: the NPC that took it before (learned), the quest database, the client's way point, or a
-- known NPC named in the quest log text. Nil when none says; the quest giver is not assumed to take the quest back.
function Quest.TurnInTarget(questID)
    if not publicInteger(questID) then return end
    local inLog = logIndex(questID) ~= nil
    if inLog then pcall(Quest.Probe, questID) end
    if ns.QuestEvidence then return ns.QuestEvidence.Best(questID) end
    local learned = Quest.LearnedTarget(questID)
    if learned and learned.mapID then return learned end
    local seed = Quest.SeedTarget(questID)
    if seed and seed.mapID then return seed end
    if inLog then
        local waypoint = Quest.Waypoint(questID)
        if waypoint then
            if learned then waypoint.npcID, waypoint.name = learned.npcID, learned.name end
            return waypoint
        end
        local description, objectives = Quest.LogText(questID)
        local named = Quest.NameIn(objectives) or Quest.NameIn(description)
        if named and (named.mapID or not learned) then named.source = 'log'; return named end
    end
    return learned or seed
end

function Quest.GiverName(npcID)
    local realm = GetRealmName and GetRealmName()
    local store = ns.db and ns.db.questGivers
    local entry = type(store) == 'table' and type(store[realm]) == 'table' and store[realm][npcID]
    return type(entry) == 'table' and entry.name or nil, type(entry) == 'table' and entry or nil
end

-- One row per quest for the quest log, over one character or all characters of the realm.
function Quest.Rows(store, realm, character)
    local characters = type(store) == 'table' and store[realm]
    local rows, byID = {}, {}
    if type(characters) ~= 'table' then return rows end
    for id, quests in pairs(characters) do
        if (character == nil or character == false or id == character) and type(quests) == 'table' then
            for questID, entry in pairs(quests) do
                if type(questID) == 'number' and type(entry) == 'table' and integer(entry.copper) and integer(entry.turnIns) then
                    local row = byID[questID]
                    if not row then
                        row = { questID = questID, turnIns = 0, copper = 0, xp = 0, xpTurnIns = 0, timeTotal = 0, timed = 0,
                            abandons = 0, accepts = 0, open = 0, untracked = 0 }
                        byID[questID] = row
                        rows[#rows + 1] = row
                    end
                    row.turnIns, row.copper = row.turnIns + entry.turnIns, row.copper + entry.copper
                    for _, key in ipairs({ 'xp', 'xpTurnIns', 'timeTotal', 'timed', 'abandons', 'accepts', 'untracked' }) do
                        if integer(entry[key]) then row[key] = row[key] + entry[key] end
                    end
                    if integer(entry.acceptedAt) then
                        row.open = row.open + 1
                        if not row.acceptedAt or entry.acceptedAt > row.acceptedAt then
                            row.acceptedAt, row.acceptMapID = entry.acceptedAt, entry.acceptMapID
                        end
                    end
                    if integer(entry.lastAt) and (not row.lastAt or entry.lastAt > row.lastAt) then
                        row.lastAt, row.mapID = entry.lastAt, entry.mapID
                        row.turnInNpc, row.turnInName, row.chosen = entry.turnInNpc, entry.turnInName, entry.chosen
                    end
                    if type(entry.giver) == 'number' then row.giver = entry.giver end
                    if type(entry.rewards) == 'table' then
                        row.rewards = row.rewards or {}
                        for itemID, n in pairs(entry.rewards) do
                            if type(itemID) == 'number' and integer(n) then row.rewards[itemID] = (row.rewards[itemID] or 0) + n end
                        end
                    end
                    if integer(entry.firstAt) and (not row.firstAt or entry.firstAt < row.firstAt) then row.firstAt = entry.firstAt end
                    if integer(entry.abandonedAt) and (not row.abandonedAt or entry.abandonedAt > row.abandonedAt) then
                        row.abandonedAt = entry.abandonedAt
                    end
                end
            end
        end
    end
    for _, row in ipairs(rows) do
        if row.open > 0 then row.status = 'open'
        elseif row.turnIns > 0 then row.status = 'completed'
        elseif row.abandons > 0 then row.status = 'abandoned'
        else row.status = 'unknown' end
        row.last = math.max(row.lastAt or 0, row.acceptedAt or 0, row.abandonedAt or 0)
        if row.last == 0 then row.last = nil end
    end
    return rows
end
