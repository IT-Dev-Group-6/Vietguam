# Vietguam — Discord Changelog (Pre-Git History)

This document captures the mission development history as posted in the group Discord, covering from the original concept through version 3C9. All dates and authors are as originally posted.

---

## Afghanistan Playground (Pre-Vietguam era)
**Doc** — 3/15/2025 4:12 PM

- Mission Name: Afghanistan Playground
- Map: Afghanistan
- Tacview Port: 42678 (Telemetry) / 42679 (Control)
- Features: Tacview Enabled — No Delay

---

## Mission Orders
**Special Order VG-193c** — June 17, 1978 (in-universe document)

![Mission Order](mission-order-VG193c.jpg)

> OPERATION PACIFIC FOLLY — unofficially "VIETGUAM". Combat deployment to Anderson AFB, Guam / U.S. Naval Special Fleet, Pacific. Objectives: recapture Guam, Rota, Tinian, and Saipan; destroy jungle camps, supply caches, convoys, naval fleets, SAM sites, AAA, weapon factories, and chemical plants. Signed: Brig. Gen. J. Garrison, Commander of Special Operations.

---

## Original Concept Briefing
**Chops** — 6/14/2025 3:25 PM

**Operation: Island Echo**
- Date: March 1974
- Location: Guam, Western Pacific
- Briefing Officer: Lt. Col. Dropshot
- Clearance Level: BLACK-ALPHA

> In the shadow of U.S. withdrawal from Vietnam, guerilla fighters aligned with North Vietnamese hardliners are operating out of Guam — an unacceptable breach on American soil. Objectives: establish air superiority, confirm guerilla strongholds, and prepare for ground intervention.

---

## Version 1.1
**Chops** — 6/19/2025 8:14 PM

- Added F4U-1D IV to Anderson and Olf Orote
- Added Essex Class Carrier to Carrier Group with F4U-1D IV spawns
- Added Apache (gun + unguided rockets only, no Longbow radar)
- Added Mi-8 (guns, dumb bombs, unguided rockets only)
- Added Mi-24 (guns, unguided rockets only)

---

## Vietguam 2a
**Chops** — 6/30/2025 5:53 PM

- All bases now capturable
- Dynamic spawns with period-correct aircraft and munitions
- Tarawa repositioned — now moving, further off the coast of Guam
- Rota, Tinian, Saipan, and others added; fewer troops but higher skill and SAMs
- Enemy CAP spawns fixed — now infinite until base captured, more random timing/amount
- NVA Naval fleet moved
- Carrier fleet and Tarawa will move once all bases on Guam and Rota are captured
- Scripted boss mission added after capture of Saipan leading to VG Leader
- Various immersion messages added

---

## CSAR Addition
**Ak** — 7/10/2025 7:03 PM

- 18 custom CSAR missions added, selectable via F10 menu
- Downed Blue pilots can be CSAR'd; popup message with radio frequency for navigation
- Confirmed working in the Huey

---

## Vietguam 2f
**Dropshot** — 7/14/2025 7:04 PM

- Fixed CTLD for dynamic spawn compatibility
- Upgraded Splash Damage to 3.4 — actual napalm explosions
- Timeline advanced to **1978** to include 2 new aircraft (limited to unguided munitions or earliest AA munitions)
- Fixed Essex class carrier waypoint bug
- Updated enemy SAM sites with correct track and search radar units
- MiG-15s now patrol off the northeast coast of Guam
- Various minor fixes

---

## Vietguam 2g
**Dropshot** — 7/21/2025 8:12 PM

- Fixed A-10 Warthog not being spawnable
- Fixed CTLD pickzones preventing base capture with dropped troops
- Replaced initial seeker flights with AH-1 Cobras at mission start (fog of war improvement)
- Renamed East FOB to **Fire Base Lilypad** (in honor of Bacon); added more artillery
- Added period-correct ships: USS Maddox, USS New Jersey (Big J), USS Missouri (Mighty Mo) — 16" guns available via Combined Arms
- Adjusted period-correct munitions for 1978 accuracy
- North Carrier Group now active at mission start (be aware of SAMs on Tinian and Saipan)
- Added spawnable CAP flights: F-8 Crusaders and F-14 Tomcats over Rota
- Added spawnable FAC flights: O-1 Bird Dogs over Guam (fragile; drop flares/smoke on targets)
- Added spawnable GAR flights: A-1 Skyraiders over Guam (500 lbers, napalm, gun/rocket)
- Added spawnable HKT flights: AH-1W Cobras from Firebase Lilypad, perimeter patrol
- Added spawnable CAS flights: OV-10 Broncos from northeast of Anderson, perimeter patrol
- Added MiG-17 enemy CAP northwest of Guam
- Fixed CSAR — only ejected pilots now activate rescue; pilots no longer invincible
- Fixed enemy MiG-21 CAP return routing (no longer overflies Olf Orote)

---

## Server Poll — Next Mission
**Dropshot** — 7/26/2025 6:38 PM

Community vote results:
- **Next map:** Syria (36%)
- **Time period:** Present day (50%)
- **Enemy mix:** Blend of Air and Ground (35%), blend of difficulties (30%)

---

## Vietguam 3A
**Dropshot** — 7/31/2025 10:40 PM

- Dynamic enemy ground spawns on Guam — many more unit variations and placements
- Adjusted enemy CAP spawn timers and amounts for performance
- Adjusted enemy helo patrol spawn timers and totals for performance
- Removed numerous static units in key locations
- Adjusted static enemy unit placements
- Changed some enemy flak types in key locations
- Removed WW2 naval fleet (was causing large framerate drops)

---

## Memphis BBQ — Syria Foothold
**Dropshot** — 8/11/2025 8:22 PM

- Syria Foothold uploaded to Memphis BBQ server

---

## Vietguam 3A1
**Dropshot** — 9/25/2025 9:14 PM

Performance improvements:
- Reduced static enemy units at mission start
- Reduced total dynamic enemy camp allotment on Guam
- Extended time between dynamic camp spawns
- Eliminated Blue AI units at mission start
- Eliminated Blue AI SAMs at Firebase Lilypad and Olf Orote
- Reduced static buildings/scenery across the map
- Reduced both carrier fleet ship counts
- Eliminated battleships offshore
- Eliminated enemy helicopter flights
- Removed all enemy ammo stockpiles (supply caches with tents remain)

Enemy changes:
- Extra SAM sites on Rota
- Relocated many enemy units at various bases
- Changed type/skill of enemy flak and AAA

Map changes:
- Added visible zones to F10 map for base identification (aesthetic)
- Added Blue units to Blue bases for Combined Arms use

Required mods (to see units as intended):
- Vietnam Assets Pack, Vietnam War Vessels, OV-10 Bronco, A-4E-C, F-104, OH-6, Hercules

---

## Memphis BBQ Server Info
**Doc** — 10/1/2025 8:26 PM

- Address: `50.116.44.155:10309`
- Password: Jenny's number — 8675309

---

## Vietguam 3A2
**Dropshot** — 9/28/2025 7:49 PM

Enemy AAA and Flak:
- Most flak/AAA units now have range finders — more accurate; slow and low is dangerous
- Flak units now vary in caliber and skill

Enemy camps:
- Rearranged to not interfere with takeoff/landing at Won Pat and Anderson

Northwest Field:
- Now active and in play — small camp nearby; destroy to capture NWF

Enemy cargo fleet:
- Enemy cargo ships spotted leaving Tinian en route to resupply South Hill

Combined Arms:
- Added armor spawn options under F10 menu at Anderson, Orote, and Lilypad

Fixed enemy CAP spawns:
- Enemy CAP no longer spawns from Blue-captured airbases

Unit adjustments:
- Enemy units spaced out at various bases; more precise targeting required
- Various units added across the map

Fixed MiG-29 and Mi-24:
- Removed overpowered air-to-air missiles from MiG-29
- Added Shturm ATGMs to Mi-24

Special Forces Extraction:
- Fixed various trigger bugs causing incorrect spawns

---

## Vietguam 3A5
**Dropshot** — 10/20/2025 3:10 PM

- Factories and supply caches now send convoys to attached bases (except Northwest Field)
- Enemy will attempt to recapture Guam bases unless factories and supply caches are destroyed
- Each base has 2 factories and 4 supply caches with different spawn times and routes
- Fixed enemy CAP spawns — should not spawn from Blue-held airbases
- Addressed Special Forces CTLD extraction mission spawn issues
- Added/moved various enemy units
- Fixed briefing panel pages (Left ALT + B in-game) to reflect latest changes
- Fixed F10 map drawings for Red/Blue base control indicators
- Fixed convoys routing through airbases (was causing momentary Red recapture)
- Added CTLD pickzone to Northwest Field (once Blue-controlled)
- Fixed spawnable Allied Air Assets — were spawning without armaments

---

## Vietguam 3A7
**Dropshot** — 10/30/2025 2:38 PM

- Reworked factories and supply caches — no longer spam spawn; still send convoys if not destroyed
- Added T-45 to carriers and all airfields
- Added three Radio Hooches at Orote, Lilypad, and Anderson playing Armed Forces Radio Saigon
- Re-added CV-11s (North and South) to address arresting cable issues
- Various enemy unit repositioning and skill adjustments
- Enemy CAP repositioned
- TACAN fix attempted for both modern carriers

---

## Vietguam 3B
**Dropshot** — 11/11/2025 11:20 AM

Performance update:
- Reduced enemy allotment in jungle camps and adjusted spawn timers
- Reduced enemy infantry patrol allotment and spawn timers
- Adjusted infantry patrol routes — no longer interfere with extraction missions; now coincide with jungle camp locations
- Implemented multiple static scenery removal scripts
- Moved C-130 spawn locations to reduce taxi time and avoid light poles
- Removed factories, convoys, and supply caches (performance)
- Removed UH-60L DAP from dynamic spawn
- Removed Blue AI SAMs at Firebase Lilypad and Olf Orote

---

## Vietguam 3B1 (Persistence Test)
**Dropshot** — 11/23/2025 12:21 PM

- Added persistence
- Reduced allotted enemy infantry on patrol for performance

---

## Persistence Removed
**Dropshot** — 12/5/2025 6:48 PM

- Vietguam reloaded on Memphis BBQ without persistence due to ongoing issues

---

## C-130J Addition
**Dropshot** — 1/29/2026 6:37 PM

- C-130J added to Vietguam

---

## CTLD for C-130J (Partial)
**Dropshot** — 1/30/2026 9:04 PM

- CTLD now available on Vietguam except for the C-130J (pending future update)

---

## Vietguam 3C
**Dropshot** — 3/10/2026 12:02 PM

![Vietguam 3C — Welcome Back to the Jungle](vietguam3c-promo.png)

Performance and progression overhaul. Credited: Doc (AI scripting assistance).

- Splash Damage ground ordnance tracking set to **off** — major performance improvement
- Splash Damage refresh rate reduced 10× (was 0.1s, now ~1s interval)
- Tinian and Aguijan Red ground units now **only spawn after ALL Rota Red ground units are destroyed** (small contingent left for triggers)
- Saipan Red ground units now **only spawn after ALL Tinian Red ground units are destroyed**
- Northern Blue Carrier and Tarawa now **only activate after ALL Rota Red ground units are destroyed**
- Guam Red infantry patrol spawn timers staggered — no longer all simultaneous at mission start

Summary: Progression now enforces Rota → Tinian/Aguijan → Saipan → Guam (playground) order.

---

## Vietguam 3C2
**Dropshot** — 3/11/2026 9:09 PM

Credited: Doc, Chops.

- Removed all VAP 150 AA units; replaced with **Insurgent Ural ZU-23** (resolves DCS math/half-float assertion issue)
- Replaced all Flak 88 units with **S-60 Type59 Artillery** (Flak 88 had no damage model and could not fire)
- Added multiple new triggers for Guam — linear progression enforced:
  - Northwest Field must be captured before Lakenfield loads enemies
  - South Hill and its 3 southern air defense sites do not load until all Red ground units at Won Pat are destroyed

---

## Vietguam 3C9
**Dropshot** — 3/15/2026 10:38 PM

Credited: Ak, Doc (extensive help).

- Added appropriate rangefinder units for updated flak — tracks correctly and at greater altitudes
- Adjusted SAM groups with correct rangefinder/tracking units — track higher and further
- Adjusted Splash Damage Lua for better compatibility with current DCS native splash damage
- Reimplemented various recent changes confirmed not to cause crashes

Upcoming: Future updates will phase out aircraft outside the 1975/1976 timeframe (F-16, A-10, F-18, etc.) to return Vietguam to its 1978 storyline roots.

---

## Vietguam 3D6.2.0
**Dropshot** — 4/11/2026

![Vietguam 3D](Goon_Squad_Vietguam_3d.png)

Credited: Baked Potato (AI assistance).

- Aircraft selection reverted to the original 1974 timeframe with period-correct weapons — nothing post-late-1974 available
- Implemented a fully functional economy system: credits awarded for destroying enemy bases, buildings, and units
- Full player ranking system integrated with the economy
- Redesigned F10 menu to support economy, ranking, and updated CTLD/CSAR options
- Special Forces Extraction missions are now unlimited and randomly placed — one at a time; look for green smoke; mission prompt on-screen and re-displayable via F10 menu; fully integrated with economy (credit awards on success); **use SF Extraction F10 option, not CTLD Extract/Insert**
- Added EWRS (Early Warning Radar System) — GCI/BRA callouts for friendly aircraft
- Added CTLD Overhaul — per-aircraft cargo limits, supply crates, warehouse resupply
- Added performance optimization patch (loads last at mission start)
- Updated Splash Damage to 3.4.2 VG — static object crash fix applied
- Updated CSAR to v3

---

*Document compiled from Discord channel history. Pre-git development history for reference.*
