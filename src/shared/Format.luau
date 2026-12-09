-- Formato de números: 1234 -> 1.23K
local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

function Format.number(n: number): string
	if n ~= n then
		return "0"
	end
	local negative = n < 0
	n = math.abs(n)
	local index = 1
	while n >= 1000 and index < #SUFFIXES do
		n /= 1000
		index += 1
	end
	local text
	if index == 1 then
		text = if n < 10 and n % 1 ~= 0 then string.format("%.1f", n) else tostring(math.floor(n))
	else
		text = string.format(if n < 100 then "%.2f" else "%.1f", n) .. SUFFIXES[index]
	end
	return (if negative then "-" else "") .. text
end

return Format
