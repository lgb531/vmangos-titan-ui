TTRL.WorldMap = TTRL.WorldMap or {}

local WorldMap = TTRL.WorldMap
WorldMap.exploreFrames = WorldMap.exploreFrames or {}

local function Clamp(value, minValue, maxValue)
    value = tonumber(value) or minValue
    if value < minValue then return minValue end
    if value > maxValue then return maxValue end
    return value
end

local function ModValue(value, modValue)
    if math.mod then
        return math.mod(value, modValue)
    end
    return value - math.floor(value / modValue) * modValue
end

function WorldMap:GetScale()
    local scale = TTRL.Profile:GetOption("WorldMap", "scale")
    local minScale = TTRL.Profile:GetOption("WorldMap", "minScale") or 0.4
    local maxScale = TTRL.Profile:GetOption("WorldMap", "maxScale") or 0.8
    return Clamp(scale or 0.8, minScale, maxScale)
end

function WorldMap:SetScale(scale)
    local minScale = TTRL.Profile:GetOption("WorldMap", "minScale") or 0.4
    local maxScale = TTRL.Profile:GetOption("WorldMap", "maxScale") or 0.8
    scale = Clamp(scale, minScale, maxScale)

    TTRL.Profile:SetOption("WorldMap", "scale", scale)
    if WorldMapFrame then
        WorldMapFrame:SetScale(scale)
    end
end

function WorldMap:HandleMouseWheel(delta)
    if not IsShiftKeyDown or not IsShiftKeyDown() then
        return
    end

    local current = WorldMapFrame and WorldMapFrame:GetScale() or self:GetScale()
    local step = TTRL.Profile:GetOption("WorldMap", "scaleStep") or 0.05
    self:SetScale(current + (delta or 0) * step)
end

function WorldMap:IsAllowed()
    if Cartographer then return false end
    if METAMAP_TITLE then return false end
    if not WorldMapFrame or not WorldMapButton or not WorldMapDetailFrame then return false end
    return true
end

function WorldMap:IsRevealEnabled()
    if not self:IsAllowed() then return false end
    if not TTRL_WORLD_MAP_OVERLAY_DATA then return false end
    return TTRL.Profile:GetOption("WorldMap", "revealUnexplored") == true
end

function WorldMap:HideExploreFrames()
    local _, frame
    for _, frame in pairs(self.exploreFrames or {}) do
        if frame then frame:Hide() end
    end
end

function WorldMap:ClearReveal()
    local i, overlay
    local count = NUM_WORLDMAP_OVERLAYS or 0
    for i = 1, count do
        overlay = getglobal and getglobal("WorldMapOverlay" .. i)
        if overlay then overlay:Hide() end
    end

    self:HideExploreFrames()
end

function WorldMap:UnpackOverlay(prefix, hash)
    local _, _, storedPrefix, textureName, textureWidth, textureHeight, offsetX, offsetY
    local mapPointX, mapPointY, name

    _, _, storedPrefix, textureName, textureWidth, textureHeight, offsetX, offsetY =
        string.find(hash or "", "^([|]?)([^:]+):([^:]+):([^:]+):([^:]+):([^:]+)")
    if not textureName or not offsetY then return nil end

    _, _, mapPointX, mapPointY =
        string.find(hash, "^[|]?[^:]+:[^:]+:[^:]+:[^:]+:[^:]+:([^:]+):([^:]+)")
    if not mapPointY then
        mapPointX = 0
        mapPointY = 0
    end

    if storedPrefix ~= "|" then
        name = textureName
        textureName = prefix .. textureName
    end

    return textureName, textureWidth + 0, textureHeight + 0, offsetX + 0, offsetY + 0, mapPointX + 0, mapPointY + 0, name
end

function WorldMap:GetRevealOverlay(index)
    local name = "WorldMapOverlay" .. index
    local texture = getglobal and getglobal(name)
    if not texture then
        texture = WorldMapDetailFrame:CreateTexture(name, "ARTWORK")
    end
    if index > (NUM_WORLDMAP_OVERLAYS or 0) then
        NUM_WORLDMAP_OVERLAYS = index
    end
    return texture
end

function WorldMap:ApplyReveal()
    if not self:IsAllowed() then return end

    if not TTRL_WORLD_MAP_OVERLAY_DATA or TTRL.Profile:GetOption("WorldMap", "revealUnexplored") ~= true then
        self:HideExploreFrames()
        return
    end

    local mapFileName = GetMapInfo and GetMapInfo() or nil
    if not mapFileName then mapFileName = "World" end

    local zoneData = TTRL_WORLD_MAP_OVERLAY_DATA and TTRL_WORLD_MAP_OVERLAY_DATA[mapFileName]
    if not zoneData then return end

    local prefix = "Interface\\WorldMap\\" .. mapFileName .. "\\"
    local numOverlays = GetNumMapOverlays and GetNumMapOverlays() or 0
    local alreadyKnown = {}
    local i, j, k, textureName, textureWidth, textureHeight, offsetX, offsetY, mapPointX, mapPointY

    for i = 1, numOverlays do
        if GetMapOverlayInfo then
            textureName, textureWidth, textureHeight, offsetX, offsetY, mapPointX, mapPointY = GetMapOverlayInfo(i)
            if textureName then
                alreadyKnown[textureName] = true
            end
        end
    end

    self:HideExploreFrames()

    local errata = {
        ["Interface\\WorldMap\\Tirisfal\\BRIGHTWATERLAKE"] = { offsetX = { 587, 584 } },
        ["Interface\\WorldMap\\Silverpine\\BERENSPERIL"] = { offsetY = { 417, 415 } },
    }

    local textureCount = 0
    local showMarkers = TTRL.Profile:GetOption("WorldMap", "revealMarkers") == true

    for i = 1, table.getn(zoneData) do
        local hash = zoneData[i]
        local name
        textureName, textureWidth, textureHeight, offsetX, offsetY, mapPointX, mapPointY, name =
            self:UnpackOverlay(prefix, hash)

        if textureName then
            local known = alreadyKnown[textureName]

            if showMarkers and not known then
                self.exploreFrames[i] = self.exploreFrames[i] or CreateFrame("Frame", nil, WorldMapDetailFrame)
                local explore = self.exploreFrames[i]
                explore:SetWidth(16)
                explore:SetHeight(16)
                explore:ClearAllPoints()
                explore:SetPoint("TOPLEFT", WorldMapDetailFrame, "TOPLEFT", offsetX + textureWidth / 2, -offsetY - textureHeight / 2)
                explore:SetFrameLevel(255)
                explore.name = mapFileName .. " (" .. (name or "?") .. ")"
                explore.tex = explore.tex or explore:CreateTexture(nil, "OVERLAY")
                explore.tex:SetBlendMode("ADD")
                explore.tex:SetTexCoord(.08, .92, .08, .92)
                explore.tex:SetAllPoints()
                explore.tex:SetTexture("Interface\\WorldMap\\WorldMap-MagnifyingGlass")
                explore:EnableMouse(true)
                explore:SetScript("OnEnter", function()
                    local tooltip = WorldMapTooltip or GameTooltip
                    tooltip:ClearLines()
                    tooltip:SetOwner(this, "ANCHOR_TOP")
                    tooltip:AddLine("探索点:", .3, 1, .8)
                    tooltip:AddLine(this.name, 1, 1, 1)
                    tooltip:Show()
                end)
                explore:SetScript("OnLeave", function()
                    local tooltip = WorldMapTooltip or GameTooltip
                    tooltip:Hide()
                end)
                explore:Show()
            end

            if errata[textureName] and errata[textureName].offsetX and errata[textureName].offsetX[1] == offsetX then
                offsetX = errata[textureName].offsetX[2]
            end
            if errata[textureName] and errata[textureName].offsetY and errata[textureName].offsetY[1] == offsetY then
                offsetY = errata[textureName].offsetY[2]
            end

            local numTexturesHorz = math.ceil(textureWidth / 256)
            local numTexturesVert = math.ceil(textureHeight / 256)
            local texturePixelWidth, textureFileWidth, texturePixelHeight, textureFileHeight, texture

            for j = 1, numTexturesVert do
                if j < numTexturesVert then
                    texturePixelHeight = 256
                    textureFileHeight = 256
                else
                    texturePixelHeight = ModValue(textureHeight, 256)
                    if texturePixelHeight == 0 then texturePixelHeight = 256 end
                    textureFileHeight = 16
                    while textureFileHeight < texturePixelHeight do
                        textureFileHeight = textureFileHeight * 2
                    end
                end

                for k = 1, numTexturesHorz do
                    if k < numTexturesHorz then
                        texturePixelWidth = 256
                        textureFileWidth = 256
                    else
                        texturePixelWidth = ModValue(textureWidth, 256)
                        if texturePixelWidth == 0 then texturePixelWidth = 256 end
                        textureFileWidth = 16
                        while textureFileWidth < texturePixelWidth do
                            textureFileWidth = textureFileWidth * 2
                        end
                    end

                    textureCount = textureCount + 1
                    texture = self:GetRevealOverlay(textureCount)
                    texture:SetWidth(texturePixelWidth)
                    texture:SetHeight(texturePixelHeight)
                    texture:SetTexCoord(0, texturePixelWidth / textureFileWidth, 0, texturePixelHeight / textureFileHeight)
                    texture:ClearAllPoints()
                    texture:SetPoint("TOPLEFT", WorldMapDetailFrame, "TOPLEFT", offsetX + (256 * (k - 1)), -(offsetY + (256 * (j - 1))))
                    texture:SetTexture(textureName .. (((j - 1) * numTexturesHorz) + k))

                    if known then
                        texture:SetVertexColor(1, 1, 1, 1)
                    else
                        texture:SetVertexColor(.4, .4, .4, 1)
                    end
                    texture:Show()
                end
            end
        end
    end
end

function WorldMap:RefreshReveal()
    if WorldMapFrame and WorldMapFrame:IsShown() and WorldMapFrame_Update then
        WorldMapFrame_Update()
    end
end

function WorldMap:RegisterSpecialFrame()
    if self.specialFrameRegistered then return end

    if AddSpecialFrame then
        AddSpecialFrame("WorldMapFrame")
    elseif UISpecialFrames then
        table.insert(UISpecialFrames, "WorldMapFrame")
    end

    self.specialFrameRegistered = true
end

function WorldMap:ApplyWindowLayout()
    if not WorldMapFrame then return end

    if UIPanelWindows then
        UIPanelWindows["WorldMapFrame"] = { area = "center" }
    end
    self:RegisterSpecialFrame()

    if BlackoutWorld then
        BlackoutWorld:Hide()
    end

    WorldMapFrame:SetScale(self:GetScale())
    WorldMapFrame:SetMovable(true)
    WorldMapFrame:EnableMouse(true)
    WorldMapFrame:EnableMouseWheel(true)

    if WorldMapFrame.SetClampedToScreen then
        WorldMapFrame:SetClampedToScreen(true)
    end

    if WorldMapButton then
        WorldMapButton:EnableMouseWheel(true)
    end

    local centerX, centerY = WorldMapFrame:GetCenter()
    if not WorldMapFrame.TTRLPositioned or not centerX or not centerY then
        WorldMapFrame:ClearAllPoints()
        WorldMapFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 28)
        WorldMapFrame.TTRLPositioned = true
    end

    if WorldMapButton and WorldMapButton.GetWidth and WorldMapButton.GetHeight then
        local width = WorldMapButton:GetWidth()
        local height = WorldMapButton:GetHeight()
        if width and width > 0 then
            WorldMapFrame:SetWidth(width + 15)
        end
        if height and height > 0 then
            WorldMapFrame:SetHeight(height + 55)
        end
    end

    local frameWidth = WorldMapFrame.GetWidth and WorldMapFrame:GetWidth() or 0
    local frameHeight = WorldMapFrame.GetHeight and WorldMapFrame:GetHeight() or 0

    if frameWidth <= 0 then
        WorldMapFrame:SetWidth(1024)
    end
    if frameHeight <= 0 then
        WorldMapFrame:SetHeight(768)
    end

    if WorldMapFrameTitle then
        WorldMapFrameTitle:ClearAllPoints()
        WorldMapFrameTitle:SetPoint("TOP", WorldMapFrame, "TOP", 0, 17)
    end
end

function WorldMap:Apply()
    self:InstallRevealHook()
    self:ApplyWindowLayout()
    if not WorldMapFrame then return end

    self:ApplyReveal()
end

function WorldMap:InstallRevealHook()
    if self.revealHooked then return end
    if not WorldMapFrame_Update then return end

    self.oldWorldMapFrameUpdate = WorldMapFrame_Update
    WorldMapFrame_Update = function(a1, a2, a3, a4, a5, a6, a7, a8, a9, a10)
        TTRL.WorldMap:ClearReveal()
        TTRL.WorldMap.oldWorldMapFrameUpdate(a1, a2, a3, a4, a5, a6, a7, a8, a9, a10)
        TTRL.WorldMap:ApplyReveal()
    end
    self.revealHooked = true
end

function WorldMap:InstallHooks()
    self:InstallRevealHook()
    if self.hooked then return end
    if not WorldMapFrame then return end

    self.hooked = true

    local oldOnShow = WorldMapFrame:GetScript("OnShow")
    WorldMapFrame:SetScript("OnShow", function()
        TTRL.WorldMap:ApplyWindowLayout()
        if oldOnShow then oldOnShow() end
        TTRL.WorldMap:Apply()
    end)

    local oldOnMouseWheel = WorldMapFrame:GetScript("OnMouseWheel")
    WorldMapFrame:SetScript("OnMouseWheel", function()
        if IsShiftKeyDown and IsShiftKeyDown() then
            TTRL.WorldMap:HandleMouseWheel(arg1)
            return
        end
        if oldOnMouseWheel then oldOnMouseWheel() end
    end)

    if WorldMapButton then
        local oldButtonWheel = WorldMapButton:GetScript("OnMouseWheel")
        WorldMapButton:SetScript("OnMouseWheel", function()
            if IsShiftKeyDown and IsShiftKeyDown() then
                TTRL.WorldMap:HandleMouseWheel(arg1)
                return
            end
            if oldButtonWheel then oldButtonWheel() end
        end)
    end

    local oldOnMouseDown = WorldMapFrame:GetScript("OnMouseDown")
    WorldMapFrame:SetScript("OnMouseDown", function()
        if arg1 == "LeftButton" then
            WorldMapFrame:StartMoving()
            return
        end
        if oldOnMouseDown then oldOnMouseDown() end
    end)

    local oldOnMouseUp = WorldMapFrame:GetScript("OnMouseUp")
    WorldMapFrame:SetScript("OnMouseUp", function()
        WorldMapFrame:StopMovingOrSizing()
        if oldOnMouseUp then oldOnMouseUp() end
    end)

    if ToggleWorldMap and not self.toggleHooked then
        self.oldToggleWorldMap = ToggleWorldMap
        ToggleWorldMap = function()
            if WorldMapFrame and TTRL:IsModuleEnabled("WorldMap") then
                if WorldMapFrame:IsShown() then
                    WorldMapFrame:Hide()
                else
                    TTRL.WorldMap:ApplyWindowLayout()
                    WorldMapFrame:Show()
                end
            elseif TTRL.WorldMap.oldToggleWorldMap then
                TTRL.WorldMap.oldToggleWorldMap()
            end
        end
        self.toggleHooked = true
    end

end

function WorldMap:InstallEventFrame()
    if self.eventFrame then return end

    self.eventFrame = CreateFrame("Frame", "TTRLWorldMapEventFrame")
    self.eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    self.eventFrame:SetScript("OnEvent", function()
        TTRL.WorldMap:InstallRevealHook()
        TTRL.WorldMap:InstallHooks()
        TTRL.WorldMap:Apply()
        TTRL.WorldMap:RefreshReveal()
    end)
end

function WorldMap:Init()
    self:InstallEventFrame()
    self:InstallRevealHook()
    self:InstallHooks()
    self:Apply()
end

function WorldMap:OnOptionChanged(key, value)
    if key == "revealUnexplored" then
        self:InstallRevealHook()
        if value then
            self:RefreshReveal()
        else
            self:ClearReveal()
            self:RefreshReveal()
        end
    end
end

TTRL:NewDefaults("WorldMap", {
    enabled = true,
    scale = 0.8,
    minScale = 0.4,
    maxScale = 0.8,
    scaleStep = 0.05,
    revealUnexplored = true,
    revealMarkers = false,
})

TTRL:NewModule("WorldMap", 42, function()
    TTRL.WorldMap:Init()
end)
