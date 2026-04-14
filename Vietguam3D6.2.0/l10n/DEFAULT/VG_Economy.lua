-- ============================================================================
-- VG_Economy.lua  -  Vietguam Economy, Shop, Rank & Weapon Restriction System
-- ============================================================================
-- Version: 1.0.0
-- Drop this script into your mission AFTER Moose, mist, and CTLD are loaded.
-- It hooks into the existing ciribob CTLD and replaces VietGuamMenu.lua.
-- DO NOT load VietGuamMenu.lua if you load this script.
--
-- REQUIRES: mist (already in mission), MOOSE (already in mission), CTLD (already in mission)
-- ============================================================================

-- ============================================================================
-- CONFIGURATION - Edit these values to tune your server
-- ============================================================================

VGEcon = VGEcon or {}

-- -------------------------
-- Credit Rewards (per kill / action)
-- -------------------------
VGEcon.Rewards = {
    infantry         = 2,
    ground           = 4,
    sam              = 8,
    airplane         = 15,
    helicopter       = 10,
    ship             = 30,
    rescue           = 35,   -- CSAR pilot rescue
    supply_delivery  = 40,   -- delivering supplies (future hook)
}

-- Starting credits for each coalition
VGEcon.StartingCredits = {
    [1] = 250,   -- RED
    [2] = 250,   -- BLUE
}

-- -------------------------
-- Rank System
-- -------------------------
-- Ranks are earned per-player based on cumulative credits earned (not spent).
-- Rank gates certain shop items and CTLD units.
VGEcon.RankingEnabled = true

VGEcon.RankThresholds = {
    { rank = 1,  name = "Private",          minEarned = 0 },
    { rank = 2,  name = "Corporal",         minEarned = 250 },
    { rank = 3,  name = "Sergeant",         minEarned = 500 },
    { rank = 4,  name = "Staff Sergeant",   minEarned = 1250 },
    { rank = 5,  name = "Master Sergeant",       minEarned = 2750 },
    { rank = 6,  name = "Lieutenant",          minEarned = 5500 },
    { rank = 7,  name = "Captain",            minEarned = 10500 },
    { rank = 8,  name = "Major",          minEarned = 15500 },
    { rank = 9,  name = "Colonel",          minEarned = 20500 },
    { rank = 10, name = "General",   minEarned = 25500 },
}

-- Credit loss on player death (0 to disable)
VGEcon.CreditLossOnDeath = 100
VGEcon.RankLossOnDeath   = 100

-- Friendly fire penalty (rank credits)
VGEcon.FriendlyFirePenalty = 100

-- Flight time reward (credits per minute, starts after 5 min airborne)
VGEcon.FlightTimeReward = true
VGEcon.FlightTimePerMinute = 2
-- Aircraft types eligible for flight time reward (true = eligible)
VGEcon.FlightTimeAircraft = {
    ["UH-1H"]     = true,
    ["Mi-8MT"]    = true,
    ["CH-47Fbl1"] = true,
    ["Hercules"]  = true,
    ["C-130J-30"] = true,
}

-- -------------------------
-- Shop Prices (F10 menu purchases)
-- -------------------------
VGEcon.ShopPrices = {
    -- AI Support
    cap_f4         = { price = 300,  reqRank = 2,  label = "F-4 Phantom CAP",        category = "AI Air Support" },
    cap_f14        = { price = 600,  reqRank = 3,  label = "F-14 Tomcat CAP",         category = "AI Air Support" },
    fac_o1         = { price = 100,  reqRank = 1,  label = "O-1 Bird Dog FAC",        category = "AI Air Support" },
    gar_a1         = { price = 250,  reqRank = 2,  label = "A-1 Skyraider Ground Atk", category = "AI Air Support" },
    hkt_ah1        = { price = 250,  reqRank = 2,  label = "AH-1 Cobra Hunter-Killer", category = "AI Air Support" },
    cas_ov10       = { price = 150,  reqRank = 2,  label = "OV-10 Bronco CAS",        category = "AI Air Support" },

    -- Combined Arms / Ground
    anderson_armor = { price = 100,  reqRank = 1,  label = "Anderson Armor Group",    category = "Combined Arms" },
    orote_armor    = { price = 100,  reqRank = 1,  label = "Orote Armor Group",        category = "Combined Arms" },
    lilypad_armor  = { price = 100,  reqRank = 1,  label = "Lilypad Armor Group",     category = "Combined Arms" },

    -- Utility
    smoke_blue     = { price = 50,   reqRank = 1,  label = "Blue Smoke Marker",       category = "Marking & Tools" },
    smoke_red      = { price = 50,   reqRank = 1,  label = "Red Smoke Marker",        category = "Marking & Tools" },
    illum          = { price = 100,  reqRank = 1,  label = "Illumination Flare",      category = "Marking & Tools" },

    -- Resupply
    resupply_zone  = { price = 500,  reqRank = 2,  label = "Resupply Friendly Zone",  category = "Logistics" },
}

-- -------------------------
-- CTLD Unit Costs (cost to spawn via CTLD menus)
-- -------------------------
-- Set VGEcon.CTLDCostEnabled = false to make CTLD free
VGEcon.CTLDCostEnabled = true

VGEcon.CTLDPrices = {
    -- Troops
    ["Standard Troops"]     = { price = 25,   reqRank = 1 },
    ["Anti Air Troops"]     = { price = 50,  reqRank = 1 },
    ["Mortar Troops"]       = { price = 75,  reqRank = 1 },
    -- Vehicles (crates)
    ["HMMWV - Loss"]        = { price = 100, reqRank = 1 },
    ["M1045 HMMWV TOW"]     = { price = 150, reqRank = 2 },
    ["M1043 HMMWV Armament"]= { price = 150, reqRank = 2 },
    ["HMMWV - Loss"]        = { price = 100, reqRank = 1 },
    -- AA systems
    ["Hawk"]                = { price = 500, reqRank = 4 },
    ["Vulcan"]              = { price = 300, reqRank = 3 },
    -- FOBs
    ["FOB"]                 = { price = 300, reqRank = 2 },
    -- JTAC
    ["Hummer - Loss"]       = { price = 300, reqRank = 3 },
}

-- -------------------------
-- Vietnam-Era Weapon Restrictions
-- -------------------------
-- These weapons will be REMOVED from warehouses periodically.
-- Covers modern smart bombs, GPS-guided munitions, and post-Vietnam missiles.
VGEcon.WeaponRestrictionsEnabled = true

VGEcon.RestrictedWeapons = {
    -- GPS / INS guided bombs (post-Vietnam)
    "weapons.bombs.GBU_31",
    "weapons.bombs.GBU_31_V_2B",
    "weapons.bombs.GBU_31_V_3B",
    "weapons.bombs.GBU_31_V_4B",
    "weapons.bombs.GBU_32_V_2B",
    "weapons.bombs.GBU_38",
    "weapons.bombs.GBU_39",
    "weapons.bombs.GBU_54_V_1B",
    "weapons.bombs.GBU_28",
    -- Cluster (WCMD)
    "weapons.bombs.CBU_103",
    "weapons.bombs.CBU_105",
    -- Modern missiles
    "weapons.missiles.AIM_120C",
    "weapons.missiles.AIM_120",
    "weapons.missiles.AIM_9X",
    "weapons.missiles.AGM_154",
    "weapons.missiles.AGM_154A",
    "weapons.missiles.AGM_154B",
    "weapons.missiles.AGM_84E",
    "weapons.missiles.AGM_84H",
    "weapons.missiles.AGM_86C",
    "weapons.missiles.AGM_130",
    "weapons.missiles.AGM_119",
    "weapons.missiles.AGM_65G",
    "weapons.missiles.AGM_65H",
    "weapons.missiles.AGM_65K",
    "weapons.missiles.AGM_65L",
    "weapons.missiles.ADM_141B",
    -- Modern laser rockets
    "weapons.missiles.AGR_20A",
    "weapons.missiles.AGR_20_M282",
    -- Modern pods
    "weapons.containers.ALQ-184",
    "weapons.containers.alq-184long",
}

-- Smart weapons that ARE allowed but have limited stock per warehouse refill.
-- Every VGEcon.WarehouseRefillInterval seconds, warehouses get VGEcon.WarehouseRefillAmount
-- of normal weapons, but smart weapons get half that (or the cap below).
VGEcon.SmartWeaponCaps = {
    -- Vietnam-era PGMs that are allowed but scarce
    ["weapons.bombs.GBU_10"]   = 4,
    ["weapons.bombs.GBU_12"]   = 8,
    ["weapons.missiles.AGM_45"] = 6,   -- Shrike
    ["weapons.missiles.AGM_62"] = 4,   -- Walleye
    ["weapons.missiles.AGM_65A"] = 6,  -- Maverick A (TV)
    ["weapons.missiles.AGM_65B"] = 6,  -- Maverick B (TV)
    ["weapons.missiles.AGM_65D"] = 4,  -- Maverick D (IIR)
    ["weapons.missiles.AGM_65E"] = 4,  -- Maverick E (Laser)
    ["weapons.missiles.AGM_65F"] = 4,  -- Maverick F (IIR)
}

-- Warehouse auto-refill settings
VGEcon.WarehouseRefillInterval = 900  -- seconds (15 min)
VGEcon.WarehouseRefillAmount   = 10   -- normal items per refill cycle

-- ============================================================================
-- INTERNAL STATE - Do not edit below unless you know what you're doing
-- ============================================================================

VGEcon._accounts = {}       -- coalition credits: [1]=red, [2]=blue
VGEcon._playerData = {}     -- per-player: { earned=N, spent=N, sortie={}, lastAirborne=time }
VGEcon._initialized = false
VGEcon._activeSorties = {}  -- per-player pending kills: { [playerName] = { kills={}, totalCredits=0, coalition=N } }

-- ============================================================================
-- CORE ECONOMY FUNCTIONS
-- ============================================================================

function VGEcon.init()
    if VGEcon._initialized then return end
    VGEcon._initialized = true

    -- Initialize coalition accounts
    VGEcon._accounts[1] = VGEcon.StartingCredits[1] or 500
    VGEcon._accounts[2] = VGEcon.StartingCredits[2] or 500

    -- Register event handlers
    VGEcon._setupEventHandlers()

    -- Build F10 shop menus
    VGEcon._buildShopMenus()

    -- Hook into CTLD for cost-gating
    if VGEcon.CTLDCostEnabled then
        VGEcon._hookCTLD()
    end

    -- Start weapon restriction enforcement
    if VGEcon.WeaponRestrictionsEnabled then
        VGEcon._enforceWeaponRestrictions()
        -- Re-enforce periodically
        mist.scheduleFunction(VGEcon._enforceWeaponRestrictions, {}, timer.getTime() + 60, 120)
    end

    -- Start warehouse refill timer
    mist.scheduleFunction(VGEcon._refillWarehouses, {}, timer.getTime() + VGEcon.WarehouseRefillInterval, VGEcon.WarehouseRefillInterval)

    -- Start flight time tracker
    if VGEcon.FlightTimeReward then
        mist.scheduleFunction(VGEcon._trackFlightTime, {}, timer.getTime() + 60, 60)
    end

    trigger.action.outText("=== VIETGUAM ECONOMY SYSTEM ACTIVE ===\nCredits are earned by destroying enemies and completing missions.\nUse F10 > Other > Economy to check balance and buy support.", 30)

    env.info("VG_Economy: Initialized successfully.")
end

--- Get coalition balance
function VGEcon.getBalance(coalition)
    return VGEcon._accounts[coalition] or 0
end

--- Add credits to coalition (from a player action)
function VGEcon.credit(coalition, amount, playerName, reason)
    if not coalition or not amount or amount <= 0 then return end
    VGEcon._accounts[coalition] = (VGEcon._accounts[coalition] or 0) + amount

    -- Track per-player earnings
    if playerName then
        VGEcon._ensurePlayer(playerName, coalition)
        VGEcon._playerData[playerName].earned = (VGEcon._playerData[playerName].earned or 0) + amount
        VGEcon._checkRankUp(playerName)
    end

    if reason then
        env.info(string.format("VG_Economy: +%d credits to coalition %d (%s) by %s", amount, coalition, reason, playerName or "system"))
    end
end

--- Debit credits from coalition. Returns true if successful, false if insufficient.
function VGEcon.debit(coalition, amount, playerName, reason, reqRank)
    if not coalition or not amount or amount <= 0 then return true end

    -- Check rank requirement
    if reqRank and reqRank > 0 and playerName and VGEcon.RankingEnabled then
        local pRank = VGEcon.getPlayerRank(playerName)
        if pRank < reqRank then
            local rankInfo = VGEcon.RankThresholds[reqRank] or { name = "Rank " .. reqRank }
            trigger.action.outText(string.format("%s: Requires rank %d (%s). You are rank %d.", playerName, reqRank, rankInfo.name, pRank), 10)
            return false
        end
    end

    local bal = VGEcon._accounts[coalition] or 0
    if bal < amount then
        trigger.action.outText(string.format("Insufficient credits! Need %d, have %d.", amount, bal), 10)
        return false
    end

    VGEcon._accounts[coalition] = bal - amount

    if playerName then
        VGEcon._ensurePlayer(playerName, coalition)
        VGEcon._playerData[playerName].spent = (VGEcon._playerData[playerName].spent or 0) + amount
    end

    if reason then
        env.info(string.format("VG_Economy: -%d credits from coalition %d (%s) by %s", amount, coalition, reason, playerName or "system"))
    end
    return true
end

--- Get player rank (1-10)
function VGEcon.getPlayerRank(playerName)
    if not playerName or not VGEcon._playerData[playerName] then return 1 end
    local earned = VGEcon._playerData[playerName].earned or 0
    local rank = 1
    for _, rt in ipairs(VGEcon.RankThresholds) do
        if earned >= rt.minEarned then
            rank = rt.rank
        end
    end
    return rank
end

function VGEcon.getPlayerRankName(playerName)
    local r = VGEcon.getPlayerRank(playerName)
    for _, rt in ipairs(VGEcon.RankThresholds) do
        if rt.rank == r then return rt.name end
    end
    return "Unknown"
end

-- ============================================================================
-- EVENT HANDLERS - Kill tracking, death penalties
-- ============================================================================

function VGEcon._setupEventHandlers()
    local handler = {}

    function handler:onEvent(event)
        -- KILL EVENT
        if event.id == world.event.S_EVENT_KILL then
            VGEcon._onKill(event)
        -- PLAYER DEATH
        elseif event.id == world.event.S_EVENT_PILOT_DEAD or event.id == world.event.S_EVENT_EJECTION then
            VGEcon._onPlayerDeath(event)
        -- PLAYER TAKEOFF (for flight time tracking)
        elseif event.id == world.event.S_EVENT_TAKEOFF then
            VGEcon._onTakeoff(event)
        -- PLAYER LAND
        elseif event.id == world.event.S_EVENT_LAND then
            VGEcon._onLand(event)
        end
    end

    world.addEventHandler(handler)
end

function VGEcon._onKill(event)
    if not event.initiator then return end
    local killer = event.initiator
    local playerName = killer.getPlayerName and killer:getPlayerName()
    if not playerName then return end -- AI kill, ignore

    local coalition = killer:getCoalition()
    if not coalition or coalition == 0 then return end

    local target = event.target
    if not target then return end

    local targetCoal = target.getCoalition and target:getCoalition() or 0

    -- Friendly fire check - always show immediately
    if targetCoal == coalition and targetCoal ~= 0 then
        VGEcon._ensurePlayer(playerName, coalition)
        VGEcon._playerData[playerName].earned = math.max(0, (VGEcon._playerData[playerName].earned or 0) - VGEcon.FriendlyFirePenalty)
        trigger.action.outText(string.format("FRIENDLY FIRE! %s loses %d rank credits!", playerName, VGEcon.FriendlyFirePenalty), 15)
        return
    end

    -- Skip static objects (buildings, structures, scenery) - no reward
    local objCategory = nil
    pcall(function() objCategory = Object.getCategory(target) end)
    if objCategory and objCategory == Object.Category.STATIC then
        env.info("VG_Economy: Ignoring static object kill by " .. playerName)
        return
    end

    -- Determine target category
    local cat = nil
    local desc = target:getDesc()
    if desc then
        local dcsCategory = desc.category
        if dcsCategory == Unit.Category.AIRPLANE then
            cat = "airplane"
        elseif dcsCategory == Unit.Category.HELICOPTER then
            cat = "helicopter"
        elseif dcsCategory == Unit.Category.SHIP then
            cat = "ship"
        elseif dcsCategory == Unit.Category.STRUCTURE then
            env.info("VG_Economy: Ignoring structure kill by " .. playerName)
            return
        elseif dcsCategory == Unit.Category.GROUND_UNIT then
            local typeName = target:getTypeName() or ""
            if string.find(typeName:lower(), "sa%-") or string.find(typeName:lower(), "sam")
               or string.find(typeName:lower(), "hawk") or string.find(typeName:lower(), "patriot")
               or string.find(typeName:lower(), "s%-300") or string.find(typeName:lower(), "buk")
               or string.find(typeName:lower(), "tor") or string.find(typeName:lower(), "osa")
               or string.find(typeName:lower(), "kub") or string.find(typeName:lower(), "radar") then
                cat = "sam"
            elseif string.find(typeName:lower(), "infantry") or string.find(typeName:lower(), "soldier")
               or string.find(typeName:lower(), "paratrooper") or string.find(typeName:lower(), "manpad") then
                cat = "infantry"
            else
                cat = "ground"
            end
        end
    end

    -- If we couldn't classify it as a real combat unit, skip it
    if not cat then
        env.info("VG_Economy: Ignoring unclassified target kill by " .. playerName)
        return
    end

    local reward = VGEcon.Rewards[cat] or 10

    -- Accumulate into sortie log silently (credits awarded on landing)
    if not VGEcon._activeSorties[playerName] then
        VGEcon._activeSorties[playerName] = { kills = {}, totalCredits = 0, coalition = coalition }
    end
    local sortie = VGEcon._activeSorties[playerName]
    sortie.kills[cat] = (sortie.kills[cat] or 0) + 1
    sortie.totalCredits = sortie.totalCredits + reward
    sortie.coalition = coalition

    env.info(string.format("VG_Economy: %s killed %s (+%d pending, sortie total: %d)",
        playerName, cat, reward, sortie.totalCredits))
end

function VGEcon._onPlayerDeath(event)
    if not event.initiator then return end
    local unit = event.initiator
    local playerName = unit.getPlayerName and unit:getPlayerName()
    if not playerName then return end
    local coalition = unit:getCoalition()
    if not coalition or coalition == 0 then return end

    -- Forfeit any pending sortie credits (didn't make it home)
    local sortie = VGEcon._activeSorties[playerName]
    local lostCredits = 0
    if sortie and sortie.totalCredits > 0 then
        lostCredits = sortie.totalCredits
        env.info(string.format("VG_Economy: %s KIA, forfeiting %d pending sortie credits", playerName, lostCredits))
    end
    VGEcon._activeSorties[playerName] = nil

    -- Credit loss
    if VGEcon.CreditLossOnDeath > 0 then
        local bal = VGEcon._accounts[coalition] or 0
        local loss = math.min(VGEcon.CreditLossOnDeath, bal)
        VGEcon._accounts[coalition] = bal - loss
    end

    -- Rank loss
    if VGEcon.RankLossOnDeath > 0 and VGEcon._playerData[playerName] then
        VGEcon._playerData[playerName].earned = math.max(0,
            (VGEcon._playerData[playerName].earned or 0) - VGEcon.RankLossOnDeath)
    end

    -- Show death message with forfeited credits
    if lostCredits > 0 then
        trigger.action.outTextForCoalition(coalition, string.format(
            "%s KIA! -%d coalition credits.\n%d sortie credits forfeited (did not RTB).",
            playerName, VGEcon.CreditLossOnDeath, lostCredits), 15)
    end
end

function VGEcon._onTakeoff(event)
    if not event.initiator then return end
    local playerName = event.initiator.getPlayerName and event.initiator:getPlayerName()
    if not playerName then return end
    local coalition = event.initiator:getCoalition()
    VGEcon._ensurePlayer(playerName, coalition)
    VGEcon._playerData[playerName].lastAirborne = timer.getTime()

    -- Start a fresh sortie (don't wipe existing kills if player touched and went)
    if not VGEcon._activeSorties[playerName] then
        VGEcon._activeSorties[playerName] = { kills = {}, totalCredits = 0, coalition = coalition }
    end
end

function VGEcon._onLand(event)
    if not event.initiator then return end
    local playerName = event.initiator.getPlayerName and event.initiator:getPlayerName()
    if not playerName then return end
    local coalition = event.initiator:getCoalition()
    VGEcon._ensurePlayer(playerName, coalition)

    local pd = VGEcon._playerData[playerName]
    local sortie = VGEcon._activeSorties[playerName]

    -- Build debrief message
    local lines = {}
    table.insert(lines, "==================================")
    table.insert(lines, "  SORTIE DEBRIEF: " .. playerName)
    table.insert(lines, "==================================")

    -- Flight time
    local flightMinutes = 0
    local flightTimeCredits = 0
    if pd.lastAirborne then
        flightMinutes = math.floor((timer.getTime() - pd.lastAirborne) / 60)
        if flightMinutes >= 5 then
            local typeName = event.initiator:getTypeName() or ""
            local eligible = VGEcon.FlightTimeAircraft[typeName]
            if eligible then
                flightTimeCredits = flightMinutes * VGEcon.FlightTimePerMinute
            end
        end
        pd.lastAirborne = nil
    end

    table.insert(lines, string.format("  Flight time: %d minutes", flightMinutes))
    table.insert(lines, "")

    -- Kill breakdown
    local totalKills = 0
    local killCredits = 0

    if sortie and sortie.totalCredits > 0 then
        -- Display order for categories
        local catOrder = { "airplane", "helicopter", "sam", "ship", "ground", "infantry" }
        local catLabels = {
            airplane = "Aircraft",
            helicopter = "Helicopters",
            sam = "SAM/Radar",
            ship = "Ships",
            ground = "Ground Units",
            infantry = "Infantry",
        }

        table.insert(lines, "  KILLS:")
        for _, cat in ipairs(catOrder) do
            local count = sortie.kills[cat]
            if count and count > 0 then
                local perUnit = VGEcon.Rewards[cat] or 10
                local catTotal = count * perUnit
                totalKills = totalKills + count
                table.insert(lines, string.format("    %s: %d x %d = %d credits",
                    catLabels[cat] or cat, count, perUnit, catTotal))
            end
        end
        -- Catch any categories not in the display order
        for cat, count in pairs(sortie.kills) do
            if count > 0 and not catLabels[cat] then
                local perUnit = VGEcon.Rewards[cat] or 10
                local catTotal = count * perUnit
                totalKills = totalKills + count
                table.insert(lines, string.format("    %s: %d x %d = %d credits",
                    cat, count, perUnit, catTotal))
            end
        end

        killCredits = sortie.totalCredits

        -- Now actually award all the accumulated kill credits
        VGEcon.credit(coalition, killCredits, playerName, "sortie kills")
    else
        table.insert(lines, "  KILLS: None")
    end

    -- Flight time credits
    if flightTimeCredits > 0 then
        VGEcon.credit(coalition, flightTimeCredits, playerName, "flight time (" .. flightMinutes .. " min)")
        table.insert(lines, string.format("  Flight time bonus: %d min x %d = %d credits",
            flightMinutes, VGEcon.FlightTimePerMinute, flightTimeCredits))
    end

    -- Totals
    local totalEarned = killCredits + flightTimeCredits
    table.insert(lines, "")
    table.insert(lines, string.format("  Total kills: %d", totalKills))
    table.insert(lines, string.format("  Credits earned this sortie: %d", totalEarned))
    table.insert(lines, string.format("  Coalition balance: %d", VGEcon.getBalance(coalition)))
    table.insert(lines, string.format("  Rank: %s (%d)", VGEcon.getPlayerRankName(playerName), VGEcon.getPlayerRank(playerName)))
    table.insert(lines, "==================================")

    -- Only show debrief if the player actually did something
    if totalEarned > 0 or totalKills > 0 then
        trigger.action.outTextForCoalition(coalition, table.concat(lines, "\n"), 20)
    end

    -- Clear sortie
    VGEcon._activeSorties[playerName] = nil
end

function VGEcon._trackFlightTime()
    -- Periodic check handled via takeoff/land events; this is a fallback
end

-- ============================================================================
-- F10 SHOP MENUS
-- ============================================================================

function VGEcon._buildShopMenus()
    -- Delay to ensure mission is loaded
    mist.scheduleFunction(VGEcon._createMenus, {}, timer.getTime() + 5)
end

function VGEcon._createMenus()
    local mainMenu = MENU_MISSION:New("Economy")

    -- Status submenu
    MENU_MISSION_COMMAND:New("Check Coalition Balance", mainMenu, VGEcon._showBalance, {})
    MENU_MISSION_COMMAND:New("Check My Rank", mainMenu, VGEcon._showRank, {})

    -- Build category submenus
    local categories = {}
    for id, item in pairs(VGEcon.ShopPrices) do
        local cat = item.category or "Other"
        if not categories[cat] then
            categories[cat] = {}
        end
        table.insert(categories[cat], { id = id, item = item })
    end

    for catName, items in pairs(categories) do
        local catMenu = MENU_MISSION:New(catName, mainMenu)
        for _, entry in ipairs(items) do
            local label = string.format("%s ($%d, Rank %d)", entry.item.label, entry.item.price, entry.item.reqRank)
            MENU_MISSION_COMMAND:New(label, catMenu, VGEcon._buyShopItem, { entry.id })
        end
    end
end

function VGEcon._showBalance()
    local msg = string.format(
        "=== COALITION BALANCES ===\nBLUE: %d credits\nRED: %d credits",
        VGEcon.getBalance(2), VGEcon.getBalance(1)
    )
    trigger.action.outText(msg, 15)
end

function VGEcon._showRank()
    -- This is a mission-level menu so we show all player data
    local msg = "=== PLAYER RANKS ===\n"
    local found = false
    for name, pd in pairs(VGEcon._playerData) do
        found = true
        local r = VGEcon.getPlayerRank(name)
        local rn = VGEcon.getPlayerRankName(name)
        msg = msg .. string.format("%s: Rank %d - %s (Earned: %d)\n", name, r, rn, pd.earned or 0)
    end
    if not found then msg = msg .. "No player data yet.\n" end
    trigger.action.outText(msg, 20)
end

function VGEcon._buyShopItem(args)
    local itemId = args[1]
    local item = VGEcon.ShopPrices[itemId]
    if not item then
        trigger.action.outText("Unknown shop item.", 10)
        return
    end

    -- Determine which coalition is buying.
    -- Since this is a MENU_MISSION command, we need to figure out who clicked.
    -- Unfortunately MENU_MISSION doesn't pass group context, so we default to BLUE (coalition 2).
    -- For a proper per-coalition menu, you'd use MENU_COALITION instead.
    -- We'll attempt to detect the buyer from connected players.
    local coalition = 2 -- default to blue

    -- Try to find a player to attribute (best effort)
    local playerName = nil
    for _, cname in pairs(coalition.side or {}) do end -- not available easily

    -- Attempt debit
    local ok = VGEcon.debit(coalition, item.price, playerName, itemId, item.reqRank)
    if not ok then return end

    trigger.action.outText(string.format("PURCHASED: %s for %d credits. Balance: %d",
        item.label, item.price, VGEcon.getBalance(coalition)), 12)

    -- Execute the spawn action
    VGEcon._executeShopAction(itemId, coalition)
end

function VGEcon._executeShopAction(itemId, coalition)
    local actions = {
        cap_f4 = function()
            trigger.action.outText("Phantoms on the way!", 12)
            SPAWN:New("F4CAP001"):InitLimit(2, 1):SpawnScheduled(30, 0.5)
        end,
        cap_f14 = function()
            trigger.action.outText("Tomcat on the prowl!", 12)
            SPAWN:New("F14CAP001"):InitLimit(2, 1):SpawnScheduled(30, 0.5)
        end,
        fac_o1 = function()
            trigger.action.outText("Bird Dog on point!", 12)
            SPAWN:New("O1FAC001"):InitLimit(1, 1):SpawnScheduled(30, 0.5)
        end,
        gar_a1 = function()
            trigger.action.outText("Raider inbound!", 12)
            SPAWN:New("A1GAR001"):InitLimit(4, 1):SpawnScheduled(30, 0.5)
        end,
        hkt_ah1 = function()
            trigger.action.outText("Cobra sweeping the deck!", 12)
            SPAWN:New("AH1HKT001"):InitLimit(2, 1):SpawnScheduled(30, 0.5)
        end,
        cas_ov10 = function()
            trigger.action.outText("Broncho out to pasture!", 12)
            SPAWN:New("OV10CAS001"):InitLimit(2, 1):SpawnScheduled(30, 0.5)
        end,
        anderson_armor = function()
            trigger.action.outText("Armor Group Deploying at Anderson!", 12)
            SPAWN:New("AndersonArmor"):InitLimit(4, 1):SpawnScheduled(30, 0.5)
        end,
        orote_armor = function()
            trigger.action.outText("Armor Group Deploying at Olf Orote!", 12)
            SPAWN:New("OroteArmor"):InitLimit(4, 1):SpawnScheduled(30, 0.5)
        end,
        lilypad_armor = function()
            trigger.action.outText("Armor Group Deploying at Firebase Lilypad!", 12)
            SPAWN:New("LilypadArmor"):InitLimit(4, 1):SpawnScheduled(30, 0.5)
        end,
        smoke_blue = function()
            trigger.action.outText("Blue smoke deployed.", 8)
            -- Would need player position - placeholder
        end,
        smoke_red = function()
            trigger.action.outText("Red smoke deployed.", 8)
        end,
        illum = function()
            trigger.action.outText("Illumination deployed.", 8)
        end,
        resupply_zone = function()
            trigger.action.outText("Resupply requested.", 10)
        end,
    }

    local action = actions[itemId]
    if action then
        local ok, err = pcall(action)
        if not ok then
            env.info("VG_Economy: Shop action error for " .. itemId .. ": " .. tostring(err))
        end
    end
end

-- ============================================================================
-- CTLD COST HOOK - Monkey-patch ciribob CTLD to check credits before spawning
-- ============================================================================

function VGEcon._hookCTLD()
    if not ctld then
        env.info("VG_Economy: CTLD not found, skipping cost hooks.")
        return
    end

    -- Save original functions
    local _origSpawnCrate = ctld.spawnCrate
    local _origLoadTroops = ctld.loadTroopsFromZone

    -- Hook spawnCrate: check cost before allowing crate spawn
    ctld.spawnCrate = function(_arguments)
        local _heli = ctld.getTransportUnit(_arguments[1])
        if _heli then
            local playerName = _heli:getPlayerName()
            local coalition = _heli:getCoalition()
            local crateType = ctld.crateLookupTable[tostring(_arguments[2])]
            if crateType then
                local unitName = crateType.unit or "Unknown"
                local priceData = VGEcon.CTLDPrices[unitName]
                if priceData then
                    local ok = VGEcon.debit(coalition, priceData.price, playerName, "CTLD: " .. unitName, priceData.reqRank)
                    if not ok then
                        ctld.displayMessageToGroup(_heli, string.format(
                            "Cannot afford %s! Costs %d credits. Coalition has %d.",
                            unitName, priceData.price, VGEcon.getBalance(coalition)), 10)
                        return
                    end
                    if priceData.price > 0 then
                        ctld.displayMessageToGroup(_heli, string.format(
                            "Spent %d credits on %s. Balance: %d",
                            priceData.price, unitName, VGEcon.getBalance(coalition)), 8)
                    end
                end
            end
        end
        return _origSpawnCrate(_arguments)
    end

    -- Hook loadTroopsFromZone: check cost before allowing troop load
    ctld.loadTroopsFromZone = function(_args)
        local _heli = ctld.getTransportUnit(_args[1])
        if _heli then
            local playerName = _heli:getPlayerName()
            local coalition = _heli:getCoalition()
            if playerName and coalition then
                -- Check if there's a cost for the troop type
                -- The troop type info isn't directly in _args for standard CTLD
                -- but we can apply a flat troop cost
                local troopCost = 0
                -- Try to find matching CTLD price entry
                for name, priceData in pairs(VGEcon.CTLDPrices) do
                    if string.find(name:lower(), "troop") then
                        troopCost = math.max(troopCost, 0) -- Use lowest troop cost
                        break
                    end
                end
                if troopCost > 0 then
                    local ok = VGEcon.debit(coalition, troopCost, playerName, "CTLD: troops")
                    if not ok then
                        ctld.displayMessageToGroup(_heli, string.format(
                            "Cannot afford troops! Need %d credits, have %d.",
                            troopCost, VGEcon.getBalance(coalition)), 10)
                        return false
                    end
                end
            end
        end
        return _origLoadTroops(_args)
    end

    env.info("VG_Economy: CTLD cost hooks installed.")
end

-- ============================================================================
-- WEAPON RESTRICTIONS - Remove modern weapons from warehouses
-- ============================================================================

function VGEcon._enforceWeaponRestrictions()
    if not VGEcon.WeaponRestrictionsEnabled then return end

    -- Use DCS warehouse API to remove restricted weapons from all blue airbases
    local airbases = world.getAirbases()
    if not airbases then return end

    for _, ab in ipairs(airbases) do
        local wh = ab:getWarehouse()
        if wh then
            for _, weaponId in ipairs(VGEcon.RestrictedWeapons) do
                pcall(function()
                    wh:removeItem(weaponId, 1000000)
                end)
            end

            -- Enforce smart weapon caps
            for weaponId, cap in pairs(VGEcon.SmartWeaponCaps) do
                pcall(function()
                    local current = wh:getItemCount(weaponId)
                    if current and current > cap then
                        wh:removeItem(weaponId, current - cap)
                    end
                end)
            end
        end
    end

    env.info("VG_Economy: Weapon restrictions enforced.")
end

-- ============================================================================
-- WAREHOUSE REFILL
-- ============================================================================

function VGEcon._refillWarehouses()
    local airbases = world.getAirbases()
    if not airbases then return end

    for _, ab in ipairs(airbases) do
        local coal = ab:getCoalition()
        if coal == 2 then -- Blue only (players)
            local wh = ab:getWarehouse()
            if wh then
                -- Add general resources
                pcall(function()
                    wh:addLiquid(0, 50000)  -- jet fuel
                end)

                -- Re-enforce caps after refill
                if VGEcon.WeaponRestrictionsEnabled then
                    for _, weaponId in ipairs(VGEcon.RestrictedWeapons) do
                        pcall(function()
                            wh:removeItem(weaponId, 1000000)
                        end)
                    end
                    for weaponId, cap in pairs(VGEcon.SmartWeaponCaps) do
                        pcall(function()
                            local current = wh:getItemCount(weaponId)
                            if current and current > cap then
                                wh:removeItem(weaponId, current - cap)
                            end
                        end)
                    end
                end
            end
        end
    end
end

-- ============================================================================
-- UTILITY FUNCTIONS
-- ============================================================================

function VGEcon._ensurePlayer(playerName, coalition)
    if not VGEcon._playerData[playerName] then
        VGEcon._playerData[playerName] = {
            earned = 0,
            spent = 0,
            coalition = coalition or 2,
            lastAirborne = nil,
        }
    end
    if coalition then
        VGEcon._playerData[playerName].coalition = coalition
    end
end

function VGEcon._checkRankUp(playerName)
    local pd = VGEcon._playerData[playerName]
    if not pd then return end
    local newRank = VGEcon.getPlayerRank(playerName)
    local oldRank = pd._lastRank or 1
    if newRank > oldRank then
        pd._lastRank = newRank
        local rankName = VGEcon.getPlayerRankName(playerName)
        trigger.action.outText(string.format(
            "*** %s has been PROMOTED to %s (Rank %d)! ***",
            playerName, rankName, newRank), 20)
    end
end

-- ============================================================================
-- PER-GROUP SHOP MENUS (Better version - per-coalition with buyer tracking)
-- ============================================================================
-- This alternative uses MENU_COALITION so each side has their own shop.
-- Uncomment and use this INSTEAD of the MENU_MISSION version above if preferred.

--[[
function VGEcon._createMenusCoalition()
    for _, coal in ipairs({1, 2}) do
        local coalName = coal == 2 and "BLUE" or "RED"
        local mainMenu = MENU_COALITION:New(coal, "Economy")

        MENU_COALITION_COMMAND:New(coal, "Check Balance", mainMenu, function()
            trigger.action.outTextForCoalition(coal,
                string.format("%s Balance: %d credits", coalName, VGEcon.getBalance(coal)), 10)
        end)

        MENU_COALITION_COMMAND:New(coal, "Show Ranks", mainMenu, function()
            VGEcon._showRank()
        end)

        local categories = {}
        for id, item in pairs(VGEcon.ShopPrices) do
            local cat = item.category or "Other"
            if not categories[cat] then categories[cat] = {} end
            table.insert(categories[cat], { id = id, item = item })
        end

        for catName, items in pairs(categories) do
            local catMenu = MENU_COALITION:New(coal, catName, mainMenu)
            for _, entry in ipairs(items) do
                local label = string.format("%s ($%d, Rank %d)", entry.item.label, entry.item.price, entry.item.reqRank)
                MENU_COALITION_COMMAND:New(coal, label, catMenu, function()
                    local ok = VGEcon.debit(coal, entry.item.price, nil, entry.id, entry.item.reqRank)
                    if ok then
                        trigger.action.outTextForCoalition(coal,
                            string.format("PURCHASED: %s for %d credits. Balance: %d",
                                entry.item.label, entry.item.price, VGEcon.getBalance(coal)), 12)
                        VGEcon._executeShopAction(entry.id, coal)
                    end
                end)
            end
        end
    end
end
]]--

-- ============================================================================
-- INITIALIZE ON LOAD
-- ============================================================================

-- Auto-initialize after a short delay to ensure all dependencies are loaded
mist.scheduleFunction(VGEcon.init, {}, timer.getTime() + 10)

env.info("VG_Economy.lua loaded. Will initialize in 10 seconds.")
