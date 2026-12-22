// contractor-pay.asi: pays the Contractor's hits into Buckme, the way Menyoo does it: by
// changing the amount of the Buckme cash stack in the game's own memory.
//
// The game's cash stacks (found 2026-12-10 in larp's shared, mapped memory; checked by adding
// $1 to Buckme and seeing drug-inv's list show it) look like this around the amount A:
//   A-0x18  u64  pointer into the game's code (the record's type)
//   A+0x00  u64  amount in dollars
//   A+0x08  u64  0x8000000000000000
//   A+0x28  u32  the slot hash (Buckme: 81cc2559 or 006854cf; carried cash: f8248dc6)
//
// drug-inv.asi lists the stacks in vise.log when asked (the total comes first):
//   drug_inv: cash: $47311 in 4 places
//   drug_inv: cash 1: $15000, slot 006854cf
// When a list is complete this plugin knows Buckme's amount and slot. It searches the game's
// read-write memory (mapped and private) for the one record built as above that holds them,
// adds the pay, and keeps the change only if a cash list made afterwards shows the new amount;
// otherwise it puts the old amount back and the Contractor pays cash. It changes nothing when
// more than one record matches.
//
// Version 8 pays with a real transaction first (see "A real payment" below): the game then shows
// the new figure on screen by itself. Changing the amount stays as the way back.
//
// Requests from contractor.luau, as a vise.log line:
//   contractor_pay: <id> <slot hex> <layout> <dollars> [levels up]
//   layout 3: change the amount only. 4: a real payment, else change the amount. 5: a real
//   payment or nothing (for tests). levels up: which item's id goes in as the cash's holder
//   (0, the item Buckme's cash sits in; for tests).
// Block at a fixed address, marked "CNTRPAY1" (the script reads it with vise.memory.read):
//   0x000 "CNTRPAY1"   0x008 u32 version   0x00C u32 id answered last   0x010 u32 requests seen
//   0x018 u32 dollars   0x01C u32 result (1 paid, 2 not paid)   0x020 u32 2 (nothing to learn)
//   0x024 u32 number of the real payment asked for last   0x028 u32 its dollars (0: none waits)
// Every step goes to bin\contractor-pay.log.

#include <windows.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define CHUNK 0x100000
#define EDGE 0x40          // bytes read on each side of a chunk, for the fields around an amount
#define MAX_FOUND 16
#define DEADLINE_MS 28000

static const uint64_t SPOTS[] = { 0x5C0000000000ull, 0x4C0000000000ull, 0x3C0000000000ull, 0x2C0000000000ull };
static const uint32_t BUCKME[] = { 0x81CC2559u, 0x006854CFu };
static uint8_t *B = NULL, *chunk = NULL;
static wchar_t g_dir[MAX_PATH];    // the folder vodka.exe is in, with its backslash
static wchar_t g_plug[MAX_PATH];   // the folder this plugin is in (plugins), with its backslash
static LONGLONG line_off = 0;

static uint32_t ls_slot[32], ls_amount[32];
static int ls_n = 0, ls_want = -1, dry_done = 0;
static LONGLONG ls_off = 0;

static uintptr_t known = 0;     // Buckme's amount, as last found

enum { IDLE, WAIT_LIST, NATIVE, VERIFY };
static struct {
    int state, layout, depth, native;
    uint32_t id, asked_slot, slot, dollars, was, want, before;
    uintptr_t at_mem;
    ULONGLONG at, native_at;
    LONGLONG write_off;
} req;

static void say(const char *fmt, ...)
{
    char text[600];
    va_list a;
    va_start(a, fmt);
    vsnprintf(text, sizeof text, fmt, a);
    va_end(a);
    wchar_t path[MAX_PATH];
    _snwprintf(path, MAX_PATH, L"%lscontractor-pay.log", g_dir);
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
    return ReadProcessMemory(GetCurrentProcess(), (LPCVOID)at, to, n, &got) && got == n;
}

static int poke(uintptr_t at, const void *from, size_t n)
{
    SIZE_T put = 0;
    return WriteProcessMemory(GetCurrentProcess(), (LPVOID)at, from, n, &put) && put == n;
}

static LONGLONG log_size(void)
{
    wchar_t path[MAX_PATH];
    _snwprintf(path, MAX_PATH, L"%lsvise.log", g_dir);
    WIN32_FILE_ATTRIBUTE_DATA d;
    if (!GetFileAttributesExW(path, GetFileExInfoStandard, &d))
        return 0;
    return ((LONGLONG)d.nFileSizeHigh << 32) | d.nFileSizeLow;
}

// Whether the 0x48 bytes at `rec` (= A-0x18) are a cash stack holding `amount` in `slot`.
static int is_stack(const uint8_t *rec, uint32_t amount, uint32_t slot)
{
    uint64_t type, qty, flag;
    uint32_t s;
    memcpy(&type, rec, 8);
    memcpy(&qty, rec + 0x18, 8);
    memcpy(&flag, rec + 0x20, 8);
    memcpy(&s, rec + 0x40, 4);
    return qty == amount && s == slot && flag == 0x8000000000000000ull && type >= 0x7FF000000000ull &&
           type < 0x800000000000ull;
}

static int stack_at(uintptr_t a, uint32_t amount, uint32_t slot)
{
    uint8_t rec[0x48];
    return a && peek(a - 0x18, rec, sizeof rec) && is_stack(rec, amount, slot);
}

// Every record built like a cash stack holding `amount` in `slot`. -1: out of time.
static int search(uint32_t amount, uint32_t slot, uintptr_t *out, ULONGLONG give_up)
{
    ULONG_PTR lo = 0, hi = 0;
    GetCurrentThreadStackLimits(&lo, &hi);
    int n = 0;
    unsigned long long bytes = 0;
    uintptr_t at = 0x10000;
    MEMORY_BASIC_INFORMATION mi;
    while (at < 0x7FFFFFFF0000ull && VirtualQuery((LPCVOID)at, &mi, sizeof mi) == sizeof mi) {
        uintptr_t base = (uintptr_t)mi.BaseAddress, end = base + mi.RegionSize;
        at = end;
        if (mi.State != MEM_COMMIT || (mi.Type != MEM_PRIVATE && mi.Type != MEM_MAPPED) || mi.Protect != PAGE_READWRITE)
            continue;
        if (((uintptr_t)B >= base && (uintptr_t)B < end) || ((uintptr_t)chunk >= base && (uintptr_t)chunk < end) ||
            (base < hi && end > lo))
            continue;
        for (uintptr_t ch = base; ch < end; ch += CHUNK) {
            if (GetTickCount64() > give_up) {
                say("search stopped: out of time after %llu MB", bytes >> 20);
                return -1;
            }
            size_t len = (end - ch) < CHUNK ? (size_t)(end - ch) : CHUNK;
            if (!peek(ch, chunk, len))
                continue;
            bytes += len;
            const uint32_t *w = (const uint32_t *)chunk;
            for (size_t i = 2; i < len / 4; i += 2) {  // amounts are 8-aligned u64
                if (w[i] != amount || w[i + 1] != 0)
                    continue;
                size_t o = i * 4;
                uintptr_t a = ch + o;
                int ok = (o >= 0x18 && o + 0x30 <= len) ? is_stack(chunk + o - 0x18, amount, slot) : stack_at(a, amount, slot);
                if (ok && n < MAX_FOUND)
                    out[n++] = a;
            }
        }
    }
    say("searched %llu MB for Buckme ($%u, slot %08x): %d stack record%s", bytes >> 20, amount, slot, n, n == 1 ? "" : "s");
    for (int k = 0; k < n; k++)
        say("  %llx", (unsigned long long)out[k]);
    return n;
}

static int locate(uint32_t amount, uint32_t slot, ULONGLONG give_up)
{
    if (stack_at(known, amount, slot))
        return 1;
    uintptr_t f[MAX_FOUND];
    int n = search(amount, slot, f, give_up);
    known = n == 1 ? f[0] : 0;
    if (n > 1)
        say("more than one record matches; nothing changed");
    return known != 0;
}

// ---- The ledger: payouts the game may not have saved yet --------------------------------
// bin\contractor-pay.ledger, one line per payout into Buckme: "<Buckme before> <dollars>".
// The game keeps Buckme in memory and saves it with the game: if it closes or crashes first,
// the next start shows Buckme back at what it was before. On the first cash list of a game,
// when Buckme equals the "before" of a payout in the ledger, that payout and every one after
// it are paid again. When it matches none, the game kept them (or you spent from Buckme since):
// the ledger is cleared.
#define MAX_LEDGER 64
static uint32_t lg_was[MAX_LEDGER], lg_amt[MAX_LEDGER];
static int lg_n = 0, recovering = 0;

static void ledger_file(wchar_t *path)
{
    _snwprintf(path, MAX_PATH, L"%lscontractor-pay.ledger", g_dir);
}

static void ledger_load(void)
{
    wchar_t path[MAX_PATH];
    ledger_file(path);
    lg_n = 0;
    FILE *f = _wfopen(path, L"rb");
    if (!f)
        return;
    unsigned w, a;
    while (lg_n < MAX_LEDGER && fscanf(f, "%u %u", &w, &a) == 2)
        lg_was[lg_n] = w, lg_amt[lg_n++] = a;
    fclose(f);
}

static void ledger_save(void)
{
    wchar_t path[MAX_PATH];
    ledger_file(path);
    FILE *f = _wfopen(path, L"wb");
    if (!f)
        return;
    for (int k = 0; k < lg_n; k++)
        fprintf(f, "%u %u\r\n", lg_was[k], lg_amt[k]);
    fclose(f);
}

static void ledger_paid(uint32_t was, uint32_t dollars)
{
    if (recovering || lg_n >= MAX_LEDGER)
        lg_n = 0;  // a recovery folds everything into one payout from the balance it started at
    recovering = 0;
    lg_was[lg_n] = was, lg_amt[lg_n++] = dollars;
    ledger_save();
}

// ---- A real payment ---------------------------------------------------------------------
// drug-inv.asi adds cash with the game's own routine (game + 0x2ec47e0 in build 1.0.2.1), which
// opens a transaction, asks the game where the item fits (always your pocket, for cash), queues
// one "add" per place and submits it. Read in the game's memory on 2026-12-11, that routine is:
//   tx = create(inv, reason, flag)                       fits(inv, item, qty, &places, 0, 0)
//   add_ctor(&change, item, qty, &holder id, slot, 0, reason, &no id, 0, 1)
//   queue(tx, &change, flag)    add_dtor(&change)    submit(inv, &tx id, &tx)
// This plugin sends drug-inv's call through hook() (it changes the address in the 50 bytes of
// drug-inv that make the call, nothing in the game). hook() passes every call on as it was,
// except the one this plugin asked contractor.luau to make ("INV A" for the dollars in the
// block): that one runs the same steps with Buckme's slot and the id of the item Buckme's cash
// sits in. It runs where drug-inv's own adds run, inside drug-inv's guard against faults.
// None of it is used unless the game's routine is byte for byte the one this was written from.
#include "game_sig.h"
#define CASH 0x7C407083u
#define MS __attribute__((ms_abi))
typedef void *(MS *fn_create)(void *inv, uint32_t reason, uint8_t flag, uint32_t zero);
typedef uint8_t (MS *fn_fits)(void *inv, uint32_t item, int64_t qty, void *places, void *a5, void *a6);
typedef void (MS *fn_ctor)(void *change, uint32_t item, int64_t qty, const void *holder, uint32_t slot, uint8_t a6,
                           uint32_t reason, const void *id, uint64_t a9, uint8_t a10);
typedef void (MS *fn_queue)(void *tx, void *change, uint8_t flag);
typedef void (MS *fn_dtor)(void *change);
typedef void (MS *fn_submit)(void *inv, uint32_t *out, void **tx);
typedef void (MS *fn_free)(void *p);
typedef void (MS *fn_drop)(void *tx, uint32_t one);
typedef uint8_t (MS *fn_add)(void *inv, uint32_t *out, uint32_t item, int64_t qty, uint32_t reason, uint8_t *opts);

struct places {              // the game's short list: room for 4 inside, more on its heap
    uint32_t cap, len;
    uint8_t *data;
    uint8_t inside[4 * 0x38];
};

static fn_add g_add;
static fn_create g_create;
static fn_fits g_fits;
static fn_ctor g_ctor;
static fn_queue g_queue;
static fn_dtor g_dtor;
static fn_submit g_submit;
static fn_free g_free;
static const uint32_t *g_no_tx;
static const uint64_t *g_no_id;
static int g_native = 0, g_native_off = 0;
static uint32_t arm_seq = 0;

static struct {
    volatile LONG armed, entered, done;
    uint32_t amount, slot;
    uint64_t holder[2];
    void *inv, *tx;
    uint32_t reason, flag, count, tx_id, no_tx, fits, n;
    uint8_t place[4][0x38];
    uint32_t again;             // an add for these dollars, again, is dropped until:
    volatile LONGLONG again_until;
} nat;

static void bank_add(void *inv, uint32_t *out, uint32_t item, int64_t qty, uint32_t reason, uint8_t *opts)
{
    uint8_t flag = opts ? opts[0] : 1;
    nat.inv = inv, nat.reason = reason, nat.flag = flag, nat.no_tx = *g_no_tx;
    *out = nat.no_tx;
    void *tx = g_create(inv, reason, flag, 0);
    nat.tx = tx;
    if (!tx)
        return;
    _Alignas(16) struct places pl;
    pl.cap = 4, pl.len = 0, pl.data = pl.inside;
    nat.fits = g_fits(inv, item, qty, &pl, NULL, NULL) & 1;     // only to learn what the game says
    nat.n = pl.len;
    for (uint32_t k = 0; k < pl.len && k < 4; k++)
        memcpy(nat.place[k], pl.data + k * 0x38, 0x38);
    if (pl.data && pl.data != pl.inside)
        g_free(pl.data);
    _Alignas(32) uint8_t change[0x400];
    _Alignas(16) uint64_t holder[2] = { nat.holder[0], nat.holder[1] };
    _Alignas(16) uint64_t id[2] = { g_no_id[0], g_no_id[1] };
    g_ctor(change, item, qty, holder, nat.slot, 0, reason, id, 0, 1);
    g_queue(tx, change, flag);
    g_dtor(change);
    nat.count = *(uint32_t *)((uint8_t *)tx + 0x16C);
    if (nat.count != 0) {
        void *t = tx;
        g_submit(inv, out, &t);
    } else {
        ((fn_drop)(*(void ***)tx)[3])(tx, 1);
    }
    nat.tx_id = *out;
}

static uint8_t MS hook(void *inv, uint32_t *out, uint32_t item, int64_t qty, uint32_t reason, uint8_t *opts)
{
    if (item == CASH && qty > 0 && out) {
        if (qty == (int64_t)nat.amount && InterlockedCompareExchange(&nat.armed, 0, 1) == 1) {
            *(volatile uint32_t *)(B + 0x28) = 0;
            nat.again = nat.amount;
            InterlockedExchange64(&nat.again_until, (LONGLONG)GetTickCount64() + 6000);
            InterlockedExchange(&nat.entered, 1);
            bank_add(inv, out, item, qty, reason, opts);
            InterlockedExchange(&nat.done, 1);
            return 1;
        }
        if (qty == (int64_t)nat.again && (LONGLONG)GetTickCount64() < nat.again_until) {
            *out = *g_no_tx;    // the same add once more, for a payment already dealt with
            return 1;
        }
    }
    return g_add(inv, out, item, qty, reason, opts);
}

static void marker_path(wchar_t *path)
{
    _snwprintf(path, MAX_PATH, L"%lscontractor-pay.native", g_dir);
}

static void marker_set(const char *word)
{
    wchar_t path[MAX_PATH];
    marker_path(path);
    FILE *f = _wfopen(path, L"wb");
    if (f) {
        fputs(word, f);
        fclose(f);
    }
}

static void marker_read(void)
{
    wchar_t path[MAX_PATH];
    marker_path(path);
    char word[16] = "";
    FILE *f = _wfopen(path, L"rb");
    if (f) {
        size_t n = fread(word, 1, sizeof word - 1, f);
        word[n] = 0;
        fclose(f);
    }
    if (!strncmp(word, "trying", 6) || !strncmp(word, "failed", 6)) {
        g_native_off = 1;
        say("the last real payment %s: real payments are off (Buckme's amount is changed instead). "
            "Delete bin\\contractor-pay.native to try them again",
            word[0] == 't' ? "did not finish (the game may have closed in it)" : "faulted");
    }
}

static void *target(const uint8_t *fn, int off)
{
    int32_t rel;
    memcpy(&rel, fn + off, 4);
    return (void *)(fn + off + 4 + rel);
}

// ---- The helper plugin ---------------------------------------------------------------------------
// The Contractor's scripts ask a helper plugin for the phone's screen, the controller, the satnav
// route and cash ("drug_menu:" and "drug_dealer:" lines in vise.log). That helper is the Drug Dealer
// mod's plugin, drug-inv.asi. The Contractor brings its own copy as contractor-helper.dll, a name
// VISE does not load by itself, so that neither mod ever writes or removes the other's file.
// Only one copy may run (two would each pay and each take the controller). So: when the Drug
// Dealer mod's drug-inv.asi is in the plugins folder, VISE loads that one and ours stays on the
// disk; when it is not, this plugin loads ours and hands it VISE's start-up call, which VISE
// makes to every plugin through the export vise_plugin_init (VISE's vise.h, plugin ABI 1).
#define HELPER_OWN L"contractor-helper.dll"
#define HELPER_THEIRS L"drug-inv.asi"
struct vise_view { const char *data; size_t len; };
struct vise_info { uint32_t size; uint16_t abi_major, abi_minor; struct vise_view name, version, author; };
typedef uint32_t (__cdecl *vise_entry)(const void *host, struct vise_info *info);
static HMODULE g_helper = NULL;

__declspec(dllexport) uint32_t __cdecl vise_plugin_init(const void *host, struct vise_info *info)
{
    wchar_t path[MAX_PATH];
    _snwprintf(path, MAX_PATH, L"%ls" HELPER_THEIRS, g_plug);
    if (GetFileAttributesW(path) != INVALID_FILE_ATTRIBUTES) {
        say("helper: the Drug Dealer mod's drug-inv.asi is in the plugins folder: that one is used (contractor-helper.dll is not loaded)");
    } else {
        _snwprintf(path, MAX_PATH, L"%ls" HELPER_OWN, g_plug);
        g_helper = LoadLibraryW(path);
        vise_entry entry = g_helper ? (vise_entry)(void *)GetProcAddress(g_helper, "vise_plugin_init") : NULL;
        if (entry) {
            uint32_t r = entry(host, info);  // the helper fills in the plugin's name for VISE
            say("helper: contractor-helper.dll loaded and started (there is no drug-inv.asi in the plugins folder): answer %u", r);
            if (r == 0)
                return 0;
        } else {
            say("helper: contractor-helper.dll could not be loaded (error %lu): the app's screen stays blank and the controller is not read",
                GetLastError());
        }
    }
    if (!info)
        return 1;
    info->size = sizeof *info, info->abi_major = 1, info->abi_minor = 1;
    info->name.data = "contractor-pay", info->name.len = 14;
    info->version.data = "8.1", info->version.len = 3;
    info->author.data = "ZazaTsar", info->author.len = 8;
    return 0;
}
// The helper that is running, whichever it is.
static uint8_t *helper_image(void)
{
    HMODULE m = GetModuleHandleW(HELPER_THEIRS);
    if (!m)
        m = GetModuleHandleW(HELPER_OWN);
    return (uint8_t *)m;
}

// Looks for the helper's call of the game's add and sends it through hook(). Tried until it settles.
static void native_setup(void)
{
    static int settled = 0, tries = 0;
    static ULONGLONG next = 0;
    if (settled || GetTickCount64() < next)
        return;
    next = GetTickCount64() + 1000;
    if (g_native_off) {
        settled = 1;
        return;
    }
    uint8_t *img = helper_image();
    if (!img) {
        if (++tries > 300)
            settled = 1, say("the helper is not loaded: no real payments (Buckme's amount is changed instead)");
        return;
    }
    IMAGE_NT_HEADERS64 *nt = (IMAGE_NT_HEADERS64 *)(img + ((IMAGE_DOS_HEADER *)img)->e_lfanew);
    IMAGE_SECTION_HEADER *sec = IMAGE_FIRST_SECTION(nt);
    static const uint8_t PAT[50] = { 0x48, 0x83, 0xEC, 0x38, 0x4C, 0x8B, 0x15, 0, 0, 0, 0, 0x49, 0x81, 0xC2, 0, 0, 0, 0,
                                     0x48, 0x8B, 0x44, 0x24, 0x68, 0x48, 0x89, 0x44, 0x24, 0x28, 0x8B, 0x44, 0x24, 0x60,
                                     0x89, 0x44, 0x24, 0x20, 0x41, 0xFF, 0xD2, 0xB0, 0x01, 0xEB, 0x02, 0x32, 0xC0,
                                     0x48, 0x83, 0xC4, 0x38, 0xC3 };
    uint8_t *text = img + sec->VirtualAddress, *w = NULL;
    size_t len = sec->Misc.VirtualSize;
    int found = 0;
    for (size_t i = 0; i + sizeof PAT <= len; i++) {
        size_t k = 0;
        while (k < sizeof PAT && (text[i + k] == PAT[k] || (k >= 7 && k < 11) || (k >= 14 && k < 18)))
            k++;
        if (k == sizeof PAT)
            w = text + i, found++;
    }
    if (found != 1) {
        settled = 1;
        say("the helper makes its add %s: no real payments (Buckme's amount is changed instead)",
            found ? "in more than one place" : "in a way this plugin does not know");
        return;
    }
    int32_t disp;
    uint32_t rva;
    memcpy(&disp, w + 7, 4);
    memcpy(&rva, w + 14, 4);
    uint8_t *holds = w + 11 + disp;
    if (holds < img || holds + 8 > img + nt->OptionalHeader.SizeOfImage) {
        settled = 1;
        say("the helper keeps the game's address somewhere unexpected: no real payments");
        return;
    }
    uint64_t game = 0;
    memcpy(&game, holds, 8);
    if (game < 0x10000) {
        if (++tries > 300)
            settled = 1, say("the helper never found the game: no real payments");
        return;
    }
    uint8_t *fn = (uint8_t *)(uintptr_t)game + rva;
    static uint8_t got[sizeof SIG_ADD];
    uint8_t got2[sizeof SIG_CTOR];
    settled = 1;
    if (!peek((uintptr_t)fn, got, sizeof got) || memcmp(got, SIG_ADD, sizeof got) != 0) {
        say("the game's add at %llx is not the one this plugin was written from (another build?): no real payments",
            (unsigned long long)(uintptr_t)fn);
        return;
    }
    g_ctor = (fn_ctor)target(fn, 0x10A);
    if (!peek((uintptr_t)g_ctor, got2, sizeof got2) || memcmp(got2, SIG_CTOR, sizeof got2) != 0) {
        say("the game's change record is not the one this plugin was written from: no real payments");
        return;
    }
    g_add = (fn_add)fn;
    g_create = (fn_create)target(fn, 0x38);
    g_fits = (fn_fits)target(fn, 0x81);
    g_no_id = (const uint64_t *)target(fn, 0xD2);
    g_queue = (fn_queue)target(fn, 0x119);
    g_dtor = (fn_dtor)target(fn, 0x121);
    g_submit = (fn_submit)target(fn, 0x153);
    g_no_tx = (const uint32_t *)target(fn, 0x15B);
    g_free = (fn_free)target(fn, 0x1B2);

    uint8_t jump[14] = { 0x49, 0xBA, 0, 0, 0, 0, 0, 0, 0, 0, 0x0F, 0x1F, 0x40, 0x00 };   // mov r10, hook; nop
    uint64_t to = (uint64_t)(uintptr_t)&hook;
    memcpy(jump + 2, &to, 8);
    DWORD old = 0, old2 = 0;
    if (!VirtualProtect(w + 4, sizeof jump, PAGE_EXECUTE_READWRITE, &old)) {
        say("the helper's call could not be changed (error %lu): no real payments", GetLastError());
        return;
    }
    memcpy(w + 4, jump, sizeof jump);
    VirtualProtect(w + 4, sizeof jump, old, &old2);
    FlushInstructionCache(GetCurrentProcess(), w + 4, sizeof jump);
    g_native = 1;
    say("real payments are on: the helper's add at +%llx now goes through this plugin (game at %llx, its add at +%x)",
        (unsigned long long)(w - img), (unsigned long long)game, rva);
}

// The id of the item `depth` levels above the cash stack whose amount is at `a` (0: the item
// the cash sits in). Items are records like the stack's own; each has its holder at +0x30.
static int holder_id(uintptr_t a, int depth, uint64_t id[2], uintptr_t *item)
{
    uint64_t type = 0, p = 0;
    if (!peek(a - 0x18, &type, 8) || !peek(a + 0x18, &p, 8))
        return 0;
    for (int d = 0; d < 8; d++) {
        uint8_t rec[0x48];
        uint64_t t, g[2];
        if (p < 0x10000 || !peek((uintptr_t)p, rec, sizeof rec))
            return 0;
        memcpy(&t, rec, 8);
        memcpy(g, rec + 0x20, 16);
        if (t != type || g[0] != 0x8000000000000000ull || g[1] == 0)
            return 0;
        if (d == depth) {
            id[0] = g[0], id[1] = g[1], *item = (uintptr_t)p;
            return 1;
        }
        memcpy(&p, rec + 0x30, 8);
    }
    return 0;
}

// The item record with this id, looked for among the records around Buckme's.
static uintptr_t item_by_id(const uint64_t id[2])
{
    uint64_t type = 0;
    if (!known || !peek(known - 0x18, &type, 8))
        return 0;
    for (int k = -6000; k <= 6000; k++) {
        uint8_t rec[0x48];
        uintptr_t at = known - 0x18 + (intptr_t)k * 0x48;
        if (!peek(at, rec, sizeof rec) || memcmp(rec, &type, 8) != 0)
            continue;
        if (memcmp(rec + 0x20, id, 16) == 0)
            return at;
    }
    return 0;
}

static void native_report(void)
{
    int took = nat.tx && nat.count != 0 && nat.tx_id != 0 && nat.tx_id != nat.no_tx;
    say("request %u: the game %s the payment: transaction %08x (none is %08x), %u change%s in it; reason %08x, flag %u",
        req.id, took ? "took" : "refused", nat.tx_id, nat.no_tx, nat.count, nat.count == 1 ? "" : "s", nat.reason,
        nat.flag);
    say("  left to itself the game would put it in %u place%s%s", nat.n, nat.n == 1 ? "" : "s",
        nat.fits ? "" : " (it says it does not fit)");
    for (uint32_t k = 0; k < nat.n && k < 4; k++) {
        uint64_t q[7];
        memcpy(q, nat.place[k], sizeof q);
        uintptr_t it = item_by_id(q);
        uint32_t own = 0;
        if (it)
            peek(it + 0x40, &own, 4);
        say("  place %u: slot %08x, $%lld, in item %016llx (%s%llx, itself in slot %08x); other fields %llx %llx %llx %x",
            k, (uint32_t)q[6], (long long)q[4], (unsigned long long)q[1], it ? "record " : "not found ",
            (unsigned long long)it, own, (unsigned long long)q[2], (unsigned long long)q[3], (unsigned long long)q[5],
            (uint32_t)(q[6] >> 32));
    }
}

static void answer(uint32_t result)
{
    *(volatile uint32_t *)(B + 0x1C) = result;
    MemoryBarrier();
    *(volatile uint32_t *)(B + 0x0C) = req.id;
    req.state = IDLE;
}

static int list_find(uint32_t slot)
{
    for (int i = 0; i < ls_n; i++)
        if (ls_slot[i] == slot)
            return i;
    return -1;
}

static int buckme_in_list(uint32_t asked)
{
    int i = list_find(asked);
    if (i >= 0 && ls_amount[i] >= 1 && (asked == BUCKME[0] || asked == BUCKME[1]))
        return i;
    for (size_t b = 0; b < sizeof BUCKME / sizeof BUCKME[0]; b++)
        if ((i = list_find(BUCKME[b])) >= 0 && ls_amount[i] >= 1)
            return i;
    return -1;
}

static void disarm(void)
{
    if (InterlockedExchange(&nat.armed, 0) == 1) {
        *(volatile uint32_t *)(B + 0x28) = 0;
        nat.again = nat.amount;
        InterlockedExchange64(&nat.again_until, (LONGLONG)GetTickCount64() + 6000);
    }
}

// Asks contractor.luau (through the block) to make drug-inv's add for the dollars; hook() turns
// that add into Buckme's.
static int arm(void)
{
    if (!g_native || g_native_off || req.layout == 3)
        return 0;
    uint64_t id[2];
    uintptr_t item = 0;
    if (!holder_id(known, req.depth, id, &item)) {
        say("request %u: the item Buckme's cash sits in could not be read; no real payment", req.id);
        return 0;
    }
    marker_set("trying");
    nat.amount = req.dollars, nat.slot = req.slot, nat.holder[0] = id[0], nat.holder[1] = id[1];
    nat.entered = 0, nat.done = 0, nat.n = 0, nat.count = 0, nat.tx_id = 0, nat.tx = NULL;
    MemoryBarrier();
    *(volatile uint32_t *)(B + 0x28) = req.dollars;
    InterlockedExchange(&nat.armed, 1);
    *(volatile uint32_t *)(B + 0x24) = ++arm_seq;
    req.state = NATIVE, req.native_at = GetTickCount64();
    say("request %u: asking the game for a real payment: $%u into slot %08x of item %016llx (record %llx)", req.id,
        req.dollars, req.slot, (unsigned long long)id[1], (unsigned long long)item);
    return 1;
}

// The way back: the amount itself is changed. The screen keeps the old figure until the game
// next uses Buckme.
static void raw_write(void)
{
    uint64_t v = req.want, now = 0;
    if (!stack_at(known, req.was, req.slot)) {
        say("request %u: Buckme is no longer $%u; not paid", req.id, req.was);
        known = 0;
        answer(2);
        return;
    }
    if (!poke(known, &v, 8) || !peek(known, &now, 8) || now != req.want) {
        say("request %u: the record would not take the change; not paid", req.id);
        answer(2);
        return;
    }
    req.at_mem = known, req.write_off = log_size(), req.state = VERIFY, req.native = 0;
    say("request %u: Buckme $%u -> $%u at %llx (amount changed); waiting for a cash list made after this", req.id,
        req.was, req.want, (unsigned long long)known);
}

static void native_step(void)
{
    if (req.state != NATIVE)
        return;
    ULONGLONG now = GetTickCount64();
    if (nat.done) {
        marker_set("ok");
        native_report();
        req.at_mem = known, req.write_off = log_size(), req.state = VERIFY, req.native = 1;
        return;
    }
    if (now < req.native_at + 8000)
        return;
    if (InterlockedExchange(&nat.armed, 0) == 1) {
        *(volatile uint32_t *)(B + 0x28) = 0;
        nat.again = nat.amount;
        InterlockedExchange64(&nat.again_until, (LONGLONG)now + 6000);
        marker_set("ok");
        say("request %u: the helper's add did not come in 8 seconds; no real payment", req.id);
    } else if (now < req.native_at + 11000) {
        return;     // hook() has it: a little longer
    } else {
        marker_set("failed");
        g_native_off = 1;
        say("request %u: the real payment faulted inside the game; real payments are off until "
            "bin\\contractor-pay.native is deleted", req.id);
    }
    if (req.layout == 5)
        answer(2);
    else
        raw_write();
}

static void put_back(const char *why)
{
    uint64_t now = 0, v = req.was;
    if (peek(req.at_mem, &now, 8) && now == req.want)
        poke(req.at_mem, &v, 8);
    say("request %u: %s; put $%u back", req.id, why, req.was);
}

static void list_done(void)
{
    int i = buckme_in_list(req.state != IDLE ? req.asked_slot : 0);
    if (req.state == WAIT_LIST) {
        if (i < 0) {
            say("request %u: the helper's list has no Buckme stack; not paid", req.id);
            answer(2);
            return;
        }
        uint64_t want = (uint64_t)ls_amount[i] + req.dollars;
        if (want > 0x7FFFFFFFu) {
            say("request %u: Buckme would pass what the game holds; not paid", req.id);
            answer(2);
            return;
        }
        req.slot = ls_slot[i], req.was = req.before = ls_amount[i], req.want = (uint32_t)want;
        if (!locate(req.was, req.slot, req.at + DEADLINE_MS - 4000) || GetTickCount64() > req.at + DEADLINE_MS - 4000) {
            say("request %u: Buckme's record not found; not paid", req.id);
            answer(2);
            return;
        }
        if (arm())
            return;
        if (req.layout == 5) {
            say("request %u: a real payment only was asked for; not paid", req.id);
            answer(2);
            return;
        }
        raw_write();
    } else if (req.state == VERIFY && ls_off >= req.write_off) {
        if (i >= 0 && ls_slot[i] == req.slot && ls_amount[i] == req.want) {
            say("request %u: confirmed: the game's list shows Buckme $%u%s", req.id, req.want,
                req.native ? " (a real payment)" : "");
            ledger_paid(req.before, req.dollars);
            answer(1);
            return;
        }
        if (req.native) {
            say("request %u: the real payment did not arrive: the game's list shows Buckme $%u", req.id,
                i >= 0 ? ls_amount[i] : 0);
            req.native = 0;
            if (req.layout == 5 || i < 0 || ls_slot[i] != req.slot || ls_amount[i] >= req.want) {
                answer(2);
                return;
            }
            req.was = ls_amount[i];
            raw_write();
            return;
        }
        put_back(i >= 0 ? "the game's list still shows the old amount" : "Buckme left the list");
        known = 0, recovering = 0;
        answer(2);
    } else if (req.state == IDLE && !dry_done && i >= 0) {
        dry_done = 1;  // the first list of the game: find the record now, so paying is quick
        ledger_load();
        int k = lg_n - 1;
        while (k >= 0 && lg_was[k] != ls_amount[i])
            k--;
        if (k >= 0) {
            uint64_t total = 0;
            for (int j = k; j < lg_n; j++)
                total += lg_amt[j];
            say("Buckme is $%u, as it was before %d payout%s the game did not save; paying $%llu again", ls_amount[i],
                lg_n - k, lg_n - k == 1 ? "" : "s", (unsigned long long)total);
            if (total >= 1 && total <= 0x7FFFFFFFu) {
                req.id = 0, req.asked_slot = ls_slot[i], req.dollars = (uint32_t)total, req.at = GetTickCount64();
                req.layout = 4, req.depth = 0, req.native = 0;
                req.state = WAIT_LIST, recovering = 1;
                list_done();
                return;
            }
        } else if (lg_n > 0) {
            say("Buckme is $%u: the game kept the earlier payouts; ledger cleared", ls_amount[i]);
            lg_n = 0;
            ledger_save();
        }
        say("looking for Buckme's record ($%u, slot %08x), changing nothing", ls_amount[i], ls_slot[i]);
        say(locate(ls_amount[i], ls_slot[i], GetTickCount64() + 60000) ? "found it" : "did not find it");
    }
}

static void handle(const char *line)
{
    const char *p;
    if ((p = strstr(line, "contractor_pay: ")) != NULL) {
        unsigned id = 0, slot = 0;
        int layout = 0, depth = 0;
        double dollars = 0;
        if (sscanf(p + 16, "%u %x %d %lf %d", &id, &slot, &layout, &dollars, &depth) < 4 || id == 0)
            return;
        if (req.state == NATIVE)
            disarm();
        if (req.state == VERIFY) {
            put_back("a new request came first");
            answer(2);
        }
        req.id = id, req.layout = layout, req.depth = depth, req.native = 0;
        if (layout < 3 || layout > 5 || depth < 0 || depth > 6 || dollars < 1 || dollars > 1000000) {
            say("refused request %u: %.0f dollars, layout %d", id, dollars, layout);
            answer(2);
            return;
        }
        req.state = WAIT_LIST, req.asked_slot = slot, req.dollars = (uint32_t)dollars, req.at = GetTickCount64();
        *(volatile uint32_t *)(B + 0x10) += 1;
        *(volatile uint32_t *)(B + 0x18) = req.dollars;
        say("request %u: %u dollars into Buckme; waiting for the helper's cash list", id, req.dollars);
        return;
    }
    if ((p = strstr(line, "drug_inv: cash: $")) != NULL) {
        long long total = 0;
        int places = 0;
        ls_n = 0, ls_off = line_off;
        ls_want = (sscanf(p + 17, "%lld in %d places", &total, &places) == 2 && places >= 0 && places <= 32) ? places : -1;
        if (ls_want == 0)
            list_done();
        return;
    }
    if ((p = strstr(line, "drug_inv: cash ")) != NULL && ls_want > 0) {
        int idx = 0;
        long long amount = 0;
        unsigned slot = 0;
        if (sscanf(p + 15, "%d: $%lld, slot %x", &idx, &amount, &slot) != 3 || idx != ls_n || amount < 0 ||
            amount > 0x7FFFFFFF) {
            ls_want = -1;
            return;
        }
        ls_slot[ls_n] = slot, ls_amount[ls_n++] = (uint32_t)amount;
        if (ls_n == ls_want) {
            ls_want = -1;
            list_done();
        }
    }
}

static DWORD WINAPI watch(LPVOID unused)
{
    (void)unused;
    wchar_t path[MAX_PATH];
    _snwprintf(path, MAX_PATH, L"%lsvise.log", g_dir);
    LONGLONG at = -1, start = 0;
    char part[1024];
    size_t have = 0;
    for (;;) {
        Sleep(50);
        native_setup();
        native_step();
        if (req.state != IDLE && GetTickCount64() > req.at + DEADLINE_MS) {
            if (req.state == NATIVE)
                disarm();
            if (req.state == VERIFY)
                put_back("no cash list came to confirm it");
            say("request %u: out of time; not paid", req.id);
            if (recovering)
                recovering = 0, dry_done = 0;  // the ledger is kept; the next cash list tries again
            answer(2);
        }
        HANDLE h = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                               NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
        if (h == INVALID_HANDLE_VALUE)
            continue;
        LARGE_INTEGER size;
        if (GetFileSizeEx(h, &size)) {
            if (at < 0 || size.QuadPart < at) {
                at = start = size.QuadPart;
                have = 0;
            }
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
                        line_off = start;
                        handle(part);
                        have = 0;
                        start = at + i + 1;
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
        if (up == 0) {
            wcscpy(g_plug, g_dir);
            wcscat(g_plug, L"\\");
        }
    }
    wcscat(g_dir, L"\\");

    for (size_t i = 0; i < sizeof SPOTS / sizeof SPOTS[0] && !B; i++)
        B = (uint8_t *)VirtualAlloc((void *)(uintptr_t)SPOTS[i], 0x1000, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE);
    if (!B) {
        say("no block: every fixed address was taken; the Contractor pays cash");
        return TRUE;
    }
    chunk = (uint8_t *)VirtualAlloc(NULL, CHUNK, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE);
    memset(B, 0, 0x1000);
    *(uint32_t *)(B + 0x08) = 8;
    *(uint32_t *)(B + 0x20) = 2;
    MemoryBarrier();
    memcpy(B, "CNTRPAY1", 8);
    if (!chunk) {
        say("no scratch memory; the Contractor pays cash");
        return TRUE;
    }
    say("loaded (Buckme version 8: real payments, the ledger): block at 0x%llx", (unsigned long long)(uintptr_t)B);
    marker_read();
    CreateThread(NULL, 0, watch, NULL, 0, NULL);
    return TRUE;
}
