local KVP_KEY = 'plug_rules_accepted'

local function rulesMarkdown()
    local lines = {}
    for i, rule in ipairs(Config.Rules) do
        lines[#lines + 1] = ('%d. %s'):format(i, rule)
    end
    lines[#lines + 1] = ''
    lines[#lines + 1] = ('Discord: **%s**'):format(Config.Discord)
    return table.concat(lines, '  \n')
end

local function showRules(mustAccept)
    local choice = lib.alertDialog({
        header = ('Welcome to %s'):format(Config.CityName),
        content = rulesMarkdown(),
        centered = true,
        size = 'lg',
        cancel = not mustAccept,
        labels = { confirm = mustAccept and 'I agree to the rules' or 'Got it' },
    })
    if mustAccept then
        if choice == 'confirm' then
            SetResourceKvpInt(KVP_KEY, Config.RulesVersion)
            TriggerServerEvent('plug_welcome:accepted', Config.RulesVersion)
        else
            showRules(true) -- the dialog can't be skipped on first join
        end
    end
end

-- Qbox fires this once the character is loaded and spawned.
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    if GetResourceKvpInt(KVP_KEY) < Config.RulesVersion then
        Wait(1500) -- let the spawn camera settle
        showRules(true)
    end
end)

RegisterCommand('rules', function() showRules(false) end, false)
TriggerEvent('chat:addSuggestion', '/rules', 'Show the city rules')

RegisterCommand('discord', function()
    lib.notify({ title = Config.CityName, description = ('Join us: %s'):format(Config.Discord), type = 'inform', duration = 8000 })
end, false)
TriggerEvent('chat:addSuggestion', '/discord', 'Show the Discord invite')

RegisterCommand('report', function(_, args)
    local text = table.concat(args, ' ')
    if #text < 5 then
        return lib.notify({ description = 'Usage: /report what happened (at least a few words)', type = 'error' })
    end
    TriggerServerEvent('plug_welcome:report', text)
end, false)
TriggerEvent('chat:addSuggestion', '/report', 'Ask staff for help', { { name = 'message', help = 'What happened?' } })

RegisterNetEvent('plug_welcome:staffAlert', function(from, id, text)
    lib.notify({ title = ('Report from %s [%d]'):format(from, id), description = text, type = 'warning', duration = 15000 })
end)
