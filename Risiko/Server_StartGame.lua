require("Annotations");
require('Utilities');
require('consolelog');
require('Targets');

---Server_StartGame
---@param game GameServerHook
---@param standing GameStanding
function Server_StartGame(game, standing)

    --When the game starts, take all of the playing players, randomize their order, and store this into Mod.PublicGameData
    --Also, give each player income modifications.
    
    if not WL.IsVersionOrHigher or not WL.IsVersionOrHigher("5.26.1") then 
        return;
    end

    if game.Map.ID ~= 2 then error("Risiko mod only supports the Small Earth map (for now)."); end

    local gameData = Mod.PublicGameData;
    local PlayerGameData = Mod.PlayerGameData;
    if PlayerGameData == nil then PlayerGameData = {}; end

    
    for _, player in pairs(game.Game.PlayingPlayers) do
        newTab = {
            Message = "YOU need to eliminate " .. player.DisplayName(nil, nil) .. " to win the game.",
            ID = player.ID
        }

        theObjectives[#theObjectives +1] = newTab;
    end 

    for i = 1, 6 - #game.Game.PlayingPlayers, 1 do
        newTab = {
            Message = "You need to control 24 territories to win the game.",
            ID = 24
        }

        theObjectives[#theObjectives +1] = newTab;
    end

    local rnd = {};
	for _, Obj in pairs(theObjectives) do
        rnd[Obj.ID] = math.random();
    end
	table.sort(theObjectives, function(a,b) return rnd[a.ID] < rnd[b.ID] end);

    local i = 1
    for pid, _ in pairs(game.Game.PlayingPlayers) do
        PlayerGameData[pid] = {
            Target = {theObjectives[i].ID}
        }
        i = i + 1
    end


    local pids = {};                    --Store all player IDs in a list
    local res = standing.IncomeMods;    --Copy existing income modification so not to wipe them out

    if res == nil then res = {}; end
    for pid, player in pairs(game.Game.PlayingPlayers) do

        pids[#pids+1] = pid;            --Add this player to the list of player IDs

        local np = #game.Game.PlayingPlayers;                               --Number of players 
        if np < 2 or np > 8 then
            error("Risiko mod only supports 2 to 6 players.");
        end
        local armies = {    --Totaling armies
            [2] = 12,       --40
            [3] = 17,       --35    
            [4] = 17,       --30
            [5] = 15,       --25
            [6] = 11,       --20
            [7] = 7,        --15
            [8] = 4         --10
        }
        local mod = armies[np];      --Give each player their armies

        res[#res+1] = WL.IncomeMod.Create(player.ID, mod, "how are you reading this?")
    end

    --to randomly sort fairly, generate a random number for each player and then sort by that.
	local rnd = {};
	for _,pid in pairs(pids) do
		rnd[pid] = math.random();
	end
	table.sort(pids, function(a,b) return rnd[a] < rnd[b] end);

    Mod.PlayerGameData = PlayerGameData;
	gameData.PlayerOrder = pids;
	Mod.PublicGameData = gameData;
    standing.IncomeMods = res;
end