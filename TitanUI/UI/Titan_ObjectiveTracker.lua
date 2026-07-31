TTRL.ObjectiveTracker = TTRL.ObjectiveTracker or {}

local Tracker = TTRL.ObjectiveTracker

local TRACKER_FRAME_WIDTH = 260
local TRACKER_FRAME_HEIGHT = 320
local TRACKER_MINIMAP_GAP = 10
local TRACKER_AURA_GAP = 16
local TRACKER_DEFAULT_Y = -(210 + TRACKER_AURA_GAP)

local function GetFrame(name)
    return getglobal and getglobal(name) or nil
end

function Tracker:GetTrackerFrame()
    return GetFrame("pfQuestMapTracker") or QuestWatchFrame
end

function Tracker:CreateAnchor()
    if self.frame then return end

    local frame = CreateFrame("Frame", "TTRLObjectiveTrackerFrame", UIParent)
    frame:SetWidth(TRACKER_FRAME_WIDTH)
    frame:SetHeight(TRACKER_FRAME_HEIGHT)
    frame:SetPoint("TOPRIGHT", TTRLMinimapFrame or UIParent, TTRLMinimapFrame and "TOPLEFT" or "TOPRIGHT", -TRACKER_MINIMAP_GAP, TRACKER_DEFAULT_Y)
    frame:SetFrameStrata("MEDIUM")
    frame:SetFrameLevel(10)
    frame:SetMovable(true)
    frame:EnableMouse(false)
    if frame.SetClampedToScreen then frame:SetClampedToScreen(true) end

    self.frame = frame
end

function Tracker:AnchorNativeQuestWatch()
    if not self.frame or not QuestWatchFrame then return end

    QuestWatchFrame:SetParent(self.frame)
    QuestWatchFrame:ClearAllPoints()
    QuestWatchFrame:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", 0, 0)
    QuestWatchFrame:SetWidth(TRACKER_FRAME_WIDTH)
    if QuestWatchFrame.SetFrameLevel then
        QuestWatchFrame:SetFrameLevel((self.frame:GetFrameLevel() or 10) + 1)
    end
end

function Tracker:AnchorPfQuestTracker()
    local tracker = GetFrame("pfQuestMapTracker")
    if not self.frame or not tracker then return end

    -- pfQuest 会自己根据任务内容调整宽高；这里只接管位置，不拉伸它的内容区域。
    tracker:SetParent(self.frame)
    tracker:ClearAllPoints()
    tracker:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", 0, 0)
end

function Tracker:AnchorQuestTimer()
    if not self.frame or not QuestTimerFrame then return end

    -- 限时任务计时也属于任务追踪区域，放在追踪列表上方，避免落回小地图附近。
    QuestTimerFrame:SetParent(self.frame)
    QuestTimerFrame:ClearAllPoints()
    QuestTimerFrame:SetPoint("BOTTOMRIGHT", self.frame, "TOPRIGHT", 0, 8)
end

function Tracker:AnchorTrackers()
    if not self.frame then return end

    self:AnchorNativeQuestWatch()
    self:AnchorPfQuestTracker()
    self:AnchorQuestTimer()
end

function Tracker:RegisterLayoutFrame()
    if not TTRL.Layout or not TTRL.Layout.RegisterFrame or not self.frame then return end

    TTRL.Layout:RegisterFrame("TTRLObjectiveTrackerFrame", self.frame, {
        label = "任务追踪",
        group = "任务",
        default = {
            point = "TOPRIGHT",
            relativeTo = "TTRLMinimapFrame",
            relativePoint = "TOPLEFT",
            -- 默认在小地图模块左侧；上方留给 Buff/Debuff，右侧和小地图保持 10px 间距。
            x = -TRACKER_MINIMAP_GAP,
            y = TRACKER_DEFAULT_Y,
            scale = 1,
        },
        overlayPadX = 4,
        overlayTop = 4,
        overlayBottom = 4,
    })
end

function Tracker:Apply()
    self:CreateAnchor()
    self:AnchorTrackers()
    self:RegisterLayoutFrame()

    if TTRL.Layout and TTRL.Layout.RefreshOverlays then
        TTRL.Layout:RefreshOverlays()
    end
end

function Tracker:InstallHooks()
    if self.hooksInstalled then return end
    self.hooksInstalled = true

    if QuestWatch_Update then
        self.oldQuestWatchUpdate = QuestWatch_Update
        QuestWatch_Update = function(a1, a2, a3, a4, a5)
            local result = TTRL.ObjectiveTracker.oldQuestWatchUpdate(a1, a2, a3, a4, a5)
            TTRL.ObjectiveTracker:AnchorTrackers()
            return result
        end
    end
end

function Tracker:InstallEvents()
    if self.eventFrame then return end

    local frame = CreateFrame("Frame", "TTRLObjectiveTrackerEventFrame")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("QUEST_WATCH_UPDATE")
    frame:RegisterEvent("QUEST_LOG_UPDATE")
    frame:RegisterEvent("QUEST_TIMER_UPDATE")
    frame:SetScript("OnEvent", function()
        TTRL.ObjectiveTracker:Apply()
    end)

    self.eventFrame = frame
end

function Tracker:InstallTicker()
    if self.ticker then return end

    -- pfQuest 会在显示/刷新时恢复自己的位置；短间隔校准让它跟随 TTRL 编辑锚点。
    local ticker = CreateFrame("Frame", "TTRLObjectiveTrackerTicker")
    ticker:SetScript("OnUpdate", function()
        local now = GetTime and GetTime() or 0
        if (this.nextUpdate or 0) > now then return end
        this.nextUpdate = now + 0.35
        TTRL.ObjectiveTracker:AnchorTrackers()
    end)
    self.ticker = ticker
end

function Tracker:Init()
    self:Apply()
    self:InstallHooks()
    self:InstallEvents()
    self:InstallTicker()

    TTRL:RegisterMessage("TTRL_PROFILE_CHANGED", function()
        TTRL.ObjectiveTracker:Apply()
    end)

    TTRL:RegisterMessage("TTRL_EDIT_MODE_CHANGED", function()
        TTRL.ObjectiveTracker:Apply()
    end)
end

TTRL:NewDefaults("ObjectiveTracker", {
    enabled = true,
})

TTRL:NewModule("ObjectiveTracker", 39, function()
    TTRL.ObjectiveTracker:Init()
end)
