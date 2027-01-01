--!strict
-- NumberFormat: turns 1234567 into "1.23M" so numbers always fit on a phone.

local SUFFIXES = { "", "K", "M", "B", "T", "Qa" }

local NumberFormat = {}

local function trim(text: string): string
	if string.find(text, ".", 1, true) then
		text = string.gsub(text, "0+$", "")
		text = string.gsub(text, "%.$", "")
	end
	return text
end

function NumberFormat.Short(value: number): string
	if value < 1000 then
		return tostring(math.floor(value))
	end
	local step = 1
	while value >= 1000 and step < #SUFFIXES do
		value /= 1000
		step += 1
	end
	-- Round down, so the game never shows more coins than the player has.
	local decimals = if value >= 100 then 0 elseif value >= 10 then 1 else 2
	local scale = 10 ^ decimals
	value = math.floor(value * scale + 1e-6) / scale
	return trim(string.format("%." .. decimals .. "f", value)) .. SUFFIXES[step]
end

-- "x2.5" style text for multipliers.
function NumberFormat.Decimal(value: number): string
	if value >= 1000 then
		return NumberFormat.Short(value)
	end
	return trim(string.format("%.2f", value))
end

-- "2d 4h", "3h 20m" or "5m".
function NumberFormat.Duration(seconds: number): string
	local minutes = math.max(1, math.ceil(seconds / 60))
	local hours = minutes // 60
	if hours >= 24 then
		return `{hours // 24}d {hours % 24}h`
	elseif hours > 0 then
		return `{hours}h {minutes % 60}m`
	end
	return `{minutes}m`
end

function NumberFormat.Percent(value: number): string
	return trim(string.format("%.2f", value)) .. "%"
end

return table.freeze(NumberFormat)
