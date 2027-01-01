--!strict
-- EggConfig: every egg, its price and its exact odds.
--
-- Chance is a percentage. The chances in one egg must add up to 100.
-- The server rolls with these numbers and the egg screen shows these same numbers,
-- so the odds players see are always the real odds.

export type Reward = { PetId: string, Chance: number }

export type Egg = {
	Name: string,
	Order: number,
	Price: number,
	Shell: Color3,
	Spots: Color3,
	Rewards: { Reward },
}

local EggConfig: { [string]: Egg } = {
	Meadow = {
		Name = "Meadow Egg",
		Order = 1,
		Price = 100,
		Shell = Color3.fromRGB(168, 224, 120),
		Spots = Color3.fromRGB(84, 168, 80),
		Rewards = {
			{ PetId = "Mossbun", Chance = 45 },
			{ PetId = "Puddlepup", Chance = 30 },
			{ PetId = "Fernfox", Chance = 17 },
			{ PetId = "Honeyhog", Chance = 7 },
			{ PetId = "Cloverdrake", Chance = 1 },
		},
	},
	Blossom = {
		Name = "Blossom Egg",
		Order = 2,
		Price = 3000,
		Shell = Color3.fromRGB(255, 190, 214),
		Spots = Color3.fromRGB(236, 92, 148),
		Rewards = {
			{ PetId = "Petalpaw", Chance = 50 },
			{ PetId = "Bumblebop", Chance = 28 },
			{ PetId = "Thistlehoot", Chance = 16 },
			{ PetId = "Lilystag", Chance = 5.5 },
			{ PetId = "Rosewyrm", Chance = 0.5 },
		},
	},
	Sunburst = {
		Name = "Sunburst Egg",
		Order = 3,
		Price = 60000,
		Shell = Color3.fromRGB(255, 206, 84),
		Spots = Color3.fromRGB(255, 120, 48),
		Rewards = {
			{ PetId = "Cindercub", Chance = 55 },
			{ PetId = "Glowtoise", Chance = 30 },
			{ PetId = "Cometcorn", Chance = 12 },
			{ PetId = "Sunmane", Chance = 2.8 },
			{ PetId = "Aurorix", Chance = 0.2 },
		},
	},
}

return table.freeze(EggConfig)
