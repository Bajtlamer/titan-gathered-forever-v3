local ns = TitanGatheredForever or select(2, ...)
local Gear = ns.EquipAssistant
local Client, Style, Live = Gear.Client, ns.Style, Gear.Live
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

local armorChoices = {
    { label = 'Match equipped type', value = 'match' },
    { label = 'Any usable type', value = 'any' },
}
for _, kind in ipairs(Gear.armorKinds) do armorChoices[#armorChoices + 1] = { label = kind, value = kind } end

local function selectedArmor()
    local saved = ns.settings and ns.settings.equipAssistantArmor
    for _, choice in ipairs(armorChoices) do if choice.value == saved then return saved end end
    return 'match'
end

local function formattedGains(row)
    if row.stat then
        for _, stat in ipairs(Gear.stats) do
            if stat.value == row.stat then
                return Style.Value(row.before .. ' to ' .. row.after .. ' ' .. stat.label)
                    .. ' ' .. Style.Text(Style.green, '+' .. row.gain)
            end
        end
    end
    local parts = {}
    for _, stat in ipairs(Gear.stats) do
        if row.delta[stat.value] > 0 then parts[#parts + 1] = '+' .. row.delta[stat.value] .. ' ' .. stat.label end
    end
    return Style.Text(Style.green, table.concat(parts, ', '))
end

local function currentSnapshot()
    local snapshot = Live and Live.snapshot
    if view and view.mode == 'stat' and snapshot and snapshot.slot == selectedSlot
        and (not Gear.IsArmorSlot(selectedSlot) or snapshot.armorChoice == selectedArmor()) then return snapshot end
    return Gear.snapshot
end

local function footer()
    local liveStatus = Live and Live.Status()
    if liveStatus then return Style.Label(liveStatus) end
    local snapshot = currentSnapshot()
    local scan = ns.AuctionScan.instance
    local progress = scan and scan:Describe()
    if progress and (not snapshot or snapshot.source ~= 'live') then return Style.Label(progress) end
    if not snapshot then
        return Style.Label('Choose a slot and use Search live, or use Scan prices to search every slot.')
    end
    local age = math.max(0, math.floor((time() - snapshot.at) / 60))
    local note = Style.Label(snapshot.source == 'live' and 'Live search at ' or 'Scanned ')
        .. Style.Date(date('%Y-%m-%d %H:%M', snapshot.at))
        .. Style.Label('  |  Age ') .. Style.Value(age) .. Style.Label(' min')
    if snapshot.partial or snapshot.more then note = note .. Style.Label('  |  Partial results') end
    if snapshot.maxLevel then note = note .. Style.Label('  |  Max level ') .. Style.Value(snapshot.maxLevel) end
    if comparison then
        return note .. Style.Label('  |  Comparing gear: ') .. Style.Value(comparison.percent .. '%')
            .. Style.Label(' (') .. Style.Value(comparison.done) .. Style.Label(' of ')
            .. Style.Value(comparison.total) .. Style.Label(' variants)')
    end
    local diagnostics = snapshot.diagnostics
    if diagnostics then
        note = note .. Style.Label('  |  Groups ') .. Style.Value(diagnostics.checked .. '/' .. diagnostics.groups)
            .. Style.Label('  |  Variants ') .. Style.Value(diagnostics.variants)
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
    local snapshot = currentSnapshot()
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
    local armorChoice = stat and selectedArmor() or 'match'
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
                -- The live Buy search already asked the client for usable items. Test required level and the actual
                -- replacement again below. IsUsableItem is still needed for the unfiltered full scan.
                item.usable = snapshot.nativeUsable or Client.Usable(listing.link)
                local row, unknown = Gear.Evaluate(item, equipped, character, stat, slot, listing.price, listing.required, armorChoice)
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
    if view and view.window and view.window:IsShown() then
        view.window.footer:SetText(footer())
        local button = view.window.liveButton
        if button then button:SetText((Live.active or Live.autoContinue) and 'Cancel search' or 'Search live') end
        local more = view.window.moreButton
        if more then more:SetShown(view.mode == 'stat' and not Live.autoContinue and Live.CanContinue(selectedSlot, selectedStat(), selectedArmor()) == true) end
    end
end

function Gear.LiveChanged(snapshot)
    if snapshot then Gear.Refresh() end
    Gear.RefreshStatus()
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
    if Live and (Live.active or Live.autoContinue) then Live.Cancel() end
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
    if row.item.armor then Style.Note(tip, Style.Label('Armor type: ') .. Style.Value(row.item.armor)) end
    Style.Note(tip, Style.Label('Stat change: ') .. formattedGains(row))
    Style.Note(tip, Style.Label('Scanned buyout: ') .. ns.Economy.Coin(row.price))
end

local function rowCells(row)
    return {
        Gear.slots[row.slot], row.item.name, row.current.name, row.item.armor or '', formattedGains(row),
        row.required, row.item.level, ns.Economy.Coin(row.price),
    }
end

local function sortValue(row, column)
    if column == 1 then return row.slot end
    if column == 2 then return row.item.name end
    if column == 3 then return row.current.name end
    if column == 4 then return row.item.armor end
    if column == 5 then return row.gain end
    if column == 6 then return row.required end
    if column == 7 then return row.item.level end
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
        value = value, label = label, note = note, sortKey = 'equipAssistantBuyout' .. value,
        default = { column = 8, descending = false },
        columns = {
            {'Slot', 0, 70, 'number'}, {'Auction item', 71, 174, 'text'}, {'Equipped item', 246, 165, 'text'},
            {'Type', 412, 60, 'text'}, {'Stat gain', 473, 196, 'number'}, {'Req. level', 670, 65, 'number'},
            {'Item level', 736, 64, 'number'}, {'Buyout', 802, 107, 'number'},
        },
        rows = function(active)
            local current, snapshot = active.Current(), currentSnapshot()
            if comparison then current.empty = 'Comparing gear from the available listings.'
            elseif not snapshot then current.empty = 'Select one slot and use Search live, or use Scan prices.'
            elseif snapshot.diagnostics and snapshot.diagnostics.browse == 0 then
                current.empty = 'The Auction House returned no item groups for this slot.'
            elseif snapshot.diagnostics and snapshot.diagnostics.groups == 0 then
                current.empty = 'No item groups match this slot and character level.'
            elseif snapshot.diagnostics and snapshot.diagnostics.variants == 0 then
                current.empty = 'The Auction House returned no readable buyout links for this search.'
            elseif snapshot.more then current.empty = 'No confirmed upgrades in the listings checked so far.'
            elseif pending > 0 or snapshot.partial then current.empty = 'No confirmed upgrades in the readable listings.'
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
                  get = selectedStat, set = function(value) ns.settings.equipAssistantStat = value; Gear.Refresh(); Gear.RefreshStatus() end },
                { width = 115, modes = { stat = true }, options = function() return slotChoices end,
                  get = function() return selectedSlot end, set = function(value)
                      if Live then Live.Cancel() end
                      selectedSlot = value
                      Gear.Refresh()
                      Gear.RefreshStatus()
                  end },
                { width = 155, modes = { stat = true }, options = function() return armorChoices end,
                  get = selectedArmor, set = function(value)
                      if Live then Live.Cancel() end
                      ns.settings.equipAssistantArmor = value
                      Gear.Refresh()
                      Gear.RefreshStatus()
                  end },
            },
            modes = {
                mode('stat', 'One stat', 'Find equipable gear that increases the selected stat over your equipped gear.'),
                mode('all', 'All gear', 'Find direct-stat upgrades that improve at least one tracked stat and preserve the others.'),
            },
        }
        local setMode = view.SetMode
        view.SetMode = function(value)
            if Live then Live.Cancel() end
            if value == 'all' then selectedSlot = false end
            setMode(value)
            Gear.Refresh()
            Gear.RefreshStatus()
        end
    end
    view.Show()
    if Live and not view.window.liveButton then
        local button = CreateFrame('Button', nil, view.window, 'UIPanelButtonTemplate')
        view.window.liveButton = button
        button:SetSize(135, 22)
        button:SetPoint('TOPRIGHT', view.window, 'TOPRIGHT', -20, -35)
        button:SetScript('OnClick', function()
            if Live.active or Live.autoContinue then Live.Cancel('Live search cancelled.'); return end
            if view.mode ~= 'stat' or not selectedSlot then
                Live.Cancel('Choose One stat and a specific slot to search live.')
                return
            end
            local scan = ns.AuctionScan.instance
            if scan and scan.scanning then Live.Cancel('Wait for the current full scan to finish.'); return end
            Live.Start(selectedSlot, selectedStat(), selectedArmor())
        end)
        local more = CreateFrame('Button', nil, view.window, 'UIPanelButtonTemplate')
        view.window.moreButton = more
        more:SetSize(135, 22)
        more:SetPoint('RIGHT', button, 'LEFT', -8, 0)
        more:SetText('Search more')
        more:SetScript('OnClick', function() Live.More(selectedSlot, selectedStat(), selectedArmor()) end)
        view.window:HookScript('OnHide', function() if Live.active or Live.autoContinue then Live.Cancel() end end)
    end
    Gear.Refresh()
    Gear.RefreshStatus()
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
            hooksecurefunc(auction, 'SetDisplayMode', function()
                local buy = onBuyTab(auction)
                button:SetShown(buy)
                if not buy and Live and (Live.active or Live.autoContinue) then Live.Cancel() end
            end)
            for _, method in ipairs({ 'SendBrowseQueryInternal', 'QueryItem', 'QueryAll' }) do
                if auction[method] then
                    hooksecurefunc(auction, method, function()
                        if Live and (Live.active or Live.autoContinue) then Live.Cancel('Live search stopped when you used the native Auction House.') end
                    end)
                end
            end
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
        if Live then Live.OnEvent(event, itemID) end
        if event == 'AUCTION_HOUSE_SHOW' then
            attach()
            C_Timer.After(0, attach)
        elseif event == 'AUCTION_HOUSE_CLOSED' then
            generation = generation + 1
            comparison = nil
            if view and view.window then view.window:Hide() end
        elseif event == 'ITEM_DATA_LOAD_RESULT' or event == 'PLAYER_EQUIPMENT_CHANGED'
            or event == 'PLAYER_LEVEL_UP' or event == 'SKILL_LINES_CHANGED' then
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
        'PLAYER_LEVEL_UP', 'SKILL_LINES_CHANGED', 'ITEM_DATA_LOAD_RESULT', 'AUCTION_HOUSE_BROWSE_RESULTS_UPDATED',
        'AUCTION_HOUSE_BROWSE_RESULTS_ADDED', 'AUCTION_HOUSE_BROWSE_FAILURE', 'ITEM_SEARCH_RESULTS_UPDATED',
        'ITEM_SEARCH_RESULTS_ADDED', 'AUCTION_HOUSE_NEW_RESULTS_RECEIVED' }) do frame:RegisterEvent(event) end
end
