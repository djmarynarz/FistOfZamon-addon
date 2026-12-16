-- Fist of Zamon :: Core
local ADDON, FOZ = ...
_G.FistOfZamon = FOZ

FOZ.name    = "Fist of Zamon"
FOZ.version = "1.0.60"
FOZ.prefix  = "FOZ1"
FOZ.ICON    = "Interface\\AddOns\\FistOfZamon\\Media\\icon"
FOZ.player  = UnitName("player")

FOZ.panels, FOZ.panelOrder = {}, {}
FOZ.initFuncs, FOZ.handlers, FOZ.listeners, FOZ.syncProviders = {}, {}, {}, {}

----------------------------------------------------------------------
-- Domyślne ustawienia
----------------------------------------------------------------------
local defaults = {
    settings = {
        scale = 1, minimapAngle = 210, minimapHide = false, sounds = true,
        notifyLevels = true, notifyMentions = true, pvpAlerts = true,
        overlay = false, mapPins = true,
    },
    -- Uprawnienia oparte o indeks rangi gildii (0 = Mistrz Gildii). Ustawia GM.
    perm = { officerRank = 1, overlayRank = 1, bankRank = 2, eventRank = 9, ts = 0 },
    profiles = {}, recipes = {}, recipeHash = {}, events = {}, banks = {},
    contribLog = {}, recruits = {},
}
local charDefaults = {
    main = "", about = "", isBank = false, shareLocation = false,
    reminded = {}, recruitMsg = "Gildia Fist of Zamon przyjmuje nowych graczy! Napisz do mnie szept.",
    overlayPos = nil, bankReqs = {},
}

local function CopyDefaults(src, dst)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

----------------------------------------------------------------------
-- Zdarzenia / callbacki
----------------------------------------------------------------------
local ef = CreateFrame("Frame")
local ALWAYS = { ADDON_LOADED = true, PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true, PLAYER_GUILD_UPDATE = true }
ef:SetScript("OnEvent", function(_, event, ...)
    if not FOZ.active and not ALWAYS[event] then return end
    local list = FOZ.handlers[event]
    if list then
        for i = 1, #list do
            local ok, err = pcall(list[i], ...)
            if not ok then FOZ:Print("|cffff5555Błąd (" .. event .. "):|r " .. tostring(err)) end
        end
    end
end)

function FOZ:On(event, fn)
    if not self.handlers[event] then
        self.handlers[event] = {}
        pcall(ef.RegisterEvent, ef, event)
    end
    table.insert(self.handlers[event], fn)
end

function FOZ:OnInit(fn) table.insert(self.initFuncs, fn) end

function FOZ:Listen(name, fn)
    self.listeners[name] = self.listeners[name] or {}
    table.insert(self.listeners[name], fn)
end

function FOZ:Fire(name, ...)
    local list = self.listeners[name]
    if list then
        for i = 1, #list do
            local ok, err = pcall(list[i], ...)
            if not ok then self:Print("|cffff5555Błąd (" .. name .. "):|r " .. tostring(err)) end
        end
    end
end

function FOZ:RegisterSyncProvider(fn) table.insert(self.syncProviders, fn) end

----------------------------------------------------------------------
-- Narzędzia
----------------------------------------------------------------------
function FOZ:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[Fist of Zamon]|r " .. (FOZ.T and FOZ.T(tostring(msg)) or tostring(msg)))
end

function FOZ.Short(name)
    if not name then return name end
    if Ambiguate then return Ambiguate(name, "short") end
    return name:match("^[^-]+") or name
end

-- Usuwa znaki zarezerwowane przez protokół komunikacji.
function FOZ.Clean(s)
    return (tostring(s or ""):gsub("[~%^|\r\n]", " "))
end

-- Opakowania API (Forever działa na nowoczesnym kliencie; zostawiamy też zgodność wsteczną)
function FOZ.GetItemInfo(id)
    if C_Item and C_Item.GetItemInfo then return C_Item.GetItemInfo(id) end
    if GetItemInfo then return GetItemInfo(id) end
end
function FOZ.GetItemInfoInstant(id)
    if C_Item and C_Item.GetItemInfoInstant then return C_Item.GetItemInfoInstant(id) end
    if GetItemInfoInstant then return GetItemInfoInstant(id) end
end
function FOZ.SendChat(text, chatType, lang, target)
    if C_ChatInfo and C_ChatInfo.SendChatMessage then return C_ChatInfo.SendChatMessage(text, chatType, lang, target) end
    return SendChatMessage(text, chatType, lang, target)
end
-- "Sekretne wartości" nowoczesnego klienta: nie wolno ich porównywać ani sklejać.
function FOZ.IsSecret(v)
    return issecretvalue ~= nil and issecretvalue(v) or false
end

function FOZ.Money(copper)
    copper = copper or 0
    if C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then return C_CurrencyInfo.GetCoinTextureString(copper) end
    if GetCoinTextureString then return GetCoinTextureString(copper) end
    return string.format("%dg %ds %dc", math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100)
end

function FOZ.ClassHex(classFile)
    local c = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
    if c then return string.format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255) end
    return "|cffffffff"
end

function FOZ:ColorName(name, classFile)
    if not classFile then
        local m = self.roster and self.roster[name]
        classFile = m and m.classFile
    end
    return FOZ.ClassHex(classFile) .. name .. "|r"
end

function FOZ.Ago(seconds)
    seconds = math.max(0, seconds or 0)
    if seconds < 60 then return "przed chwilą" end
    if seconds < 3600 then return math.floor(seconds / 60) .. " min temu" end
    if seconds < 86400 then return math.floor(seconds / 3600) .. " godz. temu" end
    return math.floor(seconds / 86400) .. " dni temu"
end

function FOZ:After(sec, fn) C_Timer.After(sec, fn) end

function FOZ:Sound(id)
    if self.db and self.db.settings.sounds then pcall(PlaySound, id) end
end

-- Numer tygodnia (start w środę, ok. resetu serwerów EU)
function FOZ.WeekKey(t)
    return math.floor(((t or time()) - 6 * 86400) / 604800)
end

----------------------------------------------------------------------
-- Uprawnienia (indeks rangi: 0 = GM)
----------------------------------------------------------------------
function FOZ:MyRank()
    local _, _, idx = GetGuildInfo("player")
    return idx
end

-- Przenosi dane zapisane pod starą (krótką) nazwą własnej postaci na pełną nazwę
function FOZ:MigrateName(old, new)
    if not old or not new or old == new then return end
    for _, key in ipairs({ "profiles", "pvp", "recruitsSelf" }) do
        local t = self.db[key]
        if t and t[old] then
            if not t[new] then t[new] = t[old] end
            t[old] = nil
        end
    end
    for _, ev in pairs(self.db.events or {}) do
        if ev.creator == old then ev.creator = new end
        for _, f in ipairs({ "signups", "roles" }) do
            local t = ev[f]
            if t and t[old] then if not t[new] then t[new] = t[old] end t[old] = nil end
        end
    end
end

function FOZ:RankOf(name)
    if not name then return self:MyRank() end
    name = FOZ.Short(name)
    if name == FOZ.player then return self:MyRank() end
    local m = self.roster and self.roster[name]
    return m and m.rankIndex
end

function FOZ:HasPerm(key, name)
    local r = self:RankOf(name)
    if r == nil then
        -- własna ranga nieznana (np. tuż po zalogowaniu): prawa "dla wszystkich" nadal obowiązują
        return (self.db.perm[key] or 0) >= 9 and (name == nil or name == self.player)
    end
    return r <= (self.db.perm[key] or 0)
end

function FOZ:IsOfficer(name) return self:HasPerm("officerRank", name) end
function FOZ:IsGM(name) return self:RankOf(name) == 0 end

----------------------------------------------------------------------
-- Inicjalizacja
----------------------------------------------------------------------
FOZ:On("ADDON_LOADED", function(name)
    if name ~= ADDON then return end
    FistOfZamonDB = FistOfZamonDB or {}
    FistOfZamonCharDB = FistOfZamonCharDB or {}
    CopyDefaults(defaults, FistOfZamonDB)
    CopyDefaults(charDefaults, FistOfZamonCharDB)
    FOZ.db, FOZ.cdb = FistOfZamonDB, FistOfZamonCharDB
end)

FOZ:On("PLAYER_LOGIN", function()
    FOZ.player = UnitName("player")
    -- Nazwy postaci mogą mieć dwa człony ("Imię Nazwisko"); UnitName bywa krótsze niż nazwa w składzie/wiadomościach.
    -- Pełną nazwę uczymy się z własnej wiadomości (WHOAMI) i zapamiętujemy.
    local fn = FOZ.cdb.fullName
    if fn and fn:sub(1, #FOZ.player) == FOZ.player then FOZ.player = fn end
    FOZ.lang = FOZ.db.settings.lang
    FOZ:Boot()
end)

----------------------------------------------------------------------
-- Komendy
----------------------------------------------------------------------
SLASH_FISTOFZAMON1 = "/foz"
SLASH_FISTOFZAMON2 = "/zamon"
SlashCmdList["FISTOFZAMON"] = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    local UI = FOZ.UI
    if not FOZ.active then
        if not FOZ.db.settings.lang then FOZ:Boot() else FOZ:ShowJoin() end
        return
    end
    if msg == "" then UI:ToggleWindow()
    elseif msg == "ranking" or msg == "rankingi" then UI:Open("rank")
    elseif msg == "join" or msg == "kanal" then
        local id = GetChannelName(FOZ.JOIN_CHANNEL)
        FOZ:Print(string.format("Kanał próśb: %s | aktywny: %s | oficer: %s | może zapraszać: %s", (id and id > 0) and ("#" .. id) or "BRAK", tostring(FOZ.active), tostring(FOZ:IsOfficer()), tostring(CanGuildInvite and CanGuildInvite() or false)))
        local rx = FOZ.joinRx
        FOZ:Print("Odebrane prośby: " .. (rx and rx.n or 0) .. (rx and (" | ostatnia od " .. tostring(rx.from) .. " przez " .. tostring(rx.via)) or ""))
        if not id or id == 0 then pcall(JoinChannelByName, FOZ.JOIN_CHANNEL) end
    elseif msg == "ustawienia" or msg == "config" then UI:Open("settings")
    elseif msg == "mapa" then UI:Open("map")
    elseif msg == "overlay" or msg == "nakladka" then
        FOZ.db.settings.overlay = not FOZ.db.settings.overlay
        FOZ:Fire("OVERLAY")
    else
        FOZ:Print("Komendy: /foz (okno), /foz ranking, /foz mapa, /foz ustawienia, /foz overlay")
    end
end
