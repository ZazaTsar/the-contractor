-- The Contractor's keys and buttons (for contractor.luau and contractor_cover.luau): their names,
-- reading them, and the app's CONTROLS page, where they are set in the game and kept for the
-- next one. After editing, save contractor.luau and contractor_cover.luau too so they reload.
--
-- A binding is up to two Windows key codes held together, kept as hex codes: "C7", "D1+D2", or
-- "" for none. The controller is read through the helper plugin, which answers Windows' gamepad key
-- codes (0xC3 A to 0xD2 the right stick pressed in); the keyboard and mouse through Windows.
-- Only the keys named below are ever asked for: the helper takes some unused key codes as
-- requests of its own (0xBA, 0xDA and 0xDB hold the game's controls, for one), so a key the
-- list does not name cannot be set.
local M = {}

local NAMES = {
	[0x02] = "BOTÃO DIR.", [0x04] = "BOTÃO MEIO", [0x05] = "MOUSE 4", [0x06] = "MOUSE 5",
	[0x09] = "TAB", [0x0D] = "ENTER", [0x10] = "SHIFT", [0x11] = "CTRL", [0x12] = "ALT", [0x14] = "CAPS LOCK",
	[0x20] = "ESPAÇO", [0x21] = "PAGE UP", [0x22] = "PAGE DOWN", [0x23] = "END", [0x24] = "HOME",
	[0x25] = "ESQUERDA", [0x26] = "CIMA", [0x27] = "DIREITA", [0x28] = "BAIXO", [0x2D] = "INSERT", [0x2E] = "DELETE",
	[0x6A] = "NUM *", [0x6B] = "NUM +", [0x6D] = "NUM -", [0x6E] = "NUM .", [0x6F] = "NUM /",
	[0xBB] = "=", [0xBC] = ",", [0xBD] = "-", [0xBE] = ".", [0xBF] = "/", [0xC0] = "`", [0xDD] = "]", [0xDE] = "'",
	-- The controller, by the Xbox names (LS and RS: a stick pressed in, L3 and R3 on a PlayStation pad).
	[0xC3] = "A", [0xC4] = "B", [0xC5] = "X", [0xC6] = "Y", [0xC7] = "RB", [0xC8] = "LB", [0xC9] = "LT", [0xCA] = "RT",
	[0xCB] = "D-PAD CIMA", [0xCC] = "D-PAD BAIXO", [0xCD] = "D-PAD ESQ", [0xCE] = "D-PAD DIR",
	[0xCF] = "MENU", [0xD0] = "VIEW", [0xD1] = "LS", [0xD2] = "RS",
}
for c = 0x30, 0x39 do
	NAMES[c] = string.char(c)
end
for c = 0x41, 0x5A do
	NAMES[c] = string.char(c)
end
for c = 0x60, 0x69 do
	NAMES[c] = "NUM " .. (c - 0x60)
end
for c = 0x70, 0x7B do
	NAMES[c] = "F" .. (c - 0x6F)
end
local BACKSPACE = 0x08     -- while a key is being set: none

local function is_pad(c)
	return c >= 0xC3 and c <= 0xD2
end
local PAD_SCAN, KEY_SCAN = {}, {}
for c = 1, 255 do
	if NAMES[c] ~= nil then
		table.insert(is_pad(c) and PAD_SCAN or KEY_SCAN, c)
	end
end

-- "D1+D2" -> { 0xD1, 0xD2 }; anything not a named key is dropped.
function M.parse(s)
	local list = {}
	if type(s) == "number" then
		s = string.format("%X", s)
	end
	if type(s) == "table" then
		for _, c in s do
			if type(c) == "number" and NAMES[c] ~= nil and #list < 2 then
				list[#list + 1] = c
			end
		end
		return list
	end
	for h in string.gmatch(type(s) == "string" and s or "", "%x+") do
		local c = tonumber(h, 16)
		if c ~= nil and NAMES[c] ~= nil and #list < 2 then
			list[#list + 1] = c
		end
	end
	return list
end
function M.str(list)
	local t = {}
	for i, c in list do
		t[i] = string.format("%02X", c)
	end
	return table.concat(t, "+")
end
-- { 0xD1, 0xD2 } -> "LS + RS"; nil for none.
function M.name(list)
	if type(list) ~= "table" or #list == 0 then
		return nil
	end
	local t = {}
	for i, c in list do
		t[i] = NAMES[c] or string.format("TECLA %02X", c)
	end
	return table.concat(t, " + ")
end
local function key_down(c)
	local ok, d = pcall(vise.input.is_key_down, c)
	return ok and d == true
end
-- All of a binding's keys held (none bound: false).
function M.held(list)
	if type(list) ~= "table" or #list == 0 then
		return false
	end
	for _, c in list do
		if not key_down(c) then
			return false
		end
	end
	return true
end

-- ---- The bindings (contractor.luau owns them) ------------------------------------------------
-- In the order of the CONTROLS page. `pad`: set with the controller's buttons, else with keys.
local SLOTS = {
	{ id = "open_pad", act = "ABRIR APP", pad = true,
		what = "ABRE E FECHA O APP COM O CELULAR NA MÃO. O AVISO DO CELULAR MOSTRA QUANDO FOR RB, X, Y OU D-PAD." },
	{ id = "open_key", act = "ABRIR APP", what = "O MESMO NO TECLADO OU MOUSE. O VODKA CONVERTE Q E MOUSE 5 PARA RB." },
	{ id = "open_key2", act = "ABRIR APP", n = 2, what = "UMA SEGUNDA TECLA PARA ABRIR." },
	{ id = "anywhere", act = "SEM CELULAR", what = "ABRE O APP SEM O CELULAR, APENAS QUANDO O JOGO NÃO INFORMA SE ELE ESTÁ ABERTO." },
	{ id = "aim_pad", act = "VER NOME", pad = true, what = "SEGURE ENQUANTO MIRA NO ALVO PARA VER O NOME DELE." },
	{ id = "aim_key", act = "VER NOME", what = "O MESMO NO TECLADO OU MOUSE." },
	{ id = "dis_pad", act = "DISFARCE SEG.", pad = true,
		what = "SEGURE SOBRE UM CORPO PARA PEGAR A ROUPA. SEGURE SEM NINGUÉM PERTO PARA VOLTAR À SUA ROUPA." },
	{ id = "dis_key", act = "DISFARCE SEG.", what = "O MESMO NO TECLADO." },
	{ id = "tap_pad", act = "DISFARCE TOQ.", pad = true,
		what = "UM TOQUE SOBRE UM CORPO PEGA A ROUPA. O AVISO FLUTUANTE SÓ MOSTRA Y; EM OUTRO BOTÃO APARECE DICA." },
	{ id = "tap_key", act = "DISFARCE TOQ.", what = "O MESMO NO TECLADO. NENHUMA POR PADRÃO." },
}
local BY_ID = {}
for i, s in SLOTS do
	BY_ID[s.id] = s
	s.row = i
	s.label = s.act .. " / " .. (s.pad and "CTRL" or ("TEC" .. (s.n and (" " .. s.n) or "")))
end
local RESET_ROW, BACK_ROW = #SLOTS + 1, #SLOTS + 2

local DEF = { dis_pad = { 0xD1, 0xD2 }, dis_key = { 0x42 }, tap_pad = { 0xC6 }, tap_key = {} }   -- as contractor_cover.luau comes
local COVER = { "dis_key", "dis_pad", "tap_key", "tap_pad" }   -- what contractor_cover.luau reads
local saved = {}        -- id -> list: what was set on the CONTROLS page
local hit, was = {}, {}
local cap = nil         -- the binding being set: { slot, t, armed, got, held }
local note = nil       -- { words, on a key another uses, the row they are about }
local send = false      -- contractor_cover.luau is to be told
local log = function(_) end
local MINE = { "open_pad", "open_key", "open_key2", "anywhere", "aim_pad", "aim_key" }

function M.get(id)
	return saved[id] or DEF[id] or {}
end
local function same(a, b)
	if #a ~= #b or #a == 0 then
		return false
	end
	for _, c in a do
		if not table.find(b, c) then
			return false
		end
	end
	return true
end
-- The other bindings on the same keys.
local function clash(s)
	local mine, other = M.get(s.id), nil
	for _, o in SLOTS do
		if o ~= s and o.pad == s.pad and same(mine, M.get(o.id)) then
			other = o.label
		end
	end
	return other
end

local function store()
	local t = {}
	for id, list in saved do
		t[id] = M.str(list)
	end
	pcall(vise.storage.set, "keys", t)
	send = true
end

-- contractor.luau: the defaults from its CONFIG, then what was set in an earlier game.
function M.owner(CONFIG, logf)
	log = logf or log
	DEF.open_pad = M.parse({ CONFIG.pad_open })
	local ko = type(CONFIG.keys_open) == "table" and CONFIG.keys_open or {}
	DEF.open_key, DEF.open_key2 = M.parse({ ko[1] }), M.parse({ ko[2] })
	DEF.anywhere = M.parse({ CONFIG.key_anywhere })
	DEF.aim_pad, DEF.aim_key = {}, {}
	for _, c in type(CONFIG.aim_keys) == "table" and CONFIG.aim_keys or {} do
		local id = (type(c) == "number" and is_pad(c)) and "aim_pad" or "aim_key"
		if #DEF[id] == 0 then
			DEF[id] = M.parse({ c })
		end
	end
	local ok, kept = pcall(vise.storage.get, "keys")
	if ok and type(kept) == "table" then
		for id, s in kept do
			if BY_ID[id] ~= nil and type(s) == "string" then
				saved[id] = M.parse(s)
			end
		end
	end
	-- contractor_cover.luau says what its CONFIG has, and is told what was set here.
	pcall(vise.events.on, "contractor_keys_ask", function(t)
		if type(t) == "table" then
			for _, id in COVER do
				if t[id] ~= nil then
					DEF[id] = M.parse(t[id])
				end
			end
		end
		send = true
	end)
	send = true
end

-- Every tick, before anything reads a key: which bindings went down this tick, and the one being
-- set. Gives back "set" when a binding changed or setting one ended, true when only the page's
-- words did, else nil.
function M.step(dt)
	if send then
		send = false
		local t = {}
		for _, id in COVER do
			t[id] = saved[id] and M.str(saved[id])
		end
		pcall(vise.events.emit, "contractor_keys", t)
	end
	for _, id in MINE do
		local now = M.held(M.get(id))
		hit[id] = now and not was[id]
		was[id] = now
	end
	if cap == nil then
		return nil
	end
	cap.t += dt
	local now = {}
	for _, c in cap.slot.pad and PAD_SCAN or KEY_SCAN do
		if key_down(c) then
			now[#now + 1] = c
		end
	end
	local clear = key_down(BACKSPACE)
	local s = cap.slot
	if not cap.armed then
		-- What picked the row (A, Enter) is let go first.
		if #now == 0 and not clear and cap.t > 0.25 then
			cap.armed, cap.t = true, 0
		elseif cap.t > 10 then
			note, cap = { "NADA FOI ALTERADO.", false, s.row }, nil
			return "set"
		end
		return nil
	end
	local result = nil
	if clear then
		saved[s.id] = {}
		result = s.label .. " AGORA É NENHUM."
	else
		for _, c in now do
			if #cap.got < 2 and not table.find(cap.got, c) then
				table.insert(cap.got, c)
			end
		end
		if #cap.got > 0 and #now > 0 then
			cap.held += dt
		end
		if #cap.got > 0 and (#now == 0 or cap.held > 2.5) then
			saved[s.id] = cap.got
			result = s.label .. " AGORA É " .. M.name(cap.got) .. "."
		elseif #cap.got == 0 and cap.t > 10 then
			note, cap = { "NADA FOI ALTERADO.", false, s.row }, nil
			return "set"
		end
	end
	if result == nil then
		local shown = M.name(cap.got)
		if shown ~= cap.shown then
			cap.shown = shown
			return true
		end
		return nil
	end
	local other = clash(s)
	note = { result .. (other and (" " .. other .. " TAMBÉM USA ESSA.") or " SALVO."), other ~= nil, s.row }
	log("controls: " .. s.id .. " = " .. (M.name(M.get(s.id)) or "none"))
	cap = nil
	store()
	return "set"
end

function M.hit(id)
	return hit[id] == true
end
function M.down(id)
	return M.held(M.get(id))
end
function M.busy()
	return cap ~= nil
end
function M.cancel()
	cap = nil
end

-- The game's control the app's prompt on the phone shows: the open button's, if the game has one.
local CONTROL = { [0xC7] = "input_frontend_rb", [0xC5] = "input_frontend_x", [0xC6] = "input_frontend_y",
	[0xCB] = "input_frontend_up", [0xCC] = "input_frontend_down", [0xCD] = "input_frontend_left",
	[0xCE] = "input_frontend_right" }
function M.control(default)
	local list = M.get("open_pad")
	if #list ~= 1 then
		return nil
	end
	if same(list, DEF.open_pad) then
		return default
	end
	return CONTROL[list[1]]
end

-- ---- The CONTROLS page -----------------------------------------------------------------------
-- The game's list: a row per binding, RESET ALL, BACK.
function M.rows()
	local rows, acts = {}, {}
	for i, s in SLOTS do
		rows[i] = s.label .. ": " .. ((cap and cap.slot == s) and "..." or (M.name(M.get(s.id)) or "NENHUM"))
		acts[i] = "ctl"
	end
	rows[RESET_ROW], acts[RESET_ROW] = "RESTAURAR TUDO", "ctl"
	rows[BACK_ROW], acts[BACK_ROW] = "VOLTAR", "go:more"
	return rows, acts
end

-- A row picked: set that binding, or put them all back.
function M.pick(row)
	local s = SLOTS[row]
	if s ~= nil then
		cap, note = { slot = s, t = 0, armed = false, got = {}, held = 0 }, nil
	elseif row == RESET_ROW then
		saved, cap = {}, nil
		note = { "TODAS AS TECLAS E BOTÕES VOLTARAM AO PADRÃO.", false, RESET_ROW }
		log("controls: back to the defaults")
		store()
	end
end

-- For the phone's display: the rows (label, value, on a key another uses), the words under them.
function M.view(sel)
	local rows = {}
	for i, s in SLOTS do
		local busy = cap ~= nil and cap.slot == s
		rows[i] = { s.label, busy and (cap.shown or "...") or (M.name(M.get(s.id)) or "NENHUM"), not busy and clash(s) ~= nil }
	end
	rows[RESET_ROW] = { "RESTAURAR TUDO", "" }
	rows[BACK_ROW] = { "VOLTAR", "" }
	local v = { rows = rows, warn = false }
	if cap ~= nil then
		v.cap = cap.shown or (cap.armed and "PRESSIONE AGORA" or "SOLTE...")
		v.note = (cap.slot.pad and "PRESSIONE O BOTÃO DESEJADO NO CONTROLE" or "PRESSIONE A TECLA DESEJADA")
			.. ", OU DOIS JUNTOS, E SOLTE. BACKSPACE: NENHUM. 10S SEM NADA: CANCELA."
	elseif note ~= nil and note[3] == sel then
		v.note, v.warn = note[1], note[2]
	else
		local s = SLOTS[sel or 0]
		v.note = s and s.what or (sel == RESET_ROW and "RESTAURA TODAS AS TECLAS E BOTÕES AO PADRÃO." or "VOLTAR PARA MAIS.")
		if s ~= nil and clash(s) ~= nil then
			v.note, v.warn = clash(s) .. " ESTÁ NA MESMA TECLA.", true
		end
	end
	return v
end
-- The home page's summary: { what, keys } lines.
function M.summary()
	local function both(a, b, c)
		local t = {}
		for _, id in { a, b, c } do
			local n = id and M.name(M.get(id))
			if n ~= nil then
				t[#t + 1] = n
			end
		end
		return #t > 0 and table.concat(t, " / ") or "NENHUM"
	end
	return {
		{ "ABRIR APP", both("open_pad", "open_key", "open_key2") },
		{ "SEM CEL.", both("anywhere") },
		{ "VER NOME", both("aim_pad", "aim_key") },
		{ "DISFARCE", both("dis_pad", "dis_key") },
		{ "TOQUE", both("tap_pad", "tap_key") },
	}
end

M.ROWS = BACK_ROW
return M
