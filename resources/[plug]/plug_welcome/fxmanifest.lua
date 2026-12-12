fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'plug_welcome'
author 'Digital Plug Co.'
description 'Plug City: first-join city rules, /rules, /discord and /report for staff help'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}
client_script 'client.lua'
server_script 'server.lua'

dependencies { 'ox_lib' }
