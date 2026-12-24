-- The Contractor app's MORE pages (for contractor.luau and lib\contractor_screen.luau): MORE, the
-- last row of the first list, and what it holds: CONTROLS (lib\contractor_keys.luau), HOW TO PLAY
-- and ABOUT. After editing, save contractor.luau too so it reloads with this file.
local M = {}
local KEYS = nil

M.VERSION = "2.0 BETA 9.1 PT-BR"
M.pages = { more = true, controls = true, guide = true, about = true }
M.opts = { disguise_tip = true }   -- the switches on MORE, kept between games (vise.storage "options")

-- MORE's rows: { words, page, icon, what the row is }. A page of "opt:<name>" is a switch on MORE
-- itself: picking it turns M.opts[name] on or off (M.opt), its words get ": ON" or ": OFF".
M.ITEMS = {
	{ "CONTROLES", "controls", "controls", "TODAS AS TECLAS E BOTÕES DO MOD, CONFIGURADOS AO SEU GOSTO E SALVOS PARA O PRÓXIMO JOGO." },
	{ "DICA DISFARCE", "opt:disguise_tip", "controls", "O AVISO QUE MOSTRA A TECLA PARA ROUBAR ROUPAS PERTO DE UM CORPO. DESL.: SEM AVISO; A TECLA AINDA FUNCIONA." },
	{ "COMO JOGAR", "guide", "record", "OS SERVIÇOS, OS DISFARCES E O PAGAMENTO, EM RESUMO." },
	{ "SOBRE", "about", "about", "QUEM FEZ, A VERSÃO E ONDE REPORTAR PROBLEMAS." },
}

-- What the switches are, told to contractor_cover.luau (it keeps its own copy for the next load).
local function tell()
	pcall(vise.events.emit, "contractor_options", { disguise_tip = M.opts.disguise_tip })
end
function M.init(keys)
	KEYS = keys
	local ok, kept = pcall(vise.storage.get, "options")
	if ok and type(kept) == "table" and kept.disguise_tip == false then
		M.opts.disguise_tip = false
	end
	pcall(vise.events.on, "contractor_options_ask", function()
		tell()
	end)
	tell()
end

-- A switch picked on MORE (its act "opt:<name>"): turned over, kept, told. False for any other act.
function M.opt(act)
	local name = string.match(tostring(act), "^opt:(.+)$")
	if name == nil then
		return false
	end
	M.opts[name] = M.opts[name] == false
	pcall(vise.storage.set, "options", { disguise_tip = M.opts.disguise_tip })
	tell()
	vise.log("contractor: options: " .. name .. (M.opts[name] and " on" or " off"))
	return true
end

-- One of the story's named characters (lib\contractor_story.luau): never a contract's mark.
local ok_story, STORY = pcall(require, "contractor_story")
if not ok_story or type(STORY) ~= "table" then
	STORY = nil
end
function M.story(h)
	return STORY ~= nil and STORY.name(h) ~= nil
end

-- The game's list for a page: its rows and what each does ("go:<page>", "home", "ctl").
function M.rows(page)
	if page == "controls" then
		return KEYS.rows()
	elseif page == "more" then
		local rows, acts = {}, {}
		for i, it in M.ITEMS do
			rows[i], acts[i] = M.words(it), string.find(it[2], "^opt:") and it[2] or ("go:" .. it[2])
		end
		table.insert(rows, "VOLTAR")
		table.insert(acts, "home")
		return rows, acts
	end
	return { "VOLTAR" }, { "go:more" }
end

-- A row's words, with a switch's ON or OFF.
function M.words(it)
	local name = string.match(it[2], "^opt:(.+)$")
	if name == nil then
		return it[1]
	end
	return it[1] .. ": " .. (M.opts[name] == false and "DESL" or "LIG")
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
	return n or "SUA TECLA"
end

-- HOW TO PLAY: its paragraphs, with the keys as they are set now.
function M.guide()
	return {
		"1. PEGUE O CELULAR E ABRA O APP (" .. key("open_pad", "open_key") .. ", OU PELO ÍCONE).",
		"2. ESCOLHA UM DOSSIÊ E ACEITE. A ÁREA VAI PARA O MAPA; LOCALIZAR ALVO MOSTRA ONDE ELE ESTÁ.",
		"3. CUMPRA O SERVIÇO, SAIA DE PERTO DO CORPO E FUJA DA POLÍCIA PARA RECEBER.",
		"4. DERRUBE ALGUÉM DO SEU SEXO E SEGURE " .. key("dis_pad", "dis_key")
			.. " PERTO DELE: PEGUE A ROUPA E A POLÍCIA PERDE SUA DESCRIÇÃO.",
		"5. SERVIÇO LIMPO PAGA MAIS. FECHE DOSSIÊS PARA ABRIR NOVOS E SUBIR DE RANQUE.",
	}
end

-- ABOUT: { label, value } lines.
function M.about()
	return {
		{ "VERSÃO", M.VERSION },
		{ "AUTOR", "ZAZATSAR" },
		{ "TRADUÇÃO", "MARKUS CORAZZIONE" },
		{ "LICENÇA", "GPL-3.0, CÓDIGO ABERTO" },
		{ "REQUER", "VODKA E VISE" },
	}
end
M.SITE = "GITHUB.COM/ZAZATSAR/THE-CONTRACTOR"

return M
