TTRL.Cache = TTRL.Cache or {}

local Cache = TTRL.Cache

function Cache:Init()
    TTRL_CACHE = TTRL_CACHE or {}
    TTRL_CACHE.sellPrice = TTRL_CACHE.sellPrice or {}
    TTRL_CACHE.currency = TTRL_CACHE.currency or {}
    TTRL_CACHE.itemMiss = TTRL_CACHE.itemMiss or {}
    TTRL_CACHE.protocol = TTRL_CACHE.protocol or {}
    TTRL_CACHE.bank = TTRL_CACHE.bank or {}
end

function Cache:GetSellPrice(itemId)
    self:Init()
    itemId = tonumber(itemId)
    if not itemId then return nil end
    return TTRL_CACHE.sellPrice[itemId]
end

function Cache:SetSellPrice(itemId, price)
    self:Init()
    itemId = tonumber(itemId)
    price = tonumber(price)
    if not itemId or not price or price < 0 then return end

    TTRL_CACHE.sellPrice[itemId] = price
    TTRL_CACHE.itemMiss[itemId] = nil
end

function Cache:MarkItemMissing(itemId)
    self:Init()
    itemId = tonumber(itemId)
    if not itemId then return end
    TTRL_CACHE.itemMiss[itemId] = GetTime and GetTime() or 0
end

function Cache:IsItemMissing(itemId)
    self:Init()
    itemId = tonumber(itemId)
    if not itemId then return nil end
    return TTRL_CACHE.itemMiss[itemId] ~= nil
end

function Cache:SetCurrency(key, amount)
    self:Init()
    if not key then return end
    TTRL_CACHE.currency[key] = tonumber(amount) or 0
    TTRL:SendMessage("TTRL_CURRENCY_CHANGED", key, TTRL_CACHE.currency[key])
end

function Cache:GetCurrency(key)
    self:Init()
    if not key then return nil end
    return TTRL_CACHE.currency[key]
end

function Cache:GetCharacterKey()
    if TTRL.Profile and TTRL.Profile.GetCharacterKey then
        return TTRL.Profile:GetCharacterKey()
    end

    local name = UnitName and UnitName("player") or "Unknown"
    local realm = GetRealmName and GetRealmName() or "Realm"
    return tostring(realm) .. " - " .. tostring(name)
end

function Cache:SetBankSnapshot(slots)
    self:Init()
    local key = self:GetCharacterKey()
    TTRL_CACHE.bank[key] = {
        updatedAt = time and time() or 0,
        slots = slots or {},
    }
    TTRL:SendMessage("TTRL_BANK_CACHE_CHANGED", key, TTRL_CACHE.bank[key])
end

function Cache:GetBankSnapshot()
    self:Init()
    return TTRL_CACHE.bank[self:GetCharacterKey()]
end

TTRL:NewDefaults("Cache", {
    enabled = true,
})
