-- dpc_jobs server: duty, mission state and every check that decides whether a player gets paid.

local OnDuty = {}   -- [src] = { job, bizId, rank, lastActivity }
local Active = {}   -- [src] = { id, def, stages, index, openedAt, startedAt, lastPos, lastTime, vehicle, logId }
local Strikes = {}  -- [src] = n

local function player(src) return exports.qbx_core:GetPlayer(src) end
local function cidOf(src) local p = player(src); return p and p.PlayerData.citizenid end
local function notify(src, text, kind) TriggerClientEvent('ox_lib:notify', src, { description = text, type = kind or 'inform' }) end
local function pedPos(src) return GetEntityCoords(GetPlayerPed(src)) end

local function civilianRank(cid, jobId)
    local xp = MySQL.scalar.await('SELECT xp FROM dpc_job_xp WHERE citizenid = ? AND job = ?', { cid, jobId }) or 0
    local best = 0
    for r, def in pairs(Jobs[jobId].ranks) do if xp >= (def.xp or 0) and r > best then best = r end end
    return best, xp
end

--- Where a player may clock in for a job right now: coords + bizId (for business jobs) + rank.
local function dutyContext(src, jobId)
    local job = Jobs[jobId]
    local cid = cidOf(src)
    if not job or not cid then return nil, 'Unknown job' end
    if job.type == 'civilian' then
        local rank = civilianRank(cid, jobId)
        return { coords = job.dutyPoint.coords, rank = rank }
    end
    local bizId, role = exports.dpc_bizos:GetEmployment(cid, job.businessType)
    if not bizId then return nil, ('You need to work at a %s business first'):format(job.businessType) end
    local biz = exports.dpc_bizos:GetBusiness(bizId)
    local rank = role == 'owner' and TopRank(jobId) or math.min(role, TopRank(jobId))
    return { coords = biz.coords, bizId = bizId, rank = rank }
end

local function availableMissions(src)
    local duty = OnDuty[src]
    if not duty then return {} end
    local cid = cidOf(src)
    local cool = {}
    for _, r in ipairs(MySQL.query.await('SELECT mission_id, TIMESTAMPDIFF(SECOND, NOW(), available_at) AS wait FROM dpc_mission_cooldowns WHERE citizenid = ? AND available_at > NOW()', { cid }) or {}) do
        cool[r.mission_id] = r.wait
    end
    local out = {}
    for id, m in pairs(Missions) do
        if m.job == duty.job then
            out[#out + 1] = { id = id, label = m.label, description = m.description, pay = math.floor(m.reward.cash * Jobs[duty.job].ranks[duty.rank].payMultiplier),
                locked = duty.rank < (m.minRank or 0), wait = cool[id] }
        end
    end
    table.sort(out, function(a, b) return a.pay < b.pay end)
    return out
end

local function resolveStages(def, bizId)
    local out, prev = {}, nil
    for i, st in ipairs(def.stages) do
        local c = st.coords
        if c == '@business' then
            c = bizId and exports.dpc_bizos:GetBusiness(bizId).coords
        elseif c == 'same' then
            c = prev
        elseif type(c) == 'table' and not c.x then
            c = c[math.random(#c)]
        end
        if not c then return nil end
        out[i] = { type = st.type, label = st.label, coords = c, radius = st.radius or 5.0, duration = st.duration or 0, requireVehicle = st.requireVehicle }
        prev = c
    end
    return out
end

local function stageForClient(m)
    local st = m.stages[m.index]
    return { index = m.index, total = #m.stages, type = st.type, label = st.label, coords = st.coords, radius = st.radius, duration = st.duration }
end

local function cleanupVehicle(m)
    if m and m.vehicle and DoesEntityExist(m.vehicle) then DeleteEntity(m.vehicle) end
end

local function finish(src, status, cash, xp)
    local m = Active[src]
    if not m then return end
    MySQL.update.await('UPDATE dpc_mission_log SET status = ?, reward_cash = ?, reward_xp = ?, finished_at = NOW() WHERE id = ?', { status, cash or 0, xp or 0, m.logId })
    cleanupVehicle(m)
    Active[src] = nil
    TriggerClientEvent('dpc_jobs:missionEnded', src, status)
end

local function strike(src, reason)
    Strikes[src] = (Strikes[src] or 0) + 1
    print(('[dpc_jobs] strike %d for %s (%d): %s'):format(Strikes[src], GetPlayerName(src) or '?', src, reason))
    if Strikes[src] >= Config.Missions.strikeLimit then
        finish(src, 'failed')
        notify(src, 'Missions are blocked for this session. Contact staff if this is a mistake.', 'error')
    end
end

---------------------------------------------------------------------------
-- Duty
---------------------------------------------------------------------------

lib.callback.register('dpc_jobs:clockIn', function(src, jobId)
    local ctx, err = dutyContext(src, jobId)
    if not ctx then return false, err end
    if #(pedPos(src) - ctx.coords) > 15.0 then return false, 'Clock in at the job location' end
    OnDuty[src] = { job = jobId, bizId = ctx.bizId, rank = ctx.rank, lastActivity = os.time() }
    return true, Jobs[jobId].ranks[ctx.rank].label
end)

lib.callback.register('dpc_jobs:clockOut', function(src)
    if Active[src] then finish(src, 'abandoned') end
    OnDuty[src] = nil
    return true
end)

lib.callback.register('dpc_jobs:missions', function(src)
    return OnDuty[src] and availableMissions(src) or nil
end)

---------------------------------------------------------------------------
-- Missions
---------------------------------------------------------------------------

lib.callback.register('dpc_jobs:start', function(src, missionId)
    local duty, def = OnDuty[src], Missions[missionId]
    if not duty or not def or def.job ~= duty.job then return false, 'Clock in for this job first' end
    if Active[src] then return false, 'Finish your current mission first' end
    if (Strikes[src] or 0) >= Config.Missions.strikeLimit then return false, 'Missions are blocked for this session' end
    if duty.rank < (def.minRank or 0) then return false, 'You need a higher rank' end
    local cid = cidOf(src)
    local wait = MySQL.scalar.await('SELECT TIMESTAMPDIFF(SECOND, NOW(), available_at) FROM dpc_mission_cooldowns WHERE citizenid = ? AND mission_id = ? AND available_at > NOW()', { cid, missionId })
    if wait then return false, ('Available again in %d seconds'):format(wait) end

    local stages = resolveStages(def, duty.bizId)
    if not stages then return false, 'This mission is missing a location' end

    local m = { id = missionId, def = def, stages = stages, index = 1, openedAt = os.time(), startedAt = os.time(), lastPos = pedPos(src), lastTime = os.time() }
    if def.vehicle then
        local v = def.vehicle
        m.vehicle = CreateVehicleServerSetter(joaat(v.model), 'automobile', v.coords.x, v.coords.y, v.coords.z, v.coords.w)
        local t = 0
        while not DoesEntityExist(m.vehicle) and t < 50 do Wait(100); t = t + 1 end
        if not DoesEntityExist(m.vehicle) then return false, 'Could not spawn the work vehicle' end
        SetVehicleDoorsLocked(m.vehicle, 1)
    end
    m.logId = MySQL.insert.await("INSERT INTO dpc_mission_log (citizenid, job, mission_id, status, business_id) VALUES (?, ?, ?, 'expired', ?)", { cid, duty.job, missionId, duty.bizId })
    Active[src] = m
    duty.lastActivity = os.time()
    return true, stageForClient(m), m.vehicle and NetworkGetNetworkIdFromEntity(m.vehicle) or nil
end)

lib.callback.register('dpc_jobs:complete', function(src, index)
    local m, duty = Active[src], OnDuty[src]
    if not m or not duty then return false, 'No active mission' end
    if index ~= m.index then strike(src, 'out-of-order stage'); return false, 'Wrong step' end

    local st, cfg, now = m.stages[m.index], Config.Missions, os.time()
    local pos = pedPos(src)

    -- 1. Time: the stage has been open long enough (and long enough to hold an interaction).
    local minOpen = math.max(cfg.minStageDuration, math.floor((st.duration or 0) / 1000) - 1)
    if now - m.openedAt < minOpen then strike(src, 'stage completed too fast'); return false, 'Too fast' end
    -- 2. Place: the player is really there.
    if #(pos - st.coords) > st.radius + cfg.distanceTolerance then return false, 'You are not at the location yet' end
    -- 3. Travel: no teleporting between checkpoints.
    local dt = math.max(1, now - m.lastTime)
    if #(pos - m.lastPos) / dt > cfg.maxImpliedSpeed then strike(src, 'implied speed too high'); return false, 'Movement check failed' end
    -- 4. Vehicle: delivery/return stages that need the mission vehicle.
    if (st.type == 'return_vehicle' or st.requireVehicle) and m.vehicle then
        if GetVehiclePedIsIn(GetPlayerPed(src), false) ~= m.vehicle and #(GetEntityCoords(m.vehicle) - st.coords) > st.radius + cfg.distanceTolerance then
            return false, 'Bring the work vehicle'
        end
    end

    m.lastPos, m.lastTime, duty.lastActivity = pos, now, now
    if m.index < #m.stages then
        m.index, m.openedAt = m.index + 1, now
        return true, stageForClient(m)
    end

    -- Paid out only here, by the server, once every stage has passed its checks.
    local job = Jobs[duty.job]
    local cash = math.floor(m.def.reward.cash * job.ranks[duty.rank].payMultiplier)
    local xp = m.def.reward.xp or 0
    local cid = cidOf(src)
    player(src).Functions.AddMoney('cash', cash, ('mission-%s'):format(m.id))
    if job.type == 'civilian' and xp > 0 then
        MySQL.insert.await('INSERT INTO dpc_job_xp (citizenid, job, xp) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE xp = xp + VALUES(xp)', { cid, duty.job, xp })
        duty.rank = civilianRank(cid, duty.job)
    end
    if duty.bizId and Config.BusinessCut > 0 then
        exports.dpc_bizos:AddFunds(duty.bizId, math.floor(m.def.reward.cash * Config.BusinessCut), 'mission', m.def.label)
    end
    if (m.def.cooldown or 0) > 0 then
        MySQL.insert.await('REPLACE INTO dpc_mission_cooldowns (citizenid, mission_id, available_at) VALUES (?, ?, DATE_ADD(NOW(), INTERVAL ? SECOND))', { cid, m.id, m.def.cooldown })
    end
    finish(src, 'completed', cash, xp)
    return true, nil, { cash = cash, xp = xp }
end)

lib.callback.register('dpc_jobs:abandon', function(src)
    if Active[src] then finish(src, 'abandoned') end
    return true
end)

---------------------------------------------------------------------------
-- Housekeeping
---------------------------------------------------------------------------

CreateThread(function()
    while true do
        Wait(Config.Missions.sweepInterval * 1000)
        local now = os.time()
        for src, m in pairs(Active) do
            if now - m.startedAt > (m.def.timeLimit or 900) then
                finish(src, 'expired')
                notify(src, 'Mission ran out of time.', 'error')
            end
        end
        if Config.Duty.idleTimeout > 0 then
            for src, d in pairs(OnDuty) do
                if not Active[src] and now - d.lastActivity > Config.Duty.idleTimeout then
                    OnDuty[src] = nil
                    TriggerClientEvent('dpc_jobs:clockedOut', src)
                    notify(src, 'You were clocked out for inactivity.')
                end
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    if Active[src] then finish(src, 'abandoned') end
    OnDuty[src], Strikes[src] = nil, nil
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, m in pairs(Active) do cleanupVehicle(m) end
end)
