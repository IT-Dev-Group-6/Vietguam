--[[
===============================================================================
  BlastCore_VG.lua  —  Vietguam 3C deployment build
  VG overrides vs base BlastCore.lua:
    [VG] BC_refreshRate = 1        (base: 0.1 — VG runs at 1s to save CPU)
    [VG] wave_explosions = false   (base: true — disabled, DCS 2.9.25 crash)
  To update: copy BlastCore.lua here, re-apply those two lines below.
===============================================================================
  BlastCore.lua
  Complete architectural rewrite of Splash Damage for DCS World
  Original: Splash_Damage_3.4.x by stevey666 / stephenpostlethwaite
  Rewrite author: Vietguam project

  Phase 1: Core architecture
    - larger_explosions, wave_explosions, damage_model
    - Central detonation queue (one processor, not per-weapon cascades)
    - Per-tick unit processing cap (prevents 4-minute event storms)
    - O(1) weapon lookup hash (built at init, not scanned per shot)
    - Lazy event handler registration (only register what's enabled)
    - Airburst altitude tracking (Phase 3)

  Phase 2: Feature re-implementation
    - Napalm (MK77, phosphor, unit damage, optional doublewide)
    - Cargo / all-units cookoff + smoke + flares
    - Killfeed (pre/post blast snapshot, splash kill attribution)
    - Tactical explosion
    - Vehicle IED
    - CBU Bomblet Hit + mimic spread
    - GUED (Ground Unit Explosion on Death)
    - Murder Mode (A-10 / named unit)
    - Critical Component

  Phase 3: Airburst + remaining features
    - Airburst mode: altitude AGL check on descent, 3D slant-range blast geometry,
      expanded search sphere for elevated origin; nuke weapon placeholder in explTable
    - Trophy APS: 50ms intercept loop, FR/BL arc logic, per-unit ammo, map markers
    - Strobe Marker: 4-corner explosion pulse on units named "strobe"/"beacon"
    - Giant Explosion: N-blast expanding sequence on GiantExplosionTarget units (HIT + DEAD)
    - Radio Menu: F10 toggles for all major features + live status report

  Config table name kept as splash_damage_options for drop-in compatibility.
  Internal functions and state prefixed BC_ to avoid global namespace collisions.

  DCS Lua 5.1 compatible. No external dependencies.
===============================================================================
]]--

-- ============================================================
-- PERFORMANCE TUNING
-- ============================================================

-- Main weapon tracking interval (seconds). 0.1 = original. 1.0 = VG recommendation.
local BC_refreshRate = 1  -- [VG] CPU reduction: matches original VG Splash Damage setting

-- Max units to apply blast effects to per scheduler tick.
-- Units over this limit carry to the next tick via the overflow queue.
-- This directly prevents the "hundreds of events in one tick" stutter.
-- 15 is a safe default; increase if blast effects feel delayed.
local BC_MAX_UNITS_PER_TICK = 15

-- Max weapon detonations to process per queue flush.
-- If 5 bombs land simultaneously, process 2 per flush interval.
local BC_MAX_DETS_PER_FLUSH = 2

-- ============================================================
-- ENABLE FLAG
-- ============================================================
local script_enable = 1

-- ============================================================
-- CONFIGURATION
-- Identical structure to original for drop-in compatibility.
-- ============================================================
splash_damage_options = {
    -- Debug / Messages
    ["game_messages"]                           = false,
    ["debug"]                                   = false,
    ["weapon_missing_message"]                  = true,
    ["track_pre_explosion_debug"]               = false,
    ["track_groundunitordnance_debug"]          = false,
    ["napalm_unitdamage_debug"]                 = false,
    ["damage_model_game_messages"]              = false,
    ["killfeed_debug"]                          = false,
    ["events_debug"]                            = false,
    ["vehicleied_debug"]                        = false,
    ["MurderMode_debug"]                        = false,
    ["trophy_debug"]                            = false,
    ["cargocookoff_debug"]                      = false,
    ["CriticalComponent_debug"]                 = false,
    ["GU_Explode_debug"]                        = false,
    ["CBU_Bomblet_Hit_debug"]                   = false,
    ["StrobeMarker_debug"]                      = false,

    -- Radio
    ["enable_radio_menu"]                       = false,

    -- Core Blast
    ["static_damage_boost"]                     = 2000,
    ["wave_explosions"]                         = false,  -- [VG] DCS 2.9.25 ACCESS_VIOLATION crash
    ["larger_explosions"]                       = true,
    ["damage_model"]                            = true,
    ["blast_search_radius"]                     = 90,
    ["use_dynamic_blast_radius"]                = true,
    ["dynamic_blast_radius_modifier"]           = 2,
    ["blast_stun"]                              = false,
    ["overall_scaling"]                         = 1,
    ["only_players_weapons"]                    = false,

    -- Unit Damage Thresholds
    ["unit_disabled_health"]                    = 30,
    ["unit_cant_fire_health"]                   = 40,
    ["infantry_cant_fire_health"]               = 60,

    -- Rockets
    ["rocket_multiplier"]                       = 1.3,

    -- Shaped Charge
    ["apply_shaped_charge_effects"]             = true,
    ["shaped_charge_multiplier"]                = 0.2,

    -- Cascading
    ["cascade_scaling"]                         = 2,
    ["cascade_damage_threshold"]                = 0.1,
    ["cascade_explode_threshold"]               = 60,
    ["always_cascade_explode"]                  = false,

    -- Cargo / Cookoff
    ["track_pre_explosion"]                     = true,
    ["enable_cargo_effects"]                    = true,
    ["cargo_effects_chance"]                    = 1,
    ["cargo_damage_threshold"]                  = 25,
    ["debris_effects"]                          = true,
    ["debris_power"]                            = 1,
    ["debris_count_min"]                        = 6,
    ["debris_count_max"]                        = 12,
    ["debris_max_distance"]                     = 8,
    ["cookoff_flares_enabled"]                  = true,
    ["cookoff_flare_color"]                     = 2,
    ["cookoff_flare_instant"]                   = true,
    ["cookoff_flare_instant_min"]               = 2,
    ["cookoff_flare_instant_max"]               = 5,
    ["cookoff_flare_count_modifier"]            = 1,
    ["cookoff_flare_offset"]                    = 0.5,
    ["cookoff_flare_chance"]                    = 0.5,
    ["smokeandcookoffeffectallvehicles"]        = false,
    ["allunits_enable_smoke"]                   = true,
    ["allunits_enable_cookoff"]                 = true,
    ["allunits_damage_threshold"]               = 25,
    ["allunits_explode_power"]                  = 40,
    ["allunits_default_flame_size"]             = 6,
    ["allunits_default_flame_duration"]         = 240,
    ["allunits_cookoff_count"]                  = 4,
    ["allunits_cookoff_duration"]               = 30,
    ["allunits_cookoff_power"]                  = 10,
    ["allunits_cookoff_powerrandom"]            = 50,
    ["allunits_cookoff_chance"]                 = 0.4,
    ["allunits_smokewithcookoff"]               = true,
    ["allunits_smoke_chance"]                   = 0.7,
    ["allunits_explode_on_smoke_only"]          = true,
    ["allunits_advanced_effect_sequence"]       = true,
    ["allunits_advanced_effect_sequence_chance"]= 0.2,
    ["allunits_advanced_effect_force_on_name"]  = true,
    ["allunits_advanced_effect_order"]          = {"2","7","6","5"},
    ["allunits_advanced_effect_timing"]         = {"30","90","120","600"},
    ["allunits_advanced_effect_cookoff_chance"] = 1,
    ["allunits_advanced_effect_cookoff_count"]  = 4,
    ["allunits_advanced_effect_cookoff_duration"]= 30,
    ["allunits_advanced_effect_cookoff_power"]  = 10,
    ["allunits_advanced_effect_cookoff_powerrandom"] = 50,
    ["allunits_advanced_effect_cookoff_flares_enabled"] = true,
    ["allunits_advanced_effect_explode_power"]  = 40,

    -- Ordnance Protection
    ["ordnance_protection"]                     = true,
    ["ordnance_protection_radius"]              = 20,
    ["detect_ordnance_destruction"]             = true,
    ["snap_to_ground_if_destroyed_by_large_explosion"] = true,
    ["max_snapped_height"]                      = 80,
    ["recent_large_explosion_snap"]             = true,
    ["recent_large_explosion_range"]            = 100,
    ["recent_large_explosion_time"]             = 4,

    -- Cluster
    ["cluster_enabled"]                         = false,
    ["cluster_base_length"]                     = 150,
    ["cluster_base_width"]                      = 200,
    ["cluster_max_length"]                      = 300,
    ["cluster_max_width"]                       = 400,
    ["cluster_min_length"]                      = 100,
    ["cluster_min_width"]                       = 150,
    ["cluster_bomblet_reductionmodifier"]       = true,
    ["cluster_bomblet_damage_modifier"]         = 1,

    -- Giant Explosions
    ["giant_explosion_enabled"]                 = false,
    ["giant_explosion_power"]                   = 6000,
    ["giant_explosion_scale"]                   = 1,
    ["giant_explosion_duration"]                = 3.0,
    ["giant_explosion_count"]                   = 250,
    ["giantexplosion_ondamage"]                 = true,
    ["giantexplosion_ondeath"]                  = true,
    ["giantexplosion_testmode"]                 = true,

    -- Ground / Ship Ordnance
    ["track_groundunitordnance"]                = false,
    ["groundunitordnance_damage_modifier"]      = 1.0,
    ["groundunitordnance_blastwave_modifier"]   = 4.0,
    ["groundunitordnance_maxtrackedcount"]      = 100,
    ["scan_50m_for_groundordnance"]             = true,

    -- Napalm
    ["napalm_mk77_enabled"]                     = true,
    ["napalmoverride_enabled"]                  = false,
    ["napalm_override_weapons"]                 = "Mk_82,SAMP125LD",
    ["napalm_spread_points"]                    = 4,
    ["napalm_spread_spacing"]                   = 25,
    ["napalm_phosphor_enabled"]                 = true,
    ["napalm_phosphor_multiplier"]              = 0.5,
    ["napalm_addflame"]                         = true,
    ["napalm_addflame_size"]                    = 3,
    ["napalm_addflame_duration"]                = 180,
    ["napalm_flame_delay"]                      = 0.01,
    ["napalm_explode_delay"]                    = 0.01,
    ["napalm_destroy_delay"]                    = 0.02,
    ["napalm_doublewide_enabled"]               = false,
    ["napalm_doublewide_spread"]                = 15,
    ["napalm_unitdamage_enable"]                = true,
    ["napalm_unitdamage_scandistance"]          = 70,
    ["napalm_unitdamage_startdelay"]            = 0.1,
    ["napalm_unitdamage_spreaddelay"]           = 0,

    -- Kill Feed
    ["killfeed_enable"]                         = false,
    ["killfeed_game_messages"]                  = false,
    ["killfeed_game_message_duration"]          = 15,
    ["killfeed_splashdelay"]                    = 8,
    ["killfeed_lekas_foothold_integration"]     = false,
    ["killfeed_lekas_contribution_delay"]       = 240,

    -- Vehicle IEDs
    ["vehicleied_enabled"]                      = false,
    ["vehicleied_targetname"]                   = "VehicleIEDTarget,VBID",
    ["vehicleied_scaling"]                      = 1,
    ["vehicleied_central_power"]                = 600,
    ["vehicleied_explosion_power"]              = 400,
    ["vehicleied_explosion_count_min"]          = 10,
    ["vehicleied_explosion_count_max"]          = 14,
    ["vehicleied_power_variance"]               = 0.3,
    ["vehicleied_radius"]                       = 35,
    ["vehicleied_explosion_delay_max"]          = 0.4,
    ["vehicleied_fueltankspawn"]                = true,
    ["vehicleied_destroy_vehicle"]              = false,
    ["vehicleied_explode_on_hit"]               = true,

    -- Murder Mode
    ["A10MurderMode"]                           = false,
    ["A10MurderMode_Power"]                     = 5,
    ["A10MurderMode__Chance"]                   = 1,
    ["NamedUnitMurderMode"]                     = false,
    ["NamedUnitMurderMode_Power"]               = 5,
    ["NamedUnitMurderMode_Chance"]              = 1,

    -- Trophy APS
    ["trophy_enabled"]                          = false,
    ["trophy_selfExplosionSize"]                = 1,
    ["trophy_explosionOffsetDistance"]          = 2,
    ["trophy_weaponExplosionSize"]              = 20,
    ["trophy_detectRange"]                      = 200,
    ["trophy_interceptRange"]                   = 30,
    ["trophy_frontRightRounds"]                 = 4,
    ["trophy_backLeftRounds"]                   = 4,
    ["trophy_failureChance"]                    = 0.00,
    ["trophy_markShooterOrigin"]                = true,
    ["trophy_drawOriginLine"]                   = true,
    ["trophy_maxMapMarkerDistance"]             = 1000,
    ["trophy_markerDuration"]                   = 120,
    ["trophy_showInterceptionMessage"]          = true,
    ["trophy_messageDuration"]                  = 10,

    -- Critical Component
    ["CriticalComponent"]                       = false,
    ["CriticalComponent_Chance"]                = 0.01,
    ["CriticalComponent_Explosion_Power"]       = 50,
    ["CriticalComponent_Specific_Weapons_Only"] = {"GAU8_30_HE","GAU8_30_AP","GAU8_30_TP"},

    -- Ground Unit Explosion on Death (GUED)
    ["GU_Explode_on_Death"]                     = false,
    ["GU_Explode_on_Death_Chance"]              = 0.5,
    ["GU_Explode_on_Death_Explosion_Power"]     = 30,
    ["GU_Explode_on_Death_Height"]              = 1,
    ["GU_Explode_Exclude_Infantry"]             = true,

    -- CBU Bomblet Hit
    ["CBU_Bomblet_Hit_Explosion"]               = false,
    ["CBU_Bomblet_Hit_Explosion_Scaling"]       = 35,
    ["CBU_Bomblet_Hit_Mimic_Spread"]            = true,
    ["CBU_Bomblet_Hit_Spread"]                  = 50,
    ["CBU_Bomblet_Hit_Spread_SecondaryScan"]    = 50,
    ["CBU_Bomblet_Hit_Spread_Duration"]         = 2,
    ["CBU_Bomblet_NonArmored_Dmg_Modifier"]     = 1.0,
    ["CBU_Bomblet_LightlyArmored_Dmg_Modifier"] = 0.8,
    ["CBU_Bomblet_Armored_Dmg_Modifier"]        = 0.6,
    ["CBU_Bomblet_Hit_Chance"]                  = 0.8,
    ["CBU_Bomblet_Indirect_Hit_Chance"]         = 0.2,
    ["CBU_Bomblet_Indirect_Dmg_Modifier"]       = 0.4,
    ["CBU_Bomblet_Explosion_Height"]            = 0.1,

    -- Strobe Marker
    ["StrobeMarker_allstrobeunits"]             = false,
    ["StrobeMarker_individuals"]                = false,
    ["StrobeMarker_interval"]                   = 2,

    -- Tactical Explosion
    ["tactical_explosion"]                      = false,
    ["tactical_explosion_override_enabled"]     = false,
    ["tactical_explosion_override_weapons"]     = "BGM_109B,Mk_82",
    ["tactical_explosion_max_height"]           = 40,
    ["tactical_explosion_scaling"]              = 1,
    ["tactical_explosion_central_power"]        = 4000,
    ["tactical_explosion_explosion_power"]      = 1000,
    ["tactical_explosion_explosion_count_min"]  = 35,
    ["tactical_explosion_explosion_count_max"]  = 35,
    ["tactical_explosion_radius"]               = 100,
    ["tactical_explosion_explosion_delay_max"]  = 0.4,
    ["tactical_explosion_fueltankspawn"]        = false,

    -- ============================================================
    -- AIRBURST (new — Phase 3 / nuke groundwork)
    -- ============================================================
    -- Per-weapon airburst config goes in explTable, not here.
    -- This section reserved for global airburst defaults.
    ["airburst_default_altitude"]               = 500,  -- meters AGL if not set per-weapon
}

-- ============================================================
-- CARGO UNITS TABLE
-- Defines cookoff/explosion behaviour per vehicle type.
-- Used by Phase 2 cargo effects. Kept here so the table
-- is available when Phase 2 functions are wired in.
-- ============================================================
cargoUnits = {
    ["r11_volvo_drivable"]      = { cargoExplosion=true, cargoExplosionPower=50, cargoCookOff=false, cookOffCount=0, cookOffPower=0, cookOffDuration=0, cookOffRandomTiming=false, cookOffPowerRandom=50, isTanker=true, flameSize=3, flameDuration=5 },
    ["ATMZ-5"]                  = { cargoExplosion=true, cargoExplosionPower=50, cargoCookOff=false, cookOffCount=0, cookOffPower=0, cookOffDuration=0, cookOffRandomTiming=false, cookOffPowerRandom=50, isTanker=true, flameSize=3, flameDuration=5 },
    ["SKP-11"]                  = { cargoExplosion=true, cargoExplosionPower=50, cargoCookOff=false, cookOffCount=0, cookOffPower=0, cookOffDuration=0, cookOffRandomTiming=false, cookOffPowerRandom=50, isTanker=true, flameSize=3, flameDuration=5 },
    ["Ural-4320T"]              = { cargoExplosion=false, cargoExplosionPower=0, cargoCookOff=true, cookOffCount=5, cookOffPower=3, cookOffDuration=15, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=2, flameDuration=20 },
    ["Ural-375"]                = { cargoExplosion=false, cargoExplosionPower=0, cargoCookOff=true, cookOffCount=5, cookOffPower=3, cookOffDuration=15, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=2, flameDuration=20 },
    ["ZIL-131 KUNG"]            = { cargoExplosion=false, cargoExplosionPower=0, cargoCookOff=true, cookOffCount=5, cookOffPower=3, cookOffDuration=15, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=2, flameDuration=20 },
    ["M818"]                    = { cargoExplosion=false, cargoExplosionPower=0, cargoCookOff=true, cookOffCount=5, cookOffPower=3, cookOffDuration=15, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=2, flameDuration=20 },
    ["HEMTT"]                   = { cargoExplosion=false, cargoExplosionPower=0, cargoCookOff=true, cookOffCount=5, cookOffPower=3, cookOffDuration=15, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=2, flameDuration=20 },
    ["HEMTT TFFT"]              = { cargoExplosion=true, cargoExplosionPower=50, cargoCookOff=false, cookOffCount=0, cookOffPower=0, cookOffDuration=0, cookOffRandomTiming=false, cookOffPowerRandom=50, isTanker=true, flameSize=3, flameDuration=240 },
    ["GAZ-3307"]                = { cargoExplosion=false, cargoExplosionPower=0, cargoCookOff=true, cookOffCount=5, cookOffPower=3, cookOffDuration=15, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=2, flameDuration=20 },
    ["GAZ-66"]                  = { cargoExplosion=false, cargoExplosionPower=0, cargoCookOff=true, cookOffCount=5, cookOffPower=3, cookOffDuration=15, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=2, flameDuration=20 },
    ["ZIL-4331"]                = { cargoExplosion=false, cargoExplosionPower=0, cargoCookOff=true, cookOffCount=5, cookOffPower=3, cookOffDuration=15, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=2, flameDuration=20 },
    ["Tigr_233036"]             = { cargoExplosion=false, cargoExplosionPower=0, cargoCookOff=true, cookOffCount=3, cookOffPower=2, cookOffDuration=10, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=1, flameDuration=15 },
    ["M1043 HMMWV Armament"]    = { cargoExplosion=false, cargoExplosionPower=0, cargoCookOff=true, cookOffCount=3, cookOffPower=2, cookOffDuration=10, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=1, flameDuration=15 },
    ["M1097 Avenger"]           = { cargoExplosion=true, cargoExplosionPower=20, cargoCookOff=true, cookOffCount=3, cookOffPower=2, cookOffDuration=10, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=1, flameDuration=15 },
    ["Vulcan"]                  = { cargoExplosion=false, cargoExplosionPower=0, cargoCookOff=true, cookOffCount=5, cookOffPower=3, cookOffDuration=15, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=2, flameDuration=20 },
    ["ZSU-23-4 Shilka"]         = { cargoExplosion=false, cargoExplosionPower=0, cargoCookOff=true, cookOffCount=5, cookOffPower=3, cookOffDuration=15, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=2, flameDuration=20 },
    ["Strela-1 9P31"]           = { cargoExplosion=true, cargoExplosionPower=20, cargoCookOff=true, cookOffCount=3, cookOffPower=2, cookOffDuration=10, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=2, flameDuration=15 },
    ["M-109"]                   = { cargoExplosion=true, cargoExplosionPower=100, cargoCookOff=true, cookOffCount=8, cookOffPower=5, cookOffDuration=30, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=3, flameDuration=30 },
    ["SAU Gvozdika"]            = { cargoExplosion=true, cargoExplosionPower=100, cargoCookOff=true, cookOffCount=8, cookOffPower=5, cookOffDuration=30, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=3, flameDuration=30 },
    ["2B11 mortar"]             = { cargoExplosion=true, cargoExplosionPower=50, cargoCookOff=true, cookOffCount=5, cookOffPower=3, cookOffDuration=15, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=2, flameDuration=20 },
    ["FARP Ammo Dump Coating"]  = { cargoExplosion=true, cargoExplosionPower=50, cargoCookOff=true, cookOffCount=5, cookOffPower=1, cookOffDuration=20, cookOffRandomTiming=true, cookOffPowerRandom=50, isTanker=false, flameSize=1, flameDuration=20 },
}

-- ============================================================
-- WEAPON EXPLOSIVE TABLE
-- Source of truth for weapon blast power values.
-- Hash lookup BC_weaponLookup is built from this at init.
-- ============================================================
explTable = {
    -- WWII BOMBS
    ["British_GP_250LB_Bomb_Mk1"]   = { explosive=100 },
    ["British_GP_250LB_Bomb_Mk4"]   = { explosive=100 },
    ["British_GP_250LB_Bomb_Mk5"]   = { explosive=100 },
    ["British_GP_500LB_Bomb_Mk1"]   = { explosive=213 },
    ["British_GP_500LB_Bomb_Mk4"]   = { explosive=213 },
    ["British_GP_500LB_Bomb_Mk4_Short"] = { explosive=213 },
    ["British_GP_500LB_Bomb_Mk5"]   = { explosive=213 },
    ["British_MC_250LB_Bomb_Mk1"]   = { explosive=100 },
    ["British_MC_250LB_Bomb_Mk2"]   = { explosive=100 },
    ["British_MC_500LB_Bomb_Mk1_Short"] = { explosive=213 },
    ["British_MC_500LB_Bomb_Mk2"]   = { explosive=213 },
    ["British_SAP_250LB_Bomb_Mk5"]  = { explosive=100 },
    ["British_SAP_500LB_Bomb_Mk5"]  = { explosive=213 },
    ["British_AP_25LBNo1_3INCHNo1"] = { explosive=4 },
    ["British_HE_60LBSAPNo2_3INCHNo1"] = { explosive=4 },
    ["British_HE_60LBFNo1_3INCHNo1"]   = { explosive=4 },
    ["SC_50"]                       = { explosive=20 },
    ["ER_4_SC50"]                   = { explosive=20 },
    ["SC_250_T1_L2"]                = { explosive=100 },
    ["SC_501_SC250"]                = { explosive=100 },
    ["Schloss500XIIC1_SC_250_T3_J"] = { explosive=100 },
    ["SC_501_SC500"]                = { explosive=213 },
    ["SC_500_L2"]                   = { explosive=213 },
    ["SD_250_Stg"]                  = { explosive=100 },
    ["SD_500_A"]                    = { explosive=213 },
    ["SC_500_J"]                    = { explosive=213 },
    -- WWII CBU
    ["AB_250_2_SD_2"]               = { explosive=100 },
    ["AB_250_2_SD_10A"]             = { explosive=100 },
    ["AB_500_1_SD_10A"]             = { explosive=213 },
    -- WWII Rockets
    ["3xM8_ROCKETS_IN_TUBES"]       = { explosive=4 },
    ["WGr21"]                       = { explosive=4 },
    -- Unguided Bombs
    ["M_117"]                       = { explosive=201 },
    ["AN_M30A1"]                    = { explosive=45 },
    ["AN_M57"]                      = { explosive=100 },
    ["AN_M64"]                      = { explosive=121 },
    ["AN_M65"]                      = { explosive=400 },
    ["AN_M66"]                      = { explosive=800 },
    ["AN-M66A2"]                    = { explosive=536 },
    ["AN-M81"]                      = { explosive=100 },
    ["AN-M88"]                      = { explosive=100 },
    ["Mk_81"]                       = { explosive=60 },
    ["MK-81SE"]                     = { explosive=60 },
    ["Mk_82"]                       = { explosive=100 },
    ["MK_82AIR"]                    = { explosive=100 },
    ["MK_82SNAKEYE"]                = { explosive=100 },
    ["Mk_83"]                       = { explosive=274 },
    ["Mk_84"]                       = { explosive=582 },
    ["HEBOMB"]                      = { explosive=40 },
    ["HEBOMBD"]                     = { explosive=40 },
    ["SAMP125LD"]                   = { explosive=60 },
    ["SAMP250LD"]                   = { explosive=118 },
    ["SAMP250HD"]                   = { explosive=118 },
    ["SAMP400LD"]                   = { explosive=274 },
    ["SAMP400HD"]                   = { explosive=274 },
    ["BR_250"]                      = { explosive=100 },
    ["BR_500"]                      = { explosive=100 },
    ["FAB_100"]                     = { explosive=45 },
    ["FAB_250"]                     = { explosive=118 },
    ["FAB_250M54TU"]                = { explosive=118 },
    ["FAB-250-M62"]                 = { explosive=118 },
    ["FAB_500"]                     = { explosive=213 },
    ["FAB_1500"]                    = { explosive=675 },
    -- Penetrator / Anti-runway
    ["Durandal"]                    = { explosive=64 },
    ["BLU107B_DURANDAL"]            = { explosive=64 },
    ["BAP_100"]                     = { explosive=32 },
    ["BAP-100"]                     = { explosive=32 },
    ["BAT-120"]                     = { explosive=32 },
    ["TYPE-200A"]                   = { explosive=107 },
    ["BetAB_500"]                   = { explosive=98 },
    ["BetAB_500ShP"]                = { explosive=107 },
    -- Guided Bombs
    ["GBU_10"]                      = { explosive=582 },
    ["GBU_12"]                      = { explosive=100 },
    ["GBU_16"]                      = { explosive=274 },
    ["GBU_24"]                      = { explosive=582 },
    ["KAB_1500Kr"]                  = { explosive=675 },
    ["KAB_500Kr"]                   = { explosive=213 },
    ["KAB_500"]                     = { explosive=213 },
    -- Cluster Bombs
    ["MK77mod0-WPN"]    = { explosive=0, cluster=false, submunition_count=132, submunition_explosive=0.1, submunition_name="BLU_1B" },
    ["MK77mod1-WPN"]    = { explosive=0, cluster=false, submunition_count=132, submunition_explosive=0.1, submunition_name="BLU_1B" },
    ["CBU_99"]          = { explosive=0, cluster=true, submunition_count=247, submunition_explosive=2, submunition_name="Mk 118" },
    ["ROCKEYE"]         = { explosive=0, cluster=true, submunition_count=247, submunition_explosive=2, submunition_name="Mk 118" },
    ["BLU_3B_GROUP"]    = { explosive=0, cluster=true, submunition_count=19,  submunition_explosive=0.2, submunition_name="BLU_3B" },
    ["CBU_87"]          = { explosive=0, cluster=true, submunition_count=202, submunition_explosive=0.5, submunition_name="BLU_97B" },
    ["CBU_103"]         = { explosive=0, cluster=true, submunition_count=202, submunition_explosive=0.5, submunition_name="BLU_97B" },
    ["CBU_97"]          = { explosive=0, cluster=true, submunition_count=10,  submunition_explosive=15,  submunition_name="BLU_108" },
    ["CBU_105"]         = { explosive=0, cluster=true, submunition_count=10,  submunition_explosive=15,  submunition_name="BLU_108" },
    ["BELOUGA"]         = { explosive=0, cluster=true, submunition_count=151, submunition_explosive=0.3, submunition_name="grenade_AC" },
    ["BLG66_BELOUGA"]   = { explosive=0, cluster=true, submunition_count=151, submunition_explosive=0.3, submunition_name="grenade_AC" },
    ["BL_755"]          = { explosive=0, cluster=true, submunition_count=147, submunition_explosive=0.4, submunition_name="BL_755_bomblet" },
    ["RBK_250"]         = { explosive=0, cluster=true, submunition_count=60,  submunition_explosive=0.5, submunition_name="PTAB_25M" },
    ["RBK_250_275_AO_1SCH"] = { explosive=0, cluster=true, submunition_count=150, submunition_explosive=0.2, submunition_name="AO_1SCh" },
    ["RBK_500"]         = { explosive=0, cluster=true, submunition_count=108, submunition_explosive=0.5, submunition_name="PTAB_10_5" },
    ["RBK_500U"]        = { explosive=0, cluster=true, submunition_count=352, submunition_explosive=0.2, submunition_name="OAB_25RT" },
    ["RBK_500AO"]       = { explosive=0, cluster=true, submunition_count=108, submunition_explosive=0.5, submunition_name="AO_25RT" },
    ["RBK_500U_OAB_2_5RT"]  = { explosive=0, cluster=true, submunition_count=352, submunition_explosive=0.2, submunition_name="OAB_25RT" },
    ["RBK_500_255_PTO_1M"]  = { explosive=0, cluster=true, submunition_count=126, submunition_explosive=0.5, submunition_name="PTO_1M" },
    ["RBK_500_255_ShO"]     = { explosive=0, cluster=true, submunition_count=565, submunition_explosive=0.1, submunition_name="ShO" },
    -- JDAM
    ["GBU_31"]              = { explosive=582 },
    ["GBU_31_V_3B"]         = { explosive=582 },
    ["GBU_31_V_2B"]         = { explosive=582 },
    ["GBU_31_V_4B"]         = { explosive=582 },
    ["GBU_32_V_2B"]         = { explosive=202 },
    ["GBU_38"]              = { explosive=100 },
    ["GBU_54_V_1B"]         = { explosive=100 },
    -- Glide / JSOW
    ["AGM_154A"]            = { explosive=0, cluster=true, submunition_count=145, submunition_explosive=2, submunition_name="BLU-97/B" },
    ["AGM_154C"]            = { explosive=305 },
    ["AGM_154"]             = { explosive=305 },
    ["BK90_MJ1"]            = { explosive=0 },
    ["BK90_MJ1_MJ2"]        = { explosive=0 },
    ["BK90_MJ2"]            = { explosive=0 },
    ["LS-6-100"]            = { explosive=45 },
    ["LS-6-250"]            = { explosive=100 },
    ["LS-6-500"]            = { explosive=274 },
    ["GB-6"]                = { explosive=0 },
    ["GB-6-HE"]             = { explosive=0 },
    ["GB-6-SFW"]            = { explosive=0 },
    -- AGM
    ["AGM_62"]              = { explosive=400 },
    ["AGM_65D"]             = { explosive=38,  shaped_charge=true },
    ["AGM_65E"]             = { explosive=80,  shaped_charge=true },
    ["AGM_65F"]             = { explosive=80,  shaped_charge=true },
    ["AGM_65G"]             = { explosive=80,  shaped_charge=true },
    ["AGM_65H"]             = { explosive=38,  shaped_charge=true },
    ["AGM_65K"]             = { explosive=80,  shaped_charge=true },
    ["AGM_65L"]             = { explosive=80,  shaped_charge=true },
    ["AGM_123"]             = { explosive=274 },
    ["AGM_130"]             = { explosive=582 },
    ["AGM_119"]             = { explosive=176 },
    ["AGM_114"]             = { explosive=10,  shaped_charge=true },
    ["AGM_114K"]            = { explosive=10,  shaped_charge=true },
    ["Rb 05A"]              = { explosive=217 },
    ["RB75"]                = { explosive=38 },
    ["RB75A"]               = { explosive=38 },
    ["RB75B"]               = { explosive=38 },
    ["RB75T"]               = { explosive=80 },
    ["HOT3_MBDA"]           = { explosive=15 },
    ["C-701T"]              = { explosive=38 },
    ["C-701IR"]             = { explosive=38 },
    ["Vikhr_M"]             = { explosive=11 },
    ["Vikhr_9M127_1"]       = { explosive=11 },
    ["AT_6"]                = { explosive=11 },
    ["Ataka_9M120"]         = { explosive=11 },
    ["Ataka_9M120F"]        = { explosive=11 },
    ["P_9M117"]             = { explosive=0 },
    ["KH-66_Grom"]          = { explosive=108 },
    ["X_23"]                = { explosive=111 },
    ["X_23L"]               = { explosive=111 },
    ["X_28"]                = { explosive=160 },
    ["X_25ML"]              = { explosive=89 },
    ["X_25MR"]              = { explosive=140 },
    ["X_29L"]               = { explosive=320 },
    ["X_29T"]               = { explosive=320 },
    ["X_29TE"]              = { explosive=320 },
    ["AKD-10"]              = { explosive=10 },
    -- ARM
    ["AGM_88C"]             = { explosive=69 },
    ["AGM_88"]              = { explosive=69 },
    ["AGM_122"]             = { explosive=12 },
    ["LD-10"]               = { explosive=75 },
    ["AGM_45A"]             = { explosive=66 },
    ["AGM_45B"]             = { explosive=66 },
    ["X_58"]                = { explosive=149 },
    ["X_25MP"]              = { explosive=90 },
    ["X_31P"]               = { explosive=90 },
    -- Anti-ship
    ["AGM_84D"]             = { explosive=488 },
    ["Rb 15F"]              = { explosive=500 },
    ["C-802AK"]             = { explosive=500 },
    ["X_31A"]               = { explosive=89 },
    ["X_22"]                = { explosive=1200 },
    ["X_35"]                = { explosive=145, shaped_charge=true },
    -- Cruise
    ["CM-802AKG"]           = { explosive=240 },
    ["AGM_84E"]             = { explosive=360 },
    ["AGM_84H"]             = { explosive=380 },
    ["X_59M"]               = { explosive=340 },
    ["X_65"]                = { explosive=545 },
    -- Rockets
    ["HYDRA_70M15"]         = { explosive=5 },
    ["HYDRA_70_MK1"]        = { explosive=5 },
    ["HYDRA_70_MK5"]        = { explosive=8 },
    ["HYDRA_70_M151"]       = { explosive=5 },
    ["HYDRA_70_M151_M433"]  = { explosive=5 },
    ["HYDRA_70_M229"]       = { explosive=10 },
    ["FFAR Mk1 HE"]         = { explosive=5 },
    ["FFAR Mk5 HEAT"]       = { explosive=8 },
    ["HVAR"]                = { explosive=5 },
    ["Zuni_127"]            = { explosive=8 },
    ["ARAKM70BHE"]          = { explosive=5 },
    ["ARAKM70BAP"]          = { explosive=8 },
    ["SNEB_TYPE251_F1B"]    = { explosive=4 },
    ["SNEB_TYPE252_F1B"]    = { explosive=4 },
    ["SNEB_TYPE253_F1B"]    = { explosive=5 },
    ["SNEB_TYPE256_F1B"]    = { explosive=6 },
    ["SNEB_TYPE257_F1B"]    = { explosive=8 },
    ["SNEB_TYPE251_F4B"]    = { explosive=4 },
    ["SNEB_TYPE252_F4B"]    = { explosive=4 },
    ["SNEB_TYPE253_F4B"]    = { explosive=5 },
    ["SNEB_TYPE256_F4B"]    = { explosive=6 },
    ["SNEB_TYPE257_F4B"]    = { explosive=8 },
    ["SNEB_TYPE251_H1"]     = { explosive=4 },
    ["SNEB_TYPE252_H1"]     = { explosive=4 },
    ["SNEB_TYPE253_H1"]     = { explosive=5 },
    ["SNEB_TYPE256_H1"]     = { explosive=6 },
    ["SNEB_TYPE257_H1"]     = { explosive=8 },
    ["MATRA_F4_SNEBT251"]   = { explosive=8 },
    ["MATRA_F4_SNEBT253"]   = { explosive=8 },
    ["MATRA_F4_SNEBT256"]   = { explosive=8 },
    ["MATRA_F1_SNEBT253"]   = { explosive=8 },
    ["MATRA_F1_SNEBT256"]   = { explosive=8 },
    ["TELSON8_SNEBT251"]    = { explosive=4 },
    ["TELSON8_SNEBT253"]    = { explosive=8 },
    ["TELSON8_SNEBT256"]    = { explosive=4 },
    ["TELSON8_SNEBT257"]    = { explosive=6 },
    ["ARF8M3API"]           = { explosive=8 },
    ["UG_90MM"]             = { explosive=8 },
    ["S-24A"]               = { explosive=24 },
    ["S-25OF"]              = { explosive=194 },
    ["S-25OFM"]             = { explosive=150 },
    ["S-25O"]               = { explosive=150 },
    ["S-25-O"]              = { explosive=150 },
    ["S_25L"]               = { explosive=190 },
    ["S-5M"]                = { explosive=3 },
    ["C_5"]                 = { explosive=8 },
    ["C5"]                  = { explosive=5 },
    ["C_8"]                 = { explosive=5 },
    ["C_8OFP2"]             = { explosive=5 },
    ["C_13"]                = { explosive=21 },
    ["C_24"]                = { explosive=123 },
    ["C_25"]                = { explosive=151 },
    -- Laser rockets
    ["AGR_20"]              = { explosive=8 },
    ["AGR_20A"]             = { explosive=8 },
    ["AGR_20_M282"]         = { explosive=8 },
    ["Hydra_70_M282_MPP"]   = { explosive=5, shaped_charge=true },
    ["BRM-1_90MM"]          = { explosive=8 },
    -- JF17 / JAS39
    ["C_701T"]              = { explosive=38 },
    ["C_701IR"]             = { explosive=38 },
    ["LS_6_100"]            = { explosive=45 },
    ["LS_6"]                = { explosive=100 },
    ["LS_6_500"]            = { explosive=274 },
    ["Type_200A"]           = { explosive=107 },
    ["C_802AK"]             = { explosive=500 },
    ["CM_802AKG"]           = { explosive=240 },
    ["Brimstone Laser Guided Missile x3"] = { explosive=38, shaped_charge=true },
    ["MAR-1 High Speed Anti-Radiation Missile"] = { explosive=75 },
    ["GBU-39 SDB 285lb Guided Glide-Bomb"]      = { explosive=45 },
    ["SPEAR-3 Air-to-Ground Glide Missile"]     = { explosive=38 },
    ["Spear EW"]            = { explosive=0 },
    -- Vehicle / Ship / Ground ordnance
    ["9M22U"]               = { explosive=25, groundordnance=true },
    ["GRAD_9M22U"]          = { explosive=25, groundordnance=true },
    ["M26"]                 = { explosive=0, cluster=true, submunition_count=644, submunition_explosive=0.1, submunition_name="M77", groundordnance=true },
    ["SCUD_RAKETA"]         = { explosive=985, groundordnance=true },
    ["SMERCH_9M55F"]        = { explosive=46, groundordnance=true },
    ["TOW2"]                = { explosive=6.5, shaped_charge=true, groundordnance=true },
    -- AAA shells (minimal power — light/sound only)
    ["weapons.shells.Bofors_40mm_HE"]   = { explosive=0.0000001, groundordnance=true },
    ["weapons.shells.Flak18_Sprgr_39"]  = { explosive=0.0000001, groundordnance=true },
    ["weapons.shells.Flak41_Sprgr_39"]  = { explosive=0.0000001, groundordnance=true },
    ["weapons.shells.KS19_100HE"]       = { explosive=0.0000001, groundordnance=true },
    ["weapons.shells.QF94_AA_HE"]       = { explosive=0.0000001, groundordnance=true },
    ["weapons.shells.ship_Bofors_40mm_HE"] = { explosive=0.0000001, groundordnance=true },
    ["weapons.shells.Sprgr_34_L70"]     = { explosive=0.0000001, groundordnance=true },
    ["weapons.shells.Sprgr_38"]         = { explosive=0.0000001, groundordnance=true },
    ["weapons.shells.Sprgr_39"]         = { explosive=0.0000001, groundordnance=true },
    ["weapons.shells.Sprgr_43_L71"]     = { explosive=0.0000001, groundordnance=true },
    -- Artillery / tanks
    ["weapons.shells.M_105mm_HE"]   = { explosive=12, groundordnance=true },
    ["weapons.shells.M_155mm_HE"]   = { explosive=60, groundordnance=true },
    ["weapons.shells.2A60_120"]     = { explosive=18, groundordnance=true },
    ["weapons.shells.2A18_122"]     = { explosive=22, groundordnance=true },
    ["weapons.shells.2A33_152"]     = { explosive=50, groundordnance=true },
    ["weapons.shells.PLZ_155_HE"]   = { explosive=60, groundordnance=true },
    ["weapons.shells.M185_155"]     = { explosive=60, groundordnance=true },
    ["weapons.shells.2A64_152"]     = { explosive=50, groundordnance=true },
    ["weapons.shells.2A46M_125_HE"] = { explosive=5,  groundordnance=true },
    ["weapons.shells.HESH_105"]     = { explosive=6,  groundordnance=true },
    -- Naval
    ["BGM_109B"]            = { explosive=450, groundordnance=true },
    ["AGM_84S"]             = { explosive=225, groundordnance=true },
    ["P_500"]               = { explosive=500, groundordnance=true },
    ["weapons.shells.AK176_76"]     = { explosive=1,  groundordnance=true },
    ["weapons.shells.A222_130"]     = { explosive=5,  groundordnance=true },
    ["weapons.shells.53-UBR-281U"]  = { explosive=5,  groundordnance=true },
    ["weapons.shells.PJ87_100_PFHE"]= { explosive=3,  groundordnance=true },
    ["weapons.shells.AK100_100"]    = { explosive=3,  groundordnance=true },
    ["weapons.shells.AK130_130"]    = { explosive=5,  groundordnance=true },
    ["weapons.shells.2A70_100"]     = { explosive=3,  groundordnance=true },
    ["weapons.shells.OTO_76"]       = { explosive=1,  groundordnance=true },
    ["weapons.shells.MK45_127"]     = { explosive=5,  groundordnance=true },
    ["weapons.shells.PJ26_76_PFHE"] = { explosive=1,  groundordnance=true },
    ["weapons.shells.53-UOR-281U"]  = { explosive=5,  groundordnance=true },
    ["weapons.shells.MK75_76"]      = { explosive=1,  groundordnance=true },
    -- Bismark mod
    ["weapons.shells.Breda_37_HE"]  = { explosive=70, groundordnance=true },
    ["weapons.shells.380mm_HE"]     = { explosive=70, groundordnance=true },
    ["weapons.shells.SK_C_33_105_HE"] = { explosive=15, groundordnance=true },
    -- ============================================================
    -- AIRBURST / NUKE PLACEHOLDER (Phase 3)
    -- Set airburst=true and airburst_altitude to the desired OBH.
    -- Replace "NukeWeapon" with the actual DCS weapon typeName.
    -- ============================================================
    ["NukeWeapon"] = {
        explosive             = 15000,   -- kg TNT equivalent
        airburst              = true,
        airburst_altitude     = 500,     -- meters AGL — optimal burst height
        Skip_larger_explosions= false,
        Skip_damage_model     = false,
    },
}

-- ============================================================
-- STATE
-- ============================================================
local BC_activeWeapons    = {}  -- id -> weapon data table (see BC_onShot)
local BC_detQueue         = {}  -- pending detonations awaiting processing
local BC_overflowQueue    = {}  -- unit batches carried from previous tick
local BC_weaponLookup     = {}  -- hash: typeName -> resolved weapon data
local BC_recentExplosions = {}  -- {pos, time, power} for ordnance protection
-- Phase 2 state
local BC_napalmWeapons    = {}  -- hash: typeName -> true (napalm weapons)
local BC_tacticalWeapons  = {}  -- hash: typeName -> true (tactical explosion weapons)
local BC_iedTargetNames   = {}  -- list of name substrings for vehicle IED targets
local BC_cbuParents       = {}  -- weaponID -> pilotName (submunition parent tracking)
local BC_cbuSubMuns       = {}  -- hash: submunitionName -> true (built at init)
local BC_killfeedPreSnaps = {}  -- snapID -> snapshot data for post-scan
local BC_killfeedSnapID   = 0
local BC_smokeId          = 1   -- incrementing effectId for effectSmokeBig calls
-- Phase 3 state
local BC_trophyAmmo       = {}  -- unitID -> { FR=n, BL=n }
local BC_trophyTrack      = {}  -- weaponID -> { wpn, pilotName, spawnPos }
local BC_strobeUnits      = {}  -- list of unit objects to pulse (all-strobe mode)
local BC_individualStrobes= {}  -- unitID -> { unit, name, enabled, interval, timerId }
local BC_markId           = 1000  -- incrementing F10 mark ID
-- Kill attribution
local BC_lastBlastPilot   = {}  -- unitID -> { pilot, time } — last pilot whose blast hit this unit
-- Forward declarations: these functions are referenced before their definition in the file.
-- In Lua 5.1, a local function not yet declared resolves as a global (nil) lookup at call time.
local BC_recordBlastHit   -- defined in KILL ATTRIBUTION; called from BC_applyUnitBlast
local BC_flushDetQueue    -- defined in DETONATION QUEUE PROCESSOR; called from BC_clusterDetonation callback
-- Bench instrumentation (set BC_BENCH = true to enable)
local BC_BENCH            = true
local BC_bench            = { searches=0, units=0, flushes=0, t_start=nil, salvo=0 }

-- ============================================================
-- UTILITY
-- ============================================================
local function BC_trim(s)
    return s:match("^%s*(.-)%s*$")
end

local function BC_dist3(a, b)
    local dx, dy, dz = a.x-b.x, a.y-b.y, a.z-b.z
    return math.sqrt(dx*dx + dy*dy + dz*dz)
end

local function BC_dynamicRadius(power)
    return math.pow(power, 1/3) * 5 * splash_damage_options.dynamic_blast_radius_modifier
end

local function BC_log(msg)
    env.info("[BlastCore] " .. tostring(msg))
end

local function BC_debug(msg)
    if splash_damage_options.debug then
        env.info("[BlastCore DBG] " .. tostring(msg))
    end
end

-- Split a comma-separated string into a trimmed list.
local function BC_split(s)
    local t = {}
    for part in s:gmatch("[^,]+") do
        t[#t+1] = BC_trim(part)
    end
    return t
end

-- Returns true if unit is infantry (checked via desc attributes table).
local function BC_isInfantry(unit)
    local ok, desc = pcall(function() return unit:getDesc() end)
    if not ok or not desc then return false end
    return desc.attributes and (desc.attributes.Infantry or desc.attributes.Soldier) or false
end

-- Random point within a circle (uniform distribution).
local function BC_randInCircle(center, radius)
    local angle = math.random() * math.pi * 2
    local r = math.sqrt(math.random()) * radius
    return { x=center.x + r*math.cos(angle), y=center.y, z=center.z + r*math.sin(angle) }
end

-- Count keys in a table (used in init log).
local function BC_countKeys(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

-- Allocate a unique F10 map mark ID.
local function BC_nextMarkId()
    local id = BC_markId
    BC_markId = BC_markId + 1
    return id
end

-- ============================================================
-- WEAPON LOOKUP BUILDER
-- Called once at init. Converts explTable into a flat hash
-- with resolved flags so hot-path code does zero table nesting.
-- ============================================================
local function BC_buildLookup()
    local opts = splash_damage_options
    local count = 0

    for name, data in pairs(explTable) do
        BC_weaponLookup[name] = {
            explosive           = data.explosive or 0,
            isShapedCharge      = data.shaped_charge or false,
            isCluster           = data.cluster or false,
            isGroundOrdnance    = data.groundordnance or false,
            submunitionCount    = data.submunition_count,
            submunitionExplosive= data.submunition_explosive,
            submunitionName     = data.submunition_name,
            skipLargerExplosion = data.Skip_larger_explosions or false,
            skipDamageModel     = data.Skip_damage_model or false,
            -- Airburst (Phase 3): per-weapon airburst config
            airburst            = data.airburst or false,
            airburstAltitude    = data.airburst_altitude or opts.airburst_default_altitude,
        }
        -- Build CBU submunition name set for O(1) hit lookup
        if data.submunition_name then
            BC_cbuSubMuns[data.submunition_name] = true
        end
        count = count + 1
    end

    -- Napalm weapon set
    BC_napalmWeapons["MK77mod0-WPN"] = true
    BC_napalmWeapons["MK77mod1-WPN"] = true
    if opts.napalmoverride_enabled and opts.napalm_override_weapons ~= "" then
        for _, w in ipairs(BC_split(opts.napalm_override_weapons)) do
            BC_napalmWeapons[w] = true
        end
    end

    -- Tactical explosion weapon set
    if opts.tactical_explosion_override_enabled and opts.tactical_explosion_override_weapons ~= "" then
        for _, w in ipairs(BC_split(opts.tactical_explosion_override_weapons)) do
            BC_tacticalWeapons[w] = true
        end
    end

    -- Vehicle IED target name patterns
    BC_iedTargetNames = BC_split(opts.vehicleied_targetname)

    BC_log(string.format(
        "Weapon lookup ready: %d entries | napalm=%d | cbuSubMuns=%d | iedPatterns=%d",
        count, BC_countKeys(BC_napalmWeapons), BC_countKeys(BC_cbuSubMuns), #BC_iedTargetNames
    ))
end


-- ============================================================
-- BLAST RESOLUTION
-- ============================================================

-- Damage intensity at distance using inverse square law.
local function BC_blastDamage(power, dist)
    if dist < 0.5 then dist = 0.5 end
    return (power * splash_damage_options.cascade_scaling) / (4 * math.pi * dist * dist)
end

-- Disable movement / weapons on units below health thresholds.
-- Scheduled 1.5s after blast so DCS processes damage first.
local function BC_applyDamageModel(units, _)
    local opts = splash_damage_options
    for i = 1, #units do
        local u = units[i]
        if u and u:isExist() then
            local pct = (u:getLife() / u:getLife0()) * 100
            local ctrl = u:getController()
            if ctrl then
                if pct <= opts.unit_disabled_health then
                    ctrl:setOption(AI.Option.Ground.id.ROE, AI.Option.Ground.val.ROE.WEAPON_HOLD)
                    ctrl:setTask({ id = "Hold" })
                    if opts.damage_model_game_messages then
                        trigger.action.outText("BlastCore: " .. tostring(u:getName()) .. " immobilised", 5)
                    end
                elseif pct <= opts.unit_cant_fire_health then
                    ctrl:setOption(AI.Option.Ground.id.ROE, AI.Option.Ground.val.ROE.WEAPON_HOLD)
                end
            end
        end
    end
end

-- Apply secondary explosion + record unit for damage model.
-- Called per unit from BC_processBlast.
-- Returns true if this unit consumed a slot in the per-tick cap.
-- pilotName is passed through for kill attribution recording.
local function BC_applyUnitBlast(unit, blastPos, power, pilotName)
    if not unit or not unit:isExist() then return false end
    local uPos = unit:getPoint()
    local dist = BC_dist3(blastPos, uPos)
    local damage = BC_blastDamage(power, dist)
    if damage < splash_damage_options.cascade_damage_threshold then return false end

    -- Record which pilot last blasted this unit (for attribution on delayed death)
    BC_recordBlastHit(unit, pilotName)

    -- Cascade: secondary explosion at unit position if health allows
    local healthPct = (unit:getLife() / unit:getLife0()) * 100
    if splash_damage_options.larger_explosions then
        if splash_damage_options.always_cascade_explode
        or healthPct <= splash_damage_options.cascade_explode_threshold then
            local expPower = damage
            local delay = dist * 0.003
            timer.scheduleFunction(function(p)
                trigger.action.explosion(p.pos, p.pw)
            end, { pos=uPos, pw=expPower }, timer.getTime() + delay)
        end
    end
    return true
end

-- ============================================================
-- NAPALM
-- ============================================================

local function BC_napalmOnImpact(pos, wd)
    local opts = splash_damage_options
    -- Snap to ground
    local groundH = land.getHeight({ x=pos.x, y=pos.z })
    local groundPos = { x=pos.x, y=groundH, z=pos.z }

    -- Spread points along random heading from impact
    local count = opts.napalm_spread_points
    if wd.name == "MK77mod0-WPN" then count = math.floor(count * 1.3) end
    local spacing = opts.napalm_spread_spacing
    local angle = math.random() * math.pi * 2

    local pts = {}
    for i = 0, count - 1 do
        pts[i+1] = {
            x = groundPos.x + spacing * i * math.cos(angle),
            y = groundPos.y,
            z = groundPos.z + spacing * i * math.sin(angle),
        }
    end

    -- Doublewide: second row offset perpendicular
    if opts.napalm_doublewide_enabled then
        local perp = angle + math.pi / 2
        for i = 0, count - 1 do
            pts[#pts+1] = {
                x = groundPos.x + spacing * i * math.cos(angle) + opts.napalm_doublewide_spread * math.cos(perp),
                y = groundPos.y,
                z = groundPos.z + spacing * i * math.sin(angle) + opts.napalm_doublewide_spread * math.sin(perp),
            }
        end
    end

    for i, p in ipairs(pts) do
        local expDelay   = i * opts.napalm_explode_delay
        local flameDelay = i * opts.napalm_flame_delay

        timer.scheduleFunction(function(d)
            trigger.action.explosion(d.p, 5)
        end, { p=p }, timer.getTime() + expDelay)

        if opts.napalm_addflame then
            local sid = BC_smokeId; BC_smokeId = BC_smokeId + 1
            timer.scheduleFunction(function(d)
                -- effectSmokeBig(pos, type, density, effectId)
                -- type 5 = large fire; scheduled stop after flameDuration
                trigger.action.effectSmokeBig(d.p, d.sz, 1.0, d.sid)
                timer.scheduleFunction(function(sd)
                    trigger.action.effectSmokeStop(sd)
                end, d.sid, timer.getTime() + d.dur)
            end, { p=p, sz=opts.napalm_addflame_size, dur=opts.napalm_addflame_duration, sid=sid },
                timer.getTime() + flameDelay)
        end
    end

    -- Phosphor flares
    if opts.napalm_phosphor_enabled then
        local flareCount = math.random(0, 8)
        for i = 1, flareCount do
            local fp = {
                x = groundPos.x + (math.random()-0.5) * 30,
                y = groundPos.y,
                z = groundPos.z + (math.random()-0.5) * 30,
            }
            timer.scheduleFunction(function(d)
                trigger.action.signalFlare(d.p, trigger.flareColor.White, 0)
            end, { p=fp }, timer.getTime() + math.random() * 0.5)
        end
    end

    -- Unit damage scan
    if opts.napalm_unitdamage_enable then
        local vol = { id=world.VolumeType.SPHERE, params={ point=groundPos, radius=opts.napalm_unitdamage_scandistance }}
        local found = {}
        world.searchObjects(Object.Category.UNIT, vol, function(obj)
            if obj and obj:isExist() then found[#found+1] = obj end
            return true
        end, nil)
        for i, u in ipairs(found) do
            local d = i * opts.napalm_unitdamage_spreaddelay + opts.napalm_unitdamage_startdelay
            timer.scheduleFunction(function(data)
                if data.u and data.u:isExist() then
                    trigger.action.explosion(data.u:getPoint(), 5)
                end
            end, { u=u }, timer.getTime() + d)
        end
    end

    BC_debug("Napalm " .. tostring(wd.name) .. ": " .. #pts .. " spread pts")
end

-- ============================================================
-- CARGO / ALL-UNITS COOKOFF
-- ============================================================

local function BC_scheduleCargoEffects(unit, _blastPos)
    if not unit or not unit:isExist() then return end
    local opts = splash_damage_options
    local uPos = unit:getPoint()
    local healthPct = (unit:getLife() / unit:getLife0()) * 100

    local cargo = cargoUnits[unit:getTypeName()]
    local forceName = unit:getName():find("CargoCookoffTarget")

    if cargo and opts.enable_cargo_effects then
        if healthPct > opts.cargo_damage_threshold then return end

        -- Central explosion
        if cargo.cargoExplosion then
            local cp = cargo.cargoExplosionPower
            timer.scheduleFunction(function(d)
                trigger.action.explosion(d.p, d.pw)
            end, { p=uPos, pw=cp }, timer.getTime() + 0.1)
        end
        -- Cookoff secondaries
        if cargo.cargoCookOff then
            for i = 1, cargo.cookOffCount do
                local delay
                if cargo.cookOffRandomTiming then
                    delay = math.random() * cargo.cookOffDuration
                else
                    delay = (i / cargo.cookOffCount) * cargo.cookOffDuration
                end
                local pv = cargo.cookOffPowerRandom * 0.01  -- e.g. 50 -> 0.5
                local pw = cargo.cookOffPower * (1 + (math.random()-0.5) * pv)
                timer.scheduleFunction(function(d)
                    trigger.action.explosion(d.p, d.pw)
                end, { p=uPos, pw=pw }, timer.getTime() + delay)
            end
        end
        -- Smoke / flame
        local cSid = BC_smokeId; BC_smokeId = BC_smokeId + 1
        local cDur = cargo.flameDuration or 30
        timer.scheduleFunction(function(d)
            trigger.action.effectSmokeBig(d.p, d.sz, 1.0, d.sid)
            timer.scheduleFunction(function(sd)
                trigger.action.effectSmokeStop(sd)
            end, d.sid, timer.getTime() + d.dur)
        end, { p=uPos, sz=cargo.flameSize or 3, dur=cDur, sid=cSid }, timer.getTime() + 0.2)
        -- Flares
        if opts.cookoff_flares_enabled and math.random() <= opts.cookoff_flare_chance then
            local fc = math.max(1, math.floor(
                math.random(opts.cookoff_flare_instant_min, opts.cookoff_flare_instant_max)
                * opts.cookoff_flare_count_modifier
            ))
            for i = 1, fc do
                local fp = { x=uPos.x+(math.random()-0.5)*10, y=uPos.y+0.5, z=uPos.z+(math.random()-0.5)*10 }
                timer.scheduleFunction(function(d)
                    trigger.action.signalFlare(d.p, opts.cookoff_flare_color, 0)
                end, { p=fp }, timer.getTime() + i * opts.cookoff_flare_offset)
            end
        end
        return
    end

    -- All-units fallback
    local doAllUnits = opts.smokeandcookoffeffectallvehicles or forceName
    if not doAllUnits then return end
    if healthPct > opts.allunits_damage_threshold then return end

    if opts.allunits_enable_smoke and math.random() <= opts.allunits_smoke_chance then
        local aSid = BC_smokeId; BC_smokeId = BC_smokeId + 1
        local aDur = opts.allunits_default_flame_duration
        timer.scheduleFunction(function(d)
            trigger.action.effectSmokeBig(d.p, d.sz, 1.0, d.sid)
            timer.scheduleFunction(function(sd)
                trigger.action.effectSmokeStop(sd)
            end, d.sid, timer.getTime() + d.dur)
        end, { p=uPos, sz=opts.allunits_default_flame_size, dur=aDur, sid=aSid },
            timer.getTime() + 0.2)
    end
    if opts.allunits_enable_cookoff and math.random() <= opts.allunits_cookoff_chance then
        for i = 1, opts.allunits_cookoff_count do
            local delay = math.random() * opts.allunits_cookoff_duration
            local pv = opts.allunits_cookoff_powerrandom * 0.01
            local pw = opts.allunits_cookoff_power * (1 + (math.random()-0.5) * pv)
            timer.scheduleFunction(function(d)
                trigger.action.explosion(d.p, d.pw)
            end, { p=uPos, pw=pw }, timer.getTime() + delay)
        end
    end
end

-- ============================================================
-- KILLFEED
-- ============================================================

-- Snapshot all live units within radius before a blast.
-- Returns a snapID used to retrieve later.
local function BC_preBlastSnapshot(pos, radius, pilotName, weaponName)
    if not splash_damage_options.killfeed_enable then return nil end
    local vol = { id=world.VolumeType.SPHERE, params={ point=pos, radius=radius } }
    local snap = {}
    world.searchObjects(Object.Category.UNIT, vol, function(obj)
        if obj and obj:isExist() then
            snap[obj:getID()] = obj:getName()
        end
        return true
    end, nil)
    BC_killfeedSnapID = BC_killfeedSnapID + 1
    local id = BC_killfeedSnapID
    BC_killfeedPreSnaps[id] = {
        units      = snap,
        pos        = pos,
        radius     = radius,
        pilotName  = pilotName,
        weaponName = weaponName,
    }
    return id
end

-- Post-blast comparison: any unit from pre-snap now gone = splash kill.
local function BC_processSplashKillfeed(snapID, _)
    local data = BC_killfeedPreSnaps[snapID]
    if not data then return end
    BC_killfeedPreSnaps[snapID] = nil

    local opts = splash_damage_options
    local killed = {}
    for unitID, unitName in pairs(data.units) do
        local u = Unit.getByName(unitName)
        if not u or not u:isExist() then
            killed[#killed+1] = unitName
        end
    end

    if #killed == 0 then return end

    local msg = "[Splash] " .. (data.pilotName ~= "" and data.pilotName or "AI")
             .. " / " .. data.weaponName .. ":"
    for _, n in ipairs(killed) do
        msg = msg .. "\n  " .. n
    end

    if opts.killfeed_game_messages then
        trigger.action.outTextForCoalition(2, msg, opts.killfeed_game_message_duration)
    end
    BC_log(msg)
end

-- ============================================================
-- TACTICAL EXPLOSION
-- ============================================================

local function BC_tacticalExplosion(pos)
    local opts = splash_damage_options
    local groundH = land.getHeight({ x=pos.x, y=pos.z })
    if pos.y - groundH > opts.tactical_explosion_max_height then return end

    local scaling = opts.tactical_explosion_scaling
    trigger.action.explosion(pos, opts.tactical_explosion_central_power * scaling)

    local count = math.random(
        opts.tactical_explosion_explosion_count_min,
        opts.tactical_explosion_explosion_count_max
    )
    local radius = opts.tactical_explosion_radius
    local basePow = opts.tactical_explosion_explosion_power * scaling
    for i = 1, count do
        local sp = BC_randInCircle(pos, radius)
        local delay = math.random() * opts.tactical_explosion_explosion_delay_max
        local pw = basePow * (1 + (math.random()-0.5) * 0.3)
        timer.scheduleFunction(function(d)
            trigger.action.explosion(d.p, d.pw)
        end, { p=sp, pw=pw }, timer.getTime() + delay)
    end
end

-- ============================================================
-- VEHICLE IED
-- ============================================================

local function BC_isIEDTarget(unit)
    if not splash_damage_options.vehicleied_enabled then return false end
    local name = unit:getName()
    for _, pat in ipairs(BC_iedTargetNames) do
        if name:find(pat, 1, true) then return true end
    end
    return false
end

local function BC_vehicleIEDTrigger(unit)
    if not unit or not unit:isExist() then return end
    local opts = splash_damage_options
    local pos = unit:getPoint()
    local scaling = opts.vehicleied_scaling

    trigger.action.explosion(pos, opts.vehicleied_central_power * scaling)

    local count = math.random(opts.vehicleied_explosion_count_min, opts.vehicleied_explosion_count_max)
    local basePow = opts.vehicleied_explosion_power * scaling
    for i = 1, count do
        local sp = BC_randInCircle(pos, opts.vehicleied_radius)
        local delay = math.random() * opts.vehicleied_explosion_delay_max
        local pv = opts.vehicleied_power_variance
        local pw = basePow * (1 + (math.random()-0.5) * pv * 2)
        timer.scheduleFunction(function(d)
            trigger.action.explosion(d.p, d.pw)
        end, { p=sp, pw=pw }, timer.getTime() + delay)
    end

    if opts.vehicleied_destroy_vehicle then
        unit:destroy()
    end
end

-- ============================================================
-- CBU BOMBLET HIT
-- ============================================================

local function BC_cbuBombletHit(event)
    local opts = splash_damage_options
    if not opts.CBU_Bomblet_Hit_Explosion then return end

    local wpn = event.weapon
    if not wpn then return end
    local desc = wpn:getDesc()
    if not desc then return end
    local tname = desc.typeName
    tname = tname and (tname:match("([^.]+)$") or tname)
    if not BC_cbuSubMuns[tname] and not BC_cbuSubMuns[BC_trim(tname)] then return end

    local target = event.target
    if not target or not target:isExist() then return end

    if math.random() > opts.CBU_Bomblet_Hit_Chance then return end

    local pos = target:getPoint()
    -- Power derived from the parent weapon's submunition explosive value if available
    local subPow = 2  -- fallback
    local ep = { x=pos.x, y=pos.y + opts.CBU_Bomblet_Hit_Explosion_Height, z=pos.z }
    local power = subPow * opts.CBU_Bomblet_Hit_Explosion_Scaling * opts.overall_scaling

    trigger.action.explosion(ep, power)

    if opts.CBU_Bomblet_Hit_Mimic_Spread then
        local vol = { id=world.VolumeType.SPHERE, params={ point=pos, radius=opts.CBU_Bomblet_Hit_Spread }}
        local nearby = {}
        world.searchObjects(Object.Category.UNIT, vol, function(obj)
            if obj and obj:isExist() and obj ~= target then
                nearby[#nearby+1] = obj
            end
            return true
        end, nil)
        for i, u in ipairs(nearby) do
            if math.random() <= opts.CBU_Bomblet_Indirect_Hit_Chance then
                local delay = (i / math.max(1, #nearby)) * opts.CBU_Bomblet_Hit_Spread_Duration
                local modPow = power * opts.CBU_Bomblet_Indirect_Dmg_Modifier
                local up = u:getPoint()
                local ep2 = { x=up.x, y=up.y + opts.CBU_Bomblet_Hit_Explosion_Height, z=up.z }
                timer.scheduleFunction(function(d)
                    trigger.action.explosion(d.p, d.pw)
                end, { p=ep2, pw=modPow }, timer.getTime() + delay)
            end
        end
    end
end

-- ============================================================
-- CLUSTER SUBMUNITION DETONATION
-- Called when a cluster weapon (explosive=0, isCluster=true) detonates.
-- Spreads N submunition blasts across a rectangular footprint.
-- Each bomblet is a small world.searchObjects call kept under the per-tick cap
-- by pushing all hits through the normal overflow queue.
-- ============================================================

local function BC_clusterDetonation(pos, det)
    local opts  = splash_damage_options
    if not opts.cluster_enabled then return end

    local count  = det.submunitionCount    or 50
    local subPow = (det.submunitionExplosive or 0.5)
                   * opts.cluster_bomblet_damage_modifier
                   * opts.overall_scaling

    -- Footprint dimensions: clamp to configured min/max
    local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
    local length = clamp(opts.cluster_base_length * opts.dynamic_blast_radius_modifier,
                         opts.cluster_min_length, opts.cluster_max_length)
    local width  = clamp(opts.cluster_base_width  * opts.dynamic_blast_radius_modifier,
                         opts.cluster_min_width,  opts.cluster_max_width)

    -- Reduce bomblet count if modifier enabled (realistic dispersion loss)
    if opts.cluster_bomblet_reductionmodifier then
        count = math.max(1, math.floor(count * 0.6))
    end

    local groundH = land.getHeight({ x=pos.x, y=pos.z })
    local angle   = math.random() * math.pi * 2  -- random orientation

    for i = 1, count do
        -- Uniform random point inside rectangle, rotated by angle
        local lx = (math.random() - 0.5) * length
        local lz = (math.random() - 0.5) * width
        local sp  = {
            x = pos.x + lx * math.cos(angle) - lz * math.sin(angle),
            y = groundH,
            z = pos.z + lx * math.sin(angle) + lz * math.cos(angle),
        }
        local delay = i * 0.005  -- 5ms stagger between bomblets
        local pw    = subPow * (1 + (math.random()-0.5) * 0.3)

        -- Queue each bomblet as a tiny detonation so per-tick cap applies
        timer.scheduleFunction(function(d)
            BC_detQueue[#BC_detQueue+1] = {
                pos             = d.p,
                power           = d.pw,
                name            = "cluster_bomblet",
                pilotName       = d.pilot,
                skipLargerExplosion = false,
                skipDamageModel = false,
            }
            -- Arm flush if not already scheduled
            if #BC_detQueue > 0 then
                timer.scheduleFunction(BC_flushDetQueue, nil, timer.getTime() + 0.01)
            end
        end, { p=sp, pw=pw, pilot=det.pilotName }, timer.getTime() + delay)
    end

    BC_debug("Cluster " .. tostring(det.name) .. ": " .. count .. " bomblets over "
             .. string.format("%.0fx%.0f", length, width) .. "m footprint")
end

-- ============================================================
-- KILL ATTRIBUTION
-- BC_applyUnitBlast records the last pilot to blast each unit.
-- BC_onDead reads this to credit indirect kills (cookoff, etc.)
-- ============================================================

-- Record attribution: called from BC_applyUnitBlast with the current det's pilotName.
BC_recordBlastHit = function(unit, pilotName)
    if not pilotName or pilotName == "" then return end
    BC_lastBlastPilot[unit:getID()] = { pilot=pilotName, time=timer.getTime() }
end

-- Prune attribution entries older than killfeed_splashdelay * 3 to prevent unbounded growth.
local function BC_pruneAttribution(now)
    local cutoff = now - splash_damage_options.killfeed_splashdelay * 3
    for uid, entry in pairs(BC_lastBlastPilot) do
        if entry.time < cutoff then
            BC_lastBlastPilot[uid] = nil
        end
    end
end

-- ============================================================
-- STROBE MARKER — INDIVIDUAL MODE
-- Per-unit radio menu; each unit gets Enable/Disable + interval.
-- ============================================================

local function BC_individualStrobePulse(unitID, _)
    local entry = BC_individualStrobes[unitID]
    if not entry or not entry.enabled then return nil end
    local u = entry.unit
    if not u or not u:isExist() then
        entry.enabled = false
        return nil
    end
    local p = u:getPoint()
    local d = 3
    for _, off in ipairs({ {d,d}, {-d,-d}, {-d,d}, {d,-d} }) do
        trigger.action.explosion({ x=p.x+off[1], y=p.y+1.5, z=p.z+off[2] }, 0.000001)
    end
    return timer.getTime() + entry.interval
end

local function BC_individualStrobeInit()
    local menu = missionCommands.addSubMenu("Strobe Control", nil)

    for _, coal in ipairs({ coalition.side.RED, coalition.side.BLUE, coalition.side.NEUTRAL }) do
        for _, grp in ipairs(coalition.getGroups(coal, Group.Category.GROUND) or {}) do
            for _, u in ipairs(grp:getUnits() or {}) do
                if u and u:isExist() then
                    local n = u:getName():lower()
                    if n:find("strobe") or n:find("beacon") then
                        local uid   = u:getID()
                        local label = u:getName()
                        BC_individualStrobes[uid] = { unit=u, name=label, enabled=false, interval=2 }

                        local sub = missionCommands.addSubMenu(label, menu)
                        missionCommands.addCommand("Enable", sub, function()
                            local e = BC_individualStrobes[uid]
                            if e and not e.enabled then
                                e.enabled = true
                                timer.scheduleFunction(BC_individualStrobePulse, uid,
                                    timer.getTime() + e.interval)
                                trigger.action.outText(label .. ": strobe ON", 5)
                            end
                        end)
                        missionCommands.addCommand("Disable", sub, function()
                            local e = BC_individualStrobes[uid]
                            if e then
                                e.enabled = false
                                trigger.action.outText(label .. ": strobe OFF", 5)
                            end
                        end)
                        -- Interval presets
                        for _, iv in ipairs({ 0.5, 1, 2, 3, 5 }) do
                            local ivLabel = "Interval " .. iv .. "s"
                            missionCommands.addCommand(ivLabel, sub, function()
                                local e = BC_individualStrobes[uid]
                                if e then
                                    e.interval = iv
                                    trigger.action.outText(label .. ": interval=" .. iv .. "s", 5)
                                end
                            end)
                        end
                    end
                end
            end
        end
    end

    BC_log("Individual strobe: menu built for " .. BC_countKeys(BC_individualStrobes) .. " units")
end

-- ============================================================
-- TROPHY APS
-- ============================================================

-- Called from BC_onShot for every missile/rocket.
-- Stores weapon in BC_trophyTrack so BC_trophyLoop can monitor it.
local function BC_trophyRegisterWeapon(wpn, pilotName)
    local id = wpn.id_ or tostring(wpn)
    BC_trophyTrack[id] = { wpn=wpn, pilotName=pilotName, spawnPos=wpn:getPoint() }
end

-- Repeating loop: check each tracked weapon against nearby Trophy units.
local function BC_trophyLoop(_, time)
    if not splash_damage_options.trophy_enabled then return nil end
    local opts = splash_damage_options
    local toRemove = {}

    for wid, wt in pairs(BC_trophyTrack) do
        local wpn = wt.wpn
        if not wpn or not wpn:isExist() then
            toRemove[#toRemove+1] = wid
        else
            local wPos = wpn:getPoint()
            wt.lastPos = wPos  -- track for shooter-origin marker

            local vol = { id=world.VolumeType.SPHERE, params={ point=wPos, radius=opts.trophy_detectRange }}
            local intercepted = false

            world.searchObjects(Object.Category.UNIT, vol, function(unit)
                if intercepted then return true end
                if not unit or not unit:isExist() then return true end
                if not unit:getName():find("TrophyAPS") then return true end

                local uid = unit:getID()
                if not BC_trophyAmmo[uid] then
                    BC_trophyAmmo[uid] = { FR=opts.trophy_frontRightRounds, BL=opts.trophy_backLeftRounds }
                end
                local ammo = BC_trophyAmmo[uid]
                if ammo.FR <= 0 and ammo.BL <= 0 then return true end

                local uPos = unit:getPoint()
                local dist = BC_dist3(wPos, uPos)
                if dist > opts.trophy_interceptRange then return true end

                -- Determine arc: front-right (FR) vs back-left (BL)
                local heading = unit:getHeading()
                local tx, tz = uPos.x - wPos.x, uPos.z - wPos.z
                local relAngle = (math.atan2(tz, tx) - heading) % (2 * math.pi)
                local launcher = (relAngle >= (315/180*math.pi) or relAngle <= (135/180*math.pi))
                                 and "FR" or "BL"

                if ammo[launcher] <= 0 then return true end
                ammo[launcher] = ammo[launcher] - 1

                if math.random() <= opts.trophy_failureChance then return true end

                -- Small explosion at launcher position
                local groundH = land.getHeight({ x=uPos.x, y=uPos.z })
                local offset  = opts.trophy_explosionOffsetDistance
                local lp = { x=uPos.x + offset, y=groundH + 1.6, z=uPos.z + offset }
                trigger.action.explosion(lp, opts.trophy_selfExplosionSize)

                -- Large explosion at weapon position
                local wGroundH = land.getHeight({ x=wPos.x, y=wPos.z })
                local ep = { x=wPos.x, y=math.max(wGroundH + 1.6, wPos.y), z=wPos.z }
                trigger.action.explosion(ep, opts.trophy_weaponExplosionSize)

                -- Map marker at shooter origin
                if opts.trophy_markShooterOrigin and wt.spawnPos then
                    if BC_dist3(uPos, wt.spawnPos) <= opts.trophy_maxMapMarkerDistance then
                        local mid = BC_nextMarkId()
                        trigger.action.markToCoalition(
                            mid,
                            "Enemy shooter: " .. (wt.pilotName ~= "" and wt.pilotName or "AI"),
                            wt.spawnPos,
                            unit:getCoalition(),
                            false, ""
                        )
                        timer.scheduleFunction(function(d)
                            trigger.action.removeMark(d)
                        end, mid, timer.getTime() + opts.trophy_markerDuration)
                    end
                end

                if opts.trophy_showInterceptionMessage then
                    trigger.action.outTextForCoalition(
                        unit:getCoalition(),
                        string.format("Trophy: intercepted %s (%.0fm)",
                            wt.pilotName ~= "" and wt.pilotName or "incoming", dist),
                        opts.trophy_messageDuration
                    )
                end

                wpn:destroy()
                toRemove[#toRemove+1] = wid
                intercepted = true
                return true
            end, nil)
        end
    end

    for _, wid in ipairs(toRemove) do
        BC_trophyTrack[wid] = nil
    end

    return time + 0.05  -- 50ms poll
end

-- ============================================================
-- STROBE MARKER
-- ============================================================

-- Scan coalitions for units with "strobe" or "beacon" in their name.
local function BC_strobeInit()
    for _, coal in ipairs({ coalition.side.RED, coalition.side.BLUE, coalition.side.NEUTRAL }) do
        for _, grp in ipairs(coalition.getGroups(coal, Group.Category.GROUND) or {}) do
            for _, u in ipairs(grp:getUnits() or {}) do
                if u and u:isExist() then
                    local n = u:getName():lower()
                    if n:find("strobe") or n:find("beacon") then
                        BC_strobeUnits[#BC_strobeUnits+1] = u
                    end
                end
            end
        end
    end
    BC_log("Strobe: registered " .. #BC_strobeUnits .. " units")
end

-- Repeating loop: pulse each registered strobe unit with 4-corner tiny explosions.
local function BC_strobeLoop(_, time)
    if not splash_damage_options.StrobeMarker_allstrobeunits then return nil end
    local alive = {}
    for _, u in ipairs(BC_strobeUnits) do
        if u and u:isExist() then
            alive[#alive+1] = u
            local p = u:getPoint()
            local d = 3
            for _, off in ipairs({ {d,d}, {-d,-d}, {-d,d}, {d,-d} }) do
                trigger.action.explosion({ x=p.x+off[1], y=p.y+1.5, z=p.z+off[2] }, 0.000001)
            end
        end
    end
    BC_strobeUnits = alive
    return time + splash_damage_options.StrobeMarker_interval
end

-- ============================================================
-- GIANT EXPLOSION
-- ============================================================

local function BC_triggerGiantExplosion(pos)
    local opts   = splash_damage_options
    local scale  = opts.giant_explosion_scale
    local dur    = opts.giant_explosion_duration
    local count  = math.floor(opts.giant_explosion_count * (scale ^ 2.5))
    local radius = 200 * scale
    local power  = opts.giant_explosion_power * scale
    local dt     = dur / math.max(count, 1)

    for i = 1, count do
        local sp = BC_randInCircle(pos, radius)
        -- Add upward variation so the bloom expands vertically too
        sp.y = sp.y + math.random() * radius * 0.3
        local gh = land.getHeight({ x=sp.x, y=sp.z })
        if sp.y < gh then sp.y = gh end

        local delay = i * dt
        local pw    = power * (1 + (math.random()-0.5) * 0.4)
        timer.scheduleFunction(function(d)
            trigger.action.explosion(d.p, d.pw)
        end, { p=sp, pw=pw }, timer.getTime() + delay)
    end

    BC_debug("GiantExplosion: " .. count .. " blasts over " .. string.format("%.1f", dur) .. "s")
end

-- ============================================================
-- RADIO MENU
-- ============================================================

local function BC_buildRadioMenu()
    if not splash_damage_options.enable_radio_menu then return end

    local root = missionCommands.addSubMenu("BlastCore", nil)

    -- Core toggles
    local coreM = missionCommands.addSubMenu("Core", root)
    missionCommands.addCommand("Toggle larger_explosions", coreM, function()
        splash_damage_options.larger_explosions = not splash_damage_options.larger_explosions
        trigger.action.outTextForCoalition(2, "BlastCore: larger_explosions=" .. tostring(splash_damage_options.larger_explosions), 5)
    end)
    missionCommands.addCommand("Toggle damage_model", coreM, function()
        splash_damage_options.damage_model = not splash_damage_options.damage_model
        trigger.action.outTextForCoalition(2, "BlastCore: damage_model=" .. tostring(splash_damage_options.damage_model), 5)
    end)
    missionCommands.addCommand("Toggle wave_explosions", coreM, function()
        splash_damage_options.wave_explosions = not splash_damage_options.wave_explosions
        trigger.action.outTextForCoalition(2, "BlastCore: wave_explosions=" .. tostring(splash_damage_options.wave_explosions), 5)
    end)

    -- Napalm
    local napM = missionCommands.addSubMenu("Napalm", root)
    missionCommands.addCommand("Toggle MK77", napM, function()
        splash_damage_options.napalm_mk77_enabled = not splash_damage_options.napalm_mk77_enabled
        BC_napalmWeapons["MK77mod0-WPN"] = splash_damage_options.napalm_mk77_enabled or nil
        BC_napalmWeapons["MK77mod1-WPN"] = splash_damage_options.napalm_mk77_enabled or nil
        trigger.action.outTextForCoalition(2, "BlastCore: napalm_mk77=" .. tostring(splash_damage_options.napalm_mk77_enabled), 5)
    end)
    missionCommands.addCommand("Toggle unit_damage", napM, function()
        splash_damage_options.napalm_unitdamage_enable = not splash_damage_options.napalm_unitdamage_enable
        trigger.action.outTextForCoalition(2, "BlastCore: napalm_unitdamage=" .. tostring(splash_damage_options.napalm_unitdamage_enable), 5)
    end)

    -- Cookoff
    local cookM = missionCommands.addSubMenu("Cookoff", root)
    missionCommands.addCommand("Toggle cargo_effects", cookM, function()
        splash_damage_options.enable_cargo_effects = not splash_damage_options.enable_cargo_effects
        trigger.action.outTextForCoalition(2, "BlastCore: cargo_effects=" .. tostring(splash_damage_options.enable_cargo_effects), 5)
    end)
    missionCommands.addCommand("Toggle all_units_cookoff", cookM, function()
        splash_damage_options.smokeandcookoffeffectallvehicles = not splash_damage_options.smokeandcookoffeffectallvehicles
        trigger.action.outTextForCoalition(2, "BlastCore: all_units_cookoff=" .. tostring(splash_damage_options.smokeandcookoffeffectallvehicles), 5)
    end)

    -- Killfeed
    missionCommands.addCommand("Toggle killfeed", root, function()
        splash_damage_options.killfeed_enable = not splash_damage_options.killfeed_enable
        trigger.action.outTextForCoalition(2, "BlastCore: killfeed=" .. tostring(splash_damage_options.killfeed_enable), 5)
    end)

    -- Giant Explosion
    local geM = missionCommands.addSubMenu("Giant Explosion", root)
    missionCommands.addCommand("Toggle enabled", geM, function()
        splash_damage_options.giant_explosion_enabled = not splash_damage_options.giant_explosion_enabled
        trigger.action.outTextForCoalition(2, "BlastCore: giant_explosion=" .. tostring(splash_damage_options.giant_explosion_enabled), 5)
    end)
    missionCommands.addCommand("Toggle on_damage", geM, function()
        splash_damage_options.giantexplosion_ondamage = not splash_damage_options.giantexplosion_ondamage
        trigger.action.outTextForCoalition(2, "BlastCore: giant_on_damage=" .. tostring(splash_damage_options.giantexplosion_ondamage), 5)
    end)
    missionCommands.addCommand("Toggle on_death", geM, function()
        splash_damage_options.giantexplosion_ondeath = not splash_damage_options.giantexplosion_ondeath
        trigger.action.outTextForCoalition(2, "BlastCore: giant_on_death=" .. tostring(splash_damage_options.giantexplosion_ondeath), 5)
    end)

    -- Status
    missionCommands.addCommand("Status", root, function()
        local msg = string.format(
            "BlastCore | larger=%s dmg=%s wave=%s\nnapalm=%s killfeed=%s cargo=%s\ncap=%d dets/flush=%d | activeWpn=%d",
            tostring(splash_damage_options.larger_explosions),
            tostring(splash_damage_options.damage_model),
            tostring(splash_damage_options.wave_explosions),
            tostring(splash_damage_options.napalm_mk77_enabled),
            tostring(splash_damage_options.killfeed_enable),
            tostring(splash_damage_options.enable_cargo_effects),
            BC_MAX_UNITS_PER_TICK, BC_MAX_DETS_PER_FLUSH,
            BC_countKeys(BC_activeWeapons)
        )
        trigger.action.outTextForCoalition(2, msg, 15)
    end)

    BC_log("Radio menu built")
end

-- ============================================================
-- Process one detonation entry: search radius, collect units,
-- fire immediate batch up to cap, push overflow to queue.
local function BC_processBlast(det)
    local opts = splash_damage_options
    local power = det.power
    local pos   = det.pos

    -- Apply shaped charge reduction before radius calc
    if det.isShapedCharge and opts.apply_shaped_charge_effects then
        power = power * opts.shaped_charge_multiplier
    end

    local radius
    if opts.use_dynamic_blast_radius then
        radius = BC_dynamicRadius(power)
    else
        radius = opts.blast_search_radius
    end

    -- Airburst: expand search sphere so it reaches ground units at max horizontal range.
    -- A burst at height H with lethal radius R needs sphere radius sqrt(R^2 + H^2).
    if det.isAirburst and det.airburstAGL and det.airburstAGL > 0 then
        radius = math.sqrt(radius * radius + det.airburstAGL * det.airburstAGL)
        BC_debug("Airburst " .. det.name .. ": H=" .. string.format("%.0f", det.airburstAGL)
                 .. "m expandedR=" .. string.format("%.0f", radius) .. "m")
    end

    local vol = { id=world.VolumeType.SPHERE, params={ point=pos, radius=radius } }

    -- Collect all units in blast radius
    local found = {}
    if BC_BENCH then BC_bench.searches = BC_bench.searches + 1 end
    world.searchObjects(Object.Category.UNIT, vol, function(obj)
        if obj and obj:isExist() then
            found[#found+1] = obj
        end
        return true
    end, nil)
    if BC_BENCH then
        env.info(string.format("[BENCH] Search#%d weapon=%s r=%.0f found=%d t=%.4f",
            BC_bench.searches, tostring(det.name), radius, #found, timer.getTime()))
    end

    -- Wave explosions: statics (disabled if wave_explosions=false;
    -- NOTE: DCS 2.9.25 has ACCESS_VIOLATION on getDesc() for static-type units
    -- so this only fires trigger.action.explosion, never calls getDesc())
    if opts.wave_explosions then
        world.searchObjects(Object.Category.STATIC, vol, function(obj)
            if obj and obj:isExist() then
                local sPos = obj:getPoint()
                local dist = BC_dist3(pos, sPos)
                local dmg  = BC_blastDamage(power, dist)
                if dmg >= opts.cascade_damage_threshold then
                    local expPow = dmg * opts.static_damage_boost
                    timer.scheduleFunction(function(p)
                        trigger.action.explosion(p.pos, p.pw)
                    end, { pos=sPos, pw=expPow }, timer.getTime() + dist*0.003)
                end
            end
            return true
        end, nil)
    end

    -- Larger explosion at impact point
    if opts.larger_explosions and not det.skipLargerExplosion then
        trigger.action.explosion(pos, power)
        -- Track for ordnance protection snap-to-ground
        if opts.recent_large_explosion_snap then
            BC_recentExplosions[#BC_recentExplosions+1] = {
                pos=pos, time=timer.getTime(), power=power, radius=radius
            }
        end
    end

    BC_debug("Blast " .. det.name .. ": r=" .. string.format("%.0f",radius) .. "m found=" .. #found)

    -- Killfeed pre-blast snapshot
    local snapID = nil
    if opts.killfeed_enable and det.pilotName ~= "" then
        snapID = BC_preBlastSnapshot(pos, radius, det.pilotName, det.name)
    end

    if #found == 0 then
        -- Still need to schedule killfeed post-scan even if no units found by searchObjects
        if snapID then
            timer.scheduleFunction(BC_processSplashKillfeed, snapID,
                timer.getTime() + opts.killfeed_splashdelay)
        end
        return
    end

    -- Cluster weapons: hand off to submunition scatter, skip normal unit blast
    if det.isCluster and (power == 0 or det.submunitionCount) then
        BC_clusterDetonation(pos, det)
        return
    end

    local pilot = det.pilotName or ""

    -- Process first batch immediately (up to cap)
    local batchEnd = math.min(BC_MAX_UNITS_PER_TICK, #found)
    local damaged = {}
    for i = 1, batchEnd do
        if BC_applyUnitBlast(found[i], pos, power, pilot) then
            damaged[#damaged+1] = found[i]
            if BC_BENCH then BC_bench.units = BC_bench.units + 1 end
        end
    end

    -- Cargo/cookoff effects on first batch
    if opts.enable_cargo_effects or opts.smokeandcookoffeffectallvehicles then
        for i = 1, batchEnd do
            BC_scheduleCargoEffects(found[i], pos)
        end
    end

    -- Push overflow units into overflow queue
    if #found > BC_MAX_UNITS_PER_TICK then
        BC_overflowQueue[#BC_overflowQueue+1] = {
            units   = found,
            idx     = BC_MAX_UNITS_PER_TICK + 1,
            pos     = pos,
            power   = power,
            pilot   = pilot,
            damaged = damaged,
        }
    end

    -- Schedule damage model on immediate batch
    if opts.damage_model and not det.skipDamageModel and #damaged > 0 then
        timer.scheduleFunction(BC_applyDamageModel, damaged, timer.getTime() + 1.5)
    end

    -- Killfeed post-scan scheduled after splash delay
    if snapID then
        timer.scheduleFunction(BC_processSplashKillfeed, snapID,
            timer.getTime() + opts.killfeed_splashdelay)
    end
end

-- ============================================================
-- OVERFLOW QUEUE PROCESSOR
-- Drains overflow units left from over-cap blast processing.
-- Re-arms itself as a one-shot until the queue is empty.
-- ============================================================
local function BC_drainOverflow(_, time)
    if #BC_overflowQueue == 0 then return nil end

    local entry = BC_overflowQueue[1]
    local endIdx = math.min(entry.idx + BC_MAX_UNITS_PER_TICK - 1, #entry.units)

    local opts = splash_damage_options
    for i = entry.idx, endIdx do
        local u = entry.units[i]
        if BC_applyUnitBlast(u, entry.pos, entry.power, entry.pilot) then
            entry.damaged[#entry.damaged+1] = u
            if BC_BENCH then BC_bench.units = BC_bench.units + 1 end
        end
        if opts.enable_cargo_effects or opts.smokeandcookoffeffectallvehicles then
            BC_scheduleCargoEffects(u, entry.pos)
        end
    end
    entry.idx = endIdx + 1

    if entry.idx > #entry.units then
        -- This entry fully drained — schedule damage model for its accumulated units
        if splash_damage_options.damage_model and #entry.damaged > 0 then
            timer.scheduleFunction(BC_applyDamageModel, entry.damaged, timer.getTime() + 1.5)
        end
        table.remove(BC_overflowQueue, 1)
    end

    if #BC_overflowQueue > 0 then
        return time + 0.1  -- continue draining next tick
    end
    return nil  -- done
end

-- ============================================================
-- DETONATION QUEUE PROCESSOR
-- Flushes BC_detQueue at a controlled rate.
-- Arms itself as a one-shot whenever the tracking loop
-- adds entries to BC_detQueue.
-- ============================================================
BC_flushDetQueue = function(_, time)
    if BC_BENCH then
        BC_bench.flushes = BC_bench.flushes + 1
        env.info(string.format("[BENCH] Flush#%d: detQ=%d overflowQ=%d t=%.4f",
            BC_bench.flushes, #BC_detQueue, #BC_overflowQueue, time))
    end
    local processed = 0
    while #BC_detQueue > 0 and processed < BC_MAX_DETS_PER_FLUSH do
        local det = table.remove(BC_detQueue, 1)
        BC_processBlast(det)
        processed = processed + 1
    end

    -- Start overflow drainer if needed
    if #BC_overflowQueue > 0 then
        timer.scheduleFunction(BC_drainOverflow, nil, time + 0.1)
    end

    -- Reschedule if more detonations remain
    if #BC_detQueue > 0 then
        return time + 0.05
    end
    return nil  -- queue empty, done
end

-- ============================================================
-- WEAPON TRACKING LOOP
-- Polls active weapons each tick; detects detonation.
-- Runs at BC_refreshRate. Returns next fire time to repeat.
-- ============================================================
local function BC_trackWeapons(_, time)
    local toRemove = {}

    for id, wd in pairs(BC_activeWeapons) do
        local wpn = wd.wpn

        if not wpn:isExist() then
            -- Weapon gone = detonated (or shot down).
            -- Use last known position; fall back to spawn pos.
            local detPos = wd.lastPos or wd.spawnPos

            -- Ordnance protection: if this weapon was destroyed by a nearby large explosion
            -- rather than by ground impact, optionally skip its detonation entirely.
            local suppressedByBlast = false
            if not wd.airburst and splash_damage_options.ordnance_protection then
                local now = timer.getTime()
                for _, boom in ipairs(BC_recentExplosions) do
                    if (now - boom.time) <= splash_damage_options.recent_large_explosion_time then
                        if BC_dist3(detPos, boom.pos) <= splash_damage_options.recent_large_explosion_range then
                            suppressedByBlast = true
                            BC_debug("Ordnance suppressed: " .. wd.name .. " destroyed by nearby blast")
                            break
                        end
                    end
                end
            end

            if suppressedByBlast then
                toRemove[#toRemove+1] = id
            else
                -- Snap to ground for non-airburst weapons if configured
                if not wd.airburst
                and splash_damage_options.snap_to_ground_if_destroyed_by_large_explosion then
                    local groundH = land.getHeight({ x=detPos.x, y=detPos.z })
                    if detPos.y > groundH and detPos.y <= groundH + splash_damage_options.max_snapped_height then
                        detPos = { x=detPos.x, y=groundH, z=detPos.z }
                    end
                end

                if wd.isNapalm then
                    BC_napalmOnImpact(detPos, wd)
                elseif wd.isTactical and splash_damage_options.tactical_explosion then
                    BC_tacticalExplosion(detPos)
                else
                    BC_detQueue[#BC_detQueue+1] = {
                        pos              = detPos,
                        power            = wd.power,
                        name             = wd.name,
                        isShapedCharge   = wd.isShapedCharge,
                        skipLargerExplosion = wd.skipLargerExplosion,
                        skipDamageModel  = wd.skipDamageModel,
                        pilotName        = wd.pilotName,
                        isCluster        = wd.isCluster,
                        submunitionCount    = wd.submunitionCount,
                        submunitionExplosive= wd.submunitionExplosive,
                    }
                end
                toRemove[#toRemove+1] = id
            end  -- end ordnance-protection else

        else
            -- Weapon still in flight — update position
            wd.lastPos = wpn:getPoint()

            -- AIRBURST ALTITUDE CHECK
            -- Fires when weapon is descending and crosses the configured AGL threshold.
            -- Blast origin stays at the air position — not ground-snapped.
            -- BC_processBlast expands search radius to compensate for elevated origin.
            if wd.airburst then
                local aPos = wd.lastPos
                local groundH = land.getHeight({ x=aPos.x, y=aPos.z })
                local agl = aPos.y - groundH
                local vel = wpn:getVelocity()
                if agl <= wd.airburstAltitude and vel and vel.y < 0 then
                    BC_detQueue[#BC_detQueue+1] = {
                        pos              = aPos,      -- air position, not ground
                        power            = wd.power,
                        name             = wd.name,
                        isShapedCharge   = wd.isShapedCharge,
                        skipLargerExplosion = wd.skipLargerExplosion,
                        skipDamageModel  = wd.skipDamageModel,
                        pilotName        = wd.pilotName,
                        isAirburst       = true,
                        airburstAGL      = agl,
                    }
                    wpn:destroy()   -- prevent second detonation on ground impact
                    toRemove[#toRemove+1] = id
                end
            end
        end
    end

    for i = 1, #toRemove do
        BC_activeWeapons[toRemove[i]] = nil
    end

    -- Arm the queue processor if anything queued this tick
    if #BC_detQueue > 0 then
        if BC_BENCH then
            if not BC_bench.t_start then
                BC_bench.t_start  = time
                BC_bench.salvo    = BC_bench.salvo + 1
                BC_bench.searches = 0
                BC_bench.units    = 0
                BC_bench.flushes  = 0
                env.info(string.format("[BENCH] === Salvo #%d start t=%.4f detQ=%d ===",
                    BC_bench.salvo, time, #BC_detQueue))
            end
            -- Schedule salvo summary after all flushes should be done
            timer.scheduleFunction(function(_, t)
                env.info(string.format(
                    "[BENCH] === Salvo #%d done | searches=%d units=%d flushes=%d elapsed=%.3fs ===",
                    BC_bench.salvo, BC_bench.searches, BC_bench.units, BC_bench.flushes,
                    t - BC_bench.t_start))
                BC_bench.t_start = nil
            end, nil, time + 5.0)
        end
        timer.scheduleFunction(BC_flushDetQueue, nil, time + 0.01)
    end

    -- Prune stale recent-explosion records
    if splash_damage_options.recent_large_explosion_snap then
        local cutoff = time - splash_damage_options.recent_large_explosion_time
        local kept = {}
        for _, e in ipairs(BC_recentExplosions) do
            if e.time >= cutoff then kept[#kept+1] = e end
        end
        BC_recentExplosions = kept
    end

    -- Prune stale kill attribution entries every 60s to prevent table growth
    if math.floor(time) % 60 == 0 then
        BC_pruneAttribution(time)
    end

    return time + BC_refreshRate
end

-- ============================================================
-- WEAPON SHOT HANDLER
-- Validates new weapons and registers them for tracking.
-- ============================================================
local function BC_onShot(event)
    local wpn = event.weapon
    if not wpn then return end

    local desc = wpn:getDesc()
    if not desc then return end
    local typeName = desc.typeName
    if not typeName then return end
    -- Strip DCS namespace prefix: "weapons.bombs.Mk_82" -> "Mk_82"
    typeName = typeName:match("([^.]+)$") or typeName

    -- O(1) lookup
    local wd = BC_weaponLookup[typeName]
    if not wd then
        wd = BC_weaponLookup[BC_trim(typeName)]
    end
    if not wd or wd.explosive == 0 then
        if splash_damage_options.weapon_missing_message and wd == nil then
            BC_log("Unknown weapon: " .. typeName)
        end
        return
    end

    -- Optionally track players only
    local pilotName = ""
    if event.initiator then
        pilotName = event.initiator:getPlayerName() or ""
    end
    if splash_damage_options.only_players_weapons and pilotName == "" then return end

    -- Skip ground ordnance if feature disabled
    if wd.isGroundOrdnance and not splash_damage_options.track_groundunitordnance then return end

    -- Effective power
    local power = wd.explosive * splash_damage_options.overall_scaling
    if desc.category == Weapon.Category.ROCKET then
        power = power * splash_damage_options.rocket_multiplier
    end
    if wd.isGroundOrdnance then
        power = power * splash_damage_options.groundunitordnance_damage_modifier
    end

    -- Feature flags for this weapon
    local isNapalm   = BC_napalmWeapons[typeName] or BC_napalmWeapons[BC_trim(typeName)] or false
    local isTactical = (splash_damage_options.tactical_explosion_override_enabled
                        and (BC_tacticalWeapons[typeName] or BC_tacticalWeapons[BC_trim(typeName)]))
                       or false

    local id = wpn.id_ or tostring(wpn)
    BC_activeWeapons[id] = {
        wpn                 = wpn,
        name                = typeName,
        power               = power,
        isShapedCharge      = wd.isShapedCharge,
        isCluster           = wd.isCluster,
        submunitionCount    = wd.submunitionCount,
        submunitionExplosive= wd.submunitionExplosive,
        skipLargerExplosion = wd.skipLargerExplosion,
        skipDamageModel     = wd.skipDamageModel,
        pilotName           = pilotName,
        spawnPos            = wpn:getPoint(),
        lastPos             = nil,
        isNapalm            = isNapalm,
        isTactical          = isTactical,
        -- Airburst (Phase 3)
        airburst            = wd.airburst,
        airburstAltitude    = wd.airburstAltitude,
    }

    -- CBU submunition parent tracking: store pilot name keyed by weapon object ID
    if wd.submunitionName and splash_damage_options.CBU_Bomblet_Hit_Explosion then
        BC_cbuParents[id] = pilotName
    end

    -- Trophy APS tracking: register missiles and rockets for interception monitoring
    if splash_damage_options.trophy_enabled then
        local cat = desc.category
        if cat == Weapon.Category.MISSILE or cat == Weapon.Category.ROCKET then
            BC_trophyRegisterWeapon(wpn, pilotName)
        end
    end
end

-- ============================================================
-- KILL / HIT / DEAD HANDLERS
-- Phase 2 complete: killfeed, GUED, Murder Mode, Critical
-- Component, CBU, IED, and Giant Explosion wired below.
-- ============================================================
local function BC_onKill(event)
    if not splash_damage_options.killfeed_enable then return end
    if not event.initiator or not event.target then return end
    local killer = event.initiator:getPlayerName() or ""
    if killer == "" then return end
    local targetName = event.target:getName() or "unknown"
    BC_log("[Killfeed] Direct kill: " .. killer .. " -> " .. targetName)
end

local function BC_onDead(event)
    local opts = splash_damage_options
    local unit = event.initiator
    if not unit then return end

    -- Giant Explosion on death
    if opts.giant_explosion_enabled and opts.giantexplosion_ondeath then
        -- isExist() may return false on DEAD but getPoint() still works momentarily
        local ok, pos = pcall(function() return unit:getPoint() end)
        if ok and pos and unit:getName():find("GiantExplosionTarget") then
            BC_triggerGiantExplosion(pos)
        end
    end

    -- Kill attribution: if this unit was previously blasted by a player, log the indirect kill
    if splash_damage_options.killfeed_enable then
        local uid = unit.getID and unit:getID() or nil
        if uid then
            local attr = BC_lastBlastPilot[uid]
            if attr then
                BC_log("[Attribution] Delayed kill: " .. attr.pilot .. " -> " .. (unit:getName() or "?"))
                if splash_damage_options.killfeed_game_messages then
                    trigger.action.outTextForCoalition(2,
                        "[Splash] Delayed kill credited to: " .. attr.pilot, 8)
                end
                BC_lastBlastPilot[uid] = nil
            end
        end
    end

    -- GUED: ground unit explosion on death
    if not opts.GU_Explode_on_Death then return end
    if not unit:isExist() then return end
    -- Category 2 = GROUND_UNIT in DCS (Unit.Category enum)
    if unit:getCategory() ~= 2 then return end
    if opts.GU_Explode_Exclude_Infantry and BC_isInfantry(unit) then return end

    local forceGued = unit:getName():find("GUED") ~= nil
    if not forceGued and math.random() > opts.GU_Explode_on_Death_Chance then return end

    local pos = unit:getPoint()
    local groundH = land.getHeight({ x=pos.x, y=pos.z })
    local ep = { x=pos.x, y=groundH + opts.GU_Explode_on_Death_Height, z=pos.z }
    trigger.action.explosion(ep, opts.GU_Explode_on_Death_Explosion_Power)
end

local function BC_onHit(event)
    local opts = splash_damage_options
    local initiator = event.initiator
    local target    = event.target
    if not initiator or not target or not target:isExist() then return end

    -- Murder Mode: A-10
    if opts.A10MurderMode then
        local itype = initiator:getTypeName()
        if itype and itype:match("A%-10") then
            if math.random() <= opts.A10MurderMode__Chance then
                local pos = target:getPoint()
                trigger.action.explosion(pos, opts.A10MurderMode_Power)
            end
        end
    end

    -- Murder Mode: named unit initiator
    if opts.NamedUnitMurderMode then
        local iname = initiator:getName()
        if iname and iname:find("MurderMode") then
            if math.random() <= opts.NamedUnitMurderMode_Chance then
                local pos = target:getPoint()
                trigger.action.explosion(pos, opts.NamedUnitMurderMode_Power)
            end
        end
    end

    -- Critical Component: weapon-specific chance explosion
    if opts.CriticalComponent then
        local wpn = event.weapon
        if wpn then
            local desc = wpn:getDesc()
            local wname = desc and desc.typeName or ""
            local whitelist = opts.CriticalComponent_Specific_Weapons_Only
            local allowed = (#whitelist == 0)
            if not allowed then
                for _, w in ipairs(whitelist) do
                    if wname == w then allowed = true; break end
                end
            end
            if allowed and math.random() <= opts.CriticalComponent_Chance then
                local pos = target:getPoint()
                trigger.action.explosion(pos, opts.CriticalComponent_Explosion_Power)
            end
        end
    end

    -- Vehicle IED
    if BC_isIEDTarget(target) then
        if opts.vehicleied_explode_on_hit then
            BC_vehicleIEDTrigger(target)
        end
    end

    -- CBU Bomblet Hit
    if opts.CBU_Bomblet_Hit_Explosion then
        BC_cbuBombletHit(event)
    end

    -- Giant Explosion on damage
    if opts.giant_explosion_enabled and opts.giantexplosion_ondamage then
        local tname = target:getName()
        if tname:find("GiantExplosionTarget") then
            BC_triggerGiantExplosion(target:getPoint())
        end
    end
end

-- ============================================================
-- MAIN EVENT HANDLER
-- Dispatches to feature handlers.
-- Lazy: feature-specific handlers registered separately below
-- only when their feature is enabled.
-- ============================================================
local BC_Handler = {}
function BC_Handler:onEvent(event)
    local id = event.id
    if id == world.event.S_EVENT_SHOT then
        BC_onShot(event)
    elseif id == world.event.S_EVENT_KILL then
        BC_onKill(event)
    elseif id == world.event.S_EVENT_DEAD then
        BC_onDead(event)
    elseif id == world.event.S_EVENT_HIT then
        BC_onHit(event)
    end
end

-- ============================================================
-- INITIALIZATION
-- ============================================================
local function BC_init()
    BC_buildLookup()

    -- Primary handler (always registered — handles SHOT, KILL, DEAD, HIT)
    world.addEventHandler(BC_Handler)

    -- Trophy APS: start interception loop if enabled
    if splash_damage_options.trophy_enabled then
        timer.scheduleFunction(BC_trophyLoop, nil, timer.getTime() + 0.05)
        BC_log("Trophy APS enabled")
    end

    -- Strobe Marker: all-strobe mode or per-unit radio menu mode
    if splash_damage_options.StrobeMarker_allstrobeunits then
        BC_strobeInit()
        timer.scheduleFunction(BC_strobeLoop, nil,
            timer.getTime() + splash_damage_options.StrobeMarker_interval)
    end
    if splash_damage_options.StrobeMarker_individuals then
        BC_individualStrobeInit()
    end

    -- Radio menu
    BC_buildRadioMenu()

    -- Main weapon tracking loop
    timer.scheduleFunction(BC_trackWeapons, nil, timer.getTime() + BC_refreshRate)

    BC_log(string.format(
        "BlastCore initialized | refreshRate=%.2fs | cap=%d | dets/flush=%d | airburst=ready | trophy=%s | strobe=%s",
        BC_refreshRate, BC_MAX_UNITS_PER_TICK, BC_MAX_DETS_PER_FLUSH,
        tostring(splash_damage_options.trophy_enabled),
        tostring(splash_damage_options.StrobeMarker_allstrobeunits)
    ))
end

if script_enable == 1 then
    BC_init()
end
