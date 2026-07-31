TTRL.Merchant = TTRL.Merchant or {}

local Merchant = TTRL.Merchant
Merchant.shopVendor = Merchant.shopVendor
Merchant.shopPrices = Merchant.shopPrices or {}
Merchant.shopCanSell = Merchant.shopCanSell

local function ParseItemId(link)
    local _, _, itemId = string.find(link or "", "item:(%d+)")
    return tonumber(itemId)
end

function Merchant:GetCurrencyInfo()
    local info = TTRL.Static and TTRL.Static.GetCurrency and TTRL.Static:GetCurrency("SHARD") or nil
    return info or {
        name = "泰坦碎片",
        icon = TTRL_TITAN_SHARD_ICON or "Interface\\Icons\\inv_ingot_titansteel_dark",
        color = { 0.00, 0.44, 0.87 },
    }
end

function Merchant:GetShardBalance()
    if not TTRL.Cache or not TTRL.Cache.GetCurrency then
        return 0
    end

    return TTRL.Cache:GetCurrency("SHARD") or 0
end

function Merchant:GetPriceFrame(itemFrame)
    if not itemFrame then return nil end

    local frame = itemFrame.TTRLTitanShardPriceFrame
    if frame then return frame end

    local itemFrameName = "TTRLMerchantItem"
    if itemFrame.GetName and itemFrame:GetName() then
        itemFrameName = itemFrame:GetName()
    end

    frame = CreateFrame("Frame", itemFrameName .. "TitanShardPriceFrame", itemFrame)
    frame:SetWidth(96)
    frame:SetHeight(14)
    frame:EnableMouse(false)

    frame.icon = frame:CreateTexture(nil, "ARTWORK")
    frame.icon:SetWidth(13)
    frame.icon:SetHeight(13)
    frame.icon:SetPoint("RIGHT", frame, "RIGHT", 0, 0)

    frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.text:SetPoint("RIGHT", frame.icon, "LEFT", -3, 0)

    itemFrame.TTRLTitanShardPriceFrame = frame
    return frame
end

function Merchant:HidePriceFrame(row)
    local itemFrame = getglobal and getglobal("MerchantItem" .. row)
    if itemFrame and itemFrame.TTRLTitanShardPriceFrame then
        itemFrame.TTRLTitanShardPriceFrame:Hide()
    end
end

function Merchant:RestoreMoneyFrame(row, merchantIndex)
    local moneyFrame = getglobal and getglobal("MerchantItem" .. row .. "MoneyFrame")
    if not moneyFrame or not moneyFrame.TTRLHiddenForShard then
        return
    end

    moneyFrame.TTRLHiddenForShard = nil
    if merchantIndex and GetMerchantItemInfo and MoneyFrame_Update and moneyFrame.GetName then
        local _, _, price = GetMerchantItemInfo(merchantIndex)
        MoneyFrame_Update(moneyFrame:GetName(), price or 0)
        if price and price > 0 then
            moneyFrame:Show()
        else
            moneyFrame:Hide()
        end
    else
        moneyFrame:Show()
    end
end

function Merchant:UpdatePrices()
    if not MerchantFrame or not MerchantFrame:IsShown() or not GetMerchantItemLink then
        return
    end

    local perPage = MERCHANT_ITEMS_PER_PAGE or 10
    local page = MerchantFrame.page or 1
    local info = self:GetCurrencyInfo()
    local color = info.color or { 0.00, 0.44, 0.87 }
    local balance = self:GetShardBalance()
    local row

    for row = 1, perPage do
        local itemFrame = getglobal and getglobal("MerchantItem" .. row)
        local merchantIndex = ((page - 1) * perPage) + row

        if itemFrame and itemFrame:IsShown() then
            local itemId = ParseItemId(GetMerchantItemLink(merchantIndex))
            local cost = itemId and self.shopPrices[itemId] or nil
            local moneyFrame = getglobal and getglobal("MerchantItem" .. row .. "MoneyFrame")

            if cost then
                if moneyFrame then
                    moneyFrame.TTRLHiddenForShard = 1
                    moneyFrame:Hide()
                end

                local priceFrame = self:GetPriceFrame(itemFrame)
                if priceFrame then
                    priceFrame:ClearAllPoints()
                    if moneyFrame then
                        priceFrame:SetPoint("RIGHT", moneyFrame, "RIGHT", 0, 0)
                    else
                        priceFrame:SetPoint("BOTTOMRIGHT", itemFrame, "BOTTOMRIGHT", -6, 6)
                    end

                    if priceFrame.icon then
                        priceFrame.icon:SetTexture(info.icon)
                    end
                    if priceFrame.text then
                        priceFrame.text:SetText(tostring(cost))
                        if balance < cost then
                            priceFrame.text:SetTextColor(1.0, 0.12, 0.12)
                        else
                            priceFrame.text:SetTextColor(color[1] or 0, color[2] or 0.44, color[3] or 0.87)
                        end
                    end
                    priceFrame:Show()
                end
            else
                self:RestoreMoneyFrame(row, merchantIndex)
                self:HidePriceFrame(row)
            end
        else
            self:HidePriceFrame(row)
        end
    end
end

function Merchant:HidePrices()
    local perPage = MERCHANT_ITEMS_PER_PAGE or 10
    local row

    for row = 1, perPage do
        self:RestoreMoneyFrame(row)
        self:HidePriceFrame(row)
    end
end

function Merchant:InstallMerchantHooks()
    if self.merchantHooksInstalled then return end
    self.merchantHooksInstalled = true

    if MerchantFrame_Update then
        local oldMerchantFrameUpdate = MerchantFrame_Update
        MerchantFrame_Update = function()
            oldMerchantFrameUpdate()
            TTRL.Merchant:UpdatePrices()
        end
    end

    if MerchantFrame_UpdateMerchantInfo then
        local oldMerchantFrameUpdateMerchantInfo = MerchantFrame_UpdateMerchantInfo
        MerchantFrame_UpdateMerchantInfo = function()
            oldMerchantFrameUpdateMerchantInfo()
            TTRL.Merchant:UpdatePrices()
        end
    end
end

function Merchant:HandleShop(words)
    local vendorEntry = tonumber(words[2])
    local action = words[3]
    if not vendorEntry or not action then
        return
    end

    if action == "CLEAR" then
        self.shopVendor = vendorEntry
        self.shopPrices = {}
        self.shopCanSell = nil
        self:UpdatePrices()
        return
    end

    if action == "FLAGS" then
        if self.shopVendor ~= vendorEntry then
            self.shopVendor = vendorEntry
            self.shopPrices = {}
        end

        local index
        for index = 4, table.getn(words) do
            local _, _, key, value = string.find(words[index], "^(%w+)=([01])$")
            if not key then
                _, _, key, value = string.find(words[index], "^(%w+):([01])$")
            end
            if key == "SELL" then
                self.shopCanSell = tonumber(value) ~= 0
            end
        end

        TTRL:SendMessage("TTRL_MERCHANT_FLAGS_CHANGED", vendorEntry)
        return
    end

    if action == "ITEMS" then
        if self.shopVendor ~= vendorEntry then
            self.shopVendor = vendorEntry
            self.shopPrices = {}
        end

        local index
        for index = 4, table.getn(words) do
            local _, _, itemId, cost = string.find(words[index], "^(%d+):(%d+)$")
            itemId = tonumber(itemId)
            cost = tonumber(cost)
            if itemId and cost then
                self.shopPrices[itemId] = cost
            end
        end

        self:UpdatePrices()
        return
    end

    if action == "END" then
        self:UpdatePrices()
    end
end

function Merchant:Init()
    self:InstallMerchantHooks()

    if TTRL.RPC and TTRL.RPC.Register then
        TTRL.RPC:Register("SHOP", function(words)
            TTRL.Merchant:HandleShop(words)
        end)
    end

    self.frame = CreateFrame("Frame", "TTRLMerchantFrame")
    self.frame:RegisterEvent("MERCHANT_SHOW")
    self.frame:RegisterEvent("MERCHANT_UPDATE")
    self.frame:RegisterEvent("MERCHANT_CLOSED")
    self.frame:SetScript("OnEvent", function()
        if event == "MERCHANT_SHOW" or event == "MERCHANT_UPDATE" then
            TTRL.Merchant:InstallMerchantHooks()
            if TTRL.RPC and TTRL.RPC.RequestCurrency then
                TTRL.RPC:RequestCurrency()
            end
            TTRL.Merchant:UpdatePrices()
        elseif event == "MERCHANT_CLOSED" then
            TTRL.Merchant.shopVendor = nil
            TTRL.Merchant.shopPrices = {}
            TTRL.Merchant.shopCanSell = nil
            TTRL.Merchant:HidePrices()
        end
    end)

    TTRL:RegisterMessage("TTRL_CURRENCY_CHANGED", function()
        TTRL.Merchant:UpdatePrices()
    end)
end

TTRL:NewDefaults("Merchant", {
    enabled = true,
})

TTRL:NewModule("Merchant", 45, function()
    TTRL.Merchant:Init()
end)
