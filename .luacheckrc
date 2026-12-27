globals = {
    -- DCS core API
    "world", "trigger", "coalition", "country", "env", "timer",
    "land", "atmosphere", "lfs", "net", "coord",
    -- DCS classes
    "Group", "Unit", "Airbase", "StaticObject", "Object",
    "Controller", "Spot", "Weapon",
    -- DCS functions
    "missionCommands",
    -- MIST framework
    "mist",
    -- CTLD framework
    "ctld",
    -- CSAR script (CSAR = uppercase namespace from v2, csar = lowercase from CSARVG3)
    "CSAR", "csar",
    -- DCS AI enum
    "AI",
    -- MOOSE classes used in VG scripts
    "ZONE", "SPAWN", "GROUP", "EVENT",
    "MENU_MISSION", "MENU_MISSION_COMMAND",
    "MENU_COALITION", "MENU_COALITION_COMMAND",
    "MOOSE", "RECOVERYTANKER", "CALLSIGN",
    -- VG module globals
    "DYNC", "VG_CTLD", "VG_HVT", "VG_ECONOMY", "VG_CTLD_OVERHAUL",
    "VGEcon", "HVT",
    "VGCamp", "VGCap", "VGCon", "VGCtr", "VGGW", "VGImm", "VGIntel", "VGRep", "VGSave", "VGTankers",
    "VG_CAP_SPAWNERS", "VG_PERF_MIST_EVERY", "VG_FRAME_PROBE",
    -- shared script globals
    "Spawn_Vehicle_1", "splash_damage_options", "GroundTable1", "GroundZoneTable1", "tracked_weapons",
}

exclude_files = {
    -- old mission versions
    "Archive/**",
    "Vietguam3C/**",
    -- third-party frameworks and modified third-party scripts (not our code)
    "**/Moose*.lua",
    "**/mist_*.lua",
    "**/Splash_Damage*.lua",
    "**/EWRS.lua",
    "**/CSARVG2.lua",
    "**/CTLD_dyn2VG.lua",
}

ignore = {
    "211", -- unused variable
    "212", "^_", -- unused argument / any warning about _-prefixed variables
    "213", -- unused loop variable
    "431", -- shadowing upvalue (VG_RedCAP)
    "542", -- empty if branch (intentional stubs/commented-out debug in CSAR script)
    "611", "612", "613", "614", -- trailing whitespace variants
}

max_line_length = false
