-- Fist of Zamon :: Framework interfejsu (złoto + granat, styl klasycznego WoW)
local ADDON, FOZ = ...
local UI = {}
FOZ.UI = UI

UI.C = {
    bg = { 1, 1, 1, 1 }, panel = { 0, 0, 0, 0.55 },
    gold = { 1, 0.82, 0, 1 }, dim = { 0.8, 0.7, 0.45, 1 },
}
local C = UI.C

-- Klasyczny wygląd okien WoW: ramka dialogowa dla okien, ramka podpowiedzi dla paneli.
local DIALOG = {
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
}
local INSET = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

function UI.Frame(parent, w, h, bg, border, name)
    local f = CreateFrame("Frame", name, parent, TEMPLATE)
    if w then f:SetSize(w, h) end
    if f.SetBackdrop then
        if bg == C.bg then
            f:SetBackdrop(DIALOG)
        else
            f:SetBackdrop(INSET)
            local c = bg or C.panel
            f:SetBackdropColor(c[1], c[2], c[3], c[4] or 1)
            f:SetBackdropBorderColor(0.8, 0.7, 0.45, 1)
        end
    end
    return f
end

function UI.Text(parent, text, font, justify)
    local fs = FOZ.WrapFs(parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall"))
    fs:SetText(text or "")
    fs:SetJustifyH(justify or "LEFT")
    return fs
end

function UI.Button(parent, text, w, h, onClick)
    -- Standardowy przycisk Blizzarda (UIPanelButtonTemplate) z OnClick.
    local ok, b = pcall(CreateFrame, "Button", nil, parent, "UIPanelButtonTemplate")
    if not ok or not b then b = CreateFrame("Button", nil, parent) end
    b:SetSize(w, h or 22)
    b.label = b.GetFontString and b:GetFontString() or FOZ.WrapFs(b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"))
    if not b.label then
        b.label = FOZ.WrapFs(b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"))
    end
    b.label:SetPoint("CENTER", 0, 1)
    if b.SetNormalFontObject then b:SetNormalFontObject("GameFontNormalSmall") end
    if b.SetHighlightFontObject then b:SetHighlightFontObject("GameFontHighlightSmall") end
    if b.SetDisabledFontObject then b:SetDisabledFontObject("GameFontDisableSmall") end
    b.label:SetText(FOZ.T(text or ""))
    b.on = true
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", function(s, btn)
        if s.on and onClick then
            local ok2, err = pcall(onClick, s, btn)
            if not ok2 then FOZ:Print("|cffff5555Błąd przycisku:|r " .. tostring(err)) end
        end
    end)
    function b:SetLabel(t) self.label:SetText(FOZ.T(t)) end
    function b:SetOn(v)
        self.on = v and true or false
        if self.SetEnabled then self:SetEnabled(self.on) end
    end
    -- Zgodność: zakładki oznaczają aktywny przycisk "złotą ramką".
    function b:SetBackdropBorderColor(r)
        if r and r > 0.9 then self:LockHighlight() else self:UnlockHighlight() end
    end
    return b
end

-- Przycisk przełączany TAK/NIE
function UI.Toggle(parent, text, w, getter, setter)
    local b
    local function paint()
        local on = getter()
        b:SetLabel(text .. ": " .. (on and "|cff55ff55TAK|r" or "|cffff5555NIE|r"))
    end
    b = UI.Button(parent, text, w, 22, function() setter(not getter()); paint() end)
    b.Paint = paint
    paint()
    return b
end

function UI.EditBox(parent, w, h, maxLetters)
    local e = CreateFrame("EditBox", nil, parent, TEMPLATE)
    e:SetSize(w, h or 22)
    if e.SetBackdrop then
        e:SetBackdrop(INSET)
        e:SetBackdropColor(0, 0, 0, 0.8)
        e:SetBackdropBorderColor(0.8, 0.7, 0.45, 1)
    end
    e:SetFontObject("ChatFontNormal")
    e:SetAutoFocus(false)
    e:SetTextInsets(6, 6, 0, 0)
    e:SetMaxLetters(maxLetters or 100)
    e:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    e:SetScript("OnEnterPressed", function(s) s:ClearFocus() end)
    return e
end

function UI.Tooltip(frame, fn)
    frame:HookScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
        fn(GameTooltip, s)
        GameTooltip:Show()
    end)
    frame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

----------------------------------------------------------------------
-- Lista z przewijaniem
----------------------------------------------------------------------
local listCount = 0
function UI.List(parent, w, rows, rowH, setupRow, updateRow)
    listCount = listCount + 1
    local f = UI.Frame(parent, w, rows * rowH + 4, C.panel)
    f.rows, f.data = {}, {}
    local sname = "FOZList" .. listCount
    local sf = CreateFrame("ScrollFrame", sname, f, "FauxScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 2, -2)
    sf:SetPoint("BOTTOMRIGHT", -24, 2)
    sf:SetScript("OnVerticalScroll", function(self, offset)
        FauxScrollFrame_OnVerticalScroll(self, offset, rowH, function() f:Refresh() end)
    end)
    for i = 1, rows do
        local r = CreateFrame("Button", nil, f)
        r:SetSize(w - 30, rowH)
        r:SetPoint("TOPLEFT", 4, -2 - (i - 1) * rowH)
        r.sel = r:CreateTexture(nil, "BACKGROUND")
        r.sel:SetAllPoints()
        r.sel:SetColorTexture(1, 0.82, 0, 0.18)
        r.sel:Hide()
        r:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
        r:GetHighlightTexture():SetVertexColor(1, 0.82, 0, 0.12)
        setupRow(r, i)
        f.rows[i] = r
    end
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(_, delta)
        local sb = _G[sname .. "ScrollBar"]
        if sb then sb:SetValue(sb:GetValue() - delta * rowH * 2) end
    end)
    function f:SetData(d) self.data = d or {}; self:Refresh() end
    function f:Refresh()
        local n = #self.data
        FauxScrollFrame_Update(sf, n, rows, rowH)
        local off = FauxScrollFrame_GetOffset(sf)
        for i = 1, rows do
            local idx, r = i + off, self.rows[i]
            if idx <= n then
                r.index, r.item = idx, self.data[idx]
                r:Show()
                r.sel:SetShown(self.selected ~= nil and self.selected == r.item)
                updateRow(r, r.item, idx, self)
            else
                r:Hide()
                r.item = nil
            end
        end
    end
    function f:Select(item) self.selected = item; self:Refresh() end
    return f
end

----------------------------------------------------------------------
-- Rozwijana lista
----------------------------------------------------------------------
local ddCount = 0
function UI.Dropdown(parent, width, getList, onSelect)
    ddCount = ddCount + 1
    local dd = CreateFrame("Frame", "FOZDropDown" .. ddCount, parent, "UIDropDownMenuTemplate")
    UIDropDownMenu_SetWidth(dd, width)
    UIDropDownMenu_Initialize(dd, function(_, level)
        for _, item in ipairs(getList()) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = FOZ.T(item.text)
            info.value = item.value
            info.checked = (dd.value == item.value)
            info.func = function()
                dd:Select(item.value, item.text)
                if onSelect then onSelect(item.value, item) end
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)
    function dd:Select(v, text)
        self.value = v
        UIDropDownMenu_SetText(self, FOZ.T(text or tostring(v)))
    end
    return dd
end

-- Zakładki wewnątrz panelu
function UI.SubTabs(parent, defs, onSelect)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(24)
    bar:SetWidth(#defs * 114)
    bar.buttons = {}
    for i, d in ipairs(defs) do
        local b = UI.Button(bar, d.text, 110, 22, function() bar:Select(d.key) end)
        b:SetPoint("LEFT", (i - 1) * 114, 0)
        bar.buttons[d.key] = b
    end
    function bar:Select(key)
        self.current = key
        for k, b in pairs(self.buttons) do
            b:SetBackdropBorderColor((k == key) and 1 or 0.5)
        end
        onSelect(key)
    end
    return bar
end

function UI.Confirm(text, onAccept)
    StaticPopupDialogs["FOZ_CONFIRM"].button1 = FOZ.T("Tak")
    StaticPopupDialogs["FOZ_CONFIRM"].button2 = FOZ.T("Nie")
    StaticPopup_Show("FOZ_CONFIRM", FOZ.T(text), nil, onAccept)
end
StaticPopupDialogs["FOZ_CONFIRM"] = {
    text = "%s", button1 = "Tak", button2 = "Nie",
    OnAccept = function(_, data) if data then data() end end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

----------------------------------------------------------------------
-- Powiadomienia (toasty)
----------------------------------------------------------------------
local toasts = {}
local function MakeToast(i)
    local t = UI.Frame(UIParent, 330, 62, { 0, 0, 0, 0.9 })
    t:SetPoint("TOP", UIParent, "TOP", 0, -110 - (i - 1) * 70)
    t:SetFrameStrata("DIALOG")
    t:Hide()
    t.title = FOZ.WrapFs(t:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
    t.title:SetPoint("TOPLEFT", 10, -7)
    t.title:SetPoint("RIGHT", -10, 0)
    t.title:SetJustifyH("LEFT")
    t.text = FOZ.WrapFs(t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
    t.text:SetPoint("TOPLEFT", t.title, "BOTTOMLEFT", 0, -3)
    t.text:SetPoint("RIGHT", -10, 0)
    t.text:SetHeight(26)
    t.text:SetJustifyH("LEFT")
    t.text:SetJustifyV("TOP")
    t:EnableMouse(true)
    t:SetScript("OnMouseUp", function(s) s:Hide() end)
    t:SetScript("OnUpdate", function(s)
        local left = (s.expire or 0) - GetTime()
        if left <= 0 then s:Hide() elseif left < 1 then s:SetAlpha(left) end
    end)
    return t
end

function FOZ:Toast(title, text, sound)
    local t
    for i = 1, 3 do
        toasts[i] = toasts[i] or MakeToast(i)
        if not toasts[i]:IsShown() then t = toasts[i]; break end
    end
    t = t or toasts[1]
    t.title:SetText(title or "")
    t.text:SetText(text or "")
    t.expire = GetTime() + 8
    t:SetAlpha(1)
    t:Show()
    if sound then self:Sound(sound) end
end

----------------------------------------------------------------------
-- Okno główne
----------------------------------------------------------------------
function FOZ:RegisterPanel(key, title, order, create, visibleFn)
    local p = { key = key, title = title, order = order, create = create, visible = visibleFn }
    self.panels[key] = p
    table.insert(self.panelOrder, p)
    table.sort(self.panelOrder, function(a, b) return a.order < b.order end)
end

function FOZ:RefreshPanel(key)
    local p = self.panels[key]
    if p and p.frame and p.frame:IsShown() and p.frame.Refresh then p.frame:Refresh() end
end

-- Pusta ramka wypełniająca obszar zawartości
function UI.NewPanel(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints(parent)
    return f
end

function UI:Build()
    if self.main then return end
    local f = UI.Frame(UIParent, 840, 540, C.bg, nil, "FOZMainFrame")
    self.main = f
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    tinsert(UISpecialFrames, "FOZMainFrame")
    f:SetScale(FOZ.db.settings.scale or 1)

    -- Tło okna (Horda), przezroczystość 50%.
    local bg = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    bg:SetTexture("Interface\\AddOns\\FistOfZamon\\Media\\background")
    bg:SetPoint("TOPLEFT", 11, -11)
    bg:SetPoint("BOTTOMRIGHT", -11, 11)
    bg:SetAlpha(0.5)
    f.bgTex = bg

    -- Klasyczny nagłówek okna dialogowego z tytułem.
    local header = f:CreateTexture(nil, "ARTWORK")
    header:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Header")
    header:SetSize(320, 64)
    header:SetPoint("TOP", 0, 12)
    local title = FOZ.WrapFs(f:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
    title:SetPoint("TOP", header, "TOP", 0, -14)
    title:SetText("Fist of Zamon  |cff999999v" .. FOZ.version .. "|r")
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() f:Hide() end)

    local nav = UI.Frame(f, 124, 476, C.panel)
    nav:SetPoint("TOPLEFT", 14, -44)
    local content = CreateFrame("Frame", nil, f)
    content:SetPoint("TOPLEFT", 142, -46)
    content:SetSize(676, 470)
    self.nav, self.content, self.navButtons = nav, content, {}

    for _, p in ipairs(FOZ.panelOrder) do
        local b = UI.Button(nav, p.title, 112, 26, function() UI:Select(p.key) end)
        self.navButtons[p.key] = b
    end
    f:SetScript("OnShow", function() UI:LayoutNav() end)
    self:LayoutNav()
end

function UI:LayoutNav()
    local y = -6
    for _, p in ipairs(FOZ.panelOrder) do
        local b = self.navButtons[p.key]
        local vis = (not p.visible) or p.visible()
        b:SetShown(vis)
        if vis then
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", 6, y)
            y = y - 30
        end
    end
end

function UI:Select(key)
    self:Build()
    local p = FOZ.panels[key]
    if not p then return end
    for _, q in ipairs(FOZ.panelOrder) do
        if q.frame then q.frame:Hide() end
        self.navButtons[q.key]:SetBackdropBorderColor((q.key == key) and 1 or 0.5)
    end
    if not p.frame then
        local host = CreateFrame("Frame", nil, self.content)
        host:SetAllPoints(self.content)
        p.frame = p.create(host)
        p.frame:SetParent(host)
        p.frame:SetAllPoints(host)
    end
    p.frame:Show()
    self.current = key
    if p.frame.Refresh then p.frame:Refresh() end
end

function UI:Open(key)
    self:Build()
    self.main:Show()
    self:Select(key or self.current or "roster")
end

function UI:ToggleWindow()
    self:Build()
    if self.main:IsShown() then self.main:Hide() else self:Open() end
end

----------------------------------------------------------------------
-- Przycisk przy minimapie
----------------------------------------------------------------------
FOZ:OnInit(function()
    local b = CreateFrame("Button", "FOZMinimapButton", Minimap)
    b:SetSize(32, 32)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    local icon = b:CreateTexture(nil, "BACKGROUND")
    icon:SetTexture(FOZ.ICON)
    icon:SetSize(24, 24)
    icon:SetPoint("CENTER")
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(54, 54)
    border:SetPoint("TOPLEFT")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local function place()
        local a = math.rad(FOZ.db.settings.minimapAngle or 210)
        b:ClearAllPoints()
        b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * 80, math.sin(a) * 80)
    end
    place()
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(s)
        s:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local px, py = GetCursorPosition()
            local sc = Minimap:GetEffectiveScale()
            FOZ.db.settings.minimapAngle = math.deg(math.atan2(py / sc - my, px / sc - mx))
            place()
        end)
    end)
    b:SetScript("OnDragStop", function(s) s:SetScript("OnUpdate", nil) end)
    b:RegisterForClicks("AnyUp")
    b:SetScript("OnClick", function(_, btn)
        if btn == "RightButton" then UI:Open("settings") else UI:ToggleWindow() end
    end)
    b:SetScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_LEFT")
        GameTooltip:AddLine("Fist of Zamon", 1, 0.82, 0)
        GameTooltip:AddLine(FOZ.T("Lewy klik: otwórz okno"), 1, 1, 1)
        GameTooltip:AddLine(FOZ.T("Prawy klik: ustawienia"), 1, 1, 1)
        GameTooltip:AddLine(FOZ.T("Przeciągnij: przesuń przycisk"), 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetShown(not FOZ.db.settings.minimapHide)
    FOZ.minimapButton = b
end)
