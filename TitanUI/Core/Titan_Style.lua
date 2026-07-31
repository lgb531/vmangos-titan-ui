TTRL.Style = TTRL.Style or {}

local Style = TTRL.Style

Style.colors = {
    gold = { 1.00, 0.82, 0.00 },
    blue = { 0.16, 0.55, 0.95 },
    red = { 0.90, 0.18, 0.18 },
    green = { 0.22, 0.78, 0.42 },
    gray = { 0.45, 0.48, 0.52 },
    dark = { 0.05, 0.06, 0.07 },
}

Style.classColors = {
    DRUID = { 1.00, 0.49, 0.04 },
    HUNTER = { 0.67, 0.83, 0.45 },
    MAGE = { 0.41, 0.80, 0.94 },
    PALADIN = { 0.96, 0.55, 0.73 },
    PRIEST = { 1.00, 1.00, 1.00 },
    ROGUE = { 1.00, 0.96, 0.41 },
    SHAMAN = { 0.00, 0.44, 0.87 },
    WARLOCK = { 0.58, 0.51, 0.79 },
    WARRIOR = { 0.78, 0.61, 0.43 },
}

function Style:GetClassColor(class)
    return self.classColors[class or ""] or NORMAL_FONT_COLOR and {
        NORMAL_FONT_COLOR.r,
        NORMAL_FONT_COLOR.g,
        NORMAL_FONT_COLOR.b,
    } or { 1, 1, 1 }
end

function Style:ApplyBackdrop(frame)
    if not frame or not frame.SetBackdrop then return end

    frame:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    frame:SetBackdropColor(0.03, 0.04, 0.05, 0.92)
    frame:SetBackdropBorderColor(0.20, 0.38, 0.55, 0.85)
end

function Style:CreateButton(name, parent, label, width, height)
    local button = CreateFrame("Button", name, parent)
    button:SetWidth(width or 92)
    button:SetHeight(height or 22)
    self:ApplyBackdrop(button)

    button.text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    button.text:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.text:SetText(label or "")

    button:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    return button
end

function Style:CreatePanel(name, parent, width, height)
    local frame = CreateFrame("Frame", name, parent or UIParent)
    frame:SetWidth(width or 420)
    frame:SetHeight(height or 320)
    frame:SetFrameStrata("DIALOG")
    self:ApplyBackdrop(frame)
    frame:EnableMouse(true)
    frame:SetMovable(true)

    frame:SetScript("OnMouseDown", function()
        if arg1 == "LeftButton" then this:StartMoving() end
    end)
    frame:SetScript("OnMouseUp", function()
        this:StopMovingOrSizing()
    end)

    return frame
end

TTRL:NewDefaults("Style", {
    enabled = true,
})
