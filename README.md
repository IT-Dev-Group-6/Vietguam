# Vietguam 3D

![Vietguam 3D](Docs/Goon_Squad_Vietguam_3d.png)

A DCS World multiplayer mission for the **Mariana Islands** theater.

## Scenario

June 1974, Guam. The war in Vietnam ended a few years ago with the last U.S. combat troops having pulled out of the country. In a surprising move North Vietnam has allied itself with a group of guerilla fighters on the Mariana Islands. The guerilla fighter’s intentions are to remove all U.S. forces from the island with force in an effort to create a new Communist country called Vietguam. The recent war in Vietnam has left the North Vietnamese military weakened and preoccupied with capturing South Vietnam following the U.S. withdrawal, none the less they have sent minimal military forces to the Islands in support of the attempted revolution.

**Island progression:** Rota → Tinian/Aguijan → Saipan → Guam

## Repository Structure

```
Vietguam3D6.2.0/     — Extracted .miz contents (deploy-ready)
  mission            — Main mission Lua table
  l10n/DEFAULT/      — Scripts, audio, and images
    VG_Economy.lua
    VG_CTLD_Overhaul.lua
    VG_HVT_Extraction.lua
    VG_Performance (1).lua
    EWRS.lua
    Vietguam Dynamic Camps Guam.lua
    CSARVG2.lua
    CTLD_dyn2VG.lua
    Splash_Damage_3.4.2_VG.lua
    Moose2.9.11.lua
    mist_4_5_122.lua
Docs/                — Analysis, release notes, and issue tracking
Logs/                — DCS server logs from live sessions
```

## Deployment

1. Edit scripts in `Vietguam3D6.2.0/l10n/DEFAULT/` or the `mission` file
2. Re-zip `Vietguam3D6.2.0/` as `Vietguam3D6.2.0.miz` (standard ZIP, no compression required)
3. Place `.miz` in the server missions directory

## Frameworks & Scripts

| Script | Notes |
|---|---|
| MOOSE 2.9.11 | Do not modify |
| MIST 4.5.122 | Do not modify |
| CTLD | Cargo/logistics system |
| CSAR | Combat Search & Rescue |
| Splash Damage 3.4.2 VG | Patched — static object crash fix applied |
| VG_Economy | Credit economy, rank system, weapon restrictions, F10 shop — replaces VietGuamMenu |
| VG_CTLD_Overhaul | Per-aircraft cargo limits, supply crates, warehouse resupply |
| VG_HVT_Extraction | Dynamic SF extraction across 25 HVT zones — replaces 19 static mission triggers |
| EWRS | Early Warning Radar System — GCI/BRA callouts via MOOSE |
| VG_Performance | Post-load optimization patch — load last |

## Required Mods

All players need the aircraft mods for a full experience. The tech/asset mods are required server-side and recommended client-side for correct unit visuals.

### Aircraft

| Mod | Download |
|---|---|
| A-4E-C Skyhawk | [GitHub](https://github.com/Community-A-4E/community-a4e-c/releases/latest) |
| C-130 Hercules (Anubis) | [ED Forums](https://forum.dcs.world/topic/252075-dcs-super-hercules-mod-by-anubis/) |
| OH-6A Cayuse | [GitHub](https://github.com/tobi-be/DCS-OH-6A/releases) |
| VWV A-1 Skyraider | [VWV Package](https://github.com/tspindler-cms/tetet-vwv/releases) |
| VWV A-5 Vigilante | [VWV Package](https://github.com/tspindler-cms/tetet-vwv/releases) |
| VWV F-8 Crusader | [VWV Package](https://github.com/tspindler-cms/tetet-vwv/releases) |
| VWV H-2 Seasprite | [VWV Package](https://github.com/tspindler-cms/tetet-vwv/releases) |
| VWV MiG-17 | [VWV Package](https://github.com/tspindler-cms/tetet-vwv/releases) |
| VWV MiG-21MF | [VWV Package](https://github.com/tspindler-cms/tetet-vwv/releases) |
| VWV O-1 Bird Dog | [VWV Package](https://github.com/tspindler-cms/tetet-vwv/releases) |

### Tech / Assets (server-side required)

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

