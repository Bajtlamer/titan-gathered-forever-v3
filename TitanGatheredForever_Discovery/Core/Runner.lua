local _, ns = ...
-- Runs one long operation at a time in small steps, so the game keeps drawing. An operation is a name and a list of
-- phases { label, total (number or function, read when the phase starts), step(index) }. Every Tick works for at most
-- BUDGET_MS milliseconds (at least one step), so a long operation costs a little lag per frame instead of a freeze.
-- Operations start from a /tgfd command or a button; a scan the module starts itself is marked quiet (no chat lines, no
-- progress window). Every run is measured for ns.Timings: wall time, the time really spent working, the number of
-- frames it was spread over, the longest frame and the frame rate.
local Runner = {}
ns.Runner = Runner

Runner.BUDGET_MS = 5

local active
local listeners = {}

local function say(message) if not (active and active.spec.quiet) then ns.Print(message) end end

local function seconds(ms) return string.format('%.1f', ms / 1000) end

function Runner.Listen(fn) listeners[#listeners + 1] = fn end
function Runner.Active() return active ~= nil end

function Runner.Progress()
    if not active then return nil end
    local done, total = active.index, active.total or 0
    local inPhase = total > 0 and done / total or 0
    return {
        name = active.spec.name, phaseIndex = active.phase, phaseCount = #active.spec.phases,
        phaseLabel = active.spec.phases[active.phase].label, done = done, total = total,
        elapsed = (ns.env.clock() - active.startedAt) / 1000,
        fraction = (active.phase - 1 + inPhase) / #active.spec.phases, quiet = active.spec.quiet == true,
    }
end

local function notify(event, state)
    for _, fn in ipairs(listeners) do pcall(fn, event, state) end
end

local function valid(spec)
    if type(spec) ~= 'table' or type(spec.name) ~= 'string' or spec.name == '' then return false end
    if type(spec.phases) ~= 'table' or #spec.phases == 0 then return false end
    for _, phase in ipairs(spec.phases) do
        if type(phase.label) ~= 'string' or type(phase.step) ~= 'function' then return false end
    end
    return true
end

local function framerate()
    local read = ns.env and ns.env.framerate
    local ok, value = pcall(read or function() return nil end)
    return ok and type(value) == 'number' and value or nil
end

-- The measured run of the operation that is ending, for ns.Timings. A frame still in progress counts as one more.
local function measure(op, result, reason)
    if not ns.Timings then return end
    local now = ns.env.clock()
    local work, ticks, maxTick = op.workMs, op.ticks, op.maxTickMs
    if op.tickBegan then
        local spent = now - op.tickBegan
        work, ticks, maxTick = work + spent, ticks + 1, math.max(maxTick, spent)
    end
    pcall(ns.Timings.Run, { name = op.spec.name, result = result, reason = reason, auto = op.spec.quiet == true,
        wallMs = now - op.startedAt, workMs = work, ticks = ticks, maxTickMs = maxTick, items = op.steps,
        fpsStart = op.fpsStart, fpsMin = op.fpsMin })
end

local function finish()
    local state, spec = Runner.Progress(), active.spec
    local elapsed = ns.env.clock() - active.startedAt
    measure(active, 'finish')
    local Text = ns.Text
    say(Text.Label('Finished: ') .. Text.Value(spec.name) .. Text.Label(' in ') .. Text.Value(seconds(elapsed) .. ' s') .. Text.Label('.'))
    active = nil
    if spec.onFinish then pcall(spec.onFinish) end
    notify('finish', state)
end

local function abort(reason)
    local state, spec = Runner.Progress(), active.spec
    measure(active, 'abort', reason)
    local Text = ns.Text
    say(Text.Label('Stopped: ') .. Text.Value(spec.name) .. Text.Label('. ') .. Text.Value(reason))
    active = nil
    if spec.onAbort then pcall(spec.onAbort, reason) end
    notify('abort', state)
end

-- Starts the next phase that has work. Finishes the operation when none is left. Returns false and the reason when
-- the total of a phase cannot be read.
local function beginPhase(index)
    local phases = active.spec.phases
    while index <= #phases do
        local phase = phases[index]
        local ok, total = pcall(function() if type(phase.total) == 'function' then return phase.total() end return phase.total end)
        if not ok or type(total) ~= 'number' or total < 0 then
            abort('error: ' .. tostring(ok and 'invalid total' or total))
            return false
        end
        if total > 0 then
            active.phase, active.index, active.total = index, 0, total
            local Text = ns.Text
            say(Text.Label('Phase ') .. Text.Value(index .. ' of ' .. #phases) .. Text.Label(': ') .. Text.Value(phase.label)
                .. Text.Label(' (') .. Text.Value(total) .. Text.Label(' items)'))
            notify('phase', Runner.Progress())
            return true
        end
        index = index + 1
    end
    finish()
    return true
end

-- true, or false with 'invalid', 'busy' or 'combat' (or 'error: ...' when the first phase cannot start).
function Runner.Start(spec)
    if not valid(spec) then return false, 'invalid' end
    if active then return false, 'busy' end
    if ns.env.inCombat() then return false, 'combat' end
    local startedAt = ns.env.clock()
    local fps = framerate()
    local op = { spec = spec, phase = 1, index = 0, total = 0, startedAt = startedAt, tickBegan = startedAt,
        workMs = 0, ticks = 0, maxTickMs = 0, steps = 0, fpsStart = fps, fpsMin = fps }
    active = op
    local Text = ns.Text
    say(Text.Label('Started: ') .. Text.Value(spec.name) .. Text.Label(' (') .. Text.Value(#spec.phases) .. Text.Label(' phases). Stop it with /tgfd cancel.'))
    notify('start', Runner.Progress())
    local ok, reason = beginPhase(1)
    -- reading the totals of the first phase is work of the first frame
    if active == op then
        local spent = ns.env.clock() - startedAt
        op.workMs, op.ticks, op.maxTickMs, op.tickBegan = spent, 1, spent, nil
    end
    if not ok then return false, 'error' end
    return true
end

local function work(began)
    while active do
        if active.index >= active.total then
            if not beginPhase(active.phase + 1) then return end
        else
            active.index = active.index + 1
            active.steps = active.steps + 1
            local ok, err = pcall(active.spec.phases[active.phase].step, active.index)
            if not ok then abort('error: ' .. tostring(err)); return end
            if active and active.index >= active.total then
                if not beginPhase(active.phase + 1) then return end
            end
        end
        if active and ns.env.clock() - began >= Runner.BUDGET_MS then return end
    end
end

function Runner.Tick()
    local op = active
    if not op then return end
    local began = ns.env.clock()
    op.tickBegan = began
    local fps = framerate()
    if fps and (not op.fpsMin or fps < op.fpsMin) then op.fpsMin = fps end
    work(began)
    if active == op then
        local spent = ns.env.clock() - began
        op.workMs, op.ticks, op.tickBegan = op.workMs + spent, op.ticks + 1, nil
        if spent > op.maxTickMs then op.maxTickMs = spent end
    end
end

function Runner.Cancel(reason)
    if not active then return false end
    abort(reason or 'cancelled')
    return true
end
