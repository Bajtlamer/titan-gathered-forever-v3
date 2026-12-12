local _, ns = ...
local PinStyle = {}
ns.PinStyle = PinStyle
local labels = { Mining = 'Titan Gathered Forever Mining spot', Herbs = 'Titan Gathered Forever Herbalism spot', Skinning = 'Titan Gathered Forever Skinning area', Fishing = 'Titan Gathered Forever Fishing spot', Rare = 'Titan Gathered Forever Rare loot', PvP = 'Titan Gathered Forever PvP kill spot',
                Trainer = 'Titan Gathered Forever Profession trainer', WeaponMaster = 'Titan Gathered Forever Weapon master', RecipeVendor = 'Titan Gathered Forever Recipe vendor', Repair = 'Titan Gathered Forever Repair vendor',
                QuestGiver = 'Titan Gathered Forever Quest in progress', QuestGiverPast = 'Titan Gathered Forever Quest giver', RareCreature = 'Titan Gathered Forever Rare creature', Chest = 'Titan Gathered Forever Opened chest',
                QuestGiverReady = 'Titan Gathered Forever Quest ready to turn in', QuestGiverDone = 'Titan Gathered Forever Completed quest', QuestGiverAbandoned = 'Titan Gathered Forever Abandoned quest',
                QuestTurnIn = 'Titan Gathered Forever Quest turn-in', QuestTurnInOpen = 'Titan Gathered Forever Quest turn-in, objectives open',
                Dungeon = 'Titan Gathered Forever Dungeon entrance', Raid = 'Titan Gathered Forever Raid entrance' }
local historyNote = 'Source/zone observations, not a chance at this coordinate.'
local icons = { Mining = 'Interface\\Icons\\Trade_Mining', Herbs = 'Interface\\Icons\\Trade_Herbalism',
                Skinning = 'Interface\\Icons\\INV_Misc_Pelt_Wolf_01', PvP = 'Interface\\Icons\\INV_Sword_04',
                Trainer = 'Interface\\Icons\\INV_Misc_Book_11', WeaponMaster = 'Interface\\Icons\\INV_Sword_27', RecipeVendor = 'Interface\\Icons\\INV_Scroll_03', Repair = 'Interface\\Minimap\\Tracking\\Repair',
                QuestGiver = 'Interface\\GossipFrame\\IncompleteQuestIcon', QuestGiverPast = 'Interface\\Icons\\INV_Misc_Note_01', RareCreature = 'Interface\\Icons\\INV_Misc_Head_Dragon_01', Chest = 'Interface\\Icons\\INV_Box_01',
                QuestGiverReady = 'Interface\\GossipFrame\\ActiveQuestIcon', QuestGiverDone = 'Interface\\RaidFrame\\ReadyCheck-Ready',
                QuestGiverAbandoned = 'Interface\\RaidFrame\\ReadyCheck-NotReady',
                QuestTurnIn = 'Interface\\GossipFrame\\ActiveQuestIcon', QuestTurnInOpen = 'Interface\\GossipFrame\\IncompleteQuestIcon',
                Dungeon = 'Interface\\Icons\\INV_Misc_Bone_HumanSkull_01', Raid = 'Interface\\Icons\\INV_Misc_Head_Dragon_Black' }

function PinStyle.Label(kind) return labels[kind] or ('Titan Gathered Forever ' .. kind .. ' material source') end
function PinStyle.Icon(itemID, kind)
    if kind == 'PvP' then return icons.PvP end
    if type(itemID) == 'number' and C_Item and C_Item.GetItemIconByID then
        return C_Item.GetItemIconByID(itemID) or icons[kind] or 'Interface\\Icons\\INV_Misc_Bag_10'
    end
    return icons[kind] or 'Interface\\Icons\\INV_Misc_Bag_10'
end

-- The game's own map icons for some kinds (the blue and the orange portal swirl of the world map entrances). The
-- first atlas the client has is used; a client without them keeps the texture of icons above.
PinStyle.atlases = { Dungeon = { 'Dungeon' }, Raid = { 'Raid' } }
function PinStyle.Atlas(kind)
    if not (C_Texture and C_Texture.GetAtlasInfo) then return end
    for _, name in ipairs(PinStyle.atlases[kind] or {}) do
        local ok, info = pcall(C_Texture.GetAtlasInfo, name)
        if ok and info then return name end
    end
end

-- Puts the icon of a pin on its texture: the game atlas when there is one, otherwise the texture with its whole image
-- (a pin is reused for other kinds, and an atlas leaves its own texture coordinates behind).
-- The swirl fills only the middle of its atlas image, so it is drawn larger than the pin, on the same centre.
PinStyle.ATLAS_SCALE = 1.8
local function fit(texture, scale)
    local pin = texture.GetParent and texture:GetParent()
    if not (pin and texture.ClearAllPoints and texture.SetSize) then return end
    if scale then
        texture:ClearAllPoints()
        texture:SetPoint('CENTER', pin, 'CENTER')
        texture:SetSize(pin:GetWidth() * scale, pin:GetHeight() * scale)
        texture.tgfScaled = true
    elseif texture.tgfScaled then
        texture:ClearAllPoints()
        texture:SetAllPoints(pin)
        texture.tgfScaled = nil
    end
end
function PinStyle.SetIcon(texture, itemID, kind)
    local atlas = PinStyle.Atlas(kind)
    if atlas and pcall(texture.SetAtlas, texture, atlas) then fit(texture, PinStyle.ATLAS_SCALE); return end
    fit(texture, nil)
    texture:SetTexture(PinStyle.Icon(itemID, kind))
    if texture.SetTexCoord then texture:SetTexCoord(0, 1, 0, 1) end
end

-- The Mining or Herbalism skill an ore or herb spot needs (Classic gathering seed: every node that always yields the
-- item, with its skill), each number green when the character has the skill and red when not, white when the skill
-- cannot be read. No line for an item the seed does not know.
local gatherSkills = { Mining = 'Mining', Herbs = 'Herbalism' }
function PinStyle.SkillLines(node)
    local lines, skill = {}, node and gatherSkills[node.kind]
    local nodes = skill and ns.GatherSeed and ns.GatherSeed.items and ns.GatherSeed.items[node.itemID]
    if type(nodes) ~= 'table' or #nodes == 0 then return lines end
    local Style = ns.Style
    local skills = ns.NpcSources and ns.NpcSources.Skills and ns.NpcSources.Skills() or nil
    local have = skills and (skills[node.kind] or 0) or nil
    local parts = {}
    for _, entry in ipairs(nodes) do
        local required = math.max(1, entry[1])
        local number = have == nil and Style.Value(required)
            or Style.Text(have >= required and Style.green or Style.red, required)
        parts[#parts + 1] = number .. Style.Label(' (' .. entry[2] .. ')' .. (next(nodes, _) and ', ' or ''))
    end
    lines[1] = Style.Label('Requires ' .. skill .. ' ') .. table.concat(parts)
    lines[2] = have == nil and Style.Label('Classic data.')
        or (Style.Label('Your ' .. skill .. ': ') .. Style.Value(have) .. Style.Label('. Classic data.'))
    return lines
end

function PinStyle.HistoryLines(node)
    local lines={}
    if node.kind == 'PvP' or not node.itemID then return lines end
    if node.kind == 'Mining' then
        local rates = ns.history and ns.history:Rates((ns.characterID or UnitGUID('player'))) or {}
        local sources, order = {}, {}
        for _, row in ipairs(rates) do
            if row.itemID == node.itemID and row.kind == 'Mining' and row.mapID == node.mapID
                and (row.instanceType or 'none') == 'none' then
                local key = tostring(row.source)
                if not sources[key] then sources[key] = row; order[#order + 1] = key end
            end
        end
        for _, key in ipairs(order) do
            local source = sources[key]
            lines[#lines + 1] = ns.Reports.Source(source)
            lines[#lines + 1] = string.format('Complete mining loot samples: %d', source.trials)
            for _, row in ipairs(rates) do
                if row.kind == 'Mining' and row.mapID == node.mapID and tostring(row.source) == key
                    and (row.instanceType or 'none') == 'none' then
                    lines[#lines + 1] = string.format('%s: %.1f%% (%d / %d samples); %d items',
                        ns.Style.ItemName(row.itemID), row.percent, row.hits, row.trials, row.quantity)
                end
            end
        end
        if #order == 0 then lines[#lines + 1] = 'Drop chances: n/a; no complete mining loot samples recorded.' end
        return lines, #order > 0 and historyNote or nil
    end
    if not ns.history or not ns.Reports then return lines end
    for _,row in ipairs(ns.history:Rates((ns.characterID or UnitGUID('player')),node.itemID))do
        if row.mapID==node.mapID and (row.kind==node.kind or row.kind=='Loot') then
            lines[#lines+1]=string.format('%s: %.1f%% (%d / %d samples)',ns.Reports.Source(row),row.percent,row.hits,row.trials)
            if #lines==2 then break end
        end
    end
    return lines, #lines > 0 and historyNote or nil
end

local defaults = {
    world = { size = 14, shape = 'circle', border = false },
    minimap = { size = 14, shape = 'circle', border = false },
    flight = { size = 18, shape = 'square', border = false },
}
local function finite(value)
    return type(value) == 'number' and value == value and value > -math.huge and value < math.huge
end

function PinStyle.Get(kind, source)
    local fallback = defaults[kind] or defaults.world
    local config = source
    if config == nil then
        local all = ns.settings and ns.settings.iconAppearance
        config = type(all) == 'table' and all[kind]
    end
    if type(config) ~= 'table' then config = {} end
    local size = finite(config.size) and config.size or fallback.size
    size = math.max(12, math.min(40, math.floor(size / 2 + 0.5) * 2))
    return { size = size, shape = (config.shape == 'circle' or config.shape == 'square') and config.shape or fallback.shape,
        border = config.border == true }
end

function PinStyle.Config(source)
    local result = {}
    for kind in pairs(defaults) do result[kind] = PinStyle.Get(kind, source and source[kind]) end
    return result
end

function PinStyle.Default(kind) return PinStyle.Get(kind, {}) end

function PinStyle.Save(config)
    local result = {}
    for kind in pairs(defaults) do result[kind] = PinStyle.Get(kind, type(config) == 'table' and config[kind] or {}) end
    ns.settings.iconAppearance = result
end

function PinStyle.Clear(pin)
    local state = pin.tgfAppearance
    if not state then return end
    if state.masked then state.texture:RemoveMaskTexture(state.mask); state.masked = false end
    if state.outline then state.outline:Hide() end
end

function PinStyle.Texture(pin, texture, style)
    local state = pin.tgfAppearance
    if not state then state = {}; pin.tgfAppearance = state end
    if state.texture ~= texture then PinStyle.Clear(pin); state.texture = texture end
    if style.shape == 'circle' then
        if not state.mask then
            state.mask = pin:CreateMaskTexture()
            state.mask:SetAtlas('CircleMaskScalable')
        end
        state.mask:SetAllPoints(texture)
        if not state.masked then texture:AddMaskTexture(state.mask); state.masked = true end
    elseif state.masked then texture:RemoveMaskTexture(state.mask); state.masked = false end
    if style.border then
        if not state.outline then
            state.outline = pin:CreateTexture(nil, 'OVERLAY')
            state.outline:SetPoint('CENTER', pin, 'CENTER')
        end
        local shape = style.shape == 'circle' and 'Circle' or 'Square'
        state.outline:SetTexture('Interface\\AddOns\\TitanGatheredForever\\Artwork\\PinOutline' .. shape .. '.tga')
        state.outline:SetVertexColor(1, 0.82, 0, 1)
        state.outline:SetSize(pin:GetWidth() * 1.1, pin:GetHeight() * 1.1)
        state.outline:Show()
    elseif state.outline then state.outline:Hide() end
end

function PinStyle.Apply(pin, kind, override)
    -- Preserve callers of the earlier gathering/native-shape helper.
    if kind == true then kind = 'flight' elseif not kind then kind = 'world' end
    if not pin.texture then
        pin.texture = pin:CreateTexture(nil, 'ARTWORK')
        pin.texture:SetAllPoints(pin)
    end
    PinStyle.Texture(pin, pin.texture, PinStyle.Get(kind, override))
end

-- A symbol pin with a drop shadow: the same symbol in black, a little lower and to the right, under it. Used for the
-- silver question mark of a quest in progress, which is otherwise hard to read on a light map. Pins are reused for
-- other kinds, so any other kind hides the shadow.
local shadowed = { QuestGiver = true, QuestGiverReady = true, QuestTurnIn = true, QuestTurnInOpen = true }

function PinStyle.Badge(pin, kind)
    local shadow = pin.tgfShadow
    if not shadowed[kind] then
        if shadow then shadow:Hide() end
        return
    end
    if not shadow then
        shadow = pin:CreateTexture(nil, 'ARTWORK', nil, -1)
        shadow:SetVertexColor(0, 0, 0, 0.75)
        pin.tgfShadow = shadow
    end
    shadow:SetTexture(PinStyle.Icon(nil, kind))
    shadow:ClearAllPoints()
    shadow:SetPoint('TOPLEFT', pin, 'TOPLEFT', 1, -1)
    shadow:SetPoint('BOTTOMRIGHT', pin, 'BOTTOMRIGHT', 1, -1)
    shadow:Show()
end

-- Marks a pin the player asked to find: three concentric red rings that pulse and form one thick band, and a
-- frame level above the neighbouring pins. Switching it off restores the ordinary pin. The rings reuse the
-- circle outline artwork.
function PinStyle.Highlight(pin, on)
    if not on then
        if not pin.tgfRingOn then return end
        pin.tgfRingOn = false
        for _, ring in ipairs(pin.tgfRings) do ring:Hide() end
        local parent = pin:GetParent()
        pin:SetFrameLevel((parent and parent:GetFrameLevel() or 0) + 1)
        pin:SetScript('OnUpdate', nil)
        return
    end
    if not pin.tgfRings then
        pin.tgfRings = {}
        for index = 1, 3 do
            local ring = pin:CreateTexture(nil, 'OVERLAY')
            ring:SetTexture('Interface\\AddOns\\TitanGatheredForever\\Artwork\\PinOutlineCircle.tga')
            ring:SetVertexColor(1, 0.13, 0.13, 1)
            ring:SetPoint('CENTER', pin, 'CENTER')
            pin.tgfRings[index] = ring
        end
    end
    local base = math.max(pin:GetWidth() * 1.7, 24)
    for index, ring in ipairs(pin.tgfRings) do
        local size = base + (index - 1) * 2.5
        ring:SetSize(size, size)
    end
    for _, ring in ipairs(pin.tgfRings) do ring:Show() end
    local parent = pin:GetParent()
    pin:SetFrameLevel((parent and parent:GetFrameLevel() or 0) + 50)
    pin:SetScript('OnUpdate', function()
        local alpha = 0.65 + 0.35 * math.sin(GetTime() * 4)
        for _, ring in ipairs(pin.tgfRings) do ring:SetAlpha(alpha) end
    end)
    pin.tgfRingOn = true
end

function PinStyle.RestoreNative(pin)
    PinStyle.Clear(pin)
    if pin.tgfFlightOriginalScale then
        if pin:GetScale() == pin.tgfFlightAppliedScale then pin:SetScale(pin.tgfFlightOriginalScale) end
        pin.tgfFlightOriginalScale, pin.tgfFlightAppliedScale = nil, nil
    end
end

function PinStyle.Native(pin, style, worldScale)
    if not pin.Texture or not pin.GetScale or not pin.SetScale or not pin.GetEffectiveScale then return false end
    local width, scale, effective = pin:GetWidth(), pin:GetScale(), pin:GetEffectiveScale()
    if not finite(width) or not finite(scale) or not finite(effective) or not finite(worldScale)
        or width <= 0 or scale <= 0 or effective <= 0 or worldScale <= 0 then return false end
    local nextScale = scale * style.size * worldScale / (width * effective)
    if not finite(nextScale) or nextScale <= 0 or nextScale > 10000 then return false end
    if not pin.tgfFlightAppliedScale or scale ~= pin.tgfFlightAppliedScale then pin.tgfFlightOriginalScale = scale end
    pin:SetScale(nextScale); pin.tgfFlightAppliedScale = pin:GetScale()
    PinStyle.Texture(pin, pin.Texture, style)
    return true
end
