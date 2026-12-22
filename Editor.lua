-- CastMix uses an isolated draft. Only a preview or a cast may change audio.
local _, Mix = ...
local ui, draft, loading, pin, settings
local iconPath = "Interface\\Icons\\INV_Misc_Fish_03"
local labels = { "Master", "Sound effects", "Music", "Ambience", "Dialog",
    "Sound in background", "Error speech" }

local function text(parent, font, message, x, y)
    local label = parent:CreateFontString(nil, "OVERLAY", font)
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    label:SetText(message)
    return label
end

local function block(parent, x, y, w, h, r, g, b, layer)
    local tex = parent:CreateTexture(nil, layer or "BACKGROUND")
    tex:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    tex:SetSize(w, h)
    tex:SetColorTexture(r, g, b, 1)
    return tex
end

local function button(parent, title, x, y, width, handler)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    b:SetSize(width, 26)
    b:SetText(title)
    b:SetScript("OnClick", handler)
    return b
end

local function dim(row)
    local alpha = row.check:GetChecked() and 1 or 0.5
    row.name:SetAlpha(alpha)
    if row.slider then
        row.slider:SetAlpha(alpha)
        row.value:SetAlpha(alpha)
    end
end

local function makeRow(parent, i, x, y)
    local row, switch = {}, Mix.switches[i]
    row.check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    row.check:SetSize(26, 26)
    row.check:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    row.name = text(parent, "GameFontHighlight", labels[i], x + 30, y + 6)
    row.check:SetScript("OnClick", function(self)
        Mix.StopPreview()
        draft[switch] = self:GetChecked() and 1 or 0
        dim(row)
    end)
    if not Mix.levels[i] then return row end

    local key = Mix.levels[i] .. "Volume"
    row.value = text(parent, "GameFontHighlight", "", 381, y + 6)
    row.value:SetWidth(49)
    row.value:SetJustifyH("RIGHT")
    local s = CreateFrame("Slider", nil, parent)
    row.slider = s
    s:SetPoint("TOPLEFT", parent, "TOPLEFT", 161, -y - 3)
    s:SetSize(210, 20)
    s:SetOrientation("HORIZONTAL")
    s:SetMinMaxValues(0, 100)
    s:SetValueStep(1)
    s:SetObeyStepOnDrag(true)
    block(s, 0, 8, 210, 4, 0.16, 0.22, 0.26)
    local fill = block(s, 0, 8, 1, 4, 0.24, 0.76, 0.71, "ARTWORK")
    s:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    local thumb = s:GetThumbTexture()
    thumb:SetSize(8, 16)
    thumb:SetColorTexture(1, 0.83, 0.43, 1)
    local function paint(value)
        fill:SetWidth(math.max(0.01, 2.1 * value))
        row.value:SetText(value .. "%")
    end
    row.paint = paint
    s:SetScript("OnValueChanged", function(_, value)
        if loading then return end
        Mix.StopPreview()
        local pct = math.floor(value + 0.5)
        draft[key] = pct / 100
        paint(pct)
    end)
    s:EnableMouseWheel(true)
    s:SetScript("OnMouseWheel", function(self, delta)
        self:SetValue(math.min(100, math.max(0, self:GetValue() + delta)))
    end)
    return row
end

local function populate(source)
    if not source then
        print("CastMix could not read your sound settings. Try again after combat.")
        return false
    end
    draft = {}
    for key, value in pairs(source) do draft[key] = value end
    loading = true
    for i, row in ipairs(ui.rows) do
        local v = draft[Mix.switches[i]]
        row.check:SetEnabled(v ~= nil)
        row.check:SetChecked(v == 1)
        if row.slider then
            local pct = math.floor(draft[Mix.levels[i] .. "Volume"] * 100 + 0.5)
            row.slider:SetValue(pct)
            row.paint(pct)
        end
        dim(row)
    end
    loading = false
    return true
end

local function makeWindow()
    local p = CreateFrame("Frame", "CastMixEditor", UIParent)
    p:Hide()
    p:SetSize(452, 438)
    p:SetPoint("CENTER")
    p:SetFrameStrata("DIALOG")
    p:SetClampedToScreen(true)
    p:SetMovable(true)
    p:EnableMouse(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart", function(self) self:StartMoving() end)
    p:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    p:SetScript("OnHide", function() Mix.StopPreview() end)
    table.insert(UISpecialFrames, "CastMixEditor")
    block(p, 0, 0, 452, 438, 0.57, 0.46, 0.26)
    block(p, 1, 1, 450, 436, 0.045, 0.068, 0.087, "BORDER")
    block(p, 2, 2, 448, 54, 0.08, 0.13, 0.16, "ARTWORK")
    local logo = p:CreateTexture(nil, "OVERLAY")
    logo:SetTexture(iconPath)
    logo:SetSize(32, 32)
    logo:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -12)
    text(p, "GameFontNormalLarge", "CastMix", 59, 11)
    text(p, "GameFontHighlightSmall", "Casting preset", 60, 32)
    local close = CreateFrame("Button", nil, p, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", p, "TOPRIGHT", -3, -3)
    close:SetScript("OnClick", function() p:Hide() end)
    p.toggle = button(p, "Enable", 301, 15, 104, function() Mix.Toggle() end)
    text(p, "GameFontHighlight", "After each cast, your previous sound settings return.", 20, 71)
    p.rows = {}
    for i = 1, 5 do p.rows[i] = makeRow(p, i, 16, 101 + (i - 1) * 36) end
    block(p, 20, 285, 412, 1, 0.2, 0.28, 0.3, "ARTWORK")
    p.rows[6] = makeRow(p, 6, 16, 296)
    p.rows[7] = makeRow(p, 7, 244, 296)
    p.status = text(p, "GameFontHighlightSmall", "", 21, 339)
    p.status:SetWidth(410)
    p.status:SetJustifyH("LEFT")
    p.copy = button(p, "Copy current", 18, 389, 127, function()
        if Mix.StopPreview() then populate(Mix.Current()) end
    end)
    p.preview = button(p, "Preview (5s)", 153, 389, 127, function() Mix.Preview(draft) end)
    p.save = button(p, "Save & enable", 288, 389, 146, function()
        if Mix.Save(draft) then p:Hide() end
    end)
    return p
end

function Mix.Open()
    if not ui then ui = makeWindow() end
    if ui:IsShown() then ui:Raise() return end
    local _, saved = Mix.State()
    if populate(saved or Mix.Current()) then
        ui:Show()
        Mix.Refresh()
    end
end

local function status()
    local enabled, saved, preview, casting, pending = Mix.State()
    if pending and not preview and not casting then return "|cffffaa55Use /castmix restore to retry restoring your sound.|r" end
    if Mix.Conflict() then return "|cffffaa55In /tfl settings, turn off Louder splash and music muting with a pole.|r" end
    if preview then return "|cff62dfcfPreviewing for 5 seconds. Click Stop to return early.|r" end
    if not saved then return "Set the mix for your first cast, then save to enable switching." end
    if not enabled then return "Disabled. Your casting preset is saved." end
    if casting then return "Fishing now. Changes take effect on your next cast." end
    return "|cff62dfcfEnabled.|r  Close without saving to discard edits."
end

local function tooltip()
    local enabled, saved = Mix.State()
    GameTooltip:SetOwner(pin, "ANCHOR_LEFT")
    GameTooltip:AddLine("CastMix")
    local state = enabled and (Mix.Conflict() and "|cffffaa55Paused|r" or "|cff62dfcfEnabled|r") or "Disabled"
    GameTooltip:AddLine(state, 1, 1, 1)
    GameTooltip:AddLine("Left-click to edit the casting preset.", 1, 1, 1)
    GameTooltip:AddLine(saved and "Right-click to enable or disable." or "Save a preset to enable switching.", 1, 1, 1)
    GameTooltip:AddLine("Drag to move around the minimap.", 0.7, 0.8, 0.85)
    GameTooltip:Show()
end

function Mix.Refresh()
    local enabled, saved, preview, casting, pending = Mix.State()
    if pin then
        pin.icon:SetDesaturated(not enabled or not not Mix.Conflict())
        if GameTooltip:IsOwned(pin) then tooltip() end
    end
    if ui and ui:IsShown() then
        ui.toggle:SetText(enabled and "Disable" or "Enable")
        ui.toggle:SetEnabled(saved ~= nil)
        ui.preview:SetText(preview and "Stop preview" or "Preview (5s)")
        ui.preview:SetEnabled(preview or (not casting and not pending and not Mix.Conflict()))
        ui.status:SetText(status())
    end
end

local function position()
    local angle = settings.angle or math.rad(148)
    local x, y = math.cos(angle), math.sin(angle)
    if GetMinimapShape and GetMinimapShape() == "SQUARE" then
        local scale = math.max(math.abs(x), math.abs(y))
        x, y = x / scale, y / scale
    end
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", Minimap, "CENTER",
        x * (Minimap:GetWidth() / 2 + 6), y * (Minimap:GetHeight() / 2 + 6))
end

function Mix.Init(db)
    settings = db
    if pin or not Minimap then return end
    pin = CreateFrame("Button", "CastMixMinimapButton", Minimap)
    pin:SetSize(32, 32)
    pin:SetFrameStrata("MEDIUM")
    pin:SetFrameLevel(Minimap:GetFrameLevel() + 10)
    pin:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    pin:RegisterForDrag("LeftButton")
    pin:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    pin.icon = pin:CreateTexture(nil, "ARTWORK")
    pin.icon:SetSize(20, 20)
    pin.icon:SetPoint("CENTER", pin, "CENTER", 0, 0)
    pin.icon:SetTexture(iconPath)
    local ring = pin:CreateTexture(nil, "OVERLAY")
    ring:SetSize(54, 54)
    ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    ring:SetPoint("TOPLEFT", pin, "TOPLEFT", 0, 0)
    pin:SetScript("OnEnter", tooltip)
    pin:SetScript("OnLeave", function() if GameTooltip:IsOwned(pin) then GameTooltip:Hide() end end)
    pin:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then Mix.Toggle() else Mix.Open() end
    end)
    pin:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local cx, cy = Minimap:GetCenter()
            if not cx or not cy then return end
            local scale = Minimap:GetEffectiveScale()
            settings.angle = math.atan2(y / scale - cy, x / scale - cx)
            position()
        end)
    end)
    local function stop(self) self:SetScript("OnUpdate", nil) end
    pin:SetScript("OnDragStop", stop)
    pin:SetScript("OnHide", stop)
    pin:SetScript("OnShow", position)
    Minimap:HookScript("OnSizeChanged", position)
    position()
end
