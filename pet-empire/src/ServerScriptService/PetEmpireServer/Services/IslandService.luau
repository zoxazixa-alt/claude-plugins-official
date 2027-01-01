--!strict
-- IslandService: unlocking islands and travelling between them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local IslandConfig = require(PetEmpire.Config.IslandConfig)
local DataService = require(script.Parent.DataService)
local MapService = require(script.Parent.MapService)
local RemoteService = require(script.Parent.RemoteService)

type Result = RemoteService.Result

local IslandService = {}

-- The island this player last travelled to. Shared with their game as the "Island" attribute.
function IslandService.Current(player: Player): string
	local island = player:GetAttribute("Island")
	return if type(island) == "string" and IslandConfig[island] then island else "Meadow"
end

-- Puts the character at the arrival point of the player's current island.
function IslandService.PlaceCharacter(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and root and root:IsA("BasePart") then
		root.AssemblyLinearVelocity = Vector3.zero
		character:PivotTo(MapService.ArrivalCFrame(IslandService.Current(player)))
	end
end

local function travel(player: Player, islandId: string): Result
	player:SetAttribute("Island", islandId)
	IslandService.PlaceCharacter(player)
	return { Success = true }
end

local function islandAction(player: Player, action: any, islandId: any): Result
	local island = if type(islandId) == "string" then IslandConfig[islandId] else nil
	if not island then
		return { Success = false, Message = "That island doesn't exist." }
	end
	local profile = assert(DataService.Get(player))
	if action == "Travel" then
		if not profile.Islands[islandId] then
			return { Success = false, Message = `Unlock {island.Name} first.` }
		end
		return travel(player, islandId)
	elseif action == "Unlock" then
		if profile.Islands[islandId] then
			return { Success = false, Message = "You have already unlocked this island." }
		end
		-- Islands open in order, so nobody skips one by accident.
		for id, other in IslandConfig do
			if other.Order < island.Order and not profile.Islands[id] then
				return { Success = false, Message = `Unlock {other.Name} first.` }
			end
		end
		if not DataService.TrySpend(player, "Coins", island.Price) then
			return { Success = false, Message = "You need more coins." }
		end
		profile.Islands[islandId] = true
		DataService.MarkChanged(player, "Islands")
		return travel(player, islandId)
	end
	return { Success = false, Message = "Unknown action." }
end

function IslandService.Start()
	RemoteService.Handle("IslandAction", 1, 3, islandAction)

	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			if IslandService.Current(player) ~= "Meadow" then
				task.wait(0.2) -- let Roblox finish placing the character on Meadow Island first
				if player.Character == character then
					IslandService.PlaceCharacter(player)
				end
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return IslandService
