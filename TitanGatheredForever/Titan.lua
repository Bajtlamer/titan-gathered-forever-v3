local _, ns = ...
local Titan = { page = 1 }
ns.Titan = Titan

-- The orders of the material list. The groups (sections) stay together in every one of them; the order is inside a group.
Titan.SORTS = {
    { id = 'id', label = 'Item ID' },
    { id = 'name', label = 'Name' },
    { id = 'most', label = 'Most first' },
    { id = 'fewest', label = 'Fewest first' },
}

-- What the list shows for an item: the bags, and the bank when the bank counts are switched on.
local function shownCount(count)
    return (count.bags or 0) + (ns.settings.showBank and (count.bank or 0) or 0)
end

function Titan.Rows()
    local rows = {}
    for _, itemID in ipairs(ns.Catalog.List(ns.settings)) do
        local count = ns.inventory:Get(itemID)
        if ns.settings.showZero or (count.bags or 0) > 0 or (ns.settings.showBank and (count.bank or 0) > 0) then
            rows[#rows + 1] = { itemID = itemID, count = count,
                group = ns.Catalog.Group(ns.Items[itemID], ns.settings) }
        end
    end
    local mode = ns.settings.titanSort
    local function name(row) return string.lower(tostring(ns.ItemName(row.itemID) or '')) end
    table.sort(rows, function(a, b)
        if a.group ~= b.group then return a.group < b.group end
        if mode == 'most' or mode == 'fewest' then
            local first, second = shownCount(a.count), shownCount(b.count)
            if first ~= second then
                if mode == 'most' then return first > second end
                return first < second
            end
        end
        if mode == 'name' or mode == 'most' or mode == 'fewest' then
            local nameA, nameB = name(a), name(b)
            if nameA ~= nameB then return nameA < nameB end
        end
        return a.itemID < b.itemID
    end)
    return rows
end

-- The material list below the panel entry (Titan Panel or another data broker display). The same data is the My
-- materials tab of the main window.
function Titan.Show(owner)
    local tooltip = Titan.tooltip
    if not tooltip then
        tooltip = CreateFrame('GameTooltip', 'TitanGatheredForeverSummaryTooltip', UIParent, 'GameTooltipTemplate')
        Titan.tooltip = tooltip
    end
    Titan.owner = owner
    tooltip:SetOwner(owner, 'ANCHOR_NONE')
    if tooltip.SetPoint then tooltip:SetPoint('TOPLEFT', owner, 'BOTTOMLEFT', 0, 0) end
    tooltip:ClearLines()
    local skills = ns.Professions.Rows()
    if #skills > 0 then
        tooltip:AddLine(ns.Style.Text(ns.Style.gold, 'Learned professions'))
        for _, skill in ipairs(skills) do
            tooltip:AddDoubleLine(ns.Style.ProfessionIcon(skill.kind) .. ns.Style.Text(ns.Style.SkillColor(skill.rank, skill.maxRank), skill.name), ns.Style.Skill(skill.rank, skill.maxRank))
            if ns.RankHint then ns.RankHint.AddTooltipLine(tooltip, skill.kind) end
        end
        ns.Style.Separator(tooltip)
    end
    tooltip:AddLine(ns.Style.Text(ns.Style.gold, 'Material'))
    local rows = Titan.Rows()
    local limit = ns.settings.rowsPerPage
    local pages = math.max(1, math.ceil(#rows / limit))
    Titan.page = math.min(pages, math.max(1, Titan.page))
    local group
    for index = (Titan.page - 1) * limit + 1, math.min(#rows, Titan.page * limit) do
        local row = rows[index]
        if row.group ~= group then ns.Style.Section(tooltip, row.group); group = row.group end
        local c = row.count
        tooltip:AddDoubleLine(ns.Style.ItemLabel(row.itemID), ns.Tooltips.CountValues(c), 1, 1, 1, 1, 1, 1)
    end
    if #rows == 0 then tooltip:AddLine(ns.L.noItems, 1, 1, 1, true) end
    ns.Style.Separator(tooltip)
    local observation = ns.Tooltips.BankObservation(ns.inventory:Get(0))
    if observation then ns.Style.Note(tooltip, ns.Style.Text(ns.Style.gray, observation)) end
    if ns.inventory:Get(0).bagsState == 'cached' then
        ns.Style.Note(tooltip, ns.Style.Text(ns.Style.gray, 'Bag refresh incomplete; showing last observed counts.'))
    end
    if pages > 1 then ns.Style.Note(tooltip, ns.Style.Text(ns.Style.gray, string.format('Page %d/%d', Titan.page, pages))) end
    ns.Style.Note(tooltip, ns.Style.Text(ns.Style.gray, ns.L.hint))
    tooltip:Show()
end

function Titan.Hide()
    Titan.owner = nil
    if Titan.tooltip then Titan.tooltip:Hide() end
end

function Titan.Refresh()
    if not ns.inventory then return end
    if Titan.broker then
        Titan.broker.text = '- v' .. Titan.version
    end
    if Titan.owner then Titan.Show(Titan.owner) end
end

-- The entries that delete the saved spots of the map that is open (the list of the map menu and the standalone menu).
local function fillClearSpots(root, world)
    local mapID = world:GetMapID()
    root:CreateTitle(ns.Style.Text(ns.Style.gold, 'Clear saved Titan Gathered Forever spots'))
    if not ns.IsPublic(mapID) or type(mapID) ~= 'number' or mapID <= 0 then
        root:CreateTitle('No map selected.'); return
    end
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    local name = info and info.name or ('Map ' .. mapID)
    root:CreateTitle(name)
    ns.Style.MenuNote(root,'Only spots saved directly on this map are affected.')
    for _, category in ipairs(ns.Sources.Categories(true)) do
        local kind, label = category.id, category.label
        local count = ns.gathering:Count(mapID, kind)
        if count > 0 then
            local confirmation = root:CreateButton(string.format('Clear %s spots (%d)', label, count))
            confirmation:CreateTitle('Permanently delete these saved spots?')
            confirmation:CreateTitle(name)
            confirmation:CreateButton(string.format('Confirm: clear %d %s spots', count, label), function()
                if world:GetMapID() ~= mapID then
                    ns.Print('Map changed. Open Titan Gathered Forever spots again to choose the current map.'); return
                end
                if ns.observations then ns.observations:SuppressMap(mapID, kind) end
                local removed = ns.gathering:Clear(mapID, kind)
                ns.Map.Update(); ns.Minimap.Update()
                ns.Print(string.format('Cleared %d %s spots from %s.', removed, label, name))
            end)
        else
            root:CreateTitle(label .. ': 0 saved spots')
        end
    end
end

function Titan.ClearSpotsMenu(owner, world)
    if not ns.gathering then return end
    MenuUtil.CreateContextMenu(owner, function(_, root) fillClearSpots(root, world) end)
end

-- The menu of the world map: every setting that decides what the map shows, a switch each, and the deletion of the
-- saved spots at the end.
function Titan.MapMenu(owner, world)
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle(ns.Style.Text(ns.Style.gold, 'Map options'))
        local function redraw() ns.Map.Update(); ns.Minimap.Update() end
        local function switch(parent, label, key, after)
            parent:CreateCheckbox(label, function() return ns.settings[key] ~= false end, function()
                ns.settings[key] = ns.settings[key] == false
                local update = after or redraw
                update()
            end)
        end
        local function plain(parent, label, key, after)
            parent:CreateCheckbox(label, function() return ns.settings[key] end, function()
                ns.settings[key] = not ns.settings[key]
                local update = after or redraw
                update()
            end)
        end
        plain(root, 'Show gathering spots on the world map', 'showGatheringWorld', function() ns.UpdateGathering() end)
        plain(root, 'Show gathering spots on the minimap', 'showGatheringMinimap', function() ns.UpdateGathering() end)
        do
            local spots = root:CreateButton('Gathering professions')
            for _, category in ipairs(ns.Sources.Categories()) do
                local kind = category.id
                local key = ns.Sources.ToggleKey(kind)
                if key then plain(spots, category.label, key, function() ns.UpdateGathering() end)
                else
                    spots:CreateCheckbox(category.label, function() return ns.ProfessionSwitches.On('spots', kind) end,
                        function() ns.ProfessionSwitches.Set('spots', kind, not ns.ProfessionSwitches.On('spots', kind)); ns.UpdateGathering() end)
                end
            end
        end
        switch(root, 'Show profession trainers', 'mapTrainers')
        switch(root, 'Show recipe vendors', 'mapRecipeVendors')
        switch(root, 'Show repair vendors', 'mapRepairVendors')
        switch(root, 'Show weapon masters', 'mapWeaponMasters')
        switch(root, 'Show quests in progress', 'mapQuestGivers')
        switch(root, 'Show rare creatures', 'mapRareCreatures')
        switch(root, 'Show opened chests', 'mapChests')
        if ns.InstancePins then switch(root, 'Show dungeon and raid entrances', 'mapInstances') end
        local professions = root:CreateButton('Trainer and vendor professions')
        professions:SetScrollMode(300)
        for _, kind in ipairs(ns.NpcSources.InstalledKinds(ns.NpcSources.Kinds)) do
            local id = kind
            professions:CreateCheckbox(ns.NpcSources.Label(id), function() return ns.ProfessionSwitches.On('pins', id) end,
                function() ns.ProfessionSwitches.Set('pins', id, not ns.ProfessionSwitches.On('pins', id)); redraw() end)
        end
        plain(root, 'Flight points', 'flightPoints', function() ns.FlightPaths.Update() end)
        switch(root, 'Boat and zeppelin routes', 'transportRoutes', function() ns.Transport.Update() end)
        root:CreateButton('Icon appearance...', function() ns.IconConfig.Show() end)
        if ns.gathering then
            local clear = root:CreateButton('Clear saved spots')
            fillClearSpots(clear, world)
        end
    end)
end

-- Entries that other modules add to the menu (the minimap button and the Titan Panel entry share it): each is a
-- function(root) that creates its buttons. A failing extension never breaks the menu.
Titan.menuExtensions = {}
function Titan.AddMenuExtension(extend)
    if type(extend) == 'function' then Titan.menuExtensions[#Titan.menuExtensions + 1] = extend end
end

function Titan.Menu(owner)
    Titan.Hide()
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle(ns.Style.Text(ns.Style.gold, ns.L.title))
        if ns.Options and ns.Options.category then
            root:CreateButton('Options...', function() ns.Options.Open() end)
        end
        local display = root:CreateButton('Display')
        local function toggle(parent, label, key)
            parent:CreateCheckbox(label, function() return ns.settings[key] end, function()
                ns.settings[key] = not ns.settings[key]; ns.Sources.SettingsChanged(); Titan.page = 1; Titan.Refresh()
            end)
        end
        toggle(display, ns.L.showZero, 'showZero')
        toggle(display, ns.L.itemTooltips, 'itemTooltips')
        display:CreateCheckbox('Show bank counts', function() return ns.settings.showBank end, function()
            ns.settings.showBank = not ns.settings.showBank
            ns.inventory.bankCurrent = false
            Titan.page = 1
            ns.ScheduleRefresh()
            Titan.Refresh()
        end)
        display:CreateCheckbox('Show minimap button', function() return ns.settings.showMinimapButton ~= false end, function()
            ns.settings.showMinimapButton = ns.settings.showMinimapButton == false
            ns.MinimapButton.Update()
        end)
        -- the own buttons of other modules (Discovery), each with its own switch
        for _, extra in ipairs(ns.MinimapButton.Extras and ns.MinimapButton.Extras() or {}) do
            local key = extra.showKey
            display:CreateCheckbox(extra.menuLabel or ('Show ' .. extra.label .. ' minimap button'),
                function() return ns.settings[key] ~= false end, function()
                    ns.settings[key] = ns.settings[key] == false
                    ns.MinimapButton.Update()
                end)
        end
        display:CreateCheckbox('Let me move the profession and auction house windows', function() return ns.settings.moveBlizzard ~= false end, function()
            ns.settings.moveBlizzard = ns.settings.moveBlizzard == false
        end)
        display:CreateButton('Reset window positions', function()
            ns.Nav.ResetPositions()
            ns.Print('Window positions reset: the windows open in the middle of the screen again.')
        end)
        local sorting = display:CreateButton('Sort items')
        for _, mode in ipairs(Titan.SORTS) do
            sorting:CreateRadio(mode.label, function() return (ns.settings.titanSort or 'id') == mode.id end, function()
                ns.settings.titanSort = mode.id
                Titan.page = 1
                Titan.Refresh()
                ns.Print('Titan panel list order: ' .. mode.label .. '.')
            end)
        end
        display:CreateButton('Next summary page', function() ns.ChangeSummaryPage(1) end)
        display:CreateButton('Previous summary page', function() ns.ChangeSummaryPage(-1) end)
        local professions = root:CreateButton('Professions')
        professions:SetScrollMode(300)
        local learned = {}
        for _, skill in ipairs(ns.Professions.Rows()) do learned[skill.kind] = skill end
        local function moduleToggle(parent, module)
            local key = module.id
            local skill = learned[key]
            local label = ns.Style.Text(ns.Style.gold, module.label)
            if skill then label = label .. ' ' .. ns.Style.Skill(skill.rank, skill.maxRank) end
            local profession = ns.Catalog.professionKinds[key]
            parent:CreateCheckbox(label, function()
                if profession then return ns.ProfessionSwitches.On('module', key) end
                return ns.settings.categories[key] ~= false
            end, function()
                if profession then ns.ProfessionSwitches.Set('module', key, not ns.ProfessionSwitches.On('module', key))
                else ns.settings.categories[key] = ns.settings.categories[key] == false end
                ns.Catalog.Rebuild(ns.settings)
                ns.UpdateGathering()
                ns.Reports.Refresh()
                Titan.page = 1; Titan.Refresh()
            end)
        end
        local modules = ns.Catalog.Modules()
        for _, module in ipairs(modules) do
            if module.kind == 'profession' then moduleToggle(professions, module) end
        end
        local additional
        for _, module in ipairs(modules) do
            if module.kind ~= 'profession' and module.kind ~= 'quests' then
                if not additional then additional = root:CreateButton('Additional items') end
                moduleToggle(additional, module)
            end
        end
        if #modules == 0 then professions:CreateTitle('Enable a Gathered profession addon in the AddOns screen.') end
        root:CreateButton('Icon appearance...', function() ns.IconConfig.Show() end)
        local flights = root:CreateButton('Flight points')
        flights:CreateCheckbox('Show flight points', function() return ns.settings.flightPoints end, function()
            ns.settings.flightPoints = not ns.settings.flightPoints
            ns.FlightPaths.Update()
        end)
        local routes = root:CreateButton('Boat and zeppelin routes')
        routes:CreateCheckbox('Show routes on the map', function() return ns.settings.transportRoutes ~= false end, function()
            ns.settings.transportRoutes = ns.settings.transportRoutes == false
            ns.Transport.Update()
        end)
        local icons = routes:CreateButton('Dock icon')
        icons:CreateCheckbox('Game icons (boat, airship)', function() return ns.settings.transportIcon ~= 'anchor' end, function()
            ns.settings.transportIcon = 'game'
            ns.Transport.Update()
        end)
        icons:CreateCheckbox('Anchor', function() return ns.settings.transportIcon == 'anchor' end, function()
            ns.settings.transportIcon = 'anchor'
            ns.Transport.Update()
        end)
        local lines = routes:CreateButton('Line style')
        lines:CreateTitle('Thickness')
        lines:CreateCheckbox('Thin', function() return ns.settings.transportStyle ~= 'clear' end, function()
            ns.settings.transportStyle = 'thin'
            ns.Transport.Update()
        end)
        lines:CreateCheckbox('Clear', function() return ns.settings.transportStyle == 'clear' end, function()
            ns.settings.transportStyle = 'clear'
            ns.Transport.Update()
        end)
        lines:CreateTitle('Pattern')
        for _, pattern in ipairs({ 'dashed', 'dotted', 'solid' }) do
            lines:CreateCheckbox(pattern:sub(1, 1):upper() .. pattern:sub(2), function() return ns.settings.transportPattern == pattern end, function()
                ns.settings.transportPattern = pattern
                ns.Transport.Update()
            end)
        end
        local auction = root:CreateButton('Auction prices')
        if not ns.AuctionScan then
            auction:CreateTitle('Needs the Auction house module')
        else
            auction:CreateTitle(ns.AuctionScan.Status())
            auction:CreateButton('Scan now (the auction house must be open)', function() ns.AuctionScan.Run() end)
            auction:CreateCheckbox('Scan when the auction house opens (at most every 30 minutes)', function() return ns.settings.auctionAutoScan == true end, function()
                ns.settings.auctionAutoScan = ns.settings.auctionAutoScan ~= true
            end)
            auction:CreateCheckbox('Show auction prices in item tooltips', function() return ns.settings.auctionTooltips ~= false end, function()
                ns.settings.auctionTooltips = ns.settings.auctionTooltips == false
            end)
            auction:CreateCheckbox('Fill Buyout in the Sell tab (lowest price minus a percentage)', function() return ns.settings.auctionUndercutEnabled ~= false end, function()
                ns.settings.auctionUndercutEnabled = ns.settings.auctionUndercutEnabled == false
            end)
            auction:CreateButton('Clear scanned prices', function()
                ns.AuctionScan.Clear(); if ns.CraftingView then ns.CraftingView.Refresh() end
            end)
        end
        local npcs = root:CreateButton('Trainers, vendors and other pins')
        local function redrawNpcs() ns.Map.Update(); ns.Minimap.Update() end
        npcs:CreateCheckbox('Show profession trainers', function() return ns.settings.mapTrainers ~= false end, function()
            ns.settings.mapTrainers = ns.settings.mapTrainers == false; redrawNpcs()
        end)
        npcs:CreateCheckbox('Show recipe vendors', function() return ns.settings.mapRecipeVendors ~= false end, function()
            ns.settings.mapRecipeVendors = ns.settings.mapRecipeVendors == false; redrawNpcs()
        end)
        npcs:CreateCheckbox('Show repair vendors', function() return ns.settings.mapRepairVendors ~= false end, function()
            ns.settings.mapRepairVendors = ns.settings.mapRepairVendors == false; redrawNpcs()
        end)
        npcs:CreateCheckbox('Show weapon masters', function() return ns.settings.mapWeaponMasters ~= false end, function()
            ns.settings.mapWeaponMasters = ns.settings.mapWeaponMasters == false; redrawNpcs()
        end)
        npcs:CreateCheckbox('Show quests in progress', function() return ns.settings.mapQuestGivers ~= false end, function()
            ns.settings.mapQuestGivers = ns.settings.mapQuestGivers == false; redrawNpcs()
        end)
        npcs:CreateCheckbox('Show rare creatures', function() return ns.settings.mapRareCreatures ~= false end, function()
            ns.settings.mapRareCreatures = ns.settings.mapRareCreatures == false; redrawNpcs()
        end)
        npcs:CreateCheckbox('Show opened chests', function() return ns.settings.mapChests ~= false end, function()
            ns.settings.mapChests = ns.settings.mapChests == false; redrawNpcs()
        end)
        if ns.InstancePins then
            npcs:CreateCheckbox('Show dungeon and raid entrances', function() return ns.settings.mapInstances ~= false end, function()
                ns.settings.mapInstances = ns.settings.mapInstances == false; redrawNpcs()
            end)
        end
        local npcProfessions = npcs:CreateButton('Profession filter')
        npcProfessions:SetScrollMode(300)
        for _, kind in ipairs(ns.NpcSources.InstalledKinds(ns.NpcSources.Kinds)) do
            local id = kind
            npcProfessions:CreateCheckbox(ns.NpcSources.Label(id) .. ' pins', function() return ns.ProfessionSwitches.On('pins', id) end, function()
                ns.ProfessionSwitches.Set('pins', id, not ns.ProfessionSwitches.On('pins', id)); redrawNpcs()
            end)
        end
        npcs:CreateButton('Unlearned recipes...', function() ns.RecipeBrowser.Show() end)
        npcs:CreateButton('Trainers...', function() ns.TrainerBrowser.Show() end)
        local placement = npcs:CreateButton('Pin placement')
        placement:CreateButton('Find nearest trainer or vendor pin', function() ns.NpcNearest() end)
        placement:CreateCheckbox('Swap map axes (use if pins look mirrored)', function() return ns.settings.npcAxisSwap == true end, function()
            ns.NpcToggleAxes()
        end)
        local gathering = root:CreateButton('Gathering map')
        local function mapToggle(parent, label, key)
            parent:CreateCheckbox(label, function() return ns.settings[key] end, function()
                ns.settings[key] = not ns.settings[key]
                ns.UpdateGathering()
            end)
        end
        mapToggle(gathering, 'Show gathering spots on the world map', 'showGatheringWorld')
        mapToggle(gathering, 'Show gathering spots on the minimap', 'showGatheringMinimap')
        do
            local spots = gathering:CreateButton('Professions')
            for _, category in ipairs(ns.Sources.Categories()) do
                local kind = category.id
                local key = ns.Sources.ToggleKey(kind)
                if key then mapToggle(spots, category.label .. ' spots', key)
                else
                    spots:CreateCheckbox(category.label .. ' spots', function() return ns.ProfessionSwitches.On('spots', kind) end,
                        function() ns.ProfessionSwitches.Set('spots', kind, not ns.ProfessionSwitches.On('spots', kind)); ns.UpdateGathering() end)
                end
            end
            local materials = gathering:CreateButton('Map materials')
            for _, category in ipairs(ns.Sources.Categories()) do
                    local kind = category.id
                    if kind~='PvP'then
                    local resources = ns.Sources.Items(kind)
                    local menu = materials:CreateButton(category.label)
                    menu:SetScrollMode(300)
                    local function redraw() ns.Map.Update(); ns.Minimap.Update() end
                    menu:CreateButton('Show all materials', function()
                        for itemID in pairs(resources) do ns.Sources.SetMaterialVisible(itemID, true) end
                        redraw()
                    end)
                    menu:CreateButton('Hide all materials', function()
                        for itemID in pairs(resources) do ns.Sources.SetMaterialVisible(itemID, false) end
                        redraw()
                    end)
                    local ids = {}; for itemID in pairs(resources) do ids[#ids + 1] = itemID end
                    table.sort(ids)
                    for _, itemID in ipairs(ids) do
                        menu:CreateCheckbox(ns.Style.ItemName(itemID), function()
                            return ns.Sources.MaterialVisible(itemID)
                        end, function()
                            ns.Sources.SetMaterialVisible(itemID, not ns.Sources.MaterialVisible(itemID))
                            redraw()
                        end)
                    end
                    end
            end
        end
        local reports = root:CreateButton('History and sources')
        reports:CreateButton('PvP Board',function()ns.Reports.Show('pvp')end)
        reports:CreateButton('Lifetime materials', function() ns.Reports.Show('history') end)
        reports:CreateButton('Observed chances', function() ns.Reports.Show('chances') end)
        reports:CreateButton('Profession statistics', function() ns.ProfessionStats.Open() end)
        reports:CreateButton('Crafting profit', function() ns.ProfitBrowser.Show() end)
        reports:CreateButton('Economy', function() ns.Nav.Open('economy') end)
        reports:CreateButton('Kills', function() ns.Nav.Open('kills') end)
        if ns.QuestsView then reports:CreateButton('Quests', function() ns.Nav.Open('quests') end) end
        reports:CreateButton('Journal', function() ns.Nav.Open('journal') end)
        reports:CreateButton('Trends', function() ns.TrendsView.Show() end)
        if ns.InstancesView then reports:CreateButton('Instances', function() ns.InstancesView.Show() end) end
        if ns.GroupsView then reports:CreateButton('Groups', function() ns.OpenGroups() end) end
        reports:CreateButton('Reagent use estimates', function() ns.ProfessionStats.OpenView('materials') end)
        reports:CreateButton('Export statistics',function()ns.ExportView.Show()end)
        reports:CreateButton('Plan selected recipe reagents',function()
            if ns.Crafting.selectedID then ns.CraftingView.Show(ns.Crafting.selectedID,1)
            else ns.Print('Select a profession recipe or use /tgf recipe <recipeID> [operations].')end
        end)
        toggle(display, 'History in item tooltips', 'historyTooltips')
        for _, extend in ipairs(Titan.menuExtensions) do pcall(extend, root) end
        local diagnostics = root:CreateButton('Diagnostics')
        toggle(diagnostics, 'Debug mode', 'debugMode')
        ns.Style.MenuNote(diagnostics, 'Debug mode writes events to the debug log in the saved variables file. The file is written on /reload and logout.')
        toggle(diagnostics, 'Also show debug messages in chat', 'debugChat')
        diagnostics:CreateButton('Clear debug log', function()
            ns.DebugLog.Clear()
            ns.Print('Debug log cleared.')
        end)
        diagnostics:CreateButton('Refresh inventory', function() ns.ScheduleRefresh() end)
        diagnostics:CreateButton('Show status report', function() ns.ShowStatus(true) end)
        diagnostics:CreateButton('Show NPC recording log', function() ns.NpcObserver.PrintLog() end)
    end)
end

-- Titan Panel itself in the game's addon list: 'active' (loaded), 'disabled' (installed, switched off in the AddOns
-- list) or 'missing'. The panel entry below needs only the LibDataBroker library, which other addons (Bagnon and
-- others) bring too, so the entry existing does not mean Titan Panel is there.
function Titan.PanelState()
    local api = C_AddOns
    local loaded = api and api.IsAddOnLoaded or IsAddOnLoaded
    if loaded then
        local ok, value = pcall(loaded, 'Titan')
        if ok and value == true then return 'active' end
    end
    if api and api.GetNumAddOns and api.GetAddOnInfo then
        local ok, count = pcall(api.GetNumAddOns)
        for index = 1, ok and type(count) == 'number' and count or 0 do
            local okInfo, name = pcall(api.GetAddOnInfo, index)
            if okInfo and name == 'Titan' then return 'disabled' end
        end
    end
    return 'missing'
end

-- The panel entry. Titan Panel shows it, and so does any other display of the LibDataBroker library (ChocolateBar,
-- Bazooka and others) that is installed. Without one the addon runs alone; the list is the My materials tab.
function Titan.Initialize()
    local ldb = LibStub and LibStub:GetLibrary('LibDataBroker-1.1', true)
    if not ldb then ns.Debug('No panel display (Titan Panel or another LibDataBroker display): the materials are in the My materials tab.'); return false end
    local version = C_AddOns.GetAddOnMetadata('TitanGatheredForever', 'Version') or ''
    Titan.version = version:match('^(%d+%.%d+%.%d+)') or version
    Titan.broker = ldb:NewDataObject('TitanGatheredForever', {
        type = 'data source', label = 'Titan Gathered Forever', text = '- v' .. Titan.version,
        icon = 'Interface\\AddOns\\TitanGatheredForever\\Artwork\\AddonIcon',
        OnEnter = Titan.Show, OnLeave = Titan.Hide,
        OnClick = function(owner, button)
            if button == 'RightButton' then Titan.Menu(owner) end
        end,
        OnMouseWheel = function(owner, delta)
            Titan.page = math.max(1, Titan.page - delta); Titan.Show(owner)
        end,
    })
    return true
end
