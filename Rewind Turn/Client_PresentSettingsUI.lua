require('longtexts')        -- SettingsRewindTurnCard
function Client_PresentSettingsUI(rootParent)
    local vert = UI.CreateVerticalLayoutGroup(rootParent);	
    UI.CreateLabel(vert).SetText(SettingsRewindTurnCard)
end