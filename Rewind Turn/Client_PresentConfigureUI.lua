function Client_PresentConfigureUI(rootParent)
    local s = Mod.Settings or {}
    local pieces  = s.NumPieces     or 6
    local minimum = s.MinPieces     or 1
    local initial = s.InitialPieces or 0
    local weight  = s.Weight        or 1.0

    local vert = UI.CreateVerticalLayoutGroup(rootParent)

    local row = UI.CreateHorizontalLayoutGroup(vert)
    UI.CreateLabel(row).SetText("Number of pieces to divide the card into ")
    PiecesInput = UI.CreateNumberInputField(row)
        .SetSliderMinValue(1).SetSliderMaxValue(20).SetValue(pieces)

    row = UI.CreateHorizontalLayoutGroup(vert)
    UI.CreateLabel(row).SetText("Card weight (how common the card is) ")
    WeightInput = UI.CreateNumberInputField(row)
        .SetWholeNumbers(false).SetSliderMinValue(0).SetSliderMaxValue(2).SetValue(weight)

        row = UI.CreateHorizontalLayoutGroup(vert)
    UI.CreateLabel(row).SetText("Minimum pieces awarded per turn ")
    MinPiecesInput = UI.CreateNumberInputField(row)
        .SetSliderMinValue(0).SetSliderMaxValue(10).SetValue(minimum)

    row = UI.CreateHorizontalLayoutGroup(vert)
    UI.CreateLabel(row).SetText("Pieces given to each player at the start  ")
    InitialPiecesInput = UI.CreateNumberInputField(row)
        .SetSliderMinValue(0).SetSliderMaxValue(10).SetValue(initial)
end