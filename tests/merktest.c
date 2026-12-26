#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <unistd.h>
#include <fcntl.h>
#include <pthread.h>
#define ALT_MERK_DIR "/tmp/s5/merk/"
#define LOG_WARN(m,...) (void)0
#define CMD_ALT_ZONE 0x111
#define CMD_ALT_ZOOM 0x110
enum{ALT_ZONE_FULLSCREEN,ALT_ZONE_SPORTSCREEN,ALT_ZONE_CLASSICSCREEN};
static volatile uint32_t G; static uint32_t alt_generation_for_session(void*x){return G;}
static const char*alt_zone_name(int m){return "";}
static void zone_on_cmd(uint16_t t,uint8_t f,const uint8_t*p,uint32_t l,void*c){printf("Ansicht %d\n",p[0]);}
static void zoom_on_cmd(uint16_t t,uint8_t f,const uint8_t*p,uint32_t l,void*c){printf("Zoom %d\n",(int8_t)p[0]);}
/* rgd_hook.jar und altscreen_render (K3346, chefranov/top11r) verstaendigen sich ueber kleine
 * Dateien in /dev/shmem statt ueber den Bus. Diese Bruecke uebersetzt sie auf Lukas Befehle:
 *   altscreen_small / altscreen_small_classic -> Sichtbereich Sport / Klassisch
 *   altscreen_zoom (Summe der Rastungen am linken Lenkradrad) -> Kartenzoom
 *   altscreen_viewareas vorhanden = das Telefon rueckt die Karte selbst zurecht
 *   altscreen_peer "1" = das Telefon bekommt das zweite Bild angeboten */
#ifndef ALT_MERK_DIR
#define ALT_MERK_DIR "/dev/shmem/"
#endif
static pthread_t g_merk_thread;
static int g_merk_created;
static volatile int g_merk_stop;

static void alt_merk_schreibe(const char *name, const char *text)
{
    char pfad[96];
    int fd;
    snprintf(pfad, sizeof(pfad), ALT_MERK_DIR "%s", name);
    if (!text) { unlink(pfad); return; }
    fd = open(pfad, O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (fd < 0) return;
    if (text[0]) (void)!write(fd, text, strlen(text));
    close(fd);
}

static int alt_merk_zoom(int *wert)
{
    char b[24], *ende = NULL;
    long v;
    ssize_t n;
    int fd = open(ALT_MERK_DIR "altscreen_zoom", O_RDONLY);
    if (fd < 0) return 0;
    n = read(fd, b, sizeof(b) - 1);
    close(fd);
    if (n <= 0) return 0;          /* Java schreibt gerade */
    b[n] = '\0';
    v = strtol(b, &ende, 10);
    if (ende == b || v < -1000000 || v > 1000000) return 0;
    *wert = (int)v;
    return 1;
}
static void *alt_merk_main(void *unbenutzt)
{
    int ansicht = 0, zoom = 0, z, bereiche = 0;
    (void)unbenutzt;
    (void)alt_merk_zoom(&zoom);
    alt_merk_schreibe("altscreen_viewareas", NULL);
    alt_merk_schreibe("altscreen_area", NULL);
    while (!g_merk_stop) {
        uint32_t gen = alt_generation_for_session(NULL);
        int neu = access(ALT_MERK_DIR "altscreen_small", F_OK) == 0 ? ALT_ZONE_SPORTSCREEN
                : access(ALT_MERK_DIR "altscreen_small_classic", F_OK) == 0 ? ALT_ZONE_CLASSICSCREEN
                : ALT_ZONE_FULLSCREEN;
        if (!!gen != bereiche) {
            bereiche = !!gen;
            alt_merk_schreibe("altscreen_viewareas", bereiche ? "" : NULL);
        }
        if (neu != ansicht) {
            uint8_t p[3] = { (uint8_t)neu, 250, 0 };
            ansicht = neu;
            LOG_WARN(LOG_MODULE, "alt: Kombi-Ansicht -> %s", alt_zone_name(neu));
            zone_on_cmd(CMD_ALT_ZONE, 0, p, sizeof(p), NULL);
        }
        if (alt_merk_zoom(&z) && z != zoom) {
            int d = z - zoom;
            uint8_t p[1];
            zoom = z;
            if (d > 8) d = 8;
            if (d < -8) d = -8;
            p[0] = (uint8_t)(int8_t)d;
            if (gen) zoom_on_cmd(CMD_ALT_ZOOM, 0, p, sizeof(p), NULL);
        }
        usleep(200000);
    }
    alt_merk_schreibe("altscreen_viewareas", NULL);
    return NULL;
}

#define W usleep(500000)
static void t(const char*n,const char*x){alt_merk_schreibe(n,x);}
int main(){ setbuf(stdout,0); t("altscreen_zoom","17"); pthread_t h;pthread_create(&h,0,alt_merk_main,0);W;puts("- Sitzung");G=3;W;printf("viewareas %d\n",access("/tmp/s5/merk/altscreen_viewareas",0));
puts("- Sport");t("altscreen_small","");W;puts("- voll");t("altscreen_small",0);W;puts("- klassisch");t("altscreen_small_classic","");W;puts("- zoom +2");t("altscreen_zoom","19");W;puts("- zoom -3, leere Datei dazwischen");t("altscreen_zoom","");W;t("altscreen_zoom","16");W;puts("- Muell");t("altscreen_zoom","abc");W;puts("- Ende");G=0;W;printf("viewareas %d\n",access("/tmp/s5/merk/altscreen_viewareas",0));g_merk_stop=1;pthread_join(h,0);return 0;}