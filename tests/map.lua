local frames = {}
local function frame(parent)
    local f = { parent = parent, shown = false, scripts = {}, hooks = {}, width = 1000, height = 600 }
    function f:SetAllPoints() end
    function f:SetText(value) self.text = value end
    function f:SetSize(w, h) self.width, self.height = w, h end
    function f:GetWidth() return self.width end
    function f:GetHeight() return self.height end
    function f:GetFrameLevel() return 1 end
    function f:GetEffectiveScale() return self.effectiveScale or 1 end
    function f:SetFrameLevel() end
    function f:SetFrameStrata(value) self.strata = value end
    function f:SetParent(value) self.parent = value end
    function f:GetParent() return self.parent end
    function f:SetScript(name, fn) self.scripts[name] = fn end
    function f:HookScript(name, fn) self.hooks[name] = fn end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:IsShown() return self.shown end
    function f:ClearAllPoints() end
    function f:SetPoint(point, relative, _, x, y) self.x, self.y, self.point, self.relative = x, y, point, relative end
    function f:CreateTexture()
        return { SetAllPoints = function() end, SetTexture = function(_, value) self.icon = value end,
            SetColorTexture = function() end, AddMaskTexture = function(self,mask) self.mask=mask end, RemoveMaskTexture = function(self) self.mask=nil end,
            SetSize = function() end, SetPoint = function() end }
    end
    function f:CreateMaskTexture() return { SetAtlas = function() end, SetAllPoints = function() end } end
    frames[#frames + 1] = f
    return f
end
CreateFrame = function(_, _, parent) return frame(parent) end
date = function(_, timestamp) return tostring(timestamp) end
C_Item = { GetItemIconByID = function(id) return id + 1000 end }
GameTooltip = { SetOwner = function() end, AddLine = function() end, Show = function() end, Hide = function() end }
local ns = { settings = { showGatheringWorld = true }, IsPublic = function() return true end,
    Style = { Separator = function(tooltip) tooltip:AddLine(' ') end, ItemName = function(id) return 'Item ' .. id end } }
dofile('tests/style_stub.lua')(ns.Style)
assert(loadfile('TitanGatheredForever/PinStyle.lua'))('TitanGatheredForever', ns)
assert(loadfile('TitanGatheredForever/Map.lua'))('TitanGatheredForever', ns)
local canvas, world = frame(), frame()
world:Show()
world.mapID = 1
function world:GetCanvas() return canvas end
function world:GetMapID() return self.mapID end
local points = { { mapID = 1, x = 0.4, y = 0.6, itemID = 2770, kind = 'Mining', count = 1, lastSeen = 100 } }
local controller = { List = function(_, mapID) return mapID == 1 and points or {} end }
local map = ns.Map.New(world, controller)
assert(#map.pins == 1 and map.pins[1].shown)
assert(map.pins[1].strata == 'HIGH', 'Native world-map drawing covers icons in the default MEDIUM strata')
assert(map.pins[1].x == 400 and map.pins[1].y == -360)
assert(map.pins[1].icon == 3770, 'Resource icon was not used')
world.mapID = 2; map:Refresh(true); assert(not map.pins[1].shown)
world.mapID = 1; map:Refresh(true); assert(map.pins[1].shown)
local allocated = #frames
map:Refresh(true); assert(#frames == allocated, 'Pins were not reused')
canvas.width = 500; map:Refresh(); assert(map.pins[1].x == 200)
ns.settings.showGatheringWorld = false; map:Refresh(true); assert(not map.pins[1].shown)
ns.settings.showGatheringWorld = true; map:Refresh(true); assert(map.pins[1].shown)
world:Hide(); map:Refresh(true); assert(not map.pins[1].shown)
world:Show(); canvas.width = 0
local delayed = ns.Map.New(world, controller)
assert(not delayed.overlay.shown)
canvas.width = 1000
assert(canvas.hooks.OnSizeChanged, 'Canvas readiness has no refresh callback')
canvas.hooks.OnSizeChanged()
assert(delayed.pins[1].shown and delayed.pins[1].x == 400)
assert(loadfile('TitanGatheredForever/Gathering.lua'))('TitanGatheredForever', ns)
local sourceReady = false
ns.gathering = ns.Gathering.New({
    CanRecord = function() return true end,
    Now = function() return 100 end, Timestamp = function() return 10000 end,
    Position = function() return { mapID = 1, x = 0.25, y = 0.75 } end,
    Loot = function() return { { slot = 1, itemID = 765,
        sources = sourceReady and { 'GameObject-0-1-2-3-657380-9' } or {} } } end,
}, {}, function() return { [765] = 0 } end, function() return true end)
ns.Catalog = { modules = { Herbs = {} } }; WorldMapFrame = world
ns.Map.Attach()
ns.gathering:Cast('UNIT_SPELLCAST_START', 'player', 'herbCast', 2366)
ns.gathering:Cast('UNIT_SPELLCAST_SUCCEEDED', 'player', 'herbCast', 2366)
ns.gathering:LootReady(); sourceReady = true; ns.gathering:LootReady()
ns.gathering:SlotCleared(1); ns.gathering:LootClosed()
local herbPin = ns.Map.instance.pins[1]
assert(herbPin and herbPin.shown and herbPin.icon == 1765, 'Recorded herb did not draw its own item icon')
assert(herbPin.x == 250 and herbPin.y == -450, 'Herb icon is not at the recorded position')
canvas.effectiveScale = 0.125
ns.Map.instance:Refresh()
assert(herbPin.width * canvas:GetEffectiveScale() == 14, 'Zoomed-out canvas shrank the herb icon below 14 pixels')
canvas.effectiveScale = 0.25
ns.Map.instance:Refresh()
assert(herbPin.width * canvas:GetEffectiveScale() == 14, 'Zoom changes did not preserve icon size')
-- A player can browse a parent map while observations retain their zone map ID.
C_Map = { GetMapRectOnMap = function(child, parent)
    if child == 1 and parent == 2 then return 0.2, 0.6, 0.1, 0.5 end
end }
world.mapID = 2; ns.Map.instance:Refresh(true)
local projected = ns.Map.instance.pins[1]
assert(projected.shown, 'Parent map did not show the saved zone observation')
assert(math.abs(projected.x - 300) < 0.001 and math.abs(projected.y + 240) < 0.001)
ns.settings.showGatheringWorld = false; ns.Map.instance:Refresh(true)
assert(not projected.shown, 'World map switch failed to hide projected icons')
ns.settings.showGatheringWorld = true; ns.Map.instance:Refresh(true); assert(projected.shown)
local oldCanvas = canvas
canvas = frame(); canvas.width, canvas.height, canvas.effectiveScale = oldCanvas.width, oldCanvas.height, oldCanvas.effectiveScale
ns.Map.instance:Refresh()
assert(ns.Map.instance.overlay.parent == canvas, 'Same-size replacement canvas left icons on the old canvas')
ns.Catalog.modules = { Skinning = {} }; ns.Map.instance = nil
ns.gathering = ns.Gathering.New({}, { maps = { [2] = {
    { mapID = 2, x = 0.5, y = 0.5, kind = 'Skinning', itemID = 783, count = 1, lastSeen = 100 },
    { mapID = 2, x = 0.5, y = 0.5, kind = 'Skinning', itemID = 2318, count = 1, lastSeen = 100 },
} } }, function() return {} end, function() return true end)
ns.Map.Attach()
local skins = ns.Map.instance.pins
assert(#skins == 2 and skins[1].shown and skins[2].shown, 'Skinning-only module did not attach and render')
assert(skins[1].x == 500 and skins[2].x == 500 and skins[1].y == -300 and skins[2].y == -300, 'Co-located materials were moved away from their saved coordinates')
assert(skins[1].icon ~= skins[2].icon, 'Material artwork identities were lost')
ns.gathering.saved.maps[2][1].count = 50
ns.Map.instance:Refresh(true)
assert(skins[1].x == 500 and skins[2].x == 500, 'Repeated observations spread icons into a row')
assert(ns.gathering.saved.maps[2][1].x == ns.gathering.saved.maps[2][2].x, 'Display separation moved saved observations')
assert(map.clearButton and map.clearButton.parent == world)
-- In the title bar, left of the maximize button (or of the close button), in both map sizes: a
-- wide text button under the title bar covered the quest log search box of the small map.
-- A red text button with the addon name, easy to spot: a 24 px icon was too small to notice.
assert(map.clearButton.text and map.clearButton.text:find('Gathered Forever', 1, true), tostring(map.clearButton.text))
assert(map.clearButton.text:find('AddonIcon', 1, true), 'the addon icon leads the text')
assert(map.clearButton.width >= 130 and map.clearButton.height == 20, map.clearButton.width .. 'x' .. map.clearButton.height)
local maximize, close = frame(world), frame(world)
world.MaximizeMinimizeFrame, world.BorderFrame = maximize, { CloseButton = close }
ns.Map.PlaceOptionsButton(map.clearButton, world)
assert(map.clearButton.point == 'RIGHT' and map.clearButton.relative == maximize)
local border = frame(world)
maximize.parent = border
ns.Map.PlaceOptionsButton(map.clearButton, world)
assert(map.clearButton.parent == border, 'the button joins the frame of the title bar buttons, or it is drawn under it')
maximize.parent = world
world.MaximizeMinimizeFrame = nil
ns.Map.PlaceOptionsButton(map.clearButton, world)
assert(map.clearButton.relative == close)
world.BorderFrame = nil
ns.Map.PlaceOptionsButton(map.clearButton, world)
assert(map.clearButton.point == 'TOPRIGHT' and map.clearButton.relative == world)
local tips = {}
local savedTooltip = GameTooltip
GameTooltip = { SetOwner = function() end, AddLine = function(_, text) tips[#tips + 1] = text end, Show = function() end, Hide = function() end }
map.clearButton.scripts.OnEnter(map.clearButton)
GameTooltip = savedTooltip
assert(tips[1] == 'Map options', tostring(tips[1]))
local opened
ns.Titan = { MapMenu = function(owner, target) opened = {owner, target} end }
map.clearButton.scripts.OnClick(map.clearButton)
assert(opened[1] == map.clearButton and opened[2] == world)
ns.settings.iconAppearance={world={size=28,shape='square',border=false}}
ns.Map.instance:Refresh(true)
assert(skins[1].width*canvas:GetEffectiveScale()==28,'World-map appearance size did not apply')
assert(skins[1].texture.mask==nil,'Full-image selection left the circular crop attached')
assert(skins[1].x==500 and skins[1].y==-300,'Appearance changed a saved marker position')
ns.settings.iconAppearance=nil
points[#points+1]={mapID=1,x=.42,y=.61,kind='PvP',count=3,honorEstimate=60,lastSeen=200}
world.mapID=1
map:Refresh(true)
assert(map.visibleCount==2 and map.pins[2].shown,'PvP kill node was not rendered on the world map')
assert(map.pins[2].icon=='Interface\\Icons\\INV_Sword_04','PvP marker did not use a distinct weapon icon')
local lines={};GameTooltip.AddLine=function(_,line)lines[#lines+1]=line end
local skillLines=ns.PinStyle.SkillLines;ns.PinStyle.SkillLines=function(node)return{'Requires for '..tostring(node.itemID)}end
map.pins[1].scripts.OnEnter(map.pins[1])
local skill=false;for _,line in ipairs(lines)do if line=='Requires for '..tostring(map.pins[1].node.itemID) then skill=true end end
assert(skill,'World map hover omitted the required gathering skill')
ns.PinStyle.SkillLines=skillLines;lines={}
map.pins[2].scripts.OnEnter(map.pins[2])
local found=false;for _,line in ipairs(lines)do if line:find('3 honorable kills',1,true)then found=true end end
assert(found,'PvP marker tooltip omitted its count')
-- Trainer and recipe vendor pins share the overlay, use their own icons and the NPC tooltip.
local npcFilled
ns.NpcSources={Enabled=function()return true end,IsHighlighted=function()return false end,
    List=function(mapID)return {{kind='Trainer',npcID=7,mapID=mapID,x=.55,y=.5,profession='Alchemy'}}end,
    FillTooltip=function(_,node)npcFilled=node.npcID end}
map:Refresh(true)
local npcPin
for _,pin in ipairs(map.pins)do if pin.shown and pin.icon=='Interface\\Icons\\INV_Misc_Book_11'then npcPin=pin end end
assert(npcPin,'trainer pin was not rendered on the world map')
assert(npcPin.x==.55*canvas.width,'trainer pin was not projected onto the canvas')
npcPin.scripts.OnEnter(npcPin)
assert(npcFilled==7,'trainer pin did not use the NPC tooltip')
ns.settings.showGatheringWorld=false;map:Refresh(true)
npcPin=nil
for _,pin in ipairs(map.pins)do if pin.shown and pin.icon=='Interface\\Icons\\INV_Misc_Book_11'then npcPin=pin end end
assert(npcPin,'NPC pins must not depend on the gathering map switch')
ns.settings.showGatheringWorld=true;ns.NpcSources=nil;map:Refresh(true)
-- Highlighted NPC pins get the gold ring; ordinary and gathering pins do not.
local lit={}
local realHighlight=ns.PinStyle.Highlight
ns.PinStyle.Highlight=function(pin,on)lit[pin]=on end
ns.NpcSources={Enabled=function()return true end,IsHighlighted=function(id)return id==7 end,
    List=function(mapID)return {{kind='Trainer',npcID=7,mapID=mapID,x=.55,y=.5,profession='Alchemy'},
        {kind='RecipeVendor',npcID=8,mapID=mapID,x=.6,y=.5,professions={Alchemy=true}}}end,
    FillTooltip=function()end}
lit={};map:Refresh(true)
local ringed,plainNpc=0,0
for _,pin in ipairs(map.pins)do
    if pin.shown and pin.node and pin.node.npcID==7 then assert(lit[pin]==true,'target pin was not highlighted');ringed=ringed+1 end
    if pin.shown and pin.node and pin.node.npcID==8 then assert(lit[pin]==false,'other NPC pin was highlighted');plainNpc=plainNpc+1 end
    if pin.shown and pin.node and not pin.node.npcID then assert(lit[pin]==false,'gathering pin was highlighted') end
end
assert(ringed==1 and plainNpc==1,'expected one highlighted and one ordinary NPC pin')
ns.PinStyle.Highlight=realHighlight;ns.NpcSources=nil;map:Refresh(true)
-- Closing the world map ends the mark, so reopening the map shows no rings.
local cleared={}
ns.NpcSources={Enabled=function()return false end,IsHighlighted=function()return false end,
    HasHighlight=function()return true end,SetHighlight=function(ids)cleared[#cleared+1]=ids==nil and 'nil' or 'set' end,
    List=function()return {}end,FillTooltip=function()end}
assert(world.hooks.OnHide,'the world map must watch for being closed')
world.hooks.OnHide()
assert(#cleared==1 and cleared[1]=='nil','Closing the map did not clear the marked NPCs')
ns.NpcSources.HasHighlight=function()return false end
world.hooks.OnHide()
assert(#cleared==1,'Nothing is cleared when nothing is marked')
ns.NpcSources=nil
print('PASS 15 map rendering, scaling, projection, lifecycle, reuse, toggle and gathering-material checks')
