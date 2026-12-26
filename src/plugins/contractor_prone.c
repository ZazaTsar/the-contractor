// contractor-prone.asi: lets the player keep and use a gun while lying down (The Contractor's prone,
// scripts\lib\contractor_prone.luau).
//
// Credit: the three places in the game's code changed here, what each one is and the bytes written
// are from "worldsmith by worldsmithh", in Zyder's prone edition of it (GPL-3.0-or-later; its
// core/src/prone.rs and prone_probe.rs; licenses\WORLDSMITH-NOTICE.md). Written anew in C for VISE.
//
// Why a plugin: lying down itself is a script call. But the game stands a lying person up as soon as
// they hold something not marked as usable lying down, lets a lying person use what they hold only
// in first person, and takes the aim button as a request to crouch. Those are three tests in the
// game's code, and a script cannot change code.
//
//   1. ITEM   "may this person lie down with what they hold": answers yes.
//   2. USE    "may this person use what they hold": a lying person passes as one in first person does.
//   3. CROUCH the player's stance buttons' request for a crouch (the aim button is one of them in
//             third person): not made.
//
// How it is asked: the script asks vise.input.is_key_down for a key code nobody has (as it asks the
// disguise plugin with 0xE8), every tick for as long as it wants a change in place:
//   0x9E  change 1 (from the first asking to lie down until the player is up)
//   0x9F  changes 2 and 3 (only while the player lies)
// The answer is "down" once the change is in place, so the script knows. A change is undone as soon
// as the script stops asking while other key reads still come (the script was stopped or the player
// got up); while no key is read at all (the game is paused) everything stays as it is.
// Each change is 8 bytes written in one step, and only where the game's code is byte for byte the
// code this was written for (game build 1.0.2.1); anything else and it does nothing.
// What happens goes to contractor-prone.log, beside vise.log.

#include <windows.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#define VERSION 1
#define KEY_ITEM 0x9E
#define KEY_USE 0x9F
#define GONE_MS 400              // a change is undone this long after its last asking (other keys still read)

#define GAME_STAMP 0x6AF783D4u
#define GAME_SIZE 0x0B06D000u

// 1. `mov edx, 26h; xor r8d, r8d; jmp <item walk>`, called from one place only, the prone test.
#define R_ITEM 0x0077D0E0
static const uint8_t ITEM_GAME[13] = { 0xBA, 0x26, 0x00, 0x00, 0x00, 0x45, 0x31, 0xC0, 0xE9, 0xB3, 0xFB, 0xFF, 0xFF };
// `mov al, 1; ret`. Bytes 5 to 7 stay the game's: a thread already past the first instruction
// goes on through code that is still whole.
static const uint8_t ITEM_YES[8] = { 0xB0, 0x01, 0xC3, 0x90, 0x90, 0x45, 0x31, 0xC0 };
#define R_ITEM_CALLER 0x0077D083
static const uint8_t ITEM_CALL[7] = { 0xE8, 0x58, 0x00, 0x00, 0x00, 0x84, 0xC0 };

// 2. `call <in first person>; test al, al; jne <rest>` and then the three prone checks: the jne
// (byte 12) becomes a jmp.
#define R_USE 0x00C7B0E0
static const uint8_t USE_GAME[24] = { 0x89, 0xE9, 0x49, 0x89, 0xC7, 0xE8, 0x86, 0xC6, 0x59, 0xFF, 0x84, 0xC0,
                                      0x75, 0x40, 0x4C, 0x89, 0xF9, 0xBA, 0x02, 0x00, 0x00, 0x00, 0xE8, 0x85 };
#define USE_JUMP 12

// 3. The stance buttons' end: `call <crouch form of set-stance>` (bytes 16 to 20), then
// `mov eax, [clock]`. The call becomes one 5-byte instruction that does nothing.
#define R_CROUCH 0x0283E6A0
static const uint8_t CROUCH_GAME[23] = { 0x56, 0x48, 0x83, 0xEC, 0x20, 0x48, 0x89, 0xCE, 0x48, 0x89, 0xD1, 0x31,
                                         0xD2, 0x45, 0x31, 0xC0, 0xE8, 0x9B, 0x3E, 0xA2, 0xFE, 0x8B, 0x05 };
static const uint8_t CROUCH_NONE[5] = { 0x0F, 0x1F, 0x44, 0x00, 0x00 };
#define CROUCH_CALL 16

static wchar_t g_dir[MAX_PATH];
static uintptr_t game = 0;
static CRITICAL_SECTION cs;
static int item_open = 0, use_open = 0, crouch_open = 0;
static int item_bad = 0, use_bad = 0, crouch_bad = 0;        // not the code this was written for: left alone
static volatile ULONGLONG item_beat = 0, use_beat = 0, any_beat = 0, grace = 0;

static void say(const char *fmt, ...)
{
    char text[500];
    va_list a;
    va_start(a, fmt);
    vsnprintf(text, sizeof text, fmt, a);
    va_end(a);
    wchar_t path[MAX_PATH];
    _snwprintf(path, MAX_PATH, L"%lscontractor-prone.log", g_dir);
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

// Eight bytes of code, in one step.
static int store(uintptr_t at, const uint8_t *eight)
{
    DWORD old = 0;
    LONG64 v;
    memcpy(&v, eight, 8);
    if (!VirtualProtect((LPVOID)at, 8, PAGE_EXECUTE_READWRITE, &old))
        return 0;
    InterlockedExchange64((volatile LONG64 *)at, v);
    VirtualProtect((LPVOID)at, 8, old, &old);
    FlushInstructionCache(GetCurrentProcess(), (LPCVOID)at, 8);
    return 1;
}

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

static uintptr_t find_game(void)
{
    MEMORY_BASIC_INFORMATION mi;
    uintptr_t addr = 0x10000;
    while (addr < 0x7FFFFFFF0000ull && VirtualQuery((LPCVOID)addr, &mi, sizeof mi)) {
        uintptr_t base = (uintptr_t)mi.BaseAddress, next = base + mi.RegionSize;
        if (mi.State == MEM_COMMIT && !(mi.Protect & (PAGE_NOACCESS | PAGE_GUARD)) && mi.RegionSize >= 0x1000 &&
            is_game_header(base))
            return base;
        if (next <= addr)
            break;
        addr = next;
    }
    return 0;
}

// ---- the three changes (all under cs) ----------------------------------------------------------
static void set_item(int open)
{
    uint8_t now[13], call[7];
    if (item_bad || open == item_open)
        return;
    if (!peek(game + R_ITEM, now, 13) || !peek(game + R_ITEM_CALLER, call, 7) || memcmp(call, ITEM_CALL, 7) != 0 ||
        memcmp(now + 8, ITEM_GAME + 8, 5) != 0 || (memcmp(now, ITEM_GAME, 8) != 0 && memcmp(now, ITEM_YES, 8) != 0)) {
        item_bad = 1;
        say("1 ITEM: the game's code is not the code this was written for: left alone");
        return;
    }
    if (store(game + R_ITEM, open ? ITEM_YES : ITEM_GAME)) {
        item_open = open;
        say("1 ITEM: %s", open ? "answers yes: held things no longer stand you up" : "the game's own again");
    } else {
        item_bad = 1;
        say("1 ITEM: could not be written: left alone");
    }
}

static void set_use(int open)
{
    uint8_t now[24], eight[8];
    if (use_bad || open == use_open)
        return;
    if (!peek(game + R_USE, now, 24)) {
        use_bad = 1;
        return;
    }
    for (int i = 0; i < 24; i++) {
        if (i == USE_JUMP ? (now[i] != 0x75 && now[i] != 0xEB) : now[i] != USE_GAME[i]) {
            use_bad = 1;
            say("2 USE: the game's code is not the code this was written for: left alone");
            return;
        }
    }
    memcpy(eight, now + 8, 8);
    eight[USE_JUMP - 8] = open ? 0xEB : 0x75;
    if (store(game + R_USE + 8, eight)) {
        use_open = open;
        say("2 USE: %s", open ? "a lying person may use what they hold" : "the game's own again");
    } else {
        use_bad = 1;
        say("2 USE: could not be written: left alone");
    }
}

static void set_crouch(int open)
{
    uint8_t now[24], eight[8];
    if (crouch_bad || open == crouch_open)
        return;
    if (!peek(game + R_CROUCH, now, 24) || memcmp(now, CROUCH_GAME, CROUCH_CALL) != 0 ||
        memcmp(now + 21, CROUCH_GAME + 21, 2) != 0 ||
        (memcmp(now + CROUCH_CALL, CROUCH_GAME + CROUCH_CALL, 5) != 0 && memcmp(now + CROUCH_CALL, CROUCH_NONE, 5) != 0)) {
        crouch_bad = 1;
        say("3 CROUCH: the game's code is not the code this was written for: left alone");
        return;
    }
    memcpy(eight, now + CROUCH_CALL, 8);
    memcpy(eight, open ? CROUCH_NONE : CROUCH_GAME + CROUCH_CALL, 5);
    if (store(game + R_CROUCH + CROUCH_CALL, eight)) {
        crouch_open = open;
        say("3 CROUCH: %s", open ? "the stance buttons' crouch is not asked for" : "the game's own again");
    } else {
        crouch_bad = 1;
        say("3 CROUCH: could not be written: left alone");
    }
}

// ---- the key routine of vise-luau.asi ----------------------------------------------------------
typedef SHORT(WINAPI *fn_keys)(int vk);
static volatile fn_keys before = NULL;

static SHORT WINAPI keys(int vk)
{
    ULONGLONG now = GetTickCount64();
    if (now > any_beat + 300)   // key reads begin again (the game was paused): the script gets time to ask again
        grace = now + 1000;
    any_beat = now;
    if (vk == KEY_ITEM || vk == KEY_USE) {
        int ok = 0;
        if (!game)
            return 0;
        EnterCriticalSection(&cs);
        if (vk == KEY_ITEM) {
            item_beat = now;
            set_item(1);
            ok = item_open;
        } else {
            use_beat = now;
            set_use(1);
            set_crouch(1);
            ok = use_open && crouch_open;
        }
        LeaveCriticalSection(&cs);
        return ok ? (SHORT)-32768 : 0;
    }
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
    for (int i = 0; i < 600 && !game; i++) {   // up to 10 minutes for the game to be mapped
        game = find_game();
        if (!game)
            Sleep(1000);
    }
    if (!game) {
        say("the game (build 1.0.2.1) was not found: nothing is changed, a gun stands you up as before");
        return 0;
    }
    say("the game is at 0x%llx", (unsigned long long)game);
    uintptr_t slot = 0;
    for (int i = 0; i < 600 && !slot; i++) {
        slot = key_slot();
        if (!slot)
            Sleep(1000);
    }
    if (!slot) {
        say("vise-luau.asi's key routine was not found: nothing is changed");
        return 0;
    }
    // vise-luau fills the slot at the first key read; the helper and the disguise plugin take it
    // after that. Ours goes on top once it has settled (25 s), and passes everything else on.
    void *user = (void *)GetProcAddress(GetModuleHandleW(L"user32.dll"), "GetAsyncKeyState");
    ULONGLONG first = 0;
    for (;;) {
        void *now = *(void *volatile *)slot;
        if (now && !first)
            first = GetTickCount64();
        if (now && first && GetTickCount64() - first > (now != user ? 5000u : 25000u))
            break;
        Sleep(250);
    }
    before = (fn_keys) * (void *volatile *)slot;
    void *was = InterlockedCompareExchangePointer((void *volatile *)slot, (void *)keys, (void *)before);
    if (was != (void *)before) {
        before = (fn_keys)was;
        InterlockedExchangePointer((void *volatile *)slot, (void *)keys);
    }
    say("the key routine is ours (slot 0x%llx; it passes on to 0x%llx)", (unsigned long long)slot,
        (unsigned long long)(uintptr_t)before);
    // A change whose asking has stopped is undone, as long as keys are still being read.
    for (;;) {
        Sleep(50);
        ULONGLONG any = any_beat;
        if (GetTickCount64() < grace)
            continue;
        EnterCriticalSection(&cs);
        if (item_open && any > item_beat + GONE_MS)
            set_item(0);
        if ((use_open || crouch_open) && any > use_beat + GONE_MS) {
            set_use(0);
            set_crouch(0);
        }
        LeaveCriticalSection(&cs);
    }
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
    say("loaded (version %d)", VERSION);
    CreateThread(NULL, 0, setup, NULL, 0, NULL);
    return TRUE;
}
