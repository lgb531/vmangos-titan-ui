TTRL.RPC = TTRL.RPC or {}

local RPC = TTRL.RPC
RPC.prefix = "TITAN"
RPC.channelName = "TTRL_RPC"
RPC.handlers = RPC.handlers or {}
RPC.pending = RPC.pending or {}
RPC.lastSend = RPC.lastSend or {}
RPC.maxPayloadLength = 220
RPC.handshakeInterval = 3
RPC.handshakeTimeout = 30
RPC.channelJoinInterval = 3

local function JoinWords(words, firstIndex)
    local text = ""
    local i
    for i = firstIndex, table.getn(words) do
        if text ~= "" then text = text .. " " end
        text = text .. tostring(words[i])
    end
    return text
end

local function ShortText(text, maxLength)
    text = tostring(text or "")
    maxLength = maxLength or 48
    if string.len(text) <= maxLength then
        return text
    end
    return string.sub(text, 1, maxLength - 3) .. "..."
end

function RPC:GetSendChatMessage()
    if ChatThrottleLib and type(ChatThrottleLib.ORIG_SendChatMessage) == "function" then
        return ChatThrottleLib.ORIG_SendChatMessage
    end

    return SendChatMessage
end

function RPC:GetChannelId()
    if not GetChannelName then return nil end

    local id = GetChannelName(self.channelName)
    id = tonumber(id)
    if id and id > 0 then
        self.channelId = id
        return id
    end

    return nil
end

function RPC:IsProtectedChannel(channel)
    if not channel then return nil end

    return string.lower(tostring(channel)) == string.lower(self.channelName)
end

function RPC:IsProtectedChannelId(channelId)
    channelId = tonumber(channelId)
    if not channelId then return nil end

    local rpcChannelId = self:GetChannelId()
    return rpcChannelId and channelId == rpcChannelId
end

function RPC:HideChannelFromChatFrames()
    if not ChatFrame_RemoveChannel then return end

    local count = NUM_CHAT_WINDOWS or 0
    local i
    for i = 1, count do
        local frame = getglobal and getglobal("ChatFrame" .. i)
        if frame then
            pcall(ChatFrame_RemoveChannel, frame, self.channelName)
        end
    end

    if DEFAULT_CHAT_FRAME then
        pcall(ChatFrame_RemoveChannel, DEFAULT_CHAT_FRAME, self.channelName)
    end
end

function RPC:InstallChannelProtection()
    if self.channelProtectionInstalled then return end
    self.channelProtectionInstalled = true

    if type(LeaveChannelByName) == "function" then
        local originalLeaveChannelByName = LeaveChannelByName
        self.originalLeaveChannelByName = originalLeaveChannelByName

        LeaveChannelByName = function(channel, a, b, c, d, e, f, g, h, i, j)
            if TTRL and TTRL.RPC and TTRL.RPC:IsProtectedChannel(channel) then
                TTRL.RPC.lastChannelLeaveBlocked = tostring(channel)
                TTRL.RPC:EnsureChannel()
                return
            end

            return originalLeaveChannelByName(channel, a, b, c, d, e, f, g, h, i, j)
        end
    end

    if type(LeaveChannelByLocalID) == "function" then
        local originalLeaveChannelByLocalID = LeaveChannelByLocalID
        self.originalLeaveChannelByLocalID = originalLeaveChannelByLocalID

        LeaveChannelByLocalID = function(channelId, a, b, c, d, e, f, g, h, i, j)
            if TTRL and TTRL.RPC and TTRL.RPC:IsProtectedChannelId(channelId) then
                TTRL.RPC.lastChannelLeaveBlocked = "#" .. tostring(channelId)
                TTRL.RPC:EnsureChannel()
                return
            end

            return originalLeaveChannelByLocalID(channelId, a, b, c, d, e, f, g, h, i, j)
        end
    end
end

function RPC:EnsureChannel()
    local id = self:GetChannelId()
    if id then
        self:HideChannelFromChatFrames()
        self.lastChannelError = nil
        return id
    end

    if not JoinChannelByName then
        self.lastChannelError = "频道 API 不可用"
        return nil
    end

    self:HideChannelFromChatFrames()

    local now = GetTime and GetTime() or 0
    if self.lastChannelJoinAt and now - self.lastChannelJoinAt < self.channelJoinInterval then
        self.lastChannelError = "等待频道加入: " .. tostring(self.channelName)
        return nil
    end

    self.lastChannelJoinAt = now
    local ok, err = pcall(JoinChannelByName, self.channelName)
    if not ok then
        self.lastChannelError = tostring(err)
        return nil
    end

    id = self:GetChannelId()
    if id then
        self:HideChannelFromChatFrames()
        self.lastChannelError = nil
        return id
    end

    self.lastChannelError = "等待频道加入: " .. tostring(self.channelName)
    return nil
end

function RPC:HandleChannelNotice(kind, deadName, channelId, channelName)
    local name = channelName or deadName
    if self:IsProtectedChannel(name) then
        self.channelId = tonumber(channelId) or self.channelId
        self:HideChannelFromChatFrames()

        if kind == "YOU_LEFT" then
            self.lastChannelLeaveBlocked = tostring(name)
            self.channelId = nil
            self.lastChannelJoinAt = nil
            self:EnsureChannel()
        end
    end
end

function RPC:Send(payload, throttleKey, throttleSeconds)
    local sender = self:GetSendChatMessage()
    if not sender then
        self.lastSendOk = nil
        self.lastSendError = "SendChatMessage 不可用"
        self.lastSendPayload = payload
        return nil
    end

    local now = GetTime and GetTime() or 0
    throttleKey = throttleKey or payload
    throttleSeconds = throttleSeconds or 0
    if throttleSeconds > 0 and self.lastSend[throttleKey] and now - self.lastSend[throttleKey] < throttleSeconds then
        self.lastSendSkipped = throttleKey
        return nil
    end

    local channelId = self:EnsureChannel()
    if not channelId then
        self.lastSendOk = nil
        self.lastSendError = self.lastChannelError or "TTRL_RPC 频道不可用"
        self.lastSendPayload = payload
        return nil
    end

    self.lastSend[throttleKey] = now
    self.lastSendPayload = payload
    self.lastSendTransport = "CHANNEL"
    self.lastSendChannel = self.channelName
    self.lastSendChannelId = channelId
    self.lastSendTarget = self.channelName .. "#" .. tostring(channelId)
    self.lastSendAt = now
    self.lastSendError = nil
    self.lastSendSkipped = nil

    local ok, err = pcall(sender, self.prefix .. " " .. payload, "CHANNEL", nil, channelId)
    if not ok then
        self.lastSendOk = nil
        self.lastSendError = tostring(err)
        return nil
    end

    self.lastSendOk = true
    return true
end

function RPC:Register(command, handler)
    self.handlers[command] = handler
end

function RPC:Dispatch(prefix, message, distribution, sender)
    local payload = message
    if prefix ~= self.prefix then
        local _, _, embedded = string.find(prefix or "", "^TITAN[%s\t]+(.+)$")
        if not embedded then
            self.lastIgnoredPrefix = prefix
            self.lastIgnoredMessage = ShortText(message, 72)
            self.lastIgnoredAt = GetTime and GetTime() or 0
            return nil
        end
        payload = embedded
    end

    self.lastReceivePrefix = prefix
    self.lastReceiveMessage = ShortText(message, 72)
    self.lastReceiveDistribution = distribution
    self.lastReceiveSender = sender
    self.lastReceiveAt = GetTime and GetTime() or 0

    local words = TTRL:SplitWords(payload)
    local command = words[1]
    if not command then
        self.lastDispatchStatus = "空命令"
        return nil
    end

    self.lastPayload = ShortText(payload, 72)
    self.lastCommand = command
    self.lastDispatchStatus = "已处理"

    if self.handlers[command] then
        self.handlers[command](words, payload, distribution, sender)
    end

    TTRL:SendMessage("TTRL_RPC_MESSAGE", command, payload)
    return true
end

function RPC:Hello(force)
    local staticVersion = TTRL.Static and TTRL.Static.GetVersion and TTRL.Static:GetVersion() or TTRL.staticVersion
    if force then
        self.lastSend["HELLO"] = nil
    end
    self:Send("HELLO " .. tostring(TTRL.protocolVersion) .. " " .. tostring(TTRL.version) .. " " .. tostring(staticVersion), "HELLO", self.handshakeInterval)
end

function RPC:RequestSellPrices(ids)
    if not ids then return end

    local chunk = "VV REQ"
    local hasItems = nil
    local i
    for i = 1, table.getn(ids) do
        local itemId = tonumber(ids[i])
        if itemId then
            local token = " " .. itemId
            if hasItems and string.len(chunk) + string.len(token) > self.maxPayloadLength then
                self:Send(chunk, chunk, 1)
                chunk = "VV REQ"
                hasItems = nil
            end
            chunk = chunk .. token
            hasItems = true
        end
    end

    if hasItems then
        self:Send(chunk, chunk, 1)
    end
end

function RPC:RequestMapPosition()
    self:Send("MAP POS", "MAP POS", 0.5)
end

function RPC:RequestCurrency(force)
    self:Send("CURRENCY BALANCE", "CURRENCY BALANCE", force and 0 or 2)
end

function RPC:RequestTargetCast()
    self:Send("TARGETCAST QUERY", "TARGETCAST QUERY", 0.2)
end

function RPC:StartHandshake()
    self:Init()
    if self.serverVersion then
        return
    end

    self.handshakeElapsed = 0
    self.handshakeTick = self.handshakeInterval
    self.handshakeAttempts = 0
    self.handshakeFrame:Show()
    self:Hello(true)
end

function RPC:Init()
    if self.frame then return end

    self:InstallChannelProtection()

    self.frame = CreateFrame("Frame", "TTRLRPCFrame")
    self.frame:RegisterEvent("CHAT_MSG_ADDON")
    self.frame:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE")
    self.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    self.frame:SetScript("OnEvent", function()
        if event == "CHAT_MSG_ADDON" then
            TTRL.RPC:Dispatch(arg1, arg2, arg3, arg4)
        elseif event == "CHAT_MSG_CHANNEL_NOTICE" then
            TTRL.RPC:HandleChannelNotice(arg1, arg4, arg8, arg9)
        elseif event == "PLAYER_ENTERING_WORLD" then
            TTRL.RPC:StartHandshake()
        end
    end)

    self.handshakeFrame = CreateFrame("Frame", "TTRLRPCHandshakeFrame")
    self.handshakeFrame:Hide()
    self.handshakeFrame:SetScript("OnUpdate", function()
        if TTRL.RPC.serverVersion then
            this:Hide()
            return
        end

        TTRL.RPC.handshakeElapsed = (TTRL.RPC.handshakeElapsed or 0) + arg1
        TTRL.RPC.handshakeTick = (TTRL.RPC.handshakeTick or 0) + arg1

        if TTRL.RPC.handshakeElapsed > TTRL.RPC.handshakeTimeout then
            this:Hide()
            return
        end

        if TTRL.RPC.handshakeTick >= TTRL.RPC.handshakeInterval then
            TTRL.RPC.handshakeTick = 0
            TTRL.RPC.handshakeAttempts = (TTRL.RPC.handshakeAttempts or 0) + 1
            TTRL.RPC:Hello(true)
        end
    end)

    self:Register("HELLO", function(words)
        TTRL.RPC.serverVersion = JoinWords(words, 2)
        if TTRL.RPC.handshakeFrame then
            TTRL.RPC.handshakeFrame:Hide()
        end
    end)

    self:Register("CURRENCY", function(words)
        if words[2] == "SHARD" and words[3] then
            TTRL.Cache:SetCurrency("SHARD", tonumber(words[3]) or 0)
        end
    end)

    self:Register("MAP", function(words, payload)
        TTRL.RPC.lastMapPayload = payload
        TTRL:SendMessage("TTRL_MAP_POSITION", payload)
    end)

    self:Register("TARGETCAST", function(words)
        if TTRL.UnitFrames and TTRL.UnitFrames.HandleTargetCastMessage then
            TTRL.UnitFrames:HandleTargetCastMessage(words)
        end
    end)
end

TTRL:NewDefaults("RPC", {
    enabled = true,
})

TTRL:NewModule("RPC", 10, function()
    TTRL.RPC:Init()
end)
