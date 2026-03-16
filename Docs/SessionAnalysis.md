# Vietguam Server Session Analysis — Performance Issues & Fixes

## Sessions Analyzed

| Log File | Date (UTC) | Session Window | Version |
|---|---|---|---|
| `dcs-20260310-214448.log` | 2026-03-10 | 17:56–21:44 UTC (empty session) | DCS 2.9.24.20232 |
| `dcs.log` (second session) | 2026-03-10 | 23:27–04:26 UTC | DCS 2.9.24.20232 |
| `dcs.log` (new session) | 2026-03-12 | 00:58–03:12 UTC | DCS 2.9.25.21123 |

**Server:** 8 cores / 16 threads, 96 GB RAM, max 20 FPS cap
**Players (3/10):** Dropshot, Akamai, Potato
**Players (3/12):** Porkchop 1-1, Akamai, Starwars509, Potato

---

## Session Timelines

### 2026-03-10 First Session (17:56–21:44 UTC / 1:56–5:44 PM EDT)

Zero players connected. Server sat in `ssPaused` for 4 hours, then died from a DCS auth server 401 error ("The session has expired"). Unrelated to the mission — DCS license authentication issue.

### 2026-03-10 Second Session (23:27–04:26 UTC / 7:27 PM–12:26 AM EDT)

| UTC | EDT | Event |
|---|---|---|
| 23:29 | 7:29 PM | Dropshot connects (only player) |
| 23:30:15 | 7:30 PM | Simulation starts |
| 23:33:14 | 7:33 PM | **Radio storage > 300 pairs** (brief hitch) |
| 23:37:11 | 7:37 PM | Radio storage self-resolved |
| 23:43:18 | 7:43 PM | **Dropshot disconnects** — UDP address changed (client-side network event); simulation pauses |
| 01:05 | 9:05 PM | Akamai connects; simulation resumes |
| 01:06 | 9:06 PM | Dropshot reconnects — both players on |
| 01:07:55 | 9:07 PM | **Radio storage > 300 pairs** again |
| 01:09:56 | 9:09 PM | Radio storage self-resolved |
| 01:25:41 | 9:25 PM | First `ShapeTable shape not found TYPE_88_75MM_AA_DESTROYED` errors |
| 01:30:10 | 9:30 PM | **Radio storage > 300 pairs** again |
| 01:32:12 | 9:32 PM | Radio storage self-resolved |
| 02:01:03 | 10:01 PM | **Potato connects — all three players on** |
| **02:01:32** | **10:01 PM** | **`SEVERE PRECISION LOSS` + `Failed assert fabsf(f) < 1024`** fires the instant Potato spawns |
| 02:03:50 | 10:03 PM | Potato crashes/leaves; reconnects at 02:06 |
| 02:31:55 | 10:31 PM | Dropshot disconnects |
| 02:39:50 | 10:39 PM | Dropshot reconnects — all three on |
| 03:51:46 | 11:51 PM | Potato disconnects |
| 04:21:37 | 12:21 AM | Dropshot disconnects (UDP change again) |
| 04:26:32 | 12:26 AM | Akamai disconnects; session ends |

### 2026-03-12 Session (00:58–03:12 UTC / 8:58 PM–11:12 PM EDT)

| UTC | EDT | Event |
|---|---|---|
| 00:58:43 | 8:58 PM | Server starts |
| ~01:00 | ~9:00 PM | Porkchop and Akamai connect |
| **01:06:51** | **9:06 PM** | **Base captured → 5m34s main thread freeze** |
| **02:04:21** | **10:04 PM** | **Base captured → 5m43s main thread freeze** |
| **02:16:50** | **10:16 PM** | **Player spawn ("Checking Unit") → 3m33s freeze** |
| **02:20:24** | **10:20 PM** | Player slot change |
| **02:20:51** | **10:20 PM** | **Akamai spawns ("Checking Unit") → 7m49s freeze** |
| 02:28:40 | 10:28 PM | Porkchop and Akamai take off (freeze resolved) |
| 02:29:55 | 10:29 PM | Starwars509 connects |
| 02:30:05 | 10:30 PM | Potato connects |
| 03:11:14 | 11:11 PM | Last combat events |
| 03:12:39 | 11:12 PM | Porkchop disconnects; session ends |

---

## Main Thread Freeze Log (2026-03-12, largest gaps only)

| Rank | Duration | Wall Clock | Trigger |
|------|----------|------------|---------|
| 1 | **7m 49s** | 02:20:51 → 02:28:40 | Player spawn / Checking Unit |
| 2 | **5m 43s** | 02:04:21 → 02:10:04 | `base captured` event |
| 3 | **5m 34s** | 01:06:51 → 01:12:25 | `base captured` event |
| 4 | **3m 33s** | 02:16:50 → 02:20:24 | Player spawn / Checking Unit |
| 5 | **4m 16s** | 01:28:59 → 01:33:13 | Weapon fired event |
| 6 | **4m 11s** | 01:33:13 → 01:37:24 | Takeoff event |

---

## Error Index

| # | Severity | Error | Sessions | Status |
|---|---|---|---|---|
| 1 | **Critical** | Island-wave mass activation on base capture | 3/12 | ❌ Unfixed |
| 2 | **Critical** | EDCORE severe precision loss on player spawn | 3/10 | ❌ Unfixed |
| 3 | **High** | CSAR timer accumulation over session | 3/10, 3/12 | ❌ Unfixed |
| 4 | **High** | Player spawn compound freeze (post-activation) | 3/12 | ❌ Unfixed (blocked by #1) |
| 5 | **Medium** | Radio storage > 300 pairs recurring | 3/10 | ❌ Unfixed |
| 6 | **Medium** | CTLD transport pilot list growth | 3/10, 3/12 | ❌ Unfixed |
| 7 | **Low** | `TYPE_88_75MM_AA_DESTROYED` missing shape (45×) | 3/10 | ❌ Unfixed (mod issue) |
| 8 | **Low** | `bhHook.lua:158` TCP nil index on disconnect | 3/10, 3/12 | ❌ Unfixed (hook issue) |
| 9 | **Low** | Corrupt damage model (MiG-21Bis, A-4E-C) | 3/10, 3/12 | ❌ Unfixed (DCS engine bug) |
| 10 | **Fixed** | Splash Damage 0.1s weapon tracking interval | 3B7 | ✅ Fixed in 3C |
| 11 | **Fixed** | Splash Damage duplicate `onKillEvent` handler | 3B7 | ✅ Fixed in 3C |
| 12 | **Fixed** | Tinian/Saipan waves active at mission start | 3B7 | ✅ Fixed in 3C (gated, not staggered) |
| 13 | **Fixed** | Guam infantry patrol simultaneous spawn | 3B7 | ✅ Fixed in 3C |

---

## Detailed Error Write-Ups

---

### Error 1 — Island-Wave Mass Activation on Base Capture

**Severity:** Critical
**Sessions:** 2026-03-12
**Gaps caused:** 5m34s (01:06:51) and 5m43s (02:04:21)

**What happens:**
When players capture a key airbase (Rota, Tinian) via Combined Arms, `S_EVENT_BASE_CAPTURED` fires. DCS then evaluates all 94 `triggerOnce` conditions. Multiple triggers fire simultaneously, activating the full next-island RED ground wave at once. The DCS AI engine must compute pathfinding for potentially 200+ newly activated units in a single frame, stalling the main simulation thread for 5+ minutes.

The 3C fix correctly *gated* these waves (Tinian spawns only after Rota is cleared), which was a significant improvement. However, when the gate opens, all units in the wave still activate **simultaneously**. The staggering applied to Guam infantry patrols in 3C was never applied to the island-progression waves.

**Log evidence:**
```
02:04:21.528 INFO  Scripting: event:type=base captured,...
-- 5m43s silence --
02:10:04.704 INFO  Scripting: event:type=land,...
```

**Fix required — mission editor:**
Convert the activation triggers for Tinian/Aguijan and Saipan RED waves so they call a Lua function that activates groups in staggered batches. Example approach:

```lua
-- Add to a new script or inline trigger action
local rotaWaveGroups = { "TinianGrp001", "TinianGrp002", ... } -- all group names

local function activateWaveStaggered(groups, batchSize, intervalSeconds)
    local i = 0
    local function activateBatch()
        for b = 1, batchSize do
            i = i + 1
            if groups[i] then
                local grp = Group.getByName(groups[i])
                if grp then grp:activate() end
            end
        end
        if i < #groups then
            timer.scheduleFunction(activateBatch, nil, timer.getTime() + intervalSeconds)
        end
    end
    activateBatch()
end

-- Call this from the trigger instead of direct group activation:
activateWaveStaggered(rotaWaveGroups, 10, 15)  -- 10 groups every 15 seconds
```

The mission trigger that previously activated groups directly should instead call this function. This spreads the pathfinding load over 2–5 minutes instead of hitting all at once.

---

### Error 2 — EDCORE Severe Precision Loss on Player Spawn

**Severity:** Critical
**Sessions:** 2026-03-10 (second session)
**Log time:** 02:01:32 UTC (10:01 PM EDT)

**What happens:**
```
ERROR EDCORE: Severe precision loss! Half-float has 10-bit mantissa
Failed assert fabsf(f) < 1024
```
This fires the instant Potato's client spawns, with all three players (Dropshot, Akamai, Potato) on simultaneously. It means the DCS engine tried to compress a physics value (velocity, position delta, or damage value) into a 10-bit half-float but the value exceeded ±1024. This fires on the main simulation thread during the game state sync to Potato's client.

This happened at ~90 minutes of accumulated mission state. The floating-point value that blew up is likely a position delta or velocity value for a unit that had been running a very long time. Potato immediately crashed and left 2 minutes later, consistent with receiving corrupted spawned state.

**Likely contributing factors:**
- Long session (90+ minutes) causing float drift in physics objects
- Simultaneous 3-player sync forcing a large state package to be compressed at once
- Possibly a unit with an extreme physics state (very high speed projectile, or a unit that had been alive the entire session)

**Fix options:**
- No direct Lua fix — this is a DCS engine assertion. However, reducing long-lived unit counts (fewer units surviving the full session length) reduces the probability.
- The island-wave staggering (Error 1 fix) reduces how many units accumulate state over a long session.
- Setting a max mission duration or periodic restart for long sessions is the most reliable mitigation.

---

### Error 3 — CSAR Timer Accumulation

**Severity:** High
**Sessions:** 2026-03-10, 2026-03-12
**File:** `CSARVG2.lua`

**What happens:**
`csarFixedUnits` contains **62 hard-coded unit names** (helicargo1–25, MEDEVAC #1–16, MEDEVAC RED #1–21, MEDEVAC BLUE #1–21). Each time a new CSAR-eligible group is detected, the code at lines 1887–1897 loops through all 62 fixed units and for each one, schedules a `checkWoundedGroupStatus` timer per wounded group:

```lua
for key, unitName in pairs(csar.csarFixedUnits) do          -- 62 entries
    if csar.csarUnits[unitName] == nil then
        csar.csarUnits[unitName] = unitName
        for _woundedName, _groupInfo in pairs(csar.woundedGroups) do  -- grows over session
            timer.scheduleFunction(csar.checkWoundedGroupStatus, ...)
        end
    end
end
```

`checkWoundedGroupStatus` re-schedules itself every 1–5 seconds per (unit, wounded_group) pair. After 90 minutes with multiple crashes and ejections, the timer count can reach:

- Example: 10 active CSAR units × 20 wounded groups = **200 timers firing every 1–5 seconds**
- Each timer does zone checks, distance calculations, group state queries

Additionally, `woundedGroups` entries for already-rescued pilots are **never removed** if the rescue path exits via a non-cleanup branch, meaning the table grows monotonically over the session.

`checkWoundedGroupStatus` itself re-schedules at line 1104:
```lua
timer.scheduleFunction(csar.checkWoundedGroupStatus, _args, timer.getTime() + 1)
```
...every 1 second when a rescue is in progress. With many simultaneous wounded groups this is a significant per-second overhead.

**Fix required — `CSARVG2.lua`:**

1. Add cleanup: ensure `woundedGroups[_woundedGroupName] = nil` is always called when a rescue completes or a wounded pilot dies/times out (verify all exit paths in `checkWoundedGroupStatus` include cleanup).
2. Cap `woundedGroups` entries — if the table exceeds a threshold (e.g. 15), remove the oldest entries.
3. Reduce the re-schedule interval in `checkWoundedGroupStatus` from 1s to 3–5s when no heli is nearby.

---

### Error 4 — Player Spawn Compound Freeze (Post-Activation)

**Severity:** High
**Sessions:** 2026-03-12
**Gaps caused:** 3m33s (02:16:50) and 7m49s (02:20:51)

**What happens:**
Both freezes are triggered by a player entering a new aircraft slot. The last log entry before each freeze is:
```
INFO  SCRIPTING: Checking Unit - Andersen AFB_A-10C II_276-1
```
This message comes from `CSARVG2.lua:424` in the `PlayerEnterUnit` event handler. The `checkDisabledAircraftStatus` call immediately after it does essentially nothing (csarMode = 0).

The actual freeze is the **DCS engine struggling to sync the accumulated game state** to the spawning client. The two 5+ minute base-capture freezes (Error 1) activated 200+ AI units whose pathfinding is still computing. When a player tries to spawn, DCS must package and transmit the full current simulation state to the new client — with hundreds of units mid-pathfinding, this sync hangs the main thread.

The second freeze (7m49s) is longer than the first (3m33s) because more AI computation has queued up.

**Fix:**
This issue is fully downstream of Error 1. Fixing the base-capture staggering will eliminate the AI computation backlog, making player spawns fast again.

---

### Error 5 — Radio Storage > 300 Pairs

**Severity:** Medium
**Sessions:** 2026-03-10 (fires at 23:33, 01:07, 01:30, 04:19 UTC)

**What happens:**
DCS logs `"Radio storage is filled with more than 300 radio pairs"`. This occurs when the radio frequency management table fills up. Each occurrence self-resolves within 1–2 minutes.

The 23:33 occurrence is notable — it fires only ~3 minutes after Dropshot joined (the only player at that point), suggesting CTLD registers a large number of frequencies at startup.

**Contributing cause:**
`CTLD_dyn2VG.lua`'s `checkHoverStatus` runs every 1 second and iterates all 62+ transport pilot names. Each iteration may register radio beacons or frequencies for active pilots. With CTLD registering frequencies for every potential pilot slot at initialization, the 300-pair limit is hit quickly.

**Fix — `CTLD_dyn2VG.lua`:**
- Audit CTLD's startup sequence to identify what registers 300+ radio pairs in the first 3 minutes.
- Only register radio frequencies for pilot names that correspond to units actually present in the current mission, rather than all entries in the static `transportPilotNames` list.

---

### Error 6 — CTLD Transport Pilot List Growth

**Severity:** Medium
**Sessions:** 2026-03-10, 2026-03-12
**File:** `CTLD_dyn2VG.lua`

**What happens:**
`checkHoverStatus` runs every **1 second** and iterates `ctld.transportPilotNames` (62+ entries). For each airborne pilot it calls `getCratesAndDistance()`, which performs spatial queries. `checkAIStatus` runs every **2 seconds** with a full iteration and zone membership checks.

As players join and leave, the dynamic `S_EVENT_BIRTH` handler (line 6783) adds pilot unit names to `ctld.transportPilotNames`. The list only grows — there is no corresponding removal when a player leaves or changes slots, except when the unit type changes to a non-transport type. Over a long session the list expands, making every 1s and 2s tick more expensive.

**Fix — `CTLD_dyn2VG.lua`:**
1. Increase `checkHoverStatus` interval: 1s → 5s
2. Increase `checkAIStatus` interval: 2s → 10s
3. Add a `PlayerLeaveUnit` event handler to remove the unit name from `transportPilotNames` when a player leaves a transport slot.

---

### Error 7 — Missing `TYPE_88_75MM_AA_DESTROYED` Shape (45 occurrences)

**Severity:** Low
**Sessions:** 2026-03-10

**What happens:**
Every time a `Type_88_75mm_AA` gun is destroyed, DCS tries to load a wreckage shape named `TYPE_88_75MM_AA_DESTROYED` and fails with `ShapeTable shape not found`. This fires 45 times across the session.

**Cause:** The server is missing a wreckage model from the Vietnam Assets Pack (VAP). The VAP likely includes this model in a client-side assets file that was not installed server-side.

**Fix:** Install the full Vietnam Assets Pack on the server, or if the server runs headless without rendering, confirm that missing shapes on a headless server do not cause performance overhead (they do not — these are purely graphical warnings).

---

### Error 8 — `bhHook.lua:158` TCP Nil on Disconnect

**Severity:** Low
**Sessions:** 2026-03-10, 2026-03-12
**File:** `C:\Users\DCSgoon\Saved Games\MemphisBBQ\Scripts\Hooks\bhHook.lua`

**What happens:**
```
ERROR LuaHooks: [string "bhHook.lua"]:158: attempt to index upvalue 'tcp' (a nil value)
```
Fires on every player disconnect. The TCP connection is already closed by the time this line executes, so `tcp` is nil.

**Fix — `bhHook.lua`:**
Add a nil guard at line 158 (and 168, which fires similarly):
```lua
if tcp ~= nil then
    tcp:send(...)
end
```
This is a cosmetic fix — the error is non-fatal and does not affect gameplay.

---

### Error 9 — Corrupt Damage Model (MiG-21Bis, A-4E-C)

**Severity:** Low
**Sessions:** 2026-03-10, 2026-03-12

**What happens:**
```
Error: Unit [MiG-21Bis]: Corrupt damage model.
Error: Unit [A-4E-C]: Corrupt damage model.
```
Fires every time a MiG-21Bis or A-4E-C slot is occupied. This is a known DCS engine bug with third-party mod aircraft damage models.

**Fix:** No mission-level fix available. These are mod-level DCS engine issues. Check the A-4E-C and MiG-21Bis mod versions — the issue may be fixed in newer releases of those mods.

---

## Fix Priority & Implementation Plan

### Tier 1 — Stop the Stutters (Mission Editor)

**1. Stagger Tinian/Aguijan wave activation** *(highest impact)*
- Open `mission` file in DCS Mission Editor
- Find the triggers that activate the Tinian/Aguijan RED ground groups when Rota is cleared
- Replace direct group activation with a Lua `Do Script` action that activates groups in batches of 10 every 15 seconds
- Expected result: Eliminates the 5+ minute base-capture freeze

**2. Stagger Saipan wave activation**
- Same approach as above, for the Saipan progression gate
- Expected result: Eliminates the second 5+ minute base-capture freeze

### Tier 2 — Reduce Background Load (Script Edits)

**3. CSAR woundedGroups cleanup** (`CSARVG2.lua`)
- Audit all exit paths in `checkWoundedGroupStatus` to ensure `woundedGroups[name] = nil` is called on completion
- Add a cap: if `#woundedGroups > 15`, remove the oldest entry
- Increase idle re-schedule interval from 1s to 5s when no heli is within 10km of a wounded group

**4. CTLD scheduler intervals** (`CTLD_dyn2VG.lua`)
- `checkHoverStatus`: 1s → 5s
- `checkAIStatus`: 2s → 10s
- Add player-leave cleanup for `transportPilotNames`

**5. Trim static CTLD pilot list** (`CTLD_dyn2VG.lua`)
- Trim `ctld.transportPilotNames` (and any static initialization lists) to only include units actually present in the mission

### Tier 3 — Cosmetic / Mod Fixes

**6. Install VAP server assets**
- Install the full Vietnam Assets Pack on the server to eliminate the 45× `TYPE_88_75MM_AA_DESTROYED` shape errors

**7. Fix `bhHook.lua` nil guard**
- Add nil check on `tcp` at lines 158 and 168

---

## Notes on the 3C Changes

The 3C update significantly reduced startup load and ordered island progression correctly. The remaining issues are:

| 3C Change | Effect | Remaining Gap |
|---|---|---|
| Splash Damage ground ordnance tracking off | ✅ Major CPU bottleneck removed | None |
| Splash Damage refresh rate 10× | ✅ Weapon tracking 10× cheaper | None |
| Tinian/Saipan gate behind Rota/Tinian | ✅ Drastically less load at mission start | ⚠️ Wave activation is still simultaneous when gate opens |
| Northern carrier/Tarawa gate behind Rota | ✅ Fewer units at start | None |
| Guam infantry patrol stagger | ✅ Spreads patrol spawning over time | ⚠️ Same stagger not applied to island-wave activation |

The island-wave stagger is the natural next step in the same direction as the 3C changes — the pattern is already established, it just needs to be extended to the progression gates.
