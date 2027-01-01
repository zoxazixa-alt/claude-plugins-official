--!strict
-- PetConfig: every pet in the game.
--
-- Power is added to the player's coin multiplier while the pet is equipped.
-- Example: two pets with 0.5 and 1.0 give a multiplier of 1 + 0.5 + 1.0 = x2.5.
--
-- Look describes how PetModelBuilder puts the pet together from Parts.
--   Body / Belly / Accent : colours
--   Ears  : "Round", "Pointed", "Long", "Tuft" or "None"
--   Tail  : "Puff", "Long", "Flame", "Leaf", "Fish" or "None"
--   Extra : list of "Wings", "Horn", "Antlers", "Shell", "Halo", "Sprout",
--           "Petals", "Mane", "Spikes", "Crown", "Snout", "Beak", "Fin", "Bubbles", "Coral", "Tentacles",
--           "Crystals", "Star"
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

	-- Shell Egg (Coral Lagoon)
	Sandpip = {
		Name = "Sandpip",
		Rarity = "Uncommon",
		Power = 5,
		Look = { Body = rgb(240, 214, 160), Belly = rgb(255, 248, 226), Accent = rgb(232, 150, 92), Ears = "Tuft", Tail = "None", Extra = { "Beak", "Wings" } },
	},
	Bubbloon = {
		Name = "Bubbloon",
		Rarity = "Uncommon",
		Power = 6.5,
		Look = { Body = rgb(150, 222, 246), Belly = rgb(236, 252, 255), Accent = rgb(92, 170, 240), Ears = "None", Tail = "Fish", Extra = { "Bubbles" } },
	},
	Coralynx = {
		Name = "Coralynx",
		Rarity = "Rare",
		Power = 11,
		Look = { Body = rgb(255, 138, 120), Belly = rgb(255, 232, 214), Accent = rgb(255, 84, 110), Ears = "Pointed", Tail = "Long", Extra = { "Coral", "Snout" } },
	},
	Glidefin = {
		Name = "Glidefin",
		Rarity = "Epic",
		Power = 24,
		Look = { Body = rgb(64, 112, 190), Belly = rgb(214, 236, 255), Accent = rgb(104, 226, 240), Ears = "None", Tail = "Fish", Extra = { "Wings", "Fin" } },
	},
	Pearlwyrm = {
		Name = "Pearlwyrm",
		Rarity = "Legendary",
		Power = 55,
		Look = { Body = rgb(244, 232, 246), Belly = rgb(255, 255, 255), Accent = rgb(255, 170, 214), Ears = "None", Tail = "Fish", Extra = { "Fin", "Antlers", "Halo", "Snout" }, Glow = true },
	},

	-- Tide Egg (Coral Lagoon)
	Kelpkin = {
		Name = "Kelpkin",
		Rarity = "Rare",
		Power = 14,
		Look = { Body = rgb(72, 150, 104), Belly = rgb(220, 244, 190), Accent = rgb(150, 206, 80), Ears = "Long", Tail = "Leaf", Extra = { "Sprout" } },
	},
	Snapclaw = {
		Name = "Snapclaw",
		Rarity = "Rare",
		Power = 18,
		Look = { Body = rgb(232, 84, 64), Belly = rgb(255, 222, 196), Accent = rgb(255, 176, 92), Ears = "None", Tail = "None", Extra = { "Shell", "Antlers" } },
	},
	Stormseal = {
		Name = "Stormseal",
		Rarity = "Epic",
		Power = 36,
		Look = { Body = rgb(110, 128, 160), Belly = rgb(232, 240, 250), Accent = rgb(255, 226, 84), Ears = "Round", Tail = "Fish", Extra = { "Horn", "Snout" }, Glow = true },
	},
	Krakitty = {
		Name = "Krakitty",
		Rarity = "Legendary",
		Power = 90,
		Look = { Body = rgb(150, 84, 200), Belly = rgb(244, 216, 255), Accent = rgb(255, 128, 190), Ears = "Pointed", Tail = "Long", Extra = { "Tentacles", "Crown", "Snout" }, Glow = true },
	},
	Tidalune = {
		Name = "Tidalune",
		Rarity = "Mythical",
		Power = 260,
		Look = { Body = rgb(28, 92, 170), Belly = rgb(190, 250, 255), Accent = rgb(84, 240, 255), Ears = "Pointed", Tail = "Fish", Extra = { "Wings", "Fin", "Halo" }, Glow = true },
	},

	-- Moon Egg (Starfall Summit)
	Moonbun = {
		Name = "Moonbun",
		Rarity = "Rare",
		Power = 40,
		Look = { Body = rgb(206, 206, 236), Belly = rgb(255, 255, 255), Accent = rgb(150, 150, 226), Ears = "Long", Tail = "Puff", Extra = { "Snout", "Star" } },
	},
	Duskhoot = {
		Name = "Duskhoot",
		Rarity = "Rare",
		Power = 52,
		Look = { Body = rgb(82, 70, 130), Belly = rgb(206, 190, 240), Accent = rgb(255, 196, 96), Ears = "Tuft", Tail = "None", Extra = { "Wings", "Beak" } },
	},
	Prismoth = {
		Name = "Prismoth",
		Rarity = "Epic",
		Power = 95,
		Look = { Body = rgb(236, 206, 255), Belly = rgb(255, 246, 255), Accent = rgb(120, 230, 255), Ears = "Tuft", Tail = "None", Extra = { "Wings", "Crystals" }, Glow = true },
	},
	Crystoad = {
		Name = "Crystoad",
		Rarity = "Epic",
		Power = 130,
		Look = { Body = rgb(92, 200, 190), Belly = rgb(226, 255, 246), Accent = rgb(196, 120, 255), Ears = "Round", Tail = "None", Extra = { "Crystals" }, Glow = true },
	},
	Eclipsa = {
		Name = "Eclipsa",
		Rarity = "Legendary",
		Power = 320,
		Look = { Body = rgb(42, 34, 66), Belly = rgb(255, 206, 120), Accent = rgb(255, 154, 48), Ears = "Pointed", Tail = "Flame", Extra = { "Mane", "Star" }, Glow = true },
	},

	-- Nova Egg (Starfall Summit)
	Starpup = {
		Name = "Starpup",
		Rarity = "Epic",
		Power = 110,
		Look = { Body = rgb(255, 222, 110), Belly = rgb(255, 250, 224), Accent = rgb(255, 158, 60), Ears = "Round", Tail = "Long", Extra = { "Star", "Snout" }, Glow = true },
	},
	Nebulynx = {
		Name = "Nebulynx",
		Rarity = "Epic",
		Power = 150,
		Look = { Body = rgb(120, 78, 190), Belly = rgb(255, 196, 240), Accent = rgb(255, 110, 200), Ears = "Pointed", Tail = "Flame", Extra = { "Crystals", "Snout" }, Glow = true },
	},
	Meteorhog = {
		Name = "Meteorhog",
		Rarity = "Legendary",
		Power = 300,
		Look = { Body = rgb(104, 82, 92), Belly = rgb(255, 196, 150), Accent = rgb(255, 98, 40), Ears = "Round", Tail = "Flame", Extra = { "Spikes", "Horn", "Snout" }, Glow = true },
	},
	Galaxion = {
		Name = "Galaxion",
		Rarity = "Legendary",
		Power = 600,
		Look = { Body = rgb(54, 58, 140), Belly = rgb(206, 220, 255), Accent = rgb(150, 120, 255), Ears = "Round", Tail = "Flame", Extra = { "Mane", "Crown", "Wings" }, Glow = true },
	},
	Cosmara = {
		Name = "Cosmara",
		Rarity = "Mythical",
		Power = 2000,
		Look = { Body = rgb(246, 240, 255), Belly = rgb(255, 214, 246), Accent = rgb(255, 120, 220), Ears = "Pointed", Tail = "Flame", Extra = { "Wings", "Horn", "Halo", "Star" }, Glow = true },
	},
}

return table.freeze(PetConfig)
