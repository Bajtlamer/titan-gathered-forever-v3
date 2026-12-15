local _, ns = ...
-- The profit of every recipe of the recipe books of the installed profession addons (a mirror of client tables that is
-- not complete, completed from the profession windows): what the materials cost at the cheapest known price, what the
-- product sells for (vendor against the auction house after its fee), and the difference. The number a craft makes is
-- one until the profession was read or the recipe opened in the reagent window. An unknown price never gives a profit.
-- A profession whose addon is not installed has no recipes here.
local Profit = {}
ns.Profit = Profit


-- The name of a recipe: the spell name of the client when it has it, else the product, else the number.
function Profit.Name(recipeID, productID)
    local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(recipeID)
    if type(info) == 'table' and ns.IsPublic(info.name) and type(info.name) == 'string' and info.name ~= '' then
        return info.name
    end
    if C_Spell and C_Spell.RequestLoadSpellData then pcall(C_Spell.RequestLoadSpellData, recipeID) end
    local product = C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(productID)
    if type(product) == 'string' and ns.IsPublic(product) then return product end
    return 'Recipe ' .. recipeID
end

-- true: the character has learned the recipe; false: the profession was read and it is not learned, or the character
-- no longer has the profession (unlearned; its old records stay saved but do not count); nil: the profession was never
-- read. The recipe ID is the sure test, the name is the fallback for older records.
-- skills: the character's professions (NpcSources.Skills), read once by a caller that asks for many recipes.
function Profit.Skills(character)
    if character ~= ns.characterID or not ns.NpcSources or not ns.NpcSources.Skills then return nil end
    local skills = ns.NpcSources.Skills()
    if type(skills) == 'table' and next(skills) ~= nil then return skills end
end

function Profit.Learned(character, kind, recipeID, name, skills)
    local K = ns.KnownRecipes
    if not K or not character then return nil end
    if skills == nil then skills = Profit.Skills(character) end
    if skills and not skills[kind] then return false end
    local byID = K.IsKnownID(character, kind, recipeID)
    if byID == true then return true end
    local byName = K.IsKnown(character, kind, name)
    if byName == true then return true end
    if byID == false then return false end
    return byName
end

-- How many one craft makes: the number seen in the reagent window, otherwise one (and flagged as assumed).
function Profit.Makes(recipeID)
    local makes = ns.db and ns.db.recipeMakes and ns.db.recipeMakes[recipeID]
    if type(makes) == 'table' and type(makes[1]) == 'number' and type(makes[2]) == 'number' then
        return makes[1], makes[2], false
    end
    return 1, 1, true
end

-- The professions that have recipes here, that is those of the installed profession addons (module ids, sorted).
function Profit.Kinds()
    local set, result = {}, {}
    if not ns.Catalog then return result end
    for _, recipe in pairs(ns.Catalog.Book()) do set[recipe[2]] = true end
    for _, recipe in pairs(ns.Catalog.ExtraRecipes()) do set[recipe[2]] = true end
    for kind in pairs(set) do result[#result + 1] = kind end
    table.sort(result)
    return result
end

-- A product whose price comes from the auction house and rests on fewer than minAuctions auctions is a thin market: one
-- odd offer sets the lowest buyout. Where the vendor pays more than the auction leaves, the auction does not matter.
function Profit.Thin(product, minAuctions)
    if not product or not minAuctions or minAuctions <= 1 then return false end
    return product.best == 'auction' and product.auction ~= nil and (product.auction.n or 0) < minAuctions
end

-- Rows for the profit list. options: mine (only recipes the character has learned), kind (one profession), craft
-- ('craftable': the bags allow a craft now or after a vendor trip; 'vendor': only after a vendor trip),
-- search (text in the name or the profession), minAuctions (hide the thin markets). Returns the rows, best first, and
-- a table with the professions that were never read for the character (their recipes cannot be told apart), the number
-- of recipes looked at and the number of rows hidden as thin markets.
function Profit.Rows(character, options)
    options = options or {}
    local rows, unread, unreadSet, looked, thinHidden = {}, {}, {}, 0, 0
    if not ns.Catalog then return rows, { unread = unread, looked = 0, thinHidden = 0 } end
    local needle = options.search and options.search ~= '' and options.search:lower() or nil
    -- How many crafts the bags allow now and after a vendor trip, for the learned recipes (VendorReady).
    local craft = ns.VendorReady and ns.VendorReady.Index(character) or {}
    local skills = options.mine and Profit.Skills(character) or nil
    -- My professions (options.kind 'mine'): only the learned ones of the character playing
    local N = ns.NpcSources
    local mine = options.kind == 'mine' and (N and N.Mine and N.Mine() or {}) or nil
    local function wanted(kind)
        if options.kind == 'mine' then return mine[kind] == true end
        return not options.kind or options.kind == kind
    end
    -- recipe: { product, kind, { { item, quantity }, ... }, label }; the kind is the module id of the profession.
    local function consider(recipeID, recipe, fromWindow)
        local productID, kind, pairsList, profession = recipe[1], recipe[2], recipe[3], recipe[4]
        if not wanted(kind) then return end
        looked = looked + 1
        local name = Profit.Name(recipeID, productID)
        local learned
        if options.mine then
            learned = Profit.Learned(character, kind, recipeID, name, skills or false)
            if learned == nil then unreadSet[kind] = true end
            if learned ~= true then return end
        end
        if needle and not (name:lower():find(needle, 1, true) or profession:lower():find(needle, 1, true)) then return end
        local ready = craft[recipeID]
        if options.craft == 'craftable' and not (ready and ((ready.now or 0) > 0 or ready.after)) then return end
        if options.craft == 'vendor' and not (ready and ready.after) then return end
        local reagents = {}
        for index, reagent in ipairs(pairsList) do reagents[index] = { itemID = reagent[1], perOperation = reagent[2] } end
        local low, high, assumed = Profit.Makes(recipeID)
        local product = ns.Economy.Product({ outputItemID = productID, quantityMin = low, quantityMax = high,
            rows = reagents, issues = {}, operations = 1 })
        if Profit.Thin(product, options.minAuctions) then
            thinHidden = thinHidden + 1
        else
            rows[#rows + 1] = { recipeID = recipeID, name = name, profession = profession, kind = kind, productID = productID,
                product = product, profit = product and product.profit, assumed = assumed, learned = learned,
                fromWindow = fromWindow or nil, now = ready and ready.now, after = ready and ready.after, vendor = ready }
        end
    end
    for recipeID, recipe in pairs(ns.Catalog.Book()) do consider(recipeID, recipe, false) end
    for recipeID, recipe in pairs(ns.Catalog.ExtraRecipes()) do consider(recipeID, recipe, true) end
    -- Rows with a profit come first, the best at the top; the rest follow by name.
    table.sort(rows, function(a, b)
        if (a.profit ~= nil) ~= (b.profit ~= nil) then return a.profit ~= nil end
        if a.profit ~= b.profit then return a.profit > b.profit end
        if a.name ~= b.name then return a.name < b.name end
        return a.recipeID < b.recipeID
    end)
    for kind in pairs(unreadSet) do unread[#unread + 1] = kind end
    table.sort(unread)
    return rows, { unread = unread, looked = looked, thinHidden = thinHidden }
end

-- Gathered materials ---------------------------------------------------------------------------------------------------
-- What the gathering professions bring: every item of the installed Herbalism, Mining, Skinning and Fishing modules
-- that no recipe makes (a smelted bar is a recipe), with what it sells for, the skill its node needs and what one
-- gather of it is worth on average.
Profit.GATHER_KINDS = { 'Herbs', 'Mining', 'Skinning', 'Fishing' }

-- The gathering professions whose module is installed, in GATHER_KINDS order.
function Profit.GatherKinds()
    local result = {}
    for _, kind in ipairs(Profit.GATHER_KINDS) do
        if ns.Catalog and ns.Catalog.modules[kind] then result[#result + 1] = kind end
    end
    return result
end

-- The lowest Herbalism or Mining skill of a node that gives the item (Classic gathering seed), else nil.
local function gatherSkill(itemID)
    local nodes = ns.GatherSeed and ns.GatherSeed.items and ns.GatherSeed.items[itemID]
    local low
    for _, node in ipairs(nodes or {}) do
        if type(node[1]) == 'number' and (not low or node[1] < low) then low = node[1] end
    end
    return low
end

-- The average quantity one gather of the item's sources gave, over the observations of every character: itemID ->
-- quantity per gather. Only the gathering kinds count.
local function perGather()
    local sums = {}
    local ok, rates = pcall(function() return ns.history and ns.history:Rates(nil) or {} end)
    for _, rate in ipairs(ok and rates or {}) do
        if rate.itemID and (rate.trials or 0) > 0 then
            local sum = sums[rate.itemID] or { quantity = 0, trials = 0 }
            sums[rate.itemID] = sum
            sum.quantity, sum.trials = sum.quantity + (rate.quantity or 0), sum.trials + rate.trials
        end
    end
    local result = {}
    for itemID, sum in pairs(sums) do if sum.trials > 0 then result[itemID] = sum.quantity / sum.trials end end
    return result
end

-- Rows for the Gathered materials view. options: kind (nil, 'mine' or one gathering profession), search (name or
-- profession), minAuctions (hide a price resting on fewer auctions). A row is { itemID, name, kind, label, skill,
-- sale (Economy.Sale), perGather (value of one gather, nil without samples or price), held (in the bags) }. Sorted by
-- the best unit price, highest first, unknown prices last. Returns the rows and { thinHidden }.
function Profit.GatherRows(character, options)
    options = options or {}
    local rows, thinHidden = {}, 0
    if not ns.Catalog then return rows, { thinHidden = 0 } end
    local needle = options.search and options.search ~= '' and options.search:lower() or nil
    local N = ns.NpcSources
    local mine = options.kind == 'mine' and (N and N.Mine and N.Mine() or {}) or nil
    local yields = perGather()
    local seen = {}
    for _, kind in ipairs(Profit.GatherKinds()) do
        local wanted = not options.kind or (mine and mine[kind] == true) or options.kind == kind
        local module = ns.Catalog.modules[kind]
        if wanted then
            for itemID in pairs(module.items or {}) do
                if not seen[itemID] and not ns.Catalog.IsProduct(itemID) then
                    seen[itemID] = true
                    local name = ns.ItemName and ns.ItemName(itemID)
                    if type(name) ~= 'string' then
                        local info = C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(itemID)
                        name = type(info) == 'string' and ns.IsPublic(info) and info or ('Item ' .. itemID)
                    end
                    local label = module.label or kind
                    if not needle or name:lower():find(needle, 1, true) or label:lower():find(needle, 1, true) then
                        local sale = ns.Economy.Sale(itemID)
                        local thin = sale and sale.source == 'auction' and options.minAuctions and options.minAuctions > 1
                            and (sale.auction.n or 0) < options.minAuctions
                        if thin then thinHidden = thinHidden + 1
                        else
                            local count = ns.inventory and ns.inventory.Get and ns.inventory:Get(itemID)
                            rows[#rows + 1] = { itemID = itemID, name = name, kind = kind, label = label,
                                skill = gatherSkill(itemID), sale = sale,
                                perGather = sale and yields[itemID] and math.floor(yields[itemID] * sale.unit + 0.5) or nil,
                                held = type(count) == 'table' and type(count.bags) == 'number' and count.bags or nil,
                                gather = true }
                        end
                    end
                end
            end
        end
    end
    table.sort(rows, function(a, b)
        local ua, ub = a.sale and a.sale.unit, b.sale and b.sale.unit
        if (ua ~= nil) ~= (ub ~= nil) then return ua ~= nil end
        if ua ~= ub then return ua > ub end
        if a.name ~= b.name then return a.name < b.name end
        return a.itemID < b.itemID
    end)
    return rows, { thinHidden = thinHidden }
end
