local _, ns = ...
-- The game's own minimap tooltip of tracked herbs and ores (Find Herbs, Find Minerals) names the node ("Briarthorn").
-- A line is added with the Herbalism or Mining skill that node needs, from the Classic gathering seed, green when the
-- character has the skill and red when not. Only names the seed knows get a line; the game's text is not changed.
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

-- The text of a tooltip line without icons and colors, split into its names.
function Tip.Split(text)
    local result = {}
    if type(text) ~= 'string' then return result end
    text = text:gsub('|T.-|t', ''):gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '')
    for part in text:gmatch('[^\n]+') do
        part = part:match('^%s*(.-)%s*$')
        if part ~= '' then result[#result + 1] = part end
    end
    return result
end

-- The last ten different minimap tooltips, for the live check of the names (the minimap sets its text often).
local function log(first, matched, owner, added)
    if type(ns.db) ~= 'table' then return end
    ns.db.gatherTooltipLog = ns.db.gatherTooltipLog or {}
    local list = ns.db.gatherTooltipLog
    if list[#list] and list[#list].text == first and list[#list].owner == owner then return end
    list[#list + 1] = { at = time and time() or 0, text = first, matched = matched, owner = owner, added = added }
    while #list > 10 do table.remove(list, 1) end
end

local function nameOf(frame)
    local ok, name = pcall(function() return frame.GetName and frame:GetName() end)
    return ok and type(name) == 'string' and name or nil
end

-- The minimap itself, a frame named Minimap..., or a frame inside the minimap.
function Tip.IsMinimap(owner)
    for _ = 1, 6 do
        if type(owner) ~= 'table' then return false end
        if owner == _G.Minimap or owner == _G.MinimapCluster then return true end
        local name = nameOf(owner)
        if name and name:find('^Minimap') then return true end
        local ok, parent = pcall(function() return owner.GetParent and owner:GetParent() end)
        owner = ok and parent or nil
    end
    return false
end

-- Adds the lines to a tooltip that the minimap owns, once per text the game set. Any tooltip that names a known
-- node is logged with its owner, so a minimap that shows its tooltip from another frame can be found.
function Tip.Update(tooltip)
    if not tooltip or not tooltip.GetOwner or not tooltip.NumLines then return end
    if tooltip.tgfGatherCount and tooltip:NumLines() == tooltip.tgfGatherCount then return end
    local owner = tooltip:GetOwner()
    local minimap = Tip.IsMinimap(owner)
    local prefix = tooltip.GetName and tooltip:GetName()
    local found = {}
    for i = 1, tooltip:NumLines() do
        local region = prefix and _G[prefix .. 'TextLeft' .. i]
        for _, name in ipairs(Tip.Split(region and region:GetText())) do
            local node = Tip.Names()[name]
            if node then found[#found + 1] = { name = name, skill = math.max(1, node[1]), kind = node[2] } end
        end
    end
    local first = _G[(prefix or '') .. 'TextLeft1']
    if minimap or #found > 0 then
        log(first and first.GetText and first:GetText() or nil, #found, owner and (nameOf(owner) or 'unnamed') or 'none',
            minimap and #found > 0)
    end
    if #found == 0 or not minimap then return end
    local Style = ns.Style
    local skills = ns.NpcSources and ns.NpcSources.Skills and ns.NpcSources.Skills() or nil
    for _, node in ipairs(found) do
        local have = skills and (skills[node.kind] or 0) or nil
        local number = have == nil and Style.Value(node.skill)
            or Style.Text(have >= node.skill and Style.green or Style.red, node.skill)
        if #found == 1 then
            tooltip:AddLine(Style.Label('Requires ' .. LABELS[node.kind] .. ' ') .. number
                .. (have ~= nil and (Style.Label(', you have ') .. Style.Value(have)) or ''))
        else
            tooltip:AddLine(Style.Label(node.name .. ': ' .. LABELS[node.kind] .. ' ') .. number)
        end
    end
    tooltip.tgfGatherCount = tooltip:NumLines()
    tooltip:Show()
end

-- The minimap sets its tooltip text with SetText (also while it is shown) and shows it; both are followed.
function Tip.Initialize()
    if Tip.hooked or not GameTooltip or not hooksecurefunc then return end
    Tip.hooked = true
    hooksecurefunc(GameTooltip, 'SetText', function(self) self.tgfGatherCount = nil; Tip.Update(self) end)
    GameTooltip:HookScript('OnShow', Tip.Update)
    GameTooltip:HookScript('OnHide', function(self) self.tgfGatherCount = nil end)
    if type(ns.db) == 'table' then ns.db.gatherTooltipHooked = time and time() or 0 end
end
