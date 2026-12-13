-- Fist of Zamon :: Mapa gildii i alerty PvP (lokalizacja tylko dobrowolnie udostępniana)
local ADDON, FOZ = ...
local UI, Comm = FOZ.UI, FOZ.Comm

local locs = {}      -- [gracz] = { map, x, y, uid, lvl, t }
local alerts = {}    -- { from, map, x, y, text, t }
local myUID          -- { uid, map, t }

local function MapName(id)
    local i = id and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(id)
    return i and i.name or "?"
end

local function MyPos()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return end
    local map = C_Map.GetBestMapForUnit("player")
    if not map then return end
    local pos = C_Map.GetPlayerMapPosition(map, "player")
    if not pos then return end
    local x, y = pos:GetXY()
    if not x or FOZ.IsSecret(x) or (x == 0 and y == 0) then return end
    return map, x, y
end

-- Wykrywanie warstwy: porównujemy "zone UID" z GUID-a potworów (Creature-0-serwer-instancja-zoneUID-npc-spawn).
-- To pokazuje tylko, czy dwie osoby są na tej samej warstwie - nie numer warstwy.
local function UpdateUID(unit)
    local guid = UnitGUID(unit)
    if not guid or FOZ.IsSecret(guid) or UnitIsPlayer(unit) then return end
    local kind, _, _, _, zoneUID = strsplit("-", guid)
    if (kind == "Creature" or kind == "Vehicle") and tonumber(zoneUID) then
        local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        if map then myUID = { uid = tonumber(zoneUID), map = map, t = GetTime() } end
    end
end
FOZ:On("PLAYER_TARGET_CHANGED", function() UpdateUID("target") end)
FOZ:On("UPDATE_MOUSEOVER_UNIT", function() UpdateUID("mouseover") end)

local function CurrentUID(map)
    if myUID and myUID.map == map and GetTime() - myUID.t < 600 then return myUID.uid end
end

local function SendLocation()
    if not FOZ.cdb.shareLocation or not IsInGuild() then return end
    local ok, map, x, y = pcall(MyPos)
    if not ok or not map then return end
    Comm:Send("LOC", "GUILD", nil, map, math.floor(x * 1000), math.floor(y * 1000), CurrentUID(map) or "", UnitLevel("player"))
end

Comm:Register("LOC", function(sender, _, map, x, y, uid, lvl)
    locs[sender] = { map = tonumber(map), x = (tonumber(x) or 0) / 1000, y = (tonumber(y) or 0) / 1000, uid = tonumber(uid), lvl = tonumber(lvl), t = GetTime() }
    FOZ:RefreshPanel("map")
end)

Comm:Register("LOCX", function(sender) locs[sender] = nil; FOZ:RefreshPanel("map") end)

Comm:Register("PVP", function(sender, _, map, x, y, text)
    if not FOZ.db.settings.pvpAlerts then return end
    map = tonumber(map)
    local a = { from = sender, map = map, x = (tonumber(x) or 0) / 1000, y = (tonumber(y) or 0) / 1000, text = text or "", t = GetTime() }
    table.insert(alerts, 1, a)
    while #alerts > 20 do table.remove(alerts) end
    FOZ:Toast("ALERT PvP — " .. sender, string.format("%s (%s %.0f, %.0f)", a.text, MapName(map), a.x * 100, a.y * 100), 8959)
    FOZ:RefreshPanel("map")
end)

local function SendAlert(text)
    local ok, map, x, y = pcall(MyPos)
    if not ok then map = nil end
    Comm:Send("PVP", "GUILD", nil, map or 0, x and math.floor(x * 1000) or 0, y and math.floor(y * 1000) or 0, FOZ.Clean(text):sub(1, 60))
    FOZ:Print("Wysłano alert PvP do gildii.")
end

FOZ:OnInit(function()
    C_Timer.NewTicker(20, SendLocation)
    C_Timer.NewTicker(15, function()
        local now, changed = GetTime(), false
        for k, l in pairs(locs) do if now - l.t > 90 then locs[k] = nil; changed = true end end
        for i = #alerts, 1, -1 do if now - alerts[i].t > 300 then table.remove(alerts, i); changed = true end end
        if changed then FOZ:RefreshPanel("map") end
    end)
end)
FOZ:On("PLAYER_LOGOUT", function() if FOZ.cdb and FOZ.cdb.shareLocation then Comm:Send("LOCX", "GUILD") end end)

----------------------------------------------------------------------
-- Pinezki na mapie świata
----------------------------------------------------------------------
local pins = {}
local function GetPin(i)
    if not pins[i] then
        local canvas = WorldMapFrame:GetCanvas()
        local f = CreateFrame("Frame", nil, canvas)
        f:SetSize(14, 14)
        f:SetFrameLevel(canvas:GetFrameLevel() + 50)
        f.tex = f:CreateTexture(nil, "OVERLAY")
        f.tex:SetAllPoints()
        f:EnableMouse(true)
        f:SetScript("OnEnter", function(s)
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            GameTooltip:AddLine(s.label or "", 1, 0.82, 0)
            if s.sub then GameTooltip:AddLine(s.sub, 1, 1, 1) end
            GameTooltip:Show()
        end)
        f:SetScript("OnLeave", function() GameTooltip:Hide() end)
        pins[i] = f
    end
    return pins[i]
end

local function UpdatePins()
    local used = 0
    if WorldMapFrame and WorldMapFrame:IsShown() and FOZ.db.settings.mapPins and WorldMapFrame.GetCanvas then
        local canvas = WorldMapFrame:GetCanvas()
        local mapID = WorldMapFrame:GetMapID()
        local w, h = canvas:GetWidth(), canvas:GetHeight()
        local function place(label, sub, x, y, icon)
            used = used + 1
            local f = GetPin(used)
            f.tex:SetTexture(icon)
            f.label, f.sub = label, sub
            f:ClearAllPoints()
            f:SetPoint("CENTER", canvas, "TOPLEFT", x * w, -y * h)
            f:Show()
        end
        for name, l in pairs(locs) do
            if l.map == mapID then place(name, "Poziom " .. (l.lvl or "?"), l.x, l.y, "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1") end
        end
        for _, a in ipairs(alerts) do
            if a.map == mapID and a.map ~= 0 then place("ALERT: " .. a.from, a.text, a.x, a.y, "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8") end
        end
    end
    for i = used + 1, #pins do pins[i]:Hide() end
end
FOZ:OnInit(function()
    C_Timer.NewTicker(1, function() pcall(UpdatePins) end)
end)

----------------------------------------------------------------------
-- Panel
----------------------------------------------------------------------
FOZ:RegisterPanel("map", "Mapa i PvP", 7, function(parent)
    local p = UI.NewPanel(parent)

    local t1 = UI.Toggle(p, "Udostępniam lokalizację", 190, function() return FOZ.cdb.shareLocation end, function(v)
        FOZ.cdb.shareLocation = v
        if v then SendLocation() else Comm:Send("LOCX", "GUILD") end
    end)
    t1:SetPoint("TOPLEFT", 4, -4)
    local t2 = UI.Toggle(p, "Pinezki na mapie świata", 190, function() return FOZ.db.settings.mapPins end, function(v) FOZ.db.settings.mapPins = v end)
    t2:SetPoint("LEFT", t1, "RIGHT", 6, 0)
    local t3 = UI.Toggle(p, "Alerty PvP", 120, function() return FOZ.db.settings.pvpAlerts end, function(v) FOZ.db.settings.pvpAlerts = v end)
    t3:SetPoint("LEFT", t2, "RIGHT", 6, 0)

    local info = UI.Text(p, "", "GameFontNormalSmall")
    info:SetPoint("TOPLEFT", 6, -34)
    info:SetWidth(670)

    UI.Text(p, "Członkowie gildii, którzy udostępniają lokalizację", "GameFontNormal"):SetPoint("TOPLEFT", 6, -54)
    local list = UI.List(p, 676, 10, 22, function(r)
        r.n = UI.Text(r, ""); r.n:SetPoint("LEFT", 4, 0); r.n:SetWidth(110)
        r.z = UI.Text(r, ""); r.z:SetPoint("LEFT", 118, 0); r.z:SetWidth(190)
        r.c = UI.Text(r, ""); r.c:SetPoint("LEFT", 312, 0); r.c:SetWidth(80)
        r.l = UI.Text(r, ""); r.l:SetPoint("LEFT", 396, 0); r.l:SetWidth(150)
        r.a = UI.Text(r, ""); r.a:SetPoint("LEFT", 550, 0); r.a:SetWidth(92)
        r:SetScript("OnClick", function(s) if s.item and s.item.name ~= FOZ.player then ChatFrame_OpenChat("/w " .. s.item.name .. " ") end end)
    end, function(r, e)
        r.n:SetText(FOZ:ColorName(e.name))
        r.z:SetText(MapName(e.map))
        r.c:SetText(string.format("%.0f, %.0f", e.x * 100, e.y * 100))
        local myMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        local mine = myMap and CurrentUID(myMap)
        local txt = "|cff888888?|r"
        if e.uid and mine and e.map == myMap then
            txt = (e.uid == mine) and "|cff55ff55ta sama warstwa|r" or "|cffff9955inna warstwa|r"
        end
        r.l:SetText(txt)
        r.a:SetText("|cff999999" .. FOZ.Ago(GetTime() - e.t) .. "|r")
    end)
    list:SetPoint("TOPLEFT", 4, -72)

    UI.Text(p, "Alerty PvP (ostatnie 5 minut)", "GameFontNormal"):SetPoint("TOPLEFT", list, "BOTTOMLEFT", 2, -10)
    local alist = UI.List(p, 676, 5, 22, function(r)
        r.f = UI.Text(r, ""); r.f:SetPoint("LEFT", 4, 0); r.f:SetWidth(110)
        r.z = UI.Text(r, ""); r.z:SetPoint("LEFT", 118, 0); r.z:SetWidth(200)
        r.t = UI.Text(r, ""); r.t:SetPoint("LEFT", 322, 0); r.t:SetWidth(260)
    end, function(r, a)
        r.f:SetText(FOZ:ColorName(a.from))
        r.z:SetText(a.map ~= 0 and MapName(a.map) or "?")
        r.t:SetText("|cffff9999" .. a.text .. "|r")
    end)
    alist:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 0, -30)

    local row = CreateFrame("Frame", nil, p)
    row:SetSize(676, 24)
    row:SetPoint("TOPLEFT", alist, "BOTTOMLEFT", 0, -8)
    local presets = { "Potrzebna pomoc!", "Wróg w pobliżu!", "Zbiórka tutaj!", "Atak na naszych!" }
    local prev
    for _, txt in ipairs(presets) do
        local b = UI.Button(row, txt, 150, 24, function() SendAlert(txt) end)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 6, 0) else b:SetPoint("LEFT") end
        prev = b
    end

    function p:Refresh()
        local rows = {}
        for name, l in pairs(locs) do
            rows[#rows + 1] = { name = name, map = l.map, x = l.x, y = l.y, uid = l.uid, t = l.t }
        end
        table.sort(rows, function(a, b) if a.map == b.map then return a.name < b.name end return (a.map or 0) < (b.map or 0) end)
        list:SetData(rows)
        alist:SetData(alerts)
        local myMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        local uid = myMap and CurrentUID(myMap)
        info:SetText(uid and "Wykryto Twoją warstwę (porównanie z innymi w tej samej strefie)." or
            "Warstwa: zaznacz lub najedź kursorem na dowolnego potwora/NPC, aby ją wykryć. Wynik to tylko porównanie 'ta sama / inna'.")
    end
    return p
end)
