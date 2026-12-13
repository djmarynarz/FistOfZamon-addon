-- Fist of Zamon :: Komunikacja (addon messages z kolejką i dzieleniem na części)
local ADDON, FOZ = ...
local Comm = {}
FOZ.Comm = Comm

local PREFIX = FOZ.prefix
local MAXLEN = 235
local CHUNK = 190
local queue, handlers, partial = {}, {}, {}
local seq = 0
local retryAt = 0

local registerPrefix = (C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix) or RegisterAddonMessagePrefix
local sendAddon = (C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage
if registerPrefix then pcall(registerPrefix, PREFIX) end

function Comm:Register(msgType, fn) handlers[msgType] = fn end

local function Enqueue(channel, target, text)
    queue[#queue + 1] = { channel, target, text }
end

-- Ustalenie pełnej nazwy własnej postaci (echo wiadomości gildyjnej zawiera nadawcę z pełną nazwą)
function Comm:LearnName()
    if not FOZ.active or not IsInGuild() then return end
    FOZ.whoamiNonce = tostring(math.random(100000, 999999))
    Enqueue("GUILD", nil, "WHOAMI~" .. FOZ.whoamiNonce)
end

-- Krótka wiadomość: TYP~pole1~pole2...
function Comm:Send(msgType, channel, target, ...)
    if not FOZ.active then return end
    if (channel == "GUILD" or channel == "OFFICER") and not IsInGuild() then return end
    local parts = { msgType }
    for i = 1, select("#", ...) do parts[i + 1] = tostring((select(i, ...)) or "") end
    local text = table.concat(parts, "~")
    if #text > MAXLEN then text = text:sub(1, MAXLEN) end
    Enqueue(channel, target, text)
end

-- Długi ładunek: dzielony na części C~id~nr~razem~typ~dane
function Comm:SendBig(msgType, channel, target, payload)
    if not FOZ.active then return end
    if (channel == "GUILD" or channel == "OFFICER") and not IsInGuild() then return end
    seq = (seq % 99999) + 1
    local pieces, pos, len = {}, 1, #payload
    while pos <= len do
        local stop = math.min(pos + CHUNK - 1, len)
        -- nie przecinaj znaków UTF-8 w środku
        while stop < len and stop > pos do
            local b = payload:byte(stop + 1)
            if b and b >= 0x80 and b < 0xC0 then stop = stop - 1 else break end
        end
        pieces[#pieces + 1] = payload:sub(pos, stop)
        pos = stop + 1
    end
    if #pieces == 0 then pieces[1] = "" end
    for i, data in ipairs(pieces) do
        Enqueue(channel, target, table.concat({ "C", seq, i, #pieces, msgType, data }, "~"))
    end
end

-- Kolejka wysyłania (ok. 3 wiadomości na sekundę)
local pump = CreateFrame("Frame")
local acc = 0
pump:SetScript("OnUpdate", function(_, dt)
    acc = acc + dt
    if acc < 0.33 then return end
    acc = 0
    if GetTime() < retryAt then return end
    local item = queue[1]
    if not item then return end
    local ok, res = pcall(sendAddon, PREFIX, item[3], item[1], item[2])
    -- 3 = przepustowość przekroczona (Enum.SendAddonMessageResult.AddonMessageThrottle)
    if ok and res == 3 then
        retryAt = GetTime() + 1.5
        return
    end
    table.remove(queue, 1)
end)

local function Dispatch(msgType, sender, channel, ...)
    local fn = handlers[msgType]
    if fn then
        local ok, err = pcall(fn, sender, channel, ...)
        if not ok then FOZ:Print("|cffff5555Błąd wiadomości " .. msgType .. ":|r " .. tostring(err)) end
    end
end

function Comm:OnMessage(prefix, text, channel, sender)
    if prefix ~= PREFIX or not text or not FOZ.active then return end
    sender = FOZ.Short(sender)
    -- własna wiadomość WHOAMI: poznajemy pełną nazwę swojej postaci
    if FOZ.whoamiNonce and text == "WHOAMI~" .. FOZ.whoamiNonce then
        FOZ.whoamiNonce = nil
        local old = FOZ.player
        FOZ.player = sender
        FOZ.cdb.fullName = sender
        FOZ:MigrateName(old, sender)
        FOZ:MigrateName(UnitName("player"), sender)
        return
    end
    if sender == FOZ.player then return end
    local t, rest = text:match("^([^~]+)~?(.*)$")
    if not t then return end
    if t == "C" then
        local id, idx, total, inner, data = rest:match("^(%d+)~(%d+)~(%d+)~([^~]+)~(.*)$")
        if not id then return end
        idx, total = tonumber(idx), tonumber(total)
        local key = sender .. ":" .. id
        local p = partial[key]
        if not p or p.total ~= total or p.type ~= inner then
            p = { total = total, got = 0, parts = {}, type = inner }
            partial[key] = p
        end
        p.time = GetTime()
        if not p.parts[idx] then p.parts[idx] = data; p.got = p.got + 1 end
        if p.got >= p.total then
            partial[key] = nil
            Dispatch(inner, sender, channel, table.concat(p.parts))
        end
    else
        Dispatch(t, sender, channel, strsplit("~", rest))
    end
end

FOZ:On("CHAT_MSG_ADDON", function(prefix, text, channel, sender)
    Comm:OnMessage(prefix, text, channel, sender)
end)

FOZ:OnInit(function()
    C_Timer.NewTicker(60, function()
        local now = GetTime()
        for k, p in pairs(partial) do if now - p.time > 120 then partial[k] = nil end end
    end)
end)
