-- Unknown values read "n/a" on screen (0.6.145). The texts sit deep in tooltips and rows, so this checks the
-- sources: each old text is gone and its new form is there. Chat answers to a mistyped command keep "Unknown", and
-- the statistics export file keeps its machine values.
local function read(path)
    local file = assert(io.open(path, 'r'))
    local text = file:read('*a'); file:close()
    return text
end

local cases = {
    { 'TitanGatheredForever/VendorReady.lua', "'price unknown'", "'price n/a'" },
    { 'TitanGatheredForever/CraftingView.lua', "'Some counts are unknown: open your bags and the bank once.'",
        "'Some counts are n/a: open your bags and the bank once.'" },
    { 'TitanGatheredForever/CraftingView.lua', "'Count unknown'", "'Count n/a'" },
    { 'TitanGatheredForever/NpcSources.lua', "(row.skill or '?')", "(row.skill or 'n/a')" },
    { 'TitanGatheredForever/NpcSources.lua', "'Learned status unknown: open the profession window once ('",
        "'Learned status n/a: open the profession window once ('" },
    { 'TitanGatheredForever/Reports.lua', "(' ('..row.instanceType..')')",
        "(' ('..(row.instanceType=='unknown'and'n/a'or row.instanceType)..')')" },
    { 'TitanGatheredForever/TrainerBrowser.lua', "Style.Value(row.title or '?')", "Style.Value(row.title or 'n/a')" },
    { 'TitanGatheredForever/RankHint.lua', "Style.Value(first.title or '?')", "Style.Value(first.title or 'n/a')" },
    { 'TitanGatheredForever_AuctionItems/Sales.lua', "format('%Y-%m-%d', entry.soldAt) or '?'",
        "format('%Y-%m-%d', entry.soldAt) or 'n/a'" },
    { 'TitanGatheredForever_AuctionItems/Sales.lua', "(entry.itemName or '?')", "(entry.itemName or 'n/a')" },
    { 'TitanGatheredForever_Instances/InstancePins.lua', "(total.total or '?')", "(total.total or 'n/a')" },
    { 'TitanGatheredForever_Discovery/Core/View.lua', "tostring(pair[2] or '?')", "tostring(pair[2] or 'n/a')" },
    { 'TitanGatheredForever/EconomyView.lua', "Style.Label('Unavailable')", "Style.Label('n/a')" },
    { 'TitanGatheredForever_AuctionItems/AuctionUndercut.lua', "Style.Label('Unavailable')", "Style.Label('n/a')" },
    { 'TitanGatheredForever_AuctionItems/AuctionHistory.lua', "Style.Label('Unavailable')", "Style.Label('n/a')" },
    { 'TitanGatheredForever/ProfitBrowser.lua', "local unknown = Style.Text(Style.gray, '-')", "local unknown = Style.Text(Style.gray, 'n/a')" },
    { 'TitanGatheredForever/ProfitBrowser.lua', "if row.now == nil then return Style.Text(Style.gray, '-') end",
        "if row.now == nil then return Style.Text(Style.gray, 'n/a') end" },
    { 'TitanGatheredForever/CraftingView.lua', "if not price then return ns.Style.Text(ns.Style.gray, '-') end",
        "if not price then return ns.Style.Text(ns.Style.gray, 'n/a') end" },
    { 'TitanGatheredForever/CraftingView.lua', "row.bank:SetText(data.bank and tostring(data.bank) or '-')",
        "row.bank:SetText(data.bank and tostring(data.bank) or ns.Style.Text(ns.Style.gray, 'n/a'))" },
    { 'TitanGatheredForever/KillsView.lua', "Style.Label('not known, named by the experience message')",
        "Style.Label('n/a, named by the experience message')" },
    { 'TitanGatheredForever/Reports.lua', "row.unit and ns.Economy.Coin(row.unit)or'No price'",
        "row.unit and ns.Economy.Coin(row.unit)or'n/a'" },
    { 'TitanGatheredForever/ProfessionStats.lua', "or Style.Label('No price'))", "or Style.Label('n/a'))" },
}

local failed = 0
for _, case in ipairs(cases) do
    local text = read(case[1])
    if text:find(case[2], 1, true) then failed = failed + 1; print('FAIL ' .. case[1] .. ' still has ' .. case[2]) end
    if not text:find(case[3], 1, true) then failed = failed + 1; print('FAIL ' .. case[1] .. ' lacks ' .. case[3]) end
end
-- what stays: chat answers to a wrong input, and the export file
assert(read('TitanGatheredForever/Transport.lua'):find("'Unknown dock. Type /tgf dock for the list.'", 1, true))
assert(read('TitanGatheredForever_Discovery/Core/Commands.lua'):find("'Unknown command: '", 1, true))
assert(read('TitanGatheredForever/Export.lua'):find("'unknown'", 1, true))
if failed > 0 then os.exit(1) end
print('PASS n/a texts ' .. #cases .. ' checks')
