-- The Contractor app's letters (for contractor.luau): 95 glyphs, ASCII 32 to 126, on a 5 x 8
-- grid, as rectangles. Two characters a rectangle ("0" + x + 8 * y, then "0" + (width - 1) +
-- 8 * (height - 1)), a "!" after each glyph. They are the Drug Dealer mod's own letters
-- (drug_menu.luau), which its helper plugin draws too.
--
-- Gives back GLYPH[1..95], each glyph's rectangles as x, y, width, height one after the
-- other, and GN[1..95], how many rectangles each has. Glyph g is the character g + 31.
local FONT = "@@FONT@@"
local GLYPH, GN = table.create(95), table.create(95, 0)
do
	local p, n = 1, #FONT
	for g = 1, 95 do
		local list = {}
		while p < n and string.byte(FONT, p) ~= 33 do
			local u, v = string.byte(FONT, p) - 48, string.byte(FONT, p + 1) - 48
			list[#list + 1] = u % 8
			list[#list + 1] = u // 8
			list[#list + 1] = v % 8 + 1
			list[#list + 1] = v // 8 + 1
			p += 2
		end
		GLYPH[g], GN[g] = list, #list // 4
		p += 1
	end
end

return { GLYPH = GLYPH, GN = GN }
