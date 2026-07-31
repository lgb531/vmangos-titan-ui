TTRL.Bags = TTRL.Bags or {}

local Bags = TTRL.Bags
Bags.buttons = Bags.buttons or {}
Bags.bankButtons = Bags.bankButtons or {}
Bags.keyButtons = Bags.keyButtons or {}
Bags.dummies = Bags.dummies or {}
Bags.hooksInstalled = nil
Bags.bankAtBank = nil
Bags.lastCurrencyRequestAt = nil

local BAG_IDS = { 0, 1, 2, 3, 4 }
local BANK_CONTAINER_ID = BANK_CONTAINER or -1
local KEYRING_CONTAINER_ID = KEYRING_CONTAINER or -2
local BANK_IDS = { BANK_CONTAINER_ID, 5, 6, 7, 8, 9, 10 }
local KEY_IDS = { KEYRING_CONTAINER_ID }
local TITAN_SHARD_TOKEN_IDS = {
    [42600] = true,
    [42601] = true,
}

local SLOT_SIZE = 36
local SLOT_GAP = 4
local COLUMNS = 8
local PAD = 14
local HEADER_HEIGHT = 64
local FOOTER_HEIGHT = 44

local function GetBagDummy(frame, bag)
    if not frame then return nil end
    Bags.dummies[frame] = Bags.dummies[frame] or {}
    Bags.dummies[frame][bag] = Bags.dummies[frame][bag] or CreateFrame("Frame", nil, frame)

    local dummy = Bags.dummies[frame][bag]
    dummy:SetParent(frame)
    dummy:SetID(bag)
    dummy:SetAllPoints(frame)
    return dummy
end

local function FormatSlotText(free, total)
    return "空格 " .. tostring(free) .. "/" .. tostring(total)
end

local function GetContainerSlotCount(bag)
    local slots = GetContainerNumSlots and GetContainerNumSlots(bag) or 0
    if bag == KEYRING_CONTAINER_ID and GetKeyRingSize then
        slots = GetKeyRingSize() or slots
    end
    return slots or 0
end

local function CountFreeSlots(list)
    local free = 0
    local total = 0
    local i
    for i = 1, table.getn(list) do
        local bag = list[i]
        local numSlots = GetContainerSlotCount(bag)
        total = total + numSlots
        local slot
        for slot = 1, numSlots do
            local texture = GetContainerItemInfo and GetContainerItemInfo(bag, slot)
            if not texture then
                free = free + 1
            end
        end
    end
    return free, total
end

local function CountOfflineSlots(snapshot)
    local free = 0
    local total = 0
    if not snapshot or not snapshot.slots then return free, total end

    local i
    for i = 1, table.getn(snapshot.slots) do
        total = total + 1
        if not snapshot.slots[i] or not snapshot.slots[i].texture then
            free = free + 1
        end
    end
    return free, total
end

local function HideDefaultContainers()
    local maxFrames = NUM_CONTAINER_FRAMES or 12
    local i
    for i = 1, maxFrames do
        local frame = getglobal("ContainerFrame" .. i)
        if frame and frame.Hide then
            frame:Hide()
        end
    end
    if BankFrame and BankFrame.Hide then
        BankFrame:Hide()
    end
end

local function SetButtonEnabled(button, enabled)
    if not button then return end
    if enabled then
        if button.Enable then button:Enable() end
        button:SetAlpha(1)
    else
        if button.Disable then button:Disable() end
        button:SetAlpha(0.45)
    end
end

local function GetItemIdFromContainerSlot(bag, slot)
    if not GetContainerItemLink then return nil end

    local link = GetContainerItemLink(bag, slot)
    if not link then return nil end

    local _, _, itemId = string.find(link, "Hitem:(%d+)")
    return tonumber(itemId)
end

local function IsShardTokenSlot(bag, slot)
    local itemId = GetItemIdFromContainerSlot(bag, slot)
    return itemId and TITAN_SHARD_TOKEN_IDS[itemId]
end

local function ScheduleShardBalanceRefresh()
    if TTRL.Bags.RequestCurrency then
        TTRL.Bags:RequestCurrency(true)
    end

    if not Bags.currencyRefreshFrame then
        Bags.currencyRefreshFrame = CreateFrame("Frame", "TTRLBagsCurrencyRefreshFrame")
        Bags.currencyRefreshFrame:Hide()
        Bags.currencyRefreshFrame:SetScript("OnUpdate", function()
            local now = GetTime and GetTime() or 0
            if not TTRL.Bags.pendingCurrencyRefreshAt or now < TTRL.Bags.pendingCurrencyRefreshAt then
                return
            end

            TTRL.Bags.pendingCurrencyRefreshAt = nil
            this:Hide()
            if TTRL.Bags.RequestCurrency then
                TTRL.Bags:RequestCurrency(true)
            end
        end)
    end

    -- 物品使用先到服务器结算，再延迟拉一次权威余额，避免本地猜数。
    Bags.pendingCurrencyRefreshAt = (GetTime and GetTime() or 0) + 0.25
    Bags.currencyRefreshFrame:Show()
end

local function ShowTooltip(owner, title, line1, line2)
    if not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:SetText(title or "")
    if line1 then GameTooltip:AddLine(line1, 0.7, 0.85, 1) end
    if line2 then GameTooltip:AddLine(line2, 0.55, 0.6, 0.65) end
    GameTooltip:Show()
end

local function ApplyItemButtonLook(button)
    button:SetWidth(SLOT_SIZE)
    button:SetHeight(SLOT_SIZE)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    if button.RegisterForDrag then
        button:RegisterForDrag("LeftButton")
    end

    button.emptyBg = button:CreateTexture(button:GetName() .. "EmptyBg", "BACKGROUND")
    button.emptyBg:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot")
    button.emptyBg:SetAllPoints(button)
    button.emptyBg:SetVertexColor(1, 1, 1, 0.82)

    button:SetNormalTexture("Interface\\Buttons\\UI-Quickslot2")
    local normal = button:GetNormalTexture()
    if normal then
        normal:SetWidth(64)
        normal:SetHeight(64)
        normal:ClearAllPoints()
        normal:SetPoint("CENTER", button, "CENTER", 0, -1)
        normal:SetVertexColor(0.45, 0.48, 0.52)
    end

    button:SetPushedTexture("Interface\\Buttons\\UI-Quickslot-Depress")
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
end

local function CreateItemButton(parent, index, prefix)
    local name = tostring(prefix or "TTRLBagsItem") .. index
    local button = CreateFrame("Button", name, parent, "ContainerFrameItemButtonTemplate")
    ApplyItemButtonLook(button)

    button:SetScript("OnClick", function()
        if this.offline then return end
        if not this.bag or not this.slot then return end

        local shouldRefreshShard = arg1 == "RightButton" and IsShardTokenSlot(this.bag, this.slot)

        if this.bag == BANK_CONTAINER_ID then
            if arg1 == "LeftButton" then
                if IsShiftKeyDown and IsShiftKeyDown() and ChatFrameEditBox and ChatFrameEditBox:IsVisible() then
                    local link = GetContainerItemLink and GetContainerItemLink(this.bag, this.slot)
                    if link then ChatFrameEditBox:Insert(link) end
                elseif PickupContainerItem then
                    PickupContainerItem(this.bag, this.slot)
                end
            elseif UseContainerItem then
                UseContainerItem(this.bag, this.slot)
            end
        elseif ContainerFrameItemButton_OnClick then
            ContainerFrameItemButton_OnClick(arg1)
        elseif arg1 == "RightButton" and UseContainerItem then
            UseContainerItem(this.bag, this.slot)
        elseif PickupContainerItem then
            PickupContainerItem(this.bag, this.slot)
        end

        if shouldRefreshShard then
            ScheduleShardBalanceRefresh()
        end

        if TTRL.Bags.RefreshVisible then
            TTRL.Bags:RefreshVisible()
        end
    end)

    button:SetScript("OnDragStart", function()
        if not this.offline and this.bag and this.slot and PickupContainerItem then
            PickupContainerItem(this.bag, this.slot)
        end
    end)

    button:SetScript("OnReceiveDrag", function()
        if not this.offline and this.bag and this.slot and PickupContainerItem then
            PickupContainerItem(this.bag, this.slot)
        end
    end)

    button:SetScript("OnEnter", function()
        if not GameTooltip then return end
        GameTooltip:SetOwner(this, "ANCHOR_RIGHT")

        if this.offline then
            if this.link and GameTooltip.SetHyperlink then
                GameTooltip:SetHyperlink(this.link)
                GameTooltip:AddLine("离线银行 - 只读", 0.55, 0.7, 1)
                GameTooltip:Show()
            else
                GameTooltip:SetText("空格")
            end
            return
        end

        if this.bag == BANK_CONTAINER_ID and BankButtonIDToInvSlotID and GameTooltip.SetInventoryItem then
            GameTooltip:SetInventoryItem("player", BankButtonIDToInvSlotID(this.slot))
        elseif this.bag and this.slot and GameTooltip.SetBagItem then
            GameTooltip:SetBagItem(this.bag, this.slot)
        else
            GameTooltip:SetText("空格")
        end

        local locked, readable
        if GetContainerItemInfo then
            local _
            _, _, locked, _, readable = GetContainerItemInfo(this.bag, this.slot)
        end
        if MerchantFrame and MerchantFrame:IsShown() and not locked and ShowContainerSellCursor then
            ShowContainerSellCursor(this.bag, this.slot)
        elseif readable and ShowInspectCursor then
            ShowInspectCursor()
        elseif ResetCursor then
            ResetCursor()
        end
    end)

    button:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
        if ResetCursor then ResetCursor() end
    end)

    return button
end

local function CreateTextButton(name, parent, label, width)
    local button = TTRL.Style:CreateButton(name, parent, label, width or 48, 22)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    return button
end

function Bags:CreateShell(name, title)
    local frame = TTRL.Style:CreatePanel(name, UIParent, 360, 360)
    frame:SetFrameStrata("HIGH")
    if frame.SetClampedToScreen then frame:SetClampedToScreen(true) end
    if frame.SetToplevel then frame:SetToplevel(true) end
    frame:Hide()

    if UISpecialFrames then
        table.insert(UISpecialFrames, name)
    end

    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -12)
    frame.title:SetText(title)
    frame.title:SetTextColor(1.0, 0.82, 0)

    frame.countText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.countText:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -48, -13)
    frame.countText:SetTextColor(0.7, 0.85, 1)

    frame.close = TTRL.Style:CreateButton(name .. "CloseButton", frame, "X", 22, 22)
    frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -8)
    frame.close:SetScript("OnClick", function()
        this:GetParent():Hide()
    end)

    frame.statusText = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    frame.statusText:SetPoint("CENTER", frame, "CENTER", 0, -8)
    frame.statusText:SetTextColor(0.62, 0.68, 0.74)
    frame.statusText:Hide()

    frame.footer = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.footer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, 24)
    frame.footer:SetTextColor(0.65, 0.68, 0.72)

    frame.money = CreateFrame("Frame", name .. "MoneyFrame", frame, "SmallMoneyFrameTemplate")
    frame.money:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -18, 10)
    frame.money:Hide()
    local moneyPrefix = getglobal(name .. "MoneyFramePrefixText")
    if moneyPrefix then moneyPrefix:SetText("") end
    local moneyName = getglobal(name .. "MoneyFrameNameText") or getglobal(name .. "MoneyFrameText")
    if moneyName and moneyName.SetText then moneyName:SetText("") end

    frame.shardFrame = CreateFrame("Frame", name .. "ShardFrame", frame)
    frame.shardFrame:SetWidth(76)
    frame.shardFrame:SetHeight(16)
    frame.shardFrame:SetPoint("RIGHT", frame.money, "LEFT", -10, 0)
    frame.shardFrame:Hide()

    frame.shardFrame.icon = frame.shardFrame:CreateTexture(nil, "ARTWORK")
    frame.shardFrame.icon:SetWidth(14)
    frame.shardFrame.icon:SetHeight(14)
    frame.shardFrame.icon:SetPoint("RIGHT", frame.shardFrame, "RIGHT", 0, 0)
    frame.shardFrame.icon:SetTexture(TTRL_TITAN_SHARD_ICON or "Interface\\Icons\\inv_ingot_titansteel_dark")

    frame.shardFrame.text = frame.shardFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.shardFrame.text:SetPoint("RIGHT", frame.shardFrame.icon, "LEFT", -3, 0)
    frame.shardFrame.text:SetTextColor(0.0, 0.44, 0.87)
    frame.shardFrame.text:SetText("0")

    return frame
end

function Bags:CreateFrame()
    if self.frame then return end

    local frame = self:CreateShell("TTRLBagsFrame", "行囊")
    frame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -58, 82)
    frame.showCurrency = true
    frame.footer:SetText("")

    frame.bankButton = CreateTextButton("TTRLBagsBankButton", frame, "银行", 46)
    frame.bankButton:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -36)
    frame.bankButton:SetScript("OnClick", function()
        TTRL.Bags:ToggleBank()
    end)
    frame.bankButton:SetScript("OnEnter", function()
        ShowTooltip(this, "离线银行", "不在银行员处时显示上次缓存。", "先打开一次银行即可保存快照。")
    end)
    frame.bankButton:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

    frame.keyButton = CreateTextButton("TTRLBagsKeyButton", frame, "钥匙", 46)
    frame.keyButton:SetPoint("LEFT", frame.bankButton, "RIGHT", 4, 0)
    frame.keyButton:SetScript("OnClick", function()
        TTRL.Bags:ToggleKeys()
    end)
    frame.keyButton:SetScript("OnEnter", function()
        ShowTooltip(this, "钥匙链", "显示 1.12 原生钥匙链格子。")
    end)
    frame.keyButton:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

    frame.sortButton = CreateTextButton("TTRLBagsSortButton", frame, "整理", 52)
    frame.sortButton:SetPoint("LEFT", frame.keyButton, "RIGHT", 4, 0)
    frame.sortButton:SetScript("OnClick", function()
        if TTRL.BagSort then
            TTRL.BagSort:SortBags(arg1 == "RightButton")
        end
    end)
    frame.sortButton:SetScript("OnEnter", function()
        ShowTooltip(this, "整理背包", "左键：正序整理", "右键：逆序整理")
    end)
    frame.sortButton:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

    frame:SetScript("OnShow", function()
        TTRL.Bags:Refresh()
    end)

    self.frame = frame
    TTRL.Layout:RegisterFrame("TTRLBagsFrame", frame, { label = "TTRL 行囊" })
end

function Bags:CreateBankFrame()
    if self.bankFrame then return end

    local frame = self:CreateShell("TTRLBankFrame", "银行")
    frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 60, -80)
    frame.footer:SetText("银行缓存")
    frame.close:SetScript("OnClick", function()
        TTRL.Bags:CloseBank()
    end)

    frame.sortButton = CreateTextButton("TTRLBankSortButton", frame, "整理", 52)
    frame.sortButton:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -36)
    frame.sortButton:SetScript("OnClick", function()
        if TTRL.Bags.bankFrame and TTRL.Bags.bankFrame.offline then
            TTRL:Print("离线银行为只读，不能整理。")
            return
        end
        if TTRL.BagSort then
            TTRL.BagSort:SortBank(arg1 == "RightButton")
        end
    end)
    frame.sortButton:SetScript("OnEnter", function()
        ShowTooltip(this, "整理银行", "左键：正序整理", "右键：逆序整理；离线银行只读。")
    end)
    frame.sortButton:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

    frame:SetScript("OnShow", function()
        TTRL.Bags:RefreshBank()
    end)

    self.bankFrame = frame
    TTRL.Layout:RegisterFrame("TTRLBankFrame", frame, { label = "TTRL 银行" })
end

function Bags:CreateKeyFrame()
    if self.keyFrame then return end

    local frame = self:CreateShell("TTRLKeyringFrame", "钥匙链")
    frame:SetPoint("BOTTOMLEFT", self.frame or UIParent, "TOPLEFT", 0, 4)
    frame.footer:SetText("KEYRING_CONTAINER")
    frame.close:SetScript("OnClick", function()
        TTRL.Bags:CloseKeys()
    end)

    frame:SetScript("OnShow", function()
        TTRL.Bags:RefreshKeys()
    end)

    self.keyFrame = frame
    TTRL.Layout:RegisterFrame("TTRLKeyringFrame", frame, { label = "TTRL 钥匙链" })
end

function Bags:EnsureButtons(bucket, parent, prefix, needed)
    while table.getn(bucket) < needed do
        local index = table.getn(bucket) + 1
        table.insert(bucket, CreateItemButton(parent, index, prefix))
    end
end

function Bags:CollectSlots(list)
    local slots = {}
    local i
    for i = 1, table.getn(list) do
        local bag = list[i]
        local numSlots = GetContainerSlotCount(bag)
        local slot
        for slot = 1, numSlots do
            table.insert(slots, { bag = bag, slot = slot })
        end
    end
    return slots
end

function Bags:PaintButton(button, frame, bag, slot)
    local dummy = GetBagDummy(frame, bag)
    button:SetParent(dummy)
    button:SetID(slot)
    button.bag = bag
    button.slot = slot
    button.offline = nil

    local texture, count, locked
    if GetContainerItemInfo then
        texture, count, locked = GetContainerItemInfo(bag, slot)
    end
    local link = GetContainerItemLink and GetContainerItemLink(bag, slot)
    button.link = link

    if SetItemButtonTexture then
        SetItemButtonTexture(button, texture)
    else
        local icon = getglobal(button:GetName() .. "IconTexture")
        if icon then icon:SetTexture(texture) end
    end

    if SetItemButtonCount then
        SetItemButtonCount(button, count)
    end
    if SetItemButtonDesaturated then
        SetItemButtonDesaturated(button, locked, 0.5, 0.5, 0.5)
    end

    if button.emptyBg then
        if texture then button.emptyBg:Hide() else button.emptyBg:Show() end
    end

    local cooldown = getglobal(button:GetName() .. "Cooldown")
    if cooldown and not texture then
        cooldown:Hide()
    end

    if TTRL.ItemVisuals and TTRL.ItemVisuals.UpdateButton then
        local itemLevel = TTRL.ItemVisuals:GetBagItemLevel(bag, slot, link)
        TTRL.ItemVisuals:UpdateButton(button, link, itemLevel, texture ~= nil)
    end
end

function Bags:PaintOfflineButton(button, frame, data)
    button:SetParent(frame)
    button:SetID(data and data.slot or 0)
    button.bag = nil
    button.slot = nil
    button.offline = true
    button.link = data and data.link

    local texture = data and data.texture
    local count = data and data.count

    if SetItemButtonTexture then
        SetItemButtonTexture(button, texture)
    end
    if SetItemButtonCount then
        SetItemButtonCount(button, count)
    end
    if SetItemButtonDesaturated then
        SetItemButtonDesaturated(button, nil, 0.5, 0.5, 0.5)
    end

    if button.emptyBg then
        if texture then button.emptyBg:Hide() else button.emptyBg:Show() end
    end

    local cooldown = getglobal(button:GetName() .. "Cooldown")
    if cooldown and not texture then
        cooldown:Hide()
    end

    if TTRL.ItemVisuals and TTRL.ItemVisuals.UpdateButton then
        local itemLevel = data and data.itemLevel or TTRL.ItemVisuals:GetLinkItemLevel(button.link)
        TTRL.ItemVisuals:UpdateButton(button, button.link, itemLevel, texture ~= nil)
    end
end

function Bags:LayoutButtons(frame, bucket, total, emptyText)
    local rows = math.ceil(total / COLUMNS)
    if rows < 2 then rows = 2 end

    local width = PAD * 2 + COLUMNS * SLOT_SIZE + (COLUMNS - 1) * SLOT_GAP
    local height = HEADER_HEIGHT + FOOTER_HEIGHT + PAD + rows * SLOT_SIZE + (rows - 1) * SLOT_GAP
    frame:SetWidth(width)
    frame:SetHeight(height)

    local i
    for i = 1, total do
        local button = bucket[i]
        local col = math.mod(i - 1, COLUMNS)
        local row = math.floor((i - 1) / COLUMNS)
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + col * (SLOT_SIZE + SLOT_GAP), -HEADER_HEIGHT - row * (SLOT_SIZE + SLOT_GAP))
        button:Show()
    end

    for i = total + 1, table.getn(bucket) do
        bucket[i]:Hide()
    end

    if frame.statusText then
        if total == 0 and emptyText then
            frame.statusText:SetText(emptyText)
            frame.statusText:Show()
        else
            frame.statusText:Hide()
        end
    end
end

function Bags:BuildLive(frame, bucket, prefix, list, emptyText)
    local slots = self:CollectSlots(list)
    local total = table.getn(slots)
    self:EnsureButtons(bucket, frame, prefix, total)

    local i
    for i = 1, total do
        local info = slots[i]
        self:PaintButton(bucket[i], frame, info.bag, info.slot)
    end

    self:LayoutButtons(frame, bucket, total, emptyText)
end

function Bags:BuildOfflineBank(frame, snapshot)
    local slots = snapshot and snapshot.slots or {}
    local total = table.getn(slots)
    self:EnsureButtons(self.bankButtons, frame, "TTRLBankItem", total)

    local i
    for i = 1, total do
        self:PaintOfflineButton(self.bankButtons[i], frame, slots[i])
    end

    self:LayoutButtons(frame, self.bankButtons, total, "尚无离线银行数据，请先打开一次银行。")
end

function Bags:UpdateCurrency(frame)
    if not frame then return end

    if not frame.showCurrency then
        if frame.money then frame.money:Hide() end
        if frame.shardFrame then frame.shardFrame:Hide() end
        return
    end

    local money = GetMoney and GetMoney() or 0
    if frame.money and MoneyFrame_Update then
        MoneyFrame_Update(frame.money:GetName(), money)
        frame.money:Show()
    end

    local shard = 0
    if TTRL.Cache and TTRL.Cache.GetCurrency then
        shard = TTRL.Cache:GetCurrency("SHARD") or 0
    end
    if frame.shardFrame then
        if frame.shardFrame.text then frame.shardFrame.text:SetText(tostring(shard)) end
        frame.shardFrame:Show()
    end
end

function Bags:RequestCurrency(force)
    local now = GetTime and GetTime() or 0
    if not force and self.lastCurrencyRequestAt and now - self.lastCurrencyRequestAt < 0.5 then
        return
    end
    self.lastCurrencyRequestAt = now

    if TTRL.RPC and TTRL.RPC.RequestCurrency then
        TTRL.RPC:RequestCurrency(force)
    end
end

function Bags:OnCurrencyChanged(key)
    if key and key ~= "SHARD" then
        return
    end

    if self.frame and self.frame:IsShown() then
        self:UpdateCurrency(self.frame)
    end
    if self.bankFrame and self.bankFrame:IsShown() then
        self:UpdateCurrency(self.bankFrame)
    end
    if self.keyFrame and self.keyFrame:IsShown() then
        self:UpdateCurrency(self.keyFrame)
    end
end

function Bags:Refresh()
    self:CreateFrame()

    self.frame.title:SetText("行囊")
    self:BuildLive(self.frame, self.buttons, "TTRLBagsItem", BAG_IDS, "行囊为空")

    local free, count = CountFreeSlots(BAG_IDS)
    self.frame.countText:SetText(FormatSlotText(free, count))
    self.frame.footer:SetText("")
    self:UpdateCurrency(self.frame)
end

function Bags:RefreshBank()
    self:CreateBankFrame()

    if self.bankAtBank then
        self.bankFrame.offline = nil
        self.bankFrame.title:SetText("银行")
        self.bankFrame.footer:SetText("银行 实时")
        SetButtonEnabled(self.bankFrame.sortButton, true)
        self:BuildLive(self.bankFrame, self.bankButtons, "TTRLBankItem", BANK_IDS, "银行为空")

        local free, count = CountFreeSlots(BANK_IDS)
        self.bankFrame.countText:SetText(FormatSlotText(free, count))
    else
        local snapshot = TTRL.Cache and TTRL.Cache:GetBankSnapshot()
        self.bankFrame.offline = true
        self.bankFrame.title:SetText("离线银行")
        self.bankFrame.footer:SetText("上次打开银行时缓存")
        SetButtonEnabled(self.bankFrame.sortButton, nil)
        self:BuildOfflineBank(self.bankFrame, snapshot)

        local free, count = CountOfflineSlots(snapshot)
        self.bankFrame.countText:SetText(FormatSlotText(free, count))
    end

    self:UpdateCurrency(self.bankFrame)
end

function Bags:RefreshKeys()
    self:CreateKeyFrame()

    self.keyFrame.title:SetText("钥匙链")
    self:BuildLive(self.keyFrame, self.keyButtons, "TTRLKeyringItem", KEY_IDS, "钥匙链为空")

    local free, count = CountFreeSlots(KEY_IDS)
    self.keyFrame.countText:SetText(FormatSlotText(free, count))
    self.keyFrame.footer:SetText("KEYRING_CONTAINER " .. tostring(KEYRING_CONTAINER_ID))
    self:UpdateCurrency(self.keyFrame)
end

function Bags:RefreshVisible()
    if self.frame and self.frame:IsShown() then
        self:Refresh()
    end
    if self.bankFrame and self.bankFrame:IsShown() then
        self:RefreshBank()
    end
    if self.keyFrame and self.keyFrame:IsShown() then
        self:RefreshKeys()
    end
end

function Bags:SaveBankSnapshot()
    if not TTRL.Cache or not TTRL.Cache.SetBankSnapshot then return end
    if not self.bankAtBank then return end

    local slots = {}
    local i
    for i = 1, table.getn(BANK_IDS) do
        local bag = BANK_IDS[i]
        local numSlots = GetContainerSlotCount(bag)
        local slot
        for slot = 1, numSlots do
            local texture, count = GetContainerItemInfo and GetContainerItemInfo(bag, slot)
            local link = GetContainerItemLink and GetContainerItemLink(bag, slot)
            local itemLevel = TTRL.ItemVisuals and TTRL.ItemVisuals.GetBagItemLevel and TTRL.ItemVisuals:GetBagItemLevel(bag, slot, link)
            table.insert(slots, {
                bag = bag,
                slot = slot,
                texture = texture,
                count = count,
                link = link,
                itemLevel = itemLevel,
            })
        end
    end

    TTRL.Cache:SetBankSnapshot(slots)
end

function Bags:Open()
    self:CreateFrame()
    HideDefaultContainers()
    self:RequestCurrency()
    self:Refresh()
    self.frame:Show()
end

function Bags:Close()
    if self.frame then
        self.frame:Hide()
    end
end

function Bags:Toggle()
    self:CreateFrame()
    if self.frame:IsShown() then
        self:Close()
    else
        self:Open()
    end
end

function Bags:OpenBank(forceOnline)
    self:CreateBankFrame()
    if forceOnline then
        self.bankAtBank = true
    end

    HideDefaultContainers()
    self:RequestCurrency()
    self:RefreshBank()
    self.bankFrame:Show()
end

function Bags:CloseBank()
    if self.bankAtBank then
        self:SaveBankSnapshot()
        if CloseBankFrame then CloseBankFrame() end
    end
    self.bankAtBank = nil
    if self.bankFrame then
        self.bankFrame:Hide()
    end
end

function Bags:ToggleBank()
    self:CreateBankFrame()
    if self.bankFrame:IsShown() then
        self:CloseBank()
    else
        self:OpenBank()
    end
end

function Bags:OpenKeys()
    self:CreateFrame()
    self:CreateKeyFrame()
    self:RequestCurrency()
    self:RefreshKeys()

    if self.frame and self.frame:IsShown() then
        self.keyFrame:ClearAllPoints()
        self.keyFrame:SetPoint("BOTTOMLEFT", self.frame, "TOPLEFT", 0, 4)
    end
    self.keyFrame:Show()
end

function Bags:CloseKeys()
    if self.keyFrame then
        self.keyFrame:Hide()
    end
end

function Bags:ToggleKeys()
    self:CreateKeyFrame()
    if self.keyFrame:IsShown() then
        self:CloseKeys()
    else
        self:OpenKeys()
    end
end

function Bags:CloseAll()
    self:Close()
    self:CloseKeys()
    self:CloseBank()
end

function Bags:InstallHooks()
    if self.hooksInstalled then return end
    self.hooksInstalled = true

    self.originalToggleBackpack = ToggleBackpack
    self.originalToggleBag = ToggleBag
    self.originalOpenAllBags = OpenAllBags
    self.originalOpenBackpack = OpenBackpack
    self.originalOpenBag = OpenBag
    self.originalCloseAllBags = CloseAllBags
    self.originalCloseBackpack = CloseBackpack
    self.originalCloseBag = CloseBag
    self.originalToggleKeyRing = ToggleKeyRing

    ToggleBackpack = function() TTRL.Bags:Toggle() end
    ToggleBag = function() TTRL.Bags:Toggle() end
    OpenAllBags = function() TTRL.Bags:Open() end
    OpenBackpack = function() TTRL.Bags:Open() end
    OpenBag = function() TTRL.Bags:Open() end
    CloseAllBags = function() TTRL.Bags:CloseAll() end
    CloseBackpack = function() TTRL.Bags:Close() end
    CloseBag = function() TTRL.Bags:Close() end
    ToggleKeyRing = function() TTRL.Bags:ToggleKeys() end

    if BankFrame and BankFrame.UnregisterEvent then
        BankFrame:UnregisterEvent("BANKFRAME_OPENED")
    end
end

function Bags:CreateEventFrame()
    if self.eventFrame then return end

    local eventFrame = CreateFrame("Frame", "TTRLBagsEventFrame")
    eventFrame:RegisterEvent("BAG_UPDATE")
    eventFrame:RegisterEvent("BAG_UPDATE_COOLDOWN")
    eventFrame:RegisterEvent("ITEM_LOCK_CHANGED")
    eventFrame:RegisterEvent("UNIT_INVENTORY_CHANGED")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("PLAYER_MONEY")
    eventFrame:RegisterEvent("BANKFRAME_OPENED")
    eventFrame:RegisterEvent("BANKFRAME_CLOSED")
    eventFrame:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
    eventFrame:RegisterEvent("PLAYERBANKBAGSLOTS_CHANGED")
    eventFrame:SetScript("OnEvent", function()
        if event == "UNIT_INVENTORY_CHANGED" and arg1 and arg1 ~= "player" then return end

        if event == "PLAYER_ENTERING_WORLD" then
            TTRL.Bags:RequestCurrency()
            TTRL.Bags:RefreshVisible()
        elseif event == "BAG_UPDATE" or event == "ITEM_LOCK_CHANGED" or event == "UNIT_INVENTORY_CHANGED" then
            TTRL.Bags:RequestCurrency()
            TTRL.Bags:RefreshVisible()
        elseif event == "PLAYER_MONEY" then
            TTRL.Bags:RefreshVisible()
        elseif event == "BANKFRAME_OPENED" then
            TTRL.Bags.bankAtBank = true
            TTRL.Bags:OpenBank(true)
        elseif event == "BANKFRAME_CLOSED" then
            if TTRL.Bags.bankAtBank then
                TTRL.Bags:SaveBankSnapshot()
            end
            TTRL.Bags.bankAtBank = nil
            if TTRL.Bags.bankFrame then
                TTRL.Bags.bankFrame:Hide()
            end
        elseif event == "PLAYERBANKSLOTS_CHANGED" or event == "PLAYERBANKBAGSLOTS_CHANGED" then
            if TTRL.Bags.bankAtBank then
                TTRL.Bags:SaveBankSnapshot()
            end
            TTRL.Bags:RefreshVisible()
        else
            TTRL.Bags:RefreshVisible()
        end
    end)

    TTRL:RegisterMessage("TTRL_CURRENCY_CHANGED", function(key)
        TTRL.Bags:OnCurrencyChanged(key)
    end)

    self.eventFrame = eventFrame
end

TTRL:NewDefaults("Bags", {
    enabled = true,
})

TTRL:NewModule("Bags", 42, function()
    TTRL.Bags:CreateFrame()
    TTRL.Bags:CreateBankFrame()
    TTRL.Bags:CreateKeyFrame()
    TTRL.Bags:CreateEventFrame()
    TTRL.Bags:InstallHooks()
end)
