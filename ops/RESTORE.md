# Restoring a backup

1. Stop the server in txAdmin.
2. Database: `gunzip -c database.sql.gz | mysql -u root -p YOUR_DB_NAME` (Windows: unzip, then `mysql -u root -p YOUR_DB_NAME < database.sql`).
3. Files: unpack `server-files.tar.gz` (or `.zip`) over the server folder.
4. Start the server and join to check a character, an inventory and a vehicle.

Test a restore on a spare machine once a month. A backup you've never restored is a guess.
