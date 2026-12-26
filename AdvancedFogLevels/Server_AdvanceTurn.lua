require("Annotations");
require('Utilities');
require('consolelog');


function Server_AdvanceTurn_Start(game, addNewOrder)

end

function isNotIn(tbl, val)
    for _, v in ipairs(tbl) do
        if v == val then
            return false
        end
    end
    return true
end



local Territories = {
    [1] = {
        name = "Forest",
        playerColor = 1,
        connectedTerritories = {2, 3, 5},
        seenby = {}
    },
    [2] = {
        name = "Mountain",
        playerColor = 1,
        connectedTerritories = {1, 4, 6},
        seenby = {}
    },
    [3] = {
        name = "Lake",
        playerColor = 1,
        connectedTerritories = {1, 7},
        seenby = {}
    },
    [4] = {
        name = "Desert",
        playerColor = 2,
        connectedTerritories = {2, 8},
        seenby = {}
    },
    [5] = {
        name = "Swamp",
        playerColor = 3,
        connectedTerritories = {1, 9},
        seenby = {}
    },
    [6] = {
        name = "Volcano",
        playerColor = 3,
        connectedTerritories = {2, 10},
        seenby = {}
    },
    [7] = {
        name = "Island",
        playerColor = 4,
        connectedTerritories = {3},
        seenby = {}
    },
    [8] = {
        name = "Tundra",
        playerColor = 3,
        connectedTerritories = {4},
        seenby = {}
    },
    [9] = {
        name = "Canyon",
        playerColor = 1,
        connectedTerritories = {5},
        seenby = {}
    },
    [10] = {
        name = "Plains",
        playerColor = 5,
        connectedTerritories = {6},
        seenby = {}
    }
}

for id, terr in pairs(Territories) do
  --print(id)
  for _, cid in ipairs(terr.connectedTerritories) do
    --print(" ", cid)
    if(Territories[cid].playerColor ~= terr.playerColor) then
      if isNotIn(Territories[id].seenby, Territories[cid].playerColor) then
        table.insert(Territories[id].seenby, Territories[cid].playerColor)
      end
    end
  end
  for _, pid in ipairs(terr.seenby) do
    for _, cid in ipairs(terr.connectedTerritories) do
      --print(" ", cid)
      if(Territories[cid].playerColor ~= terr.playerColor) then
        print("A surveillanca card is played on " .. terr.name .. " by player " .. pid)
        break
      end
    end
  end
end