-- The tooltip of an herb or ore in the world gets the skill the node needs; secret text is never touched.
local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end

local SECRET = setmetatable({}, { __index = function() error('indexed a secret value') end })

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
    local ns = { db = {}, settings = {}, IsPublic = function(value) return value ~= SECRET end }
    ns.Style = { red = 'red' }
    dofile('tests/style_stub.lua')(ns.Style)
    ns.GatherSeed = { items = {
        [2450] = { { 70, 'Briarthorn', 'Herbs' } },
        [10620] = { { 245, 'Small Thorium Vein', 'Mining' }, { 275, 'Rich Thorium Vein', 'Mining' } },
        [2447] = { { 0, 'Peacebloom', 'Herbs' } } } }
    ns.NpcSources = { Skills = function() return skills end }
    UIParent = {}
    assert(loadfile('TitanGatheredForever/GatherTooltip.lua'))('TitanGatheredForever', ns)
    return ns, ns.GatherTooltip
end

test('an herb in the world gets its required skill against the character skill', function()
    local _, G = fresh({ Herbs = 50 })
    local tip = tooltip(UIParent, { 'Briarthorn' })
    G.Update(tip, 'object')
    eq(#tip.lines, 2)
    eq(tip.lines[2], '|cgoldRequires Herbalism |r|cred70|r|cgold, you have |r|cwhite50|r')
    G.Update(tip, 'object'); eq(#tip.lines, 2)                         -- once
end)

test('the lowest skill of a name is used, no minimum is 1, and unreadable skills give a white number', function()
    local _, G = fresh({ Mining = 250, Herbs = 10 })
    local tip = tooltip(UIParent, { 'Rich Thorium Vein' })
    G.Update(tip, 'object'); eq(tip.lines[2], '|cgoldRequires Mining |r|cred275|r|cgold, you have |r|cwhite250|r')
    tip = tooltip(UIParent, { 'Peacebloom' })
    G.Update(tip, 'object'); eq(tip.lines[2], '|cgoldRequires Herbalism |r|cgreen1|r|cgold, you have |r|cwhite10|r')
    _, G = fresh(nil)
    tip = tooltip(UIParent, { 'Briarthorn' })
    G.Update(tip, 'object'); eq(tip.lines[2], '|cgoldRequires Herbalism |r|cwhite70|r')
end)

test('secret text is never touched and gets no line', function()
    local _, G = fresh({ Herbs = 50 })
    local tip = tooltip(UIParent, { SECRET })
    G.Update(tip, 'show')
    eq(#tip.lines, 1)
end)

test('the fallback only serves tooltips of the default place, and unknown names get nothing', function()
    local _, G = fresh({ Herbs = 50 })
    local bag = tooltip({}, { 'Briarthorn' })
    G.Update(bag, 'show'); eq(#bag.lines, 1)                           -- an herb in a bag: not a node
    local unit = tooltip(UIParent, { 'Stormwind Guard' })
    G.Update(unit, 'show'); eq(#unit.lines, 1)
    local world = tooltip(UIParent, { 'Briarthorn' })
    G.Update(world, 'show'); eq(#world.lines, 2)
end)

test('the hooks use the object tooltip callback and the fallback once, and the first tooltips are logged', function()
    local ns, G = fresh({ Herbs = 50 })
    local calls = {}
    Enum = { TooltipDataType = { Object = 7 } }
    TooltipDataProcessor = { AddTooltipPostCall = function(kind) calls[#calls + 1] = 'post' .. kind end }
    GameTooltip = { HookScript = function(_, name) calls[#calls + 1] = name end }
    G.Initialize(); G.Initialize()
    eq(table.concat(calls, ','), 'post7,OnShow,OnHide')
    for i = 1, 12 do G.Update(tooltip(UIParent, { 'Briarthorn' }), 'object') end
    eq(#ns.db.gatherTooltipLog, 1)                                    -- the same text is logged once
    G.Update(tooltip(UIParent, { SECRET }), 'show')
    eq(ns.db.gatherTooltipLog[2].text, 'secret'); eq(ns.db.gatherTooltipLog[2].source, 'show')
    Enum, TooltipDataProcessor, GameTooltip = nil, nil, nil
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS gather tooltip ' .. #tests .. ' checks')
