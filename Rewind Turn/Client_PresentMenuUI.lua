-- Menu that lists the orders saved when the Do-Nothing Card was played.

function Client_PresentMenuUI(rootParent, setMaxSize, setScrollable, game, close)
    setMaxSize(450, 400)
    setScrollable(false, true)

    local vert = UI.CreateVerticalLayoutGroup(rootParent)
    local saved = (Mod.PublicGameData or {}).SavedOrders

    if saved == nil or #saved == 0 then
        UI.CreateLabel(vert).SetText("No orders have been saved yet. Orders are saved on turns when the Do-Nothing Card is played.")
        return
    end

    for i = #saved, 1, -1 do   -- newest first
        local entry = saved[i]
        local header = "Turn " .. tostring(entry.Turn or "?") .. " (card played by " .. PlayerName(game, entry.PlayedBy) .. ")"
        UI.CreateLabel(vert).SetText(header).SetColor("#FFD700")
        for _, rec in ipairs(entry.Orders or {}) do
            UI.CreateLabel(vert).SetText("  " .. DescribeRecord(game, rec))
        end
    end
end

function PlayerName(game, id)
    if id == nil then return "?" end
    local ok, name = pcall(function() return game.Game.Players[id].DisplayName(nil, false) end)
    if ok and name ~= nil then return name end
    return "player " .. tostring(id)
end

function TerritoryName(game, id)
    if id == nil then return "?" end
    local ok, name = pcall(function() return game.Map.Territories[id].Name end)
    if ok and name ~= nil then return name end
    return "territory " .. tostring(id)
end

function DescribeRecord(game, rec)
    local who = PlayerName(game, rec.Player)
    if rec.Type == 'GameOrderAttackTransfer' then
        return who .. ": move " .. tostring(rec.Armies or "?") .. " from "
            .. TerritoryName(game, rec.From) .. " to " .. TerritoryName(game, rec.To)
    elseif rec.Type == 'GameOrderDeploy' then
        return who .. ": deploy " .. tostring(rec.Armies or "?") .. " on " .. TerritoryName(game, rec.To)
    elseif rec.Type == 'GameOrderPlayCardCustom' then
        return who .. ": played a custom card"
    end
    return who .. ": " .. tostring(rec.Type)
end