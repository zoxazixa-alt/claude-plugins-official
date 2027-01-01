--!strict
-- PetConfig: every pet in the game.
--
-- Power is added to the player's coin multiplier while the pet is equipped.
-- Example: two pets with 0.5 and 1.0 give a multiplier of 1 + 0.5 + 1.0 = x2.5.
--
-- Look describes how PetModelBuilder puts the pet together from Parts.
--   Body / Belly / Accent : colours
--   Ears  : "Round", "Pointed", "Long", "Tuft" or "None"
--   Tail  : "Puff", "Long", "Flame", "Leaf" or "None"
--   Extra : list of "Wings", "Horn", "Antlers", "Shell", "Halo", "Sprout",
--           "Petals", "Mane", "Spikes", "Crown", "Snout", "Beak"
--   Glow  : true makes the accent parts shine
--
-- To use your own 3D model later, put a Model with the same name as the pet id in
-- ReplicatedStorage > PetEmpire > CustomPets. It replaces the Part version.

export type Look = {
	Body: Color3,
	Belly: Color3,
	Accent: Color3,
	Ears: string,
	Tail: string,
	Extra: { string },
	Glow: boolean?,
}

export type Pet = {
	Name: string,
	Rarity: string,
	Power: number,
	Look: Look,
}

local rgb = Color3.fromRGB

local PetConfig: { [string]: Pet } = {
	-- Given to every new player
	Sproutling = {
		Name = "Sproutling",
		Rarity = "Common",
		Power = 0.2,
		Look = { Body = rgb(150, 214, 108), Belly = rgb(236, 248, 205), Accent = rgb(70, 160, 72), Ears = "Round", Tail = "Puff", Extra = { "Sprout" } },
	},

	-- Meadow Egg
	Mossbun = {
		Name = "Mossbun",
		Rarity = "Common",
		Power = 0.3,
		Look = { Body = rgb(184, 156, 122), Belly = rgb(246, 232, 208), Accent = rgb(112, 168, 78), Ears = "Long", Tail = "Puff", Extra = { "Snout" } },
	},
	Puddlepup = {
		Name = "Puddlepup",
		Rarity = "Common",
		Power = 0.4,
		Look = { Body = rgb(112, 186, 236), Belly = rgb(226, 244, 255), Accent = rgb(52, 120, 200), Ears = "Round", Tail = "Long", Extra = { "Snout" } },
	},
	Fernfox = {
		Name = "Fernfox",
		Rarity = "Uncommon",
		Power = 0.7,
		Look = { Body = rgb(240, 138, 64), Belly = rgb(255, 240, 220), Accent = rgb(74, 158, 84), Ears = "Pointed", Tail = "Leaf", Extra = { "Snout" } },
	},
	Honeyhog = {
		Name = "Honeyhog",
		Rarity = "Rare",
		Power = 1.4,
		Look = { Body = rgb(250, 200, 74), Belly = rgb(255, 244, 206), Accent = rgb(150, 92, 40), Ears = "Round", Tail = "None", Extra = { "Spikes", "Snout" } },
	},
	Cloverdrake = {
		Name = "Cloverdrake",
		Rarity = "Epic",
		Power = 3,
		Look = { Body = rgb(70, 190, 120), Belly = rgb(222, 250, 200), Accent = rgb(252, 214, 84), Ears = "None", Tail = "Leaf", Extra = { "Wings", "Horn", "Snout" } },
	},

	-- Blossom Egg
	Petalpaw = {
		Name = "Petalpaw",
		Rarity = "Uncommon",
		Power = 0.8,
		Look = { Body = rgb(255, 176, 204), Belly = rgb(255, 240, 246), Accent = rgb(236, 92, 148), Ears = "Pointed", Tail = "Long", Extra = { "Petals" } },
	},
	Bumblebop = {
		Name = "Bumblebop",
		Rarity = "Uncommon",
		Power = 1,
		Look = { Body = rgb(255, 212, 72), Belly = rgb(84, 62, 52), Accent = rgb(214, 240, 255), Ears = "Tuft", Tail = "None", Extra = { "Wings" } },
	},
	Thistlehoot = {
		Name = "Thistlehoot",
		Rarity = "Rare",
		Power = 1.7,
		Look = { Body = rgb(150, 126, 206), Belly = rgb(236, 226, 255), Accent = rgb(255, 180, 72), Ears = "Tuft", Tail = "None", Extra = { "Wings", "Beak" } },
	},
	Lilystag = {
		Name = "Lilystag",
		Rarity = "Epic",
		Power = 3.6,
		Look = { Body = rgb(246, 236, 226), Belly = rgb(255, 255, 255), Accent = rgb(192, 120, 232), Ears = "Pointed", Tail = "Puff", Extra = { "Antlers", "Petals" } },
	},
	Rosewyrm = {
		Name = "Rosewyrm",
		Rarity = "Legendary",
		Power = 8,
		Look = { Body = rgb(222, 58, 96), Belly = rgb(255, 214, 196), Accent = rgb(255, 200, 92), Ears = "None", Tail = "Flame", Extra = { "Wings", "Antlers", "Petals", "Snout" }, Glow = true },
	},

	-- Sunburst Egg
	Cindercub = {
		Name = "Cindercub",
		Rarity = "Rare",
		Power = 2.2,
		Look = { Body = rgb(92, 76, 88), Belly = rgb(255, 186, 120), Accent = rgb(255, 112, 48), Ears = "Round", Tail = "Flame", Extra = { "Snout" }, Glow = true },
	},
	Glowtoise = {
		Name = "Glowtoise",
		Rarity = "Rare",
		Power = 2.7,
		Look = { Body = rgb(120, 214, 190), Belly = rgb(232, 255, 240), Accent = rgb(255, 222, 92), Ears = "None", Tail = "Puff", Extra = { "Shell" }, Glow = true },
	},
	Cometcorn = {
		Name = "Cometcorn",
		Rarity = "Epic",
		Power = 5,
		Look = { Body = rgb(98, 112, 222), Belly = rgb(224, 230, 255), Accent = rgb(140, 240, 255), Ears = "Pointed", Tail = "Flame", Extra = { "Horn" }, Glow = true },
	},
	Sunmane = {
		Name = "Sunmane",
		Rarity = "Legendary",
		Power = 12,
		Look = { Body = rgb(255, 196, 70), Belly = rgb(255, 246, 214), Accent = rgb(255, 126, 40), Ears = "Round", Tail = "Flame", Extra = { "Mane", "Crown", "Snout" }, Glow = true },
	},
	Aurorix = {
		Name = "Aurorix",
		Rarity = "Mythical",
		Power = 35,
		Look = { Body = rgb(70, 58, 150), Belly = rgb(190, 255, 236), Accent = rgb(92, 255, 206), Ears = "Pointed", Tail = "Flame", Extra = { "Wings", "Horn", "Halo" }, Glow = true },
	},
}

return table.freeze(PetConfig)
