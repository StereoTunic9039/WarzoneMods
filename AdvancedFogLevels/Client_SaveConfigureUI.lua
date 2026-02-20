require("Client_PresentConfigureUI")
require("consolelog")

function Client_SaveConfigureUI(alert)
    
    local armyVisibility = armyVisSlider.GetValue()
    local colorVisibility = colorVisSlider.GetValue()

    if(armyVisibility == nil) then
        alert("Army visibility must be a number between 0 and 12")
        return
    end
    if(colorVisibility == nil) then
        alert("Color visibility must be a number between -1 and 12")
        return
    end

    Mod.Settings.ArmyVisibility = armyVisibility
    Mod.Settings.ColorVisibility = colorVisibility
end  				-- Sets straight every unwanted input and such 