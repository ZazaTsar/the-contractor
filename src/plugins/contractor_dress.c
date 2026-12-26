// contractor-dress.asi: puts the player in a disguise and keeps their own body, head and hair.
//
// Why a plugin: a script can dress the player only in an outfit look on its own, and the game
// then draws the outfit with no body under it (a grey mannequin: VODKA, 12 Dec 2026). The game's
// wardrobe does it otherwise: it takes the lead's body pieces (the "base" slot of their outfit
// record), adds the clothes' pieces, has its composer make one look of them, and dresses the ped
// in that. That composer is not open to scripts, so this plugin calls it, the way the
// Protagonist Swap Mod (GPL, its wears.rs) does for its base skin: the same routines, the same
// arguments, on the game's own thread, under the game's lock for the composer.
//
// How it is asked (contractor_cover.luau):
//   1. a vise.log line:  contractor_dress: <id> <character hex> <outfit look, 24 hex digits>
//                        contractor_dress: <id> <character hex> back     (your own clothes again)
//                        contractor_dress: <id> <character hex> wear <kit>:<variant> ...  (those pieces)
//      "wear" (version 6): the clothes are the pieces listed, 8 hex digits each half, at most 11 to
//      a line; more come first in "add" lines with the same id (contractor_dress: <id> <hex> add ...).
//      "back": the lead's own body with the outfit their record says they wear (the save's, the
//      wardrobe's), made the same way.
//   2. then, every tick until answered, vise.input.is_key_down(0xE8). VK 0xE8 is unassigned in
//      Windows. This plugin takes the key routine of vise-luau.asi (as drug-inv.asi does for the
//      controller; each passes on what is not theirs), so the job runs on the script's own thread.
// The answer is in a block at a fixed address, marked "CNTRDRS1" (read with vise.memory.read):
//   0x00 "CNTRDRS1"  0x08 u32 version  0x0C u32 id answered last  0x10 u32 requests seen
//   0x14 u32 result (1 dressed, 2 refused, 3 own clothes back, 4 the lead plays as someone else,
//        5 the lead's body is still someone else's: switched back in the swap mod since the start)
//   0x18 u32 body pieces  0x1C u32 clothes pieces  0x20 u32 1 once the key routine is ours
//   0x24 u32 1 once the game is found  0x30 char[16] with result 4 or 5: who the lead plays /
//        played as (5: may be empty when only the body check found it)
// Version 2: result 4 (the Protagonist Swap Mod's settings are read; disguises are for Lucia and
// Jason as themselves).
// Version 3: result 5. The swap mod puts a character's body in the lead's record when the game
// starts, and switching back in its F5 menu changes only the clothes: until the next start the
// lead's body is still that character's (seen 13 Dec: "Lucia as Mandy" at the start, herself from
// 00:56, and her base kept Mandy's 37 pieces). So the settings are read once at load as well, and
// Lucia's base is checked for her own parts; either one refuses with result 5 ("restart").
// Version 4: the game refuses the first dress in a newly made look and takes the same request a
// moment later (13 Dec, 4 of 4 times: refused, then taken on the player's next try). A refused
// dress is now tried again by the plugin itself, every RETRY_MS, up to RETRIES times, before
// it answers; the script keeps asking (is_key_down 0xE8) until then.
// Version 5: every look is made in a state of its own. With one state emptied and filled again,
// the pieces of the disguises before stayed in it (13 Dec: the looks made held 31, then 37, then
// 46 pieces: 25 of the body and every disguise's clothes), so a second disguise came out mixed.
// A state is given back once the look made after it is worn. A retry dresses the same look again
// (as the swap mod does: "a look just made is at times not taken in the same frame") instead of
// making a new one. The log says how many pieces each state holds.
// Version 6: "wear": the clothes are given piece by piece (kit and variant, as the game lists what
// a ped wears) instead of as an outfit look, so the player can be put in the very garments, cut and
// colours a body wears (13 Dec: people in the street wear such pieces; the same pieces the game's
// composer makes looks of). The body is still the record's base slot (13 Dec: all of its pieces are
// the body's own, "managed" kits: head, hair, skin; none is a garment), so nothing of the clothes
// worn before stays.
// Version 8: Lucia's body is only checked for her own parts when the Protagonist Swap Mod is
// installed (its settings file is there). A character made with Modmee has other parts too, and
// was refused as "still someone else's" (16 Dec); she is dressed as she is.
// Version 7: "request" (whole looks, contractor_cover.luau's characters):
//                        contractor_dress: <id> <character hex> request <collection hex>
//   The script fills an outfit collection with natives (MISC::_REQUEST_OUTFIT_COLLECTION,
//   _INSERT_OUTFIT_COLLECTION_ITEM: another adult's head, skin and body, and clothes). The game
//   only loads a collection when its own outfit request routine is called on it, which scripts
//   cannot reach; and it leaves out any piece whose content tag is not switched on (the set it
//   fills from the played lead's own body). So this job switches on the tag of every piece in the
//   collection (the game's own switch) and asks for the collection, as the game does for a lead's
//   outfit. The script then waits for MISC::_HAS_OUTFIT_REQUEST_LOADED and puts the look on with
//   INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED. Result 6 asked for (0x18: tags switched on now,
//   0x1C: pieces in the collection), 7 refused. The tags stay on (they only let pieces on).
//   Method (the request routine, the content tags, request then apply): from Modmee Character
//   Editor (GPL-3.0), which credits Z-ROX: credit KLVS and Z-ROX. No code of either is used.
// Every step goes to bin\contractor-dress.log. Game build 1.0.2.1 only (checked by its PE header
// and by the first bytes of every routine called); anything else and it does nothing.

#include <windows.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#define VERSION 8
#define MAGIC_KEY 0xE8

static const uint64_t SPOTS[] = { 0x5D0000000000ull, 0x4D0000000000ull, 0x3D0000000000ull, 0x2D0000000000ull };
static volatile uint8_t *B = NULL;
static wchar_t g_dir[MAX_PATH];
static uintptr_t game = 0;

// ---- the game, build 1.0.2.1 (COFF time stamp 0x6AF783D4) --------------------------------------
#define GAME_STAMP 0x6AF783D4u
#define GAME_SIZE 0x0B06D000u
#define R_ALLOC 0x01AD8D40      // a state is given:      (u32 *out, u8 *reused, u8 kind = 1)
#define R_RELEASE 0x01AD8A70    // and given back:        (u32 state)
#define R_CLEAR 0x027750B0      // emptied:               (u32 state)
#define R_ADD 0x01D8E120        // one piece added:       (const u32 pair[2], u32 state, u8, u8) -> u8
#define R_ENTRY 0x02772490      // its entry:             (u32 state) -> entry (look at +0, count +0x4C, pairs +0x50)
#define R_RECOMPUTE 0x027743B0  // entry worked out again (entry)
#define R_MAKE 0x007A0E80       // made into a look:      (u8 out[16], entry, u8 1, place[16], block[32], block[32])
#define R_ADD_LOOK 0x02775560   // a whole look added:    (u32 state, const u8 *look, u8 0, u32 0) -> u8
#define R_LOCK 0x00004B40       // the composer's lock:   (void *lock)
#define R_UNLOCK 0x04D9DAB0
#define R_RECORD_OF 0x02778940  // outfit record of a look: (const u8 *look) -> record (token at +0x3D8)
#define R_DRESS 0x019E4E60      // dress a ped at once:   (ped, const u8 *look, u8 mode, u64 token, block, block) -> u8
#define R_REQUEST 0x027993D0    // ask for a state's pieces: (u32 state, i32 owner 6, const u64 a[4], const u64 b[4]) -> u8
                                //   (takes the composer's lock itself: never called under it)
#define R_CT_OF 0x03E49960      // a piece's entry:       (u32 kit, u32 variant, u32 0) -> entry (content tag at +8)
#define R_CT_ON 0x02776A40      // a content tag on:      (u64 tag) (does nothing for one already on)
#define CT_WOMEN_LOWER 0xE70F1EC058679A99ull   // left to the game: the women's lower layer, worn only with it
#define D_THE_LOCK 0x07895AB8
#define D_RECORDS 0x078ABA10    // the leads' outfit records: pointer, then u16 count at +8; 0x948 bytes each
#define D_LOCAL_PLAYER 0x0AB56E38
#define RECORD_SIZE 0x948
#define BASE_NAME 0x3DB5F65Au   // the record slot that holds the lead's body pieces

static const struct { uint32_t rva; uint8_t bytes[8]; } CODE[] = {
    { R_ALLOC, { 0x56, 0x57, 0x53, 0x48, 0x83, 0xEC, 0x20, 0x48 } },
    { R_RELEASE, { 0x56, 0x48, 0x83, 0xEC, 0x20, 0x89, 0xCE, 0x48 } },
    { R_CLEAR, { 0x56, 0x48, 0x83, 0xEC, 0x20, 0x89, 0xCE, 0x48 } },
    { R_ADD, { 0x41, 0x57, 0x41, 0x56, 0x41, 0x55, 0x41, 0x54 } },
    { R_ENTRY, { 0x0F, 0xB7, 0xC1, 0x3B, 0x05, 0x3B, 0x10, 0x13 } },
    { R_RECOMPUTE, { 0x56, 0x57, 0x53, 0x48, 0x83, 0xEC, 0x20, 0xC6 } },
    { R_MAKE, { 0x56, 0x57, 0x48, 0x83, 0xEC, 0x78, 0x4C, 0x89 } },
    { R_ADD_LOOK, { 0x41, 0x57, 0x41, 0x56, 0x41, 0x55, 0x41, 0x54 } },
    { R_LOCK, { 0x41, 0x57, 0x41, 0x56, 0x56, 0x57, 0x55, 0x53 } },
    { R_UNLOCK, { 0x48, 0x8B, 0x01, 0xFF, 0x49, 0x10, 0x75, 0x2A } },
    { R_RECORD_OF, { 0x56, 0x57, 0x53, 0x48, 0x83, 0xEC, 0x30, 0x48 } },
    { R_DRESS, { 0x56, 0x57, 0x53, 0x48, 0x81, 0xEC, 0x90, 0x00 } },
    { R_REQUEST, { 0x41, 0x56, 0x56, 0x57, 0x53, 0x48, 0x81, 0xEC } },
    { R_CT_OF, { 0x56, 0x57, 0x53, 0x48, 0x83, 0xEC, 0x20, 0x89 } },
    { R_CT_ON, { 0x41, 0x57, 0x41, 0x56, 0x56, 0x57, 0x53, 0x48 } },
};

typedef void (*fn_alloc)(uint32_t *out, uint8_t *reused, uint8_t kind);
typedef void (*fn_state)(uint32_t state);
typedef uint8_t (*fn_add)(const uint32_t *pair, uint32_t state, uint8_t a, uint8_t b);
typedef uint64_t (*fn_entry)(uint32_t state);
typedef void (*fn_recompute)(uint64_t entry);
typedef void (*fn_make)(uint8_t *out, uint64_t entry, uint8_t one, const uint8_t *place, const uint8_t *b0, const uint8_t *b1);
typedef uint8_t (*fn_add_look)(uint32_t state, const uint8_t *look, uint8_t a, uint32_t b);
typedef void (*fn_lock)(uintptr_t lock);
typedef uint64_t (*fn_record_of)(const uint8_t *look);
typedef uint8_t (*fn_request)(uint32_t state, int32_t owner, const uint64_t *a, const uint64_t *b);
typedef uint64_t (*fn_ct_of)(uint32_t kit, uint32_t variant, uint32_t zero);
typedef void (*fn_ct_on)(uint64_t tag);
typedef uint8_t (*fn_dress)(uint64_t ped, const uint8_t *look, uint8_t mode, uint64_t token, const uint8_t *b0, const uint8_t *b1);
#define AT(t, rva) ((t)(game + (rva)))

// Lucia's own body parts (component hashes; from the swap mod's LUCIA_BODY): a base said to be
// hers must hold some of them.
static const uint32_t LUCIA_BODY[] = {
    0x0156dbab, 0x06bed6f8, 0x07d27af3, 0x144e6ee3, 0x1c2a333b, 0x1da907af, 0x202cc73f, 0x343c3d48, 0x4086335a, 0x492eee75,
    0x49400ca6, 0x5ba5864b, 0x5ca56403, 0x5f6891a8, 0x6675a3a8, 0x998d7603, 0x9b098d4e, 0xa4ee28a8, 0xabc637da, 0xb6693d58,
    0xc4a50ff5, 0xc692bc3f, 0xcd0b9b15, 0xdc180dce, 0xdd500b66, 0xdde93772, 0xf0585a87, 0xf4bb0664,
};
#define LUCIA 0xD058819Fu
#define JASON 0x072B3FF4u

// ---- small things ------------------------------------------------------------------------------
static void say(const char *fmt, ...)
{
    char text[700];
    va_list a;
    va_start(a, fmt);
    vsnprintf(text, sizeof text, fmt, a);
    va_end(a);
    wchar_t path[MAX_PATH];
    _snwprintf(path, MAX_PATH, L"%lscontractor-dress.log", g_dir);
    FILE *f = _wfopen(path, L"ab");
    if (f) {
        SYSTEMTIME t;
        GetLocalTime(&t);
        fprintf(f, "%02d:%02d:%02d %s\r\n", t.wHour, t.wMinute, t.wSecond, text);
        fclose(f);
    }
}

static int peek(uintptr_t at, void *to, size_t n)
{
    SIZE_T got = 0;
    return at >= 0x10000 && ReadProcessMemory(GetCurrentProcess(), (LPCVOID)at, to, n, &got) && got == n;
}
static uint32_t peek32(uintptr_t at, int *ok)
{
    uint32_t v = 0;
    if (!peek(at, &v, 4))
        *ok = 0;
    return v;
}
static uint64_t peek64(uintptr_t at, int *ok)
{
    uint64_t v = 0;
    if (!peek(at, &v, 8))
        *ok = 0;
    return v;
}
static void put32(size_t off, uint32_t v) { *(volatile uint32_t *)(B + off) = v; }
static uint32_t get32(size_t off) { return *(volatile uint32_t *)(B + off); }

// ---- finding the game --------------------------------------------------------------------------
static int is_game_header(uintptr_t base)
{
    uint8_t h[0x400];
    if (!peek(base, h, sizeof h) || h[0] != 'M' || h[1] != 'Z')
        return 0;
    uint32_t pe = *(uint32_t *)(h + 0x3C);
    if (pe + 24 + 60 > sizeof h || memcmp(h + pe, "PE\0\0", 4) != 0)
        return 0;
    return *(uint16_t *)(h + pe + 4) == 0x8664 && *(uint32_t *)(h + pe + 8) == GAME_STAMP &&
           *(uint32_t *)(h + pe + 24 + 56) == GAME_SIZE;
}

static int code_ok(uintptr_t base)
{
    for (size_t i = 0; i < sizeof CODE / sizeof CODE[0]; i++) {
        uint8_t b[8];
        if (!peek(base + CODE[i].rva, b, 8) || memcmp(b, CODE[i].bytes, 8) != 0)
            return 0;
    }
    return 1;
}

static uintptr_t find_game(void)
{
    MEMORY_BASIC_INFORMATION mi;
    uintptr_t addr = 0x10000;
    while (addr < 0x7FFFFFFF0000ull && VirtualQuery((LPCVOID)addr, &mi, sizeof mi)) {
        uintptr_t base = (uintptr_t)mi.BaseAddress, next = base + mi.RegionSize;
        if (mi.State == MEM_COMMIT && !(mi.Protect & (PAGE_NOACCESS | PAGE_GUARD)) && mi.RegionSize >= 0x1000 &&
            is_game_header(base) && code_ok(base))
            return base;
        if (next <= addr)
            break;
        addr = next;
    }
    return 0;
}

// ---- the job -----------------------------------------------------------------------------------
#define MAX_PIECES 160
typedef struct { uint32_t c, v; } Piece;

static CRITICAL_SECTION cs;
#define MAX_WEAR 32
static struct { uint32_t id, who, back, request; uint8_t look[12]; int n_wear; Piece wear[MAX_WEAR]; } want, doing;
static uint32_t answered = 0;
#define RETRIES 10
#define RETRY_MS 400
static uint32_t retry_id = 0, tries = 0;   // a refused request being tried again, and how often so far
static ULONGLONG retry_at = 0;
static uint32_t made_state = 0;          // the state the look in `made` lives in (just made)
static uint32_t worn_state = 0;          // the state of the look the player wears (ours), or 0
static uint32_t spare[8];                // states to give back at the next job, under the lock
static int n_spare = 0;
static int made_pieces = 0;              // how many pieces the state of the look just made holds
static __declspec(align(16)) uint8_t made[16];   // the look the player is dressed in (must stay put)

// The pieces of a state's entry (count at +0x4C, the pairs behind +0x50).
static int entry_pieces(uint64_t entry, Piece *out, int room)
{
    int ok = 1;
    uint32_t n = peek32((uintptr_t)entry + 0x4C, &ok);
    uint64_t pairs = peek64((uintptr_t)entry + 0x50, &ok);
    if (!ok || n == 0 || (int)n > room || pairs < 0x10000)
        return ok && n == 0 ? 0 : -1;
    if (!peek((uintptr_t)pairs, out, n * sizeof(Piece)))
        return -1;
    return (int)n;
}

// The record of the lead `who` (Lucia or Jason): its address, or 0.
static uintptr_t record_of_lead(uint32_t who)
{
    int ok = 1;
    uint64_t records = peek64(game + D_RECORDS, &ok);
    uint32_t count = peek32(game + D_RECORDS + 8, &ok) & 0xFFFF;
    if (!ok || records < 0x10000 || count > 8)
        return 0;
    for (uint32_t i = 0; i < count; i++) {
        uintptr_t r = (uintptr_t)records + i * RECORD_SIZE;
        if (peek32(r, &ok) == who && ok)
            return r;
    }
    return 0;
}

// The state handle in the record's slot named `name`, or 0.
static uint32_t slot_state(uintptr_t record, uint32_t name)
{
    int ok = 1;
    uint64_t slots = peek64(record + 0x10, &ok);
    uint32_t n = peek32(record + 0x18, &ok) & 0xFFFF;
    if (!ok || slots < 0x10000 || n > 64)
        return 0;
    for (uint32_t i = 0; i < n; i++) {
        uint32_t e[4];
        if (peek((uintptr_t)slots + i * 16, e, sizeof e) && e[0] == name)
            return e[1];
    }
    return 0;
}

static int is_lucia_body(const Piece *p, int n)
{
    int hits = 0;
    for (int i = 0; i < n; i++)
        for (size_t j = 0; j < sizeof LUCIA_BODY / sizeof LUCIA_BODY[0]; j++)
            if (p[i].c == LUCIA_BODY[j])
                hits++;
    return hits;
}

// Dresses the player in `look` at once (mode 2), as the game's wardrobe does.
static int dress_player(const uint8_t *look, const char *what)
{
    int ok = 1;
    uint64_t ped = peek64(game + D_LOCAL_PLAYER, &ok);
    if (!ok || ped < 0x10000) {
        say("  no player ped to dress");
        return 0;
    }
    uint64_t record = AT(fn_record_of, R_RECORD_OF)(look);
    uint64_t token = record >= 0x10000 ? peek64((uintptr_t)record + 0x3D8, &ok) : 0;
    if (record < 0x10000 || !ok) {
        say("  the outfit record of %s was not found: not dressed", what);
        return 0;
    }
    __declspec(align(16)) uint8_t blocks[2][32];
    memset(blocks, 0, sizeof blocks);
    uint8_t done = AT(fn_dress, R_DRESS)(ped, look, 2, token, blocks[0], blocks[1]);
    say("  the player (ped 0x%llx) was dressed in %s: %s", (unsigned long long)ped, what, done ? "taken" : "refused");
    return done != 0;
}

// Body + clothes into our state, made into a look. Under the composer's lock. 0: nothing made.
static int compose(uint32_t base_state, const uint8_t *outfit, uint32_t clothes_state, const Piece *wear, int n_wear,
                   int *n_body, int *n_clothes)
{
    fn_lock lock = AT(fn_lock, R_LOCK), unlock = AT(fn_lock, R_UNLOCK);
    uintptr_t the_lock = game + D_THE_LOCK;
    static Piece body[MAX_PIECES], clothes[MAX_PIECES], all[MAX_PIECES * 2];
    int nb = -1, nc = -1, na = 0, result = 0;
    uint32_t filed = 0;

    lock(the_lock);
    __try {
        // States of looks no longer worn: given back now.
        while (n_spare > 0) {
            uint32_t old = spare[--n_spare];
            AT(fn_state, R_CLEAR)(old);
            AT(fn_state, R_RELEASE)(old);
        }
        made_state = 0, made_pieces = 0;
        // The body: the record's base slot, as the game's wardrobe merges it.
        uint64_t e = AT(fn_entry, R_ENTRY)(base_state);
        if (e >= 0x10000) {
            int ok = 1;
            nb = entry_pieces(e, body, MAX_PIECES);
            filed = peek32((uintptr_t)e + 4, &ok);
        }
        // The clothes: the outfit's look taken apart in a state of its own (given back after).
        uint32_t tmp = 0;
        uint8_t reused = 0;
        if (wear) {
            nc = 0;
            for (int i = 0; i < n_wear && nc < MAX_PIECES; i++)
                clothes[nc++] = wear[i];
        } else if (!outfit) {
            uint64_t ce = clothes_state ? AT(fn_entry, R_ENTRY)(clothes_state) : 0;
            if (ce >= 0x10000)
                nc = entry_pieces(ce, clothes, MAX_PIECES);
        } else {
            AT(fn_alloc, R_ALLOC)(&tmp, &reused, 1);
        }
        if (outfit && tmp != 0 && tmp != 0xFFFFFFFFu) {
            AT(fn_state, R_CLEAR)(tmp);
            AT(fn_add_look, R_ADD_LOOK)(tmp, outfit, 0, 0);
            uint64_t te = AT(fn_entry, R_ENTRY)(tmp);
            if (te >= 0x10000)
                nc = entry_pieces(te, clothes, MAX_PIECES);
            AT(fn_state, R_CLEAR)(tmp);
            AT(fn_state, R_RELEASE)(tmp);
        }
        *n_body = nb, *n_clothes = nc;
        if (nb >= 8 && nc >= 1) {
            // Body first; a garment for a part the body already fills takes its place.
            for (int i = 0; i < nb; i++)
                all[na++] = body[i];
            for (int i = 0; i < nc; i++) {
                int j = 0;
                while (j < na && all[j].c != clothes[i].c)
                    j++;
                if (j < na)
                    all[j] = clothes[i];
                else
                    all[na++] = clothes[i];
            }
            // A state of its own for this look (see version 5); the one worn before is given back
            // once this one is worn.
            uint32_t st = 0;
            AT(fn_alloc, R_ALLOC)(&st, &reused, 1);
            if (st != 0 && st != 0xFFFFFFFFu) {
                AT(fn_state, R_CLEAR)(st);
                for (int i = 0; i < na; i++) {
                    uint32_t pair[2] = { all[i].c, all[i].v };
                    AT(fn_add, R_ADD)(pair, st, 0, 0);
                }
                uint64_t me = AT(fn_entry, R_ENTRY)(st);
                int ok = 1;
                uint32_t id_filed = me >= 0x10000 ? peek32((uintptr_t)me + 4, &ok) : 0;
                made_pieces = me >= 0x10000 ? (int)peek32((uintptr_t)me + 0x4C, &ok) : -1;
                if (me >= 0x10000 && ok && made_pieces > 0 && made_pieces <= na) {
                    if (id_filed == 0)
                        *(volatile uint32_t *)((uintptr_t)me + 4) = (filed ? filed : 0x1139E2CEu) ^ 0x5A5A0016u;
                    __declspec(align(16)) uint8_t place[16];
                    __declspec(align(16)) uint8_t blocks[2][32];
                    memset(place, 0, sizeof place);
                    memset(blocks, 0, sizeof blocks);
                    memset(made, 0, sizeof made);
                    AT(fn_recompute, R_RECOMPUTE)(me);
                    AT(fn_make, R_MAKE)(made, me, 1, place, blocks[0], blocks[1]);
                    result = *(uint64_t *)made != 0 ? na : 0;
                }
                if (result) {
                    made_state = st;
                } else {
                    AT(fn_state, R_CLEAR)(st);
                    AT(fn_state, R_RELEASE)(st);
                }
            }
        }
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        say("  the composer faulted (code 0x%08lx); nothing was dressed", GetExceptionCode());
        result = 0;
    }
    unlock(the_lock);
    return result;
}

// Disguises are for Lucia and Jason as themselves. The Protagonist Swap Mod (beside the runner, or
// in its mods folder) can have a lead play as someone else: their outfit record then holds that
// character's look, not the lead's own body. Its settings file says so: "mod = on" and
// "lucia = <character>" / "jason = <character>". Returns the character's id (into `as`), or 0
// when the lead is themselves (or no swap mod is there).
static int swapped_as(uint32_t who, char *as, size_t room);
static char started_as[2][16];           // who each lead played as when the game started ("": themselves)

static int swapped_as(uint32_t who, char *as, size_t room)
{
    static const wchar_t *const FILES[] = { L"mods\\protagonist-swap.ini", L"protagonist-swap.ini" };
    const char *key = who == LUCIA ? "lucia" : "jason";
    for (size_t f = 0; f < sizeof FILES / sizeof FILES[0]; f++) {
        wchar_t path[MAX_PATH];
        _snwprintf(path, MAX_PATH, L"%ls%ls", g_dir, FILES[f]);
        FILE *in = _wfopen(path, L"rb");
        if (!in)
            continue;
        char line[512], mod[16] = "on", who_as[64] = "";
        while (fgets(line, sizeof line, in)) {
            char k[64], v[64];
            if (line[0] == ';' || line[0] == '#' || sscanf(line, " %63[a-z_] = %63[A-Za-z0-9_]", k, v) != 2)
                continue;
            if (strcmp(k, "mod") == 0)
                strncpy(mod, v, sizeof mod - 1);
            else if (strcmp(k, key) == 0)
                strncpy(who_as, v, sizeof who_as - 1);
        }
        fclose(in);
        if (_stricmp(mod, "off") == 0 || who_as[0] == 0 || _stricmp(who_as, key) == 0)
            return 0;
        strncpy(as, who_as, room - 1);
        as[room - 1] = 0;
        return 1;
    }
    return 0;
}

// The Protagonist Swap Mod is installed: one of its settings files is there.
static int swap_mod_here(void)
{
    static const wchar_t *const FILES[] = { L"mods\\protagonist-swap.ini", L"protagonist-swap.ini" };
    for (size_t f = 0; f < sizeof FILES / sizeof FILES[0]; f++) {
        wchar_t path[MAX_PATH];
        _snwprintf(path, MAX_PATH, L"%ls%ls", g_dir, FILES[f]);
        if (GetFileAttributesW(path) != INVALID_FILE_ATTRIBUTES)
            return 1;
    }
    return 0;
}

static void give_back(uint32_t st)
{
    if (st && n_spare < (int)(sizeof spare / sizeof spare[0]))
        spare[n_spare++] = st;
}

static int job_nb, job_nc;

static void answer(int result)
{
    put32(0x18, (uint32_t)(job_nb < 0 ? 0 : job_nb));
    put32(0x1C, (uint32_t)(job_nc < 0 ? 0 : job_nc));
    put32(0x14, (uint32_t)result);
    MemoryBarrier();
    put32(0x0C, doing.id);
}

// Dresses the player in the look in `made` and settles what comes of it: worn (its state is now
// the worn one, the one worn before is given back), refused with tries left (1: the job waits for
// the next try), or refused for good (the look's state is given back).
static int dress_made(int *result)
{
    int worn = 0, faulted = 0;
    __try {
        worn = dress_player(made, doing.back ? "their own clothes" : doing.n_wear ? "the pieces given" : "the disguise");
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        say("  dressing faulted (code 0x%08lx)", GetExceptionCode());
        faulted = 1;
    }
    if (worn) {
        *result = doing.back ? 3 : 1;
        if (worn_state && worn_state != made_state)
            give_back(worn_state);
        worn_state = made_state, made_state = 0;
        if (tries > 1)
            say("  taken on try %u", tries);
        retry_id = 0;
        return 0;
    }
    if (!faulted && tries < RETRIES) {
        say("  the game refused it (try %u of %d); the same look again in %d ms", tries, RETRIES, RETRY_MS);
        retry_id = doing.id;
        retry_at = GetTickCount64() + RETRY_MS;
        return 1;
    }
    give_back(made_state);
    made_state = 0, retry_id = 0;
    return 0;
}

// "request": every piece's content tag on, then the collection asked for (see version 7).
static void run_request(void)
{
    static Piece list[MAX_PIECES];
    int n = -1, tags = 0, asked = 0;
    AT(fn_lock, R_LOCK)(game + D_THE_LOCK);
    __try {
        uint64_t e = AT(fn_entry, R_ENTRY)(doing.request);
        n = e >= 0x10000 ? entry_pieces(e, list, MAX_PIECES) : -1;
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        n = -1;
    }
    AT(fn_lock, R_UNLOCK)(game + D_THE_LOCK);
    if (n <= 0) {
        say("request %u: collection 0x%x holds nothing readable; not asked for", doing.id, doing.request);
        job_nb = 0, job_nc = 0;
        answer(7);
        return;
    }
    __try {
        for (int i = 0; i < n; i++) {
            uint64_t entry = AT(fn_ct_of, R_CT_OF)(list[i].c, list[i].v, 0);
            int ok = 1;
            uint64_t tag = entry >= 0x10000 ? peek64((uintptr_t)entry + 8, &ok) : 0;
            if (ok && tag != 0 && tag != CT_WOMEN_LOWER) {
                AT(fn_ct_on, R_CT_ON)(tag);
                tags++;
            }
        }
        __declspec(align(32)) uint64_t a[4] = { 0 }, b[4] = { 0 };
        asked = AT(fn_request, R_REQUEST)(doing.request, 6, a, b) != 0;
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        say("  the request faulted (code 0x%08lx)", GetExceptionCode());
        asked = 0;
    }
    say("request %u: collection 0x%x, %d pieces, %d content tags on; asked for: %s", doing.id, doing.request, n,
        tags, asked ? "yes" : "refused");
    job_nb = tags, job_nc = n;
    answer(asked ? 6 : 7);
}

static void run_job(void)
{
    EnterCriticalSection(&cs);
    doing = want;
    LeaveCriticalSection(&cs);
    if (doing.id == 0)
        return;
    int again = doing.id == retry_id && doing.id == answered;
    if (doing.id == answered && !(again && GetTickCount64() >= retry_at))
        return;
    if (!again)
        retry_id = 0, tries = 0;
    tries++;
    answered = doing.id;
    if (doing.request) {
        run_request();
        return;
    }
    int result = 2, nb = 0, nc = 0;
    if (again) {
        // A retry: the look made on the first try, dressed again.
        result = 2;
        if (made_state != 0 && dress_made(&result))
            return;
        answer(result);
        return;
    }
    const char *name = doing.who == LUCIA ? "Lucia" : doing.who == JASON ? "Jason" : "?";
    uintptr_t record = record_of_lead(doing.who);
    char as[16] = "";
    memset((void *)(B + 0x30), 0, 16);
    if (doing.who != LUCIA && doing.who != JASON) {
        say("request %u: the player is neither Lucia nor Jason; nothing done", doing.id);
    } else if (swapped_as(doing.who, as, sizeof as)) {
        say("request %u: %s plays as %s (Protagonist Swap Mod); disguises are for %s as themselves: nothing done",
            doing.id, name, as, name);
        memcpy((void *)(B + 0x30), as, strlen(as));
        result = 4;
    } else if (started_as[doing.who == LUCIA ? 0 : 1][0]) {
        const char *was = started_as[doing.who == LUCIA ? 0 : 1];
        say("request %u: %s played as %s when the game started (Protagonist Swap Mod); the body stays %s's until "
            "the game is started again with %s as themselves: nothing done", doing.id, name, was, was, name);
        memcpy((void *)(B + 0x30), was, strlen(was));
        result = 5;
    } else if (!record) {
        say("request %u: %s's outfit record was not found; nothing done", doing.id, name);
    } else {
        uint32_t base_state = slot_state(record, BASE_NAME);
        int ok = 1;
        uint32_t current = peek32(record + 0x20, &ok);
        uint32_t current_state = ok && current ? slot_state(record, current) : 0;
        if (!base_state || (doing.back && !current_state)) {
            say("request %u: %s's record has no %s slot; nothing done", doing.id, name, base_state ? "current" : "base");
        } else {
            int n = compose(base_state, doing.back || doing.n_wear ? NULL : doing.look, current_state,
                            doing.n_wear ? doing.wear : NULL, doing.n_wear, &nb, &nc);
            static Piece check[MAX_PIECES];
            int lucia_hits = 0;
            if (doing.who == LUCIA) {
                AT(fn_lock, R_LOCK)(game + D_THE_LOCK);
                __try {
                    uint64_t e = AT(fn_entry, R_ENTRY)(base_state);
                    int k = e >= 0x10000 ? entry_pieces(e, check, MAX_PIECES) : -1;
                    lucia_hits = k > 0 ? is_lucia_body(check, k) : 0;
                } __except (EXCEPTION_EXECUTE_HANDLER) {
                    lucia_hits = 0;
                }
                AT(fn_lock, R_UNLOCK)(game + D_THE_LOCK);
            }
            if (tries == 1 && doing.back)   // said once, not on every try
                say("request %u: %s, own clothes (state 0x%x): body %d pieces (state 0x%x%s), clothes %d, together %d",
                    doing.id, name, current_state, nb, base_state,
                    doing.who == LUCIA ? (lucia_hits >= 5 ? ", hers" : ", NOT hers") : "", nc, n);
            else if (tries == 1 && doing.n_wear)
                say("request %u: %s, the pieces given (%d, first %08x:%08x): body %d pieces (state 0x%x%s), clothes "
                    "%d, together %d", doing.id, name, doing.n_wear, doing.wear[0].c, doing.wear[0].v, nb, base_state,
                    doing.who == LUCIA ? (lucia_hits >= 5 ? ", hers" : ", NOT hers") : "", nc, n);
            else if (tries == 1 && doing.who == LUCIA)
                say("request %u: Lucia, outfit look %08x/%08x: body %d pieces (state 0x%x, %d of her own parts: %s), "
                    "clothes %d, together %d", doing.id, *(uint32_t *)doing.look, *(uint32_t *)(doing.look + 4), nb,
                    base_state, lucia_hits, lucia_hits >= 5 ? "hers" : "NOT hers", nc, n);
            else if (tries == 1)
                say("request %u: %s, outfit look %08x/%08x: body %d pieces (state 0x%x%s), clothes %d, together %d",
                    doing.id, name, *(uint32_t *)doing.look, *(uint32_t *)(doing.look + 4), nb, base_state,
                    doing.who == LUCIA ? (lucia_hits >= 5 ? ", hers" : ", NOT hers") : "", nc, n);
            if (n > 0 && (doing.who != LUCIA || lucia_hits >= 5 || !swap_mod_here())) {
                say("  the look is made (state 0x%x holds %d pieces)", made_state, made_pieces);
                job_nb = nb, job_nc = nc;   // answered with them on a later try too
                if (dress_made(&result))
                    return;
            } else if (n > 0) {
                say("  not dressed: that body is not Lucia's own (left by the Protagonist Swap Mod? it changes "
                    "the body only when the game starts)");
                give_back(made_state);
                made_state = 0;
                result = 5;
            } else {
                say("  not dressed: the body or the clothes could not be read");
            }
        }
    }
    job_nb = nb, job_nc = nc;
    answer(result);
}

// ---- the key routine of vise-luau.asi ----------------------------------------------------------
typedef SHORT(WINAPI *fn_keys)(int vk);
static volatile fn_keys before = NULL;

static SHORT WINAPI keys(int vk)
{
    // The helper plugin answers this code too ("paid into Buckme"): its answer is passed on.
    if (vk == MAGIC_KEY && game)
        run_job();
    fn_keys next = before;
    return next ? next(vk) : 0;
}

// The slot vise-luau.asi calls GetAsyncKeyState through: found by its code, not by a fixed offset.
// VISE up to 0.9: mov rax,[rip+X]; mov ecx,ebx; call rax; shr ax,0Fh
// VISE 1.0:       mov rdx,[rip+X]; test cl,cl; je; mov ecx,edi; call rdx; shr ax,0Fh
static uintptr_t key_slot(void)
{
    HMODULE m = GetModuleHandleW(L"vise-luau.asi");
    if (!m)
        return 0;
    uint8_t *b = (uint8_t *)m;
    IMAGE_NT_HEADERS *nt = (IMAGE_NT_HEADERS *)(b + ((IMAGE_DOS_HEADER *)b)->e_lfanew);
    IMAGE_SECTION_HEADER *s = IMAGE_FIRST_SECTION(nt);
    for (int i = 0; i < nt->FileHeader.NumberOfSections; i++, s++) {
        if (memcmp(s->Name, ".text", 6) != 0)
            continue;
        uint8_t *p = b + s->VirtualAddress, *end = p + s->Misc.VirtualSize - 19;
        static const uint8_t tail[] = { 0x8B, 0xCB, 0xFF, 0xD0, 0x66, 0xC1, 0xE8, 0x0F };
        static const uint8_t tail1[] = { 0x8B, 0xCF, 0xFF, 0xD2, 0x66, 0xC1, 0xE8, 0x0F };
        for (; p < end; p++) {
            if (p[0] != 0x48 || p[1] != 0x8B)
                continue;
            if ((p[2] == 0x05 && memcmp(p + 7, tail, sizeof tail) == 0)
                || (p[2] == 0x15 && p[7] == 0x84 && p[8] == 0xC9 && p[9] == 0x74
                    && memcmp(p + 11, tail1, sizeof tail1) == 0))
                return (uintptr_t)(p + 7 + *(int32_t *)(p + 3));
        }
    }
    return 0;
}

static DWORD WINAPI setup(LPVOID unused)
{
    (void)unused;
    // Who each lead plays as at this start (the swap mod builds their body now, not later).
    for (int k = 0; k < 2; k++) {
        if (swapped_as(k == 0 ? LUCIA : JASON, started_as[k], sizeof started_as[k]))
            say("at this start %s plays as %s (Protagonist Swap Mod): no disguises for %s until the game is started "
                "with %s as themselves", k == 0 ? "Lucia" : "Jason", started_as[k], k == 0 ? "her" : "him",
                k == 0 ? "Lucia" : "Jason");
    }
    for (int i = 0; i < 600 && !game; i++) {   // up to 10 minutes for the game to be mapped
        game = find_game();
        if (!game)
            Sleep(1000);
    }
    if (!game) {
        say("the game (build 1.0.2.1) was not found: disguises keep to cover only");
        return 0;
    }
    put32(0x24, 1);
    say("the game is at 0x%llx", (unsigned long long)game);
    uintptr_t slot = 0;
    for (int i = 0; i < 600 && !slot; i++) {
        slot = key_slot();
        if (!slot)
            Sleep(1000);
    }
    if (!slot) {
        say("vise-luau.asi's key routine was not found: no disguises");
        return 0;
    }
    // vise-luau fills the slot at the first key read; drug-inv.asi takes it after that. Ours
    // goes on top of whatever is there once it has settled (20 s), and passes everything on.
    void *user = (void *)GetProcAddress(GetModuleHandleW(L"user32.dll"), "GetAsyncKeyState");
    ULONGLONG first = 0;
    for (;;) {
        void *now = *(void *volatile *)slot;
        if (now && !first)
            first = GetTickCount64();
        if (now && (now != user || GetTickCount64() - first > 20000))
            break;
        Sleep(250);
    }
    before = (fn_keys) * (void *volatile *)slot;
    void *was = InterlockedCompareExchangePointer((void *volatile *)slot, (void *)keys, (void *)before);
    if (was != (void *)before) {
        before = (fn_keys)was;
        InterlockedExchangePointer((void *volatile *)slot, (void *)keys);
    }
    put32(0x20, 1);
    say("the key routine is ours (slot 0x%llx; it passed on to 0x%llx)", (unsigned long long)slot,
        (unsigned long long)(uintptr_t)before);
    return 0;
}

// ---- requests from the script, read from vise.log ----------------------------------------------
static Piece pend[MAX_WEAR];             // pieces of a "wear" request still being read
static uint32_t pend_id = 0;
static int pend_n = 0;

static int hexbyte(const char *s, uint8_t *out)
{
    unsigned v = 0;
    for (int i = 0; i < 2; i++) {
        char c = s[i];
        v <<= 4;
        if (c >= '0' && c <= '9') v |= c - '0';
        else if (c >= 'a' && c <= 'f') v |= c - 'a' + 10;
        else if (c >= 'A' && c <= 'F') v |= c - 'A' + 10;
        else return 0;
    }
    *out = (uint8_t)v;
    return 1;
}

static void handle(const char *line)
{
    const char *p = strstr(line, "contractor_dress: ");
    if (!p)
        return;
    unsigned id = 0, who = 0;
    char what[40] = { 0 };
    int used = 0;
    if (sscanf(p + 18, "%u %x %39s%n", &id, &who, what, &used) != 3 || id == 0)
        return;
    uint8_t look[12] = { 0 };
    int back = strcmp(what, "back") == 0;
    if (strcmp(what, "request") == 0) {
        unsigned coll = 0;
        if (sscanf(p + 18 + used, " %x", &coll) != 1 || (coll & 0xFFFF) == 0xFFFF)
            return;
        EnterCriticalSection(&cs);
        want.id = id, want.who = who, want.back = 0, want.request = coll;
        memset(want.look, 0, 12);
        want.n_wear = 0;
        LeaveCriticalSection(&cs);
        put32(0x10, get32(0x10) + 1);
        return;
    }
    int wear = strcmp(what, "wear") == 0, add = strcmp(what, "add") == 0;
    if (wear || add) {
        // Pieces "kkkkkkkk:vvvvvvvv", gathered under the request's id until its "wear" line.
        if (pend_id != id)
            pend_id = id, pend_n = 0;
        const char *q = p + 18 + used;
        for (;;) {
            while (*q == ' ')
                q++;
            unsigned c = 0, v = 0;
            int len = 0;
            if (sscanf(q, "%8x:%8x%n", &c, &v, &len) != 2 || len != 17)
                break;
            if (pend_n < MAX_WEAR && c != 0)
                pend[pend_n].c = c, pend[pend_n].v = v, pend_n++;
            q += len;
        }
        if (add)
            return;
        if (pend_n == 0) {
            pend_id = 0;
            return;
        }
        EnterCriticalSection(&cs);
        want.id = id, want.who = who, want.back = 0, want.request = 0;
        memset(want.look, 0, 12);
        want.n_wear = pend_n;
        memcpy(want.wear, pend, pend_n * sizeof(Piece));
        LeaveCriticalSection(&cs);
        pend_id = 0, pend_n = 0;
        put32(0x10, get32(0x10) + 1);
        return;
    }
    if (!back) {
        if (strlen(what) != 24)
            return;
        for (int i = 0; i < 12; i++)
            if (!hexbyte(what + i * 2, &look[i]))
                return;
    }
    EnterCriticalSection(&cs);
    want.id = id, want.who = who, want.back = (uint32_t)back, want.request = 0;
    memcpy(want.look, look, 12);
    want.n_wear = 0;
    LeaveCriticalSection(&cs);
    put32(0x10, get32(0x10) + 1);
}

static DWORD WINAPI watch(LPVOID unused)
{
    (void)unused;
    wchar_t path[MAX_PATH];
    _snwprintf(path, MAX_PATH, L"%lsvise.log", g_dir);
    LONGLONG at = -1;
    char part[1024];
    size_t have = 0;
    for (;;) {
        Sleep(40);
        HANDLE h = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL,
                               OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
        if (h == INVALID_HANDLE_VALUE)
            continue;
        LARGE_INTEGER size;
        if (GetFileSizeEx(h, &size)) {
            if (at < 0 || size.QuadPart < at)
                at = size.QuadPart, have = 0;
            while (at < size.QuadPart) {
                char buf[4096];
                LARGE_INTEGER to;
                to.QuadPart = at;
                DWORD got = 0;
                if (!SetFilePointerEx(h, to, NULL, FILE_BEGIN) || !ReadFile(h, buf, sizeof buf, &got, NULL) || got == 0)
                    break;
                for (DWORD i = 0; i < got; i++) {
                    char c = buf[i];
                    if (c == '\n') {
                        part[have] = 0;
                        handle(part);
                        have = 0;
                    } else if (c != '\r' && have < sizeof part - 1) {
                        part[have++] = c;
                    }
                }
                at += got;
            }
        }
        CloseHandle(h);
    }
    return 0;
}

BOOL WINAPI DllMain(HINSTANCE self, DWORD why, LPVOID reserved)
{
    (void)reserved;
    if (why != DLL_PROCESS_ATTACH)
        return TRUE;
    HMODULE pinned;
    GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_PIN, (LPCWSTR)(void *)&DllMain, &pinned);
    GetModuleFileNameW(self, g_dir, MAX_PATH);
    for (int up = 0; up < 2; up++) {
        wchar_t *slash = wcsrchr(g_dir, L'\\');
        if (slash)
            *slash = 0;
    }
    wcscat(g_dir, L"\\");
    InitializeCriticalSection(&cs);
    for (size_t i = 0; i < sizeof SPOTS / sizeof SPOTS[0] && !B; i++)
        B = (volatile uint8_t *)VirtualAlloc((void *)(uintptr_t)SPOTS[i], 0x1000, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE);
    if (!B) {
        say("no block: every fixed address was taken; disguises keep to cover only");
        return TRUE;
    }
    memset((void *)B, 0, 0x1000);
    put32(0x08, VERSION);
    MemoryBarrier();
    memcpy((void *)B, "CNTRDRS1", 8);
    say("loaded (version %d): block at 0x%llx", VERSION, (unsigned long long)(uintptr_t)B);
    CreateThread(NULL, 0, watch, NULL, 0, NULL);
    CreateThread(NULL, 0, setup, NULL, 0, NULL);
    return TRUE;
}
