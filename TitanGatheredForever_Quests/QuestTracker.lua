-- Part of the Quests module (TitanGatheredForever_Quests): it runs on the shared core namespace, so switching the
-- module off in the AddOns list switches the quest features off and keeps the saved data.
local ns = TitanGatheredForever or select(2, ...)
-- A compact quest tracker that can replace the game's: every quest of the log (or only the watched ones), one line
-- each in one font size, grouped by zone with the current zone first, scrolled with the mouse wheel. A quest line shows
-- the level in its difficulty color, the name and the progress (4/10, 1/3, Ready, Failed). The objectives stay hidden
-- and open for a few seconds under a quest whose progress changed (an item dropped, a creature killed), or always when
-- the player asks for it. A click opens the quest in the game's quest log, right-click opens the Quests tab at the quest.
-- Settings: questTracker, questTrackerReplace (hide the game's tracker), questTrackerAll (all quests or the watched
-- ones), questTrackerObjectives (always show objectives), questTrackerCollapsed (zones folded in this tracker only),
-- questTrackerStyle ('frame': the game's framed window, 'plain': no border at all, only a background) and
-- questTrackerAlpha (the background opacity, 0 to 1), questTrackerIcons (the game's status mark before each quest) and
-- questTrackerRewards ('hide', 'xp', 'money' or 'both': reward columns before the progress) and questTrackerCounts (the
-- objective counts of the quests and the quest counts of the zones) and questTrackerHeight ('short', 'normal', 'long').
local Tracker = {}
ns.QuestTracker = Tracker

local Style = ns.Style
Tracker.WIDTH, Tracker.LINE, Tracker.VISIBLE = 330, 16, 36   -- VISIBLE: the line pool, the tallest height
-- The heights: lines shown at once, scrolled beyond.
Tracker.HEIGHTS = { { value = 'short', label = 'Short', lines = 12 }, { value = 'normal', label = 'Normal', lines = 24 },
    { value = 'long', label = 'Long', lines = 36 } }
Tracker.FONT_SIZE = 12
Tracker.HEADER, Tracker.SEARCH, Tracker.INSET, Tracker.BOTTOM = 28, 26, 10, 10
Tracker.SCROLLBAR, Tracker.PROGRESS, Tracker.STATUS = 16, 44, 18   -- progress column: with counts, or the check alone
Tracker.REWARD_XP, Tracker.REWARD_MONEY = 62, 84   -- reward column widths; the window widens by the shown ones
Tracker.FOLDED = 26                     -- the height of the folded tracker: the bar alone
Tracker.FLASH = 8                       -- seconds the objectives stay open after a change
Tracker.OTHER = 'Other quests'          -- quests under a header folded in the game's quest log
-- The game's trackers on this client and its relatives; the ones that exist are hidden when the tracker replaces them.
Tracker.GAME_FRAMES = { 'QuestWatchFrame', 'ObjectiveTrackerFrame', 'WatchFrame' }

local function public(value) return ns.IsPublic(value) end
local function call(fn, ...)
    if type(fn) ~= 'function' then return false end
    return pcall(fn, ...)
end

function Tracker.Defaults()
    local s = ns.settings
    if not s then return end
    if type(s.questTracker) ~= 'boolean' then s.questTracker = true end
    if type(s.questTrackerReplace) ~= 'boolean' then s.questTrackerReplace = true end
    if type(s.questTrackerAll) ~= 'boolean' then s.questTrackerAll = true end
    if type(s.questTrackerObjectives) ~= 'boolean' then s.questTrackerObjectives = false end
    if type(s.questTrackerCollapsed) ~= 'table' then s.questTrackerCollapsed = {} end
    if type(s.questTrackerAlpha) ~= 'number' then s.questTrackerAlpha = 0.8 end
    s.questTrackerAlpha = math.max(0, math.min(1, s.questTrackerAlpha))
    if s.questTrackerStyle ~= 'plain' then s.questTrackerStyle = 'frame' end
    if type(s.questTrackerIcons) ~= 'boolean' then s.questTrackerIcons = true end
    if type(s.questTrackerCounts) ~= 'boolean' then s.questTrackerCounts = true end
    local height = s.questTrackerHeight
    if height ~= 'short' and height ~= 'long' then s.questTrackerHeight = 'normal' end
    local rewards = s.questTrackerRewards
    if rewards ~= 'xp' and rewards ~= 'money' and rewards ~= 'both' then s.questTrackerRewards = 'hide' end
end

-- The height setting: its index in HEIGHTS and the number of lines shown at once.
function Tracker.Height()
    local value = ns.settings and ns.settings.questTrackerHeight or 'normal'
    for index, entry in ipairs(Tracker.HEIGHTS) do if entry.value == value then return index, entry.lines end end
    return 2, Tracker.HEIGHTS[2].lines
end

-- Which reward columns are shown: experience, money.
function Tracker.RewardColumns()
    local mode = ns.settings and ns.settings.questTrackerRewards or 'hide'
    return mode == 'xp' or mode == 'both', mode == 'money' or mode == 'both'
end

local function amount(value) return ns.IsPublic(value) and type(value) == 'number' and value >= 0 and value or nil end

-- The experience and money a quest in the log gives, nil when the client does not say. WoW Forever has the quest-ID
-- calls (C_QuestLog.GetInfo exists there); a classic client reads the selected log entry, so the entry is selected
-- for the calls and the previous selection is restored.
function Tracker.Rewards(quest)
    local xp, money
    if C_QuestLog and type(C_QuestLog.GetInfo) == 'function' then
        local okXP, valueXP = call(GetQuestLogRewardXP, quest.questID)
        local okMoney, valueMoney = call(GetQuestLogRewardMoney, quest.questID)
        xp, money = okXP and amount(valueXP) or nil, okMoney and amount(valueMoney) or nil
    elseif quest.index and type(SelectQuestLogEntry) == 'function' then
        local okSel, previous = call(GetQuestLogSelection)
        if call(SelectQuestLogEntry, quest.index) then
            local okXP, valueXP = call(GetQuestLogRewardXP)
            local okMoney, valueMoney = call(GetQuestLogRewardMoney)
            xp, money = okXP and amount(valueXP) or nil, okMoney and amount(valueMoney) or nil
            if okSel and ns.IsPublic(previous) and type(previous) == 'number' then call(SelectQuestLogEntry, previous) end
        end
    end
    return xp, money
end

function Tracker.XPText(xp)
    if not xp or xp <= 0 then return '' end
    return Style.Value(xp) .. Style.Label(' xp')
end

function Tracker.MoneyText(money)
    if not money or money <= 0 then return '' end
    return ns.Economy and ns.Economy.Coin and ns.Economy.Coin(money) or Style.Value(money)
end

-- The game's marks: the yellow question mark of a quest ready to turn in, the silver one of a quest in progress, the
-- red cross of a failed one, and the green check that replaces the word Ready in the progress column.
Tracker.ICONS = { ready = 'Interface\\GossipFrame\\ActiveQuestIcon', open = 'Interface\\GossipFrame\\IncompleteQuestIcon',
    failed = 'Interface\\RaidFrame\\ReadyCheck-NotReady', done = 'Interface\\RaidFrame\\ReadyCheck-Ready' }
local function icon(texture) return '|T' .. texture .. ':' .. Tracker.FONT_SIZE .. ':' .. Tracker.FONT_SIZE .. ':0:0|t' end
Tracker.Icon = icon

-- The background textures of a framed window: the regions on the BACKGROUND layer of the template and of its inset.
-- The border and the title bar are on other layers and stay as they are.
local function backgrounds(frame)
    local list = {}
    for _, owner in ipairs({ frame, frame and frame.Inset }) do
        if type(owner) == 'table' and owner.GetRegions then
            for _, region in ipairs({ owner:GetRegions() }) do
                if region.GetDrawLayer and region:GetDrawLayer() == 'BACKGROUND' and region.SetAlpha then list[#list + 1] = region end
            end
        end
    end
    return list
end

-- The style and the opacity: the framed window shows the game's template with its background at the chosen opacity;
-- the plain style hides every border and shows only a dark background at that opacity (0 is fully transparent).
function Tracker.ApplyStyle()
    local frame = Tracker.frame
    if not frame or not ns.settings then return end
    local alpha = ns.settings.questTrackerAlpha or 0.8
    local plain = ns.settings.questTrackerStyle == 'plain'
    if frame.chrome then
        if plain or Tracker.folded then frame.chrome:Hide() else frame.chrome:Show() end
        for _, region in ipairs(backgrounds(frame.chrome)) do region:SetAlpha(alpha) end
    end
    -- the folded framed tracker: a slim bordered bar instead of the template
    if frame.bar then
        if not plain and Tracker.folded then frame.bar:Show() else frame.bar:Hide() end
        if frame.bar.SetBackdropColor then frame.bar:SetBackdropColor(0.06, 0.06, 0.07, math.max(alpha, 0.6)) end
    end
    if frame.plainBackground then
        if plain then frame.plainBackground:Show() else frame.plainBackground:Hide() end
        frame.plainBackground:SetAlpha(alpha)
    end
    for _, line in ipairs(frame.lines or {}) do
        if line.zoneBand then line.zoneBand:SetAlpha(plain and math.max(alpha, 0.35) or 1) end
    end
end
Tracker.ApplyOpacity = Tracker.ApplyStyle

function Tracker.Enabled() return ns.settings ~= nil and ns.settings.questTracker ~= false end

local function hex(r, g, b)
    return string.format('ff%02x%02x%02x', math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end

-- The difficulty color of a quest level for the player, as the game's quest log shows it.
function Tracker.LevelColor(level)
    if type(level) ~= 'number' or type(GetQuestDifficultyColor) ~= 'function' then return Style.white end
    local ok, color = pcall(GetQuestDifficultyColor, level)
    if ok and type(color) == 'table' and type(color.r) == 'number' then return hex(color.r, color.g or 0, color.b or 0) end
    return Style.white
end

-- The color the game's quest log gives a quest: its difficulty for the player (C_PlayerInfo.GetContentDifficultyQuestForPlayer,
-- the call of the WoW Forever quest log) in the game's difficulty colors. GetQuestDifficultyColor uses other thresholds
-- on this client (a quest the log shows green came out yellow), so it is only the fallback, as is a quest whose data
-- is not loaded yet (the call then answers Fair).
Tracker.DIFFICULTY_KEYS = { [0] = 'trivial', [1] = 'standard', [2] = 'difficult', [3] = 'verydifficult', [4] = 'impossible' }
function Tracker.QuestColor(quest)
    local api = C_PlayerInfo
    if quest.questID and api and type(api.GetContentDifficultyQuestForPlayer) == 'function' then
        local loaded = true
        if type(HaveQuestData) == 'function' then
            local okData, has = pcall(HaveQuestData, quest.questID)
            loaded = okData and public(has) and has == true
        end
        local ok, difficulty = false, nil
        if loaded then ok, difficulty = pcall(api.GetContentDifficultyQuestForPlayer, quest.questID) end
        if ok and public(difficulty) and type(difficulty) == 'number' then
            if type(GetDifficultyColor) == 'function' then
                local okColor, color = pcall(GetDifficultyColor, difficulty)
                if okColor and type(color) == 'table' and type(color.r) == 'number' then return hex(color.r, color.g or 0, color.b or 0) end
            end
            local colors, key = _G.QuestDifficultyColors, Tracker.DIFFICULTY_KEYS[difficulty]
            local color = type(colors) == 'table' and key and colors[key]
            if type(color) == 'table' and type(color.r) == 'number' then return hex(color.r, color.g or 0, color.b or 0) end
        end
    end
    return Tracker.LevelColor(quest.level)
end

local function objectives(questID, index)
    if ns.QuestsView and ns.QuestsView.Objectives then return ns.QuestsView.Objectives(questID, index) end
    return {}
end

-- The progress of a quest: Failed, the green check of a quest ready to turn in, the count of its only counted objective (4/10), else objectives done of all.
function Tracker.Progress(quest)
    local counts = not ns.settings or ns.settings.questTrackerCounts ~= false
    if quest.failed then return counts and 'Failed' or icon(Tracker.ICONS.failed), Style.red end   -- the narrow column: the cross
    if quest.ready then return icon(Tracker.ICONS.done), Style.green end
    -- the counts can be hidden; the status (the check, Failed) stays
    if ns.settings and ns.settings.questTrackerCounts == false then return '', Style.white end
    local list = quest.objectives
    if #list == 1 then
        local have, need = list[1].text:match('(%d+)%s*/%s*(%d+)')
        if have then return have .. '/' .. need, Style.white end
    end
    if #list > 0 then
        local done = 0
        for _, o in ipairs(list) do if o.finished then done = done + 1 end end
        return done .. '/' .. #list, Style.white
    end
    return '', Style.white
end

local function watched(questID, index)
    local api = C_QuestLog
    if api and type(api.GetQuestWatchType) == 'function' then
        local ok, kind = pcall(api.GetQuestWatchType, questID)
        if ok and public(kind) then return kind ~= nil end
    end
    if index and type(IsQuestWatched) == 'function' then
        local ok, on = pcall(IsQuestWatched, index)
        if ok and public(on) then return on == true or on == 1 end
    end
    return false
end

local function zoneName()
    for _, fn in ipairs({ GetRealZoneText, GetZoneText }) do
        local ok, name = call(fn)
        if ok and public(name) and type(name) == 'string' and name ~= '' then return name end
    end
end

-- The number of quest log entries, headers included: C_QuestLog first (WoW Forever), else the classic call.
function Tracker.LogCount()
    local api = C_QuestLog
    local ok, count = call(api and api.GetNumQuestLogEntries)
    if not (ok and public(count) and type(count) == 'number') then ok, count = call(GetNumQuestLogEntries) end
    return ok and public(count) and type(count) == 'number' and count or 0
end

local function number(value) return public(value) and type(value) == 'number' and value > 0 and value or nil end

-- One log entry: title, level, header, questID, hidden, failed. WoW Forever answers C_QuestLog.GetInfo; the classic
-- GetQuestLogTitle fails there (the probe saved "error"), so it is only the fallback.
function Tracker.LogEntry(index)
    local api = C_QuestLog
    local ok, info = call(api and api.GetInfo, index)
    if ok and public(info) and type(info) == 'table' and public(info.title) and type(info.title) == 'string' then
        local questID = number(info.questID)
        local failed = public(info.isComplete) and info.isComplete == -1
        if not failed and questID and api.IsFailed then
            local okFailed, isFailed = pcall(api.IsFailed, questID)
            failed = okFailed and public(isFailed) and isFailed == true
        end
        return { title = info.title, level = number(info.difficultyLevel) or number(info.level), header = info.isHeader == true,
            questID = questID, hidden = info.isHidden == true, failed = failed }
    end
    local okTitle, title, level, _, isHeader, _, isComplete, _, questID = call(GetQuestLogTitle, index)
    if okTitle and public(title) and type(title) == 'string' then
        return { title = title, level = number(level), header = isHeader and true or false, questID = number(questID),
            failed = public(isComplete) and isComplete == -1 }
    end
end

-- The quests of the log grouped by zone header: { { zone, quests = { quest } } }, the current zone first. A quest:
-- questID, title, level, index, failed, ready, objectives. Quests under a header folded in the game's quest log are
-- not listed by the log, so the open quests of the records fill them in under Other quests.
function Tracker.Read()
    local groups, byZone, seen = {}, {}, {}
    local function group(zone)
        local g = byZone[zone]
        if not g then g = { zone = zone, quests = {} }; byZone[zone] = g; groups[#groups + 1] = g end
        return g
    end
    local all = not ns.settings or ns.settings.questTrackerAll ~= false
    local zone = Tracker.OTHER
    for index = 1, Tracker.LogCount() do
        local e = Tracker.LogEntry(index)
        if e and not e.hidden then
            if e.header then zone = e.title
            elseif e.questID and (all or watched(e.questID, index)) then
                seen[e.questID] = true
                group(zone).quests[#group(zone).quests + 1] = { questID = e.questID, title = e.title, level = e.level,
                    index = index, failed = e.failed }
            end
        end
    end
    local realm = GetRealmName and GetRealmName()
    local store = ns.db and ns.db.questIncome
    local own = type(store) == 'table' and type(store[realm]) == 'table' and store[realm][ns.characterID]
    local extra = {}
    for questID, entry in pairs(type(own) == 'table' and own or {}) do
        if type(questID) == 'number' and not seen[questID] and type(entry) == 'table' and entry.acceptedAt
            and ns.JournalPins and ns.JournalPins.InProgress(questID) and (all or watched(questID)) then
            extra[#extra + 1] = questID
        end
    end
    table.sort(extra)
    for _, questID in ipairs(extra) do
        local title = ns.QuestsView and ns.QuestsView.Title and ns.QuestsView.Title(questID)
        group(Tracker.OTHER).quests[#group(Tracker.OTHER).quests + 1] = { questID = questID,
            title = title or ('Quest ' .. questID), level = ns.QuestIncome.Level and ns.QuestIncome.Level(questID) or nil }
    end
    for _, g in ipairs(groups) do
        for _, quest in ipairs(g.quests) do
            quest.objectives = objectives(quest.questID, quest.index)
            quest.ready = not quest.failed and ns.JournalPins ~= nil and ns.JournalPins.Ready(quest.questID) or false
            quest.xp, quest.money = Tracker.Rewards(quest)
        end
    end
    local here = zoneName()
    for i, g in ipairs(groups) do
        if g.zone == here and i > 1 then table.remove(groups, i); table.insert(groups, 1, g); break end
    end
    return groups
end

-- Objectives that changed since the last reading open under their quest for a while. The first reading only
-- remembers, so a login or a reload opens nothing.
Tracker.flash, Tracker.signatures = {}, nil
function Tracker.Changes(groups, now)
    local signatures, first = {}, Tracker.signatures == nil
    for _, g in ipairs(groups) do
        for _, quest in ipairs(g.quests) do
            local parts = {}
            for _, o in ipairs(quest.objectives) do parts[#parts + 1] = o.text .. (o.finished and '+' or '-') end
            local signature = table.concat(parts, '|') .. (quest.ready and 'R' or '')
            signatures[quest.questID] = signature
            if not first and Tracker.signatures[quest.questID] ~= nil and Tracker.signatures[quest.questID] ~= signature then
                Tracker.flash[quest.questID] = now + Tracker.FLASH
            end
        end
    end
    Tracker.signatures = signatures
end

-- The lines to draw: zone headers, quests and the open objectives.
function Tracker.Lines(groups, now)
    local lines, total = {}, 0
    local collapsed = ns.settings and ns.settings.questTrackerCollapsed or {}
    local always = ns.settings and ns.settings.questTrackerObjectives == true
    for _, g in ipairs(groups) do
        total = total + #g.quests
        local folded = collapsed[g.zone] == true
        lines[#lines + 1] = { kind = 'header', zone = g.zone, count = #g.quests, folded = folded }
        if not folded then
            for _, quest in ipairs(g.quests) do
                lines[#lines + 1] = { kind = 'quest', quest = quest }
                if always or (Tracker.flash[quest.questID] or 0) > now then
                    for _, o in ipairs(quest.objectives) do lines[#lines + 1] = { kind = 'objective', objective = o } end
                end
            end
        end
    end
    return lines, total
end

-- Keep only quest rows matching a title or zone. Zone headings remain visible for matching quests.
function Tracker.Filter(groups, query)
    query = type(query) == 'string' and query:lower():match('^%s*(.-)%s*$') or ''
    if query == '' then
        local total = 0
        for _, g in ipairs(groups) do total = total + #g.quests end
        return groups, total
    end
    local filtered, total = {}, 0
    for _, g in ipairs(groups) do
        local zoneMatches = g.zone:lower():find(query, 1, true) ~= nil
        local quests = {}
        for _, quest in ipairs(g.quests) do
            if zoneMatches or quest.title:lower():find(query, 1, true) then quests[#quests + 1] = quest end
        end
        if #quests > 0 then
            filtered[#filtered + 1] = { zone = g.zone, quests = quests }
            total = total + #quests
        end
    end
    return filtered, total
end

-- The title's note of the quests ready to turn in (all of them, not only those a search shows); empty when none.
function Tracker.ReadyText(groups)
    local ready = 0
    for _, g in ipairs(groups or {}) do
        for _, quest in ipairs(g.quests) do if quest.ready then ready = ready + 1 end end
    end
    if ready == 0 then return '' end
    local mark = ' |T' .. Tracker.ICONS.ready .. ':12:12:0:0|t '
    return Style.Text(Style.green, ready) .. mark .. Style.Label('ready to turn in')
end

function Tracker.QuestText(quest)
    local mark = ''
    if not ns.settings or ns.settings.questTrackerIcons ~= false then
        mark = icon(quest.failed and Tracker.ICONS.failed or (quest.ready and Tracker.ICONS.ready or Tracker.ICONS.open)) .. ' '
    end
    local color = Tracker.QuestColor(quest)
    local level = quest.level and Style.Text(color, '[' .. quest.level .. '] ') or ''
    return mark .. level .. Style.Text(color, quest.title)
end

-- Expand every zone when one is folded, else fold them all (the tracker only, not the game's quest log).
function Tracker.AnyExpanded()
    local collapsed = ns.settings and ns.settings.questTrackerCollapsed or {}
    for _, g in ipairs(Tracker.groups or {}) do if not collapsed[g.zone] then return true end end
    return false
end

function Tracker.ToggleZones()
    if not ns.settings then return end
    local fold = Tracker.AnyExpanded()
    local collapsed = {}
    if fold then for _, g in ipairs(Tracker.groups or {}) do collapsed[g.zone] = true end end
    ns.settings.questTrackerCollapsed = collapsed
    Tracker.offset = 0
    Tracker.Draw()
end

-- The game's tracker: hidden while this one replaces it, shown again when it no longer does. Hide and Show of a frame
-- with secure children are blocked in combat, so there it only turns invisible (alpha 0, allowed in combat) and is
-- hidden at the end of combat.
local hooked, hidden, faded = {}, {}, {}
function Tracker.Replacing() return Tracker.Enabled() and ns.settings.questTrackerReplace ~= false end
local function fade(name, frame)
    if frame.SetAlpha and not faded[name] then faded[name] = true; frame:SetAlpha(0) end
    Tracker.deferred = true
end
local function unfade(name, frame)
    if faded[name] then faded[name] = nil; if frame.SetAlpha then frame:SetAlpha(1) end end
end
function Tracker.ApplyReplace()
    local combat = type(InCombatLockdown) == 'function' and InCombatLockdown()
    for _, name in ipairs(Tracker.GAME_FRAMES) do
        local frame = _G[name]
        if type(frame) == 'table' and frame.Hide and frame.Show then
            if not hooked[name] and frame.HookScript then
                hooked[name] = true
                frame:HookScript('OnShow', function(self)
                    if not Tracker.Replacing() then return end
                    if type(InCombatLockdown) == 'function' and InCombatLockdown() then fade(name, self)
                    else self:Hide(); hidden[name] = true; unfade(name, self) end
                end)
            end
            if Tracker.Replacing() then
                if combat then
                    if not frame.IsShown or frame:IsShown() then fade(name, frame) end
                elseif not frame.IsShown or frame:IsShown() then frame:Hide(); hidden[name] = true; unfade(name, frame)
                else unfade(name, frame) end
            elseif hidden[name] or faded[name] then
                if combat then
                    unfade(name, frame)
                    if hidden[name] then Tracker.deferred = true end
                else
                    unfade(name, frame)
                    if hidden[name] then
                        hidden[name] = nil
                        frame:Show()
                        for _, update in ipairs({ 'QuestWatch_Update', 'ObjectiveTracker_Update', 'WatchFrame_Update' }) do
                            if type(_G[update]) == 'function' then pcall(_G[update]) end
                        end
                    end
                end
            end
        end
    end
end

local function fontObject()
    if Tracker.font or type(CreateFont) ~= 'function' then return Tracker.font end
    local font = CreateFont('TitanGatheredForeverTrackerFont')
    local base = _G.GameFontHighlightSmall
    if base and base.GetFont then
        local file, _, flags = base:GetFont()
        if type(file) == 'string' then font:SetFont(file, Tracker.FONT_SIZE, flags or '') end
    end
    Tracker.font = font
    return font
end

local function label(parent, justify)
    local text = parent:CreateFontString(nil, 'OVERLAY')
    local font = fontObject()
    if font then text:SetFontObject(font) else text:SetFontObject('GameFontHighlightSmall') end
    text:SetJustifyH(justify)
    if text.SetWordWrap then text:SetWordWrap(false) end
    return text
end

local setting

local function hideTemplateClose(frame)
    if frame.CloseButton then frame.CloseButton:Hide() end
    local name = frame.GetName and frame:GetName()
    if type(name) == 'string' then
        local close = _G[name .. 'CloseButton']
        if close and close.Hide then close:Hide() end
    end
    if frame.GetChildren then
        for _, child in ipairs({ frame:GetChildren() }) do
            local childName = child.GetName and child:GetName()
            if type(childName) == 'string' and childName:lower():find('closebutton', 1, true) and child.Hide then child:Hide() end
        end
    end
end

-- Opens the game's quest log at the quest: the Map and Quest Log of WoW Forever (QuestMapFrame_OpenToQuestDetails),
-- else the classic quest log (QuestLog_OpenToQuest), else the log opened with the quest selected.
function Tracker.OpenInLog(quest)
    local questID = quest.questID
    if type(QuestMapFrame_OpenToQuestDetails) == 'function' and pcall(QuestMapFrame_OpenToQuestDetails, questID) then return 'map' end
    local index = quest.index or (ns.QuestIncome.LogIndex and ns.QuestIncome.LogIndex(questID))
    if type(QuestLog_OpenToQuest) == 'function' and index and pcall(QuestLog_OpenToQuest, index) then return 'log' end
    if C_QuestLog and type(C_QuestLog.SetSelectedQuest) == 'function' then pcall(C_QuestLog.SetSelectedQuest, questID) end
    if index and type(SelectQuestLogEntry) == 'function' then pcall(SelectQuestLogEntry, index) end
    if type(OpenQuestLog) == 'function' and pcall(OpenQuestLog) then return 'open' end
    if type(ToggleQuestLog) == 'function' then pcall(ToggleQuestLog) end
    if type(QuestLog_Update) == 'function' then pcall(QuestLog_Update) end
    return 'toggle'
end
local openInLog = Tracker.OpenInLog

local function row(quest)
    local realm = GetRealmName and GetRealmName()
    local store = ns.db and ns.db.questIncome
    local own = type(store) == 'table' and type(store[realm]) == 'table' and store[realm][ns.characterID]
    local entry = type(own) == 'table' and own[quest.questID]
    return { questID = quest.questID, status = quest.ready and 'ready' or 'open', giver = type(entry) == 'table' and entry.giver or nil,
        turnIns = 0, xp = 0, xpTurnIns = 0, copper = 0, timed = 0, accepts = 0, abandons = 0 }
end

-- Left-click opens the quest in the game's quest log; right-click opens the quest menu, with Show in the Quests tab
-- first (the Quests tab of this addon at that quest).
function Tracker.Click(quest, button, owner)
    if button ~= 'RightButton' then openInLog(quest); return end
    local View = ns.QuestsView
    if not View then return end
    local show = { 'Show in the Quests tab', function() View.ShowQuest(quest.questID, quest.title) end }
    if View.Menu and MenuUtil and MenuUtil.CreateContextMenu then View.Menu(row(quest), owner, { show })
    elseif View.ShowQuest then show[2]() end
end

function Tracker.Tooltip(tip, quest)
    tip:AddLine(Tracker.QuestText(quest))
    local progress, color = Tracker.Progress(quest)
    if progress ~= '' then tip:AddDoubleLine(Style.Label('Progress'), Style.Text(color, progress)) end
    for _, o in ipairs(quest.objectives) do
        tip:AddLine(Style.Text(o.finished and Style.green or Style.white, o.text))
        Style.Small(tip)
    end
    if (quest.xp or 0) > 0 then tip:AddDoubleLine(Style.Label('Experience'), Tracker.XPText(quest.xp)) end
    if (quest.money or 0) > 0 then tip:AddDoubleLine(Style.Label('Money'), Tracker.MoneyText(quest.money)) end
    local target = ns.QuestIncome.TurnInTarget and ns.QuestIncome.TurnInTarget(quest.questID)
    if type(target) == 'table' then
        local zone = ns.ListWindow.Zone(target.mapID)
        tip:AddDoubleLine(Style.Label('Turn in to'), Style.Value(target.name or 'n/a') .. (zone and Style.Label(', ') .. Style.Value(zone) or ''))
        if target.quality and ns.QuestsView and ns.QuestsView.QUALITY then
            tip:AddDoubleLine(Style.Label('Certainty'), Style.Value(ns.QuestsView.QUALITY[target.quality] or 'n/a')
                .. (target.conflict and Style.Text(Style.orange, ', sources disagree') or ''))
        end
    end
    Style.Note(tip, Style.Label('Click: open the quest in the quest log. Right-click: more actions.'))
end

-- The window: a plain frame that holds the content, with the game's framed template behind it as a separate layer
-- (chrome) and a plain dark background, so the style switches without building the window again. The title line
-- shows the quest count; dragging it moves the window, the gear opens the settings, the minus folds the tracker.
local function inputText(parent, text, width)
    local caption = label(parent, 'LEFT')
    caption:SetWidth(width)
    caption:SetText(text)
    return caption
end

local function settingsPanel(frame, anchor)
    local popup = CreateFrame('Frame', 'TitanGatheredForeverQuestTrackerSettings', frame, 'BasicFrameTemplateWithInset')
    -- the panel takes the mouse (clicks, hover and the wheel), so nothing under it reacts; Escape closes it
    if popup.EnableMouse then popup:EnableMouse(true) end
    if popup.EnableMouseWheel then popup:EnableMouseWheel(true); popup:SetScript('OnMouseWheel', function() end) end
    if UISpecialFrames then table.insert(UISpecialFrames, 'TitanGatheredForeverQuestTrackerSettings') end
    popup:SetSize(300, 352)
    popup:SetPoint('TOPRIGHT', anchor, 'BOTTOMRIGHT', 0, -4)
    popup:SetFrameStrata('DIALOG')
    popup:SetClampedToScreen(true)
    if popup.TitleText then popup.TitleText:SetText('Tracker settings') end
    hideTemplateClose(popup)
    popup.checks, popup.drops = {}, {}
    local y = -32
    -- a choice between two settings is a dropdown: a gold label, the dropdown to its right
    local function choice(text, options, get, set)
        local caption = inputText(popup, Style.Label(text), 96)
        caption:SetPoint('TOPLEFT', popup, 'TOPLEFT', 14, y - 6)
        local drop = ns.Nav.Dropdown(popup, 112, y, 170, function() return options end, get,
            function(value) set(value); popup.Sync() end)
        popup.drops[#popup.drops + 1] = drop
        y = y - 30
    end
    local function check(text, get, set)
        local box = CreateFrame('CheckButton', nil, popup, 'UICheckButtonTemplate')
        box:SetSize(22, 22)
        box:SetPoint('TOPLEFT', popup, 'TOPLEFT', 10, y)
        local caption = inputText(popup, Style.Value(text), 240)
        caption:SetPoint('LEFT', box, 'RIGHT', 2, 0)
        box:SetScript('OnClick', function(self) set(self:GetChecked() and true or false); popup.Sync() end)
        popup.checks[#popup.checks + 1] = { box = box, get = get }
        y = y - 26
        return box
    end
    for _, entry in ipairs(Tracker.CHOICES) do
        choice(entry.label, entry.options, entry.get, function(value) setting(entry.key, entry.store(value)) end)
    end
    check("Replace the game's tracker", function() return ns.settings.questTrackerReplace ~= false end,
        function(value) setting('questTrackerReplace', value) end)
    y = y - 4
    local opacityLabel = inputText(popup, Style.Label('Background opacity'), 160)
    opacityLabel:SetPoint('TOPLEFT', popup, 'TOPLEFT', 14, y)
    local opacityValue = label(popup, 'RIGHT')
    opacityValue:SetPoint('TOPRIGHT', popup, 'TOPRIGHT', -14, y)
    opacityValue:SetWidth(50)
    local slider = CreateFrame('Slider', nil, popup)
    slider:SetOrientation('HORIZONTAL')
    slider:SetPoint('TOPLEFT', popup, 'TOPLEFT', 16, y - 20)
    slider:SetSize(268, 14)
    slider:SetMinMaxValues(0, 1)
    slider:SetValueStep(0.05)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    local track = slider:CreateTexture(nil, 'BACKGROUND')
    track:SetPoint('LEFT', slider, 'LEFT', 0, 0); track:SetPoint('RIGHT', slider, 'RIGHT', 0, 0); track:SetHeight(6)
    track:SetColorTexture(0.25, 0.27, 0.3, 0.9)
    slider:SetThumbTexture('Interface\\Buttons\\UI-SliderBar-Button-Horizontal')
    if slider.GetThumbTexture and slider:GetThumbTexture() then slider:GetThumbTexture():SetSize(16, 20) end
    slider:SetScript('OnValueChanged', function(_, value)
        if popup.syncing then return end
        value = math.max(0, math.min(1, math.floor(value * 20 + 0.5) / 20))
        ns.settings.questTrackerAlpha = value
        opacityValue:SetText(Style.Value(math.floor(value * 100 + 0.5) .. '%'))
        Tracker.ApplyStyle()
    end)
    -- the height: the same kind of slider, three steps (Short, Normal, Long)
    local heightY = y - 46
    local heightLabel = inputText(popup, Style.Label('Height'), 160)
    heightLabel:SetPoint('TOPLEFT', popup, 'TOPLEFT', 14, heightY)
    local heightValue = label(popup, 'RIGHT')
    heightValue:SetPoint('TOPRIGHT', popup, 'TOPRIGHT', -14, heightY)
    heightValue:SetWidth(80)
    local heightSlider = CreateFrame('Slider', nil, popup)
    heightSlider:SetOrientation('HORIZONTAL')
    heightSlider:SetPoint('TOPLEFT', popup, 'TOPLEFT', 16, heightY - 20)
    heightSlider:SetSize(268, 14)
    heightSlider:SetMinMaxValues(1, #Tracker.HEIGHTS)
    heightSlider:SetValueStep(1)
    if heightSlider.SetObeyStepOnDrag then heightSlider:SetObeyStepOnDrag(true) end
    local heightTrack = heightSlider:CreateTexture(nil, 'BACKGROUND')
    heightTrack:SetPoint('LEFT', heightSlider, 'LEFT', 0, 0); heightTrack:SetPoint('RIGHT', heightSlider, 'RIGHT', 0, 0)
    heightTrack:SetHeight(6)
    heightTrack:SetColorTexture(0.25, 0.27, 0.3, 0.9)
    heightSlider:SetThumbTexture('Interface\\Buttons\\UI-SliderBar-Button-Horizontal')
    if heightSlider.GetThumbTexture and heightSlider:GetThumbTexture() then heightSlider:GetThumbTexture():SetSize(16, 20) end
    heightSlider:SetScript('OnValueChanged', function(_, value)
        if popup.syncing then return end
        local entry = Tracker.HEIGHTS[math.max(1, math.min(#Tracker.HEIGHTS, math.floor(value + 0.5)))]
        heightValue:SetText(Style.Value(entry.label))
        if ns.settings.questTrackerHeight ~= entry.value then setting('questTrackerHeight', entry.value) end
    end)

    -- the controls read the settings each time the panel opens or a setting changes, also when the Options page or
    -- the right-click menu changed them
    function popup.Sync()
        popup.syncing = true
        for _, entry in ipairs(popup.checks) do entry.box:SetChecked(entry.get() and true or false) end
        for _, drop in ipairs(popup.drops) do if drop.Sync then drop.Sync() end end
        local alpha = ns.settings.questTrackerAlpha or 0.8
        slider:SetValue(alpha)
        opacityValue:SetText(Style.Value(math.floor(alpha * 100 + 0.5) .. '%'))
        local index = Tracker.Height()
        heightSlider:SetValue(index)
        heightValue:SetText(Style.Value(Tracker.HEIGHTS[index].label))
        popup.syncing = false
    end
    popup:SetScript('OnShow', popup.Sync)
    popup:Hide()
    return popup
end

function Tracker.Create()
    if Tracker.frame or type(CreateFrame) ~= 'function' then return Tracker.frame end
    local frame = CreateFrame('Frame', 'TitanGatheredForeverQuestTracker', UIParent)
    Tracker.frame = frame
    frame:SetSize(Tracker.WIDTH, Tracker.HEADER + Tracker.LINE * 2 + Tracker.BOTTOM)
    frame:SetPoint('TOPRIGHT', UIParent, 'TOPRIGHT', -90, -260)
    frame:SetMovable(true); frame:SetClampedToScreen(true)
    if frame.SetFrameStrata then frame:SetFrameStrata('MEDIUM') end
    -- the framed style: the same template as the trainer window, behind the content
    local chrome = CreateFrame('Frame', nil, frame, 'BasicFrameTemplateWithInset')
    chrome:SetAllPoints(frame)
    if chrome.SetFrameLevel and frame.GetFrameLevel then chrome:SetFrameLevel(frame:GetFrameLevel()) end
    if chrome.TitleText then chrome.TitleText:Hide() end
    if chrome.EnableMouse then chrome:EnableMouse(false) end
    hideTemplateClose(chrome)
    frame.chrome = chrome
    -- the folded framed tracker: a slim bar with a thin border (the tooltip border), its own clean ends
    local okBar, bar = pcall(CreateFrame, 'Frame', nil, frame, 'BackdropTemplate')
    if not okBar or not bar then bar = CreateFrame('Frame', nil, frame) end
    bar:SetAllPoints(frame)
    if bar.SetFrameLevel and frame.GetFrameLevel then bar:SetFrameLevel(frame:GetFrameLevel()) end
    if bar.SetBackdrop then
        bar:SetBackdrop({ bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
            tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        if bar.SetBackdropBorderColor then bar:SetBackdropBorderColor(0.6, 0.6, 0.62, 1) end
    else
        local fill = bar:CreateTexture(nil, 'BACKGROUND')
        fill:SetAllPoints(bar); fill:SetColorTexture(0.06, 0.06, 0.07, 0.85)
    end
    bar:Hide()
    frame.bar = bar
    -- the plain style: one dark texture
    local plainBackground = frame:CreateTexture(nil, 'BACKGROUND')
    plainBackground:SetAllPoints(frame)
    plainBackground:SetColorTexture(0, 0, 0, 1)
    frame.plainBackground = plainBackground

    local title = CreateFrame('Button', nil, frame)
    title:SetPoint('TOPLEFT', frame, 'TOPLEFT', 0, 0)
    title:SetSize(Tracker.WIDTH, Tracker.HEADER - 4)
    title:RegisterForDrag('LeftButton')
    title:SetScript('OnDragStart', function() frame:StartMoving() end)
    title:SetScript('OnDragStop', function() frame:StopMovingOrSizing(); ns.Nav.SavePosition('questTracker', frame) end)
    title.text = title:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    title.text:SetPoint('LEFT', title, 'LEFT', Tracker.INSET + 2, 1)
    title.text:SetJustifyH('LEFT')
    if title.text.SetWordWrap then title.text:SetWordWrap(false) end
    -- quests ready to turn in, in the smaller font right after the count
    title.ready = title:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    title.ready:SetPoint('LEFT', title.text, 'RIGHT', 8, 0)
    title.ready:SetJustifyH('LEFT')
    if title.ready.SetWordWrap then title.ready:SetWordWrap(false) end

    local function hint(button, text)
        button:SetScript('OnEnter', function(self)
            GameTooltip:SetOwner(self, 'ANCHOR_TOP'); GameTooltip:AddLine(text()); GameTooltip:Show()
        end)
        button:SetScript('OnLeave', function() GameTooltip:Hide() end)
    end
    -- the arrow folds the whole tracker to its title; the plus or minus left of the search box expands or folds every zone
    local collapse = CreateFrame('Button', nil, title)
    collapse:SetSize(18, 18)
    collapse:SetPoint('RIGHT', title, 'RIGHT', -8, 0)
    collapse:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    collapse:SetScript('OnClick', function() Tracker.folded = not Tracker.folded; Tracker.Draw() end)
    hint(collapse, function() return Tracker.folded and 'Show the quests' or 'Fold the tracker to its title' end)
    local zones = CreateFrame('Button', nil, frame)
    zones:SetSize(16, 16)
    zones:SetPoint('TOPLEFT', frame, 'TOPLEFT', Tracker.INSET + 2, -Tracker.HEADER - 2)
    zones:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    zones:SetScript('OnClick', function() Tracker.ToggleZones() end)
    hint(zones, function() return Tracker.AnyExpanded() and 'Collapse all zones' or 'Expand all zones' end)
    title.zones = zones
    local gear = CreateFrame('Button', nil, title)
    gear:SetSize(16, 16)
    gear:SetPoint('RIGHT', collapse, 'LEFT', -8, 0)
    gear:SetNormalTexture('Interface\\Buttons\\UI-OptionsButton')
    gear:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')
    local popup = settingsPanel(frame, title)
    gear:SetScript('OnClick', function() if popup:IsShown() then popup:Hide() else popup:Show() end end)
    title.collapse, title.gear, title.settings = collapse, gear, popup

    local inner = Tracker.WIDTH - Tracker.INSET * 2 - Tracker.SCROLLBAR - 4
    local search = CreateFrame('EditBox', nil, frame, 'InputBoxTemplate')
    search:SetSize(inner - 28, 20)
    search:SetPoint('TOPLEFT', frame, 'TOPLEFT', Tracker.INSET + 28, -Tracker.HEADER)
    search:SetAutoFocus(false)
    if search.SetFontObject and fontObject() then search:SetFontObject(fontObject()) end
    if search.SetMaxLetters then search:SetMaxLetters(80) end
    search:SetScript('OnEscapePressed', function(self)
        self:ClearFocus()
        if self:GetText() ~= '' then self:SetText(''); Tracker.searchText = nil; Tracker.offset = 0; Tracker.Draw() end
    end)
    search:SetScript('OnEnterPressed', function(self) self:ClearFocus() end)
    search:SetScript('OnTextChanged', function(self, userInput)
        if not userInput then return end
        Tracker.searchText = self:GetText()
        Tracker.offset = 0
        Tracker.Draw()
    end)
    local placeholder = label(search, 'LEFT')
    placeholder:SetPoint('LEFT', search, 'LEFT', 2, 0)
    placeholder:SetWidth(inner - 38)
    placeholder:SetText(Style.Text(Style.gray, 'Search name or zone'))
    search:SetScript('OnEditFocusGained', function() placeholder:Hide() end)
    search:SetScript('OnEditFocusLost', function(self) if self:GetText() == '' then placeholder:Show() end end)
    frame.search, frame.searchPlaceholder = search, placeholder

    local top = -(Tracker.HEADER + Tracker.SEARCH)
    frame.scrollbar = ns.Nav.Scrollbar(frame, Tracker.WIDTH - Tracker.INSET - Tracker.SCROLLBAR, top,
        Tracker.VISIBLE * Tracker.LINE,
        function(value) Tracker.offset = math.floor(value + 0.5); Tracker.Draw() end,
        function(delta) Tracker.Scroll(-delta * 3) end)
    frame.title = title
    frame.lines = {}
    for i = 1, Tracker.VISIBLE do
        local line = CreateFrame('Button', nil, frame)
        line:SetSize(inner, Tracker.LINE)
        line:SetPoint('TOPLEFT', frame, 'TOPLEFT', Tracker.INSET, top - (i - 1) * Tracker.LINE)
        line:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
        line.zoneBand = line:CreateTexture(nil, 'BACKGROUND')
        line.zoneBand:SetAllPoints(line)
        line.zoneBand:SetColorTexture(0.38, 0.25, 0.1, 0.55)
        line.highlight = line:CreateTexture(nil, 'HIGHLIGHT')
        line.highlight:SetAllPoints(line)
        line.highlight:SetColorTexture(1, 0.78, 0.12, 0.14)
        line.right = label(line, 'RIGHT')
        line.right:SetPoint('RIGHT', line, 'RIGHT', -2, 0)
        line.right:SetSize(Tracker.PROGRESS, Tracker.LINE)
        line.money = label(line, 'RIGHT')
        line.money:SetSize(Tracker.REWARD_MONEY, Tracker.LINE)
        line.xp = label(line, 'RIGHT')
        line.xp:SetSize(Tracker.REWARD_XP, Tracker.LINE)
        line.left = label(line, 'LEFT')
        line.left:SetPoint('LEFT', line, 'LEFT', 4, 0)
        line.left:SetSize(inner - Tracker.PROGRESS - 12, Tracker.LINE)
        if line.left.SetMaxLines then line.left:SetMaxLines(1) end
        line:SetScript('OnClick', function(self, button)
            local data = self.data
            if not data then return end
            if data.kind == 'header' then
                local collapsed = ns.settings.questTrackerCollapsed
                collapsed[data.zone] = not collapsed[data.zone] or nil
                Tracker.Draw()
            elseif data.kind == 'quest' then Tracker.Click(data.quest, button, self) end
        end)
        line:SetScript('OnEnter', function(self)
            if not self.data or self.data.kind ~= 'quest' then return end
            GameTooltip:SetOwner(self, 'ANCHOR_LEFT')
            Tracker.Tooltip(GameTooltip, self.data.quest)
            GameTooltip:Show()
        end)
        line:SetScript('OnLeave', function() GameTooltip:Hide() end)
        frame.lines[i] = line
    end
    frame:EnableMouseWheel(true)
    frame:SetScript('OnMouseWheel', function(_, delta) Tracker.Scroll(-delta * 3) end)
    ns.Nav.RestorePosition('questTracker', frame)
    Tracker.Layout()
    Tracker.ApplyStyle()
    return frame
end

-- A zone heading uses the game's gold system font (GameFontNormal, the font of the title); quest and objective lines
-- use the tracker font, their colors come from the text.
function Tracker.HeadingFont(line, heading)
    if line.heading == heading then return end
    line.heading = heading
    for _, text in ipairs({ line.left, line.right }) do
        if heading and _G.GameFontNormal then text:SetFontObject(_G.GameFontNormal)
        elseif fontObject() then text:SetFontObject(fontObject())
        else text:SetFontObject('GameFontHighlightSmall') end
    end
end

-- The widths for the reward columns that are shown: the window widens by them, the quest names keep their room.
function Tracker.Layout()
    local frame = Tracker.frame
    if not frame then return end
    local showXP, showMoney = Tracker.RewardColumns()
    local counts = not ns.settings or ns.settings.questTrackerCounts ~= false
    local _, rows = Tracker.Height()
    local key = (showXP and 'x' or '') .. (showMoney and 'm' or '') .. (counts and 'c' or '') .. rows
    if frame.layout == key then return end
    frame.layout = key
    -- without counts the progress column holds only the check or Failed, and the window narrows by the difference
    local progress = counts and Tracker.PROGRESS or Tracker.STATUS
    local extra = (showXP and Tracker.REWARD_XP or 0) + (showMoney and Tracker.REWARD_MONEY or 0)
    local width = Tracker.WIDTH + extra - (Tracker.PROGRESS - progress)
    local inner = width - Tracker.INSET * 2 - Tracker.SCROLLBAR - 4
    frame:SetWidth(width)
    frame.title:SetWidth(width)
    frame.search:SetWidth(inner - 28)
    frame.searchPlaceholder:SetWidth(inner - 38)
    frame.scrollbar:SetHeight(rows * Tracker.LINE)
    frame.scrollbar:ClearAllPoints()
    frame.scrollbar:SetPoint('TOPLEFT', frame, 'TOPLEFT', width - Tracker.INSET - Tracker.SCROLLBAR, -(Tracker.HEADER + Tracker.SEARCH))
    for _, line in ipairs(frame.lines) do
        line:SetWidth(inner)
        line.right:SetWidth(progress)
        line.money:ClearAllPoints()
        line.money:SetPoint('RIGHT', line, 'RIGHT', -(progress + 6), 0)
        line.xp:ClearAllPoints()
        line.xp:SetPoint('RIGHT', line, 'RIGHT', -(progress + 6 + (showMoney and Tracker.REWARD_MONEY or 0)), 0)
        if showXP then line.xp:Show() else line.xp:Hide() end
        if showMoney then line.money:Show() else line.money:Hide() end
        line.left:SetWidth(inner - progress - 12 - extra)
    end
end

Tracker.offset = 0
function Tracker.Scroll(step)
    Tracker.offset = Tracker.offset + step
    Tracker.Draw()
end

function Tracker.Draw()
    local frame = Tracker.frame
    if not frame then return end
    if not Tracker.Enabled() then frame:Hide(); return end
    local now = GetTime and GetTime() or 0
    local groups = Tracker.groups or {}
    local rawTotal = 0
    for _, group in ipairs(groups) do rawTotal = rawTotal + #group.quests end
    if rawTotal == 0 then frame:Hide(); return end
    Tracker.Layout()
    local filtered, total = Tracker.Filter(groups, Tracker.searchText)
    local lines = Tracker.Lines(filtered, now)
    if total == 0 then lines = { { kind = 'empty' } } end
    frame:Show()
    local max = 0
    if type(C_QuestLog) == 'table' and type(C_QuestLog.GetMaxNumQuestsCanAccept) == 'function' then
        local ok, n = pcall(C_QuestLog.GetMaxNumQuestsCanAccept)
        if ok and public(n) and type(n) == 'number' then max = n end
    end
    frame.title.text:SetText(Style.Label('Quests ') .. Style.Value(rawTotal) .. (max > 0 and Style.Label(' of ') .. Style.Value(max) or ''))
    frame.title.ready:SetText(Tracker.ReadyText(groups))
    -- the note ends before the gear (cut with an ellipsis when the window is narrow)
    local used = frame.title.text.GetStringWidth and frame.title.text:GetStringWidth() or 120
    local width = frame.GetWidth and frame:GetWidth() or Tracker.WIDTH
    frame.title.ready:SetWidth(math.max(40, width - (type(used) == 'number' and used or 120) - Tracker.INSET - 70))
    local _, rows = Tracker.Height()
    local shown = Tracker.folded and 0 or math.min(#lines, rows)
    Tracker.offset = math.max(0, math.min(Tracker.offset, #lines - shown))
    frame.title.collapse:SetNormalTexture(Tracker.folded and 'Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up'
        or 'Interface\\ChatFrame\\UI-ChatIcon-ScrollUp-Up')
    frame.title.zones:SetNormalTexture(Tracker.AnyExpanded() and 'Interface\\Buttons\\UI-MinusButton-Up'
        or 'Interface\\Buttons\\UI-PlusButton-Up')
    if Tracker.folded then
        frame.search:Hide(); frame.scrollbar:Hide(); frame.title.zones:Hide()
    else
        frame.search:Show(); frame.title.zones:Show()
        if frame.search:GetText() == '' and not frame.search:HasFocus() then frame.searchPlaceholder:Show() end
        ns.Nav.SyncScrollbar(frame.scrollbar, Tracker.offset, math.max(0, #lines - shown))
    end
    for i, line in ipairs(frame.lines) do
        local data = i <= shown and lines[i + Tracker.offset] or nil
        line.data = data
        if not data then line:Hide()
        else
            line:Show()
            line.xp:SetText(''); line.money:SetText('')
            if data.kind == 'header' then
                line.zoneBand:Show()
                -- zone headings and their counts in the game's gold system font (GameFontNormal), as the title
                Tracker.HeadingFont(line, true)
                line.left:SetText((data.folded and '+ ' or '- ') .. data.zone)
                line.right:SetText(ns.settings.questTrackerCounts ~= false and data.count or '')
            elseif data.kind == 'quest' then
                Tracker.HeadingFont(line, false)
                line.zoneBand:Hide()
                line.left:SetText(Tracker.QuestText(data.quest))
                local progress, color = Tracker.Progress(data.quest)
                line.right:SetText(Style.Text(color, progress))
                line.xp:SetText(Tracker.XPText(data.quest.xp))
                line.money:SetText(Tracker.MoneyText(data.quest.money))
            else
                Tracker.HeadingFont(line, false)
                line.zoneBand:Hide()
                if data.kind == 'empty' then
                    line.left:SetText(Style.Label('No quest matches this search'))
                else
                    local o = data.objective
                    line.left:SetText('    ' .. Style.Text(o.finished and Style.green or Style.white, o.text))
                end
                line.right:SetText('')
            end
        end
    end
    -- folded: only a bar with the count, the gear and the arrow (the framed template cannot be cut to its title)
    if Tracker.folded then frame:SetHeight(Tracker.FOLDED)
    else frame:SetHeight(Tracker.HEADER + Tracker.SEARCH + shown * Tracker.LINE + Tracker.BOTTOM) end
    Tracker.ApplyStyle()
    if frame.title.settings:IsShown() then frame.title.settings.Sync() end
end

-- What this client has, saved once per session (questTrackerProbe) so it can be read from the saved data: the game's
-- tracker frames that exist and are shown, other global frames whose name mentions a tracker or quest watch, and how
-- the quest log answers (C_QuestLog.GetInfo and the classic GetQuestLogTitle).
function Tracker.Probe()
    if Tracker.probed or not ns.db then return end
    Tracker.probed = true
    local probe = { at = time and time() or 0, frames = {}, others = {} }
    for _, name in ipairs(Tracker.GAME_FRAMES) do
        local frame = _G[name]
        if type(frame) == 'table' then
            local okShown, shown = call(frame.IsShown, frame)
            probe.frames[name] = okShown and (shown and 'shown' or 'hidden') or 'exists'
        end
    end
    for name, value in pairs(_G) do
        if #probe.others >= 30 then break end
        if type(name) == 'string' and type(value) == 'table' and (name:find('Tracker', 1, true) or name:find('QuestWatch', 1, true))
            and type(value.GetObjectType) == 'function' and not name:find('^TitanGathered') then
            probe.others[#probe.others + 1] = name
        end
    end
    table.sort(probe.others)
    local api = C_QuestLog or {}
    probe.logCount = Tracker.LogCount()
    local okInfo, info = call(api.GetInfo, 1)
    probe.getInfo = type(api.GetInfo) ~= 'function' and 'missing' or (okInfo and type(info) == 'table' and 'table' or (okInfo and 'empty' or 'error'))
    probe.openers = {}
    for _, name in ipairs({ 'QuestMapFrame_OpenToQuestDetails', 'QuestLog_OpenToQuest', 'OpenQuestLog', 'ToggleQuestLog' }) do
        if type(_G[name]) == 'function' then probe.openers[#probe.openers + 1] = name end
    end
    local okTitle = call(GetQuestLogTitle, 1)
    probe.logTitle = type(GetQuestLogTitle) ~= 'function' and 'missing' or (okTitle and 'ok' or 'error')
    ns.db.questTrackerProbe = probe
end

-- A reading of the quest log, coalesced: QUEST_LOG_UPDATE comes in bursts.
function Tracker.Refresh()
    if Tracker.pending then return end
    Tracker.pending = true
    local function run()
        Tracker.pending = nil
        if not ns.settings then return end
        Tracker.Defaults()
        pcall(Tracker.Probe)
        Tracker.ApplyReplace()
        if not Tracker.Enabled() then if Tracker.frame then Tracker.frame:Hide() end; return end
        Tracker.Create()
        local now = GetTime and GetTime() or 0
        Tracker.groups = Tracker.Read()
        Tracker.Changes(Tracker.groups, now)
        Tracker.Draw()
        -- close the objectives again when their time is up
        local soonest
        for _, at in pairs(Tracker.flash) do if at > now and (not soonest or at < soonest) then soonest = at end end
        if soonest and C_Timer and C_Timer.After then C_Timer.After(soonest - now + 0.05, Tracker.Draw) end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0.1, run) else run() end
end

-- Settings: the Options page of the module and the right-click menu.
setting = function(key, value)
    ns.settings[key] = value
    Tracker.ApplyStyle()
    Tracker.Refresh()
end

Tracker.STYLES = { { value = 'frame', label = 'Framed window' }, { value = 'plain', label = 'No frame, background only' } }
-- The settings that choose between two options, shown as dropdowns in the gear panel and on the Options page. A choice
-- keeps its saved form (booleans for the older switches): get returns the dropdown value, store the saved value.
Tracker.CHOICES = {
    { key = 'questTrackerAll', label = 'Quests', options = { { value = 'all', label = 'All quests' }, { value = 'watched', label = 'Watched quests' } },
        get = function() return ns.settings.questTrackerAll ~= false and 'all' or 'watched' end,
        store = function(value) return value == 'all' end },
    { key = 'questTrackerObjectives', label = 'Objectives', options = { { value = 'changes', label = 'When they change' }, { value = 'always', label = 'Always' } },
        get = function() return ns.settings.questTrackerObjectives == true and 'always' or 'changes' end,
        store = function(value) return value == 'always' end },
    { key = 'questTrackerIcons', label = 'Status icons', options = { { value = 'show', label = 'Show' }, { value = 'hide', label = 'Hide' } },
        get = function() return ns.settings.questTrackerIcons ~= false and 'show' or 'hide' end,
        store = function(value) return value == 'show' end },
    { key = 'questTrackerCounts', label = 'Counts', options = { { value = 'show', label = 'Show' }, { value = 'hide', label = 'Hide' } },
        get = function() return ns.settings.questTrackerCounts ~= false and 'show' or 'hide' end,
        store = function(value) return value == 'show' end },
    { key = 'questTrackerRewards', label = 'Rewards', options = { { value = 'hide', label = 'Hide' }, { value = 'xp', label = 'Experience' },
        { value = 'money', label = 'Money' }, { value = 'both', label = 'Experience and money' } },
        get = function() return ns.settings.questTrackerRewards or 'hide' end,
        store = function(value) return value end },
    { key = 'questTrackerStyle', label = 'Window style', options = Tracker.STYLES,
        get = function() return ns.settings.questTrackerStyle == 'plain' and 'plain' or 'frame' end,
        store = function(value) return value == 'plain' and 'plain' or 'frame' end },
}

function Tracker.ChoiceRow(index)
    local entry = Tracker.CHOICES[index]
    return { kind = 'choice', label = entry.label, options = function() return entry.options end, get = entry.get,
        set = function(value) setting(entry.key, entry.store(value)) end }
end

function Tracker.OptionRows()
    local function check(text, key, onWhenTrue)
        return { kind = 'check', label = text,
            get = function() if onWhenTrue then return ns.settings[key] == true end return ns.settings[key] ~= false end,
            set = function(value) setting(key, value) end }
    end
    local opacityOptions = {}
    for percent = 0, 100, 5 do opacityOptions[#opacityOptions + 1] = { value = percent, label = percent .. '%' } end
    return {
        { kind = 'note', text = 'Search by quest name or zone. Scroll with the mouse wheel or scrollbar, drag the title to move the tracker, and click a zone to fold it.' },
        { kind = 'header', text = 'Quest tracker' },
        check('Show the quest tracker', 'questTracker'),
        check("Replace the game's quest tracker", 'questTrackerReplace'),
        Tracker.ChoiceRow(1), Tracker.ChoiceRow(2), Tracker.ChoiceRow(3), Tracker.ChoiceRow(4), Tracker.ChoiceRow(5),
        Tracker.ChoiceRow(6),
        { kind = 'choice', label = 'Height', options = function() return Tracker.HEIGHTS end,
            get = function() return Tracker.HEIGHTS[(Tracker.Height())].value end,
            set = function(value) setting('questTrackerHeight', value) end },
        { kind = 'choice', label = 'Background opacity', options = function() return opacityOptions end,
            get = function() return math.floor((ns.settings.questTrackerAlpha or 0.8) * 20 + 0.5) * 5 end,
            set = function(value) setting('questTrackerAlpha', value / 100) end },
    }
end

if ns.Options and type(ns.Options.PAGES) == 'table' then
    local at = #ns.Options.PAGES + 1
    for index, page in ipairs(ns.Options.PAGES) do if page.id == 'diagnostics' then at = index end end
    table.insert(ns.Options.PAGES, at, { id = 'questTracker', name = 'Quest tracker', rows = Tracker.OptionRows })
end

if ns.Titan and ns.Titan.AddMenuExtension then
    ns.Titan.AddMenuExtension(function(root)
        local menu = root:CreateButton('Quest tracker')
        local function box(text, key, onWhenTrue)
            menu:CreateCheckbox(text, function()
                if onWhenTrue then return ns.settings[key] == true end
                return ns.settings[key] ~= false
            end, function()
                if onWhenTrue then setting(key, ns.settings[key] ~= true) else setting(key, ns.settings[key] == false) end
            end)
        end
        box('Show the quest tracker', 'questTracker')
        box("Replace the game's quest tracker", 'questTrackerReplace')
        box('Show all quests', 'questTrackerAll')
        box('Always show objectives', 'questTrackerObjectives', true)
        box('Show status icons', 'questTrackerIcons')
        box('Show counts', 'questTrackerCounts')
        local heights = menu:CreateButton('Height')
        for _, option in ipairs(Tracker.HEIGHTS) do
            local value = option.value
            heights:CreateRadio(option.label, function() return (ns.settings.questTrackerHeight or 'normal') == value end,
                function() setting('questTrackerHeight', value) end)
        end
        local rewards = menu:CreateButton('Rewards')
        for _, option in ipairs(Tracker.CHOICES[5].options) do
            local value = option.value
            rewards:CreateRadio(option.label, function() return (ns.settings.questTrackerRewards or 'hide') == value end,
                function() setting('questTrackerRewards', value) end)
        end
        local style = menu:CreateButton('Window style')
        for _, option in ipairs(Tracker.STYLES) do
            local value = option.value
            style:CreateRadio(option.label, function() return (ns.settings.questTrackerStyle or 'frame') == value end,
                function() setting('questTrackerStyle', value) end)
        end
    end)
end

if CreateFrame then
    local events = CreateFrame('Frame')
    for _, event in ipairs({ 'PLAYER_ENTERING_WORLD', 'QUEST_LOG_UPDATE', 'QUEST_WATCH_LIST_CHANGED', 'ZONE_CHANGED_NEW_AREA',
        'PLAYER_REGEN_ENABLED' }) do
        pcall(events.RegisterEvent, events, event)
    end
    events:SetScript('OnEvent', function(_, event)
        if event == 'PLAYER_REGEN_ENABLED' then
            if Tracker.deferred then Tracker.deferred = nil; Tracker.ApplyReplace() end
            return
        end
        Tracker.Refresh()
    end)
end
