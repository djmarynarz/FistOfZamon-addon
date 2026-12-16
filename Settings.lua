-- Fist of Zamon :: Profil i ustawienia (+ uprawnienia rang ustawiane przez Mistrza Gildii)
local ADDON, FOZ = ...
local UI, Comm = FOZ.UI, FOZ.Comm

-- Uprawnienia: tylko Mistrz Gildii (ranga 0) może je zmieniać; reszta akceptuje wiadomość od GM-a.
Comm:Register("CFG", function(sender, _, officer, overlay, bank, ts, eventRank)
    if next(FOZ.roster) and FOZ:RankOf(sender) ~= 0 then return end
    ts = tonumber(ts) or 0
    if ts <= (FOZ.db.perm.ts or 0) then return end
    FOZ.db.perm.officerRank = tonumber(officer) or 1
    FOZ.db.perm.overlayRank = tonumber(overlay) or 1
    FOZ.db.perm.bankRank = tonumber(bank) or 9
    FOZ.db.perm.eventRank = tonumber(eventRank) or 9
    FOZ.db.perm.ts = ts
    FOZ:Fire("PERM")
    FOZ:Fire("OVERLAY")
    FOZ:RefreshPanel("settings")
end)

FOZ:RegisterSyncProvider(function()
    if FOZ:IsGM() then
        local p = FOZ.db.perm
        if (p.ts or 0) > 0 then Comm:Send("CFG", "GUILD", nil, p.officerRank, p.overlayRank, p.bankRank, p.ts, p.eventRank or 9) end
    end
end)

local function MaxRank()
    local m = 0
    for idx in pairs(FOZ.ranks) do if idx > m then m = idx end end
    return m
end

local function RankLabel(i) return string.format("%d — %s", i, FOZ.ranks[i] or "?") end

FOZ:RegisterPanel("settings", "Ustawienia", 10, function(parent)
    local p = UI.NewPanel(parent)

    -- Profil
    UI.Text(p, "Mój profil", "GameFontNormal"):SetPoint("TOPLEFT", 6, -4)
    UI.Text(p, "Postać główna (main):"):SetPoint("TOPLEFT", 6, -30)
    local main = UI.EditBox(p, 140, 22, 12); main:SetPoint("TOPLEFT", 150, -26)
    main:SetText(FOZ.cdb.main or "")
    UI.Text(p, "Zostaw puste, jeśli to Twój main.", "GameFontDisableSmall"):SetPoint("LEFT", main, "RIGHT", 8, 0)
    UI.Text(p, "O mnie (widoczne dla gildii):"):SetPoint("TOPLEFT", 6, -58)
    local about = UI.EditBox(p, 330, 22, 80); about:SetPoint("TOPLEFT", 190, -54)
    about:SetText(FOZ.cdb.about or "")
    local save = UI.Button(p, "Zapisz profil", 110, 24, function()
        FOZ:SetProfile(main:GetText(), about:GetText())
        FOZ:Print("Profil zapisany i wysłany do gildii.")
    end)
    save:SetPoint("TOPLEFT", 6, -84)

    -- Język
    UI.Text(p, "Język / Language:"):SetPoint("TOPLEFT", 400, -126)
    local langBtn = UI.Button(p, "", 120, 22, function()
        FOZ:SetLanguage(FOZ.lang == "en" and "pl" or "en")
    end)
    langBtn:SetPoint("TOPLEFT", 540, -122)
    langBtn:SetLabel(FOZ.lang == "en" and "Polski" or "English")
    langBtn.label:SetText(FOZ.lang == "en" and "Polski" or "English")

    -- Rola (Tank/Heal/DPS) widoczna dla gildii
    UI.Text(p, "Rola:"):SetPoint("TOPLEFT", 400, -154)
    local roleDD = UI.Dropdown(p, 76, function()
        return {
            { text = "Nie wybrano", value = "" },
            { text = "Tank", value = "T" },
            { text = "Heal", value = "H" },
            { text = "DPS", value = "D" },
        }
    end, function(v)
        FOZ.cdb.role = (v ~= "") and v or nil
        FOZ:SendHello()
        FOZ:Fire("PROFILE")
    end)
    roleDD:SetPoint("TOPLEFT", 440, -147)
    local r0 = FOZ.cdb.role
    roleDD:Select(r0 or "", r0 and FOZ.ROLE_NAME[r0] or "Nie wybrano")
    UI.Text(p, "Rola dodatkowa:"):SetPoint("TOPLEFT", 524, -154)
    local role2DD = UI.Dropdown(p, 84, function()
        return {
            { text = "Brak", value = "" },
            { text = "Tank", value = "T" },
            { text = "Heal", value = "H" },
            { text = "DPS", value = "D" },
        }
    end, function(v)
        FOZ.cdb.role2 = (v ~= "") and v or nil
        FOZ:SendHello()
        FOZ:Fire("PROFILE")
    end)
    role2DD:SetPoint("TOPLEFT", 624, -147)
    local r2 = FOZ.cdb.role2
    role2DD:Select(r2 or "", r2 and FOZ.ROLE_NAME[r2] or "Brak")

    -- Wygląd i powiadomienia
    UI.Text(p, "Wygląd i powiadomienia", "GameFontNormal"):SetPoint("TOPLEFT", 6, -122)
    UI.Text(p, "Skala interfejsu:"):SetPoint("TOPLEFT", 6, -150)
    local scaleTxt = UI.Text(p, "", "GameFontNormal")
    scaleTxt:SetPoint("TOPLEFT", 190, -150)
    local function applyScale(v)
        v = math.max(0.7, math.min(1.4, math.floor(v * 10 + 0.5) / 10))
        FOZ.db.settings.scale = v
        scaleTxt:SetText(string.format("%d%%", v * 100))
        if UI.main then UI.main:SetScale(v) end
    end
    local minus = UI.Button(p, "-", 26, 22, function() applyScale((FOZ.db.settings.scale or 1) - 0.1) end)
    minus:SetPoint("TOPLEFT", 130, -146)
    local plus = UI.Button(p, "+", 26, 22, function() applyScale((FOZ.db.settings.scale or 1) + 0.1) end)
    plus:SetPoint("TOPLEFT", 160, -146)
    -- ułożenie: etykieta procentów obok przycisków
    scaleTxt:ClearAllPoints()
    scaleTxt:SetPoint("LEFT", plus, "RIGHT", 10, 0)
    applyScale(FOZ.db.settings.scale or 1)

    local S = FOZ.db.settings
    local toggles = {
        { "Przycisk przy minimapie", function() return not S.minimapHide end, function(v) S.minimapHide = not v; if FOZ.minimapButton then FOZ.minimapButton:SetShown(v) end end },
        { "Dźwięki powiadomień", function() return S.sounds end, function(v) S.sounds = v end },
        { "Powiadomienia o poziomach", function() return S.notifyLevels end, function(v) S.notifyLevels = v end },
        { "Powiadomienia o wzmiankach", function() return S.notifyMentions end, function(v) S.notifyMentions = v end },
        { "Alerty PvP", function() return S.pvpAlerts end, function(v) S.pvpAlerts = v end },
        { "Nakładka rankingu", function() return S.overlay end, function(v) S.overlay = v; FOZ:Fire("OVERLAY") end },
        { "Udostępniam lokalizację", function() return FOZ.cdb.shareLocation end, function(v) FOZ.cdb.shareLocation = v end },
        { "Ta postać jest bankiem gildii", function() return FOZ.cdb.isBank end, function(v) FOZ.cdb.isBank = v end },
        { "Okno nowych wydarzeń", function() return S.eventPopup ~= false end, function(v) S.eventPopup = v end },
        { "Auto-zapraszanie na prośbę", function() return S.autoInvite == true end, function(v) S.autoInvite = v end },
    }
    for i, t in ipairs(toggles) do
        local b = UI.Toggle(p, t[1], 250, t[2], t[3])
        local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
        b:SetPoint("TOPLEFT", 6 + col * 260, -180 - row * 28)
    end
    UI.Text(p, "Tryb banku: ta postać zapisuje wpłaty z handlu/poczty i migawkę ekwipunku oraz przyjmuje prośby o przedmioty.", "GameFontDisableSmall"):SetPoint("TOPLEFT", 6, -322)

    -- Uprawnienia (GM)
    local perm = CreateFrame("Frame", nil, p)
    perm:SetPoint("TOPLEFT", 6, -340)
    perm:SetSize(660, 140)
    UI.Text(perm, "Uprawnienia rang (tylko Mistrz Gildii)", "GameFontNormal"):SetPoint("TOPLEFT", 0, 0)
    local keys = {
        { "officerRank", "Narzędzia oficerskie, wydarzenia, ogłoszenia, rekrutacja (rangi do):" },
        { "overlayRank", "Nakładka rankingu (rangi do):" },
        { "bankRank", "Obsługa próśb o przedmioty z banku (rangi do, max 2):" },
        { "eventRank", "Tworzenie wydarzeń w kalendarzu (rangi do):" },
    }
    local labels = {}
    for i, k in ipairs(keys) do
        local y = -22 - (i - 1) * 24
        UI.Text(perm, k[2]):SetPoint("TOPLEFT", 0, y - 4)
        local m = UI.Button(perm, "-", 24, 22, function()
            FOZ.db.perm[k[1]] = math.max(0, (FOZ.db.perm[k[1]] or 0) - 1)
            perm:Changed()
        end)
        m:SetPoint("TOPLEFT", 360, y)
        labels[k[1]] = UI.Text(perm, "", "GameFontNormal")
        labels[k[1]]:SetPoint("TOPLEFT", 392, y - 4)
        labels[k[1]]:SetWidth(200)
        local pl = UI.Button(perm, "+", 24, 22, function()
            FOZ.db.perm[k[1]] = math.min(MaxRank(), (FOZ.db.perm[k[1]] or 0) + 1)
            perm:Changed()
        end)
        pl:SetPoint("TOPLEFT", 600, y)
    end
    function perm:Changed()
        FOZ.db.perm.ts = time()
        local pp = FOZ.db.perm
        Comm:Send("CFG", "GUILD", nil, pp.officerRank, pp.overlayRank, pp.bankRank, pp.ts, pp.eventRank or 9)
        FOZ:Fire("OVERLAY")
        p:Refresh()
    end
    perm.note = UI.Text(perm, "", "GameFontDisableSmall")
    perm.note:SetPoint("TOPLEFT", 0, -120)
    perm.note:SetWidth(660)
    p.perm, p.labels = perm, labels

    function p:Refresh()
        main:SetText(FOZ.cdb.main or "")
        about:SetText(FOZ.cdb.about or "")
        for k, fs in pairs(labels) do
            local v = FOZ.db.perm[k] or 0
            fs:SetText(RankLabel(math.min(v, MaxRank())) .. (v > MaxRank() and " (wszyscy)" or ""))
        end
        perm.note:SetText(FOZ:IsGM() and "Uprawnienia działają w addonie i są wysyłane do wszystkich. Prawa w grze (zapraszanie, awans) nadal wyznacza ustawienie rang gildii." or
            "Zmienia je Mistrz Gildii. Obecnie: oficerowie = rangi do " .. RankLabel(FOZ.db.perm.officerRank or 1) .. ".")
        for _, w in ipairs({ perm }) do w:SetShown(true) end
    end
    return p
end)
