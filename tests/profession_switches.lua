local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end

-- Skill line IDs of the client: Mining 186, Herbalism 182, Tailoring 197, Alchemy 171.
local IDS = { Mining = 186, Herbs = 182, Tailoring = 197, Alchemy = 171, Blacksmithing = 164, Enchanting = 333,
    Engineering = 202, Leatherworking = 165, Skinning = 393, Cooking = 185, Fishing = 356, FirstAid = 129 }
local learned, readable

local calls, clock = 0, 0
GetTime = function() return clock end
local function skillStub()
    C_SkillInfo = { GetSkillLineInfoByID = function(id)
        calls = calls + 1
        if not readable then return nil end
        for kind, skill in pairs(IDS) do
            if skill == id then
                local rank = learned[kind] or 0
                return { name = kind, rank = rank, maxRank = rank > 0 and 150 or 0 }
            end
        end
    end }
end

local function fresh(settings, characterID)
    learned, readable = { Mining = 120, Herbs = 80 }, true
    skillStub()
    local ns = { IsPublic = function() return true end, characterID = characterID or 'C1' }
    assert(loadfile('TitanGatheredForever/Professions.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/ProfessionSwitches.lua'))('TitanGatheredForever', ns)
    local saved = { characterSettings = {} }
    ns.settings = settings or {}
    ns.ProfessionSwitches.Init(saved, ns.characterID, ns.settings)
    return ns, saved
end

test('readable when the client answers for a skill line', function()
    local ns = fresh()
    eq(ns.Professions.Readable(), true)
    learned = {}
    eq(ns.Professions.Readable(), true)
    readable = false
    eq(ns.Professions.Readable(), false)
end)

test('a character with no profession: the client answers nothing for profession lines, the skill list is loaded', function()
    local ns = fresh()
    learned = {}
    C_SkillInfo = { GetSkillLineInfoByID = function() return nil end }      -- what 1.60.1 does for unlearned lines
    GetNumSkillLines = function() return 6 end                             -- languages, weapons, defense
    ns.ProfessionSwitches.Invalidate()
    eq(ns.Professions.Readable(), true)
    eq(ns.ProfessionSwitches.On('module', 'Alchemy'), false)
    GetNumSkillLines = function() return 0 end                             -- nothing loaded yet
    ns.ProfessionSwitches.Invalidate()
    eq(ns.Professions.Readable(), false)
    GetNumSkillLines = nil
    skillStub()
end)

test('learned professions are on, others off', function()
    local S = fresh().ProfessionSwitches
    eq(S.On('module', 'Mining'), true)
    eq(S.On('spots', 'Herbs'), true)
    eq(S.On('module', 'Tailoring'), false)
    eq(S.On('pins', 'Alchemy'), false)
end)

test('unreadable skills keep everything on', function()
    local S = fresh().ProfessionSwitches
    readable = false
    S.Invalidate()
    eq(S.On('module', 'Tailoring'), true)
    eq(S.On('sparkle', 'Skinning'), true)
end)

test('hand choice wins', function()
    local S = fresh().ProfessionSwitches
    S.Set('module', 'Mining', false)
    eq(S.On('module', 'Mining'), false)
    S.Set('pins', 'Alchemy', true)
    eq(S.On('pins', 'Alchemy'), true)
    S.Set('module', 'Mining', nil)
    eq(S.On('module', 'Mining'), true)
end)

test('old account-wide off carries over once', function()
    local settings = { categories = { Alchemy = false }, mapHerbs = false, mapProfessions = { Tailoring = false },
        mapNpcProfessions = { Tailoring = false }, sparkleSkinning = false }
    local ns, saved = fresh(settings)
    local S = ns.ProfessionSwitches
    learned.Alchemy = 50
    eq(S.On('module', 'Alchemy'), false)
    eq(S.On('spots', 'Herbs'), false)
    eq(S.On('spots', 'Tailoring'), false)
    eq(S.On('pins', 'Tailoring'), false)
    eq(S.On('sparkle', 'Skinning'), false)
    eq(S.On('spots', 'Mining'), true)
    S.Set('module', 'Alchemy', nil)
    S.Init(saved, 'C1', settings)
    eq(S.On('module', 'Alchemy'), true)
end)

test('learned later turns on when the skills change', function()
    local S = fresh().ProfessionSwitches
    eq(S.On('module', 'Tailoring'), false)
    learned.Tailoring = 1
    S.Invalidate()                                            -- SKILL_LINES_CHANGED
    eq(S.On('module', 'Tailoring'), true)
end)

test('the learned set is read once until the skills change', function()
    local S = fresh().ProfessionSwitches
    S.Invalidate()
    calls = 0
    for _ = 1, 200 do S.On('spots', 'Mining'); S.On('pins', 'Alchemy') end
    assert(calls <= 24, 'C_SkillInfo read ' .. calls .. ' times')
    learned.Alchemy = 1
    eq(S.On('pins', 'Alchemy'), false)                        -- cached until the event
    S.Invalidate()
    eq(S.On('pins', 'Alchemy'), true)
end)

test('unreadable skills are asked again at most once a second', function()
    local S = fresh().ProfessionSwitches
    readable, clock = false, 100
    S.Invalidate()
    calls = 0
    for _ = 1, 200 do eq(S.On('module', 'Tailoring'), true) end
    assert(calls <= 12, 'C_SkillInfo read ' .. calls .. ' times')
    readable = true
    eq(S.On('module', 'Tailoring'), true)                     -- still within the second
    clock = 101.5
    eq(S.On('module', 'Tailoring'), false)                    -- read again: not learned
end)

test('secret skill values count as not readable', function()
    local ns = fresh()
    ns.IsPublic = function() return false end
    ns.ProfessionSwitches.Invalidate()
    eq(ns.Professions.Readable(), false)
    eq(ns.ProfessionSwitches.On('module', 'Mining'), true)
end)

test('per character', function()
    local ns, saved = fresh()
    local S = ns.ProfessionSwitches
    S.Set('module', 'Mining', false)
    ns.characterID = 'C2'
    S.Init(saved, 'C2', ns.settings)
    eq(S.On('module', 'Mining'), true)
    ns.characterID = 'C1'
    eq(S.On('module', 'Mining'), false)
end)

test('export and import of the hand choices', function()
    local S = fresh().ProfessionSwitches
    S.Set('pins', 'Alchemy', true)
    eq(S.Hand().pins.Alchemy, true)
    S.ApplyHand({ module = { Mining = false } })
    eq(S.On('module', 'Mining'), false)
    eq(S.On('pins', 'Alchemy'), false)
    S.ApplyHand(nil)
    eq(S.On('module', 'Mining'), false)
    S.ApplyHand({ module = { Mining = 'x' }, bogus = { Mining = true } })
    eq(S.On('module', 'Mining'), true)
end)

test('a switch before Init follows today (on unless the old switch is off)', function()
    learned, readable = { Mining = 120 }, true
    skillStub()
    local ns = { IsPublic = function() return true end, characterID = 'C9', settings = { categories = { Alchemy = false } } }
    assert(loadfile('TitanGatheredForever/Professions.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/ProfessionSwitches.lua'))('TitanGatheredForever', ns)
    eq(ns.ProfessionSwitches.On('module', 'Tailoring'), true)
    eq(ns.ProfessionSwitches.On('module', 'Alchemy'), false)
end)

local failed = 0
for _, case in ipairs(tests) do
    local ok, err = pcall(case[2])
    if not ok then failed = failed + 1; print('FAIL ' .. case[1] .. ': ' .. tostring(err)) end
end
if failed > 0 then os.exit(1) end
print('PASS profession switches ' .. #tests .. ' checks')
