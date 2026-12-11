local _, ns = ...
-- The gathering sparkle (first the herb sparkle) marks the herb or ore vein the client soft-targets (the one the
-- interact key would gather), so it can be seen in dark zones; only for professions the character has. The client shows a label over that object (icon, name, "Herbalism 70"); the sparkle hangs on it.
-- While on, the client settings that make that label are kept on (the player's own values are saved and put back when
-- it is turned off); when NodeIcons is loaded it owns those settings and they are left alone.
-- The live check records what the client does when the soft target changes (the last ten
-- changes in TitanGatheredForeverDB.herbSparkleLog, read from the SavedVariables) and /tgf sparkle prints the last one.
local Sparkle = {}
ns.HerbSparkle = Sparkle

Sparkle.CVARS = { 'SoftTargetInteract', 'SoftTargetIconGameObject', 'SoftTargetIconInteract',
    'SoftTargetNameplateInteract', 'SoftTargetInteractRange', 'SoftTargetInteractArc' }
local EVENTS = { 'PLAYER_SOFT_INTERACT_CHANGED', 'NAME_PLATE_UNIT_ADDED', 'NAME_PLATE_UNIT_REMOVED', 'PLAYER_REGEN_ENABLED',
    'CVAR_UPDATE' }
-- The settings kept while the sparkle is on, in the order they are set (values proven by NodeIcons on 1.60.1).
Sparkle.WANTED = {
    { 'SoftTargetInteract', '3' },              -- interact targeting for keyboard and mouse too
    { 'SoftTargetInteractRange', '15' },        -- yards
    { 'SoftTargetInteractArc', '2' },           -- all around the player
    { 'SoftTargetNameplateInteract', '1' },     -- the label frame the sparkle hangs on
    { 'SoftTargetIconInteract', '1' },
    { 'SoftTargetIconGameObject', '1' },        -- the icon over herbs and other world objects
    { 'SoftTargetLowPriorityIcons', '1' },
}
local MANAGED = {}
-- By lower-case name: CVAR_UPDATE may report the name in another case.
for _, pair in ipairs(Sparkle.WANTED) do MANAGED[pair[1]:lower()] = pair[2] end
local SOFT = 'softinteract'

-- The name of a unit: nil when there is none, 'secret' when the client hides it.
local function nameOf(unit)
    local name = UnitName and UnitName(unit)
    -- A secret value is never compared or indexed: IsPublic is asked first.
    if not ns.IsPublic(name) then return 'secret' end
    return type(name) == 'string' and name or nil
end

-- The gathering types the sparkle marks, each with the icon drawn in its middle: an atlas of the game and an item icon
-- for when the atlas is missing. Skinning is recognised once the live check shows how a skinnable corpse is reported.
Sparkle.KINDS = { 'Herbs', 'Mining', 'Skinning' }
local ICONS = {
    Herbs = { 'Cursor_GatherHerbs_64', 'Interface\\Icons\\INV_Misc_Flower_02' },
    Mining = { 'Cursor_Mine_64', 'Interface\\Icons\\INV_Ore_Copper_01' },
    Skinning = { 'Cursor_Skin_64', 'Interface\\Icons\\INV_Misc_Pelt_Wolf_01' },
}
-- Other objects (chests, mailboxes, quest objects) show the game's own icon: its texture "Cursor Crosshair_X_64" is
-- the atlas "Cursor_X_64" (live: herbs). The gear stands in when it cannot be read or drawn.
local GEAR = 'Interface\\Icons\\INV_Misc_Gear_01'

-- The seed kind of a node name ('Herbs' or 'Mining'), nil for anything else.
local function kindOf(name)
    if type(name) ~= 'string' or name == 'secret' or not (ns.GatherTooltip and ns.GatherTooltip.Names) then return nil end
    local node = ns.GatherTooltip.Names()[name]
    local kind = node and node[2]
    return (kind == 'Herbs' or kind == 'Mining') and kind or nil
end

local function isHerb(name)
    if type(name) ~= 'string' or name == 'secret' or not (ns.GatherTooltip and ns.GatherTooltip.Names) then return false end
    local node = ns.GatherTooltip.Names()[name]
    return node ~= nil and node[2] == 'Herbs'
end

local function plateOf(unit)
    if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return nil end
    local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
    return ok and plate or nil
end

local function cvars()
    local values = {}
    for _, name in ipairs(Sparkle.CVARS) do
        local ok, value = pcall(function() return GetCVar and GetCVar(name) end)
        if ok then values[name] = value end
    end
    return values
end

function Sparkle.IsSoftTarget(unit)
    if not UnitIsUnit then return false end
    local result = UnitIsUnit(unit, SOFT)
    return ns.IsPublic(result) and result == true
end

-- The nameplate units shown now (from NAME_PLATE_UNIT_ADDED): the label of the soft target may be known only by its
-- nameplateN token. Nameplates are restricted regions: they are anchored to, never measured.
local plates = {}

local function softPlate()
    local plate = plateOf(SOFT)
    if plate then return plate end
    for unit in pairs(plates) do
        if Sparkle.IsSoftTarget(unit) then return plateOf(unit) end
    end
    return nil
end

-- What the client says about a unit being a world object: true, false, 'secret', 'error' or 'no API'.
local function objectState(unit)
    if not UnitIsGameObject then return 'no API' end
    local ok, result = pcall(UnitIsGameObject, unit)
    if not ok then return 'error' end
    if not ns.IsPublic(result) then return 'secret' end
    return result == true
end

-- The texture name of the game icon on a label frame, when it can be read.
local function iconTextureOf(plate)
    local unitFrame = plate and plate.UnitFrame
    local target = type(unitFrame) == 'table' and unitFrame.SoftTargetFrame or nil
    local icon = type(target) == 'table' and target.Icon or nil
    if type(icon) ~= 'table' then return nil end
    local ok, texture = pcall(icon.GetTexture, icon)
    if not ok then return 'error' end
    if not ns.IsPublic(texture) then return 'secret' end
    return (type(texture) == 'string' or type(texture) == 'number') and texture or nil
end

-- The alpha of the game icon on a label frame (0 while its copy sits in the sparkle), for the live check of a
-- doubled icon: the second icon is the game's own when the sparkle is off or this alpha is 0.
local function iconAlphaOf(plate)
    local unitFrame = plate and plate.UnitFrame
    local target = type(unitFrame) == 'table' and unitFrame.SoftTargetFrame or nil
    local icon = type(target) == 'table' and target.Icon or nil
    if type(icon) ~= 'table' or not icon.GetAlpha then return nil end
    local ok, alpha = pcall(icon.GetAlpha, icon)
    if not ok then return 'error' end
    if not ns.IsPublic(alpha) then return 'secret' end
    return type(alpha) == 'number' and alpha or nil
end

-- unit: the unit of a nameplate event; nil or 'softinteract' means the soft target itself. A nameplate of another
-- unit is logged only when it is the soft target or a herb, so enemy nameplates do not push the herbs out of the log.
function Sparkle.Record(event, unit)
    if type(ns.db) ~= 'table' then return end
    local other = unit ~= nil and unit ~= SOFT
    local name = nameOf(other and unit or SOFT)
    local herb = isHerb(name)
    local soft = nil
    if other then
        soft = Sparkle.IsSoftTarget(unit)
        if not soft and not herb then return end
    end
    local plate = plateOf(other and unit or SOFT)
    local entry = { at = time and time() or 0, event = event, name = name, herb = herb, plate = plate ~= nil,
        unit = other and unit or nil, soft = soft, cvars = cvars(), object = objectState(other and unit or SOFT),
        iconTexture = iconTextureOf(plate), iconAlpha = iconAlphaOf(plate),
        sparkle = Sparkle.sparkle ~= nil and Sparkle.sparkle:IsShown() == true,
        objects = type(ns.settings) == 'table' and ns.settings.sparkleObjects == true }
    ns.db.herbSparkleLog = ns.db.herbSparkleLog or {}
    local list = ns.db.herbSparkleLog
    local previous = list[#list]
    if previous and previous.event == entry.event and previous.name == entry.name and previous.unit == entry.unit
        and previous.plate == entry.plate then return end
    list[#list + 1] = entry
    while #list > 10 do table.remove(list, 1) end
end

local function yesNo(value) return value and 'yes' or 'no' end

function Sparkle.Report()
    local Style = ns.Style
    local list = type(ns.db) == 'table' and ns.db.herbSparkleLog
    local entry = list and list[#list]
    if not entry then
        ns.Print(Style.Label('Herb sparkle check: no soft target recorded yet. Walk up to a herb first.'))
        return
    end
    ns.Print(Style.Label('Herb sparkle check: ') .. Style.Value(entry.name or 'none')
        .. Style.Label(', herb ') .. Style.Value(yesNo(entry.herb))
        .. Style.Label(', label frame ') .. Style.Value(yesNo(entry.plate)))
    local parts = {}
    for i, name in ipairs(Sparkle.CVARS) do
        parts[#parts + 1] = Style.Label((i > 1 and ', ' or '') .. name .. ' ') .. Style.Value(entry.cvars and entry.cvars[name] or 'none')
    end
    ns.Print(table.concat(parts))
end

local function hasModule(kind) return ns.Catalog and ns.Catalog.modules and ns.Catalog.modules[kind] ~= nil or false end
local function herbsModule() return hasModule('Herbs') end

function Sparkle.IsHerb(name)
    if name == nil or not ns.IsPublic(name) or not herbsModule() then return false end
    return isHerb(name)
end

function Sparkle.Kind(name)
    if name == nil or not ns.IsPublic(name) then return nil end
    return kindOf(name)
end

-- The character has the profession; when the professions cannot be read the type counts as known, so the marker
-- does not vanish on an unreadable state.
local function trained(kind)
    local skills = ns.NpcSources and ns.NpcSources.Skills and ns.NpcSources.Skills()
    if type(skills) ~= 'table' then return true end
    return skills[kind] ~= nil
end

-- A type is marked when its module is loaded, its switch is on (sparkleHerbs, sparkleMining, sparkleSkinning) and the
-- character has the profession.
function Sparkle.Marks(kind)
    if type(ns.settings) ~= 'table' then return false end
    -- Other objects need no module or profession, and are off until switched on (sparkleObjects).
    if kind == 'Objects' then return ns.settings.sparkleObjects == true end
    if not ICONS[kind] or not hasModule(kind) then return false end
    if ns.settings['sparkle' .. kind] == false then return false end
    return trained(kind)
end

-- The master switch (key herbSparkle, kept from the herb sparkle) with at least one gathering module loaded.
function Sparkle.Enabled()
    if type(ns.settings) ~= 'table' or ns.settings.herbSparkle == false then return false end
    if ns.settings.sparkleObjects == true then return true end
    for _, kind in ipairs(Sparkle.KINDS) do if hasModule(kind) then return true end end
    return false
end

local function nodeIconsLoaded()
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    if not loaded then return false end
    local ok, result = pcall(loaded, 'NodeIcons')
    return ok and result and true or false
end

-- '10.000000' and '10' are the same value.
local function same(current, wanted)
    if current == wanted then return true end
    local a, b = tonumber(current), tonumber(wanted)
    return a ~= nil and a == b
end

local function readCVar(name)
    local ok, value = pcall(function() return GetCVar and GetCVar(name) end)
    return ok and value or nil
end

local function writeCVar(name, value)
    if SetCVar then pcall(SetCVar, name, value) end
end

-- Settings are never changed in combat: the change waits for PLAYER_REGEN_ENABLED.
local pending
-- True while the addon writes settings: the CVAR_UPDATE those writes fire is its own and is not answered.
local busy
local function inCombat() return InCombatLockdown and InCombatLockdown() and true or false end

function Sparkle.ApplySettings()
    if type(ns.settings) ~= 'table' or nodeIconsLoaded() then return end
    if inCombat() then pending = 'apply'; return end
    pending = nil
    -- An original not known before ('') is marked, so a second apply does not save the addon's own value.
    -- The table is stored before the first write, so nothing the writes trigger can start a second one.
    local saved = ns.settings.herbSparkleSaved or {}
    ns.settings.herbSparkleSaved = saved
    busy = true
    for _, pair in ipairs(Sparkle.WANTED) do
        local name, wanted = pair[1], pair[2]
        local current = readCVar(name)
        if not same(current, wanted) then
            if saved[name] == nil then saved[name] = type(current) == 'string' and current or '' end
            writeCVar(name, wanted)
        end
    end
    busy = false
    if not next(saved) then ns.settings.herbSparkleSaved = nil end
end

function Sparkle.RestoreSettings()
    if type(ns.settings) ~= 'table' then return end
    if inCombat() then pending = 'restore'; return end
    pending = nil
    local saved = ns.settings.herbSparkleSaved
    ns.settings.herbSparkleSaved = nil
    if type(saved) ~= 'table' then return end
    busy = true
    for _, pair in ipairs(Sparkle.WANTED) do
        local value = saved[pair[1]]
        if type(value) == 'string' and value ~= '' then writeCVar(pair[1], value) end
    end
    busy = false
end

function Sparkle.OnEvent(event, arg)
    if event == 'PLAYER_REGEN_ENABLED' then
        if pending == 'apply' then Sparkle.ApplySettings() elseif pending == 'restore' then Sparkle.RestoreSettings() end
        return
    end
    if event == 'CVAR_UPDATE' then
        -- A graphics preset or another addon changed a kept setting: it is put back while the sparkle is on.
        if not busy and type(arg) == 'string' and ns.IsPublic(arg) and MANAGED[arg:lower()] and Sparkle.Enabled() then
            Sparkle.ApplySettings()
        end
        return
    end
    if event == 'NAME_PLATE_UNIT_ADDED' and type(arg) == 'string' then plates[arg] = true end
    local removedSoft = false
    if event == 'NAME_PLATE_UNIT_REMOVED' then
        removedSoft = arg == SOFT or (arg and Sparkle.IsSoftTarget(arg)) or false
        if type(arg) == 'string' then plates[arg] = nil end
    end
    if removedSoft then Sparkle.Hide() else Sparkle.Update() end
    -- Logged after the update, so the entry shows what the player sees; the live check logs must never stop the
    -- sparkle.
    pcall(Sparkle.Record, event, arg)
    if event == 'PLAYER_SOFT_INTERACT_CHANGED' then pcall(Sparkle.RecordCorpse) end
end

-- The sparkle: a gold glow that breathes and four stars that drift up and fade, one frame reused for every herb.
-- A soft round glow (the action button border drew a square box).
local GLOW = 'Interface\\GLUES\\MODELS\\UI_Draenei\\GenericGlow64'
local STAR = 'Interface\\Cooldown\\star4'
local GOLD = { 1, 0.82, 0.2 }
local STARS = { { -24, -10 }, { 22, -16 }, { -14, 18 }, { 26, 12 }, { 2, -26 } }
-- How far below the game icon the sparkle sits, in pixels (ns.settings.herbSparkleHeight). The client gives no
-- position of the plant itself and the gap between icon and plant changes with distance and camera zoom, so the
-- player picks the height that suits them.
Sparkle.HEIGHTS = { 0, 40, 80, 120 }
Sparkle.DEFAULT_HEIGHT = 40

function Sparkle.Height()
    local height = type(ns.settings) == 'table' and ns.settings.herbSparkleHeight
    for _, value in ipairs(Sparkle.HEIGHTS) do if value == height then return value end end
    return Sparkle.DEFAULT_HEIGHT
end
local CHECK_EVERY = 0.25      -- seconds between backstop checks while shown

local function createSparkle()
    local frame = CreateFrame('Frame', nil, UIParent)
    frame:SetSize(64, 64)
    frame:SetFrameStrata('BACKGROUND')
    frame:Hide()
    local glow = frame:CreateTexture(nil, 'ARTWORK')
    glow:SetTexture(GLOW)
    glow:SetBlendMode('ADD')
    glow:SetVertexColor(GOLD[1], GOLD[2], GOLD[3])
    glow:SetSize(96, 96)
    glow:SetPoint('CENTER', frame, 'CENTER', 0, 0)
    local breathe = glow:CreateAnimationGroup()
    breathe:SetLooping('BOUNCE')
    local fade = breathe:CreateAnimation('Alpha')
    fade:SetFromAlpha(0.4); fade:SetToAlpha(1); fade:SetDuration(0.6)
    breathe:Play()
    for i, spot in ipairs(STARS) do
        local star = frame:CreateTexture(nil, 'OVERLAY')
        star:SetTexture(STAR)
        star:SetBlendMode('ADD')
        star:SetVertexColor(GOLD[1], GOLD[2], GOLD[3])
        star:SetSize(16, 16)
        star:SetPoint('CENTER', frame, 'CENTER', spot[1], spot[2])
        local drift = star:CreateAnimationGroup()
        drift:SetLooping('REPEAT')
        local rise = drift:CreateAnimation('Translation')
        rise:SetOffset(0, 12); rise:SetDuration(1.2); rise:SetStartDelay((i - 1) * 0.3)
        local out = drift:CreateAnimation('Alpha')
        out:SetFromAlpha(1); out:SetToAlpha(0); out:SetDuration(1.2); out:SetStartDelay((i - 1) * 0.3)
        drift:Play()
    end
    -- The copy of the game's herb icon, drawn in the sparkle when it sits below the icon (the game icon cannot move).
    frame.icon = frame:CreateTexture(nil, 'OVERLAY', nil, 7)
    frame.icon:SetSize(32, 32)
    frame.icon:SetPoint('CENTER', frame, 'CENTER', 0, 0)
    frame.icon:Hide()
    local elapsed = 0
    frame:SetScript('OnUpdate', function(_, delta)
        elapsed = elapsed + (delta or 0)
        if elapsed < CHECK_EVERY then return end
        elapsed = 0
        Sparkle.Update()
    end)
    return frame
end

-- The game icon made invisible while its copy sits in the sparkle; it is shown again whenever the sparkle leaves it.
local hiddenIcon
local function showGameIcon()
    if hiddenIcon then pcall(hiddenIcon.SetAlpha, hiddenIcon, 1) end
    hiddenIcon = nil
end

-- The copy is the gathering icon of its type (copying the game icon's image drew nothing live in 0.6.105); an item
-- icon stands in when the atlas is missing. The grey (out of reach) state of the game icon is copied.

-- What the game icon reports, kept in TitanGatheredForeverDB.herbSparkleIcon for the live check.
local function public(value)
    if not ns.IsPublic(value) then return 'secret' end
    if type(value) == 'string' or type(value) == 'number' or type(value) == 'boolean' then return value end
    return value ~= nil and type(value) or nil
end

local function copyIcon(copy, icon, kind)
    local readAtlas, atlas = pcall(icon.GetAtlas, icon)
    local readTexture, texture = pcall(icon.GetTexture, icon)
    local image = ICONS[kind]
    if not image then
        local name = readTexture and ns.IsPublic(texture) and type(texture) == 'string'
            and texture:match('^Cursor Crosshair_(.+)$') or nil
        image = { name and ('Cursor_' .. name) or nil, GEAR }
    end
    local set, result = false, false
    if image[1] then set, result = pcall(copy.SetAtlas, copy, image[1]) end
    local copied = 'atlas'
    if not set or result == false then copy:SetTexture(image[2]); copied = 'texture' end
    local grey, value = pcall(icon.IsDesaturated, icon)
    copy:SetDesaturated(grey and ns.IsPublic(value) and value == true or false)
    if type(ns.db) == 'table' then
        local seen = { atlas = readAtlas and public(atlas) or 'error', texture = readTexture and public(texture) or 'error',
            copied = copied, kind = kind }
        pcall(function() ns.db.herbSparkleIcon = seen end)
    end
    return true
end

-- The live check for skinning: a dead creature soft target is logged (the last five in
-- TitanGatheredForeverDB.herbSparkleCorpse) with its tooltip lines and the game icon over it.
local function iconOf(plate)
    local unitFrame = plate and plate.UnitFrame
    local target = type(unitFrame) == 'table' and unitFrame.SoftTargetFrame or nil
    local icon = type(target) == 'table' and target.Icon or nil
    return type(icon) == 'table' and icon or nil
end

function Sparkle.RecordCorpse()
    if type(ns.db) ~= 'table' or not UnitIsDead then return end
    local dead = UnitIsDead(SOFT)
    if not ns.IsPublic(dead) or dead ~= true then return end
    local entry = { at = time and time() or 0, name = nameOf(SOFT), dead = true, lines = {} }
    local data = C_TooltipInfo and C_TooltipInfo.GetUnit and C_TooltipInfo.GetUnit(SOFT)
    local lines = type(data) == 'table' and ns.IsPublic(data) and data.lines
    if type(lines) == 'table' then
        for i = 1, math.min(#lines, 8) do
            local text = type(lines[i]) == 'table' and lines[i].leftText
            entry.lines[i] = public(text) or ''
        end
    end
    local icon = iconOf(softPlate())
    if icon then
        local readAtlas, atlas = pcall(icon.GetAtlas, icon)
        local readTexture, texture = pcall(icon.GetTexture, icon)
        entry.atlas = readAtlas and public(atlas) or 'error'
        entry.texture = readTexture and public(texture) or 'error'
    end
    ns.db.herbSparkleCorpse = ns.db.herbSparkleCorpse or {}
    local list = ns.db.herbSparkleCorpse
    list[#list + 1] = entry
    while #list > 5 do table.remove(list, 1) end
end

-- A skinnable corpse has a label only because enemy nameplates are on: the game draws the creature's name, its empty
-- health bar and its level there. For a character who can skin it, everything on that label but the game icon is
-- made invisible while the sparkle marks the corpse, and shown again when the sparkle leaves it.
local hiddenParts, hiddenPlate = {}, nil
local function showPlateParts()
    for part in pairs(hiddenParts) do pcall(part.SetAlpha, part, 1) end
    hiddenParts, hiddenPlate = {}, nil
end

local function hideParts(keep, ...)
    for i = 1, select('#', ...) do
        local part = select(i, ...)
        if type(part) == 'table' and part ~= keep and part.SetAlpha and pcall(part.SetAlpha, part, 0) then
            hiddenParts[part] = true
        end
    end
end

-- Called on every update: the game may show a part again when it refreshes the label.
local function hidePlateParts(plate)
    local unitFrame = type(plate) == 'table' and plate.UnitFrame or nil
    if type(unitFrame) ~= 'table' then return end
    if hiddenPlate ~= plate then showPlateParts() end
    hiddenPlate = plate
    local keep = unitFrame.SoftTargetFrame
    if plate.GetChildren then pcall(function() hideParts(unitFrame, plate:GetChildren()) end) end
    if unitFrame.GetChildren then pcall(function() hideParts(keep, unitFrame:GetChildren()) end) end
    if unitFrame.GetRegions then pcall(function() hideParts(keep, unitFrame:GetRegions()) end) end
end

function Sparkle.Hide()
    showPlateParts()
    showGameIcon()
    if Sparkle.sparkle then Sparkle.sparkle:Hide() end
end

-- The type the game icon over the soft target shows: its texture names the action (live 0.6.106: a herb reports
-- "Cursor Crosshair_GatherHerbs_64"). Skinnable corpses are known only this way; herbs and ore whose names are not in
-- the gathering seed too.
local ICON_KINDS = { { 'skin', 'Skinning' }, { 'gatherherbs', 'Herbs' }, { 'mine', 'Mining' } }
function Sparkle.IconKind(icon)
    if not icon then return nil end
    local ok, texture = pcall(icon.GetTexture, icon)
    if not ok or not ns.IsPublic(texture) or type(texture) ~= 'string' then return nil end
    local lower = texture:lower()
    for _, pair in ipairs(ICON_KINDS) do
        if lower:find(pair[1], 1, true) then return pair[2] end
    end
    return nil
end

-- The soft target is a world object, not a character (only objects count as other objects).
local function isObject() return objectState(SOFT) == true end

-- Shows the sparkle on the soft target when it is a marked gathering type with a label frame, hides it otherwise.
function Sparkle.Update()
    if not Sparkle.Enabled() or not CreateFrame then Sparkle.Hide(); return end
    local plate = softPlate()
    local icon = iconOf(plate)
    local kind = Sparkle.Kind(nameOf(SOFT)) or Sparkle.IconKind(icon) or (isObject() and 'Objects' or nil)
    if not plate or not kind or not Sparkle.Marks(kind) then Sparkle.Hide(); return end
    if kind == 'Skinning' then hidePlateParts(plate) else showPlateParts() end
    Sparkle.sparkle = Sparkle.sparkle or createSparkle()
    local anchor = icon and icon.IsShown and icon:IsShown() and icon or plate
    local frame = Sparkle.sparkle
    frame:ClearAllPoints()
    if not pcall(frame.SetPoint, frame, 'CENTER', anchor, 'CENTER', 0, -Sparkle.Height()) then Sparkle.Hide(); return end
    if anchor == icon and Sparkle.Height() > 0 and copyIcon(frame.icon, icon, kind) then
        if hiddenIcon ~= icon then
            showGameIcon()
            if pcall(icon.SetAlpha, icon, 0) then hiddenIcon = icon end
        end
        frame.icon:Show()
    else
        showGameIcon()
        frame.icon:Hide()
    end
    frame:Show()
end

-- A corpse is an enemy unit: the game gives it a label frame only while enemy nameplates are on (live 0.6.108;
-- NodeIcons has the same limit). The player decides; a hint at login says why corpses get no sparkle.
function Sparkle.SkinningHint()
    if not Sparkle.Enabled() or not Sparkle.Marks('Skinning') or readCVar('nameplateShowEnemies') ~= '0' then return end
    ns.Print(ns.Style.Label('Gathering sparkle: skinnable corpses are marked only while Enemy Unit Nameplate is on (Options, Nameplates).'))
end

-- The switch in the options: on keeps the label settings and shows the sparkle, off puts the player's values back.
function Sparkle.Toggle()
    if Sparkle.Enabled() then
        Sparkle.ApplySettings()
        Sparkle.Update()
    else
        Sparkle.Hide()
        Sparkle.RestoreSettings()
    end
end

function Sparkle.Initialize()
    if Sparkle.events or not CreateFrame then return end
    local frame = CreateFrame('Frame')
    Sparkle.events = frame
    -- An event the client does not know raises an error; the others still register.
    for _, event in ipairs(EVENTS) do pcall(frame.RegisterEvent, frame, event) end
    frame:SetScript('OnEvent', function(_, event, arg) Sparkle.OnEvent(event, arg) end)
    if Sparkle.Enabled() then
        Sparkle.ApplySettings()
        Sparkle.SkinningHint()
    elseif type(ns.settings) == 'table' and ns.settings.herbSparkleSaved then
        Sparkle.RestoreSettings()
    end
end
