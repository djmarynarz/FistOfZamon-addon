-- Fist of Zamon :: Synchronizacja danych dla nowo zalogowanych graczy
-- Nowy klient wysyła SYNQ. Jeden losowo wybrany gracz odpowiada (reszta rezygnuje po usłyszeniu SYNR).
local ADDON, FOZ = ...
local Comm = FOZ.Comm

local pending, answered = {}, {}

Comm:Register("SYNQ", function(sender)
    for _, hook in ipairs(FOZ.syncRequestHooks or {}) do pcall(hook, sender) end
    if answered[sender] and GetTime() - answered[sender] < 600 then return end
    pending[sender] = true
    FOZ:After(3 + math.random() * 8, function()
        if not pending[sender] then return end
        pending[sender] = nil
        answered[sender] = GetTime()
        Comm:Send("SYNR", "GUILD", nil, sender)
        for _, fn in ipairs(FOZ.syncProviders) do
            local ok, err = pcall(fn)
            if not ok then FOZ:Print("|cffff5555Błąd synchronizacji:|r " .. tostring(err)) end
        end
    end)
end)

Comm:Register("SYNR", function(_, _, requester)
    if requester then pending[requester] = nil end
end)

FOZ:OnInit(function()
    FOZ:After(18 + math.random() * 4, function() Comm:Send("SYNQ", "GUILD") end)
end)
