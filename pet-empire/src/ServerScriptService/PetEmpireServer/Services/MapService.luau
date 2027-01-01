--!strict
-- MapService: finds the map, or builds it when the Workspace doesn't have one.
--
-- The map is a normal Model in Workspace, so you can edit it in Studio and your changes
-- are kept. To get the original back, delete Workspace > Map and press Play.

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local MapBuilder = require(script.Parent.MapBuilder)

local MapService = {}

local map: Instance

function MapService.Start()
	local existing = Workspace:FindFirstChild("Map")
	if existing then
		map = existing
	else
		map = MapBuilder.BuildMap()
		map.Parent = Workspace
		MapBuilder.SetUpLighting(Lighting)
	end
end

function MapService.CoinArea(): Part
	return map:FindFirstChild("CoinArea", true) :: Part
end

function MapService.SpawnCFrame(): CFrame
	local spawn = map:FindFirstChildWhichIsA("SpawnLocation", true) :: SpawnLocation
	return CFrame.new(spawn.Position + Vector3.new(0, 5, 0))
end

return MapService
