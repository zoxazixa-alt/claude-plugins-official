--!strict
-- LeaderboardService: the two all-time boards on Meadow Island.
-- Scores come from every server and refresh every two minutes.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local Formulas = require(PetEmpire.Shared.Formulas)
local NumberFormat = require(PetEmpire.Shared.NumberFormat)
local DataService = require(script.Parent.DataService)
local MapService = require(script.Parent.MapService)

type Score = { Name: string, Value: number }

local REFRESH_SECONDS = 120
local ROWS = 8

local BOARDS: { { Id: string, Value: (Formulas.Profile) -> number } } = {
	{ Id = "Earned", Value = function(profile)
		return profile.Stats.Earned
	end },
	{ Id = "Rebirths", Value = function(profile)
		return profile.Rebirths
	end },
}

local LeaderboardService = {}

local names: { [number]: string } = {}
local written: { [string]: number } = {} -- avoids writing a score that hasn't changed

local function storeFor(boardId: string): any
	local prefix = if RunService:IsStudio() then "PetEmpire_Studio_Top" else "PetEmpire_Top"
	return DataStoreService:GetOrderedDataStore(prefix .. boardId .. "_v1")
end

local function nameOf(userId: number): string
	if not names[userId] then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		if not ok then
			return "Player"
		end
		names[userId] = name
	end
	return names[userId]
end

local function globalScores(board: { Id: string, Value: (Formulas.Profile) -> number }): { Score }
	local store = storeFor(board.Id)
	for player, profile in DataService.All() do
		local value = math.floor(board.Value(profile))
		local key = board.Id .. player.UserId
		if value > 0 and player.UserId > 0 and written[key] ~= value then
			local ok = pcall(store.SetAsync, store, tostring(player.UserId), value)
			if ok then
				written[key] = value
			end
		end
	end
	local scores = {}
	for _, entry in store:GetSortedAsync(false, ROWS):GetCurrentPage() do
		table.insert(scores, { Name = nameOf(tonumber(entry.key) or 0), Value = entry.value })
	end
	return scores
end

-- Used in Studio while saving is switched off: only the players in this server.
local function localScores(board: { Id: string, Value: (Formulas.Profile) -> number }): { Score }
	local scores = {}
	for player, profile in DataService.All() do
		if board.Value(profile) > 0 then
			table.insert(scores, { Name = player.Name, Value = board.Value(profile) })
		end
	end
	table.sort(scores, function(a, b)
		return a.Value > b.Value
	end)
	return scores
end

local function show(boardId: string, scores: { Score })
	local rows = MapService.LeaderboardRows(boardId)
	for index, row in rows do
		local score = scores[index];
		(row:FindFirstChild("PlayerName") :: TextLabel).Text = if score then `{index}. {score.Name}` else `{index}.`;
		(row:FindFirstChild("Score") :: TextLabel).Text = if score then NumberFormat.Short(score.Value) else ""
	end
end

function LeaderboardService.Refresh()
	for _, board in BOARDS do
		local ok, result = pcall(if DataService.IsMemoryOnly() then localScores else globalScores, board)
		if ok then
			show(board.Id, result)
		else
			warn(`[PetEmpire] Leaderboard {board.Id} didn't refresh: {result}`)
		end
	end
end

function LeaderboardService.Start()
	task.spawn(function()
		task.wait(5)
		while true do
			LeaderboardService.Refresh()
			task.wait(if DataService.IsMemoryOnly() then 10 else REFRESH_SECONDS)
		end
	end)
end

return LeaderboardService
