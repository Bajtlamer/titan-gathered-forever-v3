local _, ns = ...
-- The scans. They read what the game already lists (the recipes of the open profession window, the map IDs of the
-- client) as operations for the runner, so they run in small steps and can be cancelled. The map scan starts from the
-- Scan maps button of the window or /tgfd scan areas. The recipes are also read by themselves when the player opens a
-- profession window: once per profession and client build, quietly (no chat lines, no progress window). Nothing here
-- opens a window or sends a request to the server.
local Scans = {}
ns.Scans = Scans

Scans.DEFAULT_MAPS, Scans.MAX_MAPS = 4000, 20000

-- The recipe scan of the open profession window, or nil and 'nowindow' when the client lists no recipes. after(recorded)
-- runs when it finishes.
function Scans.RecipeSpec(ids, after)
    ids = ids or ns.api.RecipeIDs()
    if not ids then return nil, 'nowindow' end
    local recorded, skipped, professions = 0, 0, {}
    local spec
    spec = {
        name = 'Recipe scan',
        phases = { {
            label = 'Reading recipes',
            total = function() return #ids end,
            step = function(index)
                local id = ids[index]
                local info = ns.api.Recipe(id)
                if not info then skipped = skipped + 1; return end
                local record = ns.Records.Touch(ns.db.data.recipes, id, ns.Records.Context())
                record.name, record.profession = info.name, info.profession
                record.professionID, record.parentProfessionID = info.professionID, info.parentProfessionID
                record.outputItemID, record.quantityMin, record.quantityMax = info.outputItemID, info.quantityMin, info.quantityMax
                record.reagents = info.reagents
                recorded = recorded + 1
                professions[info.profession or 'unknown'] = true
            end,
        } },
        onFinish = function()
            if after then pcall(after, recorded) end
            if ns.Stats then ns.Stats.Dirty() end
            if spec.quiet then return end
            local names = {}
            for name in pairs(professions) do names[#names + 1] = name end
            table.sort(names)
            local Text = ns.Text
            ns.Print(Text.Label('Recorded ') .. Text.Value(recorded) .. Text.Label(' recipes (') .. Text.Value(skipped)
                .. Text.Label(' skipped) from: ') .. Text.Value(#names > 0 and table.concat(names, ', ') or 'nothing') .. Text.Label('.'))
        end,
    }
    return spec
end

-- The recipes of a profession window the player opened. The list may fill a moment after the window opens, so it is
-- read a second later. Recorded once per profession and client build; combat, another running operation or an empty
-- list leave it for the next opening.
Scans.AUTO_DELAY = 1
function Scans.ProfessionOpened()
    if Scans.pending then return end
    Scans.pending = true
    local function run() Scans.pending = false; pcall(Scans.AutoRecipes) end
    if C_Timer and C_Timer.After then C_Timer.After(Scans.AUTO_DELAY, run) else run() end
end

function Scans.AutoRecipes()
    if not ns.Consent.Collecting(ns.db, ns.runtime) or ns.Runner.Active() or ns.env.inCombat() then return false end
    local ids = ns.api.RecipeIDs()
    if not ids then return false end
    local first = ns.api.Recipe(ids[1])
    local profession = first and first.profession or 'unknown'
    if type(ns.db.scanned) ~= 'table' then ns.db.scanned = {} end
    if type(ns.db.scanned.recipes) ~= 'table' then ns.db.scanned.recipes = {} end
    local done = ns.db.scanned.recipes
    local build = ns.state.build or 'unknown'
    if done[profession] == build then return false end
    local spec = Scans.RecipeSpec(ids, function(recorded) if recorded > 0 then done[profession] = build end end)
    spec.quiet = true
    return ns.Runner.Start(spec) == true
end

-- The map scan: every map ID from 1 to the limit that the client knows, with name, type and parent.
function Scans.AreaSpec(limit)
    local count = tonumber(limit) or Scans.DEFAULT_MAPS
    count = math.max(1, math.min(math.floor(count), Scans.MAX_MAPS))
    local recorded, new = 0, 0
    return {
        name = 'Map scan',
        phases = { {
            label = 'Reading map IDs',
            total = function() return count end,
            step = function(id)
                local info = ns.api.Map(id)
                if not info then return end
                local record, isNew = ns.Records.Touch(ns.db.data.maps, id, ns.Records.Context())
                record.name, record.mapType, record.parentMapID = info.name, info.mapType, info.parentMapID
                recorded = recorded + 1
                if isNew then new = new + 1 end
            end,
        } },
        onFinish = function()
            local Text = ns.Text
            ns.Print(Text.Label('Recorded ') .. Text.Value(recorded) .. Text.Label(' maps (') .. Text.Value(new) .. Text.Label(' new).'))
            if ns.Stats then ns.Stats.Dirty() end
        end,
    }
end
