TTRL.Layout = TTRL.Layout or {}

local Layout = TTRL.Layout
Layout.frames = Layout.frames or {}
Layout.overlays = Layout.overlays or {}
Layout.pending = Layout.pending or {}

local function ResolveFrame(frameOrName)
    if type(frameOrName) == "string" then
        return getglobal and getglobal(frameOrName) or nil
    end
    return frameOrName
end

local function Round(value)
    return math.floor((tonumber(value) or 0) + 0.5)
end

local function Clamp(value, minValue, maxValue)
    value = tonumber(value) or 0
    minValue = tonumber(minValue)
    maxValue = tonumber(maxValue)

    if minValue and value < minValue then value = minValue end
    if maxValue and value > maxValue then value = maxValue end
    return value
end

local function FrameNameForId(id)
    return string.gsub(tostring(id or "Frame"), "[^%w_]", "_")
end

local function GetEditOption(key)
    if TTRL.Profile and TTRL.Profile.GetOption then
        return TTRL.Profile:GetOption("EditMode", key)
    end
    return nil
end

local function IsEditActive()
    return TTRL.EditMode and TTRL.EditMode.active == true
end

function Layout:GetLayoutStore()
    -- 每个角色独立保存布局，避免一个角色拖动 UI 后影响同账号其他角色。
    TTRL_LAYOUTS = TTRL_LAYOUTS or {}
    local key = TTRL.Profile and TTRL.Profile:GetCharacterKey() or "Default"
    TTRL_LAYOUTS[key] = TTRL_LAYOUTS[key] or {}

    local store = TTRL_LAYOUTS[key]
    if store.frames then return store.frames end

    -- 旧存档可能直接把 frame id 放在 TTRL_LAYOUTS[角色] 下，这里顺手迁到 frames 子表。
    local frames = {}
    local id, value
    for id, value in pairs(store) do
        if type(value) == "table" then
            frames[id] = value
            store[id] = nil
        end
    end
    store.frames = frames
    return store.frames
end

function Layout:HasSaved(id)
    local store = self:GetLayoutStore()
    return store and store[id] ~= nil
end

function Layout:GetFrame(id)
    local record = self.frames[id]
    if not record then return nil end
    return ResolveFrame(record.frameOrName)
end

function Layout:Snap(value)
    -- 编辑模式开启“吸附”后，拖动结束会把坐标靠到最近的网格线上。
    if GetEditOption("snapToGrid") ~= true then return Round(value) end

    local size = tonumber(GetEditOption("gridSize")) or 16
    if size < 1 then size = 1 end
    return Round(value / size) * size
end

function Layout:ApplyDefault(id)
    local record = self.frames[id]
    if not record or not record.options or not record.options.default then return end
    -- 已经保存过位置就不套默认值，防止玩家自定义布局被模块初始化覆盖。
    if self:HasSaved(id) then return end

    local frame = self:GetFrame(id)
    if not frame then return end

    local default = record.options.default
    local relativeTo = ResolveFrame(default.relativeTo) or UIParent
    frame:ClearAllPoints()
    frame:SetPoint(
        default.point or "CENTER",
        relativeTo,
        default.relativePoint or default.point or "CENTER",
        default.x or 0,
        default.y or 0
    )
    if default.scale and frame.SetScale then frame:SetScale(default.scale) end
    if default.alpha and frame.SetAlpha then frame:SetAlpha(default.alpha) end
    if default.width and frame.SetWidth then frame:SetWidth(default.width) end
    if default.height and frame.SetHeight then frame:SetHeight(default.height) end
end

function Layout:RegisterFrame(id, frameOrName, options)
    if not id then return end

    -- 这里是所有可编辑 UI 的入口：
    -- id 用于保存位置，frameOrName 可以是 Frame 对象，也可以是全局 Frame 名字。
    self.frames[id] = {
        id = id,
        frameOrName = frameOrName,
        options = options or {},
    }

    local frame = self:GetFrame(id)
    if frame then
        if frame.SetMovable then frame:SetMovable(true) end
        if frame.SetClampedToScreen then frame:SetClampedToScreen(true) end
        self:ApplyDefault(id)
        self:Restore(id)
        self:CreateOverlay(id)
    else
        -- 有些暴雪框体加载较晚，先放 pending，ticker 里 TryPending 会继续尝试注册。
        self.pending[id] = true
    end
end

function Layout:TryPending()
    local id
    for id in pairs(self.pending or {}) do
        local frame = self:GetFrame(id)
        if frame then
            if frame.SetMovable then frame:SetMovable(true) end
            if frame.SetClampedToScreen then frame:SetClampedToScreen(true) end
            self:ApplyDefault(id)
            self:Restore(id)
            self:CreateOverlay(id)
            self.pending[id] = nil
        end
    end
end

function Layout:Save(id)
    local frame = self:GetFrame(id)
    if not frame or not frame.GetLeft then return end
    local record = self.frames[id]
    local options = record and record.options or {}

    -- 统一保存成 TOPLEFT 相对 UIParent 的绝对屏幕坐标。
    -- 这样不同锚点的框体拖完后，恢复逻辑比较稳定。
    local left = frame:GetLeft()
    local top = frame:GetTop()
    if not left or not top then return end

    left = self:Snap(left)
    top = self:Snap(top)

    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)

    local store = self:GetLayoutStore()
    store[id] = {
        point = "TOPLEFT",
        relativePoint = "BOTTOMLEFT",
        x = Round(left),
        y = Round(top),
        scale = frame.GetScale and frame:GetScale() or 1,
        alpha = frame.GetAlpha and frame:GetAlpha() or 1,
    }

    if options.resizable == true and frame.GetWidth and frame.GetHeight then
        store[id].width = Round(frame:GetWidth())
        store[id].height = Round(frame:GetHeight())
    end

    self:SyncExternalLayout(id)
end

function Layout:Restore(id)
    local frame = self:GetFrame(id)
    if not frame then return end
    local record = self.frames[id]
    local options = record and record.options or {}

    -- 从 SavedVariables 里恢复玩家拖动过的位置和缩放。
    local store = self:GetLayoutStore()
    local pos = store[id]
    if not pos then return end

    frame:ClearAllPoints()
    frame:SetPoint(pos.point or "TOPLEFT", UIParent, pos.relativePoint or "BOTTOMLEFT", pos.x or 0, pos.y or 0)
    if options.resizable == true then
        if pos.width and frame.SetWidth then frame:SetWidth(pos.width) end
        if pos.height and frame.SetHeight then frame:SetHeight(pos.height) end
    end
    if pos.scale and frame.SetScale then frame:SetScale(pos.scale) end
    if pos.alpha and frame.SetAlpha then frame:SetAlpha(pos.alpha) end

    self:SyncExternalLayout(id)
end

function Layout:Reset(id)
    local store = self:GetLayoutStore()
    if id then
        -- 只重置单个框体；编辑框右上角的 R 按钮会走这里。
        store[id] = nil
        self:ApplyDefault(id)
        self:Restore(id)
        if TTRL and TTRL.SendMessage then
            TTRL:SendMessage("TTRL_LAYOUT_RESET", id)
        end
        return
    end

    local key
    for key in pairs(store) do
        store[key] = nil
    end

    for key in pairs(self.frames) do
        self:ApplyDefault(key)
    end

    if TTRL and TTRL.SendMessage then
        TTRL:SendMessage("TTRL_LAYOUT_RESET")
    end
end

function Layout:Nudge(id, dx, dy)
    local frame = self:GetFrame(id)
    if not frame or not frame.GetLeft then return end

    -- 给后续键盘微调用：移动后立即保存，并刷新黄色编辑框。
    local left = frame:GetLeft()
    local top = frame:GetTop()
    if not left or not top then return end

    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left + (dx or 0), top + (dy or 0))
    self:Save(id)
    self:RefreshOverlays()
end

function Layout:SyncExternalLayout(id)
    local record = self.frames[id]
    local options = record and record.options or {}
    local frame = self:GetFrame(id)
    if not frame then return end

    -- 聊天窗口除了真实 Frame 尺寸外，还有一份原生聊天缓存；不写这里，reload 后会被客户端还原。
    if options.chatWindowId and frame.GetWidth and frame.GetHeight then
        local chatWindowId = tonumber(options.chatWindowId)
        if chatWindowId then
            if SetChatWindowSavedDimensions then
                pcall(SetChatWindowSavedDimensions, chatWindowId, Round(frame:GetWidth()), Round(frame:GetHeight()))
            end
            if SetChatWindowSavedPosition and frame.GetLeft and frame.GetBottom then
                pcall(SetChatWindowSavedPosition, chatWindowId, "BOTTOMLEFT", Round(frame:GetLeft() or 0), Round(frame:GetBottom() or 0))
            end
        end
    end
end

function Layout:BeginMove(id)
    local frame = self:GetFrame(id)
    if not frame or not frame.StartMoving then return end

    -- 鼠标按下黄色编辑框后，真正移动的是被注册的目标 Frame。
    self.dragId = id
    self.dragFrame = frame
    frame:StartMoving()
end

function Layout:EndMove(id)
    id = id or self.dragId
    local frame = id and self:GetFrame(id) or self.dragFrame
    if frame and frame.StopMovingOrSizing then
        frame:StopMovingOrSizing()
    end
    if id then self:Save(id) end
    self.dragId = nil
    self.dragFrame = nil
    self:RefreshOverlays()
end

function Layout:GetResizeLimits(id, frame)
    local record = self.frames[id]
    local options = record and record.options or {}
    local screenWidth = GetScreenWidth and GetScreenWidth() or 1024
    local screenHeight = GetScreenHeight and GetScreenHeight() or 768

    return
        options.minWidth or 120,
        options.minHeight or 60,
        options.maxWidth or screenWidth,
        options.maxHeight or screenHeight
end

function Layout:ApplyResize(id, width, height)
    local frame = self:GetFrame(id)
    if not frame then return end

    local minWidth, minHeight, maxWidth, maxHeight = self:GetResizeLimits(id, frame)
    width = Clamp(width, minWidth, maxWidth)
    height = Clamp(height, minHeight, maxHeight)

    if frame.SetWidth then frame:SetWidth(Round(width)) end
    if frame.SetHeight then frame:SetHeight(Round(height)) end
end

function Layout:EnsureResizeTicker()
    if self.resizeTicker then return self.resizeTicker end

    local ticker = CreateFrame("Frame", "TTRLLayoutResizeTicker")
    ticker:SetScript("OnUpdate", function()
        TTRL.Layout:UpdateResize()
    end)
    ticker:Hide()
    self.resizeTicker = ticker
    return ticker
end

function Layout:BeginResize(id)
    local frame = self:GetFrame(id)
    local record = self.frames[id]
    local options = record and record.options or {}
    if options.resizable ~= true then return end
    if not frame or not frame.GetWidth or not frame.GetHeight or not GetCursorPosition then return end

    local left = frame.GetLeft and frame:GetLeft()
    local top = frame.GetTop and frame:GetTop()
    if left and top then
        -- 缩放时固定左上角，右下角跟随鼠标移动，避免聊天框反向跳动。
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    end

    local cursorX, cursorY = GetCursorPosition()
    self.resizeId = id
    self.resizeFrame = frame
    self.resizeStartX = cursorX
    self.resizeStartY = cursorY
    self.resizeStartWidth = frame:GetWidth()
    self.resizeStartHeight = frame:GetHeight()

    self:EnsureResizeTicker():Show()
end

function Layout:UpdateResize()
    if not self.resizeId or not self.resizeFrame or not GetCursorPosition then
        if self.resizeTicker then self.resizeTicker:Hide() end
        return
    end
    if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
        self:EndResize(self.resizeId)
        return
    end

    local cursorX, cursorY = GetCursorPosition()
    local scale = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
    if not scale or scale <= 0 then scale = 1 end

    local dx = (cursorX - (self.resizeStartX or cursorX)) / scale
    local dy = (cursorY - (self.resizeStartY or cursorY)) / scale

    self:ApplyResize(self.resizeId, (self.resizeStartWidth or 0) + dx, (self.resizeStartHeight or 0) - dy)
end

function Layout:EndResize(id)
    id = id or self.resizeId
    if id then
        self:Save(id)
    end

    self.resizeId = nil
    self.resizeFrame = nil
    if self.resizeTicker then self.resizeTicker:Hide() end
    self:RefreshOverlays()
end

function Layout:ForwardMouseClick(id, button)
    local frame = self:GetFrame(id)
    if not frame then return end

    if button == "RightButton"
        and TTRL.UnitFrames
        and TTRL.UnitFrames.HandleUnitFrameClick
        and (id == "PlayerFrame" or id == "TargetFrame") then
        TTRL.UnitFrames:HandleUnitFrameClick(id, button)
        return
    end

    local oldThis = this
    local oldArg1 = arg1
    this = frame
    arg1 = button

    local ok, result = true, nil
    local clickScript = frame.GetScript and frame:GetScript("OnClick") or nil
    local mouseUpScript = frame.GetScript and frame:GetScript("OnMouseUp") or nil

    if clickScript then
        ok, result = pcall(clickScript, button)
    elseif mouseUpScript then
        ok, result = pcall(mouseUpScript, button)
    elseif UnitFrame_OnClick then
        ok, result = pcall(UnitFrame_OnClick, button)
    end

    this = oldThis
    arg1 = oldArg1

    if not ok and TTRL.Diagnostics and TTRL.Diagnostics.Capture then
        TTRL.Diagnostics:Capture("Layout right click: " .. tostring(result))
    end
end

function Layout:CreateGrid()
    if self.grid then return self.grid end

    local grid = CreateFrame("Frame", "TTRLLayoutGrid", UIParent)
    grid:SetAllPoints(UIParent)
    grid:SetFrameStrata("BACKGROUND")
    grid:EnableMouse(false)
    grid:Hide()
    self.grid = grid
    return grid
end

function Layout:BuildGrid()
    local grid = self:CreateGrid()
    -- 网格间距来自泰坦选项；调 gridSize 后会清掉缓存重新画线。
    local size = tonumber(GetEditOption("gridSize")) or 16
    if size < 4 then size = 4 end
    if self.gridSize == size and grid.lines then return end
    self.gridSize = size

    if grid.lines then
        local _, old
        for _, old in pairs(grid.lines) do
            if old then old:Hide() end
        end
    end

    grid.lines = {}

    local width = GetScreenWidth and GetScreenWidth() or 1024
    local height = GetScreenHeight and GetScreenHeight() or 768
    local index = 1
    local x, line
    for x = 0, width, size do
        line = grid:CreateTexture(nil, math.abs(x - width / 2) <= size / 2 and "BORDER" or "BACKGROUND")
        line:SetTexture("Interface\\Buttons\\WHITE8X8")
        if math.abs(x - width / 2) <= size / 2 then
            line:SetVertexColor(1, 0.82, 0, 0.65)
        else
            line:SetVertexColor(0.18, 0.42, 0.70, 0.24)
        end
        line:SetPoint("TOPLEFT", grid, "TOPLEFT", x, 0)
        line:SetPoint("BOTTOMRIGHT", grid, "BOTTOMLEFT", x + 1, 0)
        grid.lines[index] = line
        index = index + 1
    end

    local y
    for y = 0, height, size do
        line = grid:CreateTexture(nil, math.abs(y - height / 2) <= size / 2 and "BORDER" or "BACKGROUND")
        line:SetTexture("Interface\\Buttons\\WHITE8X8")
        if math.abs(y - height / 2) <= size / 2 then
            line:SetVertexColor(1, 0.82, 0, 0.65)
        else
            line:SetVertexColor(0.18, 0.42, 0.70, 0.24)
        end
        line:SetPoint("TOPLEFT", grid, "TOPLEFT", 0, -y)
        line:SetPoint("BOTTOMRIGHT", grid, "TOPRIGHT", 0, -(y + 1))
        grid.lines[index] = line
        index = index + 1
    end
end

function Layout:RefreshGrid()
    if IsEditActive() and GetEditOption("showGrid") == true then
        self:BuildGrid()
        if self.grid then self.grid:Show() end
    elseif self.grid then
        self.grid:Hide()
    end
end

function Layout:CreateOverlay(id)
    if self.overlays[id] then return self.overlays[id] end

    -- 黄色编辑框只负责拖动/重置/显示名称，不参与真实 UI 的渲染。
    local overlay = CreateFrame("Frame", "TTRLLayoutOverlay" .. FrameNameForId(id), UIParent)
    overlay:SetFrameStrata("TOOLTIP")
    overlay:SetFrameLevel(100)
    overlay:SetToplevel(true)
    overlay:EnableMouse(true)
    TTRL.Style:ApplyBackdrop(overlay)
    overlay:SetBackdropColor(0.05, 0.12, 0.18, 0.30)
    overlay:SetBackdropBorderColor(1, 0.82, 0, 1)
    overlay:Hide()

    overlay.text = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    overlay.text:SetPoint("TOP", overlay, "TOP", 0, -4)
    overlay.text:SetTextColor(1, 0.82, 0)

    overlay.reset = TTRL.Style:CreateButton(nil, overlay, "R", 18, 18)
    overlay.reset:SetPoint("TOPRIGHT", overlay, "TOPRIGHT", -3, -3)
    overlay.reset:SetScript("OnClick", function()
        TTRL.Layout:Reset(this:GetParent().layoutId)
        TTRL.Layout:RefreshOverlays()
    end)

    overlay.resize = CreateFrame("Button", nil, overlay)
    overlay.resize:SetWidth(14)
    overlay.resize:SetHeight(14)
    overlay.resize:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMRIGHT", -3, 3)
    overlay.resize:EnableMouse(true)
    overlay.resize.texture = overlay.resize:CreateTexture(nil, "OVERLAY")
    overlay.resize.texture:SetTexture("Interface\\Buttons\\WHITE8X8")
    overlay.resize.texture:SetVertexColor(1, 0.82, 0, 0.92)
    overlay.resize.texture:SetPoint("TOPLEFT", overlay.resize, "TOPLEFT", 0, 0)
    overlay.resize.texture:SetPoint("BOTTOMRIGHT", overlay.resize, "BOTTOMRIGHT", 0, 0)
    overlay.resize:SetScript("OnMouseDown", function()
        if arg1 == "LeftButton" then
            TTRL.Layout:BeginResize(this:GetParent().layoutId)
        end
    end)
    overlay.resize:SetScript("OnMouseUp", function()
        if arg1 == "LeftButton" then
            TTRL.Layout:EndResize(this:GetParent().layoutId)
        end
    end)
    overlay.resize:SetScript("OnHide", function()
        if TTRL.Layout.resizeId == this:GetParent().layoutId then
            TTRL.Layout:EndResize(this:GetParent().layoutId)
        end
    end)

    overlay:SetScript("OnMouseDown", function()
        if arg1 == "LeftButton" then
            TTRL.Layout:BeginMove(this.layoutId)
        end
    end)
    overlay:SetScript("OnMouseUp", function()
        if arg1 == "LeftButton" then
            TTRL.Layout:EndMove(this.layoutId)
        elseif arg1 == "RightButton" then
            TTRL.Layout:ForwardMouseClick(this.layoutId, arg1)
        end
    end)
    overlay:SetScript("OnHide", function()
        if TTRL.Layout.dragId == this.layoutId then
            TTRL.Layout:EndMove(this.layoutId)
        end
    end)

    overlay.layoutId = id
    self.overlays[id] = overlay
    return overlay
end

function Layout:RefreshOverlays()
    self:TryPending()
    self:RefreshGrid()

    local id, record
    for id, record in pairs(self.frames) do
        local frame = ResolveFrame(record.frameOrName)
        local overlay = self:CreateOverlay(id)
        local show = IsEditActive() and frame and frame.GetLeft and frame.GetTop and frame.IsVisible and frame:IsVisible()

        if show then
            -- 编辑模式选框外扩量：只影响可拖动/可选中的黄色框，不移动真实 UI。
            local overlayPadX = record.options.overlayPadX or 6
            local overlayTop = record.options.overlayTop or 18
            local overlayBottom = record.options.overlayBottom or 6

            overlay.layoutId = id
            overlay.text:SetText(record.options.label or id)
            overlay:ClearAllPoints()
            overlay:SetPoint("TOPLEFT", frame, "TOPLEFT", -overlayPadX, overlayTop)
            overlay:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", overlayPadX, -overlayBottom)
            if overlay.resize then
                if record.options.resizable == true then
                    overlay.resize:Show()
                else
                    overlay.resize:Hide()
                end
            end
            overlay:Show()
        else
            overlay:Hide()
        end
    end
end

TTRL:RegisterMessage("TTRL_OPTION_CHANGED", function(moduleName, key)
    if moduleName == "EditMode" then
        if key == "gridSize" then
            TTRL.Layout.gridSize = nil
        end
        TTRL.Layout:RefreshOverlays()
    end
end)

TTRL:RegisterMessage("TTRL_PROFILE_CHANGED", function()
    local id
    for id in pairs(TTRL.Layout.frames or {}) do
        TTRL.Layout:Restore(id)
    end
    TTRL.Layout:RefreshOverlays()
end)

TTRL:NewDefaults("Layout", {
    enabled = true,
})
