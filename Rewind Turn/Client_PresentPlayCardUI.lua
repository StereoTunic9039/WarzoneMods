require('longtexts')        -- PlayedRewindTurnCard
function Client_PresentPlayCardUI(game, cardInstance, playCard, closeCardsDialog)
    local playerID = game.Us.ID
    local player = game.Game.Players[playerID]
    local name = player.DisplayName(nil, true)
    playCard(name .. PlayedRewindTurnCard, "RewindCard_" .. playerID, WL.TurnPhase.CardsWearOff) 
    closeCardsDialog()
end