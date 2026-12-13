-- Fist of Zamon :: Skarbiec gildii (postacie-banki, wpłaty, prośby o przedmioty)
-- Dwa źródła danych:
--  1) Prawdziwy bank gildii (gdy gra go udostępnia): migawka przedmiotów widocznych kart
--     oraz dziennik wpłat złota - skanowane, gdy ktoś z addonem otworzy bank gildii.
--  2) Postacie-banki (zaznacz w Ustawieniach "Ta postać jest bankiem gildii"): migawka
--     ich ekwipunku i banku postaci + wpłaty złota z handlu i poczty.
local ADDON, FOZ = ...
local UI, Comm = FOZ.UI, FOZ.Comm

FOZ.GUILD_BANK = "Bank gildii"
local scanned = nil          -- ostatnia migawka tej postaci
local bankOpen = false

----------------------------------------------------------------------
-- Skanowanie
----------------------------------------------------------------------
local numSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
local function SlotInfo(bag, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local t = C_Container.GetContainerItemInfo(bag, slot)
        if t then return t.itemID, t.stackCount or 1 end
    elseif GetContainerItemInfo then
        local _, count, _, _, _, _, link = GetContainerItemInfo(bag, slot)
        if link then return tonumber(link:match("item:(%d+)")), count or 1 end
    end
end

local function BagList()
    local bags = { 0, 1, 2, 3, 4 }
    local E = Enum and Enum.BagIndex
    if E and E.ReagentBag then bags[#bags + 1] = E.ReagentBag end
    if bankOpen then
        local found = false
        if E then
            for k, v in pairs(E) do
                if type(k) == "string" and k:match("^CharacterBankTab") then bags[#bags + 1] = v; found = true end
            end
        end
        if not found then
            bags[#bags + 1] = -1
            for b = 5, 10 do bags[#bags + 1] = b end
        end
    end
    return bags
end

local function Scan()
    if not numSlots then return end
    local items = {}
    for _, bag in ipairs(BagList()) do
        local n = numSlots(bag) or 0
        for slot = 1, n do
            local id, count = SlotInfo(bag, slot)
            if id then items[id] = (items[id] or 0) + count end
        end
    end
    scanned = { gold = GetMoney(), items = items, t = time() }
    return scanned
end

local function Encode(snap)
    local t = {}
    for id, c in pairs(snap.items) do t[#t + 1] = id .. ":" .. c end
    return table.concat({ snap.gold, snap.t, table.concat(t, ";") }, "^")
end

local function Decode(payload)
    local gold, t, list = strsplit("^", payload or "")
    local items = {}
    for id, c in (list or ""):gmatch("(%d+):(%d+)") do items[tonumber(id)] = tonumber(c) end
    return { gold = tonumber(gold) or 0, t = tonumber(t) or 0, items = items }
end

local function Publish()
    if not FOZ.cdb.isBank or not scanned then return end
    FOZ.db.banks[FOZ.player] = scanned
    Comm:SendBig("BNK", "GUILD", nil, Encode(scanned))
    FOZ:RefreshPanel("bank")
end

Comm:Register("BNK", function(sender, _, payload)
    local snap = Decode(payload)
    local old = FOZ.db.banks[sender]
    if old and old.t >= snap.t then return end
    FOZ.db.banks[sender] = snap
    FOZ:RefreshPanel("bank")
end)

FOZ:RegisterSyncProvider(function()
    local n = 0
    for name, snap in pairs(FOZ.db.banks) do
        if n >= 3 then break end
        if name ~= FOZ.player or FOZ.cdb.isBank then
            Comm:SendBig("BNKR", "GUILD", nil, name .. "^" .. Encode(snap))
            n = n + 1
        end
    end
end)
Comm:Register("BNKR", function(_, _, payload)
    local name, rest = (payload or ""):match("^(.-)%^(.*)$")
    if not name then return end
    local snap = Decode(rest)
    local old = FOZ.db.banks[name]
    if old and old.t >= snap.t then return end
    FOZ.db.banks[name] = snap
    FOZ:RefreshPanel("bank")
end)

FOZ:On("BANKFRAME_OPENED", function()
    bankOpen = true
    if FOZ.cdb.isBank then FOZ:After(0.8, function() Scan() end) end
end)
FOZ:On("BAG_UPDATE_DELAYED", function()
    if bankOpen and FOZ.cdb.isBank then Scan() end
end)
FOZ:On("BANKFRAME_CLOSED", function()
    if bankOpen and FOZ.cdb.isBank then Publish() end
    bankOpen = false
end)
FOZ:On("PLAYER_LOGOUT", function()
    if FOZ.cdb and FOZ.cdb.isBank and scanned then FOZ.db.banks[FOZ.player] = scanned end
end)

----------------------------------------------------------------------
-- Wpłaty (handel i poczta)
----------------------------------------------------------------------
local function AddContribution(donor, copper, ts, bank, broadcast)
    if not donor or not copper or copper <= 0 then return end
    local log = FOZ.db.contribLog
    for i = #log, math.max(1, #log - 60), -1 do
        local e = log[i]
        local tol = (bank == FOZ.GUILD_BANK) and 7200 or 0
        if e.d == donor and e.c == copper and e.b == bank and math.abs(e.t - ts) <= tol then return end
    end
    log[#log + 1] = { d = donor, c = copper, t = ts, b = bank }
    while #log > 400 do table.remove(log, 1) end
    if broadcast then Comm:Send("CTB", "GUILD", nil, donor, copper, ts, bank) end
    FOZ:Fire("CONTRIB")
end

Comm:Register("CTB", function(sender, _, donor, copper, ts, bank)
    AddContribution(donor, tonumber(copper), tonumber(ts), bank, false)
end)

Comm:Register("CTL", function(_, _, payload)
    for d, c, t, b in (payload or ""):gmatch("([^:;]+):(%d+):(%d+):([^:;]+)") do
        AddContribution(d, tonumber(c), tonumber(t), b, false)
    end
end)

FOZ:RegisterSyncProvider(function()
    local log, t = FOZ.db.contribLog, {}
    for i = math.max(1, #log - 40), #log do
        local e = log[i]
        t[#t + 1] = e.d .. ":" .. e.c .. ":" .. e.t .. ":" .. e.b
    end
    if #t > 0 then Comm:SendBig("CTL", "GUILD", nil, table.concat(t, ";")) end
end)

local pendingTrade
FOZ:On("TRADE_SHOW", function() pendingTrade = nil end)
FOZ:On("TRADE_ACCEPT_UPDATE", function(playerAccepted, targetAccepted)
    if not FOZ.cdb.isBank then return end
    if playerAccepted == 1 and targetAccepted == 1 then
        local name = UnitName("NPC") or (TradeFrameRecipientNameText and TradeFrameRecipientNameText:GetText())
        local money = GetTargetTradeMoney and GetTargetTradeMoney() or 0
        if name and money > 0 then pendingTrade = { name = FOZ.Short(name), money = money } end
    end
end)
FOZ:On("UI_INFO_MESSAGE", function(_, msg)
    if pendingTrade and msg == ERR_TRADE_COMPLETE then
        AddContribution(pendingTrade.name, pendingTrade.money, time(), FOZ.player, true)
        FOZ:Print("Zapisano wpłatę: " .. pendingTrade.name .. " — " .. FOZ.Money(pendingTrade.money))
        pendingTrade = nil
    end
end)

FOZ:OnInit(function()
    if hooksecurefunc and TakeInboxMoney then
        hooksecurefunc("TakeInboxMoney", function(index)
            if not FOZ.cdb.isBank then return end
            local _, _, sender, _, money, cod = GetInboxHeaderInfo(index)
            if sender and money and money > 0 and (not cod or cod == 0) then
                AddContribution(FOZ.Short(sender), money, time(), FOZ.player, true)
            end
        end)
    end
end)

-- sumy: wg postaci main (jeśli znana)
function FOZ:ContributionTotals(weekKey)
    local totals = {}
    for _, e in ipairs(self.db.contribLog) do
        if not weekKey or FOZ.WeekKey(e.t) == weekKey then
            local who = self:GetMain(e.d)
            totals[who] = (totals[who] or 0) + e.c
        end
    end
    local list = {}
    for n, c in pairs(totals) do list[#list + 1] = { name = n, copper = c } end
    table.sort(list, function(a, b) if a.copper == b.copper then return a.name < b.name end return a.copper > b.copper end)
    return list
end

----------------------------------------------------------------------
-- Prawdziwy bank gildii
----------------------------------------------------------------------
local gbTimer
local function ScanGuildBank()
    gbTimer = nil
    if not (GetNumGuildBankTabs and GetGuildBankItemLink) then return end
    local items, tabs = {}, GetNumGuildBankTabs() or 0
    for tab = 1, tabs do
        local _, _, viewable = GetGuildBankTabInfo(tab)
        if viewable then
            for slot = 1, (MAX_GUILDBANK_SLOTS_PER_TAB or 98) do
                local link = GetGuildBankItemLink(tab, slot)
                if link then
                    local id = tonumber(link:match("item:(%d+)"))
                    local _, count = GetGuildBankItemInfo(tab, slot)
                    if id then items[id] = (items[id] or 0) + (count or 1) end
                end
            end
        end
    end
    if next(items) == nil then return end
    local snap = { gold = GetGuildBankMoney and GetGuildBankMoney() or 0, items = items, t = time() }
    FOZ.db.banks[FOZ.GUILD_BANK] = snap
    Comm:SendBig("BNKR", "GUILD", nil, FOZ.GUILD_BANK .. "^" .. Encode(snap))
    FOZ:RefreshPanel("bank")
end

local function ReadMoneyLog()
    if not (GetNumGuildBankMoneyTransactions and GetGuildBankMoneyTransaction) then return end
    for i = 1, GetNumGuildBankMoneyTransactions() do
        local kind, name, amount, years, months, days, hours = GetGuildBankMoneyTransaction(i)
        if kind == "deposit" and name and amount then
            local age = ((((years or 0) * 365 + (months or 0) * 30 + (days or 0)) * 24) + (hours or 0)) * 3600
            AddContribution(FOZ.Short(name), amount, time() - age, FOZ.GUILD_BANK, true)
        end
    end
end

FOZ:On("GUILDBANKFRAME_OPENED", function()
    if GetNumGuildBankTabs and QueryGuildBankTab then
        for tab = 1, GetNumGuildBankTabs() or 0 do
            local _, _, viewable = GetGuildBankTabInfo(tab)
            if viewable then QueryGuildBankTab(tab) end
        end
    end
    if QueryGuildBankLog then QueryGuildBankLog((MAX_GUILDBANK_TABS or 8) + 1) end
end)
FOZ:On("GUILDBANKBAGSLOTS_CHANGED", function()
    if not gbTimer then gbTimer = true; FOZ:After(2, ScanGuildBank) end
end)
FOZ:On("GUILDBANKLOG_UPDATE", function()
    FOZ:After(0.5, ReadMoneyLog)
end)

----------------------------------------------------------------------
-- Prośby o przedmioty
----------------------------------------------------------------------
-- Prośby o przedmioty z banku obsługują wyłącznie 3 najwyższe rangi: Master Blaster (0), Officer (1), Officer Alt (2).
local HANDLER_MAX = 2
local function CanHandle()
    local my = FOZ:MyRank()
    return my ~= nil and my <= math.min(FOZ.db.perm.bankRank or HANDLER_MAX, HANDLER_MAX)
end

Comm:Register("BRQ", function(sender, _, itemId, count)
    if not CanHandle() then return end                 -- niższe rangi nie obsługują próśb
    if FOZ:RankOf(sender) == nil then return end       -- prosić może każdy członek gildii
    local isBank = FOZ.cdb.isBank
    local n = tonumber(count) or 1
    local name = FOZ.GetItemInfo(tonumber(itemId)) or ("item:" .. itemId)
    if isBank then
        local reqs = FOZ.cdb.bankReqs
        reqs[#reqs + 1] = { who = sender, id = tonumber(itemId), count = n, t = time() }
        FOZ:RefreshPanel("bank")
    end
    FOZ:Toast("Prośba o przedmiot", FOZ:ColorName(sender) .. " prosi o " .. n .. "x " .. name, 8959)
    if not isBank then FOZ:Print(string.format("|cffffd100[Skarbiec]|r %s prosi o %dx %s", sender, n, name)) end
end)

Comm:Register("BRP", function(sender, _, itemId, status)
    local name = FOZ.GetItemInfo(tonumber(itemId)) or ("item:" .. tostring(itemId))
    if status == "O" then FOZ:Toast("Skarbiec", FOZ:ColorName(sender) .. " zrealizował Twoją prośbę: " .. name, 8959)
    elseif status == "D" then FOZ:Toast("Skarbiec", FOZ:ColorName(sender) .. " odrzucił prośbę: " .. name) end
end)

FOZ:On("GET_ITEM_INFO_RECEIVED", function() FOZ:RefreshPanel("bank") end)
FOZ:Listen("CONTRIB", function() FOZ:RefreshPanel("bank") end)

----------------------------------------------------------------------
-- Panel
----------------------------------------------------------------------
local function ItemIcon(id)
    local _, _, _, _, icon = FOZ.GetItemInfoInstant(id)
    return icon
end

FOZ:RegisterPanel("bank", "Skarbiec", 6, function(parent)
    local p = UI.NewPanel(parent)
    local sub, views = nil, {}
    local bankFilter, query = nil, ""

    local function makeView() local v = CreateFrame("Frame", nil, p); v:SetPoint("TOPLEFT", 0, -30); v:SetPoint("BOTTOMRIGHT"); return v end

    sub = UI.SubTabs(p, { { key = "items", text = "Przedmioty" }, { key = "gold", text = "Wpłaty" }, { key = "reqs", text = "Prośby" } },
        function(key) for k, v in pairs(views) do v:SetShown(k == key) end; p:Refresh() end)
    sub:SetPoint("TOPLEFT", 4, -2)

    -- Przedmioty
    local v1 = makeView(); views.items = v1
    local search = UI.EditBox(v1, 200, 22, 30)
    search:SetPoint("TOPLEFT", 4, -2)
    local ph = UI.Text(v1, "Szukaj przedmiotu...", "GameFontDisableSmall")
    ph:SetPoint("LEFT", search, "LEFT", 8, 0)
    search:SetScript("OnTextChanged", function(s) query = s:GetText():lower(); ph:SetShown(s:GetText() == ""); p:Refresh() end)
    local dd = UI.Dropdown(v1, 120, function()
        local t = { { text = "Wszystkie banki", value = false } }
        for name in pairs(FOZ.db.banks) do t[#t + 1] = { text = name, value = name } end
        return t
    end, function(v) bankFilter = v or nil; p:Refresh() end)
    dd:SetPoint("LEFT", search, "RIGHT", -6, -2)
    dd:Select(false, "Wszystkie banki")
    local info = UI.Text(v1, "", "GameFontNormalSmall")
    info:SetPoint("TOPLEFT", 4, -30)
    local ilist = UI.List(v1, 676, 14, 24, function(r)
        r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(20, 20); r.ic:SetPoint("LEFT", 4, 0)
        r.nm = UI.Text(r, ""); r.nm:SetPoint("LEFT", 30, 0); r.nm:SetWidth(310)
        r.ct = UI.Text(r, ""); r.ct:SetPoint("LEFT", 344, 0); r.ct:SetWidth(60)
        r.bk = UI.Text(r, ""); r.bk:SetPoint("LEFT", 408, 0); r.bk:SetWidth(120)
        r:SetScript("OnClick", function(s) p.sel = s.item; p.ilist:Select(s.item) end)
        r:SetScript("OnEnter", function(s)
            if s.item then
                GameTooltip:SetOwner(s, "ANCHOR_CURSOR")
                pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. s.item.id)
                GameTooltip:Show()
            end
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end, function(r, it)
        local name, link = FOZ.GetItemInfo(it.id)
        r.ic:SetTexture(ItemIcon(it.id) or "Interface\\Icons\\INV_Misc_QuestionMark")
        r.nm:SetText(link or name or ("item:" .. it.id))
        r.ct:SetText("x" .. it.count)
        r.bk:SetText("|cff9999ff" .. it.bank .. "|r")
    end)
    ilist:SetPoint("TOPLEFT", 4, -52)
    p.ilist = ilist
    local qty = UI.EditBox(v1, 50, 22, 4)
    qty:SetPoint("TOPLEFT", ilist, "BOTTOMLEFT", 70, -8)
    qty:SetText("1")
    UI.Text(v1, "Ilość:"):SetPoint("RIGHT", qty, "LEFT", -6, 0)
    local req = UI.Button(v1, "Poproś o przedmiot", 150, 24, function()
        local s = p.sel
        if not s then FOZ:Print("Wybierz przedmiot z listy."); return end
        local n = math.max(1, math.min(tonumber(qty:GetText()) or 1, s.count))
        if s.bank == FOZ.GUILD_BANK then
            -- prośba do wszystkich dostępnych bankierów gildii (postacie z włączonym trybem banku)
            Comm:Send("BRQ", "GUILD", nil, s.id, n)
            FOZ:Print("Wysłano prośbę do dostępnych bankierów gildii.")
            return
        end
        local m = FOZ.roster[s.bank]
        if m and not m.online then FOZ:Print(s.bank .. " jest offline — prośba nie dotrze. Spróbuj, gdy będzie online."); return end
        Comm:Send("BRQ", "WHISPER", s.bank, s.id, n)
        FOZ:Print("Wysłano prośbę do " .. s.bank .. ".")
    end)
    req:SetPoint("LEFT", qty, "RIGHT", 10, 0)
    UI.Text(v1, "Dane o zawartości zależą od ostatniej wizyty banku w banku i mogą być nieaktualne.", "GameFontDisableSmall"):SetPoint("LEFT", req, "RIGHT", 10, 0)

    -- Wpłaty
    local v2 = makeView(); views.gold = v2
    local wk = UI.Text(v2, "", "GameFontNormal")
    wk:SetPoint("TOPLEFT", 6, -6)
    wk:SetWidth(660)
    wk:SetJustifyV("TOP")
    wk:SetSpacing(4)
    local clist = UI.List(v2, 676, 12, 22, function(r)
        r.t = UI.Text(r, ""); r.t:SetPoint("LEFT", 4, 0); r.t:SetWidth(120)
        r.d = UI.Text(r, ""); r.d:SetPoint("LEFT", 128, 0); r.d:SetWidth(150)
        r.c = UI.Text(r, ""); r.c:SetPoint("LEFT", 282, 0); r.c:SetWidth(200)
        r.b = UI.Text(r, ""); r.b:SetPoint("LEFT", 486, 0); r.b:SetWidth(140)
    end, function(r, e)
        r.t:SetText(date("%d.%m.%Y %H:%M", e.t))
        r.d:SetText(FOZ:ColorName(e.d))
        r.c:SetText(FOZ.Money(e.c))
        r.b:SetText("|cff9999ff→ " .. e.b .. "|r")
    end)
    clist:SetPoint("TOPLEFT", 4, -126)
    UI.Text(v2, "Ostatnie wpłaty (historia może być niepełna — zapisują ją tylko postacie-banki z addonem):", "GameFontNormalSmall"):SetPoint("BOTTOMLEFT", clist, "TOPLEFT", 2, 4)

    -- Prośby
    local v3 = makeView(); views.reqs = v3
    UI.Text(v3, "Prośby o przedmioty do tej postaci (tylko dla postaci-banku):", "GameFontNormalSmall"):SetPoint("TOPLEFT", 6, -6)
    local rlist = UI.List(v3, 676, 14, 24, function(r)
        r.w = UI.Text(r, ""); r.w:SetPoint("LEFT", 4, 0); r.w:SetWidth(110)
        r.i = UI.Text(r, ""); r.i:SetPoint("LEFT", 118, 0); r.i:SetWidth(300)
        r.a = UI.Text(r, ""); r.a:SetPoint("LEFT", 420, 0); r.a:SetWidth(90)
        r.ok = UI.Button(r, "Zrobione", 70, 20, function(b)
            local q = b:GetParent().item
            if not q then return end
            Comm:Send("BRP", "WHISPER", q.who, q.id, "O")
            for i, x in ipairs(FOZ.cdb.bankReqs) do if x == q then table.remove(FOZ.cdb.bankReqs, i) break end end
            p:Refresh()
        end)
        r.ok:SetPoint("RIGHT", -88, 0)
        r.no = UI.Button(r, "Odrzuć", 60, 20, function(b)
            local q = b:GetParent().item
            if not q then return end
            Comm:Send("BRP", "WHISPER", q.who, q.id, "D")
            for i, x in ipairs(FOZ.cdb.bankReqs) do if x == q then table.remove(FOZ.cdb.bankReqs, i) break end end
            p:Refresh()
        end)
        r.no:SetPoint("RIGHT", -24, 0)
    end, function(r, q)
        r.w:SetText(FOZ:ColorName(q.who))
        r.i:SetText(q.count .. "x " .. (select(2, FOZ.GetItemInfo(q.id)) or FOZ.GetItemInfo(q.id) or ("item:" .. q.id)))
        r.a:SetText("|cff999999" .. FOZ.Ago(time() - q.t) .. "|r")
    end)
    rlist:SetPoint("TOPLEFT", 4, -28)

    function p:Refresh()
        local cur = sub.current
        if not cur then sub:Select("items"); return end
        if cur == "items" then
            local rows, banks = {}, 0
            for name, snap in pairs(FOZ.db.banks) do
                banks = banks + 1
                if not bankFilter or bankFilter == name then
                    for id, c in pairs(snap.items) do
                        local nm = FOZ.GetItemInfo(id)
                        if query == "" or (nm and nm:lower():find(query, 1, true)) then
                            rows[#rows + 1] = { id = id, count = c, bank = name, nm = nm or "" }
                        end
                    end
                end
            end
            table.sort(rows, function(a, b) if a.nm == b.nm then return a.id < b.id end return a.nm < b.nm end)
            ilist:SetData(rows)
            local parts = {}
            for name, snap in pairs(FOZ.db.banks) do
                parts[#parts + 1] = string.format("%s (%s, %s)", name, FOZ.Money(snap.gold), FOZ.Ago(time() - snap.t))
            end
            table.sort(parts)
            info:SetText(banks == 0 and "Brak danych. Postać-bank musi otworzyć bank z włączonym addonem." or ("Banki: " .. table.concat(parts, "  |  ")))
        elseif cur == "gold" then
            local thisW, lastW = FOZ.WeekKey(), FOZ.WeekKey() - 1
            local function line(label, key)
                local list = FOZ:ContributionTotals(key)
                local sum = 0
                local top = {}
                for i, e in ipairs(list) do
                    sum = sum + e.copper
                    if i <= 5 then top[#top + 1] = string.format("%d. %s %s", i, FOZ:ColorName(e.name), FOZ.Money(e.copper)) end
                end
                return string.format("|cffffd100%s:|r razem %s\n   %s", label, FOZ.Money(sum), #top > 0 and table.concat(top, "   ") or "|cff999999brak wpłat|r")
            end
            wk:SetText(line("Ten tydzień", thisW) .. "\n" .. line("Poprzedni tydzień", lastW) .. "\n|cffffd100Od początku:|r razem " .. FOZ.Money((function() local s = 0 for _, e in ipairs(FOZ.db.contribLog) do s = s + e.c end return s end)()))
            local rows = {}
            local log = FOZ.db.contribLog
            for i = #log, 1, -1 do rows[#rows + 1] = log[i] end
            clist:SetData(rows)
        elseif cur == "reqs" then
            rlist:SetData(FOZ.cdb.bankReqs)
        end
    end
    return p
end)
