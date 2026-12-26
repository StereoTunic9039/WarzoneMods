function Client_PresentSettingsUI(rootParent)  

	local av = Mod.Settings.ArmyVisibility;
	local cv = Mod.Settings.ColorVisibility;
	local startingFogLevel = Mod.Settings.StartingFogLevel or "custom";

	-- The first 5 options are the normal fog levels offered by warzone
	if(av == 0 and cv == 0) then	--cannot see armies or colors
		UI.CreateLabel(rootParent).SetText("The fog is set to complete")
		startingFogLevel = "complete";
	elseif(av == 0 and cv == 1) then	--cannot see armies but can see colors up to 1 territory away
		UI.CreateLabel(rootParent).SetText("The fog is set to heavy")
		startingFogLevel = "heavy";
	elseif(av == 0 and cv == -1) then	--cannot see armies but can see colors at any distance
		UI.CreateLabel(rootParent).SetText("The fog is set to dense")
		startingFogLevel = "dense";
	elseif(av == 1 and cv == 0) then	--can see armies up to 1 territory away but cannot see colors
		UI.CreateLabel(rootParent).SetText("The fog is set to normal")
		startingFogLevel = "normal";
	elseif(av == 1 and cv == -1) then	--can see armies up to 1 territory away and can see colors at any distance
		UI.CreateLabel(rootParent).SetText("The fog is set to light")
		startingFogLevel = "light";
	elseif(av == 0) then -- implicitly cv > 1
		UI.CreateLabel(rootParent).SetText("You cannot see armies but you can see colors up to " .. cv .. " territories away")
	elseif(av == 1 and cv == 1) then 
		UI.CreateLabel(rootParent).SetText("Armies are only visible on directly neighboring territories, and color is only visible 1 territory away on top of that")
	elseif(av == 1) then -- implicitly cv > 1
		UI.CreateLabel(rootParent).SetText("Armies are only visible on directly neighboring territories, and color is visible up to " .. cv .. " territories away on top of that")
	else -- implicitly av > 1
		if(cv == 0) then
			UI.CreateLabel(rootParent).SetText("Armies are visible up to " .. av .. " territories away, and there is no territory where you can see the color but not the armies")
		elseif(cv == 1) then
			UI.CreateLabel(rootParent).SetText("Armies are visible up to " .. av .. " territories away, and color is only visible up to 1 territory away on top of that")
		elseif(cv == -1) then
			UI.CreateLabel(rootParent).SetText("Armies are visible up to " .. av .. " territories away, and color is visible at any distance")
		else
			UI.CreateLabel(rootParent).SetText("Armies are visible up to " .. av .. " territories away, and color is visible up to " .. cv .. " territories away on top of that")
		end
	end

	Mod.Settings.StartingFogLevel = startingFogLevel;
end