#!/usr/bin/env bash
# Plug City nightly backup (Linux). Saves the database + server files, keeps the last 14 days.
# Run from cron, e.g.:  15 5 * * *  /path/to/server/plug-ops/backup.sh >> /var/log/plug-backup.log 2>&1
# Settings come from environment variables or plug-ops/backup.env (never commit that file).
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
[ -f "$HERE/backup.env" ] && . "$HERE/backup.env"

SERVER_DIR="${SERVER_DIR:-$(dirname "$HERE")}"      # folder with server.cfg
BACKUP_DIR="${BACKUP_DIR:-$HOME/plug-backups}"
DB_NAME="${DB_NAME:?Set DB_NAME (your city database name)}"
DB_USER="${DB_USER:-root}"
DB_HOST="${DB_HOST:-127.0.0.1}"
KEEP_DAYS="${KEEP_DAYS:-14}"

stamp="$(date +%Y%m%d-%H%M)"
dest="$BACKUP_DIR/$stamp"
mkdir -p "$dest"

echo "[$(date)] backing up database $DB_NAME"
# Password comes from DB_PASS via MYSQL_PWD so it never shows in the process list.
MYSQL_PWD="${DB_PASS:-}" mysqldump --single-transaction --routines --host="$DB_HOST" --user="$DB_USER" "$DB_NAME" | gzip > "$dest/database.sql.gz"

echo "[$(date)] backing up server files"
tar -czf "$dest/server-files.tar.gz" -C "$SERVER_DIR" --exclude='./cache' --exclude='./plug-ops/backup.env' .

find "$BACKUP_DIR" -mindepth 1 -maxdepth 1 -type d -mtime +"$KEEP_DAYS" -exec rm -rf {} +
echo "[$(date)] done: $dest ($(du -sh "$dest" | cut -f1))"
