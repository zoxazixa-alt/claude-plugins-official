--!strict
-- GameServer: starts every server system. This is the only Script in the game;
-- the other server files are ModuleScripts that it switches on in order.

local Players = game:GetService("Players")

local Services = script.Parent.Services
local RemoteService = require(Services.RemoteService)
local MapService = require(Services.MapService)
local DataService = require(Services.DataService)
local PlayerService = require(Services.PlayerService)
local PetService = require(Services.PetService)
local EggService = require(Services.EggService)
local UpgradeService = require(Services.UpgradeService)
local SettingsService = require(Services.SettingsService)
local PickupService = require(Services.PickupService)

RemoteService.Start()
MapService.Start()
DataService.Start()
PetService.Start()
EggService.Start()
UpgradeService.Start()
SettingsService.Start()

local function onPlayerAdded(player: Player)
	if DataService.Load(player) then
		PetService.PublishTeam(player)
		PlayerService.Setup(player)
	end
end

local function onPlayerRemoving(player: Player)
	PickupService.Forget(player)
	RemoteService.Forget(player)
	DataService.Release(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do -- anyone who joined before this script was ready
	task.spawn(onPlayerAdded, player)
end

PlayerService.Start()
PickupService.Start()

print("[PetEmpire] Server ready. Stage 1: progress is NOT saved yet (saving arrives in Stage 2).")
