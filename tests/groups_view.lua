-- The Groups tab: groups with expandable members, people with stars, familiarity and the row menu.
local tests, failed = {}, 0
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected, what)
    assert(actual == expected, (what and (what .. ': ') or '') .. 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual))
end
local function strip(text) return (tostring(text):gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '')) end
local function has(text, part, what) assert(strip(text):find(part, 1, true), (what or part) .. ' in ' .. strip(text)) end

local start = os.time({ year = 2026, month = 12, day = 20, hour = 14 })
local created, printed, menus, popups, invited

local function newNs()
    _G.time = function() return start + 7200 end
    _G.date = os.date
    _G.GetRealmName = function() return 'Forever' end
    _G.CreateFrame = function() return { RegisterEvent = function() end, SetScript = function() end } end
    _G.C_Map = { GetMapInfo = function(id) return ({ [1436] = { name = 'Westfall' }, [1426] = { name = 'Dun Morogh' } })[id] end }
    _G.LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = 'Warrior', DRUID = 'Druid' }
    _G.UISpecialFrames = {}
    printed, menus, popups, invited = {}, {}, {}, {}
    _G.MenuUtil = { CreateContextMenu = function(_, build)
        local function node()
            local n = { buttons = {} }
            function n:CreateTitle(text) self.title = text end
            function n:CreateButton(label, fn) local child = node(); child.label, child.fn = label, fn; self.buttons[#self.buttons + 1] = child; return child end
            return n
        end
        local root = node(); build(nil, root); menus[#menus + 1] = root
    end }
    _G.StaticPopupDialogs = {}
    _G.StaticPopup_Show = function(which, text, _, data) popups[#popups + 1] = { which, text, data } end
    _G.C_PartyInfo = { InviteUnit = function(name) invited[#invited + 1] = name end }
    _G.C_FriendList = { AddFriend = function() error('blocked') end }
    _G.ChatFrame_SendTell = function() end
    local ns = { settings = {}, characterID = 'Player-Me', IsPublic = function() return true end,
                 Print = function(text) printed[#printed + 1] = text end }
    _G.TitanGatheredForever = ns
    for _, name in ipairs({ 'Navigation', 'Style', 'ListWindow' }) do
        assert(loadfile('TitanGatheredForever/' .. name .. '.lua'))('TitanGatheredForever', ns)
    end
    ns.Economy = { Coin = function(copper) return copper .. 'c' end }
    ns.ListWindow.Create = function(spec)
        created = spec
        return { Show = function() end, Toggle = function() end, Refresh = function() created.refreshed = (created.refreshed or 0) + 1 end }
    end
    for _, file in ipairs({ 'People', 'Groups', 'GroupsView' }) do
        assert(loadfile('TitanGatheredForever_Groups/' .. file .. '.lua'))('TitanGatheredForever_Groups', ns)
    end
    ns.db = { groups = { current = {}, list = {
        { id = 'g1', realm = 'Forever', character = 'Player-Me', startAt = start, endAt = start + 5400, active = 5400, maxSize = 3,
          zones = { { mapID = 1436, at = start } }, visits = { { map = 36, name = 'Deadmines', kind = 'party', at = start + 600, leftAt = start + 4000 } },
          kills = 96, deaths = 3, xp = 12000, gained = 25000,
          members = { ['Stef-Sidors'] = { class = 'WARRIOR', level = 24, seconds = 5400, stints = { { from = start, to = start + 5400 } } },
                      ['Solis-Starfall'] = { class = 'DRUID', level = 16, seconds = 3000, stints = { { from = start + 600, to = start + 3600 } } } } },
        { id = 'g2', realm = 'Forever', character = 'Player-Alt', startAt = start - 86400, endAt = start - 86000, active = 400, maxSize = 2,
          zones = { { mapID = 1426, at = start - 86400 } }, visits = {}, members = { ['Stef-Sidors'] = { class = 'WARRIOR', level = 22, seconds = 400, stints = { { from = start - 86400, to = start - 86000 } } } } },
        { id = 'g3', realm = 'Elsewhere', character = 'Player-Me', startAt = start, visits = {}, zones = {}, members = {} },
    }, people = { Forever = {
        ['Stef-Sidors'] = { name = 'Stef', realm = 'Sidors', class = 'WARRIOR', level = 24, groups = 4, seconds = 5800, runs = 1, bosses = 5,
                            wipes = 1, deaths = 2, firstAt = start - 86400, lastAt = start + 5400, stars = 5, memo = 'great tank' },
        ['Solis-Starfall'] = { name = 'Solis', realm = 'Starfall', class = 'DRUID', level = 16, groups = 1, seconds = 3000, firstAt = start + 600, lastAt = start + 3600 },
    } } } }
    ns.db.instances = { runs = { { realm = 'Forever', character = 'Player-Me', map = 36, name = 'Deadmines', startAt = start + 620,
        bosses = { {}, {}, {} } } } }
    return ns
end

local function mode(value) for _, m in ipairs(created.modes) do if m.value == value then return m end end end

test('the Groups tab joins the adventures strip with two modes', function()
    local ns = newNs()
    eq(created.id, 'groups'); eq(created.strip, 'adventures'); eq(created.title, 'Titan Gathered Forever Adventures')
    eq(created.modes[1].value, 'groups'); eq(created.modes[2].value, 'people')
    local tab
    for _, t in ipairs(ns.Nav.strips.adventures) do if t.id == 'groups' then tab = t end end
    eq(tab.label, 'Groups')
    for _, filter in ipairs(created.filters) do assert(filter.modes, 'each filter belongs to one mode') end
end)

test('a group row expands to its members', function()
    local ns = newNs()
    local groups = mode('groups')
    ns.GroupsView.character = false
    local rows = groups.rows({})
    eq(#rows, 2, 'groups of this realm, all characters')
    local first = rows[1].group.id == 'g1' and rows[1] or rows[2]
    groups.click(first)
    eq(created.refreshed, 1)
    rows = groups.rows({})
    eq(#rows, 4)
    local members = 0
    for _, row in ipairs(rows) do if row.member then members = members + 1; eq(row.group.id, 'g1') end end
    eq(members, 2)
    -- members sort with their group whatever the column
    table.sort(rows, function(a, b)
        local x, y = groups.sortValue(a, 6), groups.sortValue(b, 6)
        if x ~= y then return (x or -1) > (y or -1) end
        return groups.tie(a, b)
    end)
    eq(rows[1].group.id, 'g1'); eq(rows[1].member, nil); eq(rows[2].group.id, 'g1'); eq(rows[3].group.id, 'g1'); eq(rows[4].group.id, 'g2')
    groups.click(first)
    eq(#groups.rows({}), 2, 'a second click folds it')
    ns.GroupsView.character = 'Player-Me'
    eq(#groups.rows({}), 1, 'the character filter')
end)

test('group cells show date, places, length, members and results', function()
    local ns = newNs()
    local groups = mode('groups')
    ns.GroupsView.character = 'Player-Me'
    local row = groups.rows({})[1]
    local cells = groups.cells(row)
    eq(#cells, #groups.columns)
    has(cells[2], 'Westfall'); has(cells[2], 'Deadmines'); has(cells[3], '1h 30m'); has(cells[4], '2')
    has(cells[5], '96'); has(cells[6], '3'); has(cells[7], '12000'); has(cells[8], '25000c')
    groups.click(row)
    local member
    for _, r in ipairs(groups.rows({})) do if r.member and r.key == 'Solis-Starfall' then member = r end end
    cells = groups.cells(member)
    has(cells[1], 'Solis-Starfall'); has(cells[2], 'Druid 16'); has(cells[3], '50m')
end)

test('the group tooltip links the Instances run', function()
    local ns = newNs()
    local groups = mode('groups')
    ns.GroupsView.character = 'Player-Me'
    local lines = {}
    local tip = { AddLine = function(_, text) lines[#lines + 1] = text end,
                  AddDoubleLine = function(_, a, b) lines[#lines + 1] = tostring(a) .. ' ' .. tostring(b) end }
    ns.Style.Small = function() end
    ns.Style.Section = function(t, title) t:AddLine(title) end
    ns.Style.Note = function(t, text) t:AddLine(text) end
    groups.tooltip(tip, groups.rows({})[1])
    local text = strip(table.concat(lines, '\n'))
    has(text, 'Westfall'); has(text, 'Deadmines'); has(text, '3 bosses', 'the linked run')
end)

test('people rows show stars, familiarity and time together, unrated last', function()
    local ns = newNs()
    local people = mode('people')
    local rows = people.rows({})
    eq(#rows, 2)
    local stef = rows[1].key == 'Stef-Sidors' and rows[1] or rows[2]
    local solis = rows[1].key == 'Solis-Starfall' and rows[1] or rows[2]
    local cells = people.cells(stef)
    eq(#cells, #people.columns)
    has(cells[1], 'Stef-Sidors'); has(cells[2], 'Warrior'); has(cells[3], '24')
    has(cells[4], 'UI-RaidTargetingIcon_1'); has(cells[5], 'Regular'); has(cells[6], '4'); has(cells[7], '1h 36m')
    has(people.cells(solis)[4], 'Unrated')
    stef.person.class = nil
    eq(people.cells(stef)[2], ns.ListWindow.Unknown(), 'a missing class is the gray placeholder')
    local starColumn = 4
    eq(people.sortValue(solis, starColumn), nil, 'unrated sorts last'); eq(people.sortValue(stef, starColumn), 5)
    ns.GroupsView.rating = 'unrated'
    eq(#people.rows({}), 1)
    ns.GroupsView.rating, ns.GroupsView.familiarity = false, 'Regular'
    eq(people.rows({})[1].key, 'Stef-Sidors')
end)

test('the row menu rates, writes a memo and drops a blocked action', function()
    local ns = newNs()
    local people = mode('people')
    local solis
    for _, row in ipairs(people.rows({})) do if row.key == 'Solis-Starfall' then solis = row end end
    people.rightClick(solis, {})
    local root = menus[1]
    local labels = {}
    for _, b in ipairs(root.buttons) do labels[#labels + 1] = b.label end
    eq(table.concat(labels, ','), 'Invite,Whisper,Add friend,Rate,Edit memo')
    root.buttons[1].fn(); eq(invited[1], 'Solis-Starfall')
    local rate = root.buttons[4]
    eq(#rate.buttons, 6)
    rate.buttons[3].fn(); eq(ns.db.groups.people.Forever['Solis-Starfall'].stars, 3)
    rate.buttons[6].fn(); eq(ns.db.groups.people.Forever['Solis-Starfall'].stars, nil, 'Clear')
    root.buttons[5].fn(); eq(popups[1][1], 'TGF_GROUPS_MEMO'); eq(popups[1][3], 'Solis-Starfall')
    local dialog = StaticPopupDialogs.TGF_GROUPS_MEMO
    eq(dialog.maxLetters, 300)
    dialog.OnAccept({ editBox = { GetText = function() return 'healer, fast' end } }, 'Solis-Starfall')
    eq(ns.db.groups.people.Forever['Solis-Starfall'].memo, 'healer, fast')
    root.buttons[3].fn()                                             -- Add friend errors: blocked for the session
    eq(#printed, 1); has(printed[1], 'not available to addons')
    people.rightClick(solis, {})
    labels = {}
    for _, b in ipairs(menus[2].buttons) do labels[#labels + 1] = b.label end
    eq(table.concat(labels, ','), 'Invite,Whisper,Rate,Edit memo')
end)

test('search finds a player by memo', function()
    newNs()
    local people = mode('people')
    local found = 0
    for _, row in ipairs(people.rows({})) do if people.search(row):find('great tank', 1, true) then found = found + 1 end end
    eq(found, 1)
end)

for _, t in ipairs(tests) do
    local ok, problem = pcall(t[2])
    if ok then print('PASS ' .. t[1]) else failed = failed + 1; print('FAIL ' .. t[1] .. ': ' .. tostring(problem)) end
end
if failed > 0 then error(failed .. ' groups view test(s) failed') end
