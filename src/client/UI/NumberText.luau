-- Números em texto para a interface.

local NumberText = {}

-- 1234567 → "1.234.567"
function NumberText.Thousands(value: number): string
	local digits = string.format("%.0f", math.abs(value))
	local grouped = digits:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
	return if value < 0 then `-{grouped}` else grouped
end

-- 10000 → "10k", 1000000 → "1M" (só para botões; arredonda para baixo)
function NumberText.Short(value: number): string
	if value >= 1e6 then
		return `{math.floor(value / 1e6)}M`
	elseif value >= 1e3 then
		return `{math.floor(value / 1e3)}k`
	end
	return tostring(value)
end

return NumberText
