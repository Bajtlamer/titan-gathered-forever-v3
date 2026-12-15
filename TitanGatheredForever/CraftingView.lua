local _, ns = ...
local View = {}
ns.CraftingView = View

-- The reagent window of /tgf recipe: one line per reagent with what is needed, what is in the bags and in the
-- bank, what is missing and where it can be found. Green is ready, yellow is in the bank, red is missing.
local ROWS, ROW_HEIGHT, WHEEL_STEP = 18, 22, 3
local ROW_WIDTH = 785
local TOP, MIN_ROWS = 217, 4   -- where the list starts, and the fewest rows the window keeps room for
local columns = { { 'Reagent', 0, 205 }, { 'Need', 215, 50 }, { 'Bags', 270, 50 }, { 'Bank', 325, 50 },
    { 'Missing', 380, 60 }, { 'Auction each', 445, 100 }, { 'Where to get it', 550, 235 } }
-- Problems first: what has to be done is at the top.
local order = { missing = 1, unknown = 2, bank = 3, ready = 4 }

local function text(frame, font, x, y, width)
    local t = frame:CreateFontString(nil, 'OVERLAY', font)
    t:SetPoint('TOPLEFT', frame, 'TOPLEFT', x, y)
    t:SetWidth(width)
    t:SetJustifyH('LEFT')
    return t
end

local function button(frame, label, x, y, width, callback)
    local b = CreateFrame('Button', nil, frame, 'UIPanelButtonTemplate')
    b:SetSize(width, 22)
    b:SetPoint('TOPLEFT', frame, 'TOPLEFT', x, y)
    b:SetText(label)
    b:SetScript('OnClick', callback)
    return b
end

local function color(state)
    local Style = ns.Style
    return state == 'ready' and Style.green or state == 'bank' and Style.yellow or state == 'missing' and Style.red
        or Style.gray
end

-- The rows with the missing reagents first, then unknown ones, then those that are in the bank and the ready ones.
-- Inside a group they follow the item name, or the item number while the name is still loading.
function View.Sorted(rows)
    local result = {}
    for index, row in ipairs(rows) do result[index] = row end
    local function name(row)
        local known = C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(row.itemID)
        return type(known) == 'string' and ns.IsPublic(known) and known:lower() or ('~' .. string.format('%09d', row.itemID))
    end
    local keys = {}
    for _, row in ipairs(result) do keys[row] = name(row) end
    table.sort(result, function(a, b)
        if a.state ~= b.state then return order[a.state] < order[b.state] end
        if keys[a] ~= keys[b] then return keys[a] < keys[b] end
        return a.itemID < b.itemID
    end)
    return result
end

-- Sorting by a header (after the first click; before it the order is the one of View.Sorted).
local KINDS = { 'text', 'number', 'number', 'number', 'number', 'number', 'text' }
function View.SortValue(row, column)
    if column == 1 then return string.lower(tostring(ns.ItemName(row.itemID))) end
    if column == 2 then return row.required end
    if column == 3 then return row.bags end
    if column == 4 then return row.bank end
    if column == 5 then return row.missing end
    if column == 6 then
        local price = ns.AuctionScan and ns.AuctionScan.Price(row.itemID)
        return price and price.min or nil
    end
    local where = View.Where(row, ns.characterID or (UnitGUID and UnitGUID('player')))
    return string.lower((tostring(where):gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '')))
end
function View.Tie(a, b)
    local nameA, nameB = string.lower(tostring(ns.ItemName(a.itemID))), string.lower(tostring(ns.ItemName(b.itemID)))
    if nameA ~= nameB then return nameA < nameB end
    return a.itemID < b.itemID
end

-- One line that says whether the planned crafts can be done.
function View.Headline(plan)
    local Style = ns.Style
    local operations, counts = plan.operations, plan.counts
    if plan.unknown then
        return Style.Text(Style.gray, 'Some counts are n/a: open your bags and the bank once.')
    elseif plan.craftable and plan.craftable >= operations then
        if counts.bank > 0 then
            return Style.Text(Style.yellow, string.format('Enough for %d crafts, but %d %s in the bank.',
                operations, counts.bank, counts.bank == 1 and 'reagent is' or 'reagents are'))
        end
        return Style.Text(Style.green, string.format('Ready: everything for %d crafts is in your bags.', operations))
    elseif plan.craftable and plan.craftable > 0 then
        return Style.Text(Style.yellow, string.format('You can craft %d of %d planned.', plan.craftable, operations))
    end
    return Style.Text(Style.red, 'You cannot craft this yet.')
end

-- What the missing reagents would cost at the auction house, from the last scan: the amount and how many of the
-- missing reagents have a price. nil when nothing missing could be priced.
function View.AuctionCost(plan)
    if not ns.AuctionScan then return nil end
    local total, priced, missing = 0, 0, 0
    for _, row in ipairs(plan.rows) do
        if row.missing > 0 then
            missing = missing + 1
            local price = ns.AuctionScan.Price(row.itemID)
            if price then total, priced = total + price.min * row.missing, priced + 1 end
        end
    end
    if priced == 0 then return nil end
    return total, priced, missing
end

function View.CountsLine(plan)
    local Style = ns.Style
    local counts = plan.counts
    local line = Style.Text(Style.red, 'Missing ' .. counts.missing) .. '   ' .. Style.Text(Style.yellow, 'In bank ' .. counts.bank)
        .. '   ' .. Style.Text(Style.green, 'Ready ' .. counts.ready)
        .. (counts.unknown > 0 and ('   ' .. Style.Text(Style.gray, 'n/a ' .. counts.unknown)) or '')
    local total, priced, missing = View.AuctionCost(plan)
    if total then
        line = line .. '   ' .. Style.Label('Missing at auction: ') .. ns.Economy.Coin(total)
            .. (priced < missing and Style.Text(Style.gray, string.format(' (%d of %d priced)', priced, missing)) or '')
    end
    local vendor = View.VendorLine(plan)
    if vendor then line = line .. '   ' .. vendor end
    return line
end

-- What to buy from a vendor for the planned crafts, when the goods a vendor sells are what is missing: the crafts are
-- capped by the other materials (counted as the window counts them), and every short reagent must be vendor-sold.
function View.VendorLine(plan)
    local V = ns.VendorReady
    if not V or not plan or plan.error or plan.unknown or not plan.rows or #plan.rows == 0 then return nil end
    local side = V.Side()
    local limit, sold = math.huge, {}
    for _, row in ipairs(plan.rows) do
        sold[row.itemID] = V.Sold(row.itemID, side)
        if not sold[row.itemID] then limit = math.min(limit, math.floor(row.available / row.perOperation)) end
    end
    local crafts = math.min(plan.operations, limit)
    if crafts < 1 then return nil end
    local Style, parts, total, estimated = ns.Style, {}, 0, false
    for _, row in ipairs(plan.rows) do
        local need = math.max(0, crafts * row.perOperation - row.available)
        if need > 0 then
            local item = sold[row.itemID]
            if not item then return nil end
            if total and item.unit then total = total + need * item.unit else total = nil end
            if item.source == 'classic' then estimated = true end
            parts[#parts + 1] = Style.Value((ns.ItemName and ns.ItemName(row.itemID) or ('Item ' .. row.itemID)) .. ' x' .. need)
        end
    end
    if #parts == 0 then return nil end
    local line = Style.Label('Buy from vendor: ') .. table.concat(parts, Style.Label(', '))
    if total then
        line = line .. Style.Label(' for ') .. ns.Economy.Coin(math.floor(total + 0.5)) .. (estimated and Style.Label(' (estimate)') or '')
    end
    if crafts < plan.operations then
        line = line .. Style.Label(' (only ') .. Style.Value(crafts) .. Style.Label(' crafts possible with your other materials)')
    end
    return line
end

-- The auction column: the lowest buyout each from the last scan.
function View.AuctionText(itemID)
    local price = ns.AuctionScan and ns.AuctionScan.Price(itemID)
    if not price then return ns.Style.Text(ns.Style.gray, 'n/a') end
    return ns.Economy.Coin(price.min)
end

-- The last column: what to do about this reagent. A merchant that was seen selling it is named when it is the
-- cheapest known way to buy it (or the only one); otherwise the best observed source; otherwise the auction house
-- when a price is known.
function View.Where(row, character)
    local Style = ns.Style
    if row.state == 'ready' then return Style.Text(Style.green, 'Ready') end
    if row.state == 'bank' then
        return Style.Text(Style.yellow, string.format('In the bank: take %d', row.fromBank))
    end
    if row.state == 'unknown' then return Style.Text(Style.gray, 'Count n/a') end
    local vendor = ns.NpcSources and ns.NpcSources.VendorsFor(row.itemID)[1]
    local _, cheapest = ns.Economy.UnitCost(row.itemID)
    if vendor and cheapest ~= 'auction' then
        return string.format('Buy %s: %s%s', ns.NpcSources.UnitPriceText(vendor), vendor.name,
            vendor.zone and (', ' .. vendor.zone) or '')
    end
    local evidence = ns.Crafting.Evidence(row.itemID, character)
    local source = evidence.rates[1]
    if source then
        return string.format('%s (%d of %d samples)', ns.Reports.Source(source), source.hits, source.trials)
    elseif evidence.spots[1] then
        return 'Seen in ' .. ns.Reports.Zone(evidence.spots[1].mapID)
    end
    if cheapest == 'auction' then return 'Buy at the auction house' end
    return Style.Text(Style.gray, 'No recorded source')
end

-- Three lines about the product of the recipe: what it is and where one sells for more, its prices, and what the
-- craft earns.
function View.ProductLines(plan)
    local Style = ns.Style
    local product = ns.Economy.Product(plan)
    if not product then return '', '', '' end
    local Coin = ns.Economy.Coin
    local count = product.quantity
    local head = 'Makes ' .. ns.ItemName(product.itemID)
    if count ~= 1 then
        head = head .. string.format(' x%s', count == math.floor(count) and count or string.format('%.1f', count))
    end
    if product.best then
        head = head .. '     ' .. Style.Text(Style.gold, 'Sells better to the ' .. (product.best == 'auction' and 'auction house' or 'vendor'))
        if product.auction and product.vendor then
            local other = product.best == 'auction' and product.vendor or product.auction.net
            if other > 0 then
                head = head .. Style.Text(Style.gray, string.format(' (%.1fx the other)', product.unitValue / other))
            end
        end
    end
    local parts = {}
    if product.auction then
        local n = product.auction.n or 0
        local count = string.format('%d %s', n, n == 1 and 'auction' or 'auctions')
        if ns.Profit.Thin(product, ns.ProfitBrowser and ns.ProfitBrowser.THIN or 3) then
            count = Style.Text(Style.orange, count .. ', thin market')   -- one odd offer sets the lowest buyout
        end
        parts[#parts + 1] = string.format('Auction %s each (%s, %s after the %d%% fee)', Coin(product.auction.min), count,
            Coin(product.auction.net), math.floor(ns.Economy.CUT * 100 + 0.5))
    else
        parts[#parts + 1] = Style.Text(Style.gray, 'No auction price')
    end
    parts[#parts + 1] = product.vendor and ('Vendor pays ' .. Coin(product.vendor)) or Style.Text(Style.gray, 'Vendor price n/a')
    local profit
    if product.profit then
        local good = product.profit >= 0
        local paint = good and Style.green or Style.red
        profit = string.format('Materials %s per craft (cheapest known prices)     Profit per craft: %s',
            Coin(product.materials), Style.Text(paint, (good and '+' or '-') .. Coin(math.abs(product.profit))))
        if plan.operations > 1 then
            local total = product.profit * plan.operations
            profit = profit .. string.format('     x%d crafts: %s', plan.operations,
                Style.Text(paint, (total >= 0 and '+' or '-') .. Coin(math.abs(total))))
        end
    elseif not product.unitValue then
        profit = Style.Text(Style.gray, ns.AuctionScan and 'Scan the auction house to see what this craft is worth.'
            or 'Auction prices need the Auction house module to show what this craft is worth.')
    elseif product.partial then
        profit = Style.Text(Style.gray, 'Only part of the recipe can be priced, so no profit is shown.')
    else
        profit = Style.Text(Style.gray, string.format('Materials %s and %d unpriced %s: no profit shown.', Coin(product.materials),
            product.unpriced, product.unpriced == 1 and 'reagent' or 'reagents'))
    end
    return head, table.concat(parts, '     '), profit
end

local function setOperations(w, value)
    value = tonumber(value)
    if not value then value = w.operations end
    w.operations = math.min(1000000, math.max(1, math.floor(value)))
    w.offset = 0
    View.Refresh()
end

function View.Refresh()
    local w = View.window
    if not w or not w:IsShown() then return end
    local plan = ns.Crafting.Plan(w.recipeID, w.operations)
    w.plan = plan
    w.TitleText:SetText('Titan Gathered Forever Recipe reagents' .. (plan.name and (': ' .. plan.name) or ''))
    if not (w.operationsBox.HasFocus and w.operationsBox:HasFocus()) then w.operationsBox:SetText(tostring(w.operations)) end
    local head, prices, profit = '', '', ''
    if not plan.error then head, prices, profit = View.ProductLines(plan) end
    w.product:SetText(head); w.prices:SetText(prices); w.profit:SetText(profit)
    if plan.error then
        w.sorted = {}
        w.summary:SetText(plan.error)
        w.counts:SetText('')
        w.note:SetText('Use /tgf recipe <recipeID> [operations], or select a supported profession recipe.')
        w.scope:SetText('')
    else
        w.sorted = View.Sorted(plan.rows)
        if w.sorter then w.sorter.Apply(w.sorted, View.SortValue, View.Tie) end
        w.summary:SetText(View.Headline(plan))
        w.counts:SetText(View.CountsLine(plan))
        w.scope:SetText(ns.Style.Label('Counting: ') .. ns.Style.Value(plan.scope))
        local bits = {}
        if plan.craftable then
            bits[#bits + 1] = string.format('Material limit: %d crafts%s.', plan.craftable, plan.cached and ' (cached estimate)' or '')
        end
        if plan.learned == false then bits[#bits + 1] = 'Recipe not learned.' end
        if plan.bankObservedAt then
            bits[#bits + 1] = 'Bank observed ' .. ns.Style.Date(date and date('%Y-%m-%d %H:%M', plan.bankObservedAt) or tostring(plan.bankObservedAt)) .. '.'
        end
        bits[#bits + 1] = 'Bank counts: Display menu > Show bank counts. Materials only: skill, tools and cooldowns are not checked; optional reagents are excluded.'
        if #plan.issues > 0 then bits[#bits + 1] = 'Rows below are partial.' end
        w.note:SetText(table.concat(bits, ' '))
    end
    local last = math.max(0, #w.sorted - ROWS)
    w.offset = math.min(last, math.max(0, math.floor(w.offset + 0.5)))
    w.pageText:SetText(#w.sorted == 0 and 'Click a reagent for observed sources'
        or string.format('Showing %d-%d of %d reagents. Click a reagent for observed sources.', w.offset + 1,
            math.min(#w.sorted, w.offset + ROWS), #w.sorted))
    ns.Nav.SyncScrollbar(w.slider, w.offset, last)
    -- The window is as tall as its list: a short recipe does not leave a big empty area.
    local visible = math.min(ROWS, math.max(MIN_ROWS, #w.sorted))
    w:SetHeight(TOP + visible * ROW_HEIGHT + 40)
    w.slider:SetHeight(visible * ROW_HEIGHT)
    w.pageText:ClearAllPoints()
    w.pageText:SetPoint('TOPLEFT', w, 'TOPLEFT', 15, -(TOP + visible * ROW_HEIGHT + 10))
    local character = ns.characterID or UnitGUID('player')
    for index, row in ipairs(w.rows) do
        local data = w.sorted[w.offset + index]
        row.data = data
        if data then
            local paint = color(data.state)
            row:Show()
            row.name:SetText(ns.Style.ItemIcon(data.itemID) .. ns.Style.Text(paint, ns.ItemName(data.itemID)))
            row.need:SetText(tostring(data.required))
            row.bags:SetText(tostring(data.bags))
            row.bank:SetText(data.bank and tostring(data.bank) or ns.Style.Text(ns.Style.gray, 'n/a'))
            row.missing:SetText(data.missing > 0 and ns.Style.Text(ns.Style.red, tostring(data.missing)) or '-')
            row.auction:SetText(View.AuctionText(data.itemID))
            row.where:SetText(View.Where(data, character))
        else
            row:Hide()
        end
    end
end

function View.Show(recipeID, operations)
    local w = View.window
    if not w then
        local name = 'TitanGatheredForeverRecipeWindow'
        w = CreateFrame('Frame', name, UIParent, 'BasicFrameTemplateWithInset')
        View.window = w
        if UISpecialFrames then table.insert(UISpecialFrames, name) end
        w.rows = {}
        w:SetSize(845, TOP + MIN_ROWS * ROW_HEIGHT + 40)
        w:SetPoint('CENTER', UIParent, 'CENTER', 0, 0)
        w:SetClampedToScreen(true); w:SetMovable(true); w:EnableMouse(true); w:RegisterForDrag('LeftButton')
        ns.Nav.Draggable(w, 'recipe')
        w.summary = text(w, 'GameFontHighlight', 15, -35, ROW_WIDTH)
        w.counts = text(w, 'GameFontHighlightSmall', 15, -56, ROW_WIDTH)
        w.product = text(w, 'GameFontNormal', 15, -78, ROW_WIDTH)
        w.prices = text(w, 'GameFontHighlightSmall', 15, -96, ROW_WIDTH)
        w.profit = text(w, 'GameFontHighlightSmall', 15, -112, ROW_WIDTH)
        text(w, 'GameFontNormal', 15, -140, 60):SetText('Crafts')
        button(w, '-', 75, -135, 26, function()
            setOperations(w, w.operations - (IsShiftKeyDown and IsShiftKeyDown() and 5 or 1))
        end)
        local box = CreateFrame('EditBox', nil, w, 'InputBoxTemplate')
        w.operationsBox = box
        box:SetSize(60, 22); box:SetPoint('TOPLEFT', w, 'TOPLEFT', 112, -135); box:SetAutoFocus(false)
        box:SetNumeric(true); box:SetMaxLetters(7)
        box:SetScript('OnEnterPressed', function(self) self:ClearFocus(); setOperations(w, self:GetText()) end)
        box:SetScript('OnEscapePressed', function(self) self:ClearFocus(); self:SetText(tostring(w.operations)) end)
        button(w, '+', 178, -135, 26, function()
            setOperations(w, w.operations + (IsShiftKeyDown and IsShiftKeyDown() and 5 or 1))
        end)
        w.scope = text(w, 'GameFontNormalSmall', 225, -140, 220)
        button(w, 'Refresh', 460, -135, 90, function()
            if ns.ScheduleRefresh then ns.ScheduleRefresh() end
            View.Refresh()
        end)
        w.note = text(w, 'GameFontNormalSmall', 15, -165, ROW_WIDTH)
        local header = CreateFrame('Frame', nil, w)
        header:SetSize(ROW_WIDTH, 20); header:SetPoint('TOPLEFT', w, 'TOPLEFT', 15, -(TOP - 20))
        local headCells = {}
        for index, column in ipairs(columns) do
            headCells[index] = text(header, 'GameFontNormalSmall', column[2], 0, column[3])
            headCells[index]:SetText(column[1])
        end
        if ns.ColumnSort then
            w.sorter = ns.ColumnSort.Attach({ parent = header, cells = headCells, kinds = KINDS, key = 'crafting',
                onChange = function() w.offset = 0; View.Refresh() end })
        end
        for index = 1, ROWS do
            local row = CreateFrame('Button', nil, w)
            w.rows[index] = row
            row:SetSize(ROW_WIDTH, ROW_HEIGHT)
            row:SetPoint('TOPLEFT', w, 'TOPLEFT', 15, -TOP - (index - 1) * ROW_HEIGHT)
            row.name = text(row, 'GameFontNormal', columns[1][2], -4, columns[1][3])
            row.need = text(row, 'GameFontHighlightSmall', columns[2][2], -5, columns[2][3])
            row.bags = text(row, 'GameFontHighlightSmall', columns[3][2], -5, columns[3][3])
            row.bank = text(row, 'GameFontHighlightSmall', columns[4][2], -5, columns[4][3])
            row.missing = text(row, 'GameFontHighlightSmall', columns[5][2], -5, columns[5][3])
            row.auction = text(row, 'GameFontHighlightSmall', columns[6][2], -5, columns[6][3])
            row.where = text(row, 'GameFontHighlightSmall', columns[7][2], -5, columns[7][3])
            row.where:SetWordWrap(false)
            row:SetScript('OnClick', function(self)
                if self.data then ns.Reports.ItemSources(self, self.data.itemID, ns.characterID or UnitGUID('player')) end
            end)
            row:SetScript('OnEnter', function(self)
                if self.data then
                    GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
                    GameTooltip:SetItemByID(self.data.itemID)
                    GameTooltip:Show()
                end
            end)
            row:SetScript('OnLeave', function() GameTooltip:Hide() end)
        end
        local function scrollTo(offset) w.offset = offset; View.Refresh() end
        w.slider = ns.Nav.Scrollbar(w, 15 + ROW_WIDTH + 8, -TOP, ROWS * ROW_HEIGHT, scrollTo,
            function(delta) scrollTo(w.offset - delta * WHEEL_STEP) end)
        w:EnableMouseWheel(true)
        w:SetScript('OnMouseWheel', function(_, delta) scrollTo(w.offset - delta * WHEEL_STEP) end)
        w.pageText = text(w, 'GameFontNormalSmall', 15, -(TOP + MIN_ROWS * ROW_HEIGHT + 10), ROW_WIDTH)
    end
    w.recipeID, w.operations, w.offset = recipeID, operations or 1, 0
    ns.Crafting.Select({ recipeID = recipeID })
    w:Show()
    if w.Raise then w:Raise() end   -- above the tab window that may have opened it
    View.Refresh()
end

-- Opens the window, or closes it when it already shows this recipe (the button of the profession window works like the
-- minimap button). A window that shows another recipe is switched to this one.
function View.Toggle(recipeID, operations)
    local w = View.window
    if w and w:IsShown() and w.recipeID == recipeID then
        w:Hide()
    else
        View.Show(recipeID, operations)
    end
end
