-- Contractor: disguises taken from a body (VISE Luau script, GTA VI 1.0.2.1, for VODKA; goes with
-- contractor.luau). Stand over someone you have knocked out or killed and take their clothes: you
-- wear them, the police lose your description (every star comes off), and for a few minutes a
-- quiet file's mark does not make you. One body gives one disguise. The cover is blown by a new
-- wanted level (a crime seen in the new clothes), or by a bodyguard detail seeing through it and
-- drawing on you: then the police have your new clothes and the stars you had come back.
--
-- The rule: you can only wear the clothes of your own sex, as in Hitman: women's for Lucia, men's
-- for Jason. The game lists what a body has on, garment by garment (kit, colour variant and
-- category: T-shirt, trousers, shoes...), the same pieces it makes the leads' looks of, and the
-- plugin contractor-dress.asi (version 6) puts those very garments on you over your own body, head
-- and hair, the way the game's wardrobe does. Clothes are cut for one body, so nothing is guessed:
-- a body of the other sex, or one whose clothes are all one piece (nothing listed), has no prompt
-- and gives nothing; the first time you stand over one, a tip says why.
-- A floating TAKE DISGUISE prompt shows over a body you can take clothes from; press its button,
-- or hold the key. Hold the key with nobody down near you to get your own clothes back. The key
-- and buttons below are the defaults: the Contractor app's CONTROLS page sets them in the game.
--
-- Edit CONFIG and save: the file reloads while the game runs.
local CONFIG = {
	enabled = true,
	key = 0x42,            -- Windows key code held over the body: B (K is "look down" on
	                       -- VODKA's keyboard). 0 = none
	pad = { 0xD1, 0xD2 },  -- controller buttons held together, as drug-inv.asi reads them: both
	                       -- sticks pressed in (0xCB to 0xCE the D-pad, 0xC3 A/Cross). {} = none
	hold = 0.7,            -- seconds it is held
	reach = 3.5,           -- metres from the body: the prompt shows from here, before the game's
	                       -- own OPEN (loot) one, which needs you closer
	prompt_height = 0.9,   -- metres above the body the prompt floats (OPEN sits on the body)
	prompt = true,         -- the game's floating button prompt over a body in reach
	tap = { 0xC6 },        -- one press over the body takes the clothes, as drug-inv.asi reads it: Y /
	                       -- Triangle, the floating prompt's button. On any other the prompt is left
	                       -- off (it can only show Y) and a tip names the button instead. {} = none
	tap_key = 0,           -- the same press on the keyboard (0 = none)
	back_hold = 2.0,       -- seconds the key is held with nobody down near you: your own clothes
	                       -- back (0 = never)
	seconds = 180,         -- how long the cover of a disguise lasts
	stars_off = 5,         -- wanted stars a disguise takes off (5: all of them)
	keep_last = false,     -- true: never the last one (the police still search the area)
	stars_back = true,     -- a blown cover brings back the stars you had when it began
	cooldown = 75,         -- seconds after a disguise goes on before you can take another
	debug = true,
}

local TAG = "contractor: cover: "
if not vise.native.available() then
	vise.log(TAG .. "natives unavailable; idle")
	return
end
local N = vise.native.call
local G = type(vise.gameui) == "table" and vise.gameui or nil

-- The game's garment categories (the category of a kit a ped wears) that have a name, and the
-- names in words.
local CAT = {
	[0xB8F8D0AE] = "bandanas", [0x96B79275] = "bodice", [0x777EC6EF] = "boots", [0xE42FA6F7] = "bracelets",
	[0xA997270C] = "bras", [0xE067789F] = "dress", [0xAC641C9A] = "gilets", [0xEABE0032] = "gloves",
	[0x9925C067] = "hats", [0x70D4BE6A] = "hoodies", [0xB82D0DBA] = "jackets", [0x7505EF42] = "masks",
	[0x284F1925] = "necklaces", [0x1D4C528A] = "pants", [0xD49A5421] = "shades", [0x1B3E549C] = "shirts",
	[0xD7C6BADD] = "shoes", [0x917311A8] = "shorts", [0xA0E3AB7F] = "skirts", [0x7B420F92] = "socks",
	[0x690FFEE0] = "sweatshirts", [0x1FA32872] = "swimsuit", [0x3F50F104] = "tanktops", [0xB7174333] = "tshirts",
	[0x485EE834] = "vests",
}
local WORD = {
	jackets = "jacket", tshirts = "T-shirt", shirts = "shirt", tanktops = "tank top", sweatshirts = "sweatshirt",
	hoodies = "hoodie", bodice = "corset top", vests = "vest", gilets = "gilet", bras = "bra top",
	dress = "dress", swimsuit = "swimsuit", pants = "trousers", shorts = "shorts", skirts = "skirt",
	shoes = "shoes", boots = "boots", hats = "hat", shades = "shades", necklaces = "necklace",
	bracelets = "bracelet", bandanas = "bandana", gloves = "gloves", masks = "mask", socks = "socks",
}

local clock, scan_at = 0, 0
local player, px, py, pz = nil, 0, 0, 0
local people, order = {}, {}    -- everyone seen near you: handle -> { used, female, pieces }, oldest first
local taken = {}                -- bodies already used for a disguise (kept when `people` forgets them)
local late = nil                -- a change the plugin did not answer in time (its answer may still come)
local grace = 0                 -- until then, stars the game puts back after a disguise are cleared again
local body, told = nil, nil     -- the body in reach you can take clothes from, and the one the hint was for
local held = 0
local cover, stars_then = 0, 0  -- when the cover ends, and the stars left you when it began
local stars_had = 0             -- the stars you had before the disguise
local tip = nil
local change = nil              -- a change of clothes under way
-- The contract's bodyguards (contractor.luau says who they are): their clothes make you one of them.
local GUARD = {}
local GUEST = {}                -- a yacht party's guests (from the main script), as GUARD

-- A handle as text for the event bus (handles are 16 raw bytes), and back.
local function hex(h)
	return (string.gsub(h, ".", function(c)
		return string.format("%02x", string.byte(c))
	end))
end
pcall(vise.events.on, "contractor_guests", function(list)
	GUEST = {}
	if type(list) == "table" then
		for _, x in list do
			if type(x) == "string" then
				GUEST[x] = true
			end
		end
	end
end)
-- An inside man with a spare uniform (lib\contractor_kit.luau): his clothes can be taken while he stands.
local STASH = {}
pcall(vise.events.on, "contractor_stash", function(list)
	STASH = {}
	if type(list) == "table" then
		for _, x in list do
			if type(x) == "string" then
				STASH[x] = true
			end
		end
	end
end)
pcall(vise.events.on, "contractor_crew", function(list)
	GUARD = {}
	if type(list) == "table" then
		for _, x in list do
			if type(x) == "string" then
				GUARD[x] = true
			end
		end
	end
end)

-- The key and buttons: CONFIG's, or what the app's CONTROLS page set (contractor.luau says, and
-- it is kept here for the next load).
local KEYS = nil
do
	local ok, lib = pcall(require, "contractor_keys")
	KEYS = ok and type(lib) == "table" and lib or nil
end
local bind = { key = { CONFIG.key }, pad = CONFIG.pad, tap_pad = CONFIG.tap, tap_key = { CONFIG.tap_key } }
local function use_keys(t)
	if KEYS == nil then
		return
	end
	t = type(t) == "table" and t or {}
	bind.key = KEYS.parse(t.dis_key ~= nil and t.dis_key or { CONFIG.key })
	bind.pad = KEYS.parse(t.dis_pad ~= nil and t.dis_pad or CONFIG.pad)
	bind.tap_pad = KEYS.parse(t.tap_pad ~= nil and t.tap_pad or CONFIG.tap)
	bind.tap_key = KEYS.parse(t.tap_key ~= nil and t.tap_key or { CONFIG.tap_key })
end
-- The game's floating prompt is used while the tap button is Y, the one it shows.
local function world_prompt()
	return KEYS == nil or (#bind.tap_pad == 1 and bind.tap_pad[1] == 0xC6)
end
local tapped = false
do
	local ok, kept = pcall(vise.storage.get, "keys")
	use_keys(ok and kept or nil)
end
pcall(vise.events.on, "contractor_keys", function(t)
	use_keys(t)
	pcall(vise.storage.set, "keys", type(t) == "table" and t or {})
end)
local asked = false
-- "B (or LS + RS on the controller)", as the key and buttons are now.
local function how()
	local k = KEYS and KEYS.name(bind.key)
	local p = KEYS and KEYS.name(bind.pad)
	if KEYS == nil then
		return "B (or both sticks pressed in)"
	end
	return (k or p or "the key") .. ((k and p) and (" (or " .. p .. " on the controller)") or "")
end
-- "Press X, or hold B ..." when a tap button is set.
local function tap_words()
	local t = {}
	for _, l in { bind.tap_pad, bind.tap_key } do
		local n = KEYS and KEYS.name(l)
		if n ~= nil then
			t[#t + 1] = n
		end
	end
	return #t > 0 and ("Press " .. table.concat(t, " or ") .. ", or hold ") or "Hold "
end

local held_back = 0             -- how long the key is held with nobody down near you
local body_why = nil            -- why the body in reach gives nothing you can wear (nil: it does)
local refused_on, refused_until = nil, 0   -- the last body you were told no about, and till when
local next_change = 0           -- when another disguise can be taken (CONFIG.cooldown)
local prompt, prompt_on = nil, nil  -- the floating prompt, and the body it is on
local prompt_failed = nil
local Prompt = nil
do
	local ok, lib = pcall(require, "prompt_helpers")
	Prompt = ok and type(lib) == "table" and lib or nil
end
-- contractor-dress.asi's block (see that plugin): found by its mark at one of four addresses.
local DRESS_SPOTS = { 0x5D0000000000, 0x4D0000000000, 0x3D0000000000, 0x2D0000000000 }
local dress_at = nil
local ask_id = math.random(1, 1000000)

local function log(text)
	vise.log(string.sub(TAG .. text, 1, 250))
end
local function yes(v)
	return v == true or (type(v) == "number" and v ~= 0)
end
local function ask(name, sig, ...)
	local ok, v = pcall(N, name, sig, ...)
	return ok and yes(v)
end
local say
-- The cover is blown: the police have the new clothes, and the stars you had come back.
local function blow(why)
	if cover <= 0 then
		return
	end
	cover = 0
	pcall(vise.events.emit, "contractor_cover", 0)
	local now = 0
	local ok, n = pcall(N, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", player)
	if ok and type(n) == "number" then
		now = n
	end
	if CONFIG.stars_back and stars_had > now then
		pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", player, stars_had)
		say(string.format("Your cover is blown: %s. The police have your new clothes: %d %s back.", why, stars_had,
			stars_had == 1 and "star" or "stars"), 7)
	else
		say("Your cover is blown: " .. why .. ".", 6)
	end
	log("cover blown: " .. why)
end
-- The police called to a hit (the main script's heat on the kill): the hit's own response, not
-- someone seeing through the disguise, so the cover holds and those stars stand.
pcall(vise.events.on, "contractor_heat", function(n)
	if cover > 0 and type(n) == "number" then
		stars_then, stars_had = math.max(stars_then, n), 0
		grace = 0
	end
end)
pcall(vise.events.on, "contractor_blown", function(why)
	blow(type(why) == "string" and why or "someone made you")
end)
function say(text, secs)
	log(text)
	if G ~= nil then
		if tip ~= nil then
			pcall(G.cancel, tip)
		end
		local ok, id = pcall(G.notice, "tip", "", text, nil, secs or 6)
		tip = (ok and type(id) == "number") and id or nil
	end
end
-- The game's own notification card, for a "no" you asked for (the help box if it cannot be shown).
local function card(text)
	log(text)
	local ok, id = false, nil
	if G ~= nil then
		ok, id = pcall(G.notice, "card", "DISGUISE", text, nil, 6)
	end
	if not ok or id == nil or id == false then
		say(text, 6)
	end
end
local function wanted()
	local ok, n = pcall(N, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", player)
	return (ok and type(n) == "number") and n or 0
end
local function down(vk)
	if type(vk) ~= "number" or vk <= 0 or vk > 255 then
		return false
	end
	local ok, d = pcall(vise.input.is_key_down, vk)
	return ok and d == true
end
local function pressed()
	if KEYS ~= nil then
		return KEYS.held(bind.key) or KEYS.held(bind.pad)
	end
	if down(CONFIG.key) then
		return true
	end
	if type(CONFIG.pad) ~= "table" or #CONFIG.pad == 0 then
		return false
	end
	for _, vk in CONFIG.pad do
		if not down(vk) then
			return false
		end
	end
	return true
end

-- Which of the two the player is: 0 Lucia, 1 Jason, nil anyone else (no disguises).
local function build()
	local ok, i = pcall(N, "PLAYER::GET_PLAYER_INDEX", "->i32")
	local ok2, who = pcall(N, "PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", ok and i or 0)
	who = (ok2 and type(who) == "number") and bit32.band(who, 0xFFFFFFFF) or 0
	if who == 0xD058819F then
		return 0, "d058819f"
	elseif who == 0x072B3FF4 then
		return 1, "072b3ff4"
	end
	return nil
end

-- The dress plugin's answers: nil when it is not there (or not ready: game not found, key routine not its own).
local function dress_state()
	if dress_at == nil then
		for _, at in DRESS_SPOTS do
			local ok, b = pcall(vise.memory.read, at, 8)
			if ok and b ~= nil and buffer.tostring(b) == "CNTRDRS1" then
				dress_at = at
				break
			end
		end
		if dress_at == nil then
			return nil
		end
	end
	local ok, b = pcall(vise.memory.read, dress_at, 0x40)
	if not ok or b == nil or buffer.len(b) < 0x40 then
		return nil
	end
	return {
		as = string.match(buffer.readstring(b, 0x30, 16), "^[%w_]+") or "",
		answered = buffer.readu32(b, 0x0C),
		version = buffer.readu32(b, 0x08),
		result = buffer.readu32(b, 0x14),
		body = buffer.readu32(b, 0x18),
		clothes = buffer.readu32(b, 0x1C),
		ready = buffer.readu32(b, 0x20) == 1 and buffer.readu32(b, 0x24) == 1,
	}
end

-- Asks the plugin (vise.log lines it reads); the answer comes in tick_change.
local function next_id()
	-- Never the number answered last (the plugin skips that one): a reloaded script starts again.
	local st = dress_state()
	if st ~= nil and st.answered >= ask_id then
		ask_id = st.answered
	end
	ask_id = ask_id % 4000000000 + 1
	return ask_id
end
local function dress_ask(who, what)
	local id = next_id()
	vise.log("contractor_dress: " .. id .. " " .. who .. " " .. what)
	return id
end
-- The pieces to wear ("kit:variant"), eleven to a line (a vise.log line holds 256 characters):
-- "add" lines first, then the "wear" line the plugin starts on (plugin version 6).
local function dress_wear(who, pieces)
	local id = next_id()
	local i = 1
	while #pieces - i + 1 > 11 do
		vise.log("contractor_dress: " .. id .. " " .. who .. " add " .. table.concat(pieces, " ", i, i + 10))
		i += 11
	end
	vise.log("contractor_dress: " .. id .. " " .. who .. " wear " .. table.concat(pieces, " ", i, #pieces))
	return id
end

-- ---- What a body wears, garment by garment ----
-- The game lists the kits a ped has on (PED::_GET_EQUIPPED_ITEM_KIT_DATA_FOR_PED: a script array,
-- count at +0x08, entry size at +0x10, entries from +0x28: kit, variant, category, look). The
-- "managed" kits are the body's own (head, hair, skin, eyes); the rest are garments. People in the
-- street wear separate garments as the leads do (13 Dec 2026); a few are one piece, and their kits
-- have no category.
local LEAD_ONLY = { [0xA3F0DB54] = true, [0x97C8F4C1] = true, [0xFA521FA8] = true }  -- in every outfit of the
                                                    -- leads and on nobody else: kept from what you wear
local SKIP = { [0x1B2AE76C] = true }                -- piercings: they stay with the body they are in

local function garments(ped)
	local list = {}
	local ok, at = pcall(N, "PED::_GET_EQUIPPED_ITEM_KIT_DATA_FOR_PED", "h->u64", ped)
	at = ok and tonumber(at) or nil
	if at == nil or at < 0x10000 then
		return list
	end
	local ok2, head = pcall(vise.memory.read, at, 0x28)
	if not ok2 or head == nil or buffer.len(head) < 0x28 then
		return list
	end
	local n, size = buffer.readu32(head, 8), buffer.readu32(head, 0x10)
	if n == 0 or n > 200 or size < 12 or size > 64 then
		return list
	end
	for i = 0, n - 1 do
		local ok3, e = pcall(vise.memory.read, at + 0x28 + i * size, 12)
		if ok3 and e ~= nil and buffer.len(e) >= 12 then
			local kit = buffer.readu32(e, 0)
			if kit ~= 0 and not ask("MISC::_IS_KIT_MANAGED", "u32->b", kit) then
				local okc, cat = pcall(N, "MISC::_GET_KIT_CATEGORY", "u32->u32", kit)
				cat = (okc and type(cat) == "number") and bit32.band(cat, 0xFFFFFFFF) or 0
				if cat ~= 0 then
					table.insert(list, { kit = kit, var = buffer.readu32(e, 4), cat = cat })
				end
			end
		end
	end
	return list
end

-- A body's clothes as pieces to wear, and in words ("T-shirt, shorts, shoes"); nil when there is
-- nothing to take (one-piece clothes: fewer than two garments listed).
local function clothes_of(ped)
	local pieces, words, seen = {}, {}, {}
	for _, g in garments(ped) do
		if not SKIP[g.cat] and #pieces < 30 then
			table.insert(pieces, string.format("%08x:%08x", g.kit, g.var))
			local name = CAT[g.cat]
			if name ~= nil and not seen[name] then
				seen[name] = true
				table.insert(words, WORD[name] or name)
			end
		end
	end
	if #pieces < 2 then
		return nil
	end
	return pieces, table.concat(words, ", ")
end

-- Down: dead, dying, or knocked out. The game has several states for a body that is down and not
-- dead (each checked in the game's code to take the ped alone, 13 Dec 2026): "knocked out" is one
-- narrow life state, so the others count too.
local function is_down(h)
	return ask("ENTITY::IS_ENTITY_DEAD", "h->b", h) or ask("PED::WAS_PED_KNOCKED_OUT", "h->b", h)
		or ask("PED::IS_PED_INCAPACITATED", "h->b", h) or ask("PED::_IS_INCAPACITATED", "h,b,b->b", h, false, false)
		or ask("PED::_IN_DOWNED_MOTION_STATE", "h->b", h)   -- (never TASK::IS_PED_IN_WRITHE: it crashes the game)
		or ask("PED::IS_PED_FATALLY_INJURED", "h->b", h) or ask("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true)
end

-- Down, or put down and still on the ground: a knock-out stops reading as any of the game's down
-- states after a while (health state 0, full health) though they lie there until they get up.
-- Someone lying ragdolled for 2 seconds counts too (put down while you were not near).
local function still_down(h)
	local p = people[h]
	if is_down(h) then
		if p ~= nil then
			p.downed = true
		end
		return true
	end
	if p == nil then
		return false
	end
	local rag = ask("PED::IS_PED_RAGDOLL", "h->b", h)
	if (rag or ask("PED::_IS_PED_LYING_DOWN", "h->b", h)) and not ask("TASK::IS_PED_GETTING_UP", "h->b", h) then
		p.lie_since = p.lie_since or clock
		if p.downed or (rag and clock - p.lie_since >= 2) then
			p.downed = true
			return true
		end
		return false
	end
	p.downed, p.lie_since = false, nil
	return false
end

-- Debug: what the game says of someone lying near you that does not count as down (once for each
-- change), to see which state a knocked-out body is in.
local told_state = {}
local function tell_state(h)
	if not CONFIG.debug or not ask("PED::IS_PED_RAGDOLL", "h->b", h) then
		return
	end
	local ok, hs = pcall(N, "PED::_GET_PED_HEALTH_STATE", "h->u32", h)
	local ok2, hp = pcall(N, "ENTITY::GET_ENTITY_HEALTH", "h->i32", h)
	local line = string.format("health state %s, health %s", ok and tostring(hs) or "?", ok2 and tostring(hp) or "?")
	if told_state[h] ~= line then
		told_state[h] = line
		log("down? someone near you lies on the ground and does not count as down: " .. line)
	end
end

-- Whether a body that is down gives you a disguise; when not, why (a tip, told once).
local function can_take(h, kind)
	local p = people[h]
	if p.female == nil then
		p.female = not ask("PED::IS_PED_MALE", "h->b", h)
	end
	if p.female ~= (kind == 0) then
		return false, "sex"
	end
	if p.pieces == nil then
		local pieces, words = clothes_of(h)
		p.pieces, p.words = pieces or false, words
	end
	if not p.pieces then
		return false, "piece"
	end
	return true
end

-- ---- Changing clothes ----

-- Someone down near you is told to contractor.luau once: a body its bodyguards may find.
local function report(h)
	local p = people[h]
	if STASH[hex(h)] then
		return true   -- the inside man is no body
	end
	if p ~= nil and not p.reported then
		p.reported = true
		pcall(vise.events.emit, "contractor_body", hex(h))
	end
	return true
end

-- What their clothes make you: one of the bodyguards, the police, or just someone.
local function role_of(h)
	if GUARD[hex(h)] or STASH[hex(h)] then
		return "guard"
	elseif GUEST[hex(h)] then
		return "guest"
	elseif ask("PED::_IS_PED_A_COP", "h->b", h) then
		return "police"
	end
	return "civilian"
end

local function start_change(victim)
	local _, who = build()
	local p = people[victim]
	local pieces, have = {}, {}
	for _, s in p.pieces do
		table.insert(pieces, s)
	end
	for _, g in garments(victim) do
		have[g.cat] = true
	end
	for _, g in garments(player) do
		if LEAD_ONLY[g.cat] and not have[g.cat] then
			table.insert(pieces, string.format("%08x:%08x", g.kit, g.var))
			have[g.cat] = true
		end
	end
	change = { pieces = pieces, victim = victim, who = who, give_up = clock + 7, what = p.words or "", role = role_of(victim) }
	if CONFIG.debug then
		log("clothes: taking " .. #p.pieces .. " garments {" .. (p.words or "") .. "}: "
			.. table.concat(pieces, " ", 1, math.min(#pieces, 6)))
	end
end

-- The disguise is on: now the police lose your description and the cover starts.
local function cover_on(what, role)
	local stars = wanted()
	local left = math.max(CONFIG.keep_last and math.min(stars, 1) or 0, stars - CONFIG.stars_off)
	next_change = clock + CONFIG.cooldown
	if stars > 0 and left == 0 then
		pcall(N, "PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", player)
	elseif stars > 0 then
		pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", player, left)
	end
	cover, stars_then, stars_had, grace = clock + CONFIG.seconds, left, stars, clock + 3
	pcall(vise.events.emit, "contractor_cover", CONFIG.seconds)
	pcall(vise.events.emit, "contractor_disguise", role or "civilian")
	local mins = string.format("%d:%02d", CONFIG.seconds // 60, CONFIG.seconds % 60)
	local text = "You are in their clothes" .. (what ~= "" and (": " .. what) or "") .. ". "
	if stars > left and left == 0 then
		text ..= string.format("The police lose your description: all %d %s gone. Cover for %s, unless someone sees through it.",
			stars, stars == 1 and "star" or "stars", mins)
	elseif stars > left then
		text ..= string.format("The police lose your description (%d of %d stars gone); cover for %s.", stars - left,
			stars, mins)
	elseif stars > 0 then
		text ..= "The police are still searching the area: lose the last star yourself. Cover for " .. mins .. "."
	else
		text ..= "Nobody knows your face for " .. mins .. "."
	end
	if role == "guard" then
		text ..= " A bodyguard's clothes: his detail takes you for one of them, all but their lead."
	elseif role == "guest" then
		text ..= " A guest's clothes: at their party, nobody looks twice."
	elseif role == "police" then
		text ..= " A police uniform: a calm bodyguard detail lets you close."
	end
	say(text, 9)
end

local function tick_change()
	local c = change
	if c.sent == nil then
		c.sent = c.pieces ~= nil and dress_wear(c.who, c.pieces) or dress_ask(c.who, "back")
		return
	end
	-- VK 0xE8 is no key: the plugin does the job on this thread when it is asked for it.
	pcall(vise.input.is_key_down, 0xE8)
	local st = dress_state()
	local back = c.pieces == nil   -- your own clothes asked for
	if st ~= nil and st.answered == c.sent then
		change = nil
		if CONFIG.debug then
			log(string.format("clothes: plugin answer %d (body %d pieces, clothes %d)", st.result, st.body, st.clothes))
		end
		local p = c.victim and people[c.victim]
		if st.result == 1 then
			cover_on(c.what, c.role)
			return
		elseif p ~= nil then
			p.used = false   -- nothing was taken: the body can be tried again
			taken[c.victim] = nil
		end
		if st.result == 3 then
			pcall(vise.events.emit, "contractor_disguise", "none")
			if cover > 0 then   -- in your own clothes again: no cover
				cover = 0
				pcall(vise.events.emit, "contractor_cover", 0)
			end
			say("You are back in your own clothes.", 6)
		elseif st.result == 4 then
			-- The Protagonist Swap Mod has the lead playing as someone else (plugin version 2).
			local lead = c.who == "d058819f" and "Lucia" or "Jason"
			local as = st.as ~= "" and string.gsub(string.upper(string.sub(st.as, 1, 1)) .. string.sub(st.as, 2), "_", " ")
				or "someone else"
			say("Disguises work only for Lucia and Jason as themselves, and " .. lead .. " is playing as " .. as
				.. ". Press F5 (Protagonist Swap) and pick " .. lead .. ".", 10)
		elseif st.result == 5 then
			-- Switched back to the lead in the swap mod since the game started: the body is still the
			-- other character's until the next start (plugin version 3).
			local lead = c.who == "d058819f" and "Lucia" or "Jason"
			local as = st.as ~= "" and (string.gsub(string.upper(string.sub(st.as, 1, 1)) .. string.sub(st.as, 2), "_", " ")
				.. "'s") or "someone else's"
			say(lead .. "'s body is still " .. as .. " from the Protagonist Swap mod: it only changes when the game "
				.. "starts. Save, restart the game as " .. lead .. ", and disguises work.", 10)
		elseif back then
			say("Your own clothes could not be put back on (see contractor-dress.log).", 8)
		else
			say("Their clothes would not go on you (see contractor-dress.log); try again.", 8)
		end
	elseif clock >= c.give_up then
		change = nil
		local p = c.victim and people[c.victim]
		if p ~= nil then
			p.used = false
		end
		if c.victim then
			taken[c.victim] = nil
		end
		if c.pieces ~= nil then
			late = { sent = c.sent, what = c.what, role = c.role, victim = c.victim, until_ = clock + 30 }
		end
		log("clothes: no answer from contractor-dress.asi")
		say(back and "Your clothes stay as they are." or "Their clothes did not go on you; try again.", 8)
	end
end

-- The plugin answered a change after it was given up on: if the clothes went on, the cover too.
local function tick_late()
	local st = dress_state()
	if clock > late.until_ then
		late = nil
	elseif st ~= nil and st.answered == late.sent then
		local l = late
		late = nil
		if st.result == 1 and change == nil then
			log("clothes: the plugin's answer came late: the clothes went on")
			if l.victim then
				taken[l.victim] = true
				if people[l.victim] then
					people[l.victim].used = true
				end
			end
			cover_on(l.what, l.role)
		end
	end
end

local function prompt_off()
	if prompt ~= nil and Prompt ~= nil then
		pcall(Prompt.remove, prompt)
	end
	prompt, prompt_on = nil, nil
end

-- The game's floating prompt on the body in reach (one at a time).
local function prompt_tick()
	if Prompt == nil or not CONFIG.prompt then
		return
	end
	if body == nil or not world_prompt() then
		if prompt ~= nil then
			prompt_off()
		end
		return
	end
	if prompt ~= nil and (prompt_on ~= body or not Prompt.exists(prompt)) then
		prompt_off()
	end
	if prompt == nil then
		local ok, id, why = pcall(Prompt.on, body, "TAKE DISGUISE", 0, 0, CONFIG.prompt_height)
		if ok and type(id) == "number" then
			prompt, prompt_on = id, body
		elseif CONFIG.debug and prompt_failed ~= body then
			prompt_failed = body
			log("the prompt could not be made: " .. tostring(ok and why or id))
		end
	end
end

local function remember(h)
	if type(h) ~= "string" or #h ~= 16 or h == player or people[h] ~= nil or not vise.native.handle_valid(h) then
		return
	end
	if not ask("ENTITY::IS_ENTITY_A_PED", "h->b", h) or not ask("PED::IS_PED_HUMAN", "h->b", h) then
		return
	end
	people[h] = { used = taken[h] == true }
	table.insert(order, h)
	if #order > 24 then
		-- Forget the oldest who is neither down nor used (a body you are about to use stays).
		local drop = 1
		for i, o in order do
			if not people[o].used and not people[o].downed and not is_down(o) then
				drop = i
				break
			end
		end
		people[table.remove(order, drop)] = nil
	end
end

-- Four times a second: who is around you (the game is asked for the person nearest to you and
-- to four points around you), and whether one of them is down, within reach, and gives clothes.
local scans = 0
local function scan()
	scans += 1
	for i = 0, 4 do
		local x, y = px, py
		if i > 0 then
			x, y = px + math.sin(i * math.pi / 2) * 7, py + math.cos(i * math.pi / 2) * 7
		end
		local out = buffer.create(16)
		local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, pz, 12.0, true, true, out,
			false, true, true, true)
		if ok and yes(found) then
			remember(buffer.tostring(out))
		end
	end
	local kind = build()
	local st = kind ~= nil and dress_state() or nil
	local usable = st ~= nil and st.ready and st.version >= 6
	local best, best_d = nil, CONFIG.reach
	local keep = nil     -- the body the prompt is on stays it while it is in reach (+1 m), so the prompt holds still
	local best_why, keep_why = nil, nil   -- why they give nothing you can wear (nil: they do)
	local fine_h, fine_d = nil, CONFIG.reach   -- the nearest body whose clothes you can wear
	for i = #order, 1, -1 do
		local h = order[i]
		if not vise.native.handle_valid(h) or not ask("ENTITY::DOES_ENTITY_EXIST", "h->b", h) then
			people[h] = nil
			table.remove(order, i)
		elseif not people[h].used then
			local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
			if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
				local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2)
				if d > CONFIG.reach + 1 and d < 25 and scans % 4 == 0 then
					still_down(h)     -- kept up to date for when you come back
				elseif d <= CONFIG.reach + 1 then
					if not still_down(h) and not STASH[hex(h)] then
						if d <= CONFIG.reach then
							tell_state(h)
						end
					elseif report(h) then
						-- Everyone down gets the prompt; pressing it says why when their clothes are no good.
						local reason = nil
						if not usable then
							reason = st == nil and "plugin" or "old"
						elseif kind ~= nil then
							local fine, r = can_take(h, kind)
							reason = not fine and r or nil
						end
						if h == body then
							keep, keep_why = h, reason
						end
						if d <= best_d then
							best, best_d, best_why = h, d, reason
						end
						if reason == nil and d <= fine_d then
							fine_h, fine_d = h, d
						end
					end
				end
			end
		end
	end
	-- The prompt stays on its body while in reach, unless that one is no good and another is.
	if keep ~= nil and (keep_why == nil or fine_h == nil) then
		best, best_why = keep, keep_why
	elseif fine_h ~= nil then
		best, best_why = fine_h, nil
	end
	if kind == nil or ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", player, false) then
		best, best_why = nil, nil
	end
	body, body_why = best, best_why
	prompt_tick()
	if body ~= nil and told ~= body and prompt == nil then
		told = body
		say(tap_words() .. how() .. " to take their clothes.", 6)
	elseif body == nil then
		told = nil     -- back in reach later: the tip again
	end
end

-- Their clothes are no good to you: the card says why, once a press.
local function refuse(why)
	if refused_on == body and clock < refused_until then
		return
	end
	refused_on, refused_until = body, clock + 3
	local kind = build()
	local lead = kind == 0 and "Lucia" or "Jason"
	if why == "sex" then
		card(lead .. " can only wear " .. (kind == 0 and "women's" or "men's") .. " clothes. Take a disguise from a "
			.. (kind == 0 and "woman." or "man."))
	elseif why == "piece" then
		card("Their clothes are all one piece: nothing " .. lead .. " can wear.")
	elseif why == "cool" then
		local s = math.max(1, math.ceil(next_change - clock))
		card(string.format("Too soon for another disguise: wait %d:%02d.", s // 60, s % 60))
	elseif why == "plugin" then
		card("Disguises need contractor-dress.asi in the plugins folder.")
	else
		card("Disguises need contractor-dress.asi version 6: restart the game to load it.")
	end
end

-- You can change now: alive, on your feet, not in or getting into a vehicle.
local function free_to_change()
	return not ask("ENTITY::IS_ENTITY_DEAD", "h->b", player) and not ask("PED::IS_PED_RAGDOLL", "h->b", player)
		and not ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", player, true)
end

local function take()
	local victim = body
	if people[victim] == nil then
		body = nil
		return
	end
	if not free_to_change() then
		held = 0
		return
	end
	if body_why ~= nil or clock < next_change then
		held = 0
		refuse(body_why or "cool")
		return
	end
	people[victim].used = true
	taken[victim] = true
	prompt_off()
	body, held, held_back = nil, 0, -1000   -- (B still held does not ask for your own clothes back)
	if change == nil then
		start_change(victim)
	end
end

vise.on_tick(function(dt)
	if not CONFIG.enabled then
		return
	end
	dt = (type(dt) == "number" and dt > 0 and dt < 1) and dt or 1 / 30
	clock += dt
	if not asked and KEYS ~= nil then     -- contractor.luau, loaded before or after: what was set
		asked = true
		pcall(vise.events.emit, "contractor_keys_ask", { dis_key = KEYS.str(KEYS.parse({ CONFIG.key })),
			dis_pad = KEYS.str(KEYS.parse(CONFIG.pad)), tap_pad = KEYS.str(KEYS.parse(CONFIG.tap)),
			tap_key = KEYS.str(KEYS.parse({ CONFIG.tap_key })) })
	end
	local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok or not vise.native.handle_valid(ped) then
		player = nil
		return
	end
	player = ped
	local ok2, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	if not ok2 or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
		return
	end
	px, py, pz = x, y, z

	local tap = KEYS ~= nil and (KEYS.held(bind.tap_pad) or KEYS.held(bind.tap_key))
	local tap_hit = tap and not tapped
	tapped = tap
	if body ~= nil and change == nil and (tap_hit or (prompt ~= nil and Prompt ~= nil and Prompt.pressed(prompt))) then
		take()
	elseif body ~= nil and change == nil and pressed() then
		held += dt
		if held >= CONFIG.hold then
			take()
		end
	else
		held = 0
	end
	-- The key held with nobody down near you: your own clothes back.
	if body == nil and CONFIG.back_hold > 0 and change == nil and pressed() then
		held_back += dt
		if held_back >= CONFIG.back_hold then
			held_back = -1000
			local kind, who = build()
			local st = dress_state()
			if not free_to_change() then
				held_back = 0
			elseif kind ~= nil and st ~= nil and st.ready then
				change = { who = who, give_up = clock + 7 }
				say("Changing back into your own clothes...", 3)
			else
				say("Your own clothes come back when the save is loaded (contractor-dress.asi is needed for it here).", 8)
			end
		end
	elseif not pressed() then
		held_back = 0
	end

	if clock < scan_at then
		return
	end
	scan_at = clock + 0.25
	if change ~= nil then
		tick_change()
	elseif late ~= nil then
		tick_late()
	end
	scan()
	if cover > 0 then
		local stars = wanted()
		if stars > stars_then and clock < grace then
			-- Stars the game puts back a moment after the change (a crime reported before it).
			pcall(N, "PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", player)
			stars = 0
		elseif stars > stars_then then
			stars_had = 0   -- (the police are on you already: nothing to bring back)
			blow("you were seen")
		elseif clock >= cover then
			cover = 0
			say("Your cover has worn off.", 6)
		end
		stars_then = math.min(stars_then, stars)
	end
end)

vise.on_unload(function(reason)
	if reason ~= "shutdown" and tip ~= nil and G ~= nil then
		pcall(G.cancel, tip)
	end
	if reason ~= "shutdown" then
		prompt_off()
		if cover > 0 then   -- the next load starts without cover: the other scripts are told
			pcall(vise.events.emit, "contractor_cover", 0)
		end
	end
end)

log("loaded: stand over someone of your own sex you put down and press TAKE DISGUISE or hold " .. how()
	.. ": their clothes, and cover; hold it with nobody down near you: your own clothes")
