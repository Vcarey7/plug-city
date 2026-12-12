# Plug City nightly backup (Windows). Saves the database + server files, keeps the last 14 days.
# Schedule with Task Scheduler: powershell -NoProfile -ExecutionPolicy Bypass -File C:\path\to\server\plug-ops\backup.ps1
param(
  [string]$ServerDir = (Split-Path $PSScriptRoot -Parent),
  [string]$BackupDir = "$env:USERPROFILE\plug-backups",
  [Parameter(Mandatory = $true)][string]$DbName,
  [string]$DbUser = "root",
  [string]$DbHost = "127.0.0.1",
  [int]$KeepDays = 14,
  [string]$MysqlDump = "C:\Program Files\MariaDB 11.4\bin\mysqldump.exe"
)
$ErrorActionPreference = "Stop"
$dest = Join-Path $BackupDir (Get-Date -Format "yyyyMMdd-HHmm")
New-Item -ItemType Directory -Force -Path $dest | Out-Null

# Set the DB password once in the environment variable PLUG_DB_PASS (not in this file).
$env:MYSQL_PWD = $env:PLUG_DB_PASS
& $MysqlDump --single-transaction --routines --host=$DbHost --user=$DbUser $DbName --result-file="$dest\database.sql"
Remove-Item Env:\MYSQL_PWD
Compress-Archive -Path "$dest\database.sql" -DestinationPath "$dest\database.zip"; Remove-Item "$dest\database.sql"

$items = Get-ChildItem $ServerDir -Force | Where-Object { $_.Name -ne "cache" }
Compress-Archive -Path $items.FullName -DestinationPath "$dest\server-files.zip"

Get-ChildItem $BackupDir -Directory | Where-Object { $_.CreationTime -lt (Get-Date).AddDays(-$KeepDays) } | Remove-Item -Recurse -Force
"Backup done: $dest"
