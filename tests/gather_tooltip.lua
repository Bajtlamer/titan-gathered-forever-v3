-- The game's minimap tooltip of tracked herbs and ores gets the skill each node needs.
local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end

local function tooltip(owner, texts)
    local tip = { owner = owner, lines = {} }
    for i, text in ipairs(texts) do tip.lines[i] = text end
    function tip:GetOwner() return self.owner end
    function tip:NumLines() return #self.lines end
    function tip:AddLine(text) self.lines[#self.lines + 1] = text end
    function tip:Show() self.shownCount = (self.shownCount or 0) + 1 end
    function tip:GetName() return 'Tip' end
    for i = 1, 10 do _G['TipTextLeft' .. i] = { GetText = function() return tip.lines[i] end } end
    return tip
end

local function fresh(skills)
    local ns = { db = {}, settings = {} }
    ns.Style = { red = 'red' }
    dofile('tests/style_stub.lua')(ns.Style)
    ns.GatherSeed = { items = {
        [2450] = { { 70, 'Briarthorn', 'Herbs' } },
        [10620] = { { 245, 'Small Thorium Vein', 'Mining' }, { 275, 'Rich Thorium Vein', 'Mining' } },
        [2447] = { { 0, 'Peacebloom', 'Herbs' } }, [785] = { { 50, 'Mageroyal', 'Herbs' } } } }
    ns.NpcSources = { Skills = function() return skills end }
    assert(loadfile('TitanGatheredForever/GatherTooltip.lua'))('TitanGatheredForever', ns)
    Minimap = {}
    return ns, ns.GatherTooltip
end

test('a tracked herb on the minimap gets its required skill against the character skill', function()
    local _, G = fresh({ Herbs = 50 })
    local tip = tooltip(Minimap, { 'Briarthorn' })
    G.Update(tip)
    eq(#tip.lines, 2)
    eq(tip.lines[2], '|cgoldRequires Herbalism |r|cred70|r|cgold, you have |r|cwhite50|r')
end)

test('icons and colors around the name are ignored, and several nodes each get a line with the name', function()
    local _, G = fresh({ Mining = 250, Herbs = 300 })
    local tip = tooltip(Minimap, { '|TInterface\\Minimap\\Tracking\\Herb:0|t |cffffffffBriarthorn|r\nSmall Thorium Vein', 'Unknown Thing' })
    G.Update(tip)
    eq(#tip.lines, 4)
    eq(tip.lines[3], '|cgoldBriarthorn: Herbalism |r|cgreen70|r')
    eq(tip.lines[4], '|cgoldSmall Thorium Vein: Mining |r|cgreen245|r')
end)

test('the lines are added once, and only to the minimap tooltip', function()
    local _, G = fresh({ Herbs = 100 })
    local tip = tooltip(Minimap, { 'Peacebloom' })
    G.Update(tip); G.Update(tip)
    eq(#tip.lines, 2); eq(tip.lines[2], '|cgoldRequires Herbalism |r|cgreen1|r|cgold, you have |r|cwhite100|r')
    local other = tooltip({}, { 'Briarthorn' })
    G.Update(other); eq(#other.lines, 1)
    local none = tooltip(Minimap, { 'A Party Member' })
    G.Update(none); eq(#none.lines, 1)
end)

test('a tooltip owned by another minimap frame gets the line too, and an unknown owner is logged', function()
    local ns, G = fresh({ Herbs = 50 })
    local cluster = { GetName = function() return 'MinimapCluster' end }
    local tip = tooltip(cluster, { 'Mageroyal' })
    G.Update(tip)
    eq(#tip.lines, 2)
    local child = { GetName = function() return nil end, GetParent = function() return Minimap end }
    tip = tooltip(child, { 'Briarthorn' })
    G.Update(tip); eq(#tip.lines, 2)
    local bag = { GetName = function() return 'ContainerFrame1Item1' end }
    tip = tooltip(bag, { 'Briarthorn' })
    G.Update(tip); eq(#tip.lines, 1)                                  -- the herb in a bag: not a minimap node
    local last = ns.db.gatherTooltipLog[#ns.db.gatherTooltipLog]
    eq(last.owner, 'ContainerFrame1Item1'); eq(last.matched, 1); eq(last.added, false)
end)

test('unreadable skills give the number in white without the character skill', function()
    local _, G = fresh(nil)
    local tip = tooltip(Minimap, { 'Briarthorn' })
    G.Update(tip)
    eq(tip.lines[2], '|cgoldRequires Herbalism |r|cwhite70|r')
end)

test('the first minimap tooltips are logged for the live check', function()
    local ns, G = fresh({ Herbs = 50 })
    for i = 1, 15 do G.Update(tooltip(Minimap, { 'Briarthorn ' .. i })) end
    G.Update(tooltip(Minimap, { 'Briarthorn' }))
    eq(#ns.db.gatherTooltipLog, 10)
    eq(ns.db.gatherTooltipLog[10].matched, 1)
end)

test('the hooks are set once and the time is kept for the live check', function()
    local ns, G = fresh({})
    local hooked = {}
    GameTooltip = { HookScript = function(_, name) hooked[#hooked + 1] = name end }
    hooksecurefunc = function(_, name) hooked[#hooked + 1] = name end
    time = function() return 77 end
    G.Initialize(); G.Initialize()
    eq(#hooked, 3); eq(ns.db.gatherTooltipHooked, 77)
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS gather tooltip ' .. #tests .. ' checks')
