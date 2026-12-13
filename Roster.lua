-- Fist of Zamon :: Skład gildii + narzędzia oficerskie
local ADDON, FOZ = ...
local UI = FOZ.UI
local C = UI.C

FOZ.roster, FOZ.rosterList, FOZ.ranks = {}, {}, {}
FOZ.rosterOnline, FOZ.rosterTotal = 0, 0
local rosterLoaded, pending = false, false

function FOZ:RequestRoster()
    if not IsInGuild() then return end
    local f = (C_GuildInfo and C_GuildInfo.GuildRoster) or GuildRoster
    if f then f() end
end

function FOZ.LastSeen(e)
    if e.online then return "|cff55ff55online|r" end
    if (e.days or 0) <= 0 then
        if e.hours and e.hours > 0 then return e.hours .. " godz. temu" end
        return "dziś"
    end
    return e.days .. " dni temu"
end

local function OnLevelUp(e)
    if not FOZ.db.settings.notifyLevels then return end
    if e.level % 10 == 0 or e.level == 60 then
        FOZ:Toast("Awans w gildii!", FOZ:ColorName(e.name, e.classFile) .. " osiągnął poziom " .. e.level .. "!", 888)
    end
end

local function Rebuild()
    pending = false
    if not IsInGuild() then return end
    if SetGuildRosterShowOffline and GetGuildRosterShowOffline and not GetGuildRosterShowOffline() then
        pcall(SetGuildRosterShowOffline, true)
    end
    local total = GetNumGuildMembers() or 0
    local new, list, online = {}, {}, 0
    for i = 1, total do
        local name, rankName, rankIndex, level, classLoc, zone, note, onote, isOnline, _, classFile = GetGuildRosterInfo(i)
        if name then
            name = FOZ.Short(name)
            local days, hours = 0, 0
            if not isOnline and GetGuildRosterLastOnline then
                local y, m, d, h = GetGuildRosterLastOnline(i)
                days = (y or 0) * 365 + (m or 0) * 30 + (d or 0)
                hours = h or 0
            end
            local e = {
                name = name, rank = rankName, rankIndex = rankIndex, level = level or 1,
                class = classLoc, classFile = classFile, zone = zone or "", note = note or "",
                onote = onote or "", online = isOnline and true or false, days = days, hours = hours, idx = i,
            }
            new[name], list[#list + 1] = e, e
            FOZ.ranks[rankIndex] = rankName
            if isOnline then online = online + 1 end
            local old = FOZ.roster[name]
            if rosterLoaded and old and e.level > (old.level or 0) then OnLevelUp(e) end
        end
    end
    if total > 0 then
        FOZ.roster, FOZ.rosterList = new, list
        FOZ.rosterOnline, FOZ.rosterTotal = online, total
        rosterLoaded = true
    end
    if GuildControlGetNumRanks and GuildControlGetRankName then
        for i = 1, GuildControlGetNumRanks() do FOZ.ranks[i - 1] = GuildControlGetRankName(i) or FOZ.ranks[i - 1] end
    end
    FOZ:Fire("ROSTER")
    FOZ:RefreshPanel("roster")
end

FOZ:On("GUILD_ROSTER_UPDATE", function()
    if pending then return end
    pending = true
    FOZ:After(0.7, Rebuild)
end)

FOZ:OnInit(function()
    FOZ:After(2, function() FOZ:RequestRoster() end)
    C_Timer.NewTicker(120, function() FOZ:RequestRoster() end)
end)

FOZ:Listen("PROFILE", function() FOZ:RefreshPanel("roster") end)

----------------------------------------------------------------------
-- Panel
----------------------------------------------------------------------
local function InviteToGroup(name)
    local f = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
    if f then f(name) end
end

local function GuildAction(kind, name)
    local map = {
        promote = (C_GuildInfo and C_GuildInfo.Promote) or GuildPromote,
        demote = (C_GuildInfo and C_GuildInfo.Demote) or GuildDemote,
        kick = (C_GuildInfo and C_GuildInfo.Uninvite) or GuildUninvite,
    }
    local f = map[kind]
    if f then f(name) end
    FOZ:After(1.5, function() FOZ:RequestRoster() end)
end

FOZ:RegisterPanel("roster", "Gildia", 1, function(parent)
    local p = UI.NewPanel(parent)
    local state = { sort = "name", asc = true, online = false, inactive = false, query = "", role = nil, class = nil, rank = nil }
    local selected

    local search = UI.EditBox(p, 100, 22, 30)
    search:SetPoint("TOPLEFT", 4, -4)
    local ph = UI.Text(p, "Szukaj gracza...", "GameFontDisableSmall")
    ph:SetPoint("LEFT", search, "LEFT", 8, 0)
    search:SetScript("OnTextChanged", function(s)
        state.query = s:GetText():lower()
        ph:SetShown(s:GetText() == "")
        p:Refresh()
    end)

    local tOnline = UI.Toggle(p, "Tylko online", 110, function() return state.online end, function(v) state.online = v; p:Refresh() end)
    tOnline:SetPoint("LEFT", search, "RIGHT", 8, 0)
    local tInactive = UI.Toggle(p, "Nieaktywni 30+ dni", 124, function() return state.inactive end, function(v) state.inactive = v; p:Refresh() end)
    tInactive:SetPoint("LEFT", tOnline, "RIGHT", 6, 0)
    p.tInactive = tInactive

    -- Filtry: rola / klasa / ranga (klik = następna wartość, kolejne kliknięcia po ostatniej wracają do "wszystkie")
    local function cycle(list, cur)
        if cur == nil then return list[1] end
        for i, v in ipairs(list) do if v == cur then return list[i + 1] end end
    end
    local function Uniq(field, sortKey)
        local seen, out = {}, {}
        for _, e in ipairs(FOZ.rosterList) do
            local v = e[field]
            if v and v ~= "" and not seen[v] then seen[v] = e[sortKey or field] or v; out[#out + 1] = v end
        end
        table.sort(out, function(a, b) return seen[a] < seen[b] end)
        return out
    end
    -- Filtry jako listy rozwijane (pierwsza pozycja = wszystkie)
    local ALL = ""
    local function mk(width, title, getItems, set)
        local dd = UI.Dropdown(p, width, function()
            local items = { { text = "Wszystkie", value = ALL } }
            for _, it in ipairs(getItems()) do items[#items + 1] = it end
            return items
        end, function(v)
            set(v ~= ALL and v or nil)
            p:Refresh()
        end)
        dd.title = title
        dd:Select(ALL, title)
        return dd
    end
    local fRole = mk(84, "Rola", function()
        return { { text = "Tank", value = "T" }, { text = "Heal", value = "H" }, { text = "DPS", value = "D" } }
    end, function(v) state.role = v end)
    fRole:SetPoint("LEFT", tInactive, "RIGHT", -8, -2)
    local fClass = mk(84, "Klasa", function()
        local out = {}
        for _, v in ipairs(Uniq("class")) do out[#out + 1] = { text = v, value = v } end
        return out
    end, function(v) state.class = v end)
    fClass:SetPoint("LEFT", fRole, "RIGHT", -26, 0)
    local fRank = mk(84, "Ranga", function()
        local out = {}
        for _, v in ipairs(Uniq("rank", "rankIndex")) do out[#out + 1] = { text = v, value = v } end
        return out
    end, function(v) state.rank = v end)
    fRank:SetPoint("LEFT", fClass, "RIGHT", -26, 0)
    local function FilterLabels()
        fRole:Select(state.role or ALL, state.role and FOZ.ROLE_NAME[state.role] or fRole.title)
        fClass:Select(state.class or ALL, state.class or fClass.title)
        fRank:Select(state.rank or ALL, state.rank or fRank.title)
    end

    local cols = {
        { key = "name", text = "Imię", x = 6, w = 105 }, { key = "level", text = "Lvl", x = 114, w = 28 },
        { key = "class", text = "Klasa", x = 146, w = 78 }, { key = "rank", text = "Ranga", x = 228, w = 88 },
        { key = "zone", text = "Lokacja / ostatnio", x = 320, w = 130 },
    }
    for _, c in ipairs(cols) do
        local b = CreateFrame("Button", nil, p)
        b:SetSize(c.w, 18)
        b:SetPoint("TOPLEFT", c.x + 2, -32)
        local fs = FOZ.WrapFs(b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"))
        fs:SetPoint("LEFT")
        fs:SetText(c.text)
        b:SetScript("OnClick", function()
            if state.sort == c.key then state.asc = not state.asc else state.sort, state.asc = c.key, true end
            p:Refresh()
        end)
    end

    local list = UI.List(p, 462, 18, 22, function(r)
        r.name = UI.Text(r, "", "GameFontHighlightSmall"); r.name:SetPoint("LEFT", 4, 0); r.name:SetWidth(105)
        r.lvl = UI.Text(r, ""); r.lvl:SetPoint("LEFT", 112, 0); r.lvl:SetWidth(28)
        r.cls = UI.Text(r, ""); r.cls:SetPoint("LEFT", 144, 0); r.cls:SetWidth(78)
        r.rnk = UI.Text(r, ""); r.rnk:SetPoint("LEFT", 226, 0); r.rnk:SetWidth(88)
        r.zone = UI.Text(r, ""); r.zone:SetPoint("LEFT", 318, 0); r.zone:SetWidth(130)
        r:SetScript("OnClick", function(s) selected = s.item; p.list:Select(s.item); p:ShowDetail() end)
    end, function(r, e)
        r.name:SetText(FOZ:ColorName(e.name, e.classFile) .. (FOZ:GetMain(e.name) ~= e.name and " |cff888888*|r" or ""))
        r.lvl:SetText(e.level)
        local pr = FOZ.db.profiles[e.name]
        local rl = pr and pr.role
        r.cls:SetText((e.class or "") .. (rl and FOZ.ROLE_NAME[rl] and (" " .. FOZ.ROLE_COLOR[rl] .. rl .. "|r") or ""))
        r.rnk:SetText(e.rank or "")
        r.zone:SetText(e.online and (e.zone ~= "" and e.zone or "online") or ("|cff999999" .. FOZ.LastSeen(e) .. "|r"))
    end)
    list:SetPoint("TOPLEFT", 4, -52)
    p.list = list

    local status = UI.Text(p, "", "GameFontNormalSmall")
    status:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 2, -6)
    p.status = status

    -- Panel szczegółów
    local d = UI.Frame(p, 204, 404, C.panel, { 0.4, 0.33, 0, 1 })
    d:SetPoint("TOPLEFT", list, "TOPRIGHT", 6, 0)
    d.title = FOZ.WrapFs(d:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"))
    d.title:SetPoint("TOPLEFT", 8, -8)
    d.body = FOZ.WrapFs(d:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
    d.body:SetPoint("TOPLEFT", 8, -34)
    d.body:SetWidth(188)
    d.body:SetJustifyH("LEFT")
    d.body:SetJustifyV("TOP")
    d.body:SetSpacing(2)
    p.detail = d

    local function mkBtn(text, w, fn)
        local b = UI.Button(d, text, w, 22, fn)
        return b
    end
    d.whisper = mkBtn("Szept", 94, function() if selected then ChatFrame_OpenChat("/w " .. selected.name .. " ") end end)
    d.invite = mkBtn("Zaproś do grupy", 94, function() if selected then InviteToGroup(selected.name) end end)
    d.promote = mkBtn("Awansuj", 94, function()
        if selected then UI.Confirm("Awansować " .. selected.name .. "?", function() GuildAction("promote", selected.name) end) end
    end)
    d.demote = mkBtn("Degraduj", 94, function()
        if selected then UI.Confirm("Zdegradować " .. selected.name .. "?", function() GuildAction("demote", selected.name) end) end
    end)
    d.kick = mkBtn("Usuń z gildii", 196, function()
        if selected then UI.Confirm("Usunąć " .. selected.name .. " z gildii?", function() GuildAction("kick", selected.name) end) end
    end)
    d.whisper:SetPoint("BOTTOMLEFT", 8, 8)
    d.invite:SetPoint("BOTTOMRIGHT", -8, 8)
    d.demote:SetPoint("BOTTOMLEFT", 8, 36)
    d.promote:SetPoint("BOTTOMRIGHT", -8, 36)
    d.kick:SetPoint("BOTTOMLEFT", 8, 64)

    function p:ShowDetail()
        local e = selected and FOZ.roster[selected.name]
        if not e then
            d.title:SetText("")
            d.body:SetText("|cff999999Wybierz gracza z listy.|r")
            for _, b in ipairs({ d.whisper, d.invite, d.promote, d.demote, d.kick }) do b:Hide() end
            return
        end
        selected = e
        d.title:SetText(FOZ:ColorName(e.name, e.classFile))
        local prof = FOZ.db.profiles[e.name]
        local main = FOZ:GetMain(e.name)
        local lines = {
            string.format("Poziom %d %s", e.level, e.class or ""),
            "Ranga: " .. (e.rank or "?"),
            e.online and ("Lokacja: " .. (e.zone ~= "" and e.zone or "?")) or ("Ostatnio: " .. FOZ.LastSeen(e)),
        }
        if FOZ:RoleTag(e.name) then table.insert(lines, 3, "Rola: " .. FOZ:RoleTag(e.name)) end
        if e.note ~= "" then lines[#lines + 1] = "Notatka: |cffffff99" .. e.note .. "|r" end
        if FOZ:IsOfficer() and e.onote ~= "" then lines[#lines + 1] = "Notatka oficera: |cffff9966" .. e.onote .. "|r" end
        lines[#lines + 1] = ""
        if main ~= e.name then
            lines[#lines + 1] = "Postać poboczna (alt) gracza: " .. FOZ:ColorName(main)
        end
        local alts = FOZ:GetAlts(main)
        if main ~= e.name or #alts > 0 then
            local names = {}
            for _, a in ipairs(alts) do if a ~= e.name then names[#names + 1] = FOZ:ColorName(a) end end
            if main == e.name and #alts > 0 then lines[#lines + 1] = "Główna postać (main)." end
            if #names > 0 then lines[#lines + 1] = "Alty: " .. table.concat(names, ", ") end
        end
        if prof then
            if prof.profs and #prof.profs > 0 then
                lines[#lines + 1] = ""
                lines[#lines + 1] = "|cffffd100Profesje:|r"
                for _, pr in ipairs(prof.profs) do lines[#lines + 1] = string.format("  %s %d/%d", pr.name, pr.rank, pr.max) end
            end
            if prof.about and prof.about ~= "" then
                lines[#lines + 1] = ""
                lines[#lines + 1] = "|cffffd100O mnie:|r " .. prof.about
            end
            lines[#lines + 1] = ""
            lines[#lines + 1] = "|cff888888Addon: v" .. (prof.ver or "?") .. "|r"
        else
            lines[#lines + 1] = ""
            lines[#lines + 1] = "|cff888888Brak danych addonu (gracz nie używa Fist of Zamon).|r"
        end
        d.body:SetText(table.concat(lines, "\n"))
        local mine = (e.name == FOZ.player)
        d.whisper:SetShown(not mine)
        d.invite:SetShown(e.online and not mine)
        local off = FOZ:IsOfficer() and not mine
        local function can(globalName, cName)
            if C_GuildInfo and C_GuildInfo[cName] then return C_GuildInfo[cName]() end
            local f = _G[globalName]
            if f then return f() end
            return true
        end
        d.promote:SetShown(off and can("CanGuildPromote", "CanPromote") and true or false)
        d.demote:SetShown(off and can("CanGuildDemote", "CanDemote") and true or false)
        d.kick:SetShown(off and can("CanGuildRemove", "CanRemove") and true or false)
    end

    function p:Refresh()
        p.tInactive:SetShown(FOZ:IsOfficer())
        FilterLabels()
        local view = {}
        for _, e in ipairs(FOZ.rosterList) do
            local ok = true
            if state.online and not e.online then ok = false end
            if state.inactive and (e.online or (e.days or 0) < 30) then ok = false end
            if state.role then
                local pr = FOZ.db.profiles[e.name]
                if not (pr and pr.role == state.role) then ok = false end
            end
            if state.class and e.class ~= state.class then ok = false end
            if state.rank and e.rank ~= state.rank then ok = false end
            if ok and state.query ~= "" then
                local hay = (e.name .. " " .. (e.class or "") .. " " .. (e.rank or "") .. " " .. (e.zone or "")):lower()
                if not hay:find(state.query, 1, true) then ok = false end
            end
            if ok then view[#view + 1] = e end
        end
        local k, asc = state.sort, state.asc
        table.sort(view, function(a, b)
            local x, y = a[k], b[k]
            if k == "rank" then x, y = a.rankIndex, b.rankIndex end
            if x == y then return a.name < b.name end
            if type(x) == "string" then x, y = x:lower(), tostring(y):lower() end
            if asc then return x < y else return x > y end
        end)
        if selected then selected = FOZ.roster[selected.name]; list.selected = selected end
        list:SetData(view)
        status:SetText(string.format("Online: |cff55ff55%d|r / %d   |cff888888(* = alt, szczegóły po kliknięciu)|r", FOZ.rosterOnline, FOZ.rosterTotal))
        p:ShowDetail()
    end

    return p
end)
