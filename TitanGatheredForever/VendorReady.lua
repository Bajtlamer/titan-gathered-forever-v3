local _, ns = ...
-- Recipes ready after a vendor trip: the character holds the other materials and lacks only goods a vendor sells.
-- A good counts as vendor-sold for the character's side when a merchant of that side (or a neutral one) was seen
-- selling it in unlimited stock for money, or, failing that, when the Classic vendor seed says a vendor of that side
-- sells it. A merchant recorded before sides were saved does not count. Without complete knowledge no number is given.
local VendorReady = {}
ns.VendorReady = VendorReady

local SIDE_BIT = { Alliance = 1, Horde = 2 }

function VendorReady.Side()
    local side = UnitFactionGroup and UnitFactionGroup('player')
    if side == 'Alliance' or side == 'Horde' then return side end
end

-- What is known about buying an item: nil, or { source = 'seen'|'classic', unit = copper or nil, vendor = {...} };
-- a Classic entry has no price.
-- Kept per item and side until the next change (Invalidate): the saved merchants are read once, not per recipe.
local sold = {}
local NONE = {}
function VendorReady.Sold(itemID, side)
    if not SIDE_BIT[side] then return end
    local key = side .. ':' .. tostring(itemID)
    local known = sold[key]
    if known == nil then
        known = VendorReady.ReadSold(itemID, side) or NONE
        sold[key] = known
    end
    if known ~= NONE then return known end
end

function VendorReady.ReadSold(itemID, side)
    local best
    for npcID, saw in pairs(ns.db and ns.db.npcs or {}) do
        if type(saw) == 'table' and (saw.side == side or saw.side == 'Neutral') then
            for _, good in ipairs(saw.goods or {}) do
                if good.itemID == itemID and good.stock == nil and not good.extendedCost then
                    local unit = good.price and good.price / (good.stack or 1) or nil
                    if not best or (unit and (not best.unit or unit < best.unit)) then
                        local where = ns.NpcSources and ns.NpcSources.Location and ns.NpcSources.Location(npcID)
                        best = { source = 'seen', unit = unit,
                            vendor = { npcID = npcID, name = saw.name or ('NPC ' .. npcID), zone = where and where.zone } }
                    end
                end
            end
        end
    end
    if best then return best end
    local seed = ns.VendorSeed and ns.VendorSeed.items and ns.VendorSeed.items[itemID]
    if type(seed) == 'table' and type(seed[1]) == 'number' and math.floor(seed[1] / SIDE_BIT[side]) % 2 == 1 then
        -- No price: WoW Forever vendors ask other prices than Classic (Coarse Thread 100c against 10c), so the price
        -- stays unknown until a merchant of the side was seen selling it.
        return { source = 'classic' }
    end
end

-- reagents: { { itemID, perCraft }, ... }. Returns { now, after, buy, cost, estimated }; now is nil when the bags are
-- unknown, after is nil unless more crafts become possible by buying only vendor goods.
function VendorReady.Recipe(reagents, inventory, side, useBank)
    local result = { buy = {} }
    if type(reagents) ~= 'table' or #reagents == 0 or not inventory then return result end
    local rows, now, limit, anyOther = {}, math.huge, math.huge, false
    for _, reagent in ipairs(reagents) do
        local itemID, perCraft = reagent[1], reagent[2]
        local ok, count = pcall(inventory.Get, inventory, itemID)
        if not ok or type(count) ~= 'table' or count.bagsState == 'unknown' or type(count.bags) ~= 'number'
            or type(perCraft) ~= 'number' or perCraft < 1 then
            return result
        end
        local bank = type(count.bank) == 'number' and count.bank or 0
        local have = count.bags + (useBank and bank or 0)
        local crafts = math.floor(have / perCraft)
        now = math.min(now, crafts)
        local sold = VendorReady.Sold(itemID, side)
        rows[#rows + 1] = { itemID = itemID, perCraft = perCraft, have = have, bank = not useBank and bank or 0,
            crafts = crafts, sold = sold }
        if not sold then anyOther = true; limit = math.min(limit, crafts) end
    end
    result.now = now
    if not anyOther or limit <= now then return result end
    -- Every reagent short for `limit` crafts must be vendor-sold; the others were the limit, so they are not short.
    local cost, estimated = 0, false
    for _, row in ipairs(rows) do
        local need = math.max(0, limit * row.perCraft - row.have)
        if need > 0 then
            if not row.sold then return result end
            local unit = row.sold.unit
            if cost and unit then cost = cost + need * unit else cost = nil end
            if row.sold.source == 'classic' then estimated = true end
            result.buy[#result.buy + 1] = { itemID = row.itemID, perCraft = row.perCraft, have = row.have, need = need,
                bank = row.bank, unit = unit, source = row.sold.source, vendor = row.sold.vendor }
        end
    end
    result.after, result.estimated = limit, estimated
    result.cost = cost and math.floor(cost + 0.5) or nil
    return result
end

-- Learned recipes of the books and the windows with their result, by recipe ID; cached until Invalidate.
local cache = {}
function VendorReady.Invalidate() cache, sold = {}, {} end

-- Something the numbers rest on changed (the bags were read, a merchant was recorded, recipes were learned): the
-- index is dropped and the open views are drawn again once, on the next frame, for a burst of changes.
local function shown(frame) return type(frame) == 'table' and frame.IsShown and frame:IsShown() end
function VendorReady.Changed()
    VendorReady.Invalidate()
    if VendorReady.pending then return end
    if not (shown(ns.ProfitBrowser and ns.ProfitBrowser.window) or shown(_G.ProfessionsFrame)) then return end
    local function run()
        VendorReady.pending = nil
        if ns.ProfitBrowser and ns.ProfitBrowser.Refresh then ns.ProfitBrowser.Refresh() end
        if ns.RecipeRows and ns.RecipeRows.Refresh then ns.RecipeRows.Refresh() end
    end
    if C_Timer and C_Timer.After then VendorReady.pending = true; C_Timer.After(0, run) else run() end
end

function VendorReady.Index(character, kind)
    local key = tostring(character) .. '|' .. tostring(kind)
    if cache[key] then return cache[key] end
    local index = {}
    local side, inventory = VendorReady.Side(), ns.inventory
    if ns.Catalog and ns.Profit and inventory and side then
        local skills = ns.Profit.Skills and ns.Profit.Skills(character) or nil
        local function consider(recipeID, recipe)
            if kind and recipe[2] ~= kind then return end
            if ns.Profit.Learned(character, recipe[2], recipeID, ns.Profit.Name(recipeID, recipe[1]), skills or false) ~= true then return end
            index[recipeID] = VendorReady.Recipe(recipe[3], inventory, side, false)
        end
        for recipeID, recipe in pairs(ns.Catalog.Book()) do consider(recipeID, recipe) end
        for recipeID, recipe in pairs(ns.Catalog.ExtraRecipes()) do consider(recipeID, recipe) end
    end
    cache[key] = index
    return index
end

-- The recipes of one profession ready after a vendor trip, from the one index of the character.
function VendorReady.Count(character, kind)
    local count, book, extra = 0, ns.Catalog and ns.Catalog.Book() or {}, ns.Catalog and ns.Catalog.ExtraRecipes() or {}
    for recipeID, result in pairs(VendorReady.Index(character)) do
        local recipe = book[recipeID] or extra[recipeID]
        if result.after and recipe and recipe[2] == kind then count = count + 1 end
    end
    return count
end

-- The tooltip section of a recipe ready after a vendor trip.
function VendorReady.TooltipSection(tooltip, result)
    if not tooltip or not result or not result.after then return end
    local Style = ns.Style
    tooltip:AddLine(' ')
    tooltip:AddLine(Style.Label('Buy from a vendor') .. Style.Label(' for ') .. Style.Value(result.after)
        .. Style.Label(result.after == 1 and ' craft' or ' crafts'))
    for _, row in ipairs(result.buy) do
        local price = row.unit and (ns.Economy.Coin(math.max(1, math.floor(row.unit + 0.5))) .. Style.Label(' each'))
            or Style.Label('price unknown')
        tooltip:AddDoubleLine(Style.ItemLabel(row.itemID) .. Style.Label(' x') .. Style.Value(row.need), price)
        -- the vendor, the zone and the bank amount are data (white), the rest a label (gold)
        local notes = {}
        if row.vendor then
            notes[#notes + 1] = Style.Value(row.vendor.name .. (row.vendor.zone and (', ' .. row.vendor.zone) or ''))
        end
        if row.source == 'classic' then notes[#notes + 1] = Style.Label('Classic data') end
        if row.bank and row.bank > 0 then notes[#notes + 1] = Style.Value(row.bank) .. Style.Label(' in the bank') end
        if #notes > 0 then tooltip:AddLine('   ' .. table.concat(notes, Style.Label(' / '))) end
    end
    if result.cost then
        tooltip:AddDoubleLine(Style.Label('Total'), ns.Economy.Coin(result.cost)
            .. (result.estimated and Style.Label(' (estimate)') or ''))
    end
end

if CreateFrame then
    local events = CreateFrame('Frame')
    -- The bags (Core ScheduleRefresh, after reading them) and the merchants (NpcObserver) call Changed themselves; the
    -- learned recipes change with the profession window.
    pcall(events.RegisterEvent, events, 'TRADE_SKILL_LIST_UPDATE')
    events:SetScript('OnEvent', function() VendorReady.Changed() end)
end
