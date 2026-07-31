TTRL.DebugIDs = TTRL.DebugIDs or {}

local DebugIDs = TTRL.DebugIDs
DebugIDs.hooked = nil
DebugIDs.hookedMethods = DebugIDs.hookedMethods or {}

local KIND_LABELS = {
    item = "物品 ID",
    spell = "法术 ID",
    enchant = "附魔/技能 ID",
    quest = "任务 ID",
    trade = "专业链接 ID",
    talent = "天赋 ID",
}

local function TooltipLineText(tooltip, index)
    if not tooltip or not tooltip.GetName then return nil end
    local line = getglobal(tooltip:GetName() .. "TextLeft" .. index)
    if line and line.GetText then
        return line:GetText()
    end
    return nil
end

local function NormalizeRank(rank)
    if not rank or rank == "" then return "" end
    return rank
end

function DebugIDs:IsShown()
    if not TTRL.Profile or not TTRL.Profile.GetOption then return nil end
    return TTRL.Profile:GetOption("DebugIDs", "showIds") == true
end

function DebugIDs:SetShown(enabled)
    if TTRL.Profile and TTRL.Profile.SetOption then
        TTRL.Profile:SetOption("DebugIDs", "showIds", enabled == true)
    end

    if enabled then
        self:HookTooltips()
        TTRL:Print("调试 ID 已开启。当前立即生效，/reload 后所有新建界面也会带 ID。")
    else
        TTRL:Print("调试 ID 已关闭。")
    end
end

function DebugIDs:Toggle()
    self:SetShown(not self:IsShown())
end

function DebugIDs:AddLine(tooltip, key, text)
    if not self:IsShown() or not tooltip or not tooltip.AddLine then return end

    tooltip.TTRLDebugIDLines = tooltip.TTRLDebugIDLines or {}
    if tooltip.TTRLDebugIDLines[key] then return end
    tooltip.TTRLDebugIDLines[key] = true

    tooltip:AddLine(text, 0.45, 0.75, 1.00)
    if tooltip.Show then tooltip:Show() end
end

function DebugIDs:ParseHyperlink(link)
    if not link then return nil, nil end

    local _, _, kind, id = string.find(link, "|H([^:|]+):(%d+)")
    if not kind then
        _, _, kind, id = string.find(link, "^([^:|]+):(%d+)")
    end

    return kind, tonumber(id)
end

function DebugIDs:AddHyperlinkIDs(tooltip, link)
    local kind, id = self:ParseHyperlink(link)
    if not kind or not id then return end

    local label = KIND_LABELS[kind] or (kind .. " ID")
    self:AddLine(tooltip, "link:" .. kind .. ":" .. id, label .. ": " .. id)
end

function DebugIDs:AddItemID(tooltip, itemId)
    itemId = tonumber(itemId)
    if itemId then
        self:AddLine(tooltip, "item:" .. itemId, "物品 ID: " .. itemId)
    end
end

function DebugIDs:SpellKey(name, rank)
    if not name or name == "" then return nil end
    return name .. "\t" .. NormalizeRank(rank)
end

function DebugIDs:GetSpellIDByNameRank(name, rank)
    local data = TTRL_STATIC_DEBUG_IDS
    local spells = data and data.spellsByNameRank
    local key = self:SpellKey(name, rank)
    return key and spells and spells[key] or nil
end

function DebugIDs:GetSkillIDByName(name)
    local data = TTRL_STATIC_DEBUG_IDS
    local skills = data and data.skillsByName
    return name and skills and skills[name] or nil
end

function DebugIDs:AddSpellID(tooltip, name, rank, fallbackIndex, bookType)
    local spellId = self:GetSpellIDByNameRank(name, rank)
    if spellId then
        self:AddLine(tooltip, "spell:" .. spellId, "法术 ID: " .. spellId)
    elseif fallbackIndex then
        self:AddLine(tooltip, "spellbook:" .. fallbackIndex .. ":" .. tostring(bookType or ""), "法术书索引: " .. tostring(fallbackIndex))
    end
end

function DebugIDs:AddSkillIDFromTitle(tooltip)
    local title = TooltipLineText(tooltip, 1)
    if not title then return end

    local skillId = self:GetSkillIDByName(title)
    if skillId then
        self:AddLine(tooltip, "skill:" .. skillId, "技能线 ID: " .. skillId)
    end
end

function DebugIDs:AddSpellIDFromTooltipText(tooltip)
    local name = TooltipLineText(tooltip, 1)
    local rank = TooltipLineText(tooltip, 2)
    if not name then return end

    if rank and not self:GetSpellIDByNameRank(name, rank) then
        rank = ""
    end
    self:AddSpellID(tooltip, name, rank)
end

function DebugIDs:FindMacroIndex(name)
    if not name or not GetNumMacros or not GetMacroInfo then return nil end

    local globalCount, characterCount = GetNumMacros()
    local total = (tonumber(globalCount) or 0) + (tonumber(characterCount) or 0)
    local i
    for i = 1, total do
        local macroName = GetMacroInfo(i)
        if macroName == name then
            return i
        end
    end
    return nil
end

function DebugIDs:AfterAction(tooltip, slot)
    slot = tonumber(slot)
    if slot then
        self:AddLine(tooltip, "action:" .. slot, "动作格 ID: " .. slot)
    end

    local macroName = slot and GetActionText and GetActionText(slot)
    if macroName then
        local macroIndex = self:FindMacroIndex(macroName)
        if macroIndex then
            self:AddLine(tooltip, "macro:" .. macroIndex, "宏 ID: " .. macroIndex)
        else
            self:AddLine(tooltip, "macro-name:" .. macroName, "宏名称: " .. macroName)
        end
        return
    end

    self:AddSpellIDFromTooltipText(tooltip)
end

function DebugIDs:HookTooltipMethod(methodName, afterFunc)
    if self.hookedMethods[methodName] or not GameTooltip or type(GameTooltip[methodName]) ~= "function" then return end
    self.hookedMethods[methodName] = true

    local original = GameTooltip[methodName]
    GameTooltip[methodName] = function(frame, a1, a2, a3, a4, a5)
        local result = original(frame, a1, a2, a3, a4, a5)
        TTRL:SafeCall(afterFunc, TTRL.DebugIDs, frame, a1, a2, a3, a4, a5)
        return result
    end
end

function DebugIDs:HookClear()
    if self.clearHooked or not GameTooltip then return end
    self.clearHooked = true

    local oldOnTooltipCleared = GameTooltip:GetScript("OnTooltipCleared")
    GameTooltip:SetScript("OnTooltipCleared", function()
        this.TTRLDebugIDLines = nil
        if oldOnTooltipCleared then oldOnTooltipCleared() end
    end)
end

function DebugIDs:HookTooltips()
    if self.hooked or not GameTooltip then return end
    self.hooked = true
    self:HookClear()

    self:HookTooltipMethod("SetHyperlink", function(selfRef, tooltip, link)
        selfRef:AddHyperlinkIDs(tooltip, link)
    end)

    self:HookTooltipMethod("SetBagItem", function(selfRef, tooltip, bag, slot)
        local link = GetContainerItemLink and GetContainerItemLink(bag, slot)
        selfRef:AddItemID(tooltip, TTRL.ItemInfo and TTRL.ItemInfo:ParseItemId(link))
        if bag and slot then
            selfRef:AddLine(tooltip, "bag-slot:" .. bag .. ":" .. slot, "背包格: " .. bag .. ":" .. slot)
        end
    end)

    self:HookTooltipMethod("SetInventoryItem", function(selfRef, tooltip, unit, slot)
        local link = GetInventoryItemLink and GetInventoryItemLink(unit, slot)
        selfRef:AddItemID(tooltip, TTRL.ItemInfo and TTRL.ItemInfo:ParseItemId(link))
        if slot then
            selfRef:AddLine(tooltip, "inventory-slot:" .. slot, "装备槽 ID: " .. slot)
        end
    end)

    self:HookTooltipMethod("SetMerchantItem", function(selfRef, tooltip, index)
        local link = GetMerchantItemLink and GetMerchantItemLink(index)
        selfRef:AddItemID(tooltip, TTRL.ItemInfo and TTRL.ItemInfo:ParseItemId(link))
        if index then
            selfRef:AddLine(tooltip, "merchant-index:" .. index, "商人行 ID: " .. index)
        end
    end)

    self:HookTooltipMethod("SetTradeSkillItem", function(selfRef, tooltip, skillIndex, reagentIndex)
        local link
        if reagentIndex then
            link = GetTradeSkillReagentItemLink and GetTradeSkillReagentItemLink(skillIndex, reagentIndex)
        else
            link = GetTradeSkillItemLink and GetTradeSkillItemLink(skillIndex)
        end
        selfRef:AddItemID(tooltip, TTRL.ItemInfo and TTRL.ItemInfo:ParseItemId(link))
        if skillIndex then
            selfRef:AddLine(tooltip, "tradeskill-index:" .. skillIndex .. ":" .. tostring(reagentIndex or 0), "专业索引: " .. skillIndex)
        end
    end)

    self:HookTooltipMethod("SetCraftItem", function(selfRef, tooltip, craftIndex, reagentIndex)
        if craftIndex then
            selfRef:AddLine(tooltip, "craft-index:" .. craftIndex .. ":" .. tostring(reagentIndex or 0), "制造索引: " .. craftIndex)
        end
        selfRef:AddSpellIDFromTooltipText(tooltip)
    end)

    self:HookTooltipMethod("SetLootItem", function(selfRef, tooltip, slot)
        local link = GetLootSlotLink and GetLootSlotLink(slot)
        selfRef:AddItemID(tooltip, TTRL.ItemInfo and TTRL.ItemInfo:ParseItemId(link))
        if slot then
            selfRef:AddLine(tooltip, "loot-slot:" .. slot, "拾取槽 ID: " .. slot)
        end
    end)

    self:HookTooltipMethod("SetQuestItem", function(selfRef, tooltip, itemType, index)
        local link = GetQuestItemLink and GetQuestItemLink(itemType, index)
        selfRef:AddItemID(tooltip, TTRL.ItemInfo and TTRL.ItemInfo:ParseItemId(link))
    end)

    self:HookTooltipMethod("SetQuestLogItem", function(selfRef, tooltip, itemType, index)
        local link = GetQuestLogItemLink and GetQuestLogItemLink(itemType, index)
        selfRef:AddItemID(tooltip, TTRL.ItemInfo and TTRL.ItemInfo:ParseItemId(link))
    end)

    self:HookTooltipMethod("SetInboxItem", function(selfRef, tooltip, mailIndex, itemIndex)
        local link = GetInboxItemLink and GetInboxItemLink(mailIndex, itemIndex)
        selfRef:AddItemID(tooltip, TTRL.ItemInfo and TTRL.ItemInfo:ParseItemId(link))
    end)

    self:HookTooltipMethod("SetAuctionItem", function(selfRef, tooltip, listType, index)
        local link = GetAuctionItemLink and GetAuctionItemLink(listType, index)
        selfRef:AddItemID(tooltip, TTRL.ItemInfo and TTRL.ItemInfo:ParseItemId(link))
    end)

    self:HookTooltipMethod("SetSpell", function(selfRef, tooltip, spellIndex, bookType)
        local name, rank = GetSpellName and GetSpellName(spellIndex, bookType)
        selfRef:AddSpellID(tooltip, name, rank, spellIndex, bookType)
    end)

    self:HookTooltipMethod("SetAction", function(selfRef, tooltip, slot)
        selfRef:AfterAction(tooltip, slot)
    end)

    self:HookTooltipMethod("SetTalent", function(selfRef, tooltip, tabIndex, talentIndex)
        if tabIndex and talentIndex then
            selfRef:AddLine(tooltip, "talent-index:" .. tabIndex .. ":" .. talentIndex, "天赋索引: " .. tabIndex .. ":" .. talentIndex)
        end
    end)

    local oldOnShow = GameTooltip:GetScript("OnShow")
    GameTooltip:SetScript("OnShow", function()
        if oldOnShow then oldOnShow() end
        if TTRL.DebugIDs and TTRL.DebugIDs:IsShown() then
            TTRL.DebugIDs:AddSkillIDFromTitle(this)
        end
    end)
end

TTRL:NewDefaults("DebugIDs", {
    enabled = true,
    showIds = false,
})

TTRL:NewModule("DebugIDs", 36, function()
    TTRL.DebugIDs:HookTooltips()
end)
