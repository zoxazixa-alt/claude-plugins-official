--!strict
-- DataService: owns every player's data while they are in the game.
--
-- STAGE 1: data lives in memory only and is lost when a player leaves.
-- STAGE 2 replaces the inside of Load and Release with DataStore saving.
-- Every other script uses only the functions below, so nothing else has to change.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local GameConfig = require(PetEmpire.Config.GameConfig)
local Formulas = require(PetEmpire.Shared.Formulas)

type Profile = Formulas.Profile
type Sender = (player: Player, patch: { [string]: any }) -> ()

local SEND_INTERVAL = 0.1

local DataService = {}

local profiles: { [Player]: Profile } = {}
local dirty: { [Player]: { [string]: boolean } } = {}
local send: Sender = function(_player, _patch) end

local function newProfile(): Profile
	return {
		Coins = GameConfig.StartingCoins,
		Gems = GameConfig.StartingGems,
		Pets = { p1 = { Id = GameConfig.StarterPetId, Level = 1 } },
		Equipped = { "p1" },
		Upgrades = {},
		Settings = { ShowOtherPets = true, ReducedMotion = false },
		Stats = { Hatched = 0, Collected = 0 },
		NextPetNumber = 2,
	}
end

function DataService.SetSender(sender: Sender)
	send = sender
end

function DataService.Load(player: Player): boolean
	if profiles[player] then
		return false -- already loaded
	end
	if player.Parent ~= Players then
		return false -- left while loading
	end
	local profile = newProfile()
	profiles[player] = profile
	dirty[player] = {}
	for key in profile :: any do -- queue everything, in case the player's game was ready first
		DataService.MarkChanged(player, key)
	end
	return true
end

function DataService.Release(player: Player)
	profiles[player] = nil
	dirty[player] = nil
end

function DataService.Get(player: Player): Profile?
	return profiles[player]
end

-- Call this after changing a profile, naming each part that changed.
function DataService.MarkChanged(player: Player, ...: string)
	local changes = dirty[player]
	if changes then
		for _, key in { ... } do
			changes[key] = true
		end
	end
end

-- Sends the changed parts to the player who owns them.
function DataService.Flush(player: Player)
	local profile, changes = profiles[player], dirty[player]
	if not profile or not changes or not next(changes) then
		return
	end
	local patch = {}
	for key in changes do
		patch[key] = (profile :: any)[key]
	end
	dirty[player] = {}
	send(player, patch)
end

function DataService.SendEverything(player: Player)
	local profile = profiles[player]
	if profile then
		for key in profile :: any do
			DataService.MarkChanged(player, key)
		end
		DataService.Flush(player)
	end
end

local function isCurrency(name: string): boolean
	return name == "Coins" or name == "Gems"
end

function DataService.AddCurrency(player: Player, currency: string, amount: number)
	assert(isCurrency(currency), "Unknown currency")
	assert(amount == amount and amount >= 0 and amount < math.huge, "Amount must be a normal positive number")
	local profile = profiles[player] :: any
	if profile then
		profile[currency] = math.min(GameConfig.MaxCurrency, profile[currency] + math.floor(amount))
		DataService.MarkChanged(player, currency)
	end
end

-- Takes the money only if the player can afford all of it.
function DataService.TrySpend(player: Player, currency: string, amount: number): boolean
	assert(isCurrency(currency), "Unknown currency")
	assert(amount == amount and amount >= 0 and amount < math.huge, "Amount must be a normal positive number")
	local profile = profiles[player] :: any
	if not profile or profile[currency] < amount then
		return false
	end
	profile[currency] -= amount
	DataService.MarkChanged(player, currency)
	return true
end

function DataService.Start()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(deltaTime)
		elapsed += deltaTime
		if elapsed >= SEND_INTERVAL then
			elapsed = 0
			for player in profiles do
				DataService.Flush(player)
			end
		end
	end)
end

return DataService
