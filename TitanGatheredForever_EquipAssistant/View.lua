local ns = TitanGatheredForever or select(2, ...)
local Gear = ns.EquipAssistant
local Client, Style, Live = Gear.Client, ns.Style, Gear.Live

-- Gear upgrades: a small panel docked to the right of the Auction House. The player picks a slot (an empty one compares
-- with nothing) and, for the main hand, off hand or ranged slot, a weapon type among the learned ones, and presses Find upgrades; the live search reads that slot (LiveSearch.lua) and the panel lists every
-- item the character can wear now that is better (Gear.SearchStat: primary stat, DPS on weapons, or the stat chosen in
-- Options), cheapest first. The level and class come from the character (Options can add levels ahead and a highest
-- buyout), the armor or weapon type from the worn item, and the header says so in a line.
-- Clicking a row opens the item in the Buy tab. The panel runs the full height of the Auction House; the list shows
-- as many rows as fit (MAX_ROWS at most).
local WIDTH, MAX_ROWS, ROW_HEIGHT, TOP, BOTTOM = 360, 40, 20, -138, 14
local ROWS_TOP = TOP - 20
local panel
local results, itemCache, requested = {}, {}, {}
local generation, pending, comparing, offset, hiddenByPrice = 0, 0, false, 0, 0
-- Why the compared items were no upgrades (Gear.Evaluate's reason), for the empty list: counts by reason, the items
-- checked, and the words of the search (worn weapon DPS, damage stat, compared stat).
local rejected = { counts = {}, checked = 0 }

local function rejectedText()
    local c, words = rejected.counts, rejected.words or {}
    if rejected.checked == 0 then return '' end
    local parts = {}
    local function add(n, text) if (n or 0) > 0 then parts[#parts + 1] = Style.Value(n) .. Style.Label(' ' .. text) end end
    add(c.stat, 'without more ' .. (words.stat or 'of the stat'))
    -- The most of the damage stat for sale (with an off-hand item too, when paired) against the worn amount.
    local most = ''
    if words.most and words.worn then
        most = Style.Label(' (the most for sale: ') .. Style.Value(words.most)
        if words.pairMost and words.pairMost > words.most then
            most = most .. Style.Label(', with an off-hand item: ') .. Style.Value(words.pairMost)
        end
        most = most .. Style.Label(', yours: ') .. Style.Value(words.worn) .. Style.Label(')')
    end
    if (c.power or 0) > 0 then parts[#parts + 1] = Style.Value(c.power) .. Style.Label(' with less ' .. (words.power or 'damage stat')) .. most end
    add(c.dps, words.dps and ('below ' .. words.dps .. ' weapon DPS') or 'below your weapon DPS')
    add(c.type, 'of another type or slot')
    add(c.level, 'above your level')
    add(c.usable, 'you cannot use')
    if #parts == 0 then return '' end
    -- One reason a line, in the empty list under the status line.
    return Style.Label('Checked ') .. Style.Value(rejected.checked) .. Style.Label(rejected.checked == 1 and ' item:' or ' items:')
        .. '\n' .. table.concat(parts, '\n')
end
local MAX_AHEAD = 5

-- The worn gear, read once per comparison or slot change (not on every redraw or wheel step).
local wornNow
local function worn()
    if not wornNow then wornNow = Client.Equipped() end
    return wornNow
end

local function emptySlot(item) return item == nil or (type(item) == 'table' and item.empty == true) end

-- Every slot; one with nothing on it says so, and any item there is an upgrade.
local function slotChoices()
    wornNow = nil
    local equipped, choices = worn(), {}
    for slot = 1, 18 do
        if Gear.slots[slot] then
            local label = Gear.slots[slot] .. (emptySlot(equipped[slot]) and ' (empty)' or '')
            choices[#choices + 1] = { label = label, value = slot }
        end
    end
    return choices
end

local function selectedSlot()
    local saved = ns.settings and ns.settings.equipAssistantSlot
    if not Gear.slots[saved] then return nil end
    return saved
end

local function wornIn(slot)
    local item = worn()[slot]
    if item == nil then return Gear.Empty() end
    return item
end

local function formatGain(row)
    return Gear.FormatGain(row.stat, row.gain, row)
end

-- The options of this character: stat ('auto' or one of Gear.PREFERRED), ahead (levels above the character, 0 to
-- MAX_AHEAD) and maxPrice (copper, nil for no limit). Saved per character, read as an empty table until set.
local function prefs()
    local all = ns.settings and ns.settings.equipAssistantPrefs
    return type(all) == 'table' and all[ns.characterID or 'player'] or {}
end

local function setPref(key, value)
    if not ns.settings then return end
    ns.settings.equipAssistantPrefs = ns.settings.equipAssistantPrefs or {}
    local id = ns.characterID or 'player'
    ns.settings.equipAssistantPrefs[id] = ns.settings.equipAssistantPrefs[id] or {}
    ns.settings.equipAssistantPrefs[id][key] = value
end

-- Damage from (Options): 'melee', 'spells', or nil for Auto (by class).
local function focus()
    local value = prefs().focus
    return (value == 'melee' or value == 'spells') and value or nil
end

local function ahead()
    return math.max(0, math.min(MAX_AHEAD, tonumber(prefs().ahead) or 0))
end

local WEAPON_SLOT = { [16] = true, [17] = true, [18] = true }

-- The weapon type of the main hand, off hand and ranged slot: 'match' (the worn one, the default), 'any' (every learned
-- type) or a type id of Gear.WEAPON_TYPES. Saved per character and slot (weapon16, weapon17, weapon18).
local function weaponChoice(slot)
    if not WEAPON_SLOT[slot] then return 'match' end
    return prefs()['weapon' .. slot] or 'match'
end

-- The types the selected slot searches (Gear.WantedKinds), nil outside the weapon slots.
local function wantedKinds(slot)
    if not WEAPON_SLOT[slot] then return end
    return Gear.WantedKinds(slot, weaponChoice(slot), wornIn(slot), Client.KnownWeapons(), Client.Character(worn()))
end

local function weaponChoices()
    local slot = selectedSlot()
    local current = wornIn(slot)
    local like = 'Like the worn one' .. (not current.empty and current.subType and (' (' .. current.subType .. ')') or '')
    local choices = { { label = like, value = 'match' }, { label = 'Any learned type', value = 'any' } }
    for _, entry in ipairs(Gear.WeaponChoices(slot, Client.KnownWeapons(), Client.Character(worn()))) do
        choices[#choices + 1] = { label = entry.label, value = entry.value }
    end
    return choices
end

local function weaponLabel(slot)
    local choice = weaponChoice(slot)
    if choice == 'any' then return 'Any learned weapon' end
    for _, entry in ipairs(Gear.WEAPON_TYPES) do if entry.id == choice then return entry.label end end
end

local function maxPrice()
    local value = tonumber(prefs().maxPrice)
    return value and value > 0 and value or nil
end

-- What the selected slot compares for this character (Gear.SearchStat), read from the worn gear and the options.
local function searchStat(slot)
    return Gear.SearchStat(Client.Character(worn()), slot, prefs().stat, focus())
end

local AP_WORDS = { ROGUE = 'Agility and Strength give 1 attack power each', HUNTER = 'Agility gives 2 ranged attack power',
    WARRIOR = 'Strength gives 2 attack power', PALADIN = 'Strength gives 2 attack power',
    SHAMAN = 'Strength gives 2 attack power', DRUID = 'Strength gives 2 attack power' }

-- What the search looks for, set from the character and the worn item: one or two short sentences for the header.
local function criteria()
    local slot = selectedSlot()
    if not slot then return Style.Label('Pick a slot. The search finds what adds damage.') end
    local equipped = worn()
    local character, item = Client.Character(equipped), wornIn(slot)
    local what = Gear.slots[slot]
    if item and item.armor and Gear.IsArmorSlot(slot) then what = item.armor .. ' ' .. what
    elseif weaponLabel(slot) then what = weaponLabel(slot)
    elseif item and item.subType and (slot == 16 or slot == 17 or slot == 18) then what = item.subType end
    local kind = Gear.DamageKind(character, slot, focus())
    local head = Style.Value(what) .. Style.Label(' for level ') .. Style.Value(character.level)
    if ahead() > 0 then head = head .. Style.Label(' to ') .. Style.Value(character.level + ahead()) end
    if maxPrice() then head = head .. Style.Label(', up to ') .. ns.Economy.Coin(maxPrice()) .. Style.Label(',') end
    local preferred = prefs().stat
    local stat = Gear.SearchStat(character, slot, preferred, focus())
    if not stat then return head .. Style.Label('. Your class is still loading.') end
    -- A weapon must reach the weapon DPS of the worn one first (Gear.Evaluate).
    local dps = (slot == 16 or slot == 17 or slot == 18) and item and item.stats and item.stats.dps
    local floor = type(dps) == 'number' and dps > 0 and Gear.Focus(character, focus()) ~= 'spells'
    if floor then head = head .. Style.Label(' with at least ') .. Style.Value(string.format('%.1f', dps)) .. Style.Label(' weapon DPS (yours)') end
    -- No item may lower the class's damage stat (Gear.Evaluate).
    local power = Gear.POWER_LABELS[Gear.PowerStat(character, focus()) or ''] or nil
    local keep = power and Style.Label(' Nothing with less ' .. power .. '.') or ''
    -- In place of a two-hand weapon, a one-hand weapon with an off-hand item needs no minimum DPS (Gear.Evaluate).
    local held = slot == 16 and worn()[16]
    if floor and type(held) == 'table' and held.equip == 'INVTYPE_2HWEAPON' then
        keep = keep .. Style.Label(' A one-hand weapon with an off-hand item needs no minimum DPS.')
    end
    if stat ~= 'damage' then
        local why = stat == preferred and ', your choice in Options.' or ', your primary stat.'
        if stat == 'spell' then
            why = focus() == 'spells' and ' (or the same and more Intellect), Spells in Options.'
                or ' (or the same and more Intellect), as your class casts spells.'
        end
        return head .. Style.Label(floor and ' and more ' or ' with more ') .. Style.Value(Gear.StatLabel(stat))
            .. Style.Label(why) .. keep .. Style.Label(' Other stat changes are in the tooltip.')
    end
    if kind == 'wand' then return head .. Style.Label(' with more wand DPS.') .. keep end
    local weapon = slot == 17 and 'half the weapon DPS, plus ' or 'weapon DPS, plus '
    local rate = kind == 'ranged' and '14 ranged attack power = 1 DPS' or '14 attack power = 1 DPS'
    return head .. Style.Label(' that adds damage: ' .. weapon .. AP_WORDS[character.class] .. ', ' .. rate .. '.') .. keep
end

-- The search of the selected slot, if it reached as many levels as the options now ask for.
-- A one-hand weapon in place of the worn two-hand weapon frees the off hand: Find upgrades then searches the main hand
-- and, when that is done, the off hand, and pairs them (Gear.Evaluate offHands). stage: 'main', 'off' or nil; main and
-- off: the two snapshots, kept apart from Live.snapshot, which holds only the last search.
local pair = {}

local function freesOffHand(slot)
    local weapon = slot == 16 and worn()[16]
    return type(weapon) == 'table' and weapon.equip == 'INVTYPE_2HWEAPON'
end

local function currentSnapshot()
    local snapshot = Live and Live.snapshot
    if pair.main and pair.main.slot == selectedSlot() then snapshot = pair.main end
    if not snapshot or snapshot.slot ~= selectedSlot() then return end
    if snapshot.kindsKey ~= Gear.KindsKey(wantedKinds(snapshot.slot)) then return end
    local wanted = Client.Character(worn()).level + ahead()
    if snapshot.maxLevel and snapshot.maxLevel < wanted then return end
    return snapshot
end

-- Column order (ns.ColumnSort): 1 item name, 2 gain, 3 buyout; cheapest first until the player clicks a header.
local ORDER = { { 'by name', 'by name, Z to A' }, { 'smallest gain first', 'biggest gain first' },
    { 'cheapest first', 'most expensive first' } }

local function valueOf(row, column)
    if column == 1 then return (row.item.name or ''):lower() end
    if column == 2 then return row.gain end
    return row.price
end

local function tie(a, b)
    if a.price ~= b.price then return a.price < b.price end
    if a.gain ~= b.gain then return a.gain > b.gain end
    return (a.item.link or '') < (b.item.link or '')
end

local function orderWords()
    local state = panel and panel.sorter and panel.sorter.state
    if not state then return ORDER[3][1] end
    return ORDER[state.column][state.descending and 2 or 1]
end

local function sortResults()
    if not (panel and panel.sorter and panel.sorter.Apply(results, valueOf, tie)) then table.sort(results, tie) end
end

local function status()
    local live = Live and Live.Status()
    if live then return Style.Label(live) end
    local slot = selectedSlot()
    if not slot then return Style.Label('Pick a slot, then press Find upgrades.') end
    local snapshot = currentSnapshot()
    if not snapshot then return Style.Label('Press Find upgrades to search ') .. Style.Value(Gear.slots[slot]) .. Style.Label('.') end
    if comparing then return Style.Label('Comparing with your ') .. Style.Value(Gear.slots[slot]) .. Style.Label('...') end
    local text
    if #results == 0 then
        text = Style.Label('No upgrades for your ') .. Style.Value(Gear.slots[slot]) .. Style.Label(' right now.')
    elseif #results > panel.visible then
        text = Style.Range(offset + 1, math.min(#results, offset + panel.visible), #results, 'upgrades')
            .. Style.Label(', ' .. orderWords() .. '.')
    else
        text = Style.Value(#results) .. Style.Label(#results == 1 and ' upgrade' or ' upgrades')
            .. Style.Label(', ' .. orderWords() .. '.')
    end
    if hiddenByPrice > 0 and maxPrice() then
        text = text .. ' ' .. Style.Value(hiddenByPrice) .. Style.Label(' hidden above ') .. ns.Economy.Coin(maxPrice())
            .. Style.Label('.')
    end
    if pending > 0 then text = text .. Style.Label(' Some items are still loading.') end
    return text
end

local function requestItem(itemID)
    if not requested[itemID] and C_Item and C_Item.RequestLoadItemDataByID then
        requested[itemID] = true
        pcall(C_Item.RequestLoadItemDataByID, itemID)
    end
end

local function openListing(row)
    local auction = AuctionHouseFrame
    local mode = AuctionHouseFrameDisplayMode and AuctionHouseFrameDisplayMode.Buy
    local instance = ns.AuctionScan and ns.AuctionScan.instance
    local ready = instance and instance.api and instance.api.Ready
    if not auction or not auction:IsShown() or not mode or not auction.SetDisplayMode or not auction.SetSearchText then
        ns.Print(Style.Label('Search in Buy for ') .. row.item.link)
        return
    end
    if instance and (instance.scanning or (ready and ready() ~= true)) then
        ns.Print(Style.Label('The Auction House is busy. Try again in a moment.'))
        return
    end
    if Live and (Live.active or Live.autoContinue) then Live.Cancel() end
    auction:SetDisplayMode(mode)
    local categories = auction.GetCategoriesList and auction:GetCategoriesList()
    if categories and categories.SetSelectedCategory then categories:SetSelectedCategory(nil) end
    if auction:SetSearchText(row.item.name) then
        local search = auction.SearchBar and auction.SearchBar.SearchButton
        if search and search:IsEnabled() then search:Click()
        else ns.Print(Style.Label('Press Search in the Buy tab to see current listings.')) end
    end
end

-- The item name in its quality color: the quality of this exact item, else the color of its link (an old |cffRRGGBB
-- prefix or a newer |cnIQ2: tag), else white.
local function qualityName(item)
    local link = type(item.link) == 'string' and item.link or ''
    local quality = item.quality or tonumber(link:match('^|cnIQ(%d+):'))
    local color = quality and type(ITEM_QUALITY_COLORS) == 'table' and ITEM_QUALITY_COLORS[quality]
    local hex = color and type(color.hex) == 'string' and color.hex:gsub('^|c', '') or link:match('^|c(%x%x%x%x%x%x%x%x)')
    if not (hex and hex:match('^%x%x%x%x%x%x%x%x$')) then return Style.Value(item.name) end
    return Style.Text(hex, item.name)
end

local function visibleRows()
    local height = panel.GetHeight and panel:GetHeight() or 0
    local fit = math.floor((height + ROWS_TOP - BOTTOM) / ROW_HEIGHT)
    return math.max(1, math.min(MAX_ROWS, fit))
end

local function showRows()
    if not panel then return end
    local rows = visibleRows()
    panel.visible = rows
    offset = math.max(0, math.min(offset, #results - rows))
    panel.status:SetText(status())
    if panel.why then
        local empty = #results == 0 and not comparing and currentSnapshot() ~= nil and not (Live and Live.active)
        panel.why:SetText(empty and rejectedText() or '')
    end
    if panel.find then panel.find:SetText((Live and (Live.active or Live.autoContinue)) and 'Stop' or 'Find upgrades') end
    if panel.scroll then ns.Nav.SyncScrollbar(panel.scroll, offset, math.max(0, #results - rows)) end
    for index, line in ipairs(panel.rows) do
        local row = index <= rows and results[index + offset] or nil
        line.row = row
        if row then
            local name = qualityName(row.item)
            if row.pair then name = name .. Style.Label(' + ') .. qualityName(row.pair) end
            -- Levels ahead: an item you can wear only later says from which level.
            if row.required and row.character and row.required > row.character.level then
                name = name .. Style.Label(' Lv ') .. Style.Value(row.required)
            end
            line.name:SetText(name)
            line.gain:SetText(Style.Text(Style.green, formatGain(row)))
            line.price:SetText(ns.Economy.Coin(row.price))
            line:Show()
        else
            line:Hide()
        end
    end
end

-- Compare the listings of the current search with the worn gear, a few at a time so the game never stalls.
function Gear.Refresh()
    if not (panel and panel:IsShown()) then return end
    generation = generation + 1
    local revision = generation
    wornNow = nil
    if panel.criteria then panel.criteria:SetText(criteria()) end
    if panel.weapon and panel.weapon.SetShown then
        local slot = selectedSlot()
        panel.weapon:SetShown(WEAPON_SLOT[slot] == true)
        if panel.weapon.Sync then panel.weapon.Sync() end
    end
    local snapshot = currentSnapshot()
    results, pending, comparing, offset, hiddenByPrice = {}, 0, false, 0, 0
    rejected = { counts = {}, checked = 0 }
    if not snapshot or #snapshot.listings == 0 then showRows(); return end
    comparing = true
    showRows()
    local equipped, loading = Client.Equipped()
    wornNow = equipped
    for _, itemID in ipairs(loading) do requestItem(itemID) end
    local character = Client.Character(equipped)
    local slot = selectedSlot()
    if equipped[slot] == nil then equipped[slot] = Gear.Empty() end
    local kinds = wantedKinds(slot)
    local stat = Gear.SearchStat(character, slot, prefs().stat, focus())
    if not stat then results, comparing = {}, false; showRows(); return end
    -- Levels ahead: items are compared as if the character were that many levels higher.
    local levels, limit = ahead(), maxPrice()
    local wornDPS = (slot == 16 or slot == 17 or slot == 18) and equipped[slot] and equipped[slot].stats and equipped[slot].stats.dps
    local counts = {}
    local words = { stat = Gear.StatLabel(stat) == 'damage' and 'damage' or Gear.StatLabel(stat),
        power = Gear.POWER_LABELS[Gear.PowerStat(character, focus()) or ''],
        dps = type(wornDPS) == 'number' and wornDPS > 0 and Gear.Focus(character, focus()) ~= 'spells' and string.format('%.1f', wornDPS) or nil }
    local powerKey = Gear.PowerStat(character, focus())
    local worn = powerKey and equipped[slot] and equipped[slot].stats and equipped[slot].stats[powerKey]
    words.worn = type(worn) == 'number' and worn or nil
    local checked = 0
    local reach = {}
    for key, value in pairs(character) do reach[key] = value end
    reach.level = character.level + levels
    -- The off-hand items for sale, when the search found them for this main hand.
    local offers = {}
    local offSnapshot = slot == 16 and pair.main == snapshot and pair.off
    for _, listing in ipairs(offSnapshot and offSnapshot.listings or {}) do
        local item = itemCache[listing.variant]
        if item == nil then item = Client.Item(listing.link); itemCache[listing.variant] = item end
        if item then
            item.usable = offSnapshot.nativeUsable or Client.Usable(item.link or listing.link, levels > 0)
            if (listing.required or 0) <= reach.level then offers[#offers + 1] = { item = item, price = listing.price } end
        elseif item == nil then
            requestItem(listing.itemID)
        end
    end
    -- The most of the damage stat on an off-hand item the character can hold, for the empty-list note.
    local offerMost
    for _, offer in ipairs(offers) do
        local amount = powerKey and offer.item.stats and offer.item.stats[powerKey]
        if offer.item.usable ~= false and type(amount) == 'number' and (not offerMost or amount > offerMost) then offerMost = amount end
    end
    local total, index, matches, unavailable, hidden = #snapshot.listings, 1, {}, snapshot.missingLinks or 0, 0
    local function step()
        if revision ~= generation or not panel:IsShown() then return end
        local deadline = debugprofilestop and debugprofilestop() + 5
        local last = math.min(index + 49, total)
        while index <= last do
            local listing = snapshot.listings[index]
            local item = itemCache[listing.variant]
            if item == nil then
                item = Client.Item(listing.link)
                itemCache[listing.variant] = item
            end
            if item then
                -- The live Buy search already asked for usable items; level and the replacement are checked below.
                item.usable = snapshot.nativeUsable or Client.Usable(item.link or listing.link, levels > 0)
                local row, unknown, reason = Gear.Evaluate(item, equipped, reach, stat, slot, listing.price, listing.required, 'match',
                    kinds, offers, focus())
                checked = checked + 1
                if reason then counts[reason] = (counts[reason] or 0) + 1 end
                local own = powerKey and item.stats and item.stats[powerKey]
                if reason == 'power' and type(own) == 'number' then
                    if not words.most or own > words.most then words.most = own end
                    if offerMost and (not words.pairMost or own + offerMost > words.pairMost) then words.pairMost = own + offerMost end
                end
                if row then
                    row.character, row.stat = character, stat
                    if limit and row.price > limit then hidden = hidden + 1 else matches[#matches + 1] = row end
                end
                if unknown or item.usable == nil then unavailable = unavailable + 1 end
            else
                if item == nil then
                    unavailable = unavailable + 1
                    requestItem(listing.itemID)
                end
            end
            index = index + 1
            if deadline and debugprofilestop() >= deadline then break end
        end
        if index <= total then C_Timer.After(0, step); return end
        results, pending, comparing, hiddenByPrice = matches, unavailable, false, hidden
        rejected = { counts = counts, checked = checked, words = words }
        sortResults()
        showRows()
    end
    C_Timer.After(0, step)
end


function Gear.LiveChanged(snapshot)
    if snapshot and not Live.autoContinue then
        if pair.stage == 'main' and snapshot.slot == 16 then
            -- The main hand is done: the off-hand items next, every type the character can hold there.
            pair.main, pair.stage = snapshot, 'off'
            local kinds = Gear.WantedKinds(17, 'any', Gear.Empty(), Client.KnownWeapons(), Client.Character(worn()))
            C_Timer.After(0.25, function()
                if pair.stage == 'off' and not Live.active then Live.Start(17, pair.stat, 'match', ahead(), kinds) end
            end)
        elseif pair.stage == 'off' and snapshot.slot == 17 then
            pair.off, pair.stage = snapshot, nil
        end
    elseif not snapshot and not Live.active and pair.stage == 'off' then
        pair.stage = nil                         -- the off-hand search stopped: the main-hand results stay
    end
    if snapshot then Gear.Refresh() else showRows() end
end

local function tooltip(line)
    local row = line.row
    if not row then return end
    GameTooltip:SetOwner(line, 'ANCHOR_RIGHT')
    if row.item.link and row.item.link:find('|H', 1, true) then GameTooltip:SetHyperlink(row.item.link)
    else GameTooltip:SetText(row.item.name) end
    -- A divider and the module name: the lines below come from the Equip Assistant, not from the game.
    Style.Section(GameTooltip, 'Gathered Equip Assistant')
    Style.Note(GameTooltip, ' ')
    if row.current.empty then Style.Note(GameTooltip, Style.Label('Goes into an empty slot.'))
    else Style.Note(GameTooltip, Style.Label('Replaces ') .. (row.current.link or row.current.name or '')) end
    if row.extra then Style.Note(GameTooltip, Style.Label('Also removes ') .. (row.extra.link or row.extra.name or '')) end
    if row.pair then
        Style.Note(GameTooltip, Style.Label('With ') .. (row.pair.link or row.pair.name or '') .. Style.Label(' in the off hand, which the two-hand weapon kept empty. Gain and stats are for both items.'))
    end
    Style.Note(GameTooltip, Style.Label('Gain: ') .. Style.Text(Style.green, formatGain(row)))
    -- Every other stat change, losses included: the score does not count them, the player may.
    local changes = {}
    for _, stat in ipairs(Gear.stats) do
        local change = row.delta[stat.value]
        if change and change ~= 0 then
            changes[#changes + 1] = Style.Text(change > 0 and Style.green or Style.red, (change > 0 and '+' or '') .. change .. ' ' .. stat.label)
        end
    end
    if #changes > 0 then Style.Note(GameTooltip, Style.Label('Stats: ') .. table.concat(changes, Style.Label(', '))) end
    -- What that means for the character: health, mana, attack power, DPS and the rest, with the share of each total.
    local totals = Client.Totals()
    Gear.LearnRates(row.character, totals)
    totals.dodgeRate = Gear.DodgeRate(row.character)
    local effects = Gear.Effects(row, row.character, totals)
    if #effects > 0 then
        Style.Note(GameTooltip, ' ')
        Style.Note(GameTooltip, Style.Label('Effect on your character:'))
        for _, entry in ipairs(effects) do
            local value = Style.Label(entry.label .. ': ')
                .. Style.Text(entry.amount > 0 and Style.green or Style.red, Gear.FormatEffect(entry))
            -- Damage is the line that matters most: it keeps the full tooltip size.
            if entry.key == 'damage' or entry.key == 'rangedDamage' then GameTooltip:AddLine(value, 1, 1, 1, true)
            else Style.Note(GameTooltip, value) end
        end
    end
    -- Your defense now, from the character sheet: parry and block stay in view even when the item does not change them.
    local now = {}
    for _, field in ipairs({ { 'dodge', 'Dodge' }, { 'parry', 'Parry' }, { 'block', 'Block' } }) do
        local value = totals[field[1]]
        if type(value) == 'number' and value > 0 then
            now[#now + 1] = Style.Label(field[2] .. ' ') .. Style.Value(string.format('%.2f%%', value))
        end
    end
    if #now > 0 then Style.Note(GameTooltip, Style.Label('Now: ') .. table.concat(now, Style.Label(', '))) end
    Style.Note(GameTooltip, Style.Label(row.pair and 'Lowest buyout of both: ' or 'Lowest buyout: ') .. ns.Economy.Coin(row.price))
    Style.Note(GameTooltip, Style.Label('Click to open it in Buy.'))
    GameTooltip:Show()
end

local function text(parent, template, x, y, width, justify)
    local label = parent:CreateFontString(nil, 'OVERLAY', template)
    label:SetPoint('TOPLEFT', parent, 'TOPLEFT', x, y)
    if width then label:SetWidth(width) end
    label:SetJustifyH(justify or 'LEFT')
    label:SetWordWrap(false)
    return label
end

local function find()
    if Live.active or Live.autoContinue then Live.Cancel('Search stopped.'); return end
    local slot = selectedSlot()
    if not slot then Live.Cancel('Pick a slot first.'); return end
    local scan = ns.AuctionScan and ns.AuctionScan.instance
    if scan and scan.scanning then Live.Cancel('Wait for the price scan to finish.'); return end
    local stat = searchStat(slot)
    if not stat then Live.Cancel('Your class is still loading; try again in a moment.'); return end
    pair = freesOffHand(slot) and { stage = 'main', stat = stat } or {}
    Live.Start(slot, stat, 'match', ahead(), wantedKinds(slot))
end

-- Options: the stat to compare (Auto is the class's primary stat, with DPS on weapons), the levels ahead and the highest
-- buyout. A folded block over the top of the list; every change applies at once.
local function statChoices()
    local character = Client.Character(worn())
    local primary = Gear.PRIMARY[character.class]
    -- Auto for a spell caster ranks by spell power (Gear.SearchStat).
    if primary and Gear.Focus(character, focus()) == 'spells' then primary = 'spell' end
    local choices = { { label = primary and ('Auto (' .. Gear.StatLabel(primary) .. ')') or 'Auto', value = 'auto' } }
    for _, stat in ipairs(Gear.PREFERRED) do choices[#choices + 1] = { label = Gear.StatLabel(stat), value = stat } end
    return choices
end

-- Damage from: Auto names what the class gets (spells for mage, priest and warlock, melee for the rest).
local function focusChoices()
    local auto = Gear.Focus(Client.Character(worn())) == 'spells' and 'Auto (Spells)' or 'Auto (Melee)'
    return { { label = auto, value = 'auto' }, { label = 'Melee: weapon DPS, attack power', value = 'melee' },
        { label = 'Spells: spell power, Intellect', value = 'spells' } }
end

local function syncOptions()
    local options = panel and panel.options
    if not options then return end
    options.ahead:SetText(Style.Value('+' .. ahead()))
    if options.stat.Sync then options.stat.Sync() end
    if options.focus and options.focus.Sync then options.focus.Sync() end
    local limit = maxPrice()
    if not (options.price.HasFocus and options.price:HasFocus()) then
        options.price:SetText(limit and tostring(math.floor(limit / 10000)) or '')
    end
end

local function optionChanged(newSearch)
    if newSearch and Live and (Live.active or Live.autoContinue) then Live.Cancel() end
    syncOptions()
    Gear.Refresh()
end

local function buildOptions()
    local options = CreateFrame('Frame', nil, panel, 'BackdropTemplate')
    panel.options = options
    options:SetPoint('TOPLEFT', panel, 'TOPLEFT', 10, -138)
    options:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -10, -138)
    options:SetHeight(144)
    options:SetFrameLevel(panel:GetFrameLevel() + 20)
    options:EnableMouse(true)
    options:SetBackdrop({
        bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background-Dark',
        edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
        edgeSize = 14, insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    options:SetBackdropColor(0.1, 0.08, 0.06, 1)
    options:SetBackdropBorderColor(0.91, 0.76, 0.56, 1)
    text(options, 'GameFontNormalSmall', 12, -16):SetText(Style.Label('Stat'))
    options.stat = ns.Nav.Dropdown(options, 110, -10, 150, statChoices, function() return prefs().stat or 'auto' end,
        function(value)
            setPref('stat', value ~= 'auto' and value or nil)
            optionChanged(false)
        end)
    text(options, 'GameFontNormalSmall', 12, -48):SetText(Style.Label('Damage from'))
    options.focus = ns.Nav.Dropdown(options, 110, -42, 150, focusChoices, function() return focus() or 'auto' end,
        function(value)
            setPref('focus', value ~= 'auto' and value or nil)
            optionChanged(true)
        end)
    text(options, 'GameFontNormalSmall', 12, -80):SetText(Style.Label('Levels ahead'))
    local function step(delta)
        setPref('ahead', math.max(0, math.min(MAX_AHEAD, ahead() + delta)))
        optionChanged(true)
    end
    options.down = CreateFrame('Button', nil, options, 'UIPanelButtonTemplate')
    options.down:SetSize(24, 20)
    options.down:SetPoint('TOPLEFT', options, 'TOPLEFT', 110, -75)
    options.down:SetText('-')
    options.down:SetScript('OnClick', function() step(-1) end)
    options.ahead = text(options, 'GameFontHighlightSmall', 136, -80, 30, 'CENTER')
    options.up = CreateFrame('Button', nil, options, 'UIPanelButtonTemplate')
    options.up:SetSize(24, 20)
    options.up:SetPoint('TOPLEFT', options, 'TOPLEFT', 168, -75)
    options.up:SetText('+')
    options.up:SetScript('OnClick', function() step(1) end)
    text(options, 'GameFontNormalSmall', 198, -80, 130):SetText(Style.Label('items for later'))
    text(options, 'GameFontNormalSmall', 12, -112):SetText(Style.Label('Max buyout'))
    options.price = CreateFrame('EditBox', nil, options, 'InputBoxTemplate')
    options.price:SetSize(56, 20)
    options.price:SetPoint('TOPLEFT', options, 'TOPLEFT', 116, -107)
    options.price:SetAutoFocus(false)
    options.price:SetNumeric(true)
    options.price:SetMaxLetters(6)
    local function savePrice(box)
        local gold = tonumber(box:GetText() or '')
        setPref('maxPrice', gold and gold > 0 and gold * 10000 or nil)
        box:ClearFocus()
        optionChanged(false)
    end
    options.price:SetScript('OnEnterPressed', savePrice)
    options.price:SetScript('OnEditFocusLost', function(box)
        local gold = tonumber(box:GetText() or '')
        if (gold and gold > 0 and gold * 10000 or nil) ~= maxPrice() then savePrice(box) end
    end)
    options.price:SetScript('OnEscapePressed', function(box) box:ClearFocus(); syncOptions() end)
    text(options, 'GameFontNormalSmall', 178, -112, 150):SetText(Style.Label('gold, empty for no limit'))
    options:Hide()
    panel.optionsButton = CreateFrame('Button', nil, panel, 'UIPanelButtonTemplate')
    panel.optionsButton:SetSize(70, 20)
    panel.optionsButton:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -34, -10)
    panel.optionsButton:SetText('Options')
    panel.optionsButton:SetScript('OnClick', function()
        options:SetShown(not options:IsShown())
        syncOptions()
    end)
end

local function build(auction)
    panel = CreateFrame('Frame', nil, auction, 'BackdropTemplate')
    Gear.panel = panel
    panel:Hide()
    panel.width = WIDTH
    panel:SetWidth(WIDTH)
    panel:SetPoint('TOPLEFT', auction, 'TOPRIGHT', 3, 0)
    panel:SetPoint('BOTTOMLEFT', auction, 'BOTTOMRIGHT', 3, 0)
    panel:SetClampedToScreen(true)
    panel:SetFrameLevel(auction:GetFrameLevel() + 30)
    panel:EnableMouse(true)
    panel:EnableMouseWheel(true)
    panel:SetBackdrop({
        bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background-Dark',
        edgeFile = 'Interface\\DialogFrame\\UI-DialogBox-Gold-Border',
        edgeSize = 18, insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
    panel:SetBackdropColor(0.57, 0.48, 0.38, 1)
    panel:SetBackdropBorderColor(0.91, 0.76, 0.56, 1)
    -- Where the help comes from, what it is, and what the search looks for (set from the character and worn item).
    panel.title = text(panel, 'GameFontNormal', 16, -15)
    panel.title:SetText(Style.Label('Gathered Equip Assistant'))
    panel.subtitle = text(panel, 'GameFontHighlight', 16, -35)
    panel.subtitle:SetText(Style.Value('Gear upgrades'))
    panel.criteria = text(panel, 'GameFontNormalSmall', 16, -55, WIDTH - 32)
    panel.criteria:SetWordWrap(true)
    panel.criteria:SetHeight(36)
    panel.criteria:SetJustifyV('TOP')
    local close = CreateFrame('Button', nil, panel, 'UIPanelCloseButton')
    close:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -4, -4)
    close:SetScript('OnClick', function() panel:Hide() end)
    panel.slot = ns.Nav.Dropdown(panel, 14, -94, 112, slotChoices, selectedSlot, function(value)
        if Live and (Live.active or Live.autoContinue) then Live.Cancel() end
        ns.settings.equipAssistantSlot = value
        if panel.slot.Sync then panel.slot.Sync() end
        Gear.Refresh()
    end)
    -- The weapon type of the main hand, off hand and ranged slot, among the learned ones; hidden for the other slots.
    panel.weapon = ns.Nav.Dropdown(panel, 130, -94, 112, weaponChoices, function() return weaponChoice(selectedSlot()) end,
        function(value)
            if Live and (Live.active or Live.autoContinue) then Live.Cancel() end
            setPref('weapon' .. selectedSlot(), value ~= 'match' and value or nil)
            if panel.weapon.Sync then panel.weapon.Sync() end
            Gear.Refresh()
        end)
    panel.find = CreateFrame('Button', nil, panel, 'UIPanelButtonTemplate')
    panel.find:SetSize(100, 22)
    panel.find:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -14, -94)
    panel.find:SetScript('OnClick', find)
    panel.status = text(panel, 'GameFontNormalSmall', 16, -122, WIDTH - 32)
    -- Why nothing is an upgrade: shown in the empty list, one reason a line.
    panel.why = text(panel, 'GameFontNormalSmall', 16, ROWS_TOP - 6, WIDTH - 32)
    panel.why:SetWordWrap(true)
    local cells = { text(panel, 'GameFontNormalSmall', 16, TOP - 2, 150), text(panel, 'GameFontNormalSmall', 178, TOP - 2, 60),
        text(panel, 'GameFontNormalSmall', 252, TOP - 2, 72, 'RIGHT') }
    cells[1]:SetText(Style.Label('Item')); cells[2]:SetText(Style.Label('Gain')); cells[3]:SetText(Style.Label('Buyout'))
    panel.sorter = ns.ColumnSort.Attach { parent = panel, cells = cells, kinds = { 'text', 'number', 'number' },
        key = 'equipAssistant', default = { column = 3, descending = false },
        onChange = function() sortResults(); offset = 0; showRows() end }
    panel.headers = { name = panel.sorter.buttons[1], gain = panel.sorter.buttons[2], price = panel.sorter.buttons[3] }
    for index, key in ipairs({ 'name', 'gain', 'price' }) do panel.headers[key].label = cells[index] end
    panel.rows = {}
    for index = 1, MAX_ROWS do
        local line = CreateFrame('Button', nil, panel)
        line:SetSize(WIDTH - 48, ROW_HEIGHT)
        line:SetPoint('TOPLEFT', panel, 'TOPLEFT', 14, ROWS_TOP - (index - 1) * ROW_HEIGHT)
        line:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight', 'ADD')
        line.name = text(line, 'GameFontHighlightSmall', 2, -4, 160)
        line.gain = text(line, 'GameFontHighlightSmall', 164, -4, 72)
        line.price = text(line, 'GameFontHighlightSmall', 238, -4, 72, 'RIGHT')
        line:SetScript('OnClick', function(self) if self.row then openListing(self.row) end end)
        line:SetScript('OnEnter', tooltip)
        line:SetScript('OnLeave', function() GameTooltip:Hide() end)
        line:Hide()
        panel.rows[index] = line
    end
    local function wheel(delta)
        offset = offset - delta * 3
        showRows()
    end
    panel:SetScript('OnMouseWheel', function(_, delta) wheel(delta) end)
    -- The scrollbar shows only when there are more upgrades than rows, so its presence says the list goes on.
    panel.scroll = ns.Nav.Scrollbar(panel, WIDTH - 30, TOP, ROW_HEIGHT, function(value)
        offset = math.floor(value + 0.5)
        showRows()
    end, wheel)
    panel.scroll:ClearAllPoints()
    panel.scroll:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -14, ROWS_TOP)
    panel.scroll:SetPoint('BOTTOMRIGHT', panel, 'BOTTOMRIGHT', -14, BOTTOM)
    panel.scroll:Hide()
    buildOptions()
    panel:SetScript('OnSizeChanged', showRows)
    panel:HookScript('OnHide', function()
        if Live and (Live.active or Live.autoContinue) then Live.Cancel() end
        -- Our tooltip lives only with the panel; a tooltip of anything else is left alone.
        local owner = GameTooltip.GetOwner and GameTooltip:GetOwner()
        for _, line in ipairs(panel.rows) do
            if owner == line then GameTooltip:Hide(); break end
        end
    end)
end

function Gear.Open()
    local auction = AuctionHouseFrame
    if not auction or not auction:IsShown() then
        ns.Print(Style.Label('Open the Auction House first.'))
        return
    end
    if not panel then build(auction) end
    panel:Show()
    Gear.Refresh()
end

-- The button shows on the Buy list only. The listings of one item (ItemBuy, CommoditiesBuy) have the game's own
-- Buyout button in the same corner.
local function onBuyTab(auction)
    local mode = AuctionHouseFrameDisplayMode
    if mode and mode.Buy and auction.GetDisplayMode then
        local current = auction:GetDisplayMode()
        if current == nil then return true end
        return current == mode.Buy
    end
    local browse = auction.BrowseResultsFrame
    return not browse or browse:IsShown()
end

local function attach()
    local auction = AuctionHouseFrame
    if not auction then return end
    local button = Gear.button
    if not button then
        -- The Auction House itself owns the button so other pane artwork cannot cover it.
        button = CreateFrame('Button', nil, auction, 'UIPanelButtonTemplate')
        Gear.button = button
        button:SetSize(135, 22)
        button:SetPoint('BOTTOMRIGHT', auction, 'BOTTOMRIGHT', -12, 6)
        button:SetFrameLevel(auction:GetFrameLevel() + 15)
        button:SetText('Gear upgrades')
        button:SetScript('OnClick', function()
            if panel and panel:IsShown() then panel:Hide() else Gear.Open() end
        end)
        if hooksecurefunc and auction.SetDisplayMode then
            hooksecurefunc(auction, 'SetDisplayMode', function()
                local buy = onBuyTab(auction)
                button:SetShown(buy)
                if not buy and Live and (Live.active or Live.autoContinue) then Live.Cancel() end
            end)
            for _, method in ipairs({ 'SendBrowseQueryInternal', 'QueryItem', 'QueryAll' }) do
                if auction[method] then
                    hooksecurefunc(auction, method, function()
                        if Live and (Live.active or Live.autoContinue) then Live.Cancel('Search stopped: you searched in Buy.') end
                    end)
                end
            end
        end
    end
    button:SetShown(onBuyTab(auction))
end

-- The test builds of 0.6.80 to 0.6.89 saved what each search saw; those records are removed. The learned links
-- (equipLinks) stay: they make the searches fast.
function Gear.Initialize()
    if type(ns.db) == 'table' then ns.db.equipAssistantLog, ns.db.equipAssistantCheck = nil, nil end
    if Gear.frame then return end
    local frame = CreateFrame('Frame')
    Gear.frame = frame
    local refreshQueued
    frame:SetScript('OnEvent', function(_, event, itemID)
        if Live then Live.OnEvent(event, itemID) end
        if event == 'AUCTION_HOUSE_SHOW' then
            attach()
            C_Timer.After(0, attach)
        elseif event == 'AUCTION_HOUSE_CLOSED' then
            generation = generation + 1
            comparing = false
            if panel then panel:Hide() end
        elseif event == 'ITEM_DATA_LOAD_RESULT' or event == 'PLAYER_EQUIPMENT_CHANGED'
            or event == 'PLAYER_LEVEL_UP' or event == 'SKILL_LINES_CHANGED' then
            if event == 'ITEM_DATA_LOAD_RESULT' then
                if not ns.IsPublic(itemID) or requested[itemID] ~= true then return end
                requested[itemID] = 'answered'
            else
                itemCache = {}
                -- A gear change at the same level teaches the dodge rate of Agility (Gear.LearnRates).
                if event == 'PLAYER_EQUIPMENT_CHANGED' then
                    C_Timer.After(1, function() Gear.LearnRates(Client.Character({}), Client.Totals()) end)
                end
            end
            if refreshQueued or not (panel and panel:IsShown()) then return end
            refreshQueued = true
            C_Timer.After(0.25, function()
                refreshQueued = false
                Gear.Refresh()
            end)
        end
    end)
    for _, event in ipairs({ 'AUCTION_HOUSE_SHOW', 'AUCTION_HOUSE_CLOSED', 'PLAYER_EQUIPMENT_CHANGED',
        'PLAYER_LEVEL_UP', 'SKILL_LINES_CHANGED', 'ITEM_DATA_LOAD_RESULT', 'AUCTION_HOUSE_BROWSE_RESULTS_UPDATED',
        'AUCTION_HOUSE_BROWSE_RESULTS_ADDED', 'AUCTION_HOUSE_BROWSE_FAILURE', 'ITEM_SEARCH_RESULTS_UPDATED',
        'ITEM_SEARCH_RESULTS_ADDED', 'AUCTION_HOUSE_NEW_RESULTS_RECEIVED' }) do frame:RegisterEvent(event) end
end
