-- The green border on bag items that sell better to a vendor than on the auction house, while a merchant is open.
local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end
local function strip(text)
    text = tostring(text):gsub('|r', ''):gsub('|A[^|]*|a', '')
    for _, color in ipairs({ 'gold', 'white', 'green', 'gray', 'orange' }) do text = text:gsub('|c' .. color, '') end
    return text
end

local SECRET = setmetatable({}, { __index = function() error('indexed a secret value') end })

local function fresh(prices, vendors, scannedAt)
    local ns = { settings = {}, db = { auction = scannedAt and { at = scannedAt } or nil }, printed = {},
        IsPublic = function(value) return value ~= SECRET end }
    ns.Print = function(text) ns.printed[#ns.printed + 1] = text end
    ns.Style = { gray = 'gray', orange = 'orange' }
    dofile('tests/style_stub.lua')(ns.Style)
    ns.Economy = { CUT = 0.05,
        VendorSell = function(id) return vendors[id] end,
        Auction = function(id) local p = prices[id]; return p and { min = p, n = 3, net = p * 0.95 } or nil end }
    ns.AuctionScan = { Age = function(seconds) return math.floor(seconds / 86400) .. ' d ago' end }
    time = function() return 10 * 86400 end
    assert(loadfile('TitanGatheredForever/SellMarks.lua'))('TitanGatheredForever', ns)
    return ns, ns.SellMarks
end

test('an item is marked when the auction leaves no more than the vendor pays plus the margin', function()
    -- vendor 100c; auctions 110c (104.5 after fee), 120c (114 after fee); no auction; no vendor price
    local _, M = fresh({ [1] = 110, [2] = 120, [4] = 50 }, { [1] = 100, [2] = 100, [3] = 100 }, 9 * 86400)
    eq(M.Margin(), 5)
    eq(M.Decide(1).mark, true)                                         -- 104.5 <= 105
    eq(M.Decide(2).mark, false)                                        -- 114 > 105
    eq(M.Decide(1, true), nil)                                         -- bound: the auction house refuses it
    eq(M.Decide(3), nil)                                               -- not in the scan: no data, no offer
    eq(M.Decide(4), nil)                                               -- no vendor price
    eq(M.Decide(SECRET), nil); eq(M.Decide(nil), nil)
    eq(M.Decide(1, false, 0), nil)                                     -- poor quality: the junk coin of the game marks it
    eq(M.Decide(1, false, 1).mark, true)
    local ns2, M2 = fresh({ [1] = 110 }, { [1] = 100 }, 1)
    ns2.settings.sellMargin = 0
    eq(M2.Decide(1).mark, false)                                       -- 104.5 > 100 without a margin
    ns2.settings.sellMargin = 10
    eq(M2.Decide(2), nil)
end)

test('the merchant note asks for a scan without one, and gives the margin and the age with one', function()
    local ns, M = fresh({}, {}, nil)
    eq(strip(M.Note()), 'Sell marks: no auction prices yet. Open the auction house and press Scan to see what sells better to a vendor.')
    ns.db.auction = { at = 8 * 86400 }
    eq(strip(M.Note(3)), ' marks 3 items that sell better to a vendor than on the auction house (margin 5 %, auction scan 2 d ago).')
    ns.db.auction = { at = 1 * 86400 }
    eq(strip(M.Note(1)), ' marks 1 item that sells better to a vendor than on the auction house (margin 5 %, auction scan 9 d ago, scan again for current prices).')
    ns.AuctionScan = nil
    eq(strip(M.Note()), 'Sell marks: no auction prices yet. Open the auction house and press Scan to see what sells better to a vendor.')
end)

local function texture()
    local t = { shown = false }
    function t:SetTexture(path) self.texture = path; self.atlas = nil end
    function t:SetAtlas(name) self.atlas = name; self.texture = nil end
    function t:SetBlendMode() end
    function t:SetVertexColor() end
    function t:SetPoint() end
    function t:SetSize(w) self.width = w end
    function t:ClearAllPoints() end
    function t:Show() self.shown = true end
    function t:Hide() self.shown = false end
    return t
end
local function button(bag, slot)
    local b = { bag = bag, slot = slot }
    function b:GetBagID() return self.bag end
    function b:GetID() return self.slot end
    function b:GetWidth() return 37 end
    function b:CreateTexture() self.created = (self.created or 0) + 1; return texture() end
    return b
end

test('while a merchant is open the bag buttons are marked, and closing clears them; the frames are logged', function()
    local ns, M = fresh({ [1] = 110, [2] = 120 }, { [1] = 100, [2] = 100 }, 9 * 86400)
    local items = { [0] = { [1] = { itemID = 1 }, [2] = { itemID = 2 }, [3] = { itemID = 1, isBound = true }, [4] = { itemID = 1, quality = 0 } } }
    C_Container = { GetContainerItemInfo = function(bag, slot) return items[bag] and items[bag][slot] end }
    local a, b, c, empty = button(0, 1), button(0, 2), button(0, 3), button(0, 4)
    local list = { a, b, c, empty }
    ContainerFrameCombinedBags = { IsShown = function() return true end, GetName = function() return 'Combined' end,
        EnumerateValidItems = function() local i = 0 return function() i = i + 1; if list[i] then return i, list[i] end end end }
    M.MerchantShown()
    eq(a.tgfSell.shown, true); eq(b.tgfSell, nil); eq(c.tgfSell, nil); eq(empty.tgfSell, nil)
    eq(M.marked, 1)
    eq(ns.db.sellMarksLog[1].frames, 'Combined'); eq(ns.db.sellMarksLog[1].buttons, 4); eq(ns.db.sellMarksLog[1].marked, 1)
    items[0][1] = { itemID = 2 }; M.Refresh()
    eq(a.tgfSell.shown, false); eq(a.created, 1)                       -- a slot that changed loses its mark
    items[0][1] = { itemID = 1 }; M.Refresh(); eq(a.tgfSell.shown, true)
    M.MerchantClosed()
    eq(a.tgfSell.shown, false)
    M.Refresh(); eq(a.tgfSell.shown, false)                            -- nothing is marked while no merchant is open
    ns.settings.sellMarks = false
    M.MerchantShown(); eq(a.tgfSell.shown, false)
    ContainerFrameCombinedBags, C_Container = nil, nil
end)

test('Bagnon item buttons get the mark when Bagnon updates them, and lose it when the merchant closes', function()
    local ns, M = fresh({ [1] = 110, [2] = 120 }, { [1] = 100, [2] = 100 }, 9 * 86400)
    local function hookTable(target, name, fn)
        local original = target[name]
        target[name] = function(...) local a, b, c = original(...); fn(...); return a, b, c end
    end
    hooksecurefunc = function(target, name, fn) if type(target) == 'table' then hookTable(target, name, fn) end end
    Bagnon = { Item = { Update = function() end } }
    M.Initialize()
    local function item(itemID, bound)
        local b = button(0, 1)
        b.GetBagID = nil
        function b:GetBag() return 0 end
        function b:IsVisible() return true end
        b.info = { itemID = itemID, isBound = bound }
        return b
    end
    local good, other, bound = item(1), item(2), item(1, true)
    Bagnon.Item.Update(good); eq(good.tgfSell, nil)                    -- no merchant open: nothing
    M.MerchantShown()
    eq(good.tgfSell.shown, true); eq(other.tgfSell, nil); eq(bound.tgfSell, nil)   -- known buttons are repainted
    Bagnon.Item.Update(other); Bagnon.Item.Update(bound)
    eq(other.tgfSell, nil); eq(bound.tgfSell, nil)
    good.info = { itemID = 2 }; Bagnon.Item.Update(good); eq(good.tgfSell.shown, false)   -- the slot changed
    good.info = { itemID = 1 }; Bagnon.Item.Update(good); eq(good.tgfSell.shown, true)
    eq(M.marked, 1)
    M.MerchantClosed(); eq(good.tgfSell.shown, false)
    Bagnon, hooksecurefunc = nil, nil
end)

test('the mark icon is the gold coins unless another is chosen, and a change repaints the marks', function()
    local ns, M = fresh({ [1] = 110 }, { [1] = 100 }, 9 * 86400)
    eq(M.Icon(), 'junk')
    ns.settings.sellIcon = 'coins'
    eq(M.Icon(), 'Interface\\Icons\\INV_Misc_Coin_02')
    C_Container = { GetContainerItemInfo = function() return { itemID = 1 } end }
    local slot = button(0, 1)
    ContainerFrameCombinedBags = { IsShown = function() return true end, GetName = function() return 'Combined' end,
        EnumerateValidItems = function() local done return function() if not done then done = true return 1, slot end end end }
    M.MerchantShown(); eq(slot.tgfSell.texture, 'Interface\\Icons\\INV_Misc_Coin_02')
    ns.settings.sellIcon = 'bag'; M.Refresh(); eq(slot.tgfSell.texture, 'Interface\\GossipFrame\\VendorGossipIcon')
    ns.settings.sellIcon = 'addon'; eq(M.Icon(), 'Interface\\AddOns\\TitanGatheredForever\\Artwork\\AddonIcon')
    ns.settings.sellIcon = 'nonsense'; eq(M.Icon(), 'junk')
    -- the junk coin: the same picture and size as the slot's own junk icon, on the right
    local junk = button(0, 1)
    junk.JunkIcon = { GetAtlas = function() return 'bags-junkcoin' end, GetSize = function() return 15, 14 end }
    ns.settings.sellIcon = nil
    ContainerFrameCombinedBags.EnumerateValidItems = function() local done return function() if not done then done = true return 1, junk end end end
    M.Refresh(); eq(junk.tgfSell.atlas, 'bags-junkcoin'); eq(junk.tgfSell.width, 15)
    local plain = button(0, 1)
    ContainerFrameCombinedBags.EnumerateValidItems = function() local done return function() if not done then done = true return 1, plain end end end
    M.Refresh(); eq(plain.tgfSell.atlas, 'bags-junkcoin')            -- no junk icon to copy: the game's atlas
    M.MerchantClosed()
    ContainerFrameCombinedBags, C_Container = nil, nil
end)

test('without a scan nothing is marked and the chat says it once per session', function()
    local ns, M = fresh({}, { [1] = 100 }, nil)
    C_Container = { GetContainerItemInfo = function() return { itemID = 1 } end }
    M.MerchantShown(); M.MerchantClosed(); M.MerchantShown()
    eq(#ns.printed, 1)
    C_Container = nil
end)

test('the named buttons of a classic container frame are found without EnumerateValidItems', function()
    local _, M = fresh({ [1] = 100 }, { [1] = 100 }, 9 * 86400)
    C_Container = { GetContainerItemInfo = function() return { itemID = 1 } end }
    local slot = button(nil, 2)
    slot.GetBagID = nil
    ContainerFrame1 = { IsShown = function() return true end, GetName = function() return 'ContainerFrame1' end,
        GetID = function() return 1 end }
    ContainerFrame1Item1 = slot
    M.MerchantShown()
    eq(slot.tgfSell.shown, true)
    ContainerFrame1, ContainerFrame1Item1, C_Container = nil, nil, nil
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS sell marks ' .. #tests .. ' checks')
