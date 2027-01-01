--!strict
-- EventConfig: limited-time events that multiply everyone's coins.
--
-- Weekly events repeat. Days are 1 = Sunday to 7 = Saturday, in UTC.
-- Special events run once, between two dates in UTC. To add one, copy the example,
-- remove the dashes in front of it and change the values.

export type Event = { Name: string, CoinMultiplier: number, Ends: number }

local DAY = 86400

local WEEKLY = {
	{ Name = "Golden Weekend", Days = { [7] = true, [1] = true }, CoinMultiplier = 1.5 },
}

local SPECIAL: { { Name: string, Starts: { [string]: number }, Ends: { [string]: number }, CoinMultiplier: number } } = {
	-- { Name = "Launch Party", Starts = { year = 2027, month = 3, day = 1, hour = 0 }, Ends = { year = 2027, month = 3, day = 8, hour = 0 }, CoinMultiplier = 2 },
}

local EventConfig = {}

-- Returns the event running at this time (seconds from os.time()), or nil.
-- A special event replaces the weekly one.
function EventConfig.Active(now: number): Event?
	for _, event in SPECIAL do
		local starts = DateTime.fromUniversalTime(event.Starts.year, event.Starts.month, event.Starts.day, event.Starts.hour).UnixTimestamp
		local ends = DateTime.fromUniversalTime(event.Ends.year, event.Ends.month, event.Ends.day, event.Ends.hour).UnixTimestamp
		if now >= starts and now < ends then
			return { Name = event.Name, CoinMultiplier = event.CoinMultiplier, Ends = ends }
		end
	end
	local function weekday(time: number): number
		return (math.floor(time / DAY) + 4) % 7 + 1 -- 1 January 1970 was a Thursday
	end
	for _, event in WEEKLY do
		if event.Days[weekday(now)] then
			local ends = (math.floor(now / DAY) + 1) * DAY
			while event.Days[weekday(ends)] and ends < now + 7 * DAY do
				ends += DAY
			end
			return { Name = event.Name, CoinMultiplier = event.CoinMultiplier, Ends = ends }
		end
	end
	return nil
end

return table.freeze(EventConfig)
