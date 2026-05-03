-- ============================================================================
-- VG_HVT_Extraction.lua  -  Dynamic Special Forces Extraction System
-- ============================================================================
-- Version: 1.0.0
--
-- Load AFTER: mist, MOOSE, CTLD_dyn2VG.lua, VG_Economy.lua (optional)
--
-- WHAT IT DOES:
--   - Picks a RANDOM HVT zone from your configured zones
--   - Spawns ONE small SF group there (CTLD-extractable)
--   - Pops GREEN SMOKE at the spawn point
--   - Sends a message to BLUE with the zone name + coordinates
--   - Monitors the group: once extracted (picked up) or KIA, waits
--     a configurable delay then spawns the NEXT group at a new random zone
--   - Only ONE group is ever active at a time
--   - Awards economy credits on successful extraction (if VG_Economy loaded)
--
-- IMPORTANT: Remove or disable your individual HVT triggers in the mission
-- editor. This script replaces them.
-- ============================================================================

HVT = HVT or {}

-- ============================================================================
-- CONFIGURATION
-- ============================================================================

-- All your HVT trigger zone names (must match zones in the mission editor)
HVT.ZoneNames = {
    "HVT 1", "HVT 2", "HVT 3", "HVT 4", "HVT 5",
    "HVT 6", "HVT 7", "HVT 8", "HVT 9", "HVT 10",
    "HVT 11", "HVT 12", "HVT 13", "HVT 14", "HVT 15",
    "HVT 16", "HVT 17", "HVT 18", "HVT 19", "HVT 20",
    "HVT 21", "HVT 22", "HVT 23", "HVT 24", "HVT 25",
    "HVT 26", "HVT 27", "HVT 28", "HVT 29", "HVT 30",
    "HVT 31", "HVT 32", "HVT 33", "HVT 34", "HVT 35",
    "HVT 36", "HVT 37", "HVT 38", "HVT 39", "HVT 40",
}

-- Infantry composition for the SF group (ciribob CTLD format)
-- Keep it small - this is a special forces recon team behind enemy lines
HVT.GroupComposition = { inf = 3, mg = 1, }

-- How long (seconds) after extraction/KIA before next group spawns
HVT.RespawnDelay = 300  -- 5 minutes

-- How long (seconds) after mission start before the first group spawns
HVT.InitialDelay = 60  -- 1 minute

-- Search radius for the spawned group (0 = stay in place and wait)
HVT.SearchRadius = 0

-- Smoke color on spawn: "green", "red", "white", "orange", "blue"
HVT.SmokeColor = trigger.smokeColor.Green  -- green smoke

-- Re-smoke interval: pop smoke again every N seconds so pilots can find them
HVT.ResmokeInterval = 300  -- every 5 minutes

-- Credit reward for successful extraction (requires VG_Economy)
HVT.ExtractionReward = 100

-- Credit reward name
HVT.RewardReason = "SF extraction"

-- How close a heli must be to count as "extracted" (meters)
-- (CTLD handles the actual pickup; we just detect when the group disappears)
HVT.ExtractionCheckInterval = 15  -- seconds between alive-checks

-- Message display time
HVT.MessageDuration = 25

-- ============================================================================
-- INTERNAL STATE
-- ============================================================================

HVT._activeGroupName = nil      -- DCS group name of the currently spawned SF team
HVT._activeZoneName  = nil      -- which HVT zone they're at
HVT._activePoint     = nil      -- Vec3 of spawn point (for re-smoking)
HVT._isActive        = false    -- is a group currently in the field
HVT._extracted       = false    -- was the group picked up (vs KIA)
HVT._unitCount       = 0        -- how many operators spawned
HVT._deadCount       = 0        -- how many confirmed KIA via death events
HVT._usedZones       = {}       -- zones used recently (avoid repeats)
HVT._smokeScheduleId = nil      -- mist schedule ID for re-smoking
HVT._initialized     = false
HVT._totalExtractions = 0
HVT._totalKIA         = 0
HVT._deadUnits        = {}       -- unit names already counted as KIA this cycle

-- ============================================================================
-- CORE LOGIC
-- ============================================================================

function HVT.init()
    if HVT._initialized then return end
    HVT._initialized = true

    env.info("VG_HVT: Initializing SF extraction system with " ..
        #HVT.ZoneNames .. " HVT zones.")

    -- Validate zones exist
    local validCount = 0
    for _, zName in ipairs(HVT.ZoneNames) do
        local zone = trigger.misc.getZone(zName)
        if zone then
            validCount = validCount + 1
        else
            env.warning("VG_HVT: Zone '" .. zName .. "' not found in mission!")
        end
    end
    env.info("VG_HVT: " .. validCount .. " of " .. #HVT.ZoneNames .. " zones validated.")

    -- Register CTLD extraction callback and death event handler
    HVT._hookCTLDExtract()
    HVT._hookDeathEvents()

    -- Schedule first spawn
    mist.scheduleFunction(HVT.spawnNext, {}, timer.getTime() + HVT.InitialDelay)

    trigger.action.outTextForCoalition(coalition.side.BLUE,
        "=== SPECIAL FORCES EXTRACTION ===\n" ..
        "SF recon teams will be deployed behind enemy lines.\n" ..
        "Watch for GREEN SMOKE and extraction requests.\n" ..
        "Only ONE team in the field at a time.\n" ..
        "First team deploying in " .. math.floor(HVT.InitialDelay/60) .. " minutes.",
        HVT.MessageDuration)
end

--- Pick a random zone, avoiding recent repeats
function HVT.pickRandomZone()
    -- Build list of zones not recently used
    local available = {}
    for _, zName in ipairs(HVT.ZoneNames) do
        if not HVT._usedZones[zName] then
            local zone = trigger.misc.getZone(zName)
            if zone then
                table.insert(available, zName)
            end
        end
    end

    -- If all zones used, reset the history
    if #available == 0 then
        HVT._usedZones = {}
        for _, zName in ipairs(HVT.ZoneNames) do
            local zone = trigger.misc.getZone(zName)
            if zone then
                table.insert(available, zName)
            end
        end
    end

    if #available == 0 then
        env.error("VG_HVT: No valid HVT zones available!")
        return nil
    end

    local idx = math.random(1, #available)
    return available[idx]
end

--- Spawn the next SF group
function HVT.spawnNext()
    -- Safety: don't spawn if one is already active
    if HVT._isActive then
        env.info("VG_HVT: spawnNext called but a group is already active. Skipping.")
        return
    end

    local zoneName = HVT.pickRandomZone()
    if not zoneName then return end

    local zone = trigger.misc.getZone(zoneName)
    if not zone then return end

    -- Mark zone as recently used
    HVT._usedZones[zoneName] = true

    -- Get spawn position
    local pos2 = { x = zone.point.x, y = zone.point.z }
    local alt = land.getHeight(pos2)
    local pos3 = { x = pos2.x, y = alt, z = pos2.y }

    -- Use CTLD's own spawn function so the group is automatically extractable
    local _country = 2  -- USA
    local _side = 2     -- BLUE
    local _groupDetails = ctld.generateTroopTypes(_side, HVT.GroupComposition, _country)
    local _spawnedGroup = ctld.spawnDroppedGroup(pos3, _groupDetails, false, HVT.SearchRadius)

    if not _spawnedGroup then
        env.error("VG_HVT: Failed to spawn group at " .. zoneName)
        -- Retry after a short delay
        mist.scheduleFunction(HVT.spawnNext, {}, timer.getTime() + 30)
        return
    end

    local groupName = _spawnedGroup:getName()

    -- Register with CTLD as extractable (blue dropped troops)
    table.insert(ctld.droppedTroopsBLUE, groupName)

    -- Count actual spawned units
    local unitCount = 0
    local units = _spawnedGroup:getUnits()
    if units then unitCount = #units end

    -- Store state
    HVT._activeGroupName = groupName
    HVT._activeZoneName  = zoneName
    HVT._activePoint     = pos3
    HVT._isActive        = true
    HVT._extracted       = false
    HVT._unitCount       = unitCount
    HVT._deadCount       = 0
    HVT._deadUnits       = {}

    env.info("VG_HVT: SF team '" .. groupName .. "' (" .. unitCount .. " operators) spawned at " .. zoneName)

    -- Pop green smoke
    HVT._popSmoke(pos3)

    -- Schedule periodic re-smoking
    if HVT._smokeScheduleId then
        mist.removeFunction(HVT._smokeScheduleId)
    end
    HVT._smokeScheduleId = mist.scheduleFunction(function()
        if HVT._isActive and HVT._activePoint then
            HVT._popSmoke(HVT._activePoint)
        end
    end, {}, timer.getTime() + HVT.ResmokeInterval, HVT.ResmokeInterval)

    -- Build location string for the message
    local lat, lon = coord.LOtoLL(pos3)
    local latStr = string.format("%02d°%05.2f'%s",
        math.floor(math.abs(lat)),
        (math.abs(lat) - math.floor(math.abs(lat))) * 60,
        lat >= 0 and "N" or "S")
    local lonStr = string.format("%03d°%05.2f'%s",
        math.floor(math.abs(lon)),
        (math.abs(lon) - math.floor(math.abs(lon))) * 60,
        lon >= 0 and "E" or "W")

    -- Send extraction message to BLUE
    local msg = string.format(
        "==================================\n" ..
        "  SPECIAL FORCES EXTRACTION REQUEST\n" ..
        "==================================\n\n" ..
        "A Special Forces recon team is requesting\n" ..
        "immediate extraction!\n\n" ..
        "  Location: %s\n" ..
        "  Coordinates: %s  %s\n" ..
        "  Team size: %d operators\n\n" ..
        "GREEN SMOKE marks their position.\n" ..
        "Any available rotary-wing asset, proceed\n" ..
        "to the AO for pickup.\n" ..
        "==================================",
        zoneName, latStr, lonStr,
        (HVT.GroupComposition.inf or 0) +
        (HVT.GroupComposition.mg or 0) +
        (HVT.GroupComposition.at or 0) +
        (HVT.GroupComposition.aa or 0) +
        (HVT.GroupComposition.mortar or 0) +
        (HVT.GroupComposition.jtac or 0))

    trigger.action.outTextForCoalition(coalition.side.BLUE, msg, HVT.MessageDuration)

    -- Also play a sound if available
    pcall(function()
        trigger.action.outSoundForCoalition(coalition.side.BLUE, "CSAR.ogg")
    end)
end

--- Pop green smoke at a position
function HVT._popSmoke(pos3)
    -- Offset smoke slightly so it's visible (not underground)
    local smokePos = { x = pos3.x, y = pos3.y + 1, z = pos3.z }
    trigger.action.smoke(smokePos, HVT.SmokeColor)
end

-- ============================================================================
-- CTLD CALLBACK HOOK (positive extraction detection)
-- ============================================================================
-- CTLD's extractTroops "removes" groups from droppedTroopsBLUE using
-- hash-style nil (table[name]=nil) but entries are added with table.insert
-- (numeric indices), so the name is never actually removed from the array.
-- Instead we use CTLD's built-in callback system which fires reliably.
-- ============================================================================

function HVT._hookCTLDExtract()
    if not ctld then return end

    if ctld.addCallback then
        ctld.addCallback(function(_cbArgs)
            if _cbArgs.action == "extract_troops"
                and HVT._isActive
                and not HVT._extracted then

                local extractedGroup = _cbArgs.extracted and _cbArgs.extracted.group
                if extractedGroup then
                    local gName = extractedGroup:getName()
                    if gName == HVT._activeGroupName then
                        HVT._extracted = true

                        local pilotName = nil
                        if _cbArgs.unit then
                            pcall(function()
                                pilotName = _cbArgs.unit:getPlayerName()
                            end)
                        end

                        env.info("VG_HVT: CTLD callback confirmed extraction of " .. gName)
                        HVT._onExtracted(pilotName)
                    end
                end
            end
        end)
        env.info("VG_HVT: Registered CTLD extraction callback.")
    else
        -- Fallback: if addCallback doesn't exist, poll group existence
        env.warning("VG_HVT: ctld.addCallback not found, using fallback polling.")
        HVT._startFallbackPolling()
    end
end

--- Fallback polling in case ctld.addCallback is unavailable.
--- If the group is gone from the world but not all operators died, it was extracted.
function HVT._startFallbackPolling()
    mist.scheduleFunction(function()
        if not HVT._isActive or HVT._extracted or not HVT._activeGroupName then return end
        local group = Group.getByName(HVT._activeGroupName)
        local alive = false
        if group then
            local units = group:getUnits()
            if units then
                for _, u in ipairs(units) do
                    if u and u:isExist() and u:getLife() > 0 then
                        alive = true
                        break
                    end
                end
            end
        end
        if not alive and HVT._deadCount < HVT._unitCount then
            HVT._extracted = true
            env.info("VG_HVT: Fallback polling detected extraction of " .. tostring(HVT._activeGroupName))
            HVT._onExtracted(nil)
        end
    end, {}, timer.getTime() + 30, 5)
end

-- ============================================================================
-- DEATH EVENT HOOK (positive KIA detection)
-- ============================================================================

function HVT._hookDeathEvents()
    local handler = {}

    function handler:onEvent(event)
        if not HVT._isActive or not HVT._activeGroupName then return end
        if HVT._extracted then return end

        if event.id == world.event.S_EVENT_UNIT_LOST
            or event.id == world.event.S_EVENT_DEAD
            or event.id == world.event.S_EVENT_CRASH then

            local unit = event.initiator
            if not unit then return end

            local unitGroup = nil
            if unit.getGroup then
                local ok, group = pcall(function()
                    return unit:getGroup()
                end)
                if ok then
                    unitGroup = group
                end
            end
            if unitGroup then
                local gName = unitGroup:getName()
                if gName == HVT._activeGroupName then
                    local unitName = nil
                    if unit.getName then
                        pcall(function()
                            unitName = unit:getName()
                        end)
                    end
                    if unitName and HVT._deadUnits[unitName] then return end
                    if unitName then HVT._deadUnits[unitName] = true end

                    HVT._deadCount = HVT._deadCount + 1
                    env.info("VG_HVT: SF operator KIA (" .. HVT._deadCount .. "/" .. HVT._unitCount .. ")")

                    if HVT._deadCount >= HVT._unitCount then
                        env.info("VG_HVT: All SF operators confirmed KIA.")
                        HVT._onGroupKIA()
                    end
                end
            end
        end
    end

    world.addEventHandler(handler)
    env.info("VG_HVT: Death event handler installed.")
end

-- ============================================================================
-- OUTCOME HANDLERS
-- ============================================================================

--- Called when the SF team is successfully extracted
function HVT._onExtracted(pilotName)
    if not HVT._activeZoneName then return end

    HVT._isActive = false
    HVT._totalExtractions = HVT._totalExtractions + 1

    trigger.action.outTextForCoalition(coalition.side.BLUE, string.format(
        "=== SF TEAM EXTRACTED ===\n" ..
        "Special Forces team successfully extracted from %s!\n%s" ..
        "Outstanding work. Total extractions: %d\n" ..
        "Next team deploying in %d minutes.",
        HVT._activeZoneName,
        pilotName and ("Extracted by: " .. pilotName .. "\n") or "",
        HVT._totalExtractions,
        math.floor(HVT.RespawnDelay / 60)),
        HVT.MessageDuration)

    -- Award credits
    if VGEcon and VGEcon.credit then
        VGEcon.credit(2, HVT.ExtractionReward, pilotName, HVT.RewardReason)
        trigger.action.outTextForCoalition(coalition.side.BLUE, string.format(
            "+%d credits awarded for SF extraction!%s",
            HVT.ExtractionReward,
            pilotName and (" (" .. pilotName .. ")") or ""), 10)
    end

    HVT._cleanup()
    mist.scheduleFunction(HVT.spawnNext, {}, timer.getTime() + HVT.RespawnDelay)
end

--- Called when the SF team is killed
function HVT._onGroupKIA()
    if not HVT._activeZoneName then return end
    if HVT._extracted then return end

    HVT._isActive = false
    HVT._totalKIA = HVT._totalKIA + 1

    trigger.action.outTextForCoalition(coalition.side.BLUE, string.format(
        "=== SF TEAM LOST ===\n" ..
        "We've lost contact with the SF team at %s.\n" ..
        "All operators KIA. Total losses: %d\n" ..
        "A new team will deploy in %d minutes.",
        HVT._activeZoneName,
        HVT._totalKIA,
        math.floor(HVT.RespawnDelay / 60)),
        HVT.MessageDuration)

    -- Remove from CTLD dropped list if still there
    if ctld.droppedTroopsBLUE then
        for i = #ctld.droppedTroopsBLUE, 1, -1 do
            if ctld.droppedTroopsBLUE[i] == HVT._activeGroupName then
                table.remove(ctld.droppedTroopsBLUE, i)
            end
        end
    end

    HVT._cleanup()
    mist.scheduleFunction(HVT.spawnNext, {}, timer.getTime() + HVT.RespawnDelay)
end

--- Clean up state between spawns
function HVT._cleanup()
    -- Stop re-smoking
    if HVT._smokeScheduleId then
        mist.removeFunction(HVT._smokeScheduleId)
        HVT._smokeScheduleId = nil
    end

    HVT._activeGroupName = nil
    HVT._activeZoneName  = nil
    HVT._activePoint     = nil
    HVT._extracted       = false
    HVT._unitCount       = 0
    HVT._deadCount       = 0
    HVT._deadUnits       = {}
end

-- ============================================================================
-- F10 MENU
-- ============================================================================

mist.scheduleFunction(function()
    local menu = MENU_COALITION:New(coalition.side.BLUE, "SF Extraction")

    MENU_COALITION_COMMAND:New(coalition.side.BLUE, "Where is the SF team?", menu, function()
        if not HVT._isActive then
            trigger.action.outTextForCoalition(coalition.side.BLUE,
                "No SF team currently deployed. Stand by for next insertion.", 10)
            return
        end

        -- Re-smoke their position
        if HVT._activePoint then
            HVT._popSmoke(HVT._activePoint)
        end

        local pos3 = HVT._activePoint
        if pos3 then
            local lat, lon = coord.LOtoLL(pos3)
            local latStr = string.format("%02d°%05.2f'%s",
                math.floor(math.abs(lat)),
                (math.abs(lat) - math.floor(math.abs(lat))) * 60,
                lat >= 0 and "N" or "S")
            local lonStr = string.format("%03d°%05.2f'%s",
                math.floor(math.abs(lon)),
                (math.abs(lon) - math.floor(math.abs(lon))) * 60,
                lon >= 0 and "E" or "W")

            trigger.action.outTextForCoalition(coalition.side.BLUE, string.format(
                "SF TEAM LOCATION:\n" ..
                "  Zone: %s\n" ..
                "  Coords: %s  %s\n" ..
                "  GREEN SMOKE refreshed.\n" ..
                "  Stats: %d extracted / %d KIA",
                HVT._activeZoneName, latStr, lonStr,
                HVT._totalExtractions, HVT._totalKIA), 20)
        end
    end)

    MENU_COALITION_COMMAND:New(coalition.side.BLUE, "Extraction Stats", menu, function()
        trigger.action.outTextForCoalition(coalition.side.BLUE, string.format(
            "=== SF EXTRACTION STATS ===\n" ..
            "Teams extracted: %d\n" ..
            "Teams lost (KIA): %d\n" ..
            "Currently active: %s\n" ..
            "Current zone: %s",
            HVT._totalExtractions,
            HVT._totalKIA,
            HVT._isActive and "YES" or "NO",
            HVT._activeZoneName or "None"), 15)
    end)

end, {}, timer.getTime() + 10)

-- ============================================================================
-- INITIALIZE
-- ============================================================================

mist.scheduleFunction(HVT.init, {}, timer.getTime() + 15)

env.info("VG_HVT_Extraction.lua loaded. Will initialize in 15 seconds.")
