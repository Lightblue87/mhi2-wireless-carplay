/* Pruefstand: Wie oft muss altscreen_render neu starten? Falscher Renderer, Decoder oeffnet erst nach oeffnen_ms. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <pthread.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include "altscreen/altscreen_av.h"
#include "altscreen/avcc_frame.h"
static int ls, oeffnen_ms, falsch; static volatile int conns, frames, spsda, stopp; static volatile int kf; static int brauchtsps;
static int rd(int f,void*b,int n){int o=0;while(o<n){int k=read(f,(char*)b+o,n-o);if(k<=0)return -1;o+=k;}return 0;}
static void*srv(void*x){for(;;){int c=accept(ls,0,0);int first=1;if(c<0)return 0;conns++;
 for(;;){unsigned char h[4];if(rd(c,h,4))break;unsigned n=h[0]|h[1]<<8|h[2]<<16|(unsigned)h[3]<<24;if(!n||n>0x400000){falsch++;break;}
  unsigned char*b=malloc(n);if(rd(c,b,n)){free(b);break;}
  if(memcmp(b,"\0\0\0\1",4))falsch++;
  int sps=(b[4]&31)==7; if(first&&!sps)falsch++; if(sps){spsda++; if(b[5]!=brauchtsps)falsch++;}
  if(first&&oeffnen_ms)usleep(oeffnen_ms*1000); first=0;frames++;free(b); }
 close(c);} }
static void failed(uint32_t g,void*c){kf++;}
static uint64_t seq; static int lastkf;
static void bild(uint32_t g,int idr,unsigned L){ uint32_t cap=L+4; uint8_t*d=malloc(cap); memset(d,0xAA,cap); d[0]=L>>24;d[1]=L>>16;d[2]=L>>8;d[3]=L; if(lastkf!=kf){idr=1;lastkf=kf;} d[4]=idr?0x65:0x41;
 alt_avcc_frame_t in; if(alt_avcc_prepare(d,cap,4,1,&in)){puts("prep");exit(2);} alt_frame_meta_t m;memset(&m,0,sizeof m);m.sequence=++seq; altav_enqueue_owned(g,&d,&cap,&in,&m); free(d); }
static void cfg(uint32_t g,int v){ unsigned char c[]={0,0,0,1,0x67,(unsigned char)v,2,3,0,0,0,1,0x68,4,5}; brauchtsps=v; altav_enqueue_config(g,c,sizeof c); }
static void fall(const char*n,int v0,int soll){ usleep(400000); int v=conns-v0; printf("%-62s neue Verbindungen %d%s\n",n,v,v==soll?"":"   ANDERS ALS SOLL"); if(v!=soll)falsch+=100; }
int main(void){struct sockaddr_in a;memset(&a,0,sizeof a);a.sin_family=AF_INET;a.sin_port=htons(ALTAV_DEFAULT_PORT);a.sin_addr.s_addr=htonl(INADDR_LOOPBACK);
 int one=1,i,v; ls=socket(AF_INET,SOCK_STREAM,0);setsockopt(ls,SOL_SOCKET,SO_REUSEADDR,&one,sizeof one);int rb=32768;setsockopt(ls,SOL_SOCKET,SO_RCVBUF,&rb,sizeof rb);if(bind(ls,(void*)&a,sizeof a)||listen(ls,4)){perror("bind");return 2;}
 pthread_t t;pthread_create(&t,0,srv,0); altav_init(NULL,0); altav_async_start(failed,0);
 altav_claim(1); oeffnen_ms=1700; v=conns; cfg(1,1); for(i=0;i<90;i++){bild(1,i==0,12000);usleep(33000);} fall("Start, Decoder braucht 1,7 s, 30 Bilder/s",v,1);
 v=conns; for(i=0;i<3;i++){int k; cfg(1,2+i); for(k=0;k<30;k++){bild(1,k==0,12000);usleep(20000);}} fall("dreimal neue Codec-Beschreibung",v,0);
 v=conns; usleep(2500000); for(i=0;i<20;i++){bild(1,0,12000);usleep(20000);} fall("Standbild 2,5 s, dann weiter",v,0);
 v=conns; altav_note_input_loss(1); for(i=0;i<30;i++){bild(1,0,12000);usleep(20000);} fall("ungueltiges Bild",v,0);
 v=conns; altav_claim(2); cfg(2,9); altav_shutdown_if_owner(1); for(i=0;i<30;i++){bild(2,i==0,12000);usleep(20000);} fall("neuer Bildstrom loest alten ab",v,0);
 v=conns; altav_shutdown_if_owner(2); usleep(300000); altav_claim(3); cfg(3,10); for(i=0;i<70;i++){bild(3,i==0,12000);usleep(33000);} fall("Telefon beendet den Strom und beginnt neu",v,1);
 printf("Bilder %d, SPS %d, Formatfehler %d\n",frames,spsda,falsch%100); altav_shutdown(); puts(falsch?"linktest: ANDERS":"linktest: bestanden"); return falsch!=0; }
