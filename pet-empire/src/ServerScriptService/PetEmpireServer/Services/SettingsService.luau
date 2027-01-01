--!strict
-- SettingsService: remembers each player's settings.

local DataService = require(script.Parent.DataService)
local RemoteService = require(script.Parent.RemoteService)

local SettingsService = {}

function SettingsService.Start()
	RemoteService.Handle("ChangeSetting", 4, 8, function(player, name, value)
		local profile = assert(DataService.Get(player))
		-- Only settings that already exist can be changed, and only to true or false.
		if type(name) ~= "string" or type(value) ~= "boolean" or profile.Settings[name] == nil then
			return { Success = false, Message = "That setting doesn't exist." }
		end
		profile.Settings[name] = value
		DataService.MarkChanged(player, "Settings")
		return { Success = true }
	end)
end

return SettingsService
