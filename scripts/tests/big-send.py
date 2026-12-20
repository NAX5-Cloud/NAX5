"""Compile the production BIG loop with a deterministic Takion send boundary."""
import pathlib, subprocess, tempfile, sys
source = (subprocess.check_output(['git','show',sys.argv[1]+':lib/src/streamconnection.c']).decode()
          if len(sys.argv)>1 else pathlib.Path('lib/src/streamconnection.c').read_text(encoding='utf8'))
loop = source.split('int32_t total_size = stream.bytes_written;',1)[1].split('\n}',1)[0]
code = r"""
#include <stdint.h>
#include <stdbool.h>
#include <stdio.h>
#include <string.h>
#define CHIAKI_ERR_SUCCESS 0
#define CHIAKI_LOGE(...) ((void)0)
static int calls, fail, sent, limit, code, last;
static uint8_t buf[4096];
int transmit(int cont,int end,uint8_t *p,int n){
    if(cont!=(calls>0)||p!=buf+sent||n<=0||last) return 99;
    calls++; sent+=n;
    if(calls==fail||n>limit) return code;
    last=end; return 0;
}
#define chiaki_takion_send_message_data(t,f,c,p,n,s) transmit(0,f,p,n)
#define chiaki_takion_send_message_data_cont(t,f,c,p,n,s) transmit(1,f,p,n)
int big(int m,int length){
    struct {uint32_t mtu_in,mtu_out;} data={1500,m}, *session=&data;
    int err=0,buf_size=0;
    int32_t total_size=length;
""" + loop + r"""
}
int main(void){
 int bad=0;
 for(int i=0;i<6;i++){
    sent=calls=last=0; limit=i==0?1350:4096; fail=i>=2&&i<=4?i-1:0;
    code=i==3?77:10040;
    int len=i<2?1470:i==5?50:1400;
    int r=big(i==0?1454:i==1?1400:576,len);
    int ok=(i==1||i==5)?r==0&&last&&sent==len:r==code&&calls==(i==0?1:fail);
    printf("case %d return %d sends %d %s\n",i,r,calls,ok?"PASS":"FAIL"); bad+=!ok;
 }
 return bad;
}
"""
with tempfile.TemporaryDirectory() as d:
    exe=pathlib.Path(d)/'big.exe'
    subprocess.run(['gcc','-x','c','-','-o',exe],input=code.encode(),check=True)
    sys.exit(subprocess.run([exe]).returncode)
