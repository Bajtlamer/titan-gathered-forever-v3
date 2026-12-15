local _, ns = ...
-- The view model of the overview window: which rows to show, how a row looks and what its detail says. No frames here.
local View = { show = 'changes', category = false, search = '', offset = 0 }
ns.View = View

View.ROWS = 16
View.SHOWS = {
    { value = 'changes', label = 'New and different' },
    { value = 'toreview', label = 'To review (new or different, not marked)' },
    { value = 'new', label = 'New' },
    { value = 'different', label = 'Different' },
    { value = 'notseen', label = 'Not yet seen' },
    { value = 'unbaselined', label = 'No baseline' },
    { value = 'unchanged', label = 'Unchanged' },
    { value = 'all', label = 'Everything observed' },
}

local STATE_LABEL = { new = 'New', different = 'Different', unchanged = 'Unchanged', unbaselined = 'No baseline', notseen = 'Not yet seen',
    observed = 'Observed' }
local STATE_COLOR = { new = 'cyan', different = 'orange', unchanged = 'gray', unbaselined = 'gray', notseen = 'violet',
    observed = 'gray' }

local notSeenCache

local function reviewKey(row) return row.category .. ':' .. tostring(row.key) end

-- Review marks are local notes in the saved data; they never change the comparison or the catalogue.
function View.IsReviewed(row) return ns.db.reviewed[reviewKey(row)] ~= nil end

-- Marks or unmarks the row. Returns true when it is marked afterwards.
function View.ToggleReviewed(row)
    local key = reviewKey(row)
    if ns.db.reviewed[key] then ns.db.reviewed[key] = nil; return false end
    ns.db.reviewed[key] = ns.env.now()
    return true
end

-- Baseline entries that no observation touched, as rows (catalogue items first, then seed NPCs).
local function notSeenRows()
    if notSeenCache and notSeenCache.results == ns.results then return notSeenCache.rows end
    local rows = {}
    local baseline = ns.Baseline.FromCore()
    if baseline then
        for _, category in ipairs({ 'loot', 'npcs' }) do
            for _, key in ipairs(ns.Compare.NotSeen(ns.db, baseline, category)) do
                local name
                if category == 'loot' then name = ns.Text.Item(key) else name = baseline.npc(key).n end
                rows[#rows + 1] = { category = category, key = key, name = name, state = 'notseen',
                    why = 'In the baseline, never observed on this client.', details = {}, differences = 0 }
            end
        end
    end
    notSeenCache = { results = ns.results, rows = rows }
    return rows
end

local function wanted(row)
    local show = View.show
    if View.category and row.category ~= View.category then return false end
    if show == 'all' then return true end
    if show == 'changes' then return row.state == 'new' or row.state == 'different' end
    if show == 'toreview' then return (row.state == 'new' or row.state == 'different') and not View.IsReviewed(row) end
    return row.state == show
end

local function matches(row, needle)
    if needle == '' then return true end
    local haystack = (ns.Compare.LABELS[row.category] or '') .. ' ' .. tostring(row.key) .. ' ' .. (row.name or '')
    return haystack:lower():find(needle, 1, true) ~= nil
end

-- What was observed, as rows, before any comparison has run in this session (the comparison is started by /tgfd compare):
-- they have no state of a comparison, only the record itself.
local observedCache
local function observedRows()
    -- Built again only when the number of records changed or a moment has passed: scrolling asks for the rows all the time.
    local count = 0
    for _, category in ipairs(ns.Database.CATEGORIES) do
        for _ in pairs(ns.db.data[category] or {}) do count = count + 1 end
    end
    local now = ns.env.now()
    if observedCache and observedCache.db == ns.db and observedCache.count == count and now - observedCache.at < 2 then
        return observedCache.rows
    end
    local rows = {}
    for _, category in ipairs(ns.Database.CATEGORIES) do
        local records = ns.db.data[category] or {}
        for _, key in ipairs(ns.Util.SortedKeys(records)) do
            local record = records[key]
            local name = record.name or record.title or (type(key) == 'string' and key) or nil
            if category == 'areas' then name = ns.Compare.AreaName(record, key) end
            if category == 'vendors' and ns.db.data.npcs[key] then name = ns.db.data.npcs[key].name or name end
            rows[#rows + 1] = { category = category, key = key, name = name, mapID = record.mapID, state = 'observed', details = {}, differences = 0,
                why = 'Observed, not compared yet. Type /tgfd compare to see what is new or different.',
                seen = record.seen, first = record.first, last = record.last }
        end
    end
    observedCache = { db = ns.db, count = count, at = now, rows = rows }
    return rows
end

-- The rows for the current filters. Without a comparison in this session only Everything observed has rows (the
-- records themselves); the other lists need the comparison and give nil.
function View.Rows()
    if not ns.results and View.show ~= 'all' then return nil end
    local needle = tostring(View.search or ''):lower()
    local source = {}
    if not ns.results then
        source = observedRows()
    elseif View.show == 'notseen' then
        source = notSeenRows()
    else
        for _, category in ipairs(ns.Database.CATEGORIES) do
            for _, row in ipairs(ns.results.rows[category]) do source[#source + 1] = row end
        end
    end
    local rows = {}
    for _, row in ipairs(source) do
        if wanted(row) and matches(row, needle) then rows[#rows + 1] = row end
    end
    return rows
end

function View.Clamp(offset, total)
    local last = math.max(0, total - View.ROWS)
    return math.max(0, math.min(math.floor(offset + 0.5), last))
end

function View.RangeText(offset, total)
    if total == 0 then return ns.Text.Label('No records') end
    return ns.Text.Range(offset + 1, math.min(total, offset + View.ROWS), total)
end

function View.Cells(row)
    local Text = ns.Text
    -- The state also says how many differences there are and whether the row was marked as reviewed (the builds are in
    -- the detail of the row), so that the name gets the room.
    local state = STATE_LABEL[row.state] or tostring(row.state)
    if (row.differences or 0) > 0 then state = state .. ' (' .. row.differences .. ')' end
    local stateCell = Text.Color(STATE_COLOR[row.state] or 'gray', state)
    if View.IsReviewed(row) then stateCell = stateCell .. Text.Label(', reviewed') end
    -- The ID column: a number as it is, the map number of an area (its key is a long text), nothing when the name is the key.
    local id
    if row.category == 'areas' and row.mapID then id = tostring(row.mapID)
    elseif row.key == row.name then id = ''
    else id = tostring(row.key) end
    return {
        Text.Value(ns.Compare.LABELS[row.category] or row.category),
        Text.Value(id),
        Text.Value(row.name or ''),
        stateCell,
        Text.Value(row.seen and tostring(row.seen) or ''),
        row.last and Text.Date(ns.env.date('%Y-%m-%d', row.last)) or '',
    }
end

-- Reagents as "2x Copper Ore, 1x Coal": the item names when the client knows them.
local function reagentList(pairs)
    local Text, parts = ns.Text, {}
    for _, pair in ipairs(pairs or {}) do parts[#parts + 1] = Text.Value(tostring(pair[2] or 'n/a') .. 'x ' .. Text.Item(pair[1])) end
    return #parts > 0 and table.concat(parts, Text.Label(', ')) or Text.Label('none')
end

local function detailLine(detail)
    local Text = ns.Text
    local name = detail.name and ('"' .. detail.name .. '"') or ''
    if detail.field == 'price' then
        return Text.Label('Price of ') .. Text.Value(Text.Item(detail.itemID)) .. Text.Label(': seed ') .. Text.Coin(detail.baseline)
            .. Text.Label(', observed ') .. Text.Coin(detail.observed)
    elseif detail.field == 'cost' then
        return Text.Label('Cost of ') .. Text.Value(name) .. Text.Label(': seed ') .. Text.Coin(detail.baseline)
            .. Text.Label(', observed ') .. Text.Coin(detail.observed)
    elseif detail.field == 'skill' then
        return Text.Label('Skill requirement of ') .. Text.Value(name) .. Text.Label(': seed ') .. Text.Value(detail.baseline)
            .. Text.Label(', observed ') .. Text.Value(detail.observed)
    elseif detail.field == 'profession' then
        return Text.Label('Profession: seed ') .. Text.Value(detail.baseline) .. Text.Label(', observed ') .. Text.Value(detail.observed)
    elseif detail.field == 'output' then
        return Text.Label('Product: catalogue ') .. Text.Value(Text.Item(detail.baseline)) .. Text.Label(', observed ')
            .. Text.Value(Text.Item(detail.observed))
    elseif detail.field == 'reagent' then
        return Text.Label('Reagents: catalogue ') .. reagentList(detail.baseline) .. Text.Label('; observed ') .. reagentList(detail.observed)
    elseif detail.field == 'name' then
        return Text.Label('Name: seed ') .. Text.Value(detail.baseline) .. Text.Label(', observed ') .. Text.Value(detail.observed)
    elseif detail.field == 'notOffered' then
        return Text.Value(Text.Item(detail.itemID)) .. Text.Label(' is in the seed but was not offered.')
    elseif detail.field == 'notInSeed' then
        return Text.Value(name) .. Text.Label(' is taught but not in the seed.')
    elseif detail.field == 'giver' or detail.field == 'taker' then
        local ids = {}
        for _, id in ipairs(detail.baseline or {}) do ids[#ids + 1] = id < 0 and ('GameObject:' .. -id) or ('Creature:' .. id) end
        return Text.Label(detail.field == 'giver' and 'Giver: Classic ' or 'Taker: Classic ') .. Text.Value(table.concat(ids, ', '))
            .. Text.Label(', observed ') .. Text.Value(detail.observed)
    elseif detail.field == 'rank' then
        return Text.Label('Rank: Classic ') .. Text.Value(detail.baseline) .. Text.Label(', observed ') .. Text.Value(detail.observed)
    elseif detail.field == 'areaName' then
        return Text.Value(detail.observed) .. Text.Label(' is not a zone or subzone of the Classic Era client.')
    elseif detail.field == 'mapID' then
        return Text.Label('Map ') .. Text.Value(detail.observed) .. Text.Label(' is not a map of the Classic Era client.')
    elseif detail.field == 'level' then
        return Text.Label('Level: Classic ') .. Text.Value(detail.baseline) .. Text.Label(', observed ') .. Text.Value(detail.observed)
    elseif detail.field == 'notOfferedClassic' then
        return Text.Value(Text.Item(detail.itemID)) .. Text.Label(' was sold in Classic but was not offered.')
    elseif detail.field == 'notInClassic' then
        return Text.Value(Text.Item(detail.itemID)) .. Text.Label(' is offered but was not sold here in Classic.')
    elseif detail.field == 'classicPrice' then
        return Text.Label('Price of ') .. Text.Value(Text.Item(detail.itemID)) .. Text.Label(': Classic ') .. Text.Coin(detail.baseline)
            .. ((detail.count or 1) > 1 and Text.Label(' for ') .. Text.Value(detail.count) or '')
            .. Text.Label(', observed ') .. Text.Coin(detail.observed)
            .. ((detail.stack or 1) > 1 and Text.Label(' for ') .. Text.Value(detail.stack) or '')
    elseif detail.field == 'notTaught' then
        return Text.Value(name) .. Text.Label(' is in the seed but was not taught.')
    end
    return Text.Label(tostring(detail.field))
end

function View.DetailText(row)
    local lines = { ns.Text.Label(row.why or '') }
    for _, detail in ipairs(row.details or {}) do lines[#lines + 1] = detailLine(detail) end
    if row.otherBuild then lines[#lines + 1] = ns.Text.Label('Not seen again on the current client build.') end
    if row.severalBuilds then lines[#lines + 1] = ns.Text.Label('Seen on more than one build.') end
    return lines
end

-- Categories the comparison has nothing to compare with yet: they are collected and exported for an offline comparison.
View.NO_BASELINE = {}

-- Why the list is empty, for the filter and category chosen; empty when it has rows.
function View.EmptyText(rows)
    local Text = ns.Text
    if #rows > 0 then return '' end
    local label = ns.Compare.LABELS[View.category] or 'This category'
    if View.show ~= 'all' and not ns.results then
        return Text.Label('Click Compare to list what is new or different. Everything observed lists the records without a comparison.')
    end
    if View.show ~= 'all' and View.NO_BASELINE[View.category] then
        return Text.Label(label .. ' have nothing to compare with in the Titan Gathered Forever data yet. Everything observed lists them, and the export carries them for an offline comparison.')
    end
    if View.show ~= 'all' and View.category == 'quests' then
        local baseline = ns.Baseline.FromCore()
        if baseline and not baseline.questsLoaded then
            return Text.Label('Quests are compared with the Classic quest database of the Quests module. Install and enable TitanGatheredForever_Quests.')
        end
    end
    if View.show == 'all' then return Text.Label('Nothing observed in this category yet.') end
    return Text.Label('Nothing in this category for this filter.')
end

-- Records seen again or for the first time since the last saved comparison (a record keeps its last time).
function View.CountChanged()
    local saved, count = ns.db and ns.db.compare, 0
    local since = type(saved) == 'table' and saved.ranAt or nil
    if since then
        for _, category in ipairs(ns.Database.CATEGORIES) do
            for _, record in pairs(ns.db.data[category]) do
                if type(record) == 'table' and type(record.last) == 'number' and record.last > since then count = count + 1 end
            end
        end
    end
    View.changed = since and count or nil
    return View.changed
end

function View.Header()
    local Text = ns.Text
    if not ns.results then
        local saved = ns.db and ns.db.compare
        if type(saved) ~= 'table' or not saved.ranAt or type(saved.totals) ~= 'table' then
            return Text.Label('Not compared yet. Compare lists what is new or different from Classic and the Titan Gathered Forever data.')
        end
        return Text.Label('Last comparison ') .. Text.Date(ns.env.date('%Y-%m-%d %H:%M', saved.ranAt))
            .. Text.Label(': ') .. Text.Value(saved.totals.new or 0) .. Text.Label(' new, ') .. Text.Value(saved.totals.different or 0)
            .. Text.Label(' different. ') .. Text.Value(View.changed or 0)
            .. Text.Label(' records were seen since then. Compare lists the rows again.')
    end
    local saved = ns.db.compare or {}
    return Text.Label('Baseline: Titan Gathered Forever ') .. Text.Value(saved.baselineVersion or 'n/a')
        .. Text.Label(' (target build ') .. Text.Value(saved.targetBuild or 'n/a') .. Text.Label('), client build ')
        .. Text.Value(saved.clientBuild or ns.state.build or 'n/a') .. Text.Label('. Compared ')
        .. (saved.ranAt and Text.Date(ns.env.date('%Y-%m-%d %H:%M', saved.ranAt)) or Text.Value('this session'))
        .. Text.Label('. These are unverified observations, not catalogue facts.')
end
