TTRL.Profile = TTRL.Profile or {}

local Profile = TTRL.Profile

function Profile:GetCharacterKey()
    local name = UnitName and UnitName("player") or "Unknown"
    local realm = GetRealmName and GetRealmName() or "Realm"
    return realm .. " - " .. name
end

function Profile:GetCurrentName()
    TTRL_PROFILE_BY_CHARACTER = TTRL_PROFILE_BY_CHARACTER or {}
    local key = self:GetCharacterKey()
    TTRL_PROFILE_BY_CHARACTER[key] = TTRL_PROFILE_BY_CHARACTER[key] or "Default"
    return TTRL_PROFILE_BY_CHARACTER[key]
end

function Profile:GetCurrent()
    TTRL_DB = TTRL_DB or {}
    TTRL_DB.profiles = TTRL_DB.profiles or {}

    local name = self:GetCurrentName()
    TTRL_DB.profiles[name] = TTRL_DB.profiles[name] or {}
    TTRL_DB.profiles[name].modules = TTRL_DB.profiles[name].modules or {}
    return TTRL_DB.profiles[name]
end

function Profile:ApplyDefaults()
    local profile = self:GetCurrent()
    local moduleName, defaults
    for moduleName, defaults in pairs(TTRL.defaults or {}) do
        profile.modules[moduleName] = profile.modules[moduleName] or {}
        local key, value
        for key, value in pairs(defaults) do
            if profile.modules[moduleName][key] == nil then
                profile.modules[moduleName][key] = value
            end
        end
    end
end

function Profile:Init()
    self:ApplyDefaults()
end

function Profile:GetOption(moduleName, key)
    local profile = self:GetCurrent()
    if profile.modules[moduleName] and profile.modules[moduleName][key] ~= nil then
        return profile.modules[moduleName][key]
    end

    if TTRL.defaults[moduleName] then
        return TTRL.defaults[moduleName][key]
    end

    return nil
end

function Profile:SetOption(moduleName, key, value)
    local profile = self:GetCurrent()
    profile.modules[moduleName] = profile.modules[moduleName] or {}
    profile.modules[moduleName][key] = value
    TTRL:SendMessage("TTRL_OPTION_CHANGED", moduleName, key, value)
end

function Profile:SetCurrentName(name)
    if not name or name == "" then return end

    TTRL_PROFILE_BY_CHARACTER = TTRL_PROFILE_BY_CHARACTER or {}
    TTRL_PROFILE_BY_CHARACTER[self:GetCharacterKey()] = name
    self:ApplyDefaults()
    TTRL:SendMessage("TTRL_PROFILE_CHANGED", name)
end

TTRL:NewDefaults("Profile", {
    enabled = true,
})
