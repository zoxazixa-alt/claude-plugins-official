--!strict
-- DailyConfig: login rewards and daily quests.
--
-- CoinPickups means "as many coins as this many normal coins would give this player",
-- so the rewards stay useful however strong the player becomes.
-- A new day starts at midnight UTC everywhere in the world.

export type Reward = { CoinPickups: number, Gems: number }
export type Quest = { Text: string, Kind: string, Goal: number, Reward: Reward }

local DailyConfig = {}

-- Day 1 to day 7 of a streak. After day 7 it starts again at day 1's reward.
DailyConfig.Login = {
	{ CoinPickups = 40, Gems = 1 },
	{ CoinPickups = 60, Gems = 2 },
	{ CoinPickups = 80, Gems = 3 },
	{ CoinPickups = 100, Gems = 4 },
	{ CoinPickups = 130, Gems = 5 },
	{ CoinPickups = 160, Gems = 7 },
	{ CoinPickups = 300, Gems = 15 },
} :: { Reward }

DailyConfig.QuestsPerDay = 3

-- Kind must be one of: Collect, Gems, Hatch, LevelUp, Upgrade.
DailyConfig.Quests = {
	CollectSome = { Text = "Collect 150 coins or gems", Kind = "Collect", Goal = 150, Reward = { CoinPickups = 60, Gems = 2 } },
	CollectMany = { Text = "Collect 400 coins or gems", Kind = "Collect", Goal = 400, Reward = { CoinPickups = 150, Gems = 4 } },
	FindGems = { Text = "Find 8 gems", Kind = "Gems", Goal = 8, Reward = { CoinPickups = 60, Gems = 4 } },
	HatchSome = { Text = "Hatch 5 eggs", Kind = "Hatch", Goal = 5, Reward = { CoinPickups = 60, Gems = 2 } },
	HatchMany = { Text = "Hatch 15 eggs", Kind = "Hatch", Goal = 15, Reward = { CoinPickups = 150, Gems = 4 } },
	TrainPets = { Text = "Level up pets 5 times", Kind = "LevelUp", Goal = 5, Reward = { CoinPickups = 80, Gems = 3 } },
	GetStronger = { Text = "Buy 3 upgrades", Kind = "Upgrade", Goal = 3, Reward = { CoinPickups = 80, Gems = 3 } },
} :: { [string]: Quest }

return table.freeze(DailyConfig)
