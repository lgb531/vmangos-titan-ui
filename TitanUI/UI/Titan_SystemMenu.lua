TTRL.SystemMenu = TTRL.SystemMenu or {}

local SystemMenu = TTRL.SystemMenu

local GAME_MENU_BUTTON_WIDTH = 144
local GAME_MENU_BUTTON_HEIGHT = 21
local GAME_MENU_EXTRA_HEIGHT = 22

function SystemMenu:CreateGameMenuButton()
    if self.gameMenuButton or not GameMenuFrame then return end

    local ok, button = pcall(CreateFrame, "Button", "TTRLEditModeGameMenuButton", GameMenuFrame, "GameMenuButtonTemplate")
    if not ok or not button then
        ok, button = pcall(CreateFrame, "Button", "TTRLEditModeGameMenuButton", GameMenuFrame, "UIPanelButtonTemplate")
    end
    if not ok or not button then
        button = CreateFrame("Button", "TTRLEditModeGameMenuButton", GameMenuFrame)
    end

    button:SetWidth(GAME_MENU_BUTTON_WIDTH)
    button:SetHeight(GAME_MENU_BUTTON_HEIGHT)
    button:SetScript("OnClick", function()
        if HideUIPanel and GameMenuFrame then
            HideUIPanel(GameMenuFrame)
        elseif GameMenuFrame and GameMenuFrame.Hide then
            GameMenuFrame:Hide()
        end
        if TTRL.EditMode then
            TTRL.EditMode:Toggle()
        end
    end)

    self.gameMenuButton = button
    self:RefreshGameMenuButton()
    self:LayoutGameMenuButton()
end

function SystemMenu:RefreshGameMenuButton()
    if not self.gameMenuButton or not self.gameMenuButton.SetText then return end

    if TTRL.EditMode and TTRL.EditMode.active then
        self.gameMenuButton:SetText("关闭编辑模式")
    else
        self.gameMenuButton:SetText("编辑模式")
    end
end

function SystemMenu:AdjustGameMenuHeight()
    if not GameMenuFrame or not GameMenuFrame.GetHeight or not GameMenuFrame.SetHeight then return end

    if not self.gameMenuBaseHeight then
        self.gameMenuBaseHeight = GameMenuFrame:GetHeight()
    end

    GameMenuFrame:SetHeight(self.gameMenuBaseHeight + GAME_MENU_EXTRA_HEIGHT)
end

function SystemMenu:LayoutGameMenuButton()
    if not self.gameMenuButton or not GameMenuFrame or not GameMenuButtonUIOptions then return end

    self:AdjustGameMenuHeight()

    self.gameMenuButton:ClearAllPoints()
    self.gameMenuButton:SetPoint("TOP", GameMenuButtonUIOptions, "BOTTOM", 0, -1)
    self.gameMenuButton:Show()

    local anchor = self.gameMenuButton
    local rows = {
        { button = GameMenuButtonKeybindings, gap = -1 },
        { button = GameMenuButtonMacros, gap = -1 },
        { button = GameMenuButtonLogout, gap = -16 },
        { button = GameMenuButtonQuit, gap = -1 },
        { button = GameMenuButtonContinue, gap = -16 },
    }

    local i, row
    for i = 1, table.getn(rows) do
        row = rows[i]
        if row.button then
            row.button:ClearAllPoints()
            row.button:SetPoint("TOP", anchor, "BOTTOM", 0, row.gap)
            anchor = row.button
        end
    end
end

function SystemMenu:InstallGameMenuButton()
    self:CreateGameMenuButton()
    if self.gameMenuHooked or not GameMenuFrame then return end

    self.gameMenuHooked = true
    self.oldGameMenuOnShow = GameMenuFrame:GetScript("OnShow")
    GameMenuFrame:SetScript("OnShow", function()
        if TTRL.SystemMenu.oldGameMenuOnShow then
            TTRL.SystemMenu.oldGameMenuOnShow()
        end
        TTRL.SystemMenu:CreateGameMenuButton()
        TTRL.SystemMenu:RefreshGameMenuButton()
        TTRL.SystemMenu:LayoutGameMenuButton()
    end)
end

TTRL:NewDefaults("SystemMenu", {
    enabled = true,
})

TTRL:NewModule("SystemMenu", 45, function()
    TTRL.SystemMenu:InstallGameMenuButton()
end)
