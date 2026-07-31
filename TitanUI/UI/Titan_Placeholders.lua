TTRL.Planned = TTRL.Planned or {}

local planned = {
    "Titan_ActionBars",
    "Titan_Cooldowns",
    "Titan_Macro",
    "Titan_UnitFrames",
    "Titan_Minimap",
    "Titan_Bags",
    "Titan_QuestUI",
    "Titan_ObjectiveTracker",
    "Titan_Map",
    "Titan_DungeonMap",
    "Titan_RaidFrames",
    "Titan_PartyFrames",
    "Titan_Nameplates",
    "Titan_Chat",
    "Titan_Social",
}

local i
for i = 1, table.getn(planned) do
    TTRL.Planned[planned[i]] = true
end

TTRL:NewDefaults("Placeholders", {
    enabled = true,
})
