-- The Contractor's mansion levels (scripts\contractor.luau, files of kind "mansion" in
-- contractor_files.luau), driven from lib\contractor_yacht.luau's tick.
--
-- "A message to the cartel": a cartel boss at home in his mansion in the city. The boss in his
-- office (the roofed spot nearest the file's middle) with his bodyguards, armed cartel guards
-- posted round the grounds, a pool party of guests in swimwear, and his Bengal tiger loose in the
-- house. The job is the boss AND the tiger: you are paid only once both are dead and you are
-- clear. In a guard's clothes the whole house takes you for one of theirs (contractor_cover.luau's
-- guard role and lib\contractor_roles.luau's colleagues); the tiger is not fooled up close.
--
-- How the house is read (vise.log, "contractor: mansion:" lines, says how each step went):
--  1. from close by, the ground round the file's middle is felt point by point with the game's
--     ray test: the floor level there, whether a roof is over it (inside the house), and the low
--     ground of a pool;
--  2. which of the readings under a roof you can walk to from the grounds: from each reading in the
--     open, step by step to its neighbours, with two rays (waist and knee) that a wall or a window
--     stops and a door does not (doors open; only the map is asked). The boss, his bodyguards and
--     the tiger are only ever put where there is a way in. That does not catch a house whose doors
--     the game has locked: the second house saved was locked after the game's own robbery there
--     (16 Dec), with the tiger shut in, which is why the file is at the first one;
--  3. each person's spot is checked for walls round it before they are put there;
--  4. the people are made: bodyguards and guards first, then the boss, the tiger, the party.
-- If the house cannot be read, the contract is void with no penalty.
-- After editing, save contractor.luau too so it reloads with this file.
local C = {
	read_at = 170,      -- metres from the house it is read and the people made (its shape must be loaded)
	reach = 34,         -- metres round the middle that are read,
	step = 2.0,         -- metres between readings,
	per_tick = 24,      -- readings at a time,
	every = 0.1,        -- this many seconds apart (each reading asks the game for two rays)
	chest = 0.6,        -- a reading starts this far above the middle's height (yours, saved there:
	                    -- a person's middle is about 1.2 m above their feet),
	below = 4.5,        -- and looks this far below it for the floor
	level = 0.7,        -- outside: the grounds' level is within this much of the middle's floor,
	level_in = 1.6,     -- inside (under a roof): within this much (a house's floor is often up a few steps)
	inside_min = 6,     -- the boss needs at least this many readings inside the house; fewer, and the
	                    -- house is read again (the last try puts him wherever there is room)
	roof = 14,          -- something within this height over a reading: a roof (inside)
	pool = 0.9,         -- outside, ground this far below the floor: a pool (or a sunken garden)
	stair = 1.2,        -- two readings side by side this far apart in height at most: a way between them
	walls = 1,          -- what stops that way: the game's map only (walls, windows), not doors or furniture
	room = 0.6,         -- metres clear of walls round each person's spot (four rays at waist height)
	spacing = 1.6,      -- metres at least between people
	min_points = 40,    -- fewer readings at the house's level than this: read again
	tries = 4,          -- at most this many times, every
	again = 3,          -- this many seconds
	drop = 1.0,         -- people are made this far above the floor
	stay = 600000,      -- milliseconds people stand about
	tiger_near = 9,     -- metres the tiger goes for you from, whatever you wear,
	tiger_loud = 30,    -- and once the house is loud, from this far
	brief_after = 6,    -- seconds after the contract is taken it is described
	-- Cash lying about (once a cash model is known: cash_model nil = none).
	cash_model = nil,
	cash = { 2000, 6000 },   -- dollars a stack is worth, between these
	grab = 1.4,         -- metres from a stack it is picked up from
}

-- The boss's Bengal tiger (crm_tiger_bengal_m_00; the game has no lion).
local TIGER = "0xE7F7F58DC54686D9"
-- The pool party: the guests in swimwear (the yacht party's), most of them women.
local GUESTS = {
	f = { "0xB54CFC21ABEA6939", "0x8818463C6FCC6F56", "0xCC485E52964117DD", "0xF445696978A971D6", "0xBF0D36F6D7DFAC0E",
		"0x76E2FF92F25766E0" },
	-- Hip-Hop Beach Party, Sugardaddy Swim, Young Local Beachgoer Sexy, Yacht Club, Young Resort Tourist Swim, Boatyard
	m = { "0x005EECF9D1881384", "0x5DC67E7F9021223B", "0x885AFD55813398D7", "0xA2EFDCFD54060A34" },
}

local N = vise.native.call
local CREW = require("contractor_crew")
local TAG = "contractor: mansion: "
local M = { C = C }

local function log(text)
	vise.log(TAG .. text)
end
local function flat(x1, y1, x2, y2)
	return math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2)
end
local function heading(dx, dy)
	return (math.deg(math.atan2(-dx, dy)) + 360) % 360
end

-- Where the work is: the file's own spot (saved standing in the house, with the admin panel).
function M.at(c)
	if c.kind ~= "mansion" or c.at == nil then
		return nil
	end
	return c.at[1], c.at[2], c.at[3]
end

-- ---- The game's ray test (layouts as lib\contractor_yacht.luau's, read from the game's code) ----
local ZERO = string.rep("\0", 16)
local rb_hit, rb_at, rb_n, rb_e = buffer.create(8), buffer.create(32), buffer.create(32), buffer.create(32)
-- From one point to another: the height hit, false for nothing hit, nil if the test failed.
local function ray(x1, y1, z1, x2, y2, z2, mask)
	local ok, id = pcall(N, "SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,u32,h,u32->i32",
		x1, y1, z1, x2, y2, z2, mask or 0xFFFFFFFF, ZERO, 0)
	if not ok or type(id) ~= "number" or id == 0 then
		return nil
	end
	buffer.writei32(rb_hit, 0, 0)
	local ok2, st = pcall(N, "SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", id, rb_hit, rb_at, rb_n, rb_e, false)
	if not ok2 or st ~= 2 then
		return nil
	end
	if buffer.readi32(rb_hit, 0) == 0 then
		return false
	end
	return buffer.readf32(rb_at, 8)
end
M.ray = ray   -- (the offline tests put a house of their own here)
local function put(h, x, y, z)
	pcall(N, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, x, y, z, false, false, false, 0.0)
end
local function face(h, hd)
	pcall(N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", h, hd)
end

-- ---- 1. Reading the house -------------------------------------------------------------------
local function new_read(s)
	s.cells, s.k, s.pts, s.at_tick = {}, 1, {}, 0
	local r = C.reach
	for dx = -r, r, C.step do
		for dy = -r, r, C.step do
			if dx * dx + dy * dy <= r * r then
				table.insert(s.cells, { s.x + dx, s.y + dy })
			end
		end
	end
	-- Nearest the middle first: the floor there is the house's level.
	table.sort(s.cells, function(a, b)
		return (a[1] - s.x) ^ 2 + (a[2] - s.y) ^ 2 < (b[1] - s.x) ^ 2 + (b[2] - s.y) ^ 2
	end)
	s.floor = nil
end
-- A slice of readings; true once the whole house is read.
local function read(s, clock)
	if clock < s.at_tick then
		return false
	end
	s.at_tick = clock + C.every
	local top = s.z + C.chest
	for _ = 1, C.per_tick do
		local cell = s.cells[s.k]
		if cell == nil then
			return true
		end
		s.k += 1
		local x, y = cell[1], cell[2]
		local f = M.ray(x, y, top, x, y, s.z - C.below)
		if type(f) == "number" then
			s.floor = s.floor or f
			local up = M.ray(x, y, f + 1.0, x, y, f + C.roof)
			local roofed = type(up) == "number"
			if math.abs(f - s.floor) <= (roofed and C.level_in or C.level) then
				table.insert(s.pts, { x = x, y = y, z = f, inside = roofed })
			elseif not roofed and f < s.floor - C.pool then
				table.insert(s.pts, { x = x, y = y, z = f, pool = true })
			end
		end
	end
	return s.k > #s.cells
end
-- Which readings can be walked to from the grounds. Every reading in the open can; from those,
-- outwards: a neighbour is reached when nothing is between the two at waist and at knee height.
local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local function new_walk(s)
	s.grid, s.queue, s.qk = {}, {}, 1
	s.key = function(x, y)
		return math.floor((x - s.x) / C.step + 0.5) .. ":" .. math.floor((y - s.y) / C.step + 0.5)
	end
	for _, p in s.pts do
		if not p.pool then
			s.grid[s.key(p.x, p.y)] = p
			if not p.inside then
				p.walk = true
				table.insert(s.queue, p)
			end
		end
	end
end
-- A slice of it; true once done.
local function walk(s, clock)
	if clock < s.at_tick then
		return false
	end
	s.at_tick = clock + C.every
	local n = 0
	while n < C.per_tick do
		local a = s.queue[s.qk]
		if a == nil then
			return true
		end
		a.side = (a.side or 0) + 1
		local d = SIDES[a.side]
		if d == nil then
			s.qk += 1
		else
			local b = s.grid[s.key(a.x + d[1] * C.step, a.y + d[2] * C.step)]
			if b ~= nil and not b.walk and math.abs(b.z - a.z) <= C.stair then
				n += 1
				if M.ray(a.x, a.y, a.z + 1.0, b.x, b.y, b.z + 1.0, C.walls) == false
					and M.ray(a.x, a.y, a.z + 0.45, b.x, b.y, b.z + 0.45, C.walls) == false then
					b.walk = true
					table.insert(s.queue, b)
				end
			end
		end
	end
	return false
end
-- Room to stand: nothing within C.room of the spot at waist height, any way round.
local function room(p)
	local z = p.z + 1.0
	for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		local hit = M.ray(p.x, p.y, z, p.x + d[1] * C.room, p.y + d[2] * C.room, z)
		if hit ~= false then
			return false
		end
	end
	return true
end
-- One person is placed a frame (placing everyone in one frame was far too much work for it): the
-- spot nearest the score's best with room round it, kept C.spacing from everyone placed.
local function pick(s, list, score)
	for _ = 1, 6 do
		local best, bs = nil, math.huge
		for _, p in list do
			if not s.used[p] and not p.pool then
				local v = score(p)
				if v < bs then
					local ok = true
					for _, q in s.placed do
						if (p.x - q.x) ^ 2 + (p.y - q.y) ^ 2 < C.spacing ^ 2 and math.abs(p.z - q.z) < 1.5 then
							ok = false
							break
						end
					end
					if ok then
						best, bs = p, v
					end
				end
			end
		end
		if best == nil then
			return nil
		end
		s.used[best] = true
		if room(best) then
			table.insert(s.placed, best)
			return best
		end
	end
	return nil
end

-- ---- 2./3. The people -------------------------------------------------------------------------
-- The plan's steps, each placing one person (s.steps, run one a frame by M.tick); false if the
-- house read as too little to use.
local function plan_party(s, job, player)
	local c = job.c
	-- inside: under a roof and walked to from the grounds; shut: under a roof behind walls or doors
	-- (nobody is put there); open: everywhere you can walk to.
	local inside, outside, pool, open, shut = {}, {}, {}, {}, 0
	for _, p in s.pts do
		if p.pool then
			table.insert(pool, p)
		elseif not p.inside then
			table.insert(outside, p)
			table.insert(open, p)
		elseif p.walk then
			table.insert(inside, p)
			table.insert(open, p)
		else
			shut += 1
		end
	end
	if #inside + shut + #outside < C.min_points then
		return false
	end
	if #inside + shut < C.inside_min and s.tries + 1 < C.tries then
		log(string.format("only %d readings inside the house: read again", #inside + shut))
		return false
	end
	log(string.format("under a roof: %d readings with a way in, %d walled in%s", #inside, shut,
		#inside < C.inside_min and ": the boss is out on the grounds" or ""))
	local okm, male = pcall(N, "PED::IS_PED_MALE", "h->b", player)
	local lucia = okm and not CREW.yes(male)
	local team = CREW.GUARDS[c.detail or "cartel"] or CREW.GUARDS.security
	local armour = math.min(100, c.armour or 0)
	s.used, s.placed, s.plan, s.steps = {}, {}, {}, {}
	s.counts = { inside = #inside, outside = #outside, pool = #pool }
	local function add(role, model, p, hd, ready)
		table.insert(s.plan, { role = role, model = model, p = p, hd = hd % 360, ready = ready, n = #s.plan })
	end
	local function armed(h)
		CREW.arm(h)
		if armour > 0 then
			CREW.armour(h, armour)
		end
	end
	local function step(f)
		table.insert(s.steps, f)
	end
	local where = #inside >= C.inside_min and inside or open
	-- The boss: inside, in the middle of the house (the file's office spot, if it has one).
	local ox, oy = s.x, s.y
	if c.office then
		ox, oy = c.office[1], c.office[2]
	elseif #inside >= C.inside_min then
		ox, oy = 0, 0
		for _, p in inside do
			ox += p.x / #inside
			oy += p.y / #inside
		end
	end
	step(function()
		local boss = pick(s, where, function(p)
			return flat(p.x, p.y, ox, oy)
		end)
		if boss == nil then
			return false
		end
		s.boss = boss
		job.x, job.y, job.z = boss.x, boss.y, boss.z
		add("mark", c.mark or (CREW.MARKS[c.look or "cartel"] or CREW.MARKS.cartel)[1], boss, math.random(0, 359))
	end)
	for n = 1, c.guards or 0 do
		step(function()
			local b = s.boss
			local p = pick(s, where, function(q)
				return math.abs(flat(q.x, q.y, b.x, b.y) - 2.2) + math.abs(q.z - b.z) * 4
			end)
			if p then
				add("guard", CREW.pick(team, n), p, heading(p.x - b.x, p.y - b.y), armed)
			end
		end)
	end
	-- The tiger, loose in the house a few rooms from the boss. It is always there: with no room in
	-- the house, anywhere on the grounds; with no room anywhere, on a spot without the wall check.
	step(function()
		local b = s.boss
		local function near(q)
			return math.abs(flat(q.x, q.y, b.x, b.y) - 8)
		end
		local cat = pick(s, where, near) or pick(s, open, near)
		if cat == nil then
			local best = math.huge
			for _, q in open do
				if not q.pool and not s.used[q] and near(q) < best then
					cat, best = q, near(q)
				end
			end
		end
		if cat then
			s.has_cat = true
			add("tiger", TIGER, cat, math.random(0, 359))
		end
	end)
	-- Guards posted round the grounds, far from the boss and from each other.
	local posts = c.posts or 0
	for n = 1, posts do
		step(function()
			local b = s.boss
			local list = (#outside >= 4 and n % 3 ~= 0) and outside or open
			local p = pick(s, list, function(q)
				local m = flat(q.x, q.y, b.x, b.y)
				for _, o in s.placed do
					m = math.min(m, flat(q.x, q.y, o.x, o.y) * 1.5)
				end
				return -m
			end)
			if p then
				local women = lucia and n == posts and CREW.WOMEN[c.detail or "cartel"]
				add("post", women and CREW.pick(women) or CREW.pick(team, n + 3), p, heading(p.x - s.x, p.y - s.y), armed)
			end
		end)
	end
	-- The pool party: round the pool if there is one, else on the grounds' open middle.
	local px, py = nil, nil
	if #pool >= 2 then
		px, py = 0, 0
		for _, p in pool do
			px += p.x / #pool
			py += p.y / #pool
		end
	elseif #outside > 0 then
		local q = outside[math.ceil(#outside / 2)]
		px, py = q.x, q.y
	else
		px, py = s.x, s.y   -- (no grounds read: round the middle; the party always happens)
	end
	s.guests = 0
	if px ~= nil then
		for n = 1, c.guests or 0 do
			step(function()
				local p = pick(s, #outside > 0 and outside or open, function(q)
					return math.abs(flat(q.x, q.y, px, py) - 4) + math.random() * 2
				end)
				if p then
					-- Most of them women; some men, so Jason has swimwear to take too.
					local men = (n % 4 == 0) ~= lucia and n > 1
					add("guest", CREW.pick(men and GUESTS.m or GUESTS.f, n), p, heading(px - p.x, py - p.y))
					s.guests += 1
				end
			end)
		end
	end
	return true
end

-- Everyone planned: they are made (bodyguards and guards first, so the detail is all there when the
-- main script finds the boss).
local function make_party(s, job)
	local c, sq = job.c, s.sq
	local ORDER = { guard = 1, post = 2, mark = 3, tiger = 4, guest = 5 }
	table.sort(s.plan, function(a, q)
		if ORDER[a.role] ~= ORDER[q.role] then
			return ORDER[a.role] < ORDER[q.role]
		end
		return a.n < q.n
	end)
	for _, q in s.plan do
		local e = sq:add("ped", q.role, q.model, q.p.x, q.p.y, q.p.z + C.drop, q.hd, function(h)
			if q.role ~= "tiger" then
				CREW.hold(h)
				CREW.stand(h, C.stay)
			else
				CREW.wander(h)
			end
			face(h, q.hd)
			if q.ready then
				q.ready(h)
			end
		end)
		e.home, e.p, e.face = true, q.p, q.hd
	end
	local r = 0
	for _, p in s.pts do
		r = math.max(r, flat(p.x, p.y, s.x, s.y))
	end
	s.zone = { x = s.x, y = s.y, z = s.floor or s.z, r = r + 3 }
	local k, n = s.counts, { guard = 0, post = 0 }
	for _, q in s.plan do
		n[q.role] = (n[q.role] or 0) + 1
	end
	log(string.format("the house: %d readings inside, %d outside, %d of a pool; the boss (%s), %d bodyguards, %d guards, %s, %d guests",
		k.inside, k.outside, k.pool, (s.boss and s.boss.inside) and "inside" or "NOT inside", n.guard, n.post, s.has_cat and "the tiger" or "NO tiger (no room)", s.guests))
	s.plan, s.steps, s.used, s.placed = nil, nil, nil, nil
end

-- ---- While the house is on ----------------------------------------------------------------------
local function hexes(list)
	local out = {}
	for _, h in list do
		table.insert(out, CREW.hex(h))
	end
	return out
end

local function go_loud(s, job, player, why)
	job.loud, job.alarm = true, true
	log("loud: " .. why)
	for _, e in s.sq.list do
		if e.st == "have" and CREW.exists(e.h) and not CREW.dead(e.h) then
			if e.role == "post" or e.role == "guard" then
				CREW.attack(e.h, player)
			elseif e.role == "guest" then
				CREW.flee(e.h, player)
			end
		end
	end
end

-- The tiger: goes for you up close (and from further once the house is loud); its death is half
-- the job (job.hold keeps the main script from paying until it is dead).
local function tiger(s, job, player)
	local e = s.cat
	if e == nil then
		for _, q in s.sq.list do
			if q.role == "tiger" then
				e = q
				s.cat = q
			end
		end
		if e == nil then
			return
		end
	end
	if e.st == "failed" then
		if not s.no_cat then
			s.no_cat = true
			job.hold = nil
			log("the tiger never came: the boss alone is the job")
		end
		return
	end
	if e.st ~= "have" or e.h == nil then
		job.hold = "Kill the boss's tiger"
		return
	end
	if CREW.dead(e.h) or not CREW.exists(e.h) then
		if job.hold ~= nil then
			job.hold = nil
			log("the tiger is dead")
			if s.sms then
				s.sms("The cat's down. That's the message delivered.", 6)
			end
		end
		return
	end
	job.hold = "Kill the boss's tiger"
	local x, y = CREW.pos(e.h)
	local mx, my = CREW.pos(player)
	if x and mx then
		local d = flat(x, y, mx, my)
		if not e.hunting and (d <= C.tiger_near or (job.loud and d <= C.tiger_loud)) then
			e.hunting = true
			CREW.attack(e.h, player)
			log(string.format("the tiger goes for you (%.0f m)", d))
		end
	end
end

-- Cash lying about: stacks put out once (C.cash_model), picked up by walking over them.
local function cash(s, job, player)
	if C.cash_model == nil or s.cash_done or s.pts == nil then
		return
	end
	s.cash_done = true
	-- (placed and picked up here once a cash model is known)
end

function M.tick(job, player, clock, sms, wanted, here_x, here_y)
	local c = job.c
	if c.kind ~= "mansion" then
		return nil
	end
	local s = job.house
	if s == nil then
		s = { c = c, x = c.at[1], y = c.at[2], z = c.at[3], state = "wait", started = clock, tries = 0 }
		job.house = s
		job.hold = "Kill the boss's tiger"
	end
	s.sms = sms
	local d = flat(s.x, s.y, here_x, here_y)
	if s.sq == nil or s.sq:came("mark") ~= true then
		job.setup_at, job.look_stop = clock, clock + 75
	end
	if not s.said and clock - s.started >= C.brief_after then
		s.said = true
		sms(string.format("Kill %s and his tiger. His guards' clothes make you family.", job.who or "the boss"), 8)
	end
	if not CREW.available() then
		if d <= C.read_at then
			return "This job needs the game to make people (VISE 0.5.0 spawning). Contract void, no penalty."
		end
		return nil
	end
	if s.state == "wait" then
		if d > C.read_at then
			return nil
		end
		s.state, s.sq = "read", CREW.squad(false)
		job.squad = s.sq   -- the main script leaves the boss where we put him
		new_read(s)
		log(string.format("reading the house (%.0f m from you)", d))
	end
	if s.state == "read" then
		if read(s, clock) then
			s.state = "walk"
			new_walk(s)
		end
		return nil
	end
	if s.state == "walk" then
		if walk(s, clock) then
			s.grid, s.queue, s.key = nil, nil, nil
			s.state = plan_party(s, job, player) and "place" or "short"
		end
		return nil
	end
	if s.state == "place" then
		local f = table.remove(s.steps, 1)
		if f ~= nil then
			if f() == false then
				log("no spot for the boss in the house")
				s.state = "short"
			end
			return nil
		end
		make_party(s, job)
		s.state = "on"
		return nil
	end
	if s.state == "short" then
		s.tries += 1
		log(string.format("the house read as %d readings: too few (try %d of %d)", #s.pts, s.tries, C.tries))
		if s.tries >= C.tries then
			return "The boss never showed. Contract void, the file stays open, no penalty."
		end
		s.state, s.again = "rest", clock + C.again
		return nil
	end
	if s.state == "rest" then
		if clock >= s.again then
			s.state = "read"
			new_read(s)
		end
		return nil
	end
	-- The house is on: the detail knows its posts and the guests; the tiger; going loud.
	local sq, dt = s.sq, job.detail
	if dt ~= nil then
		dt.zone = s.zone
		dt.posts = dt.posts or {}
		dt.land = true   -- (a house: a whistle or a coin can draw a guard off his post)
		local grew = false
		for _, e in sq.list do
			if (e.role == "post" or e.role == "guard") and e.st == "have" and CREW.exists(e.h) and not dt.posts[e.h] then
				dt.posts[e.h] = { e.p.x, e.p.y, e.p.z, stay = true, hd = e.face }
				local i = table.find(dt.guards, e.h)
				if i == nil then
					table.insert(dt.guards, e.h)
					i = #dt.guards
				end
				dt:follow(i)
				grew = true
			end
		end
		if grew then
			pcall(vise.events.emit, "contractor_crew", hexes(dt.guards))
		end
		local bg = sq:all("guard")
		if dt.lead == nil and #bg >= 2 then
			dt.lead = bg[1]
		end
		if job.mine ~= nil and job.mine ~= s.stood and not job.loud then
			s.stood = job.mine
			CREW.stand(job.mine, C.stay)
		end
	end
	local guests = sq:all("guest")
	if #guests ~= (s.guests_told or 0) then
		s.guests_told = #guests
		pcall(vise.events.emit, "contractor_guests", hexes(guests))
	end
	if not job.loud then
		if dt ~= nil and dt.state == "hostile" then
			go_loud(s, job, player, dt.why or "the guards drew")
		elseif wanted() > 0 and s.zone and CREW.aboard(s.zone, player) then
			go_loud(s, job, player, "the police were called while you were in the house")
		end
	end
	tiger(s, job, player)
	cash(s, job, player)
	return nil
end

return M
