local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end

local function fresh(api)
    local ns = { IsPublic = function() return true end, settings = { recordNpcs = true }, db = { npcs = {}, npcLog = {} },
        printed = {} }
    ns.Print = function(message) ns.printed[#ns.printed + 1] = message end
    ns.NpcSources = { Invalidate = function() ns.invalidated = (ns.invalidated or 0) + 1 end }
    assert(loadfile('TitanGatheredForever/NpcObserver.lua'))('TitanGatheredForever', ns)
    local base = { Enabled = function() return ns.settings.recordNpcs end, Now = function() return 1234 end,
        Npc = function() return { id = 3167, name = 'Trainer Bob', mapID = 1429, x = 0.4, y = 0.5 } end,
        TrainerServices = function() return {} end, MerchantRecipes = function() return {} end }
    for key, value in pairs(api or {}) do base[key] = value end
    return ns, ns.NpcObserver.New(base)
end

test('creature guid yields the npc id and anything else is rejected', function()
    local ns = fresh()
    eq(ns.NpcObserver.NpcID('Creature-0-3134-0-0-3167-0000123ABC'), 3167)
    eq(ns.NpcObserver.NpcID('Player-0-0000ABCD'), nil)
    eq(ns.NpcObserver.NpcID(nil), nil)
    eq(ns.NpcObserver.NpcID(42), nil)
end)

test('requirement text parses profession and rank', function()
    local ns = fresh()
    local kind, rank = ns.NpcObserver.ParseRequirement('Requires Alchemy (225)')
    eq(kind, 'Alchemy'); eq(rank, 225)
    kind, rank = ns.NpcObserver.ParseRequirement('Requires First Aid (150)')
    eq(kind, 'FirstAid'); eq(rank, 150)
    eq(ns.NpcObserver.ParseRequirement('Requires Level 30'), nil)
    eq(ns.NpcObserver.ParseRequirement(nil), nil)
end)

test('trainer window stores the dominant profession and its services', function()
    local ns, observer = fresh({ TrainerServices = function() return {
        { name = 'Elixir of Minor Defense', cost = 100, skillName = 'Alchemy', skillRank = 1 },
        { name = 'Lesser Healing Potion', cost = 500, skillName = 'Alchemy', skillRank = 50, level = 10 },
        { name = 'Heal', cost = 10, skillName = nil } } end })
    observer:TrainerShown()
    local saved = ns.db.npcs[3167]
    eq(saved.name, 'Trainer Bob'); eq(saved.profession, 'Alchemy'); eq(saved.lastSeen, 1234)
    eq(saved.mapID, 1429); eq(saved.x, 0.4); eq(#saved.trainer, 2)
    eq(saved.trainer[2].name, 'Lesser Healing Potion'); eq(saved.trainer[2].skill, 50); eq(saved.trainer[2].cost, 500)
    eq(saved.trainer[2].level, 10); eq(saved.trainer[1].level, nil)
    eq(ns.invalidated, 1)
end)

test('the trainer side is saved with its services, as for a merchant', function()
    local ns, observer = fresh({ MerchantSide = function() return 'Alliance' end, TrainerServices = function() return {
        { name = 'Journeyman Cook', cost = 500, skillName = 'Cooking', skillRank = 50 } } end })
    observer:TrainerShown()
    eq(ns.db.npcs[3167].side, 'Alliance')
end)

test('class trainers and disabled recording store nothing', function()
    local ns, observer = fresh({ TrainerServices = function() return { { name = 'Heal', cost = 10 } } end })
    observer:TrainerShown()
    eq(next(ns.db.npcs), nil)
    local ns2, off = fresh({ TrainerServices = function() return {
        { name = 'X', cost = 1, skillName = 'Alchemy', skillRank = 1 } } end })
    ns2.settings.recordNpcs = false
    off:TrainerShown()
    eq(next(ns2.db.npcs), nil)
end)

test('no recording without an npc such as inside an instance', function()
    local ns, observer = fresh({ Npc = function() return nil end, TrainerServices = function() return {
        { name = 'X', cost = 1, skillName = 'Alchemy', skillRank = 1 } } end })
    observer:TrainerShown(); observer:MerchantShown()
    eq(next(ns.db.npcs), nil)
end)

test('merchant window stores recipes only and replaces earlier stock', function()
    local rows = { { itemID = 100, kind = 'Alchemy', price = 12000, skill = 225, extendedCost = false } }
    local ns, observer = fresh({ MerchantRecipes = function() return rows end })
    observer:MerchantShown()
    eq(#ns.db.npcs[3167].vendor, 1); eq(ns.db.npcs[3167].vendor[1].price, 12000)
    rows = { { itemID = 101, kind = 'Cooking', price = 500 } }
    observer:MerchantShown()
    eq(#ns.db.npcs[3167].vendor, 1); eq(ns.db.npcs[3167].vendor[1].itemID, 101)
end)

test('a merchant without recipes does not create or erase a record', function()
    local ns, observer = fresh()
    observer:MerchantShown()
    eq(next(ns.db.npcs), nil)
    ns.db.npcs[3167] = { name = 'Old', vendor = { { itemID = 100, kind = 'Alchemy' } } }
    observer:MerchantShown()
    eq(#ns.db.npcs[3167].vendor, 1)
end)

test('trainer and vendor data for one npc are kept together', function()
    local ns, observer = fresh({
        TrainerServices = function() return { { name = 'A', cost = 1, skillName = 'Cooking', skillRank = 1 } } end,
        MerchantRecipes = function() return { { itemID = 5, kind = 'Cooking' } } end })
    observer:TrainerShown(); observer:MerchantShown()
    eq(ns.db.npcs[3167].profession, 'Cooking'); eq(#ns.db.npcs[3167].trainer, 1); eq(#ns.db.npcs[3167].vendor, 1)
end)

test('merchant goods are read per stack, money only, and recorded without any recipes', function()
    local ns, observer = fresh({ MerchantGoods = function() return {
        { itemID = 2320, price = 250, stack = 5 }, { itemID = 4291, extendedCost = true } } end })
    observer:MerchantShown()
    local saved = ns.db.npcs[3167]
    eq(#saved.goods, 2); eq(saved.goods[1].price, 250); eq(saved.goods[1].stack, 5); eq(saved.vendor, nil)
    eq(ns.db.npcLog[#ns.db.npcLog].goods, 2); eq(ns.db.npcLog[#ns.db.npcLog].result, 'saved')
    local price, stack, available, extended = ns.NpcObserver.GoodsInfo({ price = 250, stackCount = 5, numAvailable = 3 })
    eq(price, 250); eq(stack, 5); eq(available, 3); eq(extended, nil)
    price, stack, available, extended = ns.NpcObserver.GoodsInfo({ price = 100, stackCount = 0, numAvailable = -1, hasExtendedCost = true })
    eq(price, nil); eq(stack, 1); eq(available, nil); eq(extended, true)   -- unlimited stock, no usable money price
    eq(ns.NpcObserver.GoodsInfo(nil), nil)
end)

test('the merchant side is saved with the goods and an unreadable side is not guessed', function()
    local side = 'Horde'
    local ns, observer = fresh({ MerchantSide = function() return side end,
        MerchantGoods = function() return { { itemID = 2320, price = 10, stack = 1 } } end })
    observer:MerchantShown()
    eq(ns.db.npcs[3167].side, 'Horde')
    ns.db.npcs = {}; side = nil
    observer:MerchantShown()
    eq(ns.db.npcs[3167].side, nil)
end)

test('a merchant that repairs is recorded with its side, even without profession goods', function()
    local repairs = true
    local ns, observer = fresh({ MerchantSide = function() return 'Alliance' end, MerchantRepairs = function() return repairs end })
    observer:MerchantShown()
    local saved = ns.db.npcs[3167]
    eq(saved.repairs, true); eq(saved.side, 'Alliance'); eq(saved.goods, nil)
    -- A merchant that does not repair and sells nothing of the professions is not recorded at all.
    ns.db.npcs = {}; repairs = false
    observer:MerchantShown()
    eq(ns.db.npcs[3167], nil)
    -- Unless the Classic data says it repairs: then the visit corrects it.
    ns.NpcSeed = { npcs = { [3167] = { r = 1 } } }
    observer:MerchantShown()
    eq(ns.db.npcs[3167].repairs, false)
    -- An unreadable answer is never saved as a no.
    ns.db.npcs = {}; repairs = nil
    observer:MerchantShown()
    eq(ns.db.npcs[3167], nil)
end)

test('the side of a merchant unit: its faction group, or neutral when it has none and is friendly', function()
    local ns = fresh()
    local S = ns.NpcObserver.SideOf
    eq(S('Alliance', true, true), 'Alliance'); eq(S('Horde', true, false), 'Horde'); eq(S('Neutral', true, true), 'Neutral')
    eq(S(nil, true, true), 'Neutral'); eq(S(nil, true, false), nil); eq(S(nil, false, true), nil)
end)

test('a merchant with neither recipes nor goods of the professions is not recorded', function()
    local ns, observer = fresh()
    observer:MerchantShown()
    eq(next(ns.db.npcs), nil); eq(ns.db.npcLog[#ns.db.npcLog].result, 'no-recipes')
end)

test('recipes and goods of one merchant are kept together and later updates keep both', function()
    local goods = { { itemID = 2320, price = 10, stack = 1 } }
    local ns, observer = fresh({ MerchantRecipes = function() return { { itemID = 5, kind = 'Cooking' } } end,
        MerchantGoods = function() return goods end })
    observer:MerchantShown()
    eq(#ns.db.npcs[3167].vendor, 1); eq(#ns.db.npcs[3167].goods, 1)
    goods = { { itemID = 2320, price = 10, stack = 1 }, { itemID = 2321, price = 20, stack = 1 } }
    observer:MerchantUpdated()
    eq(#ns.db.npcs[3167].goods, 2); eq(#ns.db.npcs[3167].vendor, 1)
end)

test('the trainer of a profession whose addon is not installed is not recorded', function()
    local installed = { Alchemy = true }
    local ns, observer = fresh({
        Installed = function(kind) return installed[kind] == true end,
        TrainerServices = function() return { { name = 'A', cost = 1, skillName = 'Cooking', skillRank = 1 } } end })
    observer:TrainerShown()
    eq(next(ns.db.npcs), nil)
    local last = ns.db.npcLog[#ns.db.npcLog]
    eq(last.result, 'not-installed'); eq(last.profession, 'Cooking')
    installed.Cooking = true; observer:TrainerShown()                       -- installed later: recorded
    eq(ns.db.npcs[3167].profession, 'Cooking')
end)

test('the window of a weapon master records the prices of the weapon skills and no profession', function()
    local ns, observer = fresh({ Npc = function() return { id = 11867, name = 'Woo Ping', mapID = 1453, x = 0.64, y = 0.69 } end,
        TrainerServices = function() return { { name = 'Crossbows', cost = 1000 }, { name = 'Staves', cost = 1000 } } end })
    local seen
    ns.WeaponMasters = { Observe = function(id, services) seen = { id, #services }; return true end }
    observer:TrainerShown()
    eq(seen[1], 11867); eq(seen[2], 2)
    eq(ns.db.npcLog[#ns.db.npcLog].result, 'weapon-master'); eq(next(ns.db.npcs), nil)
end)

test('every trainer attempt is logged with the reason it did or did not record', function()
    local services = {}
    local npc = nil
    local ns, observer = fresh({ Npc = function() return npc end, TrainerServices = function() return services end })
    local function last() return ns.db.npcLog[#ns.db.npcLog] end
    observer:TrainerShown(); eq(last().result, 'no-npc'); eq(last().event, 'TRAINER_SHOW')
    npc = { id = 3167, name = 'Trainer Bob', mapID = 1429, x = 0.4, y = 0.5 }
    observer:TrainerShown(); eq(last().result, 'no-services'); eq(last().services, 0)
    services = { { name = 'Heal', cost = 10 }, { name = 'Smite', cost = 20 } }
    observer:TrainerShown(); eq(last().result, 'no-profession'); eq(last().services, 2); eq(last().first, 'Heal')
    services = { { name = 'A', cost = 1, skillName = 'Alchemy', skillRank = 1 } }
    observer:TrainerShown(); eq(last().result, 'saved'); eq(last().profession, 'Alchemy'); eq(last().npc, 3167)
    ns.settings.recordNpcs = false
    observer:TrainerShown(); eq(last().result, 'disabled')
    eq(#ns.db.npcLog, 5)
end)

test('merchant attempts are logged too', function()
    local rows = {}
    local ns, observer = fresh({ MerchantRecipes = function() return rows end })
    local function last() return ns.db.npcLog[#ns.db.npcLog] end
    observer:MerchantShown(); eq(last().event, 'MERCHANT_SHOW'); eq(last().result, 'no-recipes')
    rows = { { itemID = 100, kind = 'Alchemy' } }
    observer:MerchantShown(); eq(last().result, 'saved'); eq(last().recipes, 1)
end)

test('the log keeps only the latest entries and attaches raw api probes', function()
    local ns, observer = fresh({ Probe = function(which) return { 'probe-' .. which } end })
    for _ = 1, 15 do observer:TrainerShown() end
    eq(#ns.db.npcLog, 12)
    eq(ns.db.npcLog[12].probe[1], 'probe-trainer')
end)

test('printing the log summarises every entry or says there is none', function()
    local ns, observer = fresh({ Probe = function() return { 'GetNumTrainerServices=function' } end })
    ns.NpcObserver.PrintLog(); eq(ns.printed[1], 'No NPC recording attempts yet. Open a trainer or merchant window first.')
    observer:TrainerShown()
    ns.printed = {}
    ns.NpcObserver.PrintLog()
    assert(ns.printed[1]:find('TRAINER_SHOW', 1, true) and ns.printed[1]:find('saved', 1, true) == nil)
    assert(ns.printed[1]:find('no-services', 1, true), ns.printed[1])
    assert(ns.printed[2]:find('GetNumTrainerServices=function', 1, true))
end)

test('trainer services that arrive after the window opens are recorded on update', function()
    local services = {}
    local ns, observer = fresh({ TrainerServices = function() return services end })
    observer:TrainerShown()
    eq(next(ns.db.npcs), nil)
    services = { { name = 'Apprentice Cooking', cost = 10, skillName = 'Cooking', skillRank = 1 },
        { name = 'Spice Bread', cost = 100, skillName = 'Cooking', skillRank = 1 } }
    observer:TrainerUpdated()
    eq(ns.db.npcs[3167].profession, 'Cooking'); eq(#ns.db.npcs[3167].trainer, 2)
    local last = ns.db.npcLog[#ns.db.npcLog]
    eq(last.event, 'TRAINER_UPDATE'); eq(last.result, 'saved')
end)

test('updates are ignored when no trainer window is open and empty updates are logged once', function()
    local ns, observer = fresh({ TrainerServices = function() return {} end })
    observer:TrainerUpdated(); eq(#ns.db.npcLog, 0)
    observer:TrainerShown(); observer:TrainerUpdated(); observer:TrainerUpdated(); observer:TrainerUpdated()
    eq(#ns.db.npcLog, 2) -- the show plus a single empty update
    observer:TrainerClosed(); observer:TrainerUpdated()
    eq(#ns.db.npcLog, 2)
end)

test('repeated identical saves from updates are not logged again', function()
    local services = { { name = 'A', cost = 1, skillName = 'Cooking', skillRank = 1 } }
    local ns, observer = fresh({ TrainerServices = function() return services end })
    observer:TrainerShown(); observer:TrainerUpdated(); observer:TrainerUpdated()
    eq(#ns.db.npcLog, 2)
    services = { { name = 'A', cost = 1, skillName = 'Cooking', skillRank = 1 }, { name = 'B', cost = 2, skillName = 'Cooking', skillRank = 5 } }
    observer:TrainerUpdated()
    eq(#ns.db.npcLog, 3); eq(#ns.db.npcs[3167].trainer, 2)
end)

test('merchant stock that arrives after the window opens is recorded on update', function()
    local rows = {}
    local ns, observer = fresh({ MerchantRecipes = function() return rows end })
    observer:MerchantShown(); eq(next(ns.db.npcs), nil)
    rows = { { itemID = 100, kind = 'Alchemy', price = 5 } }
    observer:MerchantUpdated()
    eq(#ns.db.npcs[3167].vendor, 1)
    observer:MerchantClosed(); rows = {}; observer:MerchantUpdated()
    eq(#ns.db.npcs[3167].vendor, 1)
end)

test('modern merchant item info table yields price and extended cost', function()
    local ns = fresh()
    local price, extended = ns.NpcObserver.MerchantInfo({ price = 12000, hasExtendedCost = false })
    eq(price, 12000); eq(extended, nil)
    price, extended = ns.NpcObserver.MerchantInfo({ price = 0, hasExtendedCost = true })
    eq(price, 0); eq(extended, true)
    eq(ns.NpcObserver.MerchantInfo(nil), nil)
    eq(ns.NpcObserver.MerchantInfo({ price = 'x' }), nil)
end)

test('a fully known trainer is read again with the filters on and the filters are put back', function()
    local filters = { available = 1, unavailable = 1, used = 0 }
    local sets, later, calls, observer = {}, nil, 0, nil
    local saved = { GetNumTrainerServices = GetNumTrainerServices, GetTrainerServiceInfo = GetTrainerServiceInfo,
        GetTrainerServiceCost = GetTrainerServiceCost, GetTrainerServiceSkillReq = GetTrainerServiceSkillReq,
        GetTrainerServiceTypeFilter = GetTrainerServiceTypeFilter, SetTrainerServiceTypeFilter = SetTrainerServiceTypeFilter,
        C_Timer = C_Timer }
    GetNumTrainerServices = function() return filters.used == 1 and 2 or 0 end
    GetTrainerServiceInfo = function(index) return 'Recipe ' .. index, 'used', 'used', 0 end
    GetTrainerServiceCost = function() return 100 end
    GetTrainerServiceSkillReq = function() return 'Engineering', 50 end
    GetTrainerServiceTypeFilter = function(name) return filters[name] == 1 end
    SetTrainerServiceTypeFilter = function(name, value)
        assert(type(value) == 'boolean', 'Missing on/off parameter')
        filters[name] = value and 1 or 0; sets[#sets + 1] = name .. '=' .. tostring(value)
        calls = calls + 1
        assert(calls < 50, 'runaway recursion')
        if observer then observer:TrainerUpdated() end -- the client answers a change with an update at once
    end
    C_Timer = { After = function(_, callback) later = callback end }
    local ns = fresh()
    local api = ns.NpcObserver.DefaultAPI()
    api.Enabled = function() return true end
    api.Npc = function() return { id = 1702, name = 'Bronk', mapID = 1455, x = 0.5, y = 0.5 } end
    api.Probe = nil; api.Now = function() return 1 end
    observer = ns.NpcObserver.New(api)
    observer:TrainerShown()
    eq(#sets, 0)                          -- an empty list on SHOW is normal: the client fills it later
    observer:TrainerUpdated()
    eq(ns.db.npcs[1702], nil)            -- nothing yet: the list is rebuilt after the filters change
    eq(filters.used, 1); eq(table.concat(sets, ','), 'used=true')
    later()                               -- the delayed read
    eq(#ns.db.npcs[1702].trainer, 2)
    eq(filters.used, 0)                   -- the player's filter is back right after the read
    eq(#sets, 2)
    observer:TrainerUpdated()             -- the refresh after the restore does not toggle again
    eq(#sets, 2)
    observer:TrainerClosed()
    eq(#sets, 2)
    observer:TrainerShown()               -- a new window tries again
    observer:TrainerUpdated()
    eq(#sets, 3); later()
    observer:TrainerClosed()              -- closing restores the filters
    eq(filters.used, 0)
    for name, value in pairs(saved) do _G[name] = value end
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS npc observer ' .. #tests .. ' checks')
