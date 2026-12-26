require('consolelog')
require('longtexts')

-- Rewind Turn mod: if the card is played, undo everything this turn and replay it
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
