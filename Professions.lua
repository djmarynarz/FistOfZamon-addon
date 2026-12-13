-- Fist of Zamon :: Rzemiosło i profesje (wyszukiwarka receptur gildii)
local ADDON, FOZ = ...
local UI, Comm = FOZ.UI, FOZ.Comm

-- db.recipes[gracz][profesja] = { names = {...}, t = czas }

local function Checksum(names)
    local h = #names
    for _, n in ipairs(names) do
        for i = 1, #n, 3 do h = (h * 31 + n:byte(i)) % 2147483647 end
    end
    return h
end

local function Store(player, prof, names)
    local r = FOZ.db.recipes
    r[player] = r[player] or {}
    r[player][prof] = { names = names, t = time() }
end

local function ShareRecipes(prof, names)
    if #names == 0 then return end
    Store(FOZ.player, prof, names)
    local sum = Checksum(names)
    if FOZ.db.recipeHash[prof] == sum then return end
    FOZ.db.recipeHash[prof] = sum
    local clean = {}
    for i, n in ipairs(names) do clean[i] = n:gsub("[~%^|;\r\n]", " ") end
    Comm:SendBig("REC", "GUILD", nil, prof:gsub("[~%^|;]", " ") .. "^" .. table.concat(clean, ";"))
    FOZ:Fire("RECIPES")
end

Comm:Register("REC", function(sender, _, payload)
    local prof, list = (payload or ""):match("^(.-)%^(.*)$")
    if not prof then return end
    local names = {}
    for n in list:gmatch("[^;]+") do names[#names + 1] = n end
    Store(sender, prof, names)
    FOZ:Fire("RECIPES")
end)

-- Skanowanie okien profesji
local function ScanTradeSkill()
    -- Nowoczesny klient (Forever / Midnight)
    if C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs then
        local base = C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
        local prof = base and base.professionName
        if not prof or prof == "" then return end
        local names = {}
        for _, id in ipairs(C_TradeSkillUI.GetAllRecipeIDs() or {}) do
            local info = C_TradeSkillUI.GetRecipeInfo(id)
            if info and info.learned and info.name then names[#names + 1] = info.name end
        end
        ShareRecipes(prof, names)
        return
    end
    if not (GetNumTradeSkills and GetTradeSkillLine) then return end
    local prof = GetTradeSkillLine()
    if not prof or prof == "UNKNOWN" then return end
    local names = {}
    for i = 1, GetNumTradeSkills() do
        local name, kind = GetTradeSkillInfo(i)
        if name and kind ~= "header" then names[#names + 1] = name end
    end
    ShareRecipes(prof, names)
end

local function ScanCraft()
    if not (GetNumCrafts and GetCraftDisplaySkillLine) then return end
    local prof = GetCraftDisplaySkillLine()
    if not prof or prof == "" then return end
    local names = {}
    for i = 1, GetNumCrafts() do
        local name, _, kind = GetCraftInfo(i)
        if name and kind ~= "header" then names[#names + 1] = name end
    end
    ShareRecipes(prof, names)
end

local scanTimer
local function Debounced(fn)
    if scanTimer then return end
    scanTimer = true
    FOZ:After(1.5, function() scanTimer = nil; pcall(fn) end)
end
FOZ:On("TRADE_SKILL_SHOW", function() Debounced(ScanTradeSkill) end)
FOZ:On("TRADE_SKILL_UPDATE", function() Debounced(ScanTradeSkill) end)
FOZ:On("TRADE_SKILL_LIST_UPDATE", function() Debounced(ScanTradeSkill) end)
FOZ:On("CRAFT_SHOW", function() Debounced(ScanCraft) end)
FOZ:On("CRAFT_UPDATE", function() Debounced(ScanCraft) end)

FOZ:Listen("RECIPES", function() FOZ:RefreshPanel("profs") end)
FOZ:Listen("PROFILE", function() FOZ:RefreshPanel("profs") end)
FOZ:Listen("ROSTER", function() FOZ:RefreshPanel("profs") end)

----------------------------------------------------------------------
-- Panel
----------------------------------------------------------------------
local ICON = {
    Alchemy = "Trade_Alchemy", Blacksmithing = "Trade_BlackSmithing", Enchanting = "Trade_Engraving",
    Engineering = "Trade_Engineering", Herbalism = "Spell_Nature_NatureTouchGrow",
    Leatherworking = "Trade_LeatherWorking", Mining = "Trade_Mining", Skinning = "INV_Misc_Pelt_Wolf_01",
    Tailoring = "Trade_Tailoring", Cooking = "INV_Misc_Food_15", ["First Aid"] = "Spell_Holy_SealOfSalvation",
    Fishing = "Trade_Fishing",
}
local SECONDARY = { Cooking = true, ["First Aid"] = true, Fishing = true }
local SEC_ORDER = { "Cooking", "First Aid", "Fishing" }
local SEC_LABEL = { Cooking = "Gotowanie", ["First Aid"] = "Pierwsza pomoc", Fishing = "Wędkarstwo" }

-- Kolor poziomu umiejętności jak w tabeli gildii: 0 szary, niski czerwony, średni pomarańczowy, wysoki żółty.
local function SkillColor(rank, max)
    if not rank or rank <= 0 then return 0.55, 0.55, 0.55 end
    if max and max > 0 and rank >= max then return 0.1, 0.9, 0.1 end
    if rank >= 225 then return 1, 0.82, 0 end
    if rank >= 150 then return 1, 0.5, 0.1 end
    return 1, 0.1, 0.1
end

local COLS = { -- x, szerokość
    { 4, 150 }, { 158, 116 }, { 278, 116 }, { 398, 90 }, { 492, 90 }, { 586, 86 },
}

FOZ:RegisterPanel("profs", "Rzemiosło", 5, function(parent)
    local p = UI.NewPanel(parent)
    local profFilter, query = nil, ""
    local sortKey = "name"

    local search = UI.EditBox(p, 170, 22, 40)
    search:SetPoint("TOPLEFT", 4, -4)
    local ph = UI.Text(p, "Szukaj receptury...", "GameFontDisableSmall")
    ph:SetPoint("LEFT", search, "LEFT", 8, 0)
    search:SetScript("OnTextChanged", function(s)
        query = s:GetText():lower()
        ph:SetShown(s:GetText() == "")
        p:Refresh()
    end)

    local dd = UI.Dropdown(p, 140, function()
        local items = { { text = "Wszystkie profesje", value = false } }
        local seen = {}
        for _, prof in pairs(FOZ.db.profiles) do
            for _, pr in ipairs(prof.profs or {}) do
                if not seen[pr.name] then seen[pr.name] = true; items[#items + 1] = { text = pr.name, value = pr.name } end
            end
        end
        table.sort(items, function(a, b) return (a.value or "") < (b.value or "") end)
        return items
    end, function(v) profFilter = v or nil; p:Refresh() end)
    dd:SetPoint("LEFT", search, "RIGHT", -6, -2)
    dd:Select(false, "Wszystkie profesje")

    -- Sortowanie tabeli (lista rozwijana): nazwa A-Z albo poziom w wybranej kolumnie, malejąco
    local SORTS = {
        { text = "Sortuj: Postać (A-Z)", value = "name" },
        { text = "Sortuj: Prof. 1", value = 2 },
        { text = "Sortuj: Prof. 2", value = 3 },
        { text = "Sortuj: Cooking", value = 4 },
        { text = "Sortuj: First Aid", value = 5 },
        { text = "Sortuj: Fishing", value = 6 },
        { text = "Sortuj: Wybrana profesja", value = "sel" },
    }
    local sdd = UI.Dropdown(p, 130, function() return SORTS end, function(v) sortKey = v; p:Refresh() end)
    sdd:SetPoint("LEFT", dd, "RIGHT", -26, 0)
    sdd:Select("name", "Sortuj: Postać (A-Z)")

    local hint = UI.Text(p, "Wpisz nazwę receptury, zaznacz wynik i kliknij „Poproś o wykonanie\".", "GameFontDisableSmall")
    hint:SetPoint("TOPRIGHT", p, "TOPRIGHT", -2, -2)
    hint:SetWidth(170)
    hint:SetJustifyH("RIGHT")

    -- Nagłówki tabeli: Postać | Prof. 1 | Prof. 2 | ikony profesji pobocznych
    local heads = {}
    for i, col in ipairs(COLS) do
        local h = UI.Frame(p, col[2] - 2, 26, UI.C.panel)
        h:SetPoint("TOPLEFT", col[1], -36)
        if i <= 3 then
            local t = UI.Text(h, ({ "Postać", "Prof. 1", "Prof. 2" })[i], "GameFontNormal", "CENTER")
            t:SetPoint("CENTER")
        else
            local key = SEC_ORDER[i - 3]
            local ic = h:CreateTexture(nil, "ARTWORK")
            ic:SetSize(20, 20)
            ic:SetPoint("CENTER")
            ic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            ic:SetTexture("Interface\\Icons\\" .. ICON[key])
            h:EnableMouse(true)
            UI.Tooltip(h, function(tip) tip:AddLine(FOZ.T(SEC_LABEL[key]), 1, 0.82, 0) end)
        end
        heads[i] = h
    end
    local recHead = UI.Text(p, "Wyniki wyszukiwania receptur:", "GameFontNormalSmall")
    recHead:SetPoint("TOPLEFT", 6, -44)

    local function whisper(s)
        local who = s.item and (s.item.crafter or s.item.player)
        if who and who ~= FOZ.player then ChatFrame_OpenChat("/w " .. who .. " ") end
    end

    -- Tabela: jeden wiersz na gracza
    local grid = UI.List(p, 676, 14, 28, function(r)
        r.name = UI.Text(r, ""); r.name:SetPoint("LEFT", COLS[1][1], 0); r.name:SetWidth(COLS[1][2] - 6)
        r.cell = {}
        for i = 2, 6 do
            local c = {}
            c.icon = r:CreateTexture(nil, "ARTWORK")
            c.icon:SetSize(22, 22)
            c.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            c.icon:SetPoint("LEFT", COLS[i][1] + 6, 0)
            c.text = UI.Text(r, "", "GameFontNormal")
            c.text:SetPoint("LEFT", c.icon, "RIGHT", 6, 0)
            r.cell[i] = c
        end
        r:SetScript("OnClick", whisper)
    end, function(r, it)
        r.name:SetText(FOZ:ColorName(it.player))
        for i = 2, 6 do
            local c, d = r.cell[i], it.cells[i]
            if d then
                c.icon:SetTexture("Interface\\Icons\\" .. (ICON[d.en] or "INV_Misc_QuestionMark"))
                c.icon:Show()
                c.text:SetTextColor(SkillColor(d.rank, d.max))
                c.text:SetText(d.rank)
            else
                c.icon:Hide()
                c.text:SetTextColor(0.55, 0.55, 0.55)
                c.text:SetText("0")
            end
        end
    end)
    grid:SetPoint("TOPLEFT", 4, -66)

    -- Wyniki wyszukiwania receptur
    local list = UI.List(p, 676, 12, 28, function(r)
        r.a = UI.Text(r, ""); r.a:SetPoint("LEFT", 4, 0); r.a:SetWidth(250)
        r.b = UI.Text(r, ""); r.b:SetPoint("LEFT", 258, 0); r.b:SetWidth(130)
        r.c = UI.Text(r, ""); r.c:SetPoint("LEFT", 392, 0); r.c:SetWidth(150)
        r.d = UI.Text(r, ""); r.d:SetPoint("LEFT", 546, 0); r.d:SetWidth(92)
        r:SetScript("OnClick", function(s) list:Select(s.item); p:UpdateRequest() end)
    end, function(r, it)
        r.a:SetText(it.a); r.b:SetText(FOZ:ColorName(it.crafter)); r.c:SetText(it.c or ""); r.d:SetText(it.d or "")
    end)
    list:SetPoint("TOPLEFT", 4, -66)

    -- Prośba o wykonanie przedmiotu jednym kliknięciem (szept do rzemieślnika + powiadomienie w jego addonie)
    local lastReq = {}
    local reqInfo = UI.Text(p, "", "GameFontHighlightSmall")
    local reqBtn = UI.Button(p, "Poproś o wykonanie", 170, 24, function()
        local it = list.selected
        if not it or not it.crafter then return end
        if it.crafter == FOZ.player then FOZ:Print("To Twoja receptura."); return end
        local m = FOZ.roster[it.crafter]
        if m and not m.online then FOZ:Print(it.crafter .. " jest offline - spróbuj później."); return end
        local key = it.crafter .. ":" .. it.a
        if lastReq[key] and GetTime() - lastReq[key] < 30 then FOZ:Print("Prośba została już wysłana."); return end
        lastReq[key] = GetTime()
        FOZ.SendChat(string.format("Cześć! Czy możesz wykonać dla mnie: %s (%s)? Dziękuję!", it.a, it.c or ""), "WHISPER", nil, it.crafter)
        FOZ.Comm:Send("CRAFTREQ", "WHISPER", it.crafter, it.a, it.c or "")
        FOZ:Print("Wysłano prośbę do " .. it.crafter .. ": |cffffd100" .. it.a .. "|r")
    end)
    reqBtn:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 0, -6)
    reqInfo:SetPoint("LEFT", reqBtn, "RIGHT", 10, 0)
    reqInfo:SetWidth(480)
    reqInfo:SetJustifyH("LEFT")
    function p:UpdateRequest()
        local it = list.selected
        if it and it.crafter then
            reqInfo:SetText(it.a .. " - " .. FOZ:ColorName(it.crafter))
        else
            reqInfo:SetText("|cff999999Zaznacz recepturę i rzemieślnika z listy.|r")
        end
    end

    local note = UI.Text(p, "Receptury i poziomy pojawiają się, gdy gracz z addonem otworzy okno profesji lub zaloguje się.", "GameFontDisableSmall")
    note:SetPoint("BOTTOMLEFT", 6, 6)

    function p:Refresh()
        local roster = FOZ.roster
        local searching = query ~= ""
        grid:SetShown(not searching)
        list:SetShown(searching)
        reqBtn:SetShown(searching)
        reqInfo:SetShown(searching)
        p:UpdateRequest()
        recHead:SetShown(searching)
        for _, h in ipairs(heads) do h:SetShown(not searching) end
        if searching then
            local rows = {}
            for player, profs in pairs(FOZ.db.recipes) do
                for prof, data in pairs(profs) do
                    if not profFilter or profFilter == prof then
                        for _, n in ipairs(data.names) do
                            if n:lower():find(query, 1, true) then
                                local m = roster[player]
                                rows[#rows + 1] = { a = n, crafter = player, c = prof, d = m and (m.online and "|cff55ff55online|r" or "|cff999999offline|r") or "" }
                            end
                        end
                    end
                end
            end
            table.sort(rows, function(x, y) if x.a == y.a then return x.crafter < y.crafter end return x.a < y.a end)
            if #rows > 400 then for i = #rows, 401, -1 do rows[i] = nil end end
            list:SetData(rows)
            return
        end
        local rows = {}
        for player, prof in pairs(FOZ.db.profiles) do
            local cells, n, hit = {}, 0, not profFilter
            for _, pr in ipairs(prof.profs or {}) do
                local en = FOZ:ProfEnglish(pr.name) or pr.name
                local d = { en = en, rank = pr.rank or 0, max = pr.max or 0 }
                if SECONDARY[en] then
                    for k, key in ipairs(SEC_ORDER) do
                        if key == en then cells[3 + k] = d end
                    end
                else
                    n = n + 1
                    if n <= 2 then cells[n + 1] = d end
                end
                if profFilter and pr.name == profFilter then hit = true end
            end
            if hit and next(cells) then
                local sel = -1
                for _, pr in ipairs(prof.profs or {}) do if profFilter and pr.name == profFilter then sel = pr.rank or 0 end end
                rows[#rows + 1] = { player = player, cells = cells, sel = sel }
            end
        end
        local function lvl(r)
            if sortKey == "sel" then return r.sel end
            local c = r.cells[sortKey]
            return c and c.rank or -1
        end
        table.sort(rows, function(x, y)
            if sortKey ~= "name" then
                local a, b = lvl(x), lvl(y)
                if a ~= b then return a > b end
            end
            return x.player < y.player
        end)
        grid:SetData(rows)
    end
    return p
end)

-- Odbiór prośby o wykonanie przedmiotu (od innego gracza z addonem)
FOZ.Comm:Register("CRAFTREQ", function(sender, _, item, prof)
    if not item or item == "" then return end
    FOZ:Toast("Prośba o wykonanie", sender .. ": " .. item .. ((prof and prof ~= "") and (" (" .. prof .. ")") or ""), 8959)
end)
