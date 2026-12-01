local _, ns = ...
-- Where to learn the next rank of a profession. Once the skill reaches 90 % of the cap (68 of 75), the profession line
-- of the summary tooltip gets the next rank and the nearest place that teaches it, and the first time per
-- character, profession and rank a chat line and a short message on the screen say so. Display only: the option
-- rankHints hides both.
local Hint = {}
ns.RankHint = Hint

Hint.SHARE = 0.9
-- The books of the ranks that a vendor sells instead of a trainer teaching them (Classic secondary professions).
local BOOKS = { [16072] = 'Expert Cookbook', [16084] = 'Expert First Aid - Under Wraps',
    [16083] = 'Expert Fishing - The Bass and You' }

local function enabled() return not (ns.settings and ns.settings.rankHints == false) end

-- The next rank and its sources when the profession is due for it, else nil.
function Hint.Due(kind)
    local Npc = ns.NpcSources
    if not enabled() or not Npc or not Npc.NextRank or not Npc.NextRankSources then return nil end
    -- the cheap check first: the sources walk every known NPC, and the summary tooltip asks on every hover
    local nextRank = Npc.NextRank(kind)
    if not nextRank or type(nextRank.rank) ~= 'number' or type(nextRank.maxRank) ~= 'number' or nextRank.maxRank <= 0 then
        return nil
    end
    if nextRank.rank < Hint.SHARE * nextRank.maxRank then return nil end
    return Npc.NextRankSources(kind)
end

local function place(source)
    local Style = ns.Style
    local text = Style.Text(Style.green, source.name)
    if source.zone then
        text = text .. Style.Label(', ') .. Style.Value(source.zone .. (source.x and string.format(' %.1f, %.1f', source.x, source.y) or ''))
    end
    return text
end

-- One line: Next: Expert (225) at Name, Zone x, y (+2 more), or the book and its vendor, or what is missing.
function Hint.Text(where)
    local Style = ns.Style
    local head = Style.Label('Next: ') .. Style.Value(string.format('%s (%d)', where.tier, where.cap))
    local level = UnitLevel and UnitLevel('player')
    if type(where.level) == 'number' and type(level) == 'number' and level < where.level then
        return head .. Style.Label(' needs character level ') .. Style.Value(where.level)
    end
    local first = where.sources and where.sources[1]
    if not first then return head .. Style.Label(', no known trainer or book yet') end
    return head .. Hint.SourcePhrase(where.sources)
end

-- How a rank is learned from its first source: ' at Name, Zone x, y', ': the book B from ...' or ': the quest Q from
-- ...', with how many more sources there are.
function Hint.SourcePhrase(sources)
    local Style, first = ns.Style, sources[1]
    local more = #sources > 1 and Style.Label(' (+' .. (#sources - 1) .. ' more)') or ''
    if first.role == 'Vendor' then
        return Style.Label(': the book ') .. Style.Value(BOOKS[first.itemID] or ('Item ' .. tostring(first.itemID)))
            .. Style.Label(' from ') .. place(first) .. more
    end
    if first.role == 'Quest' then
        return Style.Label(': the quest ') .. Style.Value(first.title or '?') .. Style.Label(' from ') .. place(first) .. more
    end
    return Style.Label(' at ') .. place(first) .. more
end

function Hint.Line(kind)
    local where = Hint.Due(kind)
    return where and Hint.Text(where) or nil
end

-- A line under the profession in a tooltip, when it is due.
function Hint.AddTooltipLine(tooltip, kind)
    local line = Hint.Line(kind)
    if not line then return end
    tooltip:AddLine('   ' .. line)
    if ns.Style.Small then ns.Style.Small(tooltip) end
end

-- The alert, once per character, profession and rank cap (kept in ns.db.rankHints[character][kind]).
function Hint.Check()
    if not enabled() or not ns.Professions or not ns.Professions.Rows or type(ns.db) ~= 'table' then return end
    local ok, rows = pcall(ns.Professions.Rows)
    if not ok or type(rows) ~= 'table' then return end
    ns.db.rankHints = ns.db.rankHints or {}
    local character = tostring(ns.characterID)
    local done = ns.db.rankHints[character] or {}
    ns.db.rankHints[character] = done
    for _, row in ipairs(rows) do
        local where = row.kind and Hint.Due(row.kind)
        if where and done[row.kind] ~= where.cap then
            done[row.kind] = where.cap
            local Style = ns.Style
            local text = Style.Value(ns.NpcSources.Label(row.kind) .. ' ' .. where.rank .. '/' .. where.maxRank)
                .. Style.Label(': ') .. Hint.Text(where)
            ns.Print(text)
            if UIErrorsFrame and UIErrorsFrame.AddMessage then UIErrorsFrame:AddMessage(text, 1, 0.82, 0) end
        end
    end
end
