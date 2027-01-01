--!strict
-- MapService: finds the islands in Workspace > Map, and builds any that are missing.
--
-- The map is a normal Model, so you can edit it in Studio and your changes are kept.
-- To get one original island back, delete it from Workspace > Map and press Play.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local IslandConfig = require(PetEmpire.Config.IslandConfig)
local MapBuilder = require(script.Parent.MapBuilder)

local ISLAND_REACH = 170 -- studs from the centre that still count as being on the island

local MapService = {}

local map: Instance
local coinAreas: { [string]: BasePart } = {}
local arrivals: { [string]: BasePart } = {}

function MapService.Start()
	local existing = Workspace:FindFirstChild("Map")
	if existing then
		map = existing
	else
		map = MapBuilder.BuildMap()
		map.Parent = Workspace
		MapBuilder.SetUpLighting(Lighting)
	end
	for islandId in IslandConfig do
		local island = map:FindFirstChild(islandId)
		if not island then
			local built = MapBuilder.BuildIsland(islandId)
			built.Parent = map
			island = built
		end
		coinAreas[islandId] = assert((island :: Instance):FindFirstChild("CoinArea", true), `{islandId} needs a part called CoinArea`) :: BasePart
		arrivals[islandId] = assert((island :: Instance):FindFirstChild("Arrival", true), `{islandId} needs a part called Arrival`) :: BasePart
	end
end

function MapService.CoinArea(islandId: string): BasePart
	return coinAreas[islandId]
end

function MapService.ArrivalCFrame(islandId: string): CFrame
	return arrivals[islandId].CFrame + Vector3.new(0, 5, 0)
end

-- The island at this position, or nil between islands.
function MapService.IslandAt(position: Vector3): string?
	for islandId, area in coinAreas do
		local x, z = position.X - area.Position.X, position.Z - area.Position.Z
		if x * x + z * z <= ISLAND_REACH * ISLAND_REACH then
			return islandId
		end
	end
	return nil
end

-- The rows of a leaderboard, top first. Empty if the board was removed from the map.
function MapService.LeaderboardRows(boardId: string): { Instance }
	local board = map:FindFirstChild("Leaderboard" .. boardId, true)
	local rows = {}
	local index = 1
	while board do
		local row = board:FindFirstChild("Row" .. index, true)
		if not row then
			break
		end
		table.insert(rows, row)
		index += 1
	end
	return rows
end

return MapService
