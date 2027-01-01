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
local IslandService = require(Services.IslandService)
local RebirthService = require(Services.RebirthService)
local DailyService = require(Services.DailyService)
local BonusService = require(Services.BonusService)
local LeaderboardService = require(Services.LeaderboardService)

RemoteService.Start()
MapService.Start()
PetService.Start()
EggService.Start()
UpgradeService.Start()
SettingsService.Start()
IslandService.Start()
RebirthService.Start()
DailyService.Start()
BonusService.Start()

local function onPlayerAdded(player: Player)
	if DataService.Load(player) then -- waits for the DataStore
		DailyService.Refresh(player)
		PetService.PublishTeam(player)
		PlayerService.Setup(player)
		BonusService.Add(player)
	end
end

local function onPlayerRemoving(player: Player)
	PickupService.Forget(player)
	RemoteService.Forget(player)
	BonusService.Remove(player)
	DataService.Release(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do -- anyone who joined before this script was ready
	task.spawn(onPlayerAdded, player)
end

DataService.Start() -- last, because it may wait for the DataStore to answer
PlayerService.Start()
PickupService.Start()
LeaderboardService.Start()

print(if DataService.IsMemoryOnly() then "[PetEmpire] Server ready. Saving is OFF." else "[PetEmpire] Server ready. Saving is ON.")
