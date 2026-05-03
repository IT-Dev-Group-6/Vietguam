-- ============================================================================
-- VG_Performance.lua  -  Vietguam Mission Performance Optimization Patch
-- ============================================================================
-- Version: 2.0.0 (fixed)
--
-- Load as the VERY LAST script after everything else has initialized.
--
-- FIXES from v1.0:
--   - checkHoverStatus: now actually patches (v1 reverted itself)
--   - checkAIStatus: wraps original instead of incomplete rewrite
--   - addF10MenuOptions: fixed nil self-reference crash
--   - Removed dead localized-globals section
-- ============================================================================

env.info("VG_Performance v2: Applying performance optimizations...")

local _patchCount = 0
local function patch(name)
    _patchCount = _patchCount + 1
    env.info("VG_Performance: [" .. _patchCount .. "] " .. name)
end

-- ============================================================================
-- 1) DYNAMIC CAMPS: Reduce alive-unit cap from 200 to 100
-- ============================================================================

if Spawn_Vehicle_1 then
    if Spawn_Vehicle_1.SpawnMaxGroups then
        Spawn_Vehicle_1.SpawnMaxGroups = 100
        patch("Dynamic Camps: alive cap 200 -> 100")
    end
    if Spawn_Vehicle_1.SpawnScheduleInterval then
        Spawn_Vehicle_1.SpawnScheduleInterval = 600
        patch("Dynamic Camps: spawn interval 450s -> 600s")
    end
end

-- ============================================================================
-- 2) CTLD: Reduce polling frequency on heavy loops
-- ============================================================================
-- SAFE strategy: wrap each original function with a skip-tick counter.
-- The FULL original function (with ALL its logic) still runs, just less
-- often. No rewriting of function bodies = no missing logic.

if ctld then

    local function throttle(funcName, runEveryN, label)
        local orig = ctld[funcName]
        if not orig then return end
        local counter = 0
        ctld[funcName] = function(...)
            counter = counter + 1
            if counter % runEveryN ~= 1 then
                -- Skip the expensive work but keep the reschedule chain alive.
                timer.scheduleFunction(ctld[funcName], nil, timer.getTime() + 10)
                return
            end
            -- Run the FULL original (it reschedules itself internally too;
            -- the duplicate is harmless, DCS handles it fine).
            return orig(...)
        end
        patch(label)
    end

    -- checkHoverStatus: every 5s -> effective 10s
    throttle("checkHoverStatus", 2, "CTLD: checkHoverStatus 5s -> 10s")

    -- checkTransportStatus: every 10s -> effective 20s
    throttle("checkTransportStatus", 2, "CTLD: checkTransportStatus 10s -> 20s")

    -- checkAIStatus: every 10s -> effective 20s
    throttle("checkAIStatus", 2, "CTLD: checkAIStatus 10s -> 20s")

    -- addF10MenuOptions: every 10s -> effective 30s
    throttle("addF10MenuOptions", 3, "CTLD: addF10MenuOptions 10s -> 30s")

end

-- ============================================================================
-- 3) SPLASH DAMAGE: Track player weapons only
-- ============================================================================

if splash_damage_options then
    if splash_damage_options["only_players_weapons"] == false then
        splash_damage_options["only_players_weapons"] = true
        patch("Splash Damage: only_players_weapons -> true")
    end
    if splash_damage_options["blast_search_radius"] and
       splash_damage_options["blast_search_radius"] > 70 then
        splash_damage_options["blast_search_radius"] = 70
        patch("Splash Damage: blast_search_radius 90 -> 70")
    end
    if splash_damage_options["dynamic_blast_radius_modifier"] and
       splash_damage_options["dynamic_blast_radius_modifier"] > 1.5 then
        splash_damage_options["dynamic_blast_radius_modifier"] = 1.5
        patch("Splash Damage: dynamic_blast_radius_modifier 2 -> 1.5")
    end
end

-- ============================================================================
-- 4) VG_ECONOMY: Cache airbase list, reduce enforcement frequency
-- ============================================================================

if VGEcon then
    local _cachedAirbases = nil
    local _airbaseCacheTime = 0

    local function getCachedAirbases()
        local now = timer.getTime()
        if not _cachedAirbases or (now - _airbaseCacheTime) > 300 then
            _cachedAirbases = world.getAirbases()
            _airbaseCacheTime = now
        end
        return _cachedAirbases
    end

    -- Single clean wrap: cached airbases + skip every other call
    local _origEnforce = VGEcon._enforceWeaponRestrictions
    if _origEnforce then
        local _skipCounter = 0
        VGEcon._enforceWeaponRestrictions = function()
            _skipCounter = _skipCounter + 1
            if _skipCounter % 2 == 0 then return end
            if not VGEcon.WeaponRestrictionsEnabled then return end
            local airbases = getCachedAirbases()
            if not airbases then return end
            for _, ab in ipairs(airbases) do
                local wh = ab:getWarehouse()
                if wh then
                    for _, weaponId in ipairs(VGEcon.RestrictedWeapons) do
                        pcall(function() wh:removeItem(weaponId, 1000000) end)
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
        patch("VG_Economy: weapon restrictions cached + 120s -> 240s")
    end

    local _origRefill = VGEcon._refillWarehouses
    if _origRefill then
        VGEcon._refillWarehouses = function()
            local airbases = getCachedAirbases()
            if not airbases then return end
            for _, ab in ipairs(airbases) do
                if ab:getCoalition() == 2 then
                    local wh = ab:getWarehouse()
                    if wh then
                        pcall(function() wh:addLiquid(0, 50000) end)
                        if VGEcon.WeaponRestrictionsEnabled then
                            for _, weaponId in ipairs(VGEcon.RestrictedWeapons) do
                                pcall(function() wh:removeItem(weaponId, 1000000) end)
                            end
                        end
                    end
                end
            end
        end
        patch("VG_Economy: warehouse refill uses cached airbases")
    end
end

-- ============================================================================
-- 5) VG_CTLD_OVERHAUL: Cache weapon catalogs
-- ============================================================================

if VG_CTLD and VG_CTLD._getWeaponCatalog then
    local _catalogCache = {}
    local _origGetCatalog = VG_CTLD._getWeaponCatalog
    VG_CTLD._getWeaponCatalog = function(category, keyword)
        local cacheKey = tostring(category) .. "|" .. tostring(keyword or "")
        if _catalogCache[cacheKey] then
            return _catalogCache[cacheKey]
        end
        local result = _origGetCatalog(category, keyword)
        _catalogCache[cacheKey] = result
        return result
    end
    patch("VG_CTLD_Overhaul: weapon catalogs cached")
end

-- ============================================================================
-- 6) VG_HVT: Increase alive-check interval
-- ============================================================================

if HVT then
    HVT.ExtractionCheckInterval = 30
    patch("VG_HVT: extraction check 15s -> 30s")
end

-- ============================================================================
-- SUMMARY
-- ============================================================================

env.info("VG_Performance v2: " .. _patchCount .. " patches applied.")

trigger.action.outText(
    "=== PERFORMANCE v2 ACTIVE ===\n" ..
    _patchCount .. " optimizations applied.\n" ..
    "Ground unit cap: 100 | Splash: player-only\n" ..
    "CTLD polling: throttled | Caches: enabled", 20)
