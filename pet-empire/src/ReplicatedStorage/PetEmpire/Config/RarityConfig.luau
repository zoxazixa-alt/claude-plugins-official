--!strict
-- RarityConfig: the order and colour of every rarity.

export type Rarity = {
	Order: number,
	Color: Color3,
}

local RarityConfig: { [string]: Rarity } = {
	Common = { Order = 1, Color = Color3.fromRGB(138, 155, 176) },
	Uncommon = { Order = 2, Color = Color3.fromRGB(63, 174, 92) },
	Rare = { Order = 3, Color = Color3.fromRGB(45, 136, 232) },
	Epic = { Order = 4, Color = Color3.fromRGB(157, 84, 232) },
	Legendary = { Order = 5, Color = Color3.fromRGB(240, 144, 20) },
	Mythical = { Order = 6, Color = Color3.fromRGB(232, 56, 120) },
}

return table.freeze(RarityConfig)
