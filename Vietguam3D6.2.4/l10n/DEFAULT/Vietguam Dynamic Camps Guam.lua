
-- Vietguam Random Target Spawn Moose Script for infinite spawning of targets

-- --------------- Ground Targets ------------------------------------------------------------ --

--Spawn_Vehicle_1 = SPAWN:New( "Spawn Vehicle 1" )
--Spawn_Group_1 = Spawn_Vehicle_1:Spawn()

--create ground unit "pool" or tamplate to spawn from. 
GroundTable1 = { "CampA1", "CampA2", "CampA3", "CampA4", "CampA5", "CampA6", "CampA7", "CampA8", "CampA9", "CampA10",  "CampA11",
 "CampA12", "CampA13", "CampA14", "CampA15", "CampA16", "CampA17", "CampA18", "CampA19", "CampA20", "CampA21", "CampA22", "CampA23",
 "CampA24", "CampA25", "CampA26", "CampA27", "CampA28", "CampA29", "CampA30" }

-- Create a zone table of the 195 zones, and spawns a random unit to the random zone chosen.

GroundZoneTable1 = { ZONE:New( "DYNCampA1" ), ZONE:New( "DYNCampA2" ), ZONE:New( "DYNCampA3" ), ZONE:New( "DYNCampA4" )
, ZONE:New( "DYNCampA5" ), ZONE:New( "DYNCampA6" ), ZONE:New( "DYNCampA7" ), ZONE:New( "DYNCampA8" ), ZONE:New( "DYNCampA9" )
, ZONE:New( "DYNCampA10" ), ZONE:New( "DYNCampA11" ), ZONE:New( "DYNCampA12" ), ZONE:New( "DYNCampA13" ), ZONE:New( "DYNCampA14" )
, ZONE:New( "DYNCampA15" ), ZONE:New( "DYNCampA16" ), ZONE:New( "DYNCampA17" ), ZONE:New( "DYNCampA18" ), ZONE:New( "DYNCampA19" )
, ZONE:New( "DYNCampA20" ), ZONE:New( "DYNCampA21" ), ZONE:New( "DYNCampA22" ), ZONE:New( "DYNCampA23" ), ZONE:New( "DYNCampA24" )
, ZONE:New( "DYNCampA25" ), ZONE:New( "DYNCampA26" ), ZONE:New( "DYNCampA27" ), ZONE:New( "DYNCampA28" ), ZONE:New( "DYNCampA29" )
, ZONE:New( "DYNCampA30" ), ZONE:New( "DYNCampA31" ), ZONE:New( "DYNCampA32" ), ZONE:New( "DYNCampA33" ), ZONE:New( "DYNCampA34" )
, ZONE:New( "DYNCampA35" ), ZONE:New( "DYNCampA36" ), ZONE:New( "DYNCampA37" ), ZONE:New( "DYNCampA38" ), ZONE:New( "DYNCampA39" )
, ZONE:New( "DYNCampA40" ), ZONE:New( "DYNCampA41" ), ZONE:New( "DYNCampA42" ), ZONE:New( "DYNCampA43" ), ZONE:New( "DYNCampA44" )
, ZONE:New( "DYNCampA45" ), ZONE:New( "DYNCampA46" ), ZONE:New( "DYNCampA47" ), ZONE:New( "DYNCampA48" ), ZONE:New( "DYNCampA49" )
, ZONE:New( "DYNCampA50" ), ZONE:New( "DYNCampA51" ), ZONE:New( "DYNCampA52" ), ZONE:New( "DYNCampA53" ), ZONE:New( "DYNCampA54" )
, ZONE:New( "DYNCampA55" ), ZONE:New( "DYNCampA56" ), ZONE:New( "DYNCampA57" ), ZONE:New( "DYNCampA58" ), ZONE:New( "DYNCampA59" )
, ZONE:New( "DYNCampA60" ), ZONE:New( "DYNCampA61" ), ZONE:New( "DYNCampA62" ), ZONE:New( "DYNCampA63" ), ZONE:New( "DYNCampA64" )
, ZONE:New( "DYNCampA65" ), ZONE:New( "DYNCampB1" ), ZONE:New( "DYNCampB2" ), ZONE:New( "DYNCampB3" ), ZONE:New( "DYNCampB4" )
, ZONE:New( "DYNCampB5" ), ZONE:New( "DYNCampB6" ), ZONE:New( "DYNCampB7" ), ZONE:New( "DYNCampB8" ), ZONE:New( "DYNCampB9" )
, ZONE:New( "DYNCampB10" ), ZONE:New( "DYNCampB11" ), ZONE:New( "DYNCampB12" ), ZONE:New( "DYNCampB13" ), ZONE:New( "DYNCampB14" )
, ZONE:New( "DYNCampB15" ), ZONE:New( "DYNCampB16" ), ZONE:New( "DYNCampB17" ), ZONE:New( "DYNCampB18" ), ZONE:New( "DYNCampB19" )
, ZONE:New( "DYNCampB20" ), ZONE:New( "DYNCampB21" ), ZONE:New( "DYNCampB22" ), ZONE:New( "DYNCampB23" ), ZONE:New( "DYNCampB24" )
, ZONE:New( "DYNCampB25" ), ZONE:New( "DYNCampB26" ), ZONE:New( "DYNCampB27" ), ZONE:New( "DYNCampB28" ), ZONE:New( "DYNCampB29" )
, ZONE:New( "DYNCampB30" ), ZONE:New( "DYNCampB31" ), ZONE:New( "DYNCampB32" ), ZONE:New( "DYNCampB33" ), ZONE:New( "DYNCampB34" )
, ZONE:New( "DYNCampB35" ), ZONE:New( "DYNCampB36" ), ZONE:New( "DYNCampB37" ), ZONE:New( "DYNCampB38" ), ZONE:New( "DYNCampB39" )
, ZONE:New( "DYNCampB40" ), ZONE:New( "DYNCampB41" ), ZONE:New( "DYNCampB42" ), ZONE:New( "DYNCampB43" ), ZONE:New( "DYNCampB44" )
, ZONE:New( "DYNCampB45" ), ZONE:New( "DYNCampB46" ), ZONE:New( "DYNCampB47" ), ZONE:New( "DYNCampB48" ), ZONE:New( "DYNCampB49" )
, ZONE:New( "DYNCampB50" ), ZONE:New( "DYNCampB51" ), ZONE:New( "DYNCampB52" ), ZONE:New( "DYNCampB53" ), ZONE:New( "DYNCampB54" )
, ZONE:New( "DYNCampB55" ), ZONE:New( "DYNCampB56" ), ZONE:New( "DYNCampB57" ), ZONE:New( "DYNCampB58" ), ZONE:New( "DYNCampB59" )
, ZONE:New( "DYNCampB60" ), ZONE:New( "DYNCampB61" ), ZONE:New( "DYNCampB62" ), ZONE:New( "DYNCampB63" ), ZONE:New( "DYNCampB64" )
, ZONE:New( "DYNCampB65" ), ZONE:New( "DYNCampC1" ), ZONE:New( "DYNCampC2" ), ZONE:New( "DYNCampC3" ), ZONE:New( "DYNCampC4" )
, ZONE:New( "DYNCampC5" ), ZONE:New( "DYNCampC6" ), ZONE:New( "DYNCampC7" ), ZONE:New( "DYNCampC8" ), ZONE:New( "DYNCampC9" )
, ZONE:New( "DYNCampC10" ), ZONE:New( "DYNCampC11" ), ZONE:New( "DYNCampC12" ), ZONE:New( "DYNCampC13" ), ZONE:New( "DYNCampC14" )
, ZONE:New( "DYNCampC15" ), ZONE:New( "DYNCampC16" ), ZONE:New( "DYNCampC17" ), ZONE:New( "DYNCampC18" ), ZONE:New( "DYNCampC19" )
, ZONE:New( "DYNCampC20" ), ZONE:New( "DYNCampC21" ), ZONE:New( "DYNCampC22" ), ZONE:New( "DYNCampC23" ), ZONE:New( "DYNCampC24" )
, ZONE:New( "DYNCampC25" ), ZONE:New( "DYNCampC26" ), ZONE:New( "DYNCampC27" ), ZONE:New( "DYNCampC28" ), ZONE:New( "DYNCampC29" )
, ZONE:New( "DYNCampC30" ), ZONE:New( "DYNCampC31" ), ZONE:New( "DYNCampC32" ), ZONE:New( "DYNCampC33" ), ZONE:New( "DYNCampC34" )
, ZONE:New( "DYNCampC35" ), ZONE:New( "DYNCampC36" ), ZONE:New( "DYNCampC37" ), ZONE:New( "DYNCampC38" ), ZONE:New( "DYNCampC39" )
, ZONE:New( "DYNCampC40" ), ZONE:New( "DYNCampC41" ), ZONE:New( "DYNCampC42" ), ZONE:New( "DYNCampC43" ), ZONE:New( "DYNCampC44" )
, ZONE:New( "DYNCampC45" ), ZONE:New( "DYNCampC46" ), ZONE:New( "DYNCampC47" ), ZONE:New( "DYNCampC48" ), ZONE:New( "DYNCampC49" )
, ZONE:New( "DYNCampC50" ), ZONE:New( "DYNCampC51" ), ZONE:New( "DYNCampC52" ), ZONE:New( "DYNCampC53" ), ZONE:New( "DYNCampC54" )
, ZONE:New( "DYNCampC55" ), ZONE:New( "DYNCampC56" ), ZONE:New( "DYNCampC57" ), ZONE:New( "DYNCampC58" ), ZONE:New( "DYNCampC59" )
, ZONE:New( "DYNCampC60" ), ZONE:New( "DYNCampC61" ), ZONE:New( "DYNCampC62" ), ZONE:New( "DYNCampC63" ), ZONE:New( "DYNCampC64" )
, ZONE:New( "DYNCampC65" )}

-- Spawn a maximum of 275 units, infinitely from the table we built above. We are going to randomize the units as well
-- and randomize the zones using the zones from the zone table we built above.  
-- The units, if they have waypoints, are allowed to stray up to stray up to 25 meters from those waypoints to traverse 
-- Each new SPAWN will randomize the location, with a defined time interval of 30 seconds with 50% time variation (randomization)

Spawn_Vehicle_1 = SPAWN:New( "CampA1" )  
 :InitLimit( 200, 0 )
 :InitRandomizeRoute( 1, 1, 25 )
 :InitRandomizeZones( GroundZoneTable1 )
 :InitRandomizeTemplate( GroundTable1 )
 :SpawnScheduled( 450, .5 )