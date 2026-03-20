# Vietguam 3C

![Vietguam 3C — Welcome Back to the Jungle](Docs/vietguam3c-promo.png)

A DCS World multiplayer mission for the **Mariana Islands** theater.

## Scenario

June 1978. North Vietnam has allied with guerilla fighters occupying the Mariana Islands — creating "Vietguam." Blue (US) forces must destroy enemy jungle camps, convoys, naval patrols, and six main bases while conducting CSAR operations.

**Island progression:** Rota → Tinian/Aguijan → Saipan → Guam

## Repository Structure

```
Vietguam3C/          — Extracted .miz contents (deploy-ready)
  mission            — Main mission Lua table (~5.2MB)
  l10n/DEFAULT/      — Scripts, audio, and images
    VietGuamMenu.lua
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

1. Edit scripts in `Vietguam3C/l10n/DEFAULT/` or the `mission` file
2. Re-zip `Vietguam3C/` as `Vietguam3C.miz` (standard ZIP, no compression required)
3. Place `.miz` in the server missions directory

## Frameworks

| Framework | Version | Notes |
|---|---|---|
| MOOSE | 2.9.11 | Do not modify |
| MIST | 4.5.122 | Do not modify |
| CTLD | — | Cargo/logistics system |
| CSAR | — | Combat Search & Rescue |
| Splash Damage | 3.4.2 VG | Patched — static object crash fix applied |

## Server

- DCS 2.9.24 / Mariana Islands theater
- 8 cores / 96 GB RAM, 20 FPS cap (headless)
- Required mods: Vietnam Assets Pack (server-side install required for wreckage models)
