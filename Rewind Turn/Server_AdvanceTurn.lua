require('consolelog')
require('longtexts')

local OUR_CARD_TYPE = 'GameOrderPlayCardCustom'

function Server_AdvanceTurn_Start(game, addNewOrder)
    RewindSnapshot = TakeSnapshot(game.ServerGame.LatestTurnStanding)
    RewindPlayed = false
    RewindPlayer = nil
    RewindPlayers = {}          -- tostring(PlayerID) -> true, players who played the card
    RewindCardInstances = {}    -- tostring(CardInstanceID) -> true
    RewindOrderLog = {}
    TryErrors = {}

    ActiveReplay = (Mod.PrivateGameData or {}).Replay
    InjectedPending = {}        -- order signature -> how many re-issued copies may still run
    Captured = {}               -- card players' new orders: Captured[playerID][phase] = { rec, ... }
    --[[
    local PBG = Mod.PublicGameData
    RewindPlayed = PBG.Played or 0
    RewindPlayer = PBG.Player
    RewindPlayers = PBG.Players or {}
    RewindCardInstances = PBG.CardInstances or {}
    RewindOrderLog = PBG.OrderLog or {}
    RewindSnapshot = TakeSnapshot(game.ServerGame.LatestTurnStanding)
    if(RewindPlayed == 2) then
        RewindPlayed = 1
    else
        RewindPlayed = 0
        RewindPlayer = nil
        RewindPlayers = {}          -- tostring(PlayerID) -> true, players who played the card
        RewindCardInstances = {}    -- tostring(CardInstanceID) -> true
        RewindOrderLog = {}
    end
    
    PBG.Played = RewindPlayed
    PBG.Player = RewindPlayer
    PBG.Players = RewindPlayers
    PBG.CardInstances = RewindCardInstances
    PBG.OrderLog = RewindOrderLog
    Mod.PublicGameData = PBG

    InjectedPending = {}        -- order signature -> how many copies may still run
    Captured = {}
    ]]--
end

function Server_AdvanceTurn_Order(game, order, result, skipThisOrder, addNewOrder)
    local PBG = Mod.PublicGameData
        RewindPlayed = PBG.Played or 0
        RewindPlayer = PBG.Player
        RewindPlayers = PBG.Players or {}
        RewindCardInstances = PBG.CardInstances or {}
        RewindOrderLog = PBG.OrderLog or {}
    local PVG = Mod.PrivateGameData or {}
    local ActiveReplay = PVG.Replay

    local isOurCard = order.proxyType == OUR_CARD_TYPE
        and Mod.Settings ~= nil -- useless I think
        and Try(function() return order.CustomCardID end) == Mod.Settings.CardID

    -- Replay turn: players who didn't play the card can't issue their own orders.
    
    if ActiveReplay ~= nil and not isOurCard and IsPlayerIssued(order) then
        local pid = Try(function() return order.PlayerID end)
        local isMove = order.proxyType == 'GameOrderDeploy' or order.proxyType == 'GameOrderAttackTransfer'
        if isMove then
            local rec = DescribeOrder(order)
            local sig = Signature(rec)
            if (InjectedPending[sig] or 0) > 0 then
                InjectedPending[sig] = InjectedPending[sig] - 1
            else
                if pid ~= nil and PlayedCard(ActiveReplay, pid) then
                    local key, phase = tostring(pid), PhaseOf(rec)
                    Captured[key] = Captured[key] or {}
                    Captured[key][phase] = Captured[key][phase] or {}
                    table.insert(Captured[key][phase], rec)
                end
                skipThisOrder(WL.ModOrderControl.Skip)
                return
            end
        elseif pid ~= nil and not PlayedCard(ActiveReplay, pid) then
            skipThisOrder(WL.ModOrderControl.Skip)   -- card plays by locked players
            return
        end
        PVG.Replay = ActiveReplay
        Mod.PrivateGameData = PVG
    end

    -- Log every order this turn. It's only saved if the card gets played.
    if RewindOrderLog ~= nil then
        table.insert(RewindOrderLog, DescribeOrder(order))
    end

    if isOurCard then
        RewindPlayed = 2
        RewindPlayer = order.PlayerID
        RewindPlayers[tostring(order.PlayerID)] = true
        RewindCardInstances[tostring(order.CardInstanceID)] = true
        PBG.Played = RewindPlayed
        PBG.Player = RewindPlayer
        PBG.Players = RewindPlayers
        PBG.CardInstances = RewindCardInstances
        Mod.PublicGameData = PBG
    end
end

function Server_AdvanceTurn_End(game, addNewOrder)
    local PBG = Mod.PublicGameData
        RewindPlayed = PBG.Played or 0
        RewindPlayer = PBG.Player
        RewindPlayers = PBG.Players or {}
        RewindCardInstances = PBG.CardInstances or {}
        RewindOrderLog = PBG.OrderLog or {}
    local played = PBG.Played == 2
    local PVG = Mod.PrivateGameData or {}
    local ActiveReplay = PVG.Replay
    if ActiveReplay ~= nil then
        local merged = MergeSequence()
        if played then
            -- Everything this turn is about to be undone, so don't run anything.
            -- Keep the intended sequence so the next replay is based on it.
            RewindOrderLog = merged
        else
            InjectSequence(game, merged, addNewOrder)
        end
    end

    -- Clears a used-up replay, and/or stores a new one if the card was played.
    if ActiveReplay ~= nil or played then StoreReplay(played) end
    if not played then return end

    SaveOrderLog(game)

    local current = game.ServerGame.LatestTurnStanding

    ---------------------------------------------------------------- territories
    local terrMods = {}
    for id, now in pairs(current.Territories) do
        local was = RewindSnapshot.Territories[id]
        if was ~= nil then
            local mod = WL.TerritoryModification.Create(id)
            local changed = false

            if now.OwnerPlayerID ~= was.Owner then
                mod.SetOwnerOpt = was.Owner
                changed = true
            end

            if now.NumArmies.NumArmies ~= was.Armies then
                mod.SetArmiesTo = was.Armies
                changed = true
            end

            -- Special units: remove ones that arrived, re-add ones that left or died
            local presentNow, toRemove, toAdd = {}, {}, {}
            for _, unit in pairs(now.NumArmies.SpecialUnits) do
                local key = tostring(unit.ID)
                presentNow[key] = true
                if was.Units[key] == nil then table.insert(toRemove, unit.ID) end
            end
            for key, unit in pairs(was.Units) do
                if not presentNow[key] then table.insert(toAdd, unit) end
            end
            if #toRemove > 0 then mod.RemoveSpecialUnitsOpt = toRemove changed = true end
            if #toAdd > 0 then mod.AddSpecialUnits = toAdd changed = true end

            if StructuresKey(now.Structures) ~= StructuresKey(was.Structures) then
                mod.SetStructuresOpt = was.Structures
                changed = true
            end

            if changed then table.insert(terrMods, mod) end
        end
    end

    ---------------------------------------------------------------------- cards
    local addPieces = {}     -- PlayerID -> { CardID -> piece delta }
    local removeWhole = {}   -- PlayerID -> { CardInstanceID, ... }  (cards gained this turn)
    local giveBack = {}      -- PlayerID -> { CardInstance, ... }    (cards lost this turn)
    local RewindCardInstances = Mod.PublicGameData.CardInstances
    for pid, was in pairs(RewindSnapshot.Cards) do
        local now = current.Cards[pid]
        if now ~= nil then
            -- Pieces
            local delta, any, seen = {}, false, {}
            for cardID, n in pairs(now.Pieces) do
                seen[cardID] = true
                local d = (was.Pieces[cardID] or 0) - n
                if d > 0 then delta[cardID] = d any = true end
            end
            for cardID, n in pairs(was.Pieces) do
                if not seen[cardID] and n ~= 0 then delta[cardID] = n any = true print("added") end
            end
            if any then addPieces[pid] = delta end

            -- Whole cards
            local nowIds, gained = {}, {}
            for _, inst in pairs(now.WholeCards) do
                local key = tostring(inst.ID)
                nowIds[key] = true
                if was.Whole[key] == nil then table.insert(gained, inst.ID) end
                --if RewindCardInstances[key] then table.insert(gained, inst.ID) end
            end
            if #gained > 0 then removeWhole[pid] = gained end

            local lost = {}
            for key, info in pairs(was.Whole) do
                if nowIds[key] and key ~= RewindCardInstance then
                    table.insert(lost, MakeInstance(info))
                end
            end
            if #lost > 0 then giveBack[pid] = lost end
        end
    end

    ----------------------------------------------------------------- the event
    local who = RewindPlayer or WL.PlayerID.Neutral
    local event = WL.GameOrderEvent.Create(
        who,
        EndturnRewindTurnCard,
        nil,        -- visible to everyone
        terrMods)
    if next(addPieces) ~= nil then event.AddCardPiecesOpt = addPieces end
    addNewOrder(event)

    for pid, cards in pairs(removeWhole) do
        for _, instID in ipairs(cards) do
            local event = WL.GameOrderEvent.Create(
                WL.PlayerID.Neutral,
                "",
                {}        -- invisible to everyone
                )
                tblprint({[pid] = instID})
            event.RemoveWholeCardsOpt = {[pid] = instID}
            addNewOrder(event)
        end
    end

    for pid, instances in pairs(giveBack) do
        addNewOrder(WL.GameOrderReceiveCard.Create(pid, instances))
    end

    RewindSnapshot = nil
    RewindPlayed = false
end

----------------------------------------------------------------------- replay

-- Orders a player issues themselves (as opposed to events or mod-made orders).
function IsPlayerIssued(order)
    local t = order.proxyType
    return t == 'GameOrderDeploy'
        or t == 'GameOrderAttackTransfer'
        or string.sub(t, 1, 17) == 'GameOrderPlayCard'
end

-- Re-issues last turn's stored deploys and moves for everyone who didn't play the card.

-- A string that identifies an order by its content.
function PhaseOf(rec)
    if rec.Type == 'GameOrderDeploy' then return 'D' end
    return 'A'
end

-- Builds the order sequence for the replay turn. It follows last turn's saved
-- sequence: locked players' orders stay as they were, and each card player's
-- orders are replaced, in the same positions, by what they issued this turn
-- (extra new orders go at the end of their phase, missing ones are dropped).
-- Deploys come before moves, as in a normal turn.
function MergeSequence()
    local ActiveReplay = Mod.PrivateGameData.Replay
    local merged = {}
    for _, phase in ipairs({ 'D', 'A' }) do
        local used = {}
        for _, rec in ipairs(ActiveReplay.Orders or {}) do
            if PhaseOf(rec) == phase then
                if PlayedCard(ActiveReplay, rec.Player) then
                    local key = tostring(rec.Player)
                    local list = (Captured[key] or {})[phase] or {}
                    used[key] = (used[key] or 0) + 1
                    if list[used[key]] ~= nil then table.insert(merged, list[used[key]]) end
                else
                    table.insert(merged, rec)
                end
            end
        end
        for key, byPhase in pairs(Captured) do
            local list = byPhase[phase] or {}
            for i = (used[key] or 0) + 1, #list do table.insert(merged, list[i]) end
        end
    end
    return merged
end

-- Issues the merged sequence. Each order is registered by content first, so the
-- order hook lets exactly one copy of it run.
function InjectSequence(game, merged, addNewOrder)
    local standing = game.ServerGame.LatestTurnStanding
    for _, rec in ipairs(merged) do
        local order = BuildOrder(rec, standing)
        if order ~= nil then
            local sig = Signature(rec)
            InjectedPending[sig] = (InjectedPending[sig] or 0) + 1
            addNewOrder(order)
        end
    end
end

-- True if this player played the card on the turn the replay was stored.
function PlayedCard(replay, playerID)
    for _, id in pairs(replay.PlayedBy or {}) do
        if tostring(id) == tostring(playerID) then return true end
    end
    return false
end

-- A string that identifies an order by its content.
function Signature(rec)
    local units = {}
    for _, id in ipairs(rec.Units or {}) do table.insert(units, id) end
    table.sort(units)
    return table.concat({
        tostring(rec.Type), tostring(rec.Player), tostring(rec.From), tostring(rec.To),
        tostring(rec.Armies), table.concat(units, "+")
    }, "|")
end


function BuildOrder(rec, standing)
    return Try(function()
        if rec.Type == 'GameOrderDeploy' then
            return WL.GameOrderDeploy.Create(rec.Player, rec.Armies, rec.To)
        elseif rec.Type == 'GameOrderAttackTransfer' then
            -- Special units are stored by ID; look them up on the source territory.
            local units = {}
            local from = standing.Territories[rec.From]
            if from ~= nil and rec.Units ~= nil then
                for _, unit in pairs(from.NumArmies.SpecialUnits) do
                    for _, id in ipairs(rec.Units) do
                        if tostring(unit.ID) == id then table.insert(units, unit) end
                    end
                end
            end
            return WL.GameOrderAttackTransfer.Create(
                rec.Player, rec.From, rec.To, rec.AttackTransfer,
                false, WL.Armies.Create(rec.Armies or 0, units), rec.AttackTeammates or false)
        end
        return nil
    end)
end

-- Clears the replay that was just used, and stores a new one if the card was played.
function StoreReplay(played)
    local data = Mod.PrivateGameData or {}
    local pub = Mod.PublicGameData or {}
    if played then
        local orders = {}
        for _, rec in ipairs(RewindOrderLog) do
            if rec.Type == 'GameOrderDeploy' or rec.Type == 'GameOrderAttackTransfer' then
                table.insert(orders, rec)
            end
        end
        data.Replay = { Orders = orders, PlayedBy = RewindPlayers }
        pub.ReplayLock = { PlayedBy = RewindPlayers }
    else
        data.Replay = nil
        pub.ReplayLock = nil
    end
    Mod.PrivateGameData = data
    Mod.PublicGameData = pub
end


-- True if this player played the card on the turn the replay was stored.
function PlayedCard(replay, playerID)
    for _, id in pairs(replay.PlayedBy or {}) do
        if tostring(id) == tostring(playerID) then return true end
    end
    return false
end

---------------------------------------------------------------------- helpers

-- Copies everything we need into plain Lua tables so later changes
-- to the live standing can't affect the snapshot.
function TakeSnapshot(standing)
    local snap = { Territories = {}, Cards = {} }

    for id, t in pairs(standing.Territories) do
        local units = {}
        for _, unit in pairs(t.NumArmies.SpecialUnits) do
            units[tostring(unit.ID)] = unit
        end
        local structures = nil
        if t.Structures ~= nil then
            structures = {}
            for k, v in pairs(t.Structures) do structures[k] = v end
        end
        snap.Territories[id] = {
            Owner = t.OwnerPlayerID,
            Armies = t.NumArmies.NumArmies,
            Units = units,
            Structures = structures,
        }
    end

    for pid, pc in pairs(standing.Cards) do
        local pieces = {}
        for cardID, n in pairs(pc.Pieces) do pieces[cardID] = n end
        local whole = {}
        for _, inst in pairs(pc.WholeCards) do
            local info = { CardID = inst.CardID }
            if inst.CardID == WL.CardID.Reinforcement then info.Armies = inst.Armies end
            whole[tostring(inst.ID)] = info
        end
        snap.Cards[pid] = { Pieces = pieces, Whole = whole }
    end

    return snap
end

-- Builds a fresh card instance (new ID) for a card the player lost this turn.
function MakeInstance(info)
    if info.CardID == WL.CardID.Reinforcement and info.Armies ~= nil then
        return WL.ReinforcementCardInstance.Create(info.Armies)
    end
    return WL.NoParameterCardInstance.Create(info.CardID)
end

-- Turns a structures table (or nil) into a comparable string.
function StructuresKey(structures)
    if structures == nil then return "" end
    local keys = {}
    for k, v in pairs(structures) do
        if v ~= 0 then table.insert(keys, tostring(k) .. "=" .. tostring(v)) end
    end
    table.sort(keys)
    return table.concat(keys, ",")
end

-- Reads a field safely: proxy objects can error on fields a given order type lacks.
function Try(f)
    return f()
end

-- Turns an order into a plain table (safe to store in game data).
function DescribeOrder(order)
    local rec = {
        Type = order.proxyType,
        Player = Try(function() return order.PlayerID end),
    }
    if order.proxyType == 'GameOrderAttackTransfer' then
        rec.From = Try(function() return order.From end)
        rec.To = Try(function() return order.To end)
        rec.Armies = Try(function() return order.NumArmies.NumArmies end)
        rec.AttackTransfer = Try(function() return order.AttackTransfer end)
        rec.AttackTeammates = Try(function() return order.AttackTeammates end)
        local units = {}
        Try(function()
            for _, unit in pairs(order.NumArmies.SpecialUnits) do
                table.insert(units, tostring(unit.ID))
            end
        end)
        rec.Units = units
    elseif order.proxyType == 'GameOrderDeploy' then
        rec.To = Try(function() return order.DeployOn end)
        rec.Armies = Try(function() return order.NumArmies end)
    elseif order.proxyType == OUR_CARD_TYPE then
        rec.CardID = Try(function() return order.CustomCardID end)
    end
    return rec
end

-- Stores this turn's order log. Public if the game creator chose to show it
-- to everyone, otherwise server-side only.
function SaveOrderLog(game)
    local turn = Try(function() return game.Game.NumberOfTurns end)
    local entry = { Turn = turn, PlayedBy = RewindPlayer, Orders = RewindOrderLog }

    if Mod.Settings ~= nil and Mod.Settings.ShowSavedOrders == false then
        local data = Mod.PrivateGameData or {}
        data.SavedOrders = data.SavedOrders or {}
        table.insert(data.SavedOrders, entry)
        Mod.PrivateGameData = data
    else
        local data = Mod.PublicGameData or {}
        data.SavedOrders = data.SavedOrders or {}
        table.insert(data.SavedOrders, entry)
        Mod.PublicGameData = data
    end
end