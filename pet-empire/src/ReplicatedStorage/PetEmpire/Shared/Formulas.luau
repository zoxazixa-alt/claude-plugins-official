--!strict
-- Formulas: every calculation used by both the server and the interface.
-- The server always recalculates with its own data. The interface only uses this to
-- show numbers, so changing it on a player's computer gains them nothing.

local Config = script.Parent.Parent.Config
local GameConfig = require(Config.GameConfig)
local IslandConfig = require(Config.IslandConfig)
local PetConfig = require(Config.PetConfig)
local UpgradeConfig = require(Config.UpgradeConfig)

export type OwnedPet = { Id: string, Level: number }
export type Profile = {
	Coins: number,
	Gems: number,
	Pets: { [string]: OwnedPet },
	Equipped: { string },
	Upgrades: { [string]: number },
	Settings: { [string]: boolean },
	Stats: { [string]: number },
	NextPetNumber: number,
	Islands: { [string]: boolean }, -- unlocked islands
	Rebirths: number,
	Daily: { LastDay: number, Streak: number },
	Quests: { Day: number, List: { { Id: string, Progress: number, Claimed: boolean } } },
	Session: Session, -- never saved
}
-- Bonuses that only last while the player is in this server.
export type Session = {
	FriendBonus: number,
	EventMultiplier: number,
	EventName: string?,
	EventEnds: number?,
	SavingOff: boolean?,
}

local Formulas = {}

Formulas.MaxPetLevel = 10
Formulas.PowerPerPetLevel = 0.15 -- each pet level adds 15% of the pet's base power
Formulas.PetLevelCostGrowth = 1.6
Formulas.SecondsPerDay = 86400

local function upgradeLevel(upgrades: { [string]: number }, id: string): number
	return upgrades[id] or 0
end

function Formulas.PetPower(pet: OwnedPet): number
	return PetConfig[pet.Id].Power * (1 + Formulas.PowerPerPetLevel * (pet.Level - 1))
end

-- Returns nil when the pet is already at the highest level.
function Formulas.PetLevelCost(pet: OwnedPet): number?
	if pet.Level >= Formulas.MaxPetLevel then
		return nil
	end
	local base = math.max(20, 200 * PetConfig[pet.Id].Power ^ 1.5) -- stronger pets cost more to train
	return math.floor(base * Formulas.PetLevelCostGrowth ^ (pet.Level - 1))
end

function Formulas.PetMultiplier(pets: { [string]: OwnedPet }, equipped: { string }): number
	local total = 1
	for _, uid in equipped do
		local pet = pets[uid]
		if pet then
			total += Formulas.PetPower(pet)
		end
	end
	return total
end

function Formulas.CoinPowerMultiplier(upgrades: { [string]: number }): number
	return 1 + UpgradeConfig.CoinPower.PerLevel * upgradeLevel(upgrades, "CoinPower")
end

function Formulas.RebirthMultiplier(rebirths: number): number
	return 1 + GameConfig.RebirthBonus * rebirths
end

function Formulas.RebirthCost(rebirths: number): number
	return math.floor(GameConfig.RebirthBaseCost * GameConfig.RebirthCostGrowth ^ rebirths)
end

-- Everything except the island: pets x Coin Power x rebirths x friends x event.
function Formulas.TotalMultiplier(profile: Profile): number
	return Formulas.PetMultiplier(profile.Pets, profile.Equipped)
		* Formulas.CoinPowerMultiplier(profile.Upgrades)
		* Formulas.RebirthMultiplier(profile.Rebirths)
		* (1 + profile.Session.FriendBonus)
		* profile.Session.EventMultiplier
end

function Formulas.BestIslandMultiplier(islands: { [string]: boolean }): number
	local best = 1
	for id, island in IslandConfig do
		if islands[id] then
			best = math.max(best, island.CoinMultiplier)
		end
	end
	return best
end

-- Coins for a daily or quest reward. Based on the player's best island.
function Formulas.PickupsToCoins(pickups: number, profile: Profile): number
	return Formulas.CoinReward(GameConfig.CoinValue * Formulas.BestIslandMultiplier(profile.Islands), profile) * pickups
end

-- Which day it is, counted in whole UTC days.
function Formulas.DayNumber(now: number): number
	return math.floor(now / Formulas.SecondsPerDay)
end

-- The streak a claim made today would reach. Missing a day starts again at 1.
function Formulas.NextStreak(daily: { LastDay: number, Streak: number }, today: number): number
	return if daily.LastDay == today - 1 then daily.Streak + 1 else 1
end

function Formulas.CoinReward(baseValue: number, profile: Profile): number
	-- The tiny extra amount stops results like 11.999999 from rounding down to 11.
	return math.max(1, math.floor(baseValue * Formulas.TotalMultiplier(profile) + 1e-6))
end

function Formulas.WalkSpeed(upgrades: { [string]: number }): number
	return GameConfig.BaseWalkSpeed + UpgradeConfig.WalkSpeed.PerLevel * upgradeLevel(upgrades, "WalkSpeed")
end

function Formulas.PetStorage(upgrades: { [string]: number }): number
	return GameConfig.BasePetStorage + UpgradeConfig.PetStorage.PerLevel * upgradeLevel(upgrades, "PetStorage")
end

function Formulas.EquipSlots(upgrades: { [string]: number }): number
	return GameConfig.BaseEquipSlots + UpgradeConfig.EquipSlots.PerLevel * upgradeLevel(upgrades, "EquipSlots")
end

-- Returns nil when the upgrade is already at the highest level.
function Formulas.UpgradeCost(id: string, level: number): number?
	local upgrade = UpgradeConfig[id]
	if level >= upgrade.MaxLevel then
		return nil
	end
	return math.floor(upgrade.BaseCost * upgrade.CostGrowth ^ level)
end

function Formulas.CountPets(pets: { [string]: OwnedPet }): number
	local count = 0
	for _ in pets do
		count += 1
	end
	return count
end

-- Strongest first. Ties are settled by id so the order never jumps around.
function Formulas.SortedPetIds(pets: { [string]: OwnedPet }): { string }
	local ids = {}
	for uid in pets do
		table.insert(ids, uid)
	end
	table.sort(ids, function(a, b)
		local powerA, powerB = Formulas.PetPower(pets[a]), Formulas.PetPower(pets[b])
		if powerA ~= powerB then
			return powerA > powerB
		end
		return a < b
	end)
	return ids
end

return table.freeze(Formulas)
