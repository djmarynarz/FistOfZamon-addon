-- Fist of Zamon :: Wydarzenia i kalendarz gildii
local ADDON, FOZ = ...
local UI, Comm = FOZ.UI, FOZ.Comm

local STATUS_NAME = { Y = "Zapisani", M = "Może", N = "Nieobecni" }
local STATUS_COLOR = { Y = "|cff55ff55", M = "|cffffff99", N = "|cffff7777" }
local syncing = true

local function Events() return FOZ.db.events end
local function Seen() FOZ.cdb.seenEvents = FOZ.cdb.seenEvents or {}; return FOZ.cdb.seenEvents end

-- Informacja o nowym wydarzeniu: wpis w czacie gildii (okno addonu) + w czacie gry.
local function AnnounceEvent(ev)
    local line = string.format("|cffffd100[%s]|r %s: |cffffe680%s|r - %s", FOZ.T("Wydarzenie"), ev.creator, ev.title, date("%d.%m.%Y %H:%M", ev.time))
    if FOZ.ChatLine then FOZ.ChatLine("|cff888888" .. date("%d.%m %H:%M") .. "|r " .. line) end
    FOZ:Print(line)
end

-- Okno po zalogowaniu: wydarzenia dodane, gdy nie było Cię online.
local popup
local function ShowNewEvents()
    local list = {}
    for id, ev in pairs(Events()) do
        if not ev.del and ev.time > time() and not Seen()[id] and ev.creator ~= FOZ.player and Visible(ev) then list[#list + 1] = ev end
    end
    if #list == 0 then return end
    table.sort(list, function(a, b) return a.time < b.time end)
    if FOZ.db.settings.eventPopup == false then
        for _, ev in ipairs(list) do Seen()[ev.id] = true; AnnounceEvent(ev) end   -- bez okna: tylko wpisy w czacie
        return
    end
    if not popup then
        local f = UI.Frame(UIParent, 420, 200, UI.C.bg, nil, "FOZNewEventsFrame")
        f:SetPoint("CENTER", 0, 120)
        f:SetFrameStrata("DIALOG")
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        tinsert(UISpecialFrames, "FOZNewEventsFrame")
        f.title = FOZ.WrapFs(f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"))
        f.title:SetPoint("TOP", 0, -20)
        f.title:SetText("Nowe wydarzenia gildii")
        local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
        close:SetScript("OnClick", function() f:Hide() end)
        f.body = FOZ.WrapFs(f:CreateFontString(nil, "OVERLAY", "GameFontHighlight"))
        f.body:SetPoint("TOPLEFT", 24, -52)
        f.body:SetWidth(372)
        f.body:SetJustifyH("LEFT")
        f.body:SetJustifyV("TOP")
        f.body:SetSpacing(4)
        f.open = UI.Button(f, "Otwórz wydarzenia", 150, 24, function() f:Hide(); UI:Open("events") end)
        f.open:SetPoint("BOTTOMLEFT", 24, 18)
        f.ok = UI.Button(f, "Zamknij", 100, 24, function() f:Hide() end)
        f.ok:SetPoint("BOTTOMRIGHT", -24, 18)
        popup = f
    end
    local out = {}
    for i, ev in ipairs(list) do
        Seen()[ev.id] = true
        if i <= 6 then
            out[#out + 1] = string.format("|cffffd100%s|r  %s  |cff999999(%s)|r", date("%d.%m %H:%M", ev.time), ev.title, ev.creator)
        end
        AnnounceEvent(ev)
    end
    if #list > 6 then out[#out + 1] = string.format("|cff999999+ %d ...|r", #list - 6) end
    popup.body:SetText(table.concat(out, "\n"))
    popup:SetHeight(110 + #out * 20)
    popup:Show()
end

-- Prywatne wydarzenia: ev.inv = lista zaproszonych osób (nil = cała gildia)
local function IsInvited(ev, name)
    if not ev.inv then return true end
    if ev.creator == name then return true end
    for _, n in ipairs(ev.inv) do if n == name then return true end end
    return false
end
local function Visible(ev) return IsInvited(ev, FOZ.player) end
local function Online(n) local m = FOZ.roster and FOZ.roster[n]; return m and m.online end
-- adresaci wiadomości o prywatnym wydarzeniu (bez siebie); nil = cała gildia
local function Targets(ev)
    if not ev.inv then return nil end
    local t, seen = {}, { [FOZ.player] = true }
    for _, n in ipairs(ev.inv) do if not seen[n] then seen[n] = true; t[#t + 1] = n end end
    if not seen[ev.creator] then t[#t + 1] = ev.creator end
    return t
end
local function SendSmall(ev, typ, ...)
    local t = Targets(ev)
    if not t then Comm:Send(typ, "GUILD", nil, ...); return end
    for _, n in ipairs(t) do if Online(n) then Comm:Send(typ, "WHISPER", n, ...) end end
end

local function Encode(ev)
    return table.concat({ ev.id, ev.rev, ev.del and 1 or 0, ev.time, ev.creator, FOZ.Clean(ev.title), FOZ.Clean(ev.desc), ev.kind or 4, ev.inv and table.concat(ev.inv, ";") or "" }, "^")
end

local function SendEvent(ev, only)
    local payload = Encode(ev)
    local t = only or Targets(ev)
    if not t then Comm:SendBig("EVT", "GUILD", nil, payload); return end
    for _, n in ipairs(t) do if Online(n) then Comm:SendBig("EVT", "WHISPER", n, payload) end end
end

local function MergeEvent(payload, sender)
    local id, rev, del, t, creator, title, desc, kind, inv = strsplit("^", payload)
    rev, t = tonumber(rev), tonumber(t)
    if not id or not rev or not t then return end
    -- twórca wydarzenia musi mieć prawo tworzenia wydarzeń (gdy skład jest znany)
    if next(FOZ.roster) and not FOZ:HasPerm("eventRank", creator) and not FOZ:IsOfficer(creator) then return end
    local ev = Events()[id]
    if ev and ev.rev >= rev then return end
    local invList
    if inv and inv ~= "" then
        invList = {}
        for n in inv:gmatch("[^;]+") do invList[#invList + 1] = n end
    end
    -- prywatne wydarzenie: przyjmij tylko jeśli jesteś zaproszony (anulowanie znanego wydarzenia zawsze)
    if invList and del ~= "1" and creator ~= FOZ.player then
        local mine = false
        for _, n in ipairs(invList) do if n == FOZ.player then mine = true end end
        if not mine then return end
    end
    if del == "1" and not ev then return end
    local isNew = ev == nil
    ev = ev or { id = id, signups = {} }
    ev.inv = invList
    ev.rev, ev.del, ev.time, ev.creator, ev.title, ev.desc = rev, del == "1", t, creator, title or "", desc or ""
    ev.kind = tonumber(kind) or 4
    Events()[id] = ev
    if isNew and not ev.del and not syncing and t > time() and creator ~= FOZ.player then
        Seen()[id] = true
        AnnounceEvent(ev)
        FOZ:Toast("Nowe wydarzenie", string.format("%s — %s", ev.title, date("%d.%m %H:%M", ev.time)), 8959)
    end
    FOZ:RefreshPanel("events")
end

Comm:Register("EVT", function(sender, _, payload) MergeEvent(payload, sender) end)

local function ValidRole(r) return (r == "T" or r == "H" or r == "D") and r or nil end

Comm:Register("EVS", function(sender, _, id, status, role)
    local ev = Events()[id]
    if not ev then return end
    if ev.inv and not IsInvited(ev, sender) then return end
    ev.signups[sender] = (status ~= "-") and status or nil
    ev.roles = ev.roles or {}
    ev.roles[sender] = (status ~= "-") and ValidRole(role) or nil
    FOZ:RefreshPanel("events")
end)

Comm:Register("EVA", function(sender, _, payload)
    local id, list = (payload or ""):match("^(.-)%^(.*)$")
    local ev = id and Events()[id]
    if not ev then return end
    if ev.inv and not IsInvited(ev, sender) then return end
    for entry in list:gmatch("[^;]+") do
        local n, s, r = entry:match("^(.-):(%u):?(%u?)$")
        if n and STATUS_NAME[s] then
            ev.signups[n] = s
            ev.roles = ev.roles or {}
            ev.roles[n] = ValidRole(r)
        end
    end
    FOZ:RefreshPanel("events")
end)

-- Synchronizacja dla nowo zalogowanych graczy
FOZ:RegisterSyncProvider(function()
    local sent = 0
    for _, ev in pairs(Events()) do
        if sent >= 12 then break end
        if ev.time > time() - 86400 and not ev.inv then
            SendEvent(ev)
            local t = {}
            for n, s in pairs(ev.signups) do t[#t + 1] = n .. ":" .. s .. ((ev.roles and ev.roles[n]) and (":" .. ev.roles[n]) or "") end
            if #t > 0 then Comm:SendBig("EVA", "GUILD", nil, ev.id .. "^" .. table.concat(t, ";")) end
            sent = sent + 1
        end
    end
end)

-- Prywatne wydarzenia: przy prośbie o synchronizację (SYNQ) wyślij je szeptem osobie zaproszonej
FOZ.syncRequestHooks = FOZ.syncRequestHooks or {}
local lastPriv = {}
table.insert(FOZ.syncRequestHooks, function(requester)
    if lastPriv[requester] and GetTime() - lastPriv[requester] < 300 then return end
    lastPriv[requester] = GetTime()
    for _, ev in pairs(Events()) do
        if ev.inv and not ev.del and ev.time > time() - 86400 and IsInvited(ev, FOZ.player) and IsInvited(ev, requester) and requester ~= FOZ.player then
            -- twórca odpowiada zawsze, zaproszeni - co trzeci (żeby nie zalewać wiadomościami)
            if ev.creator == FOZ.player or math.random(3) == 1 then
                FOZ:After(2 + math.random() * 6, function()
                    SendEvent(ev, { requester })
                    local t = {}
                    for n, st in pairs(ev.signups) do t[#t + 1] = n .. ":" .. st .. ((ev.roles and ev.roles[n]) and (":" .. ev.roles[n]) or "") end
                    if #t > 0 and Online(requester) then Comm:SendBig("EVA", "WHISPER", requester, ev.id .. "^" .. table.concat(t, ";")) end
                end)
            end
        end
    end
end)

-- rola, w jakiej zapisujesz się na wydarzenia (domyślnie z Ustawień / specjalizacji, inaczej DPS)
local function EventRole()
    return ValidRole(FOZ.cdb.eventRole) or FOZ:MyRole() or "D"
end

local function SetSignup(ev, status)
    local role = (status == "Y" or status == "M") and EventRole() or nil
    if status == "-" then ev.signups[FOZ.player] = nil else ev.signups[FOZ.player] = status end
    ev.roles = ev.roles or {}
    ev.roles[FOZ.player] = role
    SendSmall(ev, "EVS", ev.id, status, role or "")
    FOZ:RefreshPanel("events")
end

local KINDS = { { 0, "Rajd" }, { 1, "Dungeon" }, { 2, "PvP" }, { 3, "Spotkanie" }, { 4, "Inne" } }
local function KindName(k) for _, v in ipairs(KINDS) do if v[1] == k then return v[2] end end return "Inne" end

-- Dodaje wydarzenie do kalendarza gry (wydarzenie gildii z zapisami; gdy to niemożliwe - wydarzenie własne).
local function AddToGameCalendar(ev)
    local Cal = C_Calendar
    if not (Cal and Cal.AddEvent and Cal.EventSetTitle) then return false, "kalendarz gry niedostępny" end
    local d = date("*t", ev.time)
    local function try(create)
        if not Cal[create] then return false end
        pcall(Cal.OpenCalendar)
        pcall(Cal.SetAbsMonth, d.month, d.year)
        local ok, err = pcall(function()
            Cal[create]()
            Cal.EventSetTitle(ev.title)
            if Cal.EventSetDescription then Cal.EventSetDescription(ev.desc ~= "" and ev.desc or ev.title) end
            if Cal.EventSetType then Cal.EventSetType(ev.kind or 4) end
            Cal.EventSetDate(d.month, d.day, d.year)
            Cal.EventSetTime(d.hour, d.min)
            if ev.inv and Cal.EventInvite then
                for _, n in ipairs(ev.inv) do pcall(Cal.EventInvite, n) end
            end
            Cal.AddEvent()
        end)
        if not ok then pcall(Cal.CloseEvent) end
        return ok, err
    end
    local ok, err
    if not ev.inv then
        ok, err = try("CreateGuildSignUpEvent")
        if ok then return true, "wydarzenie gildii" end
    end
    ok, err = try("CreatePlayerEvent")
    if ok then return true, ev.inv and "wydarzenie prywatne z zaproszeniami" or "wydarzenie własne" end
    return false, tostring(err or "błąd API kalendarza")
end

-- Szuka wpisu w kalendarzu gry (po tytule i godzinie) i otwiera go do edycji/usunięcia.
local function OpenInGame(title, t)
    local Cal = C_Calendar
    if not (Cal and Cal.OpenEvent and Cal.GetNumDayEvents and Cal.GetDayEvent) then return nil end
    local d = date("*t", t)
    pcall(Cal.OpenCalendar)
    pcall(Cal.SetAbsMonth, d.month, d.year)
    local n = Cal.GetNumDayEvents(0, d.day) or 0
    for i = 1, n do
        local info = Cal.GetDayEvent(0, d.day, i)
        local st = info and info.startTime
        if info and info.title == title and st and st.hour == d.hour and st.minute == d.min then
            Cal.OpenEvent(0, d.day, i)
            return d
        end
    end
    return nil
end

local function DeleteInGame(ev)
    local ok, res = pcall(function()
        if not OpenInGame(ev.title, ev.time) then return false end
        C_Calendar.RemoveEvent()
        return true
    end)
    pcall(C_Calendar.CloseEvent)
    return ok and res
end

local function UpdateInGame(ev, oldTitle, oldTime)
    local ok, res = pcall(function()
        if not OpenInGame(oldTitle, oldTime) then return false end
        local Cal, d = C_Calendar, date("*t", ev.time)
        Cal.EventSetTitle(ev.title)
        if Cal.EventSetDescription then Cal.EventSetDescription(ev.desc ~= "" and ev.desc or ev.title) end
        if Cal.EventSetType then Cal.EventSetType(ev.kind or 4) end
        Cal.EventSetDate(d.month, d.day, d.year)
        Cal.EventSetTime(d.hour, d.min)
        Cal.UpdateEvent()
        return true
    end)
    pcall(C_Calendar.CloseEvent)
    return ok and res
end

local function Create(title, dateStr, timeStr, desc, existing, kind, calSync, inv)
    if not FOZ:HasPerm("eventRank") and not FOZ:IsOfficer() then FOZ:Print("Twoja ranga nie ma prawa tworzenia wydarzeń."); return false end
    local y, m, d = dateStr:match("^(%d+)-(%d+)-(%d+)$")
    local hh, mm = timeStr:match("^(%d+):(%d+)$")
    if not y then FOZ:Print("Zły format daty. Użyj RRRR-MM-DD, np. 2026-12-24."); return false end
    if not hh then FOZ:Print("Zły format godziny. Użyj GG:MM, np. 20:30."); return false end
    if tonumber(hh) > 23 or tonumber(mm) > 59 or tonumber(m) < 1 or tonumber(m) > 12 or tonumber(d) < 1 or tonumber(d) > 31 then
        FOZ:Print("Nieprawidłowa data lub godzina."); return false
    end
    if FOZ.Clean(title) == "" then FOZ:Print("Podaj tytuł wydarzenia."); return false end
    local t = time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = tonumber(hh), min = tonumber(mm), sec = 0 })
    if not t then FOZ:Print("Nieprawidłowa data."); return false end
    local isNew = existing == nil
    local oldTitle, oldTime = existing and existing.title, existing and existing.time
    local ev = existing or { id = tostring(time()) .. string.format("%03d", math.random(0, 999)), rev = 0, signups = {} }
    ev.rev = ev.rev + 1
    ev.time, ev.creator, ev.title, ev.desc, ev.del = t, FOZ.player, FOZ.Clean(title):sub(1, 50), FOZ.Clean(desc):sub(1, 150), false
    ev.kind = kind or ev.kind or 4
    local oldInv = ev.inv
    ev.inv = (inv and #inv > 0) and inv or nil
    Events()[ev.id] = ev
    -- osoby usunięte z listy zaproszonych dostają anulowanie wydarzenia
    if oldInv then
        local removed = {}
        for _, n in ipairs(oldInv) do
            local still = false
            for _, m in ipairs(ev.inv or {}) do if m == n then still = true end end
            if not still and n ~= FOZ.player then removed[#removed + 1] = n end
        end
        if #removed > 0 then
            local tomb = {}
            for k, v in pairs(ev) do tomb[k] = v end
            tomb.del, tomb.inv = true, oldInv
            SendEvent(tomb, removed)
        end
    end
    SendEvent(ev)
    SetSignup(ev, "Y")
    Seen()[ev.id] = true
    if isNew then AnnounceEvent(ev) end
    if calSync and isNew then
        local ok, info = AddToGameCalendar(ev)
        if ok then
            ev.inGameCalendar = true
            FOZ:Print("Dodano do kalendarza gry (" .. info .. ").")
        else
            FOZ:Print("|cffff9900Nie udało się dodać do kalendarza gry:|r " .. info .. " (wydarzenie jest w addonie).")
        end
    elseif calSync and not isNew then
        if UpdateInGame(ev, oldTitle, oldTime) then
            FOZ:Print("Zaktualizowano wpis w kalendarzu gry.")
        else
            FOZ:Print("|cffff9900Nie znaleziono wpisu w kalendarzu gry do zaktualizowania|r (zmień go ręcznie lub usuń i utwórz wydarzenie od nowa).")
        end
    end
    return true
end

-- Przypomnienia
local STAGES = { { 3600, "za godzinę" }, { 600, "za 10 minut" }, { 0, "właśnie się zaczyna!" } }
local function CheckReminders()
    local now = time()
    for id, ev in pairs(Events()) do
        local mineStatus = ev.signups[FOZ.player]
        if not ev.del and (mineStatus == "Y" or mineStatus == "M") then
            local left = ev.time - now
            for i, st in ipairs(STAGES) do
                local key = id .. ":" .. i
                if left <= st[1] and left > st[1] - 300 and not FOZ.cdb.reminded[key] then
                    FOZ.cdb.reminded[key] = true
                    FOZ:Toast("Przypomnienie: " .. ev.title, "Wydarzenie " .. st[2], 8959)
                    FOZ:Print("Przypomnienie: |cffffd100" .. ev.title .. "|r — " .. st[2])
                    break
                end
            end
        end
    end
    -- sprzątanie starych wydarzeń
    for id, ev in pairs(Events()) do
        if ev.time < now - 2 * 86400 then Events()[id] = nil end
    end
end

FOZ:OnInit(function()
    C_Timer.NewTicker(30, CheckReminders)
    FOZ:After(60, function() syncing = false end)
    FOZ:After(25, ShowNewEvents)
    FOZ:After(65, ShowNewEvents)
end)

----------------------------------------------------------------------
-- Panel
----------------------------------------------------------------------
FOZ:RegisterPanel("events", "Wydarzenia", 3, function(parent)
    local p = UI.NewPanel(parent)
    local selected

    UI.Text(p, "Nadchodzące wydarzenia (czas lokalny)", "GameFontNormal"):SetPoint("TOPLEFT", 6, -4)
    local list = UI.List(p, 300, 17, 24, function(r)
        r.dt = UI.Text(r, ""); r.dt:SetPoint("LEFT", 4, 0); r.dt:SetWidth(82)
        r.tt = UI.Text(r, ""); r.tt:SetPoint("LEFT", 90, 0); r.tt:SetWidth(180)
        r:SetScript("OnClick", function(s) selected = s.item; list:Select(s.item); p:ShowDetail() end)
    end, function(r, ev)
        r.dt:SetText("|cffffd100" .. date("%d.%m %H:%M", ev.time) .. "|r")
        local mine = ev.signups[FOZ.player]
        r.tt:SetText((mine == "Y" and "|cff55ff55+|r " or "") .. (ev.inv and "|cffff9900[P]|r " or "") .. ev.title)
    end)
    list:SetPoint("TOPLEFT", 4, -24)

    local newBtn = UI.Button(p, "Nowe wydarzenie", 140, 24, function() p.form:Show() end)
    newBtn:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 0, -8)
    p.newBtn = newBtn

    local d = UI.Frame(p, 368, 412, UI.C.panel, { 0.4, 0.33, 0, 1 })
    d:SetPoint("TOPLEFT", list, "TOPRIGHT", 6, 0)
    d.title = FOZ.WrapFs(d:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"))
    d.title:SetPoint("TOPLEFT", 10, -10)
    d.title:SetWidth(350)
    d.title:SetJustifyH("LEFT")
    d.meta = UI.Text(d, "")
    d.meta:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -6)
    d.meta:SetWidth(350)
    d.desc = UI.Text(d, "", "GameFontHighlight")
    d.desc:SetPoint("TOPLEFT", d.meta, "BOTTOMLEFT", 0, -10)
    d.desc:SetWidth(350)
    d.desc:SetJustifyV("TOP")
    d.signs = UI.Text(d, "")
    d.signs:SetPoint("TOPLEFT", 10, -170)
    d.signs:SetWidth(350)
    d.signs:SetJustifyV("TOP")
    d.signs:SetSpacing(2)
    local y = UI.Button(d, "Zapisz się", 100, 24, function() if selected then SetSignup(selected, "Y") end end)
    local m = UI.Button(d, "Może", 80, 24, function() if selected then SetSignup(selected, "M") end end)
    local n = UI.Button(d, "Nie będzie", 90, 24, function() if selected then SetSignup(selected, "N") end end)
    local w = UI.Button(d, "Wypisz", 70, 24, function() if selected then SetSignup(selected, "-") end end)
    local roleBtn
    local function RoleText() local r = EventRole(); return FOZ.T("Rola:") .. " " .. FOZ.ROLE_COLOR[r] .. FOZ.ROLE_NAME[r] .. "|r" end
    roleBtn = UI.Button(d, "", 120, 22, function()
        local order = { T = "H", H = "D", D = "T" }
        FOZ.cdb.eventRole = order[EventRole()]
        roleBtn.label:SetText(RoleText())
        local ev = selected
        if ev and (ev.signups[FOZ.player] == "Y" or ev.signups[FOZ.player] == "M") then SetSignup(ev, ev.signups[FOZ.player]) end
    end)
    roleBtn:SetPoint("BOTTOMRIGHT", -10, 42)
    d.roleBtn, d.roleText = roleBtn, RoleText
    y:SetPoint("BOTTOMLEFT", 10, 10); m:SetPoint("LEFT", y, "RIGHT", 4, 0)
    n:SetPoint("LEFT", m, "RIGHT", 4, 0); w:SetPoint("LEFT", n, "RIGHT", 4, 0)
    local edit = UI.Button(d, "Edytuj", 80, 22, function() if selected then p.form:Open(selected) end end)
    edit:SetPoint("BOTTOMLEFT", 10, 42)
    local del = UI.Button(d, "Usuń wydarzenie", 120, 22, function()
        if selected then
            UI.Confirm("Usunąć wydarzenie '" .. selected.title .. "'?", function()
                if selected.creator == FOZ.player and selected.inGameCalendar then
                    if DeleteInGame(selected) then
                        FOZ:Print("Usunięto wpis z kalendarza gry.")
                    else
                        FOZ:Print("|cffff9900Nie znaleziono wpisu w kalendarzu gry - usuń go ręcznie, jeśli istnieje.|r")
                    end
                end
                selected.del = true
                selected.rev = selected.rev + 1
                SendEvent(selected)
                selected = nil
                p:Refresh()
            end)
        end
    end)
    del:SetPoint("LEFT", edit, "RIGHT", 6, 0)
    d.btns = { y, m, n, w }
    d.edit, d.del = edit, del

    -- formularz tworzenia/edycji
    local f = UI.Frame(p, 380, 340, UI.C.bg)
    f:SetPoint("CENTER", 0, 20)
    f:SetFrameLevel(p:GetFrameLevel() + 20)
    f:EnableMouse(true)
    f:Hide()
    UI.Text(f, "Wydarzenie gildii", "GameFontNormalLarge"):SetPoint("TOPLEFT", 12, -10)
    UI.Text(f, "Tytuł:"):SetPoint("TOPLEFT", 12, -44)
    f.title = UI.EditBox(f, 250, 22, 50); f.title:SetPoint("TOPLEFT", 100, -40)
    UI.Text(f, "Data (RRRR-MM-DD):"):SetPoint("TOPLEFT", 12, -76)
    f.date = UI.EditBox(f, 110, 22, 10); f.date:SetPoint("TOPLEFT", 140, -72)
    UI.Text(f, "Godzina (GG:MM):"):SetPoint("TOPLEFT", 12, -106)
    f.time = UI.EditBox(f, 70, 22, 5); f.time:SetPoint("TOPLEFT", 140, -102)
    UI.Text(f, "Opis:"):SetPoint("TOPLEFT", 12, -136)
    f.desc = UI.EditBox(f, 250, 22, 150); f.desc:SetPoint("TOPLEFT", 100, -132)
    f.kind = 4
    UI.Text(f, "Typ:"):SetPoint("TOPLEFT", 12, -166)
    f.kindBtn = UI.Button(f, "Inne", 110, 22, function(b)
        local idx = 1
        for i, v in ipairs(KINDS) do if v[1] == f.kind then idx = i end end
        f.kind = KINDS[idx % #KINDS + 1][1]
        b:SetLabel(KindName(f.kind))
    end)
    f.kindBtn:SetPoint("TOPLEFT", 100, -162)
    f.invSel = {}
    UI.Text(f, "Zaproszeni:"):SetPoint("TOPLEFT", 12, -196)
    f.invBtn = UI.Button(f, "Wszyscy w gildii", 200, 22, function() p.picker:Open(f.invSel, function() f:UpdateInv() end) end)
    f.invBtn:SetPoint("TOPLEFT", 100, -192)
    function f:UpdateInv()
        local n = 0
        for _ in pairs(f.invSel) do n = n + 1 end
        f.invBtn:SetLabel(n == 0 and FOZ.T("Wszyscy w gildii") or (FOZ.T("Wybrane osoby") .. ": " .. n))
    end
    f.calBtn = UI.Toggle(f, "Dodaj do kalendarza gry", 250,
        function() return FOZ.db.settings.calSync ~= false end,
        function(v) FOZ.db.settings.calSync = v end)
    f.calBtn:SetPoint("TOPLEFT", 12, -226)
    local ok = UI.Button(f, "Zapisz", 100, 26, function()
        local inv = {}
        for n in pairs(f.invSel) do inv[#inv + 1] = n end
        table.sort(inv)
        if #inv > 25 then FOZ:Print(FOZ.T("Maksymalnie 25 zaproszonych osób.")); return end
        if Create(f.title:GetText(), f.date:GetText(), f.time:GetText(), f.desc:GetText(), f.editing, f.kind, FOZ.db.settings.calSync ~= false, inv) then
            f:Hide()
            p:Refresh()
        end
    end)
    ok:SetPoint("BOTTOMLEFT", 12, 12)
    local cancel = UI.Button(f, "Anuluj", 100, 26, function() f:Hide() end)
    cancel:SetPoint("LEFT", ok, "RIGHT", 8, 0)
    function f:Open(ev)
        f.editing = ev
        f.kind = ev and ev.kind or 4
        f.kindBtn:SetLabel(KindName(f.kind))
        f.calBtn.Paint()
        f.invSel = {}
        if ev and ev.inv then for _, n in ipairs(ev.inv) do f.invSel[n] = true end end
        f:UpdateInv()
        if ev then
            f.title:SetText(ev.title); f.date:SetText(date("%Y-%m-%d", ev.time)); f.time:SetText(date("%H:%M", ev.time)); f.desc:SetText(ev.desc)
        else
            f.title:SetText(""); f.date:SetText(date("%Y-%m-%d", time() + 86400)); f.time:SetText("20:00"); f.desc:SetText("")
        end
        f:Show()
    end
    newBtn:SetScript("OnClick", function(s) if s.on then f:Open(nil) end end)
    p.form = f

    -- wybór zaproszonych osób
    local pk = UI.Frame(p, 380, 420, UI.C.bg)
    pk:SetPoint("CENTER", 0, 10)
    pk:SetFrameLevel(f:GetFrameLevel() + 20)
    pk:EnableMouse(true)
    pk:Hide()
    UI.Text(pk, "Zaproś na wydarzenie", "GameFontNormalLarge"):SetPoint("TOPLEFT", 12, -10)
    local q = UI.EditBox(pk, 200, 22, 30)
    q:SetPoint("TOPLEFT", 12, -40)
    local cnt = UI.Text(pk, "", "GameFontDisableSmall")
    cnt:SetPoint("LEFT", q, "RIGHT", 10, 0)
    local plist = UI.List(pk, 356, 12, 24, function(r)
        r.t = UI.Text(r, ""); r.t:SetPoint("LEFT", 4, 0); r.t:SetWidth(250)
        r.k = UI.Text(r, ""); r.k:SetPoint("LEFT", 256, 0); r.k:SetWidth(80)
        r:SetScript("OnClick", function(sf)
            local it = sf.item
            if not it then return end
            if pk.sel[it.name] then pk.sel[it.name] = nil else pk.sel[it.name] = true end
            pk:Refresh()
        end)
    end, function(r, it)
        r.t:SetText((pk.sel[it.name] and "|cff55ff55[x]|r " or "|cff777777[ ]|r ") .. FOZ:ColorName(it.name))
        r.k:SetText(it.online and "|cff55ff55online|r" or "|cff777777offline|r")
    end)
    plist:SetPoint("TOPLEFT", 12, -70)
    function pk:Refresh()
        local rows, n, qs = {}, 0, (q:GetText() or ""):lower()
        for _ in pairs(pk.sel) do n = n + 1 end
        for _, e in ipairs(FOZ.rosterList) do
            if e.name ~= FOZ.player and (qs == "" or e.name:lower():find(qs, 1, true)) then
                rows[#rows + 1] = { name = e.name, online = e.online }
            end
        end
        table.sort(rows, function(a, b)
            if (a.online and 1 or 0) ~= (b.online and 1 or 0) then return a.online end
            return a.name < b.name
        end)
        plist:SetData(rows)
        cnt:SetText(FOZ.T("Wybrane osoby") .. ": " .. n)
    end
    q:SetScript("OnTextChanged", function() pk:Refresh() end)
    local clear = UI.Button(pk, "Wszyscy w gildii", 140, 24, function() pk.sel = {}; for k in pairs(pk.target) do pk.target[k] = nil end; pk:Refresh() end)
    clear:SetPoint("BOTTOMLEFT", 12, 12)
    local done = UI.Button(pk, "Gotowe", 100, 24, function() pk:Hide(); if pk.cb then pk.cb() end end)
    done:SetPoint("BOTTOMRIGHT", -12, 12)
    function pk:Open(target, cb)
        pk.target, pk.cb = target, cb
        pk.sel = target            -- edytujemy bezpośrednio zbiór formularza
        q:SetText("")
        pk:Refresh()
        pk:Show()
    end
    p.picker = pk

    function p:ShowDetail()
        local ev = selected
        if ev and Events()[ev.id] and not Events()[ev.id].del then
            d.title:SetText(ev.title)
            d.meta:SetText(string.format("%s   |cff999999%s · Organizator: %s%s|r", date("%d.%m.%Y, %H:%M", ev.time), KindName(ev.kind or 4), ev.creator, ev.inv and (" · " .. FOZ.T("prywatne")) or ""))
            d.desc:SetText(ev.desc ~= "" and ev.desc or "|cff999999(brak opisu)|r")
            local groups = { Y = {}, M = {}, N = {} }
            local cnt = { T = 0, H = 0, D = 0 }
            for name, s in pairs(ev.signups) do
                if groups[s] then
                    local r = ev.roles and ev.roles[name]
                    if r and s == "Y" then cnt[r] = cnt[r] + 1 end
                    table.insert(groups[s], FOZ:ColorName(name) .. (r and (" " .. FOZ.ROLE_COLOR[r] .. "(" .. FOZ.ROLE_NAME[r] .. ")|r") or ""))
                end
            end
            local lines = {}
            if ev.inv then lines[1] = "|cffff9900" .. FOZ.T("Zaproszeni") .. " (" .. #ev.inv .. "):|r " .. table.concat(ev.inv, ", ") end
            lines[#lines + 1] = string.format("%sTank %d|r  ·  %sHeal %d|r  ·  %sDPS %d|r", FOZ.ROLE_COLOR.T, cnt.T, FOZ.ROLE_COLOR.H, cnt.H, FOZ.ROLE_COLOR.D, cnt.D)
            for _, s in ipairs({ "Y", "M", "N" }) do
                table.sort(groups[s])
                lines[#lines + 1] = string.format("%s%s (%d):|r %s", STATUS_COLOR[s], STATUS_NAME[s], #groups[s], table.concat(groups[s], ", "))
            end
            d.signs:SetText(table.concat(lines, "\n\n"))
            for _, b in ipairs(d.btns) do b:Show() end
            d.roleBtn.label:SetText(d.roleText()); d.roleBtn:Show()
            local off = FOZ:IsOfficer() or FOZ:HasPerm("eventRank") or ev.creator == FOZ.player
            d.edit:SetShown(off); d.del:SetShown(off)
        else
            d.title:SetText("")
            d.meta:SetText("")
            d.desc:SetText("|cff999999Wybierz wydarzenie z listy.|r")
            d.signs:SetText("")
            for _, b in ipairs(d.btns) do b:Hide() end
            d.roleBtn:Hide()
            d.edit:Hide(); d.del:Hide()
        end
    end

    function p:Refresh()
        local rows = {}
        for _, ev in pairs(Events()) do
            if not ev.del and ev.time > time() - 6 * 3600 and Visible(ev) then rows[#rows + 1] = ev end
        end
        table.sort(rows, function(a, b) return a.time < b.time end)
        if selected then selected = Events()[selected.id]; list.selected = selected end
        if not selected and rows[1] then selected = rows[1]; list.selected = selected end
        list:SetData(rows)
        newBtn:SetShown(FOZ:HasPerm("eventRank") or FOZ:IsOfficer())
        p:ShowDetail()
    end
    return p
end)
