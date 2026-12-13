-- The daily recorder: one record per character per day.
local function eq(actual, expected, what)
    assert(actual == expected, (what or '') .. ': expected ' .. tostring(expected) .. ', got ' .. tostring(actual))
end

local clock = os.time({ year = 2026, month = 12, day = 12, hour = 12, min = 0 })
_G.time = function() return clock end
_G.date = os.date
_G.GetRealmName = function() return 'Forever' end
local gameTime = 1000
_G.GetTime = function() return gameTime end
local level = 27
_G.UnitLevel = function() return level end

local ns
local function fresh(saved)
    ns = { db = { daily = saved }, characterID = 'Player-A', IsPublic = function(value) return value ~= 'secret' end }
    assert(loadfile('TitanGatheredForever/Daily.lua'))('TitanGatheredForever', ns)
    return ns.Daily
end
local function key(at) return os.date('%Y-%m-%d', at) end
local function today() return ns.Daily.Days('Forever', 'Player-A')[key(clock)] end
local NOON = clock
local function at(day, hour, min) return os.time({ year = 2026, month = 12, day = day, hour = hour, min = min }) end

-- money_changes
do
    clock = NOON
    local Daily = fresh()
    Daily.Login(1000); Daily.Money(1500); Daily.Money(1200); Daily.Money(1200)
    local day = today()
    eq(day.moneyFirst, 1000, 'moneyFirst'); eq(day.moneyLast, 1200, 'moneyLast')
    eq(day.gained, 500, 'gained'); eq(day.spent, 300, 'spent'); eq(day.offline, nil, 'offline')
end

-- no change: neither gained nor spent
do
    clock = NOON
    local Daily = fresh()
    Daily.Login(1000); Daily.Money(1000)
    eq(today().gained, nil, 'gained'); eq(today().spent, nil, 'spent')
end

-- offline_once: the difference since the last session is taken once per login
do
    clock = NOON
    local Daily = fresh({ Forever = { ['Player-A'] = { lastMoney = 1000, days = {} } } })
    Daily.Login(1600); Daily.Money(1600); Daily.Login(1600)
    local day = today()
    eq(day.offline, 600, 'offline'); eq(day.gained, nil, 'gained'); eq(day.moneyFirst, 1600, 'moneyFirst')
end

-- the first Money of a session without Login acts as the login
do
    clock = NOON
    local Daily = fresh({ Forever = { ['Player-A'] = { lastMoney = 1000, days = {} } } })
    Daily.Money(900)
    eq(today().offline, -100, 'offline'); eq(today().spent, nil, 'spent')
end

-- midnight_money: the new day starts with the balance carried over
do
    clock = at(12, 23, 50)
    local Daily = fresh()
    Daily.Login(1000)
    clock = at(13, 0, 10)
    Daily.Money(1100)
    local day = Daily.Days('Forever', 'Player-A')[key(clock)]
    eq(day.moneyFirst, 1000, 'moneyFirst'); eq(day.gained, 100, 'gained'); eq(day.moneyLast, 1100, 'moneyLast')
end

-- played_split
do
    local Daily = fresh()
    Daily.Played(1200, at(13, 0, 10))
    local days = Daily.Days('Forever', 'Player-A')
    eq(days[key(at(12, 12, 0))].played, 600, 'day 1'); eq(days[key(at(13, 12, 0))].played, 600, 'day 2')
    Daily.Played(30, at(13, 0, 10))
    eq(days[key(at(13, 12, 0))].played, 630, 'day 2 again')
end

-- sources
do
    clock = NOON
    local Daily = fresh()
    Daily.Income('loot', 25); Daily.Income('loot', 5); Daily.Spend('repair', 40); Daily.Experience('kill', 120)
    Daily.Count('kills'); Daily.Count('kills'); Daily.Level(27); Daily.Level(28)
    Daily.Items({ [2447] = 3 }); Daily.Items({ [2447] = 2 })
    local day = today()
    eq(day.income.loot, 30, 'loot'); eq(day.spend.repair, 40, 'repair'); eq(day.xp.kill, 120, 'xp')
    eq(day.kills, 2, 'kills'); eq(day.levelFirst, 27, 'levelFirst'); eq(day.levelLast, 28, 'levelLast')
    eq(day.items[2447], 5, 'items')
end

-- ignored: secret, fractional and negative values
do
    clock = NOON
    local Daily = fresh()
    Daily.Money('secret'); Daily.Income('loot', 2.5); Daily.Experience('kill', -1); Daily.Items({ [2447] = 'secret' })
    Daily.Count('unknown'); Daily.Income('unknown', 5); Daily.Played('secret', clock)
    local days = Daily.Days('Forever', 'Player-A')
    local day = days and days[key(clock)]
    eq(day and day.income, nil, 'income'); eq(day and day.xp, nil, 'xp'); eq(day and day.moneyLast, nil, 'money')
    eq(day and day.items and day.items[2447], nil, 'items'); eq(day and day.played, nil, 'played')
end

-- no_identity
do
    clock = NOON
    local Daily = fresh()
    ns.characterID = nil
    Daily.Income('loot', 5)
    eq(ns.db.daily, nil, 'nothing recorded')
end

-- prune: every day is kept for the lifetime trends; only malformed keys and records are removed
do
    clock = NOON
    local old, kept = key(clock - 1500 * 86400), key(clock - 399 * 86400)
    local Daily = fresh({ Forever = { ['Player-A'] = { days = { [old] = { kills = 1 }, [kept] = { kills = 1 },
        bad = { kills = 1 }, [7] = { kills = 1 }, [key(clock - 86400)] = 'broken' } } } })
    Daily.Login(10)
    local days = Daily.Days('Forever', 'Player-A')
    eq(days[old].kills, 1, 'old day'); eq(days[kept].kills, 1, 'kept day')
    eq(days.bad, nil, 'malformed key'); eq(days[7], nil, 'number key'); eq(days[key(clock - 86400)], nil, 'not a table')
end

-- journal_feeds_daily: experience, counts, time played and the level come from the levels journal
do
    clock = NOON
    local Daily = fresh()
    assert(loadfile('TitanGatheredForever/Journal.lua'))('TitanGatheredForever', ns)
    level, gameTime = 27, 1000
    ns.Journal.Start()
    ns.Journal.Experience(100, 'quest', 27)
    ns.Journal.Count('deaths')
    gameTime = 1060
    ns.Journal.Flush()
    local day = today()
    eq(day.xp.quest, 100, 'xp'); eq(day.deaths, 1, 'deaths'); eq(day.played, 60, 'played'); eq(day.levelFirst, 27, 'level')
    level = 28; ns.Journal.LevelUp(28)
    eq(today().levelLast, 28, 'levelLast')
end

-- midnight_level: a day that begins mid-session starts with the level carried over
do
    clock = at(12, 23, 30)
    local Daily = fresh()
    Daily.Level(20)
    clock = at(13, 1, 0)
    Daily.Experience('kill', 10)
    local day = Daily.Days('Forever', 'Player-A')[key(clock)]
    eq(day.levelFirst, 20, 'levelFirst carried'); eq(day.levelLast, 20, 'levelLast carried')
    Daily.Level(21)
    eq(day.levelFirst, 20, 'levelFirst kept'); eq(day.levelLast, 21, 'levelLast')
end

-- loot_messages: every item the player loots (corpses, gathering, won rolls) and the group's share of the coin
do
    clock = NOON
    _G.LOOT_ITEM_SELF = 'You receive loot: %s.'
    _G.LOOT_ITEM_SELF_MULTIPLE = 'You receive loot: %sx%d.'
    _G.LOOT_ITEM_PUSHED_SELF = 'You receive item: %s.'
    _G.LOOT_MONEY_SPLIT = 'Your share of the loot is %s.'
    _G.LOOT_MONEY_SPLIT_GUILD = 'Your share of the loot is %s. (%s deposited to guild bank)'
    _G.YOU_LOOT_MONEY = 'You loot %s'
    _G.GOLD_AMOUNT, _G.SILVER_AMOUNT, _G.COPPER_AMOUNT = '%d Gold', '%d Silver', '%d Copper'
    local Daily = fresh()
    local cloth = '|cffffffff|Hitem:2589::::::::28:::::::|h[Linen Cloth]|h|r'
    Daily.LootMessage('You receive loot: ' .. cloth .. 'x3.')
    Daily.LootMessage('You receive loot: |cff1eff00|Hitem:10400::::::::28:::::::|h[Blackened Defias Leggings]|h|r.')
    Daily.LootMessage('You receive item: |cffffffff|Hitem:159::::::::28:::::::|h[Refreshing Spring Water]|h|r.')
    Daily.LootMessage('Someone receives loot: ' .. cloth .. '.')
    Daily.LootMessage('secret')
    local day = today()
    eq(day.items[2589], 3, 'stack'); eq(day.items[10400], 1, 'single item'); eq(day.items[159], nil, 'bought or rewarded')
    Daily.MoneyMessage('Your share of the loot is 1 Gold, 2 Silver, 5 Copper.')
    Daily.MoneyMessage('Your share of the loot is 46 Copper. (2 Copper deposited to guild bank)')
    Daily.MoneyMessage('You loot 30 Copper')
    Daily.MoneyMessage('secret')
    eq(today().income.loot, 10205 + 46, 'the group share only; a solo pickup is counted by LootIncome')
end

-- experience_bonus: the group and rested part of the kill experience, kept apart for the tooltip
do
    clock = NOON
    local Daily = fresh()
    Daily.ExperienceBonus('group', 13); Daily.ExperienceBonus('group', 10); Daily.ExperienceBonus('rested', 40)
    Daily.ExperienceBonus('unknown', 5); Daily.ExperienceBonus('group', -1)
    eq(today().xpBonus.group, 23, 'group'); eq(today().xpBonus.rested, 40, 'rested'); eq(today().xpBonus.unknown, nil)
end

print('daily: all checks passed')
