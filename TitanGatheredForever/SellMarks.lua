local _, ns = ...
-- While a merchant window is open, the addon icon in the top right corner marks every bag item that sells better to
-- the vendor (the top left corner holds the game's junk coin and upgrade arrow): the auction
-- house would leave no more after its fee than the vendor pays plus a margin (ns.settings.sellMargin, 5 % by default).
-- An item without a vendor price, bound, or missing from the last auction scan is not marked: no data, no offer. A line
-- under the merchant window says what the border means, or asks for an auction scan when there is none. Display only:
-- the option sellMarks hides it. The marks are drawn on the game's own bag buttons and on Bagnon's (Bagnon.Item.Update);
-- the frames found are logged in ns.db.sellMarksLog for the live check.
local Marks = { open = false, marked = 0, painted = {}, lit = {}, bagnon = setmetatable({}, { __mode = 'k' }) }
ns.SellMarks = Marks

Marks.OLD = 7 * 86400
-- The mark: by default the small gold coin of the game's junk mark (and Bagnon's), on the right instead of the left,
-- so the side tells the reason: left is junk, right sells better to a vendor than on the auction house. Poor items are
-- never marked, so the two coins never share a slot. The option sellIcon chooses a coin stack, a vendor bag or the
-- addon icon instead.
Marks.JUNK_ATLAS = 'bags-junkcoin'
Marks.ICONS = { junk = 'junk', coins = 'Interface\\Icons\\INV_Misc_Coin_02', bag = 'Interface\\GossipFrame\\VendorGossipIcon',
    addon = 'Interface\\AddOns\\TitanGatheredForever\\Artwork\\AddonIcon' }
function Marks.Icon()
    return Marks.ICONS[ns.settings and ns.settings.sellIcon] or Marks.ICONS.junk
end

local function enabled() return not (ns.settings and ns.settings.sellMarks == false) end

function Marks.Margin()
    local margin = ns.settings and ns.settings.sellMargin
    return type(margin) == 'number' and margin >= 0 and margin or 5
end

-- { mark, vendor, net } for an item, or nil when there is nothing to compare.
function Marks.Decide(itemID, bound, quality)
    if not ns.IsPublic(itemID) or type(itemID) ~= 'number' or bound == true then return nil end
    if quality == 0 then return nil end                     -- junk: the game's coin on the left marks it
    local vendor = ns.Economy and ns.Economy.VendorSell(itemID)
    local auction = vendor and ns.Economy.Auction(itemID)
    if not auction or type(auction.net) ~= 'number' then return nil end
    return { mark = auction.net <= vendor * (1 + Marks.Margin() / 100), vendor = vendor, net = auction.net }
end

local function scannedAt()
    local saved = ns.AuctionScan and ns.db and ns.db.auction
    return type(saved) == 'table' and type(saved.at) == 'number' and saved.at or nil
end

-- The line under the merchant window. count: the items marked now.
function Marks.Note(count)
    local Style = ns.Style
    local at = scannedAt()
    if not at then
        return Style.Label('Sell marks: no auction prices yet. Open the auction house and press ') .. Style.Value('Scan')
            .. Style.Label(' to see what sells better to a vendor.')
    end
    count = count or 0
    local age = math.max(0, (time and time() or at) - at)
    local icon = Marks.Icon()
    icon = icon == 'junk' and ('|A:' .. Marks.JUNK_ATLAS .. ':14:14|a') or Style.Icon(icon)
    local text = icon .. Style.Label(' marks ') .. Style.Value(count)
        .. Style.Label(count == 1 and ' item that sells' or ' items that sell') .. Style.Label(' better to a vendor than on the auction house (margin ')
        .. Style.Value(Marks.Margin() .. ' %') .. Style.Label(', auction scan ') .. Style.Date(ns.AuctionScan.Age(age))
    if age > Marks.OLD then text = text .. Style.Label(', scan again for current prices') end
    return text .. Style.Label(').')
end

-- The shown bag frames of the game and their item buttons: { { button, bag, slot } }, and the frame names for the log.
local function buttons()
    local frames, names, result = {}, {}, {}
    if _G.ContainerFrameCombinedBags then frames[#frames + 1] = _G.ContainerFrameCombinedBags end
    for index = 1, 13 do
        local frame = _G['ContainerFrame' .. index]
        if frame then frames[#frames + 1] = frame end
    end
    for _, frame in ipairs(frames) do
        if frame.IsShown and frame:IsShown() then
            local name = frame.GetName and frame:GetName() or '?'
            names[#names + 1] = name
            local function add(button)
                if type(button) ~= 'table' then return end
                local bag = button.GetBagID and button:GetBagID() or (frame.GetID and frame:GetID())
                local slot = button.GetID and button:GetID()
                if ns.IsPublic(bag) and ns.IsPublic(slot) and type(bag) == 'number' and type(slot) == 'number' then
                    result[#result + 1] = { button = button, bag = bag, slot = slot }
                end
            end
            if frame.EnumerateValidItems then
                for _, button in frame:EnumerateValidItems() do add(button) end
            else
                for index = 1, 36 do add(_G[name .. 'Item' .. index]) end
            end
        end
    end
    return result, table.concat(names, ',')
end

local function paint(button, on)
    local border = button.tgfSell
    if not border then
        if not on then return end
        border = button:CreateTexture(nil, 'OVERLAY', nil, 7)
        border:SetPoint('TOPRIGHT', button, 'TOPRIGHT', -2, -2)
        button.tgfSell = border
    end
    if on then
        local icon = Marks.Icon()
        local width = button.GetWidth and button:GetWidth()
        width = ns.IsPublic(width) and type(width) == 'number' and width > 0 and width or 37
        local size = math.max(12, math.floor(width * 0.45 + 0.5))
        local w, h = size, size
        if icon == 'junk' then
            -- the same picture and size as the slot's own junk coin, where the button has one
            local junk = button.JunkIcon
            local atlas = junk and junk.GetAtlas and junk:GetAtlas()
            border:SetAtlas(ns.IsPublic(atlas) and type(atlas) == 'string' and atlas or Marks.JUNK_ATLAS)
            if junk and junk.GetSize then
                local jw, jh = junk:GetSize()
                if ns.IsPublic(jw) and ns.IsPublic(jh) and type(jw) == 'number' and type(jh) == 'number' and jw > 0 and jh > 0 then
                    w, h = jw, jh
                end
            end
        else
            border:SetTexture(icon)
        end
        border:SetSize(w, h)
    end
    Marks.painted[button] = true
    Marks.lit[button] = on or nil
    if on then border:Show() else border:Hide() end
end

local function count()
    local n = 0
    for _ in pairs(Marks.lit) do n = n + 1 end
    return n
end

local function clear()
    for button in pairs(Marks.painted) do paint(button, false) end
    Marks.marked = 0
end

local function log(names, count, marked)
    if type(ns.db) ~= 'table' then return end
    ns.db.sellMarksLog = ns.db.sellMarksLog or {}
    local list = ns.db.sellMarksLog
    local last = list[#list]
    if last and last.frames == names and last.buttons == count and last.marked == marked then return end
    list[#list + 1] = { at = time and time() or 0, frames = names, buttons = count, marked = marked }
    while #list > 10 do table.remove(list, 1) end
end

local function note(text)
    local frame = _G.MerchantFrame
    if not frame or not frame.CreateFontString then return end
    if not Marks.noteText then
        Marks.noteText = frame:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
        Marks.noteText:SetPoint('TOP', frame, 'BOTTOM', 0, -4)
        Marks.noteText:SetWidth(frame.GetWidth and frame:GetWidth() or 340)
        if Marks.noteText.SetJustifyH then Marks.noteText:SetJustifyH('LEFT') end
    end
    if text then Marks.noteText:SetText(text); Marks.noteText:Show() else Marks.noteText:Hide() end
end

-- One Bagnon item button: Bagnon keeps what the slot holds in button.info.
function Marks.Decorate(button)
    if type(button) ~= 'table' then return end
    Marks.bagnon[button] = true
    local on = false
    if Marks.open and enabled() then
        local info = button.info
        local decision = type(info) == 'table' and Marks.Decide(info.itemID, info.isBound, ns.IsPublic(info.quality) and info.quality or nil) or nil
        on = decision ~= nil and decision.mark
    end
    if on or button.tgfSell then paint(button, on) end
    if Marks.open and enabled() then
        Marks.marked = count()
        if not Marks.refreshing then note(Marks.Note(Marks.marked)) end
    end
end

function Marks.Refresh()
    if not Marks.open or not enabled() then clear(); note(nil); return end
    local list, names = buttons()
    local api = C_Container and C_Container.GetContainerItemInfo
    for _, entry in ipairs(list) do
        local info = api and api(entry.bag, entry.slot)
        local decision = type(info) == 'table' and Marks.Decide(info.itemID, info.isBound, ns.IsPublic(info.quality) and info.quality or nil) or nil
        local on = decision ~= nil and decision.mark
        if on or entry.button.tgfSell then paint(entry.button, on) end
    end
    Marks.refreshing = true
    local bagnon = 0
    for button in pairs(Marks.bagnon) do
        if not button.IsVisible or button:IsVisible() then bagnon = bagnon + 1; Marks.Decorate(button)
        elseif button.tgfSell then paint(button, false) end
    end
    Marks.refreshing = nil
    Marks.marked = count()
    if bagnon > 0 then names = (names ~= '' and (names .. ',') or '') .. 'Bagnon' end
    log(names, #list + bagnon, Marks.marked)
    note(Marks.Note(Marks.marked))
end

local function hookBagnon()
    local item = _G.Bagnon and _G.Bagnon.Item
    if Marks.bagnonHooked or type(item) ~= 'table' or type(item.Update) ~= 'function' or not hooksecurefunc then return end
    Marks.bagnonHooked = true
    hooksecurefunc(item, 'Update', function(button) pcall(Marks.Decorate, button) end)
end

function Marks.MerchantShown()
    hookBagnon()
    Marks.open = true
    if enabled() and not scannedAt() and not Marks.told then
        Marks.told = true
        ns.Print(Marks.Note())
    end
    Marks.Refresh()
end

function Marks.MerchantClosed()
    Marks.open = false
    Marks.Refresh()
end

-- The bag frames open with the merchant window and redraw their buttons on their own: the marks follow them.
function Marks.Initialize()
    if Marks.hooked then return end
    Marks.hooked = true
    local function hook(frame)
        if not frame or not frame.HookScript then return end
        frame:HookScript('OnShow', function() if Marks.open then Marks.Refresh() end end)
        if frame.UpdateItems and hooksecurefunc then
            hooksecurefunc(frame, 'UpdateItems', function() if Marks.open then Marks.Refresh() end end)
        end
    end
    hook(_G.ContainerFrameCombinedBags)
    for index = 1, 13 do hook(_G['ContainerFrame' .. index]) end
    hookBagnon()
    if hooksecurefunc and _G.ContainerFrame_Update then
        hooksecurefunc('ContainerFrame_Update', function() if Marks.open then Marks.Refresh() end end)
    end
end
