local _, ns = ...
-- How long every operation of the module takes, kept in the saved table (db.timings) so the owner can read where the
-- time goes before deciding when and how to collect and compare:
--   events      every game event the collectors handle, the login steps and the window: count, total, longest
--   operations  every long operation of the runner (comparison, scans, export): count, wall time, work time, items
--   runs        the last runs of those operations one by one: wall time (start to end), work time (the time the
--               module really worked), the number of frames it was spread over, the longest frame, the frame rate
--   slow        the last single events that took SLOW_MS or more, with the zone they happened in
--   logins      the last logins: preparing the saved table, the whole login step and the number of records
-- Times are milliseconds from the client's high-resolution clock. Nothing here changes what is collected, and a
-- failure here never stops a collector.
local Timings = {}
ns.Timings = Timings

Timings.VERSION = 1
Timings.MAX_RUNS, Timings.MAX_SLOW, Timings.MAX_LOGINS, Timings.SLOW_MS = 100, 100, 30, 2

local function now() return ns.env and ns.env.now and ns.env.now() or nil end
local function clock() return ns.env and ns.env.clock and ns.env.clock() or nil end
-- three decimals: a microsecond is the finest step worth keeping
local function round(ms) return math.floor(ms * 1000 + 0.5) / 1000 end

function Timings.Store()
    local db = ns.db
    if type(db) ~= 'table' then return nil end
    local t = db.timings
    if type(t) ~= 'table' or t.version ~= Timings.VERSION then
        t = { version = Timings.VERSION, since = now(), events = {}, operations = {}, runs = {}, slow = {}, logins = {} }
        db.timings = t
    end
    for _, key in ipairs({ 'events', 'operations', 'runs', 'slow', 'logins' }) do
        if type(t[key]) ~= 'table' then t[key] = {} end
    end
    return t
end

local function push(list, entry, limit)
    list[#list + 1] = entry
    while #list > limit do table.remove(list, 1) end
end

-- Where the player is: the area key of the Area collector (map ID, zone, subzone, instance).
local function zone() return ns.state and ns.state.areaKey or nil end
local function build() return ns.state and ns.state.build or nil end

-- One handled event (or a login step, or a window action) that took ms milliseconds.
function Timings.Event(name, ms)
    if type(name) ~= 'string' or type(ms) ~= 'number' or ms ~= ms or ms < 0 then return end
    local t = Timings.Store()
    if not t then return end
    local entry = t.events[name]
    if type(entry) ~= 'table' then entry = { count = 0, totalMs = 0, maxMs = 0 }; t.events[name] = entry end
    entry.count = entry.count + 1
    entry.totalMs = round(entry.totalMs + ms)
    entry.lastMs = round(ms)
    if ms > entry.maxMs then entry.maxMs, entry.maxAt, entry.maxZone = round(ms), now(), zone() end
    if ms >= Timings.SLOW_MS then
        push(t.slow, { event = name, ms = round(ms), at = now(), build = build(), zone = zone() }, Timings.MAX_SLOW)
    end
end

-- Runs fn(...) protected and records its time under name. Returns what pcall returns.
function Timings.Measure(name, fn, ...)
    local began = clock()
    local results = { pcall(fn, ...) }
    local ended = clock()
    if began and ended then pcall(Timings.Event, name, ended - began) end
    return unpack(results)
end

-- One finished or stopped operation of the runner. run: name, result ('finish' or 'abort'), reason, wallMs, workMs,
-- ticks, maxTickMs, items, auto (started by the module, not by the player), fpsStart, fpsMin.
function Timings.Run(run)
    if type(run) ~= 'table' or type(run.name) ~= 'string' then return end
    local t = Timings.Store()
    if not t then return end
    local entry = {
        name = run.name, result = run.result, reason = run.reason, auto = run.auto or nil, at = now(), build = build(),
        zone = zone(), items = run.items, ticks = run.ticks, wallMs = run.wallMs and round(run.wallMs),
        workMs = run.workMs and round(run.workMs), maxTickMs = run.maxTickMs and round(run.maxTickMs),
        fpsStart = run.fpsStart and round(run.fpsStart), fpsMin = run.fpsMin and round(run.fpsMin),
    }
    push(t.runs, entry, Timings.MAX_RUNS)
    local total = t.operations[run.name]
    if type(total) ~= 'table' then
        total = { count = 0, finished = 0, wallMs = 0, workMs = 0, items = 0, maxWallMs = 0, maxTickMs = 0 }
        t.operations[run.name] = total
    end
    total.count = total.count + 1
    if run.result == 'finish' then total.finished = total.finished + 1 end
    total.wallMs = round(total.wallMs + (run.wallMs or 0))
    total.workMs = round(total.workMs + (run.workMs or 0))
    total.items = total.items + (run.items or 0)
    if (run.wallMs or 0) > total.maxWallMs then total.maxWallMs = round(run.wallMs) end
    if (run.maxTickMs or 0) > total.maxTickMs then total.maxTickMs = round(run.maxTickMs) end
end

-- One login: loadMs to prepare the saved table (ADDON_LOADED), loginMs for the whole login step, records held.
function Timings.Login(loadMs, loginMs, records)
    local t = Timings.Store()
    if not t then return end
    push(t.logins, { at = now(), build = build(), loadMs = type(loadMs) == 'number' and round(loadMs) or nil,
        loginMs = type(loginMs) == 'number' and round(loginMs) or nil, records = records }, Timings.MAX_LOGINS)
end

function Timings.Reset()
    if type(ns.db) ~= 'table' then return end
    ns.db.timings = nil
    Timings.Store()
end

-- Chat lines for /tgfd timings: the operations, then the events with the most time in all.
function Timings.Lines(limit)
    local Text, t = ns.Text, Timings.Store()
    if not t then return {} end
    local lines = {}
    local names = {}
    for name in pairs(t.operations) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do
        local op = t.operations[name]
        local average = op.count > 0 and op.wallMs / op.count or 0
        lines[#lines + 1] = Text.Value(name) .. Text.Label(': ') .. Text.Value(op.count) .. Text.Label(' runs, average ')
            .. Text.Value(string.format('%.0f ms', average)) .. Text.Label(' (work ')
            .. Text.Value(string.format('%.0f ms', op.count > 0 and op.workMs / op.count or 0)) .. Text.Label('), longest ')
            .. Text.Value(string.format('%.0f ms', op.maxWallMs)) .. Text.Label(', longest frame ')
            .. Text.Value(string.format('%.1f ms', op.maxTickMs))
    end
    local events = {}
    for name, entry in pairs(t.events) do events[#events + 1] = { name = name, entry = entry } end
    table.sort(events, function(a, b)
        if a.entry.totalMs ~= b.entry.totalMs then return a.entry.totalMs > b.entry.totalMs end
        return a.name < b.name
    end)
    for index = 1, math.min(limit or 10, #events) do
        local e = events[index]
        lines[#lines + 1] = Text.Value(e.name) .. Text.Label(': ') .. Text.Value(e.entry.count) .. Text.Label(' times, ')
            .. Text.Value(string.format('%.1f ms', e.entry.totalMs)) .. Text.Label(' in all, longest ')
            .. Text.Value(string.format('%.2f ms', e.entry.maxMs))
    end
    if #lines == 0 then lines[1] = Text.Label('Nothing measured yet.') end
    return lines
end
