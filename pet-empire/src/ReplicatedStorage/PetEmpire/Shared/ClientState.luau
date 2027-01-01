--!strict
-- ClientState: this player's copy of their own data, for display only.
-- The server sends changes; the interface listens. Editing it changes nothing on the server.

local Formulas = require(script.Parent.Formulas)

type Listener = (profile: Formulas.Profile) -> ()

local ClientState = {}

local profile: { [string]: any } = {}
local loaded = false
local listeners: { Listener } = {}

function ClientState.Apply(patch: { [string]: any })
	for key, value in patch do
		profile[key] = value
	end
	-- The first message holds everything, so anything after it is safe to show.
	loaded = loaded or profile.Pets ~= nil
	if loaded then
		for _, listener in listeners do
			task.spawn(listener, profile :: any)
		end
	end
end

-- Calls the listener now (if data has arrived) and again after every change.
function ClientState.Observe(listener: Listener)
	table.insert(listeners, listener)
	if loaded then
		task.spawn(listener, profile :: any)
	end
end

function ClientState.Get(): Formulas.Profile?
	return if loaded then profile :: any else nil
end

return ClientState
