-- The Trends window: combo boxes, the chart (bars, the balance line, gaps) and the table of days.
local function eq(actual, expected, what)
    assert(actual == expected, (what or '') .. ': expected ' .. tostring(expected) .. ', got ' .. tostring(actual))
end

local function frame(parent)
    local f = { parent = parent, shown = true, scripts = {} }
    for _, method in ipairs({ 'SetClampedToScreen', 'SetFrameLevel', 'SetSize', 'EnableMouse', 'SetJustifyH',
        'SetWordWrap', 'SetColorTexture', 'SetStartPoint', 'SetEndPoint', 'SetThickness', 'SetHeight',
        'SetMovable', 'RegisterForDrag', 'SetToplevel', 'SetDrawLayer', 'SetJustifyV', 'SetAllPoints' }) do
        f[method] = function() end
    end
    function f:SetText(value) self.text = value end
    function f:SetWidth(value) self.width = value end
    function f:GetText() return self.text end
    function f:SetShown(shown)
        shown = shown and true or false
        if shown == self.shown then return end
        self.shown = shown
        local hook = self.scripts[shown and 'OnShow' or 'OnHide']
        if hook then hook(self) end
    end
    function f:Hide() self:SetShown(false) end
    function f:Show() self:SetShown(true) end
    function f:IsShown() return self.shown end
    function f:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
    function f:ClearAllPoints() self.anchor = nil end
    function f:SetPoint(point, relative, relativePoint, x, y) self.anchor = { point, relative, relativePoint, x, y } end
    function f:SetScript(name, fn) self.scripts[name] = fn end
    f.HookScript = f.SetScript
    function f:CreateFontString() return frame(self) end
    f.CreateTexture, f.CreateLine = f.CreateFontString, f.CreateFontString
    return f
end
_G.UIParent = frame()
_G.CreateFrame = function(_, _, parent) return frame(parent) end
_G.UISpecialFrames = {}
_G.time = function(t) return os.time(t or { year = 2026, month = 12, day = 12, hour = 15 }) end
_G.date = os.date
_G.GetRealmName = function() return 'Forever' end
_G.C_Item = { GetItemInfo = function() return 'Peacebloom', nil, 1 end }
_G.ITEM_QUALITY_COLORS = {}
local tooltip = { lines = {} }
function tooltip:SetOwner() self.lines = {} end
function tooltip:AddLine(text) self.lines[#self.lines + 1] = text end
function tooltip:AddDoubleLine(left, right) self.lines[#self.lines + 1] = left .. ' = ' .. right end
function tooltip:Show() end
function tooltip:Hide() end
function tooltip:IsOwned() return true end
function tooltip:NumLines() return #self.lines end
_G.GameTooltip = tooltip

local ns = { settings = {}, characterID = 'Player-A', IsPublic = function() return true end }
for _, name in ipairs({ 'Style', 'ListWindow' }) do
    assert(loadfile('TitanGatheredForever/' .. name .. '.lua'))('TitanGatheredForever', ns)
end
ns.Style.Small = function() end
ns.ItemName = function() return 'Peacebloom' end
ns.Economy = { Coin = function(copper) return copper .. 'c' end }
ns.Nav = {
    Frame = function() end,
    Dropdown = function(parent, x, y, width, options, get, set)
        local drop = frame(parent)
        drop.options, drop.get, drop.set, drop.Sync = options, get, set, function() end
        parent.drops = parent.drops or {}
        parent.drops[#parent.drops + 1] = drop
        return drop
    end,
    Scrollbar = function(parent) return frame(parent) end,
    SyncScrollbar = function(slider, offset, last) slider.last = last end,
    Divider = function(parent) return frame(parent) end,
}
for _, name in ipairs({ 'Trends', 'TrendsView' }) do
    assert(loadfile('TitanGatheredForever/' .. name .. '.lua'))('TitanGatheredForever', ns)
end
local View = ns.TrendsView

local function key(day) return os.date('%Y-%m-%d', os.time({ year = 2026, month = 12, day = day, hour = 12 })) end
ns.db = { daily = { Forever = {
    ['Player-A'] = { days = {
        [key(8)] = { gained = 1000, moneyLast = 5000, played = 3600, income = { loot = 600 }, xp = { kill = 400, quest = 100 },
            levelFirst = 20, levelLast = 21, kills = 12 },
        [key(10)] = { gained = 200, spent = 700, moneyLast = 4500, played = 1800, spend = { repair = 300 }, xp = { quest = 900 } },
        [key(12)] = { gained = 50, moneyLast = 4550, played = 60, items = { [2447] = 4 } },
    } },
    ['Player-B'] = { days = { [key(11)] = { gained = 9, moneyLast = 100 } } },
} } }
ns.db.characters = { ['Player-B'] = { economyName = 'Alt' } }

local function shownBars()
    local list = {}
    for _, bar in ipairs(View.bars) do if bar.hover.shown then list[#list + 1] = bar end end
    return list
end
local function shownLines()
    local count = 0
    for _, line in ipairs(View.lines) do if line.shown then count = count + 1 end end
    return count
end

-- opens with three combo boxes, gold for this character over 30 days
View.Show()
local w = View.window
assert(w.shown, 'window shown')
eq(#w.drops, 3, 'combo boxes')
eq(View.metric, 'gold'); eq(View.period, 30); eq(View.character, 'Player-A')
local bars = shownBars()
eq(#bars, 3, 'one bar per recorded day, gaps have none')
assert(bars[1].geometry.x < bars[2].geometry.x and bars[2].geometry.x < bars[3].geometry.x, 'oldest left')
eq(bars[1].bucket.from, key(8))
assert(bars[1].segments[1].shown and bars[1].segments[1].geometry.h > 0, 'gained bar')
assert(not bars[1].segments[2].shown, 'no spent bar without spending')
assert(bars[2].segments[2].shown and bars[2].segments[2].geometry.h > 0, 'spent bar')
assert(bars[2].segments[2].geometry.y > bars[2].segments[1].geometry.y, 'spent below gained')
eq(shownLines(), 2, 'balance line through three days')
assert(not View.chart.note.shown, 'no empty note')
assert(View.axis.right.top.text:find('5000c', 1, true), 'balance scale on the right')
-- the dates under the chart are centred under their own bars: the last one under today's bar
local last = bars[3]
eq(View.dates.last.anchor[1], 'TOP', 'centred')
assert(math.abs(View.dates.last.anchor[4] - (last.geometry.x + last.geometry.w / 2)) < 0.01, 'under the last bar')
assert(View.dates.first.anchor[4] < View.dates.middle.anchor[4] and View.dates.middle.anchor[4] < View.dates.last.anchor[4])

-- the table: newest first, money as coins
eq(View.rows[1].cells[1].text, ns.Style.Date(os.date('%d %b', os.time({ year = 2026, month = 12, day = 12, hour = 12 }))))
assert(View.rows[1].cells[2].text:find('50c', 1, true), 'gained')
assert(View.rows[2].cells[3].text:find('700c', 1, true), 'spent')
eq(View.rows[3].cells[6].text, ns.Style.Value('21') .. ns.Style.Label(' (+1)'), 'level with the levels gained')
assert(not View.rows[4].shown, 'only three rows')
assert(View.footer.text:find('1250c', 1, true), 'footer totals')

-- the tooltip of a bar
bars[1].hover.scripts.OnEnter(bars[1].hover)
local text = table.concat(tooltip.lines, '\n')
assert(text:find('Loot', 1, true) and text:find('600c', 1, true), text)
assert(text:find('Other', 1, true) and text:find('400c', 1, true), 'other income')
assert(text:find(os.date('%d %b', bars[1].bucket.at), 1, true), 'date')

-- experience: stacked segments, no balance line
w.drops[2].set('experience')
eq(ns.settings.trends.metric, 'experience', 'metric remembered')
bars = shownBars()
eq(#bars, 2, 'days with experience')
local kill, quest = bars[1].segments[1].geometry, bars[1].segments[2].geometry
assert(kill.h > 0 and quest.h > 0 and quest.y + quest.h <= kill.y + 0.001, 'quest stacked on kill')
eq(shownLines(), 0, 'no balance line')
bars[1].hover.scripts.OnEnter(bars[1].hover)
assert(table.concat(tooltip.lines, '\n'):find('Level', 1, true), 'level-up in the tooltip')

-- gathered: the tooltip lists the items
w.drops[2].set('gathered')
bars = shownBars()
eq(#bars, 1)
bars[1].hover.scripts.OnEnter(bars[1].hover)
assert(table.concat(tooltip.lines, '\n'):find('Peacebloom', 1, true), 'item named')

-- all characters, 90 days: every bar inside the chart and at least 1 px wide
w.drops[1].set(false)
w.drops[2].set('played')
w.drops[3].set(90)
eq(View.character, false)
for _, bar in ipairs(shownBars()) do
    assert(bar.geometry.w >= 1, 'bar width')
    assert(bar.geometry.x >= View.PLOT.left and bar.geometry.x + bar.geometry.w <= View.PLOT.left + View.PLOT.width + 0.001, 'inside')
end
local labels = {}
for _, option in ipairs(w.drops[1].options()) do labels[#labels + 1] = option.label end
eq(table.concat(labels, ','), 'This character,All characters,Alt')

-- a character that is gone falls back to this character
View.character = 'Gone'
View.Refresh()
eq(View.character, 'Player-A')

-- no records: the chart says so and nothing errors
ns.db.daily = nil
w.drops[3].set('all')
eq(#shownBars(), 0)
assert(View.chart.note.shown and View.chart.note.text:find('No daily records', 1, true), 'empty note')
assert(not View.rows[1].shown, 'no rows')

-- a day where only money changed while logged out still has a bar with a tooltip, and the hover covers the slot
ns.db.daily = { Forever = { ['Player-A'] = { days = { [key(11)] = { offline = -300, moneyFirst = 700, moneyLast = 700 } } } } }
w.drops[1].set('Player-A'); w.drops[2].set('gold'); w.drops[3].set(30)
eq(#shownBars(), 1, 'offline day')
shownBars()[1].hover.scripts.OnEnter(shownBars()[1].hover)
assert(table.concat(tooltip.lines, '\n'):find('-300c', 1, true), 'offline in the tooltip')
eq(shownBars()[1].hoverWidth, View.PLOT.width / 30, 'hover as wide as the slot')

-- the scale labels stay inside the chart and have room for a large balance in coins
for _, label in ipairs({ View.axis.right.top, View.axis.right.bottom }) do
    assert(label.anchor[4] + label.width <= 935, 'right label inside the chart')
    assert(label.width >= 105, 'right label wide enough')
end
assert(View.axis.top.width >= 90, 'left label wide enough')

-- toggling hides the window
View.Toggle()
assert(not w.shown, 'hidden')

print('trends view: all checks passed')
