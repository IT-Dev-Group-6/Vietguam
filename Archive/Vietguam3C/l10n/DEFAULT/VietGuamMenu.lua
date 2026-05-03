
-- On mission start, create the menus
-- Load menu items function

local function OnMissionStart()
--Main Menu under "Other"
local mainMenu = MENU_MISSION:New("CAP/FAC/GAR/HKT/CAS")
--submenus
local submenu1 = MENU_MISSION:New("CAP Over Rota", mainMenu)
local submenu2 = MENU_MISSION:New("FAC Over Guam" , mainMenu)
local submenu3 = MENU_MISSION:New("GAR Over Guam" , mainMenu)
local submenu4 = MENU_MISSION:New("HKT Over Guam" , mainMenu)
local submenu5 = MENU_MISSION:New("CAS Over Guam" , mainMenu)
local submenu6 = MENU_MISSION:New("Combined Arms" , mainMenu)
--Command Menus
local menuItem1 = MENU_MISSION_COMMAND:New("F4 Phantoms CAP", submenu1, CAP_F4)
local menuItem2 = MENU_MISSION_COMMAND:New("F14 Tomcats CAP", submenu1, CAP_F14)
local menuItem1 = MENU_MISSION_COMMAND:New("O1 Bird Dog FAC", submenu2, FAC_O1)
local menuItem1 = MENU_MISSION_COMMAND:New("A1 Skyraider GAR", submenu3, GAR_A1)
local menuItem1 = MENU_MISSION_COMMAND:New("AH1 Cobra HKT", submenu4, HKT_AH1)
local menuItem1 = MENU_MISSION_COMMAND:New("OV10 Broncho CAS", submenu5, CAS_OV10)
local menuItem1 = MENU_MISSION_COMMAND:New("Anderson Armor", submenu6, Anderson_Armor)
local menuItem2 = MENU_MISSION_COMMAND:New("Orote Armor", submenu6, Orote_Armor)
local menuItem3 = MENU_MISSION_COMMAND:New("Lilypad Armor", submenu6, Lilypad_Armor)
end

-- Functions to be triggered
--function AirSupport1()

-- Functions to be triggered
function CAP_F4()
trigger.action.outText("Phantoms on the way", 12) -- text out to player if you want, if not delete this line.
Spawn_Vehicle_1 = SPAWN:New( "F4CAP001" ):InitLimit( 2, 1 ):SpawnScheduled( 30, 0.5 )
end

function CAP_F14()
trigger.action.outText("Tomcat on the prowl", 12) -- text out to player if you want, if not delete this line.
Spawn_Vehicle_1 = SPAWN:New( "F14CAP001" ):InitLimit( 2, 1 ):SpawnScheduled( 30, 0.5 )
end

function FAC_O1()
trigger.action.outText("Bird Dog on point", 12) -- text out to player if you want, if not delete this line.
Spawn_Vehicle_1 = SPAWN:New( "O1FAC001" ):InitLimit( 1, 1 ):SpawnScheduled( 30, 0.5 )
end

function GAR_A1()
trigger.action.outText("Raider inbound", 12) -- text out to player if you want, if not delete this line.
Spawn_Vehicle_1 = SPAWN:New( "A1GAR001" ):InitLimit( 4, 1 ):SpawnScheduled( 30, 0.5 )
end

function HKT_AH1()
trigger.action.outText("Cobra sweeping the deck", 12) -- text out to player if you want, if not delete this line.
Spawn_Vehicle_1 = SPAWN:New( "AH1HKT001" ):InitLimit( 2, 1 ):SpawnScheduled( 30, 0.5 )
end

function CAS_OV10()
trigger.action.outText("Broncho out to pasture", 12) -- text out to player if you want, if not delete this line.
Spawn_Vehicle_1 = SPAWN:New( "OV10CAS001" ):InitLimit( 2, 1 ):SpawnScheduled( 30, 0.5 )
end

function Anderson_Armor()
trigger.action.outText("Armor Group Deploying at Anderson", 12) -- text out to player if you want, if not delete this line.
Spawn_Vehicle_1 = SPAWN:New( "AndersonArmor" ):InitLimit( 4, 1 ):SpawnScheduled( 30, 0.5 )
end

function Orote_Armor()
trigger.action.outText("Armor Group Deploying at Olf Orote", 12) -- text out to player if you want, if not delete this line.
Spawn_Vehicle_1 = SPAWN:New( "OroteArmor" ):InitLimit( 4, 1 ):SpawnScheduled( 30, 0.5 )
end

function Lilypad_Armor()
trigger.action.outText("Armor Group Deploying at Firebase Lilypad", 12) -- text out to player if you want, if not delete this line.
Spawn_Vehicle_1 = SPAWN:New( "LilypadArmor" ):InitLimit( 4, 1 ):SpawnScheduled( 30, 0.5 )
end

-- Schedule the menu creation on mission start
mist.scheduleFunction(OnMissionStart, {}, 0)