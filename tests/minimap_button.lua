local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end
local function near(a, b) assert(math.abs(a - b) < 0.01, tostring(a) .. ' != ' .. tostring(b)) end

local frames
local function frame(kind, name, parent)
    local f = { kind = kind, name = name, parent = parent, scripts = {}, shown = true, textures = {}, point = nil,
        width = 0, height = 0, scale = 1 }
    function f:SetSize(w, h) self.width, self.height = w, h end
    function f:GetWidth() return self.width end
    function f:GetHeight() return self.height end
    function f:SetFrameStrata(strata) self.strata = strata end
    function f:SetFrameLevel() end
    function f:ClearAllPoints() self.point = nil end
    function f:SetPoint(...) self.point = { ... } end
    function f:GetEffectiveScale() return self.scale end
    function f:GetCenter() return self.cx, self.cy end
    function f:RegisterForClicks(...) self.clicks = { ... } end
    function f:RegisterForDrag(...) self.drag = { ... } end
    function f:SetScript(event, fn) self.scripts[event] = fn end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:SetShown(value) self.shown = value and true or false end
    function f:IsShown() return self.shown end
    function f:CreateTexture()
        local t = { SetTexture = function(self, v) self.path = v end, SetSize = function() end, SetPoint = function() end,
            SetAllPoints = function() end, SetTexCoord = function() end, AddMaskTexture = function(self, m) self.mask = m end }
        self.textures[#self.textures + 1] = t
        return t
    end
    function f:CreateMaskTexture() return { SetTexture = function() end, SetAllPoints = function() end } end
    frames[#frames + 1] = f
    return f
end

local cursor = { x = 0, y = 0 }
local function env(settings)
    frames = {}
    CreateFrame = function(kind, name, parent) return frame(kind, name, parent) end
    UIParent = frame('Frame', 'UIParent')
    Minimap = frame('Frame', 'Minimap'); Minimap.width, Minimap.height, Minimap.cx, Minimap.cy = 140, 140, 500, 400
    GetCursorPosition = function() return cursor.x, cursor.y end
    local lines = {}
    GameTooltip = { SetOwner = function(_, owner, anchor) lines.owner, lines.anchor = owner, anchor end,
        AddLine = function(_, text) lines[#lines + 1] = text end, Show = function() lines.shown = true end,
        AddDoubleLine = function(_, left, right) lines[#lines + 1] = left .. ' | ' .. right end,
        Hide = function() lines.shown = false end }
    local ns = { settings = settings or { showMinimapButton = true, minimapButtonAngle = 205 }, IsPublic = function() return true end,
        Style = { gold = 'gold', gray = 'gray', orange = 'orange', red = 'red', Text = function(color, text) return '<' .. color .. '>' .. text .. '</>' end,
            Icon = function(texture) return '[' .. texture .. ']' end,
            ProfessionIcon = function(id) return ({ Mining = '[mining]', Herbs = '[herbs]', Tailoring = '[tailoring]', Cooking = '[cooking]' })[id] or '' end },
        calls = { browser = 0 } }
    ns.Nav = { Toggle = function() ns.calls.browser = ns.calls.browser + 1 end }
    ns.Titan = { Menu = function(owner) ns.calls.menuOwner = owner end }
    assert(loadfile('TitanGatheredForever/MinimapButton.lua'))('TitanGatheredForever', ns)
    return ns, lines
end

test('the button sits on the minimap edge at the saved angle', function()
    local ns = env()
    local x, y = ns.MinimapButton.Position(0, 140, 140)
    near(x, 92); near(y, 0)
    x, y = ns.MinimapButton.Position(90, 140, 140); near(x, 0); near(y, 92)
    x, y = ns.MinimapButton.Position(180, 100, 80); near(x, -72); near(y, 0)
    ns.MinimapButton.Attach()
    local button = ns.MinimapButton.button
    assert(button, 'button not created')
    eq(button.point[1], 'CENTER'); eq(button.point[2], Minimap); eq(button.point[3], 'CENTER')
    near(button.point[4], math.cos(math.rad(205)) * 92); near(button.point[5], math.sin(math.rad(205)) * 92)
    eq(button.strata, 'MEDIUM'); eq(button.width, 32)
end)

test('the angle follows the cursor around the minimap center', function()
    local ns = env()
    near(ns.MinimapButton.AngleFromCursor(600, 500, 500, 500), 0)
    near(ns.MinimapButton.AngleFromCursor(500, 600, 500, 500), 90)
    near(ns.MinimapButton.AngleFromCursor(400, 500, 500, 500), 180)
    near(ns.MinimapButton.AngleFromCursor(500, 400, 500, 500), 270)
    near(ns.MinimapButton.AngleFromCursor(600, 600, 500, 500), 45)
end)

test('left click toggles the recipes window and right click opens the menu', function()
    local ns = env()
    ns.MinimapButton.Attach()
    local button = ns.MinimapButton.button
    eq(button.clicks[1], 'LeftButtonUp'); eq(button.clicks[2], 'RightButtonUp'); eq(button.drag[1], 'LeftButton')
    button.scripts.OnClick(button, 'LeftButton'); eq(ns.calls.browser, 1)
    button.scripts.OnClick(button, 'LeftButton'); eq(ns.calls.browser, 2)
    button.scripts.OnClick(button, 'RightButton'); eq(ns.calls.menuOwner, button); eq(ns.calls.browser, 2)
end)

test('the tooltip shows the version, the installed modules with their state, Titan Panel and the clicks', function()
    local ns, lines = env()
    local addons = {
        { 'TitanGatheredForever', 'Titan Gathered Forever', true },
        { 'TitanGatheredForever_Mining', 'Titan Gathered Forever: Mining', true },
        { 'TitanGatheredForever_AuctionItems', 'Titan Gathered Forever: Auction house', true },
        { 'TitanGatheredForever_Cooking', 'Titan Gathered Forever: Cooking', false },
        { 'TitanGatheredForever_Quests', 'Titan Gathered Forever: Quests', true },
        { 'TitanGatheredForever_Instances', 'Titan Gathered Forever: Instances', true },
        { 'TitanGatheredForever_EquipAssistant', 'Titan Gathered Forever: Equip Assistant', true },
        { 'TitanGatheredForever_Discovery', 'Titan Gathered Forever: Discovery', true },
        { 'Bagnon', 'Bagnon', true },
    }
    C_AddOns = {
        GetNumAddOns = function() return #addons end,
        GetAddOnInfo = function(index) return addons[index][1], addons[index][2] end,
        IsAddOnLoaded = function(name) for _, a in ipairs(addons) do if a[1] == name then return a[3] end end end,
        GetAddOnMetadata = function(name) return name == 'TitanGatheredForever_Discovery' and '0.1.6' or '0.5.192' end,
    }
    ns.settings.categories = { Auction = false, Mining = false, Instances = false }   -- hiding a group in the material list
    ns.MinimapButton.Attach()
    local button = ns.MinimapButton.button
    button.scripts.OnEnter(button)
    eq(lines.owner, button); eq(lines.shown, true)
    eq(lines[1], '<gold>Titan Gathered Forever</> | <ffffffff>v0.5.192</>')
    local text = table.concat(lines, '\n')
    -- the Auction house module keeps running when its Auction items group is hidden; a profession shows Switched off
    -- every module has its icon (a coin and a spyglass for the auction house and Discovery); only Discovery shows a version
    assert(text:find('[Interface\\Icons\\INV_Misc_Coin_01]<ffffffff>Gathered Forever: Auction house</> | <gray>Active</>', 1, true), text)
    assert(text:find('[cooking]<ffffffff>Gathered Forever: Cooking</> | <orange>Disabled</>', 1, true), text)
    assert(text:find('[mining]<ffffffff>Gathered Forever: Mining</> | <gray>Switched off</>', 1, true), text)
    assert(text:find('[Interface\\Icons\\INV_Misc_Spyglass_02]<ffffffff>Gathered Forever: Discovery</> | <gray>Active</>', 1, true), text)
    assert(text:find('[Interface\\Icons\\INV_Scroll_03]<ffffffff>Gathered Forever: Quests</> | <gray>Active</>', 1, true), text)   -- a scroll for Quests
    -- Instances has no material group: a stray switch never shows it Switched off; a dungeon gate skull for its icon
    assert(text:find('[Interface\\Icons\\INV_Misc_Bone_HumanSkull_01]<ffffffff>Gathered Forever: Instances</> | <gray>Active</>', 1, true), text)
    -- Equip Assistant: a plate chestpiece, like its own artwork
    assert(text:find('[Interface\\Icons\\INV_Chest_Plate01]<ffffffff>Gathered Forever: Equip Assistant</> | <gray>Active</>', 1, true), text)
    assert(not text:find('another version', 1, true), 'all modules match the core')
    assert(not text:find('Bagnon', 1, true))
    local modules = ns.MinimapButton.Modules()
    eq(#modules, 7); eq(modules[7].label, 'Gathered Forever: Discovery')        -- by name, Discovery last
    assert(text:find('Titan Panel</> | <gray>Not installed</>', 1, true), text)
    assert(text:find('Left click', 1, true) and text:find('Right click', 1, true) and text:find('Drag', 1, true))
    button.scripts.OnLeave(button); eq(lines.shown, false)
    C_AddOns = nil
end)

test('the modules of the collection that are not installed are listed last as Not installed', function()
    local ns, lines = env()
    local addons = {
        { 'TitanGatheredForever_Herbalism', 'Titan Gathered Forever: Herbalism', true },
        { 'TitanGatheredForever_Mining', 'Titan Gathered Forever: Mining', true },
    }
    C_AddOns = {
        GetNumAddOns = function() return #addons end,
        GetAddOnInfo = function(index) return addons[index][1], addons[index][2] end,
        IsAddOnLoaded = function() return true end,
        GetAddOnMetadata = function(name) return name == 'TitanGatheredForever_Mining' and '0.5.193' or '0.6.0' end,
    }
    ns.KnownModules = {
        { folder = 'TitanGatheredForever_AuctionItems', id = 'Auction', label = 'Auction house' },
        { folder = 'TitanGatheredForever_Herbalism', id = 'Herbs', label = 'Herbalism' },
        { folder = 'TitanGatheredForever_Mining', id = 'Mining', label = 'Mining' },
        { folder = 'TitanGatheredForever_Tailoring', id = 'Tailoring', label = 'Tailoring' },
        { folder = 'TitanGatheredForever_Instances', id = 'Instances', label = 'Instances' },
        { folder = 'TitanGatheredForever_Discovery', id = 'Discovery', label = 'Discovery', standalone = true },
    }
    ns.settings.categories = { Herbs = false }       -- the settings key of the Herbalism folder is Herbs
    ns.Style.Separator = function(tip) tip:AddLine('<divider>') end
    local modules = ns.MinimapButton.Modules()
    local order = {}
    for _, row in ipairs(modules) do order[#order + 1] = row.label .. '=' .. row.state end
    eq(table.concat(order, ','), 'Gathered Forever: Herbalism=off,Gathered Forever: Mining=active,Gathered Forever: Auction house=missing,Gathered Forever: Instances=missing,Gathered Forever: Tailoring=missing,Gathered Forever: Discovery=missing')
    ns.MinimapButton.Attach()
    local button = ns.MinimapButton.button
    button.scripts.OnEnter(button)
    local text = table.concat(lines, '\n')
    assert(text:find('[tailoring]<gray>Gathered Forever: Tailoring</> | <red>Not installed</>', 1, true), text)
    assert(text:find('[Interface\\Icons\\INV_Misc_Bone_HumanSkull_01]<gray>Gathered Forever: Instances</> | <red>Not installed</>', 1, true), text)
    assert(text:find('[herbs]<ffffffff>Gathered Forever: Herbalism</> | <gray>Switched off</>', 1, true), text)
    -- a module of another version than the core is shown in orange, with a line saying to update it
    assert(text:find('[mining]<ffffffff>Gathered Forever: Mining</><orange> v0.5.193</> | <green>Active</>', 1, true)
        or text:find('[mining]<ffffffff>Gathered Forever: Mining</><orange> v0.5.193</> | <gray>Active</>', 1, true), text)
    assert(text:find('another version than the core: update it', 1, true), text)
    assert(text:find('[Interface\\Icons\\INV_Misc_Spyglass_02]<gray>Gathered Forever: Discovery</> | <red>Not installed</>', 1, true), text)
    assert(text:find('Modules not installed: CurseForge or titan-gathered.com', 1, true), text)
    -- the list ends with Titan Panel, then the divider, then the notes and the click hints
    local function at(needle) for i, line in ipairs(lines) do if line:find(needle, 1, true) then return i end end end
    local panel, divider, note, hint = at('Titan Panel'), at('<divider>'), at('Modules not installed'), at('Left click')
    assert(panel and divider and note and hint, text)
    assert(panel < divider and divider < note and note < hint, text)
    C_AddOns = nil
end)

test('the Titan Panel line reads the Titan Panel addon itself, not the panel entry', function()
    local addons = { { 'Titan', true } }
    C_AddOns = {
        GetNumAddOns = function() return #addons end,
        GetAddOnInfo = function(index) return addons[index][1] end,
        IsAddOnLoaded = function(name) for _, a in ipairs(addons) do if a[1] == name then return a[2] end end return false end,
    }
    local ns = {}
    _G.LibStub = nil
    ns.Debug = function() end
    assert(loadfile('TitanGatheredForever/Titan.lua'))('TitanGatheredForever', ns)
    eq(ns.Titan.PanelState(), 'active')
    addons[1][2] = false
    eq(ns.Titan.PanelState(), 'disabled')                 -- installed, off in the AddOns list (Bagnon may still bring the library)
    addons = {}
    eq(ns.Titan.PanelState(), 'missing')
    C_AddOns = nil
end)

test('dragging moves the button around the edge and saves the angle', function()
    local ns = env()
    ns.MinimapButton.Attach()
    local button = ns.MinimapButton.button
    button.scripts.OnDragStart(button)
    assert(button.scripts.OnUpdate, 'dragging does not follow the cursor')
    cursor.x, cursor.y = 500, 800   -- straight above the minimap center (500, 400)
    button.scripts.OnUpdate(button)
    near(ns.settings.minimapButtonAngle, 90)
    near(button.point[4], 0); near(button.point[5], 92)
    button.scripts.OnDragStop(button)
    eq(button.scripts.OnUpdate, nil)
    cursor.x, cursor.y = 0, 0
    near(ns.settings.minimapButtonAngle, 90)
end)

test('the button can be hidden from the menu setting', function()
    local ns = env({ showMinimapButton = false, minimapButtonAngle = 205 })
    ns.MinimapButton.Attach()
    eq(ns.MinimapButton.button.shown, false)
    ns.settings.showMinimapButton = true; ns.MinimapButton.Update()
    eq(ns.MinimapButton.button.shown, true)
    ns.settings.showMinimapButton = false; ns.MinimapButton.Update()
    eq(ns.MinimapButton.button.shown, false)
end)

test('nothing is created without a minimap', function()
    local ns = env()
    Minimap = nil
    ns.MinimapButton.Attach()
    eq(ns.MinimapButton.button, nil)
    ns.MinimapButton.Update()
end)

test('a module adds its own button with its own switch, angle, click and tooltip', function()
    local ns, lines = env({ showMinimapButton = true, minimapButtonAngle = 205, showDiscoveryButton = true, discoveryButtonAngle = 235 })
    local opened = 0
    local spec = { id = 'Discovery', label = 'Discovery', frameName = 'TGFDButton', texture = 'discovery-icon',
        showKey = 'showDiscoveryButton', angleKey = 'discoveryButtonAngle', defaultAngle = 235,
        onClick = function() opened = opened + 1 end, tooltip = function(tip) tip:AddLine('Discovery state') end }
    -- registered before the core attaches: created together with the main button
    eq(ns.MinimapButton.AddExtra(spec), true)
    eq(spec.button, nil)
    ns.MinimapButton.Attach()
    local button = assert(spec.button, 'extra button not created')
    eq(button.name, 'TGFDButton'); eq(button.textures[2].path, 'discovery-icon')
    near(button.point[4], math.cos(math.rad(235)) * 92); near(button.point[5], math.sin(math.rad(235)) * 92)
    button.scripts.OnClick(button, 'LeftButton'); eq(opened, 1); eq(ns.calls.browser, 0)
    button.scripts.OnClick(button, 'RightButton'); eq(ns.calls.menuOwner, button)
    button.scripts.OnEnter(button)
    eq(lines[1], 'Discovery state'); assert(lines[2]:find('Right click'), 'right click hint missing')
    -- dragging saves its own angle and leaves the main button alone
    button.scripts.OnDragStart(button)
    cursor.x, cursor.y = 500, 800
    button.scripts.OnUpdate(button)
    near(ns.settings.discoveryButtonAngle, 90); eq(ns.settings.minimapButtonAngle, 205)
    near(button.point[4], 0); near(button.point[5], 92)
    button.scripts.OnDragStop(button); cursor.x, cursor.y = 0, 0
    ns.settings.showDiscoveryButton = false; ns.MinimapButton.Update()
    eq(button.shown, false); eq(ns.MinimapButton.button.shown, true)
    ns.settings.showDiscoveryButton = true; ns.MinimapButton.Update(); eq(button.shown, true)
    eq(#ns.MinimapButton.Extras(), 1); eq(ns.MinimapButton.Extras()[1], spec)
end)

test('a module registered after the core attached gets its button at once', function()
    local ns = env({ showMinimapButton = true, minimapButtonAngle = 205, showDiscoveryButton = false })
    ns.MinimapButton.Attach()
    local spec = { id = 'Discovery', label = 'Discovery', onClick = function() end }
    ns.MinimapButton.AddExtra(spec)
    assert(spec.button, 'extra button not created')
    eq(spec.showKey, 'showDiscoveryButton'); eq(spec.angleKey, 'discoveryButtonAngle')
    eq(spec.button.shown, false)
    eq(ns.MinimapButton.AddExtra({ id = 'Broken' }), false)
end)

test('settings defaults keep explicit choices and repair invalid angles', function()
    local ns = {}
    assert(loadfile('TitanGatheredForever/Settings.lua'))('TitanGatheredForever', ns)
    local _, settings = ns.Settings.Initialize({ schema = 1 })
    eq(settings.showMinimapButton, true); eq(settings.minimapButtonAngle, 205)
    _, settings = ns.Settings.Initialize({ schema = 1, settings = { showMinimapButton = false, minimapButtonAngle = 33 } })
    eq(settings.showMinimapButton, false); eq(settings.minimapButtonAngle, 33)
    _, settings = ns.Settings.Initialize({ schema = 1, settings = { minimapButtonAngle = 'bad' } })
    eq(settings.minimapButtonAngle, 205)
    _, settings = ns.Settings.Initialize({ schema = 1, settings = { minimapButtonAngle = 1 / 0 } })
    eq(settings.minimapButtonAngle, 205)
    _, settings = ns.Settings.Initialize({ schema = 1 })
    eq(settings.showDiscoveryButton, true); eq(settings.discoveryButtonAngle, 235)
    _, settings = ns.Settings.Initialize({ schema = 1, settings = { showDiscoveryButton = false, discoveryButtonAngle = 0 / 0 } })
    eq(settings.showDiscoveryButton, false); eq(settings.discoveryButtonAngle, 235)
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS minimap button ' .. #tests .. ' checks')
