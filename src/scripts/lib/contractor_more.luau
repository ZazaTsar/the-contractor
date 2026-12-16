-- The Contractor app's MORE pages (for contractor.luau and lib\contractor_screen.luau): MORE, the
-- last row of the first list, and what it holds: CONTROLS (lib\contractor_keys.luau), HOW TO PLAY
-- and ABOUT. After editing, save contractor.luau too so it reloads with this file.
local M = {}
local KEYS = nil

M.VERSION = "2.0 BETA 5"
M.pages = { more = true, controls = true, guide = true, about = true }

-- MORE's rows: { words, page, icon, what the row is }.
M.ITEMS = {
	{ "CONTROLS", "controls", "controls", "EVERY KEY AND BUTTON OF THE MOD, SET TO YOUR LIKING AND KEPT FOR THE NEXT GAME." },
	{ "HOW TO PLAY", "guide", "record", "THE WORK, THE DISGUISES AND THE PAY, IN SHORT." },
	{ "ABOUT", "about", "about", "WHO MADE THIS, THE VERSION, AND WHERE TO SAY WHAT IS WRONG." },
}

function M.init(keys)
	KEYS = keys
end

-- The game's list for a page: its rows and what each does ("go:<page>", "home", "ctl").
function M.rows(page)
	if page == "controls" then
		return KEYS.rows()
	elseif page == "more" then
		local rows, acts = {}, {}
		for i, it in M.ITEMS do
			rows[i], acts[i] = it[1], "go:" .. it[2]
		end
		table.insert(rows, "BACK")
		table.insert(acts, "home")
		return rows, acts
	end
	return { "BACK" }, { "go:more" }
end

-- The row of MORE a page is on (to come back to it), nil for MORE itself.
function M.from(page)
	for i, it in M.ITEMS do
		if it[2] == page then
			return i
		end
	end
	return nil
end

local function key(a, b)
	local n = KEYS and (KEYS.name(KEYS.get(a)) or (b and KEYS.name(KEYS.get(b))))
	return n or "ITS KEY"
end

-- HOW TO PLAY: its paragraphs, with the keys as they are set now.
function M.guide()
	return {
		"1. TAKE THE PHONE OUT AND OPEN THIS APP (" .. key("open_pad", "open_key") .. ", OR ITS TILE).",
		"2. PICK A FILE AND ACCEPT IT. THE AREA GOES ON YOUR MAP; LOCATE TARGET SAYS WHERE THE MARK IS.",
		"3. DO THE JOB THE FILE ASKS, THEN GET CLEAR OF THE BODY AND THE POLICE TO BE PAID.",
		"4. PUT SOMEONE OF YOUR OWN SEX DOWN AND HOLD " .. key("dis_pad", "dis_key")
			.. " OVER THEM: THEIR CLOTHES, AND THE POLICE LOSE YOUR DESCRIPTION.",
		"5. CLEAN WORK PAYS MORE. CLOSE FILES TO OPEN NEW ONES AND RISE IN RANK.",
	}
end

-- ABOUT: { label, value } lines.
function M.about()
	return {
		{ "VERSION", M.VERSION },
		{ "BY", "ZAZATSAR" },
		{ "LICENCE", "OPEN SOURCE, GPL-3.0" },
		{ "NEEDS", "VODKA, VISE, DRUG-INV.ASI" },
	}
end
M.SITE = "GITHUB.COM/ZAZATSAR/THE-CONTRACTOR"

return M
