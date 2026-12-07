local _, ns = ...
-- The herb sparkle marks the herb the client soft-targets (the one the interact key would gather), so it can be seen
-- in dark zones. The client shows a label over that object (icon, name, "Herbalism 70"); the sparkle hangs on it.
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
for _, pair in ipairs(Sparkle.WANTED) do MANAGED[pair[1]] = pair[2] end
local SOFT = 'softinteract'

-- The name of a unit: nil when there is none, 'secret' when the client hides it.
local function nameOf(unit)
    local name = UnitName and UnitName(unit)
    if name == nil then return nil end
    if not ns.IsPublic(name) then return 'secret' end
    return type(name) == 'string' and name or nil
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

-- unit: the unit of a nameplate event; nil or 'softinteract' means the soft target itself. A nameplate of another
-- unit is logged only when it is the soft target or a herb, so enemy nameplates do not push the herbs out of the log.
function Sparkle.Record(event, unit)
    if type(ns.db) ~= 'table' then return end
    local other = unit ~= nil and unit ~= SOFT
    local name = nameOf(other and unit or SOFT)
    local herb = isHerb(name)
    local soft = nil
    if other then
        soft = UnitIsUnit and UnitIsUnit(unit, SOFT) == true or false
        if not soft and not herb then return end
    end
    local plate = plateOf(other and unit or SOFT)
    local entry = { at = time and time() or 0, event = event, name = name, herb = herb, plate = plate ~= nil,
        unit = other and unit or nil, soft = soft, cvars = cvars() }
    if plate then
        entry.plateTop = plate.GetTop and plate:GetTop() or nil
        entry.plateWidth = plate.GetWidth and plate:GetWidth() or nil
    end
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

local function herbsModule() return ns.Catalog and ns.Catalog.modules and ns.Catalog.modules.Herbs ~= nil or false end

function Sparkle.IsHerb(name)
    if name == nil or not ns.IsPublic(name) or not herbsModule() then return false end
    return isHerb(name)
end

function Sparkle.Enabled()
    return type(ns.settings) == 'table' and ns.settings.herbSparkle ~= false and herbsModule()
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
local function inCombat() return InCombatLockdown and InCombatLockdown() and true or false end

function Sparkle.ApplySettings()
    if type(ns.settings) ~= 'table' or nodeIconsLoaded() then return end
    if inCombat() then pending = 'apply'; return end
    pending = nil
    -- An original not known before ('') is marked, so a second apply does not save the addon's own value.
    local saved = ns.settings.herbSparkleSaved or {}
    for _, pair in ipairs(Sparkle.WANTED) do
        local name, wanted = pair[1], pair[2]
        local current = readCVar(name)
        if not same(current, wanted) then
            if saved[name] == nil then saved[name] = type(current) == 'string' and current or '' end
            writeCVar(name, wanted)
        end
    end
    if next(saved) then ns.settings.herbSparkleSaved = saved end
end

function Sparkle.RestoreSettings()
    if type(ns.settings) ~= 'table' then return end
    if inCombat() then pending = 'restore'; return end
    pending = nil
    local saved = ns.settings.herbSparkleSaved
    ns.settings.herbSparkleSaved = nil
    if type(saved) ~= 'table' then return end
    for _, pair in ipairs(Sparkle.WANTED) do
        local value = saved[pair[1]]
        if type(value) == 'string' and value ~= '' then writeCVar(pair[1], value) end
    end
end

function Sparkle.OnEvent(event, arg)
    if event == 'PLAYER_REGEN_ENABLED' then
        if pending == 'apply' then Sparkle.ApplySettings() elseif pending == 'restore' then Sparkle.RestoreSettings() end
        return
    end
    if event == 'CVAR_UPDATE' then
        -- A graphics preset or another addon changed a kept setting: it is put back while the sparkle is on.
        if MANAGED[arg] and Sparkle.Enabled() then Sparkle.ApplySettings() end
        return
    end
    Sparkle.Record(event, arg)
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
    elseif type(ns.settings) == 'table' and ns.settings.herbSparkleSaved then
        Sparkle.RestoreSettings()
    end
end
