TTRL.Diagnostics = TTRL.Diagnostics or {}

local Diagnostics = TTRL.Diagnostics
Diagnostics.errors = Diagnostics.errors or {}
Diagnostics.maxErrors = 30

function Diagnostics:Capture(message)
    TTRL_DIAGNOSTICS = TTRL_DIAGNOSTICS or {}
    TTRL_DIAGNOSTICS.errors = TTRL_DIAGNOSTICS.errors or {}

    local record = {
        time = date and date("%H:%M:%S") or "",
        message = tostring(message),
    }

    table.insert(self.errors, record)
    table.insert(TTRL_DIAGNOSTICS.errors, record)

    while table.getn(self.errors) > self.maxErrors do
        table.remove(self.errors, 1)
    end
    while table.getn(TTRL_DIAGNOSTICS.errors) > self.maxErrors do
        table.remove(TTRL_DIAGNOSTICS.errors, 1)
    end
end

function Diagnostics:InstallErrorHandler()
    if self.errorHandlerInstalled or not seterrorhandler or not geterrorhandler then return end
    self.errorHandlerInstalled = true
    self.oldErrorHandler = geterrorhandler()

    seterrorhandler(function(message)
        if TTRL and TTRL.Diagnostics then
            TTRL.Diagnostics:Capture(message)
        end
        if TTRL.Diagnostics.oldErrorHandler then
            TTRL.Diagnostics.oldErrorHandler(message)
        end
    end)
end

function Diagnostics:CreatePanel()
    if self.panel then return end

    local panel = TTRL.Style:CreatePanel("TTRLDiagnosticsFrame", UIParent, 500, 360)
    panel:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    panel:Hide()

    panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    panel.title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -14)
    panel.title:SetText("TTRL 诊断")

    panel.close = TTRL.Style:CreateButton("TTRLDiagnosticsCloseButton", panel, "关闭", 56, 22)
    panel.close:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -12, -10)
    panel.close:SetScript("OnClick", function()
        TTRL.Diagnostics.panel:Hide()
    end)

    panel.edit = TTRL.Style:CreateButton("TTRLDiagnosticsEditButton", panel, "编辑模式", 82, 22)
    panel.edit:SetPoint("RIGHT", panel.close, "LEFT", -8, 0)
    panel.edit:SetScript("OnClick", function()
        if TTRL.EditMode then
            TTRL.EditMode:Toggle()
            TTRL.Diagnostics:RefreshPanel()
        end
    end)

    panel.lines = {}
    local i
    for i = 1, 16 do
        local line = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        line:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -42 - (i - 1) * 18)
        line:SetWidth(462)
        line:SetJustifyH("LEFT")
        panel.lines[i] = line
    end

    self.panel = panel
end

function Diagnostics:SetLine(index, text, r, g, b)
    local line = self.panel and self.panel.lines and self.panel.lines[index]
    if not line then return end
    line:SetText(text or "")
    line:SetTextColor(r or 0.86, g or 0.86, b or 0.86)
end

function Diagnostics:RefreshPanel()
    self:CreatePanel()

    local status = TTRL:GetStatus()
    local line = 1
    self:SetLine(line, "版本: " .. tostring(status.version) .. "    协议: " .. tostring(status.protocolVersion) .. "    静态数据: " .. tostring(status.staticVersion), 1, 0.82, 0)
    line = line + 1
    self:SetLine(line, "模块: " .. tostring(status.loadedCount) .. "/" .. tostring(status.moduleCount) .. " 已加载，失败 " .. tostring(status.failedCount), 0.7, 0.9, 1)
    line = line + 1

    local shard = TTRL.Cache and TTRL.Cache:GetCurrency("SHARD") or 0
    local server = TTRL.RPC and TTRL.RPC.serverVersion or "未握手"
    local attempts = TTRL.RPC and TTRL.RPC.handshakeAttempts or 0
    self:SetLine(line, "泰坦碎片: " .. tostring(shard) .. "    服务端: " .. tostring(server) .. "    握手: " .. tostring(attempts), 0.7, 0.9, 1)
    line = line + 1

    local sendStatus = "未知"
    if TTRL.RPC then
        if TTRL.RPC.lastSendOk then
            sendStatus = "成功"
        elseif TTRL.RPC.lastSendError then
            sendStatus = "失败: " .. tostring(TTRL.RPC.lastSendError)
        elseif TTRL.RPC.lastSendSkipped then
            sendStatus = "节流: " .. tostring(TTRL.RPC.lastSendSkipped)
        end
    end
    local sendTarget = TTRL.RPC and TTRL.RPC.lastSendTarget or ""
    self:SetLine(line, "RPC发送: " .. sendStatus .. "    通道: " .. tostring(sendTarget) .. "    最近: " .. tostring(TTRL.RPC and TTRL.RPC.lastSendPayload or ""), 0.62, 0.78, 1)
    line = line + 1

    local recvPrefix = TTRL.RPC and TTRL.RPC.lastReceivePrefix or ""
    local recvMessage = TTRL.RPC and TTRL.RPC.lastReceiveMessage or ""
    local recvStatus = TTRL.RPC and TTRL.RPC.lastDispatchStatus or ""
    self:SetLine(line, "RPC接收: " .. tostring(recvPrefix) .. "    " .. tostring(recvStatus) .. "    " .. tostring(recvMessage), 0.62, 0.78, 1)
    line = line + 1

    local leaveBlocked = TTRL.RPC and TTRL.RPC.lastChannelLeaveBlocked or "无"
    local ignoredPrefix = TTRL.RPC and TTRL.RPC.lastIgnoredPrefix or "无"
    self:SetLine(line, "RPC频道: " .. tostring(TTRL.RPC and TTRL.RPC.channelName or "") .. "    拦截退出: " .. tostring(leaveBlocked) .. "    忽略: " .. tostring(ignoredPrefix), 0.62, 0.78, 1)
    line = line + 1

    local debugIds = TTRL.DebugIDs and TTRL.DebugIDs:IsShown()
    self:SetLine(line, "调试 ID: " .. (debugIds and "开启" or "关闭"), debugIds and 0.45 or 0.70, debugIds and 0.85 or 0.70, debugIds and 1.00 or 0.70)
    line = line + 1

    local conflicts = TTRL.Compat and TTRL.Compat:GetLoadedConflicts() or {}
    if table.getn(conflicts) > 0 then
        self:SetLine(line, "已加载的潜在冲突插件:", 1, 0.45, 0.25)
        line = line + 1
        local i
        for i = 1, table.getn(conflicts) do
            if line > 13 then break end
            self:SetLine(line, "- " .. conflicts[i].label .. ": " .. conflicts[i].impact, 0.95, 0.75, 0.45)
            line = line + 1
        end
    else
        self:SetLine(line, "未检测到强冲突 UI 插件。", 0.5, 1, 0.6)
        line = line + 1
    end

    self:SetLine(line, "最近错误:", 1, 0.82, 0)
    line = line + 1

    local start = table.getn(self.errors) - 3
    if start < 1 then start = 1 end
    local i
    for i = start, table.getn(self.errors) do
        if line > 16 then break end
        self:SetLine(line, tostring(self.errors[i].time) .. " " .. tostring(self.errors[i].message), 1, 0.4, 0.4)
        line = line + 1
    end

    while line <= 16 do
        self:SetLine(line, "")
        line = line + 1
    end
end

function Diagnostics:Toggle()
    self:CreatePanel()
    self:RefreshPanel()
    if self.panel:IsShown() then
        self.panel:Hide()
    else
        self.panel:Show()
    end
end

function Diagnostics:PrintSlashHelp()
    TTRL:Print("可用命令:")
    TTRL:Print("/titan - 显示这份命令列表")
    TTRL:Print("/titan debug - 打开/关闭诊断面板")
    TTRL:Print("/titan edit - 打开/关闭编辑模式")
    TTRL:Print("/titan lock - 退出编辑模式")
    TTRL:Print("/titan reset - 重置布局并重新载入界面")
    TTRL:Print("/titan idshow - 打开/关闭调试 ID 显示")
    TTRL:Print("/titan showprice <物品ID> - 请求物品售价")
    TTRL:Print("/titan map - 请求当前位置")
    TTRL:Print("/titan currency - 请求货币余额")
    TTRL:Print("/titan chat - 恢复战斗日志到左下角聊天页签")
end

function Diagnostics:InstallSlashCommands()
    SLASH_TITAN1 = "/titan"
    SlashCmdList["TITAN"] = function(msg)
        msg = string.lower(msg or "")
        local words = TTRL:SplitWords(msg)
        local command = words[1]

        if not command or command == "" then
            TTRL.Diagnostics:PrintSlashHelp()
        elseif command == "debug" then
            TTRL.Diagnostics:Toggle()
        elseif command == "edit" then
            TTRL.EditMode:Toggle()
        elseif command == "lock" then
            TTRL.EditMode:SetActive(nil)
        elseif command == "reset" then
            if TTRL.Layout then TTRL.Layout:Reset() end
            if ReloadUI then
                TTRL:Print("布局已重置，正在重新载入界面。")
                ReloadUI()
            else
                TTRL:Print("布局已重置。")
            end
        elseif command == "idshow" then
            TTRL.DebugIDs:Toggle()
        elseif command == "showprice" then
            local itemId = tonumber(words[2])
            if itemId then
                TTRL.ItemInfo:RequestSellPrice(itemId)
                TTRL:Print("已请求物品售价: " .. itemId)
            else
                TTRL:Print("用法: /titan showprice <物品ID>")
            end
        elseif command == "map" then
            TTRL.RPC:RequestMapPosition()
            TTRL:Print("已请求当前位置。")
        elseif command == "currency" then
            TTRL.RPC:RequestCurrency()
            TTRL:Print("已请求货币余额。")
        elseif command == "chat" then
            if TTRL.Chat and TTRL.Chat.ScheduleCombatLogDock then
                TTRL.Chat:ScheduleCombatLogDock(true)
                TTRL:Print("战斗日志已恢复到左下角聊天页签。")
            end
        else
            TTRL:Print("未知命令，输入 /titan 查看可用命令。")
        end
    end
end

TTRL:NewDefaults("Diagnostics", {
    enabled = true,
})

TTRL:NewModule("Diagnostics", 20, function()
    TTRL.Diagnostics:InstallErrorHandler()
    TTRL.Diagnostics:InstallSlashCommands()
end)
