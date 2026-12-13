-- Fist of Zamon :: Rekrutacja (tylko dla uprawnionych rang; dane synchronizowane kanałem oficerskim)
local ADDON, FOZ = ...
local UI, Comm = FOZ.UI, FOZ.Comm

local STATUS = { new = "Nowy", invited = "Zaproszony", accepted = "Przyjęty", declined = "Odrzucony" }
local STATUS_COLOR = { new = "|cffffff99", invited = "|cff99ccff", accepted = "|cff55ff55", declined = "|cffff7777" }
local ORDER = { "new", "invited", "accepted", "declined" }

local function clean(s) return (FOZ.Clean(s):gsub("[;:]", " ")) end

local function Broadcast(r)
    Comm:Send("RCT", "OFFICER", nil, r.name, r.status, r.rev, r.by, clean(r.note):sub(1, 80))
end

local function Merge(name, status, rev, by, note)
    rev = tonumber(rev) or 0
    local cur = FOZ.db.recruits[name]
    if cur and cur.rev >= rev then return end
    if status == "deleted" then FOZ.db.recruits[name] = nil
    else FOZ.db.recruits[name] = { name = name, status = status, rev = rev, by = by, note = note or "" } end
    FOZ:RefreshPanel("recruit")
end

Comm:Register("RCT", function(sender, channel, name, status, rev, by, note)
    if channel ~= "OFFICER" or not FOZ:IsOfficer() then return end
    Merge(name, status, rev, by, note)
end)

Comm:Register("RCQ", function(sender, channel)
    if channel ~= "OFFICER" or not FOZ:IsOfficer() then return end
    FOZ:After(2 + math.random() * 5, function()
        local t = {}
        for _, r in pairs(FOZ.db.recruits) do
            t[#t + 1] = table.concat({ r.name, r.status, r.rev, r.by or "", clean(r.note):sub(1, 80) }, ":")
        end
        if #t > 0 then Comm:SendBig("RCA", "OFFICER", nil, table.concat(t, ";")) end
    end)
end)

Comm:Register("RCA", function(_, channel, payload)
    if channel ~= "OFFICER" or not FOZ:IsOfficer() then return end
    for entry in (payload or ""):gmatch("[^;]+") do
        local name, status, rev, by, note = strsplit(":", entry)
        if name and status then Merge(name, status, rev, by, note) end
    end
end)

FOZ:OnInit(function()
    FOZ:After(25, function()
        if FOZ:IsOfficer() then Comm:Send("RCQ", "OFFICER") end
    end)
end)

local function GuildInvite(name)
    local f = (C_GuildInfo and C_GuildInfo.Invite) or GuildInvite
    if f then f(name) end
end

FOZ:RegisterPanel("recruit", "Rekrutacja", 9, function(parent)
    local p = UI.NewPanel(parent)
    local selected

    UI.Text(p, "Kandydaci", "GameFontNormal"):SetPoint("TOPLEFT", 6, -4)
    local list = UI.List(p, 330, 12, 22, function(r)
        r.n = UI.Text(r, ""); r.n:SetPoint("LEFT", 4, 0); r.n:SetWidth(100)
        r.s = UI.Text(r, ""); r.s:SetPoint("LEFT", 106, 0); r.s:SetWidth(80)
        r.t = UI.Text(r, ""); r.t:SetPoint("LEFT", 190, 0); r.t:SetWidth(130)
        r:SetScript("OnClick", function(s)
            selected = s.item
            list:Select(s.item)
            p.name:SetText(s.item.name)
            p.note:SetText(s.item.note or "")
        end)
    end, function(r, e)
        r.n:SetText(e.name)
        r.s:SetText((STATUS_COLOR[e.status] or "") .. (STATUS[e.status] or e.status) .. "|r")
        r.t:SetText("|cffcccccc" .. (e.note or "") .. "|r")
    end)
    list:SetPoint("TOPLEFT", 4, -24)

    local f = UI.Frame(p, 336, 290, UI.C.panel, { 0.4, 0.33, 0, 1 })
    f:SetPoint("TOPLEFT", list, "TOPRIGHT", 6, 0)
    UI.Text(f, "Imię:"):SetPoint("TOPLEFT", 10, -16)
    p.name = UI.EditBox(f, 180, 22, 12); p.name:SetPoint("TOPLEFT", 60, -12)
    UI.Text(f, "Notatka:"):SetPoint("TOPLEFT", 10, -46)
    p.note = UI.EditBox(f, 260, 22, 80); p.note:SetPoint("TOPLEFT", 60, -42)

    local function save(status)
        local name = FOZ.Short(FOZ.Clean(p.name:GetText())):sub(1, 12)
        if name == "" then return end
        local cur = FOZ.db.recruits[name]
        local r = { name = name, status = status or (cur and cur.status) or "new", rev = (cur and cur.rev or 0) + 1, by = FOZ.player, note = p.note:GetText() }
        FOZ.db.recruits[name] = r
        Broadcast(r)
        p:Refresh()
    end
    local add = UI.Button(f, "Dodaj / zapisz", 104, 24, function() save() end)
    add:SetPoint("TOPLEFT", 10, -78)
    local rem = UI.Button(f, "Usuń", 60, 24, function()
        local name = FOZ.Short(FOZ.Clean(p.name:GetText()))
        local cur = FOZ.db.recruits[name]
        if cur then
            cur.status, cur.rev = "deleted", cur.rev + 1
            Broadcast(cur)
            FOZ.db.recruits[name] = nil
            p:Refresh()
        end
    end)
    rem:SetPoint("LEFT", add, "RIGHT", 5, 0)
    local inv = UI.Button(f, "Zaproś do gildii", 112, 24, function()
        local name = FOZ.Short(FOZ.Clean(p.name:GetText()))
        if name ~= "" then GuildInvite(name); save("invited") end
    end)
    inv:SetPoint("LEFT", rem, "RIGHT", 5, 0)

    UI.Text(f, "Status:"):SetPoint("TOPLEFT", 10, -118)
    local prev
    for _, st in ipairs(ORDER) do
        local b = UI.Button(f, STATUS[st], 70, 22, function() save(st) end)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 3, 0) else b:SetPoint("TOPLEFT", 10, -136) end
        prev = b
    end

    UI.Text(f, "Wiadomość rekrutacyjna:", "GameFontNormalSmall"):SetPoint("TOPLEFT", 10, -172)
    p.msg = UI.EditBox(f, 300, 22, 250); p.msg:SetPoint("TOPLEFT", 10, -190)
    p.msg:SetText(FOZ.cdb.recruitMsg or "")
    p.msg:SetScript("OnTextChanged", function(s) FOZ.cdb.recruitMsg = s:GetText() end)
    local chan = 0
    local dd = UI.Dropdown(f, 130, function()
        local t = {}
        local list = { GetChannelList() }
        for i = 1, #list, 3 do
            if list[i] and list[i + 1] then t[#t + 1] = { text = list[i] .. ". " .. list[i + 1], value = list[i] } end
        end
        return t
    end, function(v) chan = v end)
    dd:SetPoint("TOPLEFT", -6, -216)
    dd:Select(0, "Wybierz kanał")
    local send = UI.Button(f, "Wyślij na kanał", 120, 24, function()
        if chan and chan > 0 and p.msg:GetText() ~= "" then
            FOZ.SendChat(p.msg:GetText(), "CHANNEL", nil, chan)
        else
            FOZ:Print("Wybierz kanał, na który wysłać wiadomość.")
        end
    end)
    send:SetPoint("LEFT", dd, "RIGHT", -4, 2)
    UI.Text(f, "Wysyłanie wymaga Twojego kliknięcia (ograniczenie gry).", "GameFontDisableSmall"):SetPoint("TOPLEFT", 10, -256)

    local hint = UI.Text(p, "Dane kandydatów synchronizują się tylko między oficerami (kanał oficerski).", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 2, -8)

    function p:Refresh()
        local rows = {}
        for _, r in pairs(FOZ.db.recruits) do rows[#rows + 1] = r end
        table.sort(rows, function(a, b) return a.name < b.name end)
        list:SetData(rows)
    end
    return p
end, function() return FOZ:IsOfficer() end)
