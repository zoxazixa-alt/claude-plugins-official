--!strict
-- UpgradeService: sells upgrades and applies them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local UpgradeConfig = require(PetEmpire.Config.UpgradeConfig)
local Formulas = require(PetEmpire.Shared.Formulas)
local DailyService = require(script.Parent.DailyService)
local DataService = require(script.Parent.DataService)
local PlayerService = require(script.Parent.PlayerService)
local RemoteService = require(script.Parent.RemoteService)

local UpgradeService = {}

local function buy(player: Player, upgradeId: any): RemoteService.Result
	local upgrade = if type(upgradeId) == "string" then UpgradeConfig[upgradeId] else nil
	if not upgrade then
		return { Success = false, Message = "That upgrade doesn't exist." }
	end
	local profile = DataService.Get(player) :: Formulas.Profile
	local level = profile.Upgrades[upgradeId] or 0
	local cost = Formulas.UpgradeCost(upgradeId, level)
	if not cost then
		return { Success = false, Message = "That upgrade is already at the top level." }
	end
	if not DataService.TrySpend(player, upgrade.Currency, cost) then
		return { Success = false, Message = `You need more {string.lower(upgrade.Currency)}.` }
	end
	profile.Upgrades[upgradeId] = level + 1
	DataService.MarkChanged(player, "Upgrades")
	DailyService.Record(player, "Upgrade", 1)
	if upgradeId == "WalkSpeed" then
		PlayerService.ApplyWalkSpeed(player)
	end
	return { Success = true }
end

function UpgradeService.Start()
	RemoteService.Handle("BuyUpgrade", 8, 12, buy)
end

return UpgradeService
