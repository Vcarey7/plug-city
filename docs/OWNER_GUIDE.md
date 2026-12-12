# Owner guide: your first hour

## 1. Lock it down before inviting anyone
- [ ] In txAdmin → **Admin Manager**, add each staff member with their own login (never share yours).
- [ ] Give in-game ranks with `add_principal identifier.fivem:XXXX group.admin` (or `group.mod`, `group.support`) in `permissions.cfg`. Staff with `support` or higher get `/report` alerts.
- [ ] txAdmin → **Settings → Player Manager → Whitelist**: turn on *Discord role* or *Approved license* whitelist if you want an application-only city.
- [ ] Turn on txAdmin's scheduled restarts (e.g. 6:00 and 18:00) with 15/5/1-minute warnings.

## 2. Make it yours
- [ ] `plug.cfg`: set your Discord invite. Your city name came from the txAdmin setup.
- [ ] Swap `resources/[standalone]/loadscreen/html/assets/logo.png` with your own logo if you're rebranding.
- [ ] Edit the rules in `resources/[plug]/plug_welcome/config.lua` (start from [RULES_TEMPLATE.md](RULES_TEMPLATE.md)). Bump `Config.RulesVersion` so everyone re-accepts.
- [ ] Set the server's public name, description, tags and banner at https://portal.cfx.re/servers.

## 3. Test like a player
- [ ] Join, make a character, accept the rules, try `/rules`, `/discord`, `/report test`.
- [ ] Buy something in a shop, store a car in a garage, use the phone, talk on voice.
- [ ] Restart the server and check that the character, money and car survived.

## 4. Backups (don't skip)
- [ ] Linux: copy `plug-ops/backup.env.example` to `backup.env`, fill it in, add the cron line from `backup.sh`.
- [ ] Windows: schedule `plug-ops/backup.ps1 -DbName YOUR_DB` in Task Scheduler, with the DB password in the `PLUG_DB_PASS` environment variable.
- [ ] Do one test restore ([RESTORE.md](../ops/RESTORE.md)).

## Updating
Update FXServer artifacts from txAdmin's dashboard. Update a resource by replacing its folder with the new release, one at a time, testing in between. Keep a backup from right before each update.

## Rules you agree to as an owner
Running a FiveM server means following the Cfx.re Creator Platform License Agreement (https://fivem.net/terms) and Rockstar's roleplay server policy. See [MONETIZATION.md](MONETIZATION.md) before selling anything.
