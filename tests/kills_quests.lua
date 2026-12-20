local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end
local function strip(text) return (tostring(text):gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '')) end

local SECRET = setmetatable({}, { __tostring = function() return 'secret' end })
local clock, wall, timers
local units

local function path(file)
    if file:find('^Quests/') then return 'TitanGatheredForever_Quests/' .. file:sub(8) end
    return 'TitanGatheredForever/' .. file
end

local function newNs()
    clock, wall, timers = 100, 1000000, {}
    units = { player = { guid = 'Player-1-AAA', xp = 100, max = 1000, level = 10 }, pet = { guid = 'Pet-0-1-1-1-1-99-1' } }
    _G.GetTime = function() return clock end
    _G.time = function() return wall end
    _G.GetRealmName = function() return 'Realm' end
    _G.UnitGUID = function(unit) return units[unit] and units[unit].guid end
    _G.UnitName = function(unit) return units[unit] and units[unit].name end
    _G.UnitLevel = function(unit) return units[unit] and units[unit].level end
    _G.UnitClassification = function(unit) return units[unit] and units[unit].classification end
    _G.UnitXP = function() return units.player.xp end
    _G.UnitXPMax = function() return units.player.max end
    _G.IsInInstance = function() return false, 'none' end
    _G.C_Map = { GetBestMapForUnit = function() return 1429 end,
        GetPlayerMapPosition = function() return { GetXY = function() return 0.4, 0.6 end } end,
        GetMapInfo = function(id) return { name = id == 1429 and 'Elwynn Forest' or ('Zone ' .. id) } end }
    _G.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    _G.C_QuestLog = { GetTitleForQuestID = function(id) if id == 7 then return 'Wolves Across the Border' end end,
        RequestLoadQuestByID = function(id) _G.requestedQuest = id end }
    _G.date = function(format, at) at = at or wall; return format:find('%%H') and 'D ' .. at .. ' T' or 'D ' .. at end
    local ns = { characterID = 'Player-1-AAA', db = { characters = {} }, settings = { columnSort = {} },
        IsPublic = function(value) return value ~= SECRET end }
    ns.Style = { gold = 'ffffd100', white = 'ffffffff', gray = 'ff9d9d9d', green = 'ff20ff20', yellow = 'ffffff00',
        cyan = 'ff53c9ff', violet = 'ffb48cfa', orange = 'ffff8020', Small = function() end, Section = function(tip, title) tip:AddLine(title) end }
    dofile('tests/style_stub.lua')(ns.Style)
    ns.VendorSales = { ExcludeWalletChanges = function() end }
    ns.LootIncome = { ExcludeWalletChanges = function() end }
    ns.Economy = { Coin = function(copper) return copper .. 'c' end }
    ns.ItemName = function(id) return 'Item ' .. id end
    _G.TitanGatheredForever = ns
    for _, file in ipairs({ 'QuestIncome.lua', 'Quests/QuestEvidence.lua', 'Kills.lua', 'Journal.lua', 'ListWindow.lua' }) do
        assert(loadfile(path(file)))('TitanGatheredForever', ns)
    end
    return ns
end

local function creature(npcID, spawn) return 'Creature-0-1-2-3-' .. npcID .. '-' .. (spawn or '0001') end
local function own(ns, npcID) return ns.db.kills.Realm['Player-1-AAA'].npcs[npcID] end

test('creature IDs are read from creature GUIDs only', function()
    local ns = newNs()
    eq(ns.Kills.NpcID(creature(299)), 299)
    eq(ns.Kills.NpcID('Vehicle-0-1-2-3-500-0001'), 500)
    eq(ns.Kills.NpcID('Player-1-AAA'), nil)
    eq(ns.Kills.NpcID('Pet-0-1-1-1-1-99-1'), nil)
    eq(ns.Kills.NpcID(SECRET), nil)
end)

test('killing blows are counted as yours, your pet\'s or your group\'s, with name, level, type and zone', function()
    local ns = newNs()
    units.target = { guid = creature(299, 'a'), name = 'Diseased Young Wolf', level = 2, classification = 'normal' }
    ns.Kills.PartyKill('Player-1-AAA', creature(299, 'a'))
    ns.Kills.PartyKill('Player-1-AAA', creature(299, 'a'))          -- the same death reported twice counts once
    units.target = nil
    ns.Kills.PartyKill('Pet-0-1-1-1-1-99-1', creature(299, 'b'))
    ns.Kills.PartyKill('Player-1-BBB', creature(299, 'c'))
    local entry = own(ns, 299)
    eq(entry.kills, 2); eq(entry.group, 1)
    eq(entry.name, 'Diseased Young Wolf'); eq(entry.minLevel, 2); eq(entry.maxLevel, 2); eq(entry.classification, 'normal')
    eq(entry.zones[1429], 3); eq(entry.firstAt, wall); eq(entry.lastAt, wall)
    ns.Kills.PartyKill('Player-1-AAA', 'Player-1-CCC')                -- players are PvP, not creatures
    eq(own(ns, 299).kills, 2)
end)

test('a creature seen before its death keeps its name; hidden kills are counted but not identified', function()
    local ns = newNs()
    units.nameplate3 = { guid = creature(6, 'x'), name = 'Kobold Vermin', level = 3, classification = 'elite' }
    ns.Kills.Remember('nameplate3')
    units.nameplate3 = nil
    ns.Kills.PartyKill('Player-1-AAA', creature(6, 'x'))
    eq(own(ns, 6).name, 'Kobold Vermin'); eq(own(ns, 6).classification, 'elite')
    ns.Kills.PartyKill(SECRET, creature(6, 'y'))                     -- the creature is known, the killer is not
    ns.Kills.PartyKill('Player-1-AAA', SECRET)
    eq(ns.db.kills.Realm['Player-1-AAA'].restricted, 1)
    eq(own(ns, 6).kills, 1); eq(own(ns, 6).hidden, 1)
end)

_G.COMBATLOG_XPGAIN_FIRSTPERSON = '%s dies, you gain %d experience.'
_G.COMBATLOG_XPGAIN_FIRSTPERSON_GROUP = '%s dies, you gain %d experience. (+%d group bonus)'
_G.COMBATLOG_XPGAIN_EXHAUSTION1 = '%s dies, you gain %d experience. (%s exp %s bonus)'
_G.COMBATLOG_XPGAIN_EXHAUSTION1_GROUP = '%s dies, you gain %d experience. (%s exp %s bonus, +%d group bonus)'

test('the bonus that arrives as a second gain right after a kill is kill experience', function()
    local ns = newNs()
    local spy = dofile('tests/daily_stub.lua')(); ns.Daily = spy
    ns.Journal.Start()
    ns.Kills.ReadExperience()
    ns.Kills.PartyKill(SECRET, SECRET)
    clock = clock + 0.2; units.player.xp = 160; ns.Kills.ReadExperience()      -- the base
    clock = clock + 0.1; units.player.xp = 175; ns.Kills.ReadExperience()      -- the group bonus
    eq(spy.Sum('Experience', 'kill'), 75); eq(spy.Sum('Experience', 'other'), 0)
    -- a readable kill: the creature gets both gains as one kill
    clock = clock + 10
    ns.Kills.PartyKill('Player-1-AAA', creature(40, 'a'))
    clock = clock + 0.2; units.player.xp = 215; ns.Kills.ReadExperience()
    clock = clock + 0.1; units.player.xp = 225; ns.Kills.ReadExperience()
    eq(own(ns, 40).xp, 50); eq(own(ns, 40).xpKills, 1)
    -- both gains before the kill event
    clock = clock + 10; units.player.xp = 265; ns.Kills.ReadExperience()
    clock = clock + 0.1; units.player.xp = 275; ns.Kills.ReadExperience()
    clock = clock + 0.1; ns.Kills.PartyKill('Player-1-AAA', creature(40, 'b'))
    eq(own(ns, 40).xp, 100); eq(own(ns, 40).xpKills, 2)
    eq(spy.Sum('Experience', 'kill'), 175); eq(spy.Sum('Experience', 'other'), 0)
    -- a gain well after the kill is not the kill's
    clock = clock + 10; units.player.xp = 300; ns.Kills.ReadExperience()
    for _, fn in ipairs(timers) do fn() end
    eq(spy.Sum('Experience', 'other'), 25)
end)

test('the experience message gives the group and rested bonus: in the day and in the named kill', function()
    local ns = newNs()
    local spy = dofile('tests/daily_stub.lua')(); ns.Daily = spy
    local data = function() return ns.db.kills.Realm['Player-1-AAA'] end
    ns.Kills.PartyKill(SECRET, SECRET)
    ns.Kills.ExperienceMessage('Defias Prisoner dies, you gain 52 experience. (+13 group bonus)')
    eq(data().named['Defias Prisoner'].xp, 65)
    clock = clock + 10
    ns.Kills.PartyKill(SECRET, SECRET)
    ns.Kills.ExperienceMessage('Defias Inmate dies, you gain 40 experience. (+40 exp Rested bonus, +10 group bonus)')
    eq(data().named['Defias Inmate'].xp, 90)
    clock = clock + 10
    ns.Kills.ExperienceMessage('Defias Captive dies, you gain 30 experience. (+30 exp Rested bonus)')   -- a readable kill
    eq(spy.Sum('ExperienceBonus', 'group'), 23); eq(spy.Sum('ExperienceBonus', 'rested'), 70)
    local parsed = ns.Kills.ParseExperience('Hamhock dies, you gain 120 experience.')
    eq(parsed.name, 'Hamhock'); eq(parsed.base, 120); eq(parsed.group, nil); eq(parsed.rested, nil)
    eq(ns.Kills.ParseExperience('You gain 50 experience.'), nil)
end)

test('a hidden kill counts in the day and its experience is kill experience', function()
    local ns = newNs()
    local spy = dofile('tests/daily_stub.lua')(); ns.Daily = spy
    ns.Journal.Start()
    ns.Kills.ReadExperience()
    ns.Kills.PartyKill(SECRET, SECRET)
    clock = clock + 0.3; units.player.xp = 160; ns.Kills.ReadExperience()
    eq(#spy.Calls('Count'), 1); eq(spy.Calls('Count')[1][2], 'kills')
    eq(spy.Sum('Experience', 'kill'), 60); eq(spy.Sum('Experience', 'other'), 0)
    eq(ns.db.kills.Realm['Player-1-AAA'].restricted, 1)
end)

test('the experience message names a hidden kill: one known creature of that name, or the name alone', function()
    local ns = newNs()
    local data = function() return ns.db.kills.Realm['Player-1-AAA'] end
    ns.Kills.PartyKill('Player-1-AAA', creature(1717, 'a'))           -- Hamhock, killed once where he could be read
    own(ns, 1717).name = 'Hamhock'
    clock = clock + 10
    ns.Kills.PartyKill(SECRET, SECRET)
    clock = clock + 0.2
    ns.Kills.ExperienceMessage('Hamhock dies, you gain 120 experience. (+24 group bonus)')
    eq(own(ns, 1717).hidden, 1); eq(own(ns, 1717).xp, 144); eq(own(ns, 1717).xpKills, 1)   -- with the group bonus
    eq(data().restricted, 0)
    -- a name nobody knows: listed by the name alone
    clock = clock + 10
    ns.Kills.ExperienceMessage('Defias Prisoner dies, you gain 80 experience.')   -- the message before the kill event
    clock = clock + 0.1
    ns.Kills.PartyKill(SECRET, SECRET)
    eq(data().named['Defias Prisoner'].hidden, 1); eq(data().named['Defias Prisoner'].xp, 80)
    local rows = ns.Kills.Rows(ns.db.kills, 'Realm')
    local prisoner
    for _, row in ipairs(rows) do if row.name == 'Defias Prisoner' then prisoner = row end end
    assert(prisoner and prisoner.npcID == nil and prisoner.hidden == 1 and prisoner.total == 1, 'a row by name')
    -- two creatures of one name: not guessed
    units.target = { guid = creature(501, 'a'), name = 'Defias Convict', level = 24 }; ns.Kills.Remember('target')
    units.target = { guid = creature(502, 'a'), name = 'Defias Convict', level = 25 }; ns.Kills.Remember('target')
    units.target = nil
    clock = clock + 10
    ns.Kills.PartyKill(SECRET, SECRET)
    ns.Kills.ExperienceMessage('Defias Convict dies, you gain 90 experience.')
    eq(data().named['Defias Convict'].hidden, 1); eq(data().npcs[501], nil)
    -- a readable kill: the message changes nothing, there is no hidden kill to name
    clock = clock + 10
    ns.Kills.PartyKill('Player-1-AAA', creature(1717, 'b'))
    ns.Kills.ExperienceMessage('Hamhock dies, you gain 120 experience.')
    eq(own(ns, 1717).kills, 2); eq(own(ns, 1717).hidden, 1)
    -- a message long after the kill does not name it
    clock = clock + 10
    ns.Kills.PartyKill(SECRET, SECRET)
    clock = clock + 5
    ns.Kills.ExperienceMessage('Hamhock dies, you gain 120 experience.')
    eq(own(ns, 1717).hidden, 1); eq(data().restricted, 1)
    ns.Kills.ExperienceMessage('secret'); ns.Kills.ExperienceMessage(SECRET)
end)

test('experience is given to a kill only when one kill meets one gain', function()
    local ns = newNs()
    ns.Kills.ReadExperience()                                        -- baseline
    ns.Kills.PartyKill('Player-1-AAA', creature(1, 'a'))
    clock = clock + 0.3; units.player.xp = 145; ns.Kills.ReadExperience()
    eq(own(ns, 1).xp, 45); eq(own(ns, 1).xpKills, 1)
    -- the gain arrives just before the kill event
    clock = clock + 10; units.player.xp = 190; ns.Kills.ReadExperience()
    clock = clock + 0.2; ns.Kills.PartyKill('Player-1-AAA', creature(1, 'b'))
    eq(own(ns, 1).xp, 90); eq(own(ns, 1).xpKills, 2)
    -- two kills, one gain: nobody can tell, nothing is attributed
    clock = clock + 10
    ns.Kills.PartyKill('Player-1-AAA', creature(2, 'a')); ns.Kills.PartyKill('Player-1-AAA', creature(2, 'b'))
    units.player.xp = 280; ns.Kills.ReadExperience()
    eq(own(ns, 2).kills, 2); eq(own(ns, 2).xp, nil)
    -- a gain too late after the kill is not the kill's
    clock = clock + 10; ns.Kills.PartyKill('Player-1-AAA', creature(3, 'a'))
    clock = clock + 5; units.player.xp = 300; ns.Kills.ReadExperience()
    eq(own(ns, 3).xp, nil)
    -- a level up adds the rest of the old level
    clock = clock + 10; ns.Kills.PartyKill('Player-1-AAA', creature(4, 'a'))
    units.player.xp, units.player.level, units.player.max = 20, 11, 1200; ns.Kills.ReadExperience()
    eq(own(ns, 4).xp, 720)
    -- quest experience is the quest's
    clock = clock + 10; ns.Kills.PartyKill('Player-1-AAA', creature(5, 'a'))
    ns.QuestIncome.TurnedIn(7, 0, 300)
    units.player.xp = 320; ns.Kills.ReadExperience()
    eq(own(ns, 5).xp, nil)
end)

test('kill rows sum the characters and pick the most common zone', function()
    local ns = newNs()
    ns.db.kills = { Realm = {
        A = { restricted = 1, npcs = { [299] = { name = 'Wolf', kills = 3, group = 1, xp = 90, xpKills = 2, minLevel = 2,
            maxLevel = 3, firstAt = 50, lastAt = 70, zones = { [12] = 3, [40] = 1 } } } },
        B = { restricted = 2, npcs = { [299] = { name = 'Wolf', kills = 2, group = 0, minLevel = 1, maxLevel = 2,
            firstAt = 40, lastAt = 60, zones = { [40] = 1 } }, [6] = { kills = 1, group = 0 } } },
    } }
    local rows, restricted = ns.Kills.Rows(ns.db.kills, 'Realm')
    eq(#rows, 2); eq(restricted, 3)
    local wolf = rows[1].npcID == 299 and rows[1] or rows[2]
    eq(wolf.kills, 5); eq(wolf.group, 1); eq(wolf.total, 6); eq(wolf.xp, 90); eq(wolf.xpKills, 2)
    eq(wolf.minLevel, 1); eq(wolf.maxLevel, 3); eq(wolf.firstAt, 40); eq(wolf.lastAt, 70); eq(wolf.mapID, 12)
    rows, restricted = ns.Kills.Rows(ns.db.kills, 'Realm', 'B')
    eq(#rows, 2); eq(restricted, 2)
    eq(#ns.Kills.Rows(ns.db.kills, 'Other'), 0)
end)

test('quests record acceptance, experience, money, zone and the time taken', function()
    local ns = newNs()
    ns.QuestIncome.Accepted(7)
    wall = wall + 600
    ns.QuestIncome.TurnedIn(7, 250, 450)
    ns.QuestIncome.Removed(7, false)                                 -- the turn-in already closed it
    eq(#timers, 0)
    local entry = ns.db.questIncome.Realm['Player-1-AAA'][7]
    eq(entry.copper, 250); eq(entry.turnIns, 1); eq(entry.xp, 450); eq(entry.xpTurnIns, 1)
    eq(entry.timeTotal, 600); eq(entry.timed, 1); eq(entry.mapID, 1429); eq(entry.acceptedAt, nil); eq(entry.accepts, 1)
    eq(entry.firstAt, wall); eq(entry.abandons, nil)
    eq(select(1, ns.QuestIncome.Total(ns.db.questIncome, 'Realm')), 250)
end)

test('the daily record counts the group kills too, the levels journal only the own ones', function()
    local ns = newNs()
    local spy = dofile('tests/daily_stub.lua')(); ns.Daily = spy
    ns.Journal.Start()
    ns.Kills.PartyKill('Player-1-AAA', creature(299, 'a'))
    ns.Kills.PartyKill('Player-1-BBB', creature(299, 'b'))
    ns.Kills.PartyKill('Player-1-BBB', creature(299, 'b'))           -- the same death once
    local kills = 0
    for _, call in ipairs(spy.Calls('Count')) do if call[2] == 'kills' then kills = kills + 1 end end
    eq(kills, 2)
    eq(own(ns, 299).kills, 1); eq(own(ns, 299).group, 1)
end)

test('quest money goes to the daily record, a turn-in without money does not', function()
    local ns = newNs()
    local spy = dofile('tests/daily_stub.lua')(); ns.Daily = spy
    ns.QuestIncome.TurnedIn(7, 250, 450)
    ns.QuestIncome.TurnedIn(9, 0, 100)
    eq(spy.Sum('Income', 'quest'), 250); eq(#spy.Calls('Income'), 1)
end)

test('a quest that leaves the log without a turn-in was abandoned; a turn-in right after the removal is not', function()
    local ns = newNs()
    ns.QuestIncome.Accepted(8)
    ns.QuestIncome.Removed(8, false)
    eq(#timers, 1); timers[1]()
    local entry = ns.db.questIncome.Realm['Player-1-AAA'][8]
    eq(entry.abandons, 1); eq(entry.acceptedAt, nil); eq(entry.abandonedAt, wall); eq(entry.turnIns, 0)
    ns.QuestIncome.Accepted(9)
    ns.QuestIncome.Removed(9, false)
    ns.QuestIncome.TurnedIn(9, 0, 100)
    timers[2]()
    eq(ns.db.questIncome.Realm['Player-1-AAA'][9].abandons, nil)
    ns.QuestIncome.Accepted(10)
    ns.QuestIncome.Removed(10, true)                                -- a replay quest is not abandoned
    eq(#timers, 2)
end)

test('quest rows give each quest a status and keep older turn-ins without experience unknown', function()
    local ns = newNs()
    ns.db.questIncome = { Realm = {
        A = { [1] = { copper = 10, turnIns = 1, firstAt = 5, lastAt = 5 },
              [2] = { copper = 0, turnIns = 0, acceptedAt = 9, acceptMapID = 12, accepts = 1 },
              [3] = { copper = 0, turnIns = 0, abandons = 1, abandonedAt = 8 } },
        B = { [1] = { copper = 5, turnIns = 2, xp = 300, xpTurnIns = 2, timeTotal = 100, timed = 2, firstAt = 3, lastAt = 20, mapID = 40 } },
    } }
    local rows = ns.QuestIncome.Rows(ns.db.questIncome, 'Realm')
    table.sort(rows, function(a, b) return a.questID < b.questID end)
    eq(#rows, 3)
    eq(rows[1].status, 'completed'); eq(rows[1].turnIns, 3); eq(rows[1].copper, 15); eq(rows[1].xp, 300)
    eq(rows[1].xpTurnIns, 2); eq(rows[1].firstAt, 3); eq(rows[1].lastAt, 20); eq(rows[1].mapID, 40); eq(rows[1].last, 20)
    eq(rows[2].status, 'open'); eq(rows[2].acceptedAt, 9); eq(rows[2].last, 9)
    eq(rows[3].status, 'abandoned'); eq(rows[3].last, 8)
    eq(#ns.QuestIncome.Rows(ns.db.questIncome, 'Realm', 'A'), 3)
    eq(#ns.QuestIncome.Rows(ns.db.questIncome, 'Realm', 'B'), 1)
end)

-- Window stubs: every frame records its template and scripts; texts are kept.
local created
local function installFrames()
    created = {}
    local function frame(template)
        local f = { template = template, scripts = {}, shown = true }
        created[#created + 1] = f
        return setmetatable(f, { __index = function(_, key)
            if key == 'SetScript' then return function(self, name, fn) self.scripts[name] = fn end end
            if key == 'SetText' then return function(self, value) rawset(self, 'text', value) end end
            if key == 'GetText' then return function(self) return rawget(self, 'text') or '' end end
            if key == 'IsShown' then return function(self) return self.shown end end
            if key == 'Show' then return function(self) self.shown = true end end
            if key == 'Hide' then return function(self) self.shown = false end end
            if key == 'GetStringWidth' then return function() return 40 end end
            return function(self)
                if key:match('^Create') then return frame() end
                if key == 'GetNumPoints' then return 0 end
                return self
            end
        end })
    end
    _G.CreateFrame = function(_, name, _, template)
        local f = frame(template); f.TitleText = frame()
        f.frameName = name; f.GetName = function(self) return self.frameName end
        return f
    end
    local tip = { lines = {} }
    function tip:SetOwner() self.lines = {} end
    function tip:AddLine(text) self.lines[#self.lines + 1] = text end
    function tip:AddDoubleLine(left, right) self.lines[#self.lines + 1] = left .. ' ' .. right end
    function tip:Show() end
    function tip:Hide() end
    _G.UIParent, _G.UISpecialFrames, _G.GameTooltip = frame(), {}, tip
    _G.PanelTemplates_SetNumTabs, _G.PanelTemplates_SetTab = nil, nil
    return tip
end

-- The core loads first, then the Quests module (its files run on the shared namespace).
-- The views open on This character (0.6.145); these tests look at all characters unless keepDefault is set.
local function loadViews(ns, keepDefault)
    for _, file in ipairs({ 'Navigation.lua', 'ColumnSort.lua', 'ListWindow.lua', 'KillsView.lua',
        'JournalView.lua', 'JournalPins.lua', 'Quests/QuestsView.lua' }) do
        assert(loadfile(path(file)))('TitanGatheredForever', ns)
    end
    if not keepDefault then
        ns.JournalView.character, ns.KillsView.character, ns.QuestsView.character = false, false, false
    end
end

local function cellsOf(window, index)
    local out = {}
    for i, cell in ipairs(window.lines[index].cells) do out[i] = strip(cell:GetText()) end
    return out
end

test('every character choice opens on This character, read when it is first used', function()
    local ns = newNs()
    installFrames()
    ns.characterID = nil                                   -- the views load before the character is known
    loadViews(ns, true)
    ns.characterID = 'Player-1-AAA'
    eq(ns.JournalView.character, 'Player-1-AAA')
    eq(ns.KillsView.character, 'Player-1-AAA')
    eq(ns.QuestsView.character, 'Player-1-AAA')
    ns.QuestsView.character = false                         -- a choice of the player stays
    eq(ns.QuestsView.character, false)
    ns.characterID = nil
    eq(ns.JournalView.character, false)                    -- no character known: All characters
    ns.characterID = 'Player-1-AAA'
    ns.db.characters['Player-1-BBB'] = { economyName = 'Alt' }
    local choices = ns.ListWindow.Characters({ Realm = { ['Player-1-BBB'] = {} } }, 'Realm')
    eq(choices[1].label, 'This character'); eq(choices[2].label, 'All characters'); eq(choices[3].label, 'Alt')
end)

test('creatures, rare creatures and quests open up to the level of the character', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    local L = ns.ListWindow
    eq(ns.KillsView.level, 'mine'); eq(ns.QuestsView.level, 'mine')
    UnitLevel = function() return 20 end
    eq(L.PlayerLevel(), 20)
    local rows = { { minLevel = 22 }, { minLevel = 20 }, {} }
    local kept, hidden = L.UpToLevel(rows, function(row) return row.minLevel end)
    eq(#kept, 2); eq(hidden, 1); eq(kept[1].minLevel, 20); eq(kept[2].minLevel, nil)
    UnitLevel = function() return nil end                  -- level not readable: every row
    kept, hidden = L.UpToLevel(rows, function(row) return row.minLevel end)
    eq(#kept, 3); eq(hidden, 0)
    UnitLevel = nil
    eq(strip(L.LevelHint('creatures', 0, 1, 20)), 'No creatures up to level 20. Choose All levels.')
    eq(L.LevelHint('creatures', 1, 1, 20), nil)
    local labels = {}
    for _, option in ipairs(ns.KillsView.levelFilter.options()) do labels[#labels + 1] = option.label end
    eq(table.concat(labels, ','), 'Up to my level,All levels')
    eq(ns.KillsView.levelFilter.modes.creatures, true); eq(ns.KillsView.levelFilter.modes.rares, true)
    eq(ns.KillsView.levelFilter.modes.drops, nil)
end)

test('the level hint names the level filter after the type filter, and drops are never cut by level', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    local K = ns.KillsView
    ns.Kills = { Rows = function() return { { npcID = 1, minLevel = 30, classification = 'elite' },
        { npcID = 2, minLevel = 10 } } end, Drops = function(rows) return rows end }
    UnitLevel = function() return 20 end
    K.kind = 'special'
    eq(#K.Rows(), 0)
    local creatures
    for _, mode in ipairs(K.modes) do if mode.value == 'creatures' then creatures = mode end end
    eq(strip(creatures.levelHint()), 'No creatures up to level 20. Choose All levels.')   -- not "no creature of this type"
    assert(creatures.levelHint():find(ns.Style.Value(20), 1, true), 'the level is styled as a value')
    K.kind = 'all'
    eq(#K.Rows(), 1); eq(creatures.levelHint(), nil)
    eq(#K.DropRows(), 2)                                     -- Creature drops has no level filter
    local Q = ns.QuestsView
    local income = ns.QuestIncome
    ns.QuestIncome = { Rows = function() return { { questID = 1, status = 'done', abandons = 0 },
        { questID = 2, status = 'open', abandons = 0 } } end, Level = function(id) return id == 1 and 30 or 5 end }
    Q.status = 'done'
    eq(#Q.Rows(), 0)
    local quests = Q.modes[1]
    eq(strip(quests.levelHint()), 'No quests up to level 20. Choose All levels.')
    Q.status = 'all'
    eq(#Q.Rows(), 1); eq(quests.levelHint(), nil)
    ns.QuestIncome = income
    UnitLevel = nil
end)

test('the Kills tab lists creatures sorted by your kills, with search, filters and no buttons', function()
    local ns = newNs()
    local tip = installFrames()
    loadViews(ns)
    ns.db.characters['Player-1-BBB'] = { economyName = 'Alt' }
    ns.db.kills = { Realm = {
        ['Player-1-AAA'] = { restricted = 4, npcs = {
            [299] = { name = 'Diseased Young Wolf', kills = 12, group = 0, xp = 90, xpKills = 2, minLevel = 1, maxLevel = 2,
                classification = 'normal', firstAt = 10, lastAt = 20, zones = { [1429] = 12 } },
            [6] = { name = 'Kobold Vermin', kills = 30, group = 2, classification = 'normal', lastAt = 30, zones = { [1429] = 1 } },
            [61] = { name = 'Thuros Lightfingers', kills = 1, group = 0, classification = 'rareelite', lastAt = 40, zones = {} } } },
        ['Player-1-BBB'] = { restricted = 0, npcs = { [113] = { kills = 3, group = 0 } } },
    } }
    local view = ns.Nav.views.journal
    eq(ns.Nav.tabs[#ns.Nav.tabs].id, 'journal'); eq(#ns.Nav.tabs, 10)   -- kills are views of the Journal tab, the Quests module adds Quests before it; Reagent use is in Statistics; My materials is first
    eq(ns.Nav.tabs[#ns.Nav.tabs - 1].id, 'quests')
    ns.Nav.Open('kills')
    eq(view.mode, 'creatures')
    local w = view.window
    eq(view.total, 4)
    local first = cellsOf(w, 1)
    eq(first[1], 'Kobold Vermin'); eq(first[4], '30'); eq(first[5], '2'); eq(first[6], 'n/a')
    eq(first[7], 'n/a'); eq(first[8], 'Elwynn Forest'); eq(first[9], 'D 30')
    local wolf = cellsOf(w, 2)
    eq(wolf[2], '1-2'); eq(wolf[3], 'Normal'); eq(wolf[6], '45')
    eq(cellsOf(w, 3)[1], 'Creature 113')
    assert(strip(w.footer:GetText()):find('46 killing blows by you, 2 by your group', 1, true))
    assert(strip(w.footer:GetText()):find('identified: 4', 1, true))
    -- hover
    w.lines[1].scripts.OnEnter(w.lines[1])
    assert(strip(table.concat(tip.lines, '\n')):find('Your killing blows 30', 1, true))
    -- search, then Escape clears it
    w.search:SetText('wolf'); w.search.scripts.OnTextChanged(w.search, true)
    eq(view.total, 1)
    w.search.scripts.OnEscapePressed(w.search)
    eq(view.total, 4); eq(w.search:GetText(), '')
    w.search:SetText('zzz'); w.search.scripts.OnTextChanged(w.search, true)
    eq(strip(w.empty:GetText()), 'Nothing matches this search.')
    w.search.scripts.OnEscapePressed(w.search)
    -- type filter and character filter
    ns.KillsView.kind = 'special'; view.Changed()
    eq(view.total, 1); eq(cellsOf(w, 1)[3], 'Rare elite')
    ns.KillsView.kind = 'all'; ns.KillsView.character = 'Player-1-BBB'; view.Changed()
    eq(view.total, 1)
    ns.JournalView.character, ns.KillsView.character = 'Player-1-ZZZ', 'Player-1-ZZZ'; view.Changed()   -- an alt with no kills
    eq(view.total, 0)
    eq(strip(w.empty:GetText()), 'Nothing recorded for this character. Choose All characters.')
    eq(ns.KillsView.character, 'Player-1-ZZZ')                     -- the choice is kept
    ns.KillsView.character = 'Player-1-BBB'
    local choices = ns.ListWindow.Characters(ns.db.kills, 'Realm')
    eq(choices[1].label, 'This character'); eq(choices[2].label, 'All characters'); eq(choices[3].label, 'Alt')
    -- sorting by the name column
    ns.KillsView.character = false
    view.sorter.buttons[1].scripts.OnClick()
    eq(cellsOf(w, 1)[1], 'Creature 113'); eq(cellsOf(w, 2)[1], 'Diseased Young Wolf')
    eq(ns.settings.columnSort.kills.column, 1)
    -- opening Kills again keeps the kill view that is shown; Quests switches to the quest view
    view.SetMode('rares'); ns.Nav.Open('kills'); eq(view.mode, 'rares')
    ns.Nav.Open('quests'); eq(view.mode, 'rares'); eq(ns.Nav.views.quests.window:IsShown(), true)   -- the Quests tab
    view.SetMode('creatures')
    -- the only plain buttons are the fallback tab strip
    local buttons = 0
    for _, f in ipairs(created) do if f.template == 'UIPanelButtonTemplate' then buttons = buttons + 1 end end
    eq(buttons, 2 * #ns.Nav.tabs)                                    -- two windows were opened: Journal and Quests
end)

test('the Buffs view lists buffs with players, failed casts and the last cast', function()
    local ns = newNs()
    installFrames()
    local spellInfo = _G.C_Spell
    _G.C_Spell = { GetSpellInfo = function(id) if id == 1244 then return { name = 'Power Word: Fortitude' } end end }
    assert(loadfile(path('Buffs.lua')))('TitanGatheredForever', ns)
    loadViews(ns)
    ns.db.buffs = { Realm = { ['Player-1-AAA'] = { days = {}, spells = { [1244] = { casts = 5, failed = 1, lastAt = 50,
        maps = { [1429] = 4, [1426] = 1 }, players = { ['Redbull Coco'] = { n = 3, lastAt = 50 }, ['Stef-Sidors'] = { n = 2, lastAt = 40 } } } } } } }
    local labels = {}
    for _, mode in ipairs(ns.JournalView.view.spec.modes) do labels[#labels + 1] = mode.label end
    local joined = table.concat(labels, ',')
    assert(joined:find('Chests,Buffs', 1, true), joined)
    ns.Nav.Open('journal')
    local view = ns.Nav.views.journal
    view.SetMode('buffs')
    local w = view.window
    eq(view.total, 1)
    local cells = cellsOf(w, 1)
    eq(cells[1], 'Power Word: Fortitude'); eq(cells[2], '5'); eq(cells[3], '2'); eq(cells[4], '1'); eq(cells[5], 'Elwynn Forest')
    local footer = strip(w.footer:GetText())
    assert(footer:find('5 casts', 1, true), footer); assert(footer:find('2 players', 1, true), footer)
    w.search:SetText('stef'); w.search.scripts.OnTextChanged(w.search, true)
    eq(view.total, 1)                                                -- a player name finds the buff
    w.search.scripts.OnEscapePressed(w.search)
    view.SetMode('levels')
    _G.C_Spell = spellInfo
end)

test('a list window of the adventures strip shows that strip only and leaves the main window open', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    ns.Nav.Open('journal')
    local journal = ns.Nav.views.journal.window
    ns.Nav.AddTab('adventures', { id = 'stripped', label = 'Stripped' })
    local view = ns.ListWindow.Create({ id = 'stripped', strip = 'adventures', frameName = 'TestStripWindow', title = 'Strip',
        columns = { { 'Name', 0, 100, 'text' } }, sortKey = 'stripped', rows = function() return {} end,
        cells = function() return { '' } end, what = 'rows', empty = 'Nothing.' })
    eq(ns.Nav.views.stripped, view)
    ns.Nav.Open('stripped')
    local w = view.window
    assert(w.tabButtons.stripped, 'its own tab'); eq(w.tabButtons.journal, nil)
    eq(w:IsShown(), true); eq(journal:IsShown(), true)
    eq(ns.Nav.lastIn.adventures, 'stripped'); eq(ns.Nav.last, 'journal')
end)

test('the Quests tab lists quests with names from the game, status filter, money, time and zone', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    ns.db.questIncome = { Realm = { ['Player-1-AAA'] = {
        [7] = { copper = 250, turnIns = 1, xp = 450, xpTurnIns = 1, timeTotal = 3900, timed = 1, firstAt = 50, lastAt = 50, mapID = 1429 },
        [8] = { copper = 0, turnIns = 0, acceptedAt = 60, acceptMapID = 1429, accepts = 1 },
        [9] = { copper = 40, turnIns = 1, firstAt = 30, lastAt = 30 },
    } } }
    _G.requestedQuest = nil
    ns.Nav.Open('quests')
    local view = ns.Nav.views.quests
    eq(view.mode, 'quests')
    local w = view.window
    eq(view.total, 3)
    local open = cellsOf(w, 1)                                       -- newest activity first
    eq(open[1], 'Quest 8'); eq(open[2], 'n/a'); eq(open[3], 'In progress'); eq(open[4], '0'); eq(open[5], 'n/a')
    assert(_G.requestedQuest ~= nil)
    local done = cellsOf(w, 2)
    eq(done[1], 'Wolves Across the Border'); eq(done[3], 'Completed'); eq(done[5], '450'); eq(done[6], '250c')
    eq(done[7], '1h 05m'); eq(done[8], 'Elwynn Forest'); eq(done[9], 'D 50')
    local old = cellsOf(w, 3)
    eq(old[5], 'n/a'); eq(old[7], 'n/a'); eq(old[8], 'n/a')
    ns.QuestsView.status = 'open'; view.Changed()
    eq(view.total, 1)
    ns.QuestsView.status = 'all'; view.Changed()
    w.search:SetText('wolves'); w.search.scripts.OnTextChanged(w.search, true)
    eq(view.total, 1)
    -- a quest name that arrives later redraws the list once
    ns.QuestsView.DataLoaded(); ns.QuestsView.DataLoaded()
    eq(#timers, 1)
    assert(strip(w.footer:GetText()):find('Listed: 1 turn-ins, 450 experience, 250c', 1, true))
end)

test('the tooltip of a quest in progress lists its objectives from the game quest log', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    _G.C_QuestLog.GetQuestObjectives = function(id)
        if id == 7 then return { { text = 'Diseased Timber Wolf slain: 3/8', finished = false }, { text = 'Wolf pelt: 2/2', finished = true } } end
    end
    local tip = { lines = {} }
    function tip:AddLine(text) self.lines[#self.lines + 1] = strip(text) end
    function tip:AddDoubleLine(left, right) self.lines[#self.lines + 1] = strip(left) .. ' ' .. strip(right) end
    ns.Style.Note = function(t, text) t:AddLine(text) end
    ns.Style.Section = function(t, title) t:AddLine(title) end
    local row = { questID = 7, status = 'open', turnIns = 0, xp = 0, xpTurnIns = 0, copper = 0, timed = 0, timeTotal = 0,
        accepts = 1, abandons = 0 }
    ns.QuestsView.Tooltip(tip, row)
    local text = table.concat(tip.lines, '|')
    assert(text:find('Objectives|Diseased Timber Wolf slain: 3/8|Wolf pelt: 2/2', 1, true), text)
    -- a completed quest has no objectives section
    tip.lines = {}
    row.status, row.turnIns = 'completed', 1
    ns.QuestsView.Tooltip(tip, row)
    assert(not table.concat(tip.lines, '|'):find('Objectives', 1, true))
    _G.C_QuestLog.GetQuestObjectives = nil
end)

test('quests in progress show level, objective progress, running time and the turn-in zone from the quest database', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    ns.QuestSeed = { quests = { [8] = { 4, 1, { 197 }, { 500 } }, [9] = { 12, 10, { 197 }, { -56 } }, [7] = { 6, 5, { 197 }, { 198 } } },
        places = { [500] = { n = 'Remy Two Times', m = 0, x = -9000, y = -100 }, [-56] = { n = 'Old Chest' }, [198] = { n = 'Deputy Willem' } } }
    ns.NpcSources = { WorldPlace = function(m, x, y) if m == 0 then return 1429, 0.42, 0.65 end end,
        IsHighlighted = function() return false end }
    local Q = ns.QuestIncome
    -- level from the log first, else the database
    eq(Q.Level(8), 4)
    _G.GetQuestLogIndexByID = function(id) return id == 8 and 2 or 0 end
    _G.GetQuestLogTitle = function(i) if i == 2 then return 'Kobold Camp Cleanup', 5, nil, false, false, nil, nil, 8 end end
    eq(Q.Level(8), 5)
    -- the taker of the database, placed from its world position, or a name only
    local target = Q.SeedTarget(8)
    eq(target.npcID, 500); eq(target.name, 'Remy Two Times'); eq(target.mapID, 1429); eq(target.source, 'database')
    eq(target.confirmed, false)
    local chest = Q.SeedTarget(9)
    eq(chest.name, 'Old Chest'); eq(chest.mapID, nil); eq(chest.object, true)
    -- a place the addon recorded for that NPC wins over the Classic spawn
    ns.db.questEnders = { Realm = { [500] = { name = 'Remy Two Times', mapID = 1436, x = 0.5, y = 0.5, quests = {} } } }
    eq(Q.SeedTarget(8).mapID, 1436); eq(Q.SeedTarget(8).confirmed, true)
    ns.db.questEnders = nil
    eq(Q.TurnInTarget(8).source, 'database')
    -- the row: level, progress, running time and where it goes
    _G.C_QuestLog.GetQuestObjectives = function(id)
        if id == 8 then return { { text = 'Kobold Vermin slain: 4/10', finished = false }, { text = 'Candle: 1/1', finished = true } } end
    end
    _G.C_QuestLog.IsOnQuest = function(id) return id == 8 end
    local now = time()
    ns.db.questIncome = { Realm = { ['Player-1-AAA'] = {
        [8] = { copper = 0, turnIns = 0, acceptedAt = now - 7200, acceptMapID = 1429, accepts = 1 },
        [7] = { copper = 10, turnIns = 1, firstAt = 50, lastAt = 50, mapID = 1429 } } } }
    ns.Nav.Open('quests')
    local w = ns.Nav.views.quests.window
    local rows = {}
    for i = 1, 2 do local c = cellsOf(w, i); rows[c[1]] = c end
    local open = rows['Kobold Camp Cleanup'] or rows['Quest 8']
    eq(open[2], '5'); eq(open[3], '1 of 2 done'); eq(open[7], '2h 00m'); eq(open[8], 'Elwynn Forest')
    local done = rows['Wolves Across the Border']
    eq(done[2], '6'); eq(done[8], 'Elwynn Forest')
    _G.GetQuestLogIndexByID, _G.GetQuestLogTitle, _G.C_QuestLog.GetQuestObjectives, _G.C_QuestLog.IsOnQuest = nil, nil, nil, nil
end)

test('a quest of this character whose objectives are done is ready to turn in, with the game marks before the names', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    ns.Style.Icon = function(texture, _, whole) return whole and ('[' .. texture:match('[^\\]+$') .. ']') or '' end
    ns.db.questIncome = { Realm = { ['Player-1-AAA'] = {
        [7] = { copper = 250, turnIns = 1, firstAt = 50, lastAt = 50 },
        [8] = { copper = 0, turnIns = 0, acceptedAt = 60, accepts = 1 },
        [10] = { copper = 0, turnIns = 0, acceptedAt = 70, accepts = 1 },
        [11] = { copper = 0, turnIns = 0, abandons = 1, abandonedAt = 40 },
    } } }
    local ready = _G.C_QuestLog.ReadyForTurnIn
    _G.C_QuestLog.ReadyForTurnIn = function(id) return id == 10 end
    ns.Nav.Open('quests')
    local view, w = ns.Nav.views.quests, ns.Nav.views.quests.window
    local first = cellsOf(w, 1)                                      -- newest activity first: quest 10
    eq(first[1], '[ActiveQuestIcon]Quest 10'); eq(first[3], 'Ready to turn in')
    local second = cellsOf(w, 2)
    eq(second[1], '[IncompleteQuestIcon]Quest 8'); eq(second[3], 'In progress')
    eq(cellsOf(w, 3)[1], '[ReadyCheck-Ready]Wolves Across the Border')
    eq(cellsOf(w, 4)[1], '[ReadyCheck-NotReady]Quest 11')
    ns.QuestsView.status = 'ready'; view.Changed()
    eq(view.total, 1)
    ns.QuestsView.status = 'open'; view.Changed()
    eq(view.total, 1)
    -- another character's quest log cannot be read: its quests stay in progress
    ns.characterID = 'Player-1-BBB'
    ns.QuestsView.status, ns.QuestsView.character = 'all', 'Player-1-AAA'; view.Changed()
    eq(cellsOf(w, 1)[3], 'In progress')
    ns.QuestsView.character, ns.characterID = false, 'Player-1-AAA'
    _G.C_QuestLog.ReadyForTurnIn = ready
end)

test('a list opens the map so that Escape closes the map alone and the list stays or comes back', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    ns.db.questIncome = { Realm = { ['Player-1-AAA'] = { [8] = { copper = 0, turnIns = 0, acceptedAt = 60, accepts = 1 } } } }
    local hooks, opened, maximized = {}, {}, false
    _G.WorldMapFrame = { HookScript = function(self, event, fn) hooks[event] = fn end, IsMaximized = function() return maximized end,
        Show = function() end, SetMapID = function(self, id) opened[#opened + 1] = id end }
    _G.UISpecialFrames = {}
    ns.Nav.Open('quests')
    local view = ns.Nav.views.quests
    local name = view.window:GetName()
    _G.UISpecialFrames = { 'OtherFrame', name }
    local function escapable() for _, entry in ipairs(UISpecialFrames) do if entry == name then return true end end return false end
    ns.QuestsView.status = 'open'; view.Changed()
    -- the small map: the list stays open beside it, out of the Escape list while the map is open
    timers = {}
    ns.Nav.ShowMap(1429)
    eq(opened[1], 1429); eq(view.window:IsShown(), true); eq(escapable(), false)
    hooks.OnHide()                                                   -- Escape closed the map
    eq(escapable(), false)                                           -- not in the same keypress
    eq(#timers, 1); timers[1]()
    eq(escapable(), true); eq(view.window:IsShown(), true); eq(ns.QuestsView.status, 'open')
    -- the full-screen map: the list steps aside and comes back one frame after the map closed
    maximized, timers = true, {}
    ns.Nav.ShowMap(1429)
    eq(view.window:IsShown(), false); eq(escapable(), false)
    hooks.OnHide()
    eq(view.window:IsShown(), false)
    timers[1]()
    eq(view.window:IsShown(), true); eq(view.mode, 'quests'); eq(ns.QuestsView.status, 'open'); eq(escapable(), true)
    -- a later close of the map opens nothing
    hooks.OnHide(); eq(ns.Nav.returnTo, nil)
    ns.QuestsView.status = 'all'
    _G.WorldMapFrame = nil
end)

test('durations are short and readable', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    local D = ns.ListWindow.Duration
    eq(D(45), '45s'); eq(D(720), '12m'); eq(D(7500), '2h 05m'); eq(D(3 * 86400 + 4 * 3600), '3d 4h')
end)

test('the loot window of dead creatures is counted once per corpse, with money and items', function()
    local ns = newNs()
    _G.Enum = { LootSlotType = { Item = 1, Money = 2 } }
    local slotTypes = { [1] = 2, [2] = 1, [3] = 1, [4] = 1 }
    _G.GetLootSlotType = function(slot) return slotTypes[slot] end
    ns.Kills.PartyKill('Player-1-AAA', creature(299, 'a'))
    ns.Kills.PartyKill('Player-1-BBB', creature(299, 'b'))
    local slots = {
        { slot = 1, sources = { creature(299, 'a'), creature(299, 'b') },
            sourceQuantities = { [creature(299, 'a')] = 50, [creature(299, 'b')] = 30 } },
        { slot = 2, itemID = 2589, quantity = 2, sources = { creature(299, 'a') }, sourceQuantities = {} },
        { slot = 3, itemID = 2589, quantity = 1, sources = { creature(299, 'b') }, sourceQuantities = {} },
        { slot = 4, itemID = 765, quantity = 1, sources = { creature(299, 'b'), creature(7, 'alive') },
            sourceQuantities = { [creature(299, 'b')] = 1, [creature(7, 'alive')] = 1 } },
    }
    ns.Kills.Loot(slots)
    ns.Kills.Loot(slots)                                             -- LOOT_READY and LOOT_OPENED: still once
    local entry = own(ns, 299)
    eq(entry.looted, 2); eq(entry.moneyCorpses, 2); eq(entry.copper, 80)
    eq(entry.drops[2589], 2); eq(entry.quantities[2589], 3); eq(entry.drops[765], 1)
    eq(own(ns, 7), nil)                                              -- a living creature (pickpocket) is not loot
    local rows = ns.Kills.Rows(ns.db.kills, 'Realm')
    local drops = ns.Kills.Drops(rows)
    eq(#drops, 2)
    table.sort(drops, function(a, b) return a.itemID < b.itemID end)
    eq(drops[1].itemID, 765); eq(drops[1].chance, 0.5); eq(drops[2].chance, 1); eq(drops[2].quantity, 3)
end)

test('rare creatures are recorded once per spawn with the place they were seen', function()
    local ns = newNs()
    units.target = { guid = creature(61, 'one'), name = 'Thuros Lightfingers', level = 15, classification = 'rareelite' }
    ns.Kills.Remember('target'); ns.Kills.Remember('target')
    units.target.guid = creature(61, 'two')
    ns.Kills.Remember('target')
    units.target = { guid = creature(6, 'x'), name = 'Kobold', level = 2, classification = 'normal' }
    ns.Kills.Remember('target')
    local rare = ns.db.rares.Realm[61]
    eq(rare.sightings, 2); eq(rare.name, 'Thuros Lightfingers'); eq(#rare.spots, 1); eq(rare.spots[1].count, 2)
    eq(rare.spots[1].mapID, 1429); eq(rare.spots[1].x, 0.4)
    eq(ns.db.rares.Realm[6], nil)
    ns.Kills.PartyKill('Player-1-AAA', creature(61, 'two'))
    local rows = ns.Kills.Rares(ns.db.rares, ns.db.kills, 'Realm')
    eq(#rows, 1); eq(rows[1].kills, 1); eq(rows[1].sightings, 2); eq(rows[1].mapID, 1429)
    _G.IsInInstance = function() return true, 'party' end
    units.target = { guid = creature(62, 'i'), name = 'Dungeon Rare', classification = 'rare' }
    ns.Kills.Remember('target')
    eq(ns.db.rares.Realm[62].sightings, 1); eq(ns.db.rares.Realm[62].spots, nil)   -- no map spots inside instances
end)

test('levels keep the time played and the experience by source', function()
    local ns = newNs()
    ns.Journal.Start()
    local levels = ns.db.levels.Realm['Player-1-AAA']
    eq(levels[10].partial, true)
    ns.Kills.ReadExperience()
    ns.Kills.PartyKill('Player-1-AAA', creature(1, 'a'))
    clock = clock + 0.2; units.player.xp = 150; ns.Kills.ReadExperience()          -- kill
    ns.QuestIncome.TurnedIn(7, 0, 200); units.player.xp = 350; ns.Kills.ReadExperience()   -- quest
    clock = clock + 20; units.player.xp = 400; ns.Kills.ReadExperience()          -- exploration: waits for a kill
    eq(#timers, 1); timers[1]()
    eq(levels[10].kill, 50); eq(levels[10].quest, 200); eq(levels[10].other, 50)
    eq(levels[10].kills, 1); eq(levels[10].quests, 1)
    clock = clock + 100
    ns.Journal.LevelUp(11)
    eq(levels[10].played, 120); eq(levels[11].reachedAt, wall); eq(levels[11].partial, nil)
    clock = clock + 30
    local rows = ns.Journal.LevelRows('Realm')
    table.sort(rows, function(a, b) return a.level < b.level end)
    eq(#rows, 2); eq(rows[2].played, 30); eq(rows[2].current, true)
    ns.Journal.Stop()
    eq(levels[11].played, 30)
end)

test('a level under way when recording began gets a date: first seen, the daily records or an estimate', function()
    local ns = newNs()
    ns.Journal.Start()
    local levels = ns.db.levels.Realm['Player-1-AAA']
    eq(levels[10].partial, true); eq(levels[10].seenAt, wall); eq(levels[10].reachedAt, nil)
    local rows = ns.Journal.LevelRows('Realm')
    eq(rows[1].startedAt, wall); eq(rows[1].started, 'seen')
    -- Older records without a date: the first day of the daily records at that level, written into the record.
    local realTime = time
    _G.time = function(t) if type(t) == 'table' then return t.year * 10000 + t.month * 100 + t.day end return wall end
    levels[1] = { played = 2640, kill = 418, quest = 0, other = 0, kills = 8, quests = 0, deaths = 0, partial = true }
    levels[2] = { played = 480, kill = 813, quest = 80, other = 0, kills = 18, quests = 1, deaths = 0, reachedAt = 5000 }
    ns.db.daily = { Realm = { ['Player-1-AAA'] = { days = {
        ['2026-12-15'] = { levelFirst = 1, levelLast = 3 }, ['2026-12-14'] = { levelFirst = 1, levelLast = 1 },
        ['2026-12-16'] = { levelFirst = 4, levelLast = 5 } } } } }
    ns.Journal.Start()
    eq(levels[1].seenAt, 20261214); eq(levels[1].seenDay, true); eq(levels[1].reachedAt, nil)
    -- Another character with no daily record: the next level's date minus the time played, an estimate.
    ns.db.levels.Realm['Player-2-BBB'] = { [7] = { played = 600, kill = 0, quest = 0, other = 0, kills = 0, quests = 0,
        deaths = 0, partial = true }, [8] = { played = 10, kill = 0, quest = 0, other = 0, kills = 0, quests = 0, deaths = 0,
        reachedAt = 9000 } }
    local other = ns.Journal.LevelRows('Realm', 'Player-2-BBB')
    table.sort(other, function(a, b) return a.level < b.level end)
    eq(other[1].startedAt, 8400); eq(other[1].started, 'estimate'); eq(other[2].startedAt, 9000); eq(other[2].started, 'reached')
    local mine = ns.Journal.LevelRows('Realm', 'Player-1-AAA')
    table.sort(mine, function(a, b) return a.level < b.level end)
    eq(mine[1].startedAt, 20261214); eq(mine[1].started, 'day')
    _G.time = realTime
end)

test('the current level recorded before first-seen dates, with no daily record, is dated now at login', function()
    local ns = newNs()
    ns.db.levels = { Realm = { ['Player-1-AAA'] = { [10] = { played = 965, kill = 0, quest = 0, other = 0, kills = 1,
        quests = 0, deaths = 0, partial = true } } } }
    ns.Journal.Start()
    eq(ns.db.levels.Realm['Player-1-AAA'][10].seenAt, wall)
    eq(ns.db.levels.Realm['Player-1-AAA'][10].seenDay, nil)
end)

test('the game /played gives the exact time at a level under way when recording began', function()
    local ns = newNs()
    ns.Journal.Start()
    local levels = ns.db.levels.Realm['Player-1-AAA']
    clock = clock + 60
    ns.Journal.TimePlayed(5000, 2640)                         -- the game: 44 minutes at this level
    eq(levels[10].played, 2640); eq(levels[10].playedExact, true); eq(levels[10].partial, true)
    clock = clock + 30
    ns.Journal.Stop()
    eq(levels[10].played, 2670)                               -- measured on from the answer
    ns.Journal.TimePlayed(5000, 'x'); ns.Journal.TimePlayed(SECRET, SECRET)
    eq(levels[10].played, 2670)
    -- A level reached while recording is measured whole: the answer changes nothing.
    ns.Journal.Start(); ns.Journal.LevelUp(11); clock = clock + 10
    ns.Journal.TimePlayed(6000, 999)
    eq(levels[11].played, 0); eq(levels[11].playedExact, nil)
    local rows = ns.Journal.LevelRows('Realm')
    table.sort(rows, function(a, b) return a.level < b.level end)
    eq(rows[1].playedExact, true)
end)

test('the Journal asks /played itself only when no answer came and the level needs it, without the chat line', function()
    local ns = newNs()
    local asked, shown = 0, 0
    _G.RequestTimePlayed = function() asked = asked + 1; _G.ChatFrame_DisplayTimePlayed(1, 2) end
    _G.ChatFrame_DisplayTimePlayed = function() shown = shown + 1 end
    local original = _G.ChatFrame_DisplayTimePlayed
    ns.Journal.Start()
    eq(#timers, 1); timers[1]()
    eq(asked, 1); eq(shown, 0)
    ns.Journal.TimePlayed(5000, 100)
    eq(_G.ChatFrame_DisplayTimePlayed, original)              -- restored after the answer
    _G.ChatFrame_DisplayTimePlayed(1, 2); eq(shown, 1)
    timers = {}
    ns.Journal.Start()                                        -- exact now: no second question
    eq(#timers, 0)
    -- An answer asked by another addon (Titan Panel) before the timer: no question either.
    local other = newNs()
    asked = 0
    other.Journal.Start(); other.Journal.TimePlayed(5000, 100)
    timers[1](); eq(asked, 0)
    _G.RequestTimePlayed, _G.ChatFrame_DisplayTimePlayed = nil, nil
end)

test('the Levels view shows the date a level began: reached, first seen or estimated, and the tooltip says which', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    local V = ns.JournalView
    ns.Style.Note = ns.Style.Note or function(tip, text) tip:AddLine(text) end
    local base = { character = 'Player-1-AAA', level = 1, played = 2640, kill = 0, quest = 0, other = 0, kills = 0,
        quests = 0, deaths = 0, partial = true }
    local function row(extra) local r = {}; for k, v in pairs(base) do r[k] = v end; for k, v in pairs(extra) do r[k] = v end; return r end
    local function tipOf(r)
        local lines = {}
        local tip = { AddLine = function(_, text) lines[#lines + 1] = strip(text) end,
            AddDoubleLine = function(_, a, b) lines[#lines + 1] = strip(a) .. '=' .. strip(b) end }
        V.LevelTooltip(tip, r)
        return table.concat(lines, '|')
    end
    eq(strip(V.LevelCells(row({ startedAt = 500, started = 'seen' }))[2]), 'D 500')
    eq(V.LevelSort(row({ startedAt = 500, started = 'seen' }), 2), 500)
    assert(tipOf(row({ startedAt = 500, started = 'seen' })):find('First seen=D 500 T', 1, true))
    assert(tipOf(row({ startedAt = 500, started = 'day' })):find('First seen=D 500|', 1, true))
    assert(tipOf(row({ startedAt = 500, started = 'estimate' })):find('Began about=D 500|', 1, true))
    assert(tipOf(row({ partial = false, startedAt = 500, started = 'reached' })):find('Reached=D 500 T', 1, true))
    eq(strip(V.LevelCells(row({}))[2]), 'n/a')
    eq(strip(V.LevelCells(row({}))[3]), 'at least 44m')
    eq(strip(V.LevelCells(row({ playedExact = true }))[3]), '44m')
    assert(tipOf(row({ playedExact = true })):find('time comes from the game', 1, true))
end)

test('deaths keep the place, the level and the lethal blow of the death recap', function()
    local ns = newNs()
    ns.Journal.Start()
    ns.Journal.Died({ { overkill = -1, sourceName = 'Young Wolf' }, { overkill = 12, sourceName = 'Hogger', spellName = 'Melee' } })
    ns.Journal.Died(nil)
    local deaths = ns.db.deaths.Realm['Player-1-AAA']
    eq(#deaths, 2); eq(deaths[1].killer, 'Hogger'); eq(deaths[1].spell, 'Melee'); eq(deaths[1].mapID, 1429)
    eq(deaths[1].x, 0.4); eq(deaths[1].level, 10); eq(deaths[1].place, 'world'); eq(deaths[2].killer, nil)
    eq(ns.db.levels.Realm['Player-1-AAA'][10].deaths, 2)
    eq(#ns.Journal.DeathRows('Realm'), 2)
    eq(ns.Journal.Killer({ { overkill = SECRET, sourceName = 'Hidden' } }), nil)
end)

test('reputation gains and losses are found by comparing two readings', function()
    local ns = newNs()
    local factions = { { factionID = 72, name = 'Stormwind', currentStanding = 3000, reaction = 5 },
        { factionID = 1, name = 'Alliance', isHeader = true, currentStanding = 0 } }
    local hidden = { factionID = 47, name = 'Ironforge', currentStanding = 100, reaction = 4 }
    _G.C_Reputation = {
        GetNumFactions = function() return #factions end,
        GetFactionDataByIndex = function(index) return factions[index] end,
        GetFactionDataByID = function(id) if id == 47 then return hidden end; for _, f in ipairs(factions) do if f.factionID == id then return f end end end,
    }
    factions[3] = hidden
    ns.Journal.ScanFactions()                                        -- baseline, nothing recorded
    eq(ns.db.reputation, nil)
    factions[1].currentStanding = 3025
    factions[3] = nil                                                -- its header was collapsed
    hidden.currentStanding = 110
    ns.Journal.ScanFactions()
    factions[1].currentStanding = 3015
    ns.Journal.ScanFactions()
    local rep = ns.db.reputation.Realm['Player-1-AAA']
    eq(rep[72].gained, 25); eq(rep[72].lost, 10); eq(rep[72].gains, 1); eq(rep[72].reaction, 5)
    eq(rep[47].gained, 10); eq(rep[1], nil)
    local rows = ns.Journal.ReputationRows('Realm')
    table.sort(rows, function(a, b) return a.factionID < b.factionID end)
    eq(rows[2].today, 15); eq(rows[2].week, 15); eq(rows[2].name, 'Stormwind')
end)

test('quest givers, the turn-in NPC and the items received are recorded', function()
    local ns = newNs()
    units.questnpc = { guid = creature(197, 'g'), name = 'Marshal McBride' }
    _G.GetQuestID = function() return 7 end
    ns.QuestIncome.Detail()
    ns.QuestIncome.Accepted(7)
    local entry = ns.db.questIncome.Realm['Player-1-AAA'][7]
    eq(entry.giver, 197)
    local giver = ns.db.questGivers.Realm[197]
    eq(giver.name, 'Marshal McBride'); eq(giver.mapID, 1429); eq(giver.x, 0.4); eq(giver.quests[7], true)
    units.questnpc = { guid = creature(198, 't'), name = 'Deputy Willem' }
    ns.QuestIncome.Complete()
    _G.GetNumQuestRewards = function() return 1 end
    _G.GetNumQuestChoices = function() return 3 end
    _G.GetQuestItemLink = function(kind, index) return 'item:' .. (kind == 'reward' and 100 or 200 + index) .. ':0' end
    _G.GetQuestItemInfo = function(kind) return 'x', 'icon', kind == 'reward' and 5 or 1 end
    ns.QuestIncome.RewardChosen(2)
    ns.QuestIncome.TurnedIn(7, 10, 100)
    eq(entry.turnInNpc, 198); eq(entry.turnInName, 'Deputy Willem'); eq(entry.rewards[100], 5); eq(entry.rewards[202], 1)
    eq(entry.chosen, 202)
    local rows = ns.QuestIncome.Rows(ns.db.questIncome, 'Realm')
    eq(rows[1].giver, 197); eq(rows[1].turnInName, 'Deputy Willem'); eq(rows[1].rewards[202], 1)
end)

test('the turn-in place comes from an earlier turn-in, the way point or the NPC named in the quest log text', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    local Q = ns.QuestIncome
    -- a turn-in records the NPC and the place for the realm
    units.questnpc = { guid = creature(198, 't'), name = 'Deputy Willem' }
    _G.GetQuestID = function() return 7 end
    Q.Accepted(7)
    Q.Complete()
    Q.TurnedIn(7, 0, 50)
    local ender = ns.db.questEnders.Realm[198]
    eq(ender.name, 'Deputy Willem'); eq(ender.mapID, 1429); eq(ender.quests[7], true)
    local learned = Q.TurnInTarget(7)
    eq(learned.npcID, 198); eq(learned.mapID, 1429); eq(learned.source, 'learned')
    -- a quest in the log: the objectives text names a known NPC
    ns.db.questGivers = { Realm = { [300] = { name = 'Gryan Stoutmantle', mapID = 1436, x = 0.56, y = 0.47, quests = {} },
        [301] = { name = 'Gryan', mapID = 1436, x = 0.1, y = 0.1, quests = {} } } }
    _G.GetQuestLogIndexByID = function(id) return id == 12 and 4 or 0 end
    local selected = 2
    _G.GetQuestLogSelection = function() return selected end
    _G.SelectQuestLogEntry = function(i) selected = i end
    _G.GetQuestLogQuestText = function()
        if selected == 4 then return 'The wolves are a menace.', 'Bring 8 Stringy Wolf Meat to Gryan Stoutmantle at Sentinel Hill.' end
        return 'other', 'other'
    end
    local named = Q.TurnInTarget(12)
    eq(named.npcID, 300); eq(named.mapID, 1436); eq(named.source, 'log')
    eq(selected, 2)                                                  -- the quest log selection is restored
    -- the probe keeps what the client answered, for reading the saved data
    local sample = ns.db.questTargetProbe.quests[12]
    eq(sample.objectivesText, 'Bring 8 Stringy Wolf Meat to Gryan Stoutmantle at Sentinel Hill.')
    eq(sample.apis.GetQuestLogQuestText, true); eq(sample.apis.GetNextWaypoint, false)
    -- the client's way point wins over the text
    _G.C_QuestLog.GetNextWaypoint = function(id) if id == 12 then return 1437, 0.2, 0.3 end end
    local waypoint = Q.TurnInTarget(12)
    eq(waypoint.mapID, 1437); eq(waypoint.source, 'waypoint')
    _G.C_QuestLog.GetNextWaypoint = nil
    -- nothing known: no target, the giver is not assumed
    eq(Q.TurnInTarget(99), nil)
    -- the Quests list shows the target and a click opens it on the map
    ns.db.questIncome.Realm['Player-1-AAA'][12] = { copper = 0, turnIns = 0, acceptedAt = 5, giver = 197 }
    local shown
    ns.ListWindow.ShowOnMap = function(npcID, mapID) shown = { npcID, mapID } end
    ns.NpcSources = { IsHighlighted = function(id) return shown and shown[1] == id end }
    local row = { questID = 12, status = 'open', giver = 197, turnIns = 0, xp = 0, xpTurnIns = 0, copper = 0, timed = 0,
        accepts = 1, abandons = 0 }
    ns.QuestsView.Click(row)
    eq(shown[1], 300); eq(shown[2], 1436)
    -- the map pin of the clicked quest at the turn-in NPC
    local nodes = ns.JournalPins.List(1436)
    local found
    for _, node in ipairs(nodes) do if node.npcID == 300 then found = node end end
    eq(found.kind, 'QuestTurnInOpen'); eq(found.quests[12], true)
    _G.GetQuestLogIndexByID, _G.GetQuestLogSelection, _G.SelectQuestLogEntry, _G.GetQuestLogQuestText = nil, nil, nil, nil
end)

test('only givers of quests in progress get a pin, a round gray question mark, never the yellow exclamation mark', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    ns.db.questGivers = { Realm = {
        [197] = { name = 'Marshal McBride', mapID = 1429, x = 0.4, y = 0.6, quests = { [7] = true, [8] = true } },
        [198] = { name = 'Done Giver', mapID = 1429, x = 0.3, y = 0.3, quests = { [9] = true } } } }
    ns.db.rares = { Realm = { [61] = { name = 'Thuros', sightings = 2, classification = 'rareelite',
        spots = { { mapID = 1429, x = 0.5, y = 0.5, at = 9, count = 2 }, { mapID = 12, x = 0.1, y = 0.1, at = 8 } } } } }
    ns.db.questIncome = { Realm = { ['Player-1-AAA'] = { [7] = { copper = 0, turnIns = 1 }, [9] = { copper = 0, turnIns = 1 } } } }
    local onQuest = { [8] = true }
    _G.C_QuestLog.IsOnQuest = function(id) return onQuest[id] == true end
    local lit = {}
    ns.NpcSources = { IsHighlighted = function(id) return lit[id] == true end }
    local nodes = ns.JournalPins.List(1429)
    eq(#nodes, 2); eq(nodes[1].kind, 'QuestGiver'); eq(nodes[1].npcID, 197); eq(nodes[2].kind, 'RareCreature')
    eq(nodes[2].count, 2)
    -- the gray question mark of the game, never its yellow exclamation mark
    assert(loadfile('TitanGatheredForever/PinStyle.lua'))('TitanGatheredForever', ns)
    local icon = ns.PinStyle.Icon(nil, 'QuestGiver')
    assert(icon:find('IncompleteQuestIcon', 1, true)); assert(not icon:find('Available', 1, true))
    local tip = { lines = {} }
    function tip:AddLine(text) self.lines[#self.lines + 1] = strip(text) end
    function tip:AddDoubleLine(left, right) self.lines[#self.lines + 1] = strip(left) .. ' ' .. strip(right) end
    ns.Style.Note = function(t, text) t:AddLine(text) end
    ns.JournalPins.FillTooltip(tip, nodes[1])
    eq(tip.lines[1], 'Marshal McBride'); eq(tip.lines[3], 'Quest 8 In progress')     -- in progress first
    eq(tip.lines[4], 'Wolves Across the Border Completed')
    -- objectives done: the game marks the turn-in itself, so the addon pin goes away
    _G.C_QuestLog.IsComplete = function(id) return id == 8 end
    eq(#ns.JournalPins.List(1429), 1)
    local redraws = 0
    ns.JournalPins.Redraw = function() redraws = redraws + 1 end
    ns.db.questIncome.Realm['Player-1-AAA'][8] = { copper = 0, turnIns = 0, acceptedAt = 5 }
    ns.JournalPins.LogChanged()                                      -- first look only remembers
    ns.JournalPins.LogChanged(); eq(redraws, 0)                      -- nothing changed
    _G.C_QuestLog.IsComplete = nil
    ns.JournalPins.LogChanged(); eq(redraws, 1)                      -- the quest counts as open again
    -- the client says complete although an objective is not done: the quest log decides, not ready
    _G.C_QuestLog.IsComplete = function() return true end
    _G.C_QuestLog.GetQuestObjectives = function() return { { text = 'Wolf killed: 3/8', finished = false } } end
    eq(ns.JournalPins.Ready(8), false)
    _G.C_QuestLog.GetQuestObjectives = function() return { { text = 'Wolf killed: 8/8', finished = true } } end
    eq(ns.JournalPins.Ready(8), true)
    _G.GetQuestLogIndexByID = function(id) return id == 8 and 3 or 0 end
    _G.GetQuestLogTitle = function(i) if i == 3 then return 'Quest 8', 10, nil, false, false, nil end end
    eq(ns.JournalPins.Ready(8), false)                               -- the log entry is not complete
    _G.GetQuestLogTitle = function(i) if i == 3 then return 'Quest 8', 10, nil, false, false, 1 end end
    eq(ns.JournalPins.Ready(8), true)
    _G.GetNumQuestLeaderBoards = function() return 2 end
    _G.GetQuestLogLeaderBoard = function(i) return 'objective ' .. i, 'monster', i == 1 end
    eq(ns.JournalPins.Ready(8), false)                               -- the second objective of the log is open
    -- an escort: the event objective stays unfinished after it is done; the complete log entry decides
    _G.GetQuestLogLeaderBoard = function(i) return 'objective ' .. i, i == 1 and 'monster' or 'event', i == 1 end
    eq(ns.JournalPins.Ready(8), true)
    _G.C_QuestLog.GetQuestObjectives = function() return { { text = 'Escort', type = 'event', finished = false } } end
    eq(ns.JournalPins.Ready(8), true)
    _G.GetQuestLogTitle = function(i) if i == 3 then return 'Quest 8', 10, nil, false, false, nil end end
    eq(ns.JournalPins.Ready(8), false)                               -- not complete: the event still counts
    _G.C_QuestLog.IsComplete, _G.C_QuestLog.GetQuestObjectives = nil, nil
    _G.GetQuestLogIndexByID, _G.GetQuestLogTitle, _G.GetNumQuestLeaderBoards, _G.GetQuestLogLeaderBoard = nil, nil, nil, nil
    eq(#ns.JournalPins.List(1429), 2)
    ns.db.questIncome.Realm['Player-1-AAA'][8] = nil
    -- the quest is turned in: the pin goes away
    onQuest[8] = nil
    eq(#ns.JournalPins.List(1429), 1)
    -- a giver shown from the Quests list keeps a pin, as a plain note
    lit[198] = true
    local shown = ns.JournalPins.List(1429)
    eq(#shown, 2); eq(shown[1].kind, 'QuestGiverPast')
    assert(not ns.PinStyle.Icon(nil, 'QuestGiverPast'):find('Quest', 1, true))
    lit[198] = nil
    -- a quest clicked in the list: its giver shows the mark of that quest's state, as the list does
    lit[198] = true
    for status, kind in pairs({ ready = 'QuestGiverReady', completed = 'QuestGiverDone', abandoned = 'QuestGiverAbandoned' }) do
        ns.JournalPins.focus = { npcID = 198, status = status }
        eq(ns.JournalPins.List(1429)[1].kind, kind)
    end
    assert(ns.PinStyle.Icon(nil, 'QuestGiverReady'):find('ActiveQuestIcon', 1, true))
    assert(ns.PinStyle.Icon(nil, 'QuestGiverDone'):find('ReadyCheck%-Ready'))
    ns.JournalPins.FillTooltip(tip, { kind = 'QuestGiverReady', npcID = 198 })
    ns.JournalPins.focus, lit[198] = nil, nil
    -- without the quest log API the record decides
    _G.C_QuestLog.IsOnQuest = nil
    ns.db.questIncome.Realm['Player-1-AAA'][8] = { copper = 0, turnIns = 0, acceptedAt = 5 }
    eq(ns.JournalPins.List(1429)[1].kind, 'QuestGiver')
    ns.settings.mapQuestGivers = false
    eq(#ns.JournalPins.List(1429), 1)
    ns.settings.mapRareCreatures = false
    eq(#ns.JournalPins.List(1429), 0); eq(ns.JournalPins.Enabled(), false)
end)

test('views are chosen in a combo box; the Journal tab lists levels, deaths and reputation', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    ns.db.kills = { Realm = { ['Player-1-AAA'] = { restricted = 0, npcs = {
        [299] = { name = 'Wolf', kills = 2, group = 0, looted = 2, moneyCorpses = 2, copper = 30, drops = { [2589] = 1 },
            quantities = { [2589] = 2 } } } } } }
    ns.db.rares = { Realm = { [61] = { name = 'Thuros', sightings = 1, spots = { { mapID = 1429, x = 0.5, y = 0.5, at = 9 } } } } }
    local kills = ns.Nav.views.journal
    ns.Nav.Open('kills')
    local w = kills.window
    eq(cellsOf(w, 1)[7], '15c')                                     -- money per looted corpse
    kills.SetMode('drops')
    eq(kills.total, 1); eq(cellsOf(w, 1)[1], 'Item 2589'); eq(cellsOf(w, 1)[5], '50.0%'); eq(cellsOf(w, 1)[6], '2.0')
    eq(ns.settings.listModes.journal, 'drops')
    kills.SetMode('rares')
    eq(kills.total, 1); eq(cellsOf(w, 1)[1], 'Thuros'); eq(cellsOf(w, 1)[7], '50.0, 50.0')
    eq(w.filters[3].shown, false); eq(w.filters[2].shown, true)    -- the type filter belongs to the other views
    eq(w.filters[4].shown, true)                                   -- the level filter of creatures and rare creatures
    eq(w.filters[5], nil)                                          -- the status filter is the Quests tab's
    eq(w.headers.rares.shown, true); eq(w.headers.creatures.shown, false)
    ns.db.levels = { Realm = { ['Player-1-AAA'] = { [10] = { played = 3700, kill = 100, quest = 50, other = 5, kills = 4,
        quests = 1, deaths = 0, partial = true } } } }
    ns.db.deaths = { Realm = { ['Player-1-AAA'] = { { at = 77, mapID = 1429, x = 0.1, y = 0.2, level = 10, place = 'world',
        killer = 'Hogger' } } } }
    ns.Nav.Open('journal')
    local journal = ns.Nav.views.journal
    local jw = journal.window
    journal.SetMode('levels')
    eq(journal.total, 1)
    local level = cellsOf(jw, 1)
    eq(level[1], '10'); eq(level[3], 'at least 1h 01m'); eq(level[4], '100')
    journal.SetMode('deaths')
    local death = cellsOf(jw, 1)
    eq(death[2], 'Elwynn Forest'); eq(death[3], '10.0, 20.0'); eq(death[5], 'Open world'); eq(death[6], 'Hogger')
    jw.search:SetText('hogger'); jw.search.scripts.OnTextChanged(jw.search, true)
    eq(journal.total, 1)
    jw.search.scripts.OnEscapePressed(jw.search)
    journal.SetMode('reputation')
    eq(journal.total, 0); eq(strip(jw.empty:GetText()), 'No reputation change recorded yet.')
end)

test('a window larger than the screen is scaled down to fit, tabs included; on a large screen it keeps its size', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    local scaled
    local window = { SetScale = function(_, v) scaled = v end, GetScale = function() return scaled or 1 end }
    _G.UIParent.GetWidth = function() return 1920 end
    _G.UIParent.GetHeight = function() return 1080 end
    ns.Nav.FitToScreen(window)
    eq(scaled, nil)
    _G.UIParent.GetWidth = function() return 800 end
    _G.UIParent.GetHeight = function() return 600 end
    ns.Nav.FitToScreen(window)
    assert(scaled < 1 and scaled * ns.Nav.WIDTH <= 800 - 8 + 1e-6)
    assert(scaled * (ns.Nav.HEIGHT + ns.Nav.TAB_DEPTH) <= 600 - 8 + 1e-6)
end)

test('a quest pin is the silver question mark with a drop shadow; a reused pin hides the shadow', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    assert(loadfile('TitanGatheredForever/PinStyle.lua'))('TitanGatheredForever', ns)
    local function region()
        local r = { shown = false }
        function r:SetTexture(t) self.file = t end
        function r:SetVertexColor(...) self.color = { ... } end
        function r:ClearAllPoints() end
        function r:SetPoint() end
        function r:Show() self.shown = true end
        function r:Hide() self.shown = false end
        return r
    end
    local pin = { texture = region() }
    function pin:CreateTexture() return region() end
    ns.PinStyle.Badge(pin, 'QuestGiver')
    local shadow = pin.tgfShadow
    eq(shadow.shown, true); assert(shadow.file:find('IncompleteQuestIcon', 1, true)); eq(shadow.color[1], 0)
    ns.PinStyle.Badge(pin, 'Trainer')
    eq(shadow.shown, false)
end)

local failed = 0
test('a removal the game marks as completed is a turn-in, also when QUEST_TURNED_IN comes late or never', function()
    local ns = newNs()
    local done = {}
    _G.C_QuestLog.IsQuestFlaggedCompleted = function(id) return done[id] == true end
    local Q = ns.QuestIncome
    -- the event comes 40 seconds late: counted once, with its money
    Q.Accepted(20); done[20] = true
    Q.Removed(20, false)
    timers[1]()                                                      -- one second: completed, so it waits
    eq(#timers, 2)
    local entry = ns.db.questIncome.Realm['Player-1-AAA'][20]
    eq(entry.abandons, nil); eq(entry.turnIns, 0)
    Q.TurnedIn(20, 75, 300)
    timers[2]()                                                      -- the wait ends: already counted
    eq(entry.turnIns, 1); eq(entry.copper, 75); eq(entry.untracked, nil)
    -- no event at all: a turn-in without amounts, its money and experience unknown
    Q.Accepted(21); done[21] = true
    wall = wall + 120
    Q.Removed(21, false)
    timers[3](); timers[4]()
    entry = ns.db.questIncome.Realm['Player-1-AAA'][21]
    eq(entry.turnIns, 1); eq(entry.untracked, 1); eq(entry.copper, 0); eq(entry.xpTurnIns, nil); eq(entry.timeTotal, 120)
    eq(entry.acceptedAt, nil); eq(entry.abandons, nil)
    local rows = Q.Rows(ns.db.questIncome, 'Realm')
    for _, row in ipairs(rows) do if row.questID == 21 then eq(row.untracked, 1); eq(row.status, 'completed') end end
    -- not completed: abandoned as before
    Q.Accepted(22)
    Q.Removed(22, false)
    timers[5]()
    eq(ns.db.questIncome.Realm['Player-1-AAA'][22].abandons, 1)
    _G.C_QuestLog.IsQuestFlaggedCompleted = nil
end)

test('older abandons the game marks as completed, and open quests that left the log, are repaired once', function()
    local ns = newNs()
    _G.C_QuestLog.IsQuestFlaggedCompleted = function(id) return id == 30 or id == 32 end
    _G.GetNumQuestLogEntries = function() return 0 end
    ns.db.questIncome = { Realm = { ['Player-1-AAA'] = {
        [30] = { copper = 0, turnIns = 0, abandons = 1, abandonedAt = 500 },        -- a late turn-in recorded as abandoned
        [31] = { copper = 0, turnIns = 0, abandons = 1, abandonedAt = 600 },        -- really abandoned
        [32] = { copper = 0, turnIns = 0, acceptedAt = 700 },                        -- left the log while logged out
        [33] = { copper = 0, turnIns = 0, acceptedAt = 800 } } } }                   -- still in the log
    local Q = ns.QuestIncome
    Q.Repair(); eq(Q.repaired, nil)                                  -- the log is not read yet
    _G.GetNumQuestLogEntries = function() return 1, 1 end
    _G.GetQuestLogIndexByID = function(id) return id == 33 and 1 or 0 end
    Q.Repair()
    local q = ns.db.questIncome.Realm['Player-1-AAA']
    eq(q[30].turnIns, 1); eq(q[30].abandons, nil); eq(q[30].repaired, true); eq(q[30].untracked, 1); eq(q[30].lastAt, 500)
    eq(q[31].abandons, 1); eq(q[31].turnIns, 0)
    eq(q[32].turnIns, 1); eq(q[32].acceptedAt, nil); eq(q[32].untracked, 1)
    eq(q[33].acceptedAt, 800)
    _G.C_QuestLog.IsQuestFlaggedCompleted, _G.GetNumQuestLogEntries, _G.GetQuestLogIndexByID = nil, nil, nil
end)

test('the turn-in NPC is weighed from several sources, measured at every turn-in, with disagreement shown', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    local Q, Ev = ns.QuestIncome, ns.QuestEvidence
    ns.QuestSeed = { quests = { [40] = { 10, 8, {}, { 500 } }, [41] = { 10, 8, {}, { 600 } }, [42] = { 10, 8, {}, { 700 } },
        [43] = { 10, 8, {}, { 900 } } },
        places = { [500] = { n = 'Remy' }, [600] = { n = 'Willem' }, [700] = { n = 'Marshal' }, [900] = { n = 'Old Name' } } }
    ns.NpcSources = { WorldPlace = function() end }
    -- the database alone: an estimate of the prior trust
    local t = Q.TurnInTarget(40)
    eq(t.npcID, 500); eq(t.source, 'database'); eq(t.quality, 'likely'); eq(t.conflict, false)
    -- two turn-ins measure the database: one right, one wrong
    ns.db.questEnders = { Realm = { [500] = { name = 'Remy', quests = { [40] = true } }, [601] = { name = 'Someone', quests = { [41] = true } } } }
    Ev.Invalidate()
    local right, checked = Ev.Record('database'); eq(right, 1); eq(checked, 2)
    eq(Q.TurnInTarget(40).quality, 'confirmed'); eq(Q.TurnInTarget(40).source, 'learned')
    local seen = Q.TurnInTarget(41)                                   -- seen wins over the database, the database is listed
    eq(seen.npcID, 601); eq(#seen.others, 1); eq(seen.others[1].npcID, 600); eq(seen.conflict, false)
    -- an NPC lists quest 42 as active: it agrees with the database, so it is confirmed
    units.npc = { guid = creature(700), name = 'Marshal' }
    _G.C_GossipInfo = { GetActiveQuests = function() return { { questID = 42 }, { questID = 43 } } end }
    Ev.Listed('GOSSIP_SHOW')
    eq(ns.db.questListed.Realm[700].quests[42], wall); eq(ns.db.questListed.Realm[700].mapID, 1429)
    local agreed = Q.TurnInTarget(42)
    eq(agreed.npcID, 700); eq(agreed.quality, 'confirmed'); eq(agreed.sources[1], 'listed'); eq(agreed.sources[2], 'database')
    eq(agreed.mapID, 1429); eq(agreed.confirmed, true)
    -- quest 43: the NPC list and the database name different NPCs, nobody saw the turn-in
    local disputed = Q.TurnInTarget(43)
    eq(disputed.npcID, 700); eq(disputed.conflict, true); eq(disputed.others[1].npcID, 900)
    -- the turn-in measures the NPC list (a listing of the same visit does not count)
    wall = wall + 1000
    units.questnpc = { guid = creature(700), name = 'Marshal' }
    _G.GetQuestID = function() return 42 end
    Q.Accepted(42); Q.Complete(); Q.TurnedIn(42, 0, 10)
    right, checked = Ev.Record('listed'); eq(right, 1); eq(checked, 1)
    -- the Quests list colors the zone and the tooltip names the sources
    eq(strip(ns.QuestsView.ZoneText('Elwynn Forest', disputed)), 'Elwynn Forest')
    assert(ns.QuestsView.ZoneText('Elwynn Forest', disputed):find(ns.Style.orange, 1, true))
    local tip = { lines = {} }
    function tip:AddLine(text) self.lines[#self.lines + 1] = strip(text) end
    function tip:AddDoubleLine(left, r) self.lines[#self.lines + 1] = strip(left) .. ' ' .. strip(r) end
    ns.Style.Note = function(tt, text) tt:AddLine(text) end
    ns.QuestsView.Evidence(tip, disputed)
    local text = table.concat(tip.lines, '\n')
    assert(text:find('Certainty Likely, sources disagree', 1, true), text)
    assert(text:find('Listed by the NPC 1 of 1 right', 1, true), text)
    assert(text:find('Other: Old Name Classic quest database', 1, true), text)
    _G.C_GossipInfo, _G.GetQuestID = nil, nil
end)

test('the Quests tab opens at one quest: every status, the search set to its name', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    ns.db.questIncome = { Realm = { ['Player-1-AAA'] = {
        [7] = { copper = 250, turnIns = 1, firstAt = 50, lastAt = 50 },
        [8] = { copper = 0, turnIns = 0, acceptedAt = 60, accepts = 1 } } } }
    ns.QuestsView.status = 'open'
    ns.QuestsView.ShowQuest(7, 'Wolves Across the Border')
    local view = ns.Nav.views.quests
    eq(ns.QuestsView.status, 'all'); eq(view.window:IsShown(), true)
    eq(view.window.search:GetText(), 'Wolves Across the Border'); eq(view.total, 1)
    eq(cellsOf(view.window, 1)[1], 'Wolves Across the Border')
end)

test('in the Quests tab a click opens a quest in progress in the game quest log, a right-click does nothing', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    local opened, mapped = {}, {}
    ns.QuestTracker = { OpenInLog = function(quest) opened[#opened + 1] = quest.questID end }
    ns.QuestsView.Click = function(row) mapped[#mapped + 1] = row.questID end
    ns.db.questIncome = { Realm = { ['Player-1-AAA'] = {
        [7] = { copper = 250, turnIns = 1, firstAt = 50, lastAt = 50 },
        [8] = { copper = 0, turnIns = 0, acceptedAt = 60, accepts = 1 } } } }
    -- the mode reads the click functions when the list is made: call them through the row's OnClick
    ns.Nav.Open('quests')
    local w = ns.Nav.views.quests.window
    local function rowOf(id) for _, line in ipairs(w.lines) do if line.row and line.row.questID == id then return line end end end
    rowOf(8).scripts.OnClick(rowOf(8), 'LeftButton')
    eq(opened[1], 8); eq(#mapped, 0)
    rowOf(8).scripts.OnClick(rowOf(8), 'RightButton')
    eq(#opened, 1); eq(#mapped, 0)
    rowOf(7).scripts.OnClick(rowOf(7), 'LeftButton')                -- done: no quest log entry, the map
    eq(#opened, 1)
    ns.QuestsView.character = 'Player-1-BBB'                          -- another character's quest is not in this log
    eq(ns.QuestsView.InLog({ status = 'open' }), false)
end)

test('the quest menu offers the map places, track, share, link and the Wowhead address when they apply', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    local V = ns.QuestsView
    local function labels(entries) local l = {} for _, e in ipairs(entries) do l[#l + 1] = e[1] end return table.concat(l, ', ') end
    -- a quest in the log with a known turn-in place and giver, watched, in a group
    ns.QuestIncome.TurnInTarget = function() return { npcID = 500, mapID = 1429, x = 0.5, y = 0.5 } end
    ns.db.questGivers = { Realm = { [197] = { name = 'Marshal', mapID = 1429, x = 0.4, y = 0.4, quests = {} } } }
    _G.GetQuestLogIndexByID = function(id) return id == 8 and 2 or 0 end
    local watched, pushed, linked = true, false, nil
    _G.C_QuestLog.GetQuestWatchType = function() return watched and 0 or nil end
    _G.C_QuestLog.AddQuestWatch = function() watched = true end
    _G.C_QuestLog.RemoveQuestWatch = function() watched = false end
    _G.C_QuestLog.IsPushableQuest = function() return true end
    _G.C_QuestLog.SetSelectedQuest = function() end
    _G.QuestLogPushQuest = function() pushed = true end
    _G.IsInGroup = function() return true end
    _G.InCombatLockdown = function() return false end
    _G.GetQuestLink = function(id) return '|Hquest:' .. id .. '|h[Quest]|h' end
    _G.ChatEdit_InsertLink = function(link) linked = link; return true end
    local row = { questID = 8, status = 'open', giver = 197 }
    local entries = V.MenuEntries(row, { { 'Show in the Quests tab', function() end } })
    eq(labels(entries), 'Show in the Quests tab, Show turn-in place on map, Show quest giver on map, Untrack, Share with party, Link in chat, Wowhead link')
    entries[4][2](); eq(watched, false)
    eq(labels(V.MenuEntries(row)):find('Track,', 1, true) ~= nil, true)
    for _, e in ipairs(V.MenuEntries(row)) do if e[1] == 'Share with party' then e[2]() end; if e[1] == 'Link in chat' then e[2]() end end
    eq(pushed, true); eq(linked, '|Hquest:8|h[Quest]|h')
    -- in combat, alone, or a quest not in this log: no share, no track
    _G.InCombatLockdown = function() return true end
    eq(labels(V.MenuEntries(row)):find('Share', 1, true), nil)
    _G.InCombatLockdown = function() return false end
    local done = { questID = 7, status = 'completed', giver = 197 }
    eq(labels(V.MenuEntries(done)), 'Show quest giver on map, Link in chat, Wowhead link')
    eq(V.ShowAddress(7, 'Wolves'), 'https://www.wowhead.com/classic/quest=7')
    _G.GetQuestLogIndexByID, _G.QuestLogPushQuest, _G.IsInGroup, _G.InCombatLockdown, _G.GetQuestLink, _G.ChatEdit_InsertLink = nil, nil, nil, nil, nil, nil
end)

test('a quest of the game log never recorded, taken back by an NPC known only as a vendor, gets its turn-in pin', function()
    local ns = newNs()
    installFrames()
    loadViews(ns)
    local Q = ns.QuestIncome
    -- Khara Deepwater was seen as a fishing vendor; the quest text names her; the quest is not in the records
    ns.db.npcs = { [1684] = { name = 'Khara Deepwater', mapID = 1432, x = 0.404, y = 0.394 } }
    _G.GetQuestLogIndexByID = function(id) return id == 90001 and 3 or 0 end
    local selected = 1
    _G.GetQuestLogSelection = function() return selected end
    _G.SelectQuestLogEntry = function(i) selected = i end
    _G.GetQuestLogQuestText = function() if selected == 3 then return 'A fine catch.', 'Bring the fish to Khara Deepwater in Thelsamar.' end return '', '' end
    local target = Q.TurnInTarget(90001)
    eq(target.npcID, 1684); eq(target.mapID, 1432); eq(target.name, 'Khara Deepwater')
    -- the pins: the quest comes from the game log (through the tracker's reader), ready to turn in
    ns.QuestTracker = { LogCount = function() return 2 end,
        LogEntry = function(i) if i == 1 then return { title = 'Loch Modan', header = true } end return { title = 'Silver of the Waves', questID = 90001 } end }
    eq(ns.JournalPins.OwnQuests()[90001], true)
    _G.C_QuestLog.IsOnQuest = function(id) return id == 90001 end
    _G.C_QuestLog.GetQuestObjectives = function() return { { text = 'Fish: 5/5', finished = true } } end
    _G.C_QuestLog.IsComplete = function(id) return id == 90001 end
    local pins = ns.JournalPins.List(1432)
    local found
    for _, pin in ipairs(pins) do if pin.kind == 'QuestTurnIn' and pin.npcID == 1684 then found = pin end end
    assert(found, 'turn-in pin of Khara Deepwater'); eq(found.quests[90001], true)
    _G.GetQuestLogIndexByID, _G.GetQuestLogSelection, _G.SelectQuestLogEntry, _G.GetQuestLogQuestText = nil, nil, nil, nil
    _G.C_QuestLog.IsOnQuest, _G.C_QuestLog.GetQuestObjectives, _G.C_QuestLog.IsComplete = nil, nil, nil
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if ok then print('PASS ' .. entry[1]) else failed = failed + 1; print('FAIL ' .. entry[1] .. ': ' .. tostring(err)) end
end
if failed > 0 then os.exit(1) end
