-- dpc_jobs client: clock-in points, the mission board, and guiding the player through stages.
-- The client only says "I think I'm done with this step"; the server decides.

local onDuty = nil        -- job id
local mission = nil       -- { stage, blip, vehicleNet }
local zones = {}

local function note(text, kind) lib.notify({ description = text, type = kind or 'inform' }) end

local function clearStage()
    if mission and mission.blip then RemoveBlip(mission.blip) end
    lib.hideTextUI()
end

local function endMission()
    clearStage()
    mission = nil
end

local function showStage(stage)
    clearStage()
    mission.stage = stage
    stage.openedAt = GetGameTimer()
    local c = stage.coords
    mission.blip = AddBlipForCoord(c.x, c.y, c.z)
    SetBlipRoute(mission.blip, true)
    SetBlipColour(mission.blip, 5)
    BeginTextCommandSetBlipName('STRING'); AddTextComponentSubstringPlayerName(stage.label); EndTextCommandSetBlipName(mission.blip)
    note(('Step %d/%d: %s'):format(stage.index, stage.total, stage.label))
end

local function report()
    local stage = mission and mission.stage
    if not stage or mission.busy then return end
    mission.busy = true
    local ok, nextStage, reward = lib.callback.await('dpc_jobs:complete', false, stage.index)
    mission.busy = false
    if not ok then
        if nextStage then note(nextStage, 'error') end -- second value is the reason on failure
        return
    end
    if nextStage then return showStage(nextStage) end
    endMission()
    note(('Mission complete: $%d%s'):format(reward.cash, reward.xp > 0 and (' · +' .. reward.xp .. ' XP') or ''), 'success')
end

-- Stage loop: walk/drive into the radius; interact/collect stages need E + a short progress bar.
CreateThread(function()
    while true do
        local sleep = 750
        local stage = mission and mission.stage
        if stage then
            local dist = #(GetEntityCoords(cache.ped) - stage.coords)
            if dist <= stage.radius then
                if stage.type == 'interact' or stage.type == 'collect' then
                    sleep = 0
                    if not lib.isTextUIOpen() then lib.showTextUI(('[E] %s'):format(stage.label)) end
                    if IsControlJustReleased(0, Config.InteractKey) and not mission.busy then
                        lib.hideTextUI()
                        if lib.progressBar({ duration = stage.duration, label = stage.label, canCancel = true, disable = { move = true, car = true, combat = true } }) then
                            report()
                        end
                    end
                elseif GetGameTimer() - stage.openedAt > (Config.Missions.minStageDuration + 1) * 1000 then
                    report() -- arrival stages report on their own, after the minimum stage time
                    sleep = 1500
                end
            elseif lib.isTextUIOpen() then
                lib.hideTextUI()
            end
        end
        Wait(sleep)
    end
end)

local function startMission(id)
    local ok, stage, vehNet = lib.callback.await('dpc_jobs:start', false, id)
    if not ok then return note(stage, 'error') end
    mission = { vehicleNet = vehNet }
    if vehNet then note('Your work vehicle is parked nearby.') end
    showStage(stage)
end

local function board()
    if not onDuty then return note('Clock in first.', 'error') end
    local list = lib.callback.await('dpc_jobs:missions', false) or {}
    local opts = {}
    if mission then
        opts[#opts + 1] = { title = 'Abandon current mission', icon = 'xmark', onSelect = function()
            lib.callback.await('dpc_jobs:abandon', false); endMission(); note('Mission abandoned.')
        end }
    end
    for _, m in ipairs(list) do
        local reason = m.locked and 'Needs a higher rank' or (m.wait and ('Available in %ds'):format(m.wait)) or nil
        opts[#opts + 1] = {
            title = ('%s · $%d'):format(m.label, m.pay), description = reason or m.description, icon = 'route',
            disabled = (reason ~= nil) or mission ~= nil, onSelect = function() startMission(m.id) end,
        }
    end
    opts[#opts + 1] = { title = 'Clock out', icon = 'right-from-bracket', onSelect = function()
        lib.callback.await('dpc_jobs:clockOut', false); onDuty = nil; endMission(); note('Clocked out.')
    end }
    lib.registerContext({ id = 'dpc_jobs_board', title = Jobs[onDuty].label .. ' missions', options = opts })
    lib.showContext('dpc_jobs_board')
end

local function clockIn(jobId)
    local ok, rankOrErr = lib.callback.await('dpc_jobs:clockIn', false, jobId)
    if not ok then return note(rankOrErr, 'error') end
    onDuty = jobId
    note(('On duty: %s (%s)'):format(Jobs[jobId].label, rankOrErr), 'success')
    board()
end

local function dutyOption(jobId)
    return {
        name = 'dpc_jobs_' .. jobId, icon = 'fa-solid fa-clipboard-list', label = Jobs[jobId].label .. ': jobs board',
        onSelect = function() if onDuty == jobId then board() else clockIn(jobId) end end,
    }
end

-- Civilian jobs: a clock-in point with a blip.
local function buildCivilian()
    for jobId, job in pairs(Jobs) do
        if job.type == 'civilian' and job.dutyPoint then
            local d = job.dutyPoint
            local blip = AddBlipForCoord(d.coords.x, d.coords.y, d.coords.z)
            SetBlipSprite(blip, d.blip.sprite); SetBlipColour(blip, d.blip.colour); SetBlipScale(blip, 0.8); SetBlipAsShortRange(blip, true)
            BeginTextCommandSetBlipName('STRING'); AddTextComponentSubstringPlayerName(d.label); EndTextCommandSetBlipName(blip)
            zones[#zones + 1] = exports.ox_target:addSphereZone({ coords = d.coords, radius = 2.0, options = { dutyOption(jobId) } })
        end
    end
end

-- Business jobs: the jobs board lives at every dpc_bizos business of the matching type.
local bizZones = {}
local function buildBusiness(list)
    for _, z in ipairs(bizZones) do exports.ox_target:removeZone(z) end
    bizZones = {}
    for _, b in ipairs(list or {}) do
        local opts = {}
        for jobId, job in pairs(Jobs) do
            if job.type == 'business' and job.businessType == b.type then opts[#opts + 1] = dutyOption(jobId) end
        end
        if #opts > 0 then bizZones[#bizZones + 1] = exports.ox_target:addSphereZone({ coords = b.coords, radius = 1.6, options = opts }) end
    end
end

RegisterNetEvent('dpc_bizos:sync', buildBusiness)
RegisterNetEvent('dpc_jobs:missionEnded', function(status) if status ~= 'completed' then endMission() end end)
RegisterNetEvent('dpc_jobs:clockedOut', function() onDuty = nil; endMission() end)
RegisterCommand('jobs', board, false)
TriggerEvent('chat:addSuggestion', '/jobs', 'Open your jobs board (when on duty)')

CreateThread(function()
    buildCivilian()
    buildBusiness(lib.callback.await('dpc_bizos:list', false))
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    clearStage()
    for _, z in ipairs(zones) do exports.ox_target:removeZone(z) end
    for _, z in ipairs(bizZones) do exports.ox_target:removeZone(z) end
end)
