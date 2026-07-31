local addonName = "TitanUI"

TTRL = TTRL or CreateFrame("Frame", "TTRLCoreFrame", UIParent)
TTRL.addonName = addonName
TTRL.version = GetAddOnMetadata and GetAddOnMetadata(addonName, "Version") or "0.1.0"
TTRL.protocolVersion = 1
TTRL.staticVersion = 2026073001
TTRL.modules = TTRL.modules or {}
TTRL.moduleList = TTRL.moduleList or {}
TTRL.defaults = TTRL.defaults or {}
TTRL.messages = TTRL.messages or {}
TTRL.started = nil

local function TableLength(tbl)
    if not tbl then return 0 end
    local count = 0
    local _
    for _ in pairs(tbl) do
        count = count + 1
    end
    return count
end

function TTRL:Print(text)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd100TitanUI:|r " .. tostring(text))
    end
end

function TTRL:SplitWords(text)
    local words = {}
    if not text then return words end

    string.gsub(text, "%S+", function(word)
        table.insert(words, word)
    end)

    return words
end

function TTRL:NewDefaults(moduleName, defaults)
    if not self.defaults[moduleName] then
        self.defaults[moduleName] = {}
    end

    local key, value
    for key, value in pairs(defaults or {}) do
        self.defaults[moduleName][key] = value
    end
end

function TTRL:NewModule(moduleName, priority, initFunc)
    if self.modules[moduleName] then return end

    local module = {
        name = moduleName,
        priority = priority or 50,
        init = initFunc,
        loaded = nil,
        error = nil,
    }

    self.modules[moduleName] = module
    table.insert(self.moduleList, module)
end

function TTRL:IsModuleEnabled(moduleName)
    if self.Profile and self.Profile.GetOption then
        local value = self.Profile:GetOption(moduleName, "enabled")
        if value == nil then return true end
        return value == true
    end

    return true
end

function TTRL:RegisterMessage(messageName, callback)
    if not self.messages[messageName] then
        self.messages[messageName] = {}
    end

    table.insert(self.messages[messageName], callback)
end

function TTRL:SendMessage(messageName, a1, a2, a3, a4, a5)
    local callbacks = self.messages[messageName]
    if not callbacks then return end

    local i
    for i = 1, table.getn(callbacks) do
        self:SafeCall(callbacks[i], a1, a2, a3, a4, a5)
    end
end

function TTRL:SafeCall(func, a1, a2, a3, a4, a5)
    if type(func) ~= "function" then return nil end

    local ok, result = pcall(func, a1, a2, a3, a4, a5)
    if not ok then
        if self.Diagnostics and self.Diagnostics.Capture then
            self.Diagnostics:Capture(result)
        elseif geterrorhandler then
            geterrorhandler()(result)
        else
            self:Print(result)
        end
        return nil
    end

    return result
end

function TTRL:RunModules()
    table.sort(self.moduleList, function(a, b)
        if a.priority == b.priority then
            return a.name < b.name
        end
        return a.priority < b.priority
    end)

    local i
    for i = 1, table.getn(self.moduleList) do
        local module = self.moduleList[i]
        if not module.loaded and self:IsModuleEnabled(module.name) then
            local startedAt = GetTime and GetTime() or 0
            local memoryAt = gcinfo and gcinfo() or 0
            local ok, err = pcall(module.init, self)
            if ok then
                module.loaded = true
                module.time = (GetTime and GetTime() or 0) - startedAt
                module.memory = (gcinfo and gcinfo() or 0) - memoryAt
            else
                module.error = err
                if self.Diagnostics and self.Diagnostics.Capture then
                    self.Diagnostics:Capture(module.name .. ": " .. tostring(err))
                elseif geterrorhandler then
                    geterrorhandler()(err)
                else
                    self:Print(err)
                end
            end
        end
    end

    self:SendMessage("TTRL_MODULES_READY")
end

function TTRL:InitSavedVariables()
    TTRL_DB = TTRL_DB or {}
    TTRL_CACHE = TTRL_CACHE or {}
    TTRL_DIAGNOSTICS = TTRL_DIAGNOSTICS or {}
    TTRL_PROFILE_BY_CHARACTER = TTRL_PROFILE_BY_CHARACTER or {}
    TTRL_LAYOUTS = TTRL_LAYOUTS or {}

    TTRL_DB.version = TTRL_DB.version or 1
    TTRL_DB.profiles = TTRL_DB.profiles or {}
    TTRL_CACHE.version = TTRL_CACHE.version or 1
end

function TTRL:GetStatus()
    local loaded = 0
    local failed = 0
    local _
    local module
    for _, module in pairs(self.modules) do
        if module.loaded then loaded = loaded + 1 end
        if module.error then failed = failed + 1 end
    end

    return {
        version = self.version,
        protocolVersion = self.protocolVersion,
        staticVersion = self.staticVersion,
        moduleCount = TableLength(self.modules),
        loadedCount = loaded,
        failedCount = failed,
    }
end

TTRL:SetScript("OnEvent", function()
    if event == "ADDON_LOADED" and arg1 == addonName then
        TTRL:InitSavedVariables()
        if TTRL.Profile and TTRL.Profile.Init then
            TTRL.Profile:Init()
        end
        TTRL:SendMessage("TTRL_ADDON_LOADED")
    elseif event == "PLAYER_LOGIN" then
        if not TTRL.started then
            TTRL.started = true
            TTRL:RunModules()
            if TTRL.RPC and TTRL.RPC.StartHandshake then
                TTRL.RPC:StartHandshake()
            end
            TTRL:Print("TitanUI 已加载，按 Esc 主菜单可进入编辑模式；输入 /titan 查看命令。")
        end
    elseif event == "PLAYER_LOGOUT" then
        TTRL:SendMessage("TTRL_PLAYER_LOGOUT")
    end
end)

TTRL:RegisterEvent("ADDON_LOADED")
TTRL:RegisterEvent("PLAYER_LOGIN")
TTRL:RegisterEvent("PLAYER_LOGOUT")
