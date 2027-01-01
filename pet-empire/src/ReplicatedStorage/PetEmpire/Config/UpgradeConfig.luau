--!strict
-- UpgradeConfig: everything sold on the Upgrades screen.
--
-- The price of the next level is BaseCost x CostGrowth ^ (levels already bought).

export type Upgrade = {
	Name: string,
	Order: number,
	Currency: string, -- "Coins" or "Gems"
	BaseCost: number,
	CostGrowth: number,
	MaxLevel: number,
	PerLevel: number,
	Color: Color3,
}

local UpgradeConfig: { [string]: Upgrade } = {
	CoinPower = {
		Name = "Coin Power",
		Order = 1,
		Currency = "Coins",
		BaseCost = 75,
		CostGrowth = 1.36,
		MaxLevel = 40,
		PerLevel = 0.2, -- +20% coins for each level
		Color = Color3.fromRGB(250, 176, 32),
	},
	WalkSpeed = {
		Name = "Walk Speed",
		Order = 2,
		Currency = "Coins",
		BaseCost = 150,
		CostGrowth = 1.6,
		MaxLevel = 14,
		PerLevel = 1, -- +1 stud per second for each level
		Color = Color3.fromRGB(52, 152, 240),
	},
	PetStorage = {
		Name = "Pet Storage",
		Order = 3,
		Currency = "Coins",
		BaseCost = 250,
		CostGrowth = 1.7,
		MaxLevel = 12,
		PerLevel = 10, -- room for 10 more pets for each level
		Color = Color3.fromRGB(70, 184, 104),
	},
	EquipSlots = {
		Name = "Pet Team",
		Order = 4,
		Currency = "Gems",
		BaseCost = 25,
		CostGrowth = 3,
		MaxLevel = 2,
		PerLevel = 1, -- one more equipped pet for each level
		Color = Color3.fromRGB(164, 92, 236),
	},
}

return table.freeze(UpgradeConfig)
