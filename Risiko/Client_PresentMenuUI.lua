require('Utilities');
require('consolelog');
require('Annotations');
require('Targets');

function Client_PresentMenuUI(rootParent, setMaxSize, setScrollable, game, close)
	Game = game;
	Close = close;

	setMaxSize(350, 350);

	local vert = UI.CreateVerticalLayoutGroup(rootParent);

    --[[
        if (game.Settings.CommerceGame == false) then
            UI.CreateLabel(vert).SetText("This mod only works in commerce games.  This isn't a commerce game.");
            return;
        end
        if (game.Us == nil or game.Us.State ~= WL.GamePlayerState.Playing) then
            UI.CreateLabel(vert).SetText("You cannot gift gold since you're not in the game");
        end
        if (game.LatestStanding == nil) then
            UI.CreateLabel(vert).SetText("Cannot use until game has begun");
            return;
        end
    ]]--

    local gameData = Mod.PublicGameData;
    local turnOrder = gameData.PlayerOrder;
    local head = table.remove(turnOrder, 1)
    turnOrder[#turnOrder +1] = head
    if turnOrder == nil then
        UI.CreateLabel(vert).SetText("Turn order not yet determined.");
    else
        local row1 = UI.CreateHorizontalLayoutGroup(vert);
        UI.CreateLabel(row1).SetText("The turn order is as follows:");

        for index, pid in pairs(turnOrder) do
            local Players = game.Game.Players;
            local player = Players[pid].DisplayName(nil, nil);
            local playerName = "Unknown Player";
            if player ~= nil then
                playerName = player
            end
            local txt = tostring(index) .. ": " .. tostring(playerName);
            if( pid == game.Us.ID) then
                UI.CreateLabel(vert).SetText(txt).SetColor('#00b000');
            else
                UI.CreateLabel(vert).SetText(txt);
            end
        end
        UI.CreateLabel(vert).SetText(" ");
        UI.CreateLabel(vert).SetText(" ");
        UI.CreateLabel(vert).SetText(" ");
    end

    if (game.Us == nil or game.Us.State ~= WL.GamePlayerState.Playing) then
		UI.CreateLabel(vert).SetText("You do not have any objective as you're not in the game currently.");
    else
        local row2 = UI.CreateHorizontalLayoutGroup(vert);
        local playerObj = Mod.PlayerGameData.Target
        if playerObj == nil then
            UI.CreateLabel(vert).SetText("Your objective data is not yet available.");
            return;
        end
        if #playerObj == 0 then
            UI.CreateLabel(vert).SetText("You have no objective somehow.");
            return;
        end
        if #playerObj == 1 then
            UI.CreateLabel(row2).SetText("Your objective: ")
            text = getMessage(playerObj[1]) or "Objective not found.";
            UI.CreateLabel(vert).SetText(text);
        else
            UI.CreateLabel(row2).SetText("Your objectives: ")
            for _, obj in ipairs(playerObj) do
                text = "1) " .. getMessage(obj) or "Objective not found.";
                UI.CreateLabel(vert).SetText(text);
            end
        end
	end
end