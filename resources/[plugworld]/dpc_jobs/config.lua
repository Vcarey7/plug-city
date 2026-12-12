Config = {}

Config.Duty = {
    idleTimeout = 1800,   -- clock players out after this many seconds with no mission activity (0 = never)
}

Config.Missions = {
    minStageDuration = 2,     -- a stage must be open at least this long before it can be completed
    distanceTolerance = 8.0,  -- metres of slack on top of each stage radius (network jitter)
    maxImpliedSpeed = 120.0,  -- m/s between stage completions; faster than any land vehicle = teleport
    strikeLimit = 3,          -- failed checks before the player is blocked from missions this session
    sweepInterval = 15,       -- seconds between expiry checks
}

-- Share of each business-job mission reward that is also paid into the business account
-- (the customer's payment to the shop). 0 to turn off.
Config.BusinessCut = 0.25

-- Interact key for interact/collect stages
Config.InteractKey = 38 -- E
