<p align="center"><img src="assets/logo.png" width="420" alt="Plug City RP"></p>

# Plug City RP: a ready-to-run roleplay city

A complete FiveM (GTA V) roleplay server you can deploy in about 15 minutes with txAdmin. Built on the **Qbox** framework with the ox suite, then branded and hardened by Digital Plug Co.

**What's in the city**
- Qbox core (characters, jobs, gangs, money) with spawn selector, garages, vehicle customs, HUD, boss menus, admin menu, prison, diving and a truck robbery, from the Qbox Stable recipe
- ox_inventory, ox_target, ox_lib, ox_doorlock, ox_fuel, NPWD phone, pma-voice radio and voice, clothing (illenium-appearance), emotes
- **Plug City branding:** gold loading screen with the Plug City logo, welcome message
- **plug_welcome:** city rules on first join (must accept), `/rules`, `/discord`, and `/report` that alerts online staff
- **Plug World** (see [docs/PLUG_WORLD.md](docs/PLUG_WORLD.md)):
  - **BizOS** (`dpc_bizos`): player-owned businesses with a map blip, staff ranks, hiring and a server-side bank ledger
  - **Jobs and missions** (`dpc_jobs`): clock in, pick missions from a jobs board, get paid. Courier (anyone), Corner Store and Mechanic (work at a business). Every step is checked by the server (place, time, travel speed, work vehicle), so missions can't be cheated
- **plug-ops:** nightly database + file backups with 14-day retention, and a restore guide

**Not included yet (next packs):** police and EMS jobs, shops and banking, vehicle dealership, apartments/housing. Add them from the Qbox and Overextended catalogs, or wait for the Plug City job packs.

## Deploy (server owner)

You need a Windows or Linux machine (4+ CPU cores, 8+ GB RAM, SSD), MariaDB, and a free license key from https://portal.cfx.re.

1. Install the latest FXServer and start txAdmin (https://docs.fivem.net/docs/server-manual/setting-up-a-server/).
2. In txAdmin setup choose **Popular Recipes → Remote URL Template** and paste:
   `https://raw.githubusercontent.com/Vcarey7/plug-city/main/recipe/plug-city.yaml`
3. Enter your license key and database details. txAdmin downloads and installs everything.
4. Edit `plug.cfg` (Discord invite), then set the server's public name and description at https://portal.cfx.re/servers.
5. Set up backups: see `plug-ops/backup.sh` (Linux) or `plug-ops/backup.ps1` (Windows).

Then follow **[docs/OWNER_GUIDE.md](docs/OWNER_GUIDE.md)** for the first hour: staff roles, whitelist, rules, and going live.

## Docs
- [Owner guide](docs/OWNER_GUIDE.md): first hour checklist, staff, whitelist, updates
- [City rules template](docs/RULES_TEMPLATE.md)
- [Making money the allowed way](docs/MONETIZATION.md): Tebex, what you can and can't sell
- [Plug City hosting plans](docs/PLANS.md): the managed-hosting offer from Digital Plug Co.

## Building the recipe
`recipe/plug-city.yaml` is generated: `python3 recipe/build.py` combines the upstream Qbox Stable recipe with `recipe/plug-tasks.yaml`.

## Credits and terms
Framework and most resources come from the Qbox Project, Overextended and the projects linked in the recipe, under their own licenses. FiveM is provided by Cfx.re under the Creator Platform License Agreement. Not affiliated with or endorsed by Rockstar Games or Take-Two Interactive. Players need a legitimate copy of GTA V on PC.
