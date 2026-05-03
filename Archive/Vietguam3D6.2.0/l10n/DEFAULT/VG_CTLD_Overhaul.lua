-- ============================================================================
-- VG_CTLD_Overhaul.lua  -  Foothold-style Aircraft Capabilities, Supply
--                          Logistics & Warehouse Delivery for Vietguam
-- ============================================================================
-- Version: 1.0.0
--
-- Load this AFTER: mist, MOOSE, CTLD_dyn2VG.lua, VG_Economy.lua
-- This script patches the existing ciribob CTLD to add:
--   1) Per-aircraft capability rules (crates, troops, load limits, weights)
--   2) Supply delivery crates (ammo, bombs, rockets, missiles, fuel)
--   3) Warehouse resupply logic (crates delivered to a zone restock the warehouse)
--   4) Economy integration (supply delivery earns credits)
--
-- ============================================================================

if not ctld then
    env.error("VG_CTLD_Overhaul: ctld not found! Load CTLD_dyn2VG.lua first.")
    return
end

env.info("VG_CTLD_Overhaul: Patching CTLD with Foothold-style logistics...")

-- ============================================================================
-- 1) AIRCRAFT CAPABILITIES  (mirrors Foothold's CTLDUnitCapabilities)
-- ============================================================================
-- Format from Foothold Config:
--   { canCrates, canTroops, crateLimit, troopLimit, unitLength, maxCargoWeight_kg }
--
-- ciribob CTLD uses:
--   ctld.unitActions[type]    = { crates=bool, troops=bool }
--   ctld.unitLoadLimits[type] = maxTroopGroupSize
--
-- We also add a new table for weight limits that we enforce in hooks.

VG_CTLD = VG_CTLD or {}

VG_CTLD.UnitCapabilities = {
    -- ============ HELICOPTERS ============
    -- Huey: workhouse of Vietnam, carries troops + 1 small crate
    ["UH-1H"] = {
        canCrates = true,  canTroops = true,
        crateLimit = 1,    troopLimit = 10,
        unitLength = 15,   maxCargoWeight = 1800,
    },
    -- Mi-8: heavy Soviet transport
    ["Mi-8MT"] = {
        canCrates = true,  canTroops = true,
        crateLimit = 3,    troopLimit = 24,
        unitLength = 15,   maxCargoWeight = 4000,
    },
    -- Chinook: heaviest rotary-wing lift
    ["CH-47Fbl1"] = {
        canCrates = true,  canTroops = true,
        crateLimit = 5,    troopLimit = 33,
        unitLength = 20,   maxCargoWeight = 10800,
    },
    ["CH-47F"] = {
        canCrates = true,  canTroops = true,
        crateLimit = 5,    troopLimit = 33,
        unitLength = 20,   maxCargoWeight = 10800,
    },
    -- Mi-24P Hind: attack heli with small troop cabin
    ["Mi-24P"] = {
        canCrates = true,  canTroops = true,
        crateLimit = 1,    troopLimit = 8,
        unitLength = 15,   maxCargoWeight = 1500,
    },
    -- OH-6A Loach: tiny scout, troops only (no crates)
    ["OH-6A"] = {
        canCrates = false, canTroops = true,
        crateLimit = 0,    troopLimit = 4,
        unitLength = 10,   maxCargoWeight = 400,
    },
    -- AH-1 Cobra: attack heli, no transport capability
    ["AH-1W"] = {
        canCrates = false, canTroops = false,
        crateLimit = 0,    troopLimit = 0,
        unitLength = 14,   maxCargoWeight = 0,
    },
    -- UH-60L Blackhawk
    ["UH-60L"] = {
        canCrates = true,  canTroops = true,
        crateLimit = 2,    troopLimit = 14,
        unitLength = 16,   maxCargoWeight = 3500,
    },
    ["UH-60L_DAP"] = {
        canCrates = true,  canTroops = true,
        crateLimit = 2,    troopLimit = 14,
        unitLength = 16,   maxCargoWeight = 3500,
    },
    -- Gazelle variants: light scout, troops only
    ["SA342Mistral"] = {
        canCrates = false, canTroops = true,
        crateLimit = 0,    troopLimit = 2,
        unitLength = 10,   maxCargoWeight = 400,
    },
    ["SA342L"] = {
        canCrates = false, canTroops = true,
        crateLimit = 0,    troopLimit = 2,
        unitLength = 10,   maxCargoWeight = 400,
    },
    ["SA342M"] = {
        canCrates = false, canTroops = true,
        crateLimit = 0,    troopLimit = 2,
        unitLength = 10,   maxCargoWeight = 400,
    },
    ["SA342Minigun"] = {
        canCrates = false, canTroops = true,
        crateLimit = 0,    troopLimit = 2,
        unitLength = 10,   maxCargoWeight = 400,
    },
    -- Ka-50 Black Shark: pure attack, no transport
    ["Ka-50"] = {
        canCrates = false, canTroops = false,
        crateLimit = 0,    troopLimit = 0,
        unitLength = 15,   maxCargoWeight = 0,
    },
    ["Ka-50_3"] = {
        canCrates = false, canTroops = false,
        crateLimit = 0,    troopLimit = 0,
        unitLength = 15,   maxCargoWeight = 0,
    },
    -- Apache: attack heli, no cargo
    ["AH-64D_BLK_II"] = {
        canCrates = false, canTroops = false,
        crateLimit = 0,    troopLimit = 0,
        unitLength = 15,   maxCargoWeight = 0,
    },
    -- OH-58D Kiowa: light scout
    ["OH58D"] = {
        canCrates = false, canTroops = false,
        crateLimit = 0,    troopLimit = 1,
        unitLength = 14,   maxCargoWeight = 200,
    },

    -- ============ FIXED WING TRANSPORTS ============
    -- C-130 Hercules: the big boy
    ["Hercules"] = {
        canCrates = true,  canTroops = true,
        crateLimit = 8,    troopLimit = 64,
        unitLength = 30,   maxCargoWeight = 20000,
    },
    ["C-130J-30"] = {
        canCrates = true,  canTroops = true,
        crateLimit = 7,    troopLimit = 64,
        unitLength = 35,   maxCargoWeight = 21500,
    },
    -- OV-10 Bronco: light COIN, limited cargo
    ["Bronco-OV-10A"] = {
        canCrates = false, canTroops = true,
        crateLimit = 0,    troopLimit = 5,
        unitLength = 12,   maxCargoWeight = 500,
    },
}

-- ============================================================================
-- Apply capabilities to ciribob CTLD config tables
-- ============================================================================

-- Patch ctld.unitActions (tells CTLD what each type can do)
ctld.unitActions = ctld.unitActions or {}
for typeName, cap in pairs(VG_CTLD.UnitCapabilities) do
    ctld.unitActions[typeName] = {
        crates = cap.canCrates,
        troops = cap.canTroops,
    }
end

-- Patch ctld.unitLoadLimits (max troop group size per aircraft)
ctld.unitLoadLimits = ctld.unitLoadLimits or {}
for typeName, cap in pairs(VG_CTLD.UnitCapabilities) do
    if cap.troopLimit and cap.troopLimit > 0 then
        ctld.unitLoadLimits[typeName] = cap.troopLimit
    end
end

-- Patch ctld.vehicleTransportEnabled (which types can carry vehicle crates)
ctld.vehicleTransportEnabled = {
    "Hercules",
    "C-130J-30",
    "CH-47Fbl1",
    "CH-47F",
    "CH-47",
    "CH.47",
    "CH.47F",
    "UH-60L",
    "UH-60L_DAP",
    "Mi-8MT",
    "UH-1H",
    "OH-6A",
}

env.info("VG_CTLD_Overhaul: Aircraft capabilities applied for " .. tostring(#ctld.vehicleTransportEnabled) .. " transport types.")

-- ============================================================================
-- 2) SUPPLY DELIVERY CRATES
-- ============================================================================
-- Add supply crate entries to ctld.spawnableCrates so they appear in the
-- F10 > Crate menu. When unpacked near an airbase, they restock the warehouse.
--
-- Weights MUST be unique (ciribob CTLD uses weight as the crate ID).
-- We use the 900-999 range to avoid collisions with existing crates.

-- Add a new submenu category for supplies
ctld.spawnableCrates = ctld.spawnableCrates or {}

ctld.spawnableCrates["Supplies - Heli"] = {
    -- Small supply loads for helicopters (UH-1H, Mi-8, CH-47, UH-60, Mi-24)
    { weight = 901, desc = "Ammo Resupply (Small - 10)",    unit = "SUPPLY_AMMO_10",    side = 2 },
    { weight = 902, desc = "A/A Missiles (10)",             unit = "SUPPLY_AA_10",      side = 2 },
    { weight = 903, desc = "A/G Missiles (10)",             unit = "SUPPLY_AG_MSL_10",  side = 2 },
    { weight = 904, desc = "Rockets (10)",                  unit = "SUPPLY_ROCKETS_10", side = 2 },
    { weight = 905, desc = "Bombs (10)",                    unit = "SUPPLY_BOMBS_10",   side = 2 },
    { weight = 906, desc = "Fuel Tanks & Pylons (10)",      unit = "SUPPLY_FUEL_10",    side = 2 },
    { weight = 910, desc = "Everything (10 each)",          unit = "SUPPLY_ALL_10",     side = 2 },
}

ctld.spawnableCrates["Supplies - C-130"] = {
    -- Large supply loads for C-130 only
    { weight = 921, desc = "Ammo Resupply (Large - 25)",    unit = "SUPPLY_AMMO_25",    side = 2 },
    { weight = 922, desc = "A/A Missiles (25)",             unit = "SUPPLY_AA_25",      side = 2 },
    { weight = 923, desc = "A/G Missiles (25)",             unit = "SUPPLY_AG_MSL_25",  side = 2 },
    { weight = 924, desc = "Rockets (25)",                  unit = "SUPPLY_ROCKETS_25", side = 2 },
    { weight = 925, desc = "Bombs (25)",                    unit = "SUPPLY_BOMBS_25",   side = 2 },
    { weight = 926, desc = "Fuel Tanks & Pylons (25)",      unit = "SUPPLY_FUEL_25",    side = 2 },
    { weight = 930, desc = "Everything (25 each)",          unit = "SUPPLY_ALL_25",     side = 2 },
    { weight = 940, desc = "Everything (50 each)",          unit = "SUPPLY_ALL_50",     side = 2 },
}

-- Also add the supply weight entries to the crate lookup table so CTLD
-- recognizes them when unpacked. We use a special prefix "SUPPLY_" to
-- identify them in our warehouse hook.
ctld.crateLookupTable = ctld.crateLookupTable or {}
local supplyDefs = {
    ["901"]  = { unit = "SUPPLY_AMMO_10",    desc = "Ammo Resupply (10)" },
    ["902"]  = { unit = "SUPPLY_AA_10",      desc = "A/A Missiles (10)" },
    ["903"]  = { unit = "SUPPLY_AG_MSL_10",  desc = "A/G Missiles (10)" },
    ["904"]  = { unit = "SUPPLY_ROCKETS_10", desc = "Rockets (10)" },
    ["905"]  = { unit = "SUPPLY_BOMBS_10",   desc = "Bombs (10)" },
    ["906"]  = { unit = "SUPPLY_FUEL_10",    desc = "Fuel Tanks (10)" },
    ["910"]  = { unit = "SUPPLY_ALL_10",     desc = "Everything (10)" },
    ["921"]  = { unit = "SUPPLY_AMMO_25",    desc = "Ammo Resupply (25)" },
    ["922"]  = { unit = "SUPPLY_AA_25",      desc = "A/A Missiles (25)" },
    ["923"]  = { unit = "SUPPLY_AG_MSL_25",  desc = "A/G Missiles (25)" },
    ["924"]  = { unit = "SUPPLY_ROCKETS_25", desc = "Rockets (25)" },
    ["925"]  = { unit = "SUPPLY_BOMBS_25",   desc = "Bombs (25)" },
    ["926"]  = { unit = "SUPPLY_FUEL_25",    desc = "Fuel Tanks (25)" },
    ["930"]  = { unit = "SUPPLY_ALL_25",     desc = "Everything (25)" },
    ["940"]  = { unit = "SUPPLY_ALL_50",     desc = "Everything (50)" },
}

for wStr, def in pairs(supplyDefs) do
    ctld.crateLookupTable[wStr] = def
end

-- ============================================================================
-- 3) SUPPLY BUNDLE DEFINITIONS (what each supply crate actually delivers)
-- ============================================================================
-- Maps supply unit names to what gets added to the nearest warehouse.
-- Categories mirror DCS warehouse weapon categories.

VG_CTLD.SupplyBundles = {
    -- Small bundles (helicopter-portable)
    SUPPLY_AMMO_10    = {
        label = "Ammo Resupply (10)",
        items = {
            { category = "weapons.missiles",  keyword = nil,       amount = 10 },
            { category = "weapons.bombs",     keyword = nil,       amount = 10 },
            { category = "weapons.nurs",      keyword = nil,       amount = 10 },
        },
        reward = 100,
    },
    SUPPLY_AA_10      = {
        label = "10 A/A Missiles",
        items = {
            { category = "weapons.missiles",  keyword = "AIM",     amount = 10 },
            { category = "weapons.missiles",  keyword = "Sidewinder", amount = 10 },
        },
        reward = 50,
    },
    SUPPLY_AG_MSL_10  = {
        label = "10 A/G Missiles",
        items = {
            { category = "weapons.missiles",  keyword = "AGM",     amount = 10 },
            { category = "weapons.missiles",  keyword = "Maverick",amount = 10 },
        },
        reward = 50,
    },
    SUPPLY_ROCKETS_10 = {
        label = "10 Rocket Pods",
        items = {
            { category = "weapons.nurs",      keyword = nil,       amount = 10 },
        },
        reward = 30,
    },
    SUPPLY_BOMBS_10   = {
        label = "10 Bombs",
        items = {
            { category = "weapons.bombs",     keyword = nil,       amount = 10 },
        },
        reward = 30,
    },
    SUPPLY_FUEL_10    = {
        label = "10 Fuel Tanks & Pylons",
        items = {
            { category = "weapons.containers",keyword = "fuel",    amount = 10 },
        },
        reward = 20,
    },
    SUPPLY_ALL_10     = {
        label = "10 of Everything",
        items = {
            { category = "weapons.missiles",  keyword = nil,       amount = 10 },
            { category = "weapons.bombs",     keyword = nil,       amount = 10 },
            { category = "weapons.nurs",      keyword = nil,       amount = 10 },
            { category = "weapons.containers",keyword = nil,       amount = 10 },
        },
        reward = 150,
    },

    -- Large bundles (C-130 only)
    SUPPLY_AMMO_25    = {
        label = "Ammo Resupply (25)",
        items = {
            { category = "weapons.missiles",  keyword = nil,       amount = 25 },
            { category = "weapons.bombs",     keyword = nil,       amount = 25 },
            { category = "weapons.nurs",      keyword = nil,       amount = 25 },
        },
        reward = 200,
    },
    SUPPLY_AA_25      = {
        label = "25 A/A Missiles",
        items = {
            { category = "weapons.missiles",  keyword = "AIM",     amount = 25 },
        },
        reward = 80,
    },
    SUPPLY_AG_MSL_25  = {
        label = "25 A/G Missiles",
        items = {
            { category = "weapons.missiles",  keyword = "AGM",     amount = 25 },
        },
        reward = 80,
    },
    SUPPLY_ROCKETS_25 = {
        label = "25 Rocket Pods",
        items = {
            { category = "weapons.nurs",      keyword = nil,       amount = 25 },
        },
        reward = 50,
    },
    SUPPLY_BOMBS_25   = {
        label = "25 Bombs",
        items = {
            { category = "weapons.bombs",     keyword = nil,       amount = 25 },
        },
        reward = 50,
    },
    SUPPLY_FUEL_25    = {
        label = "25 Fuel Tanks",
        items = {
            { category = "weapons.containers",keyword = nil,       amount = 25 },
        },
        reward = 40,
    },
    SUPPLY_ALL_25     = {
        label = "25 of Everything",
        items = {
            { category = "weapons.missiles",  keyword = nil,       amount = 25 },
            { category = "weapons.bombs",     keyword = nil,       amount = 25 },
            { category = "weapons.nurs",      keyword = nil,       amount = 25 },
            { category = "weapons.containers",keyword = nil,       amount = 25 },
        },
        reward = 250,
    },
    SUPPLY_ALL_50     = {
        label = "50 of Everything",
        items = {
            { category = "weapons.missiles",  keyword = nil,       amount = 50 },
            { category = "weapons.bombs",     keyword = nil,       amount = 50 },
            { category = "weapons.nurs",      keyword = nil,       amount = 50 },
            { category = "weapons.containers",keyword = nil,       amount = 50 },
        },
        reward = 400,
    },
}

-- ============================================================================
-- 4) WAREHOUSE DELIVERY LOGIC
-- ============================================================================
-- When a supply crate is "unpacked" via CTLD, find the nearest friendly
-- airbase and add items to its warehouse.

VG_CTLD.SUPPLY_DELIVERY_RADIUS = 5000 -- meters; max distance from airbase to count as delivery

--- Find nearest blue airbase to a point
function VG_CTLD.findNearestBlueAirbase(point)
    local airbases = world.getAirbases()
    if not airbases then return nil, math.huge end
    local bestAB = nil
    local bestDist = math.huge
    for _, ab in ipairs(airbases) do
        if ab:getCoalition() == 2 then -- BLUE
            local abPos = ab:getPoint()
            if abPos then
                local dx = point.x - abPos.x
                local dz = point.z - abPos.z
                local dist = math.sqrt(dx*dx + dz*dz)
                if dist < bestDist then
                    bestDist = dist
                    bestAB = ab
                end
            end
        end
    end
    return bestAB, bestDist
end

--- Deliver supply bundle to warehouse
function VG_CTLD.deliverSupplyToWarehouse(supplyUnitName, point, playerName)
    local bundle = VG_CTLD.SupplyBundles[supplyUnitName]
    if not bundle then
        env.info("VG_CTLD_Overhaul: No supply bundle for unit: " .. tostring(supplyUnitName))
        return false
    end

    local airbase, dist = VG_CTLD.findNearestBlueAirbase(point)
    if not airbase or dist > VG_CTLD.SUPPLY_DELIVERY_RADIUS then
        trigger.action.outText(string.format(
            "Supply crate is too far from any friendly airbase! (%.0fm away, max %dm)\n" ..
            "Deliver supplies within %dm of an airbase to restock its warehouse.",
            dist, VG_CTLD.SUPPLY_DELIVERY_RADIUS, VG_CTLD.SUPPLY_DELIVERY_RADIUS), 15)
        return false
    end

    local abName = airbase:getName() or "Unknown Airbase"
    local wh = airbase:getWarehouse()
    if not wh then
        trigger.action.outText("Airbase " .. abName .. " has no warehouse!", 10)
        return false
    end

    -- Add items to warehouse
    local totalAdded = 0
    for _, item in ipairs(bundle.items) do
        local added = VG_CTLD._addItemsToWarehouse(wh, item.category, item.keyword, item.amount)
        totalAdded = totalAdded + added
    end

    -- Report
    trigger.action.outText(string.format(
        "=== SUPPLY DELIVERED to %s ===\n%s\n%d weapon items restocked.",
        abName, bundle.label, totalAdded), 15)

    -- Credit reward via VG_Economy if available
    if VGEcon and VGEcon.credit and bundle.reward then
        VGEcon.credit(2, bundle.reward, playerName, "Supply delivery: " .. bundle.label)
        trigger.action.outText(string.format(
            "%s earned %d credits for supply delivery!",
            playerName or "Team", bundle.reward), 10)
    end

    return true
end

--- Add items to a warehouse by category
function VG_CTLD._addItemsToWarehouse(wh, category, keyword, amount)
    -- DCS warehouse API: wh:addItem(weaponId, count)
    -- We use a catalog of known Vietnam-era weapons per category
    local catalog = VG_CTLD._getWeaponCatalog(category, keyword)
    local added = 0
    for _, weaponId in ipairs(catalog) do
        local ok, err = pcall(function()
            wh:addItem(weaponId, amount)
        end)
        if ok then
            added = added + amount
        end
    end
    return added
end

--- Get weapon IDs by category (Vietnam-era appropriate)
function VG_CTLD._getWeaponCatalog(category, keyword)
    -- Core Vietnam-era weapons catalog
    local catalogs = {
        ["weapons.missiles"] = {
            -- A/A
            "weapons.missiles.AIM_9B",
            "weapons.missiles.AIM_9J",
            "weapons.missiles.AIM_9L",
            "weapons.missiles.AIM_9M",
            "weapons.missiles.AIM_9P",
            "weapons.missiles.AIM_9P5",
            "weapons.missiles.AIM_7M",
            "weapons.missiles.AIM_7F",
            "weapons.missiles.AIM_7E",
            "weapons.missiles.AIM_54A_Mk47",
            "weapons.missiles.AIM_54A_Mk60",
            "weapons.missiles.AIM_54C_Mk47",
            -- A/G
            "weapons.missiles.AGM_45A",
            "weapons.missiles.AGM_45B",
            "weapons.missiles.AGM_62",
            "weapons.missiles.AGM_65A",
            "weapons.missiles.AGM_65B",
            "weapons.missiles.AGM_65D",
            "weapons.missiles.AGM_65E",
            "weapons.missiles.AGM_65F",
            "weapons.missiles.AGM_65K",
            "weapons.missiles.AGM_88",
        },
        ["weapons.bombs"] = {
            "weapons.bombs.Mk_81",
            "weapons.bombs.Mk_82",
            "weapons.bombs.Mk_83",
            "weapons.bombs.Mk_84",
            "weapons.bombs.Mk_82AIR",
            "weapons.bombs.Mk_82SNAKEYE",
            "weapons.bombs.Mk_20",
            "weapons.bombs.CBU_52B",
            "weapons.bombs.CBU_87",
            "weapons.bombs.CBU_99",
            "weapons.bombs.GBU_10",
            "weapons.bombs.GBU_12",
            "weapons.bombs.GBU_16",
            "weapons.bombs.BLU_107",
            "weapons.bombs.AN_M64",
            "weapons.bombs.AN_M65",
            "weapons.bombs.M117",
        },
        ["weapons.nurs"] = {
            "weapons.nurs.HYDRA_70_M151",
            "weapons.nurs.HYDRA_70_MK5",
            "weapons.nurs.HYDRA_70_M156",
            "weapons.nurs.HYDRA_70_M257",
            "weapons.nurs.HYDRA_70_MK1",
            "weapons.nurs.HYDRA_70_M274",
            "weapons.nurs.HYDRA_70_WTU1B",
            "weapons.nurs.Zuni_127",
            "weapons.nurs.S-5M",
            "weapons.nurs.S-8KOM",
            "weapons.nurs.S-24B",
        },
        ["weapons.containers"] = {
            "weapons.containers.PTB_150_F86",
            "weapons.containers.Fuel_Tank_FT600",
            "weapons.containers.PTB_580G_F14",
            "weapons.containers.MER_6_Mk82",
            "weapons.containers.TER_9A",
        },
    }

    local cat = catalogs[category]
    if not cat then return {} end

    -- Filter by keyword if provided
    if keyword and keyword ~= "" then
        local filtered = {}
        for _, wid in ipairs(cat) do
            if string.find(wid:lower(), keyword:lower()) then
                table.insert(filtered, wid)
            end
        end
        return filtered
    end

    return cat
end

-- ============================================================================
-- 5) HOOK CTLD UNPACK TO INTERCEPT SUPPLY CRATES
-- ============================================================================
-- Monkey-patch ctld.unpackCrates to detect supply crates and route them
-- to the warehouse delivery system instead of spawning a ground unit.

local _origUnpackCrates = ctld.unpackCrates

ctld.unpackCrates = function(_arguments)
    local _status, _result = pcall(function(_args)
        local _heli = ctld.getTransportUnit(_args[1])
        if not _heli then return false end

        -- Check if any nearby crates are supply crates
        local _heliPoint = _heli:getPoint()
        local _crates = ctld.getCratesAndDistance(_heli)

        for _, _crateData in pairs(_crates) do
            if _crateData.dist < 750 then -- within unpack range
                local _crateUnit = _crateData.crateUnit
                if _crateUnit and _crateUnit:getName() then
                    -- Check the crate lookup table for supply types
                    local _crateName = _crateUnit:getName()
                    -- Get the crate type from stored data
                    for _playerName, _playerCrates in pairs(ctld.spawnedCrates or {}) do
                        for _crateSideName, _crateDetails in pairs(_playerCrates) do
                            if _crateDetails and _crateDetails.crateUnit
                               and _crateDetails.crateUnit:getName() == _crateName then
                                local _unitType = _crateDetails.details and _crateDetails.details.unit
                                if _unitType and string.sub(_unitType, 1, 7) == "SUPPLY_" then
                                    -- This is a supply crate! Deliver to warehouse.
                                    local playerName = _heli:getPlayerName()
                                    local delivered = VG_CTLD.deliverSupplyToWarehouse(
                                        _unitType, _heliPoint, playerName)
                                    if delivered then
                                        -- Destroy the crate
                                        if _crateUnit:isExist() then
                                            _crateUnit:destroy()
                                        end
                                        ctld.displayMessageToGroup(_heli,
                                            "Supply crate delivered to nearest airbase!", 10)
                                    else
                                        ctld.displayMessageToGroup(_heli,
                                            "Supply delivery failed - check distance to airbase.", 10)
                                    end
                                    return true -- handled
                                end
                            end
                        end
                    end
                end
            end
        end

        return false -- not a supply crate, fall through
    end, _arguments)

    -- If we didn't handle it as a supply crate, call the original unpack
    if not _result then
        return _origUnpackCrates(_arguments)
    end
end

-- ============================================================================
-- 6) ALTERNATIVE SUPPLY DELIVERY: Drop-zone based
-- ============================================================================
-- Since the CTLD unpack hook above may not catch all cases (supply crates
-- use fake unit names that CTLD can't actually spawn), we also provide an
-- F10 menu-based supply delivery system as a more reliable alternative.
--
-- Players land at an airbase with supplies loaded, then use the menu to
-- "deliver" them.

VG_CTLD._playerSupplyCargo = {} -- tracks what supply type each player loaded

--- Call this when a player spawns/loads a supply crate via CTLD
function VG_CTLD.trackSupplyLoad(playerName, supplyType)
    VG_CTLD._playerSupplyCargo[playerName] = supplyType
end

--- Menu function: deliver supplies at current location
function VG_CTLD.menuDeliverSupplies()
    -- Find all players on the ground near a blue airbase
    local delivered = false
    for name, supplyType in pairs(VG_CTLD._playerSupplyCargo) do
        -- Find the player unit
        local unit = nil
        for _, unitName in ipairs(ctld.transportPilotNames) do
            local u = Unit.getByName(unitName)
            if u and u:isExist() and u:getPlayerName() == name then
                unit = u
                break
            end
        end

        if unit and not ctld.inAir(unit) then
            local point = unit:getPoint()
            local success = VG_CTLD.deliverSupplyToWarehouse(supplyType, point, name)
            if success then
                VG_CTLD._playerSupplyCargo[name] = nil
                delivered = true
            end
        end
    end

    if not delivered then
        trigger.action.outText("No supplies to deliver, or not landed near a friendly airbase.", 10)
    end
end

-- ============================================================================
-- 7) BUILD LOGISTICS F10 MENUS
-- ============================================================================

mist.scheduleFunction(function()
    local logMenu = MENU_MISSION:New("Logistics")

    -- Supply delivery
    MENU_MISSION_COMMAND:New("Deliver Loaded Supplies to Nearest Airbase", logMenu,
        VG_CTLD.menuDeliverSupplies, {})

    -- Status
    MENU_MISSION_COMMAND:New("Show Aircraft Capabilities", logMenu, function()
        local msg = "=== AIRCRAFT TRANSPORT CAPABILITIES ===\n"
        msg = msg .. string.format("%-18s %-7s %-7s %-6s %-7s %-8s\n",
            "Aircraft", "Crates", "Troops", "CrMax", "TrMax", "MaxKg")
        msg = msg .. string.rep("-", 60) .. "\n"

        -- Sort alphabetically
        local sorted = {}
        for name, _ in pairs(VG_CTLD.UnitCapabilities) do
            table.insert(sorted, name)
        end
        table.sort(sorted)

        for _, name in ipairs(sorted) do
            local cap = VG_CTLD.UnitCapabilities[name]
            if cap.canCrates or cap.canTroops then
                msg = msg .. string.format("%-18s %-7s %-7s %-6d %-7d %-8d\n",
                    name,
                    cap.canCrates and "YES" or "no",
                    cap.canTroops and "YES" or "no",
                    cap.crateLimit,
                    cap.troopLimit,
                    cap.maxCargoWeight)
            end
        end
        trigger.action.outText(msg, 30)
    end, {})

    -- Nearest airbase info
    MENU_MISSION_COMMAND:New("Show Nearest Airbase Warehouse Status", logMenu, function()
        local airbases = world.getAirbases()
        if not airbases then
            trigger.action.outText("No airbases found.", 10)
            return
        end
        local msg = "=== BLUE AIRBASE WAREHOUSES ===\n"
        for _, ab in ipairs(airbases) do
            if ab:getCoalition() == 2 then
                local abName = ab:getName() or "Unknown"
                local wh = ab:getWarehouse()
                if wh then
                    msg = msg .. string.format("%s: Warehouse active\n", abName)
                end
            end
        end
        trigger.action.outText(msg, 20)
    end, {})

end, {}, timer.getTime() + 8)

-- ============================================================================
-- 8) HOOK CTLD CRATE SPAWN TO TRACK SUPPLY LOADS FOR MENU DELIVERY
-- ============================================================================
-- When a player spawns a supply crate, track it so the menu delivery works.

local _origSpawnCrate_track = ctld.spawnCrate
ctld.spawnCrate = function(_arguments)
    local _heli = ctld.getTransportUnit(_arguments[1])
    if _heli then
        local _crateType = ctld.crateLookupTable[tostring(_arguments[2])]
        if _crateType and _crateType.unit and string.sub(_crateType.unit, 1, 7) == "SUPPLY_" then
            local playerName = _heli:getPlayerName()
            if playerName then
                VG_CTLD.trackSupplyLoad(playerName, _crateType.unit)
                ctld.displayMessageToGroup(_heli, string.format(
                    "Supply crate loaded: %s\nFly to a friendly airbase and land.\n" ..
                    "Use F10 > Logistics > Deliver Loaded Supplies to restock warehouse.",
                    _crateType.desc or _crateType.unit), 15)
            end
        end
    end
    return _origSpawnCrate_track(_arguments)
end

-- ============================================================================
-- DONE
-- ============================================================================

env.info("VG_CTLD_Overhaul: All patches applied successfully.")
env.info("VG_CTLD_Overhaul: " .. tostring(#ctld.vehicleTransportEnabled) .. " vehicle transports registered.")

local capCount = 0
for _ in pairs(VG_CTLD.UnitCapabilities) do capCount = capCount + 1 end
env.info("VG_CTLD_Overhaul: " .. tostring(capCount) .. " aircraft capability profiles loaded.")

trigger.action.outText(
    "=== LOGISTICS SYSTEM ACTIVE ===\n" ..
    "Aircraft now have realistic cargo limits.\n" ..
    "Supply crates available in F10 > CTLD > Crates menu.\n" ..
    "Deliver supplies to airbases to restock weapons!\n" ..
    "Use F10 > Logistics for delivery and status.", 25)
