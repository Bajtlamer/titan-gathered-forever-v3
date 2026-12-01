-- The quest tracker of the Quests module: reading the quest log, progress, objectives that open on a change, folded
-- zones, and hiding the game's tracker.
local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end
local function strip(text)
    return (tostring(text):gsub('|T[^|]*|t', ''):gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|c%a+', ''):gsub('|r', ''))
end

local log, objectives, ready, watched, combat, clock

local function load()
    log, objectives, ready, watched, combat, clock = {}, {}, {}, {}, false, 100
    _G.CreateFrame = nil                                             -- the module runs without frames here
    _G.GetTime = function() return clock end
    _G.GetRealmName = function() return 'Realm' end
    _G.GetRealZoneText = function() return 'Ashenvale' end
    _G.InCombatLockdown = function() return combat end
    _G.GetNumQuestLogEntries = function() return #log end
    _G.GetQuestLogTitle = function(i)
        local e = log[i]
        if e then return e.title, e.level, nil, e.header, false, e.complete, nil, e.questID end
    end
    _G.GetQuestDifficultyColor = function() return { r = 1, g = 1, b = 0 } end
    _G.C_QuestLog = { GetQuestWatchType = function(id) return watched[id] end }
    local ns = { characterID = 'Player-1-AAA', db = {}, settings = {}, IsPublic = function() return true end }
    ns.Style = { gold = 'ffffd100', white = 'ffffffff', gray = 'ff9d9d9d', green = 'ff20ff20', red = 'ffff2020',
        orange = 'ffff8020', Small = function() end, Note = function(tip, text) tip:AddLine(text) end }
    dofile('tests/style_stub.lua')(ns.Style)
    ns.QuestsView = { Objectives = function(id) return objectives[id] or {} end, Title = function(id) return 'Quest ' .. id end }
    ns.JournalPins = { Ready = function(id) return ready[id] == true end, InProgress = function() return true end }
    ns.QuestIncome = { Level = function() return 30 end, LogIndex = function() end, TurnInTarget = function() end }
    ns.ListWindow = { Zone = function() return 'Darkshore' end }
    _G.TitanGatheredForever = ns
    assert(loadfile('TitanGatheredForever_Quests/QuestTracker.lua'))('TitanGatheredForever_Quests', {})
    ns.QuestTracker.Defaults()
    return ns, ns.QuestTracker
end

test('the log is grouped by zone, the current zone first, with progress per quest', function()
    local ns, T = load()
    log = { { title = 'Darkshore', header = true }, { title = 'Making Do', level = 17, questID = 1 },
        { title = 'Ashenvale', header = true }, { title = 'Trek to Ashenvale', level = 19, questID = 2 },
        { title = 'Therylune', level = 18, questID = 3 }, { title = 'Lost', level = 20, questID = 4, complete = -1 } }
    objectives[1] = { { text = 'Kobold slain: 4/10', finished = false } }
    objectives[2] = { { text = 'a', finished = true }, { text = 'b', finished = false }, { text = 'c', finished = false } }
    ready[3] = true
    local groups = T.Read()
    eq(groups[1].zone, 'Ashenvale'); eq(#groups[1].quests, 3); eq(groups[2].zone, 'Darkshore')
    eq(T.Progress(groups[2].quests[1]), '4/10')
    eq(T.Progress(groups[1].quests[1]), '1/3')
    assert(T.Progress(groups[1].quests[2]):find('ReadyCheck-Ready', 1, true))   -- the green check instead of Ready
    eq(T.Progress(groups[1].quests[3]), 'Failed')
    eq(strip(T.QuestText(groups[2].quests[1])), ' [17] Making Do')
    assert(T.QuestText(groups[2].quests[1]):find('IncompleteQuestIcon', 1, true))     -- in progress: the silver mark
    assert(T.QuestText(groups[1].quests[2]):find('ActiveQuestIcon', 1, true))         -- ready: the yellow mark
    assert(T.QuestText(groups[1].quests[3]):find('ReadyCheck-NotReady', 1, true))     -- failed: the red cross
    ns.settings.questTrackerIcons = false
    eq(T.QuestText(groups[2].quests[1]):find('|T', 1, true), nil)
    ns.settings.questTrackerIcons = true
    -- only watched quests
    ns.settings.questTrackerAll = false; watched[2] = 0
    groups = T.Read()
    eq(#groups, 1); eq(groups[1].quests[1].questID, 2)
end)

test('quests under a header folded in the game log come from the records, under Other quests', function()
    local ns, T = load()
    log = { { title = 'Ashenvale', header = true }, { title = 'Trek', level = 19, questID = 2 } }
    ns.db.questIncome = { Realm = { ['Player-1-AAA'] = { [2] = { acceptedAt = 1 }, [9] = { acceptedAt = 5 }, [8] = { turnIns = 1 } } } }
    local groups = T.Read()
    eq(#groups, 2); eq(groups[2].zone, T.OTHER); eq(groups[2].quests[1].questID, 9); eq(groups[2].quests[1].level, 30)
end)

test('search filters quest names and keeps zone headings useful', function()
    local _, T = load()
    local groups = {
        { zone = 'Ashenvale', quests = { { title = 'Trek to Ashenvale' }, { title = 'Therylune Escape' } } },
        { zone = 'Darkshore', quests = { { title = 'The Absent Minded Prospector' } } },
    }
    local filtered, count = T.Filter(groups, 'THERYLUNE')
    eq(count, 1); eq(#filtered, 1); eq(filtered[1].zone, 'Ashenvale'); eq(filtered[1].quests[1].title, 'Therylune Escape')
    filtered, count = T.Filter(groups, 'dark')
    eq(count, 1); eq(filtered[1].zone, 'Darkshore')
    filtered, count = T.Filter(groups, 'no such quest')
    eq(count, 0); eq(#filtered, 0)
end)

test('objectives open under a quest whose progress changed and close again; folded zones hide their quests', function()
    local ns, T = load()
    log = { { title = 'Ashenvale', header = true }, { title = 'Trek', level = 19, questID = 2 } }
    objectives[2] = { { text = 'Wolf slain: 1/8', finished = false } }
    local groups = T.Read(); T.Changes(groups, clock)                -- the first reading only remembers
    local lines = T.Lines(groups, clock)
    eq(#lines, 2); eq(lines[1].kind, 'header'); eq(lines[2].kind, 'quest')
    objectives[2] = { { text = 'Wolf slain: 2/8', finished = false } }
    groups = T.Read(); T.Changes(groups, clock)
    lines = T.Lines(groups, clock)
    eq(#lines, 3); eq(lines[3].kind, 'objective'); eq(lines[3].objective.text, 'Wolf slain: 2/8')
    lines = T.Lines(groups, clock + T.FLASH + 1)                     -- the time is up
    eq(#lines, 2)
    ns.settings.questTrackerObjectives = true                        -- always shown
    eq(#T.Lines(groups, clock + 100), 3)
    ns.settings.questTrackerCollapsed.Ashenvale = true
    lines = T.Lines(groups, clock)
    eq(#lines, 1); eq(lines[1].folded, true); eq(lines[1].count, 1)
end)

test("the game's tracker is hidden while replaced, after combat, and shown again when it is not", function()
    local ns, T = load()
    local frame = { shown = true, scripts = {} }
    function frame:Hide() self.shown = false end
    function frame:Show() self.shown = true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
    function frame:IsShown() return self.shown end
    function frame:HookScript(name, fn) self.scripts[name] = fn end
    _G.QuestWatchFrame = frame
    local updated = 0
    _G.QuestWatch_Update = function() updated = updated + 1 end
    frame.alpha = 1
    function frame:SetAlpha(a) self.alpha = a end
    combat = true
    T.ApplyReplace()
    eq(frame.shown, true); eq(T.deferred, true); eq(frame.alpha, 0)  -- in combat only invisible
    combat = false; T.deferred = nil
    T.ApplyReplace()
    eq(frame.shown, false); eq(frame.alpha, 1)
    combat = true                                                    -- the game shows it mid-fight: invisible at once
    frame:Show()
    eq(frame.shown, true); eq(frame.alpha, 0); eq(T.deferred, true)
    combat = false; T.deferred = nil
    T.ApplyReplace()
    eq(frame.shown, false); eq(frame.alpha, 1)
    frame.shown = true; frame.scripts.OnShow(frame)                  -- the game shows it again: hidden again
    eq(frame.shown, false)
    ns.settings.questTrackerReplace = false
    T.ApplyReplace()
    eq(frame.shown, true); eq(updated, 1); eq(frame.alpha, 1)
    _G.QuestWatchFrame, _G.QuestWatch_Update = nil, nil
end)

test('the settings page and the menu entry are added by the module', function()
    local ns = load()
    local rows = ns.QuestTracker.OptionRows()
    local labels = {}
    for _, row in ipairs(rows) do if row.kind == 'check' then labels[#labels + 1] = row.label end end
    eq(#labels, 2); eq(labels[2], "Replace the game's quest tracker")
    local choices = {}
    for _, row in ipairs(rows) do if row.kind == 'choice' then choices[row.label] = row end end
    eq(choices['Window style'].get(), 'frame'); choices['Window style'].set('plain'); eq(ns.settings.questTrackerStyle, 'plain')
    eq(choices['Background opacity'].get(), 80); choices['Background opacity'].set(0); eq(ns.settings.questTrackerAlpha, 0)
    eq(choices['Background opacity'].options()[1].value, 0)
    eq(choices.Quests.get(), 'all'); choices.Quests.set('watched'); eq(ns.settings.questTrackerAll, false)
    eq(choices.Objectives.get(), 'changes'); choices.Objectives.set('always'); eq(ns.settings.questTrackerObjectives, true)
    eq(choices['Status icons'].get(), 'show'); choices['Status icons'].set('hide'); eq(ns.settings.questTrackerIcons, false)
    eq(choices.Rewards.get(), 'hide'); choices.Rewards.set('xp'); eq(ns.settings.questTrackerRewards, 'xp')
    for _, row in ipairs(rows) do if row.label == 'Show the quest tracker' then row.set(false) end end
    eq(ns.settings.questTracker, false)
end)

test('the log is read through C_QuestLog.GetInfo on WoW Forever, where GetQuestLogTitle fails', function()
    local ns, T = load()
    _G.GetQuestLogTitle = function() error('not on this client') end
    _G.GetNumQuestLogEntries = nil
    local info = { { title = 'Stonetalon Mountains', isHeader = true }, { title = 'On Guard in Stonetalon', level = 21, questID = 5 },
        { title = 'Hidden', isHidden = true, questID = 6 }, { title = 'The Day After', difficultyLevel = 27, level = 0, questID = 7 },
        { title = 'Lost', level = 20, questID = 8 } }
    _G.C_QuestLog.GetNumQuestLogEntries = function() return #info end
    _G.C_QuestLog.GetInfo = function(i) return info[i] end
    _G.C_QuestLog.IsFailed = function(id) return id == 8 end
    local groups = T.Read()
    eq(#groups, 1); eq(groups[1].zone, 'Stonetalon Mountains'); eq(#groups[1].quests, 3)
    eq(groups[1].quests[1].level, 21); eq(groups[1].quests[2].level, 27); eq(groups[1].quests[3].failed, true)
    eq(T.LogCount(), 5)
end)

test('the framed style shows the template with its background at the opacity; the plain style shows only a background', function()
    local ns, T = load()
    local function region(layer) return { layer = layer, alpha = 1, GetDrawLayer = function(self) return self.layer end,
        SetAlpha = function(self, a) self.alpha = a end } end
    local bg, border, insetBg = region('BACKGROUND'), region('BORDER'), region('BACKGROUND')
    local function shown() return { shown = true, Show = function(self) self.shown = true end, Hide = function(self) self.shown = false end } end
    local chrome = shown()
    chrome.GetRegions = function() return bg, border end
    chrome.Inset = { GetRegions = function() return insetBg end }
    local plain = shown(); plain.alpha = 1; plain.SetAlpha = function(self, a) self.alpha = a end
    T.frame = { chrome = chrome, plainBackground = plain, lines = {} }
    ns.settings.questTrackerAlpha = 0.4
    T.ApplyStyle()
    eq(chrome.shown, true); eq(plain.shown, false); eq(bg.alpha, 0.4); eq(insetBg.alpha, 0.4); eq(border.alpha, 1)
    ns.settings.questTrackerStyle = 'plain'; ns.settings.questTrackerAlpha = 0
    T.ApplyStyle()
    eq(chrome.shown, false); eq(plain.shown, true); eq(plain.alpha, 0)
    T.frame = nil
    -- the style and an opacity of 0 survive the defaults
    T.Defaults(); eq(ns.settings.questTrackerStyle, 'plain'); eq(ns.settings.questTrackerAlpha, 0)
    ns.settings.questTrackerStyle = 'odd'; T.Defaults(); eq(ns.settings.questTrackerStyle, 'frame')
end)

test('the probe saves which game tracker frames exist and how the quest log answers', function()
    local ns, T = load()
    _G.ObjectiveTrackerFrame = { IsShown = function() return true end, GetObjectType = function() return 'Frame' end }
    _G.C_QuestLog.GetInfo = function() return { title = 'x' } end
    T.Probe()
    local probe = ns.db.questTrackerProbe
    eq(probe.frames.ObjectiveTrackerFrame, 'shown'); eq(probe.frames.QuestWatchFrame, nil)
    eq(probe.others[1], 'ObjectiveTrackerFrame'); eq(probe.getInfo, 'table'); eq(probe.logTitle, 'ok')
    T.Probe(); eq(ns.db.questTrackerProbe, probe)                    -- once per session
    _G.ObjectiveTrackerFrame = nil
end)

test('one button expands every zone when one is folded, else folds them all', function()
    local ns, T = load()
    T.groups = { { zone = 'Ashenvale', quests = {} }, { zone = 'Darkshore', quests = {} } }
    eq(T.AnyExpanded(), true)
    T.ToggleZones()
    eq(ns.settings.questTrackerCollapsed.Ashenvale, true); eq(ns.settings.questTrackerCollapsed.Darkshore, true)
    eq(T.AnyExpanded(), false)
    T.ToggleZones()
    eq(next(ns.settings.questTrackerCollapsed), nil)
    ns.settings.questTrackerCollapsed = { Ashenvale = true }          -- one folded, one open: fold the rest
    T.ToggleZones()
    eq(ns.settings.questTrackerCollapsed.Darkshore, true)
end)

test('folded, the framed style shows a slim bar instead of the template; unfolded, the template again', function()
    local ns, T = load()
    local function shown() return { shown = true, Show = function(self) self.shown = true end, Hide = function(self) self.shown = false end } end
    local chrome, bar, plain = shown(), shown(), shown()
    chrome.GetRegions = function() end
    plain.SetAlpha = function() end
    T.frame = { chrome = chrome, bar = bar, plainBackground = plain, lines = {} }
    T.folded = true; T.ApplyStyle()
    eq(chrome.shown, false); eq(bar.shown, true); eq(plain.shown, false)
    T.folded = false; T.ApplyStyle()
    eq(chrome.shown, true); eq(bar.shown, false)
    ns.settings.questTrackerStyle = 'plain'; T.folded = true; T.ApplyStyle()
    eq(chrome.shown, false); eq(bar.shown, false); eq(plain.shown, true)
    T.frame, T.folded = nil, nil
end)

test('a click opens the quest in the game quest log, a right-click opens the Quests tab at it', function()
    local ns, T = load()
    local opened, shown
    _G.QuestMapFrame_OpenToQuestDetails = function(id) opened = id end
    ns.QuestsView.ShowQuest = function(id, title) shown = { id, title } end
    T.Click({ questID = 5, objectives = {} }, 'LeftButton')
    eq(opened, 5); eq(shown, nil)
    T.Click({ questID = 6, title = 'Trek', objectives = {} }, 'RightButton')
    eq(shown[1], 6); eq(shown[2], 'Trek'); eq(opened, 5)
    _G.QuestMapFrame_OpenToQuestDetails = nil                          -- the classic quest log
    local at
    _G.QuestLog_OpenToQuest = function(index) at = index end
    eq(T.OpenInLog({ questID = 7, index = 3 }), 'log'); eq(at, 3)
    _G.QuestLog_OpenToQuest = nil
    local selected, toggled
    _G.C_QuestLog.SetSelectedQuest = function(id) selected = id end
    _G.ToggleQuestLog = function() toggled = true end
    eq(T.OpenInLog({ questID = 8 }), 'toggle'); eq(selected, 8); eq(toggled, true)
    _G.ToggleQuestLog = nil
end)

test('rewards: experience and money of each quest, as optional columns and always in the tooltip', function()
    local ns, T = load()
    ns.Economy = { Coin = function(copper) return copper .. 'c' end }
    _G.C_QuestLog.GetInfo = function() end                            -- the quest-ID calls of WoW Forever
    _G.GetQuestLogRewardXP = function(id) return id == 5 and 370 or 0 end
    _G.GetQuestLogRewardMoney = function(id) return id == 5 and 125 or 0 end
    local xp, money = T.Rewards({ questID = 5 })
    eq(xp, 370); eq(money, 125)
    eq(strip(T.XPText(370)), '370 xp'); eq(T.XPText(0), ''); eq(T.MoneyText(125), '125c'); eq(T.MoneyText(nil), '')
    -- a classic client reads the selected entry and gets its selection back
    _G.C_QuestLog.GetInfo = nil
    local selected = 2
    _G.GetQuestLogSelection = function() return selected end
    _G.SelectQuestLogEntry = function(i) selected = i end
    _G.GetQuestLogRewardXP = function() return selected == 4 and 90 or 0 end
    _G.GetQuestLogRewardMoney = function() return selected == 4 and 40 or 0 end
    xp, money = T.Rewards({ questID = 9, index = 4 })
    eq(xp, 90); eq(money, 40); eq(selected, 2)
    -- the setting: hidden by default, then the chosen columns
    eq(ns.settings.questTrackerRewards, 'hide')
    local a, b = T.RewardColumns(); eq(a, false); eq(b, false)
    ns.settings.questTrackerRewards = 'both'; a, b = T.RewardColumns(); eq(a, true); eq(b, true)
    ns.settings.questTrackerRewards = 'odd'; T.Defaults(); eq(ns.settings.questTrackerRewards, 'hide')
    local tip = { lines = {} }
    function tip:AddLine(text) self.lines[#self.lines + 1] = strip(text) end
    function tip:AddDoubleLine(l, r) self.lines[#self.lines + 1] = strip(l) .. ' ' .. strip(r) end
    T.Tooltip(tip, { questID = 5, title = 'Trek', objectives = {}, xp = 370, money = 125 })
    local text = table.concat(tip.lines, '\n')
    assert(text:find('Experience 370 xp', 1, true), text); assert(text:find('Money 125c', 1, true), text)
    _G.GetQuestLogRewardXP, _G.GetQuestLogRewardMoney, _G.GetQuestLogSelection, _G.SelectQuestLogEntry = nil, nil, nil, nil
end)

test('a quest has the color of the game quest log: its difficulty for the player, else the level color', function()
    local _, T = load()
    _G.QuestDifficultyColors = { standard = { r = 0.25, g = 0.75, b = 0.25 }, difficult = { r = 1, g = 1, b = 0 } }
    local loaded = true
    _G.HaveQuestData = function() return loaded end
    _G.C_PlayerInfo = { GetContentDifficultyQuestForPlayer = function(id) return id == 1 and 1 or 2 end }
    eq(T.QuestColor({ questID = 1, level = 18 }), 'ff40bf40')                       -- green, as the log, not yellow
    eq(T.QuestColor({ questID = 2, level = 19 }), 'ffffff00')
    loaded = false                                                                  -- not loaded: the level color
    eq(T.QuestColor({ questID = 1, level = 18 }), 'ffffff00')
    _G.C_PlayerInfo, _G.HaveQuestData, _G.QuestDifficultyColors = nil, nil, nil
end)

test('counts can be hidden; the ready check and Failed stay', function()
    local ns, T = load()
    eq(ns.settings.questTrackerCounts, true)
    local quest = { objectives = { { text = 'Wolf slain: 2/8', finished = false } } }
    eq(T.Progress(quest), '2/8')
    ns.settings.questTrackerCounts = false
    eq(T.Progress(quest), '')
    quest.ready = true; assert(T.Progress(quest):find('ReadyCheck-Ready', 1, true))
    quest.failed = true; assert(T.Progress(quest):find('ReadyCheck-NotReady', 1, true))   -- the cross in the narrow column
    local choice
    for _, row in ipairs(T.OptionRows()) do if row.label == 'Counts' then choice = row end end
    eq(choice.get(), 'hide'); choice.set('show'); eq(ns.settings.questTrackerCounts, true)
end)

test('the height is short, normal or long: 12, 24 or 36 lines at once', function()
    local ns, T = load()
    eq(ns.settings.questTrackerHeight, 'normal')
    local index, rows = T.Height(); eq(index, 2); eq(rows, 24)
    ns.settings.questTrackerHeight = 'short'; index, rows = T.Height(); eq(index, 1); eq(rows, 12)
    ns.settings.questTrackerHeight = 'long'; index, rows = T.Height(); eq(index, 3); eq(rows, 36)
    eq(T.VISIBLE, 36)                                                -- the line pool covers the tallest height
    ns.settings.questTrackerHeight = 'odd'; T.Defaults(); eq(ns.settings.questTrackerHeight, 'normal')
    local choice
    for _, row in ipairs(T.OptionRows()) do if row.label == 'Height' then choice = row end end
    eq(choice.get(), 'normal'); choice.set('long'); eq(ns.settings.questTrackerHeight, 'long')
end)

test('the title notes how many quests are ready to turn in', function()
    local _, T = load()
    local groups = { { zone = 'A', quests = { { ready = true }, { ready = false } } }, { zone = 'B', quests = { { ready = true } } } }
    eq(strip(T.ReadyText(groups)), '2  ready to turn in')
    assert(T.ReadyText(groups):find('ActiveQuestIcon', 1, true))      -- the small yellow question mark
    eq(strip(T.ReadyText({ { zone = 'A', quests = { { ready = true } } } })), '1  ready to turn in')
    eq(T.ReadyText({ { zone = 'A', quests = { { ready = false } } } }), '')
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS quest tracker ' .. #tests .. ' checks')
