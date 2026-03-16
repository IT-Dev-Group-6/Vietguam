---
# Vietguam3B7 Performance Analysis

## Mission Overview

- **Map:** Mariana Islands (Guam)
- **Mission file size:** 191,274 lines
- **Units:** 804 groups initially identified
- **Groups:** ~418 total
- **Late activation:** 84 groups
- **Active at mission start:** Majority (initially underestimated)
- **Triggers:** 94 total
  - All `triggerOnce` (good practice — no continuous triggers)
- **Script frameworks:** 5 major frameworks running simultaneously

---

## Script Load Order

| Time   | Script                          | Size          |
|--------|----------------------------------|---------------|
| 0s     | MIST 4.5.122                     | 9,506 lines   |
| +2s    | CTLD (dynamic)                   | 6,932 lines   |
| +4s    | MOOSE 2.9.11                     | 129,724 lines |
| +8s    | CSAR                             | 2,156 lines   |
| +10s   | Grabber (inline) + flags         | —             |
| +12s   | Splash Damage 3.4                | 7,697 lines   |
| later  | VietGuamMenu + Dynamic Camps     | 142 lines     |

---

## Critical Issues

### ~~1. Splash Damage weapon tracking (100 ms interval)~~
- ~~`track_wpns()` runs every **0.1s**~~
- ~~Iterates **all tracked weapons**~~
- ~~Performs:~~
  - ~~Position lookup~~
  - ~~Velocity lookup~~
  - ~~Ray intersection tests~~
- ~~With:~~
  - ~~Up to 100 tracked ground shells~~
  - ~~Player weapons~~
- ~~Results in **300+ DCS API calls every 100 ms**~~

~~**Assessment:** Almost certainly the #1 performance bottleneck.~~ ✅ **Fixed in 3C — refresh rate increased 10×**

---

### 2. Splash Damage event handler overhead
- `WpnHandler:onEvent` fires on **every world event**
- On HIT / KILL / DEAD:
  - Calls `logEvent()`
  - Heavy string building
  - `pcall` wrappers
  - Feature checks even when disabled:
    - VehicleIED
    - GiantExplosionTarget
    - CriticalComponent
    - A10MurderMode
- **Duplicate handler:** `onKillEvent` registered twice → every kill processed twice

---

### 3. CTLD `checkHoverStatus` every 1 second
- Iterates **62+ transport pilot names** every second
- For each airborne pilot:
  - Calls `getCratesAndDistance()`
  - Performs spatial queries
- Pilot list grows dynamically as players join

---

## High Issues

### 4. CTLD `checkAIStatus` every 2 seconds
- Full iteration of transport pilot list
- Zone membership checks
- Runs continuously

---

### 5. CSAR timer accumulation
- Every 5 seconds:
  - Iterates **all helicopter groups**
  - For each new heli:
    - Creates a `checkWoundedGroupStatus` timer per wounded group
- Example:
  - 10 wounded groups × 5 SAR helis = **50 scheduled timers**
- Timers accumulate for the entire mission runtime

---

### ~~6. Splash Damage ground ordnance counting~~
- ~~Every ground unit fire event:~~
  - ~~O(n) iteration of all tracked weapons~~
- ~~Used only to count ground ordnance~~
- ~~Should be a simple counter instead~~

✅ **Fixed in 3C — ground ordnance tracking disabled**

---

## Medium Issues

### 7. Large number of units active at mission start
- Initial estimate:
  - ~720 units active immediately
- All AI:
  - Pathfinding
  - Threat evaluation
  - CPU usage from mission load

⚠️ **Partially addressed in 3C — Tinian/Aguijan and Saipan RED units now gate behind Rota completion; Rota itself still fully active at start**

---

### 8. Dynamic Camps AI spawns
- Up to **200 additional ground units**
- Distributed across **195 zones**
- Combined with existing AI → very high total AI count

---

### 9. Splash Damage memory leaks
- `processedUnitsGlobal` grows unbounded
- `recentExplosions` may grow without cleanup
- Long-running missions increasingly impacted

---

## Recommended Fixes (Ranked by Impact)

### Quick Wins (Config Changes Only)

1. ~~Increase Splash Damage `refreshRate`~~
   ~~- From `0.1` → `0.5` or `1.0`~~
   ~~- Expected **5–10× reduction** in weapon tracking overhead~~ ✅ **Done in 3C**
2. ~~Disable `track_groundunitordnance`~~
   ~~- If enhanced splash for AI tank/ship rounds isn't needed~~ ✅ **Done in 3C**
3. Reduce CTLD transport pilot list
   - Trim unused entries
   - Keep only aircraft actually present in the mission

---

### Medium Effort (Script Edits)

4. Increase CTLD scheduler intervals
   - `checkHoverStatus`: 1s → 5s
   - `checkAIStatus`: 2s → 10s
5. Remove duplicate `onKillEvent` handler in Splash Damage
   - Line ~7530
   - Already called by `WpnHandler`
6. Add early-exit guards in `logEvent()`
   - Skip string building when features are disabled

---

### Larger Effort (Mission Editor Changes)

7. ~~Convert more AI groups to late activation~~
   ~~- Spawn via triggers or MOOSE when needed~~ ⚠️ **Partially done in 3C — Tinian/Saipan gated behind Rota; more groups could still be converted**
8. Reduce Dynamic Camps unit cap
   - From 200 → ~100–120

---

## Additional Findings from Mission Structure Analysis

### Updated Metrics

| Metric                  | Value                                             |
|-------------------------|---------------------------------------------------|
| Total units             | ~1,811 (previously counted only group containers) |
| Active at mission start | ~330 groups (~1,400+ individual units)            |
| Late activation         | 84 groups                                         |
| Trigger zones           | 248                                               |
| Player slots            | 74                                                |
| MOOSE spawners          | 9 (can generate ~120+ groups over time)           |

---

### Newly Identified Structural Issues

- **RED vehicle section**
  - ~50% of entire mission file
  - 145 ground groups
  - 96,729 lines (lines 68,545–165,274)
  - Extensive `"spans"` route data
  - 50+ coordinate pairs per group
  - Heavy AI pathfinding load from mission start

- **Infantry patrol spawners**
  - `INFPATNorth`:
    - 30 max groups, every 60s
  - `INFPATCentral`:
    - 30 max groups, every 120s
  - `INFPATSouth`:
    - 30 max groups, every 300s
  - Up to **90 additional AI groups** spawning continuously

  ⚠️ **Partially addressed in 3C — Guam infantry patrol timers staggered/lengthened; intervals and caps unchanged**

- **Zone evaluation load**
  - 98 coalition-in-zone checks
  - Across 248 zones
  - Evaluated every tick
  - Against ~1,000+ ground units
  - `triggerOnce` still evaluates until fired

- **Framework redundancy**
  - MIST and MOOSE both loaded
  - Significant functional overlap
  - MOOSE already replaces much of MIST

---

## Updated Priority List

| #  | Issue                                                                 | Est. Impact  | Status |
|----|-----------------------------------------------------------------------|--------------|--------|
| ~~1~~  | ~~Splash Damage `refreshRate` at 100 ms~~                         | ~~Huge~~     | ✅ Fixed in 3C |
| 2  | ~1,400 units active at start + infantry spawners                       | Huge         | ⚠️ Partial |
| 3  | 145 RED vehicle groups with complex span routes                         | Large        | ⚠️ Partial (Tinian/Saipan gated) |
| 4  | CTLD 1s / 2s schedulers iterating 62+ pilots                            | Large        | ❌ Not done |
| 5  | Multiple event handler chains processing every world event             | Medium–Large | ❌ Not done |
| 6  | CSAR timer accumulation (N helis × M wounded)                           | Medium       | ❌ Not done |
| 7  | 98 zone checks evaluating every tick                                   | Medium       | ❌ Not done |
| 8  | MIST + MOOSE redundancy                                                 | Medium       | ❌ Not done |
| 9  | Splash Damage memory leaks in long sessions                             | Medium       | ❌ Not done |
| ~~10~~ | ~~Infantry spawner intervals too aggressive (60s)~~               | ~~Medium~~   | ⚠️ Partial (Guam patrols staggered only) |

---

## Suggested Remediation Order

1. ~~Splash Damage configuration~~
   ~~- Increase `refreshRate`~~
   ~~- Disable ground ordnance tracking~~ ✅ **Done in 3C**
2. CTLD scheduler intervals
   - 1s / 2s → 5s / 10s
3. Infantry spawners
   - Increase intervals
   - Reduce caps
4. ~~Late activation~~
   ~~- Convert RED vehicle groups to spawn-on-demand~~ ⚠️ **Partially done in 3C**

---
