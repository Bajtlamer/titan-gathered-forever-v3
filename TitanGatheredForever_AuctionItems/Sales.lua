-- Part of the Auction house module (TitanGatheredForever_AuctionItems): it runs on the shared core namespace, so
-- switching the module off in the AddOns list switches the auction features off and keeps the saved data.
local ns = TitanGatheredForever or select(2, ...)
-- Sales ledger: what the auction house really paid. A sold auction arrives as a mail with the proceeds; the inbox is read
-- whenever it changes and every sale mail that holds money is recorded once in ns.db.sales.entries (item, stack size,
-- money received, and the price, deposit, fee and buyer when the invoice is readable). Nothing is changed in the mailbox
-- and nothing is taken from it. What the client does not tell stays nil (unknown stays unknown). A short diagnostic log
-- (ns.db.mailLog) keeps the raw invoice values of new sales and of auction mails that were skipped, to verify the readings.
local Sales = {}
Sales.__index = Sales
ns.Sales = Sales

Sales.MAX = 10000         -- sales kept
Sales.LOG_MAX = 120       -- diagnostic rows kept
Sales.MAIL_DAYS = 30      -- life of a sale mail with money; the sale time is estimated from the days left
Sales.TOLERANCE = 30      -- seconds the estimated expiry of the same mail may differ between two readings
local DAY = 86400

local function copper(value)
    if type(value) ~= 'number' or value ~= value or value < 0 or value > 9007199254740991 then return nil end
    return math.floor(value)
end

-- The seller invoice calls the actual sale amount "bid", even for a buyout.
-- Reconcile the fee and returned deposit with the attachment before reporting net proceeds.
function Sales.Amounts(entry)
    if entry.source ~= 'invoice' then return end
    local bid = copper(entry.bid)
    local gross = bid and bid > 0 and bid or nil
    local fee, deposit, received = copper(entry.fee), copper(entry.deposit), copper(entry.received)
    local function reconciled(amount)
        return amount and amount > 0 and fee and fee <= amount and deposit and received
            and amount - fee + deposit == received
    end
    if gross then return gross, reconciled(gross) and (gross - fee) or nil end
    -- Older ledgers saved only the listing buyout. Use it when the mail proves it was also the sale price.
    local buyout = copper(entry.buyout)
    if reconciled(buyout) then return buyout, buyout - fee end
end

-- The best sale of an item: the highest net price per unit the player ever got on a realm (the player's own invoices
-- only). It is kept in store.best (every character of the realm) and store.bestBy[realm][character] (each character's
-- own), apart from the bounded ledger, so an old record is not lost when the ledger forgets.
function Sales.NoteBest(store, entry)
    if type(entry) ~= 'table' or type(entry.realm) ~= 'string' or type(entry.itemID) ~= 'number'
        or type(entry.count) ~= 'number' or entry.count <= 0 then return end
    local _, net = Sales.Amounts(entry)
    if not net or net <= 0 then return end
    local unit = net / entry.count
    store.best = type(store.best) == 'table' and store.best or {}
    local realm = store.best[entry.realm] or {}
    store.best[entry.realm] = realm
    local function keep(items)
        local old = items[entry.itemID]
        if not old or unit > old.price then
            items[entry.itemID] = { price = unit, at = entry.soldAt, units = entry.count }
        end
    end
    keep(realm)
    if type(entry.character) == 'string' and entry.character ~= '' then
        store.bestBy = type(store.bestBy) == 'table' and store.bestBy or {}
        local byRealm = store.bestBy[entry.realm] or {}
        store.bestBy[entry.realm] = byRealm
        local own = byRealm[entry.character] or {}
        byRealm[entry.character] = own
        keep(own)
    end
end

-- A sale is saved with its item ID only when the client knew the item name at the time the mail was read (the name
-- lookup needs the item in the client cache). The ones saved without it are given the ID later, when the same name
-- is shown for a known item (Adopt) or the client knows the name (ResolveMissing). Returns how many were filled.
function Sales.Adopt(store, itemID, name)
    if type(store) ~= 'table' or type(itemID) ~= 'number' or type(name) ~= 'string' or name == '' then return 0 end
    local filled = 0
    for _, entry in ipairs(store.entries or {}) do
        if type(entry) == 'table' and entry.itemID == nil and entry.itemName == name then
            entry.itemID = itemID
            Sales.NoteBest(store, entry)
            filled = filled + 1
        end
    end
    return filled
end

function Sales.ResolveMissing(store, resolve)
    if type(store) ~= 'table' or type(resolve) ~= 'function' then return 0 end
    local filled = 0
    for _, entry in ipairs(store.entries or {}) do
        if type(entry) == 'table' and entry.itemID == nil and type(entry.itemName) == 'string' then
            local ok, id = pcall(resolve, entry.itemName)
            if ok and type(id) == 'number' and id > 0 then
                entry.itemID = id
                Sales.NoteBest(store, entry)
                filled = filled + 1
            end
        end
    end
    return filled
end

-- All entries of the ledger, or only those of one realm and item.
function Sales.UpdateBest(store, realm, itemID)
    for _, entry in ipairs(store.entries or {}) do
        if type(entry) == 'table' and (not realm or entry.realm == realm) and (not itemID or entry.itemID == itemID) then
            Sales.NoteBest(store, entry)
        end
    end
end

-- The overview includes all confirmed sales on this realm, including invoices whose item ID is unknown.
function Sales.Totals(entries, realm, character)
    local total = {
        invoices = 0, units = 0, unitCount = 0, gross = 0, grossCount = 0,
        net = 0, netCount = 0, fees = 0, deposits = 0, credit = 0, creditCount = 0,
    }
    if not realm then return total end
    for _, entry in ipairs(entries or {}) do
        if type(entry) == 'table' and entry.source == 'invoice' and entry.realm == realm
            and (character == nil or entry.character == character) then
            total.invoices = total.invoices + 1
            local count = copper(entry.count)
            if count and count == entry.count and count > 0 then
                total.units, total.unitCount = total.units + count, total.unitCount + 1
            end
            local gross, net = Sales.Amounts(entry)
            if gross then total.gross, total.grossCount = total.gross + gross, total.grossCount + 1 end
            if net then
                total.net, total.netCount = total.net + net, total.netCount + 1
                total.fees = total.fees + copper(entry.fee)
                total.deposits = total.deposits + copper(entry.deposit)
            end
            local credit = copper(entry.received)
            if credit and credit > 0 then total.credit, total.creditCount = total.credit + credit, total.creditCount + 1 end
        end
    end
    return total
end

local function escape(text) return (text:gsub('[%^%$%(%)%%%.%[%]%*%+%-%?]', '%%%0')) end

-- The subject of a sold auction mail as the client formats it ("Auction successful: %s"), optionally with a stack size
-- in brackets after the name. Returns the item name and the stack size (or nil), nil when it is another mail.
function Sales.ParseSubject(subject)
    if type(subject) ~= 'string' then return nil end
    local format = type(_G.AUCTION_SOLD_MAIL_SUBJECT) == 'string' and _G.AUCTION_SOLD_MAIL_SUBJECT or 'Auction successful: %s'
    local pattern = escape(format):gsub('%%%%s', '(.+)')
    local name = subject:match('^' .. pattern .. '$')
    if not name then return nil end
    local base, count = name:match('^(.-)%s*%((%d+)%)$')
    if base and base ~= '' then return base, tonumber(count) end
    return name, nil
end

function Sales.New(api, store, log)
    store.entries = type(store.entries) == 'table' and store.entries or {}
    return setmetatable({ api = api, store = store, log = log or {}, logged = {} }, Sales)
end

local function raw(invoice)
    local copy = {}
    for i = 1, 12 do
        local value = invoice and invoice[i]
        if value ~= nil then copy[i] = (type(value) == 'number' or type(value) == 'string') and value or tostring(value) end
    end
    return copy
end

-- Rows of the diagnostic log; a skipped mail is logged once per session.
function Sales:Log(row, once)
    if once then
        if self.logged[once] then return end
        self.logged[once] = true
    end
    row.at = self.api.Now()
    local log = self.log
    log[#log + 1] = row
    while #log > Sales.LOG_MAX do table.remove(log, 1) end
end

local INVOICE_KEYS = { 'bid', 'buyer', 'deposit', 'fee' }

local function invoiceMatch(entry, wanted)
    if wanted.source ~= 'invoice' then return entry.source == 'invoice' and 0 or 1 end
    local score = 0
    for _, field in ipairs(INVOICE_KEYS) do
        if entry[field] ~= nil and wanted[field] ~= nil then
            if entry[field] ~= wanted[field] then return end
            score = score + 1
        end
    end
    if entry.countFromInvoice and wanted.invoiceCount then
        if entry.count ~= wanted.invoiceCount then return end
        score = score + 1
    end
    return score
end

-- Stable invoice details distinguish similar mails. Estimated expiry breaks ties, and each row can be claimed
-- once per inbox scan so even identical mails remain separate.
local function find(entries, wanted, now, claimed)
    local best, bestScore, bestDistance
    for i = #entries, 1, -1 do
        local entry = entries[i]
        if type(entry.at) == 'number' and entry.at < now - (Sales.MAIL_DAYS + 2) * DAY then break end
        if not claimed[entry] and entry.realm == wanted.realm and entry.character == wanted.character
            and entry.subject == wanted.subject and entry.received == wanted.received and type(entry.expiry) == 'number' then
            local distance = math.abs(entry.expiry - wanted.expiry)
            local score = distance <= Sales.TOLERANCE and invoiceMatch(entry, wanted)
            if score and (not best or score > bestScore or (score == bestScore and distance < bestDistance)) then
                best, bestScore, bestDistance = entry, score, distance
            end
        end
    end
    return best
end

local FIELDS = { 'buyer', 'bid', 'buyout', 'deposit', 'fee' }

local function resolveItemID(api, name)
    if name then
        local ok, id = pcall(api.ItemID, name)
        if ok and type(id) == 'number' and id > 0 then return id end
    end
end

function Sales:Consider(index, now, claimed)
    local api = self.api
    local header = api.Header(index)
    if type(header) ~= 'table' or type(header.subject) ~= 'string' then return 0 end
    local invoice = api.Invoice(index)
    local kind = invoice and invoice[1]
    local name, count = Sales.ParseSubject(header.subject)
    if kind ~= 'seller' and (kind ~= nil or not name) then
        if kind == 'seller_temp_invoice' then
            self:Log({ result = 'pending', subject = header.subject, money = header.money, invoice = raw(invoice) },
                'pending|' .. header.subject)
        elseif kind then
            self:Log({ result = 'other', subject = header.subject, money = header.money, invoice = raw(invoice) },
                'other|' .. header.subject .. '|' .. tostring(header.money))
        else
            -- A sample of the other mails, to learn the client's subjects and senders; once per session.
            self:Log({ result = 'other-mail', subject = header.subject, sender = header.sender, money = header.money,
                days = header.days }, 'other-mail|' .. header.subject .. '|' .. tostring(header.sender))
        end
        return 0
    end
    local received = copper(header.money)
    if type(header.money) ~= 'number' or not received then
        self:Log({ result = 'bad-money', subject = header.subject, money = tostring(header.money) },
            'bad-money|' .. header.subject)
        return 0
    end
    if received <= 0 then return 0 end                                  -- collected already, or no proceeds yet
    if type(header.days) ~= 'number' or header.days ~= header.days then
        self:Log({ result = 'bad-days', subject = header.subject, money = received, days = tostring(header.days) },
            'bad-days|' .. header.subject)
        return 0
    end
    local wanted = { character = api.Character(), realm = api.Realm(), subject = header.subject, received = received,
        expiry = now + header.days * DAY, itemName = name, count = count }
    if kind == 'seller' then
        if type(invoice[2]) == 'string' and invoice[2] ~= '' then wanted.itemName = invoice[2] end
        if type(invoice[3]) == 'string' and invoice[3] ~= '' then wanted.buyer = invoice[3] end
        local bid = copper(invoice[4])
        wanted.bid = bid and bid > 0 and bid or nil
        wanted.buyout, wanted.deposit, wanted.fee = copper(invoice[5]), copper(invoice[6]), copper(invoice[7])
        local quantity = copper(invoice[11])
        if quantity and quantity > 0 and quantity == invoice[11] then wanted.invoiceCount = quantity end
        wanted.source = 'invoice'
    end
    local entries = self.store.entries
    local entry = find(entries, wanted, now, claimed)
    if entry then
        claimed[entry] = true
        if wanted.source == 'invoice' and entry.source ~= 'invoice' then entry.source = 'invoice' end
        if wanted.invoiceCount and not entry.countFromInvoice then
            entry.count, entry.countFromInvoice = wanted.invoiceCount, true
        end
        if not entry.itemID then
            entry.itemID = resolveItemID(api, wanted.itemName)
            if entry.itemID then entry.itemName = wanted.itemName end
        end
        for _, field in ipairs(FIELDS) do
            if entry[field] == nil and wanted[field] ~= nil then entry[field] = wanted[field] end
        end
        return 0
    end
    local itemID = resolveItemID(api, wanted.itemName)
    entry = { at = now, character = wanted.character, realm = wanted.realm, subject = wanted.subject,
        itemName = wanted.itemName, itemID = itemID, count = wanted.invoiceCount or count, received = received, expiry = wanted.expiry,
        countFromInvoice = wanted.invoiceCount and true or nil,
        soldAt = math.floor(wanted.expiry - Sales.MAIL_DAYS * DAY), source = wanted.source or 'header',
        buyer = wanted.buyer, bid = wanted.bid, buyout = wanted.buyout, deposit = wanted.deposit, fee = wanted.fee }
    entries[#entries + 1] = entry
    claimed[entry] = true
    if ns.Daily and type(received) == 'number' then ns.Daily.Income('auction', received) end
    Sales.NoteBest(self.store, entry)
    while #entries > Sales.MAX do table.remove(entries, 1) end
    self:Log({ result = 'recorded', subject = header.subject, sender = header.sender, money = received,
        days = header.days, invoice = raw(invoice) })
    return 1
end

-- Reads the whole inbox; returns how many new sales were recorded. A mail that cannot be read never stops the others.
function Sales:Scan(source)
    local api = self.api
    local ok, total = pcall(api.Count)
    if not ok or type(total) ~= 'number' then
        self:Log({ result = 'scan-failed', source = source }, 'scan-failed')
        return 0
    end
    local now, claimed, added = api.Now(), {}, 0
    for index = 1, total do
        local read, result = pcall(self.Consider, self, index, now, claimed)
        if read and type(result) == 'number' then added = added + result end
    end
    -- Every reading that found something new, or a different number of mails, is a row: the log shows that the inbox
    -- was read even when it held no sale.
    if added > 0 or total ~= self.lastTotal then
        self:Log({ result = 'scan', source = source, mails = total, recorded = added })
    end
    self.lastTotal = total
    return added
end

-- The real client.
function Sales.DefaultAPI()
    local api = {}
    api.Count = function()
        local ok, value = pcall(GetInboxNumItems)
        return ok and type(value) == 'number' and value or 0
    end
    -- packageIcon, stationeryIcon, sender, subject, money, CODAmount, daysLeft, ...
    api.Header = function(index)
        local values = { pcall(GetInboxHeaderInfo, index) }
        if not values[1] or values[5] == nil then return nil end
        return { sender = values[4], subject = values[5], money = values[6], cod = values[7], days = values[8] }
    end
    -- invoiceType, itemName, playerName, bid, buyout, deposit, consignment, delay, hour, min, count, commerceAuction
    api.Invoice = function(index)
        local values = { pcall(GetInboxInvoiceInfo, index) }
        if not values[1] or values[2] == nil then return nil end
        local invoice = {}
        for i = 1, 12 do invoice[i] = values[i + 1] end
        return invoice
    end
    api.Now = function() return time() end
    api.Character = function() return UnitName('player') end
    api.Realm = function() return GetRealmName() end
    api.ItemID = function(name)
        local id = C_Item and C_Item.GetItemInfoInstant and C_Item.GetItemInfoInstant(name)
        return type(id) == 'number' and id or nil
    end
    return api
end

-- Prints the number of recorded sales and the newest few.
function Sales.Report()
    local instance = Sales.instance
    local entries = instance and instance.store.entries or (ns.db and ns.db.sales and ns.db.sales.entries) or {}
    local Style = ns.Style
    if #entries == 0 then
        ns.Print(Style.Label('No sales recorded yet. They are read from the sale mails when you open a mailbox.'))
        return
    end
    ns.Print(Style.Label('Sales recorded from the mail: ') .. Style.Value(#entries))
    local format = _G.date or os.date
    for i = #entries, math.max(1, #entries - 4), -1 do
        local entry = entries[i]
        local stack = entry.count and (' x' .. entry.count) or ''
        local day = type(entry.soldAt) == 'number' and format('%Y-%m-%d', entry.soldAt) or 'n/a'
        ns.Print(Style.Value((entry.itemName or 'n/a') .. stack) .. Style.Label(': received ') .. ns.Economy.Coin(entry.received)
            .. Style.Label(' around ') .. Style.Date(day))
    end
end

function Sales.Initialize()
    if Sales.frame then return end
    if ns.db then
        if type(ns.db.sales) ~= 'table' then ns.db.sales = {} end
        if type(ns.db.mailLog) ~= 'table' then ns.db.mailLog = {} end
    end
    local store = ns.db and ns.db.sales or {}
    Sales.instance = Sales.New(Sales.DefaultAPI(), store, ns.db and ns.db.mailLog or {})
    Sales.ResolveMissing(store, Sales.instance.api.ItemID)   -- names the client knows now
    local frame = CreateFrame('Frame')
    Sales.frame = frame
    local pending = false
    local function run(source)
        local ok = pcall(Sales.instance.Scan, Sales.instance, source)
        if ok then
            if ns.AuctionHistory then ns.AuctionHistory.Refresh() end
            if ns.EconomyView then ns.EconomyView.Refresh() end
        end
    end
    -- The inbox raises many updates in a row; one reading a moment after the last is enough. A failure is contained.
    local function schedule(source)
        if pending then return end
        pending = true
        local function settled()
            pending = false
            run(source)
        end
        if C_Timer and C_Timer.After then C_Timer.After(0.5, settled) else settled() end
    end
    local hooked = false
    frame:SetScript('OnEvent', function(_, event)
        if event == 'MAIL_SHOW' and not hooked then
            -- Read the invoice as soon as the mail is opened, while its money is still attached.
            local openMail = _G.OpenMailFrame
            if openMail and type(openMail.Update) == 'function' then
                hooksecurefunc(openMail, 'Update', function() pcall(run, 'OpenMailFrame.Update') end)
                hooked = true
            elseif type(_G.OpenMail_Update) == 'function' then
                hooksecurefunc('OpenMail_Update', function() pcall(run, 'OpenMail_Update') end)
                hooked = true
            end
        end
        schedule(event)
    end)
    frame:RegisterEvent('MAIL_SHOW')
    frame:RegisterEvent('MAIL_INBOX_UPDATE')
end
