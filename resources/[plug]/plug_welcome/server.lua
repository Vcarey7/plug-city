local lastReport = {}

RegisterNetEvent('plug_welcome:accepted', function(version)
    local src = source
    print(('[plug_welcome] %s (%d) accepted rules v%s'):format(GetPlayerName(src) or '?', src, tostring(version)))
end)

RegisterNetEvent('plug_welcome:report', function(text)
    local src = source
    if type(text) ~= 'string' then return end
    text = text:sub(1, 300) -- cap length; this text is shown to staff

    local now = os.time()
    if lastReport[src] and now - lastReport[src] < Config.ReportCooldownSeconds then
        return TriggerClientEvent('ox_lib:notify', src, { description = 'Please wait before sending another report.', type = 'error' })
    end
    lastReport[src] = now

    local name = GetPlayerName(src) or 'Unknown'
    local delivered = 0
    for _, id in ipairs(GetPlayers()) do
        if IsPlayerAceAllowed(id, Config.StaffAce) then
            TriggerClientEvent('plug_welcome:staffAlert', id, name, src, text)
            delivered = delivered + 1
        end
    end
    print(('[plug_welcome] REPORT from %s (%d): %s'):format(name, src, text))
    TriggerClientEvent('ox_lib:notify', src, {
        description = delivered > 0 and 'Staff have been notified.' or 'No staff are online right now; your report was logged. Also post it in Discord.',
        type = delivered > 0 and 'success' or 'inform',
    })
end)

AddEventHandler('playerDropped', function() lastReport[source] = nil end)
