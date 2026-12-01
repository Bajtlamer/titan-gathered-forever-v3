local _, ns = ...
-- The tooltip of an herb or ore in the world (pointing at the plant or the vein) shows only its name in the colour of
-- its difficulty; the skill it needs is said only when gathering fails. A line is added with the Herbalism or Mining
-- skill the node needs, from the Classic gathering seed, green when the character has it and red when not.
-- The name is read only when it is a public value: the minimap tracking tooltip (SetMinimapMouseover) carries a secret
-- name on WoW Forever and is left alone.
local Tip = {}
ns.GatherTooltip = Tip

local LABELS = { Herbs = 'Herbalism', Mining = 'Mining' }

-- node name -> { skill, kind }, the lowest skill of a name.
local names
function Tip.Names()
    if names then return names end
    names = {}
    for _, nodes in pairs(ns.GatherSeed and ns.GatherSeed.items or {}) do
        for _, node in ipairs(nodes) do
            local known = names[node[2]]
            if LABELS[node[3]] and (not known or node[1] < known[1]) then names[node[2]] = { node[1], node[3] } end
        end
    end
    return names
end

-- The last ten different tooltips seen, for the live check (source 'object' or 'show', text 'secret' when hidden).
local function log(text, source, matched)
    if type(ns.db) ~= 'table' then return end
    ns.db.gatherTooltipLog = ns.db.gatherTooltipLog or {}
    local list = ns.db.gatherTooltipLog
    local last = list[#list]
    if last and last.text == text and last.source == source then return end
    list[#list + 1] = { at = time and time() or 0, text = text, source = source, matched = matched }
    while #list > 10 do table.remove(list, 1) end
end

-- source: 'object' (the game's callback for world object tooltips) or 'show' (any tooltip shown; only those in the
-- default place, owned by UIParent, are looked at).
function Tip.Update(tooltip, source)
    if not tooltip or not tooltip.NumLines or not tooltip.GetOwner then return end
    if source ~= 'object' and tooltip:GetOwner() ~= _G.UIParent then return end
    if tooltip.tgfGatherCount and tooltip:NumLines() == tooltip.tgfGatherCount then return end
    local prefix = tooltip.GetName and tooltip:GetName()
    local region = prefix and _G[prefix .. 'TextLeft1']
    local text = region and region.GetText and region:GetText()
    if not ns.IsPublic(text) then log('secret', source, false); return end
    if type(text) ~= 'string' then return end
    local node = Tip.Names()[text]
    log(text, source, node ~= nil)
    if not node then return end
    local Style, label, required = ns.Style, LABELS[node[2]], math.max(1, node[1])
    local skills = ns.NpcSources and ns.NpcSources.Skills and ns.NpcSources.Skills() or nil
    local have = skills and (skills[node[2]] or 0) or nil
    local number = have == nil and Style.Value(required)
        or Style.Text(have >= required and Style.green or Style.red, required)
    tooltip:AddLine(Style.Label('Requires ' .. label .. ' ') .. number
        .. (have ~= nil and (Style.Label(', you have ') .. Style.Value(have)) or ''))
    tooltip.tgfGatherCount = tooltip:NumLines()
    tooltip:Show()
end

function Tip.Initialize()
    if Tip.hooked or not GameTooltip then return end
    Tip.hooked = true
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType
        and Enum.TooltipDataType.Object then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Object, function(tooltip) Tip.Update(tooltip, 'object') end)
    end
    GameTooltip:HookScript('OnShow', function(self) Tip.Update(self, 'show') end)
    GameTooltip:HookScript('OnHide', function(self) self.tgfGatherCount = nil end)
end
