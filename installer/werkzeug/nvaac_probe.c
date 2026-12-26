/* nvaac_probe: prueft den im MMI vorhandenen AAC-Dekoder (libnvmedia_audio.so),
 * den Android Auto nutzt. Eigenes Programm, liest nur, aendert nichts am Geraet.
 * Aufrufform aus /eso/bin/apps/gal zurueckgelesen (siehe LIESMICH.md). */
#include <dlfcn.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

struct rahmen { const unsigned char *d; unsigned n; };
#include "nvaac_daten.h"

typedef void *(*create_t)(int);
typedef int (*config_t)(void *, void *);
typedef int (*decode_t)(void *, const void *, uint32_t *, void *, uint32_t *, void *);
typedef int (*simple_t)(void *);

static create_t f_create; static config_t f_set; static decode_t f_decode;
static simple_t f_flush, f_destroy;
#define BLOCK 0x64
#define RAND 64
static uint8_t block[BLOCK + RAND] __attribute__((aligned(8)));
static int16_t aus[32768] __attribute__((aligned(8)));

static void bei_signal(int s)
{
    static const char t[] = "!! Signal im Pruefprogramm, Abbruch\n";
    (void)write(1, t, sizeof(t) - 1);
    _exit(40 + s);
}
static void set32(unsigned o, uint32_t v) { memcpy(block + o, &v, 4); }
static void zeige_block(const char *wann)
{
    unsigned i; uint32_t v;
    printf("  block %s:", wann);
    for (i = 0; i < BLOCK; i += 4) { memcpy(&v, block + i, 4); if (v) printf(" +%02x=%x", i, (unsigned)v); }
    printf("\n");
}
static void werte(unsigned bytes)
{
    unsigned n = bytes / 4, i, k;
    for (k = 0; k < 2; ++k) {
        int max = 0, wechsel = 0, vor = 0;
        for (i = 0; i < n; ++i) {
            int v = aus[2 * i + k], a = v < 0 ? -v : v;
            if (a > max) max = a;
            if (i && ((v >= 0) != (vor >= 0))) ++wechsel;
            vor = v;
        }
        printf(" k%u: max=%d wechsel=%d", k, max, wechsel);
    }
}
static void lauf(const char *name, const struct rahmen *r, unsigned anzahl, unsigned index, unsigned wert2c)
{
    void *dec; unsigned i, j; int rc; unsigned gesamt = 0;
    printf("== %s: Abtastraten-Index %u, +0x2c=%#x ==\n", name, index, wert2c);
    memset(block, 0, BLOCK); memset(block + BLOCK, 0xA5, RAND);
    set32(0x28, 2); set32(0x2c, wert2c); set32(0x30, index); set32(0x40, 2);
    dec = f_create(4);
    printf("  Create(4): %s\n", dec ? "ok" : "NULL");
    if (!dec) return;
    rc = f_set(dec, block);
    printf("  ConfigSet: %d\n", rc);
    zeige_block("nach ConfigSet");
    for (i = 0; rc == 0 && i < anzahl; ++i) {
        const unsigned char *ein = r[i].d; unsigned rest = r[i].n;
        for (j = 0; j < 4 && rest; ++j) {
            uint32_t el = rest, al = sizeof(aus);
            int d = f_decode(dec, ein, &el, aus, &al, block);
            printf("  Rahmen %2u.%u (%3u B): rc=%d verbraucht=%u erzeugt=%u", i, j, rest, d,
                   (unsigned)el, (unsigned)al);
            if (d == 0 && al && al <= sizeof(aus)) { werte(al); gesamt += al; }
            printf("\n");
            if (d != 0 || el > rest || (!el && !al)) { if (d != 0) rc = d; break; }
            ein += el; rest -= el;
        }
        if (i == 2) zeige_block("nach Rahmen 2");
    }
    printf("  Summe erzeugt: %u Byte aus %u Rahmen\n", gesamt, anzahl);
    for (i = 0; i < RAND; ++i) if (block[BLOCK + i] != 0xA5) { printf("  !! Block ueberschrieben ab +%#x\n", BLOCK + i); break; }
    if (f_flush) printf("  Flush: %d\n", f_flush(dec));
    if (f_destroy) { f_destroy(dec); printf("  Destroy: ok\n"); }
    fflush(stdout);
}
int main(int argc, char **argv)
{
    static const char *pfade[] = { "libnvmedia_audio.so", "/mnt/app/root/lib-target/libnvmedia_audio.so" };
    void *lib = 0; unsigned i;
    setvbuf(stdout, 0, _IOLBF, 0);
    signal(SIGSEGV, (__typeof__(SIG_DFL))bei_signal); signal(SIGBUS, (__typeof__(SIG_DFL))bei_signal); signal(SIGILL, (__typeof__(SIG_DFL))bei_signal);
    signal(SIGFPE, (__typeof__(SIG_DFL))bei_signal); signal(SIGALRM, (__typeof__(SIG_DFL))bei_signal); signal(SIGABRT, (__typeof__(SIG_DFL))bei_signal);
    alarm(20);
    if (argc > 1) lib = dlopen(argv[1], RTLD_NOW);
    for (i = 0; !lib && i < 2; ++i) {
        lib = dlopen(pfade[i], RTLD_NOW);
        if (!lib) printf("dlopen %s: %s\n", pfade[i], dlerror());
    }
    if (!lib) { printf("!! Bibliothek nicht ladbar\n"); return 2; }
    f_create = (create_t)dlsym(lib, "NvMediaAudioDecoderCreate");
    f_set = (config_t)dlsym(lib, "NvMediaAudioDecoderConfigSet");
    f_decode = (decode_t)dlsym(lib, "NvMediaAudioDecoderDecode");
    f_flush = (simple_t)dlsym(lib, "NvMediaAudioDecoderFlush");
    f_destroy = (simple_t)dlsym(lib, "NvMediaAudioDecoderDestroy");
    printf("Bibliothek geladen; Create=%d ConfigSet=%d Decode=%d Flush=%d Destroy=%d\n",
           !!f_create, !!f_set, !!f_decode, !!f_flush, !!f_destroy);
    if (!f_create || !f_set || !f_decode) return 3;
    lauf("44,1 kHz", r44100, sizeof(r44100) / sizeof(r44100[0]), 4, 0x40);
    lauf("48 kHz", r48000, sizeof(r48000) / sizeof(r48000[0]), 3, 0x40);
    lauf("44,1 kHz, zweiter Wert 0", r44100, 4, 4, 0);
    printf("Probe beendet\n");
    return 0;
}
