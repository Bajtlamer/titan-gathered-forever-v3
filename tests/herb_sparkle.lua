-- The herb sparkle: the live check recorder logs what the client does when the soft target changes.
local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end

local SECRET = setmetatable({}, { __index = function() error('indexed a secret value') end })

local world
local function plate()
    return { GetTop = function() return 400 end, GetWidth = function() return 110 end }
end

local function fresh()
    world = { names = {}, plates = {}, same = {},
        cvars = { SoftTargetInteract = '3', SoftTargetIconGameObject = '0', SoftTargetInteractRange = '10' } }
    local ns = { db = {}, settings = {}, IsPublic = function(value) return value ~= SECRET end }
    ns.Style = { red = 'red' }
    dofile('tests/style_stub.lua')(ns.Style)
    ns.GatherSeed = { items = {
        [2450] = { { 70, 'Briarthorn', 'Herbs' } },
        [2770] = { { 1, 'Copper Vein', 'Mining' } } } }
    ns.printed = {}
    ns.Print = function(text) ns.printed[#ns.printed + 1] = text end
    UIParent = {}
    time = function() return 1000 end
    UnitName = function(unit) return world.names[unit] end
    UnitIsUnit = function(a, b) return world.same[a .. '=' .. b] == true end
    GetCVar = function(name) return world.cvars[name] end
    C_NamePlate = { GetNamePlateForUnit = function(unit) return world.plates[unit] end }
    assert(loadfile('TitanGatheredForever/GatherTooltip.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/HerbSparkle.lua'))('TitanGatheredForever', ns)
    return ns, ns.HerbSparkle
end

local function last(ns) return ns.db.herbSparkleLog[#ns.db.herbSparkleLog] end

test('a herb target is logged with its plate and the client settings', function()
    local ns, H = fresh()
    world.names.softinteract = 'Briarthorn'
    world.plates.softinteract = plate()
    H.Record('PLAYER_SOFT_INTERACT_CHANGED')
    eq(#ns.db.herbSparkleLog, 1)
    local entry = last(ns)
    eq(entry.at, 1000); eq(entry.event, 'PLAYER_SOFT_INTERACT_CHANGED'); eq(entry.name, 'Briarthorn')
    eq(entry.herb, true); eq(entry.plate, true); eq(entry.plateTop, 400); eq(entry.plateWidth, 110)
    eq(entry.cvars.SoftTargetInteract, '3'); eq(entry.cvars.SoftTargetIconGameObject, '0')
    eq(entry.cvars.SoftTargetInteractRange, '10'); eq(entry.cvars.SoftTargetNameplateInteract, nil)
end)

test('ore and unknown objects are not herbs', function()
    local ns, H = fresh()
    world.names.softinteract = 'Copper Vein'
    H.Record('PLAYER_SOFT_INTERACT_CHANGED'); eq(last(ns).herb, false); eq(last(ns).plate, false)
    world.names.softinteract = 'Mailbox'
    H.Record('PLAYER_SOFT_INTERACT_CHANGED'); eq(last(ns).herb, false)
end)

test('no plate API gives plate false and no error', function()
    local ns, H = fresh()
    C_NamePlate = nil
    world.names.softinteract = 'Briarthorn'
    H.Record('PLAYER_SOFT_INTERACT_CHANGED')
    eq(last(ns).plate, false); eq(last(ns).herb, true)
end)

test('secret names are logged as secret, an empty target as none', function()
    local ns, H = fresh()
    world.names.softinteract = SECRET
    H.Record('PLAYER_SOFT_INTERACT_CHANGED'); eq(last(ns).name, 'secret'); eq(last(ns).herb, false)
    world.names.softinteract = nil
    H.Record('PLAYER_SOFT_INTERACT_CHANGED'); eq(last(ns).name, nil); eq(#ns.db.herbSparkleLog, 2)
end)

test('the log keeps ten and skips repeats', function()
    local ns, H = fresh()
    world.names.softinteract = 'Briarthorn'
    H.Record('PLAYER_SOFT_INTERACT_CHANGED'); H.Record('PLAYER_SOFT_INTERACT_CHANGED')
    eq(#ns.db.herbSparkleLog, 1)
    for i = 1, 12 do world.names.softinteract = 'Object ' .. i; H.Record('PLAYER_SOFT_INTERACT_CHANGED') end
    eq(#ns.db.herbSparkleLog, 10); eq(ns.db.herbSparkleLog[1].name, 'Object 3')
end)

test('a nameplate event is logged only for the soft target or a herb, with its own plate', function()
    local ns, H = fresh()
    world.names.nameplate4 = 'Defias Bandit'
    H.Record('NAME_PLATE_UNIT_ADDED', 'nameplate4')
    eq(ns.db.herbSparkleLog, nil)
    world.names.nameplate5 = 'Briarthorn'
    world.plates.nameplate5 = plate()
    H.Record('NAME_PLATE_UNIT_ADDED', 'nameplate5')
    eq(last(ns).unit, 'nameplate5'); eq(last(ns).name, 'Briarthorn'); eq(last(ns).plate, true); eq(last(ns).soft, false)
    world.names.nameplate6 = 'Mailbox'
    world.same['nameplate6=softinteract'] = true
    H.Record('NAME_PLATE_UNIT_REMOVED', 'nameplate6')
    eq(last(ns).unit, 'nameplate6'); eq(last(ns).soft, true); eq(#ns.db.herbSparkleLog, 2)
end)

test('initialize registers the events once and tolerates unknown ones', function()
    local ns, H = fresh()
    local registered, handler = {}, nil
    CreateFrame = function()
        return {
            RegisterEvent = function(_, event)
                if event == 'PLAYER_SOFT_INTERACT_CHANGED' then error('unknown event') end
                registered[#registered + 1] = event
            end,
            SetScript = function(_, _, fn) handler = fn end,
        }
    end
    H.Initialize(); H.Initialize()
    eq(table.concat(registered, ','), 'NAME_PLATE_UNIT_ADDED,NAME_PLATE_UNIT_REMOVED')
    world.names.softinteract = 'Briarthorn'
    handler(nil, 'NAME_PLATE_UNIT_ADDED', 'softinteract')
    eq(last(ns).name, 'Briarthorn')
    CreateFrame = nil
end)

test('the report prints the last entry, or says there is none', function()
    local ns, H = fresh()
    H.Report()
    eq(ns.printed[1], '|cgoldHerb sparkle check: no soft target recorded yet. Walk up to a herb first.|r')
    world.names.softinteract = 'Briarthorn'
    world.plates.softinteract = plate()
    H.Record('PLAYER_SOFT_INTERACT_CHANGED')
    H.Report()
    eq(ns.printed[2], '|cgoldHerb sparkle check: |r|cwhiteBriarthorn|r|cgold, herb |r|cwhiteyes|r|cgold, label frame |r|cwhiteyes|r')
    eq(ns.printed[3], '|cgoldSoftTargetInteract |r|cwhite3|r|cgold, SoftTargetIconGameObject |r|cwhite0|r'
        .. '|cgold, SoftTargetIconInteract |r|cwhitenone|r|cgold, SoftTargetNameplateInteract |r|cwhitenone|r'
        .. '|cgold, SoftTargetInteractRange |r|cwhite10|r|cgold, SoftTargetInteractArc |r|cwhitenone|r')
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS herb sparkle ' .. #tests .. ' checks')
