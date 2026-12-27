# Vietguam

![Vietguam](Docs/Goon_Squad_Vietguam_3d.png)

A DCS World co-op multiplayer mission for the **Mariana Islands** theater. Players fly for Blue against an AI Red force in a campaign that can carry over between server restarts.

**Current version:** 6.3.60. See [CHANGELOG.md](CHANGELOG.md) for what changed since 3D6.2.4.

## Scenario

June 1974, Guam. The war in Vietnam ended a few years ago with the last U.S. combat troops having pulled out of the country. In a surprising move North Vietnam has allied itself with a group of guerilla fighters on the Mariana Islands. The guerilla fighter’s intentions are to remove all U.S. forces from the island with force in an effort to create a new Communist country called Vietguam. The recent war in Vietnam has left the North Vietnamese military weakened and preoccupied with capturing South Vietnam following the U.S. withdrawal, none the less they have sent minimal military forces to the Islands in support of the attempted revolution.

**Island progression:** Rota → Tinian/Aguijan → Saipan → the secret VG base and the VG Leader

- Destroy 80% of an island's Red ground units to open the next island.
- Guam is fought at the same time. North West Field and Won Pat are open from the start. Capturing North West Field opens Lakenfield, and capturing Won Pat opens South Hill.

## Features

- **Ground war on Guam:** Ranger patrols search the jungle for VG camps, and Blue supply convoys drive between bases. Both can be ambushed and will call for air support and MEDEVAC.
- **Red fights back:** Red counterattacks captured bases, repairs its damaged bases and sends supply convoys to them. MiG numbers follow the number of Blue players.
- **Economy and ranks:** Earn credits for kills, rescues and flight time, then spend them on AI air support, armor and CTLD loads.
- **Helicopter work:** CTLD troops and crates, CSAR, MEDEVAC and Special Forces extraction.
- **1974 weapons:** Bases only stock weapons that fit the period, with a few stand-ins such as the AIM-9L for the Harrier.
- **Tankers:** Texaco (boom), Arco (drogue) and Shell (carrier). Texaco and Arco can be moved with an F10 map marker.
- **Kneeboards:** Six in-game pages cover the rules, the campaign, TACAN stations, Shrike seekers, tankers and support.

## Repository Structure

```
Vietguam_6.3.60.miz  — The mission, ready to run
Vietguam_6.3.60/     — Extracted .miz contents
  mission            — Main mission Lua table
  options
  theatre
  warehouses         — Aircraft and weapon stock at every base
  KNEEBOARD/IMAGES/  — The six kneeboard pages
  l10n/DEFAULT/      — Scripts, audio, and images
    VG_Economy.lua
    VG_CTLD_Overhaul.lua
    VG_HVT_Extraction1.lua
    VG_Performance (1).lua
    VG_Campaign.lua
    VG_Save.lua
    VG_GroundWar.lua
    VG_Convoy.lua
    VG_Counterattack.lua
    VG_RedRepair.lua
    VG_RedCAP.lua
    VG_Intel.lua
    VG_Immersion.lua
    VG_Tankers.lua
    Vietguam Dynamic Camps Guam.lua
    Vietguam Dynamic Supply Cache.lua
    EWRS.lua
    CSARVG3.lua
    CTLD_dyn2VG.lua
    gm_bench.lua
    Splash_Damage_3.4.2_VG.lua
    Moose2.9.11.lua
    mist_4_5_122.lua
Archive/             — Older versions
Docs/                — Analysis, release notes, and images
Logs/                — DCS server logs from live sessions
```

## Deployment

To run the mission, place `Vietguam_6.3.60.miz` in the server missions directory.

To change it:

1. Edit scripts in `Vietguam_6.3.60/l10n/DEFAULT/` or the `mission` file
2. Zip the **contents** of `Vietguam_6.3.60/` (not the folder itself) as a new `.miz` (standard ZIP, no compression required)
3. Place the `.miz` in the server missions directory

If you save the mission in the Mission Editor with mods installed, DCS can add them to the required list again. To clear it, open the `mission` file in the `.miz` and empty the `["requiredModules"]` table before you share it.

### Saving campaign progress

Progress is saved every 5 minutes and at mission end: open islands, bases Blue holds, credits, ranks, counterattack counts and the VG Leader win. Aircraft, shop purchases, warehouse stock and single destroyed units are not saved.

Saving needs `os`, `io` and `lfs`, which DCS blocks by default. To allow them, put `--` in front of these lines in `Scripts/MissionScripting.lua` in the DCS install folder:

```lua
--sanitizeModule('os')
--sanitizeModule('io')
--sanitizeModule('lfs')
```

- This gives **every** mission the server runs access to files on that computer, so only do it on a server that runs missions you trust.
- A DCS update can put the original file back. Check it after each update.
- Without this change the mission runs normally, but every restart is a new campaign.
- The save is `Vietguam_campaign.lua` in `Missions/Saves/` in the server's Saved Games DCS folder, with a `.bak` next to it. To start over, stop the mission and delete both.

## Frameworks & Scripts

| Script | Notes |
|---|---|
| MOOSE 2.9.11 | Do not modify |
| MIST 4.5.122 | Do not modify |
| CTLD | Cargo/logistics system. Troops, vehicles and crates cost credits |
| CSAR | Combat Search & Rescue, also used for Ranger and convoy MEDEVAC |
| Splash Damage 3.4.2 VG | Patched — static object crash fix applied |
| EWRS | Early Warning Radar System — GCI/BRA callouts |
| VG_Economy | Credit economy, rank system, 1974 weapon stock, CTLD prices, F10 shop |
| VG_CTLD_Overhaul | Per-aircraft cargo and troop limits |
| VG_HVT_Extraction | Dynamic SF extraction across 40 zones |
| VG_Performance | Lowers the load of CTLD, CSAR, MIST and the jungle camps |
| VG_Campaign | Opens islands and the Guam bases |
| VG_Save | Saves campaign progress across restarts |
| VG_GroundWar | Ranger patrols, ambushes and MEDEVAC on Guam |
| VG_Convoy | Blue supply convoys on Guam |
| VG_Counterattack | Red attacks on captured bases, and base capture messages |
| VG_RedRepair | Red base repairs and Red supply convoys |
| VG_RedCAP | MiG numbers, patrol areas and reactions |
| VG_Intel | Marks a Red group on the F10 map after an SF extraction or a won Ranger ambush |
| VG_Immersion | O-1 Bird Dog target marks and mortar attacks on firebases |
| VG_Tankers | Texaco, Arco and Shell |
| gm_bench | Performance logging for admins |

## Mods

The mission file does not list any mod as required, so DCS should not ask for one when you load it or join. The mods below are for the full experience:

- **Aircraft mods:** you need a mod to fly its aircraft. If you don't have one, pick another slot. Server hosts can also swap or remove those slots in the Mission Editor.
- **Vietnam War Vessels:** strongly recommended for servers and players. Many enemy buildings and trucks, the Red supply convoys, the MASH trucks, the Firebase Lilypad sea floats, and the shop's O-1 Bird Dog and A-1 Skyraider come from it. Without it they may be missing.
- **OV-10A Bronco:** the server also needs this one for the OV-10 in the shop.

### Aircraft

| Mod | Download |
|---|---|
| A-4E-C Skyhawk | [GitHub](https://github.com/Community-A-4E/community-a4e-c/releases/latest) |
| C-130 Hercules (Anubis) | [ED Forums](https://forum.dcs.world/topic/252075-dcs-super-hercules-mod-by-anubis/) |
| A-7E Corsair II (Jax Lam) | [Mod page](https://modhangar.com/mods/a-7e-corsair/) (the author paused downloads on 25 December 2026) |
| A-37B Dragonfly (Jax Lam) | [Mod page](https://modhangar.com/mods/a-37b/) |
| AH-6L Little Bird | [GitHub](https://github.com/NettoZer0/AH-6L/releases) |
| F-8E Crusader (Jax Lam) | [Mod page](https://modhangar.com/mods/f-8e/) (the author paused downloads on 25 December 2026) |
| F-104C Starfighter (VSN) | [ED Forums](https://forum.dcs.world/topic/147247-vsn-flyable-aircraft-mods/) |
| Mirage III E/O (Jax's Boneyard) | The author has taken the download down |
| OV-10A Bronco | [ED Forums](https://forum.dcs.world/topic/307951-ov-10a-bronco-mod-by-split-air-teamand-more/) |
| Su-22M4 (VinntoreZ) | [Mod page](https://modhangar.com/mods/su-22m4/) |
| OH-6A Cayuse | [GitHub](https://github.com/tobi-be/DCS-OH-6A/releases) |
| VWV A-1 Skyraider | [VWV Package](https://github.com/tspindler-cms/tetet-vwv/releases) |
| VWV A-5 Vigilante | [VWV Package](https://github.com/tspindler-cms/tetet-vwv/releases) |
| VWV F-8 Crusader | [VWV Package](https://github.com/tspindler-cms/tetet-vwv/releases) |
| VWV H-2 Seasprite | [VWV Package](https://github.com/tspindler-cms/tetet-vwv/releases) |
| VWV MiG-17 | [VWV Package](https://github.com/tspindler-cms/tetet-vwv/releases) |
| VWV MiG-21MF | [VWV Package](https://github.com/tspindler-cms/tetet-vwv/releases) |
| VWV O-1 Bird Dog | [VWV Package](https://github.com/tspindler-cms/tetet-vwv/releases) |

### Tech / Assets (strongly recommended)

All VWV ships, buildings, and the Vietnam Assets Pack ship together in the **TeTeT Vietnam War Vessels** package.

| Mod | Download |
|---|---|
| Vietnam War Vessels (VWV) — includes all ships, boats, buildings, and Vietnam Assets Pack | [GitHub](https://github.com/tspindler-cms/tetet-vwv/releases) · [ED Forums](https://forum.dcs.world/topic/338387-tetets-vietnam-war-vessels/) |

**Vessels included in VWV:**
- USS Bon Homme Richard CVA-31
- USS New Jersey BB62
- USS Allen M Sumner DD692 · USS Bigelow DD942 · USS Laffey DD724 · USS Maddox DD731
- USS Fletcher FRAMII · USS The Sullivans DD537
- USS Forrest Sherman DD931
- USS Knox DE1052 · USS Gray DE1054 · USS Kirk DE1087
- PBR MkII · P-4 Torpedo Boat

