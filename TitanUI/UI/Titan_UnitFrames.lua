TTRL.UnitFrames = TTRL.UnitFrames or {}

local UnitFrames = TTRL.UnitFrames
UnitFrames.records = UnitFrames.records or {}
UnitFrames.powerRecords = UnitFrames.powerRecords or {}
UnitFrames.tot = UnitFrames.tot or {}
UnitFrames.targetCast = UnitFrames.targetCast or {}
UnitFrames.clickRecords = UnitFrames.clickRecords or {}
UnitFrames.playerModern = UnitFrames.playerModern or {}
UnitFrames.targetModern = UnitFrames.targetModern or {}

local TOT_DEFAULT_POINT = {
    point = "TOPRIGHT",
    relativeTo = "TargetFrame",
    relativePoint = "BOTTOMRIGHT",
    x = -3,
    y = 28,
    scale = 1,
}

local TARGET_CAST_DEFAULT_WIDTH = 150
local TARGET_CAST_BAR_HEIGHT = 14
local TARGET_CAST_TEXT_HEIGHT = 10
local TARGET_CAST_FRAME_HEIGHT = 26
local TARGET_CAST_OFFSET_X = 5
local TARGET_CAST_AURA_GAP = 8
local TARGET_CAST_TEXT_PAD_X = 5
local TARGET_AURA_SCAN_MAX = 32

-- 目标的目标微调：下面这些是整体尺寸和各元素大小，位置在 ApplyTargetOfTargetPetLayout 里调。
local TOT_PET_FALLBACK_WIDTH = 120
local TOT_PET_FALLBACK_HEIGHT = 49
local TOT_PET_PORTRAIT_SIZE = 37
local TOT_PET_HEALTH_WIDTH = 70
local TOT_PET_HEALTH_HEIGHT = 11
local TOT_PET_MANA_WIDTH = 74
local TOT_PET_MANA_HEIGHT = 8
local TOT_PET_NAME_WIDTH = 68
local TOT_PET_NAME_HEIGHT = 10

local UNIT_CLICK_FRAMES = {
    PlayerFrame = { unit = "player", dropDown = "PlayerFrameDropDown", x = 106, y = 27 },
    TargetFrame = { unit = "target", dropDown = "TargetFrameDropDown", x = 120, y = 10 },
}

local UNITFRAME_TEX_PATH = "Interface\\AddOns\\TitanUI\\media\\tex\\unitframes\\"
local CASTBAR_TEX_PATH = "Interface\\AddOns\\TitanUI\\media\\tex\\castbar\\"
local WHITE_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local CASTBAR_STANDARD_TEXTURE = CASTBAR_TEX_PATH .. "CastingBarStandard2.tga"
local CASTBAR_CHANNEL_TEXTURE = CASTBAR_TEX_PATH .. "CastingBarChannel.tga"
local CASTBAR_BACKGROUND_TEXTURE = CASTBAR_TEX_PATH .. "CastingBarBackground2.tga"
local CASTBAR_FRAME_TEXTURE = CASTBAR_TEX_PATH .. "uicastingbar2x.tga"
local PLAYER_TEX_PATH = UNITFRAME_TEX_PATH
local TARGET_TEX_PATH = UNITFRAME_TEX_PATH
local TOT_BACKGROUND_TEXTURE = TARGET_TEX_PATH .. "ui-hud-unitframe-targetoftarget-portraiton-2x.tga"
local TOT_HEALTH_TEXTURE = TARGET_TEX_PATH .. "UI-HUD-UnitFrame-TargetofTarget-PortraitOn-Bar-Health-Status.tga"
local TOT_MANA_TEXTURE = TARGET_TEX_PATH .. "UI-HUD-UnitFrame-TargetofTarget-PortraitOn-Bar-Mana.tga"
local PLAYER_FRAME_WIDTH = 198
local PLAYER_FRAME_HEIGHT = 71
local PLAYER_BAR_WIDTH = 124
local PLAYER_HEALTH_HEIGHT = 20
local PLAYER_MANA_HEIGHT = 11
local PLAYER_PORTRAIT_SIZE = 57
local TARGET_FRAME_WIDTH = 192
local TARGET_FRAME_HEIGHT = 67
local TARGET_HEALTH_WIDTH = 126
local TARGET_HEALTH_HEIGHT = 20
local TARGET_MANA_WIDTH = 134
local TARGET_MANA_HEIGHT = 10
local TARGET_PORTRAIT_SIZE = 56

local function GetFrame(name)
    return getglobal and getglobal(name) or nil
end

local function IsEditActive()
    return TTRL.EditMode and TTRL.EditMode.active == true
end

local function IsStatusTextEnabled()
    if TTRL.Options and TTRL.Options.IsStatusTextEnabled then
        return TTRL.Options:IsStatusTextEnabled() == true
    end
    if SHOW_FULLSCREEN_STATUS ~= nil then
        return tostring(SHOW_FULLSCREEN_STATUS) == "1"
    end
    if SHOW_STATUS_TEXT ~= nil then
        return tostring(SHOW_STATUS_TEXT) == "1"
    end
    return true
end

local function FormatHealth(value)
    value = tonumber(value) or 0
    if value >= 1000000 then
        return string.format("%.1fm", value / 1000000)
    elseif value >= 10000 then
        return string.format("%.1fk", value / 1000)
    end
    return tostring(value)
end

local function HealthPercent(value, maxValue)
    value = tonumber(value) or 0
    maxValue = tonumber(maxValue) or 0
    if maxValue <= 0 then return 0 end
    return math.floor(value * 100 / maxValue + 0.5)
end

local function HideKnownBlizzardHealthText(names)
    local i
    for i = 1, table.getn(names) do
        local fontString = GetFrame(names[i])
        if fontString and fontString.Hide then
            fontString:SetText("")
            if fontString.SetAlpha then fontString:SetAlpha(0) end
            fontString:Hide()
        end
    end
end

local function HideKnownBlizzardTextOnly(names)
    local i
    for i = 1, table.getn(names) do
        local fontString = GetFrame(names[i])
        if fontString and fontString.Hide then
            if fontString.SetAlpha then fontString:SetAlpha(0) end
            fontString:Hide()
        end
    end
end

local function ShowKnownBlizzardHealthText(names)
    local i
    for i = 1, table.getn(names) do
        local fontString = GetFrame(names[i])
        if fontString and fontString.Show then
            if fontString.SetAlpha then fontString:SetAlpha(1) end
            fontString:Show()
        end
    end
end

local function SetFontString(fontString, size)
    if not fontString then return end
    fontString:SetTextColor(1, 1, 1)
    if fontString.SetFont then
        fontString:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size or 9, "OUTLINE")
    end
end

local function SetFrameSize(frame, width, height)
    if not frame then return end
    if frame.SetWidth then frame:SetWidth(width) end
    if frame.SetHeight then frame:SetHeight(height) end
end

local function SetStatusBarTexture(bar, texture)
    if not bar then return end
    texture = texture or "Interface\\TargetingFrame\\UI-StatusBar"
    if bar.SetStatusBarTexture then
        bar:SetStatusBarTexture(texture)
    elseif bar.SetTexture then
        bar:SetTexture(texture)
    end
end

local function SetStatusBarColor(bar, r, g, b)
    if not bar then return end
    if bar.SetStatusBarColor then
        bar:SetStatusBarColor(r, g, b)
    elseif bar.SetVertexColor then
        bar:SetVertexColor(r, g, b)
    end
end

local function SetBarValue(bar, value, maxValue)
    if not bar then return end
    maxValue = tonumber(maxValue) or 0
    value = tonumber(value) or 0
    if maxValue <= 0 then maxValue = 1 end
    if value <= 0 then value = 0.001 end
    if bar.SetMinMaxValues then bar:SetMinMaxValues(0, maxValue) end
    if bar.SetValue then bar:SetValue(value) end
end

local function GetPowerColor(unit)
    local powerType = UnitPowerType and UnitPowerType(unit) or 0
    if powerType == 1 then
        return 1, 0, 0
    elseif powerType == 2 or powerType == 3 then
        return 1, 1, 0
    end
    return 0, 0.42, 1
end

local function GetHealthColor(unit)
    if UnitIsTapped and UnitIsTappedByPlayer and UnitIsTapped(unit) and not UnitIsTappedByPlayer(unit) and not UnitIsPlayer(unit) then
        return 0.5, 0.5, 0.5
    end

    if UnitIsPlayer and UnitIsPlayer(unit) and UnitClass then
        local _, class = UnitClass(unit)
        local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if color then return color.r, color.g, color.b end
    end

    if UnitReaction then
        local reaction = UnitReaction("player", unit)
        if reaction then
            if reaction >= 5 then return 0, 1, 0 end
            if reaction == 4 then return 1, 1, 0 end
            return 1, 0, 0
        end
    end

    return 0, 1, 0
end

local function HideFrameRegion(frame)
    if not frame then return end
    if frame.SetTexture then frame:SetTexture(nil) end
    if frame.Hide then frame:Hide() end
    if frame.SetAlpha then frame:SetAlpha(0) end
end

local function ShowFrameRegion(frame)
    if not frame then return end
    if frame.SetAlpha then frame:SetAlpha(1) end
    if frame.Show then frame:Show() end
end

local function StopFrameFlash(frame)
    if not frame then return end
    if UIFrameIsFlashing and UIFrameFlashStop and UIFrameIsFlashing(frame) then
        pcall(UIFrameFlashStop, frame)
    end
    if frame.Hide then frame:Hide() end
end

local function StartFrameFlash(frame)
    if not frame then return end
    if frame.Show then frame:Show() end
    if frame.SetAlpha then frame:SetAlpha(1) end
    if UIFrameFlash then
        if not UIFrameIsFlashing or not UIFrameIsFlashing(frame) then
            pcall(UIFrameFlash, frame, 0.5, 0.5, -1)
        end
    end
end

local function SafeRegisterEvent(frame, eventName)
    if not frame or not eventName or not frame.RegisterEvent then return end
    pcall(frame.RegisterEvent, frame, eventName)
end

function UnitFrames:GetPlayerPowerTexture()
    local powerType = UnitPowerType and UnitPowerType("player") or 0
    if powerType == 1 then
        return PLAYER_TEX_PATH .. "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Rage.tga"
    elseif powerType == 2 then
        return PLAYER_TEX_PATH .. "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Focus.tga"
    elseif powerType == 3 then
        return PLAYER_TEX_PATH .. "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Energy.tga"
    end
    return PLAYER_TEX_PATH .. "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Mana.tga"
end

function UnitFrames:GetTargetPowerTexture()
    local powerType = UnitPowerType and UnitPowerType("target") or 0
    if powerType == 1 then
        return TARGET_TEX_PATH .. "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Rage.tga"
    elseif powerType == 2 then
        return TARGET_TEX_PATH .. "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Focus.tga"
    elseif powerType == 3 then
        return TARGET_TEX_PATH .. "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Energy.tga"
    end
    return TARGET_TEX_PATH .. "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana.tga"
end

function UnitFrames:GetTargetOfTargetPowerTexture()
    local powerType = UnitPowerType and UnitPowerType("targettarget") or 0
    if powerType == 1 then
        return TARGET_TEX_PATH .. "UI-HUD-UnitFrame-TargetofTarget-PortraitOn-Bar-Rage.tga"
    elseif powerType == 2 then
        return TARGET_TEX_PATH .. "UI-HUD-UnitFrame-TargetofTarget-PortraitOn-Bar-Focus.tga"
    elseif powerType == 3 then
        return TARGET_TEX_PATH .. "UI-HUD-UnitFrame-TargetofTarget-PortraitOn-Bar-Energy.tga"
    end
    return TOT_MANA_TEXTURE
end

function UnitFrames:HidePlayerFrameArt()
    HideFrameRegion(PlayerFrameTexture)
    HideFrameRegion(PlayerFrameBackground)
    HideFrameRegion(PlayerFrameVehicleTexture)
    HideFrameRegion(PlayerStatusGlow)
    HideFrameRegion(PlayerRestGlow)
    HideFrameRegion(PlayerFrameFlash)
end

function UnitFrames:EnsureModernPlayerFrame()
    if self.playerModern.ready or not PlayerFrame then return end
    self.playerModern.ready = true
end

function UnitFrames:ApplyModernPlayerFrameLayout()
    -- 5875 客户端不能安全读取外部 2x 单位框体图集；
    -- 玩家框暂时保留原生布局，避免头像和框体错位。
end

function UnitFrames:UpdateModernPlayerStatus()
    return
end

function UnitFrames:HideTargetFrameArt()
    HideFrameRegion(GetFrame("TargetFrameTextureFrameTexture"))
    HideFrameRegion(GetFrame("TargetFrameTexture"))
    HideFrameRegion(TargetFrameBackground)
    HideFrameRegion(TargetFrameFlash)
end

function UnitFrames:IsTargetCombatHighlighted()
    if UnitAffectingCombat and UnitExists and UnitExists("target") and UnitAffectingCombat("target") then
        return true
    end
    if TargetFrame and (TargetFrame.inCombat or TargetFrame.onHateList) then
        return true
    end
    return nil
end

function UnitFrames:GetTargetNameText()
    return GetFrame("TargetFrameTextureFrameName") or TargetName or (TargetFrame and TargetFrame.name)
end

function UnitFrames:GetTargetLevelText()
    return GetFrame("TargetFrameTextureFrameLevelText") or TargetLevelText
end

function UnitFrames:EnsureModernTargetFrame()
    if self.targetModern.ready or not TargetFrame then return end
    self.targetModern.ready = true
end

function UnitFrames:ApplyModernTargetFrameLayout()
    -- 目标框同样保留原生布局，避免外部 2x 图集和 1.12 原生头像坐标不匹配。
end

function UnitFrames:UpdateModernTargetFrame()
    if not TargetFrame then return end

    self:EnsureModernTargetFrame()
    self:ApplyModernTargetFrameLayout()
end

function UnitFrames:UpdateModernPlayerFrame()
    if not PlayerFrame then return end

    self:EnsureModernPlayerFrame()
    self:ApplyModernPlayerFrameLayout()

    self:UpdateModernPlayerStatus()
end

function UnitFrames:CallUnitClickFunction(frame, button, func)
    if not frame or type(func) ~= "function" then return nil end

    local oldThis = this
    local oldArg1 = arg1
    this = frame
    arg1 = button

    local ok, result = pcall(func, button)
    if not ok then
        ok, result = pcall(func, frame, button)
    end

    this = oldThis
    arg1 = oldArg1

    return ok, result
end

function UnitFrames:CaptureClickError(label, result)
    if not result then return end
    if TTRL.Diagnostics and TTRL.Diagnostics.Capture then
        TTRL.Diagnostics:Capture(label .. ": " .. tostring(result))
    end
end

function UnitFrames:OpenUnitFrameMenu(frame, record)
    if not frame or not record or not ToggleDropDownMenu then return nil end

    local dropDown = GetFrame(record.dropDown)
    if not dropDown then return nil end

    if record.unit then
        frame.unit = record.unit
        dropDown.unit = record.unit
        if UnitName then dropDown.name = UnitName(record.unit) end
    end

    local oldThis = this
    local oldArg1 = arg1
    this = frame
    arg1 = "RightButton"

    local anchor = record.frameName
    if frame.GetName and frame:GetName() then anchor = frame:GetName() end
    local ok, result = pcall(ToggleDropDownMenu, 1, nil, dropDown, anchor, record.x or 0, record.y or 0)

    this = oldThis
    arg1 = oldArg1

    if ok then return true, result end
    return false, result
end

function UnitFrames:HandleUnitFrameClick(frameName, button)
    frameName = tostring(frameName or "")
    local frame = GetFrame(frameName)
    if not frame then return end

    if not self.clickRecords[frameName] and UNIT_CLICK_FRAMES[frameName] then
        self:RestoreUnitFrameClicks()
    end

    local record = self.clickRecords[frameName] or UNIT_CLICK_FRAMES[frameName]
    if not record then return end

    button = button or arg1
    if record.unit then frame.unit = record.unit end

    if button == "RightButton" then
        local now = GetTime and GetTime() or 0
        if record.lastRightClickAt and now > 0 and (now - record.lastRightClickAt) < 0.08 then
            return true
        end
        record.lastRightClickAt = now

        if SpellIsTargeting and SpellIsTargeting() then
            if SpellStopTargeting then SpellStopTargeting() end
            return true
        end

        local ok, result = self:OpenUnitFrameMenu(frame, record)
        if ok then return result end

        if UnitFrame_OnClick then
            ok, result = self:CallUnitClickFunction(frame, button, UnitFrame_OnClick)
            if not ok then self:CaptureClickError(frameName .. " right click", result) end
            return result
        end

        self:CaptureClickError(frameName .. " right click", result)
        return result
    end

    local original = record.originalClick
    if original and original ~= record.wrapper then
        local ok, result = self:CallUnitClickFunction(frame, button, original)
        if ok then return result end
        self:CaptureClickError(frameName .. " click", result)
    end

    if UnitFrame_OnClick then
        local ok, result = self:CallUnitClickFunction(frame, button, UnitFrame_OnClick)
        if not ok then self:CaptureClickError(frameName .. " click", result) end
        return result
    end

    if button == "LeftButton" and record.unit and TargetUnit then
        TargetUnit(record.unit)
    end
end

function UnitFrames:RestoreUnitFrameClick(frameName, config)
    local frame = GetFrame(frameName)
    if not frame then return end

    local record = self.clickRecords[frameName]
    if not record then
        record = {}
        self.clickRecords[frameName] = record
    end

    record.frameName = frameName
    record.unit = config.unit
    record.dropDown = config.dropDown
    record.x = config.x
    record.y = config.y

    if record.unit then frame.unit = record.unit end
    if frame.EnableMouse then frame:EnableMouse(true) end
    if frame.RegisterForClicks then frame:RegisterForClicks("LeftButtonUp", "RightButtonUp") end

    if not frame.SetScript or not frame.GetScript then return end

    if not record.wrapper then
        record.wrapper = function(frameArg, buttonArg)
            return TTRL.UnitFrames:HandleUnitFrameClick(frameName, buttonArg or arg1)
        end
    end
    if not record.mouseUpWrapper then
        record.mouseUpWrapper = function(frameArg, buttonArg)
            local button = buttonArg or arg1
            if button == "RightButton" then
                return TTRL.UnitFrames:HandleUnitFrameClick(frameName, button)
            end

            local mouseRecord = TTRL.UnitFrames.clickRecords and TTRL.UnitFrames.clickRecords[frameName]
            if mouseRecord and mouseRecord.originalMouseUp and mouseRecord.originalMouseUp ~= mouseRecord.mouseUpWrapper then
                local ok, result = TTRL.UnitFrames:CallUnitClickFunction(GetFrame(frameName), button, mouseRecord.originalMouseUp)
                if ok then return result end
                TTRL.UnitFrames:CaptureClickError(frameName .. " mouse up", result)
            end
        end
    end

    local current = frame:GetScript("OnClick")
    if current ~= record.wrapper then
        record.originalClick = current
        frame:SetScript("OnClick", record.wrapper)
    end

    current = frame:GetScript("OnMouseUp")
    if current ~= record.mouseUpWrapper then
        record.originalMouseUp = current
        frame:SetScript("OnMouseUp", record.mouseUpWrapper)
    end
end

function UnitFrames:RestoreUnitFrameClicks()
    local frameName, config
    for frameName, config in pairs(UNIT_CLICK_FRAMES) do
        self:RestoreUnitFrameClick(frameName, config)
    end
end

function UnitFrames:CreateHealthText(unit, frameName, barName, defaultPoint)
    local frame = getglobal(frameName)
    local bar = getglobal(barName)
    if not frame or not bar then return end
    if self.records[unit] then return end

    local overlay = CreateFrame("Frame", "TTRL" .. unit .. "HealthTextOverlay", frame)
    overlay:SetAllPoints(bar)
    overlay:EnableMouse(false)
    overlay:SetFrameStrata(frame:GetFrameStrata())
    if overlay.SetFrameLevel and frame.GetFrameLevel then
        overlay:SetFrameLevel((frame:GetFrameLevel() or 1) + 8)
    end

    local value = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    value:SetPoint("LEFT", bar, "LEFT", 5, 0)
    value:SetJustifyH("LEFT")
    value:SetTextColor(1, 1, 1)
    if value.SetFont then
        value:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    end

    local percent = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    percent:SetPoint("RIGHT", bar, "RIGHT", -5, 0)
    percent:SetJustifyH("RIGHT")
    percent:SetTextColor(1, 1, 1)
    if percent.SetFont then
        percent:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    end

    self.records[unit] = {
        unit = unit,
        frame = frame,
        bar = bar,
        overlay = overlay,
        value = value,
        percent = percent,
    }
end

function UnitFrames:CreatePowerText(unit, frameName, barName)
    local frame = getglobal(frameName)
    local bar = getglobal(barName)
    if not frame or not bar then return end
    if self.powerRecords[unit] then return end

    local overlay = CreateFrame("Frame", "TTRL" .. unit .. "PowerTextOverlay", frame)
    overlay:SetAllPoints(bar)
    overlay:EnableMouse(false)
    overlay:SetFrameStrata(frame:GetFrameStrata())
    if overlay.SetFrameLevel and frame.GetFrameLevel then
        overlay:SetFrameLevel((frame:GetFrameLevel() or 1) + 8)
    end

    local value = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    value:SetPoint("LEFT", bar, "LEFT", 5, 0)
    value:SetJustifyH("LEFT")
    SetFontString(value, 9)

    local percent = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    percent:SetPoint("RIGHT", bar, "RIGHT", -5, 0)
    percent:SetJustifyH("RIGHT")
    SetFontString(percent, 9)

    self.powerRecords[unit] = {
        unit = unit,
        frame = frame,
        bar = bar,
        overlay = overlay,
        value = value,
        percent = percent,
    }
end

function UnitFrames:Ensure()
    self:RestoreUnitFrameClicks()
    self:EnsureModernPlayerFrame()
    self:EnsureModernTargetFrame()
    self:CreateHealthText("player", "PlayerFrame", "PlayerFrameHealthBar")
    self:CreateHealthText("target", "TargetFrame", "TargetFrameHealthBar")
    self:CreatePowerText("player", "PlayerFrame", "PlayerFrameManaBar")
    self:CreatePowerText("target", "TargetFrame", "TargetFrameManaBar")
    self:EnsureTargetOfTarget()
    self:EnsureTargetCastBar()
end

function UnitFrames:HideBlizzardText()
    HideKnownBlizzardHealthText({
        "PlayerFrameHealthBarText",
        "PlayerFrameHealthBarTextLeft",
        "PlayerFrameHealthBarTextRight",
        "PlayerHPText",
        "PlayerHPPercText",
        "PlayerFrameManaBarText",
        "PlayerFrameManaBarTextLeft",
        "PlayerFrameManaBarTextRight",
        "PlayerMPText",
        "PlayerMPPercText",
    })
    if not IsStatusTextEnabled() then
        HideKnownBlizzardTextOnly({
            "PetFrameHealthBarText",
            "PetFrameHealthBarTextLeft",
            "PetFrameHealthBarTextRight",
            "PetHPText",
            "PetHPPercText",
            "PetFrameManaBarText",
            "PetFrameManaBarTextLeft",
            "PetFrameManaBarTextRight",
            "PetMPText",
            "PetMPPercText",
        })
    else
        ShowKnownBlizzardHealthText({
            "PetFrameHealthBarText",
            "PetFrameHealthBarTextLeft",
            "PetFrameHealthBarTextRight",
            "PetHPText",
            "PetHPPercText",
            "PetFrameManaBarText",
            "PetFrameManaBarTextLeft",
            "PetFrameManaBarTextRight",
            "PetMPText",
            "PetMPPercText",
        })
    end
    HideKnownBlizzardHealthText({
        "TargetFrameHealthBarText",
        "TargetFrameHealthBarTextLeft",
        "TargetFrameHealthBarTextRight",
        "TargetHPText",
        "TargetHPPercText",
        "TargetFrameManaBarText",
        "TargetFrameManaBarTextLeft",
        "TargetFrameManaBarTextRight",
        "TargetMPText",
        "TargetMPPercText",
    })
end

function UnitFrames:UpdatePowerUnit(unit)
    self:HideBlizzardText()

    local record = self.powerRecords[unit]
    if not record then return end

    if not IsStatusTextEnabled() then
        record.overlay:Hide()
        record.value:SetText("")
        record.percent:SetText("")
        return
    end

    if unit == "target" and (not UnitExists or not UnitExists("target")) then
        record.overlay:Hide()
        return
    end

    local current = UnitMana and UnitMana(unit) or 0
    local maxValue = UnitManaMax and UnitManaMax(unit) or 0
    if maxValue <= 0 then
        record.overlay:Hide()
        return
    end

    local percent = HealthPercent(current, maxValue)
    record.value:SetText(FormatHealth(current))
    record.percent:SetText(tostring(percent) .. "%")
    record.overlay:Show()
end

function UnitFrames:UpdateUnit(unit)
    self:Ensure()
    self:HideBlizzardText()
    if unit == "player" then self:UpdateModernPlayerFrame() end
    if unit == "target" then self:UpdateModernTargetFrame() end

    local record = self.records[unit]
    local showText = IsStatusTextEnabled()

    if unit == "target" and (not UnitExists or not UnitExists("target")) then
        if record then record.overlay:Hide() end
        self:UpdatePowerUnit(unit)
        return
    end

    if not record then
        self:UpdatePowerUnit(unit)
        return
    end

    if not showText then
        record.overlay:Hide()
        record.value:SetText("")
        record.percent:SetText("")
        self:UpdatePowerUnit(unit)
        return
    end

    local current = UnitHealth and UnitHealth(unit) or 0
    local maxValue = UnitHealthMax and UnitHealthMax(unit) or 0
    local percent = HealthPercent(current, maxValue)

    record.value:SetText(FormatHealth(current) .. "/" .. FormatHealth(maxValue))
    record.percent:SetText(tostring(percent) .. "%")
    record.overlay:Show()
    self:UpdatePowerUnit(unit)
end

function UnitFrames:UpdateAll()
    self:UpdateModernPlayerFrame()
    self:UpdateModernTargetFrame()
    self:UpdateUnit("player")
    self:UpdateUnit("target")
    self:CallTargetOfTargetUpdate()
    self:RefreshTargetOfTarget()
end

function UnitFrames:RefreshStatusTextVisibility()
    self:HideBlizzardText()
    self:UpdateAll()
end

function UnitFrames:IsTargetOfTargetEnabled()
    if TTRL.Profile and TTRL.Profile.GetOption and TTRL.Profile:GetOption("UnitFrames", "targetOfTarget") ~= true then
        return nil
    end

    -- 1.12 的高级选项不是 CVar，而是账号级全局变量；nil 时按“总是显示”兜底。
    if SHOW_TARGET_OF_TARGET == nil then SHOW_TARGET_OF_TARGET = "1" end
    if SHOW_TARGET_OF_TARGET_STATE == nil then SHOW_TARGET_OF_TARGET_STATE = "5" end
    return tostring(SHOW_TARGET_OF_TARGET) == "1"
end

function UnitFrames:IsTargetOfTargetStateAllowed()
    if SHOW_TARGET_OF_TARGET_STATE == nil then SHOW_TARGET_OF_TARGET_STATE = "5" end

    local state = tostring(SHOW_TARGET_OF_TARGET_STATE)
    if state == "5" then return true end

    -- 非“总是显示”的下拉枚举由原生 TargetofTarget_Update 先判断；
    -- 原生判定通过后框体会处于显示状态，TTRL 只负责接管外观刷新。
    local frame = self:GetTargetOfTargetFrame()
    if frame and frame.IsVisible and frame:IsVisible() then
        return true
    end

    return nil
end

function UnitFrames:GetTargetOfTargetFrame()
    return TargetofTargetFrame or GetFrame("TargetFrameToT")
end

function UnitFrames:GetTargetOfTargetParts()
    local frame = self:GetTargetOfTargetFrame()
    if not frame then return {} end

    local frameName = "TargetofTargetFrame"
    if frame.GetName and frame:GetName() then frameName = frame:GetName() end

    return {
        frame = frame,
        portrait = TargetofTargetPortrait or GetFrame(frameName .. "Portrait") or GetFrame("TargetFrameToTPortrait") or frame.portrait or frame.Portrait,
        texture = TargetofTargetTexture or GetFrame(frameName .. "Texture") or GetFrame(frameName .. "TextureFrameTexture") or GetFrame("TargetFrameToTTextureFrameTexture") or frame.texture or frame.Texture,
        background = TargetofTargetBackground or GetFrame(frameName .. "Background") or GetFrame("TargetFrameToTBackground") or frame.background or frame.Background,
        healthBar = TargetofTargetHealthBar or GetFrame(frameName .. "HealthBar") or GetFrame("TargetFrameToTHealthBar") or frame.healthbar or frame.HealthBar,
        manaBar = TargetofTargetManaBar or GetFrame(frameName .. "ManaBar") or GetFrame("TargetFrameToTManaBar") or frame.manabar or frame.ManaBar,
        nameText = TargetofTargetName or GetFrame(frameName .. "Name") or GetFrame(frameName .. "TextureFrameName") or GetFrame("TargetFrameToTTextureFrameName") or frame.name or frame.Name,
    }
end

function UnitFrames:GetTargetOfTargetPetSize()
    local width = TOT_PET_FALLBACK_WIDTH
    local height = TOT_PET_FALLBACK_HEIGHT

    if PetFrame then
        local petWidth = PetFrame.GetWidth and PetFrame:GetWidth() or nil
        local petHeight = PetFrame.GetHeight and PetFrame:GetHeight() or nil
        if petWidth and petWidth > 0 then width = petWidth end
        if petHeight and petHeight > 0 then height = petHeight end
    end

    return width, height
end

function UnitFrames:HideTargetOfTargetModernArtifacts()
    local tot = self.tot
    if not tot then return end

    local keys = { "modernFrame", "portraitBg", "portrait", "healthBar", "manaBar", "textFrame" }
    local i, frame
    for i = 1, table.getn(keys) do
        frame = tot[keys[i]]
        if frame and frame.Hide then frame:Hide() end
    end
    if tot.background and tot.background ~= tot.petBackground and tot.background.Hide then
        tot.background:Hide()
    end

    if tot.name then tot.name:SetText("") end
    if tot.healthPercent then tot.healthPercent:SetText("") end
    if tot.manaPercent then tot.manaPercent:SetText("") end
    if tot.healthValue then tot.healthValue:SetText("") end
    if tot.manaValue then tot.manaValue:SetText("") end
end

function UnitFrames:EnsureTargetOfTargetPetBackground()
    local frame = self:GetTargetOfTargetFrame()
    if not frame then return end

    if not self.tot.petBackground then
        self.tot.petBackground = frame:CreateTexture("TTRLTargetOfTargetPetBackground", "BACKGROUND")
        self.tot.petBackground:SetTexture(TOT_BACKGROUND_TEXTURE)
        self.tot.petBackground:SetTexCoord(0, 240 / 256, 0, 98 / 128)
    end

    self.tot.petBackground:ClearAllPoints()
    self.tot.petBackground:SetPoint("CENTER", frame, "CENTER", 0, 0)
    self.tot.petBackground:SetWidth(TOT_PET_FALLBACK_WIDTH)
    self.tot.petBackground:SetHeight(TOT_PET_FALLBACK_HEIGHT)
    ShowFrameRegion(self.tot.petBackground)
end

function UnitFrames:RestoreTargetOfTargetNativeArt()
    local parts = self:GetTargetOfTargetParts()
    local frame = parts.frame
    if not frame then return end

    frame.unit = "targettarget"
    if parts.healthBar then
        parts.healthBar.unit = "targettarget"
        parts.healthBar.unitFrame = frame
        SetStatusBarTexture(parts.healthBar, TOT_HEALTH_TEXTURE)
    end
    if parts.manaBar then
        parts.manaBar.unit = "targettarget"
        parts.manaBar.unitFrame = frame
        SetStatusBarTexture(parts.manaBar, self:GetTargetOfTargetPowerTexture())
    end

    HideFrameRegion(parts.texture)
    HideFrameRegion(parts.background)
    self:EnsureTargetOfTargetPetBackground()
    ShowFrameRegion(parts.portrait)
    ShowFrameRegion(parts.healthBar)
    ShowFrameRegion(parts.manaBar)
    ShowFrameRegion(parts.nameText)
end

function UnitFrames:ApplyTargetOfTargetPetLayout()
    local frame = self:GetTargetOfTargetFrame()
    if not frame then return end

    -- 目标的目标微调：整体框体大小，通常保持和宠物框体一致的 120x49。
    local width, height = self:GetTargetOfTargetPetSize()
    SetFrameSize(frame, width, height)

    local parts = self:GetTargetOfTargetParts()
    if parts.portrait then
        parts.portrait:ClearAllPoints()
        SetFrameSize(parts.portrait, TOT_PET_PORTRAIT_SIZE, TOT_PET_PORTRAIT_SIZE)
        -- 目标的目标微调：头像位置。第一个数字越大越靠右，第二个数字越小越靠下。
        parts.portrait:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, -5)
    end
    if parts.healthBar then
        parts.healthBar:ClearAllPoints()
        SetFrameSize(parts.healthBar, TOT_PET_HEALTH_WIDTH, TOT_PET_HEALTH_HEIGHT)
        -- 目标的目标微调：血条位置。第一个数字越大越靠右，第二个数字越大越靠上。
        parts.healthBar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 44, 22)
    end
    if parts.manaBar and parts.healthBar then
        parts.manaBar:ClearAllPoints()
        SetFrameSize(parts.manaBar, TOT_PET_MANA_WIDTH, TOT_PET_MANA_HEIGHT)
        -- 目标的目标微调：蓝条相对血条的位置。第一个数字越大越靠右，第二个数字越小离血条越远。
        parts.manaBar:SetPoint("TOPLEFT", parts.healthBar, "BOTTOMLEFT", -4, -2)
    end
    if parts.nameText then
        parts.nameText:ClearAllPoints()
        -- 目标的目标微调：名字相对血条的位置。第一个数字调左右，第二个数字调上下。
        parts.nameText:SetPoint("BOTTOMLEFT", parts.healthBar, "TOPLEFT", 0, 1)
        parts.nameText:SetWidth(TOT_PET_NAME_WIDTH)
        parts.nameText:SetHeight(TOT_PET_NAME_HEIGHT)
        if parts.nameText.SetJustifyH then parts.nameText:SetJustifyH("LEFT") end
        if parts.nameText.SetJustifyV then parts.nameText:SetJustifyV("BOTTOM") end
        if parts.nameText.SetFont then parts.nameText:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 9, "OUTLINE") end
    end

    self:RestoreTargetOfTargetNativeArt()

    if TargetofTargetFrameDebuff1 then
        TargetofTargetFrameDebuff1:ClearAllPoints()
        -- 目标的目标微调：第一个减益图标位置；隐藏/不用时一般不需要改。
        TargetofTargetFrameDebuff1:SetPoint("TOPLEFT", frame, "TOPRIGHT", 5, -20)
    end
end

function UnitFrames:EnsureTargetOfTarget()
    local frame = self:GetTargetOfTargetFrame()
    if self.tot.ready or not frame then return end

    self.tot.ready = true
    self.tot.frame = frame

    self:HideTargetOfTargetModernArtifacts()
    self:ApplyTargetOfTargetPetLayout()
    self:PositionTargetOfTarget()
    self:RegisterTargetOfTargetLayout()
    self:InstallTargetOfTargetHook()
end

function UnitFrames:PositionTargetOfTarget()
    local frame = self:GetTargetOfTargetFrame()
    if not frame then return end

    if TTRL.Layout and TTRL.Layout.HasSaved and TTRL.Layout:HasSaved("TargetofTargetFrame") then
        TTRL.Layout:Restore("TargetofTargetFrame")
        return
    end

    if TargetFrame then
        frame:ClearAllPoints()
        frame:SetPoint(TOT_DEFAULT_POINT.point, TargetFrame, TOT_DEFAULT_POINT.relativePoint, TOT_DEFAULT_POINT.x, TOT_DEFAULT_POINT.y)
    end
end

function UnitFrames:RegisterTargetOfTargetLayout()
    local frame = self:GetTargetOfTargetFrame()
    if not TTRL.Layout or not TTRL.Layout.RegisterFrame or not frame then return end

    TTRL.Layout:RegisterFrame("TargetofTargetFrame", frame, {
        label = "目标的目标",
        group = "单位框架",
        default = TOT_DEFAULT_POINT,
        overlayPadX = 4,
        overlayTop = 6,
        overlayBottom = 4,
    })
end

function UnitFrames:CallTargetOfTargetUpdate()
    local frame = self:GetTargetOfTargetFrame()
    if not TargetofTarget_Update or not frame then return end
    if self.tot.callingUpdate then return end

    local updateFunc = self.tot.oldUpdate or TargetofTarget_Update
    self.tot.callingUpdate = true
    local oldThis = this
    this = frame
    local ok, result = pcall(updateFunc)
    this = oldThis
    self.tot.callingUpdate = nil

    if not ok then
        if TTRL.Diagnostics and TTRL.Diagnostics.Capture then
            TTRL.Diagnostics:Capture("TargetofTarget_Update: " .. tostring(result))
        end
        return nil
    end

    return result
end

function UnitFrames:InstallTargetOfTargetHook()
    if self.tot.hooked or not TargetofTarget_Update then return end
    self.tot.hooked = true
    self.tot.oldUpdate = TargetofTarget_Update

    TargetofTarget_Update = function(a1, a2, a3, a4, a5)
        if TTRL.UnitFrames.tot.callingUpdate then
            return TTRL.UnitFrames.tot.oldUpdate(a1, a2, a3, a4, a5)
        end

        TTRL.UnitFrames.tot.callingUpdate = true
        local oldThis = this
        local frame = TTRL.UnitFrames:GetTargetOfTargetFrame()
        this = frame or oldThis
        local ok, result = pcall(TTRL.UnitFrames.tot.oldUpdate, a1, a2, a3, a4, a5)
        this = oldThis
        TTRL.UnitFrames.tot.callingUpdate = nil

        if not ok then
            if TTRL.Diagnostics and TTRL.Diagnostics.Capture then
                TTRL.Diagnostics:Capture("TargetofTarget_Update: " .. tostring(result))
            end
            return nil
        end

        TTRL.UnitFrames:RefreshTargetOfTarget()
        return result
    end
end

function UnitFrames:HideTargetOfTargetText()
    self:HideTargetOfTargetModernArtifacts()
end

function UnitFrames:UpdateTargetOfTargetNativeValues(unit, preview)
    local parts = self:GetTargetOfTargetParts()
    if not parts.frame then return end
    local showText = IsStatusTextEnabled()

    local health = 76
    local maxHealth = 100
    local mana = 58
    local maxMana = 100
    local hr, hg, hb = 0.20, 0.82, 0.34
    local mr, mg, mb = 0, 0.42, 1
    local name = "目标的目标"

    if not preview then
        health = UnitHealth and UnitHealth(unit) or 0
        maxHealth = UnitHealthMax and UnitHealthMax(unit) or 0
        mana = UnitMana and UnitMana(unit) or 0
        maxMana = UnitManaMax and UnitManaMax(unit) or 0
        hr, hg, hb = GetHealthColor(unit)
        mr, mg, mb = GetPowerColor(unit)
        name = UnitName and UnitName(unit) or ""
    end

    if parts.healthBar then
        SetBarValue(parts.healthBar, health, maxHealth)
        SetStatusBarTexture(parts.healthBar, TOT_HEALTH_TEXTURE)
        SetStatusBarColor(parts.healthBar, hr, hg, hb)
        ShowFrameRegion(parts.healthBar)
    end

    if parts.manaBar then
        if maxMana > 0 then
            SetBarValue(parts.manaBar, mana, maxMana)
            SetStatusBarTexture(parts.manaBar, preview and TOT_MANA_TEXTURE or self:GetTargetOfTargetPowerTexture())
            SetStatusBarColor(parts.manaBar, 1, 1, 1)
            ShowFrameRegion(parts.manaBar)
        else
            parts.manaBar:Hide()
        end
    end

    if parts.portrait then
        if preview then
            parts.portrait:SetTexture(WHITE_TEXTURE)
            if parts.portrait.SetVertexColor then parts.portrait:SetVertexColor(0.22, 0.30, 0.38) end
        elseif SetPortraitTexture then
            SetPortraitTexture(parts.portrait, unit)
            if parts.portrait.SetVertexColor then
                if UnitIsDead and UnitIsDead(unit) then
                    parts.portrait:SetVertexColor(0.35, 0.35, 0.35)
                elseif UnitIsGhost and UnitIsGhost(unit) then
                    parts.portrait:SetVertexColor(0.2, 0.2, 0.75)
                elseif UnitIsPlayer and UnitIsPlayer(unit) and maxHealth > 0 and health / maxHealth <= 0.2 then
                    parts.portrait:SetVertexColor(1, 0, 0)
                else
                    parts.portrait:SetVertexColor(1, 1, 1)
                end
            end
        end
        ShowFrameRegion(parts.portrait)
    end

    if parts.nameText then
        parts.nameText:SetText(name or "")
        ShowFrameRegion(parts.nameText)
    end

    if self.tot.healthPercent then
        if showText then
            self.tot.healthPercent:SetText(tostring(HealthPercent(health, maxHealth)) .. "%")
            ShowFrameRegion(self.tot.healthPercent)
        else
            self.tot.healthPercent:SetText("")
            self.tot.healthPercent:Hide()
        end
    end
    if self.tot.manaPercent then
        if showText and maxMana > 0 then
            self.tot.manaPercent:SetText(tostring(HealthPercent(mana, maxMana)) .. "%")
            ShowFrameRegion(self.tot.manaPercent)
        else
            self.tot.manaPercent:SetText("")
            self.tot.manaPercent:Hide()
        end
    end
end

function UnitFrames:ShowTargetOfTargetPreview()
    self:EnsureTargetOfTarget()

    local frame = self:GetTargetOfTargetFrame()
    if not frame then return end

    self:HideTargetOfTargetModernArtifacts()
    self:ApplyTargetOfTargetPetLayout()
    self:PositionTargetOfTarget()
    self:RestoreTargetOfTargetNativeArt()
    self:UpdateTargetOfTargetNativeValues("targettarget", true)
    frame:Show()
end

function UnitFrames:RefreshTargetOfTarget()
    self:EnsureTargetOfTarget()

    local frame = self:GetTargetOfTargetFrame()
    if not frame then return end

    self:HideTargetOfTargetModernArtifacts()
    self:ApplyTargetOfTargetPetLayout()

    if IsEditActive() then
        self:ShowTargetOfTargetPreview()
        return
    end

    if not self:IsTargetOfTargetEnabled() then
        frame:Hide()
        self:HideTargetOfTargetText()
        return
    end

    self:PositionTargetOfTarget()

    if not UnitExists
        or not UnitExists("targettarget")
        or not UnitExists("target")
        or (UnitIsUnit and UnitIsUnit("player", "target"))
        or (UnitHealth and (UnitHealth("target") or 0) <= 0)
        or not self:IsTargetOfTargetStateAllowed() then
        frame:Hide()
        self:HideTargetOfTargetText()
        return
    end

    self:RestoreTargetOfTargetNativeArt()
    self:UpdateTargetOfTargetNativeValues("targettarget", nil)
    frame:Show()
end

local function DecodeToken(text)
    text = tostring(text or "")
    text = string.gsub(text, "%%(%x%x)", function(hex)
        return string.char(tonumber(hex, 16) or 32)
    end)
    return text
end

local function FormatCastSeconds(value)
    value = tonumber(value) or 0
    if value < 0 then value = 0 end
    return string.format("%.1f", value)
end

local function IsVisibleFrame(frame)
    if not frame then return nil end
    if frame.IsVisible then return frame:IsVisible() end
    if frame.IsShown then return frame:IsShown() end
    return nil
end

local function FrameScale(frame)
    if frame and frame.GetEffectiveScale then
        return frame:GetEffectiveScale() or 1
    end
    if frame and frame.GetScale then
        return frame:GetScale() or 1
    end
    return 1
end

function UnitFrames:GetLowestTargetAuraBottom()
    local lowest
    local i, prefix, frame
    local prefixes = { "TargetFrameBuff", "TargetFrameDebuff" }

    for _, prefix in pairs(prefixes) do
        for i = 1, TARGET_AURA_SCAN_MAX do
            frame = GetFrame(prefix .. tostring(i))
            if IsVisibleFrame(frame) and frame.GetBottom then
                local bottom = frame:GetBottom()
                if bottom and (not lowest or bottom < lowest) then
                    lowest = bottom
                end
            end
        end
    end

    return lowest
end

function UnitFrames:PositionTargetCastBar()
    if not self.targetCast.frame or not TargetFrame then return end

    local targetBottom = TargetFrame.GetBottom and TargetFrame:GetBottom() or nil
    local targetScale = FrameScale(TargetFrame)
    self.targetCast.frame:SetWidth(TARGET_CAST_DEFAULT_WIDTH)
    self.targetCast.frame:SetHeight(TARGET_CAST_FRAME_HEIGHT)

    local y = -TARGET_CAST_AURA_GAP
    local auraBottom = self:GetLowestTargetAuraBottom()
    if targetBottom and auraBottom then
        y = ((auraBottom - targetBottom) / targetScale) - TARGET_CAST_AURA_GAP
    end

    local totFrame = self:GetTargetOfTargetFrame()
    if targetBottom and IsVisibleFrame(totFrame) and totFrame.GetBottom then
        local totBottom = totFrame:GetBottom()
        if totBottom then
            local totY = ((totBottom - targetBottom) / targetScale) - TARGET_CAST_AURA_GAP
            if totY < y then y = totY end
        end
    end

    self.targetCast.frame:ClearAllPoints()
    self.targetCast.frame:SetPoint("TOPLEFT", TargetFrame, "BOTTOMLEFT", TARGET_CAST_OFFSET_X, y)
end

function UnitFrames:EnsureTargetCastBar()
    if self.targetCast.ready or not TargetFrame then return end

    local frame = CreateFrame("Frame", "TTRLTargetCastBarFrame", TargetFrame)
    frame:SetWidth(TARGET_CAST_DEFAULT_WIDTH)
    frame:SetHeight(TARGET_CAST_FRAME_HEIGHT)
    frame:SetFrameStrata(TargetFrame:GetFrameStrata())
    if frame.SetFrameLevel and TargetFrame.GetFrameLevel then
        frame:SetFrameLevel((TargetFrame:GetFrameLevel() or 1) + 8)
    end
    TTRL.Style:ApplyBackdrop(frame)
    if frame.SetBackdropColor then frame:SetBackdropColor(0, 0, 0, 0) end
    if frame.SetBackdropBorderColor then frame:SetBackdropBorderColor(0, 0, 0, 0) end
    frame:Hide()

    local bar = CreateFrame("StatusBar", "TTRLTargetCastBarStatus", frame)
    bar:SetHeight(TARGET_CAST_BAR_HEIGHT)
    bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    bar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    SetStatusBarTexture(bar, CASTBAR_STANDARD_TEXTURE)
    SetStatusBarColor(bar, 1, 1, 1)
    SetBarValue(bar, 1, 1)

    frame.bg = frame:CreateTexture("TTRLTargetCastBarModernBackground", "BACKGROUND")
    frame.bg:SetTexture(CASTBAR_FRAME_TEXTURE)
    frame.bg:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 1)
    frame.bg:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -1)
    frame.bg:SetVertexColor(1, 1, 1, 0.95)
    frame.bg:SetTexCoord(0.0009765625, 0.4130859375, 0.3671875, 0.41796875)

    bar.bg = bar:CreateTexture("TTRLTargetCastBarBackground", "BACKGROUND")
    bar.bg:SetTexture(CASTBAR_BACKGROUND_TEXTURE)
    bar.bg:SetVertexColor(1, 1, 1, 0.95)
    bar.bg:SetAllPoints(bar)

    frame.border = frame:CreateTexture("TTRLTargetCastBarModernBorder", "OVERLAY")
    frame.border:SetTexture(CASTBAR_FRAME_TEXTURE)
    frame.border:SetPoint("TOPLEFT", bar, "TOPLEFT", -2, 2)
    frame.border:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 2, -2)
    frame.border:SetVertexColor(1, 1, 1, 1)
    frame.border:SetTexCoord(0.412109375, 0.828125, 0.001953125, 0.060546875)

    local text = frame:CreateFontString(nil, "OVERLAY")
    text:SetPoint("TOP", bar, "BOTTOM", 0, -1)
    text:SetWidth(TARGET_CAST_DEFAULT_WIDTH - TARGET_CAST_TEXT_PAD_X * 2)
    text:SetHeight(TARGET_CAST_TEXT_HEIGHT)
    text:SetJustifyH("CENTER")
    SetFontString(text, 9)

    local time = frame:CreateFontString(nil, "OVERLAY")
    time:SetPoint("RIGHT", bar, "RIGHT", -5, 0)
    time:SetWidth(36)
    time:SetJustifyH("RIGHT")
    SetFontString(time, 9)

    frame:SetScript("OnUpdate", function()
        TTRL.UnitFrames:UpdateTargetCastBar()
    end)

    self.targetCast.ready = true
    self.targetCast.frame = frame
    self.targetCast.iconFrame = nil
    self.targetCast.icon = nil
    self.targetCast.bar = bar
    self.targetCast.text = text
    self.targetCast.time = time
    self:PositionTargetCastBar()
end

function UnitFrames:ClearTargetCast()
    self.targetCast.active = nil
    if self.targetCast.frame then
        if IsEditActive() then
            self:ShowTargetCastPreview()
        else
            self.targetCast.preview = nil
            self.targetCast.frame:Hide()
        end
    end
end

function UnitFrames:ShowTargetCastPreview()
    self:EnsureTargetCastBar()
    if not self.targetCast.frame or self.targetCast.active then return end

    self.targetCast.preview = true
    if self.targetCast.text then self.targetCast.text:SetText("目标施法条") end
    if self.targetCast.time then self.targetCast.time:SetText("N/A") end
    if self.targetCast.bar then
        SetStatusBarTexture(self.targetCast.bar, CASTBAR_STANDARD_TEXTURE)
        SetStatusBarColor(self.targetCast.bar, 1, 1, 1)
        SetBarValue(self.targetCast.bar, 0.62, 1)
    end
    self:PositionTargetCastBar()
    self.targetCast.frame:Show()
end

function UnitFrames:HideTargetCastPreview()
    if not self.targetCast.preview then return end

    self.targetCast.preview = nil
    if not self.targetCast.active and self.targetCast.frame then
        self.targetCast.frame:Hide()
    end
end

function UnitFrames:StartTargetCast(spellId, durationMs, remainingMs, channeled, spellName)
    self:EnsureTargetCastBar()

    if not self.targetCast.frame or not UnitExists or not UnitExists("target") then
        self:ClearTargetCast()
        return
    end

    local duration = (tonumber(durationMs) or 0) / 1000
    local remaining = (tonumber(remainingMs) or 0) / 1000
    if duration <= 0 then
        self:ClearTargetCast()
        return
    end
    if remaining <= 0 or remaining > duration then
        remaining = duration
    end

    local now = GetTime and GetTime() or 0
    self.targetCast.active = {
        spellId = tonumber(spellId) or 0,
        duration = duration,
        startAt = now - (duration - remaining),
        endAt = now + remaining,
        channeled = channeled == true,
        name = spellName and spellName ~= "" and spellName or ("法术 " .. tostring(spellId or "")),
    }
    self.targetCast.preview = nil

    if self.targetCast.text then self.targetCast.text:SetText(self.targetCast.active.name) end
    if self.targetCast.bar then
        if channeled then
            SetStatusBarTexture(self.targetCast.bar, CASTBAR_CHANNEL_TEXTURE)
            SetStatusBarColor(self.targetCast.bar, 1, 1, 1)
        else
            SetStatusBarTexture(self.targetCast.bar, CASTBAR_STANDARD_TEXTURE)
            SetStatusBarColor(self.targetCast.bar, 1, 1, 1)
        end
    end
    self:PositionTargetCastBar()
    self.targetCast.frame:Show()
    self:UpdateTargetCastBar()
end

function UnitFrames:UpdateTargetCastBar()
    self:PositionTargetCastBar()

    local cast = self.targetCast.active
    if not cast or not self.targetCast.frame or not self.targetCast.bar then return end

    if not UnitExists or not UnitExists("target") then
        self:ClearTargetCast()
        return
    end

    local now = GetTime and GetTime() or 0
    local remaining = cast.endAt - now
    if remaining <= 0 then
        self:ClearTargetCast()
        return
    end

    local value
    if cast.channeled then
        value = remaining
    else
        value = cast.duration - remaining
    end

    SetBarValue(self.targetCast.bar, value, cast.duration)
    if self.targetCast.time then
        self.targetCast.time:SetText(FormatCastSeconds(remaining))
    end
end

function UnitFrames:StopTargetCast(spellId)
    local active = self.targetCast.active
    if not active then return end

    spellId = tonumber(spellId)
    if not spellId or active.spellId == spellId then
        self:ClearTargetCast()
    end
end

function UnitFrames:RequestTargetCast()
    if TTRL.RPC and TTRL.RPC.RequestTargetCast then
        TTRL.RPC:RequestTargetCast()
    end
end

function UnitFrames:HandleTargetCastMessage(words)
    local status = words and words[2]
    if status == "NONE" then
        self:ClearTargetCast()
    elseif status == "STOP" then
        self:StopTargetCast(words[3])
    elseif status == "START" then
        self:StartTargetCast(words[3], words[4], words[5], tonumber(words[6]) == 1, DecodeToken(words[7]))
    end
end

function UnitFrames:RefreshEditModePreviews(active)
    self:UpdateModernPlayerFrame()
    self:UpdateModernTargetFrame()
    if active then
        self:ShowTargetOfTargetPreview()
        self:ShowTargetCastPreview()
        return
    end

    self:HideTargetCastPreview()
    self:RefreshTargetOfTarget()
end

function UnitFrames:CreateEventFrame()
    if self.eventFrame then return end

    local eventFrame = CreateFrame("Frame", "TTRLUnitFramesEventFrame")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
    eventFrame:RegisterEvent("UNIT_TARGET")
    eventFrame:RegisterEvent("UNIT_HEALTH")
    eventFrame:RegisterEvent("UNIT_MAXHEALTH")
    eventFrame:RegisterEvent("UNIT_MANA")
    eventFrame:RegisterEvent("UNIT_MAXMANA")
    eventFrame:RegisterEvent("UNIT_RAGE")
    eventFrame:RegisterEvent("UNIT_ENERGY")
    eventFrame:RegisterEvent("UNIT_FOCUS")
    SafeRegisterEvent(eventFrame, "UNIT_DISPLAYPOWER")
    SafeRegisterEvent(eventFrame, "PLAYER_UPDATE_RESTING")
    SafeRegisterEvent(eventFrame, "PLAYER_REGEN_DISABLED")
    SafeRegisterEvent(eventFrame, "PLAYER_REGEN_ENABLED")
    SafeRegisterEvent(eventFrame, "PLAYER_LEVEL_UP")
    SafeRegisterEvent(eventFrame, "UNIT_NAME_UPDATE")
    eventFrame:RegisterEvent("PARTY_MEMBERS_CHANGED")
    eventFrame:RegisterEvent("PLAYER_DEAD")
    eventFrame:RegisterEvent("PLAYER_ALIVE")
    eventFrame:SetScript("OnEvent", function()
        TTRL.UnitFrames:RestoreUnitFrameClicks()
        TTRL.UnitFrames:UpdateModernPlayerFrame()
        TTRL.UnitFrames:UpdateModernTargetFrame()
        if event == "PLAYER_TARGET_CHANGED" then
            TTRL.UnitFrames:ClearTargetCast()
            TTRL.UnitFrames:UpdateAll()
            TTRL.UnitFrames:RequestTargetCast()
        elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
            if arg1 == "player" or arg1 == "target" then
                TTRL.UnitFrames:UpdateUnit(arg1)
                if arg1 == "target" then TTRL.UnitFrames:RefreshTargetOfTarget() end
            elseif arg1 == "targettarget" then
                TTRL.UnitFrames:RefreshTargetOfTarget()
            end
        elseif event == "UNIT_MANA" or event == "UNIT_MAXMANA" or event == "UNIT_RAGE" or event == "UNIT_ENERGY" or event == "UNIT_FOCUS" or event == "UNIT_DISPLAYPOWER" then
            if arg1 == "player" or arg1 == "target" then
                TTRL.UnitFrames:UpdatePowerUnit(arg1)
                if arg1 == "target" then TTRL.UnitFrames:RefreshTargetOfTarget() end
            elseif arg1 == "targettarget" then
                TTRL.UnitFrames:RefreshTargetOfTarget()
            else
                TTRL.UnitFrames:UpdatePowerUnit("player")
                TTRL.UnitFrames:UpdatePowerUnit("target")
            end
        elseif event == "UNIT_TARGET" then
            if arg1 == "target" then
                TTRL.UnitFrames:CallTargetOfTargetUpdate()
                TTRL.UnitFrames:RefreshTargetOfTarget()
            end
        else
            TTRL.UnitFrames:UpdateAll()
        end
    end)

    self.eventFrame = eventFrame
end

TTRL:NewDefaults("UnitFrames", {
    enabled = true,
    healthText = true,
    targetOfTarget = true,
})

TTRL:NewModule("UnitFrames", 38, function()
    TTRL.UnitFrames:Ensure()
    TTRL.UnitFrames:CreateEventFrame()
    TTRL.UnitFrames:UpdateAll()

    TTRL:RegisterMessage("TTRL_EDIT_MODE_CHANGED", function(active)
        TTRL.UnitFrames:RefreshEditModePreviews(active)
    end)
end)
