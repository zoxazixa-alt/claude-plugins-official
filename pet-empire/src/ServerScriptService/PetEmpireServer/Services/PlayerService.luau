--!strict
-- PlayerService: walking speed, the player list scores, and rescuing anyone who falls.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local GameConfig = require(PetEmpire.Config.GameConfig)
local IslandConfig = require(PetEmpire.Config.IslandConfig)
local Formulas = require(PetEmpire.Shared.Formulas)
local DataService = require(script.Parent.DataService)
local IslandService = require(script.Parent.IslandService)

local PlayerService = {}

function PlayerService.ApplyWalkSpeed(player: Player)
	local profile = DataService.Get(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if profile and humanoid then
		humanoid.WalkSpeed = Formulas.WalkSpeed(profile.Upgrades)
	end
end

local function createLeaderstats(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats" -- Roblox needs this exact name
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Parent = stats
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = stats
	stats.Parent = player
end

local function updateLeaderstats(player: Player)
	local profile = DataService.Get(player)
	local stats = player:FindFirstChild("leaderstats")
	if profile and stats then
		(stats:FindFirstChild("Coins") :: IntValue).Value = profile.Coins;
		(stats:FindFirstChild("Rebirths") :: IntValue).Value = profile.Rebirths
	end
end

local function rescueIfFallen(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and root and root:IsA("BasePart") and root.Position.Y < IslandConfig[IslandService.Current(player)].Position.Y + GameConfig.RescueHeight then
		IslandService.PlaceCharacter(player)
	end
end

function PlayerService.Setup(player: Player)
	createLeaderstats(player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid", 10)
		PlayerService.ApplyWalkSpeed(player)
	end)
	PlayerService.ApplyWalkSpeed(player)
end

function PlayerService.Start()
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, player in Players:GetPlayers() do
				updateLeaderstats(player)
				rescueIfFallen(player)
			end
		end
	end)
end

return PlayerService
