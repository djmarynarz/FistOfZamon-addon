-- Fist of Zamon :: Dostęp tylko dla członków gildii, wybór języka, prośba o zaproszenie
local ADDON, FOZ = ...
local UI, Comm = FOZ.UI, FOZ.Comm

FOZ.GUILD = "Fist of Zamon"
FOZ.JOIN_CHANNEL = "FoZJoin"
-- Postacie, do których wysyłany jest szept z prośbą o zaproszenie (opcjonalnie, np. { "Nick1", "Nick2" }).
FOZ.CONTACTS = {}
FOZ.active = false

local T = function(s) return FOZ.T and FOZ.T(s) or s end

function FOZ:IsMember()
    if not IsInGuild() then return false end
    local g = GetGuildInfo("player")
    return g ~= nil and g == FOZ.GUILD
end

----------------------------------------------------------------------
-- Kanał do próśb o zaproszenie (niewidoczny w oknach czatu)
----------------------------------------------------------------------
local function JoinChannel()
    pcall(JoinChannelByName, FOZ.JOIN_CHANNEL)
    for i = 1, (NUM_CHAT_WINDOWS or 1) do
        local cf = _G["ChatFrame" .. i]
        if cf and ChatFrame_RemoveChannel then pcall(ChatFrame_RemoveChannel, cf, FOZ.JOIN_CHANNEL) end
    end
end

local sendAddon = (C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage
local registerPrefix = (C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix) or RegisterAddonMessagePrefix
if registerPrefix then pcall(registerPrefix, FOZ.prefix) end

local lastRequest = 0
function FOZ:RequestInvite()
    if GetTime() - lastRequest < 120 then
        FOZ:Print(T("Prośba została już wysłana. Poczekaj chwilę na zaproszenie do gildii."))
        return
    end
    lastRequest = GetTime()
    JoinChannel()
    local _, class = UnitClass("player")
    local msg = table.concat({ "JOINREQ", UnitName("player"), UnitLevel("player") or 0, class or "" }, "~")
    local tries = 0
    local function try()
        tries = tries + 1
        local id = GetChannelName(FOZ.JOIN_CHANNEL)
        if id and id > 0 and sendAddon then
            pcall(sendAddon, FOZ.prefix, msg, "CHANNEL", id)
            -- druga próba po chwili, na wypadek gdyby oficerowie dopiero dołączali do kanału
            C_Timer.After(20, function()
                local id2 = GetChannelName(FOZ.JOIN_CHANNEL)
                if id2 and id2 > 0 then pcall(sendAddon, FOZ.prefix, msg, "CHANNEL", id2) end
            end)
            for _, who in ipairs(FOZ.CONTACTS) do
                pcall(SendChatMessage, "Cześć! Mam addon Fist of Zamon - poproszę o zaproszenie do gildii. / Hi! I have the Fist of Zamon addon - please invite me to the guild.", "WHISPER", nil, who)
            end
            FOZ:Print(T("Wysłano prośbę o zaproszenie do gildii. Jeśli oficer jest online, zaproszenie pojawi się w ciągu chwili — zaakceptuj je."))
        elseif tries < 12 then
            if tries % 4 == 0 then JoinChannel() end
            C_Timer.After(1, try)
        else
            lastRequest = 0
            FOZ:Print(T("Nie udało się dołączyć do kanału próśb. Spróbuj ponownie za chwilę lub napisz do oficera gildii."))
        end
    end
    C_Timer.After(2, try)
end

-- Odbiór próśb: KAŻDY oficer (i wyżej) dostaje powiadomienie; zaproszenie wysyła automatycznie,
-- jeśli ma prawo zapraszania i auto-zapraszanie jest włączone, w przeciwnym razie pokazuje okno z przyciskiem "Zaproś".
local seen = {}
local pending = {}     -- kolejka próśb oczekujących na akceptację: { name, level, class }
local invFrame

local function DoInvite(name)
    local invite = (C_GuildInfo and C_GuildInfo.Invite) or GuildInvite
    if invite then pcall(invite, name) end
end

local function Remove(name)
    for i = #pending, 1, -1 do if pending[i].name == name then table.remove(pending, i) end end
end

local ShowNext
local function Resolve(name, accepted)
    Remove(name)
    if invFrame and invFrame.cur == name then invFrame:Hide() end
    ShowNext()
end

local function BuildInviteWindow()
    local f = UI.Frame(UIParent, 380, 150, UI.C.bg, nil, "FOZInviteFrame")
    f:SetPoint("TOP", 0, -180)
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f.title = FOZ.WrapFs(f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"))
    f.title:SetPoint("TOP", 0, -18)
    f.title:SetText("Prośba o zaproszenie")
    f.text = FOZ.WrapFs(f:CreateFontString(nil, "OVERLAY", "GameFontHighlight"))
    f.text:SetPoint("TOP", 0, -48)
    f.text:SetWidth(340)
    f.count = FOZ.WrapFs(f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"))
    f.count:SetPoint("TOP", 0, -76)
    f.yes = UI.Button(f, "Akceptuj", 130, 26, function()
        local n = f.cur
        if not n then return end
        if not (CanGuildInvite and CanGuildInvite()) then FOZ:Print(T("Nie masz prawa zapraszania do gildii.")); return end
        DoInvite(n)
        Comm:Send("JOINRES", "GUILD", nil, n, "A")
        FOZ:Print(string.format("%s: %s", T("Zaakceptowano prośbę"), n))
        Resolve(n, true)
    end)
    f.yes:SetPoint("BOTTOMLEFT", 36, 20)
    f.no = UI.Button(f, "Odrzuć", 130, 26, function()
        local n = f.cur
        if not n then return end
        Comm:Send("JOINRES", "GUILD", nil, n, "D")
        FOZ:Print(string.format("%s: %s", T("Odrzucono prośbę"), n))
        Resolve(n, false)
    end)
    f.no:SetPoint("BOTTOMRIGHT", -36, 20)
    return f
end

ShowNext = function()
    local r = pending[1]
    if not r then return end
    invFrame = invFrame or BuildInviteWindow()
    invFrame.cur = r.name
    invFrame.text:SetText(string.format("|cffffd100%s|r  (%s %s)", r.name, FOZ.T("Poziom") .. " " .. tostring(r.level or "?"), r.class or ""))
    invFrame.count:SetText(#pending > 1 and string.format("+ %d", #pending - 1) or "")
    invFrame:Show()
end

-- Prośby akceptują wyłącznie Mistrz Gildii i oficerowie (ranga <= "Narzędzia oficerskie").
Comm:Register("JOINREQ", function(sender, channel, name, level, class)
    if channel ~= "CHANNEL" or not FOZ.active then return end
    if not FOZ:IsOfficer() then return end
    name = FOZ.Short(sender)   -- nazwa z nadawcy (wiarygodna, pełna), nie z treści wiadomości
    if seen[name] and GetTime() - seen[name] < 120 then return end
    seen[name] = GetTime()
    FOZ:Print(string.format("|cffffd100[%s]|r %s %s", FOZ.T("Prośba o zaproszenie"), name, FOZ.T("prosi o dołączenie do gildii.")))
    FOZ:Toast(T("Prośba o zaproszenie"), name .. " " .. T("prosi o dołączenie do gildii."), 8959)
    if FOZ.db.settings.autoInvite == true and CanGuildInvite and CanGuildInvite() then
        -- opcjonalnie: automatyczne zaproszenie bez akceptacji (domyślnie wyłączone)
        C_Timer.After(math.random() * 3, function() DoInvite(name) end)
        return
    end
    Remove(name)
    pending[#pending + 1] = { name = name, level = level, class = class }
    if not (invFrame and invFrame:IsShown()) then ShowNext() elseif invFrame.count then invFrame.count:SetText(string.format("+ %d", #pending - 1)) end
end)

-- Inny oficer już rozpatrzył prośbę: zamknij ją u pozostałych
Comm:Register("JOINRES", function(sender, _, name, result)
    if not name then return end
    local had = false
    for _, r in ipairs(pending) do if r.name == name then had = true end end
    if not had then return end
    FOZ:Print(string.format("%s: %s (%s)", (result == "A") and T("Zaakceptowano prośbę") or T("Odrzucono prośbę"), name, sender))
    Resolve(name, result == "A")
end)

----------------------------------------------------------------------
-- Okno dla osób spoza gildii
----------------------------------------------------------------------
local joinFrame
function FOZ:ShowJoin()
    if not joinFrame then
        local f = UI.Frame(UIParent, 440, 280, UI.C.bg, nil, "FOZJoinFrame")
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        tinsert(UISpecialFrames, "FOZJoinFrame")
        local title = FOZ.WrapFs(f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"))
        title:SetPoint("TOP", 0, -22)
        f.title = UI.WrapFs and UI.WrapFs(title) or title
        local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
        close:SetScript("OnClick", function() f:Hide() end)
        f.text = UI.Text(f, "", "GameFontHighlight")
        f.text:SetPoint("TOPLEFT", 28, -60)
        f.text:SetWidth(380)
        f.text:SetJustifyV("TOP")
        f.text:SetJustifyH("LEFT")
        f.req = UI.Button(f, "Poproś o zaproszenie do gildii", 230, 28, function(b)
            FOZ:RequestInvite()
            b:SetOn(false)
            C_Timer.After(120, function() b:SetOn(true) end)
        end)
        f.req:SetPoint("BOTTOM", 0, 56)
        f.ok = UI.Button(f, "Zamknij", 110, 24, function() f:Hide() end)
        f.ok:SetPoint("BOTTOM", 0, 22)
        joinFrame = f
    end
    joinFrame.title:SetText("Fist of Zamon")
    joinFrame.text:SetText("Ten addon jest przeznaczony wyłącznie dla członków gildii Fist of Zamon.\n\nKliknij przycisk poniżej, aby poprosić o zaproszenie — jeśli oficer gildii jest online, dostaniesz je automatycznie. Możesz też napisać do oficera gildii.")
    joinFrame:Show()
end

----------------------------------------------------------------------
-- Wybór języka (pierwsze uruchomienie)
----------------------------------------------------------------------
local langFrame
function FOZ:ShowLanguage(onDone)
    if langFrame then langFrame:Show() return end
    local f = UI.Frame(UIParent, 380, 200, UI.C.bg, nil, "FOZLanguageFrame")
    f:SetPoint("CENTER")
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:EnableMouse(true)
    local title = FOZ.WrapFs(f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"))
    title:SetPoint("TOP", 0, -22)
    title:SetText("Fist of Zamon")
    local sub = FOZ.WrapFs(f:CreateFontString(nil, "OVERLAY", "GameFontHighlight"))
    sub:SetPoint("TOP", 0, -56)
    sub:SetText("Choose your language  /  Wybierz język")
    local function pick(lang)
        FOZ.db.settings.lang = lang
        FOZ.lang = lang
        f:Hide()
        if onDone then onDone() end
    end
    local en = UI.Button(f, "English", 140, 34, function() pick("en") end)
    en:SetPoint("BOTTOMLEFT", 36, 56)
    local pl = UI.Button(f, "Polski", 140, 34, function() pick("pl") end)
    pl:SetPoint("BOTTOMRIGHT", -36, 56)
    local note = FOZ.WrapFs(f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"))
    note:SetPoint("BOTTOM", 0, 14)
    note:SetWidth(330)
    note:SetJustifyH("CENTER")
    note:SetText("You can change it later in Settings / Możesz to zmienić w Ustawieniach")
    langFrame = f
end

function FOZ:SetLanguage(lang)
    self.db.settings.lang = lang
    self.lang = lang
    ReloadUI()
end

----------------------------------------------------------------------
-- Aktywacja
----------------------------------------------------------------------
local function Activate()
    if FOZ.active then return end
    FOZ.active = true
    if joinFrame then joinFrame:Hide() end
    for _, fn in ipairs(FOZ.initFuncs) do
        local ok, err = pcall(fn)
        if not ok then FOZ:Print("|cffff5555" .. T("Błąd modułu:") .. "|r " .. tostring(err)) end
    end
    FOZ:Print(T("wersja") .. " " .. FOZ.version .. " " .. T("wczytana. Wpisz |cffffd100/foz|r, aby otworzyć okno."))
    if C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() end
    C_Timer.After(5, JoinChannel)
    C_Timer.After(3, function() FOZ.Comm:LearnName() end)
    C_Timer.After(20, function() if FOZ.whoamiNonce then FOZ.Comm:LearnName() end end)
    -- kanał mógł zostać opuszczony (np. po przeładowaniu czatu) - sprawdzaj co 2 minuty
    C_Timer.NewTicker(120, function()
        local id = GetChannelName(FOZ.JOIN_CHANNEL)
        if not id or id == 0 then JoinChannel() end
    end)
end

local warned
local function Evaluate(final)
    if FOZ.active then return end
    if FOZ:IsMember() then Activate() return end
    if final and not warned then
        warned = true
        FOZ:Print(T("Ten addon działa tylko dla członków gildii Fist of Zamon. Wpisz |cffffd100/foz|r, aby poprosić o zaproszenie."))
        FOZ:ShowJoin()
    end
end

function FOZ:Boot()
    if not self.db.settings.lang then
        self:ShowLanguage(function() FOZ:Boot() end)
        return
    end
    self.lang = self.db.settings.lang
    self.booted = true
    Evaluate(false)
    C_Timer.After(4, function() Evaluate(false) end)
    C_Timer.After(15, function() Evaluate(true) end)
end

FOZ:On("PLAYER_GUILD_UPDATE", function()
    if FOZ.booted then Evaluate(false) end
end)
