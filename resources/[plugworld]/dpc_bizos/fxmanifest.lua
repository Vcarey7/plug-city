fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'dpc_bizos'
author 'Digital Plug Co.'
description 'BizOS: player-owned businesses with staff, ranks and a server-side ledger (Qbox + ox)'
version '1.0.0'

shared_scripts { '@ox_lib/init.lua', 'config.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/main.lua' }
client_script 'client/main.lua'

dependencies { 'ox_lib', 'oxmysql', 'ox_target', 'qbx_core' }
