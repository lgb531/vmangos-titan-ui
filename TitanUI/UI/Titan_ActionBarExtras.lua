TTRL.ActionBarExtras = TTRL.ActionBarExtras or {}

local Extras = TTRL.ActionBarExtras

Extras.xpTexPath = "Interface\\AddOns\\TitanUI\\media\\tex\\xprep\\"
Extras.bagTexPath = "Interface\\AddOns\\TitanUI\\media\\tex\\bags\\"
Extras.microTexPath = "Interface\\AddOns\\TitanUI\\media\\tex\\micromenu\\"

local BAG_IDS = { 0, 1, 2, 3, 4 }
local BAG_BAR_FULL_WIDTH = 214
local BAG_BAR_COLLAPSED_WIDTH = 68
local BAG_BAR_HEIGHT = 48
local BAG_BAR_BOTTOM_Y = 44
local COLOR_MICRO_COORD = { 36 / 128, 86 / 128, 29 / 128, 98 / 128 }
local TALENT_UNLOCK_LEVEL = 10
local MICRO_MENU_DEFAULT_X = -12
local MICRO_MENU_DEFAULT_Y = 14

local function IsEnabledValue(value)
    if value == true or value == 1 then return true end
    value = tostring(value or "")
    return value == "1" or value == "true"
end

local function IsStatusTextEnabled()
    if TTRL.Options and TTRL.Options.IsStatusTextEnabled then
        return TTRL.Options:IsStatusTextEnabled() == true
    end
    if SHOW_FULLSCREEN_STATUS ~= nil then
        return IsEnabledValue(SHOW_FULLSCREEN_STATUS)
    end
    if SHOW_STATUS_TEXT ~= nil then
        return IsEnabledValue(SHOW_STATUS_TEXT)
    end
    return true
end
-- DFRL 1.12 微型菜单图标映射。color 表示使用 color_micro 下的单独彩色图标；
-- 没有 color 的按钮继续使用 uimicromenu2x.tga 图集坐标。
local MICRO_COORDS = {
    CharacterMicroButton = {
        normal = { 2 / 256, 37 / 256, 324 / 512, 372 / 512 },
        active = { 82 / 256, 116 / 256, 216 / 512, 264 / 512 },
    },
    SpellbookMicroButton = {
        color = "spellbook",
        normal = { 122 / 256, 157 / 256, 54 / 512, 102 / 512 },
        active = { 190 / 256, 225 / 256, 432 / 512, 480 / 512 },
    },
    TalentMicroButton = {
        color = "talents",
        normal = { 162 / 256, 197 / 256, 0 / 512, 48 / 512 },
        active = { 82 / 256, 117 / 256, 0 / 512, 48 / 512 },
    },
    QuestLogMicroButton = {
        color = "quest",
        normal = { 202 / 256, 237 / 256, 270 / 512, 318 / 512 },
        active = { 42 / 256, 77 / 256, 432 / 512, 480 / 512 },
    },
    SocialsMicroButton = {
        color = "tabard",
        normal = { 42 / 256, 76 / 256, 54 / 512, 102 / 512 },
        active = { 42 / 256, 77 / 256, 0 / 512, 48 / 512 },
    },
    WorldMapMicroButton = {
        color = "shield",
        normal = { 0 / 256, 37 / 256, 269 / 512, 319 / 512 },
        active = { 161 / 256, 197 / 256, 161 / 512, 211 / 512 },
    },
    MainMenuMicroButton = {
        color = "wow",
        normal = { 0 / 256, 38 / 256, 161 / 512, 211 / 512 },
        active = { 41 / 256, 78 / 256, 107 / 512, 157 / 512 },
    },
    HelpMicroButton = {
        color = "question",
        normal = { 82 / 256, 119 / 256, 325 / 512, 374 / 512 },
        active = { 82 / 256, 119 / 256, 378 / 512, 429 / 512 },
    },
}

local function GetFrame(name)
    return getglobal and getglobal(name) or nil
end

local function Clamp(value, minValue, maxValue)
    value = tonumber(value) or minValue
    if value < minValue then return minValue end
    if value > maxValue then return maxValue end
    return value
end

local function FormatNumber(value)
    value = tonumber(value) or 0
    if value >= 1000000 then
        return string.format("%.1fm", value / 1000000)
    elseif value >= 10000 then
        return string.format("%.1fk", value / 1000)
    end
    return tostring(math.floor(value))
end

local function SetTextureCoords(texture, coords)
    if texture and coords then
        texture:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
    end
end

local function SetDrawLayer(texture, layer, subLevel)
    if not texture or not texture.SetDrawLayer then return end
    if subLevel then
        local ok = pcall(texture.SetDrawLayer, texture, layer, subLevel)
        if ok then return end
    end
    pcall(texture.SetDrawLayer, texture, layer)
end

local function SetButtonSize(button, width, height)
    if not button then return end
    button:SetWidth(width)
    button:SetHeight(height)
    if button.SetHitRectInsets then
        button:SetHitRectInsets(0, 0, 0, 0)
    end
end

local function HideFrame(frame)
    if not frame then return end
    if frame.UnregisterAllEvents then frame:UnregisterAllEvents() end
    if frame.Hide then frame:Hide() end
    if frame.SetAlpha then frame:SetAlpha(0) end
end

local function GetPlayerMaxLevel()
    if GetMaxPlayerLevel then
        local maxLevel = GetMaxPlayerLevel()
        if maxLevel and maxLevel > 0 then return maxLevel end
    end
    return MAX_PLAYER_LEVEL or 60
end

function Extras:GetOption(key)
    if TTRL.Profile and TTRL.Profile.GetOption then
        return TTRL.Profile:GetOption("ActionBars", key)
    end
    return nil
end

function Extras:RefreshActionBarStack()
    if TTRL.ActionBars and TTRL.ActionBars.RefreshBottomActionStack then
        TTRL.ActionBars:RefreshBottomActionStack()
    end
end

function Extras:HideBlizzardStatusBars()
    -- XP/声望重新画，原生条只保留数据来源，不再参与显示。
    HideFrame(MainMenuExpBar)
    HideFrame(ExhaustionTick)
    HideFrame(ReputationWatchBar)
    HideFrame(MainMenuBarPerformanceBarFrame)
end

function Extras:CreateBarBorder(bar, height)
    local left = bar:CreateTexture(nil, "OVERLAY")
    left:SetTexture(self.xpTexPath .. "border_half.tga")
    left:SetPoint("RIGHT", bar, "CENTER", 1, 0)
    left:SetWidth((bar:GetWidth() or 512) / 2 + 3)
    left:SetHeight(height + 9)

    local right = bar:CreateTexture(nil, "OVERLAY")
    right:SetTexture(self.xpTexPath .. "border_half.tga")
    right:SetPoint("LEFT", bar, "CENTER", -1, 0)
    right:SetWidth((bar:GetWidth() or 512) / 2 + 3)
    right:SetHeight(height + 9)
    right:SetTexCoord(1, 0, 0, 1)

    bar.TTRLLeftBorder = left
    bar.TTRLRightBorder = right
end

function Extras:RefreshBarBorder(bar)
    if not bar then return end
    local width = bar:GetWidth() or 512
    local height = bar:GetHeight() or 10
    if bar.TTRLLeftBorder then
        bar.TTRLLeftBorder:SetWidth(width / 2 + 3)
        bar.TTRLLeftBorder:SetHeight(height + 9)
    end
    if bar.TTRLRightBorder then
        bar.TTRLRightBorder:SetWidth(width / 2 + 3)
        bar.TTRLRightBorder:SetHeight(height + 9)
    end
end

function Extras:CreateXPBar()
    if self.xpBar then return end

    local bar = CreateFrame("StatusBar", "TTRLXPBar", UIParent)
    bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 25)
    bar:SetWidth(self:GetOption("xpBarWidth") or 512)
    bar:SetHeight(self:GetOption("xpBarHeight") or 10)
    bar:SetStatusBarTexture(self.xpTexPath .. "main.tga")
    bar:SetStatusBarColor(0.85, 0.40, 0.85)
    bar:SetFrameStrata("LOW")
    bar:SetFrameLevel(2)
    bar:EnableMouse(true)
    if bar.SetClampedToScreen then bar:SetClampedToScreen(true) end
    if bar.SetMovable then bar:SetMovable(true) end

    bar.bg = bar:CreateTexture(nil, "BACKGROUND")
    bar.bg:SetAllPoints(bar)
    bar.bg:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar.bg:SetVertexColor(0.1, 0.1, 0.1, self:GetOption("xprepBgAlpha") or 0.8)

    self:CreateBarBorder(bar, bar:GetHeight() or 10)

    bar.text = bar:CreateFontString(nil, "OVERLAY")
    bar.text:SetPoint("CENTER", bar, "CENTER", 0, 1)
    bar.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", self:GetOption("xpBarTextSize") or 10, "OUTLINE")
    bar.text:SetTextColor(1, 1, 1)
    bar.text:Hide()

    bar:SetScript("OnEnter", function()
        TTRL.ActionBarExtras:ShowXPText(true)
        TTRL.ActionBarExtras:ShowXPTooltip()
    end)
    bar:SetScript("OnLeave", function()
        TTRL.ActionBarExtras:ShowXPText(nil)
        if GameTooltip then GameTooltip:Hide() end
    end)
    self.xpBar = bar
end

function Extras:CreateRepBar()
    if self.repBar then return end

    local bar = CreateFrame("StatusBar", "TTRLRepBar", UIParent)
    bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 5)
    bar:SetWidth(self:GetOption("repBarWidth") or 512)
    bar:SetHeight(self:GetOption("repBarHeight") or 8)
    bar:SetStatusBarTexture(self.xpTexPath .. "main.tga")
    bar:SetStatusBarColor(0.0, 0.65, 0.1)
    bar:SetFrameStrata("LOW")
    bar:SetFrameLevel(2)
    bar:EnableMouse(true)
    if bar.SetClampedToScreen then bar:SetClampedToScreen(true) end
    if bar.SetMovable then bar:SetMovable(true) end

    bar.bg = bar:CreateTexture(nil, "BACKGROUND")
    bar.bg:SetAllPoints(bar)
    bar.bg:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar.bg:SetVertexColor(0.1, 0.1, 0.1, self:GetOption("xprepBgAlpha") or 0.8)

    self:CreateBarBorder(bar, bar:GetHeight() or 8)

    bar.text = bar:CreateFontString(nil, "OVERLAY")
    bar.text:SetPoint("CENTER", bar, "CENTER", 0, 1)
    bar.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", self:GetOption("repBarTextSize") or 9, "OUTLINE")
    bar.text:SetTextColor(1, 1, 1)
    bar.text:Hide()

    bar:SetScript("OnMouseDown", function()
        if arg1 == "LeftButton" and ToggleCharacter then
            ToggleCharacter("ReputationFrame")
        end
    end)
    bar:SetScript("OnEnter", function()
        TTRL.ActionBarExtras:ShowRepText(true)
        TTRL.ActionBarExtras:ShowRepTooltip()
    end)
    bar:SetScript("OnLeave", function()
        TTRL.ActionBarExtras:ShowRepText(nil)
        if GameTooltip then GameTooltip:Hide() end
    end)
    self.repBar = bar
end

function Extras:ShowXPText()
    if not self.xpBar or not self.xpBar.text then return end
    if not IsStatusTextEnabled() then
        self.xpBar.text:Hide()
        return
    end
    if self.xpBar.IsShown and not self.xpBar:IsShown() then
        self.xpBar.text:Hide()
        return
    end
    self.xpBar.text:Show()
end

function Extras:ShowRepText()
    if not self.repBar or not self.repBar.text then return end
    if not IsStatusTextEnabled() then
        self.repBar.text:Hide()
        return
    end
    if self.repBar.IsShown and not self.repBar:IsShown() then
        self.repBar.text:Hide()
        return
    end
    self.repBar.text:Show()
end

function Extras:RefreshStatusTextVisibility()
    if self.xpBar and self.xpBar.text then
        if not IsStatusTextEnabled() then
            self.xpBar.text:Hide()
        else
            self:UpdateXPBar(nil)
        end
    end

    if self.repBar and self.repBar.text then
        if not IsStatusTextEnabled() then
            self.repBar.text:Hide()
        else
            self:UpdateRepBar(nil)
        end
    end
end

function Extras:PulseXPText()
    if not self.xpBar then return end
    self:ShowXPText(true)
end

function Extras:PulseRepText()
    if not self.repBar then return end
    self:ShowRepText(true)
end

function Extras:UpdateXPBar(gained)
    self:CreateXPBar()

    local currXP = UnitXP and UnitXP("player") or 0
    local maxXP = UnitXPMax and UnitXPMax("player") or 1
    local playerLevel = UnitLevel and UnitLevel("player") or 1
    local restXP = GetXPExhaustion and GetXPExhaustion() or 0
    if maxXP <= 0 then maxXP = 1 end

    self.xpBar:SetWidth(self:GetOption("xpBarWidth") or 512)
    self.xpBar:SetHeight(self:GetOption("xpBarHeight") or 10)
    self:RefreshBarBorder(self.xpBar)
    self.xpBar:SetMinMaxValues(0, maxXP)
    self.xpBar:SetValue(currXP)

    if restXP and restXP > 0 then
        self.xpBar:SetStatusBarColor(0.20, 0.50, 0.90)
    else
        self.xpBar:SetStatusBarColor(0.85, 0.40, 0.85)
    end

    local percent = math.floor((currXP / maxXP) * 100)
    local restPercent = 0
    if restXP and restXP > 0 then
        restPercent = math.floor((restXP / maxXP) * 100)
    end
    self.xpBar.text:SetText("经验: " .. FormatNumber(currXP) .. " / " .. FormatNumber(maxXP) .. " - " .. percent .. "% - 休息 " .. restPercent .. "%")
    if not IsStatusTextEnabled() then
        self.xpBar.text:Hide()
    end

    local shouldShow = self:GetOption("showXPBar") == true and playerLevel < GetPlayerMaxLevel()
    if TTRL.EditMode and TTRL.EditMode.active then shouldShow = true end
    if shouldShow then self.xpBar:Show() else self.xpBar:Hide() end

    if gained then self:PulseXPText() else self:ShowXPText(nil) end
end

function Extras:GetRepColor(standing)
    if standing == 1 or standing == 2 then
        return 0.80, 0.00, 0.00
    elseif standing == 3 then
        return 0.80, 0.30, 0.00
    elseif standing == 4 then
        return 1.00, 0.82, 0.00
    elseif standing == 8 then
        return 0.00, 0.80, 0.50
    end
    return 0.00, 0.70, 0.10
end

function Extras:UpdateRepBar(gained)
    self:CreateRepBar()

    local name, standing, minValue, maxValue, value
    if GetWatchedFactionInfo then
        name, standing, minValue, maxValue, value = GetWatchedFactionInfo()
    end

    self.repBar:SetWidth(self:GetOption("repBarWidth") or 512)
    self.repBar:SetHeight(self:GetOption("repBarHeight") or 8)
    self:RefreshBarBorder(self.repBar)

    if not name then
        self.repBar:SetMinMaxValues(0, 1)
        self.repBar:SetValue(0)
        self.repBar.text:SetText("未追踪声望")
        if TTRL.EditMode and TTRL.EditMode.active then
            self.repBar:Show()
            self:ShowRepText(true)
        else
            self.repBar:Hide()
        end
        return
    end

    if maxValue == minValue then maxValue = minValue + 1 end

    local r, g, b = self:GetRepColor(standing)
    self.repBar:SetStatusBarColor(r, g, b)
    self.repBar:SetMinMaxValues(0, maxValue - minValue)
    self.repBar:SetValue(value - minValue)

    local standingText = getglobal and getglobal("FACTION_STANDING_LABEL" .. tostring(standing)) or nil
    if not standingText then standingText = tostring(standing or "") end
    self.repBar.text:SetText(name .. " - " .. standingText .. " - " .. FormatNumber(value - minValue) .. "/" .. FormatNumber(maxValue - minValue))
    if not IsStatusTextEnabled() then
        self.repBar.text:Hide()
    end

    if self:GetOption("showRepBar") == true or (TTRL.EditMode and TTRL.EditMode.active) then self.repBar:Show() else self.repBar:Hide() end
    if gained then self:PulseRepText() else self:ShowRepText(nil) end
end

function Extras:ShowXPTooltip()
    if not GameTooltip or not self.xpBar then return end

    local currXP = UnitXP and UnitXP("player") or 0
    local maxXP = UnitXPMax and UnitXPMax("player") or 1
    local restXP = GetXPExhaustion and GetXPExhaustion() or 0
    if maxXP <= 0 then maxXP = 1 end

    GameTooltip:SetOwner(self.xpBar, "ANCHOR_TOP")
    GameTooltip:SetText("经验", 1, 1, 1)
    GameTooltip:AddLine("当前: " .. FormatNumber(currXP) .. " / " .. FormatNumber(maxXP), 0.85, 0.90, 1)
    GameTooltip:AddLine("剩余: " .. FormatNumber(maxXP - currXP), 0.85, 0.90, 1)
    if restXP and restXP > 0 then
        GameTooltip:AddLine("休息奖励: " .. FormatNumber(restXP), 0.55, 0.80, 1)
    end
    GameTooltip:Show()
end

function Extras:ShowRepTooltip()
    if not GameTooltip or not self.repBar then return end

    local name, standing, minValue, maxValue, value
    if GetWatchedFactionInfo then
        name, standing, minValue, maxValue, value = GetWatchedFactionInfo()
    end

    GameTooltip:SetOwner(self.repBar, "ANCHOR_TOP")
    if name then
        local standingText = getglobal and getglobal("FACTION_STANDING_LABEL" .. tostring(standing)) or nil
        if not standingText then standingText = tostring(standing or "") end
        GameTooltip:SetText(name, 1, 1, 1)
        GameTooltip:AddLine(standingText .. ": " .. FormatNumber(value - minValue) .. " / " .. FormatNumber(maxValue - minValue), 0.85, 0.90, 1)
        GameTooltip:AddLine("左键打开声望面板", 0.62, 0.70, 0.80)
    else
        GameTooltip:SetText("未追踪声望", 1, 1, 1)
        GameTooltip:AddLine("在声望面板选择一个阵营后显示。", 0.62, 0.70, 0.80)
    end
    GameTooltip:Show()
end

function Extras:CreateMicroMenu()
    if self.microFrame then return end

    local frame = CreateFrame("Frame", "TTRLMicroMenuFrame", UIParent)
    frame:SetWidth(184)
    frame:SetHeight(30)
    frame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", MICRO_MENU_DEFAULT_X, MICRO_MENU_DEFAULT_Y)
    frame:SetFrameStrata("MEDIUM")
    frame:SetFrameLevel(5)
    frame:EnableMouse(false)
    if frame.SetClampedToScreen then frame:SetClampedToScreen(true) end
    if frame.SetMovable then frame:SetMovable(true) end
    self.microFrame = frame

    self.microButtons = {
        GetFrame("CharacterMicroButton"),
        GetFrame("SpellbookMicroButton"),
        GetFrame("TalentMicroButton"),
        GetFrame("QuestLogMicroButton"),
        GetFrame("SocialsMicroButton"),
        GetFrame("WorldMapMicroButton"),
        GetFrame("MainMenuMicroButton"),
        GetFrame("HelpMicroButton"),
    }

    local portrait = GetFrame("MicroButtonPortrait")
    if portrait then portrait:Hide() end
    local shop = GetFrame("ShopMicroButton")
    if shop then shop:Hide() end
    local pvp = GetFrame("PVPMicroButton")
    if pvp then pvp:Hide() end
end

function Extras:IsTalentUnlocked()
    local level = UnitLevel and UnitLevel("player") or 0
    return level and level >= TALENT_UNLOCK_LEVEL
end

function Extras:CreateLowLevelTalentButton()
    if self.lowLevelTalentButton or not self.microFrame then return end

    local button = CreateFrame("Button", "TTRLLowLevelTalentsButton", self.microFrame)
    button:SetScript("OnEnter", function()
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        GameTooltip:SetText("天赋", 1, 1, 1)
        GameTooltip:AddLine("你必须达到 10 级才能使用天赋。", 1, 0.82, 0)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    self.lowLevelTalentButton = button
end

function Extras:SkinLowLevelTalentButton(width, height)
    self:CreateLowLevelTalentButton()
    local button = self.lowLevelTalentButton
    if not button then return end

    SetButtonSize(button, width, height)
    local colorPath = self.microTexPath .. "color_micro\\"
    button:SetNormalTexture(colorPath .. "talents-disabled.tga")
    button:SetPushedTexture(colorPath .. "talents-disabled.tga")
    button:SetHighlightTexture(colorPath .. "talents-disabled.tga")

    SetTextureCoords(button:GetNormalTexture(), COLOR_MICRO_COORD)
    SetTextureCoords(button:GetPushedTexture(), COLOR_MICRO_COORD)
    SetTextureCoords(button:GetHighlightTexture(), COLOR_MICRO_COORD)
end

function Extras:UpdateTalentButtonVisibility()
    local talentButton = GetFrame("TalentMicroButton")
    local lowLevelButton = self.lowLevelTalentButton
    if not talentButton or not lowLevelButton then return end

    lowLevelButton:SetParent(self.microFrame or UIParent)
    lowLevelButton:ClearAllPoints()
    lowLevelButton:SetPoint("TOPLEFT", talentButton, "TOPLEFT", 0, 0)
    if lowLevelButton.SetFrameLevel and talentButton.GetFrameLevel then
        lowLevelButton:SetFrameLevel((talentButton:GetFrameLevel() or 0) + 1)
    end

    -- 1.12 天赋 10 级解锁；低等级用 DFRL 的禁用图标占住原按钮位置。
    if self:IsTalentUnlocked() then
        lowLevelButton:Hide()
        talentButton:Show()
    else
        lowLevelButton:Show()
        talentButton:Hide()
    end
end

function Extras:SkinMicroButton(button)
    if not button or not button.GetName then return end
    local coords = MICRO_COORDS[button:GetName()]
    if not coords then return end

    SetButtonSize(button, self:GetOption("microButtonWidth") or 20, self:GetOption("microButtonHeight") or 30)

    if coords.color then
        local colorPath = self.microTexPath .. "color_micro\\"
        button:SetNormalTexture(colorPath .. coords.color .. "-regular.tga")
        button:SetPushedTexture(colorPath .. coords.color .. "-faded.tga")
        button:SetHighlightTexture(colorPath .. coords.color .. "-highlight.tga")

        SetTextureCoords(button:GetNormalTexture(), COLOR_MICRO_COORD)
        SetTextureCoords(button:GetPushedTexture(), COLOR_MICRO_COORD)
        SetTextureCoords(button:GetHighlightTexture(), COLOR_MICRO_COORD)

        if button.GetDisabledTexture and button:GetDisabledTexture() then
            button:SetDisabledTexture(colorPath .. coords.color .. "-faded.tga")
            SetTextureCoords(button:GetDisabledTexture(), COLOR_MICRO_COORD)
        end
    else
        button:SetNormalTexture(self.microTexPath .. "uimicromenu2x.tga")
        button:SetPushedTexture(self.microTexPath .. "uimicromenu2x.tga")
        button:SetHighlightTexture(self.microTexPath .. "uimicromenu2x.tga")

        SetTextureCoords(button:GetNormalTexture(), coords.normal)
        SetTextureCoords(button:GetPushedTexture(), coords.active)
        SetTextureCoords(button:GetHighlightTexture(), coords.active)

        if button.GetDisabledTexture and button:GetDisabledTexture() then
            button:SetDisabledTexture(self.microTexPath .. "uimicromenu2x.tga")
            SetTextureCoords(button:GetDisabledTexture(), coords.normal)
        end
    end

    if button.SetAlpha then button:SetAlpha(1) end
    if button.Show then button:Show() end
end

function Extras:ApplyMicroMenu()
    self:CreateMicroMenu()
    if not self.microFrame then return end

    local scale = Clamp(self:GetOption("microScale") or 0.85, 0.5, 1.5)
    local alpha = Clamp(self:GetOption("microAlpha") or 1, 0.1, 1)
    local spacing = tonumber(self:GetOption("microSpacing")) or 3
    local width = tonumber(self:GetOption("microButtonWidth")) or 20
    local height = tonumber(self:GetOption("microButtonHeight")) or 30

    self:SkinLowLevelTalentButton(width, height)

    local index, visible = 1, 0
    local i, button
    for i = 1, table.getn(self.microButtons or {}) do
        button = self.microButtons[i]
        if button then
            button:SetParent(self.microFrame)
            self:SkinMicroButton(button)
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", self.microFrame, "TOPLEFT", (index - 1) * (width + spacing), 0)
            visible = visible + 1
            index = index + 1
        end
    end

    if visible < 1 then visible = 1 end
    self.microFrame:SetWidth(visible * width + (visible - 1) * spacing)
    self.microFrame:SetHeight(height)
    self.microFrame:SetScale(scale)
    self.microFrame:SetAlpha(alpha)
    self:UpdateTalentButtonVisibility()
    self.microFrame:Show()
end

function Extras:UpdateBagBarSize(showSlots)
    if not self.bagBar then return end

    self.bagBar:SetWidth(showSlots and BAG_BAR_FULL_WIDTH or BAG_BAR_COLLAPSED_WIDTH)
    self.bagBar:SetHeight(BAG_BAR_HEIGHT)
end

function Extras:CreateBagBar()
    if self.bagBar then return end

    local frame = CreateFrame("Frame", "TTRLBagBarFrame", UIParent)
    frame:SetWidth(BAG_BAR_FULL_WIDTH)
    frame:SetHeight(BAG_BAR_HEIGHT)
    frame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, BAG_BAR_BOTTOM_Y)
    frame:SetFrameStrata("MEDIUM")
    frame:SetFrameLevel(5)
    frame:EnableMouse(false)
    if frame.SetClampedToScreen then frame:SetClampedToScreen(true) end
    if frame.SetMovable then frame:SetMovable(true) end
    self.bagBar = frame

    self:CreateBagToggle()
end

function Extras:CreateBagToggle()
    if self.bagToggle or not self.bagBar then return end

    local button = CreateFrame("Button", "TTRLBagToggleButton", self.bagBar)
    button:SetWidth(28)
    button:SetHeight(17)
    button:SetScale(0.8)
    button:SetNormalTexture(self.bagTexPath .. "expand.tga")
    button:SetPushedTexture(self.bagTexPath .. "expand.tga")
    button:SetHighlightTexture(self.bagTexPath .. "expand.tga")
    button:SetPoint("RIGHT", MainMenuBarBackpackButton or self.bagBar, "LEFT", 9, 0)
    button:SetScript("OnClick", function()
        local expanded = TTRL.Profile:GetOption("ActionBars", "showBagSlots") == true
        TTRL.Profile:SetOption("ActionBars", "showBagSlots", not expanded)
        TTRL.ActionBarExtras:ApplyBagSlotsVisibility()
    end)

    self.bagToggle = button
end

function Extras:SkinMainBag()
    if not MainMenuBarBackpackButton then return end

    MainMenuBarBackpackButton:SetParent(self.bagBar or UIParent)
    MainMenuBarBackpackButton:ClearAllPoints()
    MainMenuBarBackpackButton:SetPoint("RIGHT", self.bagBar or UIParent, "RIGHT", 0, 0)
    MainMenuBarBackpackButton:SetScale(Clamp(self:GetOption("bagScale") or 1.5, 0.5, 2.5))
    MainMenuBarBackpackButton:SetAlpha(Clamp(self:GetOption("bagAlpha") or 1, 0.1, 1))

    SetItemButtonTexture(MainMenuBarBackpackButton, self.bagTexPath .. "bigbag.blp")
    MainMenuBarBackpackButton:SetHighlightTexture(self.bagTexPath .. "bigbagHighlight.blp")
    MainMenuBarBackpackButton:SetPushedTexture(self.bagTexPath .. "bigbagHighlight.blp")
    if MainMenuBarBackpackButton.SetCheckedTexture then
        MainMenuBarBackpackButton:SetCheckedTexture(self.bagTexPath .. "bigbagHighlight.blp")
    end

    if MainMenuBarBackpackButtonNormalTexture then
        MainMenuBarBackpackButtonNormalTexture:Hide()
        MainMenuBarBackpackButtonNormalTexture:SetTexture(nil)
    end

    if not MainMenuBarBackpackButton.TTRLBigBagBorder then
        local border = MainMenuBarBackpackButton:CreateTexture("TTRLBigBagBorder", "OVERLAY")
        border:SetTexture(self.bagTexPath .. "bagslotCutout.blp")
        border:SetPoint("TOPLEFT", MainMenuBarBackpackButton, "TOPLEFT", 0, 0)
        border:SetPoint("BOTTOMRIGHT", MainMenuBarBackpackButton, "BOTTOMRIGHT", 0, 0)
        MainMenuBarBackpackButton.TTRLBigBagBorder = border
    end

    if self:GetOption("bagFreeSlots") == true then
        local text = MainMenuBarBackpackButton.TTRLFreeSlotsText
        if not text then
            text = MainMenuBarBackpackButton:CreateFontString(nil, "OVERLAY")
            MainMenuBarBackpackButton.TTRLFreeSlotsText = text
        end

        text:ClearAllPoints()
        text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
        text:SetPoint("BOTTOM", MainMenuBarBackpackButton, "BOTTOM", 0, 6)
        text:SetTextColor(1, 1, 1)
        if text.SetShadowColor then text:SetShadowColor(0, 0, 0, 1) end
        if text.SetShadowOffset then text:SetShadowOffset(1, -1) end
    end
end

function Extras:SkinSmallBagSlot(slot, index)
    if not slot then return end

    slot:SetParent(self.bagBar or UIParent)
    slot:SetScale(1)
    slot:SetWidth(30)
    slot:SetHeight(30)
    if slot.SetHitRectInsets then slot:SetHitRectInsets(0, 0, 0, 0) end

    local size = 30.5
    local normal = slot:GetNormalTexture()
    if normal then
        normal:SetTexture(self.bagTexPath .. "bagslots2x.blp")
        normal:SetTexCoord(0.576172, 0.695312, 0.5, 0.976562)
        normal:SetWidth(size)
        normal:SetHeight(size)
        normal:ClearAllPoints()
        normal:SetPoint("CENTER", slot, "CENTER", 2, -1)
        SetDrawLayer(normal, "BACKGROUND", 0)
    end

    local highlight = slot.GetHighlightTexture and slot:GetHighlightTexture()
    if highlight then
        highlight:SetTexture(self.bagTexPath .. "bagslots2x.blp")
        highlight:SetTexCoord(0.699219, 0.818359, 0.0078125, 0.484375)
        highlight:SetWidth(size)
        highlight:SetHeight(size)
        highlight:ClearAllPoints()
        highlight:SetPoint("CENTER", slot, "CENTER", 2, -1)
    end

    local checked = slot.GetCheckedTexture and slot:GetCheckedTexture()
    if checked then
        checked:SetTexture(self.bagTexPath .. "bagslots2x.blp")
        checked:SetTexCoord(0.699219, 0.818359, 0.0078125, 0.484375)
        checked:SetWidth(size)
        checked:SetHeight(size)
        checked:ClearAllPoints()
        checked:SetPoint("CENTER", slot, "CENTER", 2, -1)
    end

    local pushed = slot.GetPushedTexture and slot:GetPushedTexture()
    if pushed then
        pushed:SetTexture(self.bagTexPath .. "bagslots2x.blp")
        pushed:SetTexCoord(0.576172, 0.695312, 0.5, 0.976562)
        pushed:SetWidth(size)
        pushed:SetHeight(size)
        pushed:ClearAllPoints()
        pushed:SetPoint("CENTER", slot, "CENTER", 2, -1)
        SetDrawLayer(pushed, "BORDER", 1)
    end

    local icon = GetFrame("CharacterBag" .. tostring(index) .. "SlotIconTexture")
    if icon then
        icon:ClearAllPoints()
        icon:SetPoint("CENTER", slot, "CENTER", 0, 0)
        icon:SetWidth(20)
        icon:SetHeight(21)
        SetDrawLayer(icon, "BORDER", 2)
    end

    if not slot.TTRLBorder then
        local border = slot:CreateTexture("TTRLBagBorder" .. tostring(index), "OVERLAY")
        border:SetTexture(self.bagTexPath .. "bagslots2x.blp")
        border:SetTexCoord(0.576172, 0.695312, 0.0078125, 0.484375)
        border:SetWidth(size)
        border:SetHeight(size)
        border:SetPoint("CENTER", slot, "CENTER", 2, -1)
        slot.TTRLBorder = border
    end
end

function Extras:SkinKeyRing()
    if not KeyRingButton or not CharacterBag3Slot then return end

    KeyRingButton:SetParent(self.bagBar or UIParent)
    KeyRingButton:SetWidth(30)
    KeyRingButton:SetHeight(30)
    KeyRingButton:ClearAllPoints()
    KeyRingButton:SetPoint("RIGHT", CharacterBag3Slot, "LEFT", 0, 0)
    KeyRingButton:SetScale(1)

    local size = 30.5
    local normal = KeyRingButton:GetNormalTexture()
    if normal then
        normal:SetTexture(self.bagTexPath .. "bagslots2x.blp")
        normal:SetTexCoord(0.822266, 0.941406, 0.0078125, 0.484375)
        normal:SetWidth(size)
        normal:SetHeight(size)
        normal:ClearAllPoints()
        normal:SetPoint("CENTER", KeyRingButton, "CENTER", 2, -1)
        SetDrawLayer(normal, "BORDER", 1)
    end

    local highlight = KeyRingButton.GetHighlightTexture and KeyRingButton:GetHighlightTexture()
    if highlight then
        highlight:SetTexture(self.bagTexPath .. "bagslots2x.blp")
        highlight:SetTexCoord(0.699219, 0.818359, 0.0078125, 0.484375)
        highlight:SetWidth(size)
        highlight:SetHeight(size)
        highlight:ClearAllPoints()
        highlight:SetPoint("CENTER", KeyRingButton, "CENTER", 2, -1)
    end

    local pushed = KeyRingButton.GetPushedTexture and KeyRingButton:GetPushedTexture()
    if pushed then
        pushed:SetTexture(self.bagTexPath .. "bagslots2x.blp")
        pushed:SetTexCoord(0.699219, 0.818359, 0.0078125, 0.484375)
        pushed:SetWidth(size)
        pushed:SetHeight(size)
        pushed:ClearAllPoints()
        pushed:SetPoint("CENTER", KeyRingButton, "CENTER", 2, -1)
        SetDrawLayer(pushed, "OVERLAY", 7)
    end

    if not KeyRingButton.TTRLIcon then
        local icon = KeyRingButton:CreateTexture("TTRLKeyRingIconTexture", "ARTWORK")
        icon:SetTexture(self.bagTexPath .. "KeyRing-Bag-Icon.blp")
        icon:SetWidth(20.5)
        icon:SetHeight(20.5)
        icon:SetPoint("CENTER", KeyRingButton, "CENTER", 0, 0)
        KeyRingButton.TTRLIcon = icon
    end

    if not KeyRingButton.TTRLBorder then
        local border = KeyRingButton:CreateTexture("TTRLKeyRingBorder", "OVERLAY")
        border:SetTexture(self.bagTexPath .. "bagslots2x.blp")
        border:SetTexCoord(0.699219, 0.818359, 0.5, 0.976562)
        border:SetWidth(size)
        border:SetHeight(size)
        border:SetPoint("CENTER", KeyRingButton, "CENTER", 2, -1)
        KeyRingButton.TTRLBorder = border
    end
end

function Extras:UpdateBagSlotIcons()
    local i, icon, texture
    for i = 0, 3 do
        icon = GetFrame("CharacterBag" .. tostring(i) .. "SlotIconTexture")
        if icon then
            texture = nil
            if GetInventoryItemTexture and ContainerIDToInventoryID then
                texture = GetInventoryItemTexture("player", ContainerIDToInventoryID(i + 1))
            end
            if texture then
                if SetPortraitToTexture then
                    SetPortraitToTexture(icon, texture)
                else
                    icon:SetTexture(texture)
                end
                icon:Show()
            else
                icon:Hide()
            end
        end
    end
end

function Extras:CountBagSpace()
    local free, total = 0, 0
    local i
    for i = 1, table.getn(BAG_IDS) do
        local bag = BAG_IDS[i]
        local slots = GetContainerNumSlots and GetContainerNumSlots(bag) or 0
        total = total + slots
        local slot
        for slot = 1, slots do
            local texture = GetContainerItemInfo and GetContainerItemInfo(bag, slot)
            if not texture then free = free + 1 end
        end
    end
    return free, total
end

function Extras:UpdateBagFreeSlots()
    if not MainMenuBarBackpackButton or not MainMenuBarBackpackButton.TTRLFreeSlotsText then return end
    if self:GetOption("bagFreeSlots") ~= true then
        MainMenuBarBackpackButton.TTRLFreeSlotsText:Hide()
        return
    end

    local free = self:CountBagSpace()
    MainMenuBarBackpackButton.TTRLFreeSlotsText:SetText(tostring(free))
    MainMenuBarBackpackButton.TTRLFreeSlotsText:Show()
end

function Extras:ApplyBagSlotsVisibility()
    local editActive = TTRL.EditMode and TTRL.EditMode.active
    local showSlots = self:GetOption("showBagSlots") == true or editActive

    self:UpdateBagBarSize(showSlots)

    if self.bagBar then
        self.bagBar:Show()
    end

    if MainMenuBarBackpackButton then
        MainMenuBarBackpackButton:Show()
    end
    if self.bagToggle then
        if editActive or self:GetOption("showBagToggle") == true then self.bagToggle:Show() else self.bagToggle:Hide() end
        if showSlots then
            self.bagToggle:GetNormalTexture():SetTexCoord(0, 1, 0, 1)
            self.bagToggle:GetPushedTexture():SetTexCoord(0, 1, 0, 1)
            self.bagToggle:GetHighlightTexture():SetTexCoord(0, 1, 0, 1)
        else
            self.bagToggle:GetNormalTexture():SetTexCoord(1, 0, 0, 1)
            self.bagToggle:GetPushedTexture():SetTexCoord(1, 0, 0, 1)
            self.bagToggle:GetHighlightTexture():SetTexCoord(1, 0, 0, 1)
        end
    end

    local i, slot
    for i = 0, 3 do
        slot = GetFrame("CharacterBag" .. tostring(i) .. "Slot")
        if slot then
            if showSlots then slot:Show() else slot:Hide() end
            slot:SetAlpha(Clamp(self:GetOption("bagAlpha") or 1, 0.1, 1))
        end
    end

    if KeyRingButton then
        if showSlots and (editActive or not HasKey or HasKey()) then
            KeyRingButton:Show()
        else
            KeyRingButton:Hide()
        end
        KeyRingButton:SetAlpha(Clamp(self:GetOption("bagAlpha") or 1, 0.1, 1))
    end

    self:UpdateBagFreeSlots()
end

function Extras:ApplyBagBar()
    self:CreateBagBar()
    if not self.bagBar then return end

    self.bagBar:SetAlpha(Clamp(self:GetOption("bagAlpha") or 1, 0.1, 1))
    self:SkinMainBag()

    if CharacterBag0Slot and MainMenuBarBackpackButton then
        CharacterBag0Slot:ClearAllPoints()
        CharacterBag0Slot:SetPoint("RIGHT", MainMenuBarBackpackButton, "LEFT", -16, 0)
    end

    local i, slot
    for i = 0, 3 do
        slot = GetFrame("CharacterBag" .. tostring(i) .. "Slot")
        if slot then
            if i > 0 then
                slot:ClearAllPoints()
                slot:SetPoint("RIGHT", GetFrame("CharacterBag" .. tostring(i - 1) .. "Slot"), "LEFT", 0, 0)
            end
            self:SkinSmallBagSlot(slot, i)
        end
    end

    self:SkinKeyRing()
    self:UpdateBagSlotIcons()
    self:ApplyBagSlotsVisibility()
end

function Extras:RegisterLayoutFrames()
    if not TTRL.Layout or not TTRL.Layout.RegisterFrame then return end

    TTRL.Layout:RegisterFrame("TTRLXPBar", self.xpBar, {
        label = "经验条",
        group = "动作条",
        default = { point = "BOTTOM", relativeTo = "UIParent", relativePoint = "BOTTOM", x = 0, y = 25, scale = 1 },
        overlayTop = 12,
        overlayBottom = 8,
    })
    TTRL.Layout:RegisterFrame("TTRLRepBar", self.repBar, {
        label = "声望条",
        group = "动作条",
        default = { point = "BOTTOM", relativeTo = "UIParent", relativePoint = "BOTTOM", x = 0, y = 5, scale = 1 },
        overlayTop = 12,
        overlayBottom = 8,
    })
    TTRL.Layout:RegisterFrame("TTRLMicroMenuFrame", self.microFrame, {
        label = "微型菜单",
        group = "动作条",
        default = { point = "BOTTOMRIGHT", relativeTo = "UIParent", relativePoint = "BOTTOMRIGHT", x = MICRO_MENU_DEFAULT_X, y = MICRO_MENU_DEFAULT_Y, scale = 0.85 },
        overlayTop = 8,
        overlayBottom = 4,
    })
    TTRL.Layout:RegisterFrame("TTRLBagBarFrame", self.bagBar, {
        label = "背包按钮",
        group = "背包",
        default = { point = "BOTTOMRIGHT", relativeTo = "UIParent", relativePoint = "BOTTOMRIGHT", x = 0, y = BAG_BAR_BOTTOM_Y, scale = 1 },
        overlayTop = 8,
        overlayBottom = 12,
    })
end

function Extras:Apply()
    self:HideBlizzardStatusBars()
    self:UpdateXPBar(nil)
    self:UpdateRepBar(nil)
    self:ApplyMicroMenu()
    self:ApplyBagBar()
    self:RefreshBarBorder(self.xpBar)
    self:RefreshBarBorder(self.repBar)

    if TTRL.Layout and TTRL.Layout.RefreshOverlays then
        TTRL.Layout:RefreshOverlays()
    end
end

function Extras:InstallHooks()
    if self.hooksInstalled then return end
    self.hooksInstalled = true

    -- 1.12 没有稳定可用的 HookScript/hooksecurefunc，所以这里用小包装刷新微型菜单位置。
    if UpdateMicroButtons then
        self.oldUpdateMicroButtons = UpdateMicroButtons
        UpdateMicroButtons = function(a1, a2, a3, a4, a5)
            local result = TTRL.ActionBarExtras.oldUpdateMicroButtons(a1, a2, a3, a4, a5)
            TTRL.ActionBarExtras:ApplyMicroMenu()
            return result
        end
    end

    if MainMenuBar_UpdateKeyRing then
        self.oldMainMenuBarUpdateKeyRing = MainMenuBar_UpdateKeyRing
        MainMenuBar_UpdateKeyRing = function(a1, a2, a3, a4, a5)
            local result = TTRL.ActionBarExtras.oldMainMenuBarUpdateKeyRing(a1, a2, a3, a4, a5)
            TTRL.ActionBarExtras:ApplyBagSlotsVisibility()
            return result
        end
    end
end

function Extras:InstallEvents()
    if self.eventFrame then return end

    local frame = CreateFrame("Frame", "TTRLActionBarExtrasEventFrame")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("PLAYER_XP_UPDATE")
    frame:RegisterEvent("UPDATE_EXHAUSTION")
    frame:RegisterEvent("PLAYER_LEVEL_UP")
    frame:RegisterEvent("UPDATE_FACTION")
    frame:RegisterEvent("BAG_UPDATE")
    frame:RegisterEvent("UNIT_INVENTORY_CHANGED")
    frame:SetScript("OnEvent", function()
        if event == "PLAYER_XP_UPDATE" then
            TTRL.ActionBarExtras:UpdateXPBar(true)
            TTRL.ActionBarExtras:RefreshActionBarStack()
        elseif event == "PLAYER_LEVEL_UP" then
            TTRL.ActionBarExtras:UpdateXPBar(true)
            TTRL.ActionBarExtras:ApplyMicroMenu()
            TTRL.ActionBarExtras:RefreshActionBarStack()
        elseif event == "UPDATE_EXHAUSTION" then
            TTRL.ActionBarExtras:UpdateXPBar(nil)
            TTRL.ActionBarExtras:RefreshActionBarStack()
        elseif event == "UPDATE_FACTION" then
            TTRL.ActionBarExtras:UpdateRepBar(true)
            TTRL.ActionBarExtras:RefreshActionBarStack()
        elseif event == "BAG_UPDATE" or event == "UNIT_INVENTORY_CHANGED" then
            if event ~= "UNIT_INVENTORY_CHANGED" or not arg1 or arg1 == "player" then
                TTRL.ActionBarExtras:UpdateBagSlotIcons()
                TTRL.ActionBarExtras:ApplyBagSlotsVisibility()
            end
        else
            TTRL.ActionBarExtras:Apply()
            TTRL.ActionBarExtras:RefreshActionBarStack()
        end
    end)

    self.eventFrame = frame
end

function Extras:Init()
    self:CreateXPBar()
    self:CreateRepBar()
    self:CreateMicroMenu()
    self:CreateBagBar()
    self:RegisterLayoutFrames()
    self:InstallHooks()
    self:InstallEvents()
    self:Apply()
    self:RefreshActionBarStack()

    TTRL:RegisterMessage("TTRL_OPTION_CHANGED", function(moduleName)
        if moduleName == "ActionBars" then
            TTRL.ActionBarExtras:Apply()
            TTRL.ActionBarExtras:RefreshActionBarStack()
        end
    end)

    TTRL:RegisterMessage("TTRL_PROFILE_CHANGED", function()
        TTRL.ActionBarExtras:Apply()
        TTRL.ActionBarExtras:RefreshActionBarStack()
    end)

    TTRL:RegisterMessage("TTRL_EDIT_MODE_CHANGED", function()
        TTRL.ActionBarExtras:Apply()
        TTRL.ActionBarExtras:RefreshActionBarStack()
    end)
end

TTRL:NewDefaults("ActionBars", {
    enabled = true,
    showXPBar = true,
    xpBarWidth = 512,
    xpBarHeight = 10,
    xpBarTextSize = 10,
    showRepBar = true,
    repBarWidth = 512,
    repBarHeight = 8,
    repBarTextSize = 9,
    xprepBgAlpha = 0.8,
    microScale = 0.85,
    microAlpha = 1,
    microSpacing = 3,
    microButtonWidth = 20,
    microButtonHeight = 30,
    showBagSlots = true,
    showBagToggle = true,
    bagScale = 1.5,
    bagAlpha = 1,
    bagFreeSlots = true,
})

TTRL:NewDefaults("ActionBarExtras", {
    enabled = true,
})

TTRL:NewModule("ActionBarExtras", 37, function()
    TTRL.ActionBarExtras:Init()
end)
