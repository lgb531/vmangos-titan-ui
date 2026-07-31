TTRL.Minimap = TTRL.Minimap or {}

local MinimapModule = TTRL.Minimap

MinimapModule.texpath = "Interface\\AddOns\\TitanUI\\media\\tex\\minimap\\"
MinimapModule.collectedButtons = MinimapModule.collectedButtons or {}
MinimapModule.collectorOpen = nil

local TTRL_OBJECT_ICONS = "Interface\\AddOns\\TitanUI\\media\\tex\\minimap\\objecticons_questcomplete"

-- 小地图调参层级说明：
-- 1. TTRLMinimapFrame 是编辑模式移动/选中的外框，宽高会影响编辑框包住的范围。
-- 2. TTRLMinimapTopPanel 是上方地名和时间的背景条。
-- 3. TTRLMinimapMapHolder 只提供锚点，真正的小地图内部仍使用原生 Minimap 绘制。
-- 4. TTRLMinimapCoordsFrame 是下方坐标框，若它超出编辑框，需要增加 base:SetHeight。

local function GetFrame(name)
    return getglobal and getglobal(name) or nil
end

local function Clamp(value, minValue, maxValue)
    value = tonumber(value) or minValue
    if value < minValue then return minValue end
    if value > maxValue then return maxValue end
    return value
end

local function Mod(value, divisor)
    if math.mod then return math.mod(value, divisor) end
    return value - math.floor(value / divisor) * divisor
end

local function HideTexture(name)
    local texture = GetFrame(name)
    if texture and texture.Hide then
        texture:Hide()
    end
end

local function FormatClock(use12h)
    if not date then return "" end
    if use12h then
        return string.gsub(date("%I:%M %p"), " ", "")
    end
    return date("%H:%M")
end

function MinimapModule:GetOption(key)
    if TTRL.Profile and TTRL.Profile.GetOption then
        return TTRL.Profile:GetOption("Minimap", key)
    end
    return nil
end

function MinimapModule:CreateBaseFrame()
    if self.baseFrame or not Minimap then return end

    self.originalMinimapParent = Minimap.GetParent and Minimap:GetParent() or MinimapCluster or UIParent

    local base = CreateFrame("Frame", "TTRLMinimapFrame", UIParent)
    -- 编辑模式外框宽度：需要包住左侧邮件图标，避免增益/减益按模块外框 10px 对齐时看起来过近。
    base:SetWidth(230)
    -- 编辑模式外框高度：需要把顶部文字、小地图、底部坐标框都包进去。
    base:SetHeight(240)
    -- 初次创建时的位置；已有保存布局时会被 RegisterLayoutFrame 里的 default/保存值覆盖。
    base:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -12, -16)
    base:SetFrameStrata("MEDIUM")
    base:SetFrameLevel(3)
    base:SetMovable(true)
    base:EnableMouse(false)
    if base.SetClampedToScreen then base:SetClampedToScreen(true) end
    self.baseFrame = base

    local top = CreateFrame("Frame", "TTRLMinimapTopPanel", base)
    -- 顶部背景条尺寸，不直接改变原生小地图内部内容。
    -- 如果地名和时间背景看起来短了，优先改这里；不要改 Minimap 本体宽度。
    top:SetWidth(180)
    top:SetHeight(18)
    -- 顶部背景条相对编辑框的位置；模块宽 230 时小地图链路略向右 6px，兼顾邮件图标空间和右侧外边距。
    top:SetPoint("TOP", base, "TOP", 6, -4)
    top:SetFrameLevel((base:GetFrameLevel() or 3) + 2)
    top:EnableMouse(true)
    self.topPanel = top

    top.bg = top:CreateTexture("TTRLMinimapTopPanelBackground", "BACKGROUND")
    top.bg:SetTexture(self.texpath .. "uiminimap_toppanel.tga")
    -- 顶部背景贴图九宫格式拉伸的可视外扩，调这里只影响背景，不移动文字。
    top.bg:SetPoint("TOPLEFT", top, "TOPLEFT", -4, 5)
    top.bg:SetPoint("BOTTOMRIGHT", top, "BOTTOMRIGHT", 4, -8)

    local mapHolder = CreateFrame("Frame", "TTRLMinimapMapHolder", base)
    -- 小地图锚点区域尺寸；实际 Minimap 大小会在 PositionMinimap 里按 size 覆盖。
    mapHolder:SetWidth(180)
    mapHolder:SetHeight(180)
    -- 小地图整体距离顶部背景条的间距；Y 越接近 0，小地图越往上。
    mapHolder:SetPoint("TOP", top, "BOTTOM", 0, -10)
    mapHolder:SetFrameLevel((base:GetFrameLevel() or 3) + 1)
    mapHolder:EnableMouse(false)
    self.mapHolder = mapHolder

    local coords = CreateFrame("Frame", "TTRLMinimapCoordsFrame", base)
    coords:SetWidth(96)
    coords:SetHeight(16)
    -- 底部坐标框位置；最后一个参数越小，坐标框离小地图越远。
    -- 如果坐标框显示在编辑框外面，优先增加 base:SetHeight。
    coords:SetPoint("TOP", mapHolder, "BOTTOM", 0, -10)
    coords:SetFrameLevel((base:GetFrameLevel() or 3) + 4)
    coords:EnableMouse(false)
    self.coordsFrame = coords

    coords.bg = coords:CreateTexture("TTRLMinimapCoordsBackground", "BACKGROUND")
    coords.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    coords.bg:SetAllPoints(coords)
    coords.bg:SetVertexColor(0.02, 0.025, 0.03, 0.65)

    coords.text = coords:CreateFontString("TTRLMinimapCoordsText", "OVERLAY", "GameFontNormalSmall")
    coords.text:SetPoint("CENTER", coords, "CENTER", 0, 0)
    coords.text:SetTextColor(0.92, 0.88, 0.76)
    if coords.text.SetFont then
        coords.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    end

    local timeFrame = CreateFrame("Frame", "TTRLMinimapTimeFrame", top)
    timeFrame:SetWidth(44)
    timeFrame:SetHeight(16)
    -- 时间文字位置；最后一个参数控制上下，当前 5 表示比背景中心略上。
    timeFrame:SetPoint("RIGHT", top, "RIGHT", -4, 5)
    timeFrame:EnableMouse(true)
    self.timeFrame = timeFrame

    timeFrame.text = timeFrame:CreateFontString("TTRLMinimapTimeText", "OVERLAY", "GameFontNormalSmall")
    timeFrame.text:SetPoint("CENTER", timeFrame, "CENTER", 0, 0)
    timeFrame.text:SetTextColor(1, 1, 1)
    if timeFrame.text.SetFont then
        timeFrame.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 10, "")
    end
    timeFrame:SetScript("OnEnter", function()
        GameTooltip:SetOwner(this, "ANCHOR_BOTTOMLEFT")
        GameTooltip:AddLine("时间")
        if GetGameTime then
            local hour, minute = GetGameTime()
            GameTooltip:AddLine(string.format("服务器: %d:%02d", hour or 0, minute or 0), 1, 1, 1)
        end
        if date then
            GameTooltip:AddLine("本地: " .. FormatClock(TTRL.Minimap:GetOption("timeFormat12h") == true), 1, 1, 1)
        end
        GameTooltip:Show()
    end)
    timeFrame:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
end

function MinimapModule:HideBlizzardChrome()
    if MinimapCluster and MinimapCluster.EnableMouse then
        MinimapCluster:EnableMouse(false)
    end

    -- 隐藏暴雪原生小地图边框/北方标记/昼夜按钮，只保留内部地图层。
    -- 玩家箭头、资源点、队友点仍然由原生 Minimap 自己绘制。
    HideTexture("MinimapBorder")
    HideTexture("MinimapBorderTop")
    HideTexture("MinimapToggleButton")
    HideTexture("MinimapNorthTag")

    if MinimapToggleButton then MinimapToggleButton:Hide() end
    if MinimapNorthTag then MinimapNorthTag:Hide() end
    if GameTimeFrame then GameTimeFrame:Hide() end
end

function MinimapModule:ApplyNativeBlipTexture()
    if not Minimap or not Minimap.SetBlipTexture then return end

    -- 原生任务完成黄点来自 Minimap 的 ObjectIcons 整张图集。
    -- 这里只替换 TTRL 图集里 DIALOG_STATUS_REWARD2 对应的黄点格子，其他追踪点保持原样。
    pcall(Minimap.SetBlipTexture, Minimap, TTRL_OBJECT_ICONS)
end

function MinimapModule:PositionMinimap()
    if not self.mapHolder or not Minimap then return end

    -- 原生小地图内部尺寸；边框贴图会按这个尺寸计算外扩。
    local size = Clamp(self:GetOption("size") or 180, 140, 260)
    self.mapHolder:SetWidth(size)
    self.mapHolder:SetHeight(size)

    -- 1.12 的玩家箭头/POI 是 Minimap 控件内部绘制链路的一部分。
    -- 保留原生父级，只改锚点，避免重挂父级后中心玩家标记消失。
    if self.originalMinimapParent then
        Minimap:SetParent(self.originalMinimapParent)
    elseif MinimapCluster then
        Minimap:SetParent(MinimapCluster)
    else
        Minimap:SetParent(UIParent)
    end
    Minimap:ClearAllPoints()
    Minimap:SetPoint("CENTER", self.mapHolder, "CENTER", 0, 0)
    Minimap:SetWidth(size)
    Minimap:SetHeight(size)
    Minimap:SetFrameStrata("MEDIUM")
    Minimap:EnableMouse(true)
    Minimap:EnableMouseWheel(true)
end

function MinimapModule:CreateMapTextures()
    if not Minimap or self.border then return end

    self.shadow = Minimap:CreateTexture("TTRLMinimapShadow", "BACKGROUND")
    self.shadow:SetTexture(self.texpath .. "uiminimapshadow.tga")

    self.border = Minimap:CreateTexture("TTRLMinimapBorder", "ARTWORK")
    self.border:SetTexture(self.texpath .. "uiminimapborder.tga")
end

function MinimapModule:ApplyShapeAndTextures()
    if not Minimap then return end
    self:CreateMapTextures()
    if not self.border or not self.shadow then return end

    local size = Clamp(self:GetOption("size") or 180, 140, 260)
    -- 圆形/方形边框贴图相对原生 Minimap 的外扩量。
    -- 注意：uiminimapborder.tga 的四个金色箭头和圆环在同一张图里，Lua 不能单独移动箭头。
    local offset = math.floor(size * 0.07 + 0.5)
    local square = self:GetOption("square") == true
    local borderOffset = offset

    if square and Minimap.SetMaskTexture then
        self.border:SetTexture(self.texpath .. "map_dragonflight_square2.tga")
        self.shadow:SetTexture(self.texpath .. "map_dragonflight_square_shadow.tga")
        Minimap:SetMaskTexture("Interface\\BUTTONS\\WHITE8X8")
    else
        self.border:SetTexture(self.texpath .. "uiminimapborder.tga")
        self.shadow:SetTexture(self.texpath .. "uiminimapshadow.tga")
    end

    self.border:ClearAllPoints()
    self.border:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -borderOffset, borderOffset)
    self.border:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", borderOffset, -borderOffset)
    self.shadow:ClearAllPoints()
    self.shadow:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -offset, offset)
    self.shadow:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", offset, -offset)

    if self:GetOption("showShadow") == true then
        self.shadow:SetAlpha(Clamp(self:GetOption("shadowAlpha") or 0.35, 0, 1))
        self.shadow:Show()
    else
        self.shadow:Hide()
    end
end

function MinimapModule:LayoutZoneText()
    if not self.topPanel or not MinimapZoneTextButton then return end

    MinimapZoneTextButton:SetParent(self.topPanel)
    MinimapZoneTextButton:ClearAllPoints()
    -- 地名文字位置；最后一个参数控制上下，需和时间文字保持一致。
    MinimapZoneTextButton:SetPoint("LEFT", self.topPanel, "LEFT", 5, 5)
    -- 地名可用宽度；显示时间时要给右侧时间留空间。
    MinimapZoneTextButton:SetWidth(self:GetOption("showClock") == true and 118 or 166)
    MinimapZoneTextButton:SetHeight(16)

    if MinimapZoneText then
        MinimapZoneText:ClearAllPoints()
        MinimapZoneText:SetPoint("LEFT", MinimapZoneTextButton, "LEFT", 0, 0)
        MinimapZoneText:SetPoint("RIGHT", MinimapZoneTextButton, "RIGHT", -2, 0)
        MinimapZoneText:SetJustifyH("LEFT")
        MinimapZoneText:SetTextColor(1, 0.82, 0)
        if MinimapZoneText.SetFont then
            MinimapZoneText:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 10, "")
        end
    end

    MinimapZoneTextButton:SetScript("OnClick", function()
        if ToggleWorldMap then ToggleWorldMap() end
    end)
end

function MinimapModule:LayoutClock()
    if not self.timeFrame then return end
    if self:GetOption("showClock") == true then
        self.timeFrame:Show()
    else
        self.timeFrame:Hide()
    end
end

function MinimapModule:LayoutMail()
    if not self.topPanel or not MiniMapMailFrame then return end

    MiniMapMailFrame:SetParent(self.topPanel)
    MiniMapMailFrame:ClearAllPoints()
    -- 邮件图标整体位置：最后两个参数是 X/Y 偏移。
    -- X 越大越靠右、越小越靠左；Y 越大越靠上、越小越靠下。
    -- 如果只是图标视觉偏移，优先微调这里；宽高会同时影响点击区域。
    MiniMapMailFrame:SetPoint("RIGHT", self.topPanel, "LEFT", -6, 10)
    MiniMapMailFrame:SetWidth(30)
    MiniMapMailFrame:SetHeight(30)
    if MiniMapMailIcon then
        MiniMapMailIcon:SetTexture(self.texpath .. "mail.tga")
        -- 内部图标大小：通常与 MiniMapMailFrame 保持一致。
        -- 如需只移动贴图而不移动点击区域，可给 MiniMapMailIcon 额外 ClearAllPoints/SetPoint("CENTER", MiniMapMailFrame, "CENTER", x, y)。
        MiniMapMailIcon:SetWidth(30)
        MiniMapMailIcon:SetHeight(30)
    end
    if MiniMapMailBorder then MiniMapMailBorder:Hide() end
end

function MinimapModule:LayoutTracking()
    local trackingFrame = MiniMapTrackingFrame or MiniMapTracking
    if not trackingFrame or not Minimap then return end

    trackingFrame:SetParent(Minimap)
    trackingFrame:ClearAllPoints()
    trackingFrame:SetPoint("CENTER", Minimap, "CENTER", -62, 62)
    trackingFrame:SetScale(0.72)
    trackingFrame:SetFrameStrata("MEDIUM")
    if MiniMapTrackingBorder then MiniMapTrackingBorder:Hide() end
    self:UpdateTracking()
end

function MinimapModule:UpdateTracking()
    local trackingFrame = MiniMapTrackingFrame or MiniMapTracking
    if not trackingFrame then return end

    local icon = GetTrackingTexture and GetTrackingTexture() or nil
    if icon then
        if MiniMapTrackingIcon then
            if SetPortraitToTexture then
                SetPortraitToTexture(MiniMapTrackingIcon, icon)
            else
                MiniMapTrackingIcon:SetTexture(icon)
            end
        end
        trackingFrame:Show()
    else
        trackingFrame:Hide()
    end
end

function MinimapModule:LayoutZoomButtons()
    if not Minimap or not MinimapZoomIn or not MinimapZoomOut then return end

    MinimapZoomIn:SetParent(Minimap)
    MinimapZoomIn:ClearAllPoints()
    -- 加号按钮位置；减号按钮锚在加号下面，所以改这里会让两个按钮一起移动。
    -- X 越小越往左，Y 越大越往上。
    MinimapZoomIn:SetPoint("TOPLEFT", Minimap, "BOTTOMRIGHT", -15, 40)
    MinimapZoomIn:SetScale(0.86)
    MinimapZoomIn:SetNormalTexture(self.texpath .. "ZoomIn32.tga")
    MinimapZoomIn:SetDisabledTexture(self.texpath .. "ZoomIn32-disabled.tga")
    MinimapZoomIn:SetHighlightTexture(self.texpath .. "ZoomIn32-over.tga")
    MinimapZoomIn:SetPushedTexture(self.texpath .. "ZoomIn32-push.tga")

    MinimapZoomOut:SetParent(Minimap)
    MinimapZoomOut:ClearAllPoints()
    MinimapZoomOut:SetPoint("TOPRIGHT", MinimapZoomIn, "BOTTOMLEFT", 0, 0)
    MinimapZoomOut:SetScale(0.86)
    MinimapZoomOut:SetNormalTexture(self.texpath .. "ZoomOut32.tga")
    MinimapZoomOut:SetDisabledTexture(self.texpath .. "ZoomOut32-disabled.tga")
    MinimapZoomOut:SetHighlightTexture(self.texpath .. "ZoomOut32-over.tga")
    MinimapZoomOut:SetPushedTexture(self.texpath .. "ZoomOut32-push.tga")

    if self:GetOption("showZoom") == true then
        MinimapZoomIn:Show()
        MinimapZoomOut:Show()
    else
        MinimapZoomIn:Hide()
        MinimapZoomOut:Hide()
    end
end

function MinimapModule:HandleMouseWheel(delta)
    if self:GetOption("mouseWheelZoom") ~= true then return end

    delta = tonumber(delta) or 0
    if delta > 0 then
        if MinimapZoomIn and MinimapZoomIn.Click then
            MinimapZoomIn:Click()
        elseif Minimap and Minimap.SetZoom and Minimap.GetZoom and Minimap.GetZoomLevels then
            Minimap:SetZoom(math.min(Minimap:GetZoom() + 1, Minimap:GetZoomLevels() - 1))
        end
    elseif delta < 0 then
        if MinimapZoomOut and MinimapZoomOut.Click then
            MinimapZoomOut:Click()
        elseif Minimap and Minimap.SetZoom and Minimap.GetZoom then
            Minimap:SetZoom(math.max(Minimap:GetZoom() - 1, 0))
        end
    end
end

function MinimapModule:InstallMouseWheel()
    if self.mouseWheelInstalled or not Minimap then return end
    self.mouseWheelInstalled = true

    local oldOnMouseWheel = Minimap:GetScript("OnMouseWheel")
    Minimap:SetScript("OnMouseWheel", function()
        if TTRL.Minimap:GetOption("mouseWheelZoom") == true then
            TTRL.Minimap:HandleMouseWheel(arg1)
            return
        end
        if oldOnMouseWheel then oldOnMouseWheel() end
    end)
end

function MinimapModule:UpdateClockText()
    if not self.timeFrame or not self.timeFrame.text then return end
    self.timeFrame.text:SetText(FormatClock(self:GetOption("timeFormat12h") == true))
end

function MinimapModule:UpdateCoordsText()
    if not self.coordsFrame or not self.coordsFrame.text then return end

    -- 坐标显示只读原生地图 API；不走服务端，也不会增加通讯压力。
    if self:GetOption("showCoords") ~= true then
        self.coordsFrame:Hide()
        return
    end

    local x, y = 0, 0
    if SetMapToCurrentZone and not (WorldMapFrame and WorldMapFrame:IsShown()) then
        SetMapToCurrentZone()
    end
    if GetPlayerMapPosition then
        x, y = GetPlayerMapPosition("player")
    end

    x = tonumber(x) or 0
    y = tonumber(y) or 0
    if x <= 0 and y <= 0 then
        self.coordsFrame.text:SetText("--, --")
    else
        self.coordsFrame.text:SetText(string.format("%02d, %02d", math.floor(x * 100 + 0.5), math.floor(y * 100 + 0.5)))
    end
    self.coordsFrame:Show()
end

function MinimapModule:UpdateTexts()
    self:UpdateClockText()
    self:UpdateCoordsText()
end

function MinimapModule:CreateCollector()
    if self.collector or not self.baseFrame then return end

    local collector = CreateFrame("Frame", "TTRLMinimapButtonCollector", self.baseFrame)
    -- 第三方小地图按钮收纳框位置：RIGHT/LEFT 这组参数决定它在小地图左侧展开。
    collector:SetWidth(96)
    collector:SetHeight(40)
    collector:SetPoint("RIGHT", self.mapHolder or self.baseFrame, "LEFT", -14, 0)
    collector:SetFrameStrata("MEDIUM")
    collector:SetFrameLevel((self.baseFrame:GetFrameLevel() or 3) + 9)
    collector:EnableMouse(true)
    collector:Hide()
    self.collector = collector

    collector.bg = collector:CreateTexture("TTRLMinimapButtonCollectorBackground", "BACKGROUND")
    collector.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    collector.bg:SetAllPoints(collector)
    collector.bg:SetGradientAlpha("HORIZONTAL", 0.02, 0.025, 0.03, 0.75, 0.02, 0.025, 0.03, 0.12)

    local toggle = CreateFrame("Button", "TTRLMinimapButtonCollectorToggle", self.baseFrame)
    -- 收纳开关按钮位置：最后两个数字控制按钮离小地图左侧和垂直中心的距离。
    toggle:SetWidth(16)
    toggle:SetHeight(16)
    toggle:SetPoint("RIGHT", self.mapHolder or self.baseFrame, "LEFT", 0, 0)
    toggle:SetFrameStrata("MEDIUM")
    toggle:SetFrameLevel((self.baseFrame:GetFrameLevel() or 3) + 10)
    toggle:SetNormalTexture(self.texpath .. "dfrl_collector_toggle.tga")
    toggle:SetHighlightTexture(self.texpath .. "dfrl_collector_toggle.tga")
    toggle:SetScript("OnClick", function()
        TTRL.Minimap.collectorOpen = not TTRL.Minimap.collectorOpen
        TTRL.Minimap:ArrangeCollectedButtons()
    end)
    toggle:Hide()
    self.collectorToggle = toggle
end

function MinimapModule:IsIgnoredMinimapButton(frame)
    if not frame or frame == self.collector or frame == self.collectorToggle then return true end
    if frame == MiniMapMailFrame or frame == MiniMapTrackingFrame or frame == MiniMapTracking then return true end
    if frame == MinimapZoomIn or frame == MinimapZoomOut or frame == GameTimeFrame then return true end
    if frame == MinimapZoneTextButton or frame == MinimapNorthTag then return true end

    if not frame.GetName then return true end
    local name = frame:GetName()
    if not name then return true end

    -- pfQuest 的菜单按钮叫 pfQuestIcon，可以收纳；任务点是 pfMiniMapPin，要继续忽略。
    if name == "pfQuestIcon" then return false end

    -- 这些名字命中的按钮不会被收纳，避免把 TTRL 自己或原生小地图组件拖走。
    local ignored = {
        "TTRL",
        "MinimapBorder",
        "MinimapCompass",
        "MiniMapMail",
        "MiniMapTracking",
        "MinimapZoom",
        "MinimapZoneText",
        "MinimapNorthTag",
        "GameTime",
        "Battlefield",
        "Note",
        "GatherNote",
        "pfMiniMapPin",
        "pfMapPin",
        "GatherMatePin",
        "QuestieNote",
        "MiniNotePOI",
        "CartographerNotesPOI",
        "RecipeRadarMinimapIcon",
    }

    local lowerName = string.lower(name)
    local i
    for i = 1, table.getn(ignored) do
        if string.find(lowerName, string.lower(ignored[i]), 1, true) then
            return true
        end
    end

    return false
end

function MinimapModule:IsCollectableButton(frame)
    if self:IsIgnoredMinimapButton(frame) then return nil end
    if frame.IsShown and not frame:IsShown() then return nil end

    local width = frame.GetWidth and frame:GetWidth() or 0
    local height = frame.GetHeight and frame:GetHeight() or 0
    if width <= 0 or height <= 0 then return nil end
    if width > 44 or height > 44 then return nil end

    if frame.IsObjectType and frame:IsObjectType("Button") then
        if frame.GetScript and (frame:GetScript("OnClick") or frame:GetScript("OnMouseDown") or frame:GetScript("OnMouseUp")) then
            return true
        end
    elseif frame.IsObjectType and frame:IsObjectType("Frame") then
        if frame.GetScript and (frame:GetScript("OnMouseDown") or frame:GetScript("OnMouseUp")) then
            return true
        end
        if frame.GetChildren then
            local children = { frame:GetChildren() }
            local i
            for i = 1, table.getn(children) do
                if children[i] and children[i].IsObjectType and children[i]:IsObjectType("Button") then
                    return true
                end
            end
        end
    end

    return nil
end

function MinimapModule:FindCollectableButtons()
    local buttons = {}
    local seen = {}

    -- 先把之前已经收纳过的按钮加回来，再扫描 Minimap 子控件。
    -- 这样第三方插件晚加载或刷新按钮时，位置不会一会儿回原位一会儿进收纳框。
    local function addButton(child)
        if child and not seen[child] and self:IsCollectableButton(child) then
            seen[child] = true
            table.insert(buttons, child)
        end
    end

    local i, child
    for i = 1, table.getn(self.collectedButtons or {}) do
        child = self.collectedButtons[i]
        if child and child.TTRLMinimapStored and not seen[child] and self:IsCollectableButton(child) then
            seen[child] = true
            table.insert(buttons, child)
        end
    end

    if not Minimap or not Minimap.GetChildren then return buttons end

    local children = { Minimap:GetChildren() }
    for i = 1, table.getn(children) do
        addButton(children[i])
    end

    return buttons
end

function MinimapModule:RememberButtonPosition(button)
    if button.TTRLMinimapStored then return end

    -- 保存第三方按钮原来的父级和相对小地图中心的位置，关闭收纳时用于还原。
    button.TTRLMinimapStored = true
    button.TTRLOriginalParent = button:GetParent()
    button.TTRLOriginalSetPoint = button.SetPoint

    if button.GetCenter and Minimap and Minimap.GetCenter then
        local bx, by = button:GetCenter()
        local mx, my = Minimap:GetCenter()
        if bx and by and mx and my then
            button.TTRLOriginalX = bx - mx
            button.TTRLOriginalY = by - my
        end
    end
end

function MinimapModule:LockButtonPosition(button)
    if not button or not button.TTRLOriginalSetPoint then return end
    button.SetPoint = function() end
end

function MinimapModule:UnlockButtonPosition(button)
    if not button or not button.TTRLOriginalSetPoint then return end
    button.SetPoint = button.TTRLOriginalSetPoint
end

function MinimapModule:ArrangeCollectedButtons()
    self:CreateCollector()
    if not self.collector or not self.collectorToggle then return end

    -- 关闭收纳功能时立刻释放按钮，尽量还给第三方插件自己的布局逻辑。
    if self:GetOption("collectButtons") ~= true then
        self:ReleaseCollectedButtons()
        self.collector:Hide()
        self.collectorToggle:Hide()
        return
    end

    local buttons = self:FindCollectableButtons()
    local count = table.getn(buttons)
    if count <= 0 then
        self.collector:Hide()
        self.collectorToggle:Hide()
        return
    end

    self.collectorToggle:Show()
    if self.collectorOpen then
        self.collector:Show()
    else
        self.collector:Hide()
    end

    -- 收纳框网格参数：buttonSize 是单个按钮尺寸，padding 是按钮间距，buttonsPerRow 是每行数量。
    local buttonSize = 24
    local padding = 4
    local buttonsPerRow = 3
    local rows = math.ceil(count / buttonsPerRow)
    local visibleColumns = count < buttonsPerRow and count or buttonsPerRow
    self.collector:SetWidth(12 + visibleColumns * (buttonSize + padding))
    self.collector:SetHeight(12 + rows * (buttonSize + padding))

    self.collectedButtons = buttons
    local i, button, row, col
    for i = 1, count do
        button = buttons[i]
        self:RememberButtonPosition(button)
        self:UnlockButtonPosition(button)
        button:SetParent(self.collector)
        button:ClearAllPoints()
        row = math.floor((i - 1) / buttonsPerRow)
        col = Mod(i - 1, buttonsPerRow)
        button:SetPoint("TOPLEFT", self.collector, "TOPLEFT", 6 + col * (buttonSize + padding), -6 - row * (buttonSize + padding))
        if button.SetFrameLevel then button:SetFrameLevel((self.collector:GetFrameLevel() or 10) + i) end
        self:LockButtonPosition(button)
        button:Show()
    end
end

function MinimapModule:ReleaseCollectedButtons()
    local i, button
    for i = 1, table.getn(self.collectedButtons or {}) do
        button = self.collectedButtons[i]
        if button and button.TTRLMinimapStored then
            self:UnlockButtonPosition(button)
            button:SetParent(button.TTRLOriginalParent or Minimap)
            button:ClearAllPoints()
            button:SetPoint("CENTER", Minimap, "CENTER", button.TTRLOriginalX or 0, button.TTRLOriginalY or 0)
        end
    end
    self.collectedButtons = {}
end

function MinimapModule:InstallTicker()
    if self.ticker then return end

    local ticker = CreateFrame("Frame", "TTRLMinimapTicker")
    ticker:SetScript("OnUpdate", function()
        this.textElapsed = (this.textElapsed or 0) + arg1
        this.collectElapsed = (this.collectElapsed or 0) + arg1

        -- 文本刷新半秒一次，坐标和时间够顺滑，又不会每帧刷。
        if this.textElapsed >= 0.5 then
            this.textElapsed = 0
            TTRL.Minimap:UpdateTexts()
        end

        -- 第三方按钮两秒扫描一次，兼顾晚加载插件和性能。
        if this.collectElapsed >= 2.0 then
            this.collectElapsed = 0
            TTRL.Minimap:ArrangeCollectedButtons()
        end
    end)
    self.ticker = ticker
end

function MinimapModule:InstallEvents()
    if self.eventFrame then return end

    local frame = CreateFrame("Frame", "TTRLMinimapEventFrame")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("ZONE_CHANGED")
    frame:RegisterEvent("ZONE_CHANGED_INDOORS")
    frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    frame:RegisterEvent("MINIMAP_UPDATE_TRACKING")
    frame:SetScript("OnEvent", function()
        if event == "MINIMAP_UPDATE_TRACKING" then
            TTRL.Minimap:UpdateTracking()
        else
            TTRL.Minimap:Apply()
        end
    end)
    self.eventFrame = frame
end

function MinimapModule:RegisterLayoutFrame()
    if not TTRL.Layout or not TTRL.Layout.RegisterFrame or not self.baseFrame then return end

    TTRL.Layout:RegisterFrame("TTRLMinimapFrame", self.baseFrame, {
        label = "小地图",
        group = "地图",
        default = {
            point = "TOPRIGHT",
            relativeTo = "UIParent",
            relativePoint = "TOPRIGHT",
            -- 默认贴右上角的位置；X 越接近 0 越贴右，Y 越接近 0 越贴上。
            x = -12,
            y = -8,
            scale = 1,
        },
        -- 编辑模式选框相对 TTRLMinimapFrame 的额外外扩，不移动真实小地图。
        overlayPadX = 4,
        overlayTop = 8,
        overlayBottom = 4,
    })
end

function MinimapModule:Apply()
    if not Minimap then return end

    self:CreateBaseFrame()
    self:HideBlizzardChrome()
    self:ApplyNativeBlipTexture()
    self:PositionMinimap()
    self:ApplyShapeAndTextures()
    self:LayoutZoneText()
    self:LayoutClock()
    self:LayoutMail()
    self:LayoutTracking()
    self:LayoutZoomButtons()
    self:InstallMouseWheel()
    self:UpdateTexts()
    self:RegisterLayoutFrame()
    self:ArrangeCollectedButtons()

    if TTRL.Layout and TTRL.Layout.RefreshOverlays then
        TTRL.Layout:RefreshOverlays()
    end
end

function MinimapModule:OnOptionChanged()
    self:Apply()
end

function MinimapModule:Init()
    self:Apply()
    self:InstallEvents()
    self:InstallTicker()

    TTRL:RegisterMessage("TTRL_OPTION_CHANGED", function(moduleName)
        if moduleName == "Minimap" then
            TTRL.Minimap:Apply()
        end
    end)

    TTRL:RegisterMessage("TTRL_PROFILE_CHANGED", function()
        TTRL.Minimap:Apply()
    end)
end

TTRL:NewDefaults("Minimap", {
    enabled = true,
    size = 180,
    square = false,
    showShadow = true,
    shadowAlpha = 0.35,
    showCoords = true,
    showClock = true,
    timeFormat12h = false,
    mouseWheelZoom = true,
    showZoom = true,
    collectButtons = true,
})

TTRL:NewModule("Minimap", 37, function()
    TTRL.Minimap:Init()
end)
