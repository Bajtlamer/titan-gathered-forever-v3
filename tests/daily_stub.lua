-- A stand-in for ns.Daily that remembers what it was told: spy.Sum('Income', 'loot') adds the amounts of those calls,
-- spy.Count('Income') counts the calls of one function.
return function()
    local spy, calls = {}, {}
    for _, name in ipairs({ 'Login', 'Money', 'Income', 'Spend', 'Experience', 'ExperienceBonus', 'Count', 'Level', 'Played', 'Items' }) do
        spy[name] = function(...) calls[#calls + 1] = { name, ... } end
    end
    function spy.Sum(name, kind)
        local total = 0
        for _, call in ipairs(calls) do if call[1] == name and call[2] == kind then total = total + call[3] end end
        return total
    end
    function spy.Calls(name)
        local found = {}
        for _, call in ipairs(calls) do if call[1] == name then found[#found + 1] = call end end
        return found
    end
    return spy
end
