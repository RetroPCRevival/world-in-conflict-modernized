// World in Conflict Modernized helper add-on for ReShade (32-bit, D3D10; no C runtime).
//  1. frame limiter for every present (menus, loading, gameplay)          [WICMODERN] FPSLimit=120  (0 = off)
//  2. runs chosen effects inside the frame, before smoke and HUD          [WICMODERN] World=tech@file.fx,...  Final=tech@file.fx,...
//  3. 16x anisotropic filtering on the game's mip-mapped samplers         [WICMODERN] Aniso=16  LodBias=-50 (hundredths)
//  4. diagnostics only when asked by environment variables: WICMODERN_SHOTS=5.0,12.5  WICMODERN_TRACE=5.0  WICMODERN_OUT=<folder>
#include "reshade-sdk/reshade_events.hpp"
extern "C" {
typedef void *H; typedef unsigned long D; typedef long long I64;
#define W __declspec(dllimport) 
W H __stdcall GetModuleHandleA(const char *); W void *__stdcall GetProcAddress(H, const char *); W int __stdcall K32EnumProcessModules(H, H *, D, D *); W H __stdcall GetCurrentProcess();
W int __stdcall QueryPerformanceCounter(I64 *); W int __stdcall QueryPerformanceFrequency(I64 *); W H __stdcall CreateWaitableTimerExW(void *, void *, D, D); W int __stdcall SetWaitableTimer(H, const I64 *, long, void *, void *, int); W D __stdcall WaitForSingleObject(H, D);
W H __stdcall CreateFileA(const char *, D, D, void *, D, D, H); W int __stdcall WriteFile(H, const void *, D, D *, void *); W int __stdcall CloseHandle(H); W D __stdcall GetEnvironmentVariableA(const char *, char *, D);
W void *__stdcall VirtualAlloc(void *, D, D, D); W int __stdcall VirtualFree(void *, D, D); W H __stdcall LoadLibraryA(const char *); W int __cdecl wsprintfA(char *, const char *, ...);
int _fltused = 1;
void *__cdecl memset(void *d, int c, size_t n) { volatile char *p = (volatile char *)d; while (n--) *p++ = (char)c; return d; }
void *__cdecl memcpy(void *d, const void *s, size_t n) { volatile char *p = (volatile char *)d; const char *q = (const char *)s; while (n--) *p++ = *q++; return d; }
}
int __cdecl _purecall() { return 0; }
void __cdecl operator delete(void *, size_t) {}
using namespace reshade; using namespace reshade::api;
static H self, rs; static void (*logf_)(void *, int, const char *); static bool (*cfg_)(void *, effect_runtime *, const char *, const char *, char *, size_t *);
static void say(const char *m) { if (logf_) logf_(self, 3, m); }
static int num(const char *s) { int v = 0, g = 1; if (*s == '-') { g = -1; s++; } while (*s >= '0' && *s <= '9') v = v * 10 + *s++ - '0'; return v * g; }
static int cfgi(const char *k, int def) { char b[32]; size_t n = sizeof b; for (auto &c : b) c = 0; return cfg_ && cfg_(self, nullptr, "WICMODERN", k, b, &n) && b[0] ? num(b) : def; }

// ---- limiter -------------------------------------------------------------------------------------------------------
static I64 qf, nextT; static H timer; static int limit = 120;
static I64 now() { I64 t; QueryPerformanceCounter(&t); return t; }
static void pace() {
    if (limit <= 0) return;
    I64 step = (int)qf / limit, t = now();
    if (!nextT || t > nextT + step) { nextT = t + step; return; }            // late or first frame: restart the schedule, no catch-up burst
    int left = (int)(nextT - t), us10 = left;                                  // QPC runs at 10 MHz = 100 ns units on Windows 10/11
    if (timer && qf == 10000000 && us10 > 12000) { I64 due = -(I64)(us10 - 8000); if (SetWaitableTimer(timer, &due, 0, nullptr, nullptr, 0)) WaitForSingleObject(timer, 100); }
    while ((t = now()) < nextT) __builtin_ia32_pause();
    nextT += step;
}

// ---- shader identification -----------------------------------------------------------------------------------------
enum { N = 16384 }; struct Ent { uint64_t h; uint32_t crc; int kind; }; static Ent tab[N]; static uint32_t crct[256];
static uint32_t crc(const uint8_t *p, size_t n) { uint32_t c = ~0u; while (n--) c = crct[(c ^ *p++) & 255] ^ c >> 8; return ~c; }
static uint32_t rd32(const uint8_t *p) { return p[0] | p[1] << 8 | p[2] << 16 | (uint32_t)p[3] << 24; }
// Shader id = CRC-32 of the instructions only (SHDR/SHEX part of the compiled shader). The game compiles its shaders on each PC, and the compiler leaves random
// filler bytes in the ISGN/OSGN parts (and so in the checksum), so an id of the whole file is different on every installation.
static uint32_t shader_id(const uint8_t *p, size_t n) {
    if (n >= 32 && rd32(p) == 0x43425844) { uint32_t cnt = rd32(p + 28); if (cnt <= 64 && 32 + cnt * 4 <= n) for (uint32_t i = 0; i < cnt; i++) {       // "DXBC"
        uint32_t o = rd32(p + 32 + i * 4); if (o > n || n - o < 8) continue; uint32_t t = rd32(p + o), z = rd32(p + o + 4); if ((t == 0x52444853 || t == 0x58454853) && z <= n - o - 8) return crc(p + o + 8, z); } }
    return crc(p, n); }
static Ent *slot(uint64_t h) { uint32_t i = ((uint32_t)h >> 4) * 2654435761u >> 18; for (int k = 0; k < N; k++, i = (i + 1) & (N - 1)) if (tab[i].h == h || !tab[i].h) return &tab[i]; return nullptr; }
static uint32_t worldIds[16], finalIds[16], transIds[400]; static int nw, nf, ntr;   // kind 1 = shadow pass, 2 = end of 3D scene, 3 = transparent things
static int hexlist(const char *k, uint32_t *o, int m16) { static char b[4096]; size_t n = sizeof b; for (auto &c : b) c = 0; int m = 0; if (!cfg_(self, nullptr, "WICMODERN", k, b, &n)) return 0; for (size_t i = 0; i + 1 < n && i + 1 < sizeof b; i++) if (!b[i] && b[i + 1]) b[i] = ',';   /* lists come back NUL-separated */
   
    for (char *s = b; *s && m < m16;) { uint32_t v = 0; int d = 0; for (;; s++) { char c = *s; int x = c >= '0' && c <= '9' ? c - '0' : c >= 'a' && c <= 'f' ? c - 87 : c >= 'A' && c <= 'F' ? c - 55 : -1; if (x < 0) break; v = v << 4 | x; d++; } if (d) o[m++] = v; if (*s) s++; } return m; }
static void on_pipe(device *, pipeline_layout, uint32_t n, const pipeline_subobject *s, pipeline p) {
    for (uint32_t i = 0; i < n; i++) if (s[i].type == pipeline_subobject_type::pixel_shader && s[i].data) {
        auto d = (const shader_desc *)s[i].data; if (!d->code || !d->code_size) continue; uint32_t c = shader_id((const uint8_t *)d->code, d->code_size); int kind = 0;
        for (int k = 0; k < nw; k++) if (worldIds[k] == c) kind = 1; for (int k = 0; k < nf; k++) if (finalIds[k] == c) kind = 2; for (int k = 0; k < ntr; k++) if (transIds[k] == c) kind = 3;
        const uint8_t *q = (const uint8_t *)d->code;                             // our own packaged shaders carry a marker constant, so they are found whatever the compiler does
        for (size_t j = 0; j + 4 <= d->code_size; j += 4) { float f = *(const float *)(q + j); if (f == 77341.625f) kind = 1; if (f == 77342.625f) kind = 2; }
        if (Ent *e = slot(p.handle)) { e->h = p.handle; e->crc = c; e->kind = kind; }
        if (kind == 1 || kind == 2) { char b[96]; wsprintfA(b, "hook shader %08x kind %d", c, kind); say(b); }
    }
}

// ---- hidden engine quality values: [WICMODERN] Tune=address:type:expected:new,...  written only if the expected original value is found -----
static float fnum(const char *&s) { float v = 0, f = 0, g = 1; if (*s == '-') { g = -1; s++; } for (; (*s >= '0' && *s <= '9') || *s == '.'; s++) if (*s == '.') f = .1f; else if (f) { v += (*s - '0') * f; f *= .1f; } else v = v * 10 + (*s - '0'); return v * g; }
static void tune() { static char b[4096]; size_t n = sizeof b; for (auto &c : b) c = 0; if (!cfg_(self, nullptr, "WICMODERN", "Tune", b, &n)) return; for (size_t i = 0; i + 1 < n; i++) if (!b[i] && b[i + 1]) b[i] = ',';
    int ok = 0, bad = 0; if ((size_t)GetModuleHandleA(nullptr) != 0x400000) return;
    for (const char *s = b; *s;) { uint32_t a = 0; for (; *s && *s != ':'; s++) a = a << 4 | (uint32_t)(*s <= '9' ? *s - '0' : *s - 'a' + 10); if (!*s) break; char t = s[1]; s += 3; float o = fnum(s); if (*s == ':') s++; float v = fnum(s); while (*s && *s != ',') s++; if (*s) s++;
        if (a < 0xdf0000 || a >= 0xe33000) { bad++; continue; }
        if (t == 'f') { float *p = (float *)(size_t)a, d = *p - o; if (d < .001f && d > -.001f) { *p = v; ok++; } else bad++; } else if (t == 'i') { int *p = (int *)(size_t)a; if (*p == (int)o) { *p = (int)v; ok++; } else bad++; } else { uint8_t *p = (uint8_t *)(size_t)a; if (*p == (uint8_t)o) { *p = (uint8_t)v; ok++; } else bad++; } }
    char l[96]; wsprintfA(l, "engine values set: %d, refused: %d", ok, bad); say(l); }

// ---- effects inside the frame --------------------------------------------------------------------------------------
static effect_runtime *rt; static effect_technique world[12], fin[12], shad[12]; static int nWorld, nFin, nShad; static bool scanned, didS, didW, didF, busy; static uint64_t mainRtv;
static Ent *ps; static resource_view rtv; static unsigned draws, frames, hooks;
static int techs(const char *k, effect_technique *o) { static char b[1024]; size_t n = sizeof b; for (auto &c : b) c = 0; int m = 0; if (!cfg_(self, nullptr, "WICMODERN", k, b, &n)) return 0; for (size_t i = 0; i + 1 < n && i + 1 < sizeof b; i++) if (!b[i] && b[i + 1]) b[i] = ',';   /* lists come back NUL-separated */
   
    for (char *s = b; *s && m < 12;) { char *t = s, *f = nullptr; while (*s && *s != ',') { if (*s == '@') { *s = 0; f = s + 1; } s++; } if (*s) *s++ = 0; if (!f) continue;
        auto x = rt->find_technique(f, t); char l[256]; wsprintfA(l, "%s technique %s %s", k, t, x.handle ? "ready" : "NOT FOUND"); say(l); if (x.handle) o[m++] = x; } return m; }
static void on_rt(effect_runtime *r) { rt = r; scanned = false; } static void on_rtx(effect_runtime *r) { if (rt == r) rt = nullptr; } static void on_reload(effect_runtime *r) { rt = r; scanned = false; }
struct SB { virtual long __stdcall QI(void *, void **) = 0; virtual D __stdcall AddRef() = 0; virtual D __stdcall Release() = 0; virtual long __stdcall Capture() = 0; virtual long __stdcall Apply() = 0; virtual long __stdcall ReleaseAll() = 0; };
static SB *sb; static uint64_t sbDev; static uint8_t mask[256];
static bool state(device *dev) {
    if (sb && sbDev == dev->get_native()) return true; if (dev->get_api() != device_api::d3d10) return false;
    H m = LoadLibraryA("d3d10.dll"); auto en = (long(__stdcall *)(void *))GetProcAddress(m, "D3D10StateBlockMaskEnableAll"); auto cr = (long(__stdcall *)(void *, void *, SB **))GetProcAddress(m, "D3D10CreateStateBlock");
    if (!en || !cr || en(mask) < 0 || cr((void *)(size_t)dev->get_native(), mask, &sb) < 0) { sb = nullptr; return false; } sbDev = dev->get_native(); say("state block ready"); return true; }
static void run(command_list *c, effect_technique *t, int n, const char *name) {
    if (!rt || !n || busy || !rtv.handle || !rt->get_effects_state() || !state(c->get_device())) return;
    busy = true; resource_view keep = rtv; sb->Capture(); for (int i = 0; i < n; i++) rt->render_technique(t[i], c, keep, keep); sb->Apply(); sb->ReleaseAll(); rtv = keep; busy = false; hooks++;
    static const char *told[3]; for (auto &x : told) { if (x == name) break; if (!x) { x = name; char b[96]; wsprintfA(b, "%s stage running, %d effects", name, n); say(b); break; } } }

// ---- trace and captures (diagnostics) ------------------------------------------------------------------------------
static float shots[32]; static int nShots, iShot; static float traceAt = -1; static I64 t0; static char outdir[260]; static H tf; static int late;
static int times(const char *k, float *o, int m) { char b[256]; for (auto &c : b) c = 0; if (!GetEnvironmentVariableA(k, b, 255)) return 0; int n = 0; for (char *s = b; *s && n < m;) { float v = 0, f = 0; for (; *s && *s != ','; s++) if (*s == '.') f = .1f; else if (f) { v += (*s - '0') * f; f *= .1f; } else v = v * 10 + (*s - '0'); o[n++] = v; if (*s) s++; } return n; }
static void trace(char kind, unsigned n) { char b[160]; D w; int l = wsprintfA(b, "%u %c ps=%08x kind=%d rtv=%08x n=%u\r\n", draws, kind, ps ? ps->crc : 0, ps ? ps->kind : 0, (unsigned)rtv.handle, n); WriteFile(tf, b, l, &w, nullptr); }
static void shoot() { uint32_t w, h; rt->get_screenshot_width_and_height(&w, &h); D sz = w * h * 4; void *p = VirtualAlloc(nullptr, sz, 0x3000, 4); if (!p) return;
    if (rt->capture_screenshot(p)) { char f[320]; wsprintfA(f, "%s\\shot%02d_%ux%u.raw", outdir, iShot, w, h); H x = CreateFileA(f, 0x40000000, 0, nullptr, 2, 0, nullptr); D o; if (x != (H)-1) { WriteFile(x, p, sz, &o, nullptr); CloseHandle(x); } } VirtualFree(p, 0, 0x8000); }

static uint32_t hideIds[16]; static int nHide;                                   // WICMODERN_HIDE: leaves the benchmark's FPS bar out of publication pictures
static bool hidden(unsigned n) { if ((n == 30 || n == 18 || n == 12 || n == 6) && ps && nHide && (didF || draws > 250)) for (int i = 0; i < nHide; i++) if (hideIds[i] == ps->crc) return true; return false; }
static void on_bind(command_list *, pipeline_stage s, pipeline p) { if (busy || !((uint32_t)s & (uint32_t)pipeline_stage::pixel_shader)) return; ps = nullptr; if (p.handle) { Ent *e = slot(p.handle); if (e && e->h) ps = e; } }
static void on_om(command_list *, uint32_t n, const resource_view *r, resource_view) { if (!busy) rtv = n ? r[0] : resource_view{0}; }
static void before(command_list *c) { if (didS && !didW && rtv.handle == mainRtv && (ps->kind == 3 || ps->kind == 2)) { didW = true; run(c, world, nWorld, "World"); } }
static bool after(command_list *c) { return ps->kind == 1 ? !didS : ps->kind == 2 && !didF; }
static void go(command_list *c) { if (ps->kind == 1) { didS = true; mainRtv = rtv.handle; run(c, shad, nShad, "Shadow"); } else { didF = true; run(c, fin, nFin, "Final"); } }
template <class F> static bool any(command_list *c, char k, unsigned n, F f) {
    if (busy) return false; draws++; if (tf) trace(k, n); if (hidden(n)) return true; if (!ps || !ps->kind) return false; before(c); if (!after(c)) return false; busy = true; f(); busy = false; go(c); return true; }
static bool on_draw(command_list *c, uint32_t a, uint32_t b, uint32_t d, uint32_t e) { return any(c, 'd', a, [&] { c->draw(a, b, d, e); }); }
static bool on_drawi(command_list *c, uint32_t a, uint32_t b, uint32_t d, int32_t v, uint32_t e) { return any(c, 'i', a, [&] { c->draw_indexed(a, b, d, v, e); }); }
static bool on_samp(device *, sampler_desc &d) {
    static int an = cfgi("Aniso", 16), lb = cfgi("LodBias", 0); if (busy || an <= 0) return false;
    if (d.filter != filter_mode::min_mag_mip_linear && d.filter != filter_mode::anisotropic || d.max_lod <= 0) return false;
    d.filter = filter_mode::anisotropic; d.max_anisotropy = (float)an; d.mip_lod_bias += lb * .01f; return true; }
static void on_rpresent(effect_runtime *r) {                                     // after effects, before the limiter
    rt = r; if (!scanned) { nWorld = techs("World", world); nFin = techs("Final", fin); nShad = techs("Shadow", shad); scanned = true; }
    float t = -1; if (draws > 250 && !t0 && ++late > 5) t0 = now(); if (t0) t = (float)(int)((now() - t0) >> 10) * (1024.f / (float)(int)qf);
    if (tf) { CloseHandle(tf); tf = nullptr; } if (traceAt >= 0 && t >= traceAt) { traceAt = -1; char f[320]; wsprintfA(f, "%s\\trace.txt", outdir); tf = CreateFileA(f, 0x40000000, 1, nullptr, 2, 0, nullptr); if (tf == (H)-1) tf = nullptr; }
    if (iShot < nShots && t >= shots[iShot]) { shoot(); iShot++; }
    if (++frames % 20000 == 0) { char b[96]; wsprintfA(b, "frames %u, in-frame effect runs %u", frames, hooks); say(b); }
    draws = 0; didS = didW = didF = false; }
static void on_present(command_queue *, swapchain *, const rect *, const rect *, uint32_t, const rect *) { pace(); }

extern "C" __declspec(dllexport) const char *NAME = "WiC Modernized";
extern "C" __declspec(dllexport) const char *DESCRIPTION = "120 FPS limiter, effect placement, texture filtering";
template <addon_event e> static void reg(typename addon_event_traits<e>::decl f) { static auto r = (void (*)(void *, addon_event, void *))GetProcAddress(rs, "ReShadeRegisterEventForAddon"); r(self, e, (void *)f); }
extern "C" int __stdcall DllMain(H h, D why, void *) {
    if (why == 1) {
        self = h; H mods[1024]; D n = 0; if (!K32EnumProcessModules(GetCurrentProcess(), mods, sizeof mods, &n)) return 0;
        for (D i = 0; i < n / sizeof(H) && i < 1024; i++) if (GetProcAddress(mods[i], "ReShadeRegisterAddon")) { rs = mods[i]; break; }
        if (!rs || !((bool (*)(void *, uint32_t))GetProcAddress(rs, "ReShadeRegisterAddon"))(h, 21)) return 0;
        logf_ = (decltype(logf_))GetProcAddress(rs, "ReShadeLogMessage"); cfg_ = (decltype(cfg_))GetProcAddress(rs, "ReShadeGetConfigValue");
        for (uint32_t i = 0; i < 256; i++) { uint32_t c = i; for (int k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320u ^ c >> 1 : c >> 1; crct[i] = c; }
        QueryPerformanceFrequency(&qf); timer = CreateWaitableTimerExW(nullptr, nullptr, 2, 0x1F0003); limit = cfgi("FPSLimit", 120);
        char lim[16] = {}; if (GetEnvironmentVariableA("WICMODERN_LIMIT", lim, 15)) limit = num(lim);
        nw = hexlist("ShadowIds", worldIds, 16); nf = hexlist("FinalIds", finalIds, 16); ntr = hexlist("TransIds", transIds, 400); tune();
        if (GetEnvironmentVariableA("WICMODERN_OUT", outdir, 259)) { nShots = times("WICMODERN_SHOTS", shots, 32); times("WICMODERN_TRACE", &traceAt, 1); }
        char hb[160] = {}; if (GetEnvironmentVariableA("WICMODERN_HIDE", hb, 159)) for (char *s = hb; *s && nHide < 16;) { uint32_t v = 0; for (; *s && *s != ','; s++) v = v << 4 | (uint32_t)(*s <= '9' ? *s - '0' : *s - 'a' + 10); hideIds[nHide++] = v; if (*s) s++; }
        reg<addon_event::init_pipeline>(on_pipe); reg<addon_event::bind_pipeline>(on_bind); reg<addon_event::bind_render_targets_and_depth_stencil>(on_om); reg<addon_event::draw>(on_draw); reg<addon_event::draw_indexed>(on_drawi);
        reg<addon_event::create_sampler>(on_samp); reg<addon_event::init_effect_runtime>(on_rt); reg<addon_event::destroy_effect_runtime>(on_rtx); reg<addon_event::reshade_reloaded_effects>(on_reload); reg<addon_event::reshade_present>(on_rpresent); reg<addon_event::present>(on_present);
        char b[96]; wsprintfA(b, "loaded: limiter %d FPS, %d world / %d final shader ids", limit, nw, nf); say(b);
    } else if (why == 0 && rs) ((void (*)(void *))GetProcAddress(rs, "ReShadeUnregisterAddon"))(h);
    return 1; }
