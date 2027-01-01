--!strict
-- RebirthService: trade coins and Coin Power for a permanent coin bonus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local GameConfig = require(PetEmpire.Config.GameConfig)
local Formulas = require(PetEmpire.Shared.Formulas)
local DataService = require(script.Parent.DataService)
local RemoteService = require(script.Parent.RemoteService)

local RebirthService = {}

local function rebirth(player: Player): RemoteService.Result
	local profile = assert(DataService.Get(player))
	if profile.Coins < Formulas.RebirthCost(profile.Rebirths) then
		return { Success = false, Message = "You need more coins to rebirth." }
	end
	-- Pets, gems, islands and the other upgrades are all kept.
	profile.Coins = 0
	profile.Upgrades.CoinPower = nil
	profile.Rebirths += 1
	DataService.AddCurrency(player, "Gems", GameConfig.RebirthGems)
	DataService.MarkChanged(player, "Coins", "Upgrades", "Rebirths")
	return { Success = true }
end

function RebirthService.Start()
	RemoteService.Handle("Rebirth", 0.5, 2, rebirth)
end

return RebirthService
