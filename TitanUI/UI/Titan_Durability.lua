TTRL.Durability = TTRL.Durability or {}

local Durability = TTRL.Durability

local DURABILITY_FRAME_WIDTH = 112
local DURABILITY_FRAME_HEIGHT = 88
local DURABILITY_DEFAULT_X = 0
local DURABILITY_DEFAULT_Y = -10
local DURABILITY_SLOTS = { 1, 3, 5, 6, 7, 8, 9, 10, 16, 17, 18 }

local function Clamp(value, minValue, maxValue)
    value = tonumber(value) or minValue
    if value < minValue then return minValue end
    if value > maxValue then return maxValue end
    return value
end

local function PercentText(value)
    if not value then return "--" end
    return tostring(math.floor(value * 100 + 0.5)) .. "%"
end

function Durability:GetLowestDurability()
    if not GetInventoryItemDurability then return nil, nil end

    local damaged = nil
    local lowest = nil
    local i
    for i = 1, table.getn(DURABILITY_SLOTS) do
        local current, maximum = GetInventoryItemDurability(DURABILITY_SLOTS[i])
        if current and maximum and maximum > 0 then
            local pct = Clamp(current / maximum, 0, 1)
            if not lowest or pct < lowest then lowest = pct end
            if current < maximum then damaged = true end
        end
    end

    return damaged, lowest
end

function Durability:GetStatusColor(pct)
    if not pct then return 0.82, 0.72, 0.52 end
    if pct <= 0.2 then return 0.95, 0.22, 0.16 end
    if pct <= 0.5 then return 1.0, 0.55, 0.12 end
    return 1.0, 0.82, 0.0
end

function Durability:CreatePreviewTexture(name, width, height, point, relative, relativePoint, x, y, left, right, top, bottom)
    local texture = self.preview:CreateTexture(name, "ARTWORK")
    texture:SetTexture("Interface\\Durability\\UI-Durability-Icons")
    texture:SetWidth(width)
    texture:SetHeight(height)
    texture:SetPoint(point, relative, relativePoint, x or 0, y or 0)
    texture:SetTexCoord(left, right, top, bottom)
    texture:SetVertexColor(1, 0.25, 0.18)
    return texture
end

function Durability:CreatePreview()
    if self.preview or not self.frame then return end

    -- 编辑模式下原生 DurabilityFrame 可能因为没有损坏而隐藏；这里给一个可拖动预览。
    local preview = CreateFrame("Frame", "TTRLDurabilityPreview", self.frame)
    preview:SetWidth(60)
    preview:SetHeight(70)
    preview:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", -22, -18)
    preview:SetAlpha(0.55)
    self.preview = preview

    preview.head = self:CreatePreviewTexture(nil, 18, 22, "TOPRIGHT", preview, "TOPRIGHT", -20, 0, 0, 0.140625, 0, 0.171875)
    preview.shoulders = self:CreatePreviewTexture(nil, 48, 22, "TOP", preview.head, "BOTTOM", 0, 16, 0.140625, 0.515625, 0, 0.171875)
    preview.chest = self:CreatePreviewTexture(nil, 20, 22, "TOP", preview.shoulders, "TOP", 0, -7, 0.515625, 0.6640625, 0, 0.171875)
    preview.wrists = self:CreatePreviewTexture(nil, 44, 22, "TOP", preview.shoulders, "BOTTOM", 0, 7, 0.6640625, 1.0, 0, 0.171875)
    preview.hands = self:CreatePreviewTexture(nil, 42, 18, "TOP", preview.wrists, "BOTTOM", 0, 15, 0, 0.328125, 0.171875, 0.3046875)
    preview.waist = self:CreatePreviewTexture(nil, 16, 5, "TOP", preview.chest, "BOTTOM", 0, 6, 0.328125, 0.46875, 0.171875, 0.203125)
    preview.legs = self:CreatePreviewTexture(nil, 29, 20, "TOP", preview.waist, "BOTTOM", 0, 2, 0.46875, 0.6875, 0.171875, 0.3203125)
    preview.feet = self:CreatePreviewTexture(nil, 41, 32, "TOP", preview.legs, "BOTTOM", 0, 8, 0.6875, 1.0, 0.171875, 0.4140625)
    preview.weapon = self:CreatePreviewTexture(nil, 20, 45, "RIGHT", preview.wrists, "LEFT", 0, -6, 0, 0.140625, 0.3203125, 0.6640625)
    preview.shield = self:CreatePreviewTexture(nil, 25, 31, "LEFT", preview.wrists, "RIGHT", 0, 10, 0.1875, 0.375, 0.3203125, 0.5546875)
    preview.ranged = self:CreatePreviewTexture(nil, 28, 38, "TOP", preview.shield, "BOTTOM", 0, 5, 0.1875, 0.3984375, 0.5546875, 0.84375)
end

function Durability:CreateFrame()
    if self.frame then return end

    local frame = CreateFrame("Frame", "TTRLDurabilityFrame", UIParent)
    frame:SetWidth(DURABILITY_FRAME_WIDTH)
    frame:SetHeight(DURABILITY_FRAME_HEIGHT)
    frame:SetPoint("TOPRIGHT", TTRLMinimapFrame or UIParent, TTRLMinimapFrame and "BOTTOMRIGHT" or "TOPRIGHT", DURABILITY_DEFAULT_X, DURABILITY_DEFAULT_Y)
    frame:SetFrameStrata("MEDIUM")
    frame:SetFrameLevel(12)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    if frame.SetClampedToScreen then frame:SetClampedToScreen(true) end
    if TTRL.Style and TTRL.Style.ApplyBackdrop then TTRL.Style:ApplyBackdrop(frame) end

    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -5)
    frame.title:SetText("修理")
    frame.title:SetTextColor(1, 0.82, 0)

    frame.value = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.value:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 8, 6)
    frame.value:SetTextColor(0.9, 0.85, 0.72)

    frame:SetScript("OnEnter", function()
        GameTooltip:SetOwner(this, "ANCHOR_LEFT")
        GameTooltip:SetText("装备耐久", 1, 1, 1)
        GameTooltip:AddLine("装备损坏时显示，可在编辑模式中移动。", 0.72, 0.82, 0.92)
        if TTRL.Durability.lowestText then
            GameTooltip:AddLine("最低耐久: " .. TTRL.Durability.lowestText, 1, 0.82, 0)
        end
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    self.frame = frame
    self:CreatePreview()
end

function Durability:AnchorNativeFrame()
    if not self.frame or not DurabilityFrame then return end

    DurabilityFrame:SetParent(self.frame)
    DurabilityFrame:ClearAllPoints()
    DurabilityFrame:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", -8, -18)
    DurabilityFrame:SetScale(0.82)
    if DurabilityFrame.SetFrameLevel then
        DurabilityFrame:SetFrameLevel((self.frame:GetFrameLevel() or 12) + 1)
    end
end

function Durability:UpdateVisual()
    if not self.frame then return end

    local damaged, lowest = self:GetLowestDurability()
    local editActive = TTRL.EditMode and TTRL.EditMode.active == true
    local visible = damaged or editActive or (DurabilityFrame and DurabilityFrame.IsVisible and DurabilityFrame:IsVisible())
    local r, g, b = self:GetStatusColor(lowest)

    self.lowestText = PercentText(lowest)
    self.frame.value:SetText(self.lowestText)
    self.frame.value:SetTextColor(r, g, b)
    if self.frame.SetBackdropBorderColor then
        self.frame:SetBackdropBorderColor(r, g, b, 0.9)
    end

    if self.preview then
        if editActive and not (DurabilityFrame and DurabilityFrame.IsVisible and DurabilityFrame:IsVisible()) then
            self.preview:Show()
        else
            self.preview:Hide()
        end
    end

    if visible then
        self.frame:Show()
    else
        self.frame:Hide()
    end
end

function Durability:RegisterLayoutFrame()
    if not TTRL.Layout or not TTRL.Layout.RegisterFrame or not self.frame then return end

    TTRL.Layout:RegisterFrame("TTRLDurabilityFrame", self.frame, {
        label = "装备耐久",
        group = "系统",
        default = {
            point = "TOPRIGHT",
            relativeTo = "TTRLMinimapFrame",
            relativePoint = "BOTTOMRIGHT",
            -- 默认在小地图模块下方，右边缘对齐小地图模块，垂直间距 10px。
            x = DURABILITY_DEFAULT_X,
            y = DURABILITY_DEFAULT_Y,
            scale = 1,
        },
        overlayPadX = 4,
        overlayTop = 4,
        overlayBottom = 4,
    })
end

function Durability:Apply()
    self:CreateFrame()
    self:AnchorNativeFrame()
    self:RegisterLayoutFrame()
    self:UpdateVisual()

    if TTRL.Layout and TTRL.Layout.RefreshOverlays then
        TTRL.Layout:RefreshOverlays()
    end
end

function Durability:InstallEvents()
    if self.eventFrame then return end

    local frame = CreateFrame("Frame", "TTRLDurabilityEventFrame")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("UPDATE_INVENTORY_ALERTS")
    frame:RegisterEvent("UNIT_INVENTORY_CHANGED")
    frame:RegisterEvent("MERCHANT_SHOW")
    frame:RegisterEvent("MERCHANT_CLOSED")
    frame:SetScript("OnEvent", function()
        if event ~= "UNIT_INVENTORY_CHANGED" or not arg1 or arg1 == "player" then
            TTRL.Durability:Apply()
        end
    end)

    self.eventFrame = frame
end

function Durability:InstallTicker()
    if self.ticker then return end

    -- 原生 DurabilityFrame 有时会在装备耐久事件后重新设点；这里轻量校准位置和显示状态。
    local ticker = CreateFrame("Frame", "TTRLDurabilityTicker")
    ticker:SetScript("OnUpdate", function()
        local now = GetTime and GetTime() or 0
        if (this.nextUpdate or 0) > now then return end
        this.nextUpdate = now + 0.5
        TTRL.Durability:AnchorNativeFrame()
        TTRL.Durability:UpdateVisual()
    end)
    self.ticker = ticker
end

function Durability:Init()
    self:Apply()
    self:InstallEvents()
    self:InstallTicker()

    TTRL:RegisterMessage("TTRL_PROFILE_CHANGED", function()
        TTRL.Durability:Apply()
    end)

    TTRL:RegisterMessage("TTRL_EDIT_MODE_CHANGED", function()
        TTRL.Durability:Apply()
    end)
end

TTRL:NewDefaults("Durability", {
    enabled = true,
})

TTRL:NewModule("Durability", 39, function()
    TTRL.Durability:Init()
end)
