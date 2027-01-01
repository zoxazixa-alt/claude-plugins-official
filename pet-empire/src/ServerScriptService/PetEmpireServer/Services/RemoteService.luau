--!strict
-- RemoteService: creates the RemoteEvents and RemoteFunctions and guards them.
--
-- Every request from a player goes through Handle(), which:
--   * limits how often each player can call it,
--   * refuses calls from players whose data has not loaded,
--   * stops one bad request from breaking the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)

export type Result = { Success: boolean, Message: string?, [string]: any }
type Handler = (player: Player, ...any) -> Result
type Bucket = { Tokens: number, Updated: number }

local EVENTS = { "StatePatch", "PickupCollected", "ClientReady" }
local FUNCTIONS = { "HatchEgg", "PetAction", "BuyUpgrade", "ChangeSetting", "IslandAction", "Rebirth", "ClaimLogin", "ClaimQuest" }

local RemoteService = {}

local folder: Folder
local buckets: { [Player]: { [string]: Bucket } } = {}

-- A player can make `burst` calls at once, then `perSecond` calls each second.
local function allowed(player: Player, name: string, perSecond: number, burst: number): boolean
	local playerBuckets = buckets[player]
	if not playerBuckets then
		playerBuckets = {}
		buckets[player] = playerBuckets
	end
	local now = os.clock()
	local bucket = playerBuckets[name]
	if not bucket then
		bucket = { Tokens = burst, Updated = now }
		playerBuckets[name] = bucket
	end
	bucket.Tokens = math.min(burst, bucket.Tokens + (now - bucket.Updated) * perSecond)
	bucket.Updated = now
	if bucket.Tokens < 1 then
		return false
	end
	bucket.Tokens -= 1
	return true
end

function RemoteService.Start()
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in EVENTS do
		local event = Instance.new("RemoteEvent")
		event.Name = name
		event.Parent = folder
	end
	for _, name in FUNCTIONS do
		local remote = Instance.new("RemoteFunction")
		remote.Name = name
		remote.Parent = folder
	end
	folder.Parent = ReplicatedStorage:WaitForChild("PetEmpire")

	local statePatch = folder:FindFirstChild("StatePatch") :: RemoteEvent
	DataService.SetSender(function(player, patch)
		statePatch:FireClient(player, patch)
	end)

	local clientReady = folder:FindFirstChild("ClientReady") :: RemoteEvent
	clientReady.OnServerEvent:Connect(function(player)
		if allowed(player, "ClientReady", 0.5, 3) then
			DataService.SendEverything(player)
		end
	end)
end

function RemoteService.Handle(name: string, perSecond: number, burst: number, handler: Handler)
	local remote = folder:FindFirstChild(name) :: RemoteFunction
	remote.OnServerInvoke = function(player: Player, ...: any): Result
		if player.Parent ~= Players then
			return { Success = false, Message = "You have left the game." }
		end
		if not allowed(player, name, perSecond, burst) then
			return { Success = false, Message = "Slow down a little!" }
		end
		if not DataService.Get(player) then
			return { Success = false, Message = "Your data is still loading." }
		end
		local ok, result = pcall(handler, player, ...)
		-- Send new balances before answering, so the screen is never out of date.
		DataService.Flush(player)
		if not ok then
			warn(`[PetEmpire] {name} failed for {player.Name}: {result}`)
			return { Success = false, Message = "Something went wrong. Please try again." }
		end
		return result
	end
end

function RemoteService.FireClient(name: string, player: Player, ...: any)
	(folder:FindFirstChild(name) :: RemoteEvent):FireClient(player, ...)
end

function RemoteService.Forget(player: Player)
	buckets[player] = nil
end

return RemoteService
