-- Fist of Zamon :: Statystyki PvP (gracze gildii oraz gildie z wynikami)
local ADDON, FOZ = ...
local UI, Comm = FOZ.UI, FOZ.Comm

local function Mine()
    FOZ.cdb.pvp = FOZ.cdb.pvp or { hk = 0, w = 0, l = 0, d = 0, bg = {}, eg = {} }
    local m = FOZ.cdb.pvp
    m.bg, m.eg = m.bg or {}, m.eg or {}
    return m
end
local function Clean(s) return ((s or ""):gsub("[:;~|]", " "):sub(1, 18)) end

----------------------------------------------------------------------
-- Zbieranie własnych statystyk
----------------------------------------------------------------------
local dirty, lastSend = false, 0
local function Publish(force)
    if not FOZ.active or not IsInGuild() then return end
    if not force and GetTime() - lastSend < 30 then dirty = true; return end
    lastSend = GetTime(); dirty = false
    FOZ.db.pvp = FOZ.db.pvp or {}
    local m = Mine()
    local bg, eg = {}, {}
    for n, v in pairs(m.bg) do bg[#bg + 1] = { n, v[1] or 0, v[2] or 0 } end
    table.sort(bg, function(a, b) return a[2] + a[3] > b[2] + b[3] end)
    for i = 1, math.min(4, #bg) do bg[i] = Clean(bg[i][1]) .. ":" .. bg[i][2] .. ":" .. bg[i][3] end
    for i = #bg, 5, -1 do bg[i] = nil end
    local el = {}
    for n, k in pairs(m.eg) do el[#el + 1] = { n, k } end
    table.sort(el, function(a, b) return a[2] > b[2] end)
    for i = 1, math.min(4, #el) do eg[i] = Clean(el[i][1]) .. ":" .. el[i][2] end
    Comm:Send("PVPS", "GUILD", nil, m.hk, m.w, m.l, m.d, table.concat(bg, ";"), table.concat(eg, ";"))
    FOZ.db.pvp[FOZ.player] = FOZ:ParsePvp(m.hk, m.w, m.l, m.d, table.concat(bg, ";"), table.concat(eg, ";"))
end

local lastReq = 0
function FOZ:PvpRequest(force)
    if not FOZ.active then return end
    if not force and GetTime() - lastReq < 60 then return end
    lastReq = GetTime()
    Publish(true)
    Comm:Send("PVPQ", "GUILD", nil)
end

function FOZ:ParsePvp(hk, w, l, d, bg, eg)
    local t = { hk = tonumber(hk) or 0, w = tonumber(w) or 0, l = tonumber(l) or 0, d = tonumber(d) or 0, bg = {}, eg = {}, t = time() }
    for e in (bg or ""):gmatch("[^;]+") do
        local n, a, b = e:match("^(.-):(%d+):(%d+)$")
        if n then t.bg[n] = { tonumber(a), tonumber(b) } end
    end
    for e in (eg or ""):gmatch("[^;]+") do
        local n, k = e:match("^(.-):(%d+)$")
        if n then t.eg[n] = tonumber(k) end
    end
    return t
end

Comm:Register("PVPS", function(sender, _, hk, w, l, d, bg, eg)
    FOZ.db.pvp[sender] = FOZ:ParsePvp(hk, w, l, d, bg, eg)
    FOZ:RefreshPanel("pvp")
end)
Comm:Register("PVPQ", function()
    FOZ:After(1 + math.random() * 8, function() Publish(true) end)
end)

local matchDone = false
FOZ:On("PLAYER_ENTERING_WORLD", function() matchDone = false end)

-- Wynik pola bitwy: zapisz raz po zakończeniu meczu
FOZ:On("UPDATE_BATTLEFIELD_SCORE", function()
    if matchDone or not GetBattlefieldWinner then return end
    local ok, winner = pcall(GetBattlefieldWinner)
    if not ok or winner == nil then return end
    matchDone = true
    local faction = UnitFactionGroup("player")
    local mine = (faction == "Horde") and 0 or 1
    local m = Mine()
    local name = Clean((GetInstanceInfo and select(1, GetInstanceInfo())) or "?")
    m.bg[name] = m.bg[name] or { 0, 0 }
    if winner == mine then m.w = m.w + 1; m.bg[name][1] = m.bg[name][1] + 1
    else m.l = m.l + 1; m.bg[name][2] = m.bg[name][2] + 1 end
    Publish(false)
end)

-- Honorowe zabójstwo: zlicz i przypisz do gildii zabitego (jeśli znany z celu)
FOZ:On("CHAT_MSG_COMBAT_HONOR_GAIN", function()
    local m = Mine()
    if UnitExists("target") and UnitIsPlayer("target") and UnitIsDead("target") and UnitIsEnemy("player", "target") then
        m.hk = m.hk + 1
        local g = GetGuildInfo("target")
        if g and g ~= "" and g ~= FOZ.GUILD then
            g = Clean(g)
            m.eg[g] = (m.eg[g] or 0) + 1
        end
        Publish(false)
    end
end)

FOZ:On("PLAYER_DEAD", function()
    if UnitIsPVP and UnitIsPVP("player") then
        local m = Mine(); m.d = m.d + 1
        Publish(false)
    end
end)

FOZ:OnInit(function()
    FOZ.db.pvp = FOZ.db.pvp or {}
    local m = Mine()
    if GetPVPLifetimeStats then
        local ok, hk = pcall(GetPVPLifetimeStats)
        if ok and type(hk) == "number" and hk > m.hk then m.hk = hk end
    end
    FOZ:After(20, function() Publish(true); Comm:Send("PVPQ", "GUILD", nil) end)
    C_Timer.NewTicker(45, function() if dirty then Publish(true) end end)
end)

----------------------------------------------------------------------
-- Panel
----------------------------------------------------------------------
local function Pct(w, l)
    local n = w + l
    if n == 0 then return "-" end
    local p = math.floor(w * 100 / n + 0.5)
    local c = p >= 60 and "|cff55ff55" or (p >= 40 and "|cffffd100" or "|cffff5555")
    return c .. p .. "%|r"
end

FOZ:RegisterPanel("pvp", "Statystyki PvP", 8.5, function(parent)
    local p = UI.NewPanel(parent)
    local view, sortKey = "players", "hk"

    local bPl = UI.Button(p, "Gracze", 120, 24, function() view = "players"; p:Refresh() end)
    bPl:SetPoint("TOPLEFT", 4, -4)
    local bGu = UI.Button(p, "Gildie", 120, 24, function() view = "guilds"; p:Refresh() end)
    bGu:SetPoint("LEFT", bPl, "RIGHT", 6, 0)

    local SORTS = {
        { text = "Sortuj: Zabójstwa (HK)", value = "hk" },
        { text = "Sortuj: Wygrane BG", value = "w" },
        { text = "Sortuj: % wygranych", value = "pct" },
        { text = "Sortuj: Zgony", value = "d" },
        { text = "Sortuj: Postać (A-Z)", value = "name" },
    }
    local sdd = UI.Dropdown(p, 140, function() return SORTS end, function(v) sortKey = v; p:Refresh() end)
    sdd:SetPoint("LEFT", bGu, "RIGHT", -2, -2)
    sdd:Select("hk", "Sortuj: Zabójstwa (HK)")
    local refreshBtn = UI.Button(p, "Odśwież dane", 110, 24, function()
        FOZ:PvpRequest(true)
        FOZ:Print("Poproszono gildię o statystyki PvP - dane pojawią się w ciągu kilku sekund.")
        FOZ:After(10, function() FOZ:RefreshPanel("pvp") end)
    end)
    refreshBtn:SetPoint("TOPRIGHT", p, "TOPRIGHT", -4, -4)
    local count = UI.Text(p, "", "GameFontDisableSmall")
    count:SetPoint("RIGHT", refreshBtn, "LEFT", -8, 0)
    p:SetScript("OnShow", function() FOZ:PvpRequest(false); p:Refresh() end)

    -- Widok 1: gracze gildii
    local v1 = CreateFrame("Frame", nil, p)
    v1:SetAllPoints(p)
    local cols1 = { { 4, 160, "Postać" }, { 168, 70, "HK" }, { 242, 90, "Wygrane BG" }, { 336, 100, "Przegrane BG" }, { 440, 70, "% wygr." }, { 514, 60, "Zgony" } }
    for _, c in ipairs(cols1) do
        local h = UI.Text(v1, c[3], "GameFontNormalSmall")
        h:SetPoint("TOPLEFT", c[1] + 4, -40)
    end
    local list1 = UI.List(v1, 676, 14, 24, function(r)
        r.f = {}
        for i, c in ipairs(cols1) do
            r.f[i] = UI.Text(r, ""); r.f[i]:SetPoint("LEFT", c[1], 0); r.f[i]:SetWidth(c[2] - 4); r.f[i]:SetJustifyH("LEFT")
        end
    end, function(r, it)
        r.f[1]:SetText(FOZ:ColorName(it.name))
        if it.nodata then
            for i = 2, 6 do r.f[i]:SetText(i == 2 and "|cff777777brak danych|r" or "") end
            return
        end
        r.f[2]:SetText(it.hk); r.f[3]:SetText(it.w); r.f[4]:SetText(it.l); r.f[5]:SetText(Pct(it.w, it.l)); r.f[6]:SetText(it.d)
    end)
    list1:SetPoint("TOPLEFT", 4, -56)

    -- Widok 2: gildie (nasza + gildie przeciwników) oraz pola bitew
    local v2 = CreateFrame("Frame", nil, p)
    v2:SetAllPoints(p)
    local cols2 = { { 4, 200, "Gildia" }, { 208, 110, "Zabójstwa" }, { 322, 100, "Wygrane BG" }, { 426, 100, "Przegrane BG" }, { 530, 70, "% wygr." } }
    for _, c in ipairs(cols2) do
        UI.Text(v2, c[3], "GameFontNormalSmall"):SetPoint("TOPLEFT", c[1] + 4, -40)
    end
    local list2 = UI.List(v2, 676, 9, 24, function(r)
        r.f = {}
        for i, c in ipairs(cols2) do
            r.f[i] = UI.Text(r, ""); r.f[i]:SetPoint("LEFT", c[1], 0); r.f[i]:SetWidth(c[2] - 4); r.f[i]:SetJustifyH("LEFT")
        end
    end, function(r, it)
        r.f[1]:SetText(it.own and ("|cffffd100" .. it.name .. "|r") or it.name)
        r.f[2]:SetText(it.k or "")
        r.f[3]:SetText(it.w or ""); r.f[4]:SetText(it.l or ""); r.f[5]:SetText(it.w and Pct(it.w, it.l) or "")
    end)
    list2:SetPoint("TOPLEFT", 4, -56)
    local bgHead = UI.Text(v2, "Pola bitew naszej gildii", "GameFontNormal")
    bgHead:SetPoint("TOPLEFT", list2, "BOTTOMLEFT", 2, -10)
    local list3 = UI.List(v2, 676, 4, 24, function(r)
        r.f = {}
        local c3 = { { 4, 200 }, { 208, 110 }, { 322, 100 }, { 426, 100 } }
        for i, c in ipairs(c3) do
            r.f[i] = UI.Text(r, ""); r.f[i]:SetPoint("LEFT", c[1], 0); r.f[i]:SetWidth(c[2] - 4); r.f[i]:SetJustifyH("LEFT")
        end
    end, function(r, it)
        r.f[1]:SetText(it.name); r.f[2]:SetText(""); r.f[3]:SetText(it.w); r.f[4]:SetText(it.l)
    end)
    list3:SetPoint("TOPLEFT", bgHead, "BOTTOMLEFT", -2, -4)

    local note = UI.Text(p, "Statystyki zapisują się u każdego gracza z addonem (HK, wyniki pól bitew, zgony w trybie PvP). Gildie przeciwników: tylko zabójstwa, przy których miałeś zabitego wroga w celu.", "GameFontDisableSmall")
    note:SetPoint("BOTTOMLEFT", 6, 6)
    note:SetWidth(660)
    note:SetJustifyH("LEFT")

    function p:Refresh()
        bPl:SetOn(view == "players"); bGu:SetOn(view == "guilds")
        v1:SetShown(view == "players"); v2:SetShown(view == "guilds")
        sdd:SetShown(view == "players")
        local data = FOZ.db.pvp or {}
        if view == "players" then
            local rows, have, total = {}, {}, 0
            for name, s in pairs(data) do
                rows[#rows + 1] = { name = name, hk = s.hk, w = s.w, l = s.l, d = s.d, pct = (s.w + s.l > 0) and s.w / (s.w + s.l) or -1 }
                have[name] = true
            end
            local got = #rows
            local missing = {}
            for _, e in ipairs(FOZ.rosterList) do
                total = total + 1
                if not have[e.name] then missing[#missing + 1] = { name = e.name, nodata = true } end
            end
            count:SetText(string.format("%s: %d / %d", FOZ.T("Dane od"), got, math.max(total, got)))
            table.sort(rows, function(a, b)
                if sortKey ~= "name" and a[sortKey] ~= b[sortKey] then return a[sortKey] > b[sortKey] end
                return a.name < b.name
            end)
            table.sort(missing, function(a, b) return a.name < b.name end)
            for _, m in ipairs(missing) do rows[#rows + 1] = m end   -- osoby bez danych na końcu
            list1:SetData(rows)
        else
            local tk, tw, tl = 0, 0, 0
            local bgs, eg = {}, {}
            for _, s in pairs(data) do
                tk, tw, tl = tk + s.hk, tw + s.w, tl + s.l
                for n, v in pairs(s.bg) do
                    bgs[n] = bgs[n] or { 0, 0 }
                    bgs[n][1], bgs[n][2] = bgs[n][1] + v[1], bgs[n][2] + v[2]
                end
                for n, k in pairs(s.eg) do eg[n] = (eg[n] or 0) + k end
            end
            local rows = { { name = FOZ.GUILD, own = true, k = tk, w = tw, l = tl } }
            local el = {}
            for n, k in pairs(eg) do el[#el + 1] = { name = n, k = k } end
            table.sort(el, function(a, b) if a.k ~= b.k then return a.k > b.k end return a.name < b.name end)
            for _, e in ipairs(el) do rows[#rows + 1] = e end
            list2:SetData(rows)
            local br = {}
            for n, v in pairs(bgs) do br[#br + 1] = { name = n, w = v[1], l = v[2] } end
            table.sort(br, function(a, b) return a.w + a.l > b.w + b.l end)
            list3:SetData(br)
        end
    end
    return p
end)
