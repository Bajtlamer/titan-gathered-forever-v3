-- The Instances window: one row per run, filters, the row tooltip and the footer.
local function eq(actual, expected, what)
    assert(actual == expected, (what or '') .. ': expected ' .. tostring(expected) .. ', got ' .. tostring(actual))
end
local function has(text, part, what) assert(tostring(text):find(part, 1, true), (what or part) .. ' in ' .. tostring(text)) end

_G.time = function(t) return os.time(t or { year = 2026, month = 12, day = 12, hour = 20 }) end
_G.date = os.date
_G.GetRealmName = function() return 'Forever' end
_G.C_Item = { GetItemInfo = function(id) return 'Item ' .. id, nil, 2 end }
_G.ITEM_QUALITY_COLORS = {}
_G.CreateFrame = function() return { RegisterEvent = function() end, SetScript = function() end } end

local ns = { settings = {}, characterID = 'Player-A', IsPublic = function() return true end }
_G.TitanGatheredForever = ns
for _, name in ipairs({ 'Navigation', 'Style', 'ListWindow' }) do
    assert(loadfile('TitanGatheredForever/' .. name .. '.lua'))('TitanGatheredForever', ns)
end
ns.ItemName = function(id) return 'Item ' .. id end
ns.Economy = { Coin = function(copper) return copper .. 'c' end }
local created
ns.ListWindow.Create = function(spec)
    created = spec
    return { Show = function() created.shown = true end, Toggle = function() end, Refresh = function() end }
end
for _, file in ipairs({ 'InstanceSeed', 'Instances', 'InstancesView' }) do
    assert(loadfile('TitanGatheredForever_Instances/' .. file .. '.lua'))('TitanGatheredForever_Instances', ns)
end
local View = ns.InstancesView

local start = os.time({ year = 2026, month = 12, day = 12, hour = 18 })
ns.db = { characters = { ['Player-B'] = { economyName = 'Alt' } }, instances = { cleared = { ['34:'] = true }, runs = {
    { realm = 'Forever', character = 'Player-A', map = 34, name = 'Stormwind Stockade', kind = 'party', difficulty = 1,
      size = 5, startAt = start, endAt = start + 1300, inside = 1260, wipes = 1, deaths = 2, kills = 41, xp = 4200, groupBonus = 900, restedBonus = 300, gained = 2350,
      spent = 120, offered = 14, items = { [2589] = 6, [1234] = 1 },
      wins = { { itemID = 1234, quantity = 1, kind = 1, roll = 87 } },
      bosses = { { id = 2756, name = 'Targorr the Dread', at = start + 120 }, { id = 2757, name = 'Kam Deepfury', at = start + 400 },
                 { id = 2758, name = 'Hamhock', at = start + 600 }, { id = 2759, name = 'Dextren Ward', at = start + 900 },
                 { id = 2760, name = 'Bazil Thredd', at = start + 1200 } } },
    { realm = 'Forever', character = 'Player-B', map = 189, name = 'Scarlet Monastery', kind = 'party', difficulty = 1,
      startAt = start - 86400, inside = 900, bosses = { { id = 444, name = 'Interrogator Vishas', at = start - 86000 } } },
    { realm = 'Forever', character = 'Player-A', map = 3065, name = 'The Hall of Thanes', kind = 'party', difficulty = 1,
      startAt = start - 3600, inside = 300, bosses = { { id = 77, name = 'Mystery', at = start - 3500, unknown = true } } },
    { realm = 'Elsewhere', character = 'Player-A', map = 34, name = 'Stormwind Stockade', startAt = start, bosses = {} },
} } }

-- a standalone window with a character and an instance filter
eq(created.strip, 'adventures', 'Adventures window tab'); eq(created.id, 'instances')
eq(#created.filters, 2, 'two filters')
eq(View.character, 'Player-A')                            -- opens on This character
View.character, View.map = false, false
local rows = created.rows({})
eq(#rows, 3, 'runs of this realm')

-- cells: date, instance (with the wing), size, time, bosses, kills, wipes, deaths, experience, gold, items, rolls won
local stockade = rows[1].run.map == 34 and rows[1] or rows[2]
for _, row in ipairs(rows) do if row.run.map == 34 then stockade = row end end
local cells = created.cells(stockade)
eq(#cells, #created.columns, 'one cell per column')
has(cells[2], 'Stormwind Stockade'); has(cells[3], '5'); has(cells[4], '21m')
has(cells[5], '5/5', 'cleared'); has(cells[5], ns.Style.green, 'a clear is green')
has(cells[6], '41', 'kills')
has(cells[10], '2350c', 'gold'); has(cells[11], '7', 'items'); has(cells[12], '1', 'rolls won')
local monastery
for _, row in ipairs(rows) do if row.run.map == 189 then monastery = row end end
has(created.cells(monastery)[2], 'Graveyard', 'the wing'); has(created.cells(monastery)[5], '1/2*', 'unconfirmed total')
local thanes
for _, row in ipairs(rows) do if row.run.map == 3065 then thanes = row end end
has(created.cells(thanes)[5], '0/4*')

-- filters: this character, an instance
View.character = 'Player-A'
eq(#created.rows({}), 2)
View.map = 34
eq(#created.rows({}), 1)
View.character, View.map = false, false
local labels = {}
for _, option in ipairs(created.filters[1].options()) do labels[#labels + 1] = option.label end
eq(table.concat(labels, ','), 'This character,All characters,Alt')
labels = {}
for _, option in ipairs(created.filters[2].options()) do labels[#labels + 1] = option.label end
eq(table.concat(labels, ','), 'All instances,Scarlet Monastery,Stormwind Stockade,The Hall of Thanes')

-- newest first by default; sort values are numbers for number columns
eq(created.default.column, 1); eq(created.default.descending, true)
eq(created.sortValue(stockade, 1), start)

-- the tooltip: bosses with the time into the run, loot, rolls and money
local tip = { lines = {} }
function tip:AddLine(text) self.lines[#self.lines + 1] = text end
function tip:AddDoubleLine(left, right) self.lines[#self.lines + 1] = left .. ' = ' .. right end
ns.Style.Small = function() end
created.tooltip(tip, stockade)
local text = table.concat(tip.lines, '\n')
has(text, 'Kam Deepfury'); has(text, '6m 40s', 'kill time into the run'); has(text, 'Item 2589'); has(text, 'Need')
has(text, '87'); has(text, '14', 'items offered'); has(text, '120c', 'spent')
has(text, 'Kills'); has(text, '41', 'kills')
has(text, 'Group bonus'); has(text, '900'); has(text, 'Rested bonus'); has(text, '300')
tip.lines = {}
created.tooltip(tip, thanes)
has(table.concat(tip.lines, '\n'), 'not in the boss list')
tip.lines = {}
created.tooltip(tip, monastery)
has(table.concat(tip.lines, '\n'), 'Bloodmage Thalnos', 'the boss still to kill')

-- the footer
local footer = created.footer({}, rows)
has(footer, '3'); has(footer, '1', 'full clears')

-- opening
View.Show()
eq(created.shown, true)

-- the Instances tab of the Adventures window
eq(created.strip, 'adventures'); eq(created.standalone, nil)
eq(created.title, 'Titan Gathered Forever Adventures')
eq(ns.Nav.strips.adventures[1].id, 'instances'); eq(ns.Nav.strips.adventures[1].label, 'Instances')
eq(#ns.Nav.strips.adventures, 1)

print('instances view: all checks passed')
