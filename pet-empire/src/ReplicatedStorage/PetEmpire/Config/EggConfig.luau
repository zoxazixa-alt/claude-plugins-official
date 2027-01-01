--!strict
-- EggConfig: every egg, its price and its exact odds.
--
-- Chance is a percentage. The chances in one egg must add up to 100.
-- The server rolls with these numbers and the egg screen shows these same numbers,
-- so the odds players see are always the real odds.

export type Reward = { PetId: string, Chance: number }

export type Egg = {
	Name: string,
	Island: string, -- the island that must be unlocked first
	Order: number,
	Price: number,
	Shell: Color3,
	Spots: Color3,
	Rewards: { Reward },
}

local EggConfig: { [string]: Egg } = {
	Meadow = {
		Name = "Meadow Egg",
		Island = "Meadow",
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
		Island = "Meadow",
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
		Island = "Meadow",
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
	Shell = {
		Name = "Shell Egg",
		Island = "Coral",
		Order = 4,
		Price = 150000,
		Shell = Color3.fromRGB(255, 226, 186),
		Spots = Color3.fromRGB(255, 132, 112),
		Rewards = {
			{ PetId = "Sandpip", Chance = 50 },
			{ PetId = "Bubbloon", Chance = 28 },
			{ PetId = "Coralynx", Chance = 16 },
			{ PetId = "Glidefin", Chance = 5.5 },
			{ PetId = "Pearlwyrm", Chance = 0.5 },
		},
	},
	Tide = {
		Name = "Tide Egg",
		Island = "Coral",
		Order = 5,
		Price = 1500000,
		Shell = Color3.fromRGB(104, 206, 236),
		Spots = Color3.fromRGB(40, 110, 200),
		Rewards = {
			{ PetId = "Kelpkin", Chance = 55 },
			{ PetId = "Snapclaw", Chance = 30 },
			{ PetId = "Stormseal", Chance = 12 },
			{ PetId = "Krakitty", Chance = 2.8 },
			{ PetId = "Tidalune", Chance = 0.2 },
		},
	},
	Moon = {
		Name = "Moon Egg",
		Island = "Starfall",
		Order = 6,
		Price = 20000000,
		Shell = Color3.fromRGB(214, 214, 246),
		Spots = Color3.fromRGB(130, 120, 214),
		Rewards = {
			{ PetId = "Moonbun", Chance = 50 },
			{ PetId = "Duskhoot", Chance = 28 },
			{ PetId = "Prismoth", Chance = 16 },
			{ PetId = "Crystoad", Chance = 5.5 },
			{ PetId = "Eclipsa", Chance = 0.5 },
		},
	},
	Nova = {
		Name = "Nova Egg",
		Island = "Starfall",
		Order = 7,
		Price = 200000000,
		Shell = Color3.fromRGB(116, 76, 196),
		Spots = Color3.fromRGB(255, 128, 214),
		Rewards = {
			{ PetId = "Starpup", Chance = 55 },
			{ PetId = "Nebulynx", Chance = 30 },
			{ PetId = "Meteorhog", Chance = 12 },
			{ PetId = "Galaxion", Chance = 2.8 },
			{ PetId = "Cosmara", Chance = 0.2 },
		},
	},
}

return table.freeze(EggConfig)
