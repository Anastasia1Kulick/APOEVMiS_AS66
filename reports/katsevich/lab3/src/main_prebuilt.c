/* Standalone Windows x64 frontend: no external C/C++ runtime. */
typedef void *HANDLE;
typedef unsigned long DWORD;
typedef int BOOL;
typedef unsigned short WCHAR;
typedef unsigned long long size_t;
#define IMPORT __declspec(dllimport)
IMPORT HANDLE GetStdHandle(DWORD);
IMPORT BOOL GetConsoleMode(HANDLE,DWORD*);
IMPORT BOOL ReadConsoleW(HANDLE,void*,DWORD,DWORD*,void*);
IMPORT BOOL ReadFile(HANDLE,void*,DWORD,DWORD*,void*);
IMPORT BOOL WriteFile(HANDLE,const void*,DWORD,DWORD*,void*);
IMPORT BOOL SetConsoleOutputCP(unsigned int);
IMPORT int WideCharToMultiByte(unsigned int,DWORD,const WCHAR*,int,char*,int,const char*,BOOL*);
IMPORT void ExitProcess(unsigned int);
extern size_t remove_spaces(char*,size_t);
static char bytes[1048576];
static WCHAR wide[16384];
static const char prompt[] = "Введите строку: ";
static const char result[] = "Результат: ";
static BOOL put(HANDLE out, const char* p, DWORD n) {
    while(n){ DWORD written=0; if(!WriteFile(out,p,n,&written,0)||!written)return 0; p+=written;n-=written; } return 1;
}
void start(void){
    HANDLE in=GetStdHandle((DWORD)-10),out=GetStdHandle((DWORD)-11);
    DWORD mode=0,n=0,k=0; BOOL have=0;
    SetConsoleOutputCP(65001);
    if(!put(out,prompt,sizeof(prompt)-1)) ExitProcess(1);
    if(GetConsoleMode(in,&mode)){
        while(n<sizeof(wide)/sizeof(wide[0])){
            DWORD read=0; if(!ReadConsoleW(in,wide+n,(DWORD)(sizeof(wide)/sizeof(wide[0])-n),&read,0)||!read)break;
            have=1; n+=read; if(wide[n-1]=='\n')break;
        }
        while(k<n && wide[k]!='\n')++k;
        if(k && wide[k-1]=='\r')--k;
        if(k) { int converted=WideCharToMultiByte(65001,0,wide,(int)k,bytes,sizeof(bytes),0,0); if(!converted)ExitProcess(1); n=(DWORD)converted; }else n=0;
    }else{
        n=0;
        while(n<sizeof(bytes)){
            DWORD read=0; if(!ReadFile(in,bytes+n,1,&read,0)||!read)break;
            have=1; if(bytes[n]=='\n')break; ++n;
        }
        if(n && bytes[n-1]=='\r')--n;
    }
    if(!have)ExitProcess(0);
    n=(DWORD)remove_spaces(bytes,n);
    ExitProcess(!(put(out,result,sizeof(result)-1)&&put(out,bytes,n)&&put(out,"\r\n",2)));
}
