TTRL.ItemInfo = TTRL.ItemInfo or {}

local ItemInfo = TTRL.ItemInfo
ItemInfo.pendingSellPrice = ItemInfo.pendingSellPrice or {}

function ItemInfo:ParseItemId(link)
    if not link then return nil end
    local _, _, itemId = string.find(link, "item:(%d+)")
    return tonumber(itemId)
end

function ItemInfo:GetSellPrice(itemId)
    itemId = tonumber(itemId)
    if not itemId then return nil end

    local staticPrice, source = TTRL.Static:GetSellPrice(itemId)
    if staticPrice ~= nil then
        return staticPrice, source
    end

    local cachedPrice = TTRL.Cache:GetSellPrice(itemId)
    if cachedPrice ~= nil then
        return cachedPrice, "cache"
    end

    if GetItemInfo then
        local _, _, _, _, _, _, _, _, _, _, sellPrice = GetItemInfo(itemId)
        sellPrice = tonumber(sellPrice)
        if sellPrice ~= nil then
            TTRL.Cache:SetSellPrice(itemId, sellPrice)
            return sellPrice, "client"
        end
    end

    return nil
end

function ItemInfo:RequestSellPrice(itemId)
    itemId = tonumber(itemId)
    if not itemId or self.pendingSellPrice[itemId] or TTRL.Cache:IsItemMissing(itemId) then return end
    if self:GetSellPrice(itemId) ~= nil then return end

    self.pendingSellPrice[itemId] = GetTime and GetTime() or 0
    TTRL.RPC:RequestSellPrices({ itemId })
end

function ItemInfo:RequestMissing(items)
    local request = {}
    local itemId
    for itemId in pairs(items or {}) do
        if not self:GetSellPrice(itemId) and not self.pendingSellPrice[itemId] then
            table.insert(request, itemId)
            self.pendingSellPrice[itemId] = GetTime and GetTime() or 0
        end
    end

    if table.getn(request) > 0 then
        TTRL.RPC:RequestSellPrices(request)
    end
end

function ItemInfo:HandleVendorValues(words)
    local action = words[2]
    if action == "VALUES" then
        local i
        for i = 3, table.getn(words) do
            local _, _, itemId, price = string.find(words[i], "^(%d+):(-?%d+)$")
            itemId = tonumber(itemId)
            price = tonumber(price)
            if itemId then
                self.pendingSellPrice[itemId] = nil
                if price and price >= 0 then
                    TTRL.Cache:SetSellPrice(itemId, price)
                else
                    TTRL.Cache:MarkItemMissing(itemId)
                end
            end
        end
        TTRL:SendMessage("TTRL_SELL_PRICE_UPDATED")
    elseif action == "END" then
        TTRL:SendMessage("TTRL_SELL_PRICE_UPDATED")
    end
end

TTRL:NewDefaults("ItemInfo", {
    enabled = true,
})

TTRL:NewModule("ItemInfo", 25, function()
    TTRL.RPC:Register("VV", function(words)
        TTRL.ItemInfo:HandleVendorValues(words)
    end)
end)
