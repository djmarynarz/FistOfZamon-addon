-- Fist of Zamon :: Czat gildii, wzmianki, ogłoszenia
local ADDON, FOZ = ...
local UI, Comm = FOZ.UI, FOZ.Comm

local lines = {}     -- bufor, zanim okno zostanie zbudowane
local MAXLINES = 200
local chatFrame      -- ScrollingMessageFrame
local strip          -- pasek z klikalnymi linkami (ScrollingMessageFrame)

local function AddLine(text)
    lines[#lines + 1] = text
    while #lines > MAXLINES do table.remove(lines, 1) end
    if strip and text:find("|H", 1, true) then strip:AddMessage((text:gsub("^|cff888888[%d%.: ]+|r ", ""))) end
    if chatFrame then chatFrame:AddMessage(text) end
end

FOZ.ChatLine = function(text) AddLine(text) end
local function Stamp() return "|cff888888" .. date("%d.%m %H:%M") .. "|r " end

local function IsMention(msg)
    local me = FOZ.player:lower()
    local low = msg:lower()
    if low:find("@" .. me, 1, true) then return true end
    return low:find("%f[%w]" .. me .. "%f[%W]") ~= nil
end

-- Okno z zaznaczalnym tekstem (Ctrl+C kopiuje do schowka).
local copyBox
local function Plain(text)
    -- linki: zostaw sam tekst [Nazwa]; potem usuń wszystkie kody kolorów (też nowe |cn...: z Midnight)
    text = text:gsub("|H[^|]*|h(.-)|h", "%1")
    text = text:gsub("|cn[^:|]*:", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    text = text:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|K.-|k", "?"):gsub("|n", " ")
    -- każdy pozostały znak | zamień na || (dosłowny), żeby pole tekstowe nie wykonało żadnego kodu i nie zmieniło koloru
    text = text:gsub("|", "||")
    return text
end
local function ShowCopy(text, title)
    if not copyBox then
        local f = UI.Frame(UIParent, 560, 330, UI.C.bg, nil, "FOZCopyFrame")
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        tinsert(UISpecialFrames, "FOZCopyFrame")
        f.title = FOZ.WrapFs(f:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
        f.title:SetPoint("TOP", 0, -16)
        local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
        close:SetScript("OnClick", function() f:Hide() end)
        local sf = CreateFrame("ScrollFrame", "FOZCopyScroll", f, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 20, -44)
        sf:SetPoint("BOTTOMRIGHT", -40, 50)
        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetAutoFocus(false)
        eb:SetFontObject("ChatFontNormal")
        eb:SetWidth(490)
        eb:SetMaxLetters(0)
        eb:SetScript("OnEscapePressed", function() f:Hide() end)
        eb:SetScript("OnCursorChanged", function(self, _, y, _, h)
            local off = sf:GetVerticalScroll()
            if -y < off then sf:SetVerticalScroll(-y) elseif -y + h > off + sf:GetHeight() then sf:SetVerticalScroll(-y + h - sf:GetHeight()) end
        end)
        sf:SetScrollChild(eb)
        f.edit = eb
        local hint = UI.Text(f, "Zaznacz tekst i naciśnij Ctrl+C. Wklej w przeglądarce Ctrl+V.", "GameFontDisableSmall")
        hint:SetPoint("BOTTOMLEFT", 22, 20)
        local all = UI.Button(f, "Zaznacz wszystko", 130, 22, function() eb:SetFocus(); eb:HighlightText() end)
        all:SetPoint("BOTTOMRIGHT", -22, 16)
        copyBox = f
    end
    copyBox.title:SetText(title or "Kopiowanie tekstu")
    copyBox:Show()
    copyBox.edit:SetText(text or "")
    copyBox.edit:SetFocus()
    copyBox.edit:HighlightText()
end
FOZ.ShowCopy = ShowCopy

local function OnGuild(msg, sender, _, _, _, _, _, _, _, _, _, guid)
    if FOZ.IsSecret(msg) or FOZ.IsSecret(sender) then return end
    local name = FOZ.Short(sender)
    local m = FOZ.roster[name]
    local mention = name ~= FOZ.player and IsMention(msg)
    local text = Stamp() .. "|cff40ff40[" .. FOZ.T("Gildia") .. "]|r " .. FOZ:ColorName(name, m and m.classFile) .. ": " .. (mention and "|cffffff00» " .. msg .. "|r" or msg)
    AddLine(text)
    if mention and FOZ.db.settings.notifyMentions then
        FOZ:Toast("Wzmianka od " .. name, msg:sub(1, 90), 3081)
    end
end
FOZ:On("CHAT_MSG_GUILD", OnGuild)

FOZ:On("CHAT_MSG_OFFICER", function(msg, sender)
    if FOZ.IsSecret(msg) or FOZ.IsSecret(sender) then return end
    local name = FOZ.Short(sender)
    AddLine(Stamp() .. "|cff40c040[" .. FOZ.T("Oficer") .. "]|r " .. FOZ:ColorName(name) .. ": " .. msg)
end)

-- Ogłoszenia (tylko oficerowie)
Comm:Register("ANN", function(sender, _, text)
    if next(FOZ.roster) and not FOZ:IsOfficer(sender) then return end
    AddLine(Stamp() .. "|cffffd100[" .. FOZ.T("OGŁOSZENIE") .. " " .. sender .. "]|r |cffffe680" .. (text or "") .. "|r")
    FOZ:Toast("Ogłoszenie gildii", (text or ""):sub(1, 110), 8959)
    FOZ:Print("|cffffd100OGŁOSZENIE od " .. sender .. ":|r " .. (text or ""))
end)

-- Historia czatu zapisana między sesjami: wiadomości z poprzednich logowań + separator "nowa sesja".
FOZ:OnInit(function()
    FOZ.db.chatLog = FOZ.db.chatLog or {}
    local pending = lines
    lines = FOZ.db.chatLog
    if #lines > 0 then lines[#lines + 1] = "|cff888888" .. string.rep("-", 6) .. " " .. FOZ.T("Nowa sesja") .. " " .. date("%d.%m %H:%M") .. " " .. string.rep("-", 6) .. "|r" end
    for _, l in ipairs(pending) do lines[#lines + 1] = l end
    while #lines > MAXLINES do table.remove(lines, 1) end
    if chatFrame then chatFrame:AddMessage("") end
end)

FOZ:OnInit(function()
    local function insert(link)
        local eb = FOZ.chatInput
        if eb and eb:HasFocus() and link then eb:Insert(link) end
    end
    if hooksecurefunc then
        if ChatFrameUtil and ChatFrameUtil.InsertLink then
            hooksecurefunc(ChatFrameUtil, "InsertLink", insert)
        elseif ChatEdit_InsertLink then
            hooksecurefunc("ChatEdit_InsertLink", insert)
        end
    end
end)

FOZ:RegisterPanel("chat", "Czat gildii", 4, function(parent)
    local p = UI.NewPanel(parent)
    local box = UI.Frame(p, 676, 332, UI.C.panel, { 0.4, 0.33, 0, 1 })
    box:SetPoint("TOPLEFT", 4, -4)
    -- Czat jako tylko-do-odczytu pole tekstowe: tekst można zaznaczać myszą (przeciąganie) i kopiować Ctrl+C.
    local sf = CreateFrame("ScrollFrame", "FOZChatScroll", box, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 8, -8)
    sf:SetPoint("BOTTOMRIGHT", -28, 8)
    local eb = CreateFrame("EditBox", nil, sf)
    eb:SetMultiLine(true)
    eb:SetAutoFocus(false)
    eb:SetFontObject("ChatFontNormal")
    eb:SetWidth(630)
    eb:SetMaxLetters(0)
    eb:SetTextInsets(2, 2, 2, 2)
    -- domyślny kolor czatu gildii z gry (ChatTypeInfo), zamiast koloru pola tekstowego
    local ci = ChatTypeInfo and ChatTypeInfo["GUILD"]
    if ci then eb:SetTextColor(ci.r, ci.g, ci.b) else eb:SetTextColor(0.25, 1, 0.25) end
    sf:SetScrollChild(eb)
    local fixed = ""
    eb:SetScript("OnTextChanged", function(self, user)
        if user and self:GetText() ~= fixed then
            local pos = self:GetCursorPosition()
            self:SetText(fixed)
            self:SetCursorPosition(math.min(pos, #fixed))
        end
    end)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnCursorChanged", function(self, _, y, _, h)
        if not self:HasFocus() then return end
        local off = sf:GetVerticalScroll()
        if -y < off then sf:SetVerticalScroll(-y)
        elseif -y + h > off + sf:GetHeight() then sf:SetVerticalScroll(-y + h - sf:GetHeight()) end
    end)
    local function Redraw()
        local atBottom = sf:GetVerticalScroll() >= sf:GetVerticalScrollRange() - 4
        local out = {}
        for i, l in ipairs(lines) do out[i] = Plain(l) end
        fixed = table.concat(out, "\n")
        eb:SetText(fixed)
        if atBottom and not eb:HasFocus() then
            C_Timer.After(0, function() sf:SetVerticalScroll(sf:GetVerticalScrollRange()) end)
        end
    end
    chatFrame = { AddMessage = Redraw }
    Redraw()

    -- Pasek z linkami: ostatnie wiadomości zawierające linki (przedmioty itp.); najedź = podgląd, klik = otwórz.
    local sbar = UI.Frame(p, 676, 66, UI.C.panel, { 0.4, 0.33, 0, 1 })
    sbar:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -4)
    local sl = UI.Text(sbar, "Linki z czatu (najedź kursorem, aby podejrzeć przedmiot):", "GameFontDisableSmall")
    sl:SetPoint("TOPLEFT", 6, -4)
    local smf = CreateFrame("ScrollingMessageFrame", nil, sbar)
    smf:SetPoint("TOPLEFT", 6, -18)
    smf:SetPoint("BOTTOMRIGHT", -6, 4)
    smf:SetFontObject("ChatFontNormal")
    smf:SetJustifyH("LEFT")
    smf:SetFading(false)
    smf:SetMaxLines(60)
    smf:SetInsertMode("BOTTOM")
    smf:EnableMouseWheel(true)
    smf:SetScript("OnMouseWheel", function(self, d) if d > 0 then self:ScrollUp() else self:ScrollDown() end end)
    smf:SetHyperlinksEnabled(true)
    smf:SetScript("OnHyperlinkEnter", function(self, link)
        GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
        if not pcall(GameTooltip.SetHyperlink, GameTooltip, link) then GameTooltip:Hide() else GameTooltip:Show() end
    end)
    smf:SetScript("OnHyperlinkLeave", function() GameTooltip:Hide() end)
    smf:SetScript("OnHyperlinkClick", function(self, link, text, button)
        if SetItemRef then pcall(SetItemRef, link, text, button, self) end
    end)
    strip = smf
    for _, l in ipairs(lines) do
        if l:find("|H", 1, true) then smf:AddMessage((l:gsub("^|cff888888[%d%.: ]+|r ", ""))) end
    end

    local input = UI.EditBox(p, 520, 24, 255)
    input:SetPoint("TOPLEFT", sbar, "BOTTOMLEFT", 0, -6)
    input:SetScript("OnEnterPressed", function(s)
        local t = s:GetText()
        if t and t ~= "" and IsInGuild() then FOZ.SendChat(t, "GUILD") end
        s:SetText("")
    end)
    FOZ.chatInput = input
    local hint = UI.Text(p, "Wpisz wiadomość i naciśnij Enter. Shift+klik wstawia link do przedmiotu. Tekst czatu można zaznaczyć myszą i skopiować Ctrl+C. Linki widać w pasku nad polem wpisywania. Wzmianka: @Nazwa.", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", input, "BOTTOMLEFT", 2, -4)

    local send = UI.Button(p, "Wyślij", 70, 24, function()
        local t = input:GetText()
        if t ~= "" and IsInGuild() then FOZ.SendChat(t, "GUILD") end
        input:SetText("")
    end)
    send:SetPoint("LEFT", input, "RIGHT", 6, 0)

    local ann = UI.Button(p, "Ogłoszenie", 76, 24, function()
        local t = FOZ.Clean(input:GetText())
        if t == "" then FOZ:Print("Wpisz treść ogłoszenia w polu czatu."); return end
        Comm:Send("ANN", "GUILD", nil, t:sub(1, 200))
        AddLine(Stamp() .. "|cffffd100[" .. FOZ.T("OGŁOSZENIE") .. " " .. FOZ.player .. "]|r |cffffe680" .. t .. "|r")
        input:SetText("")
    end)
    ann:SetPoint("LEFT", send, "RIGHT", 6, 0)
    p.ann = ann

    function p:Refresh() ann:SetShown(FOZ:IsOfficer()) end
    return p
end)
