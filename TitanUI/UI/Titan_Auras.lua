TTRL.Auras = TTRL.Auras or {}

local Auras = TTRL.Auras

local AURA_FRAME_WIDTH = 300
local AURA_FRAME_HEIGHT = 210
-- 增益/减益窗口默认锚到 TTRLMinimapFrame 模块外框左侧，和模块边框保留 10px。
local AURA_MINIMAP_GAP = 10
local AURA_TIME_UPDATE_INTERVAL = 0.25
local AURA_BUTTON_MAX = 40
local AURA_TIME_FONT_SIZE = 13

local function GetFrame(name)
    return getglobal and getglobal(name) or nil
end

local function IsEnabledValue(value)
    if value == true or value == 1 then return true end
    value = tostring(value or "")
    return value == "1" or value == "true"
end

local function FormatAuraTime(seconds)
    seconds = tonumber(seconds) or 0
    if seconds <= 0 then return "N/A" end
    if seconds >= 86400 then
        return tostring(math.ceil(seconds / 86400)) .. "d"
    elseif seconds >= 3600 then
        return tostring(math.ceil(seconds / 3600)) .. "h"
    elseif seconds >= 60 then
        return tostring(math.ceil(seconds / 60)) .. "m"
    end
    return tostring(math.ceil(seconds))
end

local function SetAuraTimeColor(text, seconds)
    if not text then return end
    seconds = tonumber(seconds) or 0
    if seconds <= 0 then
        text:SetTextColor(0.72, 0.78, 0.84)
    elseif seconds <= 30 then
        text:SetTextColor(1, 0.22, 0.14)
    elseif seconds <= 600 then
        text:SetTextColor(1, 0.82, 0)
    else
        text:SetTextColor(0.40, 1, 0.40)
    end
end

local function EnsureAuraTimeText(button)
    if not button then return nil end
    if button.TTRLAuraTimeText then return button.TTRLAuraTimeText end

    local text = button:CreateFontString(nil, "OVERLAY")
    if text.SetFont then
        text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", AURA_TIME_FONT_SIZE, "OUTLINE")
    end
    text:SetPoint("TOP", button, "BOTTOM", 0, -2)
    text:SetJustifyH("CENTER")
    text:SetText("N/A")
    text:Hide()
    button.TTRLAuraTimeText = text
    return text
end

local function GetButtonTexture(button)
    if not button or not button.GetName then return nil end

    local icon = GetFrame(button:GetName() .. "Icon")
    if icon and icon.GetTexture then
        return icon:GetTexture()
    end
    return nil
end

local function GetPlayerBuffTextureSafe(buffIndex)
    if not buffIndex or buffIndex < 0 or not GetPlayerBuffTexture then return nil end

    local ok, texture = pcall(GetPlayerBuffTexture, buffIndex)
    return ok and texture or nil
end

local function HasPlayerBuffTexture(buffIndex)
    return GetPlayerBuffTextureSafe(buffIndex) and true or nil
end

local function GetPlayerBuffIndexFromDisplay(displayIndex, filter)
    if not GetPlayerBuff or displayIndex == nil then return nil end

    local ok, buffIndex = pcall(GetPlayerBuff, displayIndex, filter)
    if ok and buffIndex and buffIndex >= 0 then
        return buffIndex
    end
    return nil
end

local function GetButtonBuffIndex(button, displayIndex, filter)
    local buttonTexture = GetButtonTexture(button)
    local buffIndex = GetPlayerBuffIndexFromDisplay(displayIndex, filter)
    if buffIndex then
        if not buttonTexture or GetPlayerBuffTextureSafe(buffIndex) == buttonTexture then
            return buffIndex
        end
    end

    if button and button.GetID then
        buffIndex = button:GetID()
        if HasPlayerBuffTexture(buffIndex) then
            if not buttonTexture or GetPlayerBuffTextureSafe(buffIndex) == buttonTexture then
                return buffIndex
            end
        end
    end

    return nil
end

local function GetPlayerBuffTime(buffIndex)
    if not buffIndex or not GetPlayerBuffTimeLeft then return nil end

    local ok, timeLeft = pcall(GetPlayerBuffTimeLeft, buffIndex)
    if ok and timeLeft then
        return tonumber(timeLeft) or 0
    end
    return nil
end

local function HideDurationFontString(fontString)
    if not fontString then return end
    if fontString.SetText then fontString:SetText("") end
    if fontString.Hide then fontString:Hide() end
end

local function RestoreDurationFontString(fontString)
    if fontString and fontString.SetAlpha then
        fontString:SetAlpha(1)
    end
end

local function HideNativeAuraTime(button)
    if not button then return end

    local name = button.GetName and button:GetName() or nil
    if name then
        HideDurationFontString(GetFrame(name .. "Duration"))
        HideDurationFontString(GetFrame(name .. "Time"))
    end

    HideDurationFontString(button.Duration)
    HideDurationFontString(button.duration)
    HideDurationFontString(button.time)
end

local function RestoreNativeAuraTime(button)
    if not button then return end

    local name = button.GetName and button:GetName() or nil
    if name then
        RestoreDurationFontString(GetFrame(name .. "Duration"))
        RestoreDurationFontString(GetFrame(name .. "Time"))
    end

    RestoreDurationFontString(button.Duration)
    RestoreDurationFontString(button.duration)
    RestoreDurationFontString(button.time)
end

local function GetNativeAuraTimeText(button)
    if not button then return nil end

    local name = button.GetName and button:GetName() or nil
    local text
    if name then
        text = GetFrame(name .. "Duration")
        if text then return text end
        text = GetFrame(name .. "Time")
        if text then return text end
    end

    return button.Duration or button.duration or button.time
end

local function NativeAuraTimeHasText(button)
    local text = GetNativeAuraTimeText(button)
    if not text or not text.GetText then return nil end

    local value = text:GetText()
    return value and value ~= ""
end

local HideAuraButtonTime

local function UpdateAuraButtonTime(button, displayIndex, filter)
    if not button then return nil end

    if TTRL.Auras and not TTRL.Auras:IsDurationTextEnabled() then
        HideNativeAuraTime(button)
        HideAuraButtonTime(button)
        return nil
    end
    RestoreNativeAuraTime(button)

    if not button.IsShown or not button:IsShown() then
        HideNativeAuraTime(button)
        HideAuraButtonTime(button)
        return nil
    end

    local buffIndex = GetButtonBuffIndex(button, displayIndex, filter)
    if not HasPlayerBuffTexture(buffIndex) then
        HideNativeAuraTime(button)
        HideAuraButtonTime(button)
        return nil
    end

    local timeLeft = GetPlayerBuffTime(buffIndex)
    if NativeAuraTimeHasText(button) or (timeLeft and timeLeft > 0) then
        HideAuraButtonTime(button)
        return true
    end

    local text = EnsureAuraTimeText(button)
    if not text then return nil end
    text:SetText("N/A")
    SetAuraTimeColor(text, 0)
    text:Show()
    return true
end

local function UpdateTempEnchantTime(button, milliseconds)
    if not button then return nil end

    if TTRL.Auras and not TTRL.Auras:IsDurationTextEnabled() then
        HideNativeAuraTime(button)
        HideAuraButtonTime(button)
        return nil
    end
    RestoreNativeAuraTime(button)

    if not button.IsShown or not button:IsShown() then
        HideNativeAuraTime(button)
        HideAuraButtonTime(button)
        return nil
    end

    local seconds = (tonumber(milliseconds) or 0) / 1000
    if NativeAuraTimeHasText(button) or seconds > 0 then
        HideAuraButtonTime(button)
        return true
    end

    local text = EnsureAuraTimeText(button)
    if not text then return nil end
    text:SetText("N/A")
    SetAuraTimeColor(text, 0)
    text:Show()
    return true
end

HideAuraButtonTime = function(button)
    if button and button.TTRLAuraTimeText then
        button.TTRLAuraTimeText:SetText("")
        button.TTRLAuraTimeText:Hide()
    end
end

function Auras:IsDurationTextEnabled()
    if TTRL.Options and TTRL.Options.IsBuffDurationEnabled then
        return TTRL.Options:IsBuffDurationEnabled() == true
    end

    if SHOW_BUFF_DURATIONS == nil then return true end
    return IsEnabledValue(SHOW_BUFF_DURATIONS)
end

function Auras:CreateAnchor()
    if self.frame then return end

    local frame = CreateFrame("Frame", "TTRLAurasFrame", UIParent)
    frame:SetWidth(AURA_FRAME_WIDTH)
    frame:SetHeight(AURA_FRAME_HEIGHT)
    -- 这里使用 TTRLMinimapFrame 外框，不使用 TTRLMinimapMapHolder，避免按小地图圆形本体计算间距。
    frame:SetPoint("TOPRIGHT", TTRLMinimapFrame or UIParent, TTRLMinimapFrame and "TOPLEFT" or "TOPRIGHT", -AURA_MINIMAP_GAP, 0)
    frame:SetFrameStrata("MEDIUM")
    frame:SetFrameLevel(12)
    frame:SetMovable(true)
    frame:EnableMouse(false)
    if frame.SetClampedToScreen then frame:SetClampedToScreen(true) end

    self.frame = frame
end

function Auras:AnchorStandaloneDebuffs()
    if not self.frame then return end

    -- 1.12 原生玩家 Debuff 通常走 BuffButton 后半段；这里兼容可能额外存在的 DebuffButton 命名。
    local firstDebuff = GetFrame("DebuffButton1") or GetFrame("DebuffButton0")
    if firstDebuff then
        firstDebuff:ClearAllPoints()
        firstDebuff:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", 0, -120)
    end
end

function Auras:AnchorNativeFrames()
    if not self.frame then return end

    if TemporaryEnchantFrame then
        TemporaryEnchantFrame:SetParent(self.frame)
        TemporaryEnchantFrame:ClearAllPoints()
        TemporaryEnchantFrame:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", 0, 0)
    end

    if BuffFrame then
        BuffFrame:SetParent(self.frame)
        if not TemporaryEnchantFrame then
            BuffFrame:ClearAllPoints()
            BuffFrame:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", 0, 0)
        end
    end

    self:AnchorStandaloneDebuffs()
end

function Auras:UpdateBuffButtonTime(displayIndex)
    local button = GetFrame("BuffButton" .. tostring(displayIndex))
    if not button then return nil end

    if UpdateAuraButtonTime(button, displayIndex, "HELPFUL") then
        return true
    end

    -- 原生 1.12 的玩家 Debuff 可能复用 BuffButton 后半段。
    if displayIndex and displayIndex >= 16 and UpdateAuraButtonTime(button, displayIndex - 16, "HARMFUL") then
        return true
    end

    return UpdateAuraButtonTime(button, displayIndex, "HARMFUL")
end

function Auras:UpdateStandaloneDebuffButtonTime(displayIndex)
    local button = GetFrame("DebuffButton" .. tostring(displayIndex))
    if not button then return nil end

    if UpdateAuraButtonTime(button, displayIndex, "HARMFUL") then
        return true
    end
    if displayIndex and displayIndex > 0 then
        return UpdateAuraButtonTime(button, displayIndex - 1, "HARMFUL")
    end
    return nil
end

function Auras:UpdateTemporaryEnchantTimes()
    if not self:IsDurationTextEnabled() then
        HideNativeAuraTime(TempEnchant1)
        HideNativeAuraTime(TempEnchant2)
        HideAuraButtonTime(TempEnchant1)
        HideAuraButtonTime(TempEnchant2)
        return nil
    end

    if not GetWeaponEnchantInfo then return nil end

    local hasMainHand, mainHandExpiration, _, hasOffHand, offHandExpiration = GetWeaponEnchantInfo()

    if hasMainHand then
        UpdateTempEnchantTime(TempEnchant1, mainHandExpiration)
    else
        HideAuraButtonTime(TempEnchant1)
    end

    if hasOffHand then
        UpdateTempEnchantTime(TempEnchant2, offHandExpiration)
    else
        HideAuraButtonTime(TempEnchant2)
    end
end

function Auras:HideAllTimes()
    local i
    for i = 0, AURA_BUTTON_MAX do
        HideNativeAuraTime(GetFrame("BuffButton" .. tostring(i)))
        HideNativeAuraTime(GetFrame("DebuffButton" .. tostring(i)))
        HideAuraButtonTime(GetFrame("BuffButton" .. tostring(i)))
        HideAuraButtonTime(GetFrame("DebuffButton" .. tostring(i)))
        HideNativeAuraTime(GetFrame("TargetFrameBuff" .. tostring(i)))
        HideNativeAuraTime(GetFrame("TargetFrameDebuff" .. tostring(i)))
        HideNativeAuraTime(GetFrame("TargetofTargetFrameDebuff" .. tostring(i)))
    end
    HideNativeAuraTime(TempEnchant1)
    HideNativeAuraTime(TempEnchant2)
    HideAuraButtonTime(TempEnchant1)
    HideAuraButtonTime(TempEnchant2)
end

function Auras:UpdateAllTimes()
    if not self:IsDurationTextEnabled() then
        self:HideAllTimes()
        return
    end

    local i
    for i = 0, AURA_BUTTON_MAX do
        self:UpdateBuffButtonTime(i)
        self:UpdateStandaloneDebuffButtonTime(i)
    end
    self:UpdateTemporaryEnchantTimes()
end

function Auras:RegisterLayoutFrame()
    if not TTRL.Layout or not TTRL.Layout.RegisterFrame or not self.frame then return end

    TTRL.Layout:RegisterFrame("TTRLAurasFrame", self.frame, {
        label = "增益/减益",
        group = "光环",
        default = {
            point = "TOPRIGHT",
            relativeTo = "TTRLMinimapFrame",
            relativePoint = "TOPLEFT",
            -- 默认放在小地图模块左侧，和小地图编辑框至少保留 10px 间距。
            x = -AURA_MINIMAP_GAP,
            y = 0,
            scale = 1,
        },
        overlayPadX = 4,
        overlayTop = 4,
        overlayBottom = 4,
    })
end

function Auras:Apply()
    self:CreateAnchor()
    self:AnchorNativeFrames()
    self:RegisterLayoutFrame()
    self:UpdateAllTimes()

    if TTRL.Layout and TTRL.Layout.RefreshOverlays then
        TTRL.Layout:RefreshOverlays()
    end
end

function Auras:InstallHooks()
    if self.hooksInstalled then return end
    self.hooksInstalled = true

    if BuffButtons_UpdatePositions then
        self.oldBuffButtonsUpdatePositions = BuffButtons_UpdatePositions
        BuffButtons_UpdatePositions = function(a1, a2, a3, a4, a5)
            local result = TTRL.Auras.oldBuffButtonsUpdatePositions(a1, a2, a3, a4, a5)
            TTRL.Auras:AnchorNativeFrames()
            return result
        end
    end

    if BuffFrame_Update then
        self.oldBuffFrameUpdate = BuffFrame_Update
        BuffFrame_Update = function(a1, a2, a3, a4, a5)
            local result = TTRL.Auras.oldBuffFrameUpdate(a1, a2, a3, a4, a5)
            TTRL.Auras:AnchorNativeFrames()
            TTRL.Auras:UpdateAllTimes()
            return result
        end
    end

    if BuffButton_Update then
        self.oldBuffButtonUpdate = BuffButton_Update
        BuffButton_Update = function(buttonName, buffIndex, filter)
            local result = TTRL.Auras.oldBuffButtonUpdate(buttonName, buffIndex, filter)
            TTRL.Auras:UpdateAllTimes()
            return result
        end
    end

    if BuffFrame_Enchant_OnUpdate then
        self.oldBuffFrameEnchantOnUpdate = BuffFrame_Enchant_OnUpdate
        BuffFrame_Enchant_OnUpdate = function(a1, a2, a3, a4, a5)
            local result = TTRL.Auras.oldBuffFrameEnchantOnUpdate(a1, a2, a3, a4, a5)
            TTRL.Auras:AnchorNativeFrames()
            TTRL.Auras:UpdateTemporaryEnchantTimes()
            return result
        end
    end
end

function Auras:InstallEvents()
    if self.eventFrame then return end

    local frame = CreateFrame("Frame", "TTRLAurasEventFrame")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("PLAYER_AURAS_CHANGED")
    frame:RegisterEvent("UNIT_INVENTORY_CHANGED")
    frame:SetScript("OnEvent", function()
        if event ~= "UNIT_INVENTORY_CHANGED" or not arg1 or arg1 == "player" then
            TTRL.Auras:Apply()
            TTRL.Auras:UpdateAllTimes()
        end
    end)
    frame:SetScript("OnUpdate", function()
        this.elapsed = (this.elapsed or 0) + (arg1 or 0)
        if this.elapsed < AURA_TIME_UPDATE_INTERVAL then return end
        this.elapsed = 0
        TTRL.Auras:UpdateAllTimes()
    end)

    self.eventFrame = frame
end

function Auras:Init()
    self:Apply()
    self:InstallHooks()
    self:InstallEvents()

    TTRL:RegisterMessage("TTRL_PROFILE_CHANGED", function()
        TTRL.Auras:Apply()
    end)

    TTRL:RegisterMessage("TTRL_EDIT_MODE_CHANGED", function()
        TTRL.Auras:Apply()
    end)
end

TTRL:NewDefaults("Auras", {
    enabled = true,
})

TTRL:NewModule("Auras", 39, function()
    TTRL.Auras:Init()
end)
