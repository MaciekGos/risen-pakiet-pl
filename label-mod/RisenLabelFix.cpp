// RisenLabelFix - probna wtyczka ASI na etykiety obiektow w Risen (3440x1440).
// Haczyk na gCGUIEntityRenderer::DrawScreenMessages i ::CalcTextRect (Game.dll).
// Zalozenie: etykiety sa liczone w wirtualnym ukladzie 1920x1080 i skalowane
// niejednorodnie do ekranu (x: szerokosc/1920, y: wysokosc/1080), wiec na 21:9
// tekst jest rozciagniety w poziomie. Wtyczka na czas rysowania etykiet ustawia
// skale pozioma rowna pionowej i przesuwa srodek tekstu, zeby zostal w tym samym
// miejscu na ekranie.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>
#include <share.h>
#include <math.h>
#include <stdint.h>

static const uintptr_t RVA_CALCTEXT = 0x87a000;
static const uintptr_t RVA_DRAWMESSAGES = 0x87a320;

static bool  g_enable = true;
static int   g_log = 1;
static float g_forced = 0.0f;

static volatile LONG g_active = 0;
static float g_ratio = 1.0f;
static HMODULE g_self = 0;
static wchar_t g_ini[MAX_PATH];
static wchar_t g_logpath[MAX_PATH];
static FILE* g_logf = 0;
static int g_calcLogs = 0;
static int g_msgLogs = 0;

typedef void* (*GetDeviceFn)(void);
static GetDeviceFn g_getDevice = 0;

typedef bool (__fastcall *CalcFn)(void*, void*, void*, void*, void*, void*, void*, float*);
typedef bool (__fastcall *MsgsFn)(void*, void*, void*);
static CalcFn g_origCalc = 0;
static MsgsFn g_origMsgs = 0;

static void logf(const char* fmt, ...)
{
    if (!g_logf) return;
    va_list ap;
    va_start(ap, fmt);
    vfprintf(g_logf, fmt, ap);
    va_end(ap);
    fputc('\n', g_logf);
    fflush(g_logf);
}

static bool patchJump(BYTE* target, const BYTE* expect, int len, void* detour, void** origOut)
{
    if (memcmp(target, expect, len) != 0) return false;
    BYTE* tramp = (BYTE*)VirtualAlloc(0, 64, MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE);
    if (!tramp) return false;
    memcpy(tramp, target, len);
    BYTE* p = tramp + len;
    p[0] = 0x48; p[1] = 0xB8;
    *(uint64_t*)(p + 2) = (uint64_t)(target + len);
    p[10] = 0xFF; p[11] = 0xE0;

    DWORD old = 0;
    if (!VirtualProtect(target, 32, PAGE_EXECUTE_READWRITE, &old)) return false;
    target[0] = 0x48; target[1] = 0xB8;
    *(uint64_t*)(target + 2) = (uint64_t)detour;
    target[10] = 0xFF; target[11] = 0xE0;
    DWORD dummy = 0;
    VirtualProtect(target, 32, old, &dummy);
    FlushInstructionCache(GetCurrentProcess(), target, 32);
    *origOut = (void*)tramp;
    return true;
}

static bool __fastcall hkCalcTextRect(void* self, void* dev, void* m, void* v1, void* v2,
                                      void* ustr, void* rect, float* out)
{
    bool r = g_origCalc(self, dev, m, v1, v2, ustr, rect, out);
    if (r && rect && g_active && g_ratio > 0.01f && fabsf(g_ratio - 1.0f) > 0.002f) {
        int* rc = (int*)rect;
        int l = rc[0], t = rc[1], rr = rc[2], b = rc[3];
        int w = rr - l;
        float cx = (l + rr) * 0.5f;
        int nc = (int)lroundf(cx * g_ratio);
        rc[0] = nc - w / 2;
        rc[2] = rc[0] + w;
        if (g_log && g_calcLogs < 60) {
            g_calcLogs++;
            logf("CALC in=(%d,%d,%d,%d) out=(%d,%d,%d,%d) ratio=%.4f f=%.3f",
                 l, t, rr, b, rc[0], rc[1], rc[2], rc[3], g_ratio, out ? *out : 0.0f);
        }
    }
    return r;
}

static bool __fastcall hkDrawScreenMessages(void* self, void* dev, void* sprite)
{
    float* ds = dev ? (float*)((char*)dev + 0x1e4) : 0;
    float sx = 0.0f, sy = 0.0f;
    bool changed = false;
    float oldx = 0.0f;

    void* curdev = g_getDevice ? g_getDevice() : 0;
    bool devOk = (dev && dev == curdev);

    if (ds) { sx = ds[0]; sy = ds[1]; }

    if (g_log && g_msgLogs < 30) {
        g_msgLogs++;
        logf("MSGS dev=%p cur=%p ok=%d scale=(%.4f,%.4f,%.4f)", dev, curdev, (int)devOk, ds ? ds[0] : 0.0f,
             ds ? ds[1] : 0.0f, ds ? ds[2] : 0.0f);
    }

    if (g_enable && devOk && sx > 0.05f && sx < 50.0f && sy > 0.05f && sy < 50.0f) {
        float ratio = sx / sy;
        if (g_forced > 0.01f && fabsf(ratio - 1.0f) < 0.01f) ratio = g_forced;
        if (fabsf(ratio - 1.0f) > 0.01f) {
            oldx = sx;
            g_ratio = ratio;
            g_active = 1;
            ds[0] = sy;
            changed = true;
            if (g_log && g_msgLogs <= 30) {
                logf("MSGS fix: sx %.4f -> %.4f, ratio=%.4f", oldx, sy, ratio);
            }
        }
    }

    bool r = g_origMsgs(self, dev, sprite);

    if (changed) {
        ds[0] = oldx;
        g_active = 0;
    }
    return r;
}

static void readIni(void)
{
    g_enable = GetPrivateProfileIntW(L"LabelFix", L"Enabled", 1, g_ini) != 0;
    g_log    = GetPrivateProfileIntW(L"LabelFix", L"Log", 1, g_ini);
    wchar_t buf[64];
    GetPrivateProfileStringW(L"LabelFix", L"ForcedRatio", L"0", buf, 64, g_ini);
    g_forced = (float)_wtof(buf);
}

static DWORD WINAPI initThread(LPVOID)
{
    // Czekaj na wczytanie Game.dll.
    HMODULE game = 0;
    for (int i = 0; i < 600 && !game; i++) {
        game = GetModuleHandleW(L"Game.dll");
        if (!game) Sleep(200);
    }
    if (!game) return 0;
    Sleep(3000);

    readIni();

    if (g_log) {
        g_logf = _wfsopen(g_logpath, L"w", _SH_DENYNO);
        logf("==== RisenLabelFix start ====");
        logf("ini: Enabled=%d Log=%d ForcedRatio=%.4f", (int)g_enable, g_log, g_forced);
    }

    HMODULE eng = GetModuleHandleW(L"Engine.dll");
    if (eng) {
        g_getDevice = (GetDeviceFn)GetProcAddress(eng, "?GetDevice@eCGuiModule2@@SAPEAVeCGuiDevice2@@XZ");
    }
    logf("Game.dll=%p Engine.dll=%p GetDevice=%p", game, eng, g_getDevice);

    const BYTE expCalc[15] = { 0x48,0x8b,0xc4,0x48,0x89,0x58,0x08,0x48,0x89,0x70,0x10,0x48,0x89,0x78,0x18 };
    const BYTE expMsgs[14] = { 0x40,0x53,0x55,0x41,0x57,0x48,0x83,0xec,0x50,0x48,0x83,0x79,0x20,0x00 };

    bool ok1 = patchJump((BYTE*)game + RVA_CALCTEXT, expCalc, 15, (void*)hkCalcTextRect, (void**)&g_origCalc);
    bool ok2 = patchJump((BYTE*)game + RVA_DRAWMESSAGES, expMsgs, 14, (void*)hkDrawScreenMessages, (void**)&g_origMsgs);
    logf("hook CalcTextRect=%d DrawScreenMessages=%d", (int)ok1, (int)ok2);
    if (ok1 && ok2) logf("OK: wtyczka aktywna");
    else {
        int k = 0;
        const BYTE* b = (const BYTE*)game + RVA_CALCTEXT;
        logf("CalcTextRect bytes: %02X %02X %02X %02X %02X %02X %02X %02X %02X %02X %02X %02X %02X %02X %02X",
             b[0],b[1],b[2],b[3],b[4],b[5],b[6],b[7],b[8],b[9],b[10],b[11],b[12],b[13],b[14]);
        b = (const BYTE*)game + RVA_DRAWMESSAGES;
        logf("DrawScreenMessages bytes: %02X %02X %02X %02X %02X %02X %02X %02X %02X %02X %02X %02X %02X %02X",
             b[0],b[1],b[2],b[3],b[4],b[5],b[6],b[7],b[8],b[9],b[10],b[11],b[12],b[13]);
        (void)k;
    }
    return 0;
}

BOOL WINAPI DllMain(HINSTANCE inst, DWORD reason, LPVOID)
{
    if (reason == DLL_PROCESS_ATTACH) {
        g_self = inst;
        DisableThreadLibraryCalls(inst);
        GetModuleFileNameW(inst, g_ini, MAX_PATH);
        wchar_t* slash = wcsrchr(g_ini, L'\\');
        if (slash) slash[1] = 0;
        // Log do %LOCALAPPDATA%\Risen (folder gry w Program Files bywa tylko do odczytu).
        wchar_t lad[MAX_PATH] = {0};
        if (GetEnvironmentVariableW(L"LOCALAPPDATA", lad, MAX_PATH) > 0) {
            wcscpy(g_logpath, lad);
            wcscat(g_logpath, L"\\Risen\\");
            CreateDirectoryW(g_logpath, 0);
            wcscat(g_logpath, L"RisenLabelFix.log");
        } else {
            wcscpy(g_logpath, g_ini);
            wcscat(g_logpath, L"RisenLabelFix.log");
        }
        wcscat(g_ini, L"RisenLabelFix.ini");
        if (GetFileAttributesW(g_ini) == INVALID_FILE_ATTRIBUTES) {
            WritePrivateProfileStringW(L"LabelFix", L"Enabled", L"1", g_ini);
            WritePrivateProfileStringW(L"LabelFix", L"Log", L"1", g_ini);
            WritePrivateProfileStringW(L"LabelFix", L"ForcedRatio", L"0", g_ini);
        }
        HANDLE h = CreateThread(0, 0, initThread, 0, 0, 0);
        if (h) CloseHandle(h);
    }
    return TRUE;
}
