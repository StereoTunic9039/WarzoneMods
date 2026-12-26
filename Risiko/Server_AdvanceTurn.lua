require("Annotations");
require('Utilities');
require('consolelog');
require('Targets');

numTransfersTable = {};
limitSurpassedTransfers = {}; --array element = playerID; value indicates whether that user has been informed that they surpassed the transfer limit; if so, don't inform them again

startingPlayers = {};

function Server_AdvanceTurn_Start(game, addNewOrder)
	for pid, _ in pairs(game.Game.PlayingPlayers) do
		startingPlayers[#startingPlayers +1] = pid;
	end
end

function Server_AdvanceTurn_Order(game, order, result, skipThisOrder, addNewOrder)
	if (order.proxyType == 'GameOrderEvent' or order.proxyType == 'GameOrderReceiveCard' or order.proxyType == 'GameOrderPlayCardSanctions') then
		return; --don't do anything to events, since they get inserted when we do .Skip below
	end
	
	if (game.Game.NumberOfTurns == 0) then
		if (order.proxyType == 'GameOrderDeploy') then return; else skipThisOrder(WL.ModOrderControl.Skip); return; end
	end			--Allow all deploy orders on the first turn, skip everything else
		
	--Check if this is an order by a player whose turn it isn't.
	local turnOrder = Mod.PublicGameData.PlayerOrder;
	local currTurn = turnOrder[game.Game.NumberOfTurns % #turnOrder + 1];

	if (order.PlayerID ~= currTurn and order.PlayerID ~= WL.PlayerID.Neutral) then
		skipThisOrder(WL.ModOrderControl.Skip);
		return;
	end


	--If we're here, it's not the first turn and it's this player's turn.  Enforce transfer limits.
	if (order.proxyType == 'GameOrderAttackTransfer') then
		if (result.IsAttack == false) then
			--this is a transfer order
			local numTransfers = numTransfersTable[order.PlayerID];
			if numTransfers == nil then numTransfers = 0; end
			if (numTransfers >= 1) then
				if (limitSurpassedTransfers [order.PlayerID] == nil) then
					addNewOrder(WL.GameOrderEvent.Create(order.PlayerID, "Remaining Transfer orders skipped; surpassed Transfer limit"));
					limitSurpassedTransfers [order.PlayerID] = true; --don't notify player again this turn for each remaining order that they have surpassed the transfer limit
				end
				skipThisOrder(WL.ModOrderControl.SkipAndSupressSkippedMessage); --suppress the meaningless/detailless 'Mod skipped order' message, since in order with details has been added above
			else
				numTransfersTable[order.PlayerID] = numTransfers + 1;
			end
		end
	end
end


function Server_AdvanceTurn_End(game, addNewOrder)
	--Just for convenience, drop a 100% sanctions on anyone whose turn it isn't next turn.  This makes it so they don't have to deploy needlessly.
	local gameData = Mod.PublicGameData;
	local turnOrder = gameData.PlayerOrder;
	local NoT = game.Game.NumberOfTurns;
	local currTurn = turnOrder[NoT % #turnOrder + 1];
	local nextTurn = turnOrder[(NoT+1) % #turnOrder + 1];


	local standing = game.ServerGame.LatestTurnStanding;
	local pgd = Mod.PlayerGameData
	local mainObj = pgd[currTurn].Target

	
	endingPlayers = {};			--Store all current (therefore not yet eliminated) player IDs in a list
	for pid, _ in pairs(game.Game.PlayingPlayers) do
		endingPlayers[#endingPlayers +1] = pid;
	end

	if (#endingPlayers < #startingPlayers) then --If there are less players now than at the start, someone has been eliminated
		for _, spid in ipairs(startingPlayers) do	--Check each starting player to see if they're still in the game
			for _, epid in ipairs(endingPlayers) do
				if spid == epid then				--Player is still in the game
					spid = nil; 					--Remove from consideration
					epid = nil;                     --Remove from consideration
					break;
				end
			end
		end
	end											--Now, startingPlayers contains only eliminated players and endingPlayers contains nothing


    if mainObj ~= nil then
        if #mainObj > 0 then 		--For each objective assigned to the player whose turn it is
			for _, obj in ipairs(mainObj) do
				local wins = CheckVictory(standing, currTurn, obj); --Check if they have achieved that objective (not the kill ones)
				for _, pid in ipairs(startingPlayers) do
					if pid == obj then wins = true; end				--Check if the objective is to eliminate a player who has been indeed eliminated
				end
				if wins then imposeVictory(standing, currTurn, addNewOrder); return; end	--If so, impose victory and end turn processing
            end
		else
			error("something went wrong, you were assigned 0 (or less) objectives.");
		end
    else
        error("something went wrong, you were not assigned an objective.");
    end

	for _, pid in ipairs(startingPlayers) do
		for _, obj in ipairs(pgd[pid].Target) do
			mainObj[#mainObj +1] = obj;	--Transfer eliminated player's objectives to current players
			local wins = CheckVictory(standing, currTurn, obj)	--Check if the player whose turn it is has achieved one of the eliminated player's objectives (except for the kill ones)
			if wins then imposeVictory(standing, currTurn, addNewOrder); return; end	--If so, impose victory and end turn processing
		end
	end

	for _, dpid in ipairs(startingPlayers) do	--For each dead-player-i-d
		for _, apid in pairs(game.Game.PlayingPlayers) do	--For each alive-player-i-d
			if apid == currTurn then						--Skip the player whose turn it is, they were already checked above
				break;
			end
			for _, target in ipairs(pgd[apid].Target) do	--If any apid has an objective to eliminate dpid
				if target == dpid then						--Then they failed, 
					target = "24"; 							--Assign them the 24-territory objective instead
					local wins = CheckVictory(standing, apid, target)	--Check if they have achieved that objective tho
					if wins then imposeVictory(standing, apid, addNewOrder); return; end
				end
			end
		end
	end

	for _,sanction in pairs(turnOrder) do
		if (sanction ~= nextTurn) then
			local inst = WL.NoParameterCardInstance.Create(WL.CardID.Sanctions);
			addNewOrder(WL.GameOrderReceiveCard.Create(currTurn, {inst}));
			addNewOrder(WL.GameOrderPlayCardSanctions.Create(inst.ID, currTurn, sanction));
		end
	end
end

imposeVictory = function(standing, currTurn, addNewOrder)	--This just changes ownership of all territories to the winning player and adds a 'Win' event
	local num = 1;
	local effect = {}
	for _,terr in pairs(standing.Territories) do
		effect[num] = WL.TerritoryModification.Create(terr.ID);
		effect[num].SetOwnerOpt = currTurn;
		num = num +1;
	end
	addNewOrder(WL.GameOrderEvent.Create(currTurn, "Win", nil, effect))

	tblprint(Mod)
	--Ok ma che cazzo wtf
end