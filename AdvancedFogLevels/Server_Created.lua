require("Annotations");
require('Utilities');
require('consolelog');

function Server_Created(game, settings)

    
    local distancesTable = {} -- for every territory, which territories are in range n of it, with n going from 1 to the max visibility

    for tid, territory in pairs(game.Map.Territories) do
        local dist_tid_1 = {}
        for otherID, _ in pairs(territory.ConnectedTo) do
            table.insert(dist_tid_1, otherID)
        end
        distancesTable[tid] = {
            [0] = {tid},
            [1] = dist_tid_1
        }
    end


    
    local count = Mod.Settings.ArmyVisibility
    if(Mod.Settings.ColorVisibility ~= -1) then
        count = count + Mod.Settings.ColorVisibility
    end

    maxC =
    for n = 2, count do   -- O(T * C^D) where T is the number of territories, D is the range and C is the average connected territories, D is at most 48 and C is usually around 5, so this should be fine IT WAS NOT
        for ID1, dist in pairs(distancesTable) do
            local dist_tid_n = {}
            for _, ID2 in ipairs(dist[n-1]) do
                for ID3, otherTerr in pairs(game.Map.Territories[ID2].ConnectedTo) do
                    if(isIn(dist[n-1], ID3) or isIn(dist[n-2], ID3)) then
                    else
                        table.insert(dist_tid_n, ID3)
                    end
                end
            end
            distancesTable[ID1][n] = dist_tid_n
        end
    end

    --[[
        
        distancesTable = {
            [1] = {
                [0] = {1}, itself
                [1] = {2, 3}, neighboring territories
                [2] = {4, 5, 6}, the neighboring territories of the neighboring territories, excluding itself and its neighbors
                ...and so on up to count, which is the max visibility
            },
            [2] = {
                [0] = {2},
                [1] = {1, 4},
                [2] = {3, 5, 7},
                ...
            },
            ...for each territory
        }
            
    ]]--

    local publicGameData = Mod.PublicGameData;
    publicGameData.distancesTable = distancesTable;
    Mod.PublicGameData = publicGameData;
    tblprint(Mod.PublicGameData)
end



