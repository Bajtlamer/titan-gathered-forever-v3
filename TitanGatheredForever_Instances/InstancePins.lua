-- Part of the Instances module (TitanGatheredForever_Instances): it runs on the shared core namespace.
local ns = TitanGatheredForever or select(2, ...)
-- Pins at dungeon and raid entrances on the world map, joined to the trainer and vendor pins (NpcSources.List). A
-- Classic instance has its entrance in the seed (the ghost entrance of the Classic database, placed through the same
-- world-to-map conversion as the trainers); an instance of Forever's own gets a pin only after the player has entered
-- it (Instances.lua learns the spot outside). Hover: the bosses, the runs, the last run, the fastest clear, the blue
-- and better loot, and whether the entrance was visited.
-- Options > Show dungeon and raid entrances (mapInstances) hides them; recording goes on.
local Pins = {}
ns.InstancePins = Pins

local ID_BASE = 10000000

local function finite(value) return type(value) == 'number' and value == value and value > -math.huge and value < math.huge end
local function instances() return ns.InstanceSeed and ns.InstanceSeed.instances or {} end
local function learned()
    local db = ns.db and ns.db.instances
    return type(db) == 'table' and type(db.entrances) == 'table' and db.entrances or {}
end

function Pins.Enabled() return not (ns.settings and ns.settings.mapInstances == false) end

function Pins.KindOf(map)
    local seed = instances()[map]
    return seed and seed.t == 2 and 'Raid' or 'Dungeon'
end

local function inside(x, y) return finite(x) and finite(y) and x >= 0 and x <= 1 and y >= 0 and y <= 1 end

-- A learned spot on the shown map: the same map, or a parent map that holds it.
local function placeLearned(spot, mapID)
    if type(spot) ~= 'table' or not finite(spot.x) or not finite(spot.y) then return end
    if spot.mapID == mapID then return spot.x, spot.y end
    if C_Map and C_Map.GetMapRectOnMap then
        local ok, left, right, top, bottom = pcall(C_Map.GetMapRectOnMap, spot.mapID, mapID)
        if ok and finite(left) and finite(right) and finite(top) and finite(bottom) then
            local x, y = left + spot.x * (right - left), top + spot.y * (bottom - top)
            if inside(x, y) then return x, y end
        end
    end
end

-- The minimap asks five times a second: the pins of a map are kept until an entrance is learned or the switch changes.
local cache = {}
function Pins.List(mapID)
    local result = {}
    if not Pins.Enabled() or type(mapID) ~= 'number' then return result end
    local key = ns.Instances and ns.Instances.version or 0
    local kept = cache[mapID]
    if kept and kept.key == key then return kept.nodes end
    local spots = learned()
    for map, seed in pairs(instances()) do
        local x, y
        if seed.e and ns.NpcSources and ns.NpcSources.WorldToMap then
            x, y = ns.NpcSources.WorldToMap(seed.e[1], seed.e[2], seed.e[3], mapID)
        elseif spots[map] then
            x, y = placeLearned(spots[map], mapID)
        end
        if inside(x, y) then
            result[#result + 1] = { kind = Pins.KindOf(map), npcID = -(ID_BASE + map), map = map, mapID = mapID, x = x, y = y }
        end
    end
    table.sort(result, function(a, b) return a.map < b.map end)
    cache[mapID] = { key = key, nodes = result }
    return result
end

local RARE = 3
local function rare(itemID)
    if not (C_Item and C_Item.GetItemInfo) then return false end
    local ok, _, _, quality = pcall(C_Item.GetItemInfo, itemID)
    return ok and ns.IsPublic(quality) and type(quality) == 'number' and quality >= RARE
end

function Pins.FillTooltip(tip, node)
    local Style, List = ns.Style, ns.ListWindow
    local small = Style.Small or function() end
    local function line(label, value) tip:AddDoubleLine(Style.Label(label), value); small(tip) end
    local map = node.map
    local seed = instances()[map] or {}
    local summary = ns.Instances.Summary(map)
    tip:AddLine(Style.Text(Style.gold, seed.n or (summary.last and summary.last.name) or ('Instance ' .. tostring(map))))
    local kind = Pins.KindOf(map) == 'Raid' and 'Raid' or 'Dungeon'
    if seed.w then
        local optional = {}
        for _, id in ipairs(seed.o or {}) do optional[id] = true end
        local parts = {}
        for _, wing in ipairs(seed.w) do
            local count = 0
            for _, id in ipairs(wing[2]) do if not optional[id] then count = count + 1 end end
            parts[#parts + 1] = Style.Value(wing[1]) .. Style.Label(' ' .. count)
        end
        tip:AddLine(Style.Label(kind .. ', wings with their bosses: ') .. table.concat(parts, Style.Label(', ')))
    else
        local total = ns.Instances.Total({ map = map, difficulty = 1, bosses = {} }).total
        tip:AddLine(Style.Label(kind) .. (total and (Style.Label(', ') .. Style.Value(total) .. Style.Label(total == 1 and ' boss' or ' bosses')) or ''))
    end
    if summary.runs == 0 then
        tip:AddLine(Style.Label('No run yet.'))
    else
        line('Runs', Style.Value(summary.runs) .. Style.Label(', this character ') .. Style.Value(summary.mine))
        local last = summary.last
        local total = ns.Instances.Total(last)
        line('Last run', Style.Date(date('%Y-%m-%d', last.startAt or 0)) .. Style.Label(', ')
            .. Style.Value(List.Duration(last.inside or 0)) .. Style.Label(', bosses ')
            .. Style.Value(total.killed .. '/' .. (total.total or 'n/a')))
        if summary.fastest then
            line('Fastest full clear', Style.Value(List.Duration(summary.fastest.inside))
                .. Style.Label(' on ') .. Style.Date(date('%Y-%m-%d', summary.fastest.startAt or 0)))
        end
        -- Only blue and better items (mostly boss loot): cloth and grey or green drops would crowd them out. An item
        -- whose quality the client has not loaded yet is left out rather than guessed.
        local items = {}
        for itemID, quantity in pairs(summary.items) do
            if rare(itemID) then items[#items + 1] = { itemID, quantity } end
        end
        table.sort(items, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
        if #items > 0 then tip:AddLine(Style.Label('Rare loot here')) end
        for index = 1, math.min(6, #items) do
            tip:AddDoubleLine('   ' .. Style.ItemLabel(items[index][1]), Style.Value(items[index][2])); small(tip)
        end
        if #items > 6 then tip:AddLine(Style.Label('   and ') .. Style.Value(#items - 6) .. Style.Label(' more')) end
    end
    -- Visited: a run here, or an entrance learned on the way in. A seeded entrance nobody entered is still unconfirmed.
    if Style.Note then
        local visited = summary.runs > 0 or not seed.e
        Style.Note(tip, Style.Label(visited and 'Visited, the entrance is confirmed.' or 'Not visited yet.'))
    end
end
