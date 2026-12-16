-- contractor_buff.luau (The Contractor): the disguise on screen, drawn by the game itself (the VISE UI
-- kit's drawing layer: the game's script sprites and the game's own font, built from the install).
--
--   * The feed: when a disguise goes on, its name and perks come in at the right of the screen one
--     after another, as the game lists what you pick up, and leave after a few seconds.
--   * The buff: while you wear it, a small chip (the disguise's icon, its name, the cover left).
--
-- Icons: lib\disguise\contractor_dis_<name>.png, white glyphs (source\icons\make-icons.html).
-- Used by contractor_cover.luau: B.show(kind, name, icon, lines: text or { text, icon }), B.state(text, hot), B.off(),
-- B.draw(dt) every tick.
local ok_draw, Draw = pcall(require, "ui_kit_draw")
if not ok_draw then
	Draw = nil
end

local B = {}
B.x, B.y = nil, nil   -- the chip's top left in UI units (1080 high); nil: above the minimap

local WHITE = { 255, 255, 255, 1 }
local DIM = { 200, 204, 210, 1 }
local INK = { 8, 10, 14, 0.62 }
local INK_SOFT = { 8, 10, 14, 0.42 }
local ACCENT = { 92, 214, 140, 1 }
local HOT = { 236, 84, 72, 1 }
local WARM = { 240, 190, 70, 1 }
local TRACK = { 255, 255, 255, 0.16 }

local FEED_IN, FEED_STAGGER, FEED_STAY, FEED_OUT = 0.28, 0.16, 6.5, 0.6

local pics = {}
local function icon(name)
	if Draw == nil or name == nil then
		return nil
	end
	local p = pics[name]
	if p == nil then
		p = Draw.picture("lib/disguise/contractor_dis_" .. name .. ".png", "contractor_dis_" .. name) or false
		pics[name] = p
	end
	return p or nil
end

local feed = nil    -- { t, name, icon, lines }
local chip = nil    -- { name, icon, text, hot, t, sus (0..1, wanted), shown (drawn) }

-- A disguise went on: its feed and its chip.
function B.show(kind, name, icon_name, lines)
	feed = { t = 0, name = name, icon = icon_name, lines = lines or {} }
	chip = { kind = kind, name = name, icon = icon_name, text = "", hot = false, t = 0 }
end
-- The chip's second line: the cover left, or what became of it (`hot`: blown).
-- The suspicion meter under the chip (0..1; 0 hides it).
function B.meter(v)
	if chip ~= nil then
		chip.sus = math.clamp(tonumber(v) or 0, 0, 1)
	end
end
function B.state(text, hot)
	if chip ~= nil then
		chip.text, chip.hot = text or "", hot == true
	end
end
-- Your own clothes again.
function B.off()
	feed, chip = nil, nil
end
function B.showing()
	return chip ~= nil
end

local function ease(t)
	t = math.clamp(t, 0, 1)
	return 1 - (1 - t) ^ 3
end

-- One row of the feed, right-aligned at `right`; `a` its fade, `slide` how far it still has to come.
local function row(right, y, h, text, size, face, pic, pic_size, color, a, slide)
	local tw = Draw.text(text, 0, 0, { size = size, face = face, measure = true })
	local pad = 14
	local w = pad + (pic and (pic_size + 12) or 0) + tw + pad
	local x = right - w + slide
	Draw.set_alpha(a)
	Draw.rect(x, y, w, h, INK)
	Draw.rect(right - 3 + slide, y, 3, h, ACCENT)
	local tx = x + pad
	if pic then
		Draw.image(pic, tx, y + (h - pic_size) / 2, pic_size, pic_size, color)
		tx += pic_size + 12
	end
	Draw.text(text, tx, y + (h - size * 0.72) / 2, { size = size, face = face, color = WHITE, capline = true })
	Draw.set_alpha(1)
end

local function draw_feed(dt)
	local f = feed
	f.t += dt
	local n = #f.lines + 1
	local total = FEED_STAGGER * (n - 1) + FEED_IN + FEED_STAY + FEED_OUT
	if f.t > total then
		feed = nil
		return
	end
	local right = Draw.width() - 56
	local y = 330
	for i = 0, n - 1 do
		local t0 = i * FEED_STAGGER
		local local_t = f.t - t0
		if local_t > 0 then
			local a = ease(local_t / FEED_IN)
			local out = f.t - (total - FEED_OUT)
			if out > 0 then
				a *= 1 - math.clamp(out / FEED_OUT, 0, 1)
			end
			local slide = (1 - ease(local_t / FEED_IN)) * 70
			if i == 0 then
				row(right, y, 58, f.name, 30, "condensed", icon(f.icon), 38, WHITE, a, slide)
				y += 66
			else
				-- A line is its text, or { text, icon } (the keycard: a key instead of the plus).
				local ln = f.lines[i]
				local text = type(ln) == "table" and ln[1] or ln
				local pic = icon(type(ln) == "table" and ln[2] or "plus")
				row(right, y, 40, text, 22, "plain", pic, 16, ACCENT, a, slide)
				y += 46
			end
		end
	end
end

local function draw_chip(dt)
	local c = chip
	c.t += dt
	local x = B.x or 48
	local y = B.y or 668
	local a = ease(c.t / 0.4)
	Draw.set_alpha(a)
	local nw = Draw.text(c.name, 0, 0, { size = 20, face = "condensed", measure = true })
	local sw = c.text ~= "" and Draw.text(c.text, 0, 0, { size = 17, face = "plain", measure = true }) or 0
	local w = 14 + 34 + 12 + math.max(nw, sw) + 16
	local h = c.text ~= "" and 52 or 44
	c.shown = (c.shown or 0) + ((c.sus or 0) - (c.shown or 0)) * math.min(1, dt * 8)
	local bar = c.shown > 0.015
	if bar then
		h += 8
	end
	Draw.rect(x, y, w, h, INK_SOFT)
	Draw.rect(x, y, 3, h, c.hot and HOT or ACCENT)
	local pic = icon(c.icon)
	if pic then
		Draw.image(pic, x + 14, y + (h - 34) / 2, 34, 34, c.hot and HOT or WHITE)
	end
	local tx = x + 14 + 34 + 12
	if c.text ~= "" then
		Draw.text(c.name, tx, y + 9, { size = 20, face = "condensed", color = WHITE, capline = true })
		Draw.text(c.text, tx, y + 31, { size = 17, face = "plain", color = c.hot and HOT or DIM, capline = true })
	else
		Draw.text(c.name, tx, y + (h - 14) / 2, { size = 20, face = "condensed", color = WHITE, capline = true })
	end
	if bar then
		-- Suspicion: a thin bar along the chip's foot, warmer as it fills.
		local v = c.shown
		Draw.rect(x + 3, y + h - 5, w - 3, 5, TRACK)
		Draw.rect(x + 3, y + h - 5, (w - 3) * v, 5, v >= 0.66 and HOT or v >= 0.33 and WARM or ACCENT)
	end
	Draw.set_alpha(1)
end

-- Every tick (before anything that returns early).
-- Something more drawn in the same frame (the admin panel): function(Draw, dt), or nil.
B.overlay = nil
function B.draw(dt)
	if Draw == nil or (feed == nil and chip == nil and B.overlay == nil) then
		return
	end
	dt = math.clamp(type(dt) == "number" and dt or 1 / 30, 0, 0.25)
	local ok, why = pcall(function()
		Draw.begin_frame(dt)
		if feed ~= nil then
			draw_feed(dt)
		end
		if chip ~= nil then
			draw_chip(dt)
		end
		if B.overlay ~= nil then
			B.overlay(Draw, dt)
		end
		Draw.end_frame()
	end)
	if not ok and not B.said then
		B.said = true
		vise.log("contractor: cover: the disguise buff could not be drawn: " .. tostring(why))
	end
end

function B.available()
	return Draw ~= nil
end

return B
