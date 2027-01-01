--!strict
-- IslandConfig: every island, what it costs to unlock and how much its coins are worth.
-- Position is where the island is built. Keep islands at least 500 studs apart.

export type Island = {
	Name: string,
	Detail: string,
	Order: number,
	Price: number,
	CoinMultiplier: number,
	Position: Vector3,
	Color: Color3,
}

local IslandConfig: { [string]: Island } = {
	Meadow = {
		Name = "Meadow Island",
		Detail = "Green hills where every empire begins.",
		Order = 1,
		Price = 0,
		CoinMultiplier = 1,
		Position = Vector3.new(0, 0, 0),
		Color = Color3.fromRGB(92, 184, 78),
	},
	Coral = {
		Name = "Coral Lagoon",
		Detail = "Warm sand, palm trees and sea pets.",
		Order = 2,
		Price = 300000,
		CoinMultiplier = 4,
		Position = Vector3.new(700, 0, 0),
		Color = Color3.fromRGB(28, 164, 196),
	},
	Starfall = {
		Name = "Starfall Summit",
		Detail = "A moonlit peak of glowing crystals.",
		Order = 3,
		Price = 30000000,
		CoinMultiplier = 20,
		Position = Vector3.new(-700, 60, 0),
		Color = Color3.fromRGB(126, 84, 214),
	},
}

return table.freeze(IslandConfig)
