local _, ns = ...
local Npc = {}
ns.NpcSources = Npc

Npc.Kinds = { 'Alchemy', 'Blacksmithing', 'Cooking', 'Enchanting', 'Engineering', 'FirstAid', 'Fishing',
    'Herbs', 'Leatherworking', 'Mining', 'Skinning', 'Tailoring' }
local labels = { FirstAid = 'First Aid', Herbs = 'Herbalism' }
-- Seed continents (world map ids in the dump). Anything else, such as instances, is never placed.
local supported = { [0] = true, [1] = true }
local SHOWN = 15
local cache = {}

local function finite(value)
    return type(value) == 'number' and value == value and value > -math.huge and value < math.huge
end
local function seedNpcs() return (ns.NpcSeed and ns.NpcSeed.npcs) or {} end
local function observed() return (ns.db and ns.db.npcs) or {} end

function Npc.Label(kind) return labels[kind] or kind end

-- Whether the addon of a profession is installed and switched on: pins, lists and prices work with those professions
-- only. Without a catalogue (tests) every profession counts.
local function installed(kind)
    if not ns.Catalog or not ns.Catalog.Installed then return true end
    return ns.Catalog.Installed(kind)
end
Npc.Installed = installed

-- The kinds of a list that belong to installed professions.
function Npc.InstalledKinds(list)
    local result = {}
    for _, kind in ipairs(list or Npc.Kinds) do if installed(kind) then result[#result + 1] = kind end end
    return result
end
function Npc.Invalidate() cache = {} end

-- NPCs the player asked to find (from the unlearned recipes window). They are shown whatever the map
-- filters say, and the mark ends after a while or when another recipe is chosen.
local HIGHLIGHT_SECONDS = 300
local highlight
local function now() return GetTime and GetTime() or 0 end

function Npc.HasHighlight()
    if highlight and now() >= highlight.expires then highlight = nil end
    return highlight ~= nil
end

function Npc.IsHighlighted(npcID)
    return Npc.HasHighlight() and highlight.ids[npcID] == true
end

function Npc.SetHighlight(npcIDs)
    highlight = nil
    if type(npcIDs) ~= 'table' or #npcIDs == 0 then return end
    local ids = {}
    for _, id in ipairs(npcIDs) do ids[id] = true end
    highlight = { ids = ids, expires = now() + HIGHLIGHT_SECONDS }
    -- Pins are redrawn once more when the mark expires so the rings do not linger.
    if C_Timer and C_Timer.After then
        C_Timer.After(HIGHLIGHT_SECONDS + 1, function()
            if ns.Map and ns.Map.Update then ns.Map.Update() end
            if ns.Minimap and ns.Minimap.Update then ns.Minimap.Update() end
        end)
    end
end

function Npc.Enabled()
    local settings = ns.settings or {}
    return settings.mapTrainers ~= false or settings.mapRecipeVendors ~= false or settings.mapRepairVendors ~= false
        or (ns.WeaponMasters ~= nil and settings.mapWeaponMasters ~= false)
        or (ns.JournalPins ~= nil and ns.JournalPins.Enabled()) or (ns.InstancePins ~= nil and ns.InstancePins.Enabled())
        or Npc.HasHighlight()
end

function Npc.Coin(copper)
    local gold, silver, rest = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    if gold > 0 then parts[#parts + 1] = gold .. 'g' end
    if silver > 0 then parts[#parts + 1] = silver .. 's' end
    if rest > 0 or #parts == 0 then parts[#parts + 1] = rest .. 'c' end
    return table.concat(parts, ' ')
end

-- Classic client money format: number followed by its gold, silver or copper icon.
local coinIcons = { gold = '|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t',
    silver = '|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t', copper = '|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t' }
function Npc.CoinIcons(copper)
    local gold, silver, rest = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    if gold > 0 then parts[#parts + 1] = gold .. coinIcons.gold end
    if silver > 0 then parts[#parts + 1] = silver .. coinIcons.silver end
    if rest > 0 or #parts == 0 then parts[#parts + 1] = rest .. coinIcons.copper end
    return table.concat(parts, ' ')
end

-- Merge one NPC. Observed values replace seed values; missing evidence stays nil.
function Npc.Record(npcID)
    local seed, saw = seedNpcs()[npcID], observed()[npcID]
    if not seed and not saw then return nil end
    local record = { npcID = npcID, confirmed = saw ~= nil, lastSeen = saw and saw.lastSeen,
        name = (saw and saw.name) or (seed and seed.n) or ('NPC ' .. npcID) }
    record.profession = (saw and saw.profession) or (seed and seed.p)
    if record.profession then
        local rows = {}
        if saw and saw.trainer then
            for _, row in ipairs(saw.trainer) do
                rows[#rows + 1] = { name = row.name, skill = row.skill, cost = row.cost, level = row.level, observed = true }
            end
        elseif seed and seed.t then
            for _, row in ipairs(seed.t) do
                rows[#rows + 1] = { spellID = row[1], name = row[2], cost = row[3],
                    skill = row[4] > 0 and row[4] or nil, observed = false }
            end
        end
        record.trainer = rows
    end
    record.goods = saw and saw.goods
    local vendor = {}
    if saw and saw.vendor then
        for _, row in ipairs(saw.vendor) do
            vendor[#vendor + 1] = { itemID = row.itemID, kind = row.kind, price = row.price, skill = row.skill,
                extendedCost = row.extendedCost, observed = true }
        end
    elseif seed and seed.v then
        for _, row in ipairs(seed.v) do
            vendor[#vendor + 1] = { itemID = row[1], kind = row[2], price = row[3] > 0 and row[3] or nil,
                skill = row[4] > 0 and row[4] or nil, observed = false }
        end
    end
    if #vendor > 0 then record.vendor = vendor end
    -- Repairs equipment: a visit decides (true or false), then the Classic flag; nil when nothing says so.
    if saw and type(saw.repairs) == 'boolean' then record.repairs = saw.repairs
    elseif seed and seed.r == 1 then record.repairs = true end
    return record
end

local function axes(a, b)
    if ns.settings and ns.settings.npcAxisSwap == true then return b, a end
    return a, b
end

function Npc.WorldToMap(continent, a, b, mapID)
    if not supported[continent] or not C_Map or not C_Map.GetMapPosFromWorldPos or not CreateVector2D then return end
    local first, second = axes(a, b)
    local ok, _, position = pcall(C_Map.GetMapPosFromWorldPos, continent, CreateVector2D(first, second), mapID)
    if not ok or type(position) ~= 'table' or not position.GetXY then return end
    local x, y = position:GetXY()
    if finite(x) and finite(y) and x >= 0 and x <= 1 and y >= 0 and y <= 1 then return x, y end
end

local function observedPlace(saw, mapID)
    if not saw or not saw.mapID then return end
    if saw.mapID == mapID then return saw.x, saw.y end
    if C_Map and C_Map.GetMapRectOnMap then
        local ok, left, right, top, bottom = pcall(C_Map.GetMapRectOnMap, saw.mapID, mapID)
        if ok and finite(left) and finite(right) and finite(top) and finite(bottom) then
            local x, y = left + saw.x * (right - left), top + saw.y * (bottom - top)
            if x >= 0 and x <= 1 and y >= 0 and y <= 1 then return x, y end
        end
    end
end

local function place(npcID, mapID)
    local saw, seed = observed()[npcID], seedNpcs()[npcID]
    local x, y = observedPlace(saw, mapID)
    if x then return x, y end
    if saw and saw.mapID then return end -- observed spot exists elsewhere; never add the seed spot too
    if seed then return Npc.WorldToMap(seed.m, seed.x, seed.y, mapID) end
end

function Npc.ContinentMap(npcID)
    local saw = observed()[npcID]
    if saw and saw.mapID then return saw.mapID end
    local seed = seedNpcs()[npcID]
    return seed and ({ [0] = 1415, [1] = 1414 })[seed.m] or nil
end

function Npc.Nodes(mapID)
    if cache[mapID] then return cache[mapID] end
    local ids, seen, nodes = {}, {}, {}
    for id in pairs(seedNpcs()) do ids[#ids + 1] = id; seen[id] = true end
    for id in pairs(observed()) do if not seen[id] then ids[#ids + 1] = id end end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local x, y = place(id, mapID)
        if x then
            local record = Npc.Record(id)
            if record.profession and installed(record.profession) then
                nodes[#nodes + 1] = { kind = 'Trainer', npcID = id, mapID = mapID, x = x, y = y,
                    profession = record.profession }
            end
            if record.vendor or record.goods then
                local kinds = {}
                for _, row in ipairs(record.vendor or {}) do if installed(row.kind) then kinds[row.kind] = true end end
                -- A merchant of recipes of professions that are not installed is left out; goods are of installed
                -- professions by their nature (the catalogue holds them).
                if next(kinds) or record.goods then
                    nodes[#nodes + 1] = { kind = 'RecipeVendor', npcID = id, mapID = mapID, x = x, y = y,
                        professions = kinds }
                end
            end
            if record.repairs then
                nodes[#nodes + 1] = { kind = 'Repair', npcID = id, mapID = mapID, x = x, y = y }
            end
        end
    end
    cache[mapID] = nodes
    return nodes
end

function Npc.Visible(node)
    if node.npcID and Npc.IsHighlighted(node.npcID) then return true end
    local settings = ns.settings or {}
    -- the profession filter of the pins is per character (ProfessionSwitches, aspect pins)
    local function shown(kind)
        if ns.ProfessionSwitches then return ns.ProfessionSwitches.On('pins', kind) end
        return (settings.mapNpcProfessions or {})[kind] ~= false
    end
    if node.kind == 'Trainer' then
        return settings.mapTrainers ~= false and shown(node.profession)
    end
    if node.kind == 'Repair' then return settings.mapRepairVendors ~= false and Npc.SideOK(node.npcID) end
    if settings.mapRecipeVendors == false then return false end
    for kind in pairs(node.professions or {}) do
        if shown(kind) then return true end
    end
    return false
end

function Npc.List(mapID)
    local result = {}
    for _, node in ipairs(Npc.Nodes(mapID)) do
        if Npc.Visible(node) then result[#result + 1] = node end
    end
    if ns.WeaponMasters then
        for _, node in ipairs(ns.WeaponMasters.List(mapID)) do result[#result + 1] = node end
    end
    if ns.JournalPins then
        for _, node in ipairs(ns.JournalPins.List(mapID)) do result[#result + 1] = node end
    end
    -- Dungeon and raid entrances come with the Instances module (TitanGatheredForever_Instances, since 0.6.122).
    if ns.InstancePins then
        for _, node in ipairs(ns.InstancePins.List(mapID)) do result[#result + 1] = node end
    end
    return result
end

-- Calibration aid for /tgf npc: nearest visible pin to the player on the current map.
function Npc.Nearest()
    if not C_Map or not C_Map.GetBestMapForUnit or not C_Map.GetPlayerMapPosition then return end
    local mapID = C_Map.GetBestMapForUnit('player')
    local position = mapID and C_Map.GetPlayerMapPosition(mapID, 'player')
    if not position then return end
    local px, py = position:GetXY()
    local best, bestDistance
    for _, node in ipairs(Npc.List(mapID)) do
        local distance = math.sqrt((node.x - px) ^ 2 + (node.y - py) ^ 2)
        if not bestDistance or distance < bestDistance then best, bestDistance = node, distance end
    end
    return best, bestDistance, mapID
end

-- The player's rank per profession kind, or nil when the professions cannot be read. A profession the
-- player does not have is simply absent, so every recipe of it needs more skill than the player has.
function Npc.Skills()
    if not ns.Professions or not ns.Professions.Rows then return nil end
    local ok, rows = pcall(ns.Professions.Rows)
    if not ok or type(rows) ~= 'table' then return nil end
    local skills = {}
    for _, row in ipairs(rows) do
        if row.kind and type(row.rank) == 'number' then skills[row.kind] = row.rank end
    end
    return skills
end

-- The professions the character has learned, as a set, or nil while the client does not report them yet (then a
-- "My professions" filter shows every profession). An empty set: the character has no profession.
function Npc.Mine()
    local P = ns.Professions
    if P and P.Readable and not P.Readable() then return nil end
    local skills = Npc.Skills()
    if not skills then return nil end
    local set = {}
    for kind in pairs(skills) do set[kind] = true end
    return set
end

-- Whether a profession passes a profession filter: nil or false (All professions), 'mine' or one profession.
function Npc.Wanted(filter, kind, mine)
    if not filter then return true end
    if filter == 'mine' then
        if mine == nil then mine = Npc.Mine() end
        return mine == nil or mine == false or mine[kind] == true
    end
    return kind == filter
end

-- The note of a list that "My professions" left empty because the character has no profession, else nil.
function Npc.MineHint(shown, mineChosen)
    if shown > 0 or not mineChosen then return nil end
    local mine = Npc.Mine()
    if mine == nil or next(mine) ~= nil then return nil end
    return 'This character has no profession learned. Choose All professions.'
end

-- true: the player has the skill, false: not enough skill, nil: unknown requirement or unreadable skills.
function Npc.CanLearn(skills, kind, required)
    if not skills or type(required) ~= 'number' then return nil end
    return (skills[kind] or 0) >= required
end

-- Profession rank spells ("Journeyman Fishing") are not recipes: no recipe list contains them. They are known
-- when the profession's skill cap has reached the tier.
local rankCaps = { Apprentice = 75, Journeyman = 150, Expert = 225, Artisan = 300, Master = 375 }
local function isRankSpell(name)
    local prefix = type(name) == 'string' and name:match('^(%a+) ')
    return prefix ~= nil and rankCaps[prefix] ~= nil
end
-- true/false from the skill cap, nil when the professions cannot be read.
-- Character level needed for a rank spell when the trainer window never reported it (classic values).
local rankLevels = { Journeyman = 10, Expert = 20, Artisan = 35, Master = 50 }
function Npc.RankLevel(row)
    return row.level or rankLevels[row.name:match('^(%a+) ') or '']
end
function Npc.RankSpellKnown(kind, name)
    local cap = isRankSpell(name) and rankCaps[name:match('^(%a+) ')]
    if not cap or not ns.Professions or not ns.Professions.Rows then return nil end
    local ok, rows = pcall(ns.Professions.Rows)
    if not ok or type(rows) ~= 'table' then return nil end
    for _, row in ipairs(rows) do
        if row.kind == kind then return type(row.maxRank) == 'number' and row.maxRank >= cap end
    end
    return false
end

-- The side of the character: 'Alliance', 'Horde' or nil when it cannot be read.
local function playerSide()
    local side = UnitFactionGroup and UnitFactionGroup('player')
    if side == 'Alliance' or side == 'Horde' then return side end
end
local SIDE_BITS = { Alliance = 1, Horde = 2 }
-- Whether the character's side can deal with an NPC: the side seen at a visit wins, then the Classic seed side
-- (s: 1 Alliance, 2 Horde, 3 both, 0 neither). An unknown side, of the NPC or of the character, hides nothing.
function Npc.SideOK(npcID, side)
    side = side or playerSide()
    if not side then return true end
    local saw = observed()[npcID]
    if saw and (saw.side == 'Alliance' or saw.side == 'Horde' or saw.side == 'Neutral') then
        return saw.side == side or saw.side == 'Neutral'
    end
    local seed = seedNpcs()[npcID]
    if seed and type(seed.s) == 'number' then return math.floor(seed.s / SIDE_BITS[side]) % 2 == 1 end
    return true
end

-- The rank tiers a trainer teaches. A visit records only what the character has not learned yet (the game hides
-- the rest), so the ranks of the Classic seed count as well.
local function rankTiers(record)
    local tiers = {}
    local function add(name) if isRankSpell(name) then tiers[name:match('^(%a+) ')] = true end end
    for _, row in ipairs(record and record.trainer or {}) do add(row.name) end
    local seed = record and seedNpcs()[record.npcID]
    for _, row in ipairs(seed and seed.t or {}) do add(row[2]) end
    return tiers
end

-- The highest rank a trainer record teaches: { tier = 'Expert', cap = 225 }, or nil for a trainer of recipes only.
function Npc.TopRank(record)
    if not record or not record.profession then return nil end
    local best
    for tier in pairs(rankTiers(record)) do
        if not best or rankCaps[tier] > best.cap then best = { tier = tier, cap = rankCaps[tier] } end
    end
    return best
end

local function teaches(record, tier)
    return record ~= nil and record.profession ~= nil and rankTiers(record)[tier] == true
end

-- The next rank of a profession of the character: { tier, cap, rank, maxRank, level }, nil when the profession is
-- not the character's, the professions cannot be read or the last rank is learned.
-- Master (375) is no rank of Classic or WoW Forever: Artisan is the last step.
local TIERS = { 'Apprentice', 'Journeyman', 'Expert', 'Artisan' }
function Npc.NextRank(kind)
    if not ns.Professions or not ns.Professions.Rows then return nil end
    local ok, rows = pcall(ns.Professions.Rows)
    if not ok or type(rows) ~= 'table' then return nil end
    for _, row in ipairs(rows) do
        if row.kind == kind and type(row.maxRank) == 'number' then
            for _, tier in ipairs(TIERS) do
                if rankCaps[tier] > row.maxRank then
                    return { tier = tier, cap = rankCaps[tier], rank = row.rank, maxRank = row.maxRank,
                        level = rankLevels[tier] }
                end
            end
            return nil
        end
    end
end

-- The ranks that come from a book sold by a vendor, not from a trainer (Classic secondary professions).
Npc.RANK_BOOKS = { Cooking = { Expert = 16072 }, FirstAid = { Expert = 16084 }, Fishing = { Expert = 16083 } }
Npc.RANK_BOOK_NAMES = { [16072] = 'Expert Cookbook', [16084] = 'Expert First Aid - Under Wraps',
    [16083] = 'Expert Fishing - The Bass and You' }

-- The continent map of the character, or nil.
local function playerContinent()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetMapInfo) then return nil end
    local ok, mapID = pcall(C_Map.GetBestMapForUnit, 'player')
    for _ = 1, 8 do
        if not ok or type(mapID) ~= 'number' then return nil end
        local info = C_Map.GetMapInfo(mapID)
        if type(info) ~= 'table' then return nil end
        if info.mapType == 2 then return mapID end
        mapID = info.parentMapID
    end
end

-- Where a rank of a profession is learned: { { npcID, name, role ('Trainer', 'Vendor' of its book or 'Quest' giver),
-- itemID, questID, title, visited, zone, x, y } }, visited ones first, then those on the character's continent, then
-- by name. Only NPCs of the character's side.
function Npc.RankSources(kind, tier)
    local book = Npc.RANK_BOOKS[kind] and Npc.RANK_BOOKS[kind][tier]
    local quests = {}
    for _, quest in ipairs(ns.NpcSeed and ns.NpcSeed.rankQuests or {}) do
        if quest[3] == kind and quest[4] == tier then
            for _, giver in ipairs(quest[7] or {}) do quests[giver] = quest end
        end
    end
    local ids, seen = {}, {}
    for id in pairs(seedNpcs()) do ids[#ids + 1] = id; seen[id] = true end
    for id in pairs(observed()) do if not seen[id] then ids[#ids + 1] = id end end
    local sources = {}
    for _, id in ipairs(ids) do
        local record = Npc.Record(id)
        local role, itemID, quest, skill, level
        if record and record.profession == kind and teaches(record, tier) then role = 'Trainer' end
        if record and not role and book then
            for _, row in ipairs(record.vendor or {}) do
                if row.itemID == book then role, itemID, skill, level = 'Vendor', book, row.skill, rankLevels[tier] end
            end
        end
        if record and not role and quests[id] then
            role, quest = 'Quest', quests[id]
            skill, level = quest[5] ~= 0 and quest[5] or nil, quest[6] ~= 0 and quest[6] or nil
        end
        if role and Npc.SideOK(id) then
            local where = Npc.Location(id)
            sources[#sources + 1] = { npcID = id, name = record.name, role = role, itemID = itemID,
                questID = quest and quest[1], title = quest and quest[2], skill = skill, level = level,
                visited = record.confirmed, continent = Npc.ContinentMap(id), mapID = where and where.mapID,
                zone = where and where.zone, x = where and where.x, y = where and where.y }
        end
    end
    local home = playerContinent()
    table.sort(sources, function(a, b)
        if a.visited ~= b.visited then return a.visited end
        local aHome, bHome = home ~= nil and a.continent == home, home ~= nil and b.continent == home
        if aHome ~= bHome then return aHome end
        if a.name ~= b.name then return a.name < b.name end
        return a.npcID < b.npcID
    end)
    return sources
end

-- Where the next rank of a profession is learned: the next rank (Npc.NextRank) with its sources, or nil when there is
-- no next rank.
function Npc.NextRankSources(kind)
    local nextRank = Npc.NextRank(kind)
    if not nextRank then return nil end
    nextRank.sources = Npc.RankSources(kind, nextRank.tier)
    return nextRank
end

-- The ranks of a profession that no trainer of the character's side teaches but a book or a quest does:
-- { { tier, cap, sources } } in rank order.
function Npc.RankPaths(kind)
    local paths, quested = {}, {}
    for _, quest in ipairs(ns.NpcSeed and ns.NpcSeed.rankQuests or {}) do
        if quest[3] == kind then quested[quest[4]] = true end
    end
    for _, tier in ipairs(TIERS) do
        -- only a rank with a book or a quest can have such a path: the others need no walk over every NPC
        local alternative = quested[tier] or (Npc.RANK_BOOKS[kind] and Npc.RANK_BOOKS[kind][tier])
        local sources, trainer = alternative and Npc.RankSources(kind, tier) or {}, false
        for _, source in ipairs(sources) do if source.role == 'Trainer' then trainer = true end end
        if #sources > 0 and not trainer then paths[#paths + 1] = { tier = tier, cap = rankCaps[tier], sources = sources } end
    end
    return paths
end

-- Tooltip colours: gold is the NPC name, white the list entries, gray (and green when confirmed) the
-- additional information. The header is separated from the list by a rule.
-- The tooltip of a repair vendor pin: the name, what it does and whether a visit confirmed it.
function Npc.FillRepairTooltip(tooltip, record)
    local Style = ns.Style
    tooltip:AddLine(Style.Text(Style.gold, record.name))
    tooltip:AddLine(Style.Text(Style.gray, 'Repairs equipment'))
    if record.confirmed and record.repairs then
        local when = record.lastSeen and date and (' ' .. Style.Date(date('%Y-%m-%d', record.lastSeen))) or ''
        tooltip:AddLine(Style.Text(Style.gold, 'Confirmed in game') .. when)
    else
        tooltip:AddLine(Style.Text(Style.gray, 'Not yet confirmed in game'))
    end
end

function Npc.FillTooltip(tooltip, node)
    if node.kind == 'WeaponMaster' and ns.WeaponMasters then return ns.WeaponMasters.FillTooltip(tooltip, node) end
    if (node.kind == 'Dungeon' or node.kind == 'Raid') and ns.InstancePins then return ns.InstancePins.FillTooltip(tooltip, node) end
    if ns.JournalPins and (ns.JournalPins.IsQuestKind(node.kind) or node.kind == 'RareCreature' or node.kind == 'Chest') then return ns.JournalPins.FillTooltip(tooltip, node) end
    local record = Npc.Record(node.npcID)
    if not record then return end
    local Style = ns.Style
    local function small(target) if Style.Small then Style.Small(target) end end
    if node.kind == 'Repair' then return Npc.FillRepairTooltip(tooltip, record) end
    local skills = Npc.Skills()
    tooltip:AddLine(Style.Text(Style.gold, record.name))
    local rows, role
    if node.kind == 'Trainer' then
        role, rows = Npc.Label(record.profession) .. ' trainer', record.trainer or {}
    else
        role, rows = 'Recipe vendor', record.vendor or {}
    end
    tooltip:AddLine(Style.Text(Style.gray, role))
    small(tooltip)
    if record.confirmed then
        local when = record.lastSeen and date and (' ' .. Style.Date(date('%Y-%m-%d', record.lastSeen))) or ''
        tooltip:AddLine(Style.Text(Style.gold, 'Confirmed in game') .. when)
    else
        tooltip:AddLine(Style.Text(Style.gray, 'Not yet confirmed in game'))
    end
    small(tooltip)
    if Style.Separator then Style.Separator(tooltip) else tooltip:AddLine(' ') end
    local ordered = {}
    for _, row in ipairs(rows) do ordered[#ordered + 1] = row end
    table.sort(ordered, function(a, b)
        local left, right = a.skill or math.huge, b.skill or math.huge
        if left ~= right then return left < right end
        local ida, idb = a.itemID or a.spellID or 0, b.itemID or b.spellID or 0
        if ida ~= idb then return ida < idb end
        return tostring(a.name or '') < tostring(b.name or '')
    end)
    local shown = math.min(#ordered, SHOWN)
    local unread, unreadKinds = {}, {}
    for index = 1, shown do
        local row = ordered[index]
        local name = row.itemID and ns.ItemName(row.itemID) or row.name or 'Recipe n/a'
        local kind = row.kind or record.profession
        local known
        local rank = isRankSpell(name)
        if rank then known = Npc.RankSpellKnown(kind, name)
        else known = ns.KnownRecipes and ns.KnownRecipes.IsKnown(ns.characterID, kind, name) end
        -- nil: the profession was never read for this character, so nothing can be said about the recipe.
        if not rank and ns.KnownRecipes and known == nil and kind and not unread[kind] then
            unread[kind] = true; unreadKinds[#unreadKinds + 1] = Npc.Label(kind)
        end
        local can = Npc.CanLearn(skills, row.kind or record.profession, row.skill)
        local skillColor = can == false and Style.red or Style.gray
        -- A recipe the player already knows is dimmed and tagged, so the rest are the ones still worth learning.
        local left = Style.Text(known == true and Style.gray or Style.white, name) .. ' '
            .. Style.Text(skillColor, '(' .. (row.skill or 'n/a') .. ')')
        if known == true then left = left .. ' ' .. Style.Text(Style.green, 'learned') end
        local amount = row.itemID and row.price or row.cost
        local right
        if amount then right = Npc.CoinIcons(amount)
        else right = Style.Text(Style.gray, row.itemID and 'price n/a' or 'cost n/a') end
        if row.extendedCost then right = right .. ' ' .. Style.Text(Style.gray, '+ extra cost') end
        tooltip:AddDoubleLine(left, right)
        small(tooltip)
    end
    if #ordered > shown then
        tooltip:AddLine(Style.Text(Style.gray, string.format('and %d more', #ordered - shown)))
        small(tooltip)
    end
    local goods = node.kind ~= 'Trainer' and record.goods or {}
    if #ordered == 0 and #goods == 0 then
        tooltip:AddLine(Style.Text(Style.gray, 'No recipes recorded yet.'))
        small(tooltip)
    end
    if #goods > 0 then
        tooltip:AddLine(Style.Text(Style.gray, 'Also sells for the professions (price each):'))
        small(tooltip)
        for index = 1, math.min(#goods, SHOWN) do
            local good = goods[index]
            local right = Style.Text(Style.gray, 'special cost')
            if good.price and not good.extendedCost then
                right = Npc.CoinIcons(math.max(1, math.floor(good.price / (good.stack or 1) + 0.5)))
            end
            tooltip:AddDoubleLine(ns.ItemName(good.itemID), right)
            small(tooltip)
        end
    end
    if #unreadKinds > 0 then
        table.sort(unreadKinds)
        tooltip:AddLine(Style.Text(Style.gray, 'Learned status n/a: open the profession window once ('
            .. table.concat(unreadKinds, ', ') .. ').'))
        small(tooltip)
    end
end

-- Merchants seen selling an item that belongs to the professions, the cheapest unit price first. Only what the
-- player observed is listed; the seed has no reagent goods.
function Npc.VendorsFor(itemID)
    local result = {}
    for id, saw in pairs(observed()) do
        for _, good in ipairs(saw.goods or {}) do
            if good.itemID == itemID then
                local where = Npc.Location(id)
                local stack = good.stack or 1
                result[#result + 1] = { npcID = id, name = saw.name or ('NPC ' .. id), price = good.price, stack = stack,
                    unit = good.price and good.price / stack or nil, stock = good.stock, extendedCost = good.extendedCost,
                    zone = where and where.zone, mapID = where and where.mapID, lastSeen = saw.lastSeen }
            end
        end
    end
    table.sort(result, function(a, b)
        local left, right = a.unit or math.huge, b.unit or math.huge
        if left ~= right then return left < right end
        if a.name ~= b.name then return a.name < b.name end
        return a.npcID < b.npcID
    end)
    return result
end

-- Opens the world map at an NPC and marks it with the red ring (the same mark as in the recipes window).
function Npc.ShowOnMap(npcID)
    Npc.SetHighlight({ npcID })
    local place = Npc.Location(npcID)
    local mapID = place and place.mapID or Npc.ContinentMap(npcID)
    if mapID then
        ns.Nav.ShowMap(mapID)
    end
    if ns.Map and ns.Map.Update then ns.Map.Update() end
    if ns.Minimap and ns.Minimap.Update then ns.Minimap.Update() end
end

-- A unit price in words: "2s 5c each", or "special cost" for goods paid with something other than money.
function Npc.UnitPriceText(vendor)
    if vendor.extendedCost or not vendor.unit then return 'special cost' end
    local copper = math.max(1, math.floor(vendor.unit + 0.5))
    return Npc.CoinIcons(copper) .. ' each'
end

-- A world position of the Classic data (continent 0 or 1) on the best map the client knows for that point:
-- mapID and x, y from 0 to 1, or nil.
function Npc.WorldPlace(continent, a, b)
    if not supported[continent] or not C_Map or not C_Map.GetMapPosFromWorldPos or not CreateVector2D then return end
    local first, second = axes(a, b)
    local ok, resolved, position = pcall(C_Map.GetMapPosFromWorldPos, continent, CreateVector2D(first, second))
    if ok and finite(resolved) and type(position) == 'table' and position.GetXY then
        local px, py = position:GetXY()
        if finite(px) and finite(py) then return Npc.ZoneAt(continent, first, second, resolved, px, py) end
    end
end

-- A point on a continent map moved to the zone map under it (Stranglethorn Vale instead of Eastern Kingdoms), with
-- the zone's coordinates. Only a zone counts (UI map type 3), never a dungeon or micro map; without a zone, or when
-- the client cannot say, the continent point is kept.
function Npc.ZoneAt(continent, first, second, mapID, x, y)
    if not C_Map.GetMapInfoAtPosition then return mapID, x, y end
    local ok, child = pcall(C_Map.GetMapInfoAtPosition, mapID, x, y)
    local zoneID = ok and type(child) == 'table' and child.mapID
    if not finite(zoneID) or zoneID == mapID or child.mapType ~= 3 then return mapID, x, y end
    local okPos, resolved, position = pcall(C_Map.GetMapPosFromWorldPos, continent, CreateVector2D(first, second), zoneID)
    if okPos and resolved == zoneID and type(position) == 'table' and position.GetXY then
        local zx, zy = position:GetXY()
        if finite(zx) and finite(zy) and zx >= 0 and zx <= 1 and zy >= 0 and zy <= 1 then return zoneID, zx, zy end
    end
    if C_Map.GetMapRectOnMap then
        local okRect, left, right, top, bottom = pcall(C_Map.GetMapRectOnMap, zoneID, mapID)
        if okRect and finite(left) and finite(right) and finite(top) and finite(bottom) and right > left and bottom > top then
            return zoneID, (x - left) / (right - left), (y - top) / (bottom - top)
        end
    end
    return mapID, x, y
end

-- Where to find an NPC: zone name and coordinates in percent. Observed position first; a seed NPC is
-- converted from world coordinates to the best map the client knows for that point.
function Npc.Location(npcID)
    local saw, seed = observed()[npcID], seedNpcs()[npcID]
    local mapID, x, y
    if saw and saw.mapID then
        mapID, x, y = saw.mapID, saw.x, saw.y
    elseif seed then
        mapID, x, y = Npc.WorldPlace(seed.m, seed.x, seed.y)
    end
    if not mapID or not finite(x) or not finite(y) then return nil end
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    local zone = type(info) == 'table' and type(info.name) == 'string' and info.name or ('Map ' .. mapID)
    return { mapID = mapID, zone = zone, x = x * 100, y = y * 100, confirmed = saw ~= nil }
end

-- Profession trainers for the trainers list. status is 'unvisited' (default), 'visited' or 'all'; a trainer is
-- visited once its window was opened and recorded. kind limits the list to one profession, or with 'mine' to the
-- professions the character has now. Only trainers of the character's side; each row has top (the highest rank
-- taught) and next (it teaches the character's next rank of that profession). Rows carry the
-- place the map would use (zone and coordinates in percent), or nil when the position is unknown.
function Npc.Trainers(status, kind)
    local side = playerSide()
    -- My professions: the learned ones; while the client reports none yet, every profession (Npc.Mine)
    local mine = kind == 'mine' and (Npc.Mine() or false) or nil
    local function wanted(profession) return Npc.Wanted(kind, profession, mine) end
    local nextRanks = setmetatable({}, { __index = function(t, profession)
        local value = Npc.NextRank(profession) or false
        rawset(t, profession, value); return value
    end })
    local ids, seen = {}, {}
    for id in pairs(seedNpcs()) do ids[#ids + 1] = id; seen[id] = true end
    for id in pairs(observed()) do if not seen[id] then ids[#ids + 1] = id end end
    local rows = {}
    for _, id in ipairs(ids) do
        local record = Npc.Record(id)
        local saw = observed()[id]
        if record and record.profession and installed(record.profession) and wanted(record.profession)
            and Npc.SideOK(id, side) then
            local visited = saw ~= nil and saw.trainer ~= nil
            if status == 'all' or (status == 'visited') == visited then
                local where = Npc.Location(id)
                local top, nextRank = Npc.TopRank(record), nextRanks[record.profession]
                rows[#rows + 1] = { npcID = id, name = record.name, kind = record.profession, visited = visited,
                    top = top, next = nextRank and teaches(record, nextRank.tier) or false,
                    lastSeen = visited and saw.lastSeen or nil, mapID = where and where.mapID, zone = where and where.zone,
                    x = where and where.x, y = where and where.y }
            end
        end
    end
    -- The vendors of a rank book and the givers of a rank quest, for the ranks no trainer teaches (via 'book' or
    -- 'quest'): visited once the NPC's window was recorded at all.
    for _, profession in ipairs(Npc.InstalledKinds(Npc.Kinds)) do
        if wanted(profession) then
            local nextRank = nextRanks[profession]
            for _, path in ipairs(Npc.RankPaths(profession)) do
                for _, source in ipairs(path.sources) do
                    local saw = observed()[source.npcID]
                    local visited = saw ~= nil
                    if status == 'all' or (status == 'visited') == visited then
                        rows[#rows + 1] = { npcID = source.npcID, name = source.name, kind = profession, visited = visited,
                            top = { tier = path.tier, cap = path.cap }, next = nextRank and nextRank.tier == path.tier or false,
                            via = source.role == 'Quest' and 'quest' or 'book', itemID = source.itemID, title = source.title,
                            skill = source.skill, level = source.level, lastSeen = visited and saw.lastSeen or nil,
                            mapID = source.mapID, zone = source.zone, x = source.x, y = source.y }
                    end
                end
            end
        end
    end
    table.sort(rows, function(a, b)
        if a.kind ~= b.kind then return Npc.Label(a.kind) < Npc.Label(b.kind) end
        if (a.zone or '') ~= (b.zone or '') then return (a.zone or '') < (b.zone or '') end
        if a.name ~= b.name then return a.name < b.name end
        return a.npcID < b.npcID
    end)
    return rows
end

-- Tooltip for a row of the unlearned recipes window: every source with a green name, price and location.
function Npc.FillSourcesTooltip(tooltip, row)
    local Style = ns.Style
    local function small() if Style.Small then Style.Small(tooltip) end end
    tooltip:AddLine(Style.Text(Style.white, row.name))
    if row.rankNote then tooltip:AddLine(Style.Text(Style.gray, row.rankNote)); small() end
    local shown = math.min(#row.sources, 6)
    for index = 1, shown do
        local source = row.sources[index]
        local right = source.price and Npc.CoinIcons(source.price) or Style.Text(Style.gray, 'price n/a')
        tooltip:AddDoubleLine(Style.Text(Style.green, source.name) .. ' ' .. Style.Text(Style.gray, '(' .. source.role .. ')'), right)
        small()
        local place = Npc.Location(source.npcID)
        if place then
            local text = string.format('%s %.1f, %.1f', place.zone, place.x, place.y)
            if not place.confirmed then text = text .. ', not yet confirmed in game' end
            tooltip:AddLine(Style.Text(Style.gray, text))
        else
            tooltip:AddLine(Style.Text(Style.gray, 'Location n/a'))
        end
        small()
    end
    if #row.sources > shown then
        tooltip:AddLine(Style.Text(Style.gray, string.format('and %d more sources', #row.sources - shown)))
        small()
    end
    tooltip:AddLine(Style.Text(Style.gray, 'Click the row to open the map and mark the NPCs; click again to clear the mark.'))
    small()
end

-- Item recipe name for matching, or nil while the client is still loading the item.
function Npc.ItemRecipeName(itemID)
    local name = C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(itemID)
    if type(name) == 'string' and ns.IsPublic(name) then return name end
    ns.ItemName(itemID) -- requests the item data; the window refreshes on ITEM_DATA_LOAD_RESULT
end

Npc.RecipeKinds = { 'Alchemy', 'Blacksmithing', 'Cooking', 'Enchanting', 'Engineering', 'FirstAid', 'Fishing',
    'Herbs', 'Leatherworking', 'Mining', 'Skinning', 'Tailoring' }
local recipeKinds = {}
for _, kind in ipairs(Npc.RecipeKinds) do recipeKinds[kind] = true end

-- Rows: unlearned recipes with a known source. Second result: professions never read for this
-- character (their recipes are not listed). Third: vendor recipes whose item names are still loading.
function Npc.Unlearned(character, vendorOnly, kindFilter)
    local K = ns.KnownRecipes
    local byKey, rows, unreadSet, pending = {}, {}, {}, 0
    local ids, seen = {}, {}
    for id in pairs(seedNpcs()) do ids[#ids + 1] = id; seen[id] = true end
    for id in pairs(observed()) do if not seen[id] then ids[#ids + 1] = id end end
    table.sort(ids)
    local skills = Npc.Skills()
    local mine = kindFilter == 'mine' and (Npc.Mine() or false) or nil
    local playerLevel = UnitLevel and UnitLevel('player')
    if type(playerLevel) ~= 'number' then playerLevel = nil end
    local function add(npcID, npcName, kind, display, skill, price, role, rank, itemID, spellID)
        if not recipeKinds[kind] or not Npc.Wanted(kindFilter, kind, mine) or not installed(kind) then return end
        if not rank then
            local known = K and K.IsKnown(character, kind, display)
            if known == nil then unreadSet[kind] = true; return end
            if known == true then return end
        end
        local key = kind .. '|' .. K.Normalize(display)
        local row = byKey[key]
        if not row then
            row = { name = K.Strip(display), kind = kind, trainer = false, sources = {} }
            byKey[key] = row; rows[#rows + 1] = row
        end
        if role == 'Trainer' then row.trainer = true end
        -- What the icon of the row shows: the recipe item of a vendor, else the spell a trainer teaches.
        row.itemID = row.itemID or itemID
        row.spellID = row.spellID or spellID
        if skill and (not row.skill or skill < row.skill) then row.skill = skill end
        if price and (not row.price or price < row.price) then row.price = price end
        row.sources[#row.sources + 1] = { npcID = npcID, name = npcName, role = role, price = price }
    end
    -- Profession ranks ("Journeyman Fishing") are listed only as the next step: the lowest tier the player
    -- has not reached yet, once the skill requirement is met, and only for professions the player has.
    local ranks = {}
    for _, id in ipairs(ids) do
        local record = Npc.Record(id)
        for _, row in ipairs(record.trainer or {}) do
            if not isRankSpell(row.name) then
                add(id, record.name, record.profession, row.name, row.skill, row.cost, 'Trainer', nil, nil, row.spellID)
            elseif skills and skills[record.profession] and type(row.skill) == 'number' and row.skill <= skills[record.profession]
                and Npc.RankSpellKnown(record.profession, row.name) == false
                and not (playerLevel and (Npc.RankLevel(row) or 0) > playerLevel) then
                local cap = rankCaps[row.name:match('^(%a+) ')]
                local best = ranks[record.profession]
                if not best or cap < best.cap then best = { cap = cap, entries = {} }; ranks[record.profession] = best end
                if cap == best.cap then best.entries[#best.entries + 1] = { id, record.name, row.name, row.skill, row.cost } end
            end
        end
        for _, row in ipairs(record.vendor or {}) do
            -- Only the professions in view are looked up: every lookup of an unknown item is a request to the server.
            local wanted = recipeKinds[row.kind] and Npc.Wanted(kindFilter, row.kind, mine)
            local name = wanted and Npc.ItemRecipeName(row.itemID)
            if not wanted then -- not listed, nothing to load
            elseif name then add(id, record.name, row.kind, name, row.skill, row.price, 'Vendor', nil, row.itemID)
            else pending = pending + 1 end
        end
    end
    local caps = {}
    if ns.Professions and ns.Professions.Rows then
        local ok, list = pcall(ns.Professions.Rows)
        for _, entry in ipairs(ok and type(list) == 'table' and list or {}) do caps[entry.kind] = entry end
    end
    for kind, best in pairs(ranks) do
        for _, e in ipairs(best.entries) do add(e[1], e[2], kind, e[3], e[4], e[5], 'Trainer', true) end
        local row = byKey[kind .. '|' .. K.Normalize(best.entries[1][3])]
        local have = caps[kind]
        if row and have then row.rankNote = string.format('Your %s skill is %d / %d.', Npc.Label(kind), have.rank, have.maxRank) end
    end
    if vendorOnly then
        local filtered = {}
        for _, row in ipairs(rows) do if not row.trainer then filtered[#filtered + 1] = row end end
        rows = filtered
    end
    for _, row in ipairs(rows) do row.canLearn = Npc.CanLearn(skills, row.kind, row.skill) end
    table.sort(rows, function(a, b)
        if a.kind ~= b.kind then return a.kind < b.kind end
        local left, right = a.skill or math.huge, b.skill or math.huge
        if left ~= right then return left < right end
        return a.name < b.name
    end)
    for _, row in ipairs(rows) do
        table.sort(row.sources, function(a, b)
            if a.role ~= b.role then return a.role == 'Trainer' end
            return (a.price or math.huge) < (b.price or math.huge)
        end)
    end
    local unread = {}
    for kind in pairs(unreadSet) do unread[#unread + 1] = kind end
    table.sort(unread)
    return rows, unread, pending
end
