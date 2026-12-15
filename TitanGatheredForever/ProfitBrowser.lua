local _, ns = ...
-- The profit list: every recipe of the recipe book with what its materials cost, what the product sells for and
-- the profit of one craft, best first. A click opens the reagent window of the recipe.
-- kind: 'mine' (My professions, the default), a profession, or nil for all professions.
local Browser = { offset = 0, total = 0, kind = 'mine' }
ns.ProfitBrowser = Browser

local ROWS, ROW_HEIGHT, WHEEL_STEP = 16, 22, 3
-- Craft is the ninth column but stands after Recipe: the earlier column numbers (and saved sort orders) keep their meaning.
local columns = { { 'Recipe', 0, 190 }, { 'Profession', 250, 95 }, { 'Materials', 350, 80 }, { 'Auction after fee', 435, 95 },
    { 'Auctions', 535, 60 }, { 'Vendor pays', 600, 85 }, { 'Sells better to', 690, 75 }, { 'Profit per craft', 770, 140 },
    { 'Craft', 195, 50 } }
local ROW_WIDTH = 910
local scopes = { { value = true, label = 'My recipes' }, { value = false, label = 'All recipes' },
    { value = 'gather', label = 'Gathered materials' } }
-- The column labels of the Gathered materials view, in the column order of the recipe view (view: 'crafting' or
-- 'gathering').
local GATHER_LABELS = { 'Material', 'Profession', 'Skill', 'Auction after fee', 'Auctions', 'Vendor pays',
    'Sells better to', 'Per gather', 'In bags' }
Browser.view = 'crafting'
local NOTES = {
    crafting = 'What each recipe earns: the product sells to the vendor or on the auction house (lowest buyout after the fee), minus the materials at the cheapest known price. The profit is green for a gain, red for a loss, gray when a price is missing; an orange number of auctions is a thin market. Craft: how many the bags allow now and, in gold, after buying the goods a vendor sells. A green row can be crafted now, a gold row after a vendor trip. Click a recipe for its reagents.',
    gathering = 'What gathered herbs, ores, hides and fish sell for: the auction house (lowest buyout after the fee) against what a vendor pays, best first. Skill: the lowest Herbalism or Mining skill of a node that gives it. Per gather: what one node, corpse or catch gave on average in your observations, at the best price. An orange number of auctions is a thin market.',
}

function Browser.Scopes() return scopes end

-- The labels of the column headers of the view shown.
function Browser.HeaderLabels()
    if Browser.view == 'gathering' then return GATHER_LABELS end
    local labels = {}
    for index, column in ipairs(columns) do labels[index] = column[1] end
    return labels
end

-- The profession choices of the view shown: the gathering professions for gathered materials.
function Browser.KindOptions()
    local list = { { value = false, label = 'All professions' }, { value = 'mine', label = 'My professions' } }
    if Browser.view == 'gathering' then
        for _, kind in ipairs(ns.Profit.GatherKinds()) do
            local module = ns.Catalog.modules[kind]
            list[#list + 1] = { value = kind, label = module and module.label or kind }
        end
    else
        for _, kind in ipairs(ns.Profit.Kinds()) do list[#list + 1] = { value = kind, label = ns.NpcSources.Label(kind) } end
    end
    return list
end
-- A price that rests on fewer auctions than this is a thin market.
Browser.THIN = 3
local markets = { { value = 3, label = '3+ auctions' }, { value = 0, label = 'All markets' } }
local crafts = { { value = 'all', label = 'All recipes' }, { value = 'craftable', label = 'Craftable' },
    { value = 'vendor', label = 'Vendor-ready' } }

local function coin(copper) return ns.Economy.Coin(copper) end

-- The cells of a gathered material: name, profession, skill, auction after the fee, auctions, vendor, best sale, the
-- value of one gather and the count in the bags.
function Browser.GatherCells(row)
    local Style = ns.Style
    local unknown = Style.Text(Style.gray, 'n/a')
    local sale, auction = row.sale, row.sale and row.sale.auction
    local count = unknown
    if auction then
        local n = auction.n or 0
        local label = n >= 999 and '999+' or tostring(n)
        count = n < Browser.THIN and Style.Text(Style.orange, label) or label
    end
    return { Style.ItemIcon(row.itemID) .. row.name, Style.ProfessionIcon(row.kind) .. row.label,
        row.skill and tostring(row.skill) or unknown, auction and coin(auction.net) or unknown, count,
        sale and sale.vendor and coin(sale.vendor) or unknown,
        sale and (sale.source == 'auction' and 'Auction' or 'Vendor') or unknown,
        row.perGather and coin(row.perGather) or unknown, row.held and tostring(row.held) or unknown }
end

function Browser.Cells(row)
    if row.gather then return Browser.GatherCells(row) end
    local Style = ns.Style
    local product = row.product
    local paint = row.profit == nil and Style.gray or (row.profit >= 0 and Style.green or Style.red)
    local unknown = Style.Text(Style.gray, 'n/a')
    local materials = unknown
    if product and (product.materials > 0 or product.unpriced == 0) then
        materials = coin(product.materials) .. (product.unpriced > 0 and Style.Text(Style.gray, '+') or '')
    end
    local profit = Style.Text(Style.gray, 'n/a')
    if row.profit ~= nil then
        profit = Style.Text(paint, (row.profit >= 0 and '+' or '-') .. coin(math.abs(row.profit))) .. (row.assumed and '*' or '')
    end
    -- The number of auctions behind the price: a few are marked, because one odd offer sets the lowest buyout.
    local count = unknown
    if product and product.auction then
        local n = product.auction.n or 0
        local label = n >= 999 and '999+' or tostring(n)
        count = n < Browser.THIN and Style.Text(Style.orange, label) or label
    end
    -- How many one craft makes, when it is not one: the profit is for the whole craft. The name is plain white: the
    -- profit column carries the gain or loss, and the row band says whether the bags allow a craft.
    local name = Style.ItemIcon(row.productID) .. row.name
    if product and product.quantity ~= 1 then
        name = name .. Style.Text(Style.gray, string.format(' x%s', product.quantity == math.floor(product.quantity)
            and product.quantity or string.format('%.1f', product.quantity)))
    end
    return { name, Style.ProfessionIcon(row.kind) .. ns.NpcSources.Label(row.kind), materials,
        product and product.auction and coin(product.auction.net) or unknown, count,
        product and product.vendor and coin(product.vendor) or unknown,
        product and product.best and (product.best == 'auction' and 'Auction' or 'Vendor') or unknown, profit,
        Browser.CraftCell(row) }
end

-- The crafts the bags allow now (green when one is possible) and, in gold, after buying the vendor goods; '-' when it
-- is not known.
function Browser.CraftCell(row)
    local Style = ns.Style
    if row.now == nil then return Style.Text(Style.gray, 'n/a') end
    local now = row.now > 0 and Style.Text(Style.green, row.now) or tostring(row.now)
    if row.after then return now .. ' ' .. Style.Text(Style.gold, '(' .. row.after .. ')') end
    return now
end

-- The background band of a row: 'craftable' (green) when the bags allow a craft now, 'vendor' (gold) when a vendor
-- trip would, nil otherwise.
local BANDS = { craftable = { 0.13, 0.8, 0.13, 0.16 }, vendor = { 1, 0.82, 0, 0.12 } }
function Browser.Band(row)
    if not row or row.now == nil then return nil end
    if row.now > 0 then return 'craftable' end
    if row.after and row.after > 0 then return 'vendor' end
end

-- Paints the band texture of a row (holder.band), also on the rows of the game's profession window (RecipeRows).
function Browser.PaintBand(line, kind)
    line.bandKind = kind
    local band = line.band
    if not band then return end
    local color = BANDS[kind]
    if color then band:SetColorTexture(color[1], color[2], color[3], color[4]); band:Show() else band:Hide() end
end

-- Sorting by a header. The value of a row in a column: lower-case text, a number, or nil when the price is unknown (last).
local KINDS = { 'text', 'text', 'number', 'number', 'number', 'number', 'text', 'number', 'number' }
function Browser.SortValue(row, column)
    if row.gather then
        local sale = row.sale
        if column == 1 then return string.lower(tostring(row.name)) end
        if column == 2 then return string.lower(tostring(row.label)) end
        if column == 3 then return row.skill end
        if column == 4 then return sale and sale.auction and sale.auction.net or nil end
        if column == 5 then return sale and sale.auction and (sale.auction.n or 0) or nil end
        if column == 6 then return sale and sale.vendor or nil end
        if column == 7 then return sale and sale.source or nil end
        if column == 9 then return row.held end
        return row.perGather
    end
    local product = row.product
    if column == 1 then return string.lower(tostring(row.name)) end
    if column == 2 then return string.lower(tostring(ns.NpcSources.Label(row.kind))) end
    if column == 3 then return product and (product.materials > 0 or product.unpriced == 0) and product.materials or nil end
    if column == 4 then return product and product.auction and product.auction.net or nil end
    if column == 5 then return product and product.auction and (product.auction.n or 0) or nil end
    if column == 6 then return product and product.vendor or nil end
    if column == 7 then return product and product.best or nil end
    if column == 9 then return row.after or row.now end
    return row.profit
end
function Browser.Tie(a, b)
    local nameA, nameB = string.lower(tostring(a.name)), string.lower(tostring(b.name))
    if nameA ~= nameB then return nameA < nameB end
    return tostring(a.recipeID or a.itemID) < tostring(b.recipeID or b.itemID)
end

function Browser.Clamp(offset, total)
    local last = math.max(0, total - ROWS)
    return math.max(0, math.min(math.floor(offset + 0.5), last))
end

function Browser.RangeText(offset, total)
    if total == 0 then return Browser.view == 'gathering' and 'No materials' or 'No recipes' end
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

-- Opens the list on the recipes of one profession that the character can craft after a vendor trip.
function Browser.ShowVendorReady(kind)
    -- every market: the count of the Vendor-ready button does not know about thin markets
    Browser.view = 'crafting'
    Browser.mine, Browser.kind, Browser.craft, Browser.offset, Browser.minAuctions = true, kind, 'vendor', 0, 0
    Browser.searchText = nil
    if Browser.window and Browser.window.search then Browser.window.search:SetText('') end
    Browser.Show()
end

function Browser.Toggle()
    if Browser.window and Browser.window:IsShown() then Browser.window:Hide() else Browser.Show() end
end

local function footer(info, rows, scanned)
    local notes = {}
    local mineHint = ns.NpcSources.MineHint and ns.NpcSources.MineHint(#rows, Browser.kind == 'mine')
    if mineHint then notes[#notes + 1] = mineHint end
    if #ns.Profit.Kinds() == 0 then
        notes[#notes + 1] = 'No profession addon with recipes is installed (or all are switched off): there is nothing to list.'
    end
    if not ns.AuctionScan then
        notes[#notes + 1] = 'Auction prices need the Auction house module: only what a vendor pays is used.'
    elseif not scanned then notes[#notes + 1] = 'No auction prices yet: scan the auction house (button below its window).' end
    if Browser.mine and #info.unread > 0 then
        local names = {}
        for _, kind in ipairs(info.unread) do names[#names + 1] = ns.NpcSources.Label(kind) end
        notes[#notes + 1] = 'Not read yet for this character: ' .. ns.Style.Value(table.concat(names, ', ')) .. '. Open each profession window once.'
    end
    local priced, earning = 0, 0
    for _, row in ipairs(rows) do
        if row.profit ~= nil then
            priced = priced + 1
            if row.profit > 0 then earning = earning + 1 end
        end
    end
    notes[#notes + 1] = ns.Style.Value(priced) .. ' of ' .. ns.Style.Value(#rows) .. ' recipes could be priced, ' .. ns.Style.Value(earning) .. ' of them earn a profit.'
    local added = 0
    for _, row in ipairs(rows) do if row.fromWindow then added = added + 1 end end
    if added > 0 then
        notes[#notes + 1] = ns.Style.Value(added) .. ' of these recipes are not in the recipe table; they were taken from your profession windows.'
    end
    if info.thinHidden and info.thinHidden > 0 then
        notes[#notes + 1] = ns.Style.Value(info.thinHidden) .. ' recipes are hidden because their product has fewer than ' .. ns.Style.Value(Browser.THIN)
            .. ' auctions (a thin market: one odd offer sets the price); choose All markets to see them.'
    end
    local assumed = false
    for _, row in ipairs(rows) do if row.profit ~= nil and row.assumed then assumed = true; break end end
    if assumed then
        notes[#notes + 1] = '* assumes one item per craft until the profession was read or the recipe was opened in the reagent window.'
    end
    notes[#notes + 1] = 'The recipe table is a mirror of client tables and is not complete; materials are priced at the auction house or at a merchant you saw.'
    return table.concat(notes, ' ')
end

-- The scope choice: true (My recipes), false (All recipes) or 'gather' (Gathered materials, its own view).
function Browser.SetScope(value)
    if value == 'gather' then Browser.view = 'gathering'
    else Browser.view, Browser.mine = 'crafting', value end
    -- a profession the other view does not have (Herbalism has no recipes) goes back to My professions
    if Browser.kind and Browser.kind ~= 'mine' then
        local found = false
        for _, option in ipairs(Browser.KindOptions()) do if option.value == Browser.kind then found = true end end
        if not found then Browser.kind = 'mine' end
    end
    Browser.offset = 0
    Browser.Refresh()
end

-- The texts and filters that differ between the two views.
local function applyView(w)
    local gathering = Browser.view == 'gathering'
    if w.note then w.note:SetText(NOTES[Browser.view]) end
    for index, label in ipairs(Browser.HeaderLabels()) do if w.headCells and w.headCells[index] then w.headCells[index]:SetText(label) end end
    if w.craftButton then if gathering then w.craftButton:Hide() else w.craftButton:Show() end end
end

local function gatherFooter(info, rows, scanned)
    local notes = {}
    local mineHint = ns.NpcSources.MineHint and ns.NpcSources.MineHint(#rows, Browser.kind == 'mine')
    if mineHint then notes[#notes + 1] = mineHint end
    if #ns.Profit.GatherKinds() == 0 then notes[#notes + 1] = 'No gathering profession addon (Herbalism, Mining, Skinning, Fishing) is installed.' end
    if not ns.AuctionScan then notes[#notes + 1] = 'Auction prices need the Auction house module: only what a vendor pays is used.'
    elseif not scanned then notes[#notes + 1] = 'No auction prices yet: scan the auction house (button below its window).' end
    if (info.thinHidden or 0) > 0 then
        notes[#notes + 1] = ns.Style.Value(info.thinHidden) .. ' materials are hidden because their price rests on fewer than '
            .. ns.Style.Value(Browser.THIN) .. ' auctions; choose All markets to see them.'
    end
    return table.concat(notes, ' ')
end

-- Works out the rows again (filters, prices, learned recipes) and draws them.
function Browser.Refresh()
    local w = Browser.window
    if not w or not w:IsShown() then return end
    if Browser.mine == nil then Browser.mine = true end          -- My recipes by default, read or not
    if Browser.minAuctions == nil then Browser.minAuctions = Browser.THIN end
    local scanned = ns.db and ns.db.auction ~= nil
    if Browser.view == 'gathering' then
        Browser.rows, Browser.info = ns.Profit.GatherRows(ns.characterID, { kind = Browser.kind,
            search = Browser.searchText, minAuctions = Browser.minAuctions })
    else
        Browser.rows, Browser.info = ns.Profit.Rows(ns.characterID, { mine = Browser.mine, kind = Browser.kind,
            search = Browser.searchText, minAuctions = Browser.minAuctions, craft = Browser.craft })
    end
    if Browser.sorter then Browser.sorter.Apply(Browser.rows, Browser.SortValue, Browser.Tie) end
    Browser.total = #Browser.rows
    Browser.offset = Browser.Clamp(Browser.offset, Browser.total)
    applyView(w)
    w.filter.Sync(); w.kindButton.Sync(); w.marketButton.Sync(); w.craftButton.Sync()
    w.footer:SetText(Browser.view == 'gathering' and gatherFooter(Browser.info, Browser.rows, scanned)
        or footer(Browser.info, Browser.rows, scanned))
    Browser.Draw()
end

function Browser.Draw()
    local w = Browser.window
    if not w or not w:IsShown() then return end
    w.rangeText:SetText(Browser.RangeText(Browser.offset, Browser.total))
    for index = 1, ROWS do
        local line = w.lines[index]
        local row = Browser.rows and Browser.rows[Browser.offset + index]
        line.row = row
        if row then
            for i, value in ipairs(Browser.Cells(row)) do line.cells[i]:SetText(value) end
            Browser.PaintBand(line, Browser.Band(row))
            line:Show()
        else Browser.PaintBand(line, nil); line:Hide() end
    end
    ns.Nav.SyncScrollbar(w.slider, Browser.offset, math.max(0, Browser.total - ROWS))
end

function Browser.ScrollTo(offset)
    Browser.offset = Browser.Clamp(offset, Browser.total)
    Browser.Draw()
end
function Browser.Scroll(delta) Browser.ScrollTo(Browser.offset + delta) end

function Browser.Show()
    local w = Browser.window
    if not w then
        local name = 'TitanGatheredForeverProfitWindow'
        w = CreateFrame('Frame', name, UIParent, 'BasicFrameTemplateWithInset')
        Browser.window = w
        if UISpecialFrames then table.insert(UISpecialFrames, name) end
        w:SetPoint('CENTER', UIParent, 'CENTER', 0, 0)
        w:SetClampedToScreen(true); w:SetMovable(true); w:EnableMouse(true); w:RegisterForDrag('LeftButton')
        ns.Nav.Frame(w, 'profit')
        w:SetScript('OnHide', function() GameTooltip:Hide() end)
        w.TitleText:SetText('Titan Gathered Forever Crafting profit')
        w.note = text(w, 'GameFontNormalSmall', 15, -33, 930)
        w.note:SetText(NOTES[Browser.view])
        w.filter = ns.Nav.Dropdown(w, 15, -65, 150, function() return scopes end,
            function() if Browser.view == 'gathering' then return 'gather' end return Browser.mine == true end,
            function(value) Browser.SetScope(value) end)
        w.kindButton = ns.Nav.Dropdown(w, 175, -65, 150, function() return Browser.KindOptions() end,
            function() return Browser.kind or false end, function(value)
            Browser.kind, Browser.offset = value or nil, 0; Browser.Refresh()
        end)
        w.marketButton = ns.Nav.Dropdown(w, 330, -65, 115, function() return markets end,
            function() return Browser.minAuctions or Browser.THIN end, function(value)
                Browser.minAuctions, Browser.offset = value, 0; Browser.Refresh()
            end)
        w.craftButton = ns.Nav.Dropdown(w, 450, -65, 135, function() return crafts end,
            function() return Browser.craft or 'all' end, function(value)
                Browser.craft, Browser.offset = value ~= 'all' and value or nil, 0; Browser.Refresh()
            end)
        w.rangeText = text(w, 'GameFontNormalSmall', 590, -70, 110)
        text(w, 'GameFontNormalSmall', 705, -70, 45):SetText('Search')
        local search = CreateFrame('EditBox', nil, w, 'InputBoxTemplate')
        w.search = search
        search:SetSize(120, 22); search:SetPoint('TOPLEFT', w, 'TOPLEFT', 755, -65); search:SetAutoFocus(false)
        search:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
        search:SetScript('OnTextChanged', function(self, user)
            if not user then return end
            Browser.searchText, Browser.offset = self:GetText(), 0
            Browser.Refresh()
        end)
        button(w, 'Clear', 885, -65, 60, function()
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
        w.headCells = headCells
        if ns.ColumnSort then
            Browser.sorter = ns.ColumnSort.Attach({ parent = header, cells = headCells, kinds = KINDS, key = 'profit',
                onChange = function() Browser.offset = 0; Browser.Refresh() end })
        end
        w.lines = {}
        for index = 1, ROWS do
            local line = CreateFrame('Button', nil, w)
            line:SetSize(ROW_WIDTH, ROW_HEIGHT)
            line:SetPoint('TOPLEFT', w, 'TOPLEFT', 15, -140 - (index - 1) * ROW_HEIGHT)
            line.band = line:CreateTexture(nil, 'BACKGROUND')
            line.band:SetAllPoints(line)
            line.band:Hide()
            line.cells = {}
            for i, column in ipairs(columns) do
                -- Centred in the row height, so the text sits in the middle of the craftable band.
                local cell = text(line, 'GameFontHighlightSmall', column[2], 0, column[3])
                cell:ClearAllPoints()
                cell:SetPoint('LEFT', line, 'LEFT', column[2], 0)
                line.cells[i] = cell
            end
            line:SetScript('OnClick', function(self) if self.row and self.row.recipeID then ns.CraftingView.Show(self.row.recipeID, 1) end end)
            line:SetScript('OnEnter', function(self)
                if not self.row then return end
                GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
                GameTooltip:SetItemByID(self.row.productID or self.row.itemID)
                if self.row.after and ns.VendorReady then ns.VendorReady.TooltipSection(GameTooltip, self.row.vendor) end
                GameTooltip:Show()
            end)
            line:SetScript('OnLeave', function() GameTooltip:Hide() end)
            w.lines[index] = line
        end
        w:EnableMouseWheel(true)
        w:SetScript('OnMouseWheel', function(_, delta) Browser.Scroll(-delta * WHEEL_STEP) end)
        ns.Nav.Divider(w, 15, -125, ROW_WIDTH)  -- the line between the headers and the rows, as on every list tab
        w.slider = ns.Nav.Scrollbar(w, 15 + ROW_WIDTH + 8, -140, ROWS * ROW_HEIGHT, function(value)
            Browser.ScrollTo(value)
        end, function(delta) Browser.Scroll(-delta * WHEEL_STEP) end)
        w.footer = text(w, 'GameFontNormalSmall', 15, -500, 930)
    end
    ns.Nav.Activate('profit', w)
    w:Show()
    Browser.Refresh()
end
