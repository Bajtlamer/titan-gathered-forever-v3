local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end
local function plain(text) return text:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '') end
local function contains(lines, needle)
    for _, line in ipairs(lines) do if plain(line):find(needle, 1, true) then return true end end
    return false
end

local function fixture(interface, saved, noBroker, noModules, noAuction)
    local state = { timers = {}, frames = {}, requested = {}, clock = 100, menu = nil, deathRecap = nil,
                    itemNames = { [2589] = 'Localized Cloth', [765] = 'Localized Herb' },
                    slots = {}, tabs = { { ID = 6 } }, bankReads = 0,
                    -- the character has First Aid (the fixture's module) and the gathering professions the
                    -- scenarios register (0.6.146: only learned professions are listed)
                    skills = { [129] = { name = 'First Aid', rank = 1, maxRank = 75 },
                        [186] = { name = 'Mining', rank = 1, maxRank = 75 }, [182] = { name = 'Herbalism', rank = 1, maxRank = 75 },
                        [393] = { name = 'Skinning', rank = 1, maxRank = 75 }, [356] = { name = 'Fishing', rank = 1, maxRank = 75 } },
                    loot = { { itemID = 2770, sources = { 'GameObject-0-1-2-3-1731-9', 1 } } },
                    bags = { [0] = { { itemID = 2589, stackCount = 3 }, { itemID = 765, stackCount = 2 } },
                             [6] = { { itemID = 2589, stackCount = 7 } } }, bankAccessible = true }
    local function frame(kind, name)
        local f = { scripts = {}, hooks = {}, events = {}, lines = {}, shown = false }
        function f:SetScript(event, fn) self.scripts[event] = fn end
        function f:HookScript(event, fn) self.hooks[event] = self.hooks[event] or {}; table.insert(self.hooks[event], fn) end
        function f:Fire(event, ...)
            if self.scripts[event] then self.scripts[event](self, ...) end
            for _, fn in ipairs(self.hooks[event] or {}) do fn(self, ...) end
        end
        function f:RegisterEvent(event) self.events[event] = true end
        function f:UnregisterEvent(event) self.events[event] = nil end
        function f:SetOwner(owner, anchor) self.owner, self.anchor = owner, anchor end
        function f:ClearLines() self.lines = {}; self:Fire('OnTooltipCleared') end
        local tooltipName = name or ('TestTooltip' .. (#state.frames + 1))
        function f:GetName() return tooltipName end
        function f:NumLines() return #self.lines end
        function f:GetWidth() return 360 end
        function f:AddLine(text)
            self.lines[#self.lines + 1] = text
            _G[tooltipName .. 'TextLeft' .. #self.lines] = {SetFontObject=function(region,font)region.font=font end}
        end
        function f:AddDoubleLine(left, right) self:AddLine(left .. ' ' .. right) end
        function f:CreateTexture()
            local texture = {}
            for _, method in ipairs({ 'SetColorTexture', 'SetHeight', 'SetWidth', 'SetPoint', 'ClearAllPoints', 'Show', 'Hide' }) do
                texture[method] = function() end
            end
            return texture
        end
        function f:Show() self.shown = true end
        function f:Hide() self.shown = false; self:Fire('OnHide') end
        function f:IsShown() return self.shown end
        function f:GetOwner() return self.owner end
        if name then _G[name] = f end
        state.frames[#state.frames + 1] = f
        return f
    end
    _G.CreateFrame, _G.UIParent = frame, {}
    _G.TitanGatheredForeverV3DB = saved
    _G.SlashCmdList = {}
    _G.GetBuildInfo = function() return '1.60.1', '70790', 'Nov 3 2026', interface or 16001 end
    _G.UnitGUID = function() return 'Player-1-A' end
    _G.time = function() return state.clock end
    _G.GetTime = function() return state.clock end
    _G.IsFishingLoot = function() return state.fishing == true end
    _G.IsInInstance = function() return state.inInstance == true, state.instanceType or 'none' end
    _G.C_DeathRecap={GetRecapEvents=function()return state.deathRecap end}
    _G.COMBATLOG_HONORGAIN = '%s dies, honorable kill Rank: %s (Estimated Honor Points: %d)'
    _G.date = function(_, timestamp) return 'observed-' .. timestamp end
    _G.NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5
    _G.Enum = { BankType = { Character = 0 }, TooltipDataType = { Item = 0, Object = 4 }, BagIndex = { Characterbanktab = -2 } }
    _G.issecretvalue = function(value) return value == state.secret and state.secret ~= nil end
    _G.C_Timer = { After = function(_, fn) state.timers[#state.timers + 1] = fn end }
    _G.C_Container = {
        GetContainerNumSlots = function(id)
            if state.slots[id] ~= nil then return state.slots[id] end
            return id == 0 and 2 or 1
        end,
        GetContainerItemInfo = function(id, slot) return state.bags[id] and state.bags[id][slot] end,
    }
    _G.C_Bank = {
        CanViewBank = function(bankType) eq(bankType, 0); return state.bankAccessible end,
        FetchPurchasedBankTabData = function(bankType)
            eq(bankType, 0); state.bankReads = state.bankReads + 1; return state.tabs
        end,
    }
    _G.C_Item = {
        GetItemInfo = function(id) return state.itemNames[id], nil, 2 end,
        RequestLoadItemDataByID = function(id) state.requested[id] = (state.requested[id] or 0) + 1 end,
        GetItemIconByID = function(id) return id end,
    }
    _G.ITEM_QUALITY_COLORS = { [2] = { hex = 'ff1eff00' } }
    _G.C_SkillInfo = { GetSkillLineInfoByID = function(id) return state.skills[id] end }
    _G.WorldMapFrame = nil
    _G.C_Map = {
        GetBestMapForUnit = function() return 1 end,
        GetPlayerMapPosition = function() return { GetXY = function() return 0.4, 0.6 end } end,
    }
    _G.GetNumLootItems = function() return #state.loot end
    _G.GetLootSlotLink = function(index) return state.loot[index] and state.loot[index].itemID and 'item:' .. state.loot[index].itemID end
    _G.GetLootSlotInfo = function(index)
        local item = state.loot[index]
        return nil, nil, item.quantity or 1, nil, item.quality or 1
    end
    _G.GetLootSourceInfo = function(index) return unpack(state.loot[index].sources) end
    _G.C_Spell = { GetSpellInfo = function(id) return { name = 'Recipe ' .. id } end }
    _G.C_TradeSkillUI = {
        GetRecipeInfo=function(id) if id==2536 then return {recipeID=id,name='Spiced Wolf Meat',learned=true,isRecraft=false,
            isDummyRecipe=false,isGatheringRecipe=false,isEnchantingRecipe=false,isSalvageRecipe=false} end end,
        GetProfessionInfoByRecipeID=function(id) if id==2536 then return {professionID=185,parentProfessionID=nil} end end,
        GetRecipeSchematic=function(id,recraft)
            eq(recraft,false)
            if id==2536 then return {recipeID=id,recipeType=1,isRecraft=false,outputItemID=2680,
                reagentSlotSchematics={{slotIndex=1,dataSlotIndex=1,reagentType=1,required=true,quantityRequired=2,
                    reagents={{itemID=2672}},variableQuantities={},dataSlotType=1}}} end
        end,
    }
    state.callbacks={}
    _G.Professions=nil
    _G.EventRegistry={RegisterCallback=function(_,event,callback,owner)state.callbacks[event]={fn=callback,owner=owner}end}
    _G.C_AddOns = { GetAddOnMetadata = function(_, key) return key == 'Version' and '0.1.0-alpha' or nil end }
    _G.TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn)
        if kind==0 then state.post=fn elseif kind==4 then state.objectPost=fn else error('Unexpected tooltip kind')end
    end }
    _G.MenuUtil = { CreateContextMenu = function(_, fn)
        local root = { checkboxes = {}, radios = {}, titles = {}, buttons = {}, submenus = {}, paths = {}, path = {} }
        function root:CreateTitle(title) self.titles[#self.titles + 1] = title end
        function root:CreateDivider() end
        function root:SetScrollMode() end
        function root:CreateButton(label, callback)
            root.buttons[plain(label)] = callback; root.button = callback
            root.buttons[table.concat(self.path, '/') .. '/' .. plain(label)] = callback
            if not callback then root.submenus[plain(label)] = true end
            local path = {}; for i, part in ipairs(self.path) do path[i] = part end
            path[#path + 1] = plain(label)
            return setmetatable({ path = path }, { __index = root })
        end
        function root:CreateCheckbox(label, selected, callback)
            root.checkboxes[plain(label)] = { selected = selected, callback = callback, label = label }
            root.paths[plain(label)] = table.concat(self.path, '/')
            root.checkboxesByPath = root.checkboxesByPath or {}
            root.checkboxesByPath[table.concat(self.path, '/') .. '/' .. plain(label)] = root.checkboxes[plain(label)]
            return self
        end
        function root:CreateRadio(label, selected, callback)
            self.radios[label] = { selected = selected, callback = callback }; return self
        end
        fn({}, root); state.menu = root
    end }
    _G.LibStub = { GetLibrary = function(_, name)
        eq(name, 'LibDataBroker-1.1')
        if noBroker then return nil end
        return { NewDataObject = function(_, name, data) state.broker = data; state.brokerName = name; return data end }
    end }
    state.messages = {}
    _G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, message)
        state.message = message; state.messages[#state.messages + 1] = message
    end }
    local ns = {}
    for _, path in ipairs({ 'Localization/enUS.lua', 'Style.lua', 'Data/Metadata.lua', 'Data/NpcSeed.lua', 'Catalog.lua',
                            'Settings.lua', 'DebugLog.lua', 'Professions.lua', 'ProfessionSwitches.lua', 'KnownRecipes.lua', 'Inventory.lua', 'Gathering.lua', 'History.lua', 'Actions.lua', 'PvP.lua', 'Production.lua', 'Crafting.lua', 'Export.lua', 'Observations.lua', 'Sources.lua', 'NpcSources.lua', 'WeaponMasters.lua', 'NpcObserver.lua', 'PinStyle.lua', 'IconConfig.lua', 'FlightPaths.lua', 'Transport.lua', 'Map.lua', 'Minimap.lua',
                            'Tooltips.lua', 'GatherTooltip.lua', 'Reports.lua', 'CraftingView.lua', 'ProfessionButton.lua', 'RecipeRows.lua', 'RankHint.lua', 'SellMarks.lua', 'VendorReady.lua', 'ProfessionStats.lua', 'Movable.lua', 'LegacyFolders.lua', 'Economy.lua', 'Daily.lua', 'Trends.lua', 'TrendsView.lua', 'LootIncome.lua', 'VendorSales.lua', 'QuestIncome.lua', 'Kills.lua', 'Journal.lua', 'EconomyView.lua', 'Yields.lua', 'RecipeBrowser.lua', 'MinimapButton.lua', 'Titan.lua', 'OptionsPanel.lua', 'Core.lua' }) do
        if not (_G.TGF_TEST_SKIP and _G.TGF_TEST_SKIP[path]) then
            assert(loadfile('TitanGatheredForever/' .. path))('TitanGatheredForever', ns)
        end
    end
    -- The Auction house module loads after the core and attaches to its global namespace, as in the game.
    if not noAuction then
        for _, path in ipairs({ 'AuctionScan.lua', 'AuctionUndercut.lua', 'AuctionHistory.lua', 'Sales.lua' }) do
            assert(loadfile('TitanGatheredForever_AuctionItems/' .. path))('TitanGatheredForever_AuctionItems', {})
        end
    end
    -- Keep integration scenarios small; the generated data is validated separately.
    local function module(id, label, items, recipes, kind)
        ns.Catalog.RegisterModule({ id = id, label = label, kind = kind or 'profession', items = items, recipes = recipes })
    end
    if not noModules then
    module('FirstAid', 'First Aid', {
        [2589] = { professions = { 'First Aid' }, recipes = { 1 }, uses = {} },
    }, { [1] = { profession = 'First Aid' } })
    module('Tailoring', 'Tailoring', {
        [2589] = { professions = { 'Tailoring' }, recipes = { 2 }, uses = {} },
        [4306] = { professions = { 'Tailoring' }, recipes = { 5 }, uses = {} },
    }, { [2] = { profession = 'Tailoring' }, [5] = { profession = 'Tailoring' } })
    module('Alchemy', 'Alchemy', {
        [765] = { professions = { 'Alchemy' }, recipes = { 3 }, uses = {} },
    }, { [3] = { profession = 'Alchemy' } })
    module('Enchanting', 'Enchanting', {
        [249391] = { professions = { 'Enchanting' }, recipes = { 4 }, uses = {} },
    }, { [4] = { profession = 'Enchanting' } })
    module('Auction', 'Auction items', {
        [264019] = { professions = {}, recipes = {}, uses = {
            { kind = 'auction', reason = 'Transferable crafting order.' },
        } },
    }, {}, 'auction')
    end
    function state:Flush()
        local pending = self.timers; self.timers = {}
        for _, callback in ipairs(pending) do callback() end
    end
    function state:Event(event, ...)
        for _, f in ipairs(self.frames) do if f.events[event] then f:Fire('OnEvent', event, ...) end end
    end
    function state:Start()
        self:Event('ADDON_LOADED', 'TitanGatheredForever')
        self:Event('PLAYER_LOGIN')
        self:Flush()
    end
    return state, ns
end

test('initializes a Forever-only broker after player identity is ready', function()
    local s, ns = fixture(); s:Start()
    eq(s.brokerName, 'TitanGatheredForever')
    eq(ns.inventory:Get(2589).bags, 3)
    eq(ns.inventory:Get(2589).bankState, 'unknown')
    eq(s.broker.label, 'Titan Gathered Forever');eq(s.broker.text, '- v0.1.0')
end)

test('core merchant events record a sale when Forever returns an empty realm name', function()
    local s, ns = fixture()
    local balance, count = 100, 0
    _G.GetRealmName = function() return '' end
    _G.GetMoney = function() return balance end
    _G.GetNumBuybackItems = function() return count end
    _G.GetBuybackItemInfo = function() return 'Cloth', nil, 25, 3 end
    _G.C_MerchantFrame = { GetBuybackItemID = function() return 2589 end }
    s:Start()
    local frame = ns.eventFrame
    assert(frame.events.MERCHANT_SHOW and frame.events.PLAYER_MONEY)
    frame:Fire('OnEvent', 'MERCHANT_SHOW')
    count = 1
    frame:Fire('OnEvent', 'MERCHANT_UPDATE')
    balance = 125
    frame:Fire('OnEvent', 'PLAYER_MONEY')
    s:Flush()
    local total = ns.VendorSales.Totals(ns.db.vendorSales, '')
    eq(total.soldUnits, 3); eq(total.soldCopper, 25)
    eq(ns.VendorSales.Totals(ns.db.vendorSales, 'Other realm').soldCopper, 0)
    eq(ns.db.vendorLog[#ns.db.vendorLog].result, 'sale')
    _G.GetRealmName, _G.GetMoney, _G.GetNumBuybackItems, _G.GetBuybackItemInfo, _G.C_MerchantFrame = nil, nil, nil, nil, nil
end)

test('quest turn-ins on an empty realm key record the reward and exclude it from merchant sales', function()
    local s, ns = fixture()
    local balance, count = 100, 0
    _G.GetRealmName = function() return '' end
    _G.GetMoney = function() return balance end
    _G.GetNumBuybackItems = function() return count end
    _G.GetBuybackItemInfo = function() return 'Cloth', nil, 25, 1 end
    _G.C_MerchantFrame = { GetBuybackItemID = function() return 2589 end }
    s:Start()
    assert(ns.eventFrame.events.QUEST_TURNED_IN)
    for _, event in ipairs({ 'QUEST_ACCEPTED', 'QUEST_REMOVED', 'PARTY_KILL', 'PLAYER_XP_UPDATE', 'NAME_PLATE_UNIT_ADDED',
        'CHAT_MSG_LOOT', 'CHAT_MSG_MONEY', 'CHAT_MSG_COMBAT_XP_GAIN' }) do
        assert(ns.eventFrame.events[event], event)
    end
    local daily = ns.Daily
    local heard = {}
    ns.Daily = setmetatable({ LootMessage = function(text) heard[#heard + 1] = 'loot ' .. text end,
        MoneyMessage = function(text) heard[#heard + 1] = 'money ' .. text end }, { __index = daily })
    s:Event('CHAT_MSG_LOOT', 'You receive loot: x.')
    s:Event('CHAT_MSG_MONEY', 'Your share of the loot is 5 Copper.')
    eq(heard[1], 'loot You receive loot: x.'); eq(heard[2], 'money Your share of the loot is 5 Copper.')
    ns.Daily = daily
    local message = ns.Kills.ExperienceMessage
    ns.Kills.ExperienceMessage = function(text) heard[#heard + 1] = 'xp ' .. text end
    s:Event('CHAT_MSG_COMBAT_XP_GAIN', 'Hamhock dies, you gain 120 experience.')
    eq(heard[3], 'xp Hamhock dies, you gain 120 experience.')
    ns.Kills.ExperienceMessage = message
    s:Event('MERCHANT_SHOW')
    count, balance = 1, 125
    s:Event('MERCHANT_UPDATE')
    s:Event('PLAYER_MONEY')
    s:Event('QUEST_TURNED_IN', 42, 0, 25)
    s:Flush()
    eq(ns.VendorSales.Totals(ns.db.vendorSales, '').soldCopper, 0)
    s:Event('QUEST_TURNED_IN', 42, 0, 25)
    s:Event('QUEST_TURNED_IN', 43, 0, 0)
    s:Event('QUEST_TURNED_IN', 44, 0, 'unreadable')
    local copper, turnIns = ns.QuestIncome.Total(ns.db.questIncome, '')
    eq(copper, 50); eq(turnIns, 3)
    local entry = ns.db.questIncome[''][UnitGUID('player')][42]
    eq(entry.copper, 50); eq(entry.turnIns, 2); eq(entry.xp, 0); eq(entry.xpTurnIns, 2)
    eq(ns.QuestIncome.Total(ns.db.questIncome, 'Other realm'), nil)
    s:Event('MERCHANT_CLOSED')
    s:Event('MERCHANT_SHOW')
    count, balance = 2, 150
    s:Event('PLAYER_MONEY')
    s:Event('MERCHANT_UPDATE')
    s:Flush()
    eq(ns.VendorSales.Totals(ns.db.vendorSales, '').soldCopper, 25)
    _G.GetRealmName, _G.GetMoney, _G.GetNumBuybackItems, _G.GetBuybackItemInfo, _G.C_MerchantFrame = nil, nil, nil, nil, nil
end)

test('honor-confirmed outdoor PvP creates a spot while BG awards only update PvP summary data',function()
    local s,ns=fixture();s:Start()
    local honor='Enemy dies, honorable kill Rank: Private (Estimated Honor Points: 42)'
    s:Event('CHAT_MSG_COMBAT_HONOR_GAIN',honor,'','','','','','','','','','line-1')
    local nodes=ns.gathering.saved.maps[1];eq(#nodes,1);eq(nodes[1].kind,'PvP');eq(nodes[1].itemID,nil)
    eq(ns.pvp:Snapshot('Player-1-A').worldKills,1);eq(ns.pvp:Snapshot('Player-1-A').worldHonorEstimate,42)
    s:Event('CHAT_MSG_COMBAT_HONOR_GAIN','You have been awarded 30 honor points.')
    eq(#nodes,1);eq(ns.pvp:Snapshot('Player-1-A').worldKills,1)
    s.inInstance=true;s.instanceType='pvp'
    s:Event('CHAT_MSG_COMBAT_HONOR_GAIN',honor,'','','','','','','','','','line-2')
    eq(#nodes,1);eq(ns.pvp:Snapshot('Player-1-A').worldKills,1)
    eq(ns.pvp:Snapshot('Player-1-A').battlegroundKills,1)
    eq(ns.pvp:Snapshot('Player-1-A').battlegroundHonorEstimate,42)
    ns.settings.mapPvP=false;eq(ns.Sources.Enabled('PvP'),false)
    ns.settings.mapPvP=true;eq(ns.Sources.Enabled('PvP'),true)
    s.deathRecap={{{sourceName='Enemy',sourceFlags=0x00000440,overkill=3}}}
    s:Event('PLAYER_DEAD')
    eq(ns.pvp:Snapshot('Player-1-A').deaths.battleground,1)
    s.deathRecap={{{sourceName='Wolf',sourceFlags=0x00000840,overkill=12}}}
    s:Event('PLAYER_DEAD')
    eq(ns.pvp:Snapshot('Player-1-A').deaths.total,1)
end)

test('rejects other client interfaces', function()
    local s, ns = fixture(90001); s:Start()
    eq(s.broker, nil)
    eq(ns.inventory, nil)
    assert(s.message:find('Forever', 1, true))
end)

test('without Titan Panel or another broker display the addon starts alone and says nothing', function()
    local s, ns = fixture(nil, nil, true); s:Start()
    eq(s.message, nil)
    eq(s.broker, nil)
    assert(ns.inventory, 'the addon did not start without a broker')
    eq(ns.Titan.broker, nil)
end)

test('a /reload before the restart that new files need still starts the core without them', function()
    _G.TGF_TEST_SKIP = { ['GatherTooltip.lua'] = true, ['RecipeRows.lua'] = true, ['VendorReady.lua'] = true }
    local ok, err = pcall(function()
        local s, ns = fixture(); s:Start()
        assert(ns.inventory, 'the core stopped before the inventory')
        assert(ns.Movable == nil or ns.Movable.initialized ~= false)
    end)
    _G.TGF_TEST_SKIP = nil
    assert(ok, err)
end)

test('inventory events coalesce and bank closure preserves snapshots', function()
    local s, ns = fixture(); s:Start()
    s:Event('BANKFRAME_OPENED'); s:Event('BAG_UPDATE_DELAYED'); s:Event('PLAYERBANKSLOTS_CHANGED')
    eq(#s.timers, 1)
    s:Flush(); eq(ns.inventory:Get(2589).total, 10)
    s:Event('BANKFRAME_CLOSED'); s:Flush()
    eq(ns.inventory:Get(2589).bankState, 'cached')
    s:Event('BANKFRAME_OPENED'); s:Event('BANKFRAME_CLOSED'); s:Flush()
    eq(ns.inventory:Get(2589).bank, 7)
end)

test('the scanned auction price, what the held items are worth and the age of the scan are in the item tooltip', function()
    local s, ns = fixture(); s:Start()
    local tip = CreateFrame('GameTooltip')
    s.post(tip, { id = 2589 }); assert(not contains(tip.lines, 'Auction:'))    -- nothing scanned yet
    ns.db.auction = { at = time() - 7200, entries = 100, items = { [2589] = { min = 1250, qty = 40, n = 5 } } }
    tip:ClearLines(); s.post(tip, { id = 2589 })
    assert(contains(tip.lines, 'Auction: '), 'price line'); assert(contains(tip.lines, ' each'))
    assert(contains(tip.lines, 'Worth: '), 'value of the three in the bags'); assert(contains(tip.lines, 'for 3 at this price'))
    assert(contains(tip.lines, 'Lowest buyout of 5 auctions (40 items), scanned 2 h ago'))
    ns.db.auction.items[2589] = nil
    tip:ClearLines(); s.post(tip, { id = 2589 }); assert(not contains(tip.lines, 'Auction:'))   -- no price for this item
end)

test('the sales ledger starts with the add-on, keeps its saved sales and answers /tgf sales', function()
    local s, ns = fixture(); s:Start()
    assert(ns.Sales.instance, 'the ledger is created')
    eq(type(ns.db.sales.entries), 'table'); eq(type(ns.db.mailLog), 'table')
    ns.db.sales.entries[1] = { itemName = 'Linen Cloth', count = 20, received = 3800, soldAt = 86400 }
    local saved = TitanGatheredForeverV3DB
    local nextState, nextNS = fixture(nil, saved); nextState:Start()
    eq(#nextNS.db.sales.entries, 1)                                                       -- survives a reload
    SlashCmdList.TITANGATHEREDFOREVERV3('sales')
    local found = false
    for _, message in ipairs(nextState.messages) do if tostring(message):find('Linen Cloth', 1, true) then found = true end end
    assert(found, 'the newest sale is printed')
end)

test('/tgf instances opens the Instances tab of the Adventures window, and without a module says where it went', function()
    local s, ns = fixture(); s:Start()
    assert(loadfile('TitanGatheredForever/Navigation.lua'))('TitanGatheredForever', ns)  -- not in the fixture's file list
    eq(ns.OpenAdventures(), false)                                                        -- no module: no window
    SlashCmdList.TITANGATHEREDFOREVERV3('instances')
    assert(tostring(s.messages[#s.messages]):find('Instances module', 1, true), tostring(s.messages[#s.messages]))
    local opened
    ns.Nav.AddTab('adventures', { id = 'instances', label = 'Instances' })
    ns.Nav.views.instances = { Show = function() opened = 'instances' end }
    ns.InstancesView = {}
    local count = #s.messages
    SlashCmdList.TITANGATHEREDFOREVERV3('instances')
    eq(opened, 'instances'); eq(#s.messages, count)
    ns.InstancesView, ns.Nav.views.instances = nil, nil
end)

test('/tgf groups opens the Groups tab, and without the module says where it went', function()
    local s, ns = fixture(); s:Start()
    assert(loadfile('TitanGatheredForever/Navigation.lua'))('TitanGatheredForever', ns)  -- not in the fixture's file list
    SlashCmdList.TITANGATHEREDFOREVERV3('groups')
    assert(tostring(s.messages[#s.messages]):find('Groups module', 1, true), tostring(s.messages[#s.messages]))
    local opened
    ns.Nav.AddTab('adventures', { id = 'groups', label = 'Groups' })
    ns.Nav.views.groups = { Show = function() opened = 'groups' end }
    ns.GroupsView = {}
    local count = #s.messages
    SlashCmdList.TITANGATHEREDFOREVERV3('groups')
    eq(opened, 'groups'); eq(#s.messages, count)
    ns.GroupsView, ns.Nav.views.groups = nil, nil
end)

test('without the Auction house module the core starts, keeps the auction data and says where the features went', function()
    local s, ns = fixture(nil, nil, false, false, true); s:Start()
    eq(ns.AuctionScan, nil); eq(ns.Sales, nil)
    ns.db.auction = { at = time() - 60, entries = 1, items = { [2589] = { min = 1250, qty = 40, n = 5 } } }
    ns.db.sales = { entries = { { itemName = 'Linen Cloth', count = 20, received = 3800, soldAt = 86400 } } }
    local tip = CreateFrame('GameTooltip')
    s.post(tip, { id = 2589 }); assert(not contains(tip.lines, 'Auction:'), 'no auction price without the module')
    SlashCmdList.TITANGATHEREDFOREVERV3('sales')
    assert(tostring(s.messages[#s.messages]):find('Auction house module', 1, true), tostring(s.messages[#s.messages]))
    s.broker.OnClick({}, 'RightButton')
    assert(contains(s.menu.titles, 'Needs the Auction house module'), 'the auction submenu points to the module')
    assert(not s.menu.buttons['Auction prices/Scan now (the auction house must be open)'])
    local page
    for _, spec in ipairs(ns.Options.PAGES) do if spec.id == 'auction' then page = spec end end
    local rows = page.rows()
    eq(#rows, 1); eq(rows[1].kind, 'note')
    -- the chat says once where the features went, and not again at the next login
    local notices = 0
    for _, message in ipairs(s.messages) do if tostring(message):find('moved to the Auction house module', 1, true) then notices = notices + 1 end end
    eq(notices, 1); eq(ns.db.auctionModuleNotice, true)
    eq(ns.AuctionModuleNotice(), false)
    -- the saved data is untouched: with the module back the prices and sales are there
    local saved = TitanGatheredForeverV3DB
    local nextState, nextNS = fixture(nil, saved); nextState:Start()
    eq(#nextNS.db.sales.entries, 1); eq(nextNS.db.auction.items[2589].min, 1250)
    for _, message in ipairs(nextState.messages) do
        assert(not tostring(message):find('moved to the Auction house module', 1, true), 'no notice with the module')
    end
end)

test('other modules can add entries to the menu of the add-on, and a failing one does not break it', function()
    local s, ns = fixture(); s:Start()
    local before = 0
    s.broker.OnClick({}, 'RightButton')
    for _ in pairs(s.menu.buttons) do before = before + 1 end
    ns.Titan.AddMenuExtension(function(root) root:CreateButton('Module window', function() ns.opened = true end) end)
    ns.Titan.AddMenuExtension(function() error('broken extension') end)
    ns.Titan.AddMenuExtension(function(root) root:CreateButton('Second entry', function() end) end)
    ns.Titan.AddMenuExtension('not a function')
    s.broker.OnClick({}, 'RightButton')
    assert(s.menu.buttons['Module window'], 'the entry of the module is in the menu')
    assert(s.menu.buttons['Second entry'], 'a failing extension does not stop the next one')
    assert(s.menu.buttons['Show status report'], 'the rest of the menu is still built')
    s.menu.buttons['Module window'](); eq(ns.opened, true)
end)

test('the Titan menu offers the four item orders and the choice is saved and applied', function()
    local s, ns = fixture(); s:Start()
    eq(ns.settings.titanSort, 'id'); eq(type(ns.settings.columnSort), 'table')
    s.broker.OnClick({}, 'RightButton')
    for _, label in ipairs({ 'Item ID', 'Name', 'Most first', 'Fewest first' }) do
        assert(s.menu.radios[label], 'the menu has ' .. label)
    end
    assert(s.menu.radios['Item ID'].selected(), 'Item ID is the default')
    s.menu.radios['Most first'].callback()
    eq(ns.settings.titanSort, 'most')
    s.broker.OnClick({}, 'RightButton')
    assert(s.menu.radios['Most first'].selected()); assert(not s.menu.radios['Item ID'].selected())
end)

test('weapon masters can be switched off in the Titan menu and in the map menu, which holds every display switch', function()
    local s, ns = fixture(); s:Start()
    eq(ns.settings.mapWeaponMasters, true)
    s.broker.OnClick({}, 'RightButton')
    local entry = s.menu.checkboxes['Show weapon masters']
    assert(entry and entry.selected(), 'the Titan menu has the switch, on by default')
    entry.callback(); eq(ns.settings.mapWeaponMasters, false)
    local world = { mapID = 1453, GetMapID = function(self) return self.mapID end }
    ns.Titan.MapMenu({}, world)
    local map = s.menu
    for _, label in ipairs({ 'Show gathering spots on the world map', 'Show gathering spots on the minimap', 'Show profession trainers',
        'Show recipe vendors', 'Show weapon masters', 'Flight points', 'Boat and zeppelin routes' }) do
        assert(map.checkboxes[label], 'the map menu has ' .. label)
    end
    for _, label in ipairs({ 'Gathering spots', 'On the world map', 'On the minimap' }) do
        assert(not map.checkboxes[label], 'the old switch is gone: ' .. label)
    end
    assert(not map.checkboxes['Show weapon masters'].selected(), 'the map menu shows the switch that was turned off')
    map.checkboxes['Show weapon masters'].callback(); eq(ns.settings.mapWeaponMasters, true)
    assert(map.submenus['Clear saved spots'], 'deleting the saved spots is the last entry of the map menu')
    assert(not map.buttons['Scan now (the auction house must be open)'] and not map.buttons['Show status report'],
        'nothing that is not about the map')
end)

test('a product outside the catalogue gets its auction price, the vendor comparison and nothing else', function()
    local s, ns = fixture(); s:Start()
    local tip = CreateFrame('GameTooltip')
    s.post(tip, { id = 99999 }); eq(#tip.lines, 0)                               -- no price: the tooltip is left alone
    ns.db.auction = { at = time() - 60, entries = 10, items = {}, others = { [99999] = ns.AuctionScan.Pack(3200, 12) } }
    tip:ClearLines(); s.post(tip, { id = 99999 })
    assert(contains(tip.lines, 'Auction: '), 'price'); assert(contains(tip.lines, ' each'))
    assert(contains(tip.lines, 'Lowest buyout of 12 auctions, scanned just now'))   -- no quantity for items outside the catalogue
    assert(not contains(tip.lines, 'Bags:'), 'no counts for an item that is not a profession item')
    assert(not contains(tip.lines, 'Vendor pays'))                                  -- the vendor price is not known here
    local original = C_Item.GetItemInfo
    C_Item.GetItemInfo = function(id) return s.itemNames[id], nil, 2, 1, 1, 't', 's', 1, '', 1, 400 end
    tip:ClearLines(); s.post(tip, { id = 99999 })
    assert(contains(tip.lines, 'Vendor pays: '), 'vendor price'); assert(contains(tip.lines, 'the auction house leaves 7.6x as much after its fee'))
    C_Item.GetItemInfo = function(id) return s.itemNames[id], nil, 2, 1, 1, 't', 's', 1, '', 1, 9000 end
    tip:ClearLines(); s.post(tip, { id = 99999 })
    assert(contains(tip.lines, 'more than the auction house leaves after its fee'))
    C_Item.GetItemInfo = original
    ns.settings.auctionTooltips = false                                              -- the switch hides every price line
    tip:ClearLines(); s.post(tip, { id = 99999 }); eq(#tip.lines, 0)
    tip:ClearLines(); s.post(tip, { id = 2589 }); assert(not contains(tip.lines, 'Auction:'))
end)

test('unvisited bank omits redundant total and zero bank count', function()
    local s, ns = fixture(); s:Start()
    local tip = CreateFrame('GameTooltip')
    s.post(tip, { id = 2589 })
    assert(contains(tip.lines, 'First Aid'))
    assert(contains(tip.lines, 'Tailoring'))
    assert(contains(tip.lines, 'Bags: 3'))
    assert(not contains(tip.lines, 'Bank: 0'))
    assert(not contains(tip.lines, 'Total:'))
    assert(not contains(tip.lines, 'unknown'))
    s.skills[197] = { name = 'Tailoring', rank = 10, maxRank = 75 }   -- cloth is listed for a tailor only
    s:Event('SKILL_LINES_CHANGED'); s:Flush()
    s.broker.OnEnter({})
    assert(contains(ns.Titan.tooltip.lines, 'Localized Cloth 3'))
    assert(not contains(ns.Titan.tooltip.lines, 'unknown'))
    assert(not contains(ns.Titan.tooltip.lines, 'Visit your personal bank'))
    eq(ns.inventory:Get(2589).bankState, 'unknown')
    eq(ns.inventory.character.bank, nil)
end)

test('zero-count setting hides zero inventory values in the summary and item tooltips',function()
    local s,ns=fixture();s:Start()
    local tip=CreateFrame('GameTooltip');s.post(tip,{id=2589})
    assert(not contains(tip.lines,'Bank: 0'))
    assert(contains(tip.lines,'Bags: 3'));assert(not contains(tip.lines,'Total:'))
    s.broker.OnEnter({})
    assert(not contains(ns.Titan.tooltip.lines,'3 / 0 / 3'))
    assert(contains(ns.Titan.tooltip.lines,'Localized Cloth 3'))
    s:Event('BANKFRAME_OPENED');s:Flush()
    tip:ClearLines();s.post(tip,{id=2589})
    assert(contains(tip.lines,'Bags: 3'));assert(contains(tip.lines,'Bank: 7'));assert(contains(tip.lines,'Total: 10'))
    s.broker.OnEnter({})
    assert(contains(ns.Titan.tooltip.lines,'3/7'))
    s.bags[0]={};s:Event('BAG_UPDATE_DELAYED');s:Flush()
    tip:ClearLines();s.post(tip,{id=2589})
    assert(not contains(tip.lines,'Bags: 0'));assert(not contains(tip.lines,'Bank: 0'));assert(not contains(tip.lines,'Total: 0'))
    s.broker.OnEnter({})
    assert(not contains(ns.Titan.tooltip.lines,'0/0'))
end)

test('repeated callbacks append once and tooltip recycling resets the section', function()
    local s = fixture(); s:Start()
    local tip = CreateFrame('GameTooltip')
    s.post(tip, { id = 2589 }); local size = #tip.lines
    s.post(tip, { id = 2589 }); eq(#tip.lines, size)
    tip:ClearLines(); s.post(tip, { id = 2589 }); eq(#tip.lines, size)
end)

test('unavailable initial bag and bank zeros stay hidden until zero display is enabled', function()
    local s, ns = fixture(); s.slots[0] = 0; s:Start()
    local tip = CreateFrame('GameTooltip'); s.post(tip, { id = 2589 })
    assert(not contains(tip.lines, 'Bags: 0'))
    assert(not contains(tip.lines, 'Bank: 0'))
    assert(not contains(tip.lines, 'Total: 0'))
    assert(not contains(tip.lines, 'unknown'))
    ns.settings.showZero = true;tip:ClearLines();s.post(tip,{id=2589})
    assert(contains(tip.lines,'Bags: 0'));assert(contains(tip.lines,'Bank: 0'));assert(not contains(tip.lines,'Total:'))
    s.broker.OnEnter({})
    assert(contains(ns.Titan.tooltip.lines, '0/0'))
    assert(not contains(ns.Titan.tooltip.lines, 'unknown'))
    eq(ns.inventory.bags, nil); eq(ns.inventory.character.bank, nil)
end)

test('unknown items and protected IDs do not alter the item tooltip', function()
    local s = fixture(); s:Start()
    local tip = CreateFrame('GameTooltip')
    s.post(tip, { id = 99999 }); eq(#tip.lines, 0)
    s.secret = 2589; s.post(tip, { id = 2589 }); eq(#tip.lines, 0)
end)

test('metadata requests are deduplicated and successful item loading refreshes names', function()
    local s, ns = fixture(); s:Start()
    local first = ns.ItemName(249391); eq(first, 'Item 249391 (loading)')
    ns.ItemName(249391); eq(s.requested[249391], 1)
    s.itemNames[249391] = 'Localized Pyrite'
    s:Event('ITEM_DATA_LOAD_RESULT', 249391, true); s:Flush()
    eq(ns.ItemName(249391), 'Localized Pyrite')
end)

test('a burst of item answers redraws the recipe list once', function()
    local s, ns = fixture(); s:Start()
    local redraws = 0
    ns.RecipeBrowser.Refresh = function() redraws = redraws + 1 end
    for id = 1, 50 do s:Event('ITEM_DATA_LOAD_RESULT', id, true) end
    s:Flush()
    eq(redraws, 1)
    s:Event('ITEM_DATA_LOAD_RESULT', 51, true); s:Flush()
    eq(redraws, 2)
end)

test('right-click menu toggles actual settings', function()
    local s, ns = fixture(); s:Start()
    s.broker.OnClick({}, 'RightButton')
    local toggle = s.menu.checkboxes['Show items with zero counts']
    eq(toggle.selected(), false); toggle.callback(); eq(ns.settings.showZero, true)
    local category = s.menu.checkboxes['Tailoring']
    eq(category.selected(), false)                                  -- Tailoring is not learned: off for this character
    category.callback()
    eq(ns.ProfessionSwitches.Hand().module.Tailoring, true); eq(ns.settings.categories.Tailoring, nil)
    eq(category.selected(), true); eq(ns.Catalog.Shown('Tailoring'), true)
    category.callback()
    eq(ns.ProfessionSwitches.Hand().module.Tailoring, false); eq(category.selected(), false)
    assert(ns.Catalog.Get(4306), 'the catalogue stays complete: the switch hides display only')
    eq(ns.Catalog.Shown('Tailoring'), false)
    assert(ns.Catalog.Get(2589))
    eq(s.menu.checkboxes.Other, nil)
    assert(s.menu.checkboxes['Auction items'])
end)

test('trainer and recipe vendor menu toggles update their settings and redraw pins', function()
    local s, ns = fixture(); s:Start()
    s.broker.OnClick({}, 'RightButton')
    local trainers, vendors = s.menu.checkboxes['Show profession trainers'], s.menu.checkboxes['Show recipe vendors']
    eq(trainers.selected(), true); eq(vendors.selected(), true)
    trainers.callback(); eq(ns.settings.mapTrainers, false); eq(trainers.selected(), false)
    vendors.callback(); eq(ns.settings.mapRecipeVendors, false)
    trainers.callback(); vendors.callback()
    eq(ns.settings.mapTrainers, true); eq(ns.settings.mapRecipeVendors, true)
    local alchemy = s.menu.checkboxes['Alchemy pins']
    eq(alchemy.selected(), false)                                  -- Alchemy is not learned: its pins start off
    alchemy.callback(); eq(ns.ProfessionSwitches.Hand().pins.Alchemy, true)
    eq(alchemy.selected(), true); eq(ns.settings.mapNpcProfessions.Alchemy, nil)
    assert(not s.menu.checkboxes['Record trainers and vendors when I open their window'], 'collection has no switch')
end)

test('the minimap button can be hidden from the Display menu', function()
    local s, ns = fixture(); s:Start()
    s.broker.OnClick({}, 'RightButton')
    local box = assert(s.menu.checkboxes['Show minimap button'], 'minimap button checkbox missing')
    eq(box.selected(), true)
    local updates = 0
    ns.MinimapButton.Update = function() updates = updates + 1 end
    box.callback(); eq(ns.settings.showMinimapButton, false); eq(updates, 1); eq(box.selected(), false)
    box.callback(); eq(ns.settings.showMinimapButton, true); eq(updates, 2)
end)

test('the own minimap button of Discovery has its switch in the Display menu', function()
    local s, ns = fixture(); s:Start()
    s.broker.OnClick({}, 'RightButton')
    eq(s.menu.checkboxes['Show the Discovery minimap button'], nil)
    ns.MinimapButton.AddExtra({ id = 'Discovery', label = 'Discovery', menuLabel = 'Show the Discovery minimap button',
        showKey = 'showDiscoveryButton', angleKey = 'discoveryButtonAngle', onClick = function() end })
    s.broker.OnClick({}, 'RightButton')
    local box = assert(s.menu.checkboxes['Show the Discovery minimap button'], 'Discovery button checkbox missing')
    eq(s.menu.paths['Show the Discovery minimap button'], 'Display')
    eq(box.selected(), true)
    box.callback(); eq(ns.settings.showDiscoveryButton, false); eq(box.selected(), false)
    box.callback(); eq(ns.settings.showDiscoveryButton, true)
end)

test('menu offers every chat function that needs no parameter', function()
    local s, ns = fixture(); s:Start()
    s.broker.OnClick({}, 'RightButton')
    local buttons = s.menu.buttons
    for _, label in ipairs({ 'Refresh inventory', 'Show status report', 'Show NPC recording log', 'Next summary page', 'Previous summary page',
        'Find nearest trainer or vendor pin', 'Unlearned recipes...', 'Trainers...' }) do
        assert(type(buttons[label]) == 'function', 'menu lacks ' .. label)
    end
    local axes = s.menu.checkboxes['Swap map axes (use if pins look mirrored)']
    assert(axes, 'menu lacks the axis swap checkbox')
    local before = #s.messages
    buttons['Show status report']()
    assert(#s.messages > before and contains(s.messages, 'Titan Gathered Forever'), 'status report not printed')
    ns.Titan.page = 1
    buttons['Next summary page'](); eq(ns.Titan.page, 2)
    buttons['Previous summary page'](); eq(ns.Titan.page, 1)
    buttons['Previous summary page'](); eq(ns.Titan.page, 1)
    eq(axes.selected(), false); axes.callback(); eq(ns.settings.npcAxisSwap, true); eq(axes.selected(), true)
    axes.callback(); eq(ns.settings.npcAxisSwap, false)
    before = #s.messages
    buttons['Find nearest trainer or vendor pin']()
    assert(#s.messages > before, 'nearest pin gave no feedback')
    before = #s.messages
    buttons['Show NPC recording log']()
    assert(#s.messages == before + 1 and s.message:find('No NPC recording attempts yet', 1, true), 'empty log not explained')
    local scheduled, original = 0, ns.ScheduleRefresh
    ns.ScheduleRefresh = function() scheduled = scheduled + 1 end
    buttons['Refresh inventory'](); eq(scheduled, 1)
    ns.ScheduleRefresh = original
end)

test('private Titan summary omits confusing count labels and does not repeat shared reagents', function()
    local s, ns = fixture(); s:Start()
    s:Event('BANKFRAME_OPENED'); s:Flush()
    s.broker.OnEnter({})
    local tip = ns.Titan.tooltip
    assert(not contains(tip.lines, 'Bags / Bank / Total'))
    assert(contains(tip.lines, 'Material'))
    local occurrences = 0
    for _, line in ipairs(tip.lines) do
        if line:find('Localized Cloth', 1, true) then occurrences = occurrences + 1 end
    end
    eq(occurrences, 1)
    assert(contains(tip.lines, '3/7'))
    s.broker.OnLeave(); eq(tip:IsShown(), false)
end)

test('settings and bank snapshots survive reload without legacy variables', function()
    local s, ns = fixture(); s:Start()
    ns.settings.showZero = true
    s:Event('BANKFRAME_OPENED'); s:Flush()
    local saved = TitanGatheredForeverV3DB
    ns.settings.showBank, ns.settings.showTotal = false, false
    local nextState, nextNS = fixture(nil, saved); nextState:Start()
    eq(nextNS.settings.showZero, true)
    eq(nextNS.settings.showBank, false)
    eq(nextNS.settings.showTotal, nil)
    eq(nextNS.inventory:Get(2589).bank, 7)
    eq(nextNS.inventory:Get(2589).bankState, 'cached')
end)

test('core-only startup shows the version and explains how to enable profession addons', function()
    local s, ns = fixture(nil, nil, nil, true); s:Start()
    eq(s.broker.label, 'Titan Gathered Forever');eq(s.broker.text, '- v0.1.0')
    eq(next(ns.Items), nil)
    eq(next(ns.Recipes), nil)
    s.broker.OnClick({}, 'RightButton')
    assert(contains(s.menu.titles, 'Enable a Gathered profession addon'))
    eq(s.menu.checkboxes.Other, nil)
    eq(s.menu.checkboxes.Alchemy, nil)
end)

test('Forever adapter allows unused purchased bag slots and rejects unreadable placed bags', function()
    local s, ns = fixture(); s:Start()
    s.tabs = { { ID = 6 }, { ID = 7 } }; s.slots[7] = 0
    s:Event('BANKFRAME_OPENED'); s:Flush()
    eq(ns.inventory:Get(2589).bankState, 'current')
    eq(ns.inventory:Get(2589).bank, 7)
    -- Slot 2 in the character-bank bag container represents the additional bag.
    s.bags[-2] = { [2] = { itemID = 999, stackCount = 1 } }
    s.bags[6][1].stackCount = 1
    s:Event('BAG_UPDATE_DELAYED'); s:Flush()
    eq(ns.inventory:Get(2589).bankState, 'cached')
    eq(ns.inventory:Get(2589).bank, 7)
end)

test('empty scanned bags and bank display zero, including the summary', function()
    local s, ns = fixture(); s.bags = {}; s:Start()
    ns.settings.showZero = true
    s:Event('BANKFRAME_OPENED'); s:Flush()
    local tip = CreateFrame('GameTooltip'); s.post(tip, { id = 2589 })
    assert(contains(tip.lines, 'Bags: 0'))
    assert(contains(tip.lines, 'Bank: 0'))
    assert(not contains(tip.lines, 'Total:'))
    s.broker.OnEnter({})
    assert(contains(ns.Titan.tooltip.lines, '0/0'))
    eq(s.broker.label, 'Titan Gathered Forever');eq(s.broker.text, '- v0.1.0')
end)

test('bags-only configuration hides bank, sum, timestamps and bank-only rows', function()
    local s, ns = fixture(); s.bags[0] = {}; s:Start()
    s:Event('BANKFRAME_OPENED'); s:Flush()
    ns.settings.showBank = false
    local tip = CreateFrame('GameTooltip'); s.post(tip, { id = 2589 })
    assert(not contains(tip.lines, 'Bags: 0'))
    assert(not contains(tip.lines, 'Bank:'))
    assert(not contains(tip.lines, 'Total:'))
    assert(not contains(tip.lines, 'Bank last observed'))
    eq(#ns.Titan.Rows(), 0)
    ns.settings.showZero = true
    s.broker.OnEnter({})
    assert(contains(ns.Titan.tooltip.lines, 'Material'))
    assert(not contains(ns.Titan.tooltip.lines, 'Bank'))
    assert(not contains(ns.Titan.tooltip.lines, 'Total'))
end)

test('redundant totals stay hidden even with zero display enabled', function()
    local s, ns = fixture(); s:Start()
    ns.settings.showZero = true
    ns.settings.showTotal = false
    local tip = CreateFrame('GameTooltip'); s.post(tip, { id = 2589 })
    assert(contains(tip.lines, 'Bank: 0'))
    assert(not contains(tip.lines, 'Total:'))
    s.broker.OnEnter({})
    assert(not contains(ns.Titan.tooltip.lines, 'Bags / Bank'))
    assert(not contains(ns.Titan.tooltip.lines, ' / Total'))
    s.broker.OnClick({}, 'RightButton')
    eq(s.menu.checkboxes['Show total counts'], nil)
end)

test('turning bank counts off stops scans and turning them on refreshes the open bank', function()
    local s, ns = fixture(); s:Start()
    s:Event('BANKFRAME_OPENED'); s:Flush()
    s.broker.OnClick({}, 'RightButton')
    s.menu.checkboxes['Show bank counts'].callback(); s:Flush()
    eq(ns.settings.showBank, false)
    local reads = s.bankReads
    s:Event('BAG_UPDATE_DELAYED'); s:Event('PLAYERBANKSLOTS_CHANGED'); s:Flush()
    eq(s.bankReads, reads)
    s.broker.OnClick({}, 'RightButton')
    s.menu.checkboxes['Show bank counts'].callback(); s:Flush()
    eq(ns.settings.showBank, true)
    assert(s.bankReads > reads)
end)

test('summary restores learned skills, rarity names and colored section separators', function()
    local s, ns = fixture(); s:Start()
    s.skills[186] = { name = 'Mining', rank = 75, maxRank = 150 }
    s.skills[185] = { name = 'Cooking', rank = 1, maxRank = 75 }
    s.skills[197] = { name = 'Tailoring', rank = 10, maxRank = 75 }   -- cloth is listed for a tailor (0.6.145)
    s:Event('SKILL_LINES_CHANGED'); s:Flush()
    s.broker.OnEnter({})
    assert(contains(ns.Titan.tooltip.lines, 'Mining 75/150'))
    assert(contains(ns.Titan.tooltip.lines, 'Cooking 1/75'))
    assert(ns.Titan.tooltip.tgForeverRules and #ns.Titan.tooltip.tgForeverRules > 0)
    local colored = false
    for _, line in ipairs(ns.Titan.tooltip.lines) do
        if line:find('|cff1eff00Localized Cloth|r', 1, true) then colored = true end
    end
    assert(colored, 'Material rarity color missing')
end)

test('summary separates skills from materials and omits the redundant addon header', function()
    local s, ns = fixture(); s:Start()
    s.skills[186] = { name = 'Mining', rank = 75, maxRank = 150 }
    s.broker.OnEnter({})
    local lines = ns.Titan.tooltip.lines
    local heading
    for index, line in ipairs(lines) do
        assert(not plain(line):find(ns.L.title, 1, true), 'Redundant addon header remains')
        if plain(line):find('Material', 1, true) then heading = index end
    end
    assert(heading and lines[heading - 1] == ' ', 'Missing rule between skills and material columns')
end)

test('item tooltip distinguishes labels, professions, recipe names and explanatory notes', function()
    local s, ns = fixture(); s:Start()
    local tip = CreateFrame('GameTooltip'); s.post(tip, { id = 2589 })
    assert(not contains(tip.lines, ns.L.title), 'Redundant addon header remains')
    assert(contains(tip.lines, 'Reagent for First Aid'))
    local text = table.concat(tip.lines, '\n')
    assert(text:find('|cffffd100Reagent for |r', 1, true), 'Label color missing')
    assert(text:find('|cff53c9ffFirst Aid|r', 1, true), 'Profession color missing')
    assert(text:find('|cffb48cfaRecipe 1|r', 1, true), 'Recipe name color missing')
    tip:ClearLines(); s.post(tip, { id = 264019 })
    assert(table.concat(tip.lines, '\n'):find('|cff8fbaaaTransferable crafting order.|r', 1, true), 'Use-note color missing')
end)

test('bank scan retries delayed tab data and establishes zero for absent items', function()
    local s, ns = fixture(); s:Start()
    s.tabs = nil
    s:Event('BANKFRAME_OPENED'); s:Flush()
    eq(ns.inventory:Get(765).bankState, 'unknown')
    assert(#s.timers > 0, 'No readiness retry was scheduled')
    s.tabs = { { ID = 6 } }
    s:Flush(); s:Flush()
    eq(ns.inventory:Get(765).bank, 0)
    eq(ns.inventory:Get(765).total, 2)
end)

test('bank diagnostics identify the container that prevents a complete observation', function()
    local s, ns = fixture(); s:Start()
    s.slots[6] = 0
    s:Event('BANKFRAME_OPENED'); s:Flush()
    eq(ns.inventory.lastBankStatus, 'bank container 6 is not ready (0 slots)')
    SlashCmdList.TITANGATHEREDFOREVERV3('status')
    assert(contains(s.messages, 'bank container 6'))
end)

test('bank readiness retries are bounded and stop after closing the bank', function()
    local s, ns = fixture(); s:Start()
    s.tabs = nil; s:Event('BANKFRAME_OPENED'); s:Flush()
    for _ = 1, 20 do s:Flush() end
    eq(#s.timers, 0)
    assert(ns.inventory.lastBankStatus)
    s:Event('BANKFRAME_OPENED'); s:Flush()
    s:Event('BANKFRAME_CLOSED')
    local reads = s.bankReads
    for _ = 1, 20 do s:Flush() end
    eq(s.bankReads, reads)
end)

test('gathering runtime wires confirmed loot and disables recording through the master switch', function()
    local s, ns = fixture()
    ns.Catalog.RegisterModule({ id = 'Mining', label = 'Mining', kind = 'profession',
        items = { [2770] = { professions = { 'Blacksmithing' }, recipes = {}, uses = {} } },
        recipes = {}, gatheringResources = { [2770] = 0 } })
    s:Start()
    s:Event('UNIT_SPELLCAST_START', 'player', 'cast1', 2575)
    s:Event('UNIT_SPELLCAST_SUCCEEDED', 'player', 'cast1', 2575)
    s:Event('LOOT_READY'); s:Event('LOOT_SLOT_CLEARED', 1); s:Event('LOOT_CLOSED')
    eq(#ns.gathering:List(1), 1)
    s.broker.OnClick({}, 'RightButton')
    assert(s.menu.checkboxes['Mining spots'])
    assert(not s.menu.checkboxes['Enable gathering map'], 'one switch per map replaces the master switch')
    s.menu.checkboxes['Show gathering spots on the world map'].callback()
    eq(ns.settings.showGatheringWorld, false); eq(ns.settings.showGatheringMinimap, true)
    eq(ns.eventFrame.events.UNIT_SPELLCAST_SUCCEEDED, true) -- Collection never depends on map visibility.
    eq(#ns.gathering:List(1), 1)                             -- Saved spots stay; the world map layer hides them.
    s.broker.OnClick({}, 'RightButton')
    s.menu.checkboxes['Show gathering spots on the world map'].callback()
    eq(ns.settings.showGatheringWorld, true)
end)

test('world map and minimap gathering spots are independent saved preferences', function()
    local s, ns = fixture(); s:Start()
    s.broker.OnClick({}, 'RightButton')
    eq(s.menu.checkboxes['Show gathering spots on the world map'].selected(), true)
    eq(s.menu.checkboxes['Show gathering spots on the minimap'].selected(), true)
    s.menu.checkboxes['Show gathering spots on the world map'].callback()
    eq(ns.settings.showGatheringWorld, false); eq(ns.settings.showGatheringMinimap, true)
    s, ns = fixture(nil, TitanGatheredForeverV3DB); s:Start()
    eq(ns.settings.showGatheringWorld, false); eq(ns.settings.showGatheringMinimap, true)
    s.broker.OnClick({}, 'RightButton'); s.menu.checkboxes['Show gathering spots on the minimap'].callback()
    eq(ns.settings.showGatheringMinimap, false)
end)
test('older map switches carry over to the per-map gathering switches once', function()
    local s, ns = fixture(); s:Start()
    local saved = TitanGatheredForeverV3DB
    saved.settings.showGatheringWorld, saved.settings.showGatheringMinimap = nil, nil
    saved.settings.gatheringMap, saved.settings.mapWorld, saved.settings.mapMinimap = true, true, false
    s, ns = fixture(nil, saved); s:Start()
    eq(ns.settings.showGatheringWorld, true); eq(ns.settings.showGatheringMinimap, false)
    saved = TitanGatheredForeverV3DB
    saved.settings.showGatheringWorld, saved.settings.showGatheringMinimap = nil, nil
    saved.settings.gatheringMap, saved.settings.mapMinimap = false, true
    s, ns = fixture(nil, saved); s:Start()
    eq(ns.settings.showGatheringWorld, false); eq(ns.settings.showGatheringMinimap, false)
end)

test('skinning-only addon records corpse materials and exposes persistent per-material map filters', function()
    local function skinFixture(saved)
        local s, ns = fixture(nil, saved, nil, true)
        s.itemNames[2318], s.itemNames[783] = 'Light Leather', 'Light Hide'
        ns.Catalog.RegisterModule({ id = 'Skinning', label = 'Skinning', kind = 'profession',
            items = { [2318] = { professions = { 'Leatherworking' }, recipes = {}, uses = {} },
                      [783] = { professions = { 'Leatherworking' }, recipes = {}, uses = {} } },
            recipes = {}, gatheringResources = { [2318] = 0, [783] = 0 } })
        s:Start(); return s, ns
    end
    local s, ns = skinFixture()
    eq(ns.GatheringEnabled('Skinning'), true)
    s.loot = { { itemID = 2318, sources = { 'Creature-0-1-2-3-2958-9', 1 } },
               { itemID = 783, sources = { 'Creature-0-1-2-3-2958-9', 1 } } }
    s:Event('UNIT_SPELLCAST_SUCCEEDED', 'player', 'skin1', 8613)
    s:Event('LOOT_READY'); s:Event('LOOT_SLOT_CLEARED', 1); s:Event('LOOT_SLOT_CLEARED', 2); s:Event('LOOT_CLOSED')
    eq(#ns.gathering:List(1), 2)
    s.broker.OnClick({}, 'RightButton')
    assert(s.menu.checkboxes['Skinning spots'])
    s.menu.checkboxes['Light Leather'].callback()
    eq(ns.settings.mapItemVisibility[2318], false)
    eq(#ns.gathering:List(1), 1); eq(#ns.db.gathering.maps[1], 2)
    eq(ns.GatheringEnabled('Skinning'), true)
    s, ns = skinFixture(TitanGatheredForeverV3DB)
    eq(ns.settings.mapItemVisibility[2318], false); eq(#ns.gathering:List(1), 1)
    s.broker.OnClick({}, 'RightButton'); s.menu.buttons['Gathering map/Map materials/Skinning/Show all materials']()
    eq(#ns.gathering:List(1), 2)
    s.menu.buttons['Gathering map/Map materials/Skinning/Hide all materials'](); eq(#ns.gathering:List(1), 0)
    eq(#ns.db.gathering.maps[1], 2)
    s.menu.buttons['Gathering map/Map materials/Skinning/Show all materials'](); s.menu.checkboxes['Skinning spots'].callback()
    eq(#ns.gathering:List(1), 0); eq(ns.eventFrame.events.UNIT_SPELLCAST_SUCCEEDED, true) -- History remains active with map recording off.
end)

local function clothMenu(state, profession)
    state.broker.OnClick({}, 'RightButton')
    return state.menu.checkboxesByPath['Gathering map/Map materials/' .. profession .. '/Localized Cloth']
end

test('shared material checkboxes and bulk actions affect spots from either profession', function()
    local s, ns = fixture(); s:Start()
    ns.ProfessionSwitches.Set('spots', 'Tailoring', true)               -- not learned: switched on by hand
    ns.gathering:Record('FirstAid', 2589, { mapID=1, x=.1, y=.2 })
    ns.gathering:Record('Tailoring', 2589, { mapID=1, x=.7, y=.8 })
    ns.gathering:Record('Tailoring', 4306, { mapID=1, x=.3, y=.4 })
    clothMenu(s, 'First Aid').callback()
    eq(#ns.gathering:List(1), 1); eq(ns.gathering:List(1)[1].itemID, 4306)
    eq(clothMenu(s, 'Tailoring').selected(), false)
    clothMenu(s, 'Tailoring').callback()
    eq(clothMenu(s, 'First Aid').selected(), true); eq(#ns.gathering:List(1), 3)
    s.menu.buttons['Gathering map/Map materials/First Aid/Hide all materials']()
    eq(#ns.gathering:List(1), 1); eq(clothMenu(s, 'Tailoring').selected(), false)
    s.menu.buttons['Gathering map/Map materials/Tailoring/Show all materials']()
    eq(#ns.gathering:List(1), 3)
    s.menu.buttons['Gathering map/Map materials/Tailoring/Hide all materials']()
    eq(#ns.gathering:List(1), 0)
    s.menu.buttons['Gathering map/Map materials/First Aid/Show all materials']()
    eq(#ns.gathering:List(1), 2)
    eq(#ns.db.gathering.maps[1], 3)
    ns.ProfessionSwitches.Set('spots', 'Tailoring', false)               -- the spots switch of the character (0.6.145)
    eq(#ns.gathering:List(1), 1); eq(ns.gathering:List(1)[1].kind, 'FirstAid')
    ns.ProfessionSwitches.Set('spots', 'FirstAid', false)
    eq(#ns.gathering:List(1), 0)
end)

test('shared material migration preserves hidden choices and later edits across reloads', function()
    local saved = { schema=1, settings={ mapItems={ FirstAid={[2589]=true}, Tailoring={[2589]=false} } } }
    local s, ns = fixture(nil, saved); s:Start()
    ns.ProfessionSwitches.Set('spots', 'Tailoring', true)               -- not learned: switched on by hand, kept in the saved data
    ns.gathering:Record('FirstAid', 2589, { mapID=1, x=.1, y=.2 })
    ns.gathering:Record('Tailoring', 2589, { mapID=1, x=.7, y=.8 })
    eq(#ns.gathering:List(1), 0)
    eq(clothMenu(s, 'First Aid').selected(), false)
    clothMenu(s, 'First Aid').callback()
    eq(#ns.gathering:List(1), 2)
    s, ns = fixture(nil, saved); s:Start()
    eq(clothMenu(s, 'Tailoring').selected(), true); eq(#ns.gathering:List(1), 2)
    clothMenu(s, 'Tailoring').callback()
    s, ns = fixture(nil, saved); s:Start()
    eq(clothMenu(s, 'First Aid').selected(), false); eq(#ns.gathering:List(1), 0)
    eq(#ns.db.gathering.maps[1], 2)
end)

test('hidden shared materials still record observations and history for later display', function()
    local s, ns = fixture(); s:Start()
    ns.ProfessionSwitches.Set('spots', 'Tailoring', true)               -- not learned: switched on by hand
    clothMenu(s, 'Tailoring').callback()
    s.loot = { { itemID=2589, sources={'Creature-0-1-2-3-123-55',2} } }
    s:Event('LOOT_READY'); s:Event('LOOT_SLOT_CLEARED',1); s:Event('LOOT_CLOSED')
    eq(#ns.gathering:List(1), 0)
    eq(ns.history:Total(UnitGUID('player'),2589), 2)
    eq(ns.gathering:Count(1,'FirstAid'), 1); eq(ns.gathering:Count(1,'Tailoring'), 1)
    clothMenu(s, 'First Aid').callback()
    eq(#ns.gathering:List(1), 2)
end)

test('runtime rejects dungeon and raid observations and clears pending gathers on zone transitions', function()
    local s, ns = fixture()
    ns.Catalog.RegisterModule({ id = 'Mining', label = 'Mining', kind = 'profession',
        items = { [2770] = { professions = {}, recipes = {}, uses = {} } },
        recipes = {}, gatheringResources = { [2770] = 0 } })
    s:Start()
    for _, kind in ipairs({ 'party', 'raid', 'pvp' }) do
        s.inInstance, s.instanceType = true, kind
        s:Event('UNIT_SPELLCAST_SUCCEEDED', 'player', 'mine1', 2575)
        s:Event('LOOT_READY'); s:Event('LOOT_SLOT_CLEARED', 1); s:Event('LOOT_CLOSED')
        eq(#ns.gathering:List(1), 0)
    end
    s.inInstance, s.instanceType = false, 'none'
    s:Event('UNIT_SPELLCAST_SUCCEEDED', 'player', 'mine2', 2575)
    s:Event('PLAYER_ENTERING_WORLD')
    s:Event('LOOT_READY'); s:Event('LOOT_SLOT_CLEARED', 1); s:Event('LOOT_CLOSED')
    eq(#ns.gathering:List(1), 0)
end)

test('debug mode defaults off, writes to the saved log instead of chat and persists through reload', function()
    local s, ns = fixture(); s:Start()
    eq(ns.settings.debugMode, false); eq(ns.settings.debugChat, false)
    eq(#s.messages, 0)
    ns.Debug('hidden debug message'); eq(#s.messages, 0); eq(#ns.db.debugLog, 0)
    s.broker.OnClick({}, 'RightButton')
    local toggle = assert(s.menu.checkboxes['Debug mode'], 'Debug checkbox missing')
    eq(toggle.selected(), false); toggle.callback(); eq(ns.settings.debugMode, true)
    ns.Debug('logged debug message')
    eq(#s.messages, 0)   -- the physical log only, not the chat
    eq(#ns.db.debugLog, 1); assert(ns.db.debugLog[1]:find(' debug logged debug message', 1, true))
    local chat = assert(s.menu.checkboxes['Also show debug messages in chat'], 'chat repeat checkbox missing')
    eq(chat.selected(), false); chat.callback(); eq(ns.settings.debugChat, true)
    ns.Debug('visible debug message'); eq(s.message, 'visible debug message'); eq(#ns.db.debugLog, 2)
    chat.callback(); eq(ns.settings.debugChat, false)
    local saved = TitanGatheredForeverV3DB
    s, ns = fixture(nil, saved); s:Start(); eq(ns.settings.debugMode, true); eq(#ns.db.debugLog, 3)
    assert(ns.db.debugLog[3]:find(' modules buffs=', 1, true), ns.db.debugLog[3])   -- the modules loaded, written at login
    s.broker.OnClick({}, 'RightButton'); s.menu.checkboxes['Debug mode'].callback()
    local before, logged = #s.messages, #ns.db.debugLog
    ns.Debug('hidden again'); eq(#s.messages, before); eq(#ns.db.debugLog, logged)
    s, ns = fixture(nil, TitanGatheredForeverV3DB); s:Start(); eq(ns.settings.debugMode, false)
end)

test('debug mode logs important events and the log can be cleared from the menu', function()
    local s, ns = fixture(); s:Start()
    s:Event('BANKFRAME_OPENED'); s:Flush()
    eq(#ns.db.debugLog, 0)   -- nothing is written while debug mode is off
    ns.settings.debugMode = true
    s:Event('BANKFRAME_CLOSED'); s:Event('BAG_UPDATE_DELAYED'); s:Flush()
    local found = false
    for _, line in ipairs(ns.db.debugLog) do
        if line:find(' event BANKFRAME_CLOSED', 1, true) then found = true end
        assert(not line:find('BAG_UPDATE_DELAYED', 1, true), 'noisy event was logged')
    end
    assert(found, 'bank event was not logged')
    s.broker.OnClick({}, 'RightButton')
    local clear = assert(s.menu.buttons['Clear debug log'], 'clear button missing')
    s.messages = {}
    clear(); eq(#ns.db.debugLog, 0); assert(s.message:find('Debug log cleared', 1, true))
end)

test('without the Instances module /tgf instances says where the runs are', function()
    local s, ns = fixture(); s:Start()
    eq(ns.InstancesView, nil)
    SlashCmdList.TITANGATHEREDFOREVERV3('instances')
    assert(tostring(s.messages[#s.messages]):find('Instances module', 1, true), tostring(s.messages[#s.messages]))
end)

test('explicit status works with debug disabled while normal commands stay quiet', function()
    local s, ns = fixture(); s:Start()
    SlashCmdList.TITANGATHEREDFOREVERV3('refresh'); s:Flush(); eq(#s.messages, 0)
    SlashCmdList.TITANGATHEREDFOREVERV3('')
    eq(#s.messages, 1); assert(s.message:find('/tgf recipe <recipeID> [operations]', 1, true))
    assert(s.message:find('right-click menu', 1, true), 'help must point to the menu')
    assert(not s.message:find('/tgf refresh', 1, true), 'help must not list commands that need no parameter')
    local before = #s.messages
    SlashCmdList.TITANGATHEREDFOREVERV3('status')
    eq(#s.messages, before + 4); assert(s.message:find('Gathering spots: world map', 1, true))
    ns.settings.debugMode = true
    before = #s.messages
    local logged = #ns.db.debugLog
    SlashCmdList.TITANGATHEREDFOREVERV3('')
    eq(#s.messages, before)               -- the debug status goes to the log, not the chat
    eq(#ns.db.debugLog, logged + 4)
end)

test('configuration checkboxes are grouped in submenus', function()
    local s, ns = fixture()
    ns.Catalog.RegisterModule({ id = 'Mining', label = 'Mining', kind = 'profession',
        items = { [2770] = { professions = { 'Blacksmithing' }, recipes = {}, uses = {} } },
        recipes = {}, gatheringResources = { [2770] = 0 } })
    s:Start(); s.broker.OnClick({}, 'RightButton')
    for label, path in pairs(s.menu.paths) do assert(path ~= '', 'top-level checkbox: ' .. label) end
    eq(s.menu.paths['Show items with zero counts'], 'Display')
    eq(s.menu.paths['Show bank counts'], 'Display')
    eq(s.menu.paths['Tailoring'], 'Professions')
    eq(s.menu.paths['Auction items'], 'Additional items')
    eq(s.menu.paths['Show gathering spots on the world map'], 'Gathering map')
    eq(s.menu.paths['Show gathering spots on the minimap'], 'Gathering map')
    eq(s.menu.paths['Mining spots'], 'Gathering map/Professions')
    eq(s.menu.paths[plain(ns.Style.ItemName(2770))], 'Gathering map/Map materials/Mining')
    eq(s.menu.paths['Debug mode'], 'Diagnostics')
end)

test('world ore vein tooltip shows source-specific observed drops and clears recycled state',function()
    local s,ns=fixture();s:Start()
    s.itemNames[2770]='Copper Ore';s.itemNames[774]='Malachite';s.itemNames[818]='Tigerseye';s.itemNames[2771]='Tin Ore'
    assert(s.objectPost,'World-object tooltip callback was not registered')
    local function sample(id,items,complete,source,map,character)
        ns.history:Observe(character or UnitGUID('player'),'Miner',{id=id,kind='Mining',source=source or '1731',
            mapID=map or 1,instanceType='none',items=items,complete=complete~=false,at=100})
    end
    sample('one',{[2770]=2,[774]=1})
    sample('two',{[2770]=3})
    sample('partial',{[774]=20},false)
    sample('other vein',{[2771]=1,[818]=1},true,'1732')
    sample('other zone',{[2770]=1,[818]=1},true,'1731',2)
    sample('alt',{[2770]=1,[818]=1},true,'1731',1,'alt')
    local tip=CreateFrame('GameTooltip');tip:AddLine('Copper Vein')
    local data={id=1731,guid='GameObject-0-1-2-3-1731-9'}
    s.objectPost(tip,data)
    assert(contains(tip.lines,'Complete mining loot samples: 2'))
    assert(contains(tip.lines,'Copper Ore: 100.0% (2 / 2 samples); 5 items'))
    assert(contains(tip.lines,'Malachite: 50.0% (1 / 2 samples); 1 items'))
    assert(not contains(tip.lines,'Tigerseye:') and not contains(tip.lines,'Tin Ore:'),'Unrelated vein drops leaked')
    local count=#tip.lines;s.objectPost(tip,data);eq(#tip.lines,count)
    tip:ClearLines();tip:AddLine('Copper Vein');s.objectPost(tip,data);eq(#tip.lines,count)
    tip:ClearLines();tip:AddLine('Unrelated chest');s.objectPost(tip,{id=9999});eq(#tip.lines,1)
    tip:ClearLines();s.objectPost(tip,{id=1732,guid=data.guid});eq(#tip.lines,0)
    s.secret=data.guid;s.objectPost(tip,data);eq(#tip.lines,0);s.secret=nil
    s.objectPost(tip,{guid=data.guid});assert(contains(tip.lines,'Complete mining loot samples: 2'))
    tip:ClearLines();s.objectPost(tip,{id=1731});assert(contains(tip.lines,'Complete mining loot samples: 2'))
    ns.settings.historyTooltips=false;tip:ClearLines();s.objectPost(tip,data);eq(#tip.lines,0)
    ns.settings.historyTooltips=true;s.secret=data.id;s.objectPost(tip,data);eq(#tip.lines,0);s.secret=nil
    tip:ClearLines();ns.history.saved.characters[UnitGUID('player')].groups={}
    s.objectPost(tip,data);assert(contains(tip.lines,'n/a'),'An identified vein without current-character samples needs n/a')
end)

test('missing optional world-object tooltip enum preserves item tooltip registration',function()
    local s=fixture();Enum.TooltipDataType.Object=nil;s:Start()
    assert(s.post and not s.objectPost)
end)

test('learned profession names and ranks match while menu labels use gold', function()
    local s, ns = fixture()
    s.skills[197] = { name = 'Tailoring', rank = 68, maxRank = 75 }
    s:Start()
    s.broker.OnEnter({})
    local label = '|cffffd100Tailoring|r'
    local greenRank = '|cff20ff2068/75|r'
    assert(table.concat(ns.Titan.tooltip.lines, '\n'):find('|cff20ff20Tailoring|r ' .. greenRank, 1, true))
    s.broker.OnClick({}, 'RightButton')
    eq(s.menu.checkboxes['Tailoring 68/75'].label, label .. ' ' .. greenRank)
    s.skills[197].rank = 75
    s.broker.OnEnter({})
    assert(table.concat(ns.Titan.tooltip.lines, '\n'):find('|cff20ff20Tailoring|r |cff20ff2075/75|r', 1, true))
end)

test('map clear menu requires confirmation and captures the displayed map', function()
    local s, ns = fixture(); s:Start()
    local function node(mapID, kind)
        return { mapID = mapID, kind = kind, itemID = 2770, x = .4, y = .6, count = 1, lastSeen = 100 }
    end
    ns.gathering.saved.maps = { [1] = { node(1, 'Mining') },
        [2] = { node(2, 'Mining'), node(2, 'Herbs') } }
    local world = { mapID = 2, GetMapID = function(self) return self.mapID end }
    ns.Titan.ClearSpotsMenu({}, world)
    eq(#ns.gathering.saved.maps[2], 2)
    assert(s.menu.submenus['Clear Mining spots (1)'])
    s.menu.buttons['Confirm: clear 1 Mining spots']()
    eq(#ns.gathering.saved.maps[2], 1); eq(#ns.gathering.saved.maps[1], 1)
    ns.Titan.ClearSpotsMenu({}, world)
    world.mapID = 1
    s.menu.buttons['Confirm: clear 1 Herbalism spots']()
    eq(#ns.gathering.saved.maps[2], 1)
end)

test('money sources enter observed rates and instance history never creates map spots', function()
    local s, ns = fixture(); s:Start()
    s.loot = { { itemID = 2589, sources = { 'Creature-0-1-2-3-123-1', 2 } } }
    s:Event('LOOT_READY'); s:Event('LOOT_SLOT_CLEARED', 1); s:Event('LOOT_CLOSED')
    s.loot = { { sources = { 'Creature-0-1-2-3-123-2', 10 } } }
    s:Event('LOOT_READY'); s:Event('LOOT_SLOT_CLEARED', 1); s:Event('LOOT_CLOSED')
    local character = UnitGUID('player')
    eq(ns.history:Rates(character, 2589)[1].trials, 2)
    eq(ns.history:Rates(character, 2589)[1].percent, 50)
    s.inInstance, s.instanceType = true, 'party'
    local spots = #ns.db.gathering.maps[1]
    s.loot = { { itemID = 2589, sources = { 'Creature-0-1-2-3-123-3', 1 } } }
    s:Event('LOOT_READY'); s:Event('LOOT_SLOT_CLEARED', 1); s:Event('LOOT_CLOSED')
    eq(ns.history:Total(character, 2589), 3)
    eq(#ns.db.gathering.maps[1], spots)
    eq(#ns.history:Rates(character, 2589), 2) -- Instance outcomes are a separate source group.
end)

test('rare gathering outputs appear in lifetime, recipe-style tooltips and material controls', function()
    local s, ns = fixture()
    ns.Catalog.RegisterModule({ id='Mining',label='Mining',kind='profession',
        items={[2770]={professions={},recipes={},uses={}}},recipes={},gatheringResources={[2770]=0} })
    s:Start()
    local guid='GameObject-0-1-2-3-1731-1'
    s.loot={{itemID=2770,sources={guid,3}},{itemID=1210,sources={guid,1}}}
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','m1',2575)
    s:Event('LOOT_READY');s:Event('LOOT_SLOT_CLEARED',1);s:Event('LOOT_SLOT_CLEARED',2);s:Event('LOOT_CLOSED')
    s.loot={{itemID=2770,sources={guid,2}}}
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','m2',2575)
    s:Event('LOOT_READY');s:Event('LOOT_SLOT_CLEARED',1);s:Event('LOOT_CLOSED')
    eq(ns.history:Total(UnitGUID('player'),2770),5)
    local tip=CreateFrame('GameTooltip');s.post(tip,{id=1210})
    assert(contains(tip.lines,'Lifetime obtained: 1'));assert(contains(tip.lines,'50.0% (1 / 2 samples)'))
    assert(not contains(tip.lines,'Bags: 0'))
    s.broker.OnClick({},'RightButton')
    assert(ns.Sources.Items('Mining')[1210])
    ns.gathering:Clear(1,'Mining');eq(ns.history:Total(UnitGUID('player'),1210),1)
    ns.settings.historyTooltips=false;tip:ClearLines();s.post(tip,{id=1210})
    assert(not contains(tip.lines,'Lifetime obtained'))
end)
test('ordinary material sources map consuming professions and keep recording with maps hidden', function()
    local s, ns=fixture();s:Start()
    local function seen(kind) local n=0;for _,node in ipairs(ns.db.gathering.maps[1])do if node.kind==kind then n=n+node.count end end;return n end
    local guid='Creature-0-1-2-3-123-55'
    s.loot={{itemID=2589,sources={guid,2}}}
    s:Event('LOOT_READY');s:Event('LOOT_SLOT_CLEARED',1);s:Event('LOOT_CLOSED')
    eq(ns.history:Total(UnitGUID('player'),2589),2)
    assert(ns.gathering:Count(1,'Tailoring')>0);assert(ns.gathering:Count(1,'FirstAid')>0)
    ns.settings.showGatheringWorld=false;ns.settings.showGatheringMinimap=false;ns.UpdateGathering()
    s.loot={{itemID=2589,sources={'Creature-0-1-2-3-123-56',1}}}
    s:Event('LOOT_READY');s:Event('LOOT_SLOT_CLEARED',1);s:Event('LOOT_CLOSED')
    eq(ns.history:Total(UnitGUID('player'),2589),3);eq(seen('Tailoring'),2)
    assert(#ns.gathering:List(1)>0) -- Saved spots stay; each map layer applies its own switch.
    -- Old recording switches saved as off never stop collection.
    ns.settings.recordHistory=false;ns.settings.recordActions=false;ns.UpdateGathering();assert(ns.eventFrame.events.LOOT_READY)
    s.loot={{itemID=2589,sources={'Creature-0-1-2-3-123-57',1}}}
    s:Event('LOOT_READY');s:Event('LOOT_SLOT_CLEARED',1);s:Event('LOOT_CLOSED')
    eq(ns.history:Total(UnitGUID('player'),2589),4);eq(seen('Tailoring'),3)
    ns.settings.showGatheringWorld=true;ns.settings.showGatheringMinimap=true;ns.UpdateGathering();assert(#ns.gathering:List(1)>0)
end)
test('fishing catches use a zone denominator and never include purchasing events',function()
    local s,ns=fixture()
    ns.Catalog.RegisterModule({id='Fishing',label='Fishing',kind='profession',items={},recipes={}})
    s:Start();s.fishing=true
    s.loot={{itemID=6291,sources={'GameObject-0-1-2-3-35591-1',1}}}
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','f1',7620)
    s:Event('LOOT_READY');s:Event('LOOT_SLOT_CLEARED',1);s:Event('LOOT_CLOSED')
    s.loot={{itemID=45190,sources={'GameObject-0-1-2-3-35591-2',1}}}
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','f2',7620)
    s:Event('LOOT_READY');s:Event('LOOT_SLOT_CLEARED',1);s:Event('LOOT_CLOSED')
    local rates=ns.history:Rates(UnitGUID('player'),6291);eq(rates[1].percent,50)
    eq(ns.gathering:Count(1,'Fishing'),2)
    local quantity=ns.history:Total(UnitGUID('player'),6291)
    s:Event('BAG_UPDATE_DELAYED');s:Flush();eq(ns.history:Total(UnitGUID('player'),6291),quantity)
end)

test('profession settings saved as off never exclude samples for rare known items',function()
    local s,ns=fixture()
    ns.Catalog.RegisterModule({id='Mining',label='Mining',kind='profession',items={[1210]={professions={},recipes={},uses={}}},recipes={}})
    s:Start();ns.settings.historyProfessions.Mining=false;ns.UpdateGathering()
    s.loot={{itemID=1210,quality=3,sources={'Creature-0-1-2-3-123-81',1}}}
    s:Event('LOOT_READY');s:Event('LOOT_SLOT_CLEARED',1);s:Event('LOOT_CLOSED')
    ns.settings.historyProfessions.Mining=true;ns.UpdateGathering()
    s.loot={{itemID=1210,quality=3,sources={'Creature-0-1-2-3-123-82',1}}}
    s:Event('LOOT_READY');s:Event('LOOT_SLOT_CLEARED',1);s:Event('LOOT_CLOSED')
    eq(ns.history:Rates(UnitGUID('player'),1210)[1].trials,2)
end)
test('map visibility changes preserve an active history observation',function()
    local s,ns=fixture()
    ns.Catalog.RegisterModule({id='Mining',label='Mining',kind='profession',items={[2770]={professions={},recipes={},uses={}}},recipes={}})
    s:Start();s.loot={{itemID=2770,sources={'GameObject-0-1-2-3-1731-81',1}}}
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','mine',2575);s:Event('LOOT_READY')
    ns.settings.showGatheringWorld=false;ns.UpdateGathering()
    s:Event('LOOT_SLOT_CLEARED',1);s:Event('LOOT_CLOSED')
    eq(ns.history:Total(UnitGUID('player'),2770),1)
end)

test('action recording works independently without changing loot history or maps',function()
    local s,ns=fixture();s:Start()
    ns.settings.showGatheringWorld=false;ns.settings.showGatheringMinimap=false;ns.settings.recordHistory=false;ns.UpdateGathering()
    s:Event('UNIT_SPELLCAST_START','player','d1',13262)
    s:Event('UNIT_SPELLCAST_STOP','player','d1',13262)
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','d1',13262)
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','d1',13262)
    local r=ns.actions:Rows(UnitGUID('player'))[1];eq(r.attempts,1);eq(r.completed,1)
    eq(#ns.history:Totals(),0);eq(ns.gathering:Count(1,'Enchanting'),0)
    s.broker.OnClick({},'RightButton');assert(not s.menu.buttons['Profession actions'],'the actions window is part of Statistics now');assert(s.menu.buttons['Profession statistics'])
    assert(not s.menu.checkboxes['Record profession actions']);assert(not s.menu.checkboxes['Record Disenchanting actions'])
    ns.settings.recordActions=false;ns.settings.actionProfessions.Enchanting=false;ns.UpdateGathering()
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','d2',13262);eq(ns.actions:Rows()[1].attempts,2)
end)
test('old action switches keep pending outcomes and world transitions leave gaps',function()
    local s,ns=fixture();s:Start()
    s:Event('UNIT_SPELLCAST_START','player','d1',13262)
    ns.settings.recordActions=false;ns.UpdateGathering()
    ns.settings.recordActions=true;ns.UpdateGathering()
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','d1',13262)
    eq(ns.actions:Rows()[1].completed,1);eq(ns.actions:Rows()[1].unresolved,0)
    s:Event('UNIT_SPELLCAST_START','player','d2',13262);s:Event('PLAYER_LEAVING_WORLD')
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','d2',13262);eq(ns.actions:Rows()[1].completed,1)
end)
test('fishing channel stop and duplicate loot windows count one catch without taking loot',function()
    local s,ns=fixture()
    ns.Catalog.RegisterModule({id='Fishing',label='Fishing',kind='profession',items={},recipes={}})
    s:Start();s.fishing=true
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','fish',7620)
    s:Event('UNIT_SPELLCAST_CHANNEL_START','player','fish',7620)
    s:Event('UNIT_SPELLCAST_CHANNEL_STOP','player','fish',7620)
    s:Event('LOOT_READY');s:Event('LOOT_OPENED');s:Event('LOOT_CLOSED')
    local r=ns.actions:Rows()[1];eq(r.attempts,1);eq(r.completed,1);eq(r.stopped,0)
    eq(#ns.history:Totals(),0);eq(#ns.history:Rates(),0)
end)
test('map and history toggles preserve pending actions and hidden professions keep recording',function()
    local s,ns=fixture();s:Start()
    s:Event('UNIT_SPELLCAST_START','player','d1',13262)
    ns.settings.showGatheringWorld=false;ns.settings.recordHistory=false;ns.UpdateGathering()
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','d1',13262);eq(ns.actions:Rows()[1].completed,1)
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','notloaded',2575);eq(#ns.actions:Rows(),1)
    ns.settings.categories.Enchanting=false;ns.UpdateGathering()
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','hidden',13262);eq(ns.actions:Rows()[1].attempts,2)
end)

local function productionFixture()
    local s,ns=fixture()
    ns.Catalog.RegisterModule({id='Cooking',label='Cooking',kind='profession',items={},recipes={}})
    s:Start();return s,ns
end
local function produced(operation)
    return {operationID=operation or 1,itemID=2680,itemGUID='Item-meat',quantity=2,firstCraftReward=false,
        isEnchant=false,bonusCraft=false,multicraft=0}
end
test('dedicated production results enrich lifetime views without changing loot inventory or maps',function()
    local s,ns=productionFixture();local before=ns.inventory:Get(2680).bags
    s:Event('UNIT_SPELLCAST_START','player','cook',2536)
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','cook',2536)
    s:Event('TRADE_SKILL_ITEM_CRAFTED_RESULT',produced());s:Event('TRADE_SKILL_ITEM_CRAFTED_RESULT',produced())
    eq(ns.production:Total(UnitGUID('player'),2680),2);eq(ns.history:Total(UnitGUID('player'),2680),0)
    eq(#ns.history:Rates(),0);eq(ns.inventory:Get(2680).bags,before);eq(ns.gathering:Count(1,'Cooking'),0)
    local tip=CreateFrame('GameTooltip');s.post(tip,{id=2680});assert(contains(tip.lines,'Lifetime crafted: 2'))
    local rows=ns.Reports.Rows('history',UnitGUID('player'),'Cooking');eq(#rows,1);eq(rows[1].crafted,2);eq(rows[1].quantity,0)
    s.broker.OnClick({},'RightButton');assert(s.menu.buttons['Profession statistics'])
    assert(not s.menu.buttons['Crafting and cooking'])
    assert(not s.menu.checkboxes['Record production']);assert(not s.menu.checkboxes['Record Cooking production'])
end)
test('old production switches never stop collecting results',function()
    local s,ns=productionFixture()
    ns.settings.recordHistory=false;ns.settings.recordActions=false;ns.settings.showGatheringWorld=false;ns.settings.showGatheringMinimap=false;ns.UpdateGathering()
    s:Event('UNIT_SPELLCAST_START','player','first',2536);s:Event('UNIT_SPELLCAST_SUCCEEDED','player','first',2536)
    s:Event('TRADE_SKILL_ITEM_CRAFTED_RESULT',produced());eq(ns.production:Total(UnitGUID('player'),2680),2)
    s:Event('UNIT_SPELLCAST_START','player','paused',2536)
    ns.settings.productionProfessions.Cooking=false;ns.UpdateGathering()
    ns.settings.productionProfessions.Cooking=true;ns.UpdateGathering()
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','paused',2536)
    s:Event('TRADE_SKILL_ITEM_CRAFTED_RESULT',produced(2));eq(ns.production:Total(UnitGUID('player'),2680),4)
    ns.settings.recordProduction=false;ns.UpdateGathering();assert(ns.eventFrame.events.TRADE_SKILL_ITEM_CRAFTED_RESULT)
end)
test('unavailable protected and nonitem recipe metadata fail closed',function()
    local s,ns=productionFixture();eq(ns.Production.Recipe(2536).kind,'Cooking')
    C_TradeSkillUI.GetRecipeSchematic=function()return {recipeID=2536,recipeType=3,isRecraft=false,outputItemID=2680}end
    eq(ns.Production.Recipe(2536),nil)
    s.secret={};C_TradeSkillUI.GetRecipeSchematic=function()return s.secret end
    eq(ns.Production.Recipe(2536),nil);C_TradeSkillUI=nil
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','missing',2536);eq(#ns.production:Rows(),0)
end)
test('explicit recraft recipe metadata cannot be admitted as newly produced output',function()
    local s,ns=productionFixture()
    C_TradeSkillUI.GetRecipeInfo=function()return{recipeID=2536,name='Recraft',learned=true,isRecraft=true,
        isDummyRecipe=false,isGatheringRecipe=false,isEnchantingRecipe=false,isSalvageRecipe=false}end
    eq(ns.Production.Recipe(2536),nil)
end)
test('world changes seal production while ordinary display changes preserve it',function()
    local s,ns=productionFixture();s:Event('UNIT_SPELLCAST_START','player','cook',2536)
    ns.settings.showGatheringWorld=false;ns.settings.recordHistory=false;ns.UpdateGathering()
    s:Event('TRADE_SKILL_ITEM_CRAFTED_RESULT',produced());s:Event('UNIT_SPELLCAST_SUCCEEDED','player','cook',2536)
    eq(ns.production:Total(UnitGUID('player'),2680),2)
    s:Event('UNIT_SPELLCAST_START','player','leave',2536);s:Event('PLAYER_LEAVING_WORLD')
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','leave',2536);s:Event('TRADE_SKILL_ITEM_CRAFTED_RESULT',produced(2))
    eq(ns.production:Total(UnitGUID('player'),2680),2)
end)

test('selected recipe adds compact reagent context using live quantity and bank display scope',function()
    local s,ns=productionFixture()
    local callback=s.callbacks['ProfessionsRecipeListMixin.Event.OnRecipeSelected'];assert(callback)
    callback.fn(callback.owner,{recipeID=2536})
    local tip=CreateFrame('GameTooltip');s.post(tip,{id=2672})
    assert(contains(tip.lines,'For Spiced Wolf Meat: 2 per operation; missing 2 (Bags + Bank)'))
    ns.settings.showBank=false;tip:ClearLines();s.post(tip,{id=2672})
    assert(contains(tip.lines,'missing 2 (Bags)'));assert(not contains(tip.lines,'Bank:'))
    s:Event('TRADE_SKILL_DATA_SOURCE_CHANGING');tip:ClearLines();s.post(tip,{id=2672})
    assert(not contains(tip.lines,'For Spiced Wolf Meat'))
    eq(#ns.history:Totals(),0);eq(#ns.production:Totals(),0);eq(ns.gathering:Count(1,'Cooking'),0)
end)
test('recipe planner slash command validates syntax and supports current selection',function()
    local s,ns=productionFixture();local shown={}
    ns.CraftingView={Show=function(id,operations)shown[#shown+1]={id,operations}end,Refresh=function()end}
    SlashCmdList.TITANGATHEREDFOREVERV3('recipe 2536 3');eq(shown[1][1],2536);eq(shown[1][2],3)
    ns.Crafting.Select({recipeID=2536});SlashCmdList.TITANGATHEREDFOREVERV3('recipe');eq(shown[2][1],2536)
    SlashCmdList.TITANGATHEREDFOREVERV3('recipe 2536 1.5');eq(#shown,2)
    s.broker.OnClick({},'RightButton');assert(s.menu.buttons['Plan selected recipe reagents'])
end)
test('inventory refresh updates an open planner without creating a bank observation',function()
    local s,ns=productionFixture();local refreshed=0
    ns.CraftingView={Refresh=function()refreshed=refreshed+1 end}
    ns.settings.showBank=false;s:Event('BAG_UPDATE_DELAYED');s:Flush();assert(refreshed>0)
    eq(ns.inventory:Get(2672).bankState,'unknown');eq(ns.inventory.character.bank,nil)
end)
test('a profession switched off keeps an open recipe plan (the switch hides display only, 0.6.145)',function()
    local s,ns=productionFixture();local displayed=ns.Crafting.Plan(2536,1);assert(not displayed.error)
    ns.CraftingView={Refresh=function()displayed=ns.Crafting.Plan(2536,1)end}
    eq(ns.Catalog.Shown('Cooking'),false)                       -- Cooking is not learned: not shown, the plan still works
    s.broker.OnClick({},'RightButton');s.menu.checkboxes.Cooking.callback()
    eq(ns.Catalog.Shown('Cooking'),true);assert(not displayed.error);assert(#displayed.rows>0)
    s.menu.checkboxes.Cooking.callback()
    eq(ns.Catalog.Shown('Cooking'),false);assert(not displayed.error);assert(#displayed.rows>0)
end)
test('native selection follows highest learned rank while explicit recipe IDs stay exact',function()
    local s,ns=productionFixture()
    Professions={GetHighestLearnedRecipe=function(info)eq(info.recipeID,2536);return{recipeID=2537}end}
    local callback=s.callbacks['ProfessionsRecipeListMixin.Event.OnRecipeSelected']
    callback.fn(callback.owner,{recipeID=2536,nextRecipeID=2537});eq(ns.Crafting.selectedID,2537)
    ns.Crafting.Select({recipeID=2536});eq(ns.Crafting.selectedID,2536)
    Professions=nil;callback.fn(callback.owner,{recipeID=2536,nextRecipeID=2537});eq(ns.Crafting.selectedID,nil)
end)

test('statistics export slash and menu are user initiated and defaults exclude identity',function()
    local s,ns=productionFixture();local opens=0
    ns.ExportView={Show=function()opens=opens+1 end}
    SlashCmdList.TITANGATHEREDFOREVERV3('export');eq(opens,1)
    s.broker.OnClick({},'RightButton');assert(s.menu.buttons['Export statistics'])
    s.menu.buttons['Export statistics']();eq(opens,2)
    local d=ns.Export.Current({});eq(d.selection.scope,'character');eq(d.selection.includeIdentity,false)
    eq(d.addon.interface,16001);eq(#ns.history:Totals(),0);eq(#ns.production:Totals(),0)
end)

test('flight points are independently enabled and persist with no profession modules', function()
    local s,ns=fixture(nil,nil,false,true);s:Start()
    eq(ns.settings.flightPoints,true);eq(#ns.Catalog.Modules(),0)
    s.broker.OnClick({},'RightButton')
    local option=s.menu.checkboxes['Show flight points'];assert(option,'Missing independent flight-points toggle')
    eq(s.menu.paths['Show flight points'],'Flight points')
    local gathering=ns.settings.showGatheringWorld
    option.callback();eq(ns.settings.flightPoints,false);eq(ns.settings.showGatheringWorld,gathering)
    local saved=TitanGatheredForeverV3DB
    local again,loaded=fixture(nil,saved,false,true);again:Start();eq(loaded.settings.flightPoints,false)
    loaded.settings.showGatheringWorld=false;again.broker.OnClick({},'RightButton')
    again.menu.checkboxes['Show flight points'].callback();eq(loaded.settings.flightPoints,true)
    eq(loaded.settings.showGatheringWorld,false)
end)

test('icon appearance window is available from slash and menu and saves independently',function()
    local s,ns=fixture();s:Start();local opens=0
    ns.IconConfig={Show=function()opens=opens+1 end}
    SlashCmdList.TITANGATHEREDFOREVERV3('icons');eq(opens,1)
    s.broker.OnClick({},'RightButton');assert(s.menu.buttons['Icon appearance...'])
    s.menu.buttons['Icon appearance...']();eq(opens,2)
    ns.PinStyle.Save({world={size=24,shape='square',border=true}})
    local again,loaded=fixture(nil,TitanGatheredForeverV3DB);again:Start()
    eq(loaded.PinStyle.Get('world').size,24);eq(loaded.PinStyle.Get('world').border,true)
    eq(loaded.PinStyle.Get('minimap').size,14);eq(loaded.PinStyle.Get('flight').size,18)
end)

test('mining maps ore rather than stone or gem while retaining all output statistics',function()
    local s,ns=fixture()
    ns.Catalog.RegisterModule({id='Mining',label='Mining',kind='profession',recipes={},
        items={[2770]={professions={},recipes={},uses={}},[2835]={professions={},recipes={},uses={}},
               [1210]={professions={},recipes={},uses={}}},gatheringResources={[2770]=0}})
    s:Start();local guid='GameObject-0-1-2-3-1731-91'
    s.loot={{itemID=2835,sources={guid,2}},{itemID=1210,sources={guid,1}},{itemID=2770,sources={guid,3}}}
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','ore-first',2575);s:Event('LOOT_READY')
    for i=1,3 do s:Event('LOOT_SLOT_CLEARED',i)end;s:Event('LOOT_CLOSED')
    local nodes=ns.gathering:List(1);eq(#nodes,1);eq(nodes[1].itemID,2770)
    eq(ns.history:Total(UnitGUID('player'),2770),3);eq(ns.history:Total(UnitGUID('player'),2835),2)
    eq(ns.history:Total(UnitGUID('player'),1210),1)
    s.loot={{itemID=2770,sources={guid,3}},{itemID=2835,sources={guid,2}}}
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','ore-second',2575);s:Event('LOOT_READY')
    s:Event('LOOT_SLOT_CLEARED',1);s:Event('LOOT_SLOT_CLEARED',2);s:Event('LOOT_CLOSED')
    nodes=ns.gathering:List(1);eq(#nodes,1);eq(nodes[1].itemID,2770);eq(nodes[1].count,2)
    eq(ns.history:Total(UnitGUID('player'),2835),4)
end)
test('stone-only partial mining loot does not invent an ore marker and reopening records actual ore',function()
    local s,ns=fixture()
    ns.Catalog.RegisterModule({id='Mining',label='Mining',kind='profession',recipes={},
        items={[2770]={professions={},recipes={},uses={}},[2835]={professions={},recipes={},uses={}}},
        gatheringResources={[2770]=0}})
    s:Start();local guid='GameObject-0-1-2-3-1731-92'
    s.loot={{itemID=2835,sources={guid,1}},{itemID=2770,sources={guid,3}}}
    s:Event('UNIT_SPELLCAST_SUCCEEDED','player','partial-ore',2575);s:Event('LOOT_READY')
    s:Event('LOOT_SLOT_CLEARED',1);s:Event('LOOT_CLOSED');eq(#ns.gathering:List(1),0)
    s.loot={{itemID=2770,sources={guid,3}}};s:Event('LOOT_READY');s:Event('LOOT_SLOT_CLEARED',1);s:Event('LOOT_CLOSED')
    local nodes=ns.gathering:List(1);eq(#nodes,1);eq(nodes[1].itemID,2770)
    eq(ns.history:Total(UnitGUID('player'),2835),1);eq(ns.history:Total(UnitGUID('player'),2770),3)
end)

test('mining marker selection preserves known scarce resources and ordinary material locations',function()
    local s,ns=fixture()
    ns.Catalog.RegisterModule({id='Mining',label='Mining',kind='profession',recipes={},
        items={[2770]={professions={},recipes={},uses={}},[2835]={professions={},recipes={},uses={}},
               [249391]={professions={},recipes={},uses={}}},gatheringResources={[2770]=0,[249391]=1}})
    s:Start()
    local function record(id,kind,item,x)
        ns.Sources.Record({id=id,kind=kind,source='1731',mapID=1,x=x,y=.5,at=100,
            complete=true,instanceType='none',items={[item]=2}})
    end
    local spy=dofile('tests/daily_stub.lua')();ns.Daily=spy
    record('stone-only','Mining',2835,.1);eq(#ns.gathering:List(1),0)
    record('known-scarce','Mining',249391,.3);eq(ns.gathering:List(1)[1].itemID,249391)
    record('ordinary-stone','Loot',2835,.8);eq(#ns.gathering:List(1),2)
    eq(ns.history:Total(UnitGUID('player'),2835),4)
    -- The daily record takes its items from the loot messages (Daily.LootMessage), not from the gathering records.
    eq(#spy.Calls('Items'),0)
end)

test('single inventory source suppresses totals and panel counts have no spaced slashes',function()
 local s,ns=fixture();s:Start();s:Event('BANKFRAME_OPENED');s:Flush()
 s.bags[0]={};s:Event('BAG_UPDATE_DELAYED');s:Flush()
 local tip=CreateFrame('GameTooltip');s.post(tip,{id=2589})
 assert(contains(tip.lines,'Bank: 7'));assert(not contains(tip.lines,'Total:'))
 ns.settings.showZero=true;tip:ClearLines();s.post(tip,{id=2589})
 assert(not contains(tip.lines,'Total:'))
 s.broker.OnEnter({});assert(contains(ns.Titan.tooltip.lines,'0/7'))
 assert(not contains(ns.Titan.tooltip.lines,' / '))
end)
test('supporting tooltip lines use small fonts without shrinking item counts',function()
 local s,ns=fixture();s:Start()
 ns.history:Observe(UnitGUID('player'),'A',{id='tip',kind='Mining',source='656333',mapID=1,at=100,complete=true,items={[2589]=1}})
 s:Event('BANKFRAME_OPENED');s:Flush();s:Event('BANKFRAME_CLOSED');s:Flush()
 local tip=CreateFrame('GameTooltip');s.post(tip,{id=2589})
 local found=0
 for i,line in ipairs(tip.lines)do
  local region=_G[tip:GetName()..'TextLeft'..i]
  if plain(line):find('Bank last observed:',1,true)or plain(line):find('Observed complete loot samples',1,true)then
   eq(region.font,'GameFontHighlightSmall');found=found+1
  elseif plain(line):find('Bags:',1,true)then assert(region.font~='GameFontHighlightSmall')end
 end
 eq(found,2);assert(not contains(tip.lines,'source #'))
 s.broker.OnEnter({});local panel=ns.Titan.tooltip
 eq(_G[panel:GetName()..'TextLeft'..panel:NumLines()].font,'GameFontHighlightSmall')
end)
test('PvP history recording is always on persistent and preserves existing observations',function()
 local s,ns=fixture();s:Start();s.broker.OnClick({},'RightButton')
 assert(not s.menu.checkboxes['Record PvP lifetime history'],'collection has no switch')
 local honor='Enemy dies, honorable kill Rank: Private (Estimated Honor Points: 42)'
 s:Event('CHAT_MSG_COMBAT_HONOR_GAIN',honor)
 eq(ns.pvp:Snapshot(UnitGUID('player')).worldKills,1)
 -- A saved recordPvP=false from an older version no longer stops collection.
 ns.settings.recordPvP=false
 s.deathRecap={{{sourceName='Enemy',sourceFlags=0x00000440,overkill=3}}}
 s:Event('CHAT_MSG_COMBAT_HONOR_GAIN',honor,'','','','','','','','','','second');s:Event('PLAYER_DEAD')
 eq(ns.pvp:Snapshot(UnitGUID('player')).worldKills,2);eq(ns.pvp:Snapshot(UnitGUID('player')).deaths.total,1)
 eq(#ns.gathering.saved.maps[1],1)
 local again,loaded=fixture(16001,TitanGatheredForeverV3DB);again:Start()
 eq(loaded.pvp:Snapshot(UnitGUID('player')).worldKills,2)
 loaded.settings.recordHistory=false
 again:Event('CHAT_MSG_COMBAT_HONOR_GAIN',honor,'','','','','','','','','','resumed')
 eq(loaded.pvp:Snapshot(UnitGUID('player')).worldKills,3)
end)
for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS ' .. #tests .. ' host/tooltip integration tests')
