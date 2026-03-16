# Vietguam Mission Issues Tracker

A running log of diagnosed server/script issues, their root causes, and fix status.
Use this as a reference when building automated mission file checks.

---

## Issue Index

| # | Severity | Component | Summary | Status |
|---|---|---|---|---|
| 1 | Critical | EDCORE | Severe precision loss on 3rd player spawn | Fixed in 3C |
| 2 | High | Vietnam Assets Pack | Missing `TYPE_88_75MM_AA_DESTROYED` wreckage shape | Pending (server mod) |
| 3 | Medium | CTLD | Radio storage >300 pairs warning at startup | Open |
| 4 | High | Dynamic Camps / MIST | MIST unit DB overload from 200 alive spawned groups | Fixed 2026-03-12 |
| 5 | High | CSAR | Duplicate `checkWoundedGroupStatus` timers on heli respawn | Fixed 2026-03-12 |
| 6 | Low | MIST | `Object doesn't exist` errors on mass-kill events | Open (harmless) |
| 7 | Low | bhHook.lua | TCP nil error on every player disconnect | Open (non-fatal) |
| 8 | Info | Dropshot | Recurring UDP source address changes causing disconnects | Not a mission issue |

---

## Detailed Entries

---

### Issue 1 — Severe Precision Loss on 3rd Player Spawn
**Severity:** Critical
**Session:** 2026-03-10
**Status:** Fixed in 3C

**Symptom:** All players experienced simultaneous lag/stutter the moment a 3rd player spawned into a slot (~90 min into session).

**Log evidence:**
```
02:01:32 UTC — ERROR EDCORE: Severe precision loss! Half-float has 10-bit mantissa
              Failed assert fabsf(f) < 1024
```
Fires the instant Potato's client syncs to the server. Potato crashed/left 2 min later.

**Root cause:** Accumulated floating-point drift in a unit's physics state (velocity or position delta) exceeded the ±1024 range of a 10-bit half-float. DCS tries to compress physics state for network sync; the assertion fires on the main simulation thread, briefly corrupting state sent to all clients.

**Fix applied (3C):** Staggered unit spawning (Tinian/Saipan units now conditional on prior island cleared) reduced accumulated state at the 90-min mark.

**Detection check:** Search log for `Severe precision loss` or `Failed assert fabsf`.

---

### Issue 2 — Missing Vietnam Assets Pack Wreckage Shape
**Severity:** High (visual/asset integrity)
**Session:** 2026-03-10, 2026-03-12
**Status:** Open — requires server mod install

**Symptom:** Every time a `Type_88_75mm_AA` gun is destroyed, server logs a shape lookup failure. 45 occurrences in the 2026-03-10 session.

**Log evidence:**
```
ShapeTable shape not found TYPE_88_75MM_AA_DESTROYED
```

**Root cause:** Vietnam Assets Pack wreckage model not installed server-side. Clients see the wreckage; server doesn't load it.

**Fix:** Install full Vietnam Assets Pack on the dedicated server, or remove `Type_88_75mm_AA` units from the mission if the mod cannot be server-installed.

**Detection check:** Search log for `ShapeTable shape not found`. Cross-reference unit types in mission against server's installed mods.

---

### Issue 3 — CTLD Radio Storage >300 Pairs
**Severity:** Medium
**Session:** 2026-03-10, 2026-03-12
**Status:** Open

**Symptom:** Warning fires within 3 minutes of first player connect, then again on each new player join. Self-resolves within 1–2 minutes. Can cause brief network hitch.

**Log evidence:**
```
23:33 UTC — Radio storage is filled with more than 300 radio pairs
```

**Root cause:** CTLD registers radio frequencies for all transport pilot names and logistic units at init. With 25 transport names + logistic units + FARP beacons, the total exceeds DCS's 300-pair radio storage limit.

**Fix direction:** Reduce `ctld.transportPilotNames` list size, defer beacon registration until units are actually spawned, or batch-register frequencies rather than all at init.

**Detection check:** Search log for `Radio storage is filled`.

---

### Issue 4 — MIST Unit DB Overload from Dynamic Camps Spawn Cap
**Severity:** High
**Session:** 2026-03-12
**Status:** Fixed 2026-03-12

**Symptom:** 343-second server log blackout starting at 02:04:21 UTC (~65 min into session). AI units froze for all players. Multiple cascading gaps throughout the session.

**Log evidence:**
- Gap from `02:04:21` → `02:10:04` (343s, wall clock)
- Followed by additional gaps: 256s, 119s, 214s before server stabilized
- Pattern of smaller gaps (20–160s) throughout the entire session from 01:00 onward

**Root cause:** MIST's `updateAliveUnits` coroutine iterates ALL units in `mist.DBs.unitsByNum` every 0.2 seconds, calling `Unit.getByName()` and `unit:getPosition()` for each. With `InitLimit(200, 0)` in Dynamic Camps, up to 200 alive spawned groups × 3–8 units each = 600–1,600 additional units added to MIST's tracking table on top of the ~1,811 mission-file units. At peak (~2,000–3,400 total tracked units), the coroutine backlogged faster than DCS could drain it.

**Fix applied:**
- `Vietguam Dynamic Camps Guam.lua` line 63: `InitLimit(200, 0)` → `InitLimit(75, 0)`
- `Vietguam Dynamic Camps Guam.lua` line 67: `SpawnScheduled(450, .5)` → `SpawnScheduled(600, .3)`

Reduces max tracked dynamic units by ~60% and reduces MIST BIRTH event frequency by ~25%.

**Detection check (mission file):** Parse `Vietguam Dynamic Camps Guam.lua` for `InitLimit` values >100. Flag `SpawnScheduled` intervals <300s. Count total units in mission file and warn if >1500.

---

### Issue 5 — CSAR Duplicate `checkWoundedGroupStatus` Timers on Heli Respawn
**Severity:** High
**Session:** 2026-03-12 (contributing factor to cascading gaps)
**Status:** Fixed 2026-03-12

**Symptom:** Over a long session, timer load from CSAR grows proportionally to (number of heli respawns) × (number of active wounded groups). Each timer fires every 1–5 seconds.

**Root cause:** In `CSARVG2.lua`, the `S_EVENT_BIRTH` handler (line 403–415) schedules a `checkWoundedGroupStatus` timer for every active wounded group × every CSAR helicopter. `checkWoundedGroupStatus` reschedules itself every 1–5s indefinitely until the wounded group is nil. On each heli respawn, NEW duplicate chains are created without checking if one already exists. After K respawns with N wounded groups: K×N timer chains firing every 1–5s.

**Fix applied:** Added `csar.activeCheckTimers = {}` deduplication table. Timer is only scheduled if no active chain exists for the (heli, woundedGroup) pair. Chain cleared from the table when wounded group is nil.

**Key lines modified:**
- `CSARVG2.lua:194` — added `csar.activeCheckTimers = {}`
- `CSARVG2.lua:1037-1041` — guard before initial schedule
- `CSARVG2.lua:415-419` — guard before respawn schedule
- `CSARVG2.lua:1064-1067` — clear tracking key on chain termination

**Detection check:** Parse CSAR script for `timer.scheduleFunction(csar.checkWoundedGroupStatus` calls not wrapped in a deduplication guard. Check for `csar.activeCheckTimers` presence.

---

### Issue 6 — MIST `Object doesn't exist` on Mass-Kill Events
**Severity:** Low (logged error, no gameplay impact)
**Session:** 2026-03-12
**Status:** Open (harmless, no fix needed)

**Symptom:** Three scripting errors during heavy bombing runs.

**Log evidence:**
```
02:34:42 UTC — ERROR SCRIPTING: [string "l10n/DEFAULT/mist_4_5_122.lua"]:1526: Object doesn't exist
02:46:33 UTC — ERROR SCRIPTING: [string "l10n/DEFAULT/mist_4_5_122.lua"]:1538: Object doesn't exist
03:09:15 UTC — ERROR SCRIPTING: [string "l10n/DEFAULT/mist_4_5_122.lua"]:1526: Object doesn't exist
```

**Root cause:** MIST's `addDeadObject` event handler processes kill events and calls `Object.getPosition(val.object)` (line 1526) and a similar call at line 1538. When multiple units die simultaneously (e.g., a Mk-82 hit killing many units at once), by the time MIST processes the event queue, some object references are already invalid in the DCS engine. DCS throws `Object doesn't exist`.

**Fix:** Cannot fix without modifying MIST (not allowed). Error is caught by pcall and doesn't crash the mission.

**Detection check:** Search log for `mist_4_5_122.lua.*Object doesn't exist`. If frequency is very high (>10 per hour), may indicate mass-destruction events worth investigating.

---

### Issue 7 — bhHook.lua TCP Nil Error on Player Disconnect
**Severity:** Low (non-fatal)
**Session:** All sessions
**Status:** Open (server hook issue, not mission)

**Symptom:** Error fires on every player disconnect.

**Log evidence:**
```
ERROR LuaHooks (Main): [string "...bhHook.lua"]:158: attempt to index upvalue 'tcp' (a nil value)
```

**Root cause:** The `bhHook.lua` script on the server attempts to use a TCP connection object after it has already been closed on disconnect. The error fires at lines 158 and 168. Non-fatal.

**Fix:** Add a nil check in `bhHook.lua` before indexing `tcp`. This is a server-side hook, not in the mission file.

**Detection check:** Search log for `bhHook.lua.*attempt to index upvalue 'tcp'`. Presence is expected; alert only if firing at unexpected times (not on disconnect events).

---

### Issue 8 — Dropshot Recurring UDP Source Address Changes
**Severity:** Info
**Session:** 2026-03-10
**Status:** Not a mission issue

**Symptom:** Dropshot disconnected twice in one session due to UDP source address changes.

**Log evidence:**
```
23:43 UTC — client UDP address changed, disconnect
04:21 UTC — client UDP address changed, disconnect
```

**Root cause:** Dropshot's ISP or router is reassigning UDP ports mid-session (likely due to NAT timeout or VPN behavior). DCS detects the address change and forces a client disconnect.

**Fix:** Client-side network configuration (static NAT mapping, disable VPN kill-switch, adjust UDP timeout settings on router).

**Detection check:** Search log for `UDP port changed` followed quickly by `disconnecting client`. Flag if same player disconnects this way more than once per session.

---

## Automated Check Recommendations

For a mission file checker, consider these rules:

### Script checks (`.lua` files in `l10n/DEFAULT/`)
| Check | Rule | Severity |
|---|---|---|
| Dynamic spawn cap | `InitLimit(N, ...)` where N > 100 | High |
| Spawn interval | `SpawnScheduled(N, ...)` where N < 300 | High |
| CSAR timer dedup | `checkWoundedGroupStatus` schedule not guarded by dedup table | High |
| MIST modification | Any edit to `mist_4_5_122.lua` lines other than settings | Warning |
| MOOSE modification | Any edit to `Moose2.9.11.lua` | Warning |
| Splash damage interval | `Splash_Damage` refresh rate < 0.5s | Medium |

### Mission file checks (`mission` Lua table)
| Check | Rule | Severity |
|---|---|---|
| Total unit count | Count all `["unitId"]` entries; warn if >1500 | High |
| Trigger count | Count `triggerOnce` entries; warn if >100 | Medium |
| Missing mod units | Unit types not in a known vanilla+allowed-mods list | Medium |
| FARP/capture zone proximity | Multiple capturable zones within 500m of each other | Low |

### Log checks (`dcs.log`)
| Check | Pattern | Severity |
|---|---|---|
| Precision loss | `Severe precision loss` | Critical |
| Lua freeze | Wall-clock gap >60s between scripting events | High |
| Missing shapes | `ShapeTable shape not found` | Medium |
| MIST errors | `mist_4_5_122.lua.*Object doesn't exist` | Low |
| CSAR timer flood | `checkWoundedGroupStatus` in error log repeatedly | Medium |
| Radio overload | `Radio storage is filled` | Medium |
| Hook errors | `bhHook.lua.*tcp` | Low |
