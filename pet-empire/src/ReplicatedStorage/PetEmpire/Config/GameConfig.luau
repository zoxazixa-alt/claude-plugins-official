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
	IdleCoinCount = 25, -- pickups on an island nobody is visiting
	BaseCoinCount = 70, -- pickups on an island once somebody is there
	CoinsPerPlayer = 12, -- extra pickups for each player on the island
	MaxCoinCount = 300, -- for each island
	CoinSpawnPerSecond = 40, -- how quickly an island refills
	PickupRadius = 7, -- studs
	MaxPickupsPerSecond = 25, -- server-side cap for each player

	-- Rebirth: start coins and Coin Power again for a permanent coin bonus.
	RebirthBaseCost = 1e6,
	RebirthCostGrowth = 2.5,
	RebirthBonus = 0.5, -- +50% coins for each rebirth, forever
	RebirthGems = 15,

	-- Playing with friends.
	FriendBonus = 0.1, -- +10% coins for each friend in the same server
	MaxFriendBonus = 0.5,

	-- Anyone who falls below this height is put back on their island.
	RescueHeight = -70,
}

return table.freeze(GameConfig)
