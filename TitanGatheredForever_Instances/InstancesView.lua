-- Part of the Instances module (TitanGatheredForever_Instances): it runs on the shared core namespace.
local ns = TitanGatheredForever or select(2, ...)
-- The Instances tab: one row per dungeon or raid run (Instances.lua), newest first, in the Adventures window (the tab
-- strip of the main window is full). Filters: character and instance. Hover a run for the bosses with the time into the
-- run, the bosses still alive, the loot, the rolls and the money.
local View = {}
ns.InstancesView = View

local Style, List = ns.Style, ns.ListWindow
local KIND = { [1] = 'Need', [2] = 'Greed' }

local function realm() return GetRealmName and GetRealmName() end
local function money(copper) return Style.Value(ns.Economy.Coin(copper or 0)) end
local function number(value) return type(value) == 'number' and value > 0 and Style.Value(value) or '' end
local function line(tip, label, value)
    tip:AddDoubleLine(Style.Label(label), value)
    if Style.Small then Style.Small(tip) end
end
local function characterLabel(id)
    if id == ns.characterID then return 'This character' end
    return List.CharacterName(id) or tostring(id)
end
-- 6m 40s, 1h 05m: the time of a kill into the run.
local function elapsed(seconds)
    seconds = math.max(0, math.floor(seconds + 0.5))
    if seconds >= 3600 then return string.format('%dh %02dm', math.floor(seconds / 3600), math.floor(seconds % 3600 / 60)) end
    return string.format('%dm %02ds', math.floor(seconds / 60), seconds % 60)
end
local function runs() return ns.db and type(ns.db.instances) == 'table' and type(ns.db.instances.runs) == 'table'
    and ns.db.instances.runs or {} end
local function itemCount(run)
    local total = 0
    for _, quantity in pairs(type(run.items) == 'table' and run.items or {}) do total = total + quantity end
    return total
end
local function name(row) return row.run.name or ('Instance ' .. tostring(row.run.map)) end

function View.Rows()
    local list, here = {}, realm()
    for _, run in ipairs(runs()) do
        if type(run) == 'table' and run.realm == here and (not View.character or run.character == View.character)
            and (not View.map or run.map == View.map) then
            list[#list + 1] = { run = run, total = ns.Instances.Total(run) }
        end
    end
    return list
end

local function bosses(row)
    local total = row.total
    if not total.total then return Style.Value(total.killed .. '/?') end
    local confirmed = ns.Instances.Confirmed(row.run.map, total.wing)
    local text = total.killed .. '/' .. total.total .. (confirmed and '' or '*')
    return total.cleared and Style.Text(Style.green, text) or Style.Value(text)
end

function View.Cells(row)
    local run = row.run
    return {
        List.DateTime(run.startAt),
        Style.Value(name(row)) .. (row.total.wing and Style.Label(' (' .. row.total.wing .. ')') or ''),
        number(run.size),
        type(run.inside) == 'number' and Style.Value(List.Duration(run.inside)) or List.Unknown(),
        bosses(row), number(run.kills), number(run.wipes), number(run.deaths), number(run.xp),
        run.gained and money(run.gained) or '', number(itemCount(run)), number(type(run.wins) == 'table' and #run.wins or 0),
    }
end

local SORT = {
    function(row) return row.run.startAt or 0 end,
    function(row) return name(row) end,
    function(row) return row.run.size or 0 end,
    function(row) return row.run.inside or 0 end,
    function(row) return row.total.killed end,
    function(row) return row.run.kills or 0 end,
    function(row) return row.run.wipes or 0 end,
    function(row) return row.run.deaths or 0 end,
    function(row) return row.run.xp or 0 end,
    function(row) return row.run.gained or 0 end,
    function(row) return itemCount(row.run) end,
    function(row) return type(row.run.wins) == 'table' and #row.run.wins or 0 end,
}
function View.SortValue(row, column) return SORT[column] and SORT[column](row) end
function View.Tie(a, b) return (a.run.startAt or 0) > (b.run.startAt or 0) end

function View.Tooltip(tip, row)
    local run, total = row.run, row.total
    tip:AddLine(Style.Value(name(row)) .. (total.wing and Style.Label(' (' .. total.wing .. ')') or ''))
    line(tip, 'Started', Style.Date(date('%Y-%m-%d %H:%M', run.startAt or 0)))
    line(tip, 'Character', Style.Value(characterLabel(run.character)))
    if type(run.inside) == 'number' then line(tip, 'Time inside', Style.Value(List.Duration(run.inside))) end
    if run.size then line(tip, 'Group size', Style.Value(run.size)) end
    if #run.bosses > 0 then tip:AddLine(Style.Label('Bosses killed')) end
    for _, boss in ipairs(run.bosses) do
        local label = Style.Value(boss.name or ('Encounter ' .. tostring(boss.id)))
        if boss.unknown then label = label .. Style.Label(' (not in the boss list)') end
        tip:AddDoubleLine('   ' .. label, Style.Value(elapsed((boss.at or 0) - (run.startAt or 0))))
        if Style.Small then Style.Small(tip) end
    end
    if total.remaining and #total.remaining > 0 then
        tip:AddLine(Style.Label('Not killed: ') .. Style.Value(table.concat(total.remaining, ', ')))
    end
    if total.total and not ns.Instances.Confirmed(run.map, total.wing) then
        tip:AddLine(Style.Label('* The total comes from the client\'s boss list and is not yet confirmed by a full clear.'))
    end
    if run.kills then line(tip, 'Kills', Style.Value(run.kills)) end
    if run.wipes then line(tip, 'Wipes', Style.Value(run.wipes)) end
    if run.deaths then line(tip, 'Deaths', Style.Value(run.deaths)) end
    if run.xp then line(tip, 'Experience', Style.Value(run.xp)) end
    if run.groupBonus then line(tip, '   Group bonus', Style.Value(run.groupBonus)) end
    if run.restedBonus then line(tip, '   Rested bonus', Style.Value(run.restedBonus)) end
    if run.gained then line(tip, 'Money gained', money(run.gained)) end
    if run.spent then line(tip, 'Money spent', money(run.spent)) end
    local items = {}
    for itemID, quantity in pairs(type(run.items) == 'table' and run.items or {}) do items[#items + 1] = { itemID, quantity } end
    table.sort(items, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    if #items > 0 then tip:AddLine(Style.Label('Loot')) end
    for index, item in ipairs(items) do
        if index > 15 then tip:AddLine(Style.Label('   and ') .. Style.Value(#items - 15) .. Style.Label(' more')); break end
        tip:AddDoubleLine('   ' .. Style.ItemLabel(item[1]), Style.Value(item[2]))
        if Style.Small then Style.Small(tip) end
    end
    if run.offered then line(tip, 'Items offered for a roll', Style.Value(run.offered)) end
    for _, win in ipairs(type(run.wins) == 'table' and run.wins or {}) do
        tip:AddDoubleLine('   ' .. Style.Label('Won ') .. Style.ItemLabel(win.itemID),
            Style.Value((KIND[win.kind] or 'Roll') .. (win.roll and (' ' .. win.roll) or '')))
        if Style.Small then Style.Small(tip) end
    end
end

function View.Footer(_, rows)
    local clears, inside, gained, xp = 0, 0, 0, 0
    for _, row in ipairs(rows) do
        if row.total.cleared then clears = clears + 1 end
        inside, gained, xp = inside + (row.run.inside or 0), gained + (row.run.gained or 0), xp + (row.run.xp or 0)
    end
    return Style.Label('Runs ') .. Style.Value(#rows) .. Style.Label(', full clears ') .. Style.Value(clears)
        .. Style.Label(', time inside ') .. Style.Value(List.Duration(inside)) .. Style.Label(', money gained ')
        .. money(gained) .. Style.Label(', experience ') .. Style.Value(xp)
end

local characterFilter = { width = 160, character = true, get = function() return View.character end,
    set = function(value) View.character = value end,
    options = function()
        local choices, others, seen = {}, {}, {}
        if ns.characterID then choices[1] = { value = ns.characterID, label = 'This character' }; seen[ns.characterID] = true end
        choices[#choices + 1] = { value = false, label = 'All characters' }
        for _, run in ipairs(runs()) do
            if type(run) == 'table' and run.realm == realm() and run.character and not seen[run.character] then
                seen[run.character] = true
                others[#others + 1] = { value = run.character, label = characterLabel(run.character) }
            end
        end
        table.sort(others, function(a, b) return a.label < b.label end)
        for _, choice in ipairs(others) do choices[#choices + 1] = choice end
        return choices
    end }

local instanceFilter = { width = 200, get = function() return View.map end,
    set = function(value) View.map = value end,
    options = function()
        local choices, list, seen = { { value = false, label = 'All instances' } }, {}, {}
        for _, run in ipairs(runs()) do
            if type(run) == 'table' and run.realm == realm() and run.map and not seen[run.map] then
                seen[run.map] = true
                list[#list + 1] = { value = run.map, label = run.name or ('Instance ' .. run.map) }
            end
        end
        table.sort(list, function(a, b) return a.label < b.label end)
        for _, choice in ipairs(list) do choices[#choices + 1] = choice end
        return choices
    end }

View.map = false
List.DefaultCharacter(View)
-- The Instances tab of the Adventures window (since 0.6.153; before, a standalone window). The core keeps the strip
-- empty, so the window exists only with a module that adds a tab (Instances, Groups).
ns.Nav.AddTab('adventures', { id = 'instances', label = 'Instances' })
View.view = List.Create({
    id = 'instances', frameName = 'TitanGatheredForeverInstancesWindow', title = 'Titan Gathered Forever Adventures',
    strip = 'adventures', filters = { characterFilter, instanceFilter },
    note = 'Every dungeon and raid run since version 0.6.122, from entering to leaving (back within 30 minutes is the same run; a '
        .. 'boss of the run dying again starts a new one). Bosses: killed of the total from the client\'s boss list; a total with * is not yet confirmed by a full '
        .. 'clear, and optional (summoned or rare) bosses are not counted. Kills are those of the whole group since 0.6.130. '
        .. 'Hover a run for bosses, loot and rolls.',
    columns = { { 'Date', 0, 110, 'number' }, { 'Instance', 115, 180, 'text' }, { 'Size', 300, 35, 'number' },
        { 'Time', 340, 60, 'number' }, { 'Bosses', 405, 55, 'number' }, { 'Kills', 465, 45, 'number' },
        { 'Wipes', 515, 45, 'number' }, { 'Deaths', 565, 50, 'number' }, { 'Experience', 620, 70, 'number' },
        { 'Gold', 695, 105, 'number' }, { 'Items', 805, 45, 'number' }, { 'Won', 855, 50, 'number' } },
    sortKey = 'instanceRuns', default = { column = 1, descending = true },
    rows = View.Rows, cells = View.Cells, sortValue = View.SortValue, tie = View.Tie,
    search = function(row)
        return string.lower(name(row) .. ' ' .. (row.total.wing or '') .. ' ' .. characterLabel(row.run.character))
    end,
    tooltip = View.Tooltip, footer = View.Footer, what = 'runs',
    empty = 'No dungeon or raid run recorded yet. A run is recorded when you enter an instance.',
})

function View.Show() View.view.Show() end
function View.Toggle() View.view.Toggle() end
function View.Refresh() View.view.Refresh() end
