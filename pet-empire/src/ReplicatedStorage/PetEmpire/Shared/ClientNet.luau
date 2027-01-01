--!strict
-- ClientNet: how the player's game talks to the server.

local ClientNet = {}

local function remotes(): Instance
	return script.Parent.Parent:WaitForChild("Remotes")
end

function ClientNet.Event(name: string): RemoteEvent
	return remotes():WaitForChild(name) :: RemoteEvent
end

-- Asks the server to do something. Always returns a result, even if the connection fails.
function ClientNet.Ask(name: string, ...: any): { [string]: any }
	local remote = remotes():WaitForChild(name) :: RemoteFunction
	local ok, result = pcall(remote.InvokeServer, remote, ...)
	if ok and type(result) == "table" then
		return result
	end
	return { Success = false, Message = "Couldn't reach the server. Please try again." }
end

return table.freeze(ClientNet)
