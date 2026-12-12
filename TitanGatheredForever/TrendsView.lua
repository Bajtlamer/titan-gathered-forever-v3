local _, ns = ...
-- The Trends window: the daily records (Daily.lua, grouped by Trends.lua) as a chart and a table. A separate window,
-- not a tab: the tab strip is full. Combo boxes choose the character (all, this one, each other one of the realm),
-- what is drawn (gold, experience, time played, looted items) and the period (7 days up to the lifetime).
-- A day without a record is a gap in the chart and has no row. Hovering a bar shows that day in detail.
local View = {}
ns.TrendsView = View

local Style = ns.Style
local CHART_WIDTH, CHART_HEIGHT, CHART_X, CHART_Y = 935, 236, 15, -98
-- The plot area inside the chart: scale labels on the left, the balance scale on the right, dates below.
View.PLOT = { left = 100, top = 14, width = 718, height = 196 }
local ROWS, ROW_HEIGHT, TABLE_Y = 8, 22, -382
local COLUMNS = {
    { 'Date', 0, 90 }, { 'Gained', 90, 120 }, { 'Spent', 210, 115 }, { 'Balance', 325, 130 }, { 'Experience', 455, 90 },
    { 'Level', 545, 70 }, { 'Played', 615, 80 }, { 'Kills', 695, 55 }, { 'Quests', 750, 55 }, { 'Deaths', 805, 55 },
    { 'Looted', 860, 70 },
}
local METRICS = {
    { value = 'gold', label = 'Gold' }, { value = 'experience', label = 'Experience' },
    { value = 'played', label = 'Time played' }, { value = 'gathered', label = 'Looted items' },
}
local PERIODS = {
    { value = 7, label = 'Last 7 days' }, { value = 30, label = 'Last 30 days' }, { value = 90, label = 'Last 90 days' },
    { value = 365, label = 'Last year' }, { value = 'all', label = 'Lifetime' },
}
-- The parts of a bar, bottom first, with their colors.
local PARTS = {
    gold = { { 'gained', 0.30, 0.78, 0.30 }, { 'spent', 0.86, 0.30, 0.24 } },
    experience = { { 'kill', 0.86, 0.38, 0.26 }, { 'quest', 1.00, 0.82, 0.20 }, { 'other', 0.45, 0.65, 1.00 } },
    played = { { 'played', 0.45, 0.65, 1.00 } },
    gathered = { { 'gathered', 0.40, 0.80, 0.40 } },
}
local NOTES = {
    gold = 'Bars above the line are the money gained while playing, bars below it the money spent. The gold line is the balance, with its scale on the right. Money that changed while logged out is in the tooltip only.',
    experience = 'Experience per day: kills (red), quests (yellow) and other (blue). Level-ups are in the tooltip.',
    played = 'Time played per day. A session that runs past midnight is split between the two days. Kills include those of your group.',
    gathered = 'The quantity of items looted per day: corpses, herbs, ore, skinning, fishing, chests and won rolls. Bought, rewarded and crafted items are not counted. The tooltip lists the items.',
}
local EMPTY = 'No daily records in this period yet. They start with version 0.6.120: one record per character for each day you play.'

local function realm() return GetRealmName and GetRealmName() end
local function settings()
    if not ns.settings then return {} end
    if type(ns.settings.trends) ~= 'table' then ns.settings.trends = {} end
    return ns.settings.trends
end
local function has(list, value)
    for _, option in ipairs(list) do if option.value == value then return true end end
end

local function text(parent, x, y, width, font)
    local line = parent:CreateFontString(nil, 'OVERLAY', font or 'GameFontNormalSmall')
    line:SetPoint('TOPLEFT', parent, 'TOPLEFT', x, y)
    if width then line:SetWidth(width) end
    line:SetJustifyH('LEFT')
    return line
end

local function money(copper)
    if type(copper) ~= 'number' then return ns.ListWindow.Unknown() end
    if copper < 0 then return Style.Value('-' .. ns.Economy.Coin(-copper)) end
    return Style.Value(ns.Economy.Coin(copper))
end
local function count(value) return type(value) == 'number' and Style.Value(value) or '' end
local function duration(seconds) return type(seconds) == 'number' and Style.Value(ns.ListWindow.Duration(seconds)) or '' end

-- A bucket's date: the day, the week it starts, or the month.
function View.Label(bucket, unit)
    if unit == 'month' then return date('%b %Y', bucket.at) end
    if unit == 'week' then return 'Week of ' .. date('%d %b', bucket.at) end
    return date('%d %b', bucket.at)
end

-- The value a bar part shows.
local function part(bucket, metric, name)
    if metric == 'experience' then return bucket.xp and bucket.xp[name] or 0 end
    return bucket[name] or 0
end

local function line(tip, label, value)
    tip:AddDoubleLine(Style.Label(label), value)
    if Style.Small then Style.Small(tip) end
end

function View.Tooltip(tip, bucket, metric, unit)
    tip:AddLine(Style.Date(View.Label(bucket, unit)))
    if metric == 'gold' then
        line(tip, 'Gained', money(bucket.gained or 0))
        local income = bucket.income or {}
        for _, source in ipairs({ { 'loot', 'Loot' }, { 'quest', 'Quests' }, { 'vendor', 'Vendor sales' },
            { 'auction', 'Auction sales' }, { 'other', 'Other' } }) do
            if income[source[1]] then line(tip, '   ' .. source[2], money(income[source[1]])) end
        end
        line(tip, 'Spent', money(bucket.spent or 0))
        if bucket.repair then line(tip, '   Repairs', money(bucket.repair)) end
        if bucket.offline then line(tip, 'Changed while logged out', money(bucket.offline)) end
        line(tip, 'Balance', money(bucket.balance))
    elseif metric == 'experience' then
        local xp = bucket.xp or {}
        for _, source in ipairs({ { 'kill', 'Kills' }, { 'quest', 'Quests' }, { 'other', 'Other' } }) do
            if xp[source[1]] then line(tip, source[2], Style.Value(xp[source[1]])) end
            if source[1] == 'kill' then
                local bonus = bucket.xpBonus or {}
                if bonus.group then line(tip, '   of it group bonus', Style.Value(bonus.group)) end
                if bonus.rested then line(tip, '   of it rested bonus', Style.Value(bonus.rested)) end
            end
        end
        line(tip, 'Experience', Style.Value(bucket.experience or 0))
        if bucket.levelFirst and bucket.levelLast then
            line(tip, 'Level', Style.Value(bucket.levelFirst) .. (bucket.levelLast ~= bucket.levelFirst
                and (Style.Label(' to ') .. Style.Value(bucket.levelLast)) or ''))
        elseif bucket.levels and bucket.levels > 0 then
            line(tip, 'Levels gained', Style.Value(bucket.levels))
        end
    elseif metric == 'played' then
        line(tip, 'Played', duration(bucket.played or 0))
        for _, field in ipairs({ { 'kills', 'Kills' }, { 'quests', 'Quests turned in' }, { 'deaths', 'Deaths' } }) do
            if bucket[field[1]] then line(tip, field[2], Style.Value(bucket[field[1]])) end
        end
    else
        local items = {}
        for itemID, quantity in pairs(bucket.items or {}) do items[#items + 1] = { itemID, quantity } end
        table.sort(items, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
        for index, item in ipairs(items) do
            if index > 12 then line(tip, 'And ' .. (#items - 12) .. ' more', ''); break end
            tip:AddDoubleLine(Style.ItemLabel(item[1]), Style.Value(item[2]))
            if Style.Small then Style.Small(tip) end
        end
        line(tip, 'Looted', Style.Value(bucket.gathered or 0))
    end
end

local function hideTooltip(owner)
    if GameTooltip and GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
end

local function place(texture, chart, geometry)
    texture.geometry = geometry
    texture:ClearAllPoints()
    texture:SetPoint('TOPLEFT', chart, 'TOPLEFT', geometry.x, -geometry.y)
    texture:SetSize(math.max(1, geometry.w), math.max(1, geometry.h))
end

local function bar(index)
    local existing = View.bars[index]
    if existing then return existing end
    local chart = View.chart
    local entry = { segments = {} }
    for i = 1, 3 do
        entry.segments[i] = chart:CreateTexture(nil, 'ARTWORK')
        entry.segments[i]:Hide()
    end
    local hover = CreateFrame('Frame', nil, chart)
    hover:EnableMouse(true)
    hover:SetScript('OnEnter', function(self)
        if not entry.bucket then return end
        GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
        View.Tooltip(GameTooltip, entry.bucket, View.metric, View.unit)
        GameTooltip:Show()
    end)
    hover:SetScript('OnLeave', hideTooltip)
    hover:SetScript('OnHide', hideTooltip)
    entry.hover = hover
    View.bars[index] = entry
    return entry
end

local function lineAt(index)
    local existing = View.lines[index]
    if existing then return existing end
    local segment = View.chart:CreateLine(nil, 'OVERLAY')
    segment:SetThickness(2)
    segment:SetColorTexture(1, 0.82, 0, 1)
    View.lines[index] = segment
    return segment
end

-- A bar has data in the chosen metric.
local function drawn(bucket, metric)
    if not bucket.recorded then return false end
    -- Money that only changed while logged out has no bar part, but the day still gets its hover and tooltip.
    if metric == 'gold' and type(bucket.offline) == 'number' and bucket.offline ~= 0 then return true end
    for _, spec in ipairs(PARTS[metric]) do
        if part(bucket, metric, spec[1]) > 0 then return true end
    end
    return false
end

local function drawChart(list, metric)
    local plot = View.PLOT
    local slot = plot.width / math.max(1, #list)
    local width = math.max(1, math.floor(slot * 0.7))
    local high, low = 0, 0
    for _, bucket in ipairs(list) do
        if metric == 'gold' then
            high, low = math.max(high, bucket.gained or 0), math.max(low, bucket.spent or 0)
        else
            local total = 0
            for _, spec in ipairs(PARTS[metric]) do total = total + part(bucket, metric, spec[1]) end
            high = math.max(high, total)
        end
    end
    local range = high + low
    local scale = range > 0 and plot.height / range or 0
    local zero = plot.top + high * scale
    local used = 0
    for index, bucket in ipairs(list) do
        if drawn(bucket, metric) then
            used = used + 1
            local entry = bar(used)
            entry.bucket = bucket
            local x = plot.left + (index - 1) * slot + (slot - width) / 2
            entry.geometry = { x = x, y = plot.top, w = width, h = plot.height }
            entry.hover:ClearAllPoints()
            -- The hover covers the whole slot, so the tooltip does not flicker in the gaps between thin bars.
            entry.hoverWidth = slot
            entry.hover:SetPoint('TOPLEFT', View.chart, 'TOPLEFT', plot.left + (index - 1) * slot, -plot.top)
            entry.hover:SetSize(math.max(1, slot), plot.height)
            entry.hover:Show()
            local bottom = zero
            for i, segment in ipairs(entry.segments) do
                local spec = PARTS[metric][i]
                local amount = spec and part(bucket, metric, spec[1]) or 0
                if amount > 0 then
                    segment:SetColorTexture(spec[2], spec[3], spec[4], 0.9)
                    local h = amount * scale
                    if metric == 'gold' and spec[1] == 'spent' then
                        place(segment, View.chart, { x = x, y = zero, w = width, h = h })
                    else
                        place(segment, View.chart, { x = x, y = bottom - h, w = width, h = h })
                        bottom = bottom - h
                    end
                    segment:Show()
                else
                    segment:Hide()
                end
            end
        end
    end
    for index = used + 1, #View.bars do
        local entry = View.bars[index]
        entry.bucket = nil
        entry.hover:Hide()
        for _, segment in ipairs(entry.segments) do segment:Hide() end
    end
    View.zero:ClearAllPoints()
    View.zero:SetPoint('TOPLEFT', View.chart, 'TOPLEFT', plot.left, -zero)
    View.zero:SetSize(plot.width, 1)
    View.zero:SetShown(used > 0)
    local format = metric == 'gold' and money or (metric == 'played' and duration or count)
    View.axis.top:SetText(used > 0 and format(high) or '')
    View.axis.bottom:SetText(used > 0 and low > 0 and (Style.Value('-') .. format(low)) or '')

    -- The balance line, gold only, through the recorded buckets with a known balance.
    local points = {}
    if metric == 'gold' then
        for index, bucket in ipairs(list) do
            if bucket.recorded and type(bucket.balance) == 'number' then
                points[#points + 1] = { x = plot.left + (index - 0.5) * slot, value = bucket.balance }
            end
        end
    end
    local most, least
    for _, point in ipairs(points) do
        most, least = math.max(most or point.value, point.value), math.min(least or point.value, point.value)
    end
    for index, point in ipairs(points) do
        local share = most == least and 0.5 or (point.value - least) / (most - least)
        point.y = plot.top + plot.height * (1 - share)
        if index > 1 then
            local segment = lineAt(index - 1)
            local from = points[index - 1]
            segment:SetStartPoint('TOPLEFT', View.chart, from.x, -from.y)
            segment:SetEndPoint('TOPLEFT', View.chart, point.x, -point.y)
            segment:Show()
        end
    end
    for index = math.max(1, #points), #View.lines do View.lines[index]:Hide() end
    View.axis.right.top:SetText(most and money(most) or '')
    View.axis.right.bottom:SetText(most and most ~= least and money(least) or '')

    View.chart.note:SetShown(used == 0)
    View.chart.note:SetText(used == 0 and Style.Label(EMPTY) or '')
    -- Three dates under the chart, each centred under the slot of its own bar.
    local middleIndex = math.floor(#list / 2) + 1
    for _, spec in ipairs({ { 'first', 1, #list >= 1 }, { 'middle', middleIndex, #list > 2 }, { 'last', #list, #list > 1 } }) do
        local label, bucket = View.dates[spec[1]], list[spec[2]]
        label:SetText(bucket and spec[3] and Style.Date(View.Label(bucket, View.unit)) or '')
        label:ClearAllPoints()
        label:SetPoint('TOP', View.chart, 'TOPLEFT', plot.left + (spec[2] - 0.5) * slot, -(plot.top + plot.height) - 6)
    end
end

local function level(bucket)
    local gained = bucket.levels and bucket.levels > 0 and Style.Label(' (+' .. bucket.levels .. ')') or ''
    if bucket.levelLast then return Style.Value(tostring(bucket.levelLast)) .. gained end
    return bucket.levels and bucket.levels > 0 and Style.Value('+' .. bucket.levels) or ''
end

local function cells(bucket)
    return {
        Style.Date(View.Label(bucket, View.unit)), bucket.gained and money(bucket.gained) or '',
        bucket.spent and money(bucket.spent) or '', money(bucket.balance), count(bucket.experience), level(bucket),
        duration(bucket.played), count(bucket.kills), count(bucket.quests), count(bucket.deaths), count(bucket.gathered),
    }
end

local function drawTable()
    local list = View.tableRows or {}
    View.offset = math.max(0, math.min(View.offset or 0, math.max(0, #list - ROWS)))
    for index = 1, ROWS do
        local row = View.rows[index]
        local bucket = list[View.offset + index]
        if bucket then
            for i, value in ipairs(cells(bucket)) do row.cells[i]:SetText(value) end
            row:Show()
        else
            row:Hide()
        end
    end
    ns.Nav.SyncScrollbar(View.slider, View.offset, math.max(0, #list - ROWS))
end

function View.Scroll(delta)
    View.offset = (View.offset or 0) + delta
    drawTable()
end

local function characters() return ns.ListWindow.Characters(ns.db and ns.db.daily, realm()) end

function View.Refresh()
    local w = View.window
    if not w or not w:IsShown() then return end
    if View.character ~= false and not has(characters(), View.character) then View.character = ns.characterID or false end
    for _, drop in ipairs(View.drops) do drop.Sync() end
    local result = ns.Trends.Buckets(ns.db and ns.db.daily, realm(), View.character, View.period, time())
    View.unit = result.unit
    w.note:SetText(Style.Label(NOTES[View.metric]))
    drawChart(result.list, View.metric)
    local rows = {}
    for index = #result.list, 1, -1 do
        if result.list[index].recorded then rows[#rows + 1] = result.list[index] end
    end
    View.tableRows = rows
    drawTable()
    local totals = ns.Trends.Totals(result.list)
    if #rows == 0 then View.footer:SetText('') return end
    View.footer:SetText(Style.Label('In this period: gained ') .. money(totals.gained or 0)
        .. Style.Label(', spent ') .. money(totals.spent or 0)
        .. Style.Label(', experience ') .. Style.Value(totals.experience or 0)
        .. Style.Label(', levels ') .. Style.Value(totals.levels or 0)
        .. Style.Label(', played ') .. duration(totals.played or 0)
        .. Style.Label(' on ') .. Style.Value(#rows) .. Style.Label(#rows == 1 and ' ' .. View.unit or ' ' .. View.unit .. 's'))
end

local function create()
    local w = CreateFrame('Frame', 'TitanGatheredForeverTrendsWindow', UIParent, 'BasicFrameTemplateWithInset')
    View.window = w
    if UISpecialFrames then table.insert(UISpecialFrames, 'TitanGatheredForeverTrendsWindow') end
    w:SetPoint('CENTER', UIParent, 'CENTER', 0, 0)
    w:SetClampedToScreen(true); w:SetMovable(true); w:EnableMouse(true); w:RegisterForDrag('LeftButton')
    ns.Nav.Frame(w, 'trends', true)
    w:SetScript('OnHide', function() if GameTooltip then GameTooltip:Hide() end end)
    if w.TitleText then w.TitleText:SetText('Titan Gathered Forever Trends') end
    w.note = text(w, 15, -33, 950)
    View.drops = {
        ns.Nav.Dropdown(w, 15, -62, 190, characters, function() return View.character end,
            function(value) View.character = value; View.offset = 0; View.Refresh() end),
        ns.Nav.Dropdown(w, 215, -62, 150, function() return METRICS end, function() return View.metric end,
            function(value) View.metric = value; settings().metric = value; View.Refresh() end),
        ns.Nav.Dropdown(w, 375, -62, 150, function() return PERIODS end, function() return View.period end,
            function(value) View.period = value; settings().period = value; View.offset = 0; View.Refresh() end),
    }
    w.drops = View.drops
    local chart = CreateFrame('Frame', nil, w)
    View.chart = chart
    chart:SetPoint('TOPLEFT', w, 'TOPLEFT', CHART_X, CHART_Y)
    chart:SetSize(CHART_WIDTH, CHART_HEIGHT)
    local fill = chart:CreateTexture(nil, 'BACKGROUND')
    fill:SetAllPoints(chart)
    fill:SetColorTexture(0.035, 0.025, 0.018, 0.9)
    local plot = View.PLOT
    View.zero = chart:CreateTexture(nil, 'ARTWORK')
    View.zero:SetColorTexture(0.55, 0.36, 0.17, 0.8)
    View.axis = {
        top = text(chart, 6, -plot.top + 2, plot.left - 10), bottom = text(chart, 6, -(plot.top + plot.height) + 10, plot.left - 10),
        right = { top = text(chart, plot.left + plot.width + 6, -plot.top + 2, CHART_WIDTH - plot.left - plot.width - 8),
            bottom = text(chart, plot.left + plot.width + 6, -(plot.top + plot.height) + 10, CHART_WIDTH - plot.left - plot.width - 8) },
    }
    chart.note = chart:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
    chart.note:SetPoint('CENTER', chart, 'CENTER', 0, 0)
    chart.note:SetWidth(600)
    View.dates = {}
    for _, name in ipairs({ 'first', 'middle', 'last' }) do
        local label = text(chart, plot.left, -(plot.top + plot.height) - 6, 90)
        label:SetJustifyH('CENTER')
        View.dates[name] = label
    end
    View.bars, View.lines = View.bars or {}, View.lines or {}
    local header = CreateFrame('Frame', nil, w)
    header:SetPoint('TOPLEFT', w, 'TOPLEFT', 15, TABLE_Y + 34)
    header:SetSize(CHART_WIDTH, 20)
    for _, column in ipairs(COLUMNS) do text(header, column[2], 0, column[3]):SetText(column[1]) end
    ns.Nav.Divider(w, 15, TABLE_Y + 14, CHART_WIDTH)
    View.rows = {}
    for index = 1, ROWS do
        local row = CreateFrame('Frame', nil, w)
        row:SetSize(CHART_WIDTH, ROW_HEIGHT)
        row:SetPoint('TOPLEFT', w, 'TOPLEFT', 15, TABLE_Y - (index - 1) * ROW_HEIGHT)
        row.cells = {}
        for i, column in ipairs(COLUMNS) do row.cells[i] = text(row, column[2], 0, column[3], 'GameFontHighlightSmall') end
        View.rows[index] = row
    end
    View.slider = ns.Nav.Scrollbar(w, 15 + CHART_WIDTH + 8, TABLE_Y, ROWS * ROW_HEIGHT,
        function(value) View.offset = math.floor(value + 0.5); drawTable() end, function(delta) View.Scroll(-delta) end)
    if w.EnableMouseWheel then w:EnableMouseWheel(true) end
    w:SetScript('OnMouseWheel', function(_, delta) View.Scroll(-delta) end)
    View.footer = text(w, 15, TABLE_Y - ROWS * ROW_HEIGHT - 8, 950)
end

function View.Show()
    local saved = settings()
    View.metric = View.metric or (PARTS[saved.metric] and saved.metric) or 'gold'
    if View.period == nil then View.period = has(PERIODS, saved.period) and saved.period or 30 end
    if View.character == nil then View.character = ns.characterID or false end
    if not View.window then create() end
    View.window:Show()
    View.Refresh()
end

function View.Toggle()
    if View.window and View.window:IsShown() then View.window:Hide() else View.Show() end
end
