function Client_SaveConfigureUI(alert, addCard)
    local pieces  = PiecesInput.GetValue()
    local minimum = MinPiecesInput.GetValue()
    local initial = InitialPiecesInput.GetValue()
    local weight  = WeightInput.GetValue()

    if pieces < 1 then alert("The card needs at least 1 piece.") return end
    if minimum < 0 then alert("Minimum pieces per turn can't be negative.") return end
    if initial < 0 then alert("Starting pieces can't be negative.") return end
    if weight < 0 then alert("Weight can't be negative.") return end

    -- name, description, image, pieces, min pieces per turn, initial pieces, weight
    local cardID = addCard(
        "Rewind Turn Card",
        "When played, everything that happens this turn is undone at the end of the turn, as if nothing happened.",
        "RewindTurnCard.png",
        pieces, minimum, initial, weight)

    Mod.Settings.CardID        = cardID
    Mod.Settings.NumPieces     = pieces
    Mod.Settings.MinPieces     = minimum
    Mod.Settings.InitialPieces = initial
    Mod.Settings.Weight        = weight
end