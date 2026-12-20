-- Part of the Groups module (TitanGatheredForever_Groups): it runs on the shared core namespace, so switching the module
-- off in the AddOns list switches the group features off and keeps the saved data.
local ns = TitanGatheredForever or select(2, ...)
-- The Groups tab of the Adventures window, two views in its combo box. Groups: one row per group, newest first; a click
-- unfolds its members (joined, left, time in the group). People: everyone the character's realm grouped with, with the
-- owner's stars and memo, the familiarity and the time together; right-click a player to invite, whisper, add a friend,
-- rate or write a memo.
local View = { expanded = {}, blocked = {} }
ns.GroupsView = View

local Style, List = ns.Style, ns.ListWindow
local STAR = 'Interface\\TargetingFrame\\UI-RaidTargetingIcon_1'
local FAMILIARITY = { Trusted = 4, Regular = 3, Met = 2, New = 1 }

local function realm() return GetRealmName and GetRealmName() end
local function number(value) return type(value) == 'number' and value > 0 and Style.Value(value) or Style.Text(Style.gray, '0') end
local function line(tip, label, value)
    tip:AddDoubleLine(Style.Label(label), value)
    if Style.Small then Style.Small(tip) end
end
local function characterLabel(id)
    if id == ns.characterID then return 'This character' end
    return List.CharacterName(id) or tostring(id)
end
local function className(token)
    local names = _G.LOCALIZED_CLASS_NAMES_MALE
    if type(token) ~= 'string' then return nil end
    return names and names[token] or (token:sub(1, 1) .. token:sub(2):lower())
end
local function clock(at) return Style.Date(date('%H:%M', at)) end
local function count(map) local n = 0; for _ in pairs(type(map) == 'table' and map or {}) do n = n + 1 end; return n end
local function groupsOf()
    local db = ns.db and type(ns.db.groups) == 'table' and ns.db.groups
    return db and type(db.list) == 'table' and db.list or {}
end

-- Groups --------------------------------------------------------------------------------------------------------------

-- The places of a group: the zones in order, then the instances it visited.
local function places(group)
    local names, seen = {}, {}
    for _, zone in ipairs(type(group.zones) == 'table' and group.zones or {}) do
        local name = List.Zone(zone.mapID)
        if name and not seen[name] then seen[name] = true; names[#names + 1] = name end
    end
    for _, visit in ipairs(type(group.visits) == 'table' and group.visits or {}) do
        local name = visit.name or ('Instance ' .. tostring(visit.map))
        if not seen[name] then seen[name] = true; names[#names + 1] = name end
    end
    return table.concat(names, ', ')
end

-- The time of a group: active time, plus the running part of an open one.
local function length(group)
    local seconds = group.active or 0
    if group.activeFrom and not group.endAt then seconds = seconds + math.max(0, (time and time() or 0) - group.activeFrom) end
    return seconds
end

function View.GroupRows()
    local rows, here = {}, realm()
    for _, group in ipairs(groupsOf()) do
        if type(group) == 'table' and group.realm == here and (not View.character or group.character == View.character) then
            rows[#rows + 1] = { group = group }
            if View.expanded[group.id] then
                for key, member in pairs(type(group.members) == 'table' and group.members or {}) do
                    rows[#rows + 1] = { group = group, member = member, key = key }
                end
            end
        end
    end
    return rows
end

local function memberSpan(member)
    local first, last = member.stints and member.stints[1], member.stints and member.stints[#member.stints]
    if not first then return '' end
    return clock(first.from) .. Style.Label(' to ') .. (last.to and clock(last.to) or Style.Label('now'))
end

function View.GroupCells(row)
    local group, member = row.group, row.member
    if member then
        local class, level = className(member.class), member.levelEnd or member.level
        return {
            Style.Value('    ' .. row.key),
            class and Style.Value(class .. (level and (' ' .. level) or '')) or List.Unknown(),
            Style.Value(List.Duration(member.seconds or 0)),
            memberSpan(member), '', '', '', '',
        }
    end
    local where = places(group)
    return {
        List.DateTime(group.startAt),
        where ~= '' and Style.Value(where) or List.Unknown(),
        Style.Value(List.Duration(length(group))),
        number(count(group.members)),
        number(group.kills), number(group.deaths), number(group.xp),
        (group.gained or 0) > 0 and Style.Value(ns.Economy.Coin(group.gained)) or Style.Text(Style.gray, '0'),
    }
end

-- Members take their group's value, so they stay under it in every order; the tie keeps the group first.
function View.GroupSort(row, column)
    local group = row.group
    if column == 1 then return group.startAt end
    if column == 2 then return string.lower(places(group)) end
    if column == 3 then return length(group) end
    if column == 4 then return count(group.members) end
    if column == 5 then return group.kills end
    if column == 6 then return group.deaths end
    if column == 7 then return group.xp end
    return group.gained
end
function View.GroupTie(a, b)
    if a.group ~= b.group then
        if (a.group.startAt or 0) ~= (b.group.startAt or 0) then return (a.group.startAt or 0) > (b.group.startAt or 0) end
        return tostring(a.group.id) < tostring(b.group.id)
    end
    if not a.member ~= not b.member then return not a.member end
    return tostring(a.key) < tostring(b.key)
end

function View.GroupClick(row)
    local id = row.group.id
    View.expanded[id] = not View.expanded[id] or nil
    if View.view then View.view.Refresh() end
end

function View.GroupTooltip(tip, row)
    local group = row.group
    if row.member then return View.PersonTooltip(tip, row.key) end
    tip:AddLine(Style.Value(places(group) ~= '' and places(group) or 'Group'))
    line(tip, 'Started', List.DateTime(group.startAt))
    line(tip, 'Ended', group.endAt and List.DateTime(group.endAt) or Style.Label('still grouped'))
    line(tip, 'Time grouped', Style.Value(List.Duration(length(group))))
    line(tip, 'Largest size', Style.Value(group.maxSize or 1) .. (group.raid and Style.Label(' (raid)') or ''))
    line(tip, 'Character', Style.Value(characterLabel(group.character)))
    if type(group.zones) == 'table' and #group.zones > 0 then
        Style.Section(tip, 'Zones')
        for _, zone in ipairs(group.zones) do line(tip, List.Zone(zone.mapID) or ('Map ' .. tostring(zone.mapID)), clock(zone.at)) end
    end
    if type(group.visits) == 'table' and #group.visits > 0 then
        Style.Section(tip, 'Instances')
        for _, visit in ipairs(group.visits) do
            local run = ns.Groups and ns.Groups.RunOf(visit, group)
            local bosses = run and type(run.bosses) == 'table' and #run.bosses or nil
            line(tip, visit.name or ('Instance ' .. tostring(visit.map)), clock(visit.at)
                .. (bosses and (Style.Label(', ') .. Style.Value(bosses) .. Style.Label(bosses == 1 and ' boss' or ' bosses')) or ''))
        end
        Style.Note(tip, Style.Label('The runs themselves are in the Instances tab.'))
    end
    Style.Note(tip, Style.Label('Click to show or hide the members.'))
end

function View.GroupFooter(_, rows)
    local groups, seconds, players = 0, 0, {}
    for _, row in ipairs(rows) do
        if not row.member then
            groups = groups + 1
            seconds = seconds + length(row.group)
            for key in pairs(type(row.group.members) == 'table' and row.group.members or {}) do players[key] = true end
        end
    end
    return Style.Label('Listed: ') .. Style.Value(groups) .. Style.Label(groups == 1 and ' group, ' or ' groups, ')
        .. Style.Value(List.Duration(seconds)) .. Style.Label(' grouped, ') .. Style.Value(count(players))
        .. Style.Label(count(players) == 1 and ' player.' or ' players.')
end

-- People --------------------------------------------------------------------------------------------------------------

local function stars(person)
    if not person.stars then return Style.Text(Style.gray, 'Unrated') end
    return string.rep(Style.Icon(STAR, 12, true), person.stars)
end

function View.PeopleRows()
    local rows = {}
    for _, row in ipairs(ns.People and ns.People.Rows(realm()) or {}) do
        local person, rating = row.person, View.rating
        local keep = not rating or (rating == 'unrated' and not person.stars) or (rating == 'rated' and person.stars)
            or (type(rating) == 'number' and person.stars == rating)
        if keep and (not View.familiarity or row.familiarity == View.familiarity) then rows[#rows + 1] = row end
    end
    return rows
end

function View.PeopleCells(row)
    local person = row.person
    return {
        Style.Value(row.key),
        className(person.class) and Style.Value(className(person.class)) or List.Unknown(),
        person.level and Style.Value(person.level) or List.Unknown(),
        stars(person),
        Style.Value(row.familiarity),
        number(person.groups),
        Style.Value(List.Duration(person.seconds or 0)),
        number(person.runs),
        person.lastAt and List.DateTime(person.lastAt) or List.Unknown(),
    }
end

function View.PeopleSort(row, column)
    local person = row.person
    if column == 1 then return string.lower(row.key) end
    if column == 2 then return string.lower(className(person.class) or '') end
    if column == 3 then return person.level end
    if column == 4 then return person.stars end
    if column == 5 then return FAMILIARITY[row.familiarity] end
    if column == 6 then return person.groups end
    if column == 7 then return person.seconds end
    if column == 8 then return person.runs end
    return person.lastAt
end
function View.PeopleTie(a, b) return a.key < b.key end

function View.PersonTooltip(tip, key)
    local person = ns.db and ns.db.groups and ns.db.groups.people and ns.db.groups.people[realm()]
    person = person and person[key]
    tip:AddLine(Style.Value(key))
    if type(person) ~= 'table' then return end
    line(tip, 'Rating', stars(person))
    line(tip, 'Familiarity', Style.Value(ns.People.Familiarity(person)))
    if person.firstAt then line(tip, 'First grouped', List.DateTime(person.firstAt)) end
    if person.lastAt then line(tip, 'Last grouped', List.DateTime(person.lastAt)) end
    line(tip, 'Groups', Style.Value(person.groups or 0))
    line(tip, 'Time together', Style.Value(List.Duration(person.seconds or 0)))
    Style.Section(tip, 'Together')
    line(tip, 'Instance runs', Style.Value(person.runs or 0))
    line(tip, 'Bosses killed', Style.Value(person.bosses or 0))
    line(tip, 'Wipes', Style.Value(person.wipes or 0))
    line(tip, 'Your deaths', Style.Value(person.deaths or 0))
    if person.memo then Style.Section(tip, 'Memo'); tip:AddLine(Style.Value(person.memo), nil, nil, nil, true) end
end

function View.PeopleTooltip(tip, row)
    View.PersonTooltip(tip, row.key)
    if row.buffs > 0 then line(tip, 'Buffs you gave', Style.Value(row.buffs)) end
    Style.Note(tip, Style.Label('Right-click to invite, whisper, add a friend, rate or write a memo.'))
end

function View.PeopleFooter(_, rows)
    local rated = 0
    for _, row in ipairs(rows) do if row.person.stars then rated = rated + 1 end end
    return Style.Label('Listed: ') .. Style.Value(#rows) .. Style.Label(#rows == 1 and ' player, ' or ' players, ')
        .. Style.Value(rated) .. Style.Label(' rated.')
end

-- Row menu ------------------------------------------------------------------------------------------------------------

local ACTIONS = {
    { 'invite', 'Invite', function() return (C_PartyInfo and C_PartyInfo.InviteUnit) or _G.InviteUnit end },
    { 'whisper', 'Whisper', function() return _G.ChatFrame_SendTell or (ChatFrameUtil and ChatFrameUtil.SendTell) end },
    { 'friend', 'Add friend', function() return C_FriendList and C_FriendList.AddFriend end },
}

-- A call the client refuses is left out of the menu for the rest of the session, said once.
function View.Act(action, key)
    for _, entry in ipairs(ACTIONS) do
        if entry[1] == action then
            local fn = entry[3]()
            local ok = type(fn) == 'function' and pcall(fn, key)
            if not ok then
                View.blocked[action] = true
                if ns.Print then ns.Print('This action is not available to addons on this client.') end
            end
            return ok
        end
    end
end

function View.EditMemo(key)
    if StaticPopup_Show then StaticPopup_Show('TGF_GROUPS_MEMO', key, nil, key) end
end

if type(StaticPopupDialogs) == 'table' then
    StaticPopupDialogs.TGF_GROUPS_MEMO = {
        text = 'Memo for %s', button1 = ACCEPT or 'Accept', button2 = CANCEL or 'Cancel', hasEditBox = true,
        maxLetters = 300, editBoxWidth = 260, timeout = 0, whileDead = true, hideOnEscape = true,
        OnShow = function(self, key)
            local people = ns.db and ns.db.groups and ns.db.groups.people and ns.db.groups.people[realm()]
            local person = people and people[key]
            local box = self.editBox or self.EditBox
            if box then box:SetText(type(person) == 'table' and person.memo or '') end
        end,
        OnAccept = function(self, key)
            local box = self.editBox or self.EditBox
            if box and ns.People then ns.People.SetMemo(key, box:GetText()) end
            if View.view then View.view.Refresh() end
        end,
        EditBoxOnEnterPressed = function(box)
            local parent = box:GetParent()
            local dialog = StaticPopupDialogs.TGF_GROUPS_MEMO
            dialog.OnAccept(parent, parent.data)
            parent:Hide()
        end,
    }
end

function View.Menu(key, owner)
    if not (MenuUtil and MenuUtil.CreateContextMenu) or not key then return end
    MenuUtil.CreateContextMenu(owner or UIParent, function(_, root)
        if root.CreateTitle then root:CreateTitle(key) end
        for _, entry in ipairs(ACTIONS) do
            local action = entry[1]
            if not View.blocked[action] then root:CreateButton(entry[2], function() View.Act(action, key) end) end
        end
        local rate = root:CreateButton('Rate')
        for value = 1, 5 do
            rate:CreateButton(value == 1 and '1 star' or (value .. ' stars'), function()
                if ns.People then ns.People.SetStars(key, value) end
                if View.view then View.view.Refresh() end
            end)
        end
        rate:CreateButton('Clear', function()
            if ns.People then ns.People.SetStars(key, nil) end
            if View.view then View.view.Refresh() end
        end)
        root:CreateButton('Edit memo', function() View.EditMemo(key) end)
    end)
end

-- The tab -------------------------------------------------------------------------------------------------------------

List.DefaultCharacter(View)
View.rating, View.familiarity = false, false

local characterFilter = { width = 160, character = true, modes = { groups = true }, get = function() return View.character end,
    set = function(value) View.character = value end,
    options = function()
        local choices, others, seen = {}, {}, {}
        if ns.characterID then choices[1] = { value = ns.characterID, label = 'This character' }; seen[ns.characterID] = true end
        choices[#choices + 1] = { value = false, label = 'All characters' }
        for _, group in ipairs(groupsOf()) do
            if type(group) == 'table' and group.realm == realm() and group.character and not seen[group.character] then
                seen[group.character] = true
                others[#others + 1] = { value = group.character, label = characterLabel(group.character) }
            end
        end
        table.sort(others, function(a, b) return a.label < b.label end)
        for _, choice in ipairs(others) do choices[#choices + 1] = choice end
        return choices
    end }

local ratingFilter = { width = 130, modes = { people = true }, get = function() return View.rating end,
    set = function(value) View.rating = value end,
    options = function()
        local choices = { { value = false, label = 'All ratings' }, { value = 'rated', label = 'Rated' },
            { value = 'unrated', label = 'Unrated' } }
        for value = 5, 1, -1 do choices[#choices + 1] = { value = value, label = value == 1 and '1 star' or (value .. ' stars') } end
        return choices
    end }

local familiarityFilter = { width = 130, modes = { people = true }, get = function() return View.familiarity end,
    set = function(value) View.familiarity = value end,
    options = function()
        return { { value = false, label = 'All' }, { value = 'Trusted', label = 'Trusted' }, { value = 'Regular', label = 'Regular' },
            { value = 'Met', label = 'Met' }, { value = 'New', label = 'New' } }
    end }

local NOTE = 'Every group since version 0.6.155, from joining to leaving. Open-world results are counted here; dungeon and raid '
    .. 'runs are in the Instances tab. Time counts while you are logged in.'

ns.Nav.AddTab('adventures', { id = 'groups', label = 'Groups' })
View.view = List.Create({
    id = 'groups', frameName = 'TitanGatheredForeverGroupsWindow', title = 'Titan Gathered Forever Adventures',
    strip = 'adventures', modeWidth = 110, filters = { characterFilter, ratingFilter, familiarityFilter },
    modes = {
        { value = 'groups', label = 'Groups', note = NOTE .. ' Click a group to show its members; right-click a member for the player menu.',
          columns = { { 'Date', 0, 110, 'number' }, { 'Where', 115, 250, 'text' }, { 'Length', 370, 65, 'number' },
              { 'Members', 440, 60, 'number' }, { 'Kills', 505, 50, 'number' }, { 'Deaths', 560, 50, 'number' },
              { 'Experience', 615, 75, 'number' }, { 'Gold', 695, 110, 'number' } },
          sortKey = 'groupsList', default = { column = 1, descending = true },
          rows = View.GroupRows, cells = View.GroupCells, sortValue = View.GroupSort, tie = View.GroupTie,
          search = function(row)
              local text = { places(row.group), characterLabel(row.group.character) }
              for key in pairs(type(row.group.members) == 'table' and row.group.members or {}) do text[#text + 1] = key end
              return string.lower(table.concat(text, ' '))
          end,
          tooltip = View.GroupTooltip, click = View.GroupClick,
          rightClick = function(row, owner) if row.member then View.Menu(row.key, owner) end end,
          footer = View.GroupFooter, what = 'rows', empty = 'No group recorded yet. Join a party and it appears here.' },
        { value = 'people', label = 'People', note = NOTE .. ' Right-click a player to invite, whisper, add a friend, rate or write a memo.',
          columns = { { 'Name', 0, 170, 'text' }, { 'Class', 175, 75, 'text' }, { 'Level', 255, 40, 'number' },
              { 'Rating', 300, 80, 'number' }, { 'Familiarity', 385, 75, 'number' }, { 'Groups', 465, 50, 'number' },
              { 'Together', 520, 70, 'number' }, { 'Runs', 595, 40, 'number' }, { 'Last grouped', 640, 115, 'number' } },
          sortKey = 'groupsPeople', default = { column = 9, descending = true },
          rows = View.PeopleRows, cells = View.PeopleCells, sortValue = View.PeopleSort, tie = View.PeopleTie,
          search = function(row) return string.lower(row.key .. ' ' .. (row.person.memo or '')) end,
          tooltip = View.PeopleTooltip, rightClick = function(row, owner) View.Menu(row.key, owner) end,
          footer = View.PeopleFooter, what = 'players', empty = 'Nobody yet. The players you group with appear here.',
          nothing = 'Nobody matches these choices.' },
    },
})

function View.Show() View.view.Show() end
function View.Toggle() View.view.Toggle() end
function View.Refresh() View.view.Refresh() end
