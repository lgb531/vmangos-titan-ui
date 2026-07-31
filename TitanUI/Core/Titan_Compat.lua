TTRL.Compat = TTRL.Compat or {}

local Compat = TTRL.Compat

Compat.knownAddons = {
    { name = "DragonflightUI-Reforged", label = "DFRL", impact = "现代 UI 覆盖，建议测试 TTRL 时禁用" },
    { name = "ShaguTweaks", label = "ShaguTweaks", impact = "动作条、姓名板、地图、Tooltip 等可能重叠" },
    { name = "ShaguTweaks-extras", label = "ShaguTweaks-extras", impact = "宏、团队框架、动作条可能重叠" },
    { name = "Bagshui", label = "Bagshui", impact = "背包整合可能重叠" },
    { name = "MoveAnything", label = "MoveAnything", impact = "框架移动可能重叠" },
    { name = "TitanShardVendor", label = "TitanShardVendor", impact = "泰坦碎片余额将并入 TTRL.Currency" },
    { name = "pfQuest", label = "pfQuest", impact = "任务追踪和地图 POI 后续会重叠" },
    { name = "EQL3", label = "EQL3", impact = "任务日志后续会重叠" },
}

function Compat:Scan()
    self.status = {}
    local i
    for i = 1, table.getn(self.knownAddons) do
        local info = self.knownAddons[i]
        local loaded = IsAddOnLoaded and IsAddOnLoaded(info.name)
        table.insert(self.status, {
            name = info.name,
            label = info.label,
            loaded = loaded,
            impact = info.impact,
        })
    end
    TTRL:SendMessage("TTRL_COMPAT_UPDATED")
end

function Compat:GetLoadedConflicts()
    if not self.status then self:Scan() end
    local list = {}
    local i
    for i = 1, table.getn(self.status) do
        if self.status[i].loaded then
            table.insert(list, self.status[i])
        end
    end
    return list
end

TTRL:NewDefaults("Compat", {
    enabled = true,
})

TTRL:NewModule("Compat", 15, function()
    TTRL.Compat:Scan()
end)
