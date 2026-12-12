-- The Trends data: daily records turned into day, week or month buckets.
local function eq(actual, expected, what)
    assert(actual == expected, (what or '') .. ': expected ' .. tostring(expected) .. ', got ' .. tostring(actual))
end

_G.time = os.time
_G.date = os.date
local ns = {}
assert(loadfile('TitanGatheredForever/Trends.lua'))('TitanGatheredForever', ns)
local Trends = ns.Trends

local function at(year, month, day) return os.time({ year = year, month = month, day = day, hour = 12 }) end
local function key(year, month, day) return os.date('%Y-%m-%d', at(year, month, day)) end
local NOW = at(2026, 12, 12)

-- day buckets with gaps: 7 days, two of them recorded
do
    local store = { Forever = { A = { days = {
        [key(2026, 12, 10)] = { gained = 500, spent = 100, moneyFirst = 1000, moneyLast = 1400, played = 600,
            income = { loot = 200, quest = 100 }, spend = { repair = 40 }, xp = { kill = 300, quest = 200 }, xpBonus = { group = 40 },
            levelFirst = 20, levelLast = 21, kills = 5, items = { [2447] = 3, [765] = 2 } },
        [key(2026, 12, 12)] = { gained = 50, moneyLast = 1450, played = 60 },
        [key(2026, 11, 1)] = { gained = 9999 },
    } } } }
    local result = Trends.Buckets(store, 'Forever', 'A', 7, NOW)
    eq(result.unit, 'day', 'unit'); eq(#result.list, 7, 'seven days')
    local first, gap, rich, today = result.list[1], result.list[6], result.list[5], result.list[7]
    eq(first.from, key(2026, 12, 6), 'oldest first'); eq(today.from, key(2026, 12, 12), 'today last')
    eq(gap.recorded, false, 'gap'); eq(gap.gained, nil, 'gap has no gained')
    eq(rich.recorded, true, 'recorded'); eq(rich.gained, 500); eq(rich.spent, 100); eq(rich.balance, 1400, 'balance')
    eq(rich.income.loot, 200); eq(rich.income.other, 200, 'other = gained - named'); eq(rich.repair, 40)
    eq(rich.experience, 500, 'experience'); eq(rich.xp.kill, 300); eq(rich.xpBonus.group, 40, 'group bonus'); eq(rich.levels, 1, 'levels gained')
    eq(rich.levelFirst, 20); eq(rich.levelLast, 21); eq(rich.kills, 5); eq(rich.gathered, 5); eq(rich.items[2447], 3)
    eq(gap.balance, 1400, 'a gap day keeps the balance'); eq(today.balance, 1450)
    eq(first.balance, nil, 'no balance known before the first record')
    local totals = Trends.Totals(result.list)
    eq(totals.gained, 550); eq(totals.spent, 100); eq(totals.experience, 500); eq(totals.levels, 1); eq(totals.played, 660)
end

-- other income never below 0, and absent when nothing is left over
do
    local store = { Forever = { A = { days = { [key(2026, 12, 12)] = { gained = 100, income = { auction = 300 } } } } } }
    local bucket = Trends.Buckets(store, 'Forever', 'A', 7, NOW).list[7]
    eq(bucket.income.other, nil, 'clamped'); eq(bucket.income.auction, 300)
end

-- other income is clamped per day, so one day's surplus of named income does not hide another day's other income
do
    local store = { Forever = { A = { days = {
        [key(2026, 12, 7)] = { gained = 100 },
        [key(2026, 12, 8)] = { income = { auction = 100 } },
    } } } }
    local result = Trends.Buckets(store, 'Forever', 'A', 365, NOW)
    eq(result.list[#result.list].income.other, 100, 'other per day in a week')
end

-- all characters: sums, and a balance carried from before the period for a character not played in it
do
    local store = { Forever = {
        A = { days = { [key(2026, 12, 11)] = { gained = 10, moneyLast = 100, played = 30, levelFirst = 5, levelLast = 7 } } },
        B = { days = { [key(2026, 12, 11)] = { gained = 20, played = 40, levelFirst = 30, levelLast = 30 },
                       [key(2026, 1, 1)] = { moneyLast = 5000 } } },
    } }
    local bucket = Trends.Buckets(store, 'Forever', false, 7, NOW).list[6]
    eq(bucket.gained, 30, 'summed gained'); eq(bucket.played, 70); eq(bucket.balance, 5100, 'carried balance')
    eq(bucket.levels, 2, 'levels summed'); eq(bucket.levelFirst, nil, 'no single level for all characters')
    eq(Trends.Buckets(store, 'Forever', false, 7, NOW).list[1].balance, 5000, 'B known before the period')
end

-- week buckets above 120 days, month buckets above 730 days
do
    local store = { Forever = { A = { days = { [key(2026, 12, 7)] = { kills = 1 }, [key(2026, 12, 12)] = { kills = 2 } } } } }
    local result = Trends.Buckets(store, 'Forever', 'A', 365, NOW)
    eq(result.unit, 'week', 'week unit')
    local last = result.list[#result.list]
    eq(last.from, key(2026, 12, 7), 'week starts on Monday'); eq(last.to, key(2026, 12, 12)); eq(last.kills, 3)
    store.Forever.A.days[key(2023, 1, 15)] = { kills = 1 }
    result = Trends.Buckets(store, 'Forever', 'A', 'all', NOW)
    eq(result.unit, 'month', 'month unit'); eq(result.list[1].from, key(2023, 1, 15), 'month from the first record')
    eq(result.list[1].kills, 1); eq(result.list[#result.list].kills, 3)
end

-- 'all' starts at the first recorded day
do
    local store = { Forever = { A = { days = { [key(2026, 12, 9)] = { kills = 1 } } } } }
    local result = Trends.Buckets(store, 'Forever', 'A', 'all', NOW)
    eq(result.unit, 'day'); eq(#result.list, 4, 'from the 9th to the 12th'); eq(result.list[1].kills, 1)
end

-- a daylight saving change keeps distinct day keys
do
    local result = Trends.Buckets({}, 'Forever', 'A', 30, at(2026, 11, 5))
    local seen = {}
    for _, bucket in ipairs(result.list) do
        assert(not seen[bucket.from], 'repeated day ' .. bucket.from)
        seen[bucket.from] = true
    end
    eq(#result.list, 30)
    eq(result.list[1].from, key(2026, 10, 7)); eq(result.list[30].from, key(2026, 11, 5))
end

-- no record at all
do
    local result = Trends.Buckets(nil, 'Forever', 'A', 'all', NOW)
    eq(#result.list, 1, 'all without records is today only'); eq(result.list[1].recorded, false)
    eq(Trends.Totals(result.list).gained, nil)
    eq(Trends.Buckets({ Forever = { A = { days = { bad = 1 } } } }, 'Forever', 'A', 7, NOW).list[7].recorded, false)
end

print('trends: all checks passed')
