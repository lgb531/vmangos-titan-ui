TTRL.BagSort = TTRL.BagSort or {}

local BagSort = TTRL.BagSort

local BANK_CONTAINER_ID = BANK_CONTAINER or -1

local function MakeSet(...)
    local t = {}
    local i
    for i = 1, arg.n do
        t[arg[i]] = true
    end
    return t
end

local function Union(...)
    local t = {}
    local i
    for i = 1, arg.n do
        local source = arg[i]
        local key
        for key in pairs(source) do
            t[key] = true
        end
    end
    return t
end

local MOUNT = MakeSet(
    5864, 5872, 5873, 18785, 18786, 18787, 18244, 19030, 13328, 13329,
    2411, 2414, 5655, 5656, 18778, 18776, 18777, 18241, 12353, 12354,
    8629, 8631, 8632, 18766, 18767, 18902, 18242, 13086, 19902, 12302, 12303, 8628, 12326,
    8563, 8595, 13321, 13322, 18772, 18773, 18774, 18243, 13326, 13327,
    15277, 15290, 18793, 18794, 18795, 18247, 15292, 15293,
    1132, 5665, 5668, 18796, 18797, 18798, 18245, 12330, 12351,
    8588, 8591, 8592, 18788, 18789, 18790, 18246, 19872, 8586, 13317,
    13331, 13332, 13333, 13334, 18791, 18248, 13335,
    21218, 21321, 21323, 21324, 21176
)

local SPECIAL = MakeSet(5462, 17696, 17117, 13347, 13289, 11511)
local KEY = MakeSet(9240, 17191, 13544, 12324, 16309, 12384, 20402)
local TOOL = MakeSet(7005, 12709, 19727, 5956, 2901, 6219, 10498, 6218, 6339, 11130, 11145, 16207, 9149, 15846, 6256, 6365, 6367)

local ENCHANTING_REAGENT = MakeSet(
    10940, 11083, 11137, 11176, 16204,
    10938, 10939, 10998, 11082, 11134, 11135, 11174, 11175, 16202, 16203,
    10978, 11084, 11138, 11139, 11177, 11178, 14343, 14344,
    20725
)

local CLASSES = {
    {
        containers = { 2101, 5439, 7278, 11362, 3573, 3605, 7371, 8217, 2662, 19319, 18714 },
        items = MakeSet(2512, 2515, 3030, 3464, 9399, 11285, 12654, 18042, 19316),
    },
    {
        containers = { 2102, 5441, 7279, 11363, 3574, 3604, 7372, 8218, 2663, 19320 },
        items = MakeSet(2516, 2519, 3033, 3465, 4960, 5568, 8067, 8068, 8069, 10512, 10513, 11284, 11630, 13377, 15997, 19317),
    },
    {
        containers = { 22243, 22244, 21340, 21341, 21342 },
        items = MakeSet(6265),
    },
    {
        containers = { 22246, 22248, 22249 },
        items = Union(
            ENCHANTING_REAGENT,
            MakeSet(6218, 6339, 11130, 11145, 16207)
        ),
    },
    {
        containers = { 22250, 22251, 22252 },
        items = MakeSet(765, 785, 2447, 2449, 2450, 2452, 2453, 3355, 3356, 3357, 3358, 3369, 3818, 3819, 3820, 3821, 4625, 8831, 8836, 8838, 8839, 8845, 8846, 13463, 13464, 13465, 13466, 13467, 13468),
    },
}

local itemTypes

local function GetItemTypes()
    if itemTypes then return itemTypes end
    itemTypes = {}
    if GetAuctionItemClasses then
        itemTypes = { GetAuctionItemClasses() }
    end
    return itemTypes
end

local function IndexOf(tbl, value)
    local i
    for i = 1, table.getn(tbl or {}) do
        if tbl[i] == value then return i end
    end
    return 0
end

local function ItemTypeKey(itemClass)
    return IndexOf(GetItemTypes(), itemClass)
end

local function ItemSubTypeKey(itemClass, itemSubClass)
    if not GetAuctionItemSubClasses then return 0 end
    return IndexOf({ GetAuctionItemSubClasses(ItemTypeKey(itemClass)) }, itemSubClass)
end

local function ItemInvTypeKey(itemClass, itemSubClass, itemSlot)
    if not GetAuctionInvTypes then return 0 end
    return IndexOf({ GetAuctionInvTypes(ItemTypeKey(itemClass), ItemSubTypeKey(itemClass, itemSubClass)) }, itemSlot)
end

local function LessThan(a, b)
    local i = 1
    while true do
        if a[i] and b[i] and a[i] ~= b[i] then
            return a[i] < b[i]
        elseif not a[i] and b[i] then
            return true
        elseif not b[i] then
            return false
        end
        i = i + 1
    end
end

function BagSort:EnsureTooltip()
    if self.tooltip then return self.tooltip end
    self.tooltip = CreateFrame("GameTooltip", "TTRLBagSortTooltip", nil, "GameTooltipTemplate")
    return self.tooltip
end

function BagSort:TooltipInfo(container, position)
    local tooltip = self:EnsureTooltip()
    tooltip:SetOwner(UIParent, "ANCHOR_NONE")
    tooltip:ClearLines()

    if container == BANK_CONTAINER_ID and BankButtonIDToInvSlotID then
        tooltip:SetInventoryItem("player", BankButtonIDToInvSlotID(position))
    elseif tooltip.SetBagItem then
        tooltip:SetBagItem(container, position)
    end

    local chargesPattern
    if ITEM_SPELL_CHARGES_P1 then
        chargesPattern = string.gsub(ITEM_SPELL_CHARGES_P1, "%%d", "(%%d+)")
        chargesPattern = string.gsub(chargesPattern, "%%%d+%$d", "(%%d+)")
        chargesPattern = "^" .. chargesPattern .. "$"
    end

    local charges, usable, soulbound, quest, conjured
    local i
    for i = 1, tooltip:NumLines() do
        local line = getglobal("TTRLBagSortTooltipTextLeft" .. i)
        local text = line and line:GetText()
        if text then
            local chargeString
            if chargesPattern then
                local _, _, found = string.find(text, chargesPattern)
                chargeString = found
            end

            if chargeString then
                charges = tonumber(chargeString)
            elseif ITEM_SPELL_TRIGGER_ONUSE and string.find(text, "^" .. ITEM_SPELL_TRIGGER_ONUSE) then
                usable = true
            elseif text == ITEM_SOULBOUND then
                soulbound = true
            elseif text == ITEM_BIND_QUEST then
                quest = true
            elseif text == ITEM_CONJURED then
                conjured = true
            end
        end
    end

    return charges or 1, usable, soulbound, quest, conjured
end

function BagSort:ContainerClass(container)
    if container == 0 or container == BANK_CONTAINER_ID or not GetBagName then return nil end

    local name = GetBagName(container)
    if not name then return nil end

    local classIndex, itemIndex
    for classIndex = 1, table.getn(CLASSES) do
        local info = CLASSES[classIndex]
        for itemIndex = 1, table.getn(info.containers) do
            if name == GetItemInfo(info.containers[itemIndex]) then
                return classIndex
            end
        end
    end

    return nil
end

function BagSort:GetItemKey(container, position)
    local link = GetContainerItemLink and GetContainerItemLink(container, position)
    if not link then return nil end

    local _, _, itemID, enchantID, suffixID, uniqueID = string.find(link, "item:(%d+):(%d*):(%d*):(%d*)")
    itemID = tonumber(itemID)
    if not itemID or not GetItemInfo then return nil end

    local _, _, quality, _, itemType, subType, stack, invType = GetItemInfo(itemID)
    if not quality then
        quality = 1
        itemType = ""
        subType = ""
        stack = 1
        invType = ""
    end

    quality = tonumber(quality) or 0
    stack = tonumber(stack) or 1

    local charges, usable, soulbound, quest, conjured = self:TooltipInfo(container, position)
    local types = GetItemTypes()
    local sortKey = {}

    if itemID == 6948 then
        table.insert(sortKey, 1)
    elseif MOUNT[itemID] then
        table.insert(sortKey, 2)
    elseif SPECIAL[itemID] then
        table.insert(sortKey, 3)
    elseif KEY[itemID] then
        table.insert(sortKey, 4)
    elseif TOOL[itemID] then
        table.insert(sortKey, 5)
    elseif itemID == 6265 then
        table.insert(sortKey, 14)
    elseif conjured then
        table.insert(sortKey, 15)
    elseif soulbound then
        table.insert(sortKey, 6)
    elseif ENCHANTING_REAGENT[itemID] then
        table.insert(sortKey, 7)
    elseif itemType == types[9] then
        table.insert(sortKey, 8)
    elseif quest then
        table.insert(sortKey, 10)
    elseif usable and itemType ~= types[1] and itemType ~= types[2] and itemType ~= types[8] or itemType == types[4] then
        table.insert(sortKey, 9)
    elseif quality > 1 then
        table.insert(sortKey, 11)
    elseif quality == 1 then
        table.insert(sortKey, 12)
    else
        table.insert(sortKey, 13)
    end

    table.insert(sortKey, ItemTypeKey(itemType))
    table.insert(sortKey, ItemInvTypeKey(itemType, subType, invType))
    table.insert(sortKey, ItemSubTypeKey(itemType, subType))
    table.insert(sortKey, -quality)
    table.insert(sortKey, itemID)
    table.insert(sortKey, (self.reverse and 1 or -1) * charges)
    table.insert(sortKey, tonumber(suffixID) or 0)
    table.insert(sortKey, tonumber(enchantID) or 0)
    table.insert(sortKey, tonumber(uniqueID) or 0)

    local key = string.format("%s:%s:%s:%s:%s:%s", itemID, enchantID or "", suffixID or "", uniqueID or "", charges, soulbound and 1 or 0)
    self.itemStacks[key] = stack
    self.itemSortKeys[key] = sortKey

    local classIndex
    for classIndex = 1, table.getn(CLASSES) do
        if CLASSES[classIndex].items[itemID] then
            self.itemClasses[key] = classIndex
            break
        end
    end

    return key
end

function BagSort:InsertModelSlot(slot)
    if self.reverse then
        table.insert(self.model, 1, slot)
    else
        table.insert(self.model, slot)
    end
end

function BagSort:AssignSlot(slot, item, counts)
    if not counts[item] or counts[item] <= 0 then return nil end

    local count
    local stack = self.itemStacks[item] or 1
    if self.reverse and math.mod(counts[item], stack) ~= 0 then
        count = math.mod(counts[item], stack)
    else
        count = math.min(counts[item], stack)
    end

    slot.targetItem = item
    slot.targetCount = count
    counts[item] = counts[item] - count
    return true
end

function BagSort:Initialize()
    self.model = {}
    self.itemStacks = {}
    self.itemClasses = {}
    self.itemSortKeys = {}
    local counts = {}
    local ci
    for ci = 1, table.getn(self.containers or {}) do
        local container = self.containers[ci]
        local class = self:ContainerClass(container)
        local slots = GetContainerNumSlots and GetContainerNumSlots(container) or 0
        local position
        for position = 1, slots do
            local slot = { container = container, position = position, class = class }
            local item = self:GetItemKey(container, position)
            if item then
                local _, count = GetContainerItemInfo(container, position)
                slot.item = item
                slot.count = count or 1
                counts[item] = (counts[item] or 0) + slot.count
            end
            self:InsertModelSlot(slot)
        end
    end

    local free = {}
    local item, count
    for item, count in pairs(counts) do
        local stacks = math.ceil(count / (self.itemStacks[item] or 1))
        free[item] = stacks
        if self.itemClasses[item] then
            free[self.itemClasses[item]] = (free[self.itemClasses[item]] or 0) + stacks
        end
    end

    local i
    for i = 1, table.getn(self.model) do
        local slot = self.model[i]
        if slot.class and free[slot.class] then
            free[slot.class] = free[slot.class] - 1
        end
    end

    local items = {}
    for item in pairs(counts) do
        table.insert(items, item)
    end

    table.sort(items, function(a, b)
        return LessThan(BagSort.itemSortKeys[a], BagSort.itemSortKeys[b])
    end)

    for i = 1, table.getn(self.model) do
        local slot = self.model[i]
        local ii
        if slot.class then
            for ii = 1, table.getn(items) do
                item = items[ii]
                if self.itemClasses[item] == slot.class and self:AssignSlot(slot, item, counts) then
                    break
                end
            end
        else
            for ii = 1, table.getn(items) do
                item = items[ii]
                local itemClass = self.itemClasses[item]
                if (not itemClass or (free[itemClass] or 0) > 0) and self:AssignSlot(slot, item, counts) then
                    if itemClass then
                        free[itemClass] = (free[itemClass] or 0) - 1
                    end
                    break
                end
            end
        end
    end
end

function BagSort:Move(src, dst)
    local texture, _, srcLocked = GetContainerItemInfo(src.container, src.position)
    local _, _, dstLocked = GetContainerItemInfo(dst.container, dst.position)
    if texture and not srcLocked and not dstLocked then
        if ClearCursor then ClearCursor() end
        PickupContainerItem(src.container, src.position)
        PickupContainerItem(dst.container, dst.position)
        self.moveCount = (self.moveCount or 0) + 1

        if src.item == dst.item then
            local stack = self.itemStacks[dst.item] or 1
            local count = math.min(src.count or 0, stack - (dst.count or 0))
            src.count = (src.count or 0) - count
            dst.count = (dst.count or 0) + count
            if src.count == 0 then
                src.item = nil
            end
        else
            src.item, dst.item = dst.item, src.item
            src.count, dst.count = dst.count, src.count
        end

        return true
    end
    return nil
end

function BagSort:SortStep()
    local complete = true
    local i
    for i = 1, table.getn(self.model or {}) do
        local dst = self.model[i]
        if dst.targetItem and (dst.item ~= dst.targetItem or (dst.count or 0) < (dst.targetCount or 0)) then
            complete = nil

            local sources = {}
            local rank = {}
            local j
            for j = 1, table.getn(self.model) do
                local src = self.model[j]
                if src.item == dst.targetItem
                    and src ~= dst
                    and not (dst.item and src.class and src.class ~= self.itemClasses[dst.item])
                    and not (src.targetItem and src.item == src.targetItem and (src.count or 0) <= (src.targetCount or 0))
                then
                    rank[src] = math.abs((src.count or 0) - (dst.targetCount or 0) + (dst.item == dst.targetItem and (dst.count or 0) or 0))
                    table.insert(sources, src)
                end
            end

            table.sort(sources, function(a, b)
                return rank[a] < rank[b]
            end)

            for j = 1, table.getn(sources) do
                if self:Move(sources[j], dst) then
                    break
                end
            end
        end
    end

    return complete
end

function BagSort:StackStep()
    local i, j
    for i = 1, table.getn(self.model or {}) do
        local src = self.model[i]
        if src.item and (src.count or 0) < (self.itemStacks[src.item] or 1) and src.item ~= src.targetItem then
            for j = 1, table.getn(self.model) do
                local dst = self.model[j]
                if dst ~= src and dst.item and dst.item == src.item and (dst.count or 0) < (self.itemStacks[dst.item] or 1) and dst.item ~= dst.targetItem then
                    self:Move(src, dst)
                end
            end
        end
    end
end

function BagSort:Finish(timedOut)
    if self.frame then self.frame:Hide() end
    if ClearCursor then ClearCursor() end
    if TTRL.Bags and TTRL.Bags.RefreshVisible then
        TTRL.Bags:RefreshVisible()
    end
    if timedOut then
        TTRL:Print("整理超时，可能有物品被锁定。")
    elseif (self.moveCount or 0) == 0 then
        TTRL:Print("整理完成，当前顺序无需移动。")
    else
        TTRL:Print("整理完成，移动 " .. tostring(self.moveCount) .. " 次。")
    end
end

function BagSort:Start(containerKind, reverse)
    self:Init()
    if self.frame and self.frame:IsShown() then return end

    if containerKind == "bank" then
        self.containers = { BANK_CONTAINER_ID, 5, 6, 7, 8, 9, 10 }
    else
        self.containers = { 0, 1, 2, 3, 4 }
    end

    self.reverse = reverse and true or nil
    self:Initialize()

    self.timeout = (GetTime and GetTime() or 0) + 7
    self.delay = 0
    self.moveCount = 0
    self.frame:Show()
    TTRL:Print(reverse and "开始逆序整理。" or "开始整理。")
end

function BagSort:SortBags(reverse)
    self:Start("bags", reverse)
end

function BagSort:SortBank(reverse)
    self:Start("bank", reverse)
end

function BagSort:Init()
    if self.frame then return end

    self.frame = CreateFrame("Frame", "TTRLBagSortFrame")
    self.frame:Hide()
    self.frame:SetScript("OnUpdate", function()
        TTRL.BagSort.delay = (TTRL.BagSort.delay or 0) - arg1
        if TTRL.BagSort.delay > 0 then return end

        TTRL.BagSort.delay = 1.2
        local complete = TTRL.BagSort:SortStep()
        local timedOut = GetTime and GetTime() > (TTRL.BagSort.timeout or 0)
        if complete or timedOut then
            TTRL.BagSort:Finish(timedOut)
        else
            TTRL.BagSort:StackStep()
        end
    end)
end

TTRL:NewDefaults("BagSort", {
    enabled = true,
})

TTRL:NewModule("BagSort", 41, function()
    TTRL.BagSort:Init()
end)
