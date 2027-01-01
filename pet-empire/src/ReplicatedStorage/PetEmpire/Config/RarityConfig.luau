--!strict
-- RarityConfig: the order, colour and level-up price of every rarity.

export type Rarity = {
	Order: number,
	Color: Color3,
	LevelCost: number,
}

local RarityConfig: { [string]: Rarity } = {
	Common = { Order = 1, Color = Color3.fromRGB(138, 155, 176), LevelCost = 60 },
	Uncommon = { Order = 2, Color = Color3.fromRGB(63, 174, 92), LevelCost = 200 },
	Rare = { Order = 3, Color = Color3.fromRGB(45, 136, 232), LevelCost = 700 },
	Epic = { Order = 4, Color = Color3.fromRGB(157, 84, 232), LevelCost = 2500 },
	Legendary = { Order = 5, Color = Color3.fromRGB(240, 144, 20), LevelCost = 9000 },
	Mythical = { Order = 6, Color = Color3.fromRGB(232, 56, 120), LevelCost = 30000 },
}

return table.freeze(RarityConfig)
