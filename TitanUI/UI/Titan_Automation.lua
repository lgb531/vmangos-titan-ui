TTRL.Automation = TTRL.Automation or {}

local Automation = TTRL.Automation
local GRAY_ITEM_COLOR = "ff9d9d9d"
local SELL_TICK_SECONDS = 0.10

local function ParseItemId(link)
    if not link then return nil end
    local _, _, itemId = string.find(link, "item:(%d+)")
    return tonumber(itemId)
end

local function FormatMoney(copper)
    copper = tonumber(copper) or 0
    local gold = math.floor(copper / 10000)
    local silver = math.floor(math.mod(copper, 10000) / 100)
    local coin = math.mod(copper, 100)

    if gold > 0 then
        return gold .. "金 " .. silver .. "银 " .. coin .. "铜"
    elseif silver > 0 then
        return silver .. "银 " .. coin .. "铜"
    end
    return coin .. "铜"
end

function Automation:IsOptionEnabled(key)
    return TTRL.Profile:GetOption("Automation", key) == true
end

function Automation:SetCVarBool(name, enabled)
    if not name or not SetCVar then return false end

    local ok = pcall(SetCVar, name, enabled and "1" or "0")
    return ok == true
end

function Automation:ApplyCVars()
    self:SetCVarBool("autoLootDefault", self:IsOptionEnabled("autoLoot"))
end

function Automation:IsSolo()
    local party = GetNumPartyMembers and GetNumPartyMembers() or 0
    local raid = GetNumRaidMembers and GetNumRaidMembers() or 0
    return party == 0 and raid == 0
end

function Automation:IsGrayItemLink(link)
    return link and string.find(link, GRAY_ITEM_COLOR) ~= nil
end

function Automation:GetSellPrice(link)
    local itemId = ParseItemId(link)
    if not itemId then return 0, true end

    if TTRL.ItemInfo and TTRL.ItemInfo.GetSellPrice then
        local price = TTRL.ItemInfo:GetSellPrice(itemId)
        if price ~= nil then
            return tonumber(price) or 0, true
        end
        if TTRL.ItemInfo.RequestSellPrice then
            TTRL.ItemInfo:RequestSellPrice(itemId)
        end
    end

    return 0, false
end

function Automation:MerchantSupportsSelling()
    if not MerchantFrame or not MerchantFrame:IsShown() then
        return false
    end

    if MerchantFrame.selectedTab and MerchantFrame.selectedTab ~= 1 then
        return false
    end

    if TTRL.Merchant and TTRL.Merchant.shopCanSell == false then
        return false
    end

    if GetMerchantNumItems then
        return (GetMerchantNumItems() or 0) > 0
    end

    if MerchantItem1 and MerchantItem1.IsShown then
        return MerchantItem1:IsShown() ~= nil
    end

    return false
end

function Automation:HasGrayItems()
    if not GetContainerNumSlots or not GetContainerItemLink then return false end

    local bag, slot
    for bag = 0, 4 do
        for slot = 1, GetContainerNumSlots(bag) do
            if self:IsGrayItemLink(GetContainerItemLink(bag, slot)) then
                return true
            end
        end
    end

    return false
end

function Automation:GetNextGrayItem()
    if not GetContainerNumSlots or not GetContainerItemLink then return nil, nil end

    local bag, slot
    for bag = 0, 4 do
        for slot = 1, GetContainerNumSlots(bag) do
            local key = bag .. "x" .. slot
            local link = GetContainerItemLink(bag, slot)

            if link and self:IsGrayItemLink(link) and not self.sellingProcessed[key] then
                local _, count, locked
                if GetContainerItemInfo then
                    _, count, locked = GetContainerItemInfo(bag, slot)
                end

                if not locked then
                    self.sellingProcessed[key] = true
                    return bag, slot, link, count or 1
                end
            end
        end
    end

    return nil, nil
end

function Automation:StartSellJunk()
    if not self:IsOptionEnabled("autoSellJunk") then return end
    if not self:MerchantSupportsSelling() then return end
    if self.sellerFrame and self.sellerFrame:IsVisible() then return end
    if not self:HasGrayItems() then return end

    self.sellerFrame:Show()
end

function Automation:StopSellJunk()
    if self.sellerFrame then
        self.sellerFrame:Hide()
    end
end

function Automation:SellJunkFinished()
    if self.soldCount and self.soldCount > 0 then
        local message = "已自动出售杂物 " .. self.soldCount .. " 件"
        if self.soldValue and self.soldValue > 0 then
            message = message .. "，获得 " .. FormatMoney(self.soldValue)
        end
        TTRL:Print(message .. "。")
    end
end

function Automation:CreateSellerFrame()
    if self.sellerFrame then return end

    local frame = CreateFrame("Frame", "TTRLAutoSellFrame")
    frame:Hide()
    frame:SetScript("OnShow", function()
        TTRL.Automation.sellingProcessed = {}
        TTRL.Automation.soldValue = 0
        TTRL.Automation.soldCount = 0
    end)
    frame:SetScript("OnHide", function()
        TTRL.Automation:SellJunkFinished()
    end)
    frame:SetScript("OnUpdate", function()
        if not TTRL.Automation:IsOptionEnabled("autoSellJunk") then
            this:Hide()
            return
        end

        if not TTRL.Automation:MerchantSupportsSelling() then
            this:Hide()
            return
        end

        if (this.tick or 0) > GetTime() then return end
        this.tick = GetTime() + SELL_TICK_SECONDS

        local bag, slot, link, count = TTRL.Automation:GetNextGrayItem()
        if not bag or not slot then
            this:Hide()
            return
        end

        link = link or GetContainerItemLink(bag, slot)
        if not TTRL.Automation:IsGrayItemLink(link) then return end

        local price, priceKnown = TTRL.Automation:GetSellPrice(link)
        if priceKnown and price <= 0 then return end
        if not priceKnown then
            this:Hide()
            return
        end

        TTRL.Automation.soldValue = (TTRL.Automation.soldValue or 0) + price * (count or 1)
        TTRL.Automation.soldCount = (TTRL.Automation.soldCount or 0) + (count or 1)

        if ClearCursor then ClearCursor() end
        UseContainerItem(bag, slot)
    end)

    self.sellerFrame = frame
end

function Automation:GetRepairCost()
    if not GetRepairAllCost then return nil, nil end

    local cost, canRepair = GetRepairAllCost()
    cost = tonumber(cost) or 0
    if canRepair == nil then
        canRepair = cost > 0
    end

    return cost, canRepair
end

function Automation:TryAutoRepair()
    if self.repairedThisVisit then return end
    if not self:IsOptionEnabled("autoRepair") then return end
    if not MerchantFrame or not MerchantFrame:IsShown() then return end
    if not CanMerchantRepair or not CanMerchantRepair() then return end

    local cost, canRepair = self:GetRepairCost()
    if cost and cost <= 0 then return end
    if canRepair == false then return end

    if cost and GetMoney and GetMoney() < cost then
        self.repairedThisVisit = true
        TTRL:Print("金币不足，无法自动修理。")
        return
    end

    if ClearCursor then ClearCursor() end

    if RepairAllItems then
        RepairAllItems()
        self.repairedThisVisit = true
    elseif MerchantRepairAllButton and MerchantRepairAllButton.IsEnabled and MerchantRepairAllButton:IsEnabled() then
        MerchantRepairAllButton:Click()
        self.repairedThisVisit = true
    end

    if self.repairedThisVisit and cost and cost > 0 then
        TTRL:Print("已自动修理，花费 " .. FormatMoney(cost) .. "。")
    end
end

function Automation:HandleAutoLoot()
    if not self:IsOptionEnabled("autoLoot") then return end
    if not self:IsSolo() then return end
    if not GetNumLootItems or not LootSlot then return end

    local slot
    for slot = 1, GetNumLootItems() do
        LootSlot(slot)
    end
end

function Automation:HandleLootBindConfirm(slot)
    if not self:IsOptionEnabled("autoLoot") then return end
    if not self:IsSolo() then return end
    if not slot or not LootSlot then return end

    LootSlot(slot)
    if StaticPopup1Button1 and StaticPopup1Button1.Click then
        StaticPopup1Button1:Click()
    end
end

function Automation:OnOptionChanged(key, value)
    if key == "autoLoot" then
        self:ApplyCVars()
    elseif key == "autoSellJunk" then
        if value then
            self:StartSellJunk()
        else
            self:StopSellJunk()
        end
    elseif key == "autoRepair" and value then
        self:TryAutoRepair()
    end
end

function Automation:Init()
    self:CreateSellerFrame()
    self:ApplyCVars()

    self.frame = CreateFrame("Frame", "TTRLAutomationEventFrame")
    self.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    self.frame:RegisterEvent("MERCHANT_SHOW")
    self.frame:RegisterEvent("MERCHANT_UPDATE")
    self.frame:RegisterEvent("MERCHANT_CLOSED")
    self.frame:RegisterEvent("BAG_UPDATE")
    self.frame:RegisterEvent("LOOT_OPENED")
    self.frame:RegisterEvent("LOOT_BIND_CONFIRM")
    self.frame:SetScript("OnEvent", function()
        if event == "PLAYER_ENTERING_WORLD" then
            TTRL.Automation:ApplyCVars()
        elseif event == "MERCHANT_SHOW" then
            TTRL.Automation.repairedThisVisit = nil
            TTRL.Automation:TryAutoRepair()
            TTRL.Automation:StartSellJunk()
        elseif event == "MERCHANT_UPDATE" then
            TTRL.Automation:TryAutoRepair()
            TTRL.Automation:StartSellJunk()
        elseif event == "MERCHANT_CLOSED" then
            TTRL.Automation.repairedThisVisit = nil
            TTRL.Automation:StopSellJunk()
        elseif event == "BAG_UPDATE" then
            TTRL.Automation:StartSellJunk()
        elseif event == "LOOT_OPENED" then
            TTRL.Automation:HandleAutoLoot()
        elseif event == "LOOT_BIND_CONFIRM" then
            TTRL.Automation:HandleLootBindConfirm(arg1)
        end
    end)

    TTRL:RegisterMessage("TTRL_SELL_PRICE_UPDATED", function()
        TTRL.Automation:StartSellJunk()
    end)

    TTRL:RegisterMessage("TTRL_MERCHANT_FLAGS_CHANGED", function()
        if TTRL.Merchant and TTRL.Merchant.shopCanSell == false then
            TTRL.Automation:StopSellJunk()
        else
            TTRL.Automation:StartSellJunk()
        end
    end)
end

TTRL:NewDefaults("Automation", {
    enabled = true,
    autoSellJunk = false,
    autoRepair = false,
    autoLoot = false,
})

TTRL:NewModule("Automation", 44, function()
    TTRL.Automation:Init()
end)
