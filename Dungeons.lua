-- Fist of Zamon :: Wyszukiwarka dungeonów gildii (Tank / Healer / DPS)
local ADDON, FOZ = ...
local UI, Comm = FOZ.UI, FOZ.Comm

local DUNGEONS = {
    { "Ragefire Chasm", 13, 18 }, { "Wailing Caverns", 15, 25 }, { "The Deadmines", 15, 25 },
    { "Shadowfang Keep", 18, 26 }, { "Blackfathom Deeps", 20, 30 }, { "The Stockade", 22, 30 },
    { "Gnomeregan", 24, 34 }, { "Razorfen Kraul", 25, 35 }, { "Scarlet Monastery", 28, 40 },
    { "Razorfen Downs", 35, 45 }, { "Uldaman", 35, 47 }, { "Zul'Farrak", 42, 52 },
    { "Maraudon", 40, 52 }, { "Sunken Temple", 45, 55 }, { "Blackrock Depths", 52, 60 },
    { "Lower Blackrock Spire", 55, 60 }, { "Upper Blackrock Spire", 58, 60 }, { "Stratholme", 58, 60 },
    { "Scholomance", 58, 60 }, { "Dire Maul", 56, 60 },
    { "Inny / własny dungeon (opisz w notatce)", 1, 80 },
}
local NEED = { T = 1, H = 1, D = 3 }
local ROLE_NAME = { T = "Tank", H = "Healer", D = "DPS" }
local ROLE_COLOR = { T = "|cff6fa8ff", H = "|cff55ff55", D = "|cffff7777" }

local listings = {}      -- [lider] = { id, idx, min, max, have={T,H,D}, note, t }
local mine               -- własny listing
local mySignups = {}     -- [lider] = status ("pending","accepted","declined","full")
local nextId = 0

local function Counts(l)
    local c = { T = 0, H = 0, D = 0 }
    c[l.role] = 1
    for _, s in pairs(l.signups) do
        if s.status == "accepted" then c[s.role] = c[s.role] + 1 end
    end
    return c
end

local function Broadcast()
    if not mine then return end
    local c = Counts(mine)
    Comm:Send("LFG", "GUILD", nil, mine.id, mine.idx, mine.min, mine.max, c.T, c.H, c.D, FOZ.Clean(mine.note):sub(1, 60))
end

Comm:Register("LFG", function(sender, _, id, idx, mn, mx, t, h, d, note)
    idx = tonumber(idx)
    if not idx or not DUNGEONS[idx] then return end
    local isNew = listings[sender] == nil
    listings[sender] = {
        leader = sender, id = id, idx = idx, min = tonumber(mn) or 1, max = tonumber(mx) or 60,
        have = { T = tonumber(t) or 0, H = tonumber(h) or 0, D = tonumber(d) or 0 }, note = note or "", t = GetTime(),
    }
    if isNew then FOZ:Print(string.format("Nowa grupa: %s prowadzi %s (%d-%d). Zobacz zakładkę Dungeony.", FOZ:ColorName(sender), DUNGEONS[idx][1], tonumber(mn) or 0, tonumber(mx) or 0)) end
    FOZ:RefreshPanel("dungeons")
end)

Comm:Register("LFGX", function(sender)
    listings[sender] = nil
    FOZ:RefreshPanel("dungeons")
end)

Comm:Register("LFGQ", function()
    if mine then FOZ:After(1 + math.random() * 3, Broadcast) end
end)

-- zapis do mojej grupy (szept)
Comm:Register("LFGS", function(sender, _, id, role, level, classFile, note)
    if not mine or tostring(mine.id) ~= tostring(id) or not NEED[role] then return end
    local was = mine.signups[sender]
    mine.signups[sender] = {
        name = sender, role = role, level = tonumber(level) or 0, class = classFile, note = note or "",
        status = (was and was.status == "accepted") and "accepted" or "pending",
    }
    if not was then
        FOZ:Toast("Dungeon: nowy zapis", FOZ:ColorName(sender, classFile) .. " zapisał się jako " .. ROLE_NAME[role], 8959)
    end
    FOZ:RefreshPanel("dungeons")
end)

Comm:Register("LFGW", function(sender, _, id)
    if not mine or tostring(mine.id) ~= tostring(id) then return end
    if mine.signups[sender] then
        mine.signups[sender] = nil
        Broadcast()
        FOZ:RefreshPanel("dungeons")
    end
end)

Comm:Register("LFGR", function(sender, _, id, status)
    local l = listings[sender]
    local dn = l and DUNGEONS[l.idx] and DUNGEONS[l.idx][1] or "grupy"
    if status == "A" then
        mySignups[sender] = "accepted"
        FOZ:Toast("Zapis zaakceptowany", FOZ:ColorName(sender) .. " przyjął Cię do " .. dn .. ". Oczekuj zaproszenia do grupy.", 8959)
    elseif status == "D" then
        mySignups[sender] = "declined"
        FOZ:Toast("Zapis odrzucony", FOZ:ColorName(sender) .. " odrzucił Twój zapis (" .. dn .. ").")
    elseif status == "F" then
        mySignups[sender] = "full"
        FOZ:Toast("Brak miejsc", "Rola, którą wybrałeś, jest już zajęta w grupie " .. FOZ:ColorName(sender) .. ".")
    end
    FOZ:RefreshPanel("dungeons")
end)

FOZ:OnInit(function()
    C_Timer.NewTicker(15, function()
        local now, changed = GetTime(), false
        for k, l in pairs(listings) do
            if now - l.t > 120 then listings[k] = nil; changed = true end
        end
        if changed then FOZ:RefreshPanel("dungeons") end
    end)
    C_Timer.NewTicker(45, Broadcast)
    FOZ:After(12 + math.random() * 4, function() Comm:Send("LFGQ", "GUILD") end)
end)

local function CloseMine()
    if mine then
        Comm:Send("LFGX", "GUILD", nil, mine.id)
        mine = nil
    end
end
FOZ:On("PLAYER_LOGOUT", CloseMine)

local function MyClassFile()
    local _, c = UnitClass("player")
    return c
end

FOZ:RegisterPanel("dungeons", "Dungeony", 2, function(parent)
    local p = UI.NewPanel(parent)
    local selected, signupRole

    UI.Text(p, "Dostępne grupy gildii", "GameFontNormal"):SetPoint("TOPLEFT", 6, -4)
    local list = UI.List(p, 676, 6, 22, function(r)
        r.dn = UI.Text(r, ""); r.dn:SetPoint("LEFT", 4, 0); r.dn:SetWidth(150)
        r.lv = UI.Text(r, ""); r.lv:SetPoint("LEFT", 158, 0); r.lv:SetWidth(50)
        r.ld = UI.Text(r, ""); r.ld:SetPoint("LEFT", 212, 0); r.ld:SetWidth(90)
        r.sl = UI.Text(r, ""); r.sl:SetPoint("LEFT", 306, 0); r.sl:SetWidth(120)
        r.nt = UI.Text(r, ""); r.nt:SetPoint("LEFT", 430, 0); r.nt:SetWidth(206)
        r:SetScript("OnClick", function(s) selected = s.item; p.list:Select(s.item); p:Refresh() end)
    end, function(r, l)
        local d = DUNGEONS[l.idx]
        r.dn:SetText(d[1])
        r.lv:SetText(l.min .. "-" .. l.max)
        r.ld:SetText(FOZ:ColorName(l.leader))
        r.sl:SetText(string.format("%sT %d/1|r %sH %d/1|r %sD %d/3|r", ROLE_COLOR.T, l.have.T, ROLE_COLOR.H, l.have.H, ROLE_COLOR.D, l.have.D))
        r.nt:SetText("|cffcccccc" .. l.note .. "|r")
    end)
    list:SetPoint("TOPLEFT", 4, -22)
    p.list = list

    -- zapis
    local su = UI.Frame(p, 676, 30, UI.C.panel, { 0.4, 0.33, 0, 1 })
    su:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 0, -4)
    local suText = UI.Text(su, "Wybierz grupę z listy, aby się zapisać.")
    suText:SetPoint("LEFT", 8, 0)
    local suNote = UI.EditBox(su, 130, 20, 40)
    suNote:SetPoint("RIGHT", -8, 0)
    local roleBtns = {}
    local function signup(role)
        if not selected then return end
        signupRole = role
        Comm:Send("LFGS", "WHISPER", selected.leader, selected.id, role, UnitLevel("player"), MyClassFile(), FOZ.Clean(suNote:GetText()):sub(1, 30))
        mySignups[selected.leader] = "pending"
        FOZ:Print("Zapisano do grupy " .. selected.leader .. " jako " .. ROLE_NAME[role] .. ".")
        p:Refresh()
    end
    local order = { "T", "H", "D" }
    local anchor
    for i, role in ipairs(order) do
        local b = UI.Button(su, ROLE_NAME[role], 64, 22, function() signup(role) end)
        if anchor then b:SetPoint("LEFT", anchor, "RIGHT", 4, 0) else b:SetPoint("RIGHT", suNote, "LEFT", -230, 0) end
        anchor = b
        roleBtns[role] = b
    end
    local wd = UI.Button(su, "Wycofaj", 64, 22, function()
        if selected then
            Comm:Send("LFGW", "WHISPER", selected.leader, selected.id)
            mySignups[selected.leader] = nil
            p:Refresh()
        end
    end)
    wd:SetPoint("LEFT", anchor, "RIGHT", 4, 0)
    p.su = su

    ----------------------------------------------------------------
    -- Moja grupa
    ----------------------------------------------------------------
    local mb = UI.Frame(p, 676, 222, UI.C.panel, { 0.4, 0.33, 0, 1 })
    mb:SetPoint("TOPLEFT", su, "BOTTOMLEFT", 0, -6)
    local mbTitle = UI.Text(mb, "Moja grupa", "GameFontNormal")
    mbTitle:SetPoint("TOPLEFT", 8, -6)

    -- formularz tworzenia
    local form = CreateFrame("Frame", nil, mb)
    form:SetAllPoints()
    local fIdx, fRole = 1, "D"
    local fdd = UI.Dropdown(form, 180, function()
        local t = {}
        for i, d in ipairs(DUNGEONS) do t[#t + 1] = { text = string.format("%s (%d-%d)", d[1], d[2], d[3]), value = i } end
        return t
    end, function(v) fIdx = v; form.min:SetText(DUNGEONS[v][2]); form.max:SetText(DUNGEONS[v][3]) end)
    fdd:SetPoint("TOPLEFT", 0, -34)
    fdd:Select(1, string.format("%s (%d-%d)", DUNGEONS[1][1], DUNGEONS[1][2], DUNGEONS[1][3]))
    UI.Text(form, "Poziom od/do:"):SetPoint("TOPLEFT", 8, -70)
    form.min = UI.EditBox(form, 40, 22, 2); form.min:SetPoint("TOPLEFT", 90, -66); form.min:SetText(DUNGEONS[1][2])
    form.max = UI.EditBox(form, 40, 22, 2); form.max:SetPoint("LEFT", form.min, "RIGHT", 6, 0); form.max:SetText(DUNGEONS[1][3])
    UI.Text(form, "Notatka:"):SetPoint("TOPLEFT", 8, -100)
    form.note = UI.EditBox(form, 300, 22, 60); form.note:SetPoint("TOPLEFT", 90, -96)
    UI.Text(form, "Twoja rola:"):SetPoint("TOPLEFT", 8, -130)
    local rb = {}
    local function paintRoles()
        for r, b in pairs(rb) do
            local c = (r == fRole) and UI.C.gold or UI.C.dim
            b:SetBackdropBorderColor(c[1], c[2], c[3], 1)
        end
    end
    for i, r in ipairs(order) do
        rb[r] = UI.Button(form, ROLE_NAME[r], 70, 22, function() fRole = r; paintRoles() end)
        rb[r]:SetPoint("TOPLEFT", 90 + (i - 1) * 74, -126)
    end
    paintRoles()
    local create = UI.Button(form, "Utwórz listing grupy", 170, 26, function()
        local mn = tonumber(form.min:GetText()) or DUNGEONS[fIdx][2]
        local mx = tonumber(form.max:GetText()) or DUNGEONS[fIdx][3]
        nextId = nextId + 1
        mine = { id = time() % 100000 * 10 + nextId % 10, idx = fIdx, min = mn, max = mx, note = form.note:GetText(), role = fRole, signups = {} }
        Broadcast()
        p:Refresh()
    end)
    create:SetPoint("TOPLEFT", 90, -164)
    local hintF = UI.Text(form, "Grupa: 1 Tank, 1 Healer, 3 DPS. Zapisy trafiają do Ciebie jako szept addonu.", "GameFontDisableSmall")
    hintF:SetPoint("TOPLEFT", 8, -198)

    -- zarządzanie
    local manage = CreateFrame("Frame", nil, mb)
    manage:SetAllPoints()
    local mInfo = UI.Text(manage, "")
    mInfo:SetPoint("TOPLEFT", 8, -28)
    local signList = UI.List(manage, 660, 6, 24, function(r)
        r.n = UI.Text(r, ""); r.n:SetPoint("LEFT", 4, 0); r.n:SetWidth(100)
        r.ro = UI.Text(r, ""); r.ro:SetPoint("LEFT", 108, 0); r.ro:SetWidth(60)
        r.lv = UI.Text(r, ""); r.lv:SetPoint("LEFT", 170, 0); r.lv:SetWidth(40)
        r.st = UI.Text(r, ""); r.st:SetPoint("LEFT", 212, 0); r.st:SetWidth(90)
        r.nt = UI.Text(r, ""); r.nt:SetPoint("LEFT", 304, 0); r.nt:SetWidth(120)
        r.ac = UI.Button(r, "Akceptuj", 64, 20, function(b)
            local s = b:GetParent().item
            if not s or not mine then return end
            local c = Counts(mine)
            if c[s.role] >= NEED[s.role] then
                Comm:Send("LFGR", "WHISPER", s.name, mine.id, "F")
                FOZ:Print("Brak wolnych miejsc dla roli " .. ROLE_NAME[s.role] .. ".")
                return
            end
            s.status = "accepted"
            Comm:Send("LFGR", "WHISPER", s.name, mine.id, "A")
            Broadcast()
            p:Refresh()
        end)
        r.ac:SetPoint("RIGHT", -148, 0)
        r.de = UI.Button(r, "Odrzuć", 56, 20, function(b)
            local s = b:GetParent().item
            if not s or not mine then return end
            mine.signups[s.name] = nil
            Comm:Send("LFGR", "WHISPER", s.name, mine.id, "D")
            Broadcast()
            p:Refresh()
        end)
        r.de:SetPoint("RIGHT", -88, 0)
        r.iv = UI.Button(r, "Zaproś", 56, 20, function(b)
            local s = b:GetParent().item
            if s then
                local f = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
                f(s.name)
            end
        end)
        r.iv:SetPoint("RIGHT", -28, 0)
    end, function(r, s)
        r.n:SetText(FOZ:ColorName(s.name, s.class))
        r.ro:SetText(ROLE_COLOR[s.role] .. ROLE_NAME[s.role] .. "|r")
        r.lv:SetText(s.level)
        r.st:SetText(s.status == "accepted" and "|cff55ff55przyjęty|r" or "|cffffff99oczekuje|r")
        r.nt:SetText("|cffcccccc" .. s.note .. "|r")
    end)
    signList:SetPoint("TOPLEFT", 6, -46)
    local close = UI.Button(manage, "Zamknij listing", 120, 22, function() CloseMine(); p:Refresh() end)
    close:SetPoint("TOPRIGHT", -8, -4)
    local resend = UI.Button(manage, "Odśwież ogłoszenie", 130, 22, function() Broadcast() end)
    resend:SetPoint("RIGHT", close, "LEFT", -6, 0)

    function p:Refresh()
        local data = {}
        for _, l in pairs(listings) do data[#data + 1] = l end
        table.sort(data, function(a, b) return a.leader < b.leader end)
        list:SetData(data)
        if selected then
            selected = listings[selected.leader]
            list.selected = selected
        end
        if selected then
            local st = mySignups[selected.leader]
            local stText = st == "accepted" and " |cff55ff55(zaakceptowany)|r" or st == "pending" and " |cffffff99(oczekuje)|r" or st == "declined" and " |cffff5555(odrzucony)|r" or st == "full" and " |cffff5555(brak miejsc)|r" or ""
            suText:SetText("Zapisz się do " .. FOZ:ColorName(selected.leader) .. ":" .. stText)
        else
            suText:SetText("Wybierz grupę z listy, aby się zapisać.")
        end
        for _, b in pairs(roleBtns) do b:SetOn(selected ~= nil) end
        form:SetShown(mine == nil)
        manage:SetShown(mine ~= nil)
        if mine then
            local c = Counts(mine)
            mbTitle:SetText("Moja grupa: " .. DUNGEONS[mine.idx][1])
            mInfo:SetText(string.format("Poziom %d-%d   %sTank %d/1|r  %sHealer %d/1|r  %sDPS %d/3|r   |cff888888Ty: %s|r",
                mine.min, mine.max, ROLE_COLOR.T, c.T, ROLE_COLOR.H, c.H, ROLE_COLOR.D, c.D, ROLE_NAME[mine.role]))
            local rows = {}
            for _, s in pairs(mine.signups) do rows[#rows + 1] = s end
            table.sort(rows, function(a, b) return a.name < b.name end)
            signList:SetData(rows)
        else
            mbTitle:SetText("Utwórz własną grupę")
        end
    end
    return p
end)
