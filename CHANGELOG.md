# Vietguam Changelog

All notable changes to the Vietguam mission are listed here, newest first.

---

## [6.3.60] — 2026-12-27
Covers every change since the last public release, 3D6.2.4. Version numbers no longer use "3D".

### Campaign
- Added campaign saves. Open islands, captured bases, credits and ranks carry over a restart if the server allows it (see the README).
- Changed island unlocks. Destroy 80% of an island's Red ground units to open the next one (was 100%). On Guam, capturing North West Field opens Lakenfield and capturing Won Pat opens South Hill.
- Added Red counterattacks. Five vehicles drive to a base Blue captured, and three in a row that you fail to stop give it back to Red. Andersen, Olf Orote and Lilypad are safe.
- Added Red base repairs. A Red base left alone for 30 minutes gets 10% of its garrison back, then 10% more every 10 minutes. Any hit restarts the clock.
- Added Red supply convoys that repair damaged bases, 10% for each truck that arrives. They are marked on the F10 map.
- Changed enemy CAP. MiG numbers follow the number of Blue players, from 2 up to 8 in the air. They may also come for you after kills near a Red airfield.
- Changed the ending. Killing the VG Leader wins the campaign, but the mission goes on.

### Ground war on Guam
- Added Ranger patrols that search the jungle for VG camps, mark them with red smoke and call for an air strike. Blue smoke marks the Rangers.
- Added Blue supply convoys that deliver munitions or fuel to Blue bases.
- Added ambushes and MEDEVAC calls for both. Helicopter pilots have 15 minutes to pick up the wounded with CSAR.
- Added VG mortar attacks near firebases, with a mortar team to hunt down.
- Added intel. Each Special Forces extraction and each Ranger ambush you win marks a Red group on the F10 map.
- Added target marks from the shop O-1 Bird Dog: F10 > Support > Request FAC mark.
- Added radio voice calls for ground troops.

### Economy
- Changed kill rewards: infantry 5 (was 2), ground vehicles 10 (was 4), SAMs 25 (was 8), helicopters 25 (was 10), aircraft 40 (was 15), ships 60 (was 30). Enemy structures now pay 5.
- Changed CSAR rescues to 50 credits (was 35).
- Changed starting credits to 1,000 (was 250), and Blue gains 50 more every 10 minutes.
- Changed the cost of dying to 25 credits and 25 rank points (was 100 of each). You keep half of your unlanded credits, and a CSAR rescue pays back the other half if you ejected.
- Changed flight time pay. Every aircraft now earns it, up to 90 minutes a sortie.
- Changed CTLD. Troops, vehicles, crates and FOBs now cost credits, with prices in the F10 menu. Unused troops, vehicles and large FOB crates are refunded.
- Added Cost of War, the dollar cost of your sortie in the landing debrief.
- Fixed the AH-1 Cobra in the AI Air Support shop. It took your credits and never showed up.
- Removed shop items that did nothing (smoke markers, illumination flare, zone resupply) and the CTLD supply crates.

### Aircraft and weapons
- Added slots for the A-7E, F-8E, Mirage IIIO, Su-22 and AH-6L, plus more Viggen, F-104C and Mi-8 slots.
- Added dynamic spawns for the A-7E, F-8E, F-100D, F-104G, Mirage IIIO, Su-22, A-37 and AH-6L, plus more Vietnam War Vessels aircraft.
- Added ZELL launch platforms at Andersen for the F-104G and F-100D (DCS modules).
- Changed the AH-64D to its gun and unguided rockets only, as a stand-in for the AH-1. The Harrier is limited to its gun pod, unguided bombs, unguided rockets and Sidewinders.
- Changed the 1974 weapon rules. Guided missiles now have to be on an approved list, and scarce weapons are capped.
- Changed base stock. Andersen starts with 750 of each munition and other airfields with 500. Automatic resupply runs every 30 minutes, up to 100 of each weapon.
- Removed the T-45 and MB-339, and the F/A-18C from the carriers.

### Support and navigation
- Added three tankers: Texaco (boom), Arco (drogue) and Shell (carrier). Move Texaco or Arco with an F10 map marker.
- Added TACAN beacons at Saipan, Tinian, Rota, North West Field, Won Pat and Olf Orote.
- Added six kneeboard pages.
- Changed the briefing images. Seven pages now show what you can do, plus a new front page.
- Added more dynamic spawn pads at Firebase Lilypad.
- Changed Andersen and Orote with a B-52 line, parked aircraft, hooches and revetments.
- Turned on easy communications.

### Fixes and performance
- Fixed base capture. False "Red has captured" messages at mission start are gone, and North West Field no longer reports as Saipan.
- Fixed troop pickup zones opening when Blue only flew over a Red base. Blue has to own the base.
- Fixed loading troops at Won Pat after capturing it.
- Fixed picking up a CTLD crate by hovering, which took far longer than the intended 10 seconds.
- Fixed jungle camps, which stopped spawning for good after 100 camps.
- Reduced script load from EWRS, CSAR and MIST.

---

## [3D6.2.4] — 2026-05-03
- Drastically Reduced amount of enemy units on start up and overall for performance boost.
- Changed Guam supply caches to be dynamic spawn to reduce frame rate and lag issues. Only a few will be active at any given time.
- Upgraded the difficulty in the Northern SAM Sites
- Removed Shoreline Patrol boats... Because nobody fucks with them but once every 10 weeks anyways.
- Replaced various enemy units to improve performance.
- Fixed issues with CSAR script attempting to index shit that didn't matter.
- Fixed issues with the Extraction script.
- Fixed issues with missing MIST objects.
- Added new GM Bench lua to assist with future updates on the admin side.
- Addressed issues with spawning Harriers and Helos at Orote.
- Removed various static items and units causing lag and framerate issues.
- Adjusted Special Forces Team size so that the OH-6 can now extract them.
- Overhauled the Custom Briefing pages and mission brief to correctly reflect changes made.

---

## [3D6.2.0] — 2026-04-11
- Aircraft selection reverted to 1974 timeframe with period-correct weapons; aircraft and munitions available prior to late 1974 only
- Implemented VG_Economy: credit economy, player ranking system, and weapon restrictions
- Redesigned F10 menu to integrate economy system and updated CTLD/CSAR options
- Special Forces Extraction (VG_HVT_Extraction) — now unlimited, randomly placed, one at a time; economy-integrated with credit awards; use the SF Extraction F10 menu (not CTLD extract)
- Added EWRS (Early Warning Radar System) — GCI/BRA callouts via MOOSE
- Added VG_CTLD_Overhaul — per-aircraft cargo limits, supply crates, warehouse resupply
- Added VG_Performance — post-load optimization patch (load last)
- Updated Splash Damage to 3.4.2 VG — patched for static object crash on DCS 2.9.25+
- Updated CSAR to v3 (CSARVG2.lua)
- Added PersistentWorld 2.16e

---

## [3C9] — 2026-03-15
- Added rangefinder units for updated flak — now tracks at correct altitudes
- Adjusted SAM groups with correct rangefinder/tracking units — range and altitude improved
- Adjusted Splash Damage Lua for better compatibility with current DCS native splash damage
- Reimplemented recent changes confirmed not to cause crashes

---

## [3C2] — 2026-03-11
- Replaced all VAP 150 AA units with Insurgent Ural ZU-23 (fixes DCS half-float assertion crash)
- Replaced all Flak 88 units with S-60 Type59 Artillery (Flak 88 had no damage model and couldn't fire)
- Added linear progression triggers for Guam:
  - Northwest Field must be captured before Lakenfield spawns enemies
  - South Hill and its 3 southern air defense sites do not load until all Red units at Won Pat are destroyed

---

## [3C] — 2026-03-10
- Splash Damage ground ordnance tracking disabled (major performance gain)
- Splash Damage refresh rate reduced 10× (0.1s → ~1s)
- Tinian/Aguijan Red ground units now only spawn after ALL Rota Red ground units are destroyed
- Saipan Red ground units now only spawn after ALL Tinian Red ground units are destroyed
- Northern Blue Carrier and Tarawa only activate after ALL Rota Red ground units are destroyed
- Guam Red infantry patrol spawn timers staggered (no longer all simultaneous at mission start)

---

## [3B1] — 2025-11-23
- Added persistence (experimental; removed in subsequent update due to issues)
- Reduced allotted enemy infantry on patrol

---

## [3B] — 2025-11-11
- Reduced enemy allotment and spawn timers for jungle camps
- Reduced enemy infantry patrol allotment and spawn timers
- Adjusted infantry patrol routes — no longer interfere with extraction missions
- Implemented static scenery removal scripts
- Moved C-130 spawn locations (faster taxi, avoids light poles)
- Removed factories, convoys, and supply caches (performance)
- Removed UH-60L DAP from dynamic spawn

---

## [3A7] — 2025-10-30
- Reworked factories and supply caches — no longer spam spawn
- Added T-45 to carriers and all airfields
- Added Radio Hooches at Orote, Lilypad, and Anderson (Armed Forces Radio Saigon)
- Re-added CV-11s (North and South) to fix arresting cable issues
- Various enemy unit repositioning and skill adjustments
- TACAN fix attempted for both modern carriers

---

## [3A5] — 2025-10-20
- Factories and supply caches now send convoys to attached bases (2 factories + 4 caches per base)
- Fixed enemy CAP — no longer spawns from Blue-held airbases
- Fixed Special Forces CTLD extraction mission spawn bugs
- Added CTLD pickzone to Northwest Field (once Blue-controlled)
- Fixed spawnable Allied Air Assets (were spawning without armaments)
- Fixed briefing panel pages (ALT+B in-game)
- Fixed F10 map drawings for Red/Blue base control status
- Fixed convoys routing through airbases

---

## [3A2] — 2025-09-28
- Most flak/AAA units now have rangefinders
- Flak units vary in caliber and skill
- Enemy camps rearranged away from Won Pat/Anderson approach paths
- Northwest Field added to active play (destroy nearby camp to capture)
- Enemy cargo fleet added (Tinian → South Hill resupply route)
- Added armor spawn options under F10 menu (Anderson, Orote, Lilypad)
- Fixed enemy CAP not spawning from Blue-captured bases
- Fixed MiG-29 (removed overpowered AA missiles)
- Added Shturm ATGMs to Mi-24
- Fixed Special Forces extraction trigger bugs

---

## [3A1] — 2025-09-25
- Reduced static enemy units at mission start
- Reduced dynamic enemy camp allotment on Guam; extended spawn timers
- Eliminated Blue AI units and SAMs at mission start
- Reduced static scenery and carrier fleet ship counts
- Removed battleships and enemy helicopter flights
- Added visible zones to F10 map
- Added Blue units to Blue bases for Combined Arms

---

## [3A] — 2025-07-31
- Dynamic enemy ground spawns on Guam (200+ zones, many unit variations)
- Adjusted enemy CAP and helo patrol spawn timers for performance
- Removed numerous static units in key locations
- Removed WW2 naval fleet (major framerate impact)

---

## [2g] — 2025-07-21
- Fixed A-10 spawn bug
- Fixed CTLD pickzone base-capture bug
- Replaced initial seeker flights with AH-1 Cobras at mission start
- Renamed East FOB to Firebase Lilypad; added artillery
- Added USS Maddox, USS New Jersey, USS Missouri (16" guns via Combined Arms)
- North Carrier Group now active at mission start
- Added spawnable CAP (F-8, F-14), FAC (O-1), GAR (A-1), HKT (AH-1W), CAS (OV-10) flights
- Added MiG-17 enemy CAP northwest of Guam
- Fixed CSAR — only ejected pilots trigger rescue; pilots no longer invincible
- Fixed MiG-21 CAP return routing

---

## [2f] — 2025-07-14
- Upgraded Splash Damage to 3.4 with napalm support
- Timeline advanced to **1978**; two new period-correct aircraft added
- Fixed CTLD for dynamic spawn compatibility
- Fixed Essex class carrier waypoint bug
- Updated enemy SAM sites with correct track/search radar units
- MiG-15 patrols added northeast of Guam

---

## [2a] — 2025-06-30
- All bases now capturable
- Dynamic spawns with period-correct aircraft and munitions
- Rota, Tinian, Saipan added to play area
- Enemy CAP spawns fixed (infinite until base captured, randomized)
- Carrier fleet and Tarawa move after all Guam/Rota bases are captured
- Boss mission added after Saipan capture

---

## [1.1] — 2025-06-19
- Added F4U-1D IV to Anderson and Olf Orote
- Added Essex Class Carrier with F4U-1D IV spawns
- Added Apache (gun + unguided rockets only)
- Added Mi-8 (guns, dumb bombs, unguided rockets only)
- Added Mi-24 (guns, unguided rockets only)

---

## [1.0] — 2025-06-14
Initial release. Operation Island Echo — June 1974, Guam, Western Pacific.
- Hostile guerilla faction ("Vietguamese") has seized the Mariana Islands
- Objectives: air superiority, locate strongholds, coordinate ground intervention
