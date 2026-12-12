Config = {}

-- Business types. Jobs in dpc_jobs link to these by key (Jobs[...].businessType).
Config.Types = {
    retail     = { label = 'Retail store',  blip = { sprite = 52,  colour = 2 } },
    automotive = { label = 'Auto shop',     blip = { sprite = 446, colour = 5 } },
    food       = { label = 'Restaurant',    blip = { sprite = 93,  colour = 17 } },
    media      = { label = 'Media / studio', blip = { sprite = 136, colour = 27 } },
}

-- Staff ranks inside a business. Owner is separate and can do everything.
Config.Ranks = {
    [0] = { label = 'Staff' },
    [1] = { label = 'Supervisor' },
    [2] = { label = 'Manager', canManageStaff = true, canUseLedger = true },
}

Config.MaxStaff = 20
Config.MenuRadius = 1.6        -- metres around the business point where the boss menu opens
Config.MaxTransfer = 1000000   -- single deposit/withdraw cap
Config.AdminAce = 'admin'      -- who can create/close businesses
