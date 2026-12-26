#define _GNU_SOURCE
#define CARPLAY_DIO_SYMBOLS_IMPL
#include "dio_symbols.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static uint32_t rd32(const uint8_t *p){uint32_t v;memcpy(&v,p,4);return v;}
static uint16_t rd16(const uint8_t *p){uint16_t v;memcpy(&v,p,2);return v;}
#define T(S) do{uint32_t h[8];size_t n=dio_scan_sig(rx,rxva,rxsz,S,DIO_ARRAY_LEN(S),h,8);printf("%-24s Treffer %zu%s",#S,n,n?" bei":"");for(size_t i=0;i<n&&i<3;i++)printf(" 0x%x",h[i]);printf("\n");}while(0)
int main(int c,char**v){FILE*f=fopen(v[1],"rb");fseek(f,0,SEEK_END);long sz=ftell(f);fseek(f,0,SEEK_SET);uint8_t*b=malloc(sz);fread(b,1,sz,f);
 uint32_t ph=rd32(b+28);uint16_t n=rd16(b+44);const uint8_t*rx=0;uint32_t rxva=0,rxsz=0;
 for(int i=0;i<n;i++){const uint8_t*p=b+ph+32*i;if(rd32(p)==1&&(rd32(p+24)&1)){rx=b+rd32(p+4);rxva=rd32(p+8);rxsz=rd32(p+16);}}
 printf("rx va 0x%x groesse 0x%x\n",rxva,rxsz);
 T(DIO_SIG_INIT_FN);T(DIO_SIG_KILL_STOP);T(DIO_SIG_IFACE_SET);T(DIO_SIG_DISPLAY_DIMS);T(DIO_SIG_START_AIRPLAY);T(DIO_SIG_STOP_AIRPLAY);T(DIO_SIG_SET_DELEGATE);
 T(DIO_SIG_PROP_POST_WAIT);T(DIO_SIG_PROP_WAIT_WRAP);T(DIO_SIG_PROP_WAIT_ENT);T(DIO_SIG_PROP_WORKER);T(DIO_SIG_PROP_SIGNAL);T(DIO_SIG_PROP_DTOR_REL);
 T(DIO_SIG_SI_SVC_INIT);T(DIO_SIG_SI_SVC_SETUP);T(DIO_SIG_SI_SVC_STATE);T(DIO_SIG_SI_LOC_FN);T(DIO_SIG_NP_TRACK);T(DIO_SIG_NP_PLAYBACK);T(DIO_SIG_NP_ELAPSED);T(DIO_SIG_NP_RESOLVE);T(DIO_SIG_NP_REG_CALL);
 return 0;}
