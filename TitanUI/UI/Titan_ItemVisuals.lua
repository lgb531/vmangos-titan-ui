TTRL.ItemVisuals = TTRL.ItemVisuals or {}

local ItemVisuals = TTRL.ItemVisuals
ItemVisuals.levelCache = ItemVisuals.levelCache or {}
ItemVisuals.tooltipHooks = ItemVisuals.tooltipHooks or {}
ItemVisuals.equipmentReady = nil

local QUALITY_BORDER_TEXTURE = "Interface\\Buttons\\UI-ActionButton-Border"
local DEFAULT_SLOT_SIZE = 36

local PAPERDOLL_SLOTS = {
    "AmmoSlot",
    "HeadSlot",
    "NeckSlot",
    "ShoulderSlot",
    "ShirtSlot",
    "ChestSlot",
    "WaistSlot",
    "LegsSlot",
    "FeetSlot",
    "WristSlot",
    "HandsSlot",
    "Finger0Slot",
    "Finger1Slot",
    "Trinket0Slot",
    "Trinket1Slot",
    "BackSlot",
    "MainHandSlot",
    "SecondaryHandSlot",
    "RangedSlot",
    "TabardSlot",
}

local FALLBACK_SLOT_IDS = {
    AmmoSlot = 0,
    HeadSlot = 1,
    NeckSlot = 2,
    ShoulderSlot = 3,
    ShirtSlot = 4,
    ChestSlot = 5,
    WaistSlot = 6,
    LegsSlot = 7,
    FeetSlot = 8,
    WristSlot = 9,
    HandsSlot = 10,
    Finger0Slot = 11,
    Finger1Slot = 12,
    Trinket0Slot = 13,
    Trinket1Slot = 14,
    BackSlot = 15,
    MainHandSlot = 16,
    SecondaryHandSlot = 17,
    RangedSlot = 18,
    TabardSlot = 19,
}

local function NormalizeLevel(level)
    level = tonumber(level)
    if level and level > 0 then return math.floor(level) end
    return nil
end

local function GetFrameSize(frame)
    local size = DEFAULT_SLOT_SIZE
    if frame and frame.GetWidth then
        size = tonumber(frame:GetWidth()) or size
    end
    if size < 1 then size = DEFAULT_SLOT_SIZE end
    return size
end

function ItemVisuals:GetItemString(link)
    if not link then return nil end

    local _, _, itemString = string.find(link, "|H(item:[^|]+)|h")
    if itemString then return itemString end

    _, _, itemString = string.find(link, "H(item:[^|]+)")
    if itemString then return itemString end

    _, _, itemString = string.find(link, "(item:%d+:%d*:%d*:%d*)")
    return itemString
end

function ItemVisuals:GetItemId(link)
    if TTRL.ItemInfo and TTRL.ItemInfo.ParseItemId then
        return TTRL.ItemInfo:ParseItemId(link)
    end

    if not link then return nil end
    local _, _, itemId = string.find(link, "item:(%d+)")
    return tonumber(itemId)
end

function ItemVisuals:GetItemInfoQuery(link)
    return self:GetItemString(link) or self:GetItemId(link) or link
end

function ItemVisuals:GetQualityFromLink(link)
    if not link or not GetItemInfo then return nil end

    local query = self:GetItemInfoQuery(link)
    if not query then return nil end

    local _, _, quality = GetItemInfo(query)
    if quality == nil then
        local itemId = self:GetItemId(link)
        if itemId then
            _, _, quality = GetItemInfo(itemId)
        end
    end

    return tonumber(quality)
end

function ItemVisuals:GetItemInfoLevel(link)
    if not link or not GetItemInfo then return nil end

    local query = self:GetItemInfoQuery(link)
    if not query then return nil end

    local _, _, _, fourth = GetItemInfo(query)
    if fourth == nil then
        local itemId = self:GetItemId(link)
        if itemId then
            _, _, _, fourth = GetItemInfo(itemId)
        end
    end

    -- 1.12 服务端物品查询包会发送 ItemLevel，客户端 Lua API 通常放在第 4 个返回值。
    return NormalizeLevel(fourth)
end

function ItemVisuals:ParseItemLevelText(text)
    if not text then return nil end

    local _, _, level = string.find(text, "物品等级[:：%s]*(%d+)")
    if not level then
        _, _, level = string.find(text, "物品等級[:：%s]*(%d+)")
    end
    if not level then
        _, _, level = string.find(text, "Item Level[:：%s]*(%d+)")
    end

    return NormalizeLevel(level)
end

function ItemVisuals:ScanTooltipForItemLevel(tooltip)
    if not tooltip or not tooltip.GetName or not tooltip.NumLines then return nil end

    local name = tooltip:GetName()
    if not name then return nil end

    local i
    for i = 1, tooltip:NumLines() do
        local line = getglobal(name .. "TextLeft" .. i)
        local text = line and line.GetText and line:GetText()
        local level = self:ParseItemLevelText(text)
        if level then return level end
    end

    return nil
end

function ItemVisuals:EnsureScanTooltip()
    if self.scanTooltip then return self.scanTooltip end

    self.scanTooltip = CreateFrame("GameTooltip", "TTRLItemVisualsScanTooltip", nil, "GameTooltipTemplate")
    return self.scanTooltip
end

function ItemVisuals:ScanHyperlink(link)
    if not link then return nil end

    local tooltip = self:EnsureScanTooltip()
    tooltip:SetOwner(UIParent, "ANCHOR_NONE")
    tooltip:ClearLines()

    if tooltip.SetHyperlink then
        local ok = pcall(tooltip.SetHyperlink, tooltip, link)
        if ok then
            return self:ScanTooltipForItemLevel(tooltip)
        end
    end

    return nil
end

function ItemVisuals:ScanBagItem(bag, slot)
    if bag == nil or slot == nil then return nil end

    local tooltip = self:EnsureScanTooltip()
    tooltip:SetOwner(UIParent, "ANCHOR_NONE")
    tooltip:ClearLines()

    local ok
    if bag == (BANK_CONTAINER or -1) and BankButtonIDToInvSlotID and tooltip.SetInventoryItem then
        ok = pcall(tooltip.SetInventoryItem, tooltip, "player", BankButtonIDToInvSlotID(slot))
    elseif tooltip.SetBagItem then
        ok = pcall(tooltip.SetBagItem, tooltip, bag, slot)
    end

    if ok then
        return self:ScanTooltipForItemLevel(tooltip)
    end

    return nil
end

function ItemVisuals:ScanInventoryItem(unit, slot)
    if not unit or slot == nil then return nil end

    local tooltip = self:EnsureScanTooltip()
    tooltip:SetOwner(UIParent, "ANCHOR_NONE")
    tooltip:ClearLines()

    if tooltip.SetInventoryItem then
        local ok = pcall(tooltip.SetInventoryItem, tooltip, unit, slot)
        if ok then
            return self:ScanTooltipForItemLevel(tooltip)
        end
    end

    return nil
end

function ItemVisuals:GetLinkItemLevel(link)
    if not link then return nil end

    local key = self:GetItemString(link) or link
    local cached = self.levelCache[key]
    if cached then return cached end

    local level = self:GetItemInfoLevel(link) or self:ScanHyperlink(link)
    if level then
        self.levelCache[key] = level
    end
    return level
end

function ItemVisuals:GetBagItemLevel(bag, slot, link)
    link = link or (GetContainerItemLink and GetContainerItemLink(bag, slot))
    local level = self:GetLinkItemLevel(link)
    if not level then
        level = self:ScanBagItem(bag, slot)
    end
    return level
end

function ItemVisuals:GetInventoryItemLevel(unit, slot, link)
    unit = unit or "player"
    link = link or (GetInventoryItemLink and GetInventoryItemLink(unit, slot))
    local level = self:GetLinkItemLevel(link)
    if not level then
        level = self:ScanInventoryItem(unit, slot)
    end
    return level
end

function ItemVisuals:GetInventoryQuality(unit, slot, link)
    local quality
    if GetInventoryItemQuality then
        quality = GetInventoryItemQuality(unit or "player", slot)
    end
    if quality == nil then
        quality = self:GetQualityFromLink(link or (GetInventoryItemLink and GetInventoryItemLink(unit or "player", slot)))
    end
    return tonumber(quality)
end

function ItemVisuals:EnsureQualityBorder(button)
    if not button then return nil end
    if button.TTRLQualityBorder then return button.TTRLQualityBorder end

    local name = button.GetName and button:GetName() or nil
    local border = button:CreateTexture(name and (name .. "TTRLQualityBorder") or nil, "OVERLAY")
    border:SetTexture(QUALITY_BORDER_TEXTURE)
    border:SetBlendMode("ADD")
    border:SetPoint("CENTER", button, "CENTER", 0, 0)
    border:Hide()

    button.TTRLQualityBorder = border
    return border
end

function ItemVisuals:EnsureItemLevelText(button)
    if not button then return nil end
    if button.TTRLItemLevelText then return button.TTRLItemLevelText end

    local name = button.GetName and button:GetName() or nil
    local text = button:CreateFontString(name and (name .. "TTRLItemLevelText") or nil, "OVERLAY", "GameFontNormalSmall")
    text:SetPoint("TOPRIGHT", button, "TOPRIGHT", -2, -1)
    text:SetWidth(GetFrameSize(button))
    text:SetJustifyH("RIGHT")
    text:SetTextColor(0.96, 0.98, 1.00)
    if text.SetFont then
        text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 9, "OUTLINE")
    end
    if text.SetShadowColor then text:SetShadowColor(0, 0, 0, 1) end
    if text.SetShadowOffset then text:SetShadowOffset(1, -1) end
    text:Hide()

    button.TTRLItemLevelText = text
    return text
end

function ItemVisuals:SetQualityBorder(button, quality, hasItem)
    local border = self:EnsureQualityBorder(button)
    if not border then return end

    if not hasItem or quality == nil or not GetItemQualityColor then
        border:Hide()
        return
    end

    local size = GetFrameSize(button)
    border:SetWidth(size + 28)
    border:SetHeight(size + 28)

    local r, g, b = GetItemQualityColor(quality)
    border:SetVertexColor(r, g, b)
    if quality > 1 then
        border:SetAlpha(1)
    else
        border:SetAlpha(0.62)
    end
    border:Show()
end

function ItemVisuals:SetItemLevelText(button, itemLevel, hasItem)
    local text = self:EnsureItemLevelText(button)
    if not text then return end

    if not hasItem or not itemLevel then
        text:Hide()
        return
    end

    text:SetWidth(GetFrameSize(button))
    text:SetText(tostring(itemLevel))
    text:Show()
end

function ItemVisuals:UpdateButton(button, link, itemLevel, hasItem, quality)
    if not button then return end

    if quality == nil then
        quality = self:GetQualityFromLink(link)
    end

    self:SetQualityBorder(button, quality, hasItem)
    self:SetItemLevelText(button, itemLevel, hasItem)
end

function ItemVisuals:TooltipHasItemLevel(tooltip)
    return self:ScanTooltipForItemLevel(tooltip) ~= nil
end

function ItemVisuals:AddTooltipItemLevel(tooltip, itemLevel)
    if not tooltip or not tooltip.AddLine then return end
    itemLevel = NormalizeLevel(itemLevel)
    if not itemLevel or self:TooltipHasItemLevel(tooltip) then return end

    tooltip:AddLine("物品等级: " .. tostring(itemLevel), 0.56, 0.78, 1.00)
    if tooltip.Show then tooltip:Show() end
end

function ItemVisuals:HookTooltipMethod(methodName, afterFunc)
    if self.tooltipHooks[methodName] or not GameTooltip or type(GameTooltip[methodName]) ~= "function" then return end
    self.tooltipHooks[methodName] = true

    local original = GameTooltip[methodName]
    GameTooltip[methodName] = function(frame, a1, a2, a3, a4, a5)
        local result = original(frame, a1, a2, a3, a4, a5)
        TTRL:SafeCall(afterFunc, TTRL.ItemVisuals, frame, a1, a2, a3, a4, a5)
        return result
    end
end

function ItemVisuals:InstallTooltipHooks()
    self:HookTooltipMethod("SetHyperlink", function(selfRef, tooltip, link)
        selfRef:AddTooltipItemLevel(tooltip, selfRef:GetLinkItemLevel(link))
    end)

    self:HookTooltipMethod("SetBagItem", function(selfRef, tooltip, bag, slot)
        selfRef:AddTooltipItemLevel(tooltip, selfRef:GetBagItemLevel(bag, slot))
    end)

    self:HookTooltipMethod("SetInventoryItem", function(selfRef, tooltip, unit, slot)
        selfRef:AddTooltipItemLevel(tooltip, selfRef:GetInventoryItemLevel(unit, slot))
    end)
end

function ItemVisuals:GetPaperDollSlotId(slotName)
    local slotId
    if GetInventorySlotInfo then
        slotId = GetInventorySlotInfo(slotName)
    end
    if slotId == nil then
        slotId = FALLBACK_SLOT_IDS[slotName]
    end
    return slotId
end

function ItemVisuals:UpdateEquipmentSlot(slotName)
    local button = getglobal("Character" .. slotName)
    if not button then return end

    local slotId = self:GetPaperDollSlotId(slotName)
    if slotId == nil then
        self:UpdateButton(button, nil, nil, nil, nil)
        return
    end

    local link = GetInventoryItemLink and GetInventoryItemLink("player", slotId)
    local hasItem = link ~= nil
    local quality = self:GetInventoryQuality("player", slotId, link)
    local itemLevel = self:GetInventoryItemLevel("player", slotId, link)
    self:UpdateButton(button, link, itemLevel, hasItem, quality)
end

function ItemVisuals:UpdateEquipment()
    local i
    for i = 1, table.getn(PAPERDOLL_SLOTS) do
        self:UpdateEquipmentSlot(PAPERDOLL_SLOTS[i])
    end
end

function ItemVisuals:HookFrameOnShow(frame)
    if not frame or frame.TTRLItemVisualsOnShowHooked then return end
    frame.TTRLItemVisualsOnShowHooked = true

    local oldOnShow = frame.GetScript and frame:GetScript("OnShow") or nil
    frame:SetScript("OnShow", function()
        if oldOnShow then oldOnShow() end
        TTRL.ItemVisuals:UpdateEquipment()
    end)
end

function ItemVisuals:InstallEquipment()
    if self.equipmentReady then return end
    self.equipmentReady = true

    self:HookFrameOnShow(CharacterFrame)
    self:HookFrameOnShow(PaperDollFrame)

    local frame = CreateFrame("Frame", "TTRLItemVisualsEquipmentEventFrame", UIParent)
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("UNIT_INVENTORY_CHANGED")
    frame:SetScript("OnEvent", function()
        if event == "UNIT_INVENTORY_CHANGED" and arg1 and arg1 ~= "player" then return end
        TTRL.ItemVisuals:UpdateEquipment()
    end)
    self.equipmentFrame = frame

    self:UpdateEquipment()
end

TTRL:NewDefaults("ItemVisuals", {
    enabled = true,
})

TTRL:NewModule("ItemVisuals", 37, function()
    TTRL.ItemVisuals:InstallTooltipHooks()
    TTRL.ItemVisuals:InstallEquipment()
end)
