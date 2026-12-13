-- Fist of Zamon :: Rankingi gildii (TOP 5 poziom i wpłaty) + nakładka
local ADDON, FOZ = ...
local UI = FOZ.UI

function FOZ:TopLevels(n)
    local list = {}
    for _, e in ipairs(self.rosterList) do list[#list + 1] = e end
    table.sort(list, function(a, b)
        if a.level == b.level then return a.name < b.name end
        return a.level > b.level
    end)
    local out = {}
    for i = 1, math.min(n, #list) do out[i] = list[i] end
    return out
end

function FOZ:TopGold(n)
    local list = self:ContributionTotals()
    local out = {}
    for i = 1, math.min(n, #list) do out[i] = list[i] end
    return out
end

local function Lines()
    local a, b = {}, {}
    for i, e in ipairs(FOZ:TopLevels(5)) do
        a[#a + 1] = string.format("%d. %s  |cffffd100%d|r", i, FOZ:ColorName(e.name, e.classFile), e.level)
    end
    for i, e in ipairs(FOZ:TopGold(5)) do
        b[#b + 1] = string.format("%d. %s  %s", i, FOZ:ColorName(e.name), FOZ.Money(e.copper))
    end
    if #a == 0 then a[1] = "|cff999999brak danych|r" end
    if #b == 0 then b[1] = "|cff999999brak wpłat|r" end
    return a, b
end

----------------------------------------------------------------------
-- Nakładka na ekranie (tylko dla uprawnionych rang)
----------------------------------------------------------------------
local overlay
local function UpdateOverlay()
    local show = FOZ.db.settings.overlay and FOZ:HasPerm("overlayRank")
    if not show then
        if overlay then overlay:Hide() end
        return
    end
    if not overlay then
        overlay = UI.Frame(UIParent, 230, 190, { 0, 0, 0, 0.8 })
        overlay:SetMovable(true)
        overlay:EnableMouse(true)
        overlay:SetClampedToScreen(true)
        overlay:RegisterForDrag("LeftButton")
        overlay:SetScript("OnDragStart", overlay.StartMoving)
        overlay:SetScript("OnDragStop", function(s)
            s:StopMovingOrSizing()
            local pt, _, rp, x, y = s:GetPoint()
            FOZ.cdb.overlayPos = { pt, rp, x, y }
        end)
        local pos = FOZ.cdb.overlayPos
        if pos then overlay:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else overlay:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -30, -250) end
        overlay.title = FOZ.WrapFs(overlay:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
        overlay.title:SetPoint("TOPLEFT", 8, -6)
        overlay.title:SetText("Fist of Zamon — TOP 5")
        overlay.body = FOZ.WrapFs(overlay:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
        overlay.body:SetPoint("TOPLEFT", 8, -24)
        overlay.body:SetWidth(214)
        overlay.body:SetJustifyH("LEFT")
        overlay.body:SetJustifyV("TOP")
        overlay.body:SetSpacing(2)
    end
    local a, b = Lines()
    overlay.body:SetText("|cffffd100Poziom:|r\n" .. table.concat(a, "\n") .. "\n\n|cffffd100Wpłaty:|r\n" .. table.concat(b, "\n"))
    overlay:SetHeight(overlay.body:GetStringHeight() + 34)
    overlay:Show()
end

FOZ:Listen("ROSTER", UpdateOverlay)
FOZ:Listen("CONTRIB", UpdateOverlay)
FOZ:Listen("OVERLAY", UpdateOverlay)
FOZ:Listen("PROFILE", UpdateOverlay)

FOZ:RegisterPanel("rank", "Rankingi", 8, function(parent)
    local p = UI.NewPanel(parent)
    local function box(x, title)
        local f = UI.Frame(p, 334, 250, UI.C.panel, { 0.4, 0.33, 0, 1 })
        f:SetPoint("TOPLEFT", x, -4)
        local t = FOZ.WrapFs(f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"))
        t:SetPoint("TOPLEFT", 12, -10)
        t:SetText(title)
        f.body = FOZ.WrapFs(f:CreateFontString(nil, "OVERLAY", "GameFontHighlight"))
        f.body:SetPoint("TOPLEFT", 12, -44)
        f.body:SetWidth(310)
        f.body:SetJustifyH("LEFT")
        f.body:SetJustifyV("TOP")
        f.body:SetSpacing(10)
        return f
    end
    local lv = box(4, "TOP 5 — poziom")
    local gd = box(344, "TOP 5 — wpłaty")
    local note = UI.Text(p, "Przy równym poziomie kolejność jest alfabetyczna (gra nie udostępnia doświadczenia innych graczy).\nWpłaty są grupowane wg postaci main (jeśli gracz ją ustawił) i obejmują tylko zarejestrowane wpłaty.", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", lv, "BOTTOMLEFT", 4, -8)
    note:SetWidth(660)
    local ov = UI.Toggle(p, "Nakładka na ekranie", 190, function() return FOZ.db.settings.overlay end, function(v)
        FOZ.db.settings.overlay = v
        FOZ:Fire("OVERLAY")
    end)
    ov:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -12)
    local ovNote = UI.Text(p, "", "GameFontDisableSmall")
    ovNote:SetPoint("LEFT", ov, "RIGHT", 10, 0)

    function p:Refresh()
        local a, b = Lines()
        lv.body:SetText(table.concat(a, "\n"))
        gd.body:SetText(table.concat(b, "\n"))
        ov:Paint()
        ovNote:SetText(FOZ:HasPerm("overlayRank") and "" or "Twoja ranga nie ma dostępu do nakładki (ustawia Mistrz Gildii).")
    end
    return p
end)
