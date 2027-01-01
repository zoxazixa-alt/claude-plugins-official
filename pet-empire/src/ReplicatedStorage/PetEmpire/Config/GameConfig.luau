--!strict
-- GameConfig: the main balance numbers for the whole game.
-- Change a number here, press Play, and the game uses it. Nothing else needs editing.

local GameConfig = {
	GameName = "Pet Empire",

	-- What a brand new player starts with.
	StartingCoins = 0,
	StartingGems = 0,
	StarterPetId = "Sproutling",

	-- Limits.
	BaseEquipSlots = 3,
	BasePetStorage = 30,
	BaseWalkSpeed = 18,
	MaxCurrency = 1e15, -- safety ceiling, far below where Lua numbers lose accuracy

	-- Coins lying on the island.
	CoinValue = 5, -- coins from one normal coin, before multipliers
	CoinPileValue = 25, -- coins from one coin pile, before multipliers
	CoinPileChance = 0.08, -- 8% of pickups are piles
	GemChance = 0.03, -- 3% of pickups are gems
	GemValue = 1, -- gems are never multiplied
	BaseCoinCount = 70, -- pickups on the island with nobody online
	CoinsPerPlayer = 12, -- extra pickups for each player online
	MaxCoinCount = 300,
	CoinSpawnPerSecond = 40, -- how quickly the island refills
	PickupRadius = 7, -- studs
	MaxPickupsPerSecond = 25, -- server-side cap for each player

	-- Anyone who falls below this height is put back on the island.
	RescueHeight = -70,
}

return table.freeze(GameConfig)
