local _, ns = ...
local Button = {}
ns.MinimapButton = Button

-- A round button on the minimap edge: left click toggles the recipes and statistics window, right click opens the
-- addon menu, dragging moves it around the minimap. Same look and placement rules as other Titan plugins.
local DEFAULT_ANGLE, OFFSET = 205, 22

Button.HINTS = {
    'Left click: your materials, recipes and statistics',
    'Right click: settings menu',
    'Drag: move around the minimap',
}

-- The modules of the collection, from the game's addon list: each installed module with its state, Active (loaded and
-- switched on), Switched off (loaded, hidden in the TGF settings) or Disabled (off in the AddOns list), and every module
-- of the collection that is not in the list as Not installed (ns.KnownModules, generated with the catalogue). Every
-- installed module's version is read, but shown only for a module that does not match the core (never Discovery).
local PREFIX = 'TitanGatheredForever_'
local FOLDER_IDS = { AuctionItems = 'Auction', Herbalism = 'Herbs' }   -- when the generated list is missing
function Button.Modules()
    local api = C_AddOns
    if not api or not api.GetNumAddOns or not api.GetAddOnInfo then return {} end
    local loaded = api.IsAddOnLoaded or IsAddOnLoaded
    local known = {}
    for _, module in ipairs(ns.KnownModules or {}) do known[module.folder] = module end
    local rows, seen = {}, {}
    local okCount, count = pcall(api.GetNumAddOns)
    for index = 1, okCount and type(count) == 'number' and count or 0 do
        local ok, name, title = pcall(api.GetAddOnInfo, index)
        if ok and type(name) == 'string' and name:sub(1, #PREFIX) == PREFIX then
            seen[name] = true
            local suffix = name:sub(#PREFIX + 1)
            local module = known[name]
            local label = type(title) == 'string' and title:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '') or suffix
            -- the full name without Titan, the same for every module: Gathered Forever: Alchemy, Gathered Forever: Discovery
            label = label:gsub('^Titan ', '')
            if not label:find('^Gathered Forever: ') then label = 'Gathered Forever: ' .. label:gsub('^Gathered ', '') end
            -- the settings key of the module (Herbs for the Herbalism folder), from the generated list
            local row = { name = name, id = module and module.id or FOLDER_IDS[suffix] or suffix, label = label, discovery = suffix == 'Discovery' }
            local okLoaded, isLoaded = false, nil
            if loaded then okLoaded, isLoaded = pcall(loaded, name) end
            if not okLoaded or isLoaded ~= true then row.state = 'disabled'
            -- Hiding the Auction items group only hides the material list group: the Auction house features keep running.
            -- The Quests, Instances and Groups modules have no material group.
            elseif not row.discovery and row.id ~= 'Auction' and row.id ~= 'Quests' and row.id ~= 'Instances' and row.id ~= 'Groups'
                and ns.Catalog and ns.Catalog.professionKinds and ns.Catalog.professionKinds[row.id] and ns.Catalog.Shown
                and not ns.Catalog.Shown(row.id) then row.state = 'off'
            elseif not row.discovery and row.id ~= 'Auction' and row.id ~= 'Quests' and row.id ~= 'Instances' and row.id ~= 'Groups' and ns.settings and type(ns.settings.categories) == 'table'
                and not (ns.Catalog and ns.Catalog.professionKinds and ns.Catalog.professionKinds[row.id])
                and ns.settings.categories[row.id] == false then row.state = 'off'
            else row.state = 'active' end
            if api.GetAddOnMetadata then
                local okVersion, version = pcall(api.GetAddOnMetadata, name, 'Version')
                if okVersion and type(version) == 'string' then row.version = version end
            end
            rows[#rows + 1] = row
        end
    end
    for _, module in ipairs(ns.KnownModules or {}) do
        if not seen[module.folder] then
            local label = 'Gathered Forever: ' .. module.label
            rows[#rows + 1] = { name = module.folder, id = module.id, label = label, state = 'missing',
                discovery = module.standalone == true }
        end
    end
    -- installed modules first, then Discovery, then what is not installed, each by name
    local function rank(row) return (row.state == 'missing' and 2 or 0) + (row.discovery and 1 or 0) end
    table.sort(rows, function(a, b)
        if rank(a) ~= rank(b) then return rank(a) < rank(b) end
        return a.label < b.label
    end)
    return rows
end

-- The modules that are not professions get a game icon of their own: a coin for the auction house, a scroll for Quests,
-- a skull (the dungeon entrance pins use it too) for Instances, a plate chestpiece (as its own artwork) for Equip Assistant,
-- a spyglass for Discovery, a group prayer for Groups.
Button.MODULE_ICONS = { Auction = 'Interface\\Icons\\INV_Misc_Coin_01', Quests = 'Interface\\Icons\\INV_Scroll_03',
    Instances = 'Interface\\Icons\\INV_Misc_Bone_HumanSkull_01', EquipAssistant = 'Interface\\Icons\\INV_Chest_Plate01',
    Discovery = 'Interface\\Icons\\INV_Misc_Spyglass_02', Groups = 'Interface\\Icons\\Spell_Holy_PrayerOfHealing02' }
function Button.Icon(id)
    local Style = ns.Style
    local icon = Style.ProfessionIcon and Style.ProfessionIcon(id) or ''
    if icon == '' and Button.MODULE_ICONS[id] and Style.Icon then icon = Style.Icon(Button.MODULE_ICONS[id]) end
    return icon
end

local STATES = { active = { 'Active', 'green' }, off = { 'Switched off', 'gray' }, disabled = { 'Disabled', 'orange' },
    missing = { 'Not installed', 'red' } }

-- What the button shows when pointed at: the version, the installed modules with their state, the Titan Panel
-- entry and the clicks.
function Button.Tooltip(tip)
    local Style = ns.Style
    local version
    if C_AddOns and C_AddOns.GetAddOnMetadata then
        local ok, value = pcall(C_AddOns.GetAddOnMetadata, 'TitanGatheredForever', 'Version')
        if ok and type(value) == 'string' then version = value end
    end
    version = version or (ns.Titan and ns.Titan.version) or ''
    tip:AddDoubleLine(Style.Text(Style.gold, 'Titan Gathered Forever'), Style.Text(Style.white or 'ffffffff', 'v' .. version))
    local modules = Button.Modules()
    tip:AddLine(' ')
    tip:AddLine(Style.Text(Style.gold, 'Modules'))
    if #modules == 0 then tip:AddLine(Style.Text(Style.gray, 'No profession module installed.')) end
    local missing, outdated = false, false
    for _, row in ipairs(modules) do
        local state = STATES[row.state]
        local icon = Button.Icon(row.id)
        -- a module that is not installed is named in gray and its state is red, so it stands out from the installed ones
        local color = row.state == 'missing' and Style.gray or (Style.white or 'ffffffff')
        -- The modules are released with the core, so their version is shown only when it differs from the core's (orange:
        -- update it). Discovery has its own version line, shown in its window title instead.
        local stale = row.version and not row.discovery and version ~= '' and row.version ~= version
        local label = icon .. Style.Text(color, row.label)
            .. (stale and Style.Text(Style.orange or Style.gray, ' v' .. row.version) or '')
        outdated = outdated or stale
        tip:AddDoubleLine(label, Style.Text(Style[state[2]] or Style.gray, state[1]))
        missing = missing or row.state == 'missing'
    end
    local panel = ns.Titan and ns.Titan.PanelState and ns.Titan.PanelState() or 'missing'
    local panelStates = { active = { 'Active', 'green' }, disabled = { 'Disabled', 'orange' }, missing = { 'Not installed', 'gray' } }
    local shown = panelStates[panel] or panelStates.missing
    tip:AddDoubleLine(Style.Text(Style.gold, 'Titan Panel'), Style.Text(Style[shown[2]] or Style.gray, shown[1]))
    -- a line divides the list from the notes and the instructions below it
    if Style.Separator then Style.Separator(tip) else tip:AddLine(' ') end
    if outdated then tip:AddLine(Style.Text(Style.orange or Style.gray, 'A module in orange is of another version than the core: update it.')) end
    if missing then tip:AddLine(Style.Text(Style.gray, 'Modules not installed: CurseForge or titan-gathered.com')) end
    for _, hint in ipairs(Button.HINTS) do tip:AddLine(Style.Text(Style.gray, hint)) end
end

-- offset: how far the button center sits outside the minimap edge (OFFSET for the main button).
function Button.Position(angle, width, height, offset)
    local radians = math.rad(angle)
    offset = offset or OFFSET
    return math.cos(radians) * (width / 2 + offset), math.sin(radians) * (height / 2 + offset)
end

function Button.AngleFromCursor(cursorX, cursorY, centerX, centerY)
    local angle = math.deg(math.atan2(cursorY - centerY, cursorX - centerX))
    if angle < 0 then angle = angle + 360 end
    return angle
end

-- Builds one round minimap button: the background, the masked icon and the tracking border of the game's own buttons,
-- left and right clicks, the tooltip and dragging around the minimap edge. spec.angleKey names the saved angle.
local function create(spec)
    local button = CreateFrame('Button', spec.frameName, UIParent)
    button:SetSize(32, 32)
    button:SetFrameStrata('MEDIUM')
    button:SetFrameLevel(8)

    local background = button:CreateTexture(nil, 'BACKGROUND')
    background:SetTexture('Interface\\Minimap\\UI-Minimap-Background')
    background:SetSize(24, 24)
    background:SetPoint('CENTER')
    local icon = button:CreateTexture(nil, 'ARTWORK')
    icon:SetTexture(spec.texture)
    icon:SetSize(20, 20)
    icon:SetPoint('CENTER')
    icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
    if button.CreateMaskTexture then
        local mask = button:CreateMaskTexture()
        if mask then
            mask:SetTexture('Interface\\CHARACTERFRAME\\TempPortraitAlphaMask')
            mask:SetAllPoints(icon)
            icon:AddMaskTexture(mask)
        end
    end
    local border = button:CreateTexture(nil, 'OVERLAY')
    border:SetTexture('Interface\\Minimap\\MiniMap-TrackingBorder')
    border:SetSize(54, 54)
    border:SetPoint('TOPLEFT')

    local function place()
        local x, y = Button.Position(ns.settings[spec.angleKey] or spec.defaultAngle, Minimap:GetWidth(), Minimap:GetHeight(), spec.offset)
        button:ClearAllPoints()
        button:SetPoint('CENTER', Minimap, 'CENTER', x, y)
    end
    button:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    button:RegisterForDrag('LeftButton')
    button:SetScript('OnClick', function(self, which)
        if which == 'RightButton' then ns.Titan.Menu(self) else spec.onClick(self) end
    end)
    button:SetScript('OnEnter', function(self)
        GameTooltip:SetOwner(self, 'ANCHOR_LEFT')
        local ok = pcall(spec.tooltip, GameTooltip)
        if not ok then GameTooltip:AddLine(spec.label or 'Titan Gathered Forever') end
        GameTooltip:Show()
    end)
    button:SetScript('OnLeave', function() GameTooltip:Hide() end)
    button:SetScript('OnDragStart', function(self)
        self:SetScript('OnUpdate', function()
            local centerX, centerY = Minimap:GetCenter()
            if not centerX then return end
            local scale = Minimap:GetEffectiveScale()
            local cursorX, cursorY = GetCursorPosition()
            ns.settings[spec.angleKey] = Button.AngleFromCursor(cursorX / scale, cursorY / scale, centerX, centerY)
            place()
        end)
    end)
    button:SetScript('OnDragStop', function(self) self:SetScript('OnUpdate', nil) end)
    place()
    return button
end

-- Buttons of other modules (Discovery): each is shown when its setting is not false, sits at its own saved angle and
-- shares the right-click menu of the main button. The core keeps their settings, so the menu and the Options page can
-- switch them. spec: id, label, frameName, texture, showKey, angleKey, defaultAngle, onClick(button), tooltip(tip).
Button.extras, Button.extraOrder = {}, {}
-- An extra button sits at the same distance from the minimap edge as the main one and the buttons of other addons
-- (live 0.6.113: 10 put it visibly closer than the others).
Button.EXTRA_OFFSET = OFFSET
Button.EXTRA_HINTS = { 'Right click: Titan Gathered Forever menu', 'Drag: move around the minimap' }

local function attachExtra(spec)
    if spec.button or not Minimap or not ns.settings then return end
    local tooltip = spec.tooltip
    spec.button = create({ frameName = spec.frameName, texture = spec.texture, angleKey = spec.angleKey,
        defaultAngle = spec.defaultAngle, offset = spec.offset or Button.EXTRA_OFFSET, label = spec.label, onClick = spec.onClick, tooltip = function(tip)
            if tooltip then tooltip(tip) else tip:AddLine(ns.Style.Text(ns.Style.gold, spec.label)) end
            for _, hint in ipairs(Button.EXTRA_HINTS) do tip:AddLine(ns.Style.Text(ns.Style.gray, hint)) end
        end })
end

function Button.AddExtra(spec)
    if type(spec) ~= 'table' or type(spec.id) ~= 'string' or type(spec.onClick) ~= 'function' then return false end
    if not Button.extras[spec.id] then Button.extraOrder[#Button.extraOrder + 1] = spec.id end
    Button.extras[spec.id] = spec
    spec.showKey = spec.showKey or ('show' .. spec.id .. 'Button')
    spec.angleKey = spec.angleKey or (spec.id:sub(1, 1):lower() .. spec.id:sub(2) .. 'ButtonAngle')
    spec.defaultAngle = spec.defaultAngle or 235
    if Button.button then attachExtra(spec) end
    Button.Update()
    return true
end

-- The registered extra buttons in registration order, for the menu and the Options page.
function Button.Extras()
    local list = {}
    for _, id in ipairs(Button.extraOrder) do list[#list + 1] = Button.extras[id] end
    return list
end

function Button.Update()
    if Button.button then Button.button:SetShown(ns.settings.showMinimapButton ~= false) end
    for _, spec in pairs(Button.extras) do
        if spec.button then spec.button:SetShown(ns.settings[spec.showKey] ~= false) end
    end
end

function Button.Attach()
    if Button.button or not Minimap then return end
    Button.button = create({ frameName = 'TitanGatheredForeverMinimapButton',
        texture = 'Interface\\AddOns\\TitanGatheredForever\\Artwork\\AddonIcon',
        angleKey = 'minimapButtonAngle', defaultAngle = DEFAULT_ANGLE, onClick = function() ns.Nav.Toggle() end,
        tooltip = Button.Tooltip })
    for _, id in ipairs(Button.extraOrder) do attachExtra(Button.extras[id]) end
    Button.Update()
end
