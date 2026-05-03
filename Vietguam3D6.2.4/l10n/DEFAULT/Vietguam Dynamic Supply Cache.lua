
-- Vietguam Random Target Spawn Moose Script for infinite spawning of targets

-- --------------- Ground Targets ------------------------------------------------------------ --

--Spawn_Vehicle_1 = SPAWN:New( "Spawn Vehicle 1" )
--Spawn_Group_1 = Spawn_Vehicle_1:Spawn()

--create ground unit "pool" or tamplate to spawn from. 
GroundTable1 = { "VGSupplyCache", }

-- Create a zone table of the 20 zones, and spawns a random unit to the random zone chosen.

GroundZoneTable1 = { ZONE:New( "Supply Cache" ), ZONE:New( "Supply Cache-1" ), ZONE:New( "Supply Cache-2" ), ZONE:New( "Supply Cache-3" )
, ZONE:New( "Supply Cache-4" ), ZONE:New( "Supply Cache-5" ), ZONE:New( "Supply Cache-6" ), ZONE:New( "Supply Cache-7" ), ZONE:New( "Supply Cache-8" )
, ZONE:New( "Supply Cache-9" ), ZONE:New( "Supply Cache-8" ), ZONE:New( "Supply Cache-9" ), ZONE:New( "Supply Cache-10" ), ZONE:New( "Supply Cache-11" )
, ZONE:New( "Supply Cache-12" ), ZONE:New( "Supply Cache-13" ), ZONE:New( "Supply Cache-14" ), ZONE:New( "Supply Cache-15" ), ZONE:New( "Supply Cache-16" )
, ZONE:New( "Supply Cache-17" ), ZONE:New( "Supply Cache-18" ), ZONE:New( "Supply Cache-19" ), ZONE:New( "Supply Cache-20" ), }

-- Spawn a maximum of 15 units, infinitely from the table we built above. We are going to randomize the units as well
-- and randomize the zones using the zones from the zone table we built above.  
-- The units, if they have waypoints, are allowed to stray up to stray up to 25 meters from those waypoints to traverse 
-- Each new SPAWN will randomize the location, with a defined time interval of 300 seconds with 50% time variation (randomization)

Spawn_Vehicle_1 = SPAWN:New( "VGSupplyCache" )  
 :InitLimit( 15, 0 )
 :InitRandomizeRoute( 1, 1, 25 )
 :InitRandomizeZones( GroundZoneTable1 )
 :InitRandomizeTemplate( GroundTable1 )
 :SpawnScheduled( 300, .5 )