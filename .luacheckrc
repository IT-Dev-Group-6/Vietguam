std = "lua51"

globals = {
    -- DCS API
    "trigger", "coalition", "country", "world", "timer",
    "Group", "Unit", "StaticObject", "Airbase", "Controller",
    "Weapon", "Object", "AI", "coord", "land", "atmosphere",
    "radio", "env", "net",
    -- MIST framework
    "mist",
    -- Mission script namespaces
    "csar",
}

exclude_files = {
    "**/mist_*.lua",
    "**/Moose*.lua",
    "**/Splash_Damage*.lua",
    "**/CTLD_*.lua",
    "**/EWRS.lua",
}
