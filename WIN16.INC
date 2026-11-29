; WIN16.INC - Windows 3.1 constants and calling macros for NASM
;
; Imports: every API is called through a far pointer slot in the data
; segment (imp_MODULE_Name).  MKNE.PY turns each slot into an NE
; "import by name" relocation, so the code segment needs no fixups.

        cpu 286
        bits 16

; ---- sections: code, initialised data, uninitialised data ----------------
        section .text vstart=0
        section .data vstart=0 follows=.text align=16
        section .bss  nobits vfollows=.data valign=2
        section .text

; ---- call an API:  api USER, GetMessage ----------------------------------
%macro api 2
  %ifndef IMPDEF_%1_%2
    %define IMPDEF_%1_%2
    [section .data]
    ..@imp_%1_%2: dw 0FFFFh, 0
    __SECT__
  %endif
        call far [..@imp_%1_%2]
%endmacro

; push a far pointer to something in our data segment
%macro pushp 1
        push ds
        push word %1
%endmacro

; push a 32-bit constant (high word first, as PASCAL expects)
%macro pushd 1
        push word (((%1) >> 16) & 0FFFFh)
        push word ((%1) & 0FFFFh)
%endmacro

; zero-terminated string with a label
%macro STR 2+
%1:     db %2, 0
%endmacro

; ---- exported callback prologue / epilogue (standard Win16 form) ---------
; Windows loads AX with our data segment before calling (the loader turns
; "push ds / pop ax / nop" into three NOPs for exported EXE functions).
%macro CBENTRY 0
        push ds
        pop ax
        nop
        inc bp
        push bp
        mov bp, sp
        push ds
        mov ds, ax
        push si
        push di
%endmacro

%macro CBEXIT 1
        lea sp, [bp-6]
        pop di
        pop si
        pop ds
        pop bp
        dec bp
        retf %1
%endmacro

; callback arguments for (HWND, UINT, WPARAM, LPARAM)
%define A_HWND   word [bp+14]
%define A_MSG    word [bp+12]
%define A_WPARAM word [bp+10]
%define A_LPHI   word [bp+8]
%define A_LPLO   word [bp+6]

; ---- messages -------------------------------------------------------------
WM_DESTROY          equ 0002h
WM_PAINT            equ 000Fh
WM_CLOSE            equ 0010h
WM_QUERYENDSESSION  equ 0011h
WM_MOUSEACTIVATE    equ 0021h
WM_DRAWITEM         equ 002Bh
WM_MEASUREITEM      equ 002Ch
WM_INITDIALOG       equ 0110h
WM_COMMAND          equ 0111h
WM_TIMER            equ 0113h
WM_INITMENU         equ 0116h
WM_INITMENUPOPUP    equ 0117h
WM_MENUSELECT       equ 011Fh
WM_MENUCHAR         equ 0120h
WM_LBUTTONDOWN      equ 0201h
WM_RBUTTONDOWN      equ 0204h
WM_RBUTTONUP        equ 0205h
WM_USER             equ 0400h

; Win16 control messages are WM_USER based
EM_LIMITTEXT        equ WM_USER+21
EM_SETSEL           equ WM_USER+1
LB_ADDSTRING        equ WM_USER+1
LB_INSERTSTRING     equ WM_USER+2
LB_DELETESTRING     equ WM_USER+3
LB_RESETCONTENT     equ WM_USER+5
LB_SETCURSEL        equ WM_USER+7
LB_GETCURSEL        equ WM_USER+9
LB_GETTEXT          equ WM_USER+10
LB_GETCOUNT         equ WM_USER+12
CB_ADDSTRING        equ WM_USER+3
CB_GETCURSEL        equ WM_USER+7
CB_GETLBTEXT        equ WM_USER+8
CB_SETCURSEL        equ WM_USER+14
CB_FINDSTRINGEXACT  equ WM_USER+24
LBN_SELCHANGE       equ 1
CBN_SELCHANGE       equ 1

MA_NOACTIVATE       equ 3

GWL_WNDPROC         equ -4
GWW_HINSTANCE       equ -6
GWL_STYLE           equ -16
GWL_EXSTYLE         equ -20

MF_STRING           equ 0000h
MF_GRAYED           equ 0001h
MF_DISABLED         equ 0002h
MF_POPUP            equ 0010h
MF_BYPOSITION       equ 0400h
MF_SEPARATOR        equ 0800h
TPM_LEFTALIGN       equ 0
TPM_RIGHTBUTTON     equ 2

WS_EX_TOPMOST       equ 8
WS_POPUP_HI         equ 8000h
WS_THICKFRAME_HI    equ 0004h
WS_CAPTION_HI       equ 00C0h
WS_MINIMIZEBOX_HI   equ 0002h
WS_MAXIMIZEBOX_HI   equ 0001h

SM_CXSCREEN         equ 0
SM_CYBORDER         equ 6
SM_CYFRAME          equ 33
SWP_NOSIZE          equ 0001h
SWP_NOZORDER        equ 0004h
SWP_NOACTIVATE      equ 0010h
GW_HWNDNEXT         equ 2
GW_CHILD            equ 5
GW_OWNER            equ 4

SW_HIDE             equ 0
SW_SHOWNORMAL       equ 1
SW_SHOWMINNOACTIVE  equ 7
SW_SHOWNA           equ 8
SW_RESTORE          equ 9

MB_OK               equ 0000h
MB_OKCANCEL         equ 0001h
MB_YESNO            equ 0004h
MB_ICONSTOP         equ 0010h
MB_ICONQUESTION     equ 0020h
MB_ICONEXCLAMATION  equ 0030h
MB_ICONINFORMATION  equ 0040h
IDOK                equ 1
IDCANCEL            equ 2
IDYES               equ 6

EW_RESTARTWINDOWS   equ 42h
PM_REMOVE           equ 1
IDC_ARROW           equ 32512

SYSTEM_FONT         equ 13
WHITE_PEN           equ 6
BLACK_PEN           equ 7
TRANSPARENT         equ 1
PS_SOLID            equ 0
DT_CENTER           equ 01h
DT_VCENTER          equ 04h
DT_SINGLELINE       equ 20h

COLOR_MENU          equ 4
COLOR_MENUTEXT      equ 7
COLOR_HIGHLIGHT     equ 13
COLOR_HIGHLIGHTTEXT equ 14
COLOR_BTNFACE       equ 15
COLOR_BTNSHADOW     equ 16
COLOR_GRAYTEXT      equ 17

OF_READ             equ 0000h
OF_EXIST            equ 4000h
HFILE_ERROR         equ -1
OFN_HIDEREADONLY    equ 0004h
OFN_FILEMUSTEXIST   equ 1000h

; ---- structure sizes / offsets -------------------------------------------
MSG_SIZE            equ 18      ; hwnd, message, wParam, lParam, time, pt
MSG_WPARAM          equ 4
MSG_LPARAM          equ 6
PS_SIZE             equ 32      ; PAINTSTRUCT
TM_SIZE             equ 32      ; TEXTMETRIC (31 bytes)
TM_HEIGHT           equ 0
TM_AVECHARWIDTH     equ 10
WC_SIZE             equ 26      ; WNDCLASS
OFN_SIZE            equ 72      ; OPENFILENAME
OFS_SIZE            equ 136     ; OFSTRUCT

; ---- program entry: the standard Win16 start-up sequence ------------------
; On return from InitTask: DI = hInstance, SI = hPrevInstance, DX = nCmdShow
%macro WINSTART 1
start:
        xor bp, bp
        push bp
        api KERNEL, InitTask
        or ax, ax
        jz .fail
        mov [hInst], di
        mov [hPrev], si
        push 0
        api KERNEL, WaitEvent
        push word [hInst]
        api USER, InitApp
        or ax, ax
        jz .fail
        call %1
        mov ah, 4Ch
        int 21h
.fail:
        mov ax, 4CFFh
        int 21h
%endmacro
