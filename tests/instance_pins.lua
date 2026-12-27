-- The entrance pins of the Instances module: seeded entrances placed through the world-to-map conversion, learned
-- entrances of Forever's own instances, the switch, and the hover summary.
local function eq(actual, expected, what)
    assert(actual == expected, (what or '') .. ': expected ' .. tostring(expected) .. ', got ' .. tostring(actual))
end
local function has(text, part, what) assert(tostring(text):find(part, 1, true), (what or part) .. ' in ' .. tostring(text)) end

_G.time = function() return os.time({ year = 2026, month = 12, day = 12, hour = 20 }) end
_G.date = os.date
_G.GetRealmName = function() return 'Forever' end
local QUALITY = { [2589] = 1, [9818] = 3, [4299] = 2, [7777] = 4 }
_G.C_Item = { GetItemInfo = function(id) return 'Item ' .. id, nil, QUALITY[id] end }
_G.ITEM_QUALITY_COLORS = {}
_G.CreateFrame = function() return { RegisterEvent = function() end, SetScript = function() end } end
_G.C_Map = { GetMapRectOnMap = function(child, parent)
    if child == 1426 and parent == 1415 then return 0.4, 0.6, 0.5, 0.7 end
end }

local ns = { settings = {}, characterID = 'Player-A', IsPublic = function() return true end }
_G.TitanGatheredForever = ns
for _, name in ipairs({ 'Navigation', 'Style', 'ListWindow', 'PinStyle' }) do
    assert(loadfile('TitanGatheredForever/' .. name .. '.lua'))('TitanGatheredForever', ns)
end
ns.Style.Small = function() end
ns.Style.Note = function(tip, text) tip:AddLine(text) end
ns.ItemName = function(id) return 'Item ' .. id end
ns.Economy = { Coin = function(copper) return copper .. 'c' end }
local converted = {}
ns.NpcSources = { WorldToMap = function(continent, x, y, mapID)
    converted[#converted + 1] = mapID
    if continent == 0 and x == -8762.38 and y == 848.01 and mapID == 1453 then return 0.4, 0.55 end
end }
ns.ListWindow.Create = function() return { Show = function() end } end
for _, file in ipairs({ 'InstanceSeed', 'Instances', 'InstancesView', 'InstancePins' }) do
    assert(loadfile('TitanGatheredForever_Instances/' .. file .. '.lua'))('TitanGatheredForever_Instances', ns)
end
local Pins = ns.InstancePins

local start = os.time({ year = 2026, month = 12, day = 12, hour = 18 })
ns.db = { instances = { cleared = {}, entrances = { [3065] = { mapID = 1426, x = 0.31, y = 0.42, seen = 1 } }, runs = {
    { realm = 'Forever', character = 'Player-A', map = 34, name = 'Stormwind Stockade', difficulty = 1, startAt = start,
      inside = 1260, items = { [2589] = 3, [9818] = 1, [4299] = 1, [7777] = 1, [5555] = 1 },
      bosses = { { id = 2756 }, { id = 2757 }, { id = 2758 }, { id = 2759 }, { id = 2760 } } },
    { realm = 'Forever', character = 'Player-B', map = 34, name = 'Stormwind Stockade', difficulty = 1, startAt = start - 86400,
      inside = 2000, bosses = { { id = 2756 } } },
} } }

-- a seeded entrance on the map that holds it
local nodes = Pins.List(1453)
eq(#nodes, 1, 'Stockade in Stormwind')
eq(nodes[1].kind, 'Dungeon'); eq(nodes[1].map, 34); eq(nodes[1].x, 0.4); eq(nodes[1].y, 0.55)
assert(nodes[1].npcID < 0, 'a pin id that no NPC uses')

-- a learned entrance on its own map and on the parent map
nodes = Pins.List(1426)
eq(#nodes, 1); eq(nodes[1].map, 3065); eq(nodes[1].x, 0.31); eq(nodes[1].y, 0.42)
nodes = Pins.List(1415)
local thanes
for _, node in ipairs(nodes) do if node.map == 3065 then thanes = node end end
assert(thanes, 'learned entrance on the continent'); eq(thanes.x, 0.4 + 0.31 * 0.2); eq(thanes.y, 0.5 + 0.42 * 0.2)

-- the pins of a map are kept until an entrance is learned or the switch changes (the minimap asks 5 times a second)
local before = #converted
Pins.List(1453); Pins.List(1453)
eq(#converted, before, 'cached')
ns.Instances.EntranceChanged()
Pins.List(1453)
assert(#converted > before, 'computed again after a learned entrance')

-- the switch hides them, and the pins come only from the module
ns.settings.mapInstances = false
eq(#Pins.List(1453), 0, 'switched off'); eq(Pins.Enabled(), false)
ns.settings.mapInstances = nil
eq(Pins.Enabled(), true)

-- raids get their own kind
eq(Pins.KindOf(409), 'Raid'); eq(Pins.KindOf(34), 'Dungeon')

-- the hover: name, kind and bosses, runs, the last run, the fastest clear, the loot
local tip = { lines = {} }
function tip:AddLine(text) self.lines[#self.lines + 1] = text end
function tip:AddDoubleLine(left, right) self.lines[#self.lines + 1] = left .. ' = ' .. right end
Pins.FillTooltip(tip, Pins.List(1453)[1])
local text = table.concat(tip.lines, '\n')
has(text, 'Stormwind Stockade'); has(text, 'Dungeon'); has(text, '5', 'bosses')
has(text, 'Runs'); has(text, '2', 'all runs'); has(text, 'this character'); has(text, '21m', 'fastest clear')
has(text, 'Item 9818', 'a blue item'); has(text, 'Item 7777', 'an epic item')
assert(not text:find('Item 2589', 1, true), 'no common cloth'); assert(not text:find('Item 4299', 1, true), 'no green item')
assert(not text:find('Item 5555', 1, true), 'an item whose quality is not known yet is left out')
has(text, os.date('%Y-%m-%d', start), 'the last run')
has(text, 'Visited', 'a seeded entrance confirmed by a run')
assert(not text:find('Classic', 1, true), 'no word about the Classic database')
tip.lines = {}
Pins.FillTooltip(tip, thanes)
text = table.concat(tip.lines, '\n')
has(text, 'The Hall of Thanes'); has(text, 'No run yet'); has(text, 'Visited', 'a learned entrance was entered')

-- a seeded entrance nobody entered yet
tip.lines = {}
Pins.FillTooltip(tip, { kind = 'Dungeon', map = 36 })
text = table.concat(tip.lines, '\n')
has(text, 'Not visited yet')

-- a wing instance lists its wings
tip.lines = {}
Pins.FillTooltip(tip, { kind = 'Dungeon', map = 189 })
text = table.concat(tip.lines, '\n')
has(text, 'Graveyard'); has(text, 'Cathedral')

-- the pin labels and icons of the two kinds
has(ns.PinStyle.Label('Dungeon'), 'Dungeon entrance'); has(ns.PinStyle.Label('Raid'), 'Raid entrance')
assert(ns.PinStyle.Icon(nil, 'Dungeon') ~= ns.PinStyle.Icon(nil, 'Raid'), 'two icons')

print('instance pins: all checks passed')
