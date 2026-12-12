# Plug World: businesses, jobs and missions

Two resources that give the city a working economy from day one.

## BizOS (`dpc_bizos`)
- **Create a business** (admins): stand where the counter/office should be and run
  `/createbiz retail 12 Corner Store on Grove`
  (`type` = retail, automotive, food or media; `12` = the owner's server ID). It gets a map blip and a "manage" point.
- **Owners and managers** open the menu at that point to see the balance, deposit or withdraw cash, see recent activity, hire someone standing nearby (by server ID), change ranks or let staff go.
- Ranks: Staff → Supervisor → Manager. Managers can handle staff and the ledger but can't promote anyone to Manager or let a Manager go; only the owner can.
- All money moves on the server with checks. A withdrawal only goes through if the account still covers it at that moment.
- Close a business: `/closebiz <id>` (deletes its staff list and ledger).

## Jobs and missions (`dpc_jobs`)
| Job | Who | Where to clock in | Missions |
|---|---|---|---|
| Courier | Anyone | GoPostal depot (map blip) | Parcel run; Express double drop (Driver rank+) |
| Corner Store | Staff of a `retail` business | At their store | Restock run |
| Mechanic | Staff of an `automotive` business | At their shop | Roadside repair |

- Use the target eye on the clock-in point → jobs board. `/jobs` reopens the board while on duty.
- Courier rank goes up with mission XP (Runner → Driver at 500 XP → Dispatch at 2000). Business job rank = your rank at the business.
- Business jobs also pay 25% of the mission reward into the business account (`Config.BusinessCut`), so working there grows the business.

### Why missions can't be farmed
The server picks every location and checks each step: you must really be there, the step must have been open long enough, you can't move faster than any vehicle between steps, steps must go in order, and work-vehicle steps need the vehicle. Three failed checks block missions for that session, and every attempt is logged in `dpc_mission_log`.

### Before going live
- **Check every location in your city.** The coordinates in `shared/jobs.lua` and `shared/missions.lua` are starting points; walk each one in-game and adjust (stand there and use your admin menu's copy-coords, or `/coords` if your city has it).
- Tune pay in `missions.lua` against your economy: what does a car, rent or a gun cost in your city?

### Adding a mission
Copy a block in `shared/missions.lua`, give it a new key, set `job`, `stages` and `reward`. Stage `coords` can be one spot, a list (one is picked at random each time), `'@business'` (the player's business) or `'same'` (where the last step was).
