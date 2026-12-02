local ns = { IsPublic = function(value) return value ~= 'secret' end }
assert(loadfile('TitanGatheredForever_EquipAssistant/Gear.lua'))('TitanGatheredForever_EquipAssistant', ns)
local gear = ns.EquipAssistant
local function item(equip, agility, stamina, itemID)
    return {
        equip = equip, itemID = itemID or 1, usable = true, required = 10,
        stats = { agility = agility, stamina = stamina, strength = 0, intellect = 0, spirit = 0, armor = 0 },
    }
end
local character = { level = 30, dualWield = true }
local head = item('INVTYPE_HEAD', 8, 4)
local better = item('INVTYPE_HEAD', 12, 4)
local row = gear.Evaluate(better, {[1] = head}, character, 'agility', nil, 500)
assert(row and row.delta.agility == 4 and row.before == 8 and row.after == 12 and row.price == 500)
assert(gear.Evaluate(better, {[1] = head}, character, nil).gain == 4)
assert(not gear.Evaluate(head, {[1] = head}, character, 'agility'))
assert(not gear.Evaluate(better, {[1] = head}, character, 'agility', 10))
assert(not gear.Evaluate(better, {}, character, 'agility'))

local zeroAgility = item('INVTYPE_HEAD', 0, 40)
assert(not gear.Evaluate(zeroAgility, {[1] = head}, character, 'agility'))
assert(not gear.Evaluate(zeroAgility, {[1] = item('INVTYPE_HEAD', -5, 0)}, character, 'agility'))
assert(gear.Evaluate(zeroAgility, {[1] = head}, character, 'stamina').gain == 36)

-- Respect the stricter level reported by the auction group or the exact item.
assert(not gear.Evaluate(better, {[1] = head}, character, 'agility', 1, 500, 31))
assert(gear.Evaluate(better, {[1] = head}, character, 'agility', 1, 500, 30).required == 30)
better.required = 31
assert(not gear.Evaluate(better, {[1] = head}, character, 'agility', 1, 500, 20))
better.required = 10

better.stats.stamina = 3
assert(gear.Evaluate(better, {[1] = head}, character, 'agility'))
assert(not gear.Evaluate(better, {[1] = head}, character, nil))
better.stats.stamina = 4
better.stats.armor = nil
local missing
row, missing = gear.Evaluate(better, {[1] = head}, character, nil)
assert(not row and missing)
assert(gear.Evaluate(better, {[1] = head}, character, 'agility'))
better.required = 31
assert(not gear.Evaluate(better, {[1] = head}, character, 'agility'))
better.required, better.usable = 10, false
assert(not gear.Evaluate(better, {[1] = head}, character, 'agility'))

local equippedChest = item('INVTYPE_CHEST', 8, 8)
local leatherChest = item('INVTYPE_CHEST', 12, 8)
local clothRobe = item('INVTYPE_ROBE', 15, 8)
equippedChest.armor, leatherChest.armor, clothRobe.armor = 'Leather', 'Leather', 'Cloth'
assert(gear.Evaluate(leatherChest, {[5] = equippedChest}, character, 'agility', 5, 500, 20, 'match').gain == 4)
assert(not gear.Evaluate(clothRobe, {[5] = equippedChest}, character, 'agility', 5, 500, 20, 'match'))
assert(gear.Evaluate(clothRobe, {[5] = equippedChest}, character, 'agility', 5, 500, 20, 'any').gain == 7)
assert(gear.Evaluate(clothRobe, {[5] = equippedChest}, character, 'agility', 5, 500, 20, 'Cloth').gain == 7)
assert(not gear.Evaluate(clothRobe, {[5] = equippedChest}, character, 'agility', 5, 500, 31, 'Cloth'))

local weaker = item('INVTYPE_FINGER', 3, 0, 20)
local stronger = item('INVTYPE_FINGER', 9, 0, 21)
local ring = item('INVTYPE_FINGER', 10, 0, 21)
assert(gear.Evaluate(ring, {[11] = weaker, [12] = stronger}, character, 'agility').slot == 11)
ring.unique = true
assert(gear.Evaluate(ring, {[11] = weaker, [12] = stronger}, character, 'agility').slot == 12)
ring.unique, ring.category, ring.limit = false, 9, 1
stronger.category = 9
assert(gear.Evaluate(ring, {[11] = weaker, [12] = stronger}, character, 'agility').slot == 12)
assert(not gear.Evaluate(ring, {[11] = weaker, [12] = false}, character, 'agility'))

local sword, shield = item('INVTYPE_WEAPON', 7, 0), item('INVTYPE_SHIELD', 4, 0)
local weapon = item('INVTYPE_2HWEAPON', 10, 0)
assert(not gear.Evaluate(weapon, {[16] = sword, [17] = shield}, character, 'agility'))
weapon.stats.agility = 13
row = gear.Evaluate(weapon, {[16] = sword, [17] = shield}, character, 'agility')
assert(row and row.gain == 2 and row.extra == shield and row.before == 11)
local offhand = item('INVTYPE_WEAPONOFFHAND', 9, 0)
assert(not gear.Evaluate(offhand, {[16] = sword, [17] = shield}, {level = 30, dualWield = false}, 'agility'))
assert(not gear.Evaluate(offhand, {[16] = weapon, [17] = shield}, character, 'agility'))
assert(gear.Evaluate(offhand, {[16] = sword, [17] = shield}, character, 'agility').slot == 17)

local links, calls = { 'item:25:0:1', 'item:25:0:2', 'item:25:0:1', 'item:28', false }, 0
local api = {
    EquipLocation = function(id) return id == 28 and '' or 'INVTYPE_HEAD' end,
    AuctionLink = function(index) calls = calls + 1; return links[index] end,
}
local draft = gear.NewSnapshot()
for index = 1, 5 do gear.Capture(draft, index, index == 4 and 28 or 25, 100 - index, api) end
assert(calls == 4 and #draft.listings == 2 and draft.listings[1].price == 97 and draft.listings[2].price == 98)
assert(draft.missingLinks == 1 and not gear.snapshot)
gear.Publish(draft, 123)
assert(gear.snapshot.at == 123 and gear.snapshot.byVariant == nil)

-- The client reads the exact variant link and distinguishes unavailable data from an absent stat.
Enum = { ItemClass = { Armor = 4 }, ItemArmorSubclass = { Cloth = 1, Leather = 2, Mail = 3, Plate = 4 } }
C_Item = {
    GetItemInfo = function() return 'Helmet', nil, 2, 20, 15, nil, nil, nil, 'INVTYPE_HEAD', nil, nil, 4, 2 end,
    GetItemInfoInstant = function() return 25, nil, nil, 'INVTYPE_HEAD', nil, 4, 2 end,
    GetItemStats = function(link) if link == 'item:25:0:1' then return { ITEM_MOD_AGILITY_SHORT = 4 } end end,
    GetItemUniquenessByID = function() return false end, GetItemUniqueness = function() return 0, 0 end,
}
C_TooltipInfo = { GetHyperlink = function() return { lines = {{ leftText = '64 Armor' }} } end }
RESISTANCE0_NAME = 'Armor'
local metadata = gear.Client.Item('item:25:0:1')
assert(metadata.required == 15 and metadata.level == 20 and metadata.stats.agility == 4)
assert(metadata.stats.stamina == 0 and metadata.stats.armor == 64 and metadata.armor == 'Leather')
local equipLocation, armorType = gear.Client.EquipLocation(25)
assert(equipLocation == 'INVTYPE_HEAD' and armorType == 'Leather')
assert(not gear.Client.Item('item:25:0:2'))

-- Exercise the scanner callback without changing price aggregation or publishing a cancelled scan.
assert(loadfile('TitanGatheredForever_AuctionItems/AuctionScan.lua'))('Auction', ns)
local Scan = ns.AuctionScan
local queue, saved, now = {}, nil, 100
gear.Client.EquipLocation, gear.Client.AuctionLink = api.EquipLocation, api.AuctionLink
local scanner = Scan.New {
    Open = function() return true end, Now = function() return now end, Clock = function() return now end,
    LastRequest = function() return nil end, SetLastRequest = function() end, Replicate = function() end,
    Count = function() return 2 end,
    Item = function(position) return 25, 1, 600 - position end,
    Keep = function() return true end, Reagent = function() return false end,
    Save = function(result) saved = result end, Changed = function() end, Say = function() end,
    GearConsumer = function() return gear end,
    After = function(delay, callback) if delay == 0 then queue[#queue + 1] = callback end end,
}
Scan.STEP = 1
assert(scanner:Request())
scanner:Updated()
assert(#queue == 1 and gear.snapshot == draft)
scanner:Closed()
table.remove(queue, 1)()
assert(gear.snapshot == draft and saved == nil)
assert(scanner:Request())
scanner:Updated()
table.remove(queue, 1)()
assert(#gear.snapshot.listings == 2 and gear.snapshot.at == now)
local minimum, count = Scan.Unpack(saved.others[25])
assert(minimum == 598 and count == 2)
print('Equip Assistant: variant scans, eligible replacements, direct-stat upgrades and cancellation passed.')

-- The Buy entry connects a completed snapshot to the two views and hands a selected result to native search.
assert(loadfile('TitanGatheredForever/Style.lua'))('TitanGatheredForever', ns)
ns.settings = {}
ns.Economy = { Coin = tostring }
local printed, searchText, searches, window = {}, nil, 0, nil
ns.Print = function(message) printed[#printed + 1] = message end
time = function() return 100 end
date = os.date
C_Timer = { After = function(_, callback) queue[#queue + 1] = callback end }
local function frame()
    return {
        events = {}, SetSize = function() end, SetPoint = function(self, ...) self.point = {...} end,
        SetText = function(self, text) self.text = text end, SetFrameLevel = function(self, level) self.level = level end,
        GetFrameLevel = function() return 1 end, SetShown = function(self, shown) self.hidden = not shown end,
        SetScript = function(self, name, fn) self[name] = fn end,
        HookScript = function(self, name, fn) self[name] = fn end,
        RegisterEvent = function(self, name) self.events[name] = true end,
        IsShown = function(self) return not self.hidden end, Hide = function(self) self.hidden = true end,
    }
end
CreateFrame = function(_, _, parent) local result = frame(); result.parent = parent; return result end
hooksecurefunc = function(object, method, handler)
    local original = object[method]
    object[method] = function(...) original(...); handler(...) end
end
AuctionHouseFrameDisplayMode = { Buy = 1, Sell = 2, ItemBuy = 3 }
AuctionHouseFrame = frame()
AuctionHouseFrame.SetDisplayMode = function(self, mode) self.mode = mode end
AuctionHouseFrame.GetDisplayMode = function(self) return self.mode end
AuctionHouseFrame:SetDisplayMode(1)
AuctionHouseFrame.SetSearchText = function(_, value) searchText = value; return true end
AuctionHouseFrame.SearchBar = { SearchButton = {
    IsEnabled = function() return true end, Click = function() searches = searches + 1 end,
} }
local helmet = item('INVTYPE_HEAD', 8, 3)
helmet.name, helmet.link = 'Old helmet', 'item:25'
local upgrade = item('INVTYPE_HEAD', 12, 3)
upgrade.name, upgrade.link = 'New helmet', 'item:26'
gear.Client.Equipped = function() return { [1] = helmet }, {} end
gear.Client.Character = function() return character end
gear.Client.Item = function() return upgrade end
gear.Client.Usable = function() return true end
ns.AuctionScan.instance = scanner
ns.ListWindow = { Create = function(spec)
    window = { mode = 'stat', spec = spec, window = frame() }
    window.window.hidden = true
    window.window.footer = frame()
    window.Current = function() return spec.modes[window.mode == 'stat' and 1 or 2] end
    window.Show = function() window.window.hidden = false end
    window.Refresh = function()
        local mode = window.Current()
        window.results = mode.rows(window)
        window.window.footer:SetText(mode.footer())
    end
    window.SetMode = function(value) window.mode = value end
    return window
end }
local liveSlot, liveStat, liveArmor
gear.Live = {
    Status = function() end, OnEvent = function() end, Cancel = function() end,
    CanContinue = function() return false end,
    Start = function(slot, stat, armor) liveSlot, liveStat, liveArmor = slot, stat, armor end,
}
assert(loadfile('TitanGatheredForever_EquipAssistant/View.lua'))('TitanGatheredForever_EquipAssistant', ns)
gear.Initialize()
gear.frame:OnEvent('AUCTION_HOUSE_SHOW')
assert(gear.button and gear.frame.events.PLAYER_EQUIPMENT_CHANGED)
assert(gear.button.parent == AuctionHouseFrame and gear.button.point[1] == 'BOTTOMRIGHT'
    and gear.button.level > AuctionHouseFrame:GetFrameLevel())
assert(gear.button:IsShown(), 'Buy must expose the button even without a browse-result child')
AuctionHouseFrame:SetDisplayMode(AuctionHouseFrameDisplayMode.Sell)
assert(not gear.button:IsShown())
AuctionHouseFrame:SetDisplayMode(AuctionHouseFrameDisplayMode.ItemBuy)
assert(gear.button:IsShown())
gear.button:OnClick()
while #queue > 0 do table.remove(queue, 1)() end
assert(window.spec.standalone and #window.results == 2 and window.results[1].gain == 4)
assert(window.Current().cells(window.results[1])[5]:find('8 to 12 Agility', 1, true))
window.spec.filters[2].set(1)
window.window.liveButton:OnClick()
assert(liveSlot == 1 and liveStat == 'agility' and liveArmor == 'match')
assert(window.Current().default.column == 8 and not window.Current().default.descending)
assert(window.Current().columns[8][1] == 'Buyout')
window.spec.filters[3].set('Cloth')
window.window.liveButton:OnClick()
assert(liveArmor == 'Cloth')
window.spec.filters[3].set('match')
while #queue > 0 do table.remove(queue, 1)() end
window.SetMode('all')
while #queue > 0 do table.remove(queue, 1)() end
assert(#window.results == 2 and window.results[1].delta.agility == 4)
window.Current().click(window.results[1])
assert(searchText == 'New helmet' and searches == 1 and window.window.hidden and #printed == 1)
gear.Open()
assert(window.window:IsShown())
print('Equip Assistant: Buy panel, both filter modes and native search handoff passed.')

-- Progress counts distinct variants and continues when an item loads during a comparison.
while #queue > 0 do table.remove(queue, 1)() end
local function footerText()
    return (window.window.footer.text:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', ''))
end
local refreshed, requestedID = false, nil
C_Item.RequestLoadItemDataByID = function(id) requestedID = id end
gear.Client.Item = function(link)
    if link == 'item:26:1' and not refreshed then return nil end
    return upgrade
end
local snapshot = gear.NewSnapshot()
for index = 1, 120 do
    local link = 'item:26:' .. index
    snapshot.listings[index] = { itemID = 26, link = link, variant = link, price = 100 }
end
gear.Publish(snapshot, now)
assert(footerText():find('Comparing gear: 0% (0 of 120 variants)', 1, true))
table.remove(queue, 1)()
assert(requestedID == 26 and footerText():find('41% (50 of 120 variants)', 1, true))
refreshed = true
gear.frame:OnEvent('ITEM_DATA_LOAD_RESULT', 26)
assert(#queue == 1, 'Item arrival must not interrupt the comparison')
table.remove(queue, 1)()
assert(footerText():find('83% (100 of 120 variants)', 1, true))
table.remove(queue, 1)()
assert(#window.results == 119 and not footerText():find('Comparing gear', 1, true))
while #queue > 0 do table.remove(queue, 1)() end
assert(#window.results == 120 and not footerText():find('Comparing gear', 1, true))
print('Equip Assistant: comparison progress and deferred item refresh passed.')


-- Use the native Usable Only result for live eligibility. The generic item usability call used by
-- the full scan must not turn a verified live upgrade into an empty result.
window.SetMode('stat')
window.spec.filters[2].set(1)
while #queue > 0 do table.remove(queue, 1)() end
local listing = { itemID = 26, link = 'item:26:verified', variant = 'item:26:verified', price = 100 }
gear.Live.snapshot = { slot = 1, source = 'live', armorChoice = 'match', nativeUsable = true, at = now, missingLinks = 0,
    listings = {listing}, diagnostics = {browse = 1, groups = 1, checked = 1, variants = 1} }
gear.Client.Usable = function() return false end
gear.LiveChanged(gear.Live.snapshot)
while #queue > 0 do table.remove(queue, 1)() end
assert(#window.results == 1 and window.results[1].gain == 4)
assert(footerText():find('Groups 1/1', 1, true) and footerText():find('Variants 1', 1, true))
print('Equip Assistant: native usability and live result counts passed.')
