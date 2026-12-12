-- Edit these to fit your city. Everything players see from this resource lives here.
Config = {}

Config.CityName = GetConvar('plug:cityName', 'Plug City')
Config.Discord = GetConvar('plug:discord', 'discord.gg/your-invite')

-- Shown on a player's first join (and any time they type /rules). They must accept to continue.
-- Bump RulesVersion whenever you change the rules so everyone sees them again.
Config.RulesVersion = 1
Config.Rules = {
    '**Stay in character.** Out-of-character talk goes in /ooc or Discord.',
    '**Value your life.** Act like your character has one life when a gun is pointed at you.',
    '**No random violence (RDM/VDM).** Every conflict needs a roleplay reason.',
    '**No metagaming.** Don\'t use stream, Discord or outside info in character.',
    '**No cheats, exploits or bug abuse.** Report bugs with /report.',
    '**Respect everyone.** No hate speech, harassment or real-life threats. Zero tolerance.',
    '**Staff decisions stand in the moment.** Appeal later in Discord, calmly.',
}

-- /report: who gets the alert. Uses ox_lib ACE groups from permissions.cfg.
Config.StaffAce = 'support'
Config.ReportCooldownSeconds = 120
