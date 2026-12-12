-- BizOS server. The server owns every number: balances, ranks and staff lists are only
-- ever changed here, after checking who is asking.

local Businesses = {} -- [id] = { id, name, type, owner, balance, coords = vec3 }

local function qbxPlayer(src) return exports.qbx_core:GetPlayer(src) end

local function citizenOf(src)
    local p = qbxPlayer(src)
    if not p then return nil end
    local ci = p.PlayerData.charinfo or {}
    return p.PlayerData.citizenid, ('%s %s'):format(ci.firstname or '', ci.lastname or ''):gsub('^%s+', '')
end

local function publicList()
    local out = {}
    for _, b in pairs(Businesses) do
        out[#out + 1] = { id = b.id, name = b.name, type = b.type, coords = b.coords }
    end
    return out
end

local function broadcast() TriggerClientEvent('dpc_bizos:sync', -1, publicList()) end

local function load()
    Businesses = {}
    for _, r in ipairs(MySQL.query.await('SELECT id, name, type, owner, CAST(balance AS DOUBLE) AS balance, x, y, z FROM dpc_businesses') or {}) do
        Businesses[r.id] = { id = r.id, name = r.name, type = r.type, owner = r.owner, balance = tonumber(r.balance), coords = vec3(r.x, r.y, r.z) }
    end
    broadcast()
end

--- Returns 'owner', a rank number, or nil if the player has no role in this business.
local function roleOf(citizenid, bizId)
    local b = Businesses[bizId]
    if not b or not citizenid then return nil end
    if b.owner == citizenid then return 'owner' end
    return MySQL.scalar.await('SELECT `rank` FROM dpc_employees WHERE business_id = ? AND citizenid = ?', { bizId, citizenid })
end

local function can(role, perm)
    if role == 'owner' then return true end
    local r = role and Config.Ranks[role]
    return r and r[perm] == true or false
end

local function nearBusiness(src, bizId)
    local b = Businesses[bizId]
    if not b then return false end
    return #(GetEntityCoords(GetPlayerPed(src)) - b.coords) <= Config.MenuRadius + 3.0
end

local function logTx(bizId, amount, kind, actor, note)
    MySQL.insert.await('INSERT INTO dpc_transactions (business_id, amount, kind, actor, note) VALUES (?, ?, ?, ?, ?)', { bizId, amount, kind, actor, note })
end

local function validAmount(n)
    n = math.floor(tonumber(n) or 0)
    return n > 0 and n <= Config.MaxTransfer and n or nil
end

---------------------------------------------------------------------------
-- Exports used by dpc_jobs (and anything else that wants business data)
---------------------------------------------------------------------------

--- First business of `bizType` where this citizen is owner or staff → id, role
exports('GetEmployment', function(citizenid, bizType)
    for _, b in pairs(Businesses) do
        if b.type == bizType and b.owner == citizenid then return b.id, 'owner' end
    end
    local rows = MySQL.query.await([[SELECT e.business_id, e.rank FROM dpc_employees e
        JOIN dpc_businesses b ON b.id = e.business_id WHERE e.citizenid = ? AND b.type = ?]], { citizenid, bizType }) or {}
    if rows[1] then return rows[1].business_id, rows[1].rank end
    return nil
end)

exports('GetBusiness', function(bizId)
    local b = Businesses[bizId]
    return b and { id = b.id, name = b.name, type = b.type, coords = b.coords } or nil
end)

--- Credit a business (e.g. the shop's cut of a completed mission). Amount must be positive.
exports('AddFunds', function(bizId, amount, kind, note)
    amount = tonumber(amount)
    if not Businesses[bizId] or not amount or amount <= 0 then return false end
    MySQL.update.await('UPDATE dpc_businesses SET balance = balance + ? WHERE id = ?', { amount, bizId })
    Businesses[bizId].balance = Businesses[bizId].balance + amount
    logTx(bizId, amount, kind or 'income', nil, note)
    return true
end)

---------------------------------------------------------------------------
-- Boss menu callbacks
---------------------------------------------------------------------------

lib.callback.register('dpc_bizos:list', function() return publicList() end)

lib.callback.register('dpc_bizos:menu', function(src, bizId)
    local cid = citizenOf(src)
    local role = roleOf(cid, bizId)
    if role == nil or not nearBusiness(src, bizId) then return nil end
    local b = Businesses[bizId]
    local data = { id = b.id, name = b.name, type = b.type, role = role, canStaff = can(role, 'canManageStaff'), canLedger = can(role, 'canUseLedger') }
    if data.canLedger then
        data.balance = b.balance
        data.transactions = MySQL.query.await('SELECT CAST(amount AS DOUBLE) AS amount, kind, note, DATE_FORMAT(created_at, "%b %e %H:%i") AS at FROM dpc_transactions WHERE business_id = ? ORDER BY id DESC LIMIT 15', { bizId })
    end
    if data.canStaff then
        data.staff = MySQL.query.await('SELECT citizenid, name, `rank` FROM dpc_employees WHERE business_id = ? ORDER BY `rank` DESC, name', { bizId })
    end
    return data
end)

lib.callback.register('dpc_bizos:deposit', function(src, bizId, amount)
    local cid = citizenOf(src)
    amount = validAmount(amount)
    if not amount or not can(roleOf(cid, bizId), 'canUseLedger') or not nearBusiness(src, bizId) then return false, 'Not allowed' end
    local p = qbxPlayer(src)
    if not p.Functions.RemoveMoney('cash', amount, ('bizos-deposit-%d'):format(bizId)) then return false, 'Not enough cash' end
    exports.dpc_bizos:AddFunds(bizId, amount, 'deposit', ('by %s'):format(cid))
    return true
end)

lib.callback.register('dpc_bizos:withdraw', function(src, bizId, amount)
    local cid = citizenOf(src)
    amount = validAmount(amount)
    if not amount or not can(roleOf(cid, bizId), 'canUseLedger') or not nearBusiness(src, bizId) then return false, 'Not allowed' end
    -- Atomic: only succeeds if the balance still covers it at the moment of the update.
    local changed = MySQL.update.await('UPDATE dpc_businesses SET balance = balance - ? WHERE id = ? AND balance >= ?', { amount, bizId, amount })
    if changed ~= 1 then return false, 'Not enough in the business account' end
    Businesses[bizId].balance = Businesses[bizId].balance - amount
    logTx(bizId, -amount, 'withdraw', cid, nil)
    qbxPlayer(src).Functions.AddMoney('cash', amount, ('bizos-withdraw-%d'):format(bizId))
    return true
end)

lib.callback.register('dpc_bizos:hire', function(src, bizId, targetId)
    if not can(roleOf((citizenOf(src)), bizId), 'canManageStaff') or not nearBusiness(src, bizId) then return false, 'Not allowed' end
    targetId = tonumber(targetId)
    if not targetId or targetId == src or not GetPlayerName(targetId) then return false, 'No player with that ID' end
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(GetPlayerPed(targetId))) > 10.0 then return false, 'They need to be standing near you' end
    local tcid, tname = citizenOf(targetId)
    if not tcid then return false, 'That player has no character loaded' end
    if Businesses[bizId].owner == tcid then return false, 'That is the owner' end
    local count = MySQL.scalar.await('SELECT COUNT(*) FROM dpc_employees WHERE business_id = ?', { bizId })
    if count >= Config.MaxStaff then return false, 'Staff limit reached' end
    MySQL.insert.await('INSERT IGNORE INTO dpc_employees (business_id, citizenid, name, `rank`) VALUES (?, ?, ?, 0)', { bizId, tcid, tname })
    TriggerClientEvent('ox_lib:notify', targetId, { description = ('You were hired at %s'):format(Businesses[bizId].name), type = 'success' })
    return true
end)

lib.callback.register('dpc_bizos:setRank', function(src, bizId, citizenid, rank)
    if not can(roleOf((citizenOf(src)), bizId), 'canManageStaff') or not nearBusiness(src, bizId) then return false, 'Not allowed' end
    rank = tonumber(rank)
    if not rank or not Config.Ranks[rank] then return false, 'Unknown rank' end
    local myRole = roleOf((citizenOf(src)), bizId)
    -- Managers can't promote anyone to their own level; only the owner can.
    if myRole ~= 'owner' and rank >= myRole then return false, 'Only the owner can give that rank' end
    MySQL.update.await('UPDATE dpc_employees SET `rank` = ? WHERE business_id = ? AND citizenid = ?', { rank, bizId, citizenid })
    return true
end)

lib.callback.register('dpc_bizos:fire', function(src, bizId, citizenid)
    local myRole = roleOf((citizenOf(src)), bizId)
    if not can(myRole, 'canManageStaff') or not nearBusiness(src, bizId) then return false, 'Not allowed' end
    local theirs = MySQL.scalar.await('SELECT `rank` FROM dpc_employees WHERE business_id = ? AND citizenid = ?', { bizId, citizenid })
    if theirs == nil then return false, 'Not on staff' end
    if myRole ~= 'owner' and theirs >= myRole then return false, 'Only the owner can let them go' end
    MySQL.update.await('DELETE FROM dpc_employees WHERE business_id = ? AND citizenid = ?', { bizId, citizenid })
    return true
end)

---------------------------------------------------------------------------
-- Admin commands
---------------------------------------------------------------------------

lib.addCommand('createbiz', {
    help = 'Create a business where you stand',
    params = {
        { name = 'type', type = 'string', help = 'retail, automotive, food, media' },
        { name = 'owner', type = 'playerId', help = 'Server ID of the owner' },
        { name = 'name', type = 'longString', help = 'Business name' },
    },
    restricted = 'group.' .. Config.AdminAce,
}, function(src, args)
    if not Config.Types[args.type] then
        return TriggerClientEvent('ox_lib:notify', src, { description = 'Unknown type', type = 'error' })
    end
    local ownerCid = citizenOf(args.owner)
    if not ownerCid then return TriggerClientEvent('ox_lib:notify', src, { description = 'Owner has no character loaded', type = 'error' }) end
    local c = GetEntityCoords(GetPlayerPed(src))
    local id = MySQL.insert.await('INSERT INTO dpc_businesses (name, type, owner, x, y, z) VALUES (?, ?, ?, ?, ?, ?)',
        { args.name:sub(1, 64), args.type, ownerCid, c.x, c.y, c.z })
    Businesses[id] = { id = id, name = args.name:sub(1, 64), type = args.type, owner = ownerCid, balance = 0, coords = vec3(c.x, c.y, c.z) }
    broadcast()
    TriggerClientEvent('ox_lib:notify', src, { description = ('Created business #%d'):format(id), type = 'success' })
end)

lib.addCommand('closebiz', {
    help = 'Permanently close a business (deletes staff and ledger)',
    params = { { name = 'id', type = 'number' } },
    restricted = 'group.' .. Config.AdminAce,
}, function(src, args)
    if not Businesses[args.id] then return end
    MySQL.update.await('DELETE FROM dpc_businesses WHERE id = ?', { args.id })
    Businesses[args.id] = nil
    broadcast()
    TriggerClientEvent('ox_lib:notify', src, { description = 'Business closed', type = 'inform' })
end)

AddEventHandler('onResourceStart', function(res) if res == GetCurrentResourceName() then load() end end)
