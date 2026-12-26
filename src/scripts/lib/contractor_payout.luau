-- The Contractor's payouts into Buckme, made by the helper plugin (contractor.luau uses it).
--
-- Newer helpers (drug-inv.asi 0.45 and up) have the game itself put money into Buckme, in
-- whichever of its accounts has room: "drug_dealer: INV K <cash> <dollars> <ped> 0 1" in
-- vise.log. Nothing in memory is searched for, so it also works where contractor-pay.asi runs
-- out of time (larp-more-better). The helper answers through key codes no keyboard has:
--   0x0B held: it can do this    0xE8: paid in    0x07: refused, nothing paid
-- It keeps its last answer until the next request, so an answer that was there before the
-- request counts only once the helper has had time to replace it.
-- contractor-dress.asi uses 0xE8 as well. Builds of it before this change keep the helper's
-- answer to themselves; the payout is then known by your money going up.
local M = { unclear = false }
M.UNCLEAR = "Contractor: Buckme did not confirm your pay. Check your balance. Nothing more is sent until the game is restarted."
local ALIVE, PAID, REFUSED = 0x0B, 0xE8, 0x07
local FRESH = 2      -- seconds before an answer counts
local STALE = 10     -- the same, when that answer was there before the request
local GIVE_UP = 45   -- seconds without an answer: not known whether it was paid

local function down(vk)
	local ok, d = pcall(vise.input.is_key_down, vk)
	return ok and d == true
end

-- What the game says you hold: `all`, and by place.
function M.balances(N, ped, all, cash, places)
	local ok, inv = pcall(N, "INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED", "h->i32", ped)
	if not ok or type(inv) ~= "number" or inv == -1 or inv == 0 then
		return nil
	end
	local b = { all = all }
	for place in pairs(places) do
		local ok2, n = pcall(N, "INVENTORY::_INVENTORY_GET_ITEM_QUANTITY_IN_PATHSET", "i32,u32,u32->i64", inv, cash, place)
		if ok2 and type(n) == "number" and n >= 0 then
			b[place] = n
		end
	end
	return b
end

function M.words(b, places, money)
	local words = {}
	for place, name in pairs(places) do
		table.insert(words, name .. " " .. (b[place] ~= nil and money(b[place]) or "unreadable"))
	end
	return table.concat(words, ", ")
end

function M.can()
	return down(ALIVE)
end

-- One request only: asking twice could pay twice.
function M.start(p, ped, clock)
	p.ped, p.asked = ped, clock
	p.paid_at = clock + (down(PAID) and STALE or FRESH)
	p.refused_at = clock + (down(REFUSED) and STALE or FRESH)
	vise.log("drug_dealer: INV K 7c407083 " .. (p.amount - p.cut) .. " " .. ped .. " 0 1")
end

-- "Buckme" (paid), "no" (refused: nothing was paid), "unclear", or nil: not known yet.
function M.watch(p, ped, all, clock)
	if clock >= p.refused_at and down(REFUSED) then
		return "no"
	end
	if clock >= p.paid_at and down(PAID) then
		return "Buckme"
	end
	-- Someone else's money says nothing about this payout (you switched between the two leads).
	local was = p.before.all
	if ped == p.ped and all ~= nil and was ~= nil and all - was >= p.amount - p.cut then
		return "Buckme"
	end
	if clock >= p.asked + GIVE_UP then
		M.unclear = true
		vise.log("contractor: the helper did not say whether $" .. (p.amount - p.cut) .. " went into Buckme; not paid again, nor in cash")
		return "unclear"
	end
	return nil
end

return M
