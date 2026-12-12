-- Job definitions.
--   type = 'civilian' → open to anyone. Rank comes from mission XP (ranks[n].xp).
--   type = 'business' → must work at a dpc_bizos business of the matching businessType.
--                       Rank comes from the employee rank there (owner counts as top rank).
-- Pay comes from missions only: paying players to stand still is how server economies inflate.

Jobs = {}

Jobs.courier = {
    label = 'Courier',
    type = 'civilian',
    dutyPoint = { coords = vec3(78.9, 112.2, 81.2), label = 'GoPostal Depot', blip = { sprite = 478, colour = 2 } },
    ranks = {
        [0] = { label = 'Runner',   xp = 0,    payMultiplier = 0.85 },
        [1] = { label = 'Driver',   xp = 500,  payMultiplier = 1.00 },
        [2] = { label = 'Dispatch', xp = 2000, payMultiplier = 1.20 },
    },
}

Jobs.bodega = {
    label = 'Corner Store',
    type = 'business',
    businessType = 'retail',
    ranks = {
        [0] = { label = 'Clerk',     payMultiplier = 0.90 },
        [1] = { label = 'Keyholder', payMultiplier = 1.00 },
        [2] = { label = 'Manager',   payMultiplier = 1.25 },
    },
}

Jobs.mechanic = {
    label = 'Mechanic',
    type = 'business',
    businessType = 'automotive',
    ranks = {
        [0] = { label = 'Apprentice', payMultiplier = 0.85 },
        [1] = { label = 'Technician', payMultiplier = 1.00 },
        [2] = { label = 'Lead',       payMultiplier = 1.30 },
    },
}

function TopRank(jobId)
    local top = 0
    for r in pairs(Jobs[jobId].ranks) do if r > top then top = r end end
    return top
end
