TTRL.Tooltip = TTRL.Tooltip or {}

TTRL:NewDefaults("Tooltip", {
    enabled = true,
})

TTRL:NewModule("Tooltip", 35, function()
    if GameTooltip and GameTooltip.SetBackdropColor then
        local oldOnShow = GameTooltip:GetScript("OnShow")
        GameTooltip:SetScript("OnShow", function()
            if oldOnShow then oldOnShow() end
            this:SetBackdropColor(0.03, 0.04, 0.05, 0.94)
            this:SetBackdropBorderColor(0.20, 0.38, 0.55, 0.95)
        end)
    end
end)
