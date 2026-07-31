TTRL.Options = TTRL.Options or {}

local Options = TTRL.Options
local FIXED_INTERFACE_SCALE = 0.8
local INTERFACE_TAB_GAP_X = 3
local INTERFACE_TAB_INACTIVE_Y = -1
local INTERFACE_TAB_SELECTED_Y = 1
local INTERFACE_TAB_ACTIVE_TEXTURE = "Interface\\OptionsFrame\\OptionsFrameTab-Active"
local INTERFACE_GROUP_TOP_Y = -8
local INTERFACE_GROUP_GAP_X = 30
local INTERFACE_GROUP_GAP_Y = 20
local INTERFACE_GROUP_FULL_WIDTH = 960
local INTERFACE_GROUP_NARROW_WIDTH = 300
local INTERFACE_GROUP_CHECK_START_X = 10
local INTERFACE_GROUP_CHECK_START_Y = -8
local INTERFACE_GROUP_ROW_HEIGHT = 28
local INTERFACE_GROUP_MIN_HEIGHT = 70
local INTERFACE_GROUP_CHECK_HEIGHT = 24
local INTERFACE_GROUP_BOTTOM_PAD = 10
local PROTECTED_NATIVE_DEFAULTS_VERSION = 5

local BUFF_DURATION_CHECK_TEXTS = {
    "增益持续时间",
    "增益效果持续时间",
    "显示增益持续时间",
    "显示增益效果持续时间",
    "Buff Duration",
    "Buff Durations",
    "Show Buff Duration",
    "Show Buff Durations",
}

local STATUS_TEXT_CHECK_TEXTS = {
    "状态栏数值",
    "状态条数值",
    "状态栏文字",
    "显示状态栏数值",
    "Status Bar Text",
    "Status Text",
    "Show Status Text",
}

local NPC_NAME_CHECK_TEXTS = {
    "NPC 姓名",
    "NPC姓名",
    "NPC 名字",
    "NPC名字",
    "NPC Names",
    "NPC Name",
}

local TUTORIAL_CHECK_TEXTS = {
    "显示教程",
    "显示游戏教程",
    "开启教程",
    "教程",
    "Display Tutorials",
    "Show Tutorials",
    "Tutorials",
}

local optionRows = {
    { module = "ActionBars", key = "cooldownNumbers", label = "动作条冷却数字" },
    { module = "ActionBars", key = "rangeIndicator", label = "动作条距离提示" },
    { module = "ActionBars", key = "showXPBar", label = "显示经验条" },
    { module = "ActionBars", key = "showRepBar", label = "显示声望条" },
    { module = "Minimap", key = "showCoords", label = "小地图显示坐标" },
    { module = "Minimap", key = "showClock", label = "小地图显示时钟" },
    { module = "Minimap", key = "mouseWheelZoom", label = "小地图滚轮缩放" },
    { module = "Minimap", key = "showZoom", label = "小地图缩放按钮" },
    { module = "Minimap", key = "collectButtons", label = "小地图按钮收纳" },
    { module = "EditMode", key = "showGrid", label = "编辑模式网格" },
    { module = "EditMode", key = "snapToGrid", label = "编辑模式网格吸附" },
    { module = "WorldMap", key = "revealUnexplored", label = "显示地图未探索区域" },
    { module = "Automation", key = "autoSellJunk", label = "自动出售杂物" },
    { module = "Automation", key = "autoRepair", label = "自动修理" },
    { module = "Automation", key = "autoLoot", label = "自动拾取" },
    { module = "Chat", key = "dockCombatLog", label = "战斗日志并入聊天页签" },
    { module = "Chat", key = "chatLinks", label = "聊天链接增强" },
    { module = "Chat", key = "classColors", label = "聊天玩家职业着色" },
    { module = "Chat", key = "compactChannels", label = "简化频道名称" },
    { module = "Chat", key = "copyHistory", label = "聊天复制增强" },
    { module = "Chat", key = "mouseWheel", label = "聊天滚轮滚动" },
    { module = "Chat", key = "stickyChannels", label = "聊天频道粘滞" },
    { module = "Chat", key = "quickBar", label = "聊天快捷栏" },
    { module = "Social", key = "modernFrames", label = "好友/公会现代底色" },
    { module = "Social", key = "friendsClassColors", label = "好友列表职业着色" },
    { module = "Social", key = "guildClassColors", label = "公会列表职业着色" },
    { module = "Social", key = "whoClassColors", label = "查询列表职业着色" },
}

local optionGroups = {
    { title = "动作条", rows = { 1, 2, 3, 4 }, fullWidth = true, columns = 2 },
    { title = "小地图", rows = { 5, 6, 7, 8, 9 }, column = 1 },
    { title = "编辑模式", rows = { 10, 11 }, column = 2 },
    { title = "世界地图", rows = { 12 }, column = 2 },
    { title = "自动化", rows = { 13, 14, 15 }, column = 3 },
    { title = "聊天", rows = { 16, 17, 18, 19, 20, 21, 22, 27 }, column = 3 },
    { title = "好友/公会", rows = { 23, 24, 25, 26 }, column = 2 },
}

local function IsEnabledValue(value)
    if value == true or value == 1 then return true end
    value = tostring(value or "")
    return value == "1" or value == "true"
end

function Options:SetCVarBool(name, enabled)
    if not name or not SetCVar then return false end

    local ok = pcall(SetCVar, name, enabled and "1" or "0")
    return ok == true
end

function Options:GetCVarBool(name)
    if not name or not GetCVar then return nil end

    local ok, value = pcall(GetCVar, name)
    if not ok or value == nil then return nil end
    return IsEnabledValue(value)
end

function Options:SetProfileBoolSilently(moduleName, key, value)
    if not TTRL.Profile or not TTRL.Profile.GetCurrent then return end

    local profile = TTRL.Profile:GetCurrent()
    profile.modules = profile.modules or {}
    profile.modules[moduleName] = profile.modules[moduleName] or {}
    profile.modules[moduleName][key] = value == true
end

function Options:GetFrameText(frame)
    if not frame then return nil end
    if frame.GetText then
        local text = frame:GetText()
        if text and text ~= "" then return text end
    end

    if frame.GetName then
        local name = frame:GetName()
        local textFrame = name and getglobal(name .. "Text")
        if textFrame and textFrame.GetText then
            return textFrame:GetText()
        end
    end

    return nil
end

function Options:FindInterfaceCheckboxByText(texts)
    local frame = self:GetInterfaceOptionsFrame()
    if not frame or not frame.GetChildren then return nil end

    local function findInFrame(parent, depth)
        if not parent or not parent.GetChildren or depth > 5 then return nil end

        local children = { parent:GetChildren() }
        local i, child, text, _, wanted, found
        for i = 1, table.getn(children) do
            child = children[i]
            if child and child.GetChecked and child.SetChecked then
                text = TTRL.Options:GetFrameText(child)
                if text then
                    for _, wanted in pairs(texts) do
                        if wanted and string.find(text, wanted, 1, true) then
                            return child
                        end
                    end
                end
            end

            found = findInFrame(child, depth + 1)
            if found then return found end
        end

        return nil
    end

    return findInFrame(frame, 0)
end

function Options:SetNativeCheckboxChecked(texts, enabled)
    local check = self:FindInterfaceCheckboxByText(texts)
    if check and check.SetChecked then
        check:SetChecked(enabled and 1 or nil)
    end
end

function Options:HookNativeCheckboxByText(texts, marker, callback)
    local check = self:FindInterfaceCheckboxByText(texts)
    if not check or not check.GetScript or not check.SetScript or check[marker] then return end

    check[marker] = true
    check[marker .. "OldOnClick"] = check:GetScript("OnClick")
    check:SetScript("OnClick", function()
        local oldOnClick = this and this[marker .. "OldOnClick"]
        if oldOnClick then oldOnClick() end
        if callback then callback(this) end
    end)
end

function Options:RefreshStatusTextConsumers()
    if TTRL.UnitFrames and TTRL.UnitFrames.RefreshStatusTextVisibility then
        TTRL.UnitFrames:RefreshStatusTextVisibility()
    elseif TTRL.UnitFrames and TTRL.UnitFrames.UpdateAll then
        TTRL.UnitFrames:UpdateAll()
    end

    if TTRL.ActionBarExtras and TTRL.ActionBarExtras.RefreshStatusTextVisibility then
        TTRL.ActionBarExtras:RefreshStatusTextVisibility()
    elseif TTRL.ActionBarExtras and TTRL.ActionBarExtras.Apply then
        TTRL.ActionBarExtras:Apply()
    end
end

function Options:RefreshNPCNameConsumers()
    if TTRL.UnitFrames and TTRL.UnitFrames.UpdateAll then
        TTRL.UnitFrames:UpdateAll()
    end
    if TTRL.UnitFrames and TTRL.UnitFrames.RefreshTargetOfTarget then
        TTRL.UnitFrames:RefreshTargetOfTarget()
    end

    local function refreshFrame(frameName, funcName)
        local frame = getglobal and getglobal(frameName) or nil
        local func = getglobal and getglobal(funcName) or nil
        if not frame or type(func) ~= "function" then return end

        local oldThis = this
        this = frame
        pcall(func)
        this = oldThis
    end

    refreshFrame("TargetFrame", "TargetFrame_Update")
    refreshFrame("PetFrame", "PetFrame_Update")
end

function Options:IsStatusTextEnabled()
    if SHOW_FULLSCREEN_STATUS ~= nil then
        return IsEnabledValue(SHOW_FULLSCREEN_STATUS)
    end
    if SHOW_STATUS_TEXT ~= nil then
        return IsEnabledValue(SHOW_STATUS_TEXT)
    end

    local cvarValue = self:GetCVarBool("statusBarText")
    if cvarValue ~= nil then return cvarValue end

    cvarValue = self:GetCVarBool("showStatusBarText")
    if cvarValue ~= nil then return cvarValue end

    return true
end

function Options:SetStatusTextEnabled(enabled)
    enabled = enabled == true
    SHOW_FULLSCREEN_STATUS = enabled and "1" or "0"
    SHOW_STATUS_TEXT = enabled and "1" or "0"
    self:SetCVarBool("statusBarText", enabled)
    self:SetCVarBool("showStatusBarText", enabled)
    self:SetNativeCheckboxChecked(STATUS_TEXT_CHECK_TEXTS, enabled)
    self:RefreshStatusTextConsumers()
end

function Options:ApplyStatusTextDefault(force)
    if force or (SHOW_FULLSCREEN_STATUS == nil and SHOW_STATUS_TEXT == nil) then
        self:SetStatusTextEnabled(true)
        return true
    end

    local enabled = self:IsStatusTextEnabled()
    SHOW_FULLSCREEN_STATUS = enabled and "1" or "0"
    SHOW_STATUS_TEXT = enabled and "1" or "0"
    self:SetCVarBool("statusBarText", enabled)
    self:SetCVarBool("showStatusBarText", enabled)
    self:SetNativeCheckboxChecked(STATUS_TEXT_CHECK_TEXTS, enabled)
    self:RefreshStatusTextConsumers()
    return true
end

function Options:IsNPCNameEnabled()
    if UNIT_NAME_NPC ~= nil then
        return IsEnabledValue(UNIT_NAME_NPC)
    end

    local cvarValue = self:GetCVarBool("UnitNameNPC")
    if cvarValue ~= nil then return cvarValue end

    cvarValue = self:GetCVarBool("unitNameNPC")
    if cvarValue ~= nil then return cvarValue end

    return true
end

function Options:SetNPCNameEnabled(enabled)
    enabled = enabled == true
    UNIT_NAME_NPC = enabled and "1" or "0"
    self:SetCVarBool("UnitNameNPC", enabled)
    self:SetCVarBool("unitNameNPC", enabled)
    self:SetNativeCheckboxChecked(NPC_NAME_CHECK_TEXTS, enabled)
    self:RefreshNPCNameConsumers()
end

function Options:ApplyNPCNameDefault(force)
    if force or UNIT_NAME_NPC == nil then
        self:SetNPCNameEnabled(true)
        return true
    end

    local enabled = self:IsNPCNameEnabled()
    UNIT_NAME_NPC = enabled and "1" or "0"
    self:SetCVarBool("UnitNameNPC", enabled)
    self:SetCVarBool("unitNameNPC", enabled)
    self:SetNativeCheckboxChecked(NPC_NAME_CHECK_TEXTS, enabled)
    self:RefreshNPCNameConsumers()
    return true
end

function Options:IsTutorialsEnabled()
    if SHOW_TUTORIALS ~= nil then
        return IsEnabledValue(SHOW_TUTORIALS)
    end

    local cvarValue = self:GetCVarBool("showTutorials")
    if cvarValue ~= nil then return cvarValue end

    cvarValue = self:GetCVarBool("displayTutorials")
    if cvarValue ~= nil then return cvarValue end

    cvarValue = self:GetCVarBool("tutorials")
    if cvarValue ~= nil then return cvarValue end

    return false
end

function Options:HideTutorialFrames()
    if TutorialFrame_Hide then pcall(TutorialFrame_Hide) end
    if TutorialFrame and TutorialFrame.Hide then TutorialFrame:Hide() end
    if TutorialFrameAlertButton and TutorialFrameAlertButton.Hide then TutorialFrameAlertButton:Hide() end
end

function Options:SetTutorialsEnabled(enabled)
    enabled = enabled == true
    SHOW_TUTORIALS = enabled and "1" or "0"
    self:SetCVarBool("showTutorials", enabled)
    self:SetCVarBool("displayTutorials", enabled)
    self:SetCVarBool("tutorials", enabled)
    self:SetNativeCheckboxChecked(TUTORIAL_CHECK_TEXTS, enabled)

    if not enabled then
        self:HideTutorialFrames()
    end
end

function Options:ApplyTutorialsDefault(force)
    if force then
        self:SetTutorialsEnabled(false)
        return true
    end

    local enabled = self:IsTutorialsEnabled()
    SHOW_TUTORIALS = enabled and "1" or "0"
    self:SetCVarBool("showTutorials", enabled)
    self:SetCVarBool("displayTutorials", enabled)
    self:SetCVarBool("tutorials", enabled)
    self:SetNativeCheckboxChecked(TUTORIAL_CHECK_TEXTS, enabled)
    if not enabled then
        self:HideTutorialFrames()
    end
    return true
end

function Options:InstallNativeOptionHooks()
    self:HookNativeCheckboxByText(STATUS_TEXT_CHECK_TEXTS, "TTRLStatusTextHooked", function(check)
        TTRL.Options:SetStatusTextEnabled(check and check.GetChecked and check:GetChecked() and true or false)
    end)
    self:HookNativeCheckboxByText(NPC_NAME_CHECK_TEXTS, "TTRLNPCNameHooked", function(check)
        TTRL.Options:SetNPCNameEnabled(check and check.GetChecked and check:GetChecked() and true or false)
    end)
    self:HookNativeCheckboxByText(TUTORIAL_CHECK_TEXTS, "TTRLTutorialsHooked", function(check)
        TTRL.Options:SetTutorialsEnabled(check and check.GetChecked and check:GetChecked() and true or false)
    end)
end

function Options:IsBuffDurationEnabled()
    if SHOW_BUFF_DURATIONS ~= nil then
        return IsEnabledValue(SHOW_BUFF_DURATIONS)
    end

    local cvarValue = self:GetCVarBool("showBuffDurations")
    if cvarValue ~= nil then return cvarValue end

    cvarValue = self:GetCVarBool("buffDurations")
    if cvarValue ~= nil then return cvarValue end

    return true
end

function Options:SetBuffDurationEnabled(enabled)
    enabled = enabled == true
    SHOW_BUFF_DURATIONS = enabled and "1" or "0"
    self:SetCVarBool("showBuffDurations", enabled)
    self:SetCVarBool("buffDurations", enabled)
    self:SetNativeCheckboxChecked(BUFF_DURATION_CHECK_TEXTS, enabled)

    if TTRL.Auras and TTRL.Auras.UpdateAllTimes then
        TTRL.Auras:UpdateAllTimes()
    end
end

function Options:ApplyBuffDurationsDefault(force)
    if force or SHOW_BUFF_DURATIONS == nil then
        self:SetBuffDurationEnabled(true)
        return
    end

    local enabled = self:IsBuffDurationEnabled()
    self:SetCVarBool("showBuffDurations", enabled)
    self:SetCVarBool("buffDurations", enabled)
    self:SetNativeCheckboxChecked(BUFF_DURATION_CHECK_TEXTS, enabled)
end

function Options:ApplyInstantQuestTextDefault(force)
    local enabled = TTRL.Profile:GetOption("Options", "instantQuestText") == true
    if force then
        enabled = true
        self:SetProfileBoolSilently("Options", "instantQuestText", true)
    end

    self:SetCVarBool("instantQuestText", enabled)
    self:SetNativeCheckboxChecked({
        "立即显示任务文本",
        "Instant Quest Text",
    }, enabled)
end

function Options:ApplyTargetOfTargetDefault(force)
    local changed = nil
    local enabled

    if force then
        self:SetProfileBoolSilently("UnitFrames", "targetOfTarget", true)
    end

    -- 1.12 原生这里使用账号级全局变量；同时尝试写新版/改版客户端可能存在的 CVar。
    if force or SHOW_TARGET_OF_TARGET == nil then
        if tostring(SHOW_TARGET_OF_TARGET) ~= "1" then changed = true end
        SHOW_TARGET_OF_TARGET = "1"
    end
    if force or SHOW_TARGET_OF_TARGET_STATE == nil then
        if tostring(SHOW_TARGET_OF_TARGET_STATE) ~= "5" then changed = true end
        SHOW_TARGET_OF_TARGET_STATE = "5"
    end
    enabled = tostring(SHOW_TARGET_OF_TARGET) == "1"
    self:SetCVarBool("showTargetOfTarget", enabled)

    local texts = {
        "目标的目标",
        "Show Target of Target",
        "Target of Target",
    }
    if SHOW_TARGET_OF_TARGET_TEXT then table.insert(texts, SHOW_TARGET_OF_TARGET_TEXT) end
    self:SetNativeCheckboxChecked(texts, enabled)

    if changed and TTRL.UnitFrames then
        if TTRL.UnitFrames.CallTargetOfTargetUpdate then TTRL.UnitFrames:CallTargetOfTargetUpdate() end
        if TTRL.UnitFrames.RefreshTargetOfTarget then TTRL.UnitFrames:RefreshTargetOfTarget() end
    end
end

function Options:ApplyProtectedNativeDefaults()
    self:ApplyInstantQuestTextDefault(true)
    self:ApplyTargetOfTargetDefault(true)
    self:ApplyBuffDurationsDefault(true)
    self:ApplyStatusTextDefault(true)
    self:ApplyNPCNameDefault(true)
    self:ApplyTutorialsDefault(true)
end

function Options:ApplyFirstLoginNativeDefaults()
    TTRL_DB = TTRL_DB or {}
    TTRL_DB.nativeDefaults = TTRL_DB.nativeDefaults or {}

    if TTRL_DB.nativeDefaults.protectedVersion == PROTECTED_NATIVE_DEFAULTS_VERSION then
        return nil
    end

    self:ApplyProtectedNativeDefaults()
    TTRL_DB.nativeDefaults.protectedVersion = PROTECTED_NATIVE_DEFAULTS_VERSION
    return true
end

function Options:ApplyNativeInterfaceDefaults()
    self:ApplyInstantQuestTextDefault(nil)
    self:ApplyTargetOfTargetDefault(nil)
    self:ApplyBuffDurationsDefault(nil)
    self:ApplyStatusTextDefault(nil)
    self:ApplyNPCNameDefault(nil)
    self:ApplyTutorialsDefault(nil)
    self:InstallNativeOptionHooks()
end

function Options:ApplyDefaultCVars()
    if not self:ApplyFirstLoginNativeDefaults() then
        self:ApplyNativeInterfaceDefaults()
    end
end

function Options:CreateCheckbox(parent, index, row, prefix, startY)
    local name = (prefix or "TTRLOptionsCheck") .. tostring(index)
    local check = CreateFrame("CheckButton", name, parent, "UICheckButtonTemplate")
    check:SetWidth(24)
    check:SetHeight(24)
    check:SetPoint("TOPLEFT", parent, "TOPLEFT", 30, -(startY or 56) - (index - 1) * 30)
    check.moduleName = row.module
    check.optionKey = row.key
    check.cvarName = row.cvar

    local text = getglobal(name .. "Text")
    if text then
        text:SetText(row.label)
        text:SetTextColor(0.95, 0.90, 0.78)
    end

    check:SetScript("OnClick", function()
        local value = this:GetChecked() and true or false
        TTRL.Profile:SetOption(this.moduleName, this.optionKey, value)
        if this.cvarName then
            TTRL.Options:SetCVarBool(this.cvarName, value)
        end
        if this.moduleName == "Automation" and TTRL.Automation and TTRL.Automation.OnOptionChanged then
            TTRL.Automation:OnOptionChanged(this.optionKey, value)
        end
        if this.moduleName == "WorldMap" and TTRL.WorldMap and TTRL.WorldMap.OnOptionChanged then
            TTRL.WorldMap:OnOptionChanged(this.optionKey, value)
        end
        if this.moduleName == "Minimap" and TTRL.Minimap and TTRL.Minimap.OnOptionChanged then
            TTRL.Minimap:OnOptionChanged(this.optionKey, value)
        end
        if this.moduleName == "Chat" and TTRL.Chat and TTRL.Chat.OnOptionChanged then
            TTRL.Chat:OnOptionChanged(this.optionKey, value)
        end
        if this.moduleName == "Social" and TTRL.Social and TTRL.Social.OnOptionChanged then
            TTRL.Social:OnOptionChanged(this.optionKey, value)
        end
    end)

    return check
end

function Options:CreatePositionedCheckbox(parent, index, row, prefix, x, y, textWidth)
    local check = self:CreateCheckbox(parent, index, row, prefix, 0)
    check:ClearAllPoints()
    check:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 30, y or -18)

    local text = getglobal(check:GetName() .. "Text")
    if text and textWidth and text.SetWidth then
        text:SetWidth(textWidth)
        if text.SetJustifyH then text:SetJustifyH("LEFT") end
    end

    return check
end

function Options:RefreshChecks(panel)
    local i, row, check
    for i = 1, table.getn(optionRows) do
        row = optionRows[i]
        check = panel and panel.checks and panel.checks[i]
        if check then
            check:SetChecked(TTRL.Profile:GetOption(row.module, row.key) == true)
        end
    end
end

function Options:GetInterfaceGroupHeight(group)
    local count = table.getn(group.rows or {})
    local columns = group.columns or 1
    local rowsPerColumn = math.ceil(count / columns)
    if rowsPerColumn < 1 then rowsPerColumn = 1 end

    local height = (0 - INTERFACE_GROUP_CHECK_START_Y) + (rowsPerColumn - 1) * INTERFACE_GROUP_ROW_HEIGHT + INTERFACE_GROUP_CHECK_HEIGHT + INTERFACE_GROUP_BOTTOM_PAD
    if height < INTERFACE_GROUP_MIN_HEIGHT then height = INTERFACE_GROUP_MIN_HEIGHT end
    return height
end

function Options:CreateInterfaceOptionGroup(parent, index, group, x, y, width)
    local name = "TTRLInterfaceOptionsGroup" .. tostring(index)
    local ok, box = pcall(CreateFrame, "Frame", name, parent, "OptionFrameBoxTemplate")
    if not ok or not box then
        box = CreateFrame("Frame", name, parent)
        if TTRL.Style and TTRL.Style.ApplyBackdrop then
            TTRL.Style:ApplyBackdrop(box)
        end
    end

    box:SetHeight(self:GetInterfaceGroupHeight(group))
    box:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or INTERFACE_GROUP_TOP_Y)
    if group.fullWidth then
        box:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, y or INTERFACE_GROUP_TOP_Y)
    else
        box:SetWidth(width or INTERFACE_GROUP_NARROW_WIDTH)
    end

    if box.SetBackdropBorderColor then box:SetBackdropBorderColor(0.4, 0.4, 0.4) end
    if box.SetBackdropColor then box:SetBackdropColor(0.15, 0.15, 0.15, 0.5) end

    local title = getglobal(name .. "Title")
    if not title then
        title = box:CreateFontString(name .. "Title", "BACKGROUND", "GameFontHighlight")
        title:SetPoint("BOTTOMLEFT", box, "TOPLEFT", 9, 0)
    end
    title:SetText(group.title)

    return box
end

function Options:CreateGroupedInterfaceChecks(panel)
    panel.checks = {}
    panel.groups = {}

    local columnTopY
    local columnY = {}
    local groupIndex, group, groupX, groupY, groupWidth, box, groupHeight
    local columns, rowsPerColumn, itemIndex, rowIndex, row, column, line, x, y, textWidth, itemColumnWidth
    for groupIndex = 1, table.getn(optionGroups) do
        group = optionGroups[groupIndex]
        groupHeight = self:GetInterfaceGroupHeight(group)

        if group.fullWidth then
            groupX = 0
            groupY = INTERFACE_GROUP_TOP_Y
            groupWidth = INTERFACE_GROUP_FULL_WIDTH
            columnTopY = groupY - groupHeight - INTERFACE_GROUP_GAP_Y
            columnY[1] = columnTopY
            columnY[2] = columnTopY
            columnY[3] = columnTopY
        else
            local groupColumn = group.column or 1
            groupX = (groupColumn - 1) * (INTERFACE_GROUP_NARROW_WIDTH + INTERFACE_GROUP_GAP_X)
            groupY = columnY[groupColumn] or columnTopY or INTERFACE_GROUP_TOP_Y
            groupWidth = INTERFACE_GROUP_NARROW_WIDTH
            columnY[groupColumn] = groupY - groupHeight - INTERFACE_GROUP_GAP_Y
        end

        box = self:CreateInterfaceOptionGroup(panel, groupIndex, group, groupX, groupY, groupWidth)
        panel.groups[groupIndex] = box

        columns = group.columns or 1
        rowsPerColumn = math.ceil(table.getn(group.rows) / columns)
        if rowsPerColumn < 1 then rowsPerColumn = 1 end

        itemColumnWidth = math.floor((groupWidth - INTERFACE_GROUP_CHECK_START_X * 2) / columns)
        textWidth = itemColumnWidth - 42
        for itemIndex = 1, table.getn(group.rows) do
            rowIndex = group.rows[itemIndex]
            row = optionRows[rowIndex]
            column = math.floor((itemIndex - 1) / rowsPerColumn)
            line = itemIndex - column * rowsPerColumn - 1
            x = INTERFACE_GROUP_CHECK_START_X + column * itemColumnWidth
            y = INTERFACE_GROUP_CHECK_START_Y - line * INTERFACE_GROUP_ROW_HEIGHT
            panel.checks[rowIndex] = self:CreatePositionedCheckbox(box, rowIndex, row, "TTRLInterfaceOptionsCheck", x, y, textWidth)
        end
    end
end

function Options:CreatePanel()
    if self.panel then return end

    local panelHeight = math.max(260, 86 + table.getn(optionRows) * 30)
    local panel = TTRL.Style:CreatePanel("TTRLOptionsFrame", UIParent, 360, panelHeight)
    panel:SetScale(FIXED_INTERFACE_SCALE)
    panel:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    panel:Hide()

    panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    panel.title:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -16)
    panel.title:SetText("泰坦选项")

    panel.close = TTRL.Style:CreateButton("TTRLOptionsCloseButton", panel, "关闭", 62, 22)
    panel.close:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -14, -12)
    panel.close:SetScript("OnClick", function()
        TTRL.Options.panel:Hide()
    end)

    panel.checks = {}
    local i
    for i = 1, table.getn(optionRows) do
        panel.checks[i] = self:CreateCheckbox(panel, i, optionRows[i])
    end

    self.panel = panel
end

function Options:Refresh()
    self:CreatePanel()
    self:RefreshChecks(self.panel)
    self.panel:SetScale(FIXED_INTERFACE_SCALE)
end

function Options:Toggle()
    self:Refresh()
    if self.panel:IsShown() then
        self.panel:Hide()
    else
        self.panel:Show()
    end
end

function Options:GetInterfaceOptionsFrame()
    return UIOptionsFrame or InterfaceOptionsFrame
end

function Options:ApplyInterfaceOptionsLayout()
    local frame = self:GetInterfaceOptionsFrame()
    if not frame then return end

    local frameLevel = 1
    if frame.GetFrameLevel then
        frameLevel = frame:GetFrameLevel() or 1
    end

    frame:SetParent(UIParent)
    frame:SetWidth(1024)
    frame:SetHeight(700)
    frame:SetFrameStrata("DIALOG")
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    frame:SetScale(FIXED_INTERFACE_SCALE)

    if frame.SetHitRectInsets then
        frame:SetHitRectInsets(0, 0, 0, 50)
    end

    if self.interfacePanel and self.interfacePanel.SetFrameLevel then
        self.interfacePanel:SetFrameLevel(frameLevel + 4)
    end

    local controls = {}
    local function addControl(control)
        if control then table.insert(controls, control) end
    end

    addControl(self:GetInterfaceOptionsTab(1))
    addControl(self:GetInterfaceOptionsTab(2))
    addControl(self.interfaceTab)
    addControl(UIOptionsFrameDefaults)
    addControl(UIOptionsFrameCancel)
    addControl(UIOptionsFrameOkay)
    addControl(InterfaceOptionsFrameDefaults)
    addControl(InterfaceOptionsFrameCancel)
    addControl(InterfaceOptionsFrameOkay)
    addControl(UIOptionsFrameCloseButton)
    addControl(InterfaceOptionsFrameCloseButton)
    addControl(OptionsFrameCloseButton)

    if frame.GetName then
        local frameName = frame:GetName()
        if frameName then
            addControl(getglobal(frameName .. "CloseButton"))
        end
    end

    local i, control
    for i = 1, table.getn(controls) do
        control = controls[i]
        if control and control.SetFrameLevel then
            control:SetFrameLevel(frameLevel + 30)
        end
    end
end

function Options:GetInterfaceOptionsTab(index)
    if UIOptionsFrame then
        return getglobal("UIOptionsFrameTab" .. tostring(index))
    elseif InterfaceOptionsFrame then
        return getglobal("InterfaceOptionsFrameTab" .. tostring(index))
    end
    return nil
end

function Options:CreateTabButton(parent, name)
    local templates = {
        "OptionsFrameTabButtonTemplate",
        "TabButtonTemplate",
        "CharacterFrameTabButtonTemplate",
        "UIPanelButtonTemplate",
    }
    local i, ok, frame
    for i = 1, table.getn(templates) do
        ok, frame = pcall(CreateFrame, "Button", name, parent, templates[i])
        if ok and frame then return frame end
    end

    return CreateFrame("Button", name, parent)
end

function Options:ResizeTab(tab)
    if not tab then return end
    if tab.SetText then tab:SetText("泰坦选项") end

    if PanelTemplates_TabResize then
        if not pcall(PanelTemplates_TabResize, tab, 0) then
            pcall(PanelTemplates_TabResize, 0, tab)
        end
    end
end

function Options:CopyTabTexturePart(tab, anchor, part)
    if not tab or not anchor or not tab.GetName or not anchor.GetName then return end

    local source = getglobal(anchor:GetName() .. part)
    local target = getglobal(tab:GetName() .. part)
    if not source or not target then return end

    if source.GetTexture and target.SetTexture then
        target:SetTexture(source:GetTexture())
    end
    if source.GetTexCoord and target.SetTexCoord then
        local a, b, c, d, e, f, g, h = source:GetTexCoord()
        if a and h then
            target:SetTexCoord(a, b, c, d, e, f, g, h)
        elseif a and d then
            target:SetTexCoord(a, b, c, d)
        end
    end
    if source.GetWidth and target.SetWidth then
        local width = source:GetWidth()
        if width and width > 0 then target:SetWidth(width) end
    end
    if source.GetHeight and target.SetHeight then
        local height = source:GetHeight()
        if height and height > 0 then target:SetHeight(height) end
    end
end

function Options:StyleInterfaceTab(tab, anchor)
    if not tab or not anchor then return end

    self:CopyTabTexturePart(tab, anchor, "Left")
    self:CopyTabTexturePart(tab, anchor, "Middle")
    self:CopyTabTexturePart(tab, anchor, "Right")
    self:CopyTabTexturePart(tab, anchor, "LeftDisabled")
    self:CopyTabTexturePart(tab, anchor, "MiddleDisabled")
    self:CopyTabTexturePart(tab, anchor, "RightDisabled")
    self:CopyTabTexturePart(tab, anchor, "HighlightTexture")

    if anchor.GetHeight and tab.SetHeight then
        local height = anchor:GetHeight()
        if height and height > 0 then tab:SetHeight(height) end
    end

    self:ApplyInterfaceTabActiveTexture(tab)
end

function Options:ApplyInterfaceTabActiveTexture(tab)
    if not tab or not tab.GetName then return end

    local name = tab:GetName()
    local parts = { "LeftDisabled", "MiddleDisabled", "RightDisabled" }
    local i, texture
    for i = 1, table.getn(parts) do
        texture = getglobal(name .. parts[i])
        if texture and texture.SetTexture then
            texture:SetTexture(INTERFACE_TAB_ACTIVE_TEXTURE)
        end
    end
end

function Options:PositionNativeAdvancedTab(selected)
    local tab1 = self:GetInterfaceOptionsTab(1)
    local tab2 = self:GetInterfaceOptionsTab(2)
    if not tab1 or not tab2 then return end

    tab2:ClearAllPoints()
    tab2:SetPoint("LEFT", tab1, "RIGHT", INTERFACE_TAB_GAP_X, selected and INTERFACE_TAB_SELECTED_Y or INTERFACE_TAB_INACTIVE_Y)
end

function Options:GetInterfaceTabOffsetY(selected)
    if selected then
        return INTERFACE_TAB_SELECTED_Y - INTERFACE_TAB_INACTIVE_Y
    end

    local frame = self:GetInterfaceOptionsFrame()
    if frame and frame.selectedTab == 2 then
        return INTERFACE_TAB_INACTIVE_Y - INTERFACE_TAB_SELECTED_Y
    end

    return 0
end

function Options:PositionInterfaceTab(tab, anchor, selected)
    if not tab or not anchor then return end

    tab:ClearAllPoints()
    tab:SetPoint("LEFT", anchor, "RIGHT", INTERFACE_TAB_GAP_X, self:GetInterfaceTabOffsetY(selected))
    self:StyleInterfaceTab(tab, anchor)
    self:ResizeTab(tab)
end

function Options:CreateInterfacePanel()
    if self.interfacePanel then return self.interfacePanel end

    local frame = self:GetInterfaceOptionsFrame()
    if not frame then return nil end

    local panel = CreateFrame("Frame", "TTRLInterfaceOptionsPanel", frame)
    panel:SetPoint("TOPLEFT", frame, "TOPLEFT", 32, -96)
    panel:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -32, 92)
    if panel.SetFrameLevel and frame.GetFrameLevel then
        panel:SetFrameLevel((frame:GetFrameLevel() or 1) + 4)
    end
    panel:EnableMouse(true)
    panel:Hide()

    self:CreateGroupedInterfaceChecks(panel)

    self.interfacePanel = panel
    return panel
end

function Options:IsInterfaceOptionsChrome(child)
    if not child then return true end
    if child == self.interfacePanel or child == self.interfaceTab then return true end
    if not child.GetName then return false end

    local name = child:GetName()
    if not name then return false end
    if string.find(name, "Tab%d+$") then return true end
    if string.find(name, "Okay$") or string.find(name, "Cancel$") or string.find(name, "Defaults$") then return true end
    if string.find(name, "CloseButton$") then return true end
    return false
end

function Options:HideInterfaceOptionsChildren()
    local frame = self:GetInterfaceOptionsFrame()
    if not frame or not frame.GetChildren then return end
    if self.interfaceHiddenChildren then return end

    self.interfaceHiddenChildren = {}
    local children = { frame:GetChildren() }
    local i, child
    for i = 1, table.getn(children) do
        child = children[i]
        if child and child.IsShown and child.Hide and not self:IsInterfaceOptionsChrome(child) then
            if child:IsShown() then
                table.insert(self.interfaceHiddenChildren, child)
                child:Hide()
            end
        end
    end
end

function Options:RestoreInterfaceOptionsChildren()
    local i, child
    for i = 1, table.getn(self.interfaceHiddenChildren or {}) do
        child = self.interfaceHiddenChildren[i]
        if child and child.Show then child:Show() end
    end
    self.interfaceHiddenChildren = nil
end

function Options:SelectInterfaceTab()
    self:PositionNativeAdvancedTab(false)
    self:PositionInterfaceTab(self.interfaceTab, self:GetInterfaceOptionsTab(2), true)

    if PanelTemplates_DeselectTab then
        pcall(PanelTemplates_DeselectTab, self:GetInterfaceOptionsTab(1))
        pcall(PanelTemplates_DeselectTab, self:GetInterfaceOptionsTab(2))
    end
    if PanelTemplates_SelectTab then
        pcall(PanelTemplates_SelectTab, self.interfaceTab)
    end
end

function Options:ShowInterfacePanel()
    local panel = self:CreateInterfacePanel()
    if not panel then
        self:Toggle()
        return
    end

    self:HideInterfaceOptionsChildren()
    self:RefreshChecks(panel)
    panel:Show()
    self:SelectInterfaceTab()
end

function Options:HideInterfacePanel()
    if self.interfacePanel and self.interfacePanel:IsShown() then
        self.interfacePanel:Hide()
    end
    self:RestoreInterfaceOptionsChildren()
    if PanelTemplates_DeselectTab then
        pcall(PanelTemplates_DeselectTab, self.interfaceTab)
    end
end

function Options:HookInterfaceOptionsTab(tab)
    if not tab or tab.TTRLHooked then return end
    tab.TTRLHooked = true

    local oldOnClick = tab:GetScript("OnClick")
    tab:SetScript("OnClick", function()
        TTRL.Options:HideInterfacePanel()
        if oldOnClick then oldOnClick() end
        TTRL.Options:PositionInterfaceTab(TTRL.Options.interfaceTab, TTRL.Options:GetInterfaceOptionsTab(2), false)
    end)
end

function Options:ScheduleProtectedNativeDefaults()
    -- 恢复默认设置可能会在按钮点击后继续执行原生逻辑；连续补几帧，确保最终值仍是开启。
    self.protectedDefaultsTicks = 180
    self:ApplyProtectedNativeDefaults()

    if self.protectedDefaultsFrame then return end

    local frame = CreateFrame("Frame", "TTRLProtectedNativeDefaultsFrame")
    frame:SetScript("OnUpdate", function()
        if not TTRL.Options.protectedDefaultsTicks or TTRL.Options.protectedDefaultsTicks <= 0 then
            this:SetScript("OnUpdate", nil)
            TTRL.Options.protectedDefaultsFrame = nil
            return
        end

        TTRL.Options.protectedDefaultsTicks = TTRL.Options.protectedDefaultsTicks - 1
        TTRL.Options:ApplyProtectedNativeDefaults()
    end)

    self.protectedDefaultsFrame = frame
end

function Options:HookNativeDefaultsButton(button)
    if not button or not button.GetScript or not button.SetScript or button.TTRLDefaultsHooked then return end

    button.TTRLDefaultsHooked = true
    button.TTRLOldDefaultsOnClick = button:GetScript("OnClick")
    button:SetScript("OnClick", function()
        if this.TTRLOldDefaultsOnClick then
            this.TTRLOldDefaultsOnClick()
        end
        TTRL.Options:ScheduleProtectedNativeDefaults()
    end)
end

function Options:HookNativeDefaultsFunction(name, onlyWhenOptionsShown)
    if not name or not getglobal or not setglobal then return end

    self.nativeDefaultsFunctionHooks = self.nativeDefaultsFunctionHooks or {}
    if self.nativeDefaultsFunctionHooks[name] then return end

    local oldFunc = getglobal(name)
    if type(oldFunc) ~= "function" then return end

    self.nativeDefaultsFunctionHooks[name] = true
    setglobal(name, function(a1, a2, a3, a4, a5)
        local result = oldFunc(a1, a2, a3, a4, a5)
        local frame = TTRL.Options:GetInterfaceOptionsFrame()
        if not onlyWhenOptionsShown or (frame and frame.IsShown and frame:IsShown()) then
            TTRL.Options:ScheduleProtectedNativeDefaults()
        end
        return result
    end)
end

function Options:InstallNativeDefaultsHooks()
    self:HookNativeDefaultsButton(UIOptionsFrameDefaults)
    self:HookNativeDefaultsButton(InterfaceOptionsFrameDefaults)

    local frame = self:GetInterfaceOptionsFrame()
    if frame and frame.GetName then
        local frameName = frame:GetName()
        if frameName then
            self:HookNativeDefaultsButton(getglobal(frameName .. "Defaults"))
        end
    end

    self:HookNativeDefaultsFunction("OptionsFrameDefaults_OnClick", nil)
    self:HookNativeDefaultsFunction("UIOptionsFrameDefaults_OnClick", nil)
    self:HookNativeDefaultsFunction("InterfaceOptionsFrameDefaults_OnClick", nil)
    self:HookNativeDefaultsFunction("OptionsFrame_SetDefaults", nil)
    self:HookNativeDefaultsFunction("UIOptionsFrame_SetDefaults", nil)
    self:HookNativeDefaultsFunction("InterfaceOptionsFrame_SetDefaults", nil)
    self:HookNativeDefaultsFunction("StaticPopup_OnClick", true)
end

function Options:InstallInterfaceOptionsTab()
    local frame = self:GetInterfaceOptionsFrame()
    if not frame then return end

    self:ApplyInterfaceOptionsLayout()
    self:InstallNativeOptionHooks()
    self:InstallNativeDefaultsHooks()

    local tab2 = self:GetInterfaceOptionsTab(2)
    if not tab2 then return end

    if not self.interfaceTab then
        local tab = self:CreateTabButton(frame, "TTRLInterfaceOptionsFrameTab")
        tab:SetText("泰坦选项")
        tab:SetID(3)
        tab:SetScript("OnClick", function()
            TTRL.Options:ShowInterfacePanel()
        end)
        self.interfaceTab = tab
    end

    self:PositionInterfaceTab(self.interfaceTab, tab2, false)
    self:ApplyInterfaceOptionsLayout()
    self.interfaceTab:Show()
    self:CreateInterfacePanel()
    self:HookInterfaceOptionsTab(self:GetInterfaceOptionsTab(1))
    self:HookInterfaceOptionsTab(tab2)

    if not self.interfaceOptionsHooked then
        self.interfaceOptionsHooked = true
        local oldOnShow = frame:GetScript("OnShow")
        local oldOnHide = frame:GetScript("OnHide")
        frame:SetScript("OnShow", function()
            if oldOnShow then oldOnShow() end
            TTRL.Options:ApplyInterfaceOptionsLayout()
            TTRL.Options:InstallInterfaceOptionsTab()
            TTRL.Options:ApplyNativeInterfaceDefaults()
            TTRL.Options:ApplyInterfaceFrameScale()
            TTRL.Options:InstallNativeDefaultsHooks()
        end)
        frame:SetScript("OnHide", function()
            TTRL.Options:HideInterfacePanel()
            if oldOnHide then oldOnHide() end
            TTRL.Options:ApplyNativeInterfaceDefaults()
        end)
    end
end

function Options:ApplyInterfaceFrameScale()
    local scale = FIXED_INTERFACE_SCALE
    self:ApplyInterfaceOptionsLayout()

    local frames = {
        VideoOptionsFrame,
        AudioOptionsFrame,
        KeyBindingFrame,
        MacroFrame,
    }

    local i, frame
    for i = 1, table.getn(frames) do
        frame = frames[i]
        if frame and frame.SetScale then
            frame:SetScale(scale)
        end
    end
end

function Options:InstallInterfaceScaleHooks()
    if self.interfaceScaleHooksInstalled then return end
    self.interfaceScaleHooksInstalled = true

    if ShowUIPanel then
        self.oldShowUIPanel = ShowUIPanel
        ShowUIPanel = function(frame, a1, a2, a3)
            local result = TTRL.Options.oldShowUIPanel(frame, a1, a2, a3)
            TTRL.Options:InstallInterfaceOptionsTab()
            TTRL.Options:InstallNativeOptionHooks()
            TTRL.Options:ApplyNativeInterfaceDefaults()
            TTRL.Options:ApplyInterfaceFrameScale()
            TTRL.Options:InstallNativeDefaultsHooks()
            return result
        end
    end

    local buttons = {
        GameMenuButtonOptions,
        GameMenuButtonUIOptions,
        GameMenuButtonKeybindings,
        GameMenuButtonMacros,
    }
    local i, button, oldOnClick
    for i = 1, table.getn(buttons) do
        button = buttons[i]
        if button and button.GetScript and button.SetScript and not button.TTRLScaleHooked then
            oldOnClick = button:GetScript("OnClick")
            button:SetScript("OnClick", function()
                if this.TTRLOldOnClick then
                    this.TTRLOldOnClick()
                end
                TTRL.Options:InstallInterfaceOptionsTab()
                TTRL.Options:InstallNativeOptionHooks()
                TTRL.Options:ApplyNativeInterfaceDefaults()
                TTRL.Options:ApplyInterfaceFrameScale()
                TTRL.Options:InstallNativeDefaultsHooks()
            end)
            button.TTRLOldOnClick = oldOnClick
            button.TTRLScaleHooked = true
        end
    end
end

function Options:Init()
    self:ApplyDefaultCVars()
    self:InstallInterfaceOptionsTab()
    self:InstallNativeOptionHooks()
    self:ApplyInterfaceFrameScale()
    self:InstallInterfaceScaleHooks()
    self:InstallNativeDefaultsHooks()

    self.frame = CreateFrame("Frame", "TTRLOptionsEventFrame")
    self.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    self.frame:SetScript("OnEvent", function()
        TTRL.Options:ApplyDefaultCVars()
        TTRL.Options:InstallInterfaceOptionsTab()
        TTRL.Options:InstallNativeOptionHooks()
        TTRL.Options:ApplyInterfaceFrameScale()
        TTRL.Options:InstallInterfaceScaleHooks()
        TTRL.Options:InstallNativeDefaultsHooks()
    end)

    TTRL:RegisterMessage("TTRL_OPTION_CHANGED", function(moduleName, key, value)
        if moduleName == "Options" or moduleName == "Automation" or moduleName == "WorldMap" or moduleName == "Minimap" or moduleName == "Chat" or moduleName == "Social" then
            TTRL.Options:ApplyDefaultCVars()
            if TTRL.Options.panel and TTRL.Options.panel:IsShown() then
                TTRL.Options:Refresh()
            end
            if TTRL.Options.interfacePanel and TTRL.Options.interfacePanel:IsShown() then
                TTRL.Options:RefreshChecks(TTRL.Options.interfacePanel)
            end
        end
    end)
end

TTRL:NewDefaults("Options", {
    enabled = true,
    interfaceScale = 0.8,
    instantQuestText = true,
})

TTRL:NewModule("Options", 43, function()
    TTRL.Options:Init()
end)
