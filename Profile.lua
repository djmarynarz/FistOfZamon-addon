-- Fist of Zamon :: Profile postaci (main/alty, profesje) i wymiana HELLO
local ADDON, FOZ = ...
local Comm = FOZ.Comm

local PROF_SPELLS = { 2259, 2018, 7411, 4036, 2366, 2108, 2575, 8613, 3908, 2550, 3273, 7620 }
local PROF_EN = { "Alchemy", "Blacksmithing", "Enchanting", "Engineering", "Herbalism", "Leatherworking",
    "Mining", "Skinning", "Tailoring", "Cooking", "First Aid", "Fishing" }

local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then
        local n = C_Spell.GetSpellName(id)
        if n then return n end
    end
    if GetSpellInfo then return (GetSpellInfo(id)) end
end

local profSet
function FOZ:ProfNames()
    if profSet then return profSet end
    profSet = {}
    for _, n in ipairs(PROF_EN) do profSet[n] = true end
    for _, id in ipairs(PROF_SPELLS) do
        local n = SpellName(id)
        if n then profSet[n] = true end
    end
    return profSet
end

-- Nazwa (w języku klienta lub angielska) -> klucz angielski profesji, np. "Cooking".
local enByName
function FOZ:ProfEnglish(name)
    if not enByName then
        enByName = {}
        for i, id in ipairs(PROF_SPELLS) do
            local n = SpellName(id)
            if n then enByName[n] = PROF_EN[i] end
        end
        for _, n in ipairs(PROF_EN) do enByName[n] = n end
    end
    return enByName[name]
end

function FOZ:ScanSkills()
    local out = {}
    -- Nowoczesny klient (Forever / Midnight)
    if GetProfessions and GetProfessionInfo then
        local a, b, c, d, e = GetProfessions()
        for _, idx in ipairs({ a or false, b or false, c or false, d or false, e or false }) do
            if idx then
                local name, _, rank, maxRank = GetProfessionInfo(idx)
                if name and name ~= "" then out[#out + 1] = { name = name, rank = rank or 0, max = maxRank or 0 } end
            end
        end
        return out
    end
    if not GetNumSkillLines then return out end
    if ExpandSkillHeader then pcall(ExpandSkillHeader, 0) end
    local names = self:ProfNames()
    for i = 1, GetNumSkillLines() do
        local name, isHeader, _, rank, _, _, maxRank = GetSkillLineInfo(i)
        if name and not isHeader and names[name] then
            out[#out + 1] = { name = name, rank = rank or 0, max = maxRank or 0 }
        end
    end
    return out
end

local function EncodeProfs(list)
    local t = {}
    for _, p in ipairs(list) do t[#t + 1] = p.name .. ":" .. p.rank .. ":" .. p.max end
    return table.concat(t, ";")
end

local function DecodeProfs(s)
    local out = {}
    for entry in (s or ""):gmatch("[^;]+") do
        local n, r, m = entry:match("^(.-):(%d+):(%d+)$")
        if n then out[#out + 1] = { name = n, rank = tonumber(r), max = tonumber(m) } end
    end
    return out
end

function FOZ:GetMain(name)
    local p = self.db.profiles[name]
    if p and p.main and p.main ~= "" then return p.main end
    return name
end

function FOZ:GetAlts(main)
    local alts = {}
    for name, p in pairs(self.db.profiles) do
        if name ~= main and p.main == main then alts[#alts + 1] = name end
    end
    table.sort(alts)
    return alts
end

-- Rola gracza: ręczny wybór (T/H/D) albo automatycznie ze specjalizacji, jeśli klient to udostępnia.
FOZ.ROLE_NAME = { T = "Tank", H = "Heal", D = "DPS" }
FOZ.ROLE_COLOR = { T = "|cff4f9bff", H = "|cff55ff55", D = "|cffff6060" }
-- Ikony ról (tekstury Blizzarda, wstawiane do tekstu)
local ICON_UV = { T = "0:67:67:134", H = "67:134:0:67", D = "134:200:67:134" }
function FOZ.RoleIcon(r, size)
    size = size or 14
    if not ICON_UV[r] then return "" end
    return "|TInterface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES:" .. size .. ":" .. size .. ":0:0:256:256:" .. ICON_UV[r] .. "|t "
end
function FOZ:MyRole()
    local r = self.cdb.role
    if r == "T" or r == "H" or r == "D" then return r end
    if GetSpecialization and GetSpecializationRole then
        local ok, role = pcall(function() local i = GetSpecialization(); return i and GetSpecializationRole(i) end)
        if ok then return ({ TANK = "T", HEALER = "H", DAMAGER = "D" })[role] end
    end
end
function FOZ:MyRole2()
    local r = self.cdb.role2
    if (r == "T" or r == "H" or r == "D") and r ~= self:MyRole() then return r end
end
-- Rola główna i dodatkowa (dual spec) gracza: z profilu, a gdy go brak - z podpowiedzi z przyjęcia do gildii.
function FOZ:RoleOf(name)
    local p = self.db.profiles[name]
    local r1, r2 = p and p.role, p and p.role2
    if not r1 then
        local h = self.db.roleHints and self.db.roleHints[name]
        if h and #h > 0 then r1, r2 = h:sub(1, 1), h:sub(2, 2) end
    end
    if not self.ROLE_NAME[r1 or ""] then r1 = nil end
    if not self.ROLE_NAME[r2 or ""] or r2 == r1 then r2 = nil end
    return r1, r2
end
function FOZ:RoleTag(name)
    local r1, r2 = self:RoleOf(name)
    if not r1 then return end
    local s = FOZ.RoleIcon(r1) .. self.ROLE_COLOR[r1] .. self.ROLE_NAME[r1] .. "|r"
    if r2 then s = s .. " / " .. FOZ.RoleIcon(r2) .. self.ROLE_COLOR[r2] .. self.ROLE_NAME[r2] .. "|r" end
    return s
end
function FOZ:RoleLetters(name)
    local r1, r2 = self:RoleOf(name)
    if not r1 then return "" end
    local s = FOZ.RoleIcon(r1, 12):gsub(" $", "")
    if r2 then s = s .. FOZ.RoleIcon(r2, 12):gsub(" $", "") end
    return s
end

function FOZ:SendHello()
    if not IsInGuild() then return end
    local profs = self:ScanSkills()
    local me = self.db.profiles[self.player] or {}
    self.db.profiles[self.player] = me
    me.main, me.about, me.profs, me.t, me.ver, me.role, me.role2 = self.cdb.main, self.cdb.about, profs, time(), self.version, self:MyRole(), self:MyRole2()
    local payload = table.concat({ self.version, FOZ.Clean(self.cdb.main), FOZ.Clean(self.cdb.about), EncodeProfs(profs), self:MyRole() or "", self:MyRole2() or "" }, "^")
    Comm:SendBig("HELLO", "GUILD", nil, payload)
end

function FOZ:SetProfile(main, about)
    self.cdb.main = FOZ.Short(FOZ.Clean(main)):sub(1, 12)
    if self.cdb.main == self.player then self.cdb.main = "" end
    self.cdb.about = FOZ.Clean(about):sub(1, 80)
    self:SendHello()
    self:Fire("PROFILE")
end

local function VersionNewer(a, b)
    local function parts(v) local x, y, z = tostring(v):match("(%d+)%.(%d+)%.?(%d*)"); return { tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0 } end
    local pa, pb = parts(a), parts(b)
    for i = 1, 3 do
        if pa[i] ~= pb[i] then return pa[i] > pb[i] end
    end
    return false
end

Comm:Register("HELLO", function(sender, _, payload)
    local ver, main, about, profs, role, role2 = strsplit("^", payload or "")
    FOZ.db.profiles[sender] = {
        main = main or "", about = about or "", profs = DecodeProfs(profs), t = time(), ver = ver,
        role = (role == "T" or role == "H" or role == "D") and role or nil,
        role2 = (role2 == "T" or role2 == "H" or role2 == "D") and role2 or nil,
    }
    FOZ.onlineAddon = FOZ.onlineAddon or {}
    FOZ.onlineAddon[sender] = GetTime()
    if ver and VersionNewer(ver, FOZ.version) and not FOZ.warnedVersion then
        FOZ.warnedVersion = true
        FOZ:Print("Dostępna jest nowsza wersja addonu (" .. ver .. "). Poproś oficera o aktualizację.")
    end
    FOZ:Fire("PROFILE")
end)

FOZ:OnInit(function()
    FOZ:After(6 + math.random() * 6, function() FOZ:SendHello() end)
end)

local helloPending = false
FOZ:On("SKILL_LINES_CHANGED", function()
    if helloPending then return end
    helloPending = true
    FOZ:After(30, function() helloPending = false; FOZ:SendHello() end)
end)
