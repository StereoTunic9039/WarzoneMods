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