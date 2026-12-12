fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'dpc_jobs'
author 'Digital Plug Co.'
description 'Plug World jobs and missions: clock in, run server-checked missions, get paid (Qbox + ox, works with dpc_bizos)'
version '1.0.0'

shared_scripts { '@ox_lib/init.lua', 'config.lua', 'shared/jobs.lua', 'shared/missions.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/main.lua' }
client_script 'client/main.lua'

dependencies { 'ox_lib', 'oxmysql', 'ox_target', 'qbx_core', 'dpc_bizos' }
