local Currency = {}

local suffixes = {
	{ value = 1e12, suffix = "t" },
	{ value = 1e9, suffix = "b" },
	{ value = 1e6, suffix = "m" },
	{ value = 1e3, suffix = "k" },
}

function Currency.format(amount)
	if amount ~= amount then return "0" end
	local sign = if amount < 0 then "-" else ""
	local value = math.abs(amount)
	if value < 1000 then
		return sign .. tostring(math.floor(value + 0.5))
	end

	for index, suffix in suffixes do
		if value < suffix.value then continue end
		local rounded = math.floor(value / suffix.value * 10 + 0.5) / 10
		if rounded >= 1000 and index > 1 then
			local nextSuffix = suffixes[index - 1]
			rounded = math.floor(value / nextSuffix.value * 10 + 0.5) / 10
			return sign .. string.gsub(string.format("%.1f", rounded), "%.0$", "") .. nextSuffix.suffix
		end
		local text = string.gsub(string.format("%.1f", rounded), "%.0$", "")
		return sign .. text .. suffix.suffix
	end

	return sign .. tostring(math.floor(value + 0.5))
end

return Currency
