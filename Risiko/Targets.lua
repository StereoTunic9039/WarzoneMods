require("Annotations");
require('Utilities');
require('consolelog');
require('Server_StartGame')

theObjectives = {
    [1] = {
        Message = "You need to control 18 territories, each with 2 armies, to win the game.",
        ID = 18
    },
    [2] = {
        Message = "You need to control 24 territories to win the game.",
        ID = 24
    },
    [3] = {
        Message = "You need to control North America and Africa to win the game.",
        ID = "Naaf"
    },
    [4] = {
        Message = "You need to control North America and Australia to win the game.",
        ID = "Naoc"
    },
    [5] = {
        Message = "You need to control Asia and Australia to win the game.",
        ID = "Asoc"
    },
    [6] = {
        Message = "You need to control Asia and Africa to win the game.",
        ID = "Asaf"
    },
    [7] = {
        Message = "You need to control Europe, South America and a third continent of your choice to win the game.",
        ID = "Eusa"
    },
    [8] = {
        Message = "You need to control Europe, Australia and a third continent of your choice to win the game.",
        ID = "Euoc"
    }
};

--[[

theObjectives = {
    [actual id of objective, from 1 to 14] = {
        Message = "Objective description",
        ID = [ID of the function it needs to call through the table "functions" below]
    }
};

]]--


functions = {
    ["Naaf"] = {{"NorthAmerica", "Africa"}, {}},
    ["Naoc"] = {{"NorthAmerica", "Oceania"}, {}},
    ["Asoc"] = {{"Asia", "Oceania"}, {}},
    ["Asaf"] = {{"Asia", "Africa"}, {}},
    ["Eusa"] = {{"Europe", "SouthAmerica"}, {"Asia", "Africa", "NorthAmerica", "Oceania"}},
    ["Euoc"] = {{"Europe", "Oceania"}, {"Asia", "Africa", "NorthAmerica", "SouthAmerica"}}
}

CheckVictory = function(standing, currTurn, ID)
    if ID == nil then return false; end
    if ID == 18 then return CheckVictory_Risk18T(standing, currTurn); end
    if ID == 24 then return CheckVictory_Risk24T(standing, currTurn); end
    for fid, arguments in pairs(functions) do
        if fid == ID then return CheckVictory_Continents(standing, currTurn, arguments[1], arguments[2]); end
    end
    return false;
end


CheckVictory_Risk24T = function(standing, currTurn) --standing is the current game situation; currTurn is the player ID of the player whose victory is being checked
    local territoryCount = 0;

    for tid, terr in pairs(standing.Territories) do
        if terr.OwnerPlayerID == currTurn then      -- check if the territory is owned by the player whose victory is being checked
            territoryCount = territoryCount + 1;    -- increment count
        end
    end

    if territoryCount >= 24 then
        return true;
    end

    return false;
end

CheckVictory_Risk18T = function(standing, currTurn)
    local territoryCount = 0;

    for tid, terr in pairs(standing.Territories) do
        if terr.OwnerPlayerID == currTurn and terr.NumArmies >= 2 then  -- check if the territory is owned by the player whose victory is being checked and has at least 2 armies
            territoryCount = territoryCount + 1;
        end
    end

    if territoryCount >= 18 then
        return true;
    end

    return false;
end


-- Now the actual checking 
CheckVictory_Continents = function(standing, currTurn, continentsNeeded, posThirds)
    -- standing: current game situation
    -- currTurn: player ID of the player whose victory is being checked
    -- continentsNeeded: list of continents that must be controlled
    -- posThirds: list of continents, one of which must be controlled as a third continent (can be empty if no third continent is needed)

    local territoriesControlled = {};

    for tid, terr in pairs(standing.Territories) do
        if terr.OwnerPlayerID == currTurn then
            territoriesControlled[#territoriesControlled+1] = tid;
        end
    end
    -- list of territory IDs controlled by the player

    -- for each continent that must be controlled, check if the player controls it
    for _, cont in ipairs(continentsNeeded) do
        local c1 = check_Continent(territoriesControlled, cont);
        -- territoriesControlled: list of territory IDs controlled by the player
        -- cont: the name of the continent to check
        -- only returns true if every territory in the continent is controlled by the player
        if not c1 then
            return false;
        end
    end

    -- same as before, but before a single false would cause the whole function to return false, here a single true returns true
    for _, cont in ipairs(posThirds) do
        local c3 = check_Continent(territoriesControlled, cont);
        if c3 then
            return true;
        end
    end

    return false;
end

check_Continent = function(terrCont, contName)  -- ok I got bored of commenting goodbye
    local contTerritories = Continents[contName];
    for _, tid in ipairs(contTerritories) do
        local found = false;
        for _, ownedTid in ipairs(terrCont) do
            if ownedTid == tid then
                found = true;
                break;
            end
        end
        if not found then
            return false;
        end
    end
    return true;
end

Continents = {
    Asia = {28, 35, 22, 37, 24, 29, 33, 16, 7, 12, 19, 5},
    Africa = {36, 42, 15, 40, 32, 26},
    Europe = {11, 17, 23, 41, 31, 4, 9},
    NorthAmerica = {34, 21, 10, 3, 30, 25, 2, 20, 1},
    SouthAmerica = {38, 18, 6, 27},
    Oceania = {14, 8, 13, 39}
}


getMessage = function(objectiveID)
    for _, obj in pairs(theObjectives) do
        if obj.ID == objectiveID then
            return obj.Message;
        end
    end
end