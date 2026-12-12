-- BizOS client: map blips, a target point at each business, and the boss menu.
local zones, blips = {}, {}

local function clear()
    for _, z in ipairs(zones) do exports.ox_target:removeZone(z) end
    for _, b in ipairs(blips) do RemoveBlip(b) end
    zones, blips = {}, {}
end

local function money(n) return ('$%s'):format(lib.math.groupdigits(math.floor(n or 0))) end

local openMenu

local function staffMenu(data)
    local opts = {
        { title = 'Hire someone nearby', icon = 'user-plus', onSelect = function()
            local input = lib.inputDialog('Hire', { { type = 'number', label = 'Their server ID', required = true, min = 1 } })
            if not input then return end
            local ok, err = lib.callback.await('dpc_bizos:hire', false, data.id, input[1])
            lib.notify({ description = ok and 'Hired.' or err, type = ok and 'success' or 'error' })
        end },
    }
    for _, s in ipairs(data.staff or {}) do
        opts[#opts + 1] = {
            title = s.name, description = Config.Ranks[s.rank] and Config.Ranks[s.rank].label or ('Rank ' .. s.rank), icon = 'user',
            onSelect = function()
                local rankOpts = {}
                for r, def in pairs(Config.Ranks) do rankOpts[#rankOpts + 1] = { value = r, label = def.label } end
                table.sort(rankOpts, function(a, b) return a.value < b.value end)
                local input = lib.inputDialog(s.name, {
                    { type = 'select', label = 'Rank', options = rankOpts, default = s.rank },
                    { type = 'checkbox', label = 'Let them go' },
                })
                if not input then return end
                local ok, err
                if input[2] then ok, err = lib.callback.await('dpc_bizos:fire', false, data.id, s.citizenid)
                else ok, err = lib.callback.await('dpc_bizos:setRank', false, data.id, s.citizenid, input[1]) end
                lib.notify({ description = ok and 'Saved.' or err, type = ok and 'success' or 'error' })
            end,
        }
    end
    lib.registerContext({ id = 'dpc_bizos_staff', title = 'Staff', menu = 'dpc_bizos_main', options = opts })
    lib.showContext('dpc_bizos_staff')
end

local function ledgerMenu(data)
    local opts = {}
    for _, t in ipairs(data.transactions or {}) do
        opts[#opts + 1] = { title = ('%s%s'):format(t.amount >= 0 and '+' or '−', money(math.abs(t.amount))), description = ('%s · %s%s'):format(t.at, t.kind, t.note and (' · ' .. t.note) or ''), readOnly = true }
    end
    if #opts == 0 then opts[1] = { title = 'No transactions yet', readOnly = true } end
    lib.registerContext({ id = 'dpc_bizos_ledger', title = 'Recent activity', menu = 'dpc_bizos_main', options = opts })
    lib.showContext('dpc_bizos_ledger')
end

local function moveMoney(data, which)
    local input = lib.inputDialog(which == 'deposit' and 'Deposit cash' or 'Withdraw cash', { { type = 'number', label = 'Amount', required = true, min = 1 } })
    if not input then return end
    local ok, err = lib.callback.await('dpc_bizos:' .. which, false, data.id, input[1])
    lib.notify({ description = ok and 'Done.' or err, type = ok and 'success' or 'error' })
    if ok then openMenu(data.id) end
end

openMenu = function(bizId)
    local data = lib.callback.await('dpc_bizos:menu', false, bizId)
    if not data then return lib.notify({ description = 'You don\'t work here.', type = 'error' }) end
    local roleLabel = data.role == 'owner' and 'Owner' or (Config.Ranks[data.role] or {}).label
    local opts = { { title = roleLabel, description = Config.Types[data.type] and Config.Types[data.type].label, icon = 'id-badge', readOnly = true } }
    if data.canLedger then
        opts[#opts + 1] = { title = ('Balance: %s'):format(money(data.balance)), icon = 'building-columns', readOnly = true }
        opts[#opts + 1] = { title = 'Deposit cash', icon = 'arrow-down', onSelect = function() moveMoney(data, 'deposit') end }
        opts[#opts + 1] = { title = 'Withdraw cash', icon = 'arrow-up', onSelect = function() moveMoney(data, 'withdraw') end }
        opts[#opts + 1] = { title = 'Recent activity', icon = 'list', arrow = true, onSelect = function() ledgerMenu(data) end }
    end
    if data.canStaff then
        opts[#opts + 1] = { title = 'Staff', description = ('%d on staff'):format(#(data.staff or {})), icon = 'users', arrow = true, onSelect = function() staffMenu(data) end }
    end
    lib.registerContext({ id = 'dpc_bizos_main', title = data.name, options = opts })
    lib.showContext('dpc_bizos_main')
end

local function build(list)
    clear()
    for _, b in ipairs(list or {}) do
        local t = Config.Types[b.type]
        local blip = AddBlipForCoord(b.coords.x, b.coords.y, b.coords.z)
        SetBlipSprite(blip, t and t.blip.sprite or 52); SetBlipColour(blip, t and t.blip.colour or 0)
        SetBlipScale(blip, 0.7); SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING'); AddTextComponentSubstringPlayerName(b.name); EndTextCommandSetBlipName(blip)
        blips[#blips + 1] = blip
        zones[#zones + 1] = exports.ox_target:addSphereZone({
            coords = b.coords, radius = Config.MenuRadius, debug = false,
            options = { { name = 'dpc_bizos_' .. b.id, label = ('%s: manage'):format(b.name), icon = 'fa-solid fa-briefcase', onSelect = function() openMenu(b.id) end } },
        })
    end
end

RegisterNetEvent('dpc_bizos:sync', build)
CreateThread(function() build(lib.callback.await('dpc_bizos:list', false)) end)
AddEventHandler('onResourceStop', function(res) if res == GetCurrentResourceName() then clear() end end)
