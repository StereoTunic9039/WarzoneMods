-- Settings screen shown when the game is created.
-- The input fields are globals so Client_SaveConfigureUI.lua can read them.

function Client_PresentConfigureUI(rootParent)
    local s = Mod.Settings or {}
    local pieces  = s.NumPieces     or 5
    local minimum = s.MinPieces     or 1
    local initial = s.InitialPieces or 0
    local weight  = s.Weight        or 1.0

    local vert = UI.CreateVerticalLayoutGroup(rootParent)

    local row = UI.CreateHorizontalLayoutGroup(vert)
    UI.CreateLabel(row).SetText("Pieces per Do-Nothing card: ")
    PiecesInput = UI.CreateNumberInputField(row)
        .SetSliderMinValue(1).SetSliderMaxValue(10).SetValue(pieces)

    row = UI.CreateHorizontalLayoutGroup(vert)
    UI.CreateLabel(row).SetText("Minimum pieces awarded per turn for taking a territory: ")
    MinPiecesInput = UI.CreateNumberInputField(row)
        .SetSliderMinValue(0).SetSliderMaxValue(10).SetValue(minimum)

    row = UI.CreateHorizontalLayoutGroup(vert)
    UI.CreateLabel(row).SetText("Pieces each player starts the game with: ")
    InitialPiecesInput = UI.CreateNumberInputField(row)
        .SetSliderMinValue(0).SetSliderMaxValue(10).SetValue(initial)

    row = UI.CreateHorizontalLayoutGroup(vert)
    UI.CreateLabel(row).SetText("Card weight (chance of being picked with random card distribution): ")
    WeightInput = UI.CreateNumberInputField(row)
        .SetWholeNumbers(false).SetSliderMinValue(0).SetSliderMaxValue(10).SetValue(weight)
end



--[[

require("UI")
	

function Client_PresentConfigureUI(rootParent)

	if (not WL.IsVersionOrHigher("5.33")) then
		UI.Alert("You must update your app to the latest version to use the Rewind Turn Card mod");
		return;
	end

	Init(rootParent)
    vert = GetRoot();

	if Mod.Settings.RewindTurn == nil then
		Mod.Settings.RewindTurn = {}
	end

	numPieces = Mod.Settings.RewindTurn.NumPieces 
	cardWeight = Mod.Settings.RewindTurn.CardWeight
	minPieces = Mod.Settings.RewindTurn.MinPieces
	startPieces = Mod.Settings.RewindTurn.StartPieces

	if numPieces == nil then
		numPieces = 12
	end
	if cardWeight == nil then
		cardWeight = 1.0
	end
	if minPieces == nil then
		minPieces = 1
	end
	if startPieces == nil then
		startPieces = 0
	end


	mainWin = "mainWindow"
	SetWindow(mainWin);

	local mainCont = CreateVerticalLayoutGroup(rootParent)
	explLabel = CreateLabel(mainCont).SetText("When playing the card the turn goes on as normal, until the end. When the turn has ended, the card will reset everything to how it was at the start of the turn. The turn would so be repeated, but everyone who did not play the Rewind Turn card will have, already by the mod, all orders set as they made them the previous turn, while those who played the card will be able to choose their moves now knowing what the other players will do. The only exception is if you get eliminated, in that case you would not get back to life and all the territories you owned would become neutral. ")

	npCont = CreateHorizontalLayoutGroup(mainCont)															   
	npLabel = CreateLabel(npCont).SetText("Number of pieces to divide the card into: ")				  				-- Label
	npSlider = CreateNumberInputField(npCont)
		.SetSliderMinValue(1).SetSliderMaxValue(15)
		.SetWholeNumbers(true)
		.SetValue(numPieces)

	cwCont = CreateHorizontalLayoutGroup(mainCont)															   
	cwLabel = CreateLabel(cwCont).SetText("Card weight (how common the card is): ")				  				-- Label
	cwSlider = CreateNumberInputField(cwCont)
		.SetWholeNumbers(false)
		.SetSliderMinValue(0).SetSliderMaxValue(2)
		.SetValue(cardWeight) 

	mpCont = CreateHorizontalLayoutGroup(mainCont)															   
	mpLabel = CreateLabel(mpCont).SetText("Minimum pieces awarded per turn: ")				  				-- Label
	mpSlider = CreateNumberInputField(mpCont)
		.SetWholeNumbers(true)
		.SetSliderMinValue(0).SetSliderMaxValue(10)
		.SetValue(minPieces) 

	spCont = CreateHorizontalLayoutGroup(mainCont)															   
	spLabel = CreateLabel(spCont).SetText("Pieces given to each player at the start: ")				  				-- Label
	spSlider = CreateNumberInputField(spCont)
		.SetWholeNumbers(true)
		.SetSliderMinValue(0).SetSliderMaxValue(10)
		.SetValue(startPieces) 

end

]]--