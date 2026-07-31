TTRL.Chat = TTRL.Chat or {}

local Chat = TTRL.Chat
local COMBAT_LOG_FRAME_ID = 2
local RESTORE_TICK_INTERVAL = 0.15
local RESTORE_TICK_COUNT = 24
local HISTORY_LIMIT = 200
local gfind = string.gfind or string.gmatch
local QUICK_CHAT_BUTTON_SIZE = 25
local QUICK_CHAT_EDIT_Y_OFFSET = -2
local QUICK_CHAT_EDIT_GAP = 4
local CHAT_NATURAL_WIDTH_VERSION = 1
local CHAT_NATURAL_DEFAULT_WIDTH = 300
local CHAT_NATURAL_MIN_WIDTH = 220
local CHAT_ACTION_BAR_GAP = 18

local QUICK_CHAT_BUTTONS = {
    { label = "说", command = "/s", chatType = "SAY", tooltip = "说话", color = { 1, 1, 1 }, groups = { "SAY" } },
    { label = "喊", command = "/y", chatType = "YELL", tooltip = "喊话", color = { 1, 0.25, 0.25 }, groups = { "YELL" } },
    { label = "队", command = "/p", chatType = "PARTY", tooltip = "队伍", color = { 0.67, 0.67, 1 }, groups = { "PARTY" } },
    { label = "会", command = "/g", chatType = "GUILD", tooltip = "公会", color = { 0.25, 1, 0.25 }, groups = { "GUILD" } },
    { label = "团", command = "/ra", chatType = "RAID", tooltip = "团队", color = { 1, 0.50, 0 }, groups = { "RAID" } },
    { label = "通", command = "/rw", chatType = "RAID_WARNING", tooltip = "团队警报", color = { 1, 0.28, 0 }, groups = { "RAID_WARNING" } },
    { label = "副", command = "/i", chatType = "INSTANCE_CHAT", tooltip = "副本/场景", color = { 1, 0.50, 0 }, groups = { "INSTANCE_CHAT" } },
}

local CLASS_NAME_TO_TOKEN = {
    ["DRUID"] = "DRUID",
    ["Druid"] = "DRUID",
    ["德鲁伊"] = "DRUID",
    ["HUNTER"] = "HUNTER",
    ["Hunter"] = "HUNTER",
    ["猎人"] = "HUNTER",
    ["MAGE"] = "MAGE",
    ["Mage"] = "MAGE",
    ["法师"] = "MAGE",
    ["PALADIN"] = "PALADIN",
    ["Paladin"] = "PALADIN",
    ["圣骑士"] = "PALADIN",
    ["PRIEST"] = "PRIEST",
    ["Priest"] = "PRIEST",
    ["牧师"] = "PRIEST",
    ["ROGUE"] = "ROGUE",
    ["Rogue"] = "ROGUE",
    ["潜行者"] = "ROGUE",
    ["盗贼"] = "ROGUE",
    ["SHAMAN"] = "SHAMAN",
    ["Shaman"] = "SHAMAN",
    ["萨满祭司"] = "SHAMAN",
    ["萨满"] = "SHAMAN",
    ["WARLOCK"] = "WARLOCK",
    ["Warlock"] = "WARLOCK",
    ["术士"] = "WARLOCK",
    ["WARRIOR"] = "WARRIOR",
    ["Warrior"] = "WARRIOR",
    ["战士"] = "WARRIOR",
}

function Chat:GetOption(key)
    if TTRL.Profile and TTRL.Profile.GetOption then
        return TTRL.Profile:GetOption("Chat", key)
    end
    return nil
end

function Chat:IsEnabled()
    return self:GetOption("enabled") == true
end

function Chat:IsCombatLogDockEnabled()
    return self:IsEnabled() and self:GetOption("dockCombatLog") == true
end

function Chat:Round(value)
    return math.floor((tonumber(value) or 0) + 0.5)
end

function Chat:GetFrameLeft(frame)
    if frame and frame.GetLeft then
        local left = frame:GetLeft()
        if left then return left end
    end
    return nil
end

function Chat:GetActionBarLeftBoundary(chatLeft)
    local candidates = {
        getglobal and getglobal("TTRLMainBar") or nil,
        getglobal and getglobal("TTRLActionBarFrame") or nil,
        getglobal and getglobal("MultiBarBottomLeft") or nil,
        getglobal and getglobal("MultiBarBottomRight") or nil,
        getglobal and getglobal("MainMenuBar") or nil,
    }

    local boundary
    local i, frame, left
    for i = 1, table.getn(candidates) do
        frame = candidates[i]
        left = self:GetFrameLeft(frame)
        if left and left > (chatLeft or 0) + CHAT_NATURAL_MIN_WIDTH then
            if not boundary or left < boundary then
                boundary = left
            end
        end
    end

    return boundary
end

function Chat:GetNaturalChatWidth(frame)
    local screenWidth = GetScreenWidth and GetScreenWidth() or 1024
    local chatLeft = self:GetFrameLeft(frame) or 32
    local width = CHAT_NATURAL_DEFAULT_WIDTH

    if screenWidth and screenWidth < 1100 then
        width = 280
    end

    local actionLeft = self:GetActionBarLeftBoundary(chatLeft)
    if actionLeft then
        local available = self:Round(actionLeft - chatLeft - CHAT_ACTION_BAR_GAP)
        if available > 0 and available < width then
            width = available
        end
    end

    if width < CHAT_NATURAL_MIN_WIDTH then
        width = CHAT_NATURAL_MIN_WIDTH
    end
    return width
end

function Chat:SetChatFrameWidth(frame, width)
    if not frame or not width then return end
    if frame.SetWidth then pcall(frame.SetWidth, frame, width) end
    if frame.SetClampRectInsets then pcall(frame.SetClampRectInsets, frame, 0, 0, 0, 0) end
end

function Chat:SyncSavedChatWidth(width)
    if not width then return end

    if SetChatWindowSavedDimensions then
        local height = ChatFrame1 and ChatFrame1.GetHeight and ChatFrame1:GetHeight() or 120
        pcall(SetChatWindowSavedDimensions, 1, width, height)
        pcall(SetChatWindowSavedDimensions, COMBAT_LOG_FRAME_ID, width, height)
    end

    if TTRL.Layout and TTRL.Layout.GetLayoutStore then
        local store = TTRL.Layout:GetLayoutStore()
        if store and store.ChatFrame1 and (not store.ChatFrame1.width or store.ChatFrame1.width > width) then
            store.ChatFrame1.width = width
        end
    end
end

function Chat:EnsureNaturalChatWidth(force)
    if not ChatFrame1 then return end
    if force ~= true and TTRL.EditMode and TTRL.EditMode.active == true then return end

    TTRL_DB = TTRL_DB or {}
    TTRL_DB.chatLayout = TTRL_DB.chatLayout or {}

    local width = ChatFrame1.GetWidth and ChatFrame1:GetWidth() or nil
    local naturalWidth = self:GetNaturalChatWidth(ChatFrame1)
    local shouldRun = force == true or TTRL_DB.chatLayout.naturalWidthVersion ~= CHAT_NATURAL_WIDTH_VERSION

    if shouldRun and width and width > naturalWidth then
        self:SetChatFrameWidth(ChatFrame1, naturalWidth)
        local combatLog = self:GetChatFrame(COMBAT_LOG_FRAME_ID)
        if combatLog and self:IsCombatLogDockEnabled() then
            self:SetChatFrameWidth(combatLog, naturalWidth)
        end
        self:SyncSavedChatWidth(naturalWidth)
        self:UpdateEditBoxPoint()
        if self.quickBar then self:RefreshQuickBar() end
    end

    TTRL_DB.chatLayout.naturalWidthVersion = CHAT_NATURAL_WIDTH_VERSION
end

function Chat:EnsureChatWindowShown(frame, id, showFrame)
    if not frame then return end

    if showFrame ~= false and frame.Show then
        pcall(frame.Show, frame)
    end

    local tab = getglobal and getglobal("ChatFrame" .. tostring(id) .. "Tab")
    if tab and tab.Show then
        pcall(tab.Show, tab)
    end
    if tab and tab.SetClampedToScreen then
        pcall(tab.SetClampedToScreen, tab, true)
    end
end

function Chat:EnsurePrimaryChatFrameVisible(selectDock)
    local frame = ChatFrame1
    if not frame then return end

    -- 不写 SetChatWindowShown：旧客户端会把 dock 内多个窗口同时标成可见，导致综合和战斗记录内容重叠。
    self:EnsureChatWindowShown(frame, 1, selectDock ~= false)

    if selectDock ~= false and type(FCF_SelectDockFrame) == "function" then
        pcall(FCF_SelectDockFrame, frame)
    end
end

function Chat:EnsureCombatLogFrameVisible(frame)
    frame = frame or self:GetChatFrame(COMBAT_LOG_FRAME_ID)
    if not frame then return end

    -- 聊天缓存里 2 号窗口有时会被保存成隐藏，导致战斗日志页签消失。
    -- 这里只恢复页签可见状态，不强行显示内容框，避免和综合窗口叠在一起。
    self:EnsureChatWindowShown(frame, self:GetFrameId(frame, COMBAT_LOG_FRAME_ID), false)
end

function Chat:PositionDockTabs()
    if not ChatFrame1 or not ChatFrame1Tab or not ChatFrame2Tab then return end
    if not ChatFrame1Tab.ClearAllPoints or not ChatFrame1Tab.SetPoint then return end
    if not ChatFrame2Tab.ClearAllPoints or not ChatFrame2Tab.SetPoint then return end

    pcall(ChatFrame1Tab.ClearAllPoints, ChatFrame1Tab)
    pcall(ChatFrame1Tab.SetPoint, ChatFrame1Tab, "BOTTOMLEFT", ChatFrame1, "TOPLEFT", 0, 0)

    pcall(ChatFrame2Tab.ClearAllPoints, ChatFrame2Tab)
    pcall(ChatFrame2Tab.SetPoint, ChatFrame2Tab, "LEFT", ChatFrame1Tab, "RIGHT", 6, 0)
end

function Chat:SyncDockedChatVisibility(selected)
    local primary = ChatFrame1
    local combatLog = self:GetChatFrame(COMBAT_LOG_FRAME_ID)
    selected = selected or SELECTED_CHAT_FRAME or primary

    if primary then
        if selected == primary then
            if primary.Show then pcall(primary.Show, primary) end
        elseif primary.Hide then
            pcall(primary.Hide, primary)
        end
        self:EnsureChatWindowShown(primary, 1, false)
    end

    if combatLog then
        if selected == combatLog then
            if combatLog.Show then pcall(combatLog.Show, combatLog) end
        elseif combatLog.Hide then
            pcall(combatLog.Hide, combatLog)
        end
        self:EnsureCombatLogFrameVisible(combatLog)
    end

    self:PositionDockTabs()
end

function Chat:GetChatFrame(id)
    return getglobal and getglobal("ChatFrame" .. tostring(id)) or nil
end

function Chat:GetFrameId(frame, fallback)
    if frame and frame.GetID then
        local id = frame:GetID()
        if id and id > 0 then return id end
    end
    return fallback
end

function Chat:NormalizeName(name)
    if not name or name == "" then return nil end

    local startPos, endPos, shortName = string.find(name, "^([^%-:]+)")
    return shortName or name
end

function Chat:ClassToken(className, classToken)
    if classToken and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classToken] then
        return classToken
    end
    if className and CLASS_NAME_TO_TOKEN[className] then
        return CLASS_NAME_TO_TOKEN[className]
    end

    return nil
end

function Chat:GetPlayerStore()
    TTRL_CACHE = TTRL_CACHE or {}
    TTRL_CACHE.players = TTRL_CACHE.players or {}
    return TTRL_CACHE.players
end

function Chat:StorePlayerClass(name, className, classToken)
    name = self:NormalizeName(name)
    classToken = self:ClassToken(className, classToken)
    if not name or not classToken then return end

    local store = self:GetPlayerStore()
    store[name] = store[name] or {}
    store[name].class = classToken
    store[name].className = className
    store[name].updated = GetTime and GetTime() or 0
end

function Chat:GetPlayerClass(name)
    name = self:NormalizeName(name)
    if not name then return nil end

    local info = self:GetPlayerStore()[name]
    return info and info.class or nil
end

function Chat:StoreUnitClass(unit)
    if not unit or not UnitExists or not UnitExists(unit) then return end
    if UnitIsPlayer and not UnitIsPlayer(unit) then return end

    local name = UnitName and UnitName(unit) or nil
    local className, classToken
    if UnitClass then className, classToken = UnitClass(unit) end
    self:StorePlayerClass(name, className, classToken)
end

function Chat:ScanVisibleUnits()
    self:StoreUnitClass("player")
    self:StoreUnitClass("target")
    self:StoreUnitClass("mouseover")

    local i
    for i = 1, 4 do
        self:StoreUnitClass("party" .. i)
    end

    local raidCount = GetNumRaidMembers and GetNumRaidMembers() or 0
    for i = 1, raidCount do
        self:StoreUnitClass("raid" .. i)
    end
end

function Chat:HexColor(r, g, b)
    r = math.floor((tonumber(r) or 1) * 255 + 0.5)
    g = math.floor((tonumber(g) or 1) * 255 + 0.5)
    b = math.floor((tonumber(b) or 1) * 255 + 0.5)
    return string.format("|cff%02x%02x%02x", r, g, b)
end

function Chat:GetClassHex(classToken)
    local color = classToken and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classToken]
    if not color then return nil end
    return self:HexColor(color.r, color.g, color.b)
end

function Chat:EscapePattern(text)
    text = string.gsub(text or "", "([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    return text
end

function Chat:NameFromPlayerLink(linkName)
    local _, _, name = string.find(linkName or "", "^([^:]+)")
    return self:NormalizeName(name or linkName)
end

function Chat:ColorPlayerLinks(text)
    if not text or not self:IsEnabled() or self:GetOption("classColors") ~= true then return text end
    if not gfind then return text end

    local seen = {}
    local linkName
    for linkName in gfind(text, "|Hplayer:([^|]+)|h") do
        if not seen[linkName] then
            seen[linkName] = true
            local name = self:NameFromPlayerLink(linkName)
            local classToken = self:GetPlayerClass(name)
            local hex = self:GetClassHex(classToken)
            if hex then
                local escapedLink = self:EscapePattern(linkName)
                text = string.gsub(text, "|c%x%x%x%x%x%x%x%x|Hplayer:" .. escapedLink .. "|h%[([^%]]+)%]|h|r", "|Hplayer:" .. linkName .. "|h[%1]|h")
                text = string.gsub(text, "|Hplayer:" .. escapedLink .. "|h%[([^%]]+)%]|h", hex .. "|Hplayer:" .. linkName .. "|h[%1]|h|r")
            end
        end
    end

    return text
end

function Chat:FormatURL(formatter, a1, a2, a3, a4, a5)
    if not formatter or not a1 then return nil end

    local text = string.format(formatter, a1, a2, a3, a4, a5)
    if not text or text == "" then return nil end
    if string.find(text, "%.%.") then return text end

    return " |cffccccff|Hurl:" .. text .. "|h[" .. text .. "]|h|r "
end

function Chat:LinkifyURLs(text)
    if not text or not self:IsEnabled() or self:GetOption("chatLinks") ~= true then return text end
    if string.find(text, "|Hurl:", 1, true) then return text end

    text = " " .. text .. " "
    text = string.gsub(text, " (www%d-)%.([_A-Za-z0-9-]+)%.(%S+)%s?", function(a, b, c)
        return TTRL.Chat:FormatURL("%s.%s.%s", a, b, c)
    end)
    text = string.gsub(text, " (%a+)://(%S+)%s?", function(a, b)
        return TTRL.Chat:FormatURL("%s://%s", a, b)
    end)
    text = string.gsub(text, " ([_A-Za-z0-9-%.:]+)@([_A-Za-z0-9-]+)(%.)([_A-Za-z0-9-]+%.?[_A-Za-z0-9-]*)%s?", function(a, b, c, d)
        return TTRL.Chat:FormatURL("%s@%s%s%s", a, b, c, d)
    end)
    text = string.gsub(text, " (%d%d?%d?)%.(%d%d?%d?)%.(%d%d?%d?)%.(%d%d?%d?):(%d%d?%d?%d?%d?)%s?", function(a, b, c, d, e)
        return TTRL.Chat:FormatURL("%s.%s.%s.%s:%s", a, b, c, d, e)
    end)
    text = string.gsub(text, " (%d%d?%d?)%.(%d%d?%d?)%.(%d%d?%d?)%.(%d%d?%d?)%s?", function(a, b, c, d)
        return TTRL.Chat:FormatURL("%s.%s.%s.%s", a, b, c, d)
    end)
    text = string.gsub(text, " ([_A-Za-z0-9-]+)%.([_A-Za-z0-9-]+)%.(%S+)%s?", function(a, b, c)
        return TTRL.Chat:FormatURL("%s.%s.%s", a, b, c)
    end)
    return string.sub(text, 2, string.len(text) - 1)
end

function Chat:FixCompatLinks(text)
    if not text or self:GetOption("chatLinks") ~= true then return text end

    -- 兼容部分旧插件输出的 CLINK 伪链接，转换回客户端可点击的真实链接。
    text = string.gsub(text, "{CLINK:(%x+):([%d-]-:[%d-]-:[%d-]-:[%d-]-):([^}]-)}", "|c%1|Hitem:%2|h[%3]|h|r")
    text = string.gsub(text, "{CLINK:item:(%x+):([%d-]-:[%d-]-:[%d-]-:[%d-]-:[%d-]-:[%d-]-:[%d-]-:[%d-]-):([^}]-)}", "|c%1|Hitem:%2|h[%3]|h|r")
    text = string.gsub(text, "{CLINK:enchant:(%x+):([%d-]-):([^}]-)}", "|c%1|Henchant:%2|h[%3]|h|r")
    text = string.gsub(text, "{CLINK:spell:(%x+):([%d-]-):([^}]-)}", "|c%1|Hspell:%2|h[%3]|h|r")
    text = string.gsub(text, "{CLINK:quest:(%x+):([%d-]-):([%d-]-):([^}]-)}", "|c%1|Hquest:%2:%3|h[%4]|h|r")
    return text
end

function Chat:CompactChannelNames(text)
    if not text or self:GetOption("compactChannels") ~= true then return text end

    text = string.gsub(text, "|Hchannel:([^|]+)|h%[(%d+)%. ([^%]]-) %- [^%]]+%]|h", function(link, index, channel)
        return "|Hchannel:" .. link .. "|h[" .. index .. ". " .. channel .. "]|h"
    end)
    return text
end

function Chat:StripForCopy(text)
    text = tostring(text or "")
    text = string.gsub(text, "|c%x%x%x%x%x%x%x%x", "")
    text = string.gsub(text, "|r", "")
    text = string.gsub(text, "|H[^|]-|h%[([^%]]-)%]|h", "[%1]")
    text = string.gsub(text, "|T[^|]-|t", "")
    return text
end

function Chat:PushHistory(text)
    if self:GetOption("copyHistory") ~= true then return end

    self.history = self.history or {}
    table.insert(self.history, "[" .. (date and date("%H:%M") or "") .. "] " .. self:StripForCopy(text))
    while table.getn(self.history) > HISTORY_LIMIT do
        table.remove(self.history, 1)
    end
end

function Chat:GetChatEditBox()
    if ChatEdit_ChooseBoxForSend then
        local editBox = ChatEdit_ChooseBoxForSend()
        if editBox then return editBox end
    end

    return ChatFrameEditBox
end

function Chat:GetEditBoxForFrame(frame, id)
    if frame and frame.editBox then return frame.editBox end

    local editBox = getglobal and getglobal("ChatFrame" .. tostring(id) .. "EditBox")
    if editBox then return editBox end

    if tonumber(id) == 1 then
        return ChatFrameEditBox
    end

    return nil
end

function Chat:IsQuickBarActive()
    return self:IsEnabled() and self:GetOption("quickBar") ~= false and ChatFrame1 ~= nil
end

function Chat:GetEditBoxYOffset()
    if self:IsQuickBarActive() then
        return QUICK_CHAT_EDIT_Y_OFFSET - QUICK_CHAT_BUTTON_SIZE - QUICK_CHAT_EDIT_GAP
    end

    return QUICK_CHAT_EDIT_Y_OFFSET
end

function Chat:UpdateEditBoxPoint()
    if not ChatFrame1 then return end

    local yOffset = self:GetEditBoxYOffset()
    local seen = {}
    local count = NUM_CHAT_WINDOWS or 1
    local i
    for i = 1, count do
        local frame = self:GetChatFrame(i)
        local editBox = self:GetEditBoxForFrame(frame, i)
        if frame and editBox and not seen[editBox] and editBox.ClearAllPoints and editBox.SetPoint then
            seen[editBox] = true
            pcall(editBox.ClearAllPoints, editBox)
            pcall(editBox.SetPoint, editBox, "TOPLEFT", frame, "BOTTOMLEFT", 0, yOffset)
            pcall(editBox.SetPoint, editBox, "TOPRIGHT", frame, "BOTTOMRIGHT", 0, yOffset)
            if editBox.SetWidth and frame.GetWidth then
                local width = frame:GetWidth()
                if width and width > 0 then
                    pcall(editBox.SetWidth, editBox, width)
                end
            end
        end
    end
end

function Chat:ActivateEditBox(editBox)
    if not editBox then return end

    if ChatEdit_ActivateChat then
        pcall(ChatEdit_ActivateChat, editBox)
    elseif editBox.Show then
        pcall(editBox.Show, editBox)
    end

    if editBox.Show then pcall(editBox.Show, editBox) end
    if editBox.SetFocus then pcall(editBox.SetFocus, editBox) end
end

function Chat:StripQuickCommandPrefix(text)
    text = tostring(text or "")
    local lower = string.lower(text)

    local commands = {
        "/say",
        "/yell",
        "/party",
        "/guild",
        "/raid",
        "/s",
        "/y",
        "/p",
        "/g",
        "/ra",
        "/rw",
        "/i",
        "/bg",
    }

    local i, command, length
    for i = 1, table.getn(commands) do
        command = commands[i]
        length = string.len(command)
        if lower == command then
            return "", true
        elseif string.sub(lower, 1, length + 1) == command .. " " then
            return string.sub(text, length + 2), true
        end
    end

    return text, false
end

function Chat:BuildCommandText(command, current)
    command = tostring(command or "")
    current = tostring(current or "")

    if current == "" then
        return command .. " "
    end

    local body, replaced = self:StripQuickCommandPrefix(current)
    if replaced then
        if body and body ~= "" then
            return command .. " " .. body
        end
        return command .. " "
    end

    return command .. " " .. current
end

function Chat:SendPrefixCommand(command)
    command = tostring(command or "")
    if command == "" then return end

    local editBox = self:GetChatEditBox()
    local current = editBox and editBox.GetText and editBox:GetText() or ""
    local text = self:BuildCommandText(command, current)

    if ChatFrame_OpenChat then
        pcall(ChatFrame_OpenChat, text, self:GetActiveChatFrame())
        editBox = self:GetChatEditBox() or editBox
    end

    if not editBox then return end
    self:ActivateEditBox(editBox)

    if editBox.SetText then editBox:SetText(text) end
    if editBox.SetCursorPosition then editBox:SetCursorPosition(string.len(text)) end
    if ChatEdit_UpdateHeader then pcall(ChatEdit_UpdateHeader, editBox) end
end

function Chat:CreateBlizzardButton(name, parent, width, height)
    local templates = {
        "UIMenuButtonStretchTemplate",
        "UIPanelButtonTemplate",
    }
    local button
    local i, ok, frame
    for i = 1, table.getn(templates) do
        ok, frame = pcall(CreateFrame, "Button", name, parent, templates[i])
        if ok and frame then
            button = frame
            break
        end
    end

    if not button then
        button = CreateFrame("Button", name, parent)
        if button.SetNormalTexture then
            button:SetNormalTexture("Interface\\Buttons\\UI-Panel-Button-Up")
        end
        if button.SetPushedTexture then
            button:SetPushedTexture("Interface\\Buttons\\UI-Panel-Button-Down")
        end
        if button.SetHighlightTexture then
            button:SetHighlightTexture("Interface\\Buttons\\UI-Panel-Button-Highlight")
        end
    end

    button:SetWidth(width or QUICK_CHAT_BUTTON_SIZE)
    button:SetHeight(height or QUICK_CHAT_BUTTON_SIZE)
    if button.SetText then button:SetText("") end
    if button.SetFrameLevel and parent and parent.GetFrameLevel then
        button:SetFrameLevel((parent:GetFrameLevel() or 1) + 1)
    end

    return button
end

function Chat:SetButtonText(button, label, color)
    if not button then return end
    if button.SetText then button:SetText(label or "") end

    local text = button.GetFontString and button:GetFontString() or nil
    if not text then
        text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        if button.SetFontString then button:SetFontString(text) end
    end

    if not text then return end
    text:ClearAllPoints()
    text:SetPoint("CENTER", button, "CENTER", 0, 0)
    if text.SetWidth then text:SetWidth((button:GetWidth() or QUICK_CHAT_BUTTON_SIZE) - 2) end
    if text.SetJustifyH then text:SetJustifyH("CENTER") end
    if text.SetJustifyV then text:SetJustifyV("MIDDLE") end
    text:SetText(label or "")
    text:SetTextColor((color and color[1]) or 0.95, (color and color[2]) or 0.95, (color and color[3]) or 0.95)
    button.text = text
end

function Chat:CanUseQuickButton(info)
    return true
end

function Chat:GetQuickButtonCommand(info)
    if info and info.chatType == "INSTANCE_CHAT" and not (ChatTypeInfo and ChatTypeInfo.INSTANCE_CHAT) then
        return "/bg"
    end
    return info and info.command or nil
end

function Chat:GetQuickButtonGroups(info)
    if info and info.chatType == "INSTANCE_CHAT" and not (ChatTypeInfo and ChatTypeInfo.INSTANCE_CHAT) then
        return { "BATTLEGROUND" }
    end
    return info and info.groups or nil
end

function Chat:GetActiveChatFrame()
    return SELECTED_CHAT_FRAME or DEFAULT_CHAT_FRAME or ChatFrame1
end

function Chat:IsMessageGroupShown(frame, groups)
    if not frame or not groups or not GetChatWindowMessages then return true end

    local id = self:GetFrameId(frame, 1)
    local messages = { GetChatWindowMessages(id) }
    local i, j
    for i = 1, table.getn(messages) do
        for j = 1, table.getn(groups) do
            if messages[i] == groups[j] then
                return true
            end
        end
    end

    return false
end

function Chat:UpdateQuickButtonMuted(button)
    if not button or not button.muteIcon or not button.groups then return end

    if self:IsMessageGroupShown(self:GetActiveChatFrame(), button.groups) then
        button.muteIcon:Hide()
    else
        button.muteIcon:Show()
    end
end

function Chat:ToggleQuickButtonGroup(button)
    if not button or not button.groups then return end
    if not ChatFrame_AddMessageGroup or not ChatFrame_RemoveMessageGroup then return end

    local frame = self:GetActiveChatFrame()
    if not frame then return end

    local shown = self:IsMessageGroupShown(frame, button.groups)
    local i, group
    for i = 1, table.getn(button.groups) do
        group = button.groups[i]
        if shown then
            pcall(ChatFrame_RemoveMessageGroup, frame, group)
        else
            pcall(ChatFrame_AddMessageGroup, frame, group)
        end
    end

    self:UpdateQuickButtonMuted(button)
end

function Chat:CreateQuickButton(parent, index, info, width, height)
    local name = "TTRLChatQuickButton" .. tostring(index)
    local button = self:CreateBlizzardButton(name, parent, width or QUICK_CHAT_BUTTON_SIZE, height or QUICK_CHAT_BUTTON_SIZE)
    button.command = self:GetQuickButtonCommand(info)
    button.tooltip = info.tooltip
    button.groups = self:GetQuickButtonGroups(info)
    button.info = info
    self:SetButtonText(button, info.label or "", info.color)
    if button.RegisterForClicks then
        button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    end

    button.muteIcon = button:CreateTexture(nil, "OVERLAY")
    button.muteIcon:SetTexture("interface/common/voicechat-muted.blp")
    button.muteIcon:SetWidth((width or QUICK_CHAT_BUTTON_SIZE) - 9)
    button.muteIcon:SetHeight((height or QUICK_CHAT_BUTTON_SIZE) - 9)
    button.muteIcon:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.muteIcon:SetAlpha(0.70)
    button.muteIcon:Hide()

    button:SetScript("OnClick", function()
        if arg1 == "RightButton" then
            TTRL.Chat:ToggleQuickButtonGroup(this)
        else
            TTRL.Chat:SendPrefixCommand(TTRL.Chat:GetQuickButtonCommand(this.info) or this.command)
        end
    end)
    button:SetScript("OnMouseDown", function()
        if this.text then
            this.text:ClearAllPoints()
            this.text:SetPoint("CENTER", this, "CENTER", 1, -1)
        end
    end)
    button:SetScript("OnMouseUp", function()
        if this.text then
            this.text:ClearAllPoints()
            this.text:SetPoint("CENTER", this, "CENTER", 0, 0)
        end
    end)
    button:SetScript("OnEnter", function()
        GameTooltip:SetOwner(this, "ANCHOR_TOPLEFT")
        GameTooltip:SetText("|cff00ffff左键-|r|cffffff00" .. (this.tooltip or this.command or "") .. "\n|cff00ffff右键-|r|cffffff00屏蔽/恢复|r")
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    return button
end

function Chat:CreateQuickBar()
    if self.quickBar then return self.quickBar end

    local bar = CreateFrame("Frame", "TTRLChatQuickBar", UIParent)
    bar:SetFrameStrata("LOW")
    bar:SetWidth(QUICK_CHAT_BUTTON_SIZE)
    bar:SetHeight(QUICK_CHAT_BUTTON_SIZE)
    bar:SetMovable(false)
    if bar.SetClampedToScreen then bar:SetClampedToScreen(true) end

    local i, spec, button
    self.quickButtons = {}

    for i = 1, table.getn(QUICK_CHAT_BUTTONS) do
        spec = QUICK_CHAT_BUTTONS[i]
        button = self:CreateQuickButton(bar, i, spec, QUICK_CHAT_BUTTON_SIZE, QUICK_CHAT_BUTTON_SIZE)
        self.quickButtons[i] = button
    end

    self.quickBar = bar
    self:RefreshQuickBar()
    return bar
end

function Chat:UpdateQuickButtonLayout()
    local bar = self.quickBar
    if not bar then return end

    local x = 0
    local i, button
    for i = 1, table.getn(self.quickButtons or {}) do
        button = self.quickButtons[i]
        if button and self:CanUseQuickButton(button.info) then
            button:ClearAllPoints()
            button:SetPoint("LEFT", bar, "LEFT", x, 0)
            button:Show()
            self:UpdateQuickButtonMuted(button)
            x = x + QUICK_CHAT_BUTTON_SIZE
        elseif button then
            button:Hide()
        end
    end

    if x < QUICK_CHAT_BUTTON_SIZE then x = QUICK_CHAT_BUTTON_SIZE end
    bar:SetWidth(x)
    bar:SetHeight(QUICK_CHAT_BUTTON_SIZE)
end

function Chat:RefreshQuickBar()
    local bar = self:CreateQuickBar()
    if not bar then return end

    local enabled = self:IsQuickBarActive()
    if not enabled or not ChatFrame1 then
        bar:Hide()
        self:UpdateEditBoxPoint()
        return
    end

    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", ChatFrame1, "BOTTOMLEFT", 0, QUICK_CHAT_EDIT_Y_OFFSET)
    if bar.SetFrameLevel and ChatFrame1.GetFrameLevel then
        bar:SetFrameLevel((ChatFrame1:GetFrameLevel() or 1) + 5)
    end
    self:UpdateQuickButtonLayout()
    self:UpdateEditBoxPoint()
    bar:Show()
end

function Chat:ProcessMessage(frame, text)
    if not text then return text end

    text = self:FixCompatLinks(text)
    text = self:LinkifyURLs(text)
    text = self:CompactChannelNames(text)
    text = self:ColorPlayerLinks(text)
    self:PushHistory(text)
    return text
end

function Chat:InstallAddMessageHooks()
    if not NUM_CHAT_WINDOWS then return end

    local i
    for i = 1, NUM_CHAT_WINDOWS do
        local frame = self:GetChatFrame(i)
        if frame and frame.AddMessage and not frame.TTRLChatAddMessage then
            frame.TTRLChatAddMessage = frame.AddMessage
            frame.AddMessage = function(chatFrame, text, r, g, b, id, holdTime, a6, a7, a8, a9, a10)
                text = TTRL.Chat:ProcessMessage(chatFrame, text)
                return chatFrame.TTRLChatAddMessage(chatFrame, text, r, g, b, id, holdTime, a6, a7, a8, a9, a10)
            end
        end
    end
end

function Chat:ChatOnMouseWheel()
    if not TTRL.Chat:IsEnabled() or TTRL.Chat:GetOption("mouseWheel") ~= true then return end

    if arg1 and arg1 > 0 then
        if IsShiftKeyDown and IsShiftKeyDown() and this.ScrollToTop then
            this:ScrollToTop()
        elseif this.ScrollUp then
            this:ScrollUp()
        end
    elseif arg1 and arg1 < 0 then
        if IsShiftKeyDown and IsShiftKeyDown() and this.ScrollToBottom then
            this:ScrollToBottom()
        elseif this.ScrollDown then
            this:ScrollDown()
        end
    end
end

function Chat:ApplyChatTweaks()
    if not self:IsEnabled() then return end

    if self:GetOption("stickyChannels") == true and ChatTypeInfo then
        if ChatTypeInfo.WHISPER then ChatTypeInfo.WHISPER.sticky = 1 end
        if ChatTypeInfo.OFFICER then ChatTypeInfo.OFFICER.sticky = 1 end
        if ChatTypeInfo.RAID_WARNING then ChatTypeInfo.RAID_WARNING.sticky = 1 end
        if ChatTypeInfo.CHANNEL then ChatTypeInfo.CHANNEL.sticky = 1 end
    end

    if ChatFrameEditBox and ChatFrameEditBox.SetAltArrowKeyMode then
        ChatFrameEditBox:SetAltArrowKeyMode(false)
    end
    self:UpdateEditBoxPoint()

    local i
    for i = 1, NUM_CHAT_WINDOWS do
        local frame = self:GetChatFrame(i)
        if frame and frame.EnableMouseWheel then
            frame:EnableMouseWheel(self:GetOption("mouseWheel") == true)
            if not frame.TTRLMouseWheelHooked then
                frame.TTRLOldMouseWheel = frame:GetScript("OnMouseWheel")
                frame:SetScript("OnMouseWheel", function()
                    if TTRL.Chat:GetOption("mouseWheel") == true then
                        TTRL.Chat:ChatOnMouseWheel()
                    elseif this.TTRLOldMouseWheel then
                        this.TTRLOldMouseWheel()
                    end
                end)
                frame.TTRLMouseWheelHooked = true
            end
        end
    end
end

function Chat:DockCombatLog()
    if not self:IsCombatLogDockEnabled() then return end
    if TTRL.EditMode and TTRL.EditMode.active == true then
        self:EnsurePrimaryChatFrameVisible(false)
        self:SyncDockedChatVisibility()
        return
    end

    local primary = ChatFrame1
    local combatLog = self:GetChatFrame(COMBAT_LOG_FRAME_ID)
    if not primary or not combatLog or primary == combatLog then return end

    self:EnsurePrimaryChatFrameVisible(false)
    self:EnsureCombatLogFrameVisible(combatLog)

    if FCF_DockFrame then
        pcall(FCF_DockFrame, combatLog, COMBAT_LOG_FRAME_ID)
    end

    self:EnsureCombatLogFrameVisible(combatLog)

    if FCF_UpdateButtonSide then pcall(FCF_UpdateButtonSide, combatLog) end
    if FCF_DockUpdate and GENERAL_CHAT_DOCK then pcall(FCF_DockUpdate, GENERAL_CHAT_DOCK) end
    if FCFDock_ForceReanchoring and GENERAL_CHAT_DOCK then pcall(FCFDock_ForceReanchoring, GENERAL_CHAT_DOCK) end

    if type(FCF_SelectDockFrame) == "function" and (not SELECTED_CHAT_FRAME or SELECTED_CHAT_FRAME == primary) then
        pcall(FCF_SelectDockFrame, primary)
    end
    self:SyncDockedChatVisibility()
end

function Chat:ScheduleCombatLogDock(force)
    if not self:IsCombatLogDockEnabled() then return end
    if TTRL.EditMode and TTRL.EditMode.active == true then
        self:EnsurePrimaryChatFrameVisible(false)
        return
    end

    if self.restoreFrame and not force then return end

    self.restoreTicks = RESTORE_TICK_COUNT
    self.nextRestoreAt = 0
    self:DockCombatLog()

    if self.restoreFrame then return end

    local frame = CreateFrame("Frame", "TTRLChatRestoreFrame")
    frame:SetScript("OnUpdate", function()
        local now = GetTime and GetTime() or 0
        if (this.nextRestoreAt or 0) > now then return end
        this.nextRestoreAt = now + RESTORE_TICK_INTERVAL

        if not TTRL.Chat.restoreTicks or TTRL.Chat.restoreTicks <= 0 then
            this:SetScript("OnUpdate", nil)
            TTRL.Chat.restoreFrame = nil
            return
        end

        TTRL.Chat.restoreTicks = TTRL.Chat.restoreTicks - 1
        TTRL.Chat:DockCombatLog()
    end)

    self.restoreFrame = frame
end

function Chat:CreateCopyFrame()
    if self.copyFrame then return self.copyFrame end

    local frame = TTRL.Style:CreatePanel("TTRLChatCopyFrame", UIParent, 560, 360)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:Hide()

    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -14)
    frame.title:SetText("聊天复制")

    frame.close = TTRL.Style:CreateButton("TTRLChatCopyCloseButton", frame, CLOSE or "关闭", 70, 22)
    frame.close:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -16, 14)
    frame.close:SetScript("OnClick", function()
        TTRL.Chat.copyFrame:Hide()
    end)

    frame.edit = CreateFrame("EditBox", "TTRLChatCopyEditBox", frame)
    frame.edit:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -42)
    frame.edit:SetPoint("BOTTOMRIGHT", frame.close, "TOPRIGHT", 0, 12)
    frame.edit:SetFontObject(ChatFontNormal or GameFontHighlightSmall)
    frame.edit:SetTextColor(1, 1, 1)
    frame.edit:SetMultiLine(true)
    if frame.edit.SetAutoFocus then frame.edit:SetAutoFocus(false) end
    if frame.edit.SetMaxLetters then frame.edit:SetMaxLetters(99999) end
    if frame.edit.SetTextInsets then frame.edit:SetTextInsets(8, 8, 8, 8) end
    if TTRL.Style and TTRL.Style.ApplyBackdrop then TTRL.Style:ApplyBackdrop(frame.edit) end
    frame.edit:SetScript("OnEscapePressed", function()
        this:GetParent():Hide()
    end)
    frame:SetScript("OnShow", function()
        this.edit:SetFocus()
        this.edit:HighlightText()
    end)

    self.copyFrame = frame
    return frame
end

function Chat:ShowCopyText(text, title)
    local frame = self:CreateCopyFrame()
    frame.title:SetText(title or "聊天复制")
    frame.edit:SetText(text or "")
    frame:Show()
    frame.edit:SetFocus()
    frame.edit:HighlightText()
end

function Chat:OpenHistoryCopy(count)
    count = tonumber(count) or 80
    if count < 1 then count = 1 end
    if count > HISTORY_LIMIT then count = HISTORY_LIMIT end

    local history = self.history or {}
    local total = table.getn(history)
    local first = total - count + 1
    if first < 1 then first = 1 end

    local lines = {}
    local i
    for i = first, total do
        table.insert(lines, history[i])
    end

    self:ShowCopyText(table.concat(lines, "\n"), "聊天复制")
end

function Chat:InstallSetItemRefHook()
    if self.itemRefHooked or type(SetItemRef) ~= "function" then return end
    self.itemRefHooked = true
    self.oldSetItemRef = SetItemRef

    SetItemRef = function(link, text, button)
        if link and string.sub(link, 1, 4) == "url:" then
            TTRL.Chat:ShowCopyText(string.sub(link, 5), "复制链接")
            return
        end

        if link and string.sub(link, 1, 7) == "player:" then
            local name = TTRL.Chat:NameFromPlayerLink(string.sub(link, 8))
            if name and IsShiftKeyDown and IsShiftKeyDown() and ChatFrameEditBox and ChatFrameEditBox.IsVisible and ChatFrameEditBox:IsVisible() then
                ChatFrameEditBox:Insert("|Hplayer:" .. name .. "|h[" .. name .. "]|h")
                return
            end
        end

        return TTRL.Chat.oldSetItemRef(link, text, button)
    end
end

function Chat:OnOptionChanged(key, value)
    if key == "dockCombatLog" and value == true then
        self:EnsurePrimaryChatFrameVisible()
        self:ScheduleCombatLogDock(true)
        self:EnsureNaturalChatWidth(true)
    elseif key == "mouseWheel" or key == "stickyChannels" then
        self:ApplyChatTweaks()
    elseif key == "quickBar" then
        self:RefreshQuickBar()
    end
end

function Chat:InstallSlash()
    if self.slashInstalled then return end
    self.slashInstalled = true

    SLASH_TTRLCHAT1 = "/ttrlchat"
    SlashCmdList["TTRLCHAT"] = function(msg)
        msg = string.lower(msg or "")
        if msg == "reset" or msg == "dock" or msg == "" then
            TTRL.Chat:ScheduleCombatLogDock(true)
            TTRL:Print("战斗日志已恢复到左下角聊天页签。")
        elseif string.sub(msg, 1, 4) == "copy" then
            local _, _, count = string.find(msg, "^copy%s*(%d*)")
            TTRL.Chat:OpenHistoryCopy(count)
        end
    end
end

function Chat:CreateEventFrame()
    if self.eventFrame then return end

    local eventFrame = CreateFrame("Frame", "TTRLChatEventFrame")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("UPDATE_CHAT_WINDOWS")
    eventFrame:RegisterEvent("UPDATE_FLOATING_CHAT_WINDOWS")
    eventFrame:RegisterEvent("FRIENDLIST_UPDATE")
    eventFrame:RegisterEvent("GUILD_ROSTER_UPDATE")
    eventFrame:RegisterEvent("PARTY_MEMBERS_CHANGED")
    eventFrame:RegisterEvent("RAID_ROSTER_UPDATE")
    eventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
    eventFrame:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
    eventFrame:SetScript("OnEvent", function()
        TTRL.Chat:ScanVisibleUnits()
        TTRL.Chat:InstallAddMessageHooks()
        TTRL.Chat:ApplyChatTweaks()
        TTRL.Chat:EnsurePrimaryChatFrameVisible(false)
        TTRL.Chat:RefreshQuickBar()

        if event == "PLAYER_ENTERING_WORLD" or event == "UPDATE_CHAT_WINDOWS" or event == "UPDATE_FLOATING_CHAT_WINDOWS" then
            TTRL.Chat:EnsurePrimaryChatFrameVisible(false)
            TTRL.Chat:ScheduleCombatLogDock(event == "PLAYER_ENTERING_WORLD")
            TTRL.Chat:RefreshQuickBar()
        end
    end)

    self.eventFrame = eventFrame
end

function Chat:Init()
    self.history = self.history or {}
    self:InstallSlash()
    self:InstallSetItemRefHook()
    self:InstallAddMessageHooks()
    self:ApplyChatTweaks()
    self:EnsureNaturalChatWidth()
    self:EnsurePrimaryChatFrameVisible()
    self:CreateEventFrame()
    self:ScanVisibleUnits()
    self:ScheduleCombatLogDock(true)
    self:EnsurePrimaryChatFrameVisible(false)
    self:EnsureNaturalChatWidth()
    self:RefreshQuickBar()

    TTRL:RegisterMessage("TTRL_OPTION_CHANGED", function(moduleName, key, value)
        if moduleName == "Chat" then
            TTRL.Chat:OnOptionChanged(key, value)
        end
    end)
    TTRL:RegisterMessage("TTRL_MODULES_READY", function()
        TTRL.Chat:EnsureNaturalChatWidth(true)
        TTRL.Chat:RefreshQuickBar()
    end)
    TTRL:RegisterMessage("TTRL_LAYOUT_RESET", function(id)
        if not id or id == "ChatFrame1" then
            TTRL.Chat:EnsureNaturalChatWidth(true)
            TTRL.Chat:RefreshQuickBar()
        end
    end)
end

TTRL:NewDefaults("Chat", {
    enabled = true,
    dockCombatLog = true,
    chatLinks = true,
    classColors = true,
    compactChannels = true,
    copyHistory = true,
    mouseWheel = true,
    stickyChannels = true,
    quickBar = true,
})

TTRL:NewModule("Chat", 36, function()
    TTRL.Chat:Init()
end)
