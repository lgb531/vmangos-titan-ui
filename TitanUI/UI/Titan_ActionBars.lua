TTRL.ActionBars = TTRL.ActionBars or {}

local ActionBars = TTRL.ActionBars

ActionBars.texpath = "Interface\\AddOns\\TitanUI\\media\\tex\\actionbars\\"
local DEPENDENT_BAR_GAP = 8
local MAIN_BAR_Y_NO_RESOURCE_BARS = 25
local MAIN_BAR_Y_REP_ONLY = 35
local MAIN_BAR_Y_XP_AND_REP = 55
local TOTEM_BAR_CANDIDATES = {
    "TTRLShamanTotemBar",
    "TTRLTotemBar",
    "TTRLTotemFrame",
    "TotemFrame",
    "TotemBar",
    "TotemTimersFrame",
}
local STANCE_BUTTON_PREFIXES = { "ShapeshiftButton", "StanceButton" }
local STANCE_BACKGROUND_FRAMES = {
    "ShapeshiftBarLeft",
    "ShapeshiftBarMiddle",
    "ShapeshiftBarRight",
    "ShapeshiftBarTexture0",
    "ShapeshiftBarTexture1",
    "ShapeshiftBarFrame",
    "ShapeshiftBar",
    "StanceBarLeft",
    "StanceBarMiddle",
    "StanceBarRight",
    "StanceBarTexture0",
    "StanceBarTexture1",
    "StanceBarFrame",
    "StanceBar",
}
ActionBars.buttonTypes = {
    { prefix = "ActionButton", max = 12, command = "ACTIONBUTTON" },
    { prefix = "MultiBarBottomLeftButton", max = 12, command = "MULTIACTIONBAR1BUTTON" },
    { prefix = "MultiBarBottomRightButton", max = 12, command = "MULTIACTIONBAR2BUTTON" },
    { prefix = "MultiBarRightButton", max = 12, command = "MULTIACTIONBAR3BUTTON" },
    { prefix = "MultiBarLeftButton", max = 12, command = "MULTIACTIONBAR4BUTTON" },
    { prefix = "BonusActionButton", max = 12, command = "ACTIONBUTTON" },
    { prefix = "ShapeshiftButton", max = 10, command = "SHAPESHIFTBUTTON" },
    { prefix = "StanceButton", max = 10, command = "SHAPESHIFTBUTTON" },
    { prefix = "PetActionButton", max = 10, command = "BONUSACTIONBUTTON" },
}
ActionBars.layouts = {
    [1] = { rows = 1, cols = 12 },
    [2] = { rows = 2, cols = 6 },
    [3] = { rows = 3, cols = 4 },
    [4] = { rows = 4, cols = 3 },
    [5] = { rows = 6, cols = 2 },
    [6] = { rows = 12, cols = 1 },
}
ActionBars.cooldownTexts = ActionBars.cooldownTexts or {}

local function GetFrame(name)
    return getglobal and getglobal(name) or nil
end

local function GetGlobalValue(name)
    if getglobal then return getglobal(name) end
    if _G then return _G[name] end
    return nil
end

local function IsTruthy(value)
    return value ~= nil and value ~= false and value ~= 0 and value ~= "0"
end

local function IsEditActive()
    return TTRL.EditMode and TTRL.EditMode.active == true
end

local function GetPlayerMaxLevel()
    if GetMaxPlayerLevel then
        local maxLevel = GetMaxPlayerLevel()
        if maxLevel and maxLevel > 0 then return maxLevel end
    end
    return MAX_PLAYER_LEVEL or 60
end

local function Clamp(value, minValue, maxValue)
    value = tonumber(value) or minValue
    if value < minValue then return minValue end
    if value > maxValue then return maxValue end
    return value
end

local function Round(value)
    return math.floor((tonumber(value) or 0) + 0.5)
end

local function HideFrameTextures(frame)
    if not frame or not frame.GetRegions then return end

    local regions = { frame:GetRegions() }
    local i, region
    for i = 1, table.getn(regions) do
        region = regions[i]
        if region and region.SetTexture then
            region:SetTexture(nil)
        elseif region and region.Hide then
            region:Hide()
        end
    end
end

local function HideTextureRegion(region)
    if not region then return end
    if region.SetTexture then region:SetTexture(nil) end
    if region.Hide then region:Hide() end
    if region.SetAlpha then region:SetAlpha(0) end
end

local function HideFrame(frame)
    if not frame then return end
    if frame.UnregisterAllEvents then frame:UnregisterAllEvents() end
    if frame.Hide then frame:Hide() end
    if frame.SetAlpha then frame:SetAlpha(0) end
end

local function ShortKey(key)
    if not key then return "" end

    key = string.gsub(key, "BUTTON", "M")
    key = string.gsub(key, "SHIFT%-", "S-")
    key = string.gsub(key, "CTRL%-", "C-")
    key = string.gsub(key, "ALT%-", "A-")
    key = string.gsub(key, "SPACE", "SP")
    key = string.gsub(key, "NUMPAD", "NP-")
    key = string.gsub(key, "MOUSEWHEELUP", "MWU")
    key = string.gsub(key, "MOUSEWHEELDOWN", "MWD")
    return key
end

local function GetButtonIcon(button)
    if not button or not button.GetName then return nil end

    local name = button:GetName()
    if not name then return nil end

    return GetFrame(name .. "Icon") or GetFrame(name .. "IconTexture")
end

local function GetPagedActionID(button)
    if not button or not ActionButton_GetPagedID then return nil end

    local oldThis = this
    this = button
    local ok, value = pcall(ActionButton_GetPagedID)
    this = oldThis
    value = tonumber(value)
    if ok and value and value > 0 then return value end

    ok, value = pcall(ActionButton_GetPagedID, button)
    value = tonumber(value)
    if ok and value and value > 0 then return value end

    return nil
end

function ActionBars:GetOption(key)
    if TTRL.Profile and TTRL.Profile.GetOption then
        return TTRL.Profile:GetOption("ActionBars", key)
    end
    return nil
end

function ActionBars:SetGlobalActionBarState(index, shown)
    local name = "SHOW_MULTI_ACTIONBAR_" .. tostring(index)
    if setglobal then
        setglobal(name, shown and 1 or nil)
    elseif _G then
        _G[name] = shown and 1 or nil
    end
end

function ActionBars:ForEachButton(callback)
    local typeIndex, info, i, button
    for typeIndex = 1, table.getn(self.buttonTypes) do
        info = self.buttonTypes[typeIndex]
        for i = 1, info.max do
            button = GetFrame(info.prefix .. i)
            if button then
                callback(self, button, info, i)
            end
        end
    end
end

function ActionBars:HideStanceButtonBackground(button)
    if not button or not button.GetName then return end

    local name = button:GetName()
    if not name then return end

    HideTextureRegion(GetFrame(name .. "Background"))
    HideTextureRegion(GetFrame(name .. "NormalTexture"))
    HideTextureRegion(GetFrame(name .. "Normal"))
    HideTextureRegion(GetFrame(name .. "Border"))
    HideTextureRegion(GetFrame(name .. "FloatingBG"))

    if button.GetNormalTexture then
        HideTextureRegion(button:GetNormalTexture())
    end
end

function ActionBars:HideStanceBarBackgrounds()
    local i, frame, prefix, button

    for i = 1, table.getn(STANCE_BACKGROUND_FRAMES) do
        frame = GetFrame(STANCE_BACKGROUND_FRAMES[i])
        if frame then
            if frame.GetRegions then
                HideFrameTextures(frame)
            else
                HideTextureRegion(frame)
            end
        end
    end

    for _, prefix in pairs(STANCE_BUTTON_PREFIXES) do
        for i = 1, 10 do
            button = GetFrame(prefix .. tostring(i))
            self:HideStanceButtonBackground(button)
        end
    end
end

function ActionBars:HideBlizzard()
    HideFrameTextures(MainMenuBar)
    HideFrameTextures(MainMenuBarArtFrame)
    HideFrameTextures(PetActionBarFrame)

    if MainMenuBar and MainMenuBar.EnableMouse then MainMenuBar:EnableMouse(false) end
    if MainMenuBarArtFrame and MainMenuBarArtFrame.EnableMouse then MainMenuBarArtFrame:EnableMouse(false) end
    if PetActionBarFrame and PetActionBarFrame.EnableMouse then PetActionBarFrame:EnableMouse(false) end

    HideFrame(GetFrame("ExhaustionTick"))
    if SlidingActionBarTexture0 then SlidingActionBarTexture0:SetTexture(nil) end
    if SlidingActionBarTexture1 then SlidingActionBarTexture1:SetTexture(nil) end
    if BonusActionBarTexture0 then BonusActionBarTexture0:Hide() end
    if BonusActionBarTexture1 then BonusActionBarTexture1:Hide() end

    self:HideStanceBarBackgrounds()
end

function ActionBars:CreateMainBar()
    if self.mainBar then return end
    if not ActionButton1 or not ActionButton12 then return end

    if UIPARENT_MANAGED_FRAME_POSITIONS then
        UIPARENT_MANAGED_FRAME_POSITIONS["MultiBarBottomLeft"] = nil
        UIPARENT_MANAGED_FRAME_POSITIONS["MultiBarBottomRight"] = nil
        UIPARENT_MANAGED_FRAME_POSITIONS["MultiBarRight"] = nil
        UIPARENT_MANAGED_FRAME_POSITIONS["MultiBarLeft"] = nil
    end

    local mainBar = CreateFrame("Frame", "TTRLMainBar", UIParent)
    mainBar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 55)
    mainBar:SetHeight(45)
    mainBar:SetWidth(500)
    mainBar:SetFrameStrata("LOW")
    mainBar:SetFrameLevel(1)
    mainBar:SetMovable(true)
    if mainBar.SetClampedToScreen then mainBar:SetClampedToScreen(true) end
    self.mainBar = mainBar

    local actionBarFrame = CreateFrame("Frame", "TTRLActionBarFrame", UIParent)
    actionBarFrame:SetPoint("TOPLEFT", ActionButton1, "TOPLEFT", 0, 0)
    actionBarFrame:SetPoint("BOTTOMRIGHT", ActionButton12, "BOTTOMRIGHT", 0, 0)
    actionBarFrame:SetFrameStrata("LOW")
    actionBarFrame:SetFrameLevel(2)
    self.actionBarFrame = actionBarFrame
end

function ActionBars:CreatePetBar()
    if self.petBar then return end

    local petBar = CreateFrame("Frame", "TTRLPetBar", UIParent)
    petBar:SetPoint("BOTTOM", self.actionBarFrame or UIParent, "TOP", 0, 8)
    petBar:SetHeight(36)
    petBar:SetWidth(420)
    petBar:SetFrameStrata("LOW")
    petBar:SetFrameLevel(1)
    petBar:SetMovable(true)
    if petBar.SetClampedToScreen then petBar:SetClampedToScreen(true) end

    local i, button
    for i = 1, 10 do
        button = GetFrame("PetActionButton" .. i)
        if button then
            button:SetParent(petBar)
        end
    end

    self.petBar = petBar
end

function ActionBars:CreateShapeshiftBar()
    if self.shapeshiftBar then return end

    local shapeshiftBar = CreateFrame("Frame", "TTRLShapeshiftBar", UIParent)
    shapeshiftBar:SetPoint("BOTTOM", self.petBar or self.actionBarFrame or UIParent, "TOP", 0, 8)
    shapeshiftBar:SetHeight(36)
    shapeshiftBar:SetWidth(420)
    shapeshiftBar:SetFrameStrata("LOW")
    shapeshiftBar:SetFrameLevel(1)
    shapeshiftBar:SetMovable(true)
    if shapeshiftBar.SetClampedToScreen then shapeshiftBar:SetClampedToScreen(true) end

    local prefixIndex, prefix, i, button
    for prefixIndex = 1, table.getn(STANCE_BUTTON_PREFIXES) do
        prefix = STANCE_BUTTON_PREFIXES[prefixIndex]
        for i = 1, 10 do
            button = GetFrame(prefix .. tostring(i))
            if button then
                button:SetParent(shapeshiftBar)
                self:HideStanceButtonBackground(button)
            end
        end
    end

    self:HideStanceBarBackgrounds()
    self.shapeshiftBar = shapeshiftBar
end

function ActionBars:CreateMainBarBackground()
    if not self.actionBarFrame or self.actionBarBGleft then return end

    local texture = self.texpath .. "HDActionBar.tga"

    self.actionBarBGleft = self.actionBarFrame:CreateTexture("TTRLActionBarLeftTexture", "BACKGROUND")
    self.actionBarBGleft:SetTexture(texture)
    self.actionBarBGleft:SetPoint("LEFT", self.actionBarFrame, "LEFT", -6, 0)
    self.actionBarBGleft:SetPoint("RIGHT", self.actionBarFrame, "CENTER", 0, 0)
    self.actionBarBGleft:SetPoint("TOP", self.actionBarFrame, "TOP", 0, 14)
    self.actionBarBGleft:SetPoint("BOTTOM", self.actionBarFrame, "BOTTOM", 0, -14)

    self.actionBarBGright = self.actionBarFrame:CreateTexture("TTRLActionBarRightTexture", "BACKGROUND")
    self.actionBarBGright:SetTexture(texture)
    self.actionBarBGright:SetPoint("LEFT", self.actionBarFrame, "CENTER", 0, 0)
    self.actionBarBGright:SetPoint("RIGHT", self.actionBarFrame, "RIGHT", 6, 0)
    self.actionBarBGright:SetPoint("TOP", self.actionBarFrame, "TOP", 0, 14)
    self.actionBarBGright:SetPoint("BOTTOM", self.actionBarFrame, "BOTTOM", 0, -14)
    self.actionBarBGright:SetTexCoord(1, 0, 0, 1)
end

function ActionBars:CreateButtonTextures()
    if not self.actionBarFrame then return end

    local buttonTexture = self.texpath .. "HDActionBarBtn.tga"
    local borderTexture = self.texpath .. "border.blp"
    local highlightTexture = self.texpath .. "uiactionbariconframehighlight.tga"
    local i, button, bg, border

    for i = 1, 12 do
        button = GetFrame("ActionButton" .. i)
        if button and not GetFrame("TTRLActionButtonBg" .. i) then
            bg = self.actionBarFrame:CreateTexture("TTRLActionButtonBg" .. i, "BORDER")
            bg:SetTexture(buttonTexture)
            bg:SetPoint("CENTER", button, "CENTER", 0, 0)
            bg:SetWidth((button:GetWidth() or 36) + 5)
            bg:SetHeight((button:GetHeight() or 36) + 5)

            border = self.actionBarFrame:CreateTexture("TTRLActionButtonBorder" .. i, "BORDER")
            border:SetTexture(borderTexture)
            border:SetPoint("CENTER", button, "CENTER", 0, 0)
            border:SetWidth((button:GetWidth() or 36) + 5)
            border:SetHeight((button:GetHeight() or 36) + 5)
        end
    end

    self:ForEachButton(function(_, eachButton)
        if not eachButton.TTRLBorderOverlay then
            local overlay = eachButton:CreateTexture(eachButton:GetName() .. "TTRLBorderOverlay", "OVERLAY")
            overlay:SetTexture(borderTexture)
            overlay:SetPoint("TOPLEFT", eachButton, "TOPLEFT", -2, 2)
            overlay:SetPoint("BOTTOMRIGHT", eachButton, "BOTTOMRIGHT", 2, -2)
            overlay:SetVertexColor(0.9, 0.9, 0.9, 1)
            eachButton.TTRLBorderOverlay = overlay

            eachButton:SetHighlightTexture(highlightTexture)
            local highlight = eachButton:GetHighlightTexture()
            if highlight then
                highlight:SetAllPoints(eachButton)
                highlight:SetBlendMode("ADD")
            end
        end
    end)
end

function ActionBars:CreatePagingButtons()
    if self.pagingContainer or not ActionBarUpButton or not ActionBarDownButton then return end

    local paging = CreateFrame("Frame", "TTRLPagingContainer", UIParent)
    paging:SetWidth(ActionBarUpButton:GetWidth() or 25)
    paging:SetHeight(65)
    paging:SetPoint("LEFT", ActionButton12, "RIGHT", self:GetOption("pagingX") or 15, -1)
    paging:SetFrameStrata("MEDIUM")
    paging:SetFrameLevel(5)
    paging:SetMovable(true)

    ActionBarUpButton:SetNormalTexture(self.texpath .. "page_up_normal.tga")
    ActionBarUpButton:SetPushedTexture(self.texpath .. "page_up_pushed.tga")
    ActionBarUpButton:SetHighlightTexture(self.texpath .. "page_up_highlight.tga")
    ActionBarUpButton:ClearAllPoints()
    ActionBarUpButton:SetPoint("TOP", paging, "TOP", -1, 0)
    ActionBarUpButton:SetFrameStrata("MEDIUM")
    ActionBarUpButton:SetFrameLevel(6)
    ActionBarUpButton:SetHeight(25)
    ActionBarUpButton:SetWidth(25)

    if MainMenuBarPageNumber then
        MainMenuBarPageNumber:ClearAllPoints()
        MainMenuBarPageNumber:SetParent(paging)
        MainMenuBarPageNumber:SetPoint("CENTER", paging, "CENTER", -1, 1)
    end

    ActionBarDownButton:SetNormalTexture(self.texpath .. "page_down_normal.tga")
    ActionBarDownButton:SetPushedTexture(self.texpath .. "page_down_pushed.tga")
    ActionBarDownButton:SetHighlightTexture(self.texpath .. "page_down_highlight.tga")
    ActionBarDownButton:ClearAllPoints()
    ActionBarDownButton:SetPoint("BOTTOM", paging, "BOTTOM", 1, 0)
    ActionBarDownButton:SetFrameStrata("MEDIUM")
    ActionBarDownButton:SetFrameLevel(6)
    ActionBarDownButton:SetHeight(25)
    ActionBarDownButton:SetWidth(25)

    self.pagingContainer = paging
end

function ActionBars:HasSavedPosition(id)
    return TTRL.Layout and TTRL.Layout.HasSaved and TTRL.Layout:HasSaved(id)
end

function ActionBars:ShouldReserveXPBar()
    if IsEditActive() then return true end
    if self:GetOption("showXPBar") ~= true then return false end

    local playerLevel = UnitLevel and UnitLevel("player") or 1
    return playerLevel < GetPlayerMaxLevel()
end

function ActionBars:ShouldReserveRepBar()
    if IsEditActive() then return true end
    if self:GetOption("showRepBar") ~= true then return false end

    local name
    if GetWatchedFactionInfo then
        name = GetWatchedFactionInfo()
    end
    return name ~= nil
end

function ActionBars:GetMainBarBottomY()
    if self:ShouldReserveXPBar() then
        return MAIN_BAR_Y_XP_AND_REP
    end
    if self:ShouldReserveRepBar() then
        return MAIN_BAR_Y_REP_ONLY
    end
    return MAIN_BAR_Y_NO_RESOURCE_BARS
end

function ActionBars:ApplyMainBarAnchor()
    if not self.mainBar or self:HasSavedPosition("TTRLMainBar") then return end

    self.mainBar:ClearAllPoints()
    self.mainBar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, self:GetMainBarBottomY())
end

function ActionBars:GetGlobalActionBarState(index)
    return GetGlobalValue("SHOW_MULTI_ACTIONBAR_" .. tostring(index))
end

function ActionBars:IsBottomActionBarShown(frame, optionKey, globalIndex)
    if not frame then return false end
    if frame.IsShown and frame:IsShown() then return true end
    if self:GetOption(optionKey) == true then return true end
    return IsTruthy(self:GetGlobalActionBarState(globalIndex))
end

function ActionBars:GetBottomActionAnchor()
    if self:IsBottomActionBarShown(MultiBarBottomRight, "multiBarTwoShow", 2) then
        return MultiBarBottomRight
    end
    if self:IsBottomActionBarShown(MultiBarBottomLeft, "multiBarOneShow", 1) then
        return MultiBarBottomLeft
    end
    return self.actionBarFrame or self.mainBar
end

function ActionBars:HasShownButton(prefix, maxButtons)
    local i, button
    for i = 1, maxButtons do
        button = GetFrame(prefix .. tostring(i))
        if button and button.IsShown and button:IsShown() then
            return true
        end
    end
    return false
end

function ActionBars:DependentBarHasContent(kind, frame)
    if not frame then return false end
    if IsEditActive() then return true end

    if kind == "pet" then
        if HasPetUI then
            local hasPetUI = HasPetUI()
            if hasPetUI then return true end
        end
        if PetHasActionBar and PetHasActionBar() then return true end
        return self:HasShownButton("PetActionButton", 10)
    elseif kind == "shapeshift" then
        if GetNumShapeshiftForms and GetNumShapeshiftForms() > 0 then return true end
        if self:HasShownButton("StanceButton", 10) then return true end
        return self:HasShownButton("ShapeshiftButton", 10)
    end

    if frame.IsShown then return frame:IsShown() end
    return true
end

function ActionBars:AnchorDependentBar(id, frame, kind, anchor)
    if not frame or not anchor then return anchor end
    if self:HasSavedPosition(id) then return anchor end

    frame:ClearAllPoints()
    frame:SetPoint("BOTTOM", anchor, "TOP", 0, DEPENDENT_BAR_GAP)

    if self:DependentBarHasContent(kind, frame) then
        return frame
    end
    return anchor
end

function ActionBars:GetTotemBar()
    if TTRL.ShamanTotems and TTRL.ShamanTotems.frame then
        return "TTRLShamanTotemBar", TTRL.ShamanTotems.frame
    end
    if TTRL.Totems and TTRL.Totems.frame then
        return "TTRLTotemBar", TTRL.Totems.frame
    end

    local i, name, frame
    for i = 1, table.getn(TOTEM_BAR_CANDIDATES) do
        name = TOTEM_BAR_CANDIDATES[i]
        frame = GetFrame(name)
        if frame then return name, frame end
    end

    return nil, nil
end

function ActionBars:RegisterTotemLayoutFrame(id, frame)
    if not id or not frame or not TTRL.Layout or not TTRL.Layout.RegisterFrame then return end
    self.registeredTotemLayoutFrames = self.registeredTotemLayoutFrames or {}
    if self.registeredTotemLayoutFrames[id] then return end

    TTRL.Layout:RegisterFrame(id, frame, {
        label = "萨满图腾",
        group = "动作条",
    })
    self.registeredTotemLayoutFrames[id] = true
end

function ActionBars:ApplyDependentBarAnchors()
    local anchor = self:GetBottomActionAnchor()
    if not anchor then return end

    anchor = self:AnchorDependentBar("TTRLPetBar", self.petBar, "pet", anchor)
    anchor = self:AnchorDependentBar("TTRLShapeshiftBar", self.shapeshiftBar, "shapeshift", anchor)

    local totemId, totemBar = self:GetTotemBar()
    if totemBar then
        self:RegisterTotemLayoutFrame(totemId, totemBar)
        anchor = self:AnchorDependentBar(totemId, totemBar, "totem", anchor)
    end

    self.dependentStackAnchor = anchor
    if TTRL.CastBars and TTRL.CastBars.ApplyPosition then
        TTRL.CastBars:ApplyPosition()
    end
end

function ActionBars:GetDependentStackAnchor()
    return self.dependentStackAnchor or self:GetBottomActionAnchor()
end

function ActionBars:RefreshBottomActionStack()
    self:LayoutMainBar()
    self:LayoutMultiBars()
    self:LayoutPetAndStance()
    if TTRL.Layout and TTRL.Layout.RefreshOverlays then
        TTRL.Layout:RefreshOverlays()
    end
end

function ActionBars:CreateGryphons()
    if self.gryphonContainer or not self.actionBarFrame then return end

    local container = CreateFrame("Frame", "TTRLGryphonContainer", UIParent)
    container:SetFrameStrata("LOW")
    container:SetFrameLevel(3)
    container:SetAllPoints(self.actionBarFrame)

    self.leftGryphon = container:CreateTexture("TTRLLeftGryphon", "OVERLAY")
    self.rightGryphon = container:CreateTexture("TTRLRightGryphon", "OVERLAY")
    self.gryphonContainer = container
end

function ActionBars:GetGryphonTexture()
    local faction = UnitFactionGroup and UnitFactionGroup("player") or "Alliance"
    local alt = self:GetOption("altGryphon") == true

    if alt then
        if faction == "Alliance" then
            return self.texpath .. "altGyph.tga"
        end
        return self.texpath .. "altWyv.tga"
    end

    if faction == "Alliance" then
        return self.texpath .. "GryphonNew.tga"
    end
    return self.texpath .. "WyvernNew.tga"
end

function ActionBars:ApplyGryphons()
    self:CreateGryphons()
    if not self.leftGryphon or not self.rightGryphon or not self.actionBarFrame then return end

    local shown = self:GetOption("showGryphon") == true
    local scale = Clamp(self:GetOption("gryphonScale") or 1, 0.2, 2)
    local offsetX = tonumber(self:GetOption("gryphonX")) or -48
    local offsetY = tonumber(self:GetOption("gryphonY")) or 10
    local alpha = Clamp(self:GetOption("gryphonAlpha") or 1, 0, 1)
    local texture = self:GetGryphonTexture()
    local flip = self:GetOption("flipGryphon") == true
    local size = 180 * scale

    self.leftGryphon:SetTexture(texture)
    self.rightGryphon:SetTexture(texture)
    self.leftGryphon:SetWidth(size)
    self.leftGryphon:SetHeight(size)
    self.rightGryphon:SetWidth(size)
    self.rightGryphon:SetHeight(size)
    self.leftGryphon:SetAlpha(alpha)
    self.rightGryphon:SetAlpha(alpha)

    self.leftGryphon:ClearAllPoints()
    self.rightGryphon:ClearAllPoints()
    self.leftGryphon:SetPoint("RIGHT", self.actionBarFrame, "LEFT", -offsetX, offsetY)
    self.rightGryphon:SetPoint("LEFT", self.actionBarFrame, "RIGHT", offsetX, offsetY)

    if flip then
        self.leftGryphon:SetTexCoord(1, 0, 0, 1)
        self.rightGryphon:SetTexCoord(0, 1, 0, 1)
    else
        self.leftGryphon:SetTexCoord(0, 1, 0, 1)
        self.rightGryphon:SetTexCoord(1, 0, 0, 1)
    end

    if shown then
        self.leftGryphon:Show()
        self.rightGryphon:Show()
    else
        self.leftGryphon:Hide()
        self.rightGryphon:Hide()
    end
end

function ActionBars:GetLayout(index)
    index = Round(index)
    if index < 1 then index = 1 end
    if index > 6 then index = 6 end
    return self.layouts[index] or self.layouts[1]
end

function ActionBars:LayoutButtonSeries(container, buttonPrefix, maxButtons, grid, spacing, reverse)
    if not container then return end

    local button1 = GetFrame(buttonPrefix .. "1")
    if not button1 then return end

    local buttonSize = button1:GetWidth() or 36
    local total = maxButtons or 12
    local i
    for i = 1, total do
        local sourceIndex = reverse and (total - i + 1) or i
        local button = GetFrame(buttonPrefix .. sourceIndex)
        if button then
            local row = math.floor((i - 1) / grid.cols)
            local col = math.mod(i - 1, grid.cols)
            button:ClearAllPoints()
            button:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", col * (buttonSize + spacing), row * (buttonSize + spacing))
        end
    end

    container:SetWidth(grid.cols * buttonSize + (grid.cols - 1) * spacing)
    container:SetHeight(grid.rows * buttonSize + (grid.rows - 1) * spacing)
end

function ActionBars:LayoutMainBar()
    if not self.mainBar then return end

    self:ApplyMainBarAnchor()

    local spacing = tonumber(self:GetOption("mainBarSpacing")) or 6
    local grid = self:GetLayout(self:GetOption("mainBarGrid") or 1)
    self:LayoutButtonSeries(self.mainBar, "ActionButton", 12, grid, spacing)
    self:LayoutButtonSeries(self.mainBar, "BonusActionButton", 12, grid, spacing)

    if self.actionBarFrame then
        self.actionBarFrame:ClearAllPoints()
        self.actionBarFrame:SetPoint("TOPLEFT", self.mainBar, "TOPLEFT", 0, 0)
        self.actionBarFrame:SetPoint("BOTTOMRIGHT", self.mainBar, "BOTTOMRIGHT", 0, 0)
    end
end

function ActionBars:LayoutMultiBars()
    local oneGrid = self:GetLayout(self:GetOption("multiBarOneGrid") or 1)
    local twoGrid = self:GetLayout(self:GetOption("multiBarTwoGrid") or 1)
    local threeGrid = self:GetLayout(self:GetOption("multiBarThreeGrid") or 6)
    local fourGrid = self:GetLayout(self:GetOption("multiBarFourGrid") or 6)

    if MultiBarBottomLeft then
        if not self:HasSavedPosition("MultiBarBottomLeft") then
            MultiBarBottomLeft:ClearAllPoints()
            MultiBarBottomLeft:SetPoint("BOTTOM", self.actionBarFrame or self.mainBar or UIParent, "TOP", 0, 12)
        end
        MultiBarBottomLeft:SetFrameStrata("LOW")
        MultiBarBottomLeft:SetFrameLevel(1)
        if MultiBarBottomLeft.SetClampedToScreen then MultiBarBottomLeft:SetClampedToScreen(true) end
        self:LayoutButtonSeries(MultiBarBottomLeft, "MultiBarBottomLeftButton", 12, oneGrid, tonumber(self:GetOption("multiBarOneSpacing")) or 6)
    end

    if MultiBarBottomRight then
        if not self:HasSavedPosition("MultiBarBottomRight") then
            local bottomRightAnchor = self.actionBarFrame or self.mainBar or UIParent
            local bottomRightGap = 12
            if self:IsBottomActionBarShown(MultiBarBottomLeft, "multiBarOneShow", 1) then
                bottomRightAnchor = MultiBarBottomLeft
                bottomRightGap = 10
            end
            MultiBarBottomRight:ClearAllPoints()
            MultiBarBottomRight:SetPoint("BOTTOM", bottomRightAnchor, "TOP", 0, bottomRightGap)
        end
        MultiBarBottomRight:SetFrameStrata("LOW")
        MultiBarBottomRight:SetFrameLevel(1)
        if MultiBarBottomRight.SetClampedToScreen then MultiBarBottomRight:SetClampedToScreen(true) end
        self:LayoutButtonSeries(MultiBarBottomRight, "MultiBarBottomRightButton", 12, twoGrid, tonumber(self:GetOption("multiBarTwoSpacing")) or 6)
    end

    if MultiBarRight then
        if not self:HasSavedPosition("MultiBarRight") then
            MultiBarRight:ClearAllPoints()
            MultiBarRight:SetPoint("RIGHT", UIParent, "RIGHT", -15, -50)
        end
        MultiBarRight:SetFrameStrata("LOW")
        MultiBarRight:SetFrameLevel(1)
        if MultiBarRight.SetClampedToScreen then MultiBarRight:SetClampedToScreen(true) end
        self:LayoutButtonSeries(MultiBarRight, "MultiBarRightButton", 12, fourGrid, tonumber(self:GetOption("multiBarFourSpacing")) or 6, true)
    end

    if MultiBarLeft then
        if not self:HasSavedPosition("MultiBarLeft") then
            MultiBarLeft:ClearAllPoints()
            MultiBarLeft:SetPoint("RIGHT", MultiBarRight or UIParent, "LEFT", -8, 0)
        end
        MultiBarLeft:SetFrameStrata("LOW")
        MultiBarLeft:SetFrameLevel(1)
        if MultiBarLeft.SetClampedToScreen then MultiBarLeft:SetClampedToScreen(true) end
        self:LayoutButtonSeries(MultiBarLeft, "MultiBarLeftButton", 12, threeGrid, tonumber(self:GetOption("multiBarThreeSpacing")) or 6, true)
    end
end

function ActionBars:ApplyPagingPosition()
    if not self.pagingContainer or not ActionButton1 or not ActionButton12 then return end
    if self:HasSavedPosition("TTRLPagingContainer") then return end

    local offset = tonumber(self:GetOption("pagingX")) or 15
    self.pagingContainer:ClearAllPoints()
    if self:GetOption("pagingSwap") == true then
        self.pagingContainer:SetPoint("RIGHT", ActionButton1, "LEFT", -offset, -1)
    else
        self.pagingContainer:SetPoint("LEFT", ActionButton12, "RIGHT", offset, -1)
    end
end

function ActionBars:LayoutPetAndStance()
    if self.petBar then
        self:LayoutButtonSeries(self.petBar, "PetActionButton", 10, { rows = 1, cols = 10 }, tonumber(self:GetOption("petbarSpacing")) or 6)
    end

    if self.shapeshiftBar then
        self:LayoutButtonSeries(self.shapeshiftBar, "ShapeshiftButton", 10, { rows = 1, cols = 10 }, tonumber(self:GetOption("shapeshiftSpacing")) or 6)
        self:LayoutButtonSeries(self.shapeshiftBar, "StanceButton", 10, { rows = 1, cols = 10 }, tonumber(self:GetOption("shapeshiftSpacing")) or 6)
        self:HideStanceBarBackgrounds()
    end

    self:ApplyDependentBarAnchors()
end

function ActionBars:SetFrameShown(frame, shown)
    if not frame then return end
    if shown then frame:Show() else frame:Hide() end
end

function ActionBars:ApplyShowStates()
    self:SetGlobalActionBarState(1, self:GetOption("multiBarOneShow") == true)
    self:SetGlobalActionBarState(2, self:GetOption("multiBarTwoShow") == true)
    self:SetGlobalActionBarState(3, self:GetOption("multiBarFourShow") == true)
    self:SetGlobalActionBarState(4, self:GetOption("multiBarThreeShow") == true)

    self:SetFrameShown(MultiBarBottomLeft, self:GetOption("multiBarOneShow") == true)
    self:SetFrameShown(MultiBarBottomRight, self:GetOption("multiBarTwoShow") == true)
    self:SetFrameShown(MultiBarLeft, self:GetOption("multiBarThreeShow") == true)
    self:SetFrameShown(MultiBarRight, self:GetOption("multiBarFourShow") == true)

    if self.pagingContainer then
        local shown = self:GetOption("pagingShow") == true
        self:SetFrameShown(self.pagingContainer, shown)
        self:SetFrameShown(ActionBarUpButton, shown)
        self:SetFrameShown(ActionBarDownButton, shown)
        self:SetFrameShown(MainMenuBarPageNumber, shown)
    end
end

function ActionBars:ApplyScaleAlpha()
    local mainScale = Clamp(self:GetOption("mainBarScale") or 1, 0.2, 2)
    local mainAlpha = Clamp(self:GetOption("mainBarAlpha") or 1, 0, 1)
    if self.mainBar then
        self.mainBar:SetScale(mainScale)
        self.mainBar:SetAlpha(mainAlpha)
    end
    if self.actionBarFrame then
        self.actionBarFrame:SetScale(mainScale)
        self.actionBarFrame:SetAlpha(mainAlpha)
    end

    if MultiBarBottomLeft then
        MultiBarBottomLeft:SetScale(Clamp(self:GetOption("multiBarOneScale") or 1, 0.2, 2))
        MultiBarBottomLeft:SetAlpha(Clamp(self:GetOption("multiBarOneAlpha") or 1, 0, 1))
    end
    if MultiBarBottomRight then
        MultiBarBottomRight:SetScale(Clamp(self:GetOption("multiBarTwoScale") or 1, 0.2, 2))
        MultiBarBottomRight:SetAlpha(Clamp(self:GetOption("multiBarTwoAlpha") or 1, 0, 1))
    end
    if MultiBarLeft then
        MultiBarLeft:SetScale(Clamp(self:GetOption("multiBarThreeScale") or 0.8, 0.2, 2))
        MultiBarLeft:SetAlpha(Clamp(self:GetOption("multiBarThreeAlpha") or 1, 0, 1))
    end
    if MultiBarRight then
        MultiBarRight:SetScale(Clamp(self:GetOption("multiBarFourScale") or 0.8, 0.2, 2))
        MultiBarRight:SetAlpha(Clamp(self:GetOption("multiBarFourAlpha") or 1, 0, 1))
    end
    if self.petBar then
        self.petBar:SetScale(Clamp(self:GetOption("petbarScale") or 0.8, 0.2, 2))
        self.petBar:SetAlpha(Clamp(self:GetOption("petbarAlpha") or 1, 0, 1))
    end
    if self.shapeshiftBar then
        self.shapeshiftBar:SetScale(Clamp(self:GetOption("shapeshiftScale") or 0.8, 0.2, 2))
        self.shapeshiftBar:SetAlpha(Clamp(self:GetOption("shapeshiftAlpha") or 1, 0, 1))
    end
    if self.pagingContainer then
        self.pagingContainer:SetScale(Clamp(self:GetOption("pagingScale") or 0.9, 0.2, 2))
    end
end

function ActionBars:ApplyColors()
    local color = self:GetOption("barsColor") or { 1, 1, 1 }
    local intensity = Clamp(self:GetOption("barsDarkMode") or 0, 0, 1)
    local r = (color[1] or 1) * (1 - intensity)
    local g = (color[2] or 1) * (1 - intensity)
    local b = (color[3] or 1) * (1 - intensity)
    local i, tex, button

    local textures = {
        self.actionBarBGleft,
        self.actionBarBGright,
        self.leftGryphon,
        self.rightGryphon,
    }
    for i = 1, table.getn(textures) do
        tex = textures[i]
        if tex then tex:SetVertexColor(r, g, b) end
    end

    for i = 1, 12 do
        tex = GetFrame("TTRLActionButtonBorder" .. i)
        if tex then tex:SetVertexColor(r, g, b) end
    end

    self:ForEachButton(function(_, eachButton)
        button = eachButton
        if button.TTRLBorderOverlay then
            button.TTRLBorderOverlay:SetVertexColor(r, g, b)
        end
    end)
end

function ActionBars:ApplyMainBarBackground()
    if not self.actionBarBGleft or not self.actionBarBGright then return end

    local show = self:GetOption("mainBarBG") == true and Round(self:GetOption("mainBarGrid") or 1) == 1
    if show then
        self.actionBarBGleft:Show()
        self.actionBarBGright:Show()
    else
        self.actionBarBGleft:Hide()
        self.actionBarBGright:Hide()
    end
end

function ActionBars:UpdateHotkeys()
    local typeIndex, info, i, button, text, key
    for typeIndex = 1, table.getn(self.buttonTypes) do
        info = self.buttonTypes[typeIndex]
        for i = 1, info.max do
            button = GetFrame(info.prefix .. i)
            if button and button.TTRLKeybindText then
                key = GetBindingKey and GetBindingKey(info.command .. i)
                button.TTRLKeybindText:SetText(ShortKey(key))
                text = GetFrame(button:GetName() .. "HotKey")
                if text then text:Hide() end
            end
        end
    end
end

function ActionBars:CreateTextOverlays()
    local font = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    local hotkeySize = 10 * Clamp(self:GetOption("hotkeyScale") or 1.4, 0.5, 2)
    local macroSize = 9 * Clamp(self:GetOption("macroScale") or 1.3, 0.5, 2)
    local hotkeyColor = self:GetOption("hotkeyColor") or { 1, 0.82, 0 }
    local macroColor = self:GetOption("macroColor") or { 1, 1, 1 }
    local hotkeyX = tonumber(self:GetOption("hotkeyX")) or 0
    local hotkeyY = tonumber(self:GetOption("hotkeyY")) or -2
    local macroX = tonumber(self:GetOption("macroX")) or 0
    local macroY = tonumber(self:GetOption("macroY")) or 2

    self:ForEachButton(function(_, button)
        local hotkey = GetFrame(button:GetName() .. "HotKey")
        if hotkey then hotkey:Hide() end

        if not button.TTRLKeybindText then
            button.TTRLKeybindText = button:CreateFontString(button:GetName() .. "TTRLKeybindText", "OVERLAY")
        end
        button.TTRLKeybindText:ClearAllPoints()
        button.TTRLKeybindText:SetPoint("BOTTOM", button, "BOTTOM", hotkeyX, hotkeyY)
        button.TTRLKeybindText:SetFont(font, hotkeySize, "OUTLINE")
        button.TTRLKeybindText:SetTextColor(hotkeyColor[1] or 1, hotkeyColor[2] or 0.82, hotkeyColor[3] or 0)
        if self:GetOption("hotkeyShow") == true then button.TTRLKeybindText:Show() else button.TTRLKeybindText:Hide() end

        local macroName = GetFrame(button:GetName() .. "Name")
        if macroName then
            macroName:ClearAllPoints()
            macroName:SetPoint("TOP", button, "TOP", macroX, macroY)
            macroName:SetFont(font, macroSize, "OUTLINE")
            macroName:SetTextColor(macroColor[1] or 1, macroColor[2] or 1, macroColor[3] or 1)
            if self:GetOption("macroShow") == true then macroName:Show() else macroName:Hide() end
        end
    end)

    self:UpdateHotkeys()
end

function ActionBars:CooldownNumbersEnabled()
    local value = self:GetOption("cooldownNumbers")
    return value ~= false
end

function ActionBars:GetButtonActionSlot(button, info)
    if not button then return nil end
    if info and (info.prefix == "PetActionButton" or info.prefix == "ShapeshiftButton" or info.prefix == "StanceButton") then return nil end

    local action = GetPagedActionID(button)
    if not action and button.action then action = tonumber(button.action) end
    if (not action or action <= 0) and button.GetID then action = tonumber(button:GetID()) end

    if action and action > 0 then return action end
    return nil
end

function ActionBars:IsActionBarCooldown(cooldown)
    if not cooldown or not cooldown.GetParent then return nil end

    local parent = cooldown:GetParent()
    if not parent or not parent.GetName then return nil end

    local name = parent:GetName()
    if not name then return nil end

    local typeIndex, info
    for typeIndex = 1, table.getn(self.buttonTypes) do
        info = self.buttonTypes[typeIndex]
        if string.find(name, "^" .. info.prefix .. "%d+$") then
            return true
        end
    end

    return nil
end

function ActionBars:FormatCooldownText(remaining)
    if remaining >= 86400 then
        return math.ceil(remaining / 86400) .. "d"
    elseif remaining >= 3600 then
        return math.ceil(remaining / 3600) .. "h"
    elseif remaining >= 60 then
        return math.ceil(remaining / 60) .. "m"
    end

    return tostring(math.ceil(remaining))
end

function ActionBars:CooldownRemaining(start, duration)
    if not start or not duration then return 0 end

    local now = GetTime and GetTime() or 0
    if start <= now then
        return duration - (now - start)
    end

    if time then
        local realTime = time()
        local startupTime = realTime - now
        local cooldownTime = 4294967.296 - start
        local cooldownStart = startupTime - cooldownTime
        return cooldownStart + duration - realTime
    end

    return 0
end

function ActionBars:EnsureCooldownTicker()
    if self.cooldownTicker then return end

    self.cooldownTicker = CreateFrame("Frame", "TTRLCooldownNumbersTicker", UIParent)
    self.cooldownTicker.elapsed = 0
    self.cooldownTicker:SetScript("OnUpdate", function()
        this.elapsed = (this.elapsed or 0) + arg1
        if this.elapsed < 0.1 then return end
        this.elapsed = 0
        TTRL.ActionBars:UpdateCooldownTexts()
    end)
end

function ActionBars:CreateCooldownText(cooldown)
    if cooldown.TTRLCooldownText and cooldown.TTRLCooldownText.text then
        return cooldown.TTRLCooldownText
    end

    local parent = cooldown:GetParent()
    if not parent then return nil end

    local holder = CreateFrame("Frame", nil, cooldown)
    holder:SetAllPoints(cooldown)
    holder:SetFrameLevel((parent:GetFrameLevel() or 1) + 8)

    local size = parent:GetHeight() or 36
    size = math.floor(size * 0.68)
    if size < 16 then size = 16 end
    if size > 24 then size = 24 end

    holder.text = holder:CreateFontString(nil, "OVERLAY")
    holder.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "OUTLINE")
    holder.text:SetPoint("CENTER", holder, "CENTER", 0, 0)
    holder.text:SetTextColor(1, 0.82, 0)
    if holder.text.SetShadowColor then holder.text:SetShadowColor(0, 0, 0, 1) end
    if holder.text.SetShadowOffset then holder.text:SetShadowOffset(1, -1) end
    holder:Hide()

    cooldown.TTRLCooldownText = holder
    table.insert(self.cooldownTexts, holder)
    return holder
end

function ActionBars:UpdateCooldownText(holder)
    if not holder then return nil end

    local remaining = self:CooldownRemaining(holder.start, holder.duration)
    if remaining and remaining > 0 and self:CooldownNumbersEnabled() then
        holder.text:SetText(self:FormatCooldownText(remaining))
        if remaining <= 5 then
            holder.text:SetTextColor(1, 0.2, 0.15)
        elseif remaining <= 60 then
            holder.text:SetTextColor(1, 0.82, 0)
        else
            holder.text:SetTextColor(0.85, 0.9, 1)
        end
        holder:Show()
        return true
    end

    holder:Hide()
    return nil
end

function ActionBars:UpdateCooldownTexts()
    local i
    for i = 1, table.getn(self.cooldownTexts) do
        self:UpdateCooldownText(self.cooldownTexts[i])
    end
end

function ActionBars:ApplyCooldownText(cooldown, start, duration, enable)
    if not self:IsActionBarCooldown(cooldown) then return end

    if not self:CooldownNumbersEnabled() or not duration or duration < 2 or not start or start <= 0 or (enable and enable <= 0) then
        if cooldown and cooldown.TTRLCooldownText then
            cooldown.TTRLCooldownText:Hide()
        end
        return
    end

    self:EnsureCooldownTicker()

    local holder = self:CreateCooldownText(cooldown)
    if not holder then return end

    holder.start = start
    holder.duration = duration
    self:UpdateCooldownText(holder)
end

function ActionBars:GetButtonCooldown(button, info, index)
    if info.prefix == "PetActionButton" then
        if GetPetActionCooldown then return GetPetActionCooldown(index) end
        return 0, 0, 0
    elseif info.prefix == "ShapeshiftButton" or info.prefix == "StanceButton" then
        if GetShapeshiftFormCooldown then return GetShapeshiftFormCooldown(index) end
        return 0, 0, 0
    end

    local action = self:GetButtonActionSlot(button, info)

    if action and GetActionCooldown then
        return GetActionCooldown(action)
    end

    return 0, 0, 0
end

function ActionBars:RefreshActionCooldowns()
    local typeIndex, info, i, button, cooldown, start, duration, enable
    for typeIndex = 1, table.getn(self.buttonTypes) do
        info = self.buttonTypes[typeIndex]
        for i = 1, info.max do
            button = GetFrame(info.prefix .. i)
            if button then
                cooldown = GetFrame(button:GetName() .. "Cooldown")
                if cooldown then
                    start, duration, enable = self:GetButtonCooldown(button, info, i)
                    self:ApplyCooldownText(cooldown, start, duration, enable)
                end
            end
        end
    end
end

function ActionBars:InstallCooldownHook()
    if self.cooldownHooked then
        self:RefreshActionCooldowns()
        return
    end

    self.cooldownHooked = true
    if CooldownFrame_SetTimer then
        self.oldCooldownFrameSetTimer = CooldownFrame_SetTimer
        CooldownFrame_SetTimer = function(cooldown, start, duration, enable)
            TTRL.ActionBars.oldCooldownFrameSetTimer(cooldown, start, duration, enable)
            TTRL.ActionBars:ApplyCooldownText(cooldown, start, duration, enable)
        end
    end

    self:RefreshActionCooldowns()
end

function ActionBars:CreateRangeIndicator(button)
    if button.TTRLRangeIndicator and button.TTRLRangeIndicator.TTRLModernTint then return end
    if button.TTRLRangeIndicator then
        button.TTRLRangeIndicator:Hide()
        button.TTRLRangeIndicator = nil
    end

    local icon = GetButtonIcon(button) or button
    local indicator = button:CreateTexture(nil, "OVERLAY")
    indicator:SetTexture("Interface\\Tooltips\\UI-Tooltip-Background")
    indicator:SetPoint("TOPLEFT", icon, "TOPLEFT", 0, 0)
    indicator:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 0, 0)
    indicator:SetVertexColor(0.85, 0, 0, 0.55)
    if indicator.SetBlendMode then indicator:SetBlendMode("BLEND") end
    indicator.TTRLModernTint = true
    indicator:Hide()
    button.TTRLRangeIndicator = indicator
end

function ActionBars:CheckButtonRange(button, info)
    if not button or not button.IsVisible or not button:IsVisible() then return true end
    if not UnitExists or not UnitExists("target") then return true end

    local slot = self:GetButtonActionSlot(button, info)
    if not slot or slot == 0 or not IsActionInRange then return true end
    if ActionHasRange and ActionHasRange(slot) ~= 1 then return true end

    return IsActionInRange(slot) ~= 0
end

function ActionBars:UpdateRangeIndicator(button, info)
    if self:GetOption("rangeIndicator") ~= true then
        if button.TTRLRangeIndicator then button.TTRLRangeIndicator:Hide() end
        return
    end

    self:CreateRangeIndicator(button)
    if not button.TTRLRangeIndicator then return end

    local alpha = Clamp(self:GetOption("rangeIndicatorAlpha") or 0.5, 0, 1)
    if alpha < 0.4 then alpha = 0.4 end
    if self:GetOption("rangeIndicatorDark") == true then
        button.TTRLRangeIndicator:SetVertexColor(0, 0, 0, alpha)
    else
        button.TTRLRangeIndicator:SetVertexColor(0.85, 0, 0, alpha)
    end

    if self:CheckButtonRange(button, info) then
        button.TTRLRangeIndicator:Hide()
    else
        button.TTRLRangeIndicator:SetAlpha(1)
        button.TTRLRangeIndicator:Show()
    end
end

function ActionBars:UpdateRangeIndicators()
    self:ForEachButton(function(_, button, info)
        if info.prefix ~= "PetActionButton" and info.prefix ~= "ShapeshiftButton" and info.prefix ~= "StanceButton" then
            self:UpdateRangeIndicator(button, info)
        end
    end)
end

function ActionBars:RegisterLayoutFrames()
    if not TTRL.Layout or not TTRL.Layout.RegisterFrame then return end

    TTRL.Layout:RegisterFrame("TTRLMainBar", self.mainBar, { label = "主动作条", group = "动作条" })
    TTRL.Layout:RegisterFrame("MultiBarBottomLeft", MultiBarBottomLeft, { label = "左下动作条", group = "动作条" })
    TTRL.Layout:RegisterFrame("MultiBarBottomRight", MultiBarBottomRight, { label = "右下动作条", group = "动作条" })
    TTRL.Layout:RegisterFrame("MultiBarLeft", MultiBarLeft, { label = "左侧动作条", group = "动作条" })
    TTRL.Layout:RegisterFrame("MultiBarRight", MultiBarRight, { label = "右侧动作条", group = "动作条" })
    TTRL.Layout:RegisterFrame("TTRLPetBar", self.petBar, { label = "宠物动作条", group = "动作条" })
    TTRL.Layout:RegisterFrame("TTRLShapeshiftBar", self.shapeshiftBar, { label = "姿态动作条", group = "动作条" })
    TTRL.Layout:RegisterFrame("TTRLPagingContainer", self.pagingContainer, { label = "动作条翻页", group = "动作条" })
end

function ActionBars:Apply()
    self:LayoutMainBar()
    self:ApplyShowStates()
    self:LayoutMultiBars()
    self:LayoutPetAndStance()
    self:HideStanceBarBackgrounds()
    self:ApplyScaleAlpha()
    self:ApplyPagingPosition()
    self:ApplyMainBarBackground()
    self:ApplyGryphons()
    self:ApplyColors()
    self:CreateTextOverlays()
    self:RefreshActionCooldowns()
    self:UpdateRangeIndicators()

    if TTRL.Layout and TTRL.Layout.RefreshOverlays then
        TTRL.Layout:RefreshOverlays()
    end
end

function ActionBars:InstallNativeActionBarHooks()
    if self.nativeActionBarHooksInstalled or not MultiActionBar_Update then return end
    self.nativeActionBarHooksInstalled = true

    self.oldMultiActionBarUpdate = MultiActionBar_Update
    MultiActionBar_Update = function(a1, a2, a3, a4, a5)
        local result = TTRL.ActionBars.oldMultiActionBarUpdate(a1, a2, a3, a4, a5)
        TTRL.ActionBars:RefreshBottomActionStack()
        return result
    end
end

function ActionBars:InstallEvents()
    if self.eventFrame then return end

    local frame = CreateFrame("Frame", "TTRLActionBarsEventFrame")
    frame:RegisterEvent("UPDATE_BINDINGS")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("ACTIONBAR_UPDATE_USABLE")
    frame:RegisterEvent("ACTIONBAR_UPDATE_COOLDOWN")
    frame:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
    frame:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
    frame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    frame:RegisterEvent("PET_BAR_UPDATE_COOLDOWN")
    frame:RegisterEvent("PET_BAR_UPDATE")
    frame:RegisterEvent("UPDATE_SHAPESHIFT_COOLDOWN")
    frame:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
    frame:RegisterEvent("PLAYER_TARGET_CHANGED")
    frame:SetScript("OnEvent", function()
        if event == "UPDATE_BINDINGS" then
            TTRL.ActionBars:UpdateHotkeys()
        elseif event == "PLAYER_TARGET_CHANGED" then
            TTRL.ActionBars:UpdateRangeIndicators()
        elseif event == "PET_BAR_UPDATE" or event == "UPDATE_SHAPESHIFT_FORMS" then
            TTRL.ActionBars:HideStanceBarBackgrounds()
            TTRL.ActionBars:RefreshActionCooldowns()
            TTRL.ActionBars:UpdateRangeIndicators()
            TTRL.ActionBars:RefreshBottomActionStack()
        else
            TTRL.ActionBars:HideStanceBarBackgrounds()
            TTRL.ActionBars:RefreshActionCooldowns()
            TTRL.ActionBars:UpdateRangeIndicators()
        end
    end)
    frame:SetScript("OnUpdate", function()
        this.rangeElapsed = (this.rangeElapsed or 0) + arg1
        this.stanceBackgroundElapsed = (this.stanceBackgroundElapsed or 0) + arg1

        if this.rangeElapsed >= 0.15 then
            this.rangeElapsed = 0
            TTRL.ActionBars:UpdateRangeIndicators()
        end

        if this.stanceBackgroundElapsed >= 0.5 then
            this.stanceBackgroundElapsed = 0
            TTRL.ActionBars:HideStanceBarBackgrounds()
        end
    end)

    self.eventFrame = frame
end

function ActionBars:Init()
    self:HideBlizzard()
    self:CreateMainBar()
    self:CreatePetBar()
    self:CreateShapeshiftBar()
    self:CreatePagingButtons()
    self:CreateMainBarBackground()
    self:CreateButtonTextures()
    self:InstallCooldownHook()
    self:InstallNativeActionBarHooks()
    self:InstallEvents()
    self:RegisterLayoutFrames()
    self:Apply()

    TTRL:RegisterMessage("TTRL_OPTION_CHANGED", function(moduleName)
        if moduleName == "ActionBars" then
            TTRL.ActionBars:Apply()
        end
    end)

    TTRL:RegisterMessage("TTRL_PROFILE_CHANGED", function()
        TTRL.ActionBars:Apply()
    end)
end

TTRL:NewDefaults("ActionBars", {
    enabled = true,
    mainBarBG = true,
    mainBarScale = 1,
    mainBarSpacing = 6,
    mainBarAlpha = 1,
    mainBarGrid = 1,
    multiBarOneShow = false,
    multiBarOneScale = 1,
    multiBarOneSpacing = 6,
    multiBarOneAlpha = 1,
    multiBarOneGrid = 1,
    multiBarTwoShow = false,
    multiBarTwoScale = 1,
    multiBarTwoSpacing = 6,
    multiBarTwoAlpha = 1,
    multiBarTwoGrid = 1,
    multiBarThreeShow = false,
    multiBarThreeScale = 0.8,
    multiBarThreeSpacing = 6,
    multiBarThreeAlpha = 1,
    multiBarThreeGrid = 6,
    multiBarFourShow = true,
    multiBarFourScale = 0.8,
    multiBarFourSpacing = 6,
    multiBarFourAlpha = 1,
    multiBarFourGrid = 6,
    showGryphon = true,
    altGryphon = false,
    flipGryphon = false,
    gryphonScale = 1,
    gryphonX = -48,
    gryphonY = 10,
    gryphonAlpha = 1,
    barsDarkMode = 0,
    barsColor = { 1, 1, 1 },
    pagingShow = true,
    pagingSwap = false,
    pagingX = 15,
    pagingScale = 0.9,
    hotkeyShow = true,
    hotkeyScale = 1.4,
    hotkeyX = 0,
    hotkeyY = -2,
    hotkeyColor = { 1, 0.82, 0 },
    macroShow = true,
    macroScale = 1.3,
    macroX = 0,
    macroY = 2,
    macroColor = { 1, 1, 1 },
    cooldownNumbers = true,
    rangeIndicator = true,
    rangeIndicatorDark = false,
    rangeIndicatorSimple = false,
    rangeIndicatorAlpha = 0.5,
    petbarScale = 0.8,
    petbarSpacing = 6,
    petbarAlpha = 1,
    shapeshiftScale = 0.8,
    shapeshiftSpacing = 6,
    shapeshiftAlpha = 1,
})

TTRL:NewModule("ActionBars", 36, function()
    TTRL.ActionBars:Init()
end)
