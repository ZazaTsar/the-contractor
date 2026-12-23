-- The Contractor app's page as one of the game's own pictures (for contractor_screen.luau): painted
-- here, given to the game (VISE's picture_rgba), then put on the phone's screen by the helper plugin
-- in one piece. Sent box by box a page takes several ticks to appear, which is seen as a flicker.
-- After editing, save contractor.luau too so it reloads with this file.
local M = {}

M.SCALE = 3           -- pixels to one of the page's dots (3: as many as the phone's screen has)
M.BOXES = 1000        -- painted a tick: VISE stops a script that does too much in one
-- Two, in turn: the one on the phone is never the one being changed.
M.NAMES = { "contractor_page_a", "contractor_page_b" }

local W, H = 230 * M.SCALE, 402 * M.SCALE
local pixels = nil                      -- the page, four bytes a pixel
local boxes, at = nil, 1                -- what is being painted, and the next number of it
local asked, lines = nil, nil           -- its number, and once the game has it, how it is drawn
local turn, bad, told = 1, false, false

-- The bands of contractor_screen.luau as boxes: x, y, w, h, r, g, b, one after the other.
function M.boxes(bands, glyph, bg)
	local s, t7, n = M.SCALE, {}, 0
	local function box(x, y, w, h, r, g, b)
		t7[n + 1], t7[n + 2], t7[n + 3], t7[n + 4] = x * s, y * s, w * s, h * s
		t7[n + 5], t7[n + 6], t7[n + 7] = r, g, b
		n += 7
	end
	box(0, 0, 230, 402, bg[1], bg[2], bg[3])
	for _, bd in bands do
		for _, o in bd.ops do
			if o[1] == 1 then
				box(o[2], o[3], o[4], o[5], o[6], o[7], o[8])
			elseif o[1] == 2 then
				local t, dx, dy = o[10], o[4] - o[2], o[5] - o[3]
				local dabs = math.max(1, math.ceil(math.max(math.abs(dx), math.abs(dy)) / t))
				for i = 0, dabs do
					box(o[2] + dx * i / dabs - t / 2, o[3] + dy * i / dabs - t / 2, t, t, o[6], o[7], o[8])
				end
			else
				local x, y, size = o[2], o[3], o[9]
				for i = 1, #o[4] do
					local gl = glyph[string.byte(o[4], i) - 31]
					if gl ~= nil then
						for j = 1, #gl, 4 do
							box(x + gl[j] * size, y + gl[j + 1] * size, gl[j + 2] * size, gl[j + 3] * size, o[5], o[6], o[7])
						end
					end
					x += 6 * size
				end
			end
		end
	end
	return t7
end

-- One box into the pixels. Its first row is filled by doubling copies, the rest copied from it.
local function fill(x, y, w, h, r, g, b)
	local x0, y0 = math.max(0, math.floor(x + 0.5)), math.max(0, math.floor(y + 0.5))
	local x1, y1 = math.min(W, math.floor(x + w + 0.5)), math.min(H, math.floor(y + h + 0.5))
	if x1 <= x0 or y1 <= y0 then
		return
	end
	local first, count, done = (y0 * W + x0) * 4, x1 - x0, 1
	buffer.writeu32(pixels, first, bit32.bor(r, bit32.lshift(g, 8), bit32.lshift(b, 16), 0xFF000000))
	while done < count do
		local n = math.min(done, count - done)
		buffer.copy(pixels, first + done * 4, pixels, first, n * 4)
		done += n
	end
	for yy = y0 + 1, y1 - 1 do
		buffer.copy(pixels, (yy * W + x0) * 4, pixels, first, count * 4)
	end
end

-- A tick's work on page number `gen`. Gives back the plugin's lines that draw it once the game has
-- it, true while it is being made, nil when it cannot be (the page is then sent box by box).
function M.page(surface, bands, gen, glyph, bg)
	local g = vise.gameui
	if bad or type(g) ~= "table" or type(g.picture_rgba) ~= "function" then
		return nil
	end
	if asked ~= gen then
		asked, lines = gen, nil
		boxes, at = M.boxes(bands, glyph, bg), 1
	end
	if lines == nil then
		pixels = pixels or buffer.create(W * H * 4)
		local b, last = boxes, math.min(#boxes, at + M.BOXES * 7 - 1)
		for i = at, last, 7 do
			fill(b[i], b[i + 1], b[i + 2], b[i + 3], b[i + 4], b[i + 5], b[i + 6])
		end
		at = last + 1
		if at <= #b then
			return true
		end
		turn = 3 - turn
		local name = M.NAMES[turn]
		local ok, key, why = pcall(g.picture_rgba, name, W, H, pixels)
		if not ok or type(key) ~= "string" then
			bad = true
			vise.log("contractor: picture: the game did not take the page (" .. tostring(ok and why or key) .. "): it is sent box by box")
			return nil
		end
		local hex = string.upper((string.gsub(key, "^0[xX]", "")))
		lines = {
			string.format("P 0 %s%s %016X 0 0 1 1", string.rep("0", 16 - #hex), hex, vise.joaat(name)),
			"R 000000FFFFFFFFFFFFFF",
			"E",
		}
		boxes = nil
		if not told then
			told = true
			vise.log("contractor: picture: the page is one picture (" .. key .. ")")
		end
	end
	return { "B " .. surface .. " 0 -1 -1 1", lines[1], lines[2], lines[3] }
end

return M