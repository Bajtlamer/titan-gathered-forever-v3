local ns = TitanGatheredForever or select(2, ...)
local Gear = ns.EquipAssistant
local Client, Style = Gear.Client, ns.Style
local view
local results, itemCache, requested = {}, {}, {}
local selectedSlot, generation, pending = false, 0, 0
local comparison
local slotChoices = { { label = 'All slots', value = false } }
for slot = 1, 18 do
    if Gear.slots[slot] then slotChoices[#slotChoices + 1] = { label = Gear.slots[slot], value = slot } end
end

local function selectedStat()
    local saved = ns.settings and ns.settings.equipAssistantStat
    for _, stat in ipairs(Gear.stats) do if stat.value == saved then return stat.value end end
    return Gear.stats[1].value
end

local function formattedGains(row)
    if row.stat then
        return Style.Value(row.before .. ' to ' .. row.after) .. ' ' .. Style.Text(Style.green, '+' .. row.gain)
    end
    local parts = {}
    for _, stat in ipairs(Gear.stats) do
        if row.delta[stat.value] > 0 then parts[#parts + 1] = '+' .. row.delta[stat.value] .. ' ' .. stat.label end
    end
    return Style.Text(Style.green, table.concat(parts, ', '))
end

local function footer()
    local scan = ns.AuctionScan.instance
    local progress = scan and scan:Describe()
    if progress then return Style.Label(progress) end
    if not Gear.snapshot then
        return Style.Label('Use Scan prices at the Auction House to build a gear snapshot.')
    end
    local age = math.max(0, math.floor((time() - Gear.snapshot.at) / 60))
    local note = Style.Label('Scanned ') .. Style.Date(date('%Y-%m-%d %H:%M', Gear.snapshot.at))
        .. Style.Label('  |  Age ') .. Style.Value(age) .. Style.Label(' min')
    if comparison then
        return note .. Style.Label('  |  Comparing gear: ') .. Style.Value(comparison.percent .. '%')
            .. Style.Label(' (') .. Style.Value(comparison.done) .. Style.Label(' of ')
            .. Style.Value(comparison.total) .. Style.Label(' variants)')
    end
    if pending > 0 then
        note = note .. Style.Label('  |  Unavailable or unreadable: ') .. Style.Value(pending)
    end
    if age >= 15 then note = note .. Style.Label('  |  Verify price in Buy') end
    return note
end

local function requestItem(itemID)
    if not requested[itemID] and C_Item and C_Item.RequestLoadItemDataByID then
        requested[itemID] = true
        pcall(C_Item.RequestLoadItemDataByID, itemID)
    end
end

function Gear.Refresh()
    if not (view and view.window and view.window:IsShown()) then return end
    generation = generation + 1
    local revision = generation
    local snapshot = Gear.snapshot
    local total = snapshot and #snapshot.listings or 0
    local progress = total > 0 and { done = 0, total = total, percent = 0 } or nil
    results, pending, comparison = {}, (snapshot and snapshot.missingLinks or 0), progress
    view.Refresh()
    if not progress then return end

    local stat
    if view.mode == 'stat' then stat = selectedStat() end
    local equipped, loading = Client.Equipped()
    for _, itemID in ipairs(loading) do requestItem(itemID) end
    local character = Client.Character(equipped)
    local slot = selectedSlot
    local index, matches, unavailable = 1, {}, snapshot.missingLinks
    local function step()
        if revision ~= generation or not view.window:IsShown() then return end
        local deadline = debugprofilestop and debugprofilestop() + 5
        local last = math.min(index + 49, total)
        while index <= last do
            local listing = snapshot.listings[index]
            local item = itemCache[listing.variant]
            if item == nil then
                item = Client.Item(listing.link)
                itemCache[listing.variant] = item
            end
            if item then
                item.usable = Client.Usable(listing.link)
                local row, unknown = Gear.Evaluate(item, equipped, character, stat, slot, listing.price)
                if row then row.stat = stat; matches[#matches + 1] = row end
                if unknown or item.usable == nil then unavailable = unavailable + 1 end
            elseif item == nil then
                unavailable = unavailable + 1
                requestItem(listing.itemID)
            end
            index = index + 1
            if deadline and debugprofilestop() >= deadline then break end
        end
        if index <= total then
            progress.done = index - 1
            local percent = math.floor(progress.done * 100 / total)
            if percent ~= progress.percent then
                progress.percent = percent
                Gear.RefreshStatus()
            end
            C_Timer.After(0, step)
            return
        end
        results, pending, comparison = matches, unavailable, nil
        view.Refresh()
        if progress.needsRefresh then
            C_Timer.After(0, function() if revision == generation then Gear.Refresh() end end)
        end
    end
    C_Timer.After(0, step)
end

function Gear.RefreshStatus()
    if view and view.window and view.window:IsShown() then view.window.footer:SetText(footer()) end
end

function Gear.Changed()
    itemCache, requested = {}, {}
    Gear.Refresh()
end

local function openListing(row)
    local auction = AuctionHouseFrame
    local mode = AuctionHouseFrameDisplayMode and AuctionHouseFrameDisplayMode.Buy
    local instance = ns.AuctionScan.instance
    local ready = instance and instance.api.Ready
    if not auction or not auction:IsShown() or not mode or not auction.SetDisplayMode or not auction.SetSearchText then
        ns.Print(Style.Label('Search in Buy for ') .. row.item.link)
        return
    end
    if instance and (instance.scanning or (ready and ready() ~= true)) then
        ns.Print(Style.Label('The Auction House is busy. Try again in a moment.'))
        return
    end
    auction:SetDisplayMode(mode)
    local categories = auction.GetCategoriesList and auction:GetCategoriesList()
    if categories and categories.SetSelectedCategory then categories:SetSelectedCategory(nil) end
    if auction:SetSearchText(row.item.name) then
        local search = auction.SearchBar and auction.SearchBar.SearchButton
        if search and search:IsEnabled() then search:Click()
        else ns.Print(Style.Label('Press Search in the Buy tab to see current listings.')) end
        view.window:Hide()
        ns.Print(Style.Label('Gear Upgrades listing: ') .. row.item.link .. '  ' .. ns.Economy.Coin(row.price))
    end
end

local function tooltip(tip, row)
    tip:SetHyperlink(row.item.link)
    Style.Note(tip, Style.Label('Replaces ') .. row.current.link)
    if row.extra then Style.Note(tip, Style.Label('Also removes ') .. row.extra.link) end
    Style.Note(tip, Style.Label('Stat change: ') .. formattedGains(row))
    Style.Note(tip, Style.Label('Scanned buyout: ') .. ns.Economy.Coin(row.price))
end

local function rowCells(row)
    return {
        Gear.slots[row.slot], row.item.name, row.current.name, formattedGains(row),
        row.item.required, row.item.level, ns.Economy.Coin(row.price),
    }
end

local function sortValue(row, column)
    if column == 1 then return row.slot end
    if column == 2 then return row.item.name end
    if column == 3 then return row.current.name end
    if column == 4 then return row.gain end
    if column == 5 then return row.item.required end
    if column == 6 then return row.item.level end
    return row.price
end

local function tie(a, b)
    if a.price ~= b.price then return a.price < b.price end
    if a.gain ~= b.gain then return a.gain > b.gain end
    if a.slot ~= b.slot then return a.slot < b.slot end
    return a.item.link < b.item.link
end

local function mode(value, label, note)
    return {
        value = value, label = label, note = note, sortKey = 'equipAssistant' .. value,
        default = value == 'stat' and { column = 4, descending = true } or { column = 1, descending = false },
        columns = {
            {'Slot', 0, 76, 'number'}, {'Auction item', 77, 188, 'text'}, {'Equipped item', 266, 176, 'text'},
            {'Stat gain', 443, 226, 'number'}, {'Req. level', 670, 65, 'number'},
            {'Item level', 736, 64, 'number'}, {'Buyout', 802, 107, 'number'},
        },
        rows = function(active)
            local current = active.Current()
            if comparison then current.empty = 'Comparing gear from the last scan.'
            elseif not Gear.snapshot then current.empty = 'Run Scan prices to look for gear upgrades.'
            elseif pending > 0 then current.empty = 'No confirmed upgrades in the readable listings.'
            else current.empty = 'No upgrades match the current filters.' end
            return results
        end,
        cells = rowCells, sortValue = sortValue, tie = tie,
        search = function(row) return (row.item.name .. ' ' .. row.current.name .. ' ' .. Gear.slots[row.slot]):lower() end,
        tooltip = tooltip, click = openListing, footer = footer, what = 'upgrades',
    }
end

function Gear.Open()
    local auction = AuctionHouseFrame
    if not auction or not auction:IsShown() then
        ns.Print(Style.Label('Open the Auction House first.'))
        return
    end
    if not view then
        view = ns.ListWindow.Create {
            id = 'equipAssistant', standalone = true, frameName = 'TitanGatheredForeverGearUpgrades', title = 'Gear Upgrades',
            filters = {
                { width = 115, modes = { stat = true }, options = function() return Gear.stats end,
                  get = selectedStat, set = function(value) ns.settings.equipAssistantStat = value; Gear.Refresh() end },
                { width = 115, modes = { stat = true }, options = function() return slotChoices end,
                  get = function() return selectedSlot end, set = function(value) selectedSlot = value; Gear.Refresh() end },
            },
            modes = {
                mode('stat', 'One stat', 'Find equipable gear that increases the selected stat over your equipped gear.'),
                mode('all', 'All gear', 'Find direct-stat upgrades that improve at least one tracked stat and preserve the others.'),
            },
        }
        local setMode = view.SetMode
        view.SetMode = function(value)
            if value == 'all' then selectedSlot = false end
            setMode(value)
            Gear.Refresh()
        end
    end
    view.Show()
    Gear.Refresh()
end

local function onBuyTab(auction)
    local mode = AuctionHouseFrameDisplayMode
    if mode and mode.Buy and auction.GetDisplayMode then
        local current = auction:GetDisplayMode()
        if current == nil then return true end
        return current == mode.Buy or (mode.ItemBuy ~= nil and current == mode.ItemBuy)
            or (mode.CommoditiesBuy ~= nil and current == mode.CommoditiesBuy)
    end
    local browse = auction.BrowseResultsFrame
    return not browse or browse:IsShown()
end

local function attach()
    local auction = AuctionHouseFrame
    if not auction then return end
    local button = Gear.button
    if not button then
        -- The Auction House itself owns the button so other pane artwork cannot cover it.
        button = CreateFrame('Button', nil, auction, 'UIPanelButtonTemplate')
        Gear.button = button
        button:SetSize(135, 22)
        button:SetPoint('BOTTOMRIGHT', auction, 'BOTTOMRIGHT', -12, 6)
        button:SetFrameLevel(auction:GetFrameLevel() + 15)
        button:SetText('Gear Upgrades')
        button:SetScript('OnClick', function()
            if view and view.window and view.window:IsShown() then view.window:Hide()
            else Gear.Open() end
        end)
        if hooksecurefunc and auction.SetDisplayMode then
            hooksecurefunc(auction, 'SetDisplayMode', function() button:SetShown(onBuyTab(auction)) end)
        end
    end
    button:SetShown(onBuyTab(auction))
end

function Gear.Initialize()
    if Gear.frame then return end
    local frame = CreateFrame('Frame')
    Gear.frame = frame
    local refreshQueued
    frame:SetScript('OnEvent', function(_, event, itemID)
        if event == 'AUCTION_HOUSE_SHOW' then
            attach()
            C_Timer.After(0, attach)
        elseif event == 'AUCTION_HOUSE_CLOSED' then
            generation = generation + 1
            comparison = nil
            if view and view.window then view.window:Hide() end
        else
            if event == 'ITEM_DATA_LOAD_RESULT' then
                if not ns.IsPublic(itemID) or requested[itemID] ~= true then return end
                requested[itemID] = 'answered'
                if comparison then comparison.needsRefresh = true; return end
            end
            if refreshQueued or not (view and view.window and view.window:IsShown()) then return end
            refreshQueued = true
            C_Timer.After(0.25, function()
                refreshQueued = false
                Gear.Refresh()
            end)
        end
    end)
    for _, event in ipairs({ 'AUCTION_HOUSE_SHOW', 'AUCTION_HOUSE_CLOSED', 'PLAYER_EQUIPMENT_CHANGED',
        'PLAYER_LEVEL_UP', 'SKILL_LINES_CHANGED', 'ITEM_DATA_LOAD_RESULT' }) do frame:RegisterEvent(event) end
end
