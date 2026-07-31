TTRL.VendorValues = TTRL.VendorValues or {}

local VendorValues = TTRL.VendorValues

function VendorValues:FormatMoney(value)
    value = tonumber(value)
    if not value then return "?" end

    local gold = math.floor(value / 10000)
    local silver = math.floor(math.mod(value, 10000) / 100)
    local copper = math.mod(value, 100)
    local text = ""

    if gold > 0 then text = text .. gold .. "金 " end
    if silver > 0 or gold > 0 then text = text .. silver .. "银 " end
    text = text .. copper .. "铜"
    return text
end

function VendorValues:AddTooltipLine(tooltip, itemId)
    if not tooltip or not itemId then return end
    if tooltip.TTRLVendorValueItemId == itemId then return end

    tooltip.TTRLVendorValueItemId = itemId
    local price, source = TTRL.ItemInfo:GetSellPrice(itemId)
    if price ~= nil then
        tooltip:AddLine("售价: " .. self:FormatMoney(price), 0.95, 0.78, 0.35)
    else
        tooltip:AddLine("售价: 查询中", 0.55, 0.70, 0.90)
        TTRL.ItemInfo:RequestSellPrice(itemId)
    end

    if tooltip.Show then tooltip:Show() end
end

function VendorValues:HookTooltip()
    if self.hooked or not GameTooltip then return end
    self.hooked = true

    local oldOnTooltipCleared = GameTooltip:GetScript("OnTooltipCleared")
    GameTooltip:SetScript("OnTooltipCleared", function()
        this.TTRLVendorValueItemId = nil
        if oldOnTooltipCleared then oldOnTooltipCleared() end
    end)

    if GameTooltip.SetHyperlink then
        local oldSetHyperlink = GameTooltip.SetHyperlink
        GameTooltip.SetHyperlink = function(frame, link)
            oldSetHyperlink(frame, link)
            TTRL.VendorValues:AddTooltipLine(frame, TTRL.ItemInfo:ParseItemId(link))
        end
    end

    if GameTooltip.SetBagItem then
        local oldSetBagItem = GameTooltip.SetBagItem
        GameTooltip.SetBagItem = function(frame, bag, slot)
            local result = oldSetBagItem(frame, bag, slot)
            local link = GetContainerItemLink and GetContainerItemLink(bag, slot)
            TTRL.VendorValues:AddTooltipLine(frame, TTRL.ItemInfo:ParseItemId(link))
            return result
        end
    end

    if GameTooltip.SetInventoryItem then
        local oldSetInventoryItem = GameTooltip.SetInventoryItem
        GameTooltip.SetInventoryItem = function(frame, unit, slot)
            local result = oldSetInventoryItem(frame, unit, slot)
            local link = GetInventoryItemLink and GetInventoryItemLink(unit, slot)
            TTRL.VendorValues:AddTooltipLine(frame, TTRL.ItemInfo:ParseItemId(link))
            return result
        end
    end

    if GameTooltip.SetMerchantItem then
        local oldSetMerchantItem = GameTooltip.SetMerchantItem
        GameTooltip.SetMerchantItem = function(frame, index)
            local result = oldSetMerchantItem(frame, index)
            local link = GetMerchantItemLink and GetMerchantItemLink(index)
            TTRL.VendorValues:AddTooltipLine(frame, TTRL.ItemInfo:ParseItemId(link))
            return result
        end
    end
end

TTRL:NewDefaults("VendorValues", {
    enabled = true,
})

TTRL:NewModule("VendorValues", 30, function()
    TTRL.VendorValues:HookTooltip()
end)
