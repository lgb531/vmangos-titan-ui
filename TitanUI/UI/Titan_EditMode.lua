TTRL.EditMode = TTRL.EditMode or {}

local EditMode = TTRL.EditMode
EditMode.active = nil

function EditMode:RegisterDefaultFrames()
    if self.registered then return end
    self.registered = true

    -- 默认纳入编辑模式的框体列表：
    -- 第 1 个是布局保存 id，第 2 个是实际 Frame 名字，第 3/4 个是编辑框显示名称和分组。
    local frames = {
        { "PlayerFrame", "PlayerFrame", "玩家头像", "单位框架" },
        { "TargetFrame", "TargetFrame", "目标头像", "单位框架" },
        { "TargetofTargetFrame", "TargetofTargetFrame", "目标的目标", "单位框架", { point = "TOPRIGHT", relativeTo = "TargetFrame", relativePoint = "BOTTOMRIGHT", x = -3, y = 28, scale = 1 }, { padX = 4, top = 8, bottom = 4 } },
        { "PetFrame", "PetFrame", "宠物头像", "单位框架" },
        { "CastingBarFrame", "CastingBarFrame", "玩家施法条", "施法条" },
        -- 小地图最后一组 padX/top/bottom 是编辑模式选框外扩，不是小地图真实位置。
        { "TTRLMinimapFrame", "TTRLMinimapFrame", "小地图", "地图", { point = "TOPRIGHT", relativeTo = "UIParent", relativePoint = "TOPRIGHT", x = -12, y = -8, scale = 1 }, { padX = 4, top = 8, bottom = 4 } },
        -- 增益/减益默认贴在 TTRLMinimapFrame 模块外框左侧，x=-10 表示和小地图模块边框间隔 10px。
        { "TTRLAurasFrame", "TTRLAurasFrame", "增益/减益", "光环", { point = "TOPRIGHT", relativeTo = "TTRLMinimapFrame", relativePoint = "TOPLEFT", x = -10, y = 0, scale = 1 }, { padX = 4, top = 4, bottom = 4 } },
        { "TTRLObjectiveTrackerFrame", "TTRLObjectiveTrackerFrame", "任务追踪", "任务", { point = "TOPRIGHT", relativeTo = "TTRLMinimapFrame", relativePoint = "TOPLEFT", x = -10, y = -226, scale = 1 }, { padX = 4, top = 4, bottom = 4 } },
        { "TTRLDurabilityFrame", "TTRLDurabilityFrame", "装备耐久", "系统", { point = "TOPRIGHT", relativeTo = "TTRLMinimapFrame", relativePoint = "BOTTOMRIGHT", x = 0, y = -10, scale = 1 }, { padX = 4, top = 4, bottom = 4 } },
        { "ChatFrame1", "ChatFrame1", "聊天窗口", "聊天", false, { padX = 6, top = 18, bottom = 6 }, { resizable = true, minWidth = 220, minHeight = 80, chatWindowId = 1 } },
        { "TTRLBagsFrame", "TTRLBagsFrame", "TTRL 行囊", "背包" },
        { "TTRLBankFrame", "TTRLBankFrame", "TTRL 银行", "背包" },
        { "TTRLKeyringFrame", "TTRLKeyringFrame", "TTRL 钥匙链", "背包" },
    }

    local i
    for i = 1, table.getn(frames) do
        local options = {
            label = frames[i][3],
            group = frames[i][4],
            default = frames[i][5],
            overlayPadX = frames[i][6] and frames[i][6].padX,
            overlayTop = frames[i][6] and frames[i][6].top,
            overlayBottom = frames[i][6] and frames[i][6].bottom,
        }
        if frames[i][7] then
            local key, value
            for key, value in pairs(frames[i][7]) do
                options[key] = value
            end
        end
        TTRL.Layout:RegisterFrame(frames[i][1], frames[i][2], options)
    end
end

function EditMode:CreateToolbar()
    if self.toolbar then return end

    -- 顶部工具条只在编辑模式开启时显示，用来保存退出、重置布局、开关网格和吸附。
    local toolbar = CreateFrame("Frame", "TTRLEditModeToolbar", UIParent)
    toolbar:SetWidth(470)
    toolbar:SetHeight(44)
    toolbar:SetPoint("TOP", UIParent, "TOP", 0, -38)
    toolbar:SetFrameStrata("TOOLTIP")
    toolbar:SetFrameLevel(90)
    toolbar:EnableMouse(true)
    TTRL.Style:ApplyBackdrop(toolbar)
    toolbar:Hide()

    toolbar.title = toolbar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    toolbar.title:SetPoint("LEFT", toolbar, "LEFT", 14, 0)
    toolbar.title:SetText("泰坦编辑模式")
    toolbar.title:SetTextColor(1, 0.82, 0)

    toolbar.done = TTRL.Style:CreateButton("TTRLEditModeDoneButton", toolbar, "保存", 54, 22)
    toolbar.done:SetPoint("RIGHT", toolbar, "RIGHT", -10, 0)
    toolbar.done:SetScript("OnClick", function()
        TTRL.EditMode:SetActive(nil)
    end)

    toolbar.reset = TTRL.Style:CreateButton("TTRLEditModeResetButton", toolbar, "重置", 54, 22)
    toolbar.reset:SetPoint("RIGHT", toolbar.done, "LEFT", -6, 0)
    toolbar.reset:SetScript("OnClick", function()
        if TTRL.Layout then
            TTRL.Layout:Reset()
            TTRL.Layout:RefreshOverlays()
        end
        if ReloadUI then
            TTRL:Print("布局已重置，正在重新载入界面。")
            ReloadUI()
        end
    end)

    toolbar.snap = TTRL.Style:CreateButton("TTRLEditModeSnapButton", toolbar, "吸附", 54, 22)
    toolbar.snap:SetPoint("RIGHT", toolbar.reset, "LEFT", -6, 0)
    toolbar.snap:SetScript("OnClick", function()
        local value = TTRL.Profile:GetOption("EditMode", "snapToGrid") == true
        TTRL.Profile:SetOption("EditMode", "snapToGrid", not value)
        TTRL.EditMode:RefreshToolbar()
    end)

    toolbar.grid = TTRL.Style:CreateButton("TTRLEditModeGridButton", toolbar, "网格", 54, 22)
    toolbar.grid:SetPoint("RIGHT", toolbar.snap, "LEFT", -6, 0)
    toolbar.grid:SetScript("OnClick", function()
        local value = TTRL.Profile:GetOption("EditMode", "showGrid") == true
        TTRL.Profile:SetOption("EditMode", "showGrid", not value)
        TTRL.EditMode:RefreshToolbar()
    end)

    toolbar.size = toolbar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    toolbar.size:SetPoint("RIGHT", toolbar.grid, "LEFT", -10, 0)
    toolbar.size:SetTextColor(0.72, 0.82, 0.92)

    self.toolbar = toolbar
end

function EditMode:RefreshToolbar()
    self:CreateToolbar()

    -- 这里同步按钮文字，实际选项值存在 TTRL_Profile 的 EditMode 分组里。
    local grid = TTRL.Profile:GetOption("EditMode", "showGrid") == true
    local snap = TTRL.Profile:GetOption("EditMode", "snapToGrid") == true
    local gridSize = TTRL.Profile:GetOption("EditMode", "gridSize") or 16

    if self.toolbar.grid and self.toolbar.grid.text then
        self.toolbar.grid.text:SetText(grid and "网格开" or "网格关")
    end
    if self.toolbar.snap and self.toolbar.snap.text then
        self.toolbar.snap.text:SetText(snap and "吸附开" or "吸附关")
    end
    if self.toolbar.size then
        self.toolbar.size:SetText("间距 " .. tostring(gridSize))
    end
end

function EditMode:SetActive(active)
    -- active=true 时 Layout 会显示黄色编辑框；关闭时只隐藏编辑框，不改变已经保存的位置。
    self.active = active == true
    self:CreateToolbar()

    if self.active then
        self:RefreshToolbar()
        self.toolbar:Show()
        TTRL:Print("编辑模式已开启。")
    else
        if self.toolbar then self.toolbar:Hide() end
        TTRL:Print("编辑模式已关闭。")
    end

    TTRL:SendMessage("TTRL_EDIT_MODE_CHANGED", self.active)
    if TTRL.Layout and TTRL.Layout.RefreshOverlays then
        TTRL.Layout:RefreshOverlays()
    end
end

function EditMode:Toggle()
    self:SetActive(not self.active)
end

function EditMode:InstallTicker()
    if self.ticker then return end

    -- 部分框体在插件初始化时还没创建，所以这里短间隔尝试补注册 pending 框体。
    local ticker = CreateFrame("Frame", "TTRLEditModeTicker")
    ticker:SetScript("OnUpdate", function()
        if (this.tick or 0) > (GetTime and GetTime() or 0) then return end
        this.tick = (GetTime and GetTime() or 0) + 0.15
        if TTRL.Layout then
            TTRL.Layout:TryPending()
            if TTRL.EditMode.active then
                TTRL.Layout:RefreshOverlays()
            end
        end
    end)
    self.ticker = ticker
end

function EditMode:Init()
    -- 编辑模式初始化顺序：先注册框体，再创建工具条和计时器，最后刷新编辑框。
    self:RegisterDefaultFrames()
    self:CreateToolbar()
    self:InstallTicker()
    TTRL.Layout:RefreshOverlays()

    TTRL:RegisterMessage("TTRL_OPTION_CHANGED", function(moduleName)
        if moduleName == "EditMode" then
            TTRL.EditMode:RefreshToolbar()
        end
    end)

    TTRL:RegisterMessage("TTRL_MODULES_READY", function()
        TTRL.EditMode:RegisterDefaultFrames()
        if TTRL.Layout then TTRL.Layout:RefreshOverlays() end
    end)
end

TTRL:NewDefaults("EditMode", {
    enabled = true,
    showGrid = true,
    snapToGrid = false,
    gridSize = 16,
})

TTRL:NewModule("EditMode", 40, function()
    TTRL.EditMode:Init()
end)
