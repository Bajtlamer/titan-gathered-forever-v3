local _, ns = ...
-- The vendor-ready numbers in the game's profession window: a gold +n on each recipe row whose crafts become possible
-- by buying only goods a vendor sells (n is the number of crafts the purchase adds to the game's count), the vendor section in the row's
-- tooltip, and a "Vendor-ready: n" button in the window header that opens those recipes in the Crafting profit tab.
-- A soft green or gold band marks the rows craftable now or after a vendor trip (Rows.Band).
-- Only our own label and band are added to a row; the game's text and list are never changed. Display only: the switches
-- vendorReadyRows and vendorReadyButton hide it.
local Rows = {}
ns.RecipeRows = Rows

local function log(stage, details)
    local entries = ns.db and ns.db.professionLog
    if type(entries) ~= 'table' then return end
    local entry = { at = time and time() or 0, stage = stage }
    for key, value in pairs(details or {}) do entry[key] = value end
    entries[#entries + 1] = entry
    while #entries > 12 do table.remove(entries, 1) end
end

local function result(recipeID)
    if not recipeID or not ns.VendorReady then return nil end
    return ns.VendorReady.Index(ns.characterID)[recipeID]
end

-- Adds or updates the label of one recipe row frame.
function Rows.Decorate(frame)
    if type(frame) ~= 'table' then return end
    if not frame.GetElementData then
        if not Rows.noDataLogged then Rows.noDataLogged = true; log('rows-no-data') end
        return
    end
    local recipeID = ns.ProfessionButton and ns.ProfessionButton.RecipeOf(frame)
    frame.tgfRecipeID = recipeID
    local ready = ns.settings and ns.settings.vendorReadyRows ~= false and result(recipeID)
    Rows.Band(frame, ready)
    local label = frame.tgfVendor
    if not label then
        if not (ready and ready.after) then return end
        label = frame:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
        frame.tgfVendor = label
        if frame.HookScript then
            frame:HookScript('OnEnter', Rows.OnEnter)
            frame:HookScript('OnLeave', Rows.OnLeave)
        end
    end
    if ready and ready.after then
        label:ClearAllPoints()
        -- the game's text and its width can be secret values: never computed with unless public
        local count, name = frame.Count, frame.Label
        local width = name and name.GetStringWidth and name:GetStringWidth()
        if count and count.IsShown and count:IsShown() then
            label:SetPoint('LEFT', count, 'RIGHT', 3, 0)
        elseif ns.IsPublic(width) and type(width) == 'number' then
            label:SetPoint('LEFT', name, 'LEFT', width + 4, 0)
        else
            label:SetPoint('RIGHT', frame, 'RIGHT', -4, 0)
        end
        -- the crafts the vendor trip adds to the game's own count ([1] +4 is five after buying); the game writes its
        -- count in brackets, so the plus marks the number as the addon's
        label:SetText(ns.Style.Text(ns.Style.gold, '+' .. (ready.after - (ready.now or 0))))
        label:Show()
    else
        label:Hide()
    end
end

-- A soft band under the row: green when the bags allow a craft now, gold when a vendor trip would, as in Crafting
-- profit. It lies in the background layer, so the name keeps the game's difficulty colour. The frame is reused while
-- scrolling, so a row without a band clears the one it had.
function Rows.Band(frame, ready)
    local Browser = ns.ProfitBrowser
    if not (Browser and Browser.Band and Browser.PaintBand) then return end
    local kind = ready and Browser.Band(ready) or nil
    if not frame.band then
        if not kind or not frame.CreateTexture then return end
        frame.band = frame:CreateTexture(nil, 'BACKGROUND', nil, -8)
        frame.band:SetAllPoints(frame)
    end
    Browser.PaintBand(frame, kind)
end

-- After the game's own tooltip of the row: what to buy. The game shows a row tooltip only for some rows (a name cut
-- short), so when the tooltip belongs to no one this row gets one of its own with the recipe name, hidden on leave.
function Rows.OnEnter(frame)
    local ready = ns.settings and ns.settings.vendorReadyRows ~= false and result(frame.tgfRecipeID)
    if not (ready and ready.after) or not GameTooltip then return end
    if not GameTooltip:IsOwned(frame) then
        if GameTooltip:IsShown() and GameTooltip:GetOwner() then return end   -- another frame's tooltip: left alone
        GameTooltip:SetOwner(frame, 'ANCHOR_RIGHT')
        local name = frame.Label and frame.Label.GetText and frame.Label:GetText()
        if ns.IsPublic(name) and type(name) == 'string' then GameTooltip:AddLine(name) end
        Rows.ownTooltip = frame
    end
    ns.VendorReady.TooltipSection(GameTooltip, ready)
    GameTooltip:Show()
end

function Rows.OnLeave(frame)
    if Rows.ownTooltip == frame then
        Rows.ownTooltip = nil
        if GameTooltip then GameTooltip:Hide() end
    end
end

local function scrollBox()
    local frame = _G.ProfessionsFrame
    local list = frame and frame.CraftingPage and frame.CraftingPage.RecipeList
    return list and list.ScrollBox
end

function Rows.Refresh()
    local frame = _G.ProfessionsFrame
    if frame and frame.IsShown and not frame:IsShown() then return end
    local box = scrollBox()
    if box and box.ForEachFrame then pcall(box.ForEachFrame, box, Rows.Decorate) end
    Rows.SyncButton()
end

-- The profession of the open window: that of the selected recipe, else of the window's base profession.
function Rows.KindOfOpen()
    local id = ns.Crafting and ns.Crafting.selectedID
    local recipe = id and ns.Catalog and (ns.Catalog.Book()[id] or ns.Catalog.ExtraRecipes()[id])
    if recipe then return recipe[2] end
    local api = C_TradeSkillUI
    local ok, info = pcall(api and api.GetBaseProfessionInfo or error)
    if ok and type(info) == 'table' and ns.Crafting.SKILL_KINDS then return ns.Crafting.SKILL_KINDS[info.professionID] end
end

function Rows.ButtonText(count) return 'Vendor-ready: ' .. count end

function Rows.OpenList()
    if ns.ProfitBrowser then ns.ProfitBrowser.ShowVendorReady(Rows.KindOfOpen()) end
end

-- visible: whether the header of the window is shown (the Reagents button follows it); nil reads it from that button.
function Rows.SyncButton(visible)
    local button = Rows.button
    if not button then return end
    if visible == nil then
        local reagents = ns.ProfessionButton and ns.ProfessionButton.button
        visible = reagents and reagents.IsShown and reagents:IsShown() or false
    end
    local count = 0
    if visible and ns.settings and ns.settings.vendorReadyButton ~= false and ns.VendorReady then
        local kind = Rows.KindOfOpen()
        if kind then count = ns.VendorReady.Count(ns.characterID, kind) end
    end
    if count > 0 then button:SetText(Rows.ButtonText(count)) end
    button:SetShown(count > 0)
end

-- Once the profession window and the Reagents button exist: the header button, the scroll box callbacks.
function Rows.Attach()
    if Rows.attached then return true end
    local box, reagents = scrollBox(), ns.ProfessionButton and ns.ProfessionButton.button
    if not box or not reagents then return false end
    Rows.attached = true
    local button = CreateFrame('Button', nil, UIParent, 'UIPanelButtonTemplate')
    Rows.button = button
    button:SetSize(120, 20)
    button:SetPoint('RIGHT', reagents, 'LEFT', -4, 0)
    if button.SetFrameStrata then button:SetFrameStrata(reagents:GetFrameStrata()) end
    if button.SetFrameLevel then button:SetFrameLevel(reagents:GetFrameLevel()) end
    button:SetScript('OnClick', Rows.OpenList)
    button:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_BOTTOM')
        GameTooltip:AddLine('Recipes ready after a vendor trip')
        GameTooltip:AddLine('You have the other materials; only goods a vendor sells are missing. Click for the list with what to buy.', 1, 1, 1, true)
        GameTooltip:Show()
    end)
    button:SetScript('OnLeave', function() GameTooltip:Hide() end)
    reagents:HookScript('OnShow', function() Rows.Refresh() end)
    reagents:HookScript('OnHide', function() Rows.SyncButton(false) end)
    -- One way to hear of new rows: the data range callback, else a hook after the box updates.
    local hooked = false
    if ScrollBoxListMixin and ScrollBoxListMixin.Event and box.RegisterCallback then
        hooked = pcall(box.RegisterCallback, box, ScrollBoxListMixin.Event.OnDataRangeChanged, Rows.Refresh, Rows)
    end
    if not hooked and box.Update and hooksecurefunc then hooksecurefunc(box, 'Update', Rows.Refresh) end
    log('rows-attached', { rangeCallback = hooked, update = box.Update ~= nil })
    Rows.Refresh()
    return true
end

function Rows.Initialize()
    if Rows.frame or not CreateFrame then return end
    local frame = CreateFrame('Frame')
    Rows.frame = frame
    frame:SetScript('OnEvent', function(_, event, name)
        if event == 'ADDON_LOADED' and name ~= 'Blizzard_Professions' then return end
        if Rows.attached then
            if event == 'TRADE_SKILL_SHOW' or event == 'TRADE_SKILL_DATA_SOURCE_CHANGED' then Rows.Refresh() end
            return
        end
        if C_Timer then C_Timer.After(0.1, Rows.Attach) else Rows.Attach() end
    end)
    for _, event in ipairs({ 'ADDON_LOADED', 'TRADE_SKILL_SHOW', 'TRADE_SKILL_DATA_SOURCE_CHANGED' }) do
        frame:RegisterEvent(event)
    end
    Rows.Attach()
end
