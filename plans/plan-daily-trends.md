# Daily recorder and Trends window

Status: design approved by the owner on 2026-12-12 (step 1, the recorder, first; step 2, the window, later with its own design pass). Step 1 implemented in 0.6.120, step 2 (the Trends window) in 0.6.121 (branch feature/daily-recorder); live checks pending.

## Intent

The owner wants to see how a character progresses day by day: gold, experience and gathered materials, per character and for all characters together. Today almost everything is saved as running totals (loot money, quest income, vendor sales, gathered items) without dates, and the gold balance is not saved at all, so there is nothing to draw a trend from. The recorder starts collecting one record per character per day now, so that the Trends window has data when it is built.

## Goals

- One record per character per calendar day (the computer's local date), kept for about a year.
- Gold: the first and last balance of the day, the total gained and spent, the known sources of income (loot, quests, vendor sales, auction sales) and of spending (repairs), and the money that changed while the character was logged out, kept apart.
- Experience by source (kill, quest, other) with the same attribution as the levels journal, the level at the start and end of the day.
- Time played, kills, quests turned in and deaths that day.
- Gathered materials: the quantity of each item from herbs, ore, skinning, fishing and the other gathering kinds (not corpse loot).

## Non-goals

- No window, chart or command in step 1. The data is checked by reading SavedVariables.
- No backfill: the old totals have no dates, and inventing a split would break "unknown stays unknown".
- No hourly buckets. "This session" will be shown as numbers in step 2, not as a chart.
- Instance statistics are a separate feature; the probe findings are in ref-wow-forever-progress.md. They may later add a field to the same daily record.

## Anti-goals

- A day that shows money or experience the character did not get (double counting, offline changes counted as income).
- Any noticeable cost on PLAYER_MONEY, PLAYER_XP_UPDATE or looting.
- Losing or rewriting existing journal, income or history data.

## Approaches

1. A separate Daily module in the core, fed by the places that already record each fact (chosen). The Journal already attributes experience, counts kills, quests and deaths and measures time played; LootIncome, QuestIncome, VendorSales and Sales already know their money; Sources.Record already sees gathered items. Each calls one Daily function. Nothing is measured twice and the attribution rules stay in one place.
2. Daily snapshots of the existing totals (store the totals once a day and subtract). Simple, but the balance and every source would be wrong for any day the character was not logged in at midnight, and a day with two sessions mixes up. Rejected.
3. Reading raw events again in a new module. Duplicates the attribution logic of Kills and Journal and the money matching of LootIncome. Rejected.

Window placement (step 2): a separate Trends window, chosen by the owner, because the main window tab strip has no room and charts need more space than a list tab.

## Design (step 1)

Store, in the core SavedVariables:

```
daily[realm][character] = {
  lastMoney, lastAt, lastLevel,       -- the last balance and level read: the offline difference at login, the level a new day starts with
  days = { ['2026-12-12'] = {
    moneyFirst, moneyLast,            -- first and last balance read that day
    gained, spent,                    -- sums of the positive and negative balance changes while logged in
    offline,                          -- signed: balance at login minus lastMoney (mail, other clients), not in gained or spent
    income = { loot, quest, vendor, auction },  -- known sources; other = gained - their sum, computed when read
    spend = { repair },
    xp = { kill, quest, other },
    levelFirst, levelLast,
    played, kills, quests, deaths,
    items = { [itemID] = quantity },  -- gathered, not corpse loot
  } },
}
```

- The day key is `date('%Y-%m-%d')` when the fact is recorded. Time played is split at midnight by wall clock.
- Only fields that were recorded are present. A missing field means unknown or zero events, never invented.
- Secret or unreadable values are skipped, as everywhere else.
- Days older than 400 days are removed at login. (Superseded by step 2: every day is kept for the lifetime trends.)
- Hooks: Journal.Experience, Journal.Count, Journal.Flush and Journal.LevelUp; the PLAYER_MONEY branch in Core; LootIncome (a matched corpse coin pickup); QuestIncome (turn-in money); VendorSales (sale and repair); Sales (a new auction sale in the ledger, guarded because the Auction house module is optional); Sources.Record for kinds other than Loot.
- Version: patch bump.

## Left to the builder

- Function names inside Daily.lua and the exact place in the core .toc (before Journal.lua).
- Whether auction income counts on the day the sale mail is read (the ledger time) or when the money is taken; the ledger time is fine for step 1.

---

# Daily Recorder Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Record one record per character per day (gold, experience, time played, counts, gathered items) in the core SavedVariables.

**Architecture:** A new core module `TitanGatheredForever/Daily.lua` (`ns.Daily`) owns the store and all day arithmetic. The places that already know each fact call it with one guarded line (`if ns.Daily then ... end`). No UI.

**Tech Stack:** Lua 5.1 (WoW Forever 1.60.1, interface 16001), LuaJIT tests run by `python3 tools/check.py`.

**Spec:** the design above in this file (`plans/plan-daily-trends.md`).

## Global Constraints

- Store: `ns.db.daily[realm][character]`, `realm` from `GetRealmName()`, `character` = `ns.characterID`; both must be public strings, else record nothing.
- Day key: `date('%Y-%m-%d', at)` with `at = time()`.
- Keep 400 days; older keys are removed by `Daily.Prune`.
- Only integers >= 0 from public values are recorded (`ns.IsPublic`); anything else is skipped. Missing field = unknown.
- Core must run without the Auction house module: the Sales hook lives in that module and checks `ns.Daily`.
- No AI attribution in commits or PR. No em dashes, no emoji. Patch version bump at the end (0.6.120), synchronized by `tools/generate_catalog.py`.

## Review Focus

1. A session across midnight: time played is split between both days, and the new day's `moneyFirst` is the balance carried over, not the balance after its first change.
2. Loading screens fire PLAYER_ENTERING_WORLD repeatedly: the offline difference is taken only once per login, and played time is not counted twice.
3. The first login after install has no `lastMoney`: no `offline` field is written.
4. Secret or fractional values (money, experience, item quantities) are ignored without an error.
5. A PLAYER_MONEY with no change of balance writes neither `gained` nor `spent`.

---

### Task 1: The Daily module

**Files:**
- Create: `TitanGatheredForever/Daily.lua`
- Modify: `TitanGatheredForever/TitanGatheredForever.toc` (add `Daily.lua` before `LootIncome.lua`), `tools/check.py` (add `[runtime, 'tests/daily.lua']`)
- Test: `tests/daily.lua`

**Interfaces:**
- Produces (all take an optional `at`, default `time()`; all return nothing):
  - `Daily.Login(balance)`: once per login. Writes `offline = balance - lastMoney` to the day when `lastMoney` is known and differs; then behaves like `Daily.Money`. Calls `Daily.Prune(at)`.
  - `Daily.Money(balance)`: first reading of a day sets `moneyFirst` to the carried `lastMoney` (or `balance` when none); a positive change adds to `gained`, a negative one to `spent` (as a positive number); sets `moneyLast`, `lastMoney`, `lastAt`. The first call of a session without `Login` acts as `Login`.
  - `Daily.Income(source, copper)`: `income[source] += copper`; sources `'loot'`, `'quest'`, `'vendor'`, `'auction'`.
  - `Daily.Spend(source, copper)`: `spend[source] += copper`; source `'repair'`.
  - `Daily.Experience(source, amount)`: `xp[source] += amount`; sources `'kill'`, `'quest'`, `'other'`.
  - `Daily.Count(key)`: `key` in `'kills'`, `'quests'`, `'deaths'`, adds 1.
  - `Daily.Level(level)`: sets `levelFirst` if missing, always `levelLast`.
  - `Daily.Played(seconds, endAt)`: splits the interval `[endAt - seconds, endAt]` at local midnights (use `date('*t', t)` to find the start of each day) and adds each part to its day.
  - `Daily.Items(items)`: `items` is `{ [itemID] = quantity }`; adds each to `day.items`.
  - `Daily.Prune(at)`: removes day keys older than 400 days before `at`.
  - `Daily.Days(realm, character)`: returns the `days` table or nil (for tests and step 2).

- [ ] **Step 1: Write the failing test `tests/daily.lua`**

Stub `ns = { db = {}, characterID = 'Player-A', IsPublic = function(v) return v ~= 'secret' end }`, `GetRealmName`, and a controllable `time`. Use the real `os.date` as `date` with `TZ` independent fixtures: build times with `os.time{year=2026,month=12,day=12,hour=23,min=50}`. Cases, each with its assertions:
  - `money_changes`: `Login(1000)`, `Money(1500)`, `Money(1200)`, `Money(1200)` → `moneyFirst 1000, moneyLast 1200, gained 500, spent 300`, no `offline`.
  - `offline_once`: saved `lastMoney 1000`; `Login(1600)` → `offline 600`; a second `Money(1600)` (loading screen) leaves `offline 600`, no `gained`.
  - `midnight_money`: `Money(1000)` at 23:50, `Money(1100)` at 00:10 next day → new day `moneyFirst 1000, gained 100`.
  - `played_split`: `Played(1200, <00:10 next day>)` → day 1 `played 600`, day 2 `played 600`.
  - `sources`: `Income('loot', 25)`, `Income('loot', 5)`, `Spend('repair', 40)`, `Experience('kill', 120)`, `Count('kills')` twice, `Level(27)`, `Level(28)`, `Items({[2447]=3})`, `Items({[2447]=2})` → `income.loot 30, spend.repair 40, xp.kill 120, kills 2, levelFirst 27, levelLast 28, items[2447] 5`.
  - `ignored`: `Money('secret')`, `Income('loot', 2.5)`, `Experience('kill', -1)`, `Items({[2447]='secret'})` → no error, no field written.
  - `no_identity`: `ns.characterID = nil` → `Income('loot', 5)` writes nothing.
  - `prune`: a day 401 days old and one 399 days old; `Login` → only the 399-day key stays.

- [ ] **Step 2: Run it and see it fail**

Run: `luajit tests/daily.lua`
Expected: FAIL, cannot open `TitanGatheredForever/Daily.lua`.

- [ ] **Step 3: Implement `TitanGatheredForever/Daily.lua`**

Header comment with the store shape from the design. Local helpers `integer`, `public` as in `Journal.lua`. One local `day(at)` creates realm, character and day tables on demand. `Daily.started` marks that `Login` ran this session.

- [ ] **Step 4: Run the test and the whole suite**

Run: `luajit tests/daily.lua && python3 tools/check.py`
Expected: PASS (the addon loading test reads the .toc, so `Daily.lua` must exist and compile).

- [ ] **Step 5: Commit**

```bash
git add TitanGatheredForever/Daily.lua TitanGatheredForever/TitanGatheredForever.toc tests/daily.lua tools/check.py
git commit -m "Add the daily recorder store"
```

### Task 2: Feed the recorder

**Files:**
- Modify: `TitanGatheredForever/Journal.lua` (`Journal.Experience`, `Journal.Count`, `Journal.Flush`, `Journal.LevelUp`, `Journal.Start`)
- Modify: `TitanGatheredForever/Core.lua` (PLAYER_MONEY branch near line 510; PLAYER_ENTERING_WORLD near line 600)
- Modify: `TitanGatheredForever/LootIncome.lua` (`complete`, after the entry is updated)
- Modify: `TitanGatheredForever/QuestIncome.lua` (turn-in, after `entry.copper` is updated, only when `copper > 0`)
- Modify: `TitanGatheredForever/VendorSales.lua` (`record`: kind `'repair'` → `Spend('repair', copper)`; sales → `Income('vendor', sum of item.copper)`)
- Modify: `TitanGatheredForever_AuctionItems/Sales.lua` (after `entries[#entries + 1] = entry`, `Income('auction', received)` when it is an integer)
- Modify: `TitanGatheredForever/Sources.lua` (`Sources.Record`, inside `Sources.Track(e.kind)`, when `e.kind ~= 'Loot'`: `Items(items)`)
- Test: `tests/daily.lua` (journal cases), `tests/loot_income.lua`, `tests/vendor_sales.lua`, `tests/sales.lua`, `tests/kills_quests.lua`

**Interfaces:**
- Consumes: every function of Task 1.
- Journal hooks: `Experience` → `Daily.Experience(source, amount)`; `Count` → `Daily.Count(key)`; `Flush` → `Daily.Played(seconds, time())` with the same rounded seconds it adds to the level; `LevelUp` and `Start` → `Daily.Level(level)`.
- Core: the first PLAYER_ENTERING_WORLD of a session calls `Daily.Login(GetMoney())`; PLAYER_MONEY calls `Daily.Money(GetMoney())` before the VendorSales branch returns. Both in `pcall`, like `ScanFactions`.

- [ ] **Step 1: Write the failing tests**
  - `tests/daily.lua`, case `journal_feeds_daily`: load `Daily.lua` and `Journal.lua` into one `ns`; `Journal.Start()` at level 27, `Journal.Experience(100, 'quest', 27)`, `Journal.Count('deaths')`, advance `GetTime` by 60 and `Journal.Flush()` → day `xp.quest 100, deaths 1, played 60, levelFirst 27`.
  - In `tests/loot_income.lua`, `tests/vendor_sales.lua`, `tests/sales.lua` and `tests/kills_quests.lua`: install a stub `ns.Daily` that records calls, and assert one call each: `Income('loot', <picked amount>)`, `Spend('repair', <repair cost>)` and `Income('vendor', <sale total>)`, `Income('auction', <received>)`, `Income('quest', <copper>)`. Also assert no call for an ambiguous loot session.

- [ ] **Step 2: Run them and see them fail**

Run: `python3 tools/check.py`
Expected: FAIL in the new assertions (no Daily calls yet).

- [ ] **Step 3: Add the guarded calls listed above**

One line each, `if ns.Daily then ns.Daily.X(...) end`. No other change to these modules.

- [ ] **Step 4: Run the whole suite**

Run: `python3 tools/check.py`
Expected: all suites pass.

- [ ] **Step 5: Commit**

```bash
git add TitanGatheredForever TitanGatheredForever_AuctionItems tests
git commit -m "Feed the daily recorder from the journal, income and gathering"
```

### Task 3: Version, docs, install

**Files:**
- Modify: `TitanGatheredForever/TitanGatheredForever.toc` and `tools/generate_catalog.py` VERSION (0.6.120), then run `python3 tools/generate_catalog.py`
- Modify: `release-notes/ref-unreleased.md` (Added: the daily recorder, no window yet), `ref-wow-forever-progress.md` (0.6.120 line), `README.md` (Reading the numbers: what the daily records hold, briefly), this plan's Status line

- [ ] **Step 1: Bump and regenerate**

Run: `python3 tools/generate_catalog.py && python3 tools/check.py`
Expected: all suites pass; every manifest reads 0.6.120.

- [ ] **Step 2: Install locally**

Run: `python3 tools/install.py --addons-dir '/Applications/World of Warcraft/_forever_/Interface/AddOns'` then the same with `--apply`
Expected: preview lists the changed files; apply backs up and installs; installed files match the source. A new file means a full game restart.

- [ ] **Step 3: Commit, push, PR**

```bash
git add -A && git commit -m "Version 0.6.120: daily recorder"
git push -u origin feature/daily-recorder && gh pr create
```

- [ ] **Step 4: Live check**

After the owner plays a session: read `TitanGatheredForeverV3DB.daily` from SavedVariables and compare `moneyLast` with the character's gold, `xp` with the levels journal of the same day, and `played` with the session length.

---

# Design (step 2): the Trends window

Status: approved by the owner on 2026-12-12 (the layout sketch: character, metric and period choices, a chart, a table of days). The owner wants the recorder, the Trends window and the instance statistics in one release of their own, each with a finished and tested window. The owner asked for lifetime trends.

## Goals

- A separate window (not a tab of the main window) opened from the History and sources menu (Trends), the Options panel buttons and `/tgf trends`.
- Choices: character (all characters together, this character, each other character of the realm), metric (Gold, Experience, Time played, Gathered), period (7, 30, 90, 365 days, All).
- A chart: one bar per day; for long periods one bar per week (more than 120 days) or per month (more than 730 days). Hovering a bar shows that day, week or month in detail.
  - Gold: money gained while playing above the zero line, money spent below it, and the balance as a gold line with its own scale (labels on the right).
  - Experience: stacked bars of kill, quest and other experience. The tooltip names level-ups.
  - Time played: bars.
  - Gathered: bars of the total quantity gathered; the tooltip lists the items.
- A table under the chart, one row per bar, newest first: date, gained, spent, balance, experience, level, played, kills, quests, deaths, gathered.
- A footer with the totals of the period: gained, spent, experience, levels and time played.

## Decisions

- Lifetime: the 400-day limit of step 1 is removed. A day record is a few hundred bytes, so a year of play of one character is well under a megabyte. Prune now drops only malformed keys.
- Days without a record are gaps (no bar), never zeros drawn as a real day, and never filled in.
- All characters: income, experience, time and counts are summed. The balance is the sum of each character's last known balance up to that day (a character not played that day keeps its balance); before any character has a known balance the balance is unknown.
- Other income = gained minus the named sources, never below 0 (auction income is dated by the mail read).
- The period ends today. "All" starts at the first recorded day of the chosen characters.
- Only the current realm, like the other character choices.
- The "this session" numbers of the step-1 design are dropped: today's row is the same information.

## Approaches

1. A data module `Trends.lua` (pure functions: days to buckets, all-character sums) and a view `TrendsView.lua` that draws textures (chosen). The data part is fully testable without frames; the view reuses Nav.Frame, Nav.Dropdown, Nav.Scrollbar and the column style of the list windows.
2. A ListWindow view with a chart above it. ListWindow places its rows at fixed heights for 16 rows and has no room for a chart; changing it touches every list tab. Rejected.
3. A chart inside the Economy tab. The tab strip is full and the owner chose a separate window. Rejected.

---

# Trends Window Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Show the daily records as a chart and a table in a separate Trends window.

**Architecture:** `TitanGatheredForever/Trends.lua` (`ns.Trends`) turns `ns.db.daily` into buckets. `TitanGatheredForever/TrendsView.lua` (`ns.TrendsView`) draws them. Both load after Daily.lua in the core .toc.

**Spec:** the step-2 design above.

## Global Constraints

- Lua 5.1, interface 16001; tests run under LuaJIT through `python3 tools/check.py`.
- Text style: labels gold (Style.Label), data white (Style.Value), dates green (Style.Date), money through ns.Economy.Coin.
- Unknown stays unknown: a missing value shows as n/a or a gap, never as 0 drawn as a real measurement.
- No AI attribution in commits or PRs; no em dashes, no emoji. Patch version bump at the end.

## Review Focus

1. Daylight saving days: stepping by 86400 seconds from local noon must not skip or repeat a day key.
2. All characters with one character never played in the period: its balance still counts from its last known day before the period.
3. A period with no record at all: the chart says so, the table is empty, nothing errors.
4. A character choice that no longer exists after a realm change: falls back to this character.
5. Bars wider than the chart or less than 1 px wide with 120 buckets.

### Task 1: Trends data

**Files:** Create `TitanGatheredForever/Trends.lua`, `tests/trends.lua`; modify `TitanGatheredForever/Daily.lua` (Prune keeps every well-formed day), `tests/daily.lua` (prune test), `.toc`, `tools/check.py`.

**Interfaces (produces):**
- `Trends.Buckets(store, realm, character, period, now)` -> `{ unit = 'day'|'week'|'month', list = { bucket, ... } }`, oldest first. `character` false = all; `period` 7, 30, 90, 365 or 'all'.
- bucket: `{ from, to (day keys), at (noon of the first day), recorded (bool), gained, spent, offline, balance, income = { loot, quest, vendor, auction, other }, repair, xp = { kill, quest, other }, experience, levelFirst, levelLast, played, kills, quests, deaths, items = { [itemID] = n }, gathered }`. Absent fields are nil.
- `Trends.Totals(list)` -> `{ gained, spent, experience, levels, played }`.

Tests (tests/trends.lua): day buckets with gaps; week buckets above 120 days; month above 730; all-character sums; carried balance of a character not played in the period; other income clamped at 0; 'all' starts at the first record; daylight saving crossing keeps 7 distinct keys; empty store gives recorded = false everywhere.

### Task 2: Trends window

**Files:** Create `TitanGatheredForever/TrendsView.lua`, `tests/trends_view.lua`; modify `.toc`, `Titan.lua` (History and sources > Trends), `OptionsPanel.lua` (Trends button), `Core.lua` (`/tgf trends`, help text), `tools/check.py`.

**Interfaces (produces):** `TrendsView.Show()`, `TrendsView.Toggle()`, `TrendsView.Refresh()`; settings `trends = { character, metric, period }` in ns.settings.

Tests (tests/trends_view.lua, frame stub as in tests/auction_history.lua): the window opens with three combo boxes; Gold draws one bar per recorded day and a balance line; gaps draw no bar; switching metric to Experience draws stacked segments; the table shows newest first with coin text; the tooltip of a bar names the date and the sources; empty data shows the empty message.

### Task 3: Version, docs, install

Version 0.6.121 through tools/generate_catalog.py (and the Discovery manifest), release notes, README, progress file; install locally and compare.
