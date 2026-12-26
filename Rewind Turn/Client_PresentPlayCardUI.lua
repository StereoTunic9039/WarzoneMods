require('longtexts')

function Client_PresentPlayCardUI(game, cardInstance, playCard, closeCardsDialog)
    local pl = game.Us.ID
    local player = game.Game.Players[pl]
    local name = player.DisplayName(nil, true)
    playCard(name .. PlayedRewindTurnCard, "RewindCard_" .. pl, WL.TurnPhase.CardsWearOff)
    closeCardsDialog()
end

