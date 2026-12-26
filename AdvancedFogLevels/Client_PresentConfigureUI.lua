require("UI");
require("Annotations");
require('Utilities');
require('consolelog');

local textThisModIs = "Better Fog allows you to set how far you can see the number of armies, and how far, on top of that, you can see the color of each territory (that is the player controlling that territory)."

function Client_PresentConfigureUI(rootParent)
	
	Init(rootParent)
    vert = GetRoot();

	armyVisibility = Mod.Settings.ArmyVisibility    		-- From 0 to 24
	colorVisibility = Mod.Settings.ColorVisibility			-- From -1 to 24
	if armyVisibility == nil then
		armyVisibility = 2 									-- Normally it's 2 
	end
	if colorVisibility == nil then
		colorVisibility = 2 								-- Normally it's 2
	end
	

	mainWin = "mainWindow"
	startWin = "startWindow"
	fogLvlsWin = "fogLevelsWindow"
	endWin = "endWindow"
	AddSubWindow(mainWin, startWin);
	AddSubWindow(mainWin, fogLvlsWin);
	AddSubWindow(mainWin, endWin);
	SetWindow(mainWin);
		
	local mainContainer = CreateVerticalLayoutGroup(rootParent)     --The main container I guess

	SetWindow(startWin);
	local startCont = CreateVerticalLayoutGroup(mainContainer)

	CreateEmpty(startCont)
	local ThisModIs = CreateHorizontalLayoutGroup(startCont)			  -- Slider
	labelThisModIs = CreateLabel(ThisModIs).SetText(textThisModIs)			  -- Label
	CreateEmpty(startCont)
	CreateEmpty(startCont)
	CreateEmpty(startCont)

	SetWindow(fogLvlsWin);

	local fogLevelsCont = CreateVerticalLayoutGroup(mainContainer)
	local armyVisCont = CreateHorizontalLayoutGroup(fogLevelsCont)
	labelArmyVis = CreateLabel(armyVisCont).SetText("Armies are visible in range: ")			  -- Label
	armyVisSlider = CreateNumberInputField(armyVisCont)
	.SetFlexibleWidth(1)
	.SetWholeNumbers(true)
	.SetSliderMinValue(0)
	.SetSliderMaxValue(12)
	.SetValue(armyVisibility)
	labelArmyTerr = CreateLabel(armyVisCont).SetText(" territories")

	local colorVisCont = CreateHorizontalLayoutGroup(fogLevelsCont)
	labelColorVis = CreateLabel(colorVisCont).SetText("Color is visible in range\n(on top of army range): ")			  -- Label
	colorVisSlider = CreateNumberInputField(colorVisCont)
	.SetFlexibleWidth(1)
	.SetWholeNumbers(true)
	.SetSliderMinValue(-1)
	.SetSliderMaxValue(12)
	.SetValue(colorVisibility)
	labelColorTerr = CreateLabel(colorVisCont).SetText(" territories")

	
end