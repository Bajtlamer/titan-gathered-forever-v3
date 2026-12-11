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
    world.set, world.combat, world.loaded = {}, false, {}
    SetCVar = function(name, value) world.set[#world.set + 1] = name .. '=' .. value; world.cvars[name] = value end
    InCombatLockdown = function() return world.combat end
    C_AddOns = { IsAddOnLoaded = function(name) return world.loaded[name] == true end }
    ns.Catalog = { modules = { Herbs = {} } }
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
    eq(entry.herb, true); eq(entry.plate, true); eq(entry.plateTop, nil); eq(entry.plateWidth, nil)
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
    eq(table.concat(registered, ','), 'NAME_PLATE_UNIT_ADDED,NAME_PLATE_UNIT_REMOVED,PLAYER_REGEN_ENABLED,CVAR_UPDATE')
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

-- Task 2: herb detection and the client settings.

test('IsHerb needs the Herbs module and a herb name', function()
    local ns, H = fresh()
    eq(H.IsHerb('Briarthorn'), true); eq(H.IsHerb('Copper Vein'), false); eq(H.IsHerb('Mailbox'), false)
    eq(H.IsHerb(nil), false); eq(H.IsHerb(SECRET), false)
    ns.Catalog.modules.Herbs = nil
    eq(H.IsHerb('Briarthorn'), false); eq(H.Enabled(), false)
end)

test('Enabled follows the setting, on unless off', function()
    local ns, H = fresh()
    eq(H.Enabled(), true)
    ns.settings.herbSparkle = false; eq(H.Enabled(), false)
end)

test('apply saves originals once and sets the wanted values', function()
    local ns, H = fresh()
    world.cvars.SoftTargetIconInteract = '1'
    H.ApplySettings()
    eq(table.concat(world.set, ','), 'SoftTargetInteractRange=15,SoftTargetInteractArc=2,SoftTargetNameplateInteract=1,'
        .. 'SoftTargetIconGameObject=1,SoftTargetLowPriorityIcons=1')
    local saved = ns.settings.herbSparkleSaved
    eq(saved.SoftTargetIconGameObject, '0'); eq(saved.SoftTargetInteractRange, '10')
    eq(saved.SoftTargetInteract, nil); eq(saved.SoftTargetIconInteract, nil)     -- already wanted: not saved
    eq(saved.SoftTargetNameplateInteract, '')                                      -- unknown before: '' marks it
    world.cvars.SoftTargetIconGameObject = '0'
    H.ApplySettings()
    eq(saved.SoftTargetIconGameObject, '0'); eq(world.cvars.SoftTargetIconGameObject, '1')
end)

test('restore puts the originals back and clears the saved table', function()
    local ns, H = fresh()
    H.ApplySettings(); world.set = {}
    H.RestoreSettings()
    eq(world.cvars.SoftTargetIconGameObject, '0'); eq(world.cvars.SoftTargetInteractRange, '10')
    eq(world.cvars.SoftTargetInteract, '3')
    eq(ns.settings.herbSparkleSaved, nil)
    local skipped = true
    for _, call in ipairs(world.set) do if call:match('^SoftTargetNameplateInteract=') then skipped = false end end
    eq(skipped, true)                                                              -- no known original: left as is
end)

test('in combat apply and restore wait for PLAYER_REGEN_ENABLED', function()
    local ns, H = fresh()
    world.combat = true
    H.ApplySettings()
    eq(#world.set, 0)
    world.combat = false
    H.OnEvent('PLAYER_REGEN_ENABLED')
    eq(world.cvars.SoftTargetIconGameObject, '1')
    world.combat, world.set = true, {}
    H.RestoreSettings(); eq(#world.set, 0)
    world.combat = false
    H.OnEvent('PLAYER_REGEN_ENABLED')
    eq(world.cvars.SoftTargetIconGameObject, '0'); eq(ns.settings.herbSparkleSaved, nil)
end)

test('NodeIcons loaded: no setting is touched', function()
    local ns, H = fresh()
    world.loaded.NodeIcons = true
    H.ApplySettings()
    eq(#world.set, 0); eq(ns.settings.herbSparkleSaved, nil)
end)

test('a changed setting is put back on CVAR_UPDATE, other names are ignored', function()
    local _, H = fresh()
    H.ApplySettings(); world.set = {}
    world.cvars.SoftTargetIconGameObject = '0'
    H.OnEvent('CVAR_UPDATE', 'SoftTargetIconGameObject')
    eq(table.concat(world.set, ','), 'SoftTargetIconGameObject=1')
    world.set = {}
    H.OnEvent('CVAR_UPDATE', 'gamma')
    eq(#world.set, 0)
end)

test('initialize applies when enabled and restores leftovers when not', function()
    local ns, H = fresh()
    CreateFrame = function() return { RegisterEvent = function() end, SetScript = function() end } end
    H.Initialize()
    eq(world.cvars.SoftTargetIconGameObject, '1')
    ns, H = fresh()
    ns.settings.herbSparkle = false
    ns.settings.herbSparkleSaved = { SoftTargetIconGameObject = '0' }
    world.cvars.SoftTargetIconGameObject = '1'
    H.Initialize()
    eq(world.cvars.SoftTargetIconGameObject, '0'); eq(ns.settings.herbSparkleSaved, nil)
    CreateFrame = nil
end)

test('the settings default keeps the herb sparkle on', function()
    local ns = { }
    assert(loadfile('TitanGatheredForever/Settings.lua'))('TitanGatheredForever', ns)
    local saved = ns.Settings.Initialize({ schema = 1, settings = {} })
    eq(saved.settings.herbSparkle, true)
    saved = ns.Settings.Initialize({ schema = 1, settings = { herbSparkle = false } })
    eq(saved.settings.herbSparkle, false)
end)

-- Task 3: the sparkle on the soft-targeted herb.

local function widget(kind)
    local w = { kind = kind, shown = true, points = {} }
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    function w:IsShown() return self.shown end
    function w:ClearAllPoints() self.points = {} end
    function w:SetPoint(_, relative, _, x, y) self.points[#self.points + 1] = { relative = relative, x = x, y = y } end
    function w:SetScript(name, fn) self[name] = fn end
    function w:CreateTexture() return widget('Texture') end
    function w:CreateAnimationGroup() return widget('AnimationGroup') end
    function w:CreateAnimation() return widget('Animation') end
    w.alpha = 1
    function w:SetAlpha(value) self.alpha = value end
    function w:GetAlpha() return self.alpha end
    function w:SetAtlas(name) self.atlas = name; return true end
    function w:GetAtlas() return self.atlas end
    function w:SetTexture(path) self.texture = path end
    function w:GetTexture() return self.texture end
    function w:SetDesaturated(value) self.desaturated = value end
    function w:IsDesaturated() return self.desaturated == true end
    return setmetatable(w, { __index = function() return function() end end })
end

local function sparkleWorld()
    local ns, H = fresh()
    CreateFrame = function(kind) return widget(kind) end
    local icon = widget('Texture'); icon.atlas = 'Cursor_GatherHerbs_64'
    local p = widget('Frame'); p.UnitFrame = { SoftTargetFrame = { Icon = icon } }
    world.names.softinteract = 'Briarthorn'
    world.plates.softinteract = p
    return ns, H, p, icon
end

test('a herb with a label shows the sparkle anchored to the game icon', function()
    local _, H, _, icon = sparkleWorld()
    H.OnEvent('PLAYER_SOFT_INTERACT_CHANGED')
    eq(H.sparkle:IsShown(), true)
    eq(H.sparkle.points[1].relative, icon)
    CreateFrame = nil
end)

test('without a shown game icon the sparkle hangs on the label frame', function()
    local _, H, p, icon = sparkleWorld()
    icon:Hide()
    H.Update()
    eq(H.sparkle.points[1].relative, p)
    p.UnitFrame = nil
    H.Update()
    eq(H.sparkle.points[1].relative, p)
    CreateFrame = nil
end)

test('switching to a mailbox or losing the label hides the sparkle', function()
    local _, H = sparkleWorld()
    H.Update(); eq(H.sparkle:IsShown(), true)
    world.names.softinteract = 'Mailbox'
    H.OnEvent('PLAYER_SOFT_INTERACT_CHANGED'); eq(H.sparkle:IsShown(), false)
    world.names.softinteract = 'Briarthorn'
    H.Update(); eq(H.sparkle:IsShown(), true)
    world.plates.softinteract = nil
    H.Update(); eq(H.sparkle:IsShown(), false)
    CreateFrame = nil
end)

test('NAME_PLATE_UNIT_REMOVED of the soft target hides the sparkle', function()
    local _, H = sparkleWorld()
    H.Update()
    H.OnEvent('NAME_PLATE_UNIT_REMOVED', 'softinteract')
    eq(H.sparkle:IsShown(), false)
    H.Update()
    world.names.nameplate3 = 'Briarthorn'
    world.same['nameplate3=softinteract'] = true
    H.OnEvent('NAME_PLATE_UNIT_REMOVED', 'nameplate3')
    eq(H.sparkle:IsShown(), false)
    CreateFrame = nil
end)

test('switched off or without the Herbs module the sparkle never shows', function()
    local ns, H = sparkleWorld()
    ns.settings.herbSparkle = false
    H.Update()
    eq(H.sparkle == nil or not H.sparkle:IsShown(), true)
    ns.settings.herbSparkle = true
    ns.Catalog.modules.Herbs = nil
    H.Update()
    eq(H.sparkle == nil or not H.sparkle:IsShown(), true)
    CreateFrame = nil
end)

test('the backstop check hides a sparkle whose target went away', function()
    local _, H = sparkleWorld()
    H.Update()
    world.names.softinteract = nil
    H.sparkle.OnUpdate(H.sparkle, 0.3)
    eq(H.sparkle:IsShown(), false)
    CreateFrame = nil
end)

-- Task 4: the switch.

test('turning off restores the settings and hides, turning on applies and shows', function()
    local ns, H = sparkleWorld()
    H.ApplySettings(); H.Update()
    eq(H.sparkle:IsShown(), true)
    ns.settings.herbSparkle = false
    H.Toggle()
    eq(H.sparkle:IsShown(), false); eq(world.cvars.SoftTargetIconGameObject, '0'); eq(ns.settings.herbSparkleSaved, nil)
    ns.settings.herbSparkle = true
    H.Toggle()
    eq(H.sparkle:IsShown(), true); eq(world.cvars.SoftTargetIconGameObject, '1')
    CreateFrame = nil
end)

-- Final review fixes.

test('a CVAR_UPDATE fired inside SetCVar keeps every original', function()
    local ns, H = fresh()
    SetCVar = function(name, value)
        world.set[#world.set + 1] = name .. '=' .. value; world.cvars[name] = value
        H.OnEvent('CVAR_UPDATE', name)
    end
    H.ApplySettings()
    local saved = ns.settings.herbSparkleSaved
    eq(saved.SoftTargetIconGameObject, '0'); eq(saved.SoftTargetInteractRange, '10'); eq(saved.SoftTargetInteractArc, '')
    ns.settings.herbSparkle = false
    H.Toggle()
    eq(world.cvars.SoftTargetIconGameObject, '0'); eq(world.cvars.SoftTargetInteractRange, '10')
end)

test('CVAR_UPDATE matches the setting name in any case', function()
    local _, H = fresh()
    H.ApplySettings(); world.set = {}
    world.cvars.SoftTargetIconGameObject = '0'
    H.OnEvent('CVAR_UPDATE', 'softtargeticongameobject')
    eq(table.concat(world.set, ','), 'SoftTargetIconGameObject=1')
end)

test('the saved originals are machine state: not exported, kept on import', function()
    local ns = {}
    assert(loadfile('TitanGatheredForever/Settings.lua'))('TitanGatheredForever', ns)
    local settings = select(2, ns.Settings.Initialize({ schema = 1, settings = { herbSparkleSaved = { SoftTargetIconGameObject = '0' } } }))
    local text = ns.Settings.Export(settings)
    eq(ns.Settings.Decode(text).herbSparkleSaved, nil)
    local other = select(2, ns.Settings.Initialize({ schema = 1, settings = { herbSparkle = false, herbSparkleSaved = { SoftTargetIconGameObject = '1' } } }))
    other.herbSparkleSaved = nil
    eq(ns.Settings.Import(settings, ns.Settings.Export(other)), true)
    eq(settings.herbSparkle, false); eq(settings.herbSparkleSaved.SoftTargetIconGameObject, '0')
end)

-- Live 0.6.101: a nameplate is a restricted region, measuring it errors.

test('a restricted label frame is never measured and the sparkle still shows', function()
    local _, H, p = sparkleWorld()
    p.GetTop = function() error("Can't measure restricted regions") end
    p.GetWidth = p.GetTop
    world.plates.softinteract = nil
    world.plates.nameplate2 = p
    world.names.nameplate2 = 'Briarthorn'
    world.same['nameplate2=softinteract'] = true
    H.OnEvent('NAME_PLATE_UNIT_ADDED', 'nameplate2')
    eq(H.sparkle:IsShown(), true)
    eq(H.sparkle.points[1].relative ~= nil, true)
    CreateFrame = nil
end)

test('a failing log entry never stops the sparkle', function()
    local ns, H = sparkleWorld()
    ns.db = setmetatable({}, { __newindex = function() error('log broken') end })
    H.OnEvent('PLAYER_SOFT_INTERACT_CHANGED')
    eq(H.sparkle:IsShown(), true)
    CreateFrame = nil
end)

test('the label of the soft target is found through its nameplate token, and forgotten when removed', function()
    local _, H, p = sparkleWorld()
    world.plates.softinteract = nil
    world.plates.nameplate7 = p
    world.same['nameplate7=softinteract'] = true
    H.OnEvent('NAME_PLATE_UNIT_ADDED', 'nameplate7')
    eq(H.sparkle:IsShown(), true)
    H.OnEvent('NAME_PLATE_UNIT_REMOVED', 'nameplate7')
    eq(H.sparkle:IsShown(), false)
    world.same['nameplate7=softinteract'] = nil
    H.Update()
    eq(H.sparkle:IsShown(), false)
    CreateFrame = nil
end)

-- The sparkle height.

test('the sparkle sits lower by the chosen height, 40 by default', function()
    local ns, H = sparkleWorld()
    H.Update()
    eq(H.sparkle.points[1].y, -40)
    ns.settings.herbSparkleHeight = 0
    H.Update()
    eq(H.sparkle.points[1].y, 0)
    ns.settings.herbSparkleHeight = 120
    H.Update()
    eq(H.sparkle.points[1].y, -120)
    ns.settings.herbSparkleHeight = 55                     -- not a choice: the default
    H.Update()
    eq(H.sparkle.points[1].y, -40)
    CreateFrame = nil
end)

test('the settings keep a valid sparkle height and drop others', function()
    local ns = {}
    assert(loadfile('TitanGatheredForever/Settings.lua'))('TitanGatheredForever', ns)
    eq(select(2, ns.Settings.Initialize({ schema = 1, settings = {} })).herbSparkleHeight, 40)
    eq(select(2, ns.Settings.Initialize({ schema = 1, settings = { herbSparkleHeight = 120 } })).herbSparkleHeight, 120)
    eq(select(2, ns.Settings.Initialize({ schema = 1, settings = { herbSparkleHeight = 0 } })).herbSparkleHeight, 0)
    eq(select(2, ns.Settings.Initialize({ schema = 1, settings = { herbSparkleHeight = 7 } })).herbSparkleHeight, 40)
end)

-- The herb icon goes down with the sparkle.

test('below the icon the game icon is hidden and its copy sits in the sparkle', function()
    local _, H, _, icon = sparkleWorld()
    H.Update()
    eq(icon.alpha, 0)
    eq(H.sparkle.icon:IsShown(), true); eq(H.sparkle.icon.atlas, 'Cursor_GatherHerbs_64')
    eq(H.sparkle.icon.desaturated, false)
    icon.desaturated = true                                 -- out of reach: the game greys its icon
    H.Update()
    eq(H.sparkle.icon.desaturated, true)
    CreateFrame = nil
end)

test('the copy is always the herb gathering icon, with a herb texture when the atlas is missing', function()
    local _, H, _, icon = sparkleWorld()
    icon.atlas = 'something_else'; icon.texture = 1234
    H.Update()
    eq(H.sparkle.icon.atlas, 'Cursor_GatherHerbs_64')
    CreateFrame = nil
    local _, H2 = sparkleWorld()
    local plain = widget('Texture')
    plain.SetAtlas = function() return false end
    local made = 0
    CreateFrame = function(kind)
        local w = widget(kind)
        w.CreateTexture = function()
            made = made + 1
            if made == 7 then return plain end            -- glow, five stars, then the icon copy
            return widget('Texture')
        end
        return w
    end
    H2.Update()
    eq(plain.texture, 'Interface\\Icons\\INV_Misc_Flower_02')
    CreateFrame = nil
end)

test('what the game icon reports is kept for the live check', function()
    local ns, H, _, icon = sparkleWorld()
    icon.atlas = 'Cursor_GatherHerbs_64'; icon.texture = 5678
    H.Update()
    local seen = ns.db.herbSparkleIcon
    eq(seen.atlas, 'Cursor_GatherHerbs_64'); eq(seen.texture, 5678); eq(seen.copied, 'atlas')
    CreateFrame = nil
end)

test('on the icon the game icon stays and no copy is drawn', function()
    local ns, H, _, icon = sparkleWorld()
    H.Update(); eq(icon.alpha, 0)
    ns.settings.herbSparkleHeight = 0
    H.Update()
    eq(icon.alpha, 1); eq(H.sparkle.icon:IsShown(), false)
    CreateFrame = nil
end)

test('the game icon comes back when the sparkle hides or moves to another label', function()
    local _, H, p, icon = sparkleWorld()
    H.Update(); eq(icon.alpha, 0)
    world.names.softinteract = 'Mailbox'
    H.Update(); eq(icon.alpha, 1)
    world.names.softinteract = 'Briarthorn'
    H.Update(); eq(icon.alpha, 0)
    local other = widget('Texture'); other.atlas = 'Cursor_GatherHerbs_64'
    local q = widget('Frame'); q.UnitFrame = { SoftTargetFrame = { Icon = other } }
    world.plates.softinteract = q
    H.Update()
    eq(icon.alpha, 1); eq(other.alpha, 0)
    H.OnEvent('NAME_PLATE_UNIT_REMOVED', 'softinteract')
    eq(other.alpha, 1)
    CreateFrame = nil
end)

test('the 80 saved by 0.6.104 as its default becomes 40 once, a later choice of 80 stays', function()
    local ns = {}
    assert(loadfile('TitanGatheredForever/Settings.lua'))('TitanGatheredForever', ns)
    local settings = select(2, ns.Settings.Initialize({ schema = 1, settings = { herbSparkleHeight = 80 } }))
    eq(settings.herbSparkleHeight, 40)
    settings.herbSparkleHeight = 80
    settings = select(2, ns.Settings.Initialize({ schema = 1, settings = settings }))
    eq(settings.herbSparkleHeight, 80)
end)

-- Gathering sparkle: ore now, skinning evidence.

local function oreWorld(skills)
    local ns, H, p, icon = sparkleWorld()
    ns.Catalog.modules.Mining = {}
    ns.NpcSources = { Skills = function() return skills end }
    world.names.softinteract = 'Copper Vein'
    return ns, H, p, icon
end

test('a Copper Vein sparkles with the mining icon for a miner', function()
    local _, H = oreWorld({ Mining = 50 })
    H.Update()
    eq(H.sparkle:IsShown(), true); eq(H.sparkle.icon.atlas, 'Cursor_Mine_64')
    eq(H.Kind('Copper Vein'), 'Mining'); eq(H.Kind('Briarthorn'), 'Herbs'); eq(H.Kind('Mailbox'), nil)
    CreateFrame = nil
end)

test('no Mining skill, no sparkle on ore, herbs still sparkle', function()
    local _, H, _, icon = oreWorld({ Herbs = 10 })
    H.Update()
    eq(H.sparkle == nil or not H.sparkle:IsShown(), true); eq(icon.alpha, 1)
    world.names.softinteract = 'Briarthorn'
    H.Update(); eq(H.sparkle:IsShown(), true); eq(H.sparkle.icon.atlas, 'Cursor_GatherHerbs_64')
    CreateFrame = nil
end)

test('unreadable professions mark every switched-on type', function()
    local _, H = oreWorld(nil)
    H.Update(); eq(H.sparkle:IsShown(), true)
    CreateFrame = nil
end)

test('a type switched off hides its sparkle at once and brings the game icon back', function()
    local ns, H, _, icon = oreWorld({ Mining = 50, Herbs = 1 })
    H.Update(); eq(icon.alpha, 0)
    ns.settings.sparkleMining = false
    H.Update()
    eq(H.sparkle:IsShown(), false); eq(icon.alpha, 1)
    world.names.softinteract = 'Briarthorn'
    H.Update(); eq(H.sparkle:IsShown(), true)
    eq(H.Marks('Mining'), false); eq(H.Marks('Herbs'), true)
    CreateFrame = nil
end)

test('without the Mining module ore never sparkles, and the feature runs with any one module', function()
    local ns, H = oreWorld({ Mining = 50 })
    ns.Catalog.modules.Mining = nil
    H.Update(); eq(H.sparkle == nil or not H.sparkle:IsShown(), true)
    ns.Catalog.modules = { Mining = {} }
    eq(H.Enabled(), true)
    H.Update(); eq(H.sparkle:IsShown(), true)
    ns.Catalog.modules = {}
    eq(H.Enabled(), false)
    CreateFrame = nil
end)

test('a dead creature soft target is logged with its tooltip lines and icon, a living one is not', function()
    local ns, H, _, icon = sparkleWorld()
    icon.atlas = 'Cursor_Skin_64'
    world.names.softinteract = 'Gray Wolf'
    local dead = false
    UnitIsDead = function(unit) return unit == 'softinteract' and dead end
    C_TooltipInfo = { GetUnit = function() return { lines = { { leftText = 'Gray Wolf' }, { leftText = 'Skinnable' } } } end }
    H.OnEvent('PLAYER_SOFT_INTERACT_CHANGED')
    eq(ns.db.herbSparkleCorpse, nil)
    dead = true
    H.OnEvent('PLAYER_SOFT_INTERACT_CHANGED')
    local entry = ns.db.herbSparkleCorpse[1]
    eq(entry.name, 'Gray Wolf'); eq(entry.dead, true); eq(entry.lines[2], 'Skinnable'); eq(entry.atlas, 'Cursor_Skin_64')
    eq(H.sparkle == nil or not H.sparkle:IsShown(), true)
    UnitIsDead, C_TooltipInfo = nil, nil
    CreateFrame = nil
end)

-- Skinning: recognised from the game icon over the corpse (its texture names the action, live: herbs report
-- "Cursor Crosshair_GatherHerbs_64").

local function corpseWorld(skills, texture)
    local ns, H, p, icon = sparkleWorld()
    ns.Catalog.modules.Skinning = {}
    ns.NpcSources = { Skills = function() return skills end }
    world.names.softinteract = 'Gray Wolf'
    icon.atlas = nil; icon.texture = texture
    icon.GetAtlas = function() error('restricted') end
    return ns, H, p, icon
end

test('a corpse whose game icon is the skinning cursor sparkles with the skinning icon', function()
    local _, H = corpseWorld({ Skinning = 20 }, 'Cursor Crosshair_Skin_64')
    H.Update()
    eq(H.sparkle:IsShown(), true); eq(H.sparkle.icon.atlas, 'Cursor_Skin_64')
    CreateFrame = nil
end)

test('a lootable corpse or an unreadable icon gets no sparkle', function()
    local _, H, _, icon = corpseWorld({ Skinning = 20 }, 'Cursor Crosshair_Loot_64')
    H.Update(); eq(H.sparkle == nil or not H.sparkle:IsShown(), true)
    icon.texture = SECRET
    H.Update(); eq(H.sparkle == nil or not H.sparkle:IsShown(), true)
    icon.GetTexture = function() error('restricted') end
    H.Update(); eq(H.sparkle == nil or not H.sparkle:IsShown(), true)
    CreateFrame = nil
end)

test('skinning needs the profession, the module and its switch', function()
    local ns, H = corpseWorld({ Herbs = 5 }, 'Cursor Crosshair_Skin_64')
    H.Update(); eq(H.sparkle == nil or not H.sparkle:IsShown(), true)
    ns.NpcSources = { Skills = function() return { Skinning = 1 } end }
    ns.settings.sparkleSkinning = false
    H.Update(); eq(H.sparkle == nil or not H.sparkle:IsShown(), true)
    ns.settings.sparkleSkinning = nil
    ns.Catalog.modules.Skinning = nil
    H.Update(); eq(H.sparkle == nil or not H.sparkle:IsShown(), true)
    CreateFrame = nil
end)

test('a herb name still wins over its game icon', function()
    local _, H, _, icon = sparkleWorld()
    icon.atlas = nil; icon.texture = 'Cursor Crosshair_GatherHerbs_64'
    H.Update()
    eq(H.sparkle.icon.atlas, 'Cursor_GatherHerbs_64')
    world.names.softinteract = 'Forever Bloom'                -- not in the seed: known by its game icon
    eq(H.Kind('Forever Bloom'), nil); eq(H.IconKind(icon), 'Herbs')
    H.Update(); eq(H.sparkle:IsShown(), true)
    icon.texture = 'Cursor Crosshair_Mine_64'; eq(H.IconKind(icon), 'Mining')
    CreateFrame = nil
end)

-- Skinning needs enemy nameplates (live 0.6.108): a hint at login when they are off.

local HINT = '|cgoldGathering sparkle: skinnable corpses are marked only while Enemy Unit Nameplate is on (Options, Nameplates).|r'

test('the login hint appears once when skinning is marked and enemy nameplates are off', function()
    local ns, H = corpseWorld({ Skinning = 20 }, 'Cursor Crosshair_Skin_64')
    world.cvars.nameplateShowEnemies = '0'
    CreateFrame = function() return { RegisterEvent = function() end, SetScript = function() end } end
    H.Initialize(); H.Initialize()
    local hints = 0
    for _, line in ipairs(ns.printed) do if line == HINT then hints = hints + 1 end end
    eq(hints, 1)
    CreateFrame = nil
end)

test('no hint with enemy nameplates on, skinning off, untrained or without the module', function()
    local cases = {
        function(ns) world.cvars.nameplateShowEnemies = '1' end,
        function(ns) ns.settings.sparkleSkinning = false end,
        function(ns) ns.NpcSources = { Skills = function() return { Herbs = 1 } end } end,
        function(ns) ns.Catalog.modules.Skinning = nil end,
        function(ns) ns.settings.herbSparkle = false end,
    }
    for _, change in ipairs(cases) do
        local ns, H = corpseWorld({ Skinning = 20 }, 'Cursor Crosshair_Skin_64')
        world.cvars.nameplateShowEnemies = '0'
        change(ns)
        CreateFrame = function() return { RegisterEvent = function() end, SetScript = function() end } end
        H.Initialize()
        for _, line in ipairs(ns.printed) do assert(line ~= HINT, 'unexpected hint') end
        CreateFrame = nil
    end
end)

-- Other objects: every world object the interact key would use, off by default, with the game's own icon.

local function objectWorld(texture, isObject)
    local ns, H, p, icon = sparkleWorld()
    world.names.softinteract = 'Mailbox'
    icon.atlas = nil; icon.texture = texture
    icon.GetAtlas = function() error('restricted') end
    UnitIsGameObject = function(unit) return unit == 'softinteract' and isObject end
    return ns, H, p, icon
end

test('other objects are off by default', function()
    local _, H = objectWorld('Cursor Crosshair_Mail_64', true)
    H.Update()
    eq(H.sparkle == nil or not H.sparkle:IsShown(), true)
    UnitIsGameObject, CreateFrame = nil, nil
end)

test('switched on, a mailbox sparkles with the game icon it shows', function()
    local ns, H = objectWorld('Cursor Crosshair_Mail_64', true)
    ns.settings.sparkleObjects = true
    H.Update()
    eq(H.sparkle:IsShown(), true); eq(H.sparkle.icon.atlas, 'Cursor_Mail_64')
    UnitIsGameObject, CreateFrame = nil, nil
end)

test('the gear stands in when the game icon cannot be read or drawn', function()
    local ns, H, _, icon = objectWorld(SECRET, true)
    ns.settings.sparkleObjects = true
    H.Update()
    eq(H.sparkle.icon.texture, 'Interface\\Icons\\INV_Misc_Gear_01')
    icon.texture = 'Cursor Crosshair_Unknown_64'
    H.sparkle.icon.SetAtlas = function() return false end
    H.sparkle.icon.texture = nil
    H.Update()
    eq(H.sparkle.icon.texture, 'Interface\\Icons\\INV_Misc_Gear_01')
    UnitIsGameObject, CreateFrame = nil, nil
end)

test('characters are never other objects', function()
    local ns, H = objectWorld('Cursor Crosshair_Speak_64', false)
    ns.settings.sparkleObjects = true
    H.Update()
    eq(H.sparkle == nil or not H.sparkle:IsShown(), true)
    UnitIsGameObject = nil
    H.Update()
    eq(H.sparkle == nil or not H.sparkle:IsShown(), true)
    CreateFrame = nil
end)

test('a herb without Herbalism stays unmarked even with other objects on', function()
    local ns, H = sparkleWorld()
    UnitIsGameObject = function() return true end
    ns.NpcSources = { Skills = function() return { Skinning = 1 } end }
    ns.settings.sparkleObjects = true
    H.Update()
    eq(H.sparkle == nil or not H.sparkle:IsShown(), true)
    UnitIsGameObject, CreateFrame = nil, nil
end)

test('other objects work without any gathering module', function()
    local ns, H = objectWorld('Cursor Crosshair_Mail_64', true)
    ns.Catalog.modules = {}
    eq(H.Enabled(), false)
    ns.settings.sparkleObjects = true
    eq(H.Enabled(), true)
    H.Update(); eq(H.sparkle:IsShown(), true)
    UnitIsGameObject, CreateFrame = nil, nil
end)

test('the log records whether the soft target is an object and its game icon texture', function()
    local ns, H = objectWorld('Cursor Crosshair_Mail_64', true)
    H.Record('PLAYER_SOFT_INTERACT_CHANGED')
    local entry = ns.db.herbSparkleLog[#ns.db.herbSparkleLog]
    eq(entry.object, true); eq(entry.iconTexture, 'Cursor Crosshair_Mail_64'); eq(entry.objects, false)
    UnitIsGameObject = nil
    world.names.softinteract = 'Mailbox 2'
    ns.settings.sparkleObjects = true
    H.Record('PLAYER_SOFT_INTERACT_CHANGED')
    entry = ns.db.herbSparkleLog[#ns.db.herbSparkleLog]
    eq(entry.object, 'no API'); eq(entry.objects, true)
    CreateFrame = nil
end)

-- The label of a skinnable corpse: name, health bar and level are hidden for a skinner, the game icon stays.
local function corpseParts(H, p)
    local unitFrame = widget('Frame')
    unitFrame.SoftTargetFrame = widget('Frame')
    unitFrame.SoftTargetFrame.Icon = p.UnitFrame.SoftTargetFrame.Icon
    local health, level, name = widget('StatusBar'), widget('Frame'), widget('FontString')
    unitFrame.GetChildren = function() return health, unitFrame.SoftTargetFrame, level end
    unitFrame.GetRegions = function() return name end
    local extra = widget('Frame')
    p.UnitFrame = unitFrame
    p.GetChildren = function() return unitFrame, extra end
    return { health = health, level = level, name = name, extra = extra, unitFrame = unitFrame }
end

test('a skinnable corpse label keeps only the game icon for a skinner, and gets everything back after', function()
    local _, H, p = corpseWorld({ Skinning = 20 }, 'Cursor Crosshair_Skin_64')
    local parts = corpseParts(H, p)
    H.Update()
    eq(H.sparkle:IsShown(), true)
    eq(parts.health.alpha, 0); eq(parts.level.alpha, 0); eq(parts.name.alpha, 0); eq(parts.extra.alpha, 0)
    eq(parts.unitFrame.alpha, 1); eq(parts.unitFrame.SoftTargetFrame.alpha, 1)
    parts.health.alpha = 1                                  -- the game refreshes the label
    H.Update(); eq(parts.health.alpha, 0)
    H.OnEvent('NAME_PLATE_UNIT_REMOVED', 'softinteract')
    eq(parts.health.alpha, 1); eq(parts.level.alpha, 1); eq(parts.name.alpha, 1); eq(parts.extra.alpha, 1)
    CreateFrame = nil
end)

test('moving from a corpse to another label shows the corpse label again', function()
    local _, H, p, icon = corpseWorld({ Skinning = 20, Herbs = 5 }, 'Cursor Crosshair_Skin_64')
    local parts = corpseParts(H, p)
    H.Update(); eq(parts.health.alpha, 0)
    icon.texture = 'Cursor Crosshair_GatherHerbs_64'; world.names.softinteract = 'Briarthorn'
    H.Update(); eq(H.sparkle:IsShown(), true); eq(parts.health.alpha, 1)
    icon.texture = 'Cursor Crosshair_Skin_64'; world.names.softinteract = 'Gray Wolf'
    H.Update(); eq(parts.health.alpha, 0)
    local q = widget('Frame'); local other = widget('Texture'); other.texture = 'Cursor Crosshair_Skin_64'
    q.UnitFrame = { SoftTargetFrame = { Icon = other } }
    local otherParts = corpseParts(H, q)
    world.plates.softinteract = q
    H.Update()
    eq(parts.health.alpha, 1); eq(otherParts.health.alpha, 0)
    CreateFrame = nil
end)

test('without Skinning the corpse label is left alone', function()
    local _, H, p = corpseWorld({ Herbs = 5 }, 'Cursor Crosshair_Skin_64')
    local parts = corpseParts(H, p)
    H.Update()
    eq(parts.health.alpha, 1); eq(parts.name.alpha, 1)
    CreateFrame = nil
end)

test('the log says whether the sparkle shows and the alpha of the game icon, after the update', function()
    local ns, H, _, icon = sparkleWorld()
    H.OnEvent('PLAYER_SOFT_INTERACT_CHANGED')
    local entry = ns.db.herbSparkleLog[#ns.db.herbSparkleLog]
    eq(entry.sparkle, true); eq(entry.iconAlpha, 0)
    world.names.softinteract = 'Mailbox'
    H.OnEvent('PLAYER_SOFT_INTERACT_CHANGED')
    entry = ns.db.herbSparkleLog[#ns.db.herbSparkleLog]
    eq(entry.sparkle, false); eq(entry.iconAlpha, 1)
    icon.GetAlpha = function() return SECRET end
    world.names.softinteract = 'Briarthorn'
    H.OnEvent('PLAYER_SOFT_INTERACT_CHANGED')
    eq(ns.db.herbSparkleLog[#ns.db.herbSparkleLog].iconAlpha, 'secret')
    CreateFrame = nil
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS herb sparkle ' .. #tests .. ' checks')
