TTRL.CastBars = TTRL.CastBars or {}

local CastBars = TTRL.CastBars

local CAST_BAR_ID = "CastingBarFrame"
local DEFAULT_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local CASTBAR_TEX_PATH = "Interface\\AddOns\\TitanUI\\media\\tex\\castbar\\"
local BAR_TEXTURE = CASTBAR_TEX_PATH .. "CastingBarStandard2.tga"
local CHANNEL_TEXTURE = CASTBAR_TEX_PATH .. "CastingBarChannel.tga"
local INTERRUPTED_TEXTURE = CASTBAR_TEX_PATH .. "CastingBarInterrupted2.tga"
local BAR_BACKGROUND_TEXTURE = CASTBAR_TEX_PATH .. "CastingBarBackground2.tga"
local BAR_FRAME_TEXTURE = CASTBAR_TEX_PATH .. "uicastingbar2x.tga"
local BACKDROP_TEXTURE = "Interface\\Tooltips\\UI-Tooltip-Background"
local BORDER_TEXTURE = "Interface\\Tooltips\\UI-Tooltip-Border"
local CAST_BAR_WIDTH = 220
local CAST_BAR_HEIGHT = 16
local CAST_BAR_ICON_SIZE = 22
local CAST_BAR_ICON_GAP = 4
local CAST_BAR_STACK_GAP = 18

local function GetFrame(name)
    return getglobal and getglobal(name) or nil
end

local function Clamp(value, minValue, maxValue)
    value = tonumber(value) or minValue
    if value < minValue then return minValue end
    if value > maxValue then return maxValue end
    return value
end

local function IsEditActive()
    return TTRL.EditMode and TTRL.EditMode.active == true
end

function CastBars:GetOption(key)
    if TTRL.Profile and TTRL.Profile.GetOption then
        return TTRL.Profile:GetOption("CastBars", key)
    end
    return nil
end

function CastBars:HasSavedPosition()
    return TTRL.Layout and TTRL.Layout.HasSaved and TTRL.Layout:HasSaved(CAST_BAR_ID)
end

function CastBars:GetBar()
    return CastingBarFrame or GetFrame(CAST_BAR_ID)
end

function CastBars:HideOriginalArt()
    local names = {
        "CastingBarFrameBorder",
        "CastingBarFrameBorderShield",
        "CastingBarFrameFlash",
        "CastingBarFrameSpark",
        "CastingBarFrameText",
        "CastingBarBorder",
        "CastingBarFlash",
        "CastingBarSpark",
        "CastingBarText",
    }

    local i, region
    for i = 1, table.getn(names) do
        region = GetFrame(names[i])
        if region and not region.TTRLManaged then
            if region.SetTexture then region:SetTexture(nil) end
            if region.Hide then region:Hide() end
        end
    end
end

function CastBars:CreateArt()
    local bar = self:GetBar()
    if not bar or bar.TTRLModernized then return end

    local width = Clamp(self:GetOption("width") or CAST_BAR_WIDTH, 160, CAST_BAR_WIDTH)
    local height = Clamp(self:GetOption("height") or CAST_BAR_HEIGHT, 12, CAST_BAR_HEIGHT)
    local iconSize = Clamp(self:GetOption("iconSize") or CAST_BAR_ICON_SIZE, 16, CAST_BAR_ICON_SIZE)

    bar.TTRLModernized = true
    bar:SetWidth(width)
    bar:SetHeight(height)
    bar:SetStatusBarTexture(BAR_TEXTURE)
    bar:SetFrameStrata("MEDIUM")
    bar:SetFrameLevel(28)
    if bar.SetMovable then bar:SetMovable(true) end
    if bar.SetClampedToScreen then bar:SetClampedToScreen(true) end
    if bar.SetBackdrop then
        bar:SetBackdrop({
            bgFile = BACKDROP_TEXTURE,
            edgeFile = BORDER_TEXTURE,
            tile = true,
            tileSize = 16,
            edgeSize = 11,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        bar:SetBackdropColor(0, 0, 0, 0)
        bar:SetBackdropBorderColor(0, 0, 0, 0)
    end

    bar.TTRLBackground = bar:CreateTexture(nil, "BACKGROUND")
    bar.TTRLBackground:SetTexture(BAR_BACKGROUND_TEXTURE)
    bar.TTRLBackground:SetAllPoints(bar)
    bar.TTRLBackground:SetVertexColor(1, 1, 1, 0.95)

    bar.TTRLFrameBackground = bar:CreateTexture(nil, "BACKGROUND")
    bar.TTRLFrameBackground:SetTexture(BAR_FRAME_TEXTURE)
    bar.TTRLFrameBackground:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 1)
    bar.TTRLFrameBackground:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -1)
    bar.TTRLFrameBackground:SetVertexColor(1, 1, 1, 0.95)
    bar.TTRLFrameBackground:SetTexCoord(0.0009765625, 0.4130859375, 0.3671875, 0.41796875)

    bar.TTRLBorder = bar:CreateTexture(nil, "OVERLAY")
    bar.TTRLBorder:SetTexture(BAR_FRAME_TEXTURE)
    bar.TTRLBorder:SetPoint("TOPLEFT", bar, "TOPLEFT", -2, 2)
    bar.TTRLBorder:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 2, -2)
    bar.TTRLBorder:SetVertexColor(1, 1, 1, 1)
    bar.TTRLBorder:SetTexCoord(0.412109375, 0.828125, 0.001953125, 0.060546875)

    bar.TTRLName = bar:CreateFontString(nil, "OVERLAY")
    bar.TTRLName:SetPoint("CENTER", bar, "CENTER", 0, 0)
    bar.TTRLName:SetWidth(width - 76)
    bar.TTRLName:SetHeight(height)
    bar.TTRLName:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    bar.TTRLName:SetTextColor(1, 1, 1)
    if bar.TTRLName.SetJustifyH then bar.TTRLName:SetJustifyH("CENTER") end
    if bar.TTRLName.SetShadowColor then bar.TTRLName:SetShadowColor(0, 0, 0, 1) end
    if bar.TTRLName.SetShadowOffset then bar.TTRLName:SetShadowOffset(1, -1) end

    bar.TTRLTime = bar:CreateFontString(nil, "OVERLAY")
    bar.TTRLTime:SetPoint("RIGHT", bar, "RIGHT", -6, 0)
    bar.TTRLTime:SetWidth(42)
    bar.TTRLTime:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    bar.TTRLTime:SetTextColor(0.95, 0.95, 1)
    if bar.TTRLTime.SetJustifyH then bar.TTRLTime:SetJustifyH("RIGHT") end
    if bar.TTRLTime.SetShadowColor then bar.TTRLTime:SetShadowColor(0, 0, 0, 1) end
    if bar.TTRLTime.SetShadowOffset then bar.TTRLTime:SetShadowOffset(1, -1) end

    local iconFrame = CreateFrame("Frame", "TTRLCastingBarIconFrame", bar)
    iconFrame:SetWidth(iconSize)
    iconFrame:SetHeight(iconSize)
    iconFrame:SetPoint("RIGHT", bar, "LEFT", -CAST_BAR_ICON_GAP, 0)
    iconFrame:SetFrameStrata("MEDIUM")
    iconFrame:SetFrameLevel(30)
    if iconFrame.SetBackdrop then
        iconFrame:SetBackdrop({
            bgFile = BACKDROP_TEXTURE,
            edgeFile = BORDER_TEXTURE,
            tile = true,
            tileSize = 16,
            edgeSize = 8,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        iconFrame:SetBackdropColor(0.03, 0.04, 0.05, 0.96)
        iconFrame:SetBackdropBorderColor(0.18, 0.34, 0.52, 0.95)
    end

    iconFrame.icon = iconFrame:CreateTexture(nil, "ARTWORK")
    iconFrame.icon:SetPoint("TOPLEFT", iconFrame, "TOPLEFT", 2, -2)
    iconFrame.icon:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", -2, 2)
    iconFrame.icon:SetTexture(DEFAULT_ICON)
    bar.TTRLIconFrame = iconFrame

    self:HideOriginalArt()
end

function CastBars:ApplyBarTexture()
    local bar = self:GetBar()
    if not bar then return end

    if self.failed then
        bar:SetStatusBarTexture(INTERRUPTED_TEXTURE)
    elseif self.channeling or (bar.channeling == 1) then
        bar:SetStatusBarTexture(CHANNEL_TEXTURE)
    else
        bar:SetStatusBarTexture(BAR_TEXTURE)
    end
end

function CastBars:ApplyPosition()
    local bar = self:GetBar()
    if not bar or self:HasSavedPosition() then return end

    local anchor
    if TTRL.ActionBars and TTRL.ActionBars.GetDependentStackAnchor then
        anchor = TTRL.ActionBars:GetDependentStackAnchor()
    end
    anchor = anchor or (TTRL.ActionBars and (TTRL.ActionBars.actionBarFrame or TTRL.ActionBars.mainBar)) or UIParent

    local x = tonumber(self:GetOption("x"))
    if not x or x < -5 then
        x = ((CAST_BAR_ICON_SIZE + CAST_BAR_ICON_GAP) / 2)
    end
    local y = tonumber(self:GetOption("y")) or CAST_BAR_STACK_GAP
    bar:ClearAllPoints()
    bar:SetPoint("BOTTOM", anchor, "TOP", x, y)
end

function CastBars:FormatTime(value)
    value = Clamp(value or 0, 0, 9999)
    if value >= 10 then
        return tostring(math.ceil(value))
    end
    return string.format("%.1f", value)
end

function CastBars:BuildSpellIconCache()
    if self.spellIconsBuilt or not GetNumSpellTabs or not GetSpellTabInfo or not GetSpellName or not GetSpellTexture then return end

    self.spellIconsBuilt = true
    self.spellIcons = self.spellIcons or {}

    local bookType = BOOKTYPE_SPELL or "spell"
    local tab, _, _, offset, count, i, index, name, rank, texture
    for tab = 1, GetNumSpellTabs() do
        _, _, offset, count = GetSpellTabInfo(tab)
        offset = offset or 0
        count = count or 0
        for i = 1, count do
            index = offset + i
            name, rank = GetSpellName(index, bookType)
            texture = GetSpellTexture(index, bookType)
            if name and texture then
                self.spellIcons[name] = texture
                if rank and rank ~= "" then
                    self.spellIcons[name .. " " .. rank] = texture
                end
            end
        end
    end
end

function CastBars:GetSpellIcon(spellName)
    if not spellName or spellName == "" then return DEFAULT_ICON end

    self:BuildSpellIconCache()
    if self.spellIcons and self.spellIcons[spellName] then
        return self.spellIcons[spellName]
    end

    if TTRL.Static and TTRL.Static.GetSpellIcon then
        local icon = TTRL.Static:GetSpellIcon(spellName)
        if icon then return icon end
    end

    return DEFAULT_ICON
end

function CastBars:SetState(spellName, durationMs, channeling)
    local now = GetTime and GetTime() or 0
    local duration = (tonumber(durationMs) or 0) / 1000
    if duration <= 0 then
        local bar = self:GetBar()
        if bar and bar.GetMinMaxValues then
            local minValue, maxValue = bar:GetMinMaxValues()
            duration = (maxValue or 0) - (minValue or 0)
        end
    end
    if duration < 0 then duration = 0 end

    self.spellName = spellName or self.spellName or "施法中"
    self.startTime = now
    self.endTime = now + duration
    self.duration = duration
    self.channeling = channeling == true
    self.interrupted = nil
    self.failed = nil
    self.previewActive = nil
    self:UpdateDisplay()
end

function CastBars:Delay(durationMs)
    local delay = (tonumber(durationMs) or 0) / 1000
    if delay == 0 then return end
    self.endTime = (self.endTime or (GetTime and GetTime() or 0)) + delay
    self.duration = (self.duration or 0) + delay
end

function CastBars:Stop(message, failed)
    self.interrupted = message
    self.failed = failed == true
    self:UpdateDisplay()
end

function CastBars:GetTiming()
    local bar = self:GetBar()
    local now = GetTime and GetTime() or 0
    local duration = self.duration or 0
    local remaining = (self.endTime or now) - now

    if (not self.endTime or duration <= 0) and bar and bar.GetMinMaxValues then
        local minValue, maxValue = bar:GetMinMaxValues()
        duration = (maxValue or 0) - (minValue or 0)
        remaining = (maxValue or now) - now
    end

    if remaining < 0 then remaining = 0 end
    if duration < 0 then duration = 0 end
    return remaining, duration
end

function CastBars:IsActive()
    local bar = self:GetBar()
    if not bar then return nil end
    if bar.casting or bar.channeling or bar.fadeOut then return true end
    return (bar.holdTime and bar.holdTime > 0) or nil
end

function CastBars:ApplyColors()
    local bar = self:GetBar()
    if not bar then return end

    self:ApplyBarTexture()
    if self.failed then
        bar:SetStatusBarColor(1, 1, 1)
    elseif self.channeling or (bar.channeling == 1) then
        bar:SetStatusBarColor(1, 1, 1)
    else
        bar:SetStatusBarColor(1, 1, 1)
    end
end

function CastBars:UpdateDisplay()
    local bar = self:GetBar()
    if not bar then return end

    self:CreateArt()
    self:HideOriginalArt()
    self:ApplyPosition()
    self:ApplyColors()

    local active = self:IsActive()
    local preview = IsEditActive() and not active
    if preview then
        self.previewActive = true
        self.spellName = self.spellName or "火球术"
        self.duration = self.duration or 2.5
        self.endTime = (GetTime and GetTime() or 0) + 1.8
        bar:SetMinMaxValues(0, 2.5)
        bar:SetValue(0.7)
        bar:Show()
    elseif self.previewActive and not active then
        self.previewActive = nil
        if bar.TTRLIconFrame then bar.TTRLIconFrame:Hide() end
        if bar.Hide then bar:Hide() end
        return
    end

    local name = self.interrupted or self.spellName or "施法中"
    local remaining, duration = self:GetTiming()
    local icon = self:GetSpellIcon(self.spellName)

    if bar.TTRLName then bar.TTRLName:SetText(name) end
    if bar.TTRLTime then
        if duration and duration > 0 then
            bar.TTRLTime:SetText(self:FormatTime(remaining))
        else
            bar.TTRLTime:SetText("")
        end
    end
    if bar.TTRLIconFrame and bar.TTRLIconFrame.icon then
        bar.TTRLIconFrame.icon:SetTexture(icon)
    end
    if bar.TTRLIconFrame then
        if bar.IsVisible and bar:IsVisible() then bar.TTRLIconFrame:Show() else bar.TTRLIconFrame:Hide() end
    end

    if not preview and not self:IsActive() and bar.TTRLIconFrame then
        bar.TTRLIconFrame:Hide()
    end
end

function CastBars:OnCastEvent(eventName, spellName, durationMs)
    if eventName == "SPELLCAST_START" then
        self:SetState(spellName, durationMs, nil)
    elseif eventName == "SPELLCAST_CHANNEL_START" then
        self:SetState(spellName, durationMs, true)
    elseif eventName == "SPELLCAST_CHANNEL_UPDATE" then
        self:SetState(self.spellName, durationMs, true)
    elseif eventName == "SPELLCAST_DELAYED" then
        self:Delay(spellName)
    elseif eventName == "SPELLCAST_INTERRUPTED" then
        self:Stop("已打断", true)
    elseif eventName == "SPELLCAST_FAILED" then
        self:Stop("施法失败", true)
    elseif eventName == "SPELLCAST_STOP" or eventName == "SPELLCAST_CHANNEL_STOP" then
        self:UpdateDisplay()
    elseif eventName == "LEARNED_SPELL_IN_TAB" or eventName == "SPELLS_CHANGED" then
        self.spellIconsBuilt = nil
        self:BuildSpellIconCache()
    elseif eventName == "PLAYER_ENTERING_WORLD" then
        self:ApplyPosition()
        self:UpdateDisplay()
    end
end

function CastBars:InstallEvents()
    if self.eventFrame then return end

    local frame = CreateFrame("Frame", "TTRLCastBarsEventFrame")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("SPELLCAST_START")
    frame:RegisterEvent("SPELLCAST_STOP")
    frame:RegisterEvent("SPELLCAST_FAILED")
    frame:RegisterEvent("SPELLCAST_INTERRUPTED")
    frame:RegisterEvent("SPELLCAST_DELAYED")
    frame:RegisterEvent("SPELLCAST_CHANNEL_START")
    frame:RegisterEvent("SPELLCAST_CHANNEL_UPDATE")
    frame:RegisterEvent("SPELLCAST_CHANNEL_STOP")
    frame:RegisterEvent("LEARNED_SPELL_IN_TAB")
    frame:RegisterEvent("SPELLS_CHANGED")
    frame:SetScript("OnEvent", function()
        TTRL.CastBars:OnCastEvent(event, arg1, arg2)
    end)
    self.eventFrame = frame
end

function CastBars:InstallHooks()
    local bar = self:GetBar()
    if not bar or self.hooked then return end
    self.hooked = true

    self.oldOnUpdate = bar.GetScript and bar:GetScript("OnUpdate") or nil
    bar:SetScript("OnUpdate", function()
        if TTRL.CastBars.oldOnUpdate then
            TTRL.CastBars.oldOnUpdate()
        end
        TTRL.CastBars:UpdateDisplay()
    end)

    self.oldOnShow = bar.GetScript and bar:GetScript("OnShow") or nil
    bar:SetScript("OnShow", function()
        if TTRL.CastBars.oldOnShow then
            TTRL.CastBars.oldOnShow()
        end
        TTRL.CastBars:UpdateDisplay()
    end)

    self.oldOnHide = bar.GetScript and bar:GetScript("OnHide") or nil
    bar:SetScript("OnHide", function()
        if TTRL.CastBars.oldOnHide then
            TTRL.CastBars.oldOnHide()
        end
        local castBar = TTRL.CastBars:GetBar()
        if castBar and castBar.TTRLIconFrame then castBar.TTRLIconFrame:Hide() end
    end)
end

function CastBars:RegisterLayoutFrame()
    if not TTRL.Layout or not TTRL.Layout.RegisterFrame then return end

    TTRL.Layout:RegisterFrame(CAST_BAR_ID, CAST_BAR_ID, {
        label = "玩家施法条",
        group = "施法条",
        overlayPadX = CAST_BAR_ICON_SIZE + CAST_BAR_ICON_GAP + 8,
        overlayTop = 8,
        overlayBottom = 8,
    })
end

function CastBars:Init()
    self:CreateArt()
    self:ApplyPosition()
    self:InstallHooks()
    self:InstallEvents()
    self:RegisterLayoutFrame()
    self:UpdateDisplay()

    TTRL:RegisterMessage("TTRL_EDIT_MODE_CHANGED", function()
        TTRL.CastBars:ApplyPosition()
        TTRL.CastBars:UpdateDisplay()
    end)

    TTRL:RegisterMessage("TTRL_PROFILE_CHANGED", function()
        TTRL.CastBars:ApplyPosition()
        TTRL.CastBars:UpdateDisplay()
    end)
end

TTRL:NewDefaults("CastBars", {
    enabled = true,
    width = CAST_BAR_WIDTH,
    height = CAST_BAR_HEIGHT,
    iconSize = CAST_BAR_ICON_SIZE,
    x = ((CAST_BAR_ICON_SIZE + CAST_BAR_ICON_GAP) / 2),
    y = CAST_BAR_STACK_GAP,
})

TTRL:NewModule("CastBars", 41, function()
    TTRL.CastBars:Init()
end)
