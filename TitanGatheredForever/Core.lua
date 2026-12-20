local addonName, ns = ...
TitanGatheredForever = ns
TitanGatheredForeverV3 = ns -- Preserve the exported namespace for existing integrations.
local pendingItems, scheduled, bankAttempts, bankVisit = {}, false, 0, 0
local itemRefreshQueued = false

function ns.Print(message)
    DEFAULT_CHAT_FRAME:AddMessage(message)
end

-- Debug messages go to the saved debug log (the physical SavedVariables file); the chat only repeats them when
-- Diagnostics > Also show debug messages in chat is on.
function ns.Debug(message)
    if ns.DebugLog then ns.DebugLog.Add('debug', message) end
    if ns.settings and ns.settings.debugMode and ns.settings.debugChat then ns.Print(message) end
end

function ns.IsPublic(value)
    return not issecretvalue(value)
end

-- The Adventures window: its tabs come from the optional Instances and Groups modules. False when neither is loaded.
function ns.OpenAdventures(id)
    return ns.Nav ~= nil and ns.Nav.OpenStrip ~= nil and ns.Nav.OpenStrip('adventures', id)
end

-- The Instances tab lives in the optional Instances module (TitanGatheredForever_Instances).
function ns.OpenInstances()
    if ns.InstancesView and ns.OpenAdventures('instances') then return end
    ns.Print('The dungeon and raid runs come with the Instances module (TitanGatheredForever_Instances); enable it in the AddOns list.')
end

-- The Groups tab lives in the optional Groups module (TitanGatheredForever_Groups).
function ns.OpenGroups()
    if ns.GroupsView and ns.OpenAdventures('groups') then return end
    ns.Print('Groups come with the Groups module (TitanGatheredForever_Groups); enable it in the AddOns list.')
end

function ns.ItemName(itemID)
    local name = C_Item.GetItemInfo(itemID)
    if ns.IsPublic(name) and type(name) == 'string' then return name end
    if pendingItems[itemID] == nil then
        pendingItems[itemID] = true
        C_Item.RequestLoadItemDataByID(itemID)
    end
    return string.format(ns.L.loading, itemID)
end

local function inventoryAPI(build)
    local bankOrdinals = {}
    return {
        Build = build, Time = time,
        GetCharacterID = function() return UnitGUID('player') end,
        GetBags = function()
            local bags = {}
            for id = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS do bags[#bags + 1] = id end
            return bags
        end,
        CanViewBank = function() return C_Bank.CanViewBank(Enum.BankType.Character) end,
        GetBankTabs = function()
            local metadata = C_Bank.FetchPurchasedBankTabData(Enum.BankType.Character)
            if not metadata then return nil end
            local tabs = {}
            bankOrdinals = {}
            for ordinal, tab in ipairs(metadata) do
                tabs[#tabs + 1] = tab.ID
                bankOrdinals[tab.ID] = ordinal
            end
            return tabs
        end,
        IsBankTabReady = function(id, slots)
            if slots > 0 then return true end
            local ordinal = bankOrdinals[id]
            -- The first tab is the base bank. Additional purchased tabs are
            -- bag slots: zero capacity is legitimate only when no bag is placed.
            if not ordinal or ordinal == 1 then return false end
            local bag = C_Container.GetContainerItemInfo(Enum.BagIndex.Characterbanktab, ordinal)
            return bag == nil
        end,
        GetSlots = function(id)
            local slots = C_Container.GetContainerNumSlots(id)
            if not ns.IsPublic(slots) then error('Container slots are restricted') end
            return slots
        end,
        GetItem = function(id, slot)
            local item = C_Container.GetContainerItemInfo(id, slot)
            if item and (not ns.IsPublic(item.itemID) or not ns.IsPublic(item.stackCount)) then
                error('Container item is restricted')
            end
            return item
        end,
    }
end

function ns.ScheduleRefresh()
    if scheduled or not ns.inventory then return end
    scheduled = true
    C_Timer.After(0.1, function()
        scheduled = false
        ns.inventory:RefreshBags()
        if ns.settings.showBank and ns.inventory.bankOpen then
            if ns.inventory:RefreshBank() then bankAttempts = 0
            elseif bankAttempts < 4 then
                bankAttempts = bankAttempts + 1
                local visit = bankVisit
                C_Timer.After(0.4, function()
                    if visit == bankVisit and ns.inventory.bankOpen and ns.settings.showBank then ns.ScheduleRefresh() end
                end)
            end
        end
        ns.Titan.Refresh()
        if ns.MaterialsView then ns.MaterialsView.Refresh() end
        ns.Reports.Refresh()
        if ns.VendorReady then ns.VendorReady.Changed() end
        if ns.SellMarks and ns.SellMarks.open then pcall(ns.SellMarks.Refresh) end
    end)
end

local frame = CreateFrame('Frame')
ns.eventFrame = frame
local gatheringEvents = { 'UNIT_SPELLCAST_START', 'UNIT_SPELLCAST_SUCCEEDED', 'UNIT_SPELLCAST_FAILED',
    'UNIT_SPELLCAST_INTERRUPTED', 'UNIT_SPELLCAST_STOP', 'UNIT_SPELLCAST_CHANNEL_START', 'UNIT_SPELLCAST_CHANNEL_STOP',
    'LOOT_READY', 'LOOT_OPENED', 'LOOT_SLOT_CLEARED', 'LOOT_CLOSED', 'UNIT_SPELLCAST_SENT', 'UI_ERROR_MESSAGE' }

function ns.GatheringEnabled(kind) return ns.Sources.Recordable(kind) end
function ns.GatheringVisible(kind, itemID) return ns.Sources.Enabled(kind, itemID) end

function ns.UpdateGathering()
    if not ns.gathering then return end
    ns.Sources.SettingsChanged()
    ns.Actions.SettingsChanged()
    ns.Production.SettingsChanged()
    ns.gathering:Cancel()
    if ns.observations and ns.observations.cast and not ns.Sources.Active(ns.observations.cast.kind) then ns.observations:Cancel() end
    -- Collection is always on; only disabling the addon stops it.
    for _, event in ipairs(gatheringEvents) do frame:RegisterEvent(event) end
    frame:RegisterEvent('TRADE_SKILL_ITEM_CRAFTED_RESULT')
    for _,event in ipairs({'CHAT_MSG_COMBAT_HONOR_GAIN','PLAYER_DEAD','PLAYER_PVP_KILLS_CHANGED','PLAYER_PVP_RANK_CHANGED'})do
        frame:RegisterEvent(event)
    end
    ns.Map.Attach()
    ns.Map.Update()
    ns.Minimap.Attach()
    ns.Minimap.Update()
end

local function gatheringAPI()
    return {
        Now = GetTime,
        Timestamp = time,
        Trace = ns.Debug,
        CanRecord = function(kind)
            if kind == 'Enchanting' then return true end
            local inside, kind = IsInInstance()
            return ns.IsPublic(inside) and ns.IsPublic(kind) and inside == false and kind == 'none'
        end,
        Position = function()
            local mapID = C_Map.GetBestMapForUnit('player')
            if not ns.IsPublic(mapID) or type(mapID) ~= 'number' then return nil end
            local position = C_Map.GetPlayerMapPosition(mapID, 'player')
            if not position then return nil end
            local x, y = position:GetXY()
            if ns.IsPublic(x) and ns.IsPublic(y) then return { mapID = mapID, x = x, y = y } end
        end,
        Loot = function()
            local slots = {}
            local count = GetNumLootItems()
            if not ns.IsPublic(count) then return slots end
            for slot = 1, count do
                local link = GetLootSlotLink(slot)
                local itemID
                if ns.IsPublic(link) and type(link) == 'string' then itemID = tonumber(link:match('item:(%d+)')) end
                local rawSources, sources, quantities = { GetLootSourceInfo(slot) }, {}, {}
                for index = 1, #rawSources, 2 do
                    if not ns.IsPublic(rawSources[index]) then error('Loot source is restricted') end
                    sources[#sources + 1] = rawSources[index]
                    if ns.IsPublic(rawSources[index + 1]) and type(rawSources[index + 1]) == 'number' then
                        quantities[rawSources[index]] = rawSources[index + 1]
                    end
                end
                local quantity, quality
                if GetLootSlotInfo then
                    local _, _, amount, _, rarity = GetLootSlotInfo(slot)
                    if ns.IsPublic(amount) then quantity = amount end
                    if ns.IsPublic(rarity) then quality = rarity end
                end
                local unreadableItem = false
                if not itemID and GetLootSlotType and LOOT_SLOT_ITEM then
                    local slotType = GetLootSlotType(slot)
                    unreadableItem = not ns.IsPublic(slotType) or slotType == LOOT_SLOT_ITEM
                end
                slots[#slots + 1] = { slot = slot, itemID = itemID, sources = sources,
                    sourceQuantities = quantities, quantity = quantity, quality = quality, unreadableItem = unreadableItem }
            end
            return slots
        end,
    }
end

-- Once per account: since 0.6.0 the auction features come with the Auction house module, so a player who updated
-- only the core is told once in chat where they went. The flag is kept, so the line does not come back at every login.
function ns.AuctionModuleNotice()
    if ns.AuctionScan or not ns.db or ns.db.auctionModuleNotice then return false end
    ns.db.auctionModuleNotice = true
    ns.Print(ns.Style.Label('The auction house features moved to the Auction house module (Titan Gathered Forever: Auction house). ')
        .. ns.Style.Label('Install it or enable it in the AddOns list to use them; your scanned prices and sales are kept.'))
    return true
end

-- With Debug mode on, which optional modules the client loaded at login, and why one did not (C_AddOns reason).
local function traceModules()
    if not (ns.DebugLog and ns.DebugLog.Enabled()) then return end
    local info = (C_AddOns and C_AddOns.GetAddOnInfo) or _G.GetAddOnInfo
    local isLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
    local parts = { 'buffs=' .. tostring(ns.Buffs ~= nil) }
    for _, suffix in ipairs({ 'Instances', 'Groups', 'Quests', 'AuctionItems' }) do
        local name = 'TitanGatheredForever_' .. suffix
        local loaded = type(isLoaded) == 'function' and select(2, pcall(isLoaded, name))
        local reason = type(info) == 'function' and select(6, pcall(info, name))
        parts[#parts + 1] = suffix .. '=' .. (loaded == true and 'loaded' or ('not loaded ' .. tostring(reason)))
    end
    ns.DebugLog.Add('modules', table.concat(parts, ', '))
end

local function start()
    if ns.inventory or ns.disabled then return end
    local version, build, _, interface = GetBuildInfo()
    if interface ~= 16001 or version ~= '1.60.1' then
        ns.disabled = true; ns.Print(ns.L.unsupported); return
    end
    if not UnitGUID('player') then return end
    ns.characterID = UnitGUID('player')
    ns.db, ns.settings = ns.Settings.Initialize(TitanGatheredForeverV3DB)
    TitanGatheredForeverV3DB = ns.db
    ns.ProfessionSwitches.Init(ns.db, ns.characterID, ns.settings)
    pcall(traceModules)
    ns.Catalog.Rebuild(ns.settings)
    ns.inventory = ns.Inventory.New(inventoryAPI(build), ns.db)
    local characterName = UnitName and UnitName('player')
    if ns.IsPublic(characterName) and type(characterName) == 'string' and characterName ~= '' then
        ns.db.characters[ns.characterID].economyName = characterName
    end
    ns.gathering = ns.Gathering.New(gatheringAPI(), ns.db.gathering,
        function(kind)
            local module = ns.Catalog.modules[kind]
            return module and module.gatheringResources or {}
        end, ns.GatheringEnabled, ns.GatheringVisible)
    ns.history = ns.History.New(ns.db.history)
    ns.history:InvalidatePending(UnitGUID('player'))
    ns.actions = ns.Actions.New(ns.db.actions, {
        Character=function() return ns.characterID end,
        Name=function() return (UnitName and UnitName('player') or ns.characterID)
            .. ' - ' .. (GetRealmName and GetRealmName() or '') end,
        Timestamp=time, Now=GetTime, Enabled=ns.Actions.Enabled,
        Changed=function() ns.Reports.Refresh() end,
    })
    ns.production = ns.Production.New(ns.db.production, {
        Character=function() return ns.characterID end,
        Name=function() return (UnitName and UnitName('player') or ns.characterID)
            .. ' - ' .. (GetRealmName and GetRealmName() or '') end,
        Timestamp=time, Now=GetTime, Enabled=ns.Production.Enabled, Public=ns.IsPublic,
        Recipe=ns.Production.Recipe, Changed=function()
            ns.Reports.Refresh()
            ns.ProfessionStats.Refresh()
        end,
    })
    local pvpAPI=gatheringAPI()
    pvpAPI.Character=function()return ns.characterID end
    pvpAPI.Name=function()return UnitName and UnitName('player')or ns.characterID end
    pvpAPI.LifetimeStats=function()
        if not GetPVPLifetimeStats then return end
        local honorableKills,highestRank=GetPVPLifetimeStats()
        return honorableKills,highestRank
    end
    pvpAPI.RankName=function(rank)
        if not GetPVPRankInfo then return end
        return GetPVPRankInfo(rank,'player')
    end
    pvpAPI.CurrentRank=function()
        if not UnitPVPRank then return end
        local rank=UnitPVPRank('player')
        if type(rank)~='number' then return end
        local name
        if GetPVPRankInfo then name=GetPVPRankInfo(rank,'player') end
        return rank,type(name)=='string' and name or nil
    end
    pvpAPI.Changed=function()ns.Reports.Refresh()end
    ns.pvp=ns.PvP.New(ns.db.pvp,pvpAPI)
    local observationAPI = gatheringAPI()
    local outdoor = observationAPI.CanRecord
    observationAPI.CanRecord = function(kind) return ns.Sources.Track(kind) or outdoor(kind) end
    observationAPI.Context = function()
        local inside, kind = IsInInstance()
        if ns.IsPublic(inside) and ns.IsPublic(kind) and type(kind) == 'string' then return kind end
        return 'unknown'
    end
    observationAPI.Track, observationAPI.Active = ns.Sources.Track, ns.Sources.Active
    observationAPI.Eligible, observationAPI.Commit = ns.Sources.Eligible, ns.Sources.Record
    observationAPI.IsFishing = function()
        local value = IsFishingLoot and IsFishingLoot()
        return ns.IsPublic(value) and value == true
    end
    observationAPI.SourceItem = function(guid)
        local itemID = C_Item.GetItemIDByGUID and C_Item.GetItemIDByGUID(guid)
        if ns.IsPublic(itemID) and type(itemID) == 'number' then return itemID end
    end
    observationAPI.Trace = function(message) ns.gathering.lastStatus = message; ns.Debug('Sources: ' .. message) end
    observationAPI.SourceName = function(guid)
        local target = UnitGUID('target')
        if ns.IsPublic(target) and target == guid and UnitName then
            local name = UnitName('target')
            if ns.IsPublic(name) and type(name) == 'string' then return name end
        end
    end
    observationAPI.Inputs = function()
        local inputs = {}
        if not ItemLocation or not C_Item.GetItemGUID then return inputs end
        for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
            for slot = 1, C_Container.GetContainerNumSlots(bag) do
                local item = C_Container.GetContainerItemInfo(bag, slot)
                if item and ns.IsPublic(item.itemID) then
                    local guid = C_Item.GetItemGUID(ItemLocation:CreateFromBagAndSlot(bag, slot))
                    if ns.IsPublic(guid) and guid then inputs[guid] = item.itemID end
                end
            end
        end
        return inputs
    end
    ns.observations = ns.Observations.New(observationAPI)
    ns.npcObserver = ns.NpcObserver.New(ns.NpcObserver.DefaultAPI())
    ns.UpdateGathering()
    ns.FlightPaths.Attach()
    ns.Transport.Attach()
    ns.Tooltips.Initialize()
    -- Files added in a version load only after a full restart; a /reload before it must not stop the core here.
    if ns.GatherTooltip then ns.GatherTooltip.Initialize() end
    if ns.HerbSparkle then ns.HerbSparkle.Initialize() end
    -- Files added in a version load only after a full restart; a /reload before it must not stop the core here.
    ns.Crafting.Initialize()
    ns.ProfessionButton.Initialize()
    if ns.RecipeRows then ns.RecipeRows.Initialize() end
    if ns.SellMarks then ns.SellMarks.Initialize() end
    ns.ProfessionStats.Initialize()
    ns.Movable.Initialize()
    -- The auction features come with the Auction house module (TitanGatheredForever_AuctionItems); without it they are absent.
    if ns.AuctionScan then ns.AuctionScan.Initialize() end
    if ns.EquipAssistant and ns.EquipAssistant.Initialize and ns.AuctionScan then ns.EquipAssistant.Initialize() end
    if ns.AuctionUndercut then ns.AuctionUndercut.Initialize() end
    if ns.AuctionHistory then ns.AuctionHistory.Initialize() end
    ns.LootIncome.Initialize()
    ns.VendorSales.Initialize()
    if ns.Sales then
        local salesOK, salesError = pcall(ns.Sales.Initialize)      -- reading the mailbox must never stop the start
        if not salesOK then ns.Debug('Sales ledger not started: ' .. tostring(salesError)) end
    end
    ns.Titan.Initialize()
    ns.MinimapButton.Attach()
    for _, event in ipairs({ 'BAG_UPDATE_DELAYED', 'BANKFRAME_OPENED', 'BANKFRAME_CLOSED',
                            'BANK_TABS_CHANGED', 'PLAYERBANKSLOTS_CHANGED', 'PLAYER_ENTERING_WORLD',
                            'PLAYER_LEAVING_WORLD', 'ITEM_DATA_LOAD_RESULT', 'SKILL_LINES_CHANGED',
                            'TRADE_SKILL_DATA_SOURCE_CHANGING', 'TRADE_SKILL_DATA_SOURCE_CHANGED',
                            'TRADE_SKILL_DETAILS_UPDATE', 'TRADE_SKILL_CLOSE',
                            'TRAINER_SHOW', 'TRAINER_UPDATE', 'TRAINER_CLOSED',
                            'MERCHANT_SHOW', 'MERCHANT_UPDATE', 'MERCHANT_CLOSED', 'PLAYER_MONEY',
                            'QUEST_TURNED_IN', 'QUEST_ACCEPTED', 'QUEST_REMOVED', 'QUEST_DATA_LOAD_RESULT', 'QUEST_LOG_UPDATE',
                            'PARTY_KILL', 'PLAYER_XP_UPDATE', 'CHAT_MSG_LOOT', 'CHAT_MSG_MONEY', 'CHAT_MSG_COMBAT_XP_GAIN', 'PLAYER_TARGET_CHANGED', 'UPDATE_MOUSEOVER_UNIT',
                            'NAME_PLATE_UNIT_ADDED', 'PLAYER_LEVEL_UP', 'TIME_PLAYED_MSG', 'UPDATE_FACTION', 'QUEST_DETAIL',
                            'QUEST_COMPLETE', 'GOSSIP_SHOW', 'QUEST_GREETING', 'QUEST_PROGRESS' }) do frame:RegisterEvent(event) end
    ns.Kills.ReadExperience()
    ns.Journal.Start()
    pcall(ns.Journal.ScanFactions)
    ns.QuestIncome.HookRewards()
    -- Shared by the right-click menu and the slash commands so each function has one implementation.
    function ns.ChangeSummaryPage(delta)
        ns.Titan.page = math.max(1, ns.Titan.page + delta)
        ns.Titan.Refresh()
    end
    function ns.NpcNearest()
        local node, distance, mapID = ns.NpcSources.Nearest()
        if node then
            local record = ns.NpcSources.Record(node.npcID)
            ns.Print(string.format('Nearest NPC pin on map %s: %s (%s), %.1f%% of the map away; axis swap %s.',
                tostring(mapID), record.name, node.kind, distance * 100, tostring(ns.settings.npcAxisSwap)))
        else ns.Print('No visible NPC pin on this map.') end
    end
    function ns.NpcToggleAxes()
        ns.settings.npcAxisSwap = not ns.settings.npcAxisSwap
        ns.NpcSources.Invalidate(); ns.Map.Update(); ns.Minimap.Update()
        ns.Print('NPC world axes swapped: ' .. tostring(ns.settings.npcAxisSwap))
        ns.NpcNearest()
    end
    local help = 'Most functions are in the right-click menu of the minimap button (or the Titan Panel entry) and in Esc > Options > AddOns > Titan Gathered. Command with a parameter: /tgf recipe <recipeID> [operations]. /tgf sales lists the auction sales read from the mail (Auction house module). /tgf kills, /tgf quests and /tgf journal open the kill and quest logs and the journal. /tgf trends opens the daily trends, /tgf instances the dungeon and raid runs (Instances module), /tgf groups the groups and the people you grouped with (Groups module).'
    function ns.ShowStatus(toChat)
        local report = toChat and ns.Print or ns.Debug
        local count = ns.inventory:Get(0)
        report(string.format('Titan Gathered Forever %s; client %s.%s; bank %s; catalogue %d materials / %d recipes.',
            C_AddOns.GetAddOnMetadata(addonName, 'Version') or 'n/a', version, build,
            count.bankState, ns.DataMetadata.itemCount, ns.DataMetadata.recipeCount))
        report(help .. ' Catalogue live completeness is unverified.')
        report('Personal bank scan: ' .. ns.inventory.lastBankStatus)
        local savedSpots = 0
        for _, nodes in pairs(ns.db.gathering.maps) do
            if type(nodes) == 'table' then savedSpots = savedSpots + #nodes end
        end
        local world, mini = ns.Map.instance, ns.Minimap.instance
        report('Gathering spots: world map ' .. (ns.settings.showGatheringWorld and 'shown' or 'hidden')
            .. ', minimap ' .. (ns.settings.showGatheringMinimap and 'shown' or 'hidden')
            .. '; Herbalism ' .. (ns.GatheringVisible('Herbs') and 'shown' or 'hidden')
            .. '; Mining ' .. (ns.GatheringVisible('Mining') and 'shown' or 'hidden')
            .. '; Skinning ' .. (ns.GatheringVisible('Skinning') and 'shown' or 'hidden')
            .. '; recording Herbalism ' .. (ns.GatheringEnabled('Herbs') and 'on' or 'off')
            .. ', Mining ' .. (ns.GatheringEnabled('Mining') and 'on' or 'off')
            .. ', Skinning ' .. (ns.GatheringEnabled('Skinning') and 'on' or 'off')
            .. '; ' .. ns.gathering.lastStatus .. '; saved spots ' .. savedSpots
            .. '; world map ' .. (world and tostring(world.mapID or 'not opened') or 'not attached')
            .. ' / icons ' .. (world and world.visibleCount or 0)
            .. '; minimap icons ' .. (mini and mini.visibleCount or 0))
    end
    SlashCmdList.TITANGATHEREDFOREVERV3 = function(command)
        if command=='icons' then ns.IconConfig.Show(); return end
        if command=='export'then ns.ExportView.Show();return end
        if command=='recipe'or command:match('^recipe%s')then
            local id,target=command:match('^recipe%s+(%d+)%s*(%d*)%s*$')
            if command=='recipe'then id=ns.Crafting.selectedID;target=1 end
            if not id then ns.Print('Usage: /tgf recipe <recipeID> [operations], or select a recipe and use /tgf recipe.');return end
            ns.CraftingView.Show(tonumber(id),tonumber(target)or 1);return
        end
        if command == 'dock' or command:match('^dock%s') then ns.Transport.Command(command:match('^dock%s+(.*)$')); return end
        if command == 'atlas' or command:match('^atlas%s') then
            local word = (command:match('^atlas%s+(.-)%s*$') or ''):lower()
            if word == '' then ns.Print('Usage: /tgf atlas <part of a name>, for example /tgf atlas ship.'); return end
            if not (C_Texture and C_Texture.GetAtlasElements) then ns.Print('The client cannot list atlases.'); return end
            local count, names = 0, {}
            for _, name in ipairs(C_Texture.GetAtlasElements()) do
                if name:lower():find(word, 1, true) then
                    count = count + 1
                    if count <= 1500 then names[count] = name end
                end
            end
            if type(ns.db.atlasSearch) ~= 'table' then ns.db.atlasSearch = {} end
            ns.db.atlasSearch[word] = names
            ns.Print(count .. ' atlas names contain "' .. word .. '". They are saved and appear in the saved variables file after /reload.')
            return
        end
        if command == 'transport' then
            local mapID = WorldMapFrame and WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
                or (C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit('player'))
            if not mapID then ns.Print('Open the world map first.'); return end
            local count = 0
            local api = C_AreaPoiInfo
            ns.Print('Transport probe, map ' .. tostring(mapID) .. ', area points: ' .. ((api and api.GetAreaPOIForMap) and 'API present' or 'API missing'))
            if api and api.GetAreaPOIForMap and api.GetAreaPOIInfo then
                for _, id in ipairs(api.GetAreaPOIForMap(mapID) or {}) do
                    local info = api.GetAreaPOIInfo(mapID, id)
                    if info then
                        count = count + 1
                        local x, y
                        if info.position and info.position.GetXY then x, y = info.position:GetXY() end
                        ns.Print(string.format('poi %s | %s | atlas %s | %.3f %.3f', tostring(id), tostring(info.name),
                            tostring(info.atlasName), x or -1, y or -1))
                    end
                end
            end
            ns.Print('Area points listed: ' .. count)
            return
        end
        if command == 'sparkle' then
            if ns.HerbSparkle then ns.HerbSparkle.Report() else ns.Print(ns.Style.Label('The herb sparkle loads after a full restart of the game.')) end
            return
        end
        if command == 'npc' then ns.NpcNearest(); return end
        if command == 'npc swap' then ns.NpcToggleAxes(); return end
        if command == 'recipes' then ns.RecipeBrowser.Show(); return end
        if command == 'refresh' then ns.ScheduleRefresh(); return end
        if command == 'next' or command == 'prev' then ns.ChangeSummaryPage(command == 'next' and 1 or -1); return end
        if command == 'production' or command == 'actions' then ns.ProfessionStats.Open(); return end
        if command == 'history' or command == 'chances' or command == 'pvp' then ns.Reports.Show(command); return end
        if command == 'quests' and not ns.QuestsView then ns.Print('The Quests tab comes with the Quests module (TitanGatheredForever_Quests); enable it in the AddOns list.'); return end
        if command == 'kills' or command == 'quests' or command == 'journal' or command == 'materials' then ns.Nav.Open(command); return end
        if command == 'trends' then ns.TrendsView.Show(); return end
        if command == 'instances' then ns.OpenInstances(); return end
        if command == 'groups' then ns.OpenGroups(); return end
        if command == 'settings' then
            if not (ns.Options and ns.Options.Open()) then ns.Titan.Menu(UIParent) end
            return
        end
        if command == 'gear' then
            if not (ns.EquipAssistant and ns.EquipAssistant.Open) then
                ns.Print('Enable Titan Gathered Forever: Equip Assistant in the AddOns list.')
            elseif not ns.AuctionScan then
                ns.Print(ns.AUCTION_MODULE_MISSING)
            else
                ns.EquipAssistant.Open()
            end
            return
        end
        if command == 'sales' then
            if ns.Sales then ns.Sales.Report() else ns.Print(ns.AUCTION_MODULE_MISSING) end
            return
        end
        if command ~= 'status' and not ns.settings.debugMode then ns.Print(help); return end
        ns.ShowStatus(command == 'status')
    end
    SLASH_TITANGATHEREDFOREVERV31 = '/tgf'
    pcall(ns.Legacy.Check)          -- a warning about old folders must never stop the start
    ns.AuctionModuleNotice()
    pcall(ns.Options.Register)      -- the Options window entry is optional: a failure keeps the addon working
    ns.ScheduleRefresh()
end

frame:SetScript('OnEvent', function(_, event, ...)
    if event == 'ADDON_LOADED' then
        if (...) == addonName then frame:RegisterEvent('PLAYER_LOGIN')
        else ns.Map.Attach(); ns.Minimap.Attach(); ns.FlightPaths.Attach(); ns.Transport.Attach() end
        return
    end
    if event == 'PLAYER_LOGIN' then start(); return end
    if not ns.inventory then return end
    ns.DebugLog.Event(event, ...)
    if event == 'QUEST_TURNED_IN' then
        local questID, xpReward, moneyReward = ...
        ns.QuestIncome.TurnedIn(questID, moneyReward, xpReward)
        return
    end
    if event == 'QUEST_ACCEPTED' then ns.QuestIncome.Accepted((...)); return end
    if event == 'QUEST_REMOVED' then ns.QuestIncome.Removed(...); return end
    if event == 'QUEST_LOG_UPDATE' then
        if not ns.QuestIncome.repaired then pcall(ns.QuestIncome.Repair) end
        if ns.JournalPins then ns.JournalPins.LogChanged() end
        return
    end
    if event == 'GOSSIP_SHOW' or event == 'QUEST_GREETING' or event == 'QUEST_PROGRESS' then
        if ns.QuestEvidence then pcall(ns.QuestEvidence.Listed, event) end
        return
    end
    if event == 'QUEST_DATA_LOAD_RESULT' then if ns.QuestsView then ns.QuestsView.DataLoaded() end; return end
    if event == 'PARTY_KILL' then ns.Kills.PartyKill(...); return end
    if event == 'CHAT_MSG_COMBAT_XP_GAIN' then ns.Kills.ExperienceMessage((...)); return end
    if event == 'CHAT_MSG_LOOT' then if ns.Daily then ns.Daily.LootMessage((...)) end; return end
    if event == 'CHAT_MSG_MONEY' then if ns.Daily then ns.Daily.MoneyMessage((...)) end; return end
    if event == 'PLAYER_XP_UPDATE' then ns.Kills.ReadExperience(); return end
    if event == 'PLAYER_TARGET_CHANGED' then ns.Kills.Remember('target'); return end
    if event == 'UPDATE_MOUSEOVER_UNIT' then ns.Kills.Remember('mouseover'); return end
    if event == 'NAME_PLATE_UNIT_ADDED' then ns.Kills.Remember((...)); return end
    if event == 'PLAYER_LEVEL_UP' then ns.Journal.LevelUp((...)); return end
    if event == 'TIME_PLAYED_MSG' then ns.Journal.TimePlayed(...); return end
    if event == 'UPDATE_FACTION' then pcall(ns.Journal.ScanFactions); return end
    if event == 'QUEST_DETAIL' then ns.QuestIncome.Detail(); return end
    if event == 'QUEST_COMPLETE' then ns.QuestIncome.Complete(); return end
    if event == 'MERCHANT_SHOW' or event == 'MERCHANT_UPDATE' or event == 'MERCHANT_CLOSED'
        or event == 'PLAYER_MONEY' or event == 'PLAYER_LEAVING_WORLD' then
        ns.VendorSales.Handle(event)
        if ns.SellMarks then
            if event == 'MERCHANT_SHOW' then pcall(ns.SellMarks.MerchantShown)
            elseif event == 'MERCHANT_CLOSED' then pcall(ns.SellMarks.MerchantClosed) end
        end
        if event == 'PLAYER_MONEY' then
            if ns.Daily and GetMoney then pcall(ns.Daily.Money, GetMoney()) end
            return
        end
    end
    if event=='TRADE_SKILL_DATA_SOURCE_CHANGING'or event=='TRADE_SKILL_CLOSE'or event=='PLAYER_LEAVING_WORLD'then ns.Crafting.Select(nil)end
    if event=='CHAT_MSG_COMBAT_HONOR_GAIN'then
        local args={...};local message=args[1]
        local inside,instanceType=IsInInstance()
        local position
        if inside==false and instanceType=='none'then position=gatheringAPI().Position()end
        local lineID=args[11]
        local observation={context=inside==false and instanceType=='none'and'none'or instanceType,
            eventToken=ns.IsPublic(lineID)and tostring(lineID)or nil}
        if position then observation.mapID,observation.x,observation.y=position.mapID,position.x,position.y end
        local result=ns.pvp:HonorMessage(message,observation)
        if result and result.position then
            ns.gathering:RecordPvP(result.position,result.estimatedHonor)
            ns.Map.Update();ns.Minimap.Update()
        end
        ns.Reports.Refresh();return
    elseif event=='PLAYER_DEAD'then
        local recap=C_DeathRecap
        local recapOK,recapEvents=false,nil
        if recap and recap.GetRecapEvents then recapOK,recapEvents=pcall(recap.GetRecapEvents) end
        ns.Journal.Died(recapOK and recapEvents or nil)
        if recap and recap.GetRecapEvents then
            local ok,events=recapOK,recapEvents
            if ok then
                local _,instanceType=IsInInstance()
                ns.pvpDeathSerial=(ns.pvpDeathSerial or 0)+1
                if ns.pvp:DeathRecap(events,instanceType,tostring(ns.pvpDeathSerial))then ns.Reports.Refresh()end
            end
        end
        return
    elseif event=='PLAYER_PVP_KILLS_CHANGED'or event=='PLAYER_PVP_RANK_CHANGED'then
        ns.Reports.Refresh();return
    end
    if event == 'TRAINER_SHOW' then ns.npcObserver:TrainerShown(); return end
    if event == 'MERCHANT_SHOW' then ns.npcObserver:MerchantShown(); return end
    if event == 'TRAINER_UPDATE' then ns.npcObserver:TrainerUpdated(); return end
    if event == 'TRAINER_CLOSED' then ns.npcObserver:TrainerClosed(); return end
    if event == 'MERCHANT_UPDATE' then ns.npcObserver:MerchantUpdated(); return end
    if event == 'MERCHANT_CLOSED' then ns.npcObserver:MerchantClosed(); return end
    if event == 'TRADE_SKILL_DATA_SOURCE_CHANGED' then ns.KnownRecipes.Schedule() end
    if event == 'UNIT_SPELLCAST_SENT' then
        local unit, target, castGUID, spellID = ...
        if ns.Chests and ns.IsPublic(unit) and ns.IsPublic(castGUID) and ns.IsPublic(spellID) then pcall(ns.Chests.Sent, unit, target, castGUID, spellID) end
        if ns.Buffs and ns.IsPublic(unit) and ns.IsPublic(castGUID) and ns.IsPublic(spellID) then pcall(ns.Buffs.Sent, unit, target, castGUID, spellID) end
        return
    elseif event == 'UI_ERROR_MESSAGE' then
        local _, message = ...
        if ns.Chests then ns.Chests.Error(message) end; return
    elseif event == 'SKILL_LINES_CHANGED' then
        -- the learned professions changed: the profession switches that follow them are read again and shown
        if ns.ProfessionSwitches then
            ns.ProfessionSwitches.Invalidate()
            if ns.UpdateGathering then pcall(ns.UpdateGathering) end
            if ns.ScheduleRefresh then pcall(ns.ScheduleRefresh) end
        end
        if ns.Chests then pcall(ns.Chests.SkillChanged) end
        if ns.RankHint then pcall(ns.RankHint.Check) end
    end
    if event:match('^UNIT_SPELLCAST_') then
        local unit, castGUID, spellID = ...
        if ns.IsPublic(unit) and ns.IsPublic(castGUID) and ns.IsPublic(spellID) then
            if ns.Chests then pcall(ns.Chests.Cast, event, unit, castGUID, spellID) end
            if ns.Buffs then pcall(ns.Buffs.Cast, event, unit, castGUID, spellID) end
            ns.actions:Cast(event, unit, castGUID, spellID)
            ns.production:Cast(event, unit, castGUID, spellID)
            if event == 'UNIT_SPELLCAST_START' or event == 'UNIT_SPELLCAST_SUCCEEDED'
                or event == 'UNIT_SPELLCAST_FAILED' or event == 'UNIT_SPELLCAST_INTERRUPTED' then
                ns.observations:Cast(event, unit, castGUID, spellID)
            end
        end
        return
    elseif event == 'TRADE_SKILL_ITEM_CRAFTED_RESULT' then ns.production:Result(...); return
    elseif event == 'LOOT_READY' or event == 'LOOT_OPENED' then
        local fishing = IsFishingLoot and IsFishingLoot()
        if ns.IsPublic(fishing) and fishing == true then ns.actions:FishingLoot() end
        local _, fromItem = ...
        local gatheringCast = ns.observations.cast and ns.observations.cast.kind
        if not (ns.IsPublic(fishing) and fishing == true) and not gatheringCast then
            local readOK, slots = pcall(ns.observations.api.Loot)
            if readOK then ns.Kills.Loot(slots); if ns.Chests then pcall(ns.Chests.Loot, slots) end end
        end
        ns.observations:LootReady(event == 'LOOT_OPENED' and ns.IsPublic(fromItem) and fromItem == true); return
    elseif event == 'LOOT_SLOT_CLEARED' then
        local slot = ...
        if ns.IsPublic(slot) then ns.observations:SlotCleared(slot) end
        return
    elseif event == 'LOOT_CLOSED' then ns.observations:LootClosed(); return end
    if event == 'PLAYER_ENTERING_WORLD' or event == 'PLAYER_LEAVING_WORLD' then
        ns.gathering:Cancel(); ns.observations:Cancel(true); ns.actions:Pause(); ns.production:Pause()
        ns.Kills.Reset()
        if event == 'PLAYER_ENTERING_WORLD' then
            ns.Kills.ReadExperience(); ns.Journal.Start()
            if ns.Daily and GetMoney then pcall(ns.Daily.Login, GetMoney()) end
        else ns.Journal.Stop() end
    end
    if event == 'BANKFRAME_OPENED' then
        bankAttempts, bankVisit = 0, bankVisit + 1
        ns.inventory:SetBankOpen(true)
    elseif event == 'BANKFRAME_CLOSED' or event == 'PLAYER_LEAVING_WORLD' then
        bankVisit = bankVisit + 1
        ns.inventory:SetBankOpen(false)
    elseif event == 'ITEM_DATA_LOAD_RESULT' then
        local itemID, success = ...
        if not ns.IsPublic(itemID) or type(itemID) ~= 'number' then return end
        if success then pendingItems[itemID] = nil else pendingItems[itemID] = false end
        -- Opening the recipes window asks for hundreds of items at once and every answer arrives as its own
        -- event. One redraw after the burst replaces a full recomputation per item.
        if not itemRefreshQueued then
            itemRefreshQueued = true
            C_Timer.After(0.3, function()
                itemRefreshQueued = false
                ns.Reports.Refresh()
                ns.RecipeBrowser.Refresh()
                if ns.ProfitBrowser then ns.ProfitBrowser.Refresh() end
            end)
        end
    end
    ns.ScheduleRefresh()
end)
frame:RegisterEvent('ADDON_LOADED')
