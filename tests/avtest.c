/* Pruefstand: falscher Renderer (Format wie altscreen_render --listen) gegen altscreen_av.c */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <pthread.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include "altscreen/altscreen_av.h"
#include "altscreen/avcc_frame.h"
static int ls, frames, bad, conns, idrs, wish; static volatile int kf;
static int rd(int f, void*b,int n){int o=0;while(o<n){int k=read(f,(char*)b+o,n-o);if(k<=0)return -1;o+=k;}return 0;}
static void*srv(void*x){for(;;){int c=accept(ls,0,0);int first=1;if(c<0)return 0;conns++;
 for(;;){unsigned char h[4];if(rd(c,h,4))break;unsigned n=h[0]|h[1]<<8|h[2]<<16|(unsigned)h[3]<<24;if(!n||n>0x400000){bad++;break;}
  unsigned char*b=malloc(n);if(rd(c,b,n)){free(b);break;}
  static const unsigned char sc[4]={0,0,0,1}; if(memcmp(b,sc,4))bad++;
  if(first&&(b[4]&31)!=7)bad++; if(!first&&(b[4]&31)==7)bad++;
  unsigned i;for(i=0;i+4<n;i++)if(!memcmp(b+i,sc,4)&&(b[i+4]&31)==5){idrs++;break;} else if(i>200)break;
  first=0;frames++;free(b);
  if(frames==20){char w=1;write(c,&w,1);wish++;}
  if(frames==40){close(c);c=-1;break;}
 } if(c>=0)close(c);} }
static void failed(uint32_t g,void*c){kf++;}
int main(){struct sockaddr_in a;memset(&a,0,sizeof a);a.sin_family=AF_INET;a.sin_port=htons(ALTAV_DEFAULT_PORT);a.sin_addr.s_addr=htonl(INADDR_LOOPBACK);
 int one=1;ls=socket(AF_INET,SOCK_STREAM,0);setsockopt(ls,SOL_SOCKET,SO_REUSEADDR,&one,sizeof one);if(bind(ls,(void*)&a,sizeof a)||listen(ls,2)){perror("bind");return 2;}
 pthread_t t;pthread_create(&t,0,srv,0);
 altav_init(NULL,0); altav_async_start(failed,0);
 if(!altav_claim(7)){puts("claim");return 2;}
 unsigned char cfg[]={0,0,0,1,0x67,1,2,3,0,0,0,1,0x68,4,5};
 int rc=altav_enqueue_config(7,cfg,sizeof cfg); uint64_t seq=0; int s1=0,lost=0,lastkf=0;
 for(int i=0;i<140;i++){ int idr=(i==0)||kf!=lastkf; lastkf=kf; unsigned L=5000+i; uint32_t cap=L+4; uint8_t*d=malloc(cap); memset(d,0xAA,cap);
  d[0]=0;d[1]=0;d[2]=L>>8;d[3]=L; d[4]=idr?0x65:0x41; alt_avcc_frame_t in; if(alt_avcc_prepare(d,cap,4,1,&in)){puts("prep");return 2;}
  alt_frame_meta_t m;memset(&m,0,sizeof m);m.sequence=++seq; if(altav_enqueue_owned(7,&d,&cap,&in,&m)==0)s1++; else lost++; free(d); usleep(20000);}
 usleep(300000); printf("config rc=%d angenommen=%d abgelehnt=%d empfangen=%d idr=%d verbindungen=%d fehler=%d keyframe-wuensche=%d (renderer bat %d)\n",rc,s1,lost,frames,idrs,conns,bad,kf,wish);
 altav_shutdown(); return bad||conns<2||frames<100||kf<2; }
