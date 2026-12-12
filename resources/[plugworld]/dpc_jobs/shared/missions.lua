-- Mission definitions.
-- A mission is an ordered list of stages. The server picks every location when the mission
-- starts, keeps the copy, and checks each completion against the player's real position.
-- The client is told where to go; it is never trusted to report where it went.
--
-- Stage types:
--   goto            arrive within radius
--   interact        arrive, then hold for `duration` ms (progress bar)
--   collect         like interact; narrative pickup
--   deliver         arrive within radius; requireVehicle = must be in the mission vehicle
--   return_vehicle  bring the mission vehicle back within radius
--
-- `coords` may be one vec3, a list of vec3 (server picks one per attempt), or '@business'
-- (the player's dpc_bizos business location).

Missions = {}

local houses = {
    vec3(-14.3, -1441.6, 31.1), vec3(1060.9, -378.2, 68.2), vec3(-1150.5, -1521.6, 4.4),
    vec3(126.3, -1929.9, 21.4), vec3(-1033.8, -1146.1, 2.2), vec3(1250.5, -620.6, 69.6),
}

Missions.courier_parcel = {
    job = 'courier', label = 'Parcel run', description = 'Pick up a parcel at the depot and drop it at a house.',
    minRank = 0, timeLimit = 900, cooldown = 60,
    vehicle = { model = 'boxville2', coords = vec4(66.2, 121.0, 79.1, 160.0) },
    reward = { cash = 220, xp = 40 },
    stages = {
        { type = 'collect', label = 'Load the parcel', coords = vec3(78.9, 112.2, 81.2), radius = 3.0, duration = 4000 },
        { type = 'deliver', label = 'Deliver the parcel', coords = houses, radius = 6.0, requireVehicle = false },
        { type = 'return_vehicle', label = 'Return the van', coords = vec3(66.2, 121.0, 79.1), radius = 8.0 },
    },
}

Missions.courier_express = {
    job = 'courier', label = 'Express double drop', description = 'Two addresses, tighter clock, better pay.',
    minRank = 1, timeLimit = 900, cooldown = 300,
    vehicle = { model = 'boxville2', coords = vec4(66.2, 121.0, 79.1, 160.0) },
    reward = { cash = 520, xp = 90 },
    stages = {
        { type = 'collect', label = 'Load the parcels', coords = vec3(78.9, 112.2, 81.2), radius = 3.0, duration = 6000 },
        { type = 'deliver', label = 'First drop', coords = houses, radius = 6.0 },
        { type = 'deliver', label = 'Second drop', coords = houses, radius = 6.0 },
        { type = 'return_vehicle', label = 'Return the van', coords = vec3(66.2, 121.0, 79.1), radius = 8.0 },
    },
}

Missions.bodega_restock = {
    job = 'bodega', label = 'Restock run', description = 'Pick up stock at the warehouse and bring it back to the store.',
    minRank = 0, timeLimit = 900, cooldown = 180,
    reward = { cash = 260, xp = 40 },
    stages = {
        { type = 'collect', label = 'Load stock', coords = { vec3(895.4, -896.2, 27.8), vec3(-427.5, -2786.0, 6.0) }, radius = 4.0, duration = 6000 },
        { type = 'deliver', label = 'Bring it to the store', coords = '@business', radius = 6.0 },
        { type = 'interact', label = 'Stock the shelves', coords = '@business', radius = 4.0, duration = 8000 },
    },
}

Missions.mechanic_roadside = {
    job = 'mechanic', label = 'Roadside repair', description = 'A driver is stuck. Get there and fix them up.',
    minRank = 0, timeLimit = 900, cooldown = 180,
    reward = { cash = 300, xp = 50 },
    stages = {
        { type = 'goto', label = 'Reach the driver', coords = { vec3(-1218.2, -634.6, 25.9), vec3(286.4, -1062.3, 29.2), vec3(1180.6, -330.4, 69.2) }, radius = 10.0 },
        { type = 'interact', label = 'Repair the car', coords = 'same', radius = 10.0, duration = 12000 },
        { type = 'goto', label = 'Head back to the shop', coords = '@business', radius = 10.0 },
    },
}
