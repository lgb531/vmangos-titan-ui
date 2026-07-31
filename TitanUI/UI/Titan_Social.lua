TTRL.Social = TTRL.Social or {}

local Social = TTRL.Social

function Social:GetOption(key)
    if TTRL.Profile and TTRL.Profile.GetOption then
        return TTRL.Profile:GetOption("Social", key)
    end
    return nil
end

function Social:IsEnabled()
    return self:GetOption("enabled") == true
end

function Social:GetFrame(name)
    return getglobal and getglobal(name) or nil
end

function Social:ClassToken(className, classToken)
    if TTRL.Chat and TTRL.Chat.ClassToken then
        return TTRL.Chat:ClassToken(className, classToken)
    end
    return classToken
end

function Social:StorePlayerClass(name, className, classToken)
    if TTRL.Chat and TTRL.Chat.StorePlayerClass then
        TTRL.Chat:StorePlayerClass(name, className, classToken)
    end
end

function Social:GetClassColor(classToken)
    if classToken and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classToken] then
        return RAID_CLASS_COLORS[classToken]
    end
    return nil
end

function Social:SetFontColor(fontString, color, alpha)
    if fontString and color and fontString.SetTextColor then
        fontString:SetTextColor(color.r, color.g, color.b, alpha or 1)
    end
end

function Social:SetGray(fontString, alpha)
    if fontString and fontString.SetTextColor then
        fontString:SetTextColor(0.60, 0.60, 0.60, alpha or 0.75)
    end
end

function Social:ColorGuildFrame()
    if not self:IsEnabled() or self:GetOption("guildClassColors") ~= true then return end
    if not GetGuildRosterInfo or not GuildListScrollFrame then return end

    local offset = FauxScrollFrame_GetOffset and FauxScrollFrame_GetOffset(GuildListScrollFrame) or 0
    local playerZone = GetRealZoneText and GetRealZoneText() or nil
    local _, _, playerRankIndex = GetGuildInfo and GetGuildInfo("player")
    local maxRows = GUILDMEMBERS_TO_DISPLAY or 13
    local i

    for i = 1, maxRows do
        local name, rank, rankIndex, level, className, zone, note, officerNote, online = GetGuildRosterInfo(offset + i)
        if name then
            local classToken = self:ClassToken(className)
            local classColor = self:GetClassColor(classToken)
            local alpha = online and 1 or 0.50
            self:StorePlayerClass(name, className, classToken)

            self:SetFontColor(self:GetFrame("GuildFrameButton" .. i .. "Name"), classColor, alpha)
            self:SetFontColor(self:GetFrame("GuildFrameButton" .. i .. "Class"), classColor, alpha)
            self:SetFontColor(self:GetFrame("GuildFrameGuildStatusButton" .. i .. "Name"), classColor, alpha)

            local levelText = self:GetFrame("GuildFrameButton" .. i .. "Level")
            if level and levelText and GetDifficultyColor then
                local levelColor = GetDifficultyColor(level)
                levelText:SetTextColor(levelColor.r + 0.2, levelColor.g + 0.2, levelColor.b + 0.2, alpha)
            end

            local zoneText = self:GetFrame("GuildFrameButton" .. i .. "Zone")
            if zoneText and zone and playerZone and zone == playerZone then
                zoneText:SetTextColor(0.50, 1, 1, alpha)
            end

            local rankText = self:GetFrame("GuildFrameGuildStatusButton" .. i .. "Rank")
            if rankText and rankIndex and playerRankIndex and rankIndex == playerRankIndex then
                rankText:SetTextColor(0.50, 1, 1, alpha)
            end
        end
    end
end

function Social:ColorFriendsFrame()
    if not self:IsEnabled() or self:GetOption("friendsClassColors") ~= true then return end
    if not GetFriendInfo or not FriendsFrameFriendsScrollFrame then return end

    local offset = FauxScrollFrame_GetOffset and FauxScrollFrame_GetOffset(FriendsFrameFriendsScrollFrame) or 0
    local playerZone = GetRealZoneText and GetRealZoneText() or nil
    local maxRows = FRIENDS_TO_DISPLAY or 19
    local i

    for i = 1, maxRows do
        local name, level, className, zone, connected, status = GetFriendInfo(offset + i)
        if name and name ~= UNKNOWN then
            local friendName = self:GetFrame("FriendsFrameFriendButton" .. i .. "ButtonTextName")
            local friendLocation = self:GetFrame("FriendsFrameFriendButton" .. i .. "ButtonTextNameLocation") or self:GetFrame("FriendsFrameFriendButton" .. i .. "ButtonTextLocation")
            local friendInfo = self:GetFrame("FriendsFrameFriendButton" .. i .. "ButtonTextInfo")

            if connected then
                local classToken = self:ClassToken(className)
                local classColor = self:GetClassColor(classToken)
                self:StorePlayerClass(name, className, classToken)
                self:SetFontColor(friendName, classColor, 1)

                if friendLocation and zone and playerZone and zone == playerZone then
                    friendLocation:SetTextColor(0.50, 1, 1, 1)
                elseif friendLocation then
                    friendLocation:SetTextColor(0.82, 0.82, 0.82, 1)
                end

                if friendInfo and level and GetDifficultyColor then
                    local levelColor = GetDifficultyColor(tonumber(level))
                    friendInfo:SetTextColor(levelColor.r, levelColor.g, levelColor.b, 1)
                end
            else
                self:SetGray(friendName, 0.72)
                self:SetGray(friendLocation, 0.72)
                self:SetGray(friendInfo, 0.72)
            end
        end
    end
end

function Social:ColorWhoFrame()
    if not self:IsEnabled() or self:GetOption("whoClassColors") ~= true then return end
    if not GetWhoInfo or not WhoListScrollFrame then return end

    local offset = FauxScrollFrame_GetOffset and FauxScrollFrame_GetOffset(WhoListScrollFrame) or 0
    local playerZone = GetRealZoneText and GetRealZoneText() or nil
    local playerRace = UnitRace and UnitRace("player") or nil
    local playerGuild = GetGuildInfo and GetGuildInfo("player") or nil
    local selected = WhoFrameDropDown and UIDropDownMenu_GetSelectedID and UIDropDownMenu_GetSelectedID(WhoFrameDropDown)
    local maxRows = WHOS_TO_DISPLAY or 17
    local i

    for i = 1, maxRows do
        local name, guild, level, race, className, zone = GetWhoInfo(offset + i)
        if name then
            local classToken = self:ClassToken(className)
            local classColor = self:GetClassColor(classToken)
            self:StorePlayerClass(name, className, classToken)

            self:SetFontColor(self:GetFrame("WhoFrameButton" .. i .. "Class"), classColor, 1)

            local levelText = self:GetFrame("WhoFrameButton" .. i .. "Level")
            if level and levelText and GetDifficultyColor then
                local levelColor = GetDifficultyColor(level)
                levelText:SetTextColor(levelColor.r, levelColor.g, levelColor.b)
            end

            local variableText = self:GetFrame("WhoFrameButton" .. i .. "Variable")
            if variableText then
                if selected == 1 and zone and playerZone and zone == playerZone then
                    variableText:SetTextColor(0.50, 1, 1)
                elseif selected == 2 and guild and playerGuild and guild == playerGuild then
                    variableText:SetTextColor(0.50, 1, 1)
                elseif selected == 3 and race and playerRace and race == playerRace then
                    variableText:SetTextColor(0.50, 1, 1)
                else
                    variableText:SetTextColor(1, 1, 1)
                end
            end
        end
    end
end

function Social:ModernizeFrames()
    if not self:IsEnabled() or self:GetOption("modernFrames") ~= true then return end

    local bg = self:GetFrame("FriendsFrameBg")
    if bg and bg.SetTexture then
        bg:SetTexture("Interface\\Tooltips\\UI-Tooltip-Background")
        if bg.SetVertexColor then bg:SetVertexColor(0.03, 0.04, 0.05, 0.92) end
    end

    if FriendsFrameTitleText and FriendsFrameTitleText.SetTextColor then
        FriendsFrameTitleText:SetTextColor(1, 0.82, 0)
    end
    if GuildFrameTitleText and GuildFrameTitleText.SetTextColor then
        GuildFrameTitleText:SetTextColor(1, 0.82, 0)
    end
end

function Social:HookGlobal(name, callback)
    if not name or not callback or not getglobal or not setglobal then return end
    self.hooks = self.hooks or {}
    if self.hooks[name] then return end

    local oldFunc = getglobal(name)
    if type(oldFunc) ~= "function" then return end

    self.hooks[name] = true
    setglobal(name, function(a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13, a14, a15, a16)
        local r1, r2, r3, r4, r5, r6, r7, r8, r9, r10, r11, r12, r13, r14, r15, r16 = oldFunc(a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13, a14, a15, a16)
        callback()
        return r1, r2, r3, r4, r5, r6, r7, r8, r9, r10, r11, r12, r13, r14, r15, r16
    end)
end

function Social:HookUpdates()
    self:HookGlobal("GuildStatus_Update", function() TTRL.Social:ColorGuildFrame() end)
    self:HookGlobal("FriendsList_Update", function() TTRL.Social:ColorFriendsFrame() end)
    self:HookGlobal("WhoList_Update", function() TTRL.Social:ColorWhoFrame() end)
    self:HookGlobal("FriendsFrame_Update", function() TTRL.Social:ModernizeFrames() end)
end

function Social:RefreshAll()
    self:ModernizeFrames()
    self:ColorGuildFrame()
    self:ColorFriendsFrame()
    self:ColorWhoFrame()
end

function Social:CreateEventFrame()
    if self.eventFrame then return end

    local frame = CreateFrame("Frame", "TTRLSocialEventFrame")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("ADDON_LOADED")
    frame:RegisterEvent("FRIENDLIST_UPDATE")
    frame:RegisterEvent("GUILD_ROSTER_UPDATE")
    frame:RegisterEvent("WHO_LIST_UPDATE")
    frame:SetScript("OnEvent", function()
        TTRL.Social:HookUpdates()
        if event == "PLAYER_ENTERING_WORLD" and GuildRoster and GetGuildInfo and GetGuildInfo("player") then
            pcall(GuildRoster)
        end
        TTRL.Social:RefreshAll()
    end)

    self.eventFrame = frame
end

function Social:OnOptionChanged()
    self:RefreshAll()
end

function Social:Init()
    self:HookUpdates()
    self:CreateEventFrame()
    self:RefreshAll()

    TTRL:RegisterMessage("TTRL_OPTION_CHANGED", function(moduleName)
        if moduleName == "Social" then
            TTRL.Social:OnOptionChanged()
        end
    end)
end

TTRL:NewDefaults("Social", {
    enabled = true,
    modernFrames = true,
    friendsClassColors = true,
    guildClassColors = true,
    whoClassColors = true,
})

TTRL:NewModule("Social", 37, function()
    TTRL.Social:Init()
end)
