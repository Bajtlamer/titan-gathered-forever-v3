local _, ns = ...
-- The herb sparkle marks the herb the client soft-targets (the one the interact key would gather), so it can be seen
-- in dark zones. The client shows a label over that object (icon, name, "Herbalism 70"); the sparkle hangs on it.
-- This first part is the live check: it records what the client does when the soft target changes (the last ten
-- changes in TitanGatheredForeverDB.herbSparkleLog, read from the SavedVariables) and /tgf sparkle prints the last one.
local Sparkle = {}
ns.HerbSparkle = Sparkle

Sparkle.CVARS = { 'SoftTargetInteract', 'SoftTargetIconGameObject', 'SoftTargetIconInteract',
    'SoftTargetNameplateInteract', 'SoftTargetInteractRange', 'SoftTargetInteractArc' }
local EVENTS = { 'PLAYER_SOFT_INTERACT_CHANGED', 'NAME_PLATE_UNIT_ADDED', 'NAME_PLATE_UNIT_REMOVED' }
local SOFT = 'softinteract'

-- The name of a unit: nil when there is none, 'secret' when the client hides it.
local function nameOf(unit)
    local name = UnitName and UnitName(unit)
    if name == nil then return nil end
    if not ns.IsPublic(name) then return 'secret' end
    return type(name) == 'string' and name or nil
end

local function isHerb(name)
    if not name or name == 'secret' or not (ns.GatherTooltip and ns.GatherTooltip.Names) then return false end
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

function Sparkle.Initialize()
    if Sparkle.frame or not CreateFrame then return end
    local frame = CreateFrame('Frame')
    Sparkle.frame = frame
    -- An event the client does not know raises an error; the others still register.
    for _, event in ipairs(EVENTS) do pcall(frame.RegisterEvent, frame, event) end
    frame:SetScript('OnEvent', function(_, event, unit) Sparkle.Record(event, unit) end)
end
