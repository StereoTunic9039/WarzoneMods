PlayedRewindTurnCard = " played the Rewind Turn Card: this turn will be undone, all orders will be saved and executed next turn unless you played this card, in which case you will choose the orders again"
SettingsRewindTurnCard = "The Rewind Turn Card mod is enabled. When it is played everything happening in the turn will be saved and then reset, the following turn will force all players who didn't use the card to play the same orders as before while those who did play it can choose their orders accordingly."
EndturnRewindTurnCard = "The Rewind Turn Card was played: everything this turn was undone, all orders were saved and will be executed next turn unless you played this card, in which case you will choose the orders again"

-- Do-Nothing Card
-- Start of turn: snapshot the board and every player's cards.
-- During the turn: watch for the card being played.
-- End of turn: if it was played, add an event that restores the snapshot.
--
-- The Server_AdvanceTurn_* hooks share global state within a single turn.


--[[

require("Utilities");
require("consolelog")

local GS = {}

function Server_AdvanceTurn_Order(game, order, result, skipThisOrder, addNewOrder)   -- when the order of the played card is called idk im too tired to properly comment goodday
    if (order.proxyType == 'GameOrderPlayCardCustom' and startsWith(order.ModData, "RewindCard")) then
		local standing = game.ServerGame.LatestTurnStanding
		local pl = tonumber(string.sub(order.ModData, 12))
		local publicGameData = Mod.PublicGameData;
		if (publicGameData.mapState == nil) then
			publicGameData.mapState = {}
			local terrChart = {}
			for tid, territory in pairs(standing.Territories) do
				tblprint(territory)
				terrChart = {}
				terrChart.armies = territory.NumArmies.NumArmies
				terrChart.owner = territory.OwnerPlayerID
				terrChart.structures = territory.Structures
				terrChart.specialUnits = territory.NumArmies.SpecialUnits
				publicGameData.mapState[tid] = terrChart
			end
		end

		Mod.PublicGameData = publicGameData
	end
end

function Server_AdvanceTurn_End(game, addNewOrder)
	local publicGameData = Mod.PublicGameData;
	local mapState = publicGameData.mapState;
	if (publicGameData.mapState ~= nil) then
		for tid, territory in pairs(game.Map.Territories) do
			local change = WL.TerritoryModification.Create(tid);		
			change.SetArmiesTo = mapState[tid].armies
			change.SetOwnerOpt = mapState[tid].owner
			change.SetStructuresOpt = mapState[tid].structures or {}
			local CurrentSpecialUnits = game.ServerGame.LatestTurnStanding.Territories[tid].NumArmies.SpecialUnits
			if CurrentSpecialUnits ~= mapState[tid].specialUnits then
				for _, su in ipairs(CurrentSpecialUnits) do
					if not isIn(mapState[tid].specialUnits, su) then
						change.RemoveSpecialUnitsOpt = su
					end
				end
				for _, su in ipairs(mapState[tid].specialUnits) do
					if not isIn(CurrentSpecialUnits, su) then
						change.AddSpecialUnits = su
					end
				end
			end
			local revolution = WL.GameOrderEvent.Create(0, "Revert territory " .. game.Map.Territories[tid].Name .. " to its previous state", {}, {change});
			local terr = game.Map.Territories[tid];
			revolution.JumpToActionSpotOpt = WL.RectangleVM.Create(terr.MiddlePointX, terr.MiddlePointY, terr.MiddlePointX, terr.MiddlePointY)
			addNewOrder(revolution)	
		end
		publicGameData.mapState = nil
		Mod.PublicGameData = publicGameData;
	end
end

]]--