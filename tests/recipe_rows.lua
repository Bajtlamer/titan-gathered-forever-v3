-- The vendor-ready numbers on the rows of the game's profession window and the Vendor-ready header button.
local tests = {}
local function test(name, fn) tests[#tests + 1] = { name, fn } end
local function eq(actual, expected) assert(actual == expected, 'expected ' .. tostring(expected) .. ', got ' .. tostring(actual)) end

local function fontString()
    local f = { shown = false }
    function f:SetPoint(...) self.point = { ... } end
    function f:ClearAllPoints() end
    function f:SetText(v) self.text = v end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:SetShown(v) self.shown = v and true or false end
    function f:IsShown() return self.shown end
    function f:GetStringWidth() return 100 end
    return f
end

local function row(recipeID)
    local f = { hooked = {} }
    f.Label, f.Count = fontString(), fontString()
    function f:CreateFontString() local s = fontString(); self.created = (self.created or 0) + 1; return s end
    function f:CreateTexture() local t = fontString(); self.textures = (self.textures or 0) + 1
        function t:SetAllPoints() end
        function t:SetDrawLayer() end
        return t end
    function f:HookScript(name, fn) self.hooked[name] = fn end
    if recipeID then
        function f:GetElementData() return { GetData = function() return { recipeInfo = { recipeID = recipeID } } end } end
    end
    return f
end

local function fresh(index)
    local ns = { IsPublic = function() return true end, settings = {}, characterID = 'C1', db = { professionLog = {} } }
    ns.Style = { gold = 'gold', Text = function(color, text) return '<' .. color .. '>' .. text .. '</>' end }
    ns.Crafting = { Resolve = function(info) return info.recipeID end, selectedID = 11 }
    ns.Catalog = { Book = function() return { [11] = { 100, 'Tailoring' }, [12] = { 101, 'Tailoring' } } end,
        ExtraRecipes = function() return {} end }
    ns.VendorReady = { Index = function() return index end,
        Count = function(_, kind) local n = 0 for _, r in pairs(index) do if r.after then n = n + 1 end end return n end,
        TooltipSection = function(tip, result) tip.section = result.after end }
    ns.ProfitBrowser = { ShowVendorReady = function(kind) ns.opened = kind end,
        Band = function(r) return r and (r.now or 0) > 0 and 'craftable' or (r and r.after and 'vendor') or nil end,
        PaintBand = function(holder, kind) holder.bandKind = kind; if holder.band then holder.band.shown = kind ~= nil end end }
    assert(loadfile('TitanGatheredForever/ProfessionButton.lua'))('TitanGatheredForever', ns)
    assert(loadfile('TitanGatheredForever/RecipeRows.lua'))('TitanGatheredForever', ns)
    return ns, ns.RecipeRows
end

test('a vendor-ready recipe row gets a gold number of crafts after the vendor trip, others none', function()
    local index = { [11] = { now = 0, after = 14 }, [12] = { now = 2 } }
    local ns, R = fresh(index)
    local a, b = row(11), row(12)
    R.Decorate(a); R.Decorate(b)
    eq(a.tgfVendor.shown, true); eq(a.tgfVendor.text, '<gold>+14</>'); eq(b.tgfVendor, nil)   -- made only when needed
    R.Decorate(a); eq(a.created, 1)                                   -- the label is made once per row frame
    index[11] = { now = 1, after = 5 }; R.Decorate(a); eq(a.tgfVendor.text, '<gold>+4</>')   -- the crafts the vendor trip adds
    ns.settings.vendorReadyRows = false; R.Decorate(a); eq(a.tgfVendor.shown, false)
end)

test('a craftable row gets a green band, a vendor-ready row a gold one, others and header rows none', function()
    local index = { [11] = { now = 0, after = 14 }, [12] = { now = 2 }, [13] = { now = 0 } }
    local ns, R = fresh(index)
    local a, b, c, header = row(11), row(12), row(13), row(nil)
    function header:GetElementData() return { GetData = function() return { categoryInfo = {} } end } end
    R.Decorate(a); R.Decorate(b); R.Decorate(c); R.Decorate(header)
    eq(a.bandKind, 'vendor'); eq(a.band.shown, true); eq(b.bandKind, 'craftable'); eq(b.band.shown, true)
    eq(c.band, nil); eq(header.band, nil)                             -- the texture is made only when needed
    R.Decorate(b); eq(b.textures, 1)                                  -- once per row frame
    index[12] = { now = 0 }; R.Decorate(b); eq(b.bandKind, nil); eq(b.band.shown, false)   -- a reused frame is cleared
    ns.settings.vendorReadyRows = false; R.Decorate(a); eq(a.band.shown, false)
end)

test('a row without element data is skipped without error and logged once', function()
    local ns, R = fresh({})
    local odd = row(nil)
    R.Decorate(odd); R.Decorate(odd)
    eq(odd.tgfVendor, nil)
    local count = 0
    for _, entry in ipairs(ns.db.professionLog) do if entry.stage == 'rows-no-data' then count = count + 1 end end
    eq(count, 1)
end)

test('hovering a vendor-ready row adds the vendor section to the tooltip', function()
    local index = { [11] = { now = 0, after = 14 }, [12] = { now = 2 } }
    local _, R = fresh(index)
    GameTooltip = { Show = function(self) self.shownCount = (self.shownCount or 0) + 1 end, IsOwned = function() return true end }
    local a, b = row(11), row(12)
    R.Decorate(a); R.Decorate(b)
    a.hooked.OnEnter(a); eq(GameTooltip.section, 14)
    eq(b.hooked.OnEnter, nil)                                         -- a row never vendor-ready is not hooked
    index[11] = { now = 3 }; GameTooltip.section = nil; a.hooked.OnEnter(a); eq(GameTooltip.section, nil)
end)

test('every visible row is refreshed through the scroll box', function()
    local index = { [11] = { now = 0, after = 5 } }
    local _, R = fresh(index)
    local a = row(11)
    ProfessionsFrame = { CraftingPage = { RecipeList = { ScrollBox = { ForEachFrame = function(_, fn) fn(a) end } } } }
    R.Refresh()
    eq(a.tgfVendor.text, '<gold>+5</>')
    ProfessionsFrame = nil
    R.Refresh()                                                       -- the window is not loaded: nothing happens
end)

test('the header button counts the vendor-ready recipes of the open profession and opens the list', function()
    local index = { [11] = { now = 0, after = 5 }, [12] = { now = 0, after = 2 } }
    local ns, R = fresh(index)
    eq(R.ButtonText(7), 'Vendor-ready: 7')
    eq(R.KindOfOpen(), 'Tailoring')                                   -- the kind of the selected recipe
    local button = { SetText = function(self, v) self.text = v end, SetShown = function(self, v) self.shown = v end }
    R.button = button
    R.SyncButton(true)
    eq(button.shown, true); eq(button.text, 'Vendor-ready: 2')
    R.OpenList(); eq(ns.opened, 'Tailoring')
    index[11], index[12] = { now = 1 }, { now = 0 }
    R.SyncButton(true); eq(button.shown, false)                       -- none: hidden
    index[11] = { now = 0, after = 3 }
    ns.settings.vendorReadyButton = false; R.SyncButton(true); eq(button.shown, false)
    ns.settings.vendorReadyButton = nil; R.SyncButton(false); eq(button.shown, false)  -- the window is closed
end)

test('a hidden profession window is not walked', function()
    local _, R = fresh({ [11] = { now = 0, after = 5 } })
    local a = row(11)
    ProfessionsFrame = { IsShown = function() return false end,
        CraftingPage = { RecipeList = { ScrollBox = { ForEachFrame = function(_, fn) fn(a) end } } } }
    R.Refresh(); eq(a.tgfVendor, nil)
    ProfessionsFrame = nil
end)

test('the vendor section gets a tooltip of its own when the game shows none for the row, and hides it on leave', function()
    local index = { [11] = { now = 0, after = 14 } }
    local _, R = fresh(index)
    local tip = { lines = {} }
    function tip:IsOwned(frame) return self.owner == frame end
    function tip:GetOwner() return self.owner end
    function tip:IsShown() return self.shown == true end
    function tip:SetOwner(owner) self.owner = owner end
    function tip:AddLine(t) self.lines[#self.lines + 1] = t end
    function tip:Show() self.shown = true end
    function tip:Hide() self.shown = false; self.owner = nil end
    GameTooltip = tip
    local a = row(11)
    a.Label.GetText = function() return 'Linen Bag' end
    R.Decorate(a)
    a.hooked.OnEnter(a)
    eq(tip.owner, a); eq(tip.section, 14); eq(tip.lines[1], 'Linen Bag'); eq(tip.shown, true)
    a.hooked.OnLeave(a); eq(tip.shown, false)
    tip.owner = 'game'; tip.shown = true                              -- the game's own tooltip is left to the game
    a.hooked.OnEnter(a); a.hooked.OnLeave(a); eq(tip.shown, true)
end)

test('a secret name width or name text is never used: the label goes to the row edge, the tooltip has no title', function()
    local SECRET = setmetatable({}, { __tostring = function() return 'secret' end })
    local ns, R = fresh({ [11] = { now = 0, after = 4 } })
    ns.IsPublic = function(value) return value ~= SECRET end
    local a = row(11)
    a.Count.shown = false
    a.Label.GetStringWidth = function() return SECRET end
    a.Label.GetText = function() return SECRET end
    R.Decorate(a)
    eq(a.tgfVendor.point[1], 'RIGHT')
    local tip = { lines = {} }
    function tip:IsOwned() return false end
    function tip:GetOwner() return nil end
    function tip:IsShown() return false end
    function tip:SetOwner(o) self.owner = o end
    function tip:AddLine(t) self.lines[#self.lines + 1] = t end
    function tip:Show() end
    GameTooltip = tip
    a.hooked.OnEnter(a)
    eq(#tip.lines, 0); eq(tip.section, 4)
end)

for _, entry in ipairs(tests) do
    local ok, err = pcall(entry[2])
    if not ok then io.stderr:write('FAIL ' .. entry[1] .. ': ' .. tostring(err) .. '\n'); os.exit(1) end
end
print('PASS recipe rows ' .. #tests .. ' checks')
