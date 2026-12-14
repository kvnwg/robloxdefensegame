-- NumberFormat: turns big numbers into short strings with suffixes.
-- 1234 -> "1.23K", 5e15 -> "5Qa", 2.5e24 -> "2.5Sp"

local NumberFormat = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "De" }

local function trim(s: string): string
	if string.find(s, "%.") then
		s = string.gsub(s, "0+$", "")
		s = string.gsub(s, "%.$", "")
	end
	return s
end

-- Scientific form for numbers past the last suffix: "1.5e40".
local function scientific(n: number): string
	local exp = math.floor(math.log10(n))
	local mantissa = n / 10 ^ exp
	if mantissa >= 9.995 then
		mantissa /= 10
		exp += 1
	end
	return trim(string.format("%.2f", mantissa)) .. "e" .. exp
end

-- 3 significant digits, at most 2 decimals.
local function sig3(x: number): string
	local decimals = x < 10 and 2 or (x < 100 and 1 or 0)
	return trim(string.format("%." .. decimals .. "f", x))
end

-- Short form with suffix. Keeps 3 significant digits.
function NumberFormat.Short(n: number): string
	if n ~= n then return "NaN" end
	if n == math.huge then return "inf" end
	if n == -math.huge then return "-inf" end
	local sign = n < 0 and "-" or ""
	n = math.abs(n)
	if n < 1000 then
		if n == math.floor(n) then
			return sign .. tostring(math.floor(n))
		end
		local small = trim(string.format("%.2f", n))
		if (tonumber(small) or 0) < 1000 then
			return sign .. small
		end
		return sign .. "1K"
	end
	local tier = math.floor(math.log10(n) / 3)
	local text = tier < #SUFFIXES and sig3(n / 10 ^ (tier * 3)) or ""
	-- Rounding can turn 999.95 into "1000": move up to the next suffix.
	if tonumber(text) and tonumber(text) >= 1000 then
		tier += 1
		text = tier < #SUFFIXES and sig3(n / 10 ^ (tier * 3)) or ""
	end
	if tier >= #SUFFIXES then
		return sign .. scientific(n)
	end
	return sign .. text .. SUFFIXES[tier + 1]
end

-- Whole number with commas, for small values like Coins under 1M.
function NumberFormat.Commas(n: number): string
	local s = tostring(math.floor(math.abs(n)))
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,")))
	out = string.gsub(out, "^,", "")
	return (n < 0 and "-" or "") .. out
end

-- "1 in 2.5M". Odds below 1 are shown as "1 in 1".
-- Always whole numbers (user decision 2026-12-14: no "1 in 4.24"): under 100K with commas ("1 in 4",
-- "1 in 42,400"), then a whole number with a suffix ("1 in 424K", "1 in 12M"), past the suffixes "1 in 3e27".
function NumberFormat.Odds(n: number): string
	if n ~= n then return "1 in ?" end
	n = math.max(1, n)
	if n == math.huge then return "1 in inf" end
	if n < 1e5 then
		return "1 in " .. NumberFormat.Commas(math.floor(n + 0.5))
	end
	local tier = math.floor(math.log10(n) / 3)
	local m = math.floor(n / 10 ^ (tier * 3) + 0.5)
	if m >= 1000 then
		tier += 1
		m = math.floor(n / 10 ^ (tier * 3) + 0.5)
	end
	if tier >= #SUFFIXES then
		local e = math.floor(math.log10(n))
		local mm = math.floor(n / 10 ^ e + 0.5)
		if mm >= 10 then
			mm = 1
			e += 1
		end
		return "1 in " .. mm .. "e" .. e
	end
	return "1 in " .. m .. SUFFIXES[tier + 1]
end

-- "x1.5K" style multiplier.
function NumberFormat.Multiplier(n: number): string
	return "x" .. NumberFormat.Short(n)
end

return NumberFormat
