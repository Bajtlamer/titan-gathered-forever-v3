local _, ns = ...
-- kind: 'mine' (My professions, the default), a profession, or nil for all professions.
local Browser = { offset = 0, total = 0, vendorOnly = false, kind = 'mine' }
ns.RecipeBrowser = Browser

local ROWS, ROW_HEIGHT, WHEEL_STEP = 16, 22, 3
local columns = { { 'Recipe', 0, 250 }, { 'Profession', 260, 130 }, { 'Skill', 400, 60 }, { 'Source', 470, 80 },
    { 'Where', 560, 230 }, { 'Price', 800, 110 } }
local ROW_WIDTH = 910

function Browser.Cells(row)
    local first = row.sources[1]
    local where = ns.Style.Text(ns.Style.green, first.name) .. (#row.sources > 1 and (' (+' .. (#row.sources - 1) .. ')') or '')
    -- A recipe the player lacks the skill for is red, so the ones that could be learned now stand out.
    local function paint(value) return row.canLearn == false and ns.Style.Text(ns.Style.red, value) or value end
    local icon = (row.itemID and ns.Style.ItemIcon(row.itemID)) or ''
    if icon == '' and row.spellID then icon = ns.Style.SpellIcon(row.spellID) end
    if icon == '' then icon = ns.Style.Icon('Interface\\Icons\\INV_Scroll_03') end
    return { icon .. paint(row.name), ns.Style.ProfessionIcon(row.kind) .. ns.NpcSources.Label(row.kind), paint(row.skill and tostring(row.skill) or 'n/a'),
        row.trainer and 'Trainer' or 'Vendor', where, row.price and ns.NpcSources.CoinIcons(row.price) or 'n/a' }
end

-- Sorting by a header. The value of a row in a column: lower-case text, a number, or nil when the row has none (last).
local KINDS = { 'text', 'text', 'number', 'text', 'text', 'number' }
function Browser.SortValue(row, column)
    if column == 1 then return string.lower(tostring(row.name)) end
    if column == 2 then return string.lower(tostring(ns.NpcSources.Label(row.kind))) end
    if column == 3 then return row.skill end
    if column == 4 then return row.trainer and 'trainer' or 'vendor' end
    if column == 5 then local first = row.sources and row.sources[1]; return first and string.lower(tostring(first.name)) or nil end
    return row.price
end
function Browser.Tie(a, b)
    local nameA, nameB = string.lower(tostring(a.name)), string.lower(tostring(b.name))
    if nameA ~= nameB then return nameA < nameB end
    return tostring(a.kind) < tostring(b.kind)
end

-- The first visible row (zero based), kept between 0 and the last position that still fills the window.
function Browser.Clamp(offset, total)
    local last = math.max(0, total - ROWS)
    return math.max(0, math.min(math.floor(offset + 0.5), last))
end

function Browser.RangeText(offset, total)
    if total == 0 then return 'No recipes' end
    return ns.Style.Range(offset + 1, math.min(total, offset + ROWS), total)
end

local function text(parent, font, x, y, width)
    local fontString = parent:CreateFontString(nil, 'OVERLAY', font)
    fontString:SetPoint('TOPLEFT', parent, 'TOPLEFT', x, y)
    fontString:SetWidth(width)
    fontString:SetJustifyH('LEFT')
    return fontString
end
local function button(parent, label, x, y, width, callback)
    local b = CreateFrame('Button', nil, parent, 'UIPanelButtonTemplate')
    b:SetSize(width, 22)
    b:SetPoint('TOPLEFT', parent, 'TOPLEFT', x, y)
    b:SetText(label)
    b:SetScript('OnClick', callback)
    return b
end

-- Opens the window, or closes it when it is already open (used by the minimap button).
function Browser.Toggle()
    if Browser.window and Browser.window:IsShown() then Browser.window:Hide() else Browser.Show() end
end

function Browser.ScrollTo(offset)
    Browser.offset = Browser.Clamp(offset, Browser.total)
    Browser.Refresh()
end
function Browser.Scroll(delta) Browser.ScrollTo(Browser.offset + delta) end

-- Choosing a profession (nil for all) returns to the top of the list.
function Browser.SetKind(kind)
    Browser.kind, Browser.offset = kind, 0
    Browser.Refresh()
end

-- Opens the world map at the zone of the first source and marks every source with a gold ring, because the
-- map is crowded. Clicking the same recipe again clears the mark; choosing another recipe replaces it.
local function sourceIDs(row)
    local ids = {}
    for _, source in ipairs(row.sources) do ids[#ids + 1] = source.npcID end
    return ids
end

local function openMap(line)
    local row = line.row
    local source = row and row.sources[1]
    if not source then return end
    local key = row.kind .. '|' .. row.name
    if Browser.marked == key and ns.NpcSources.HasHighlight() then
        Browser.marked = nil
        ns.NpcSources.SetHighlight(nil)
    else
        Browser.marked = key
        ns.NpcSources.SetHighlight(sourceIDs(row))
    end
    local place = ns.NpcSources.Location(source.npcID)
    local mapID = place and place.mapID or ns.NpcSources.ContinentMap(source.npcID)
    if mapID then
        ns.Nav.ShowMap(mapID)
    end
    if ns.Map and ns.Map.Update then ns.Map.Update() end
    if ns.Minimap and ns.Minimap.Update then ns.Minimap.Update() end
end

-- 'mine' (the default): recipes up to the skill of the character; 'all': every unlearned recipe.
Browser.skillFilter = 'mine'

-- The rows up to the character's skill (skills: kind -> rank, nil when not readable) and how many were left out.
-- A profession the character has not learned, or a recipe without a known skill, stays.
function Browser.UpToSkill(rows, skills)
    if type(skills) ~= 'table' then return rows, 0 end
    local kept, hidden = {}, 0
    for _, row in ipairs(rows) do
        local rank = skills[row.kind]
        if rank and type(row.skill) == 'number' and row.skill > rank then hidden = hidden + 1 else kept[#kept + 1] = row end
    end
    return kept, hidden
end

-- The note of a list the skill filter alone emptied, else nil.
function Browser.SkillHint(shown, hidden)
    if shown > 0 or hidden == 0 then return nil end
    return 'No recipes up to your skill. Choose All skills.'
end

function Browser.Refresh()
    local w = Browser.window
    if not w or not w:IsShown() then return end
    local rows, unread, pending = ns.NpcSources.Unlearned(ns.characterID, Browser.vendorOnly, Browser.kind)
    local hidden = 0
    if Browser.skillFilter == 'mine' then rows, hidden = Browser.UpToSkill(rows, ns.NpcSources.Skills()) end
    local skillHint = Browser.SkillHint(#rows, hidden)
    if Browser.searchText and Browser.searchText ~= '' then
        local needle, kept = Browser.searchText:lower(), {}
        for _, row in ipairs(rows) do
            if tostring(row.name):lower():find(needle, 1, true) then kept[#kept + 1] = row end
        end
        rows = kept
    end
    if Browser.sorter then Browser.sorter.Apply(rows, Browser.SortValue, Browser.Tie) end
    Browser.total = #rows
    Browser.offset = Browser.Clamp(Browser.offset, Browser.total)
    w.filter.Sync()
    w.kindButton.Sync()
    if w.skillButton then w.skillButton.Sync() end
    w.rangeText:SetText(Browser.RangeText(Browser.offset, Browser.total))
    for index = 1, ROWS do
        local line = w.lines[index]
        local row = rows[Browser.offset + index]
        line.row = row
        if row then
            local cells = Browser.Cells(row)
            for i, value in ipairs(cells) do line.cells[i]:SetText(value) end
            line:Show()
        else line:Hide() end
    end
    ns.Nav.SyncScrollbar(w.slider, Browser.offset, math.max(0, Browser.total - ROWS))
    local notes = {}
    if skillHint then notes[#notes + 1] = skillHint end
    local mineHint = ns.NpcSources.MineHint and ns.NpcSources.MineHint(#rows, Browser.kind == 'mine')
    if mineHint then notes[#notes + 1] = mineHint end
    if #unread > 0 then
        local names = {}
        for _, kind in ipairs(unread) do names[#names + 1] = ns.NpcSources.Label(kind) end
        notes[#notes + 1] = 'Recipes not yet read for this character: ' .. ns.Style.Value(table.concat(names, ', '))
            .. '. Open each profession window once.'
    end
    if pending > 0 then notes[#notes + 1] = ns.Style.Value(pending) .. ' vendor recipes are still loading.' end
    w.footer:SetText(table.concat(notes, ' '))
end

function Browser.Show()
    local w = Browser.window
    if not w then
        local name = 'TitanGatheredForeverRecipeBrowserWindow'
        w = CreateFrame('Frame', name, UIParent, 'BasicFrameTemplateWithInset')
        Browser.window = w
        if UISpecialFrames then table.insert(UISpecialFrames, name) end
        w:SetPoint('CENTER', UIParent, 'CENTER', 0, 0)
        w:SetClampedToScreen(true); w:SetMovable(true); w:EnableMouse(true); w:RegisterForDrag('LeftButton')
        ns.Nav.Frame(w, 'recipes')
        w:SetScript('OnHide', function() GameTooltip:Hide() end)
        w.TitleText:SetText('Titan Gathered Forever Unlearned recipes')
        local note = text(w, 'GameFontNormalSmall', 15, -33, 930)
        note:SetText('Unlearned recipes with a known trainer or vendor source. Red recipes need more skill than you have yet. Seed data is Classic and not confirmed in game until you visit the NPC. Scroll with the mouse wheel; hover an NPC name to see where to find them; click a row to open the map.')
        w.filter = ns.Nav.Dropdown(w, 15, -65, 150, function()
            return { { value = false, label = 'All unlearned' }, { value = true, label = 'Vendor only' } }
        end, function() return Browser.vendorOnly and true or false end, function(value)
            Browser.vendorOnly, Browser.offset = value, 0; Browser.Refresh()
        end)
        w.kindButton = ns.Nav.Dropdown(w, 175, -65, 190, function()
            local list = { { value = false, label = 'All professions' }, { value = 'mine', label = 'My professions' } }
            for _, kind in ipairs(ns.NpcSources.InstalledKinds(ns.NpcSources.RecipeKinds)) do list[#list + 1] = { value = kind, label = ns.NpcSources.Label(kind) } end
            return list
        end, function() return Browser.kind or false end, function(value) Browser.SetKind(value or nil) end)
        w.skillButton = ns.Nav.Dropdown(w, 375, -65, 140, function()
            return { { value = 'mine', label = 'Up to my skill' }, { value = 'all', label = 'All skills' } }
        end, function() return Browser.skillFilter end, function(value)
            Browser.skillFilter, Browser.offset = value, 0; Browser.Refresh()
        end)
        w.rangeText = text(w, 'GameFontNormalSmall', 525, -70, 160)
        text(w, 'GameFontNormalSmall', 690, -70, 50):SetText('Search')
        local search = CreateFrame('EditBox', nil, w, 'InputBoxTemplate')
        w.search = search
        search:SetSize(150, 22); search:SetPoint('TOPLEFT', w, 'TOPLEFT', 745, -65); search:SetAutoFocus(false)
        search:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
        search:SetScript('OnTextChanged', function(self, user)
            if not user then return end
            Browser.searchText, Browser.offset = self:GetText(), 0
            Browser.Refresh()
        end)
        button(w, 'Clear', 905, -65, 60, function()
            search:SetText(''); search:ClearFocus(); Browser.searchText, Browser.offset = nil, 0
            Browser.Refresh()
        end)
        local header = CreateFrame('Frame', nil, w)
        header:SetSize(ROW_WIDTH, 30); header:SetPoint('TOPLEFT', w, 'TOPLEFT', 15, -100)
        local headCells = {}
        for index, column in ipairs(columns) do
            headCells[index] = text(header, 'GameFontNormalSmall', column[2], 0, column[3])
            headCells[index]:SetText(column[1])
        end
        if ns.ColumnSort then
            Browser.sorter = ns.ColumnSort.Attach({ parent = header, cells = headCells, kinds = KINDS, key = 'recipes',
                onChange = function() Browser.offset = 0; Browser.Refresh() end })
        end
        w.lines = {}
        for index = 1, ROWS do
            local line = CreateFrame('Button', nil, w)
            line:SetSize(ROW_WIDTH, ROW_HEIGHT)
            line:SetPoint('TOPLEFT', w, 'TOPLEFT', 15, -140 - (index - 1) * ROW_HEIGHT)
            line.cells = {}
            for i, column in ipairs(columns) do line.cells[i] = text(line, 'GameFontHighlightSmall', column[2], 0, column[3]) end
            line:SetScript('OnClick', openMap)
            -- The NPC column shows where to find the vendor or trainer.
            local hit = CreateFrame('Button', nil, line)
            hit:SetSize(columns[5][3], ROW_HEIGHT)
            hit:SetPoint('TOPLEFT', line, 'TOPLEFT', columns[5][2], 0)
            hit:SetScript('OnEnter', function(self)
                if not line.row then return end
                GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
                ns.NpcSources.FillSourcesTooltip(GameTooltip, line.row)
                GameTooltip:Show()
            end)
            hit:SetScript('OnLeave', function() GameTooltip:Hide() end)
            hit:SetScript('OnClick', function() openMap(line) end)
            w.lines[index] = line
        end
        -- Classic scrolling: the mouse wheel anywhere over the window, and a scroll bar on the right.
        w:EnableMouseWheel(true)
        w:SetScript('OnMouseWheel', function(_, delta) Browser.Scroll(-delta * WHEEL_STEP) end)
        ns.Nav.Divider(w, 15, -125, ROW_WIDTH)  -- the line between the headers and the rows, as on every list tab
        w.slider = ns.Nav.Scrollbar(w, 15 + ROW_WIDTH + 8, -140, ROWS * ROW_HEIGHT, function(value)
            Browser.ScrollTo(value)
        end, function(delta) Browser.Scroll(-delta * WHEEL_STEP) end)
        w.footer = text(w, 'GameFontNormalSmall', 15, -520, 930)
    end
    ns.Nav.Activate('recipes', w)
    w:Show()
    Browser.Refresh()
end
