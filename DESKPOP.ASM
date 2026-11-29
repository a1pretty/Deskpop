; DESKPOP.ASM - DeskPop 1.0 for Windows 3.1, hand-written 16-bit assembly.
; Same behaviour as DESKPOP.C.  Build: nasm -f bin + MKNE.PY (see BUILD.SH)

[map all DESKPOP.MAP]
%include "WIN16.INC"

WM_DESKMENU     equ WM_USER+1
LINELEN         equ 128
SECLEN          equ 24
MAXSEC          equ 16
MAXITEM         equ 100
MAXWIN          equ 64
IDBASE          equ 1000h
TIMER_ID        equ 1

MAXT    equ 12                  ; menu titles on the bar
TLEN    equ 32
MAXMGD  equ 48                  ; windows we watch (title-bar menu, Alt)
WM_KEYMENU equ WM_USER+2
WM_SYSCOMMAND equ 0112h
SC_KEYMENU equ 0F100h
MF_BITMAP equ 0004h
MF_CHECKED equ 0008h
WM_WINMENU equ WM_USER+3        ; wParam = window, lParam = screen point
WM_MOVEDESK equ WM_USER+4       ; wParam = window, lParam = desktop 0..2
WM_NCDESTROY equ 0082h
WM_NCRBUTTONUP equ 00A5h
HTCAPTION equ 2
WM_MOUSEFIRST equ 0200h
WM_MOUSELAST equ 0209h
SC_MINIMIZE equ 0F020h
SC_MAXIMIZE equ 0F030h
SC_CLOSE equ 0F060h
SC_RESTORE equ 0F120h
SC_DESK1 equ 0E10h              ; our items in every window's control menu
SC_DESK3 equ 0E30h
WMBASE  equ 0E00h               ; ids in the title-bar menu
GRPBASE equ 2000h               ; ids in Menu > Groups: group*128 + item
MAXGRP  equ 24
GPLEN   equ 80
IDC_FTITLE  equ 130
IDC_FCMD    equ 131
IDC_FBROWSE equ 132
IDC_BHEIGHT equ 140
IDC_BWIDTH  equ 141
IDC_BAUTO   equ 142
MINH    equ 12                  ; bar height limits (pixels)
MAXH    equ 120
MINW    equ 200                 ; narrowest bar
IMBASE  equ 3000h               ; ids in the right-click item menu
WH_MSGFILTER equ -1
MSGF_MENU equ 2
WM_CANCELMODE equ 001Fh

B_MENU  equ 0
B_T0    equ 1                   ; titles 1 .. MAXT
B_D1    equ B_T0+MAXT
B_D3    equ B_D1+2
B_CLOCK equ B_D3+1
B_SHOW  equ B_CLOCK+1
B_COUNT equ B_SHOW+1

IDC_SECTION     equ 101
IDC_ITEMS       equ 102
IDC_TITLE       equ 103
IDC_CMD         equ 104
IDC_ADD         equ 105
IDC_REPLACE     equ 106
IDC_DELETE      equ 107
IDC_SEP         equ 108
IDC_UP          equ 109
IDC_DOWN        equ 110
IDC_BROWSE      equ 111
IDC_INIFILE     equ 112
IDC_RUNCMD      equ 120
IDC_RUNBROWSE   equ 121

; invalidate rc[n] of the bar
%macro INVRC 1
        push word [hwndBar]
        pushp rc+8*(%1)
        push 0
        api USER, InvalidateRect
%endmacro

; SendDlgItemMessage(edDlg, id, msg, wParam, lParamHi, lParamLo)
%macro DLGMSG 5
        push word [edDlg]
        push %1
        push %2
        push %3
        push %4
        push %5
        api USER, SendDlgItemMessage
%endmacro

; ============================================================== data ======
        section .data
        times 16 db 0                   ; reserved for Windows (instance data)

hot:            dw -1
swallow:        dw -1               ; title whose menu a click just closed
lastMin:        dw -1

names:          dw sz_Menu, sz_File, sz_Edit, sz_View, sz_Tools

STR sz_Menu,        "Menu"
STR sz_File,        "File"
STR sz_Edit,        "Edit"
STR sz_View,        "View"
STR sz_Tools,       "Tools"
STR sz_MoveMenus,   "MoveMenus"
STR sz_Favourites,  "Favourites"
STR sz_Version,     "Version"
STR sz_two,         "2"
STR sz_groups,      "!groups"
STR sz_GroupsSec,   "Groups"
STR sz_progini,     "progman.ini"
STR sz_nogroups,    "(no groups found)"
STR sz_ADDFAV,      "ADDFAV"
STR sz_addfavcmd,   "!addfav"
STR sz_addtofav,    "Add to &Favourites"
STR fmt_star,       "*%s"
STR mg_fav,         "&Favourites>Favourites"
STR mg_grp,         "&Groups>!groups"
STR mg_inc,         "*Favourites"
STR fv_add,         "&Add to Favourites...,!addfav"
STR fv_org,         "&Organise Favourites...,!editfav"
STR bi_addfav,      "addfav"
STR bi_editfav,     "editfav"
STR bi_barsize,     "barsize"
STR sz_three,       "3"
STR sz_BarHeight,   "BarHeight"
STR sz_BarWidth,    "BarWidth"
STR sz_BARSIZE,     "BARSIZE"
STR sz_edit,        "!edit"
STR mg_size,        "Bar &Size...,!barsize"
STR mg_grp2,        "&Groups>Groups"
STR fv_imp,         "&Import from Program Manager...,!importgroups"
STR bi_import,      "importgroups"
STR sz_four,        "4"
STR fmt_gsec,       "Group: %s"
STR sz_bar1,        "|"
STR sz_barmin,      "|min"
STR sz_run,         "&Run"
STR sz_copyto,      "&Copy to"
STR sz_moveto,      "&Move to"
STR sz_delete,      "&Delete"
STR fmt_delask,     'Delete "%s" from this menu?'
STR sz_impAsk,      "Replace the menus in Groups with Program Manager's groups as they are now?", 10, 10, "Changes you made to those menus will be lost."
STR fmt_imported,   "%d groups were imported from Program Manager."
showCmd:        dw SW_SHOWNORMAL
edStart:        dw sz_Menu
STR sz_mv1,         "Move to Desktop &1"
STR sz_mv2,         "Move to Desktop &2"
STR sz_mv3,         "Move to Desktop &3"
STR sz_restore,     "&Restore"
STR sz_minimize,    "Mi&nimize"
STR sz_maximize,    "Ma&ximize"
STR sz_close,       "&Close"
mvNames:        dw sz_mv1, sz_mv2, sz_mv3
scCodes:        dw SC_MINIMIZE, SC_MAXIMIZE, SC_RESTORE, SC_CLOSE
STR sz_KeepMenuFor, "KeepMenuFor"
STR sz_Desktop,     "Desktop"
STR sz_Settings,    "Settings"
STR sz_FixMax,      "FixMaximized"
STR sz_one,         "1"
STR sz_dash,        "-"
STR sz_0000,        "00:00"
STR sz_class,       "DeskPop"
STR sz_DESKPOP,     "DESKPOP"
STR sz_RUNDLG,      "RUNDLG"
STR sz_EDITMENU,    "EDITMENU"
STR sz_SHELLDLL,    "SHELL.DLL"
STR sz_SHELLEXEC,   "SHELLEXECUTE"
STR sz_COMMDLG,     "COMMDLG.DLL"
STR sz_GETOFN,      "GETOPENFILENAME"
STR sz_taskman,     "taskman.exe"
STR sz_ExitWin,     "Exit Windows"
STR sz_ExitWinMsg,  "This will end your Windows session."
STR sz_AboutT,      "About DeskPop"
STR sz_AboutMsg,    "DeskPop 1.0", 10, 10, "Right-click the desktop, or use the bar at the top.", 10, "Menus are kept in DESKPOP.INI next to DESKPOP.EXE;", 10, "change them with Menu > Edit Menus..."
STR fmt_cannot,     "Cannot run:", 10, "%s", 10, 10, "(error %d)"
STR fmt_sub,        "%s>%s"
STR fmt_cmd,        "%s,%s"
STR fmt_notepad,    "notepad.exe %s"
STR sz_empty,       ""
ofn_filter:     db "Programs", 0, "*.exe;*.com;*.pif;*.bat", 0
                db "All Files (*.*)", 0, "*.*", 0, 0

STR bi_run,      "run"
STR bi_edit,     "edit"
STR bi_showdesk, "showdesk"
STR bi_arrange,  "arrange"
STR bi_desk1,    "desk1"
STR bi_desk2,    "desk2"
STR bi_desk3,    "desk3"
STR bi_tasklist, "tasklist"
STR bi_exit,     "exit"
STR bi_restart,  "restart"
STR bi_exitwin,  "exitwin"
STR bi_about,    "about"
builtins:
        dw bi_run, B_run, bi_edit, EditMenus, bi_showdesk, ShowDesktop
        dw bi_arrange, B_arrange, bi_desk1, B_desk1, bi_desk2, B_desk2
        dw bi_desk3, B_desk3, bi_tasklist, B_tasklist, bi_exit, B_exit
        dw bi_restart, B_restart, bi_exitwin, B_exitwin, bi_about, B_about
        dw bi_addfav, B_addfav, bi_editfav, B_editfav
        dw bi_barsize, B_barsize, bi_import, B_import
        dw 0

; default menus: section, items..., "" ; ... ; "" (end)
defaults:
        db "Menu", 0
        db "&Favourites>Favourites", 0
        db "&Groups>!groups", 0
        db "-", 0
        db "&Program Manager,progman.exe", 0
        db "&File Manager,winfile.exe", 0
        db "&Control Panel,control.exe", 0
        db "&Accessories>Accessories", 0
        db "-", 0
        db "&Run...,!run", 0
        db "&Edit Menus...,!edit", 0
        db "Bar &Size...,!barsize", 0
        db "-", 0
        db "&About DeskPop,!about", 0
        db "E&xit DeskPop,!exit", 0
        db "Exit &Windows,!exitwin", 0
        db 0
        db "Accessories", 0
        db "&Notepad,notepad.exe", 0
        db "&Write,write.exe", 0
        db "&Paintbrush,pbrush.exe", 0
        db "Ca&lculator,calc.exe", 0
        db "C&lock,clock.exe", 0
        db "&Terminal,terminal.exe", 0
        db 0
        db "Desktop", 0
        db "*Favourites", 0
        db "-", 0
        db "&Notepad,notepad.exe", 0
        db "&File Manager,winfile.exe", 0
        db "-", 0
        db "&Run...,!run", 0
        db "&Edit Menus...,!edit", 0
        db "-", 0
        db "&Arrange Icons,!arrange", 0
        db "Show &Desktop,!showdesk", 0
        db "&Task List,!tasklist", 0
        db "-", 0
        db "Exit &Windows,!exitwin", 0
        db 0
        db "Favourites", 0
        db "&Add to Favourites...,!addfav", 0
        db "&Organise Favourites...,!editfav", 0
        db 0
        db 0

; =============================================================== bss ======
        section .bss
hInst:      resw 1
hPrev:      resw 1
hwndBar:    resw 1
cx_:        resw 1
barH:       resw 1
w15:        resw 1
rc:         resb 8*B_COUNT
ini:        resb 80
secHas:     resw 1
moveMenus:  resw 1
keepList:   resb 128
modbuf:     resb 80
pad:        resw 1
pad2:       resw 1
lpApp:      resd 1
mgd:        resb MAXMGD*8           ; hwnd, menu, old wndproc (far)
nitems:     resw 1
tmpState:   resw 1
tmpMenu:    resw 1
tmpOwn:     resw 1
winTarget:  resw 1
lastSep:    resw 1
grpPath:    resb MAXGRP*GPLEN
grpN:       resw 1
grpKeys:    resb 512
grpHdr:     resb 34
grpItem:    resb 24
grpWord:    resw 1
gname:      resb 40
gdir:       resb 80
gtag:       resb 6
gg:         resw 1
gpath:      resw 1
ghf:        resw 1
gcnt:       resw 1
gpos:       resw 1
ofs:        resb OFS_SIZE
favLine:    resb LINELEN
insLine:    resb LINELEN
barHset:    resw 1
barWset:    resw 1
sizeDlg:    resw 1
swTime:     resw 1
selId:      resw 1                  ; menu item under the mouse
rcId:       resw 1                  ; item that was right-clicked
hook:       resd 1
lpHook:     resd 1
imSec:      resb SECLEN
imItem:     resw 1
imLine:     resb LINELEN
tgtSec:     resb 56
gsec:       resb 56
gnp:        resw 1
gmin:       resw 1
impLine:    resb 256
ptbuf:      resw 2
winMenu:    resw 1
winStyle:   resw 1
tblk:                               ; titles now on the bar
ttext:      resb MAXT*TLEN
tpos:       resw MAXT
tcount:     resw 1
tsrc:       resw 1                  ; 1 = program menu, 0 = INI sections
tmenu:      resw 1
tenabled:   resw 1
tblk_end:
nblk:                               ; titles being built (same layout)
ntext:      resb MAXT*TLEN
npos:       resw MAXT
ncount:     resw 1
nsrc:       resw 1
nmenu:      resw 1
nenabled:   resw 1
tshown:     resw 1
fixMax:     resw 1
dateTicks:  resw 1
oldDesk:    resd 1
lpDesk:     resd 1
fptmp:      resd 1
curDesk:    resw 1
desk:       resw 3*MAXWIN
deskInst:   resw 3*MAXWIN
deskN:      resw 3
minw:       resw MAXWIN
minN:       resw 1
app:        resw 1
mirror:     resw 1
mirrorSub:  resw 1
mirrorPos:  resw 1
secs:       resb MAXSEC*SECLEN
secN:       resw 1
line:       resb LINELEN
keybuf:     resb 8
nmbuf:      resb 32
tokbuf:     resb 32
mtext:      resb 32
tmprc:      resb 8
tm:         resb TM_SIZE
wc:         resb WC_SIZE
msg:        resb MSG_SIZE
msg2:       resb MSG_SIZE
ts_x:       resw 1
ts_y:       resw 1
ts_flags:   resw 1
ts_hot:     resw 1
pt_x:       resw 1
pt_y:       resw 1
bvl:        resw 1
bvt:        resw 1
bvr:        resw 1
bvb:        resw 1
tmpi:       resw 1
edDlg:      resw 1
edSec:      resb SECLEN
edDirty:    resw 1
edLine:     resb LINELEN
edOut:      resb LINELEN
edTmp:      resb LINELEN
edTitle:    resb 48
edCmd:      resb 88
edT:        resw 1
edC:        resw 1
edSel:      resw 1
edN:        resw 1
edSep:      resb 2
edSepP:     resw 1

; ============================================================== code ======
        section .text
        WINSTART Main

%include "COMMON.INC"
        section .text

; ReadItem: BX = section, AX = item number, DI = buffer, CX = size
; -> AX = characters read (0 = no such item)
ReadItem:
        push cx
        push bx
        mov bx, keybuf
        call itoa
        pop bx
        pop cx
        pushp bx
        pushp keybuf
        pushp sz_empty
        pushp di
        push cx
        pushp ini
        api KERNEL, GetPrivateProfileString
        ret

; Ours: AX = hwnd -> AX = 1 if the window belongs to DeskPop
Ours:
        push ax
        push GWW_HINSTANCE
        api USER, GetWindowWord
        cmp ax, [hInst]
        mov ax, 0
        jne .r
        inc ax
.r:     ret

; ---------------------------------------------------------- settings ------
WriteDefaults:
        push si
        push di
        mov si, defaults
.sec:   cmp byte [si], 0
        je .bar
        mov di, si                      ; section name
        call skipstr
        mov word [tmpi], 1
.item:  cmp byte [si], 0
        je .endsec
        mov ax, [tmpi]
        mov bx, keybuf
        call itoa
        pushp di
        pushp keybuf
        pushp si
        pushp ini
        api KERNEL, WritePrivateProfileString
        call skipstr
        inc word [tmpi]
        jmp .item
.endsec:
        inc si
        jmp .sec
.bar:   pushp sz_Settings
        pushp sz_FixMax
        pushp sz_one
        pushp ini
        api KERNEL, WritePrivateProfileString
        pushp sz_Settings
        pushp sz_MoveMenus
        pushp sz_one
        pushp ini
        api KERNEL, WritePrivateProfileString
        pushp sz_Settings
        pushp sz_KeepMenuFor
        pushp sz_empty
        pushp ini
        api KERNEL, WritePrivateProfileString
        pushp sz_Settings
        pushp sz_Version
        pushp sz_three
        pushp ini
        api KERNEL, WritePrivateProfileString
        pop di
        pop si
        ret

LoadSettings:
        push si
        push di
        mov bx, sz_Menu
        mov ax, 1
        mov di, line
        mov cx, LINELEN
        call ReadItem
        or ax, ax
        jnz .have
        call WriteDefaults
.have:  pushp sz_Settings              ; menus from DeskPop 1.0: add the
        pushp sz_Version                ; new Favourites and Groups items
        push 1
        pushp ini
        api KERNEL, GetPrivateProfileInt
        cmp ax, 4
        jae .v
        mov [tmpi], ax
        cmp ax, 2
        jae .m3
        call Migrate
.m3:    cmp word [tmpi], 3
        jae .m4
        call Migrate3
.m4:    call Migrate4                   ; copy Program Manager's groups in
.v:     mov word [secHas], 0
        mov si, 1
.l:     mov bx, si
        shl bx, 1
        mov bx, [names+bx]
        mov ax, 1
        mov di, line
        mov cx, LINELEN
        call ReadItem
        or ax, ax
        jz .n
        mov cx, si
        mov ax, 1
        shl ax, cl
        or [secHas], ax
.n:     inc si
        cmp si, 5
        jb .l
        pushp sz_Settings
        pushp sz_FixMax
        push 1
        pushp ini
        api KERNEL, GetPrivateProfileInt
        mov [fixMax], ax
        pushp sz_Settings
        pushp sz_MoveMenus
        push 1
        pushp ini
        api KERNEL, GetPrivateProfileInt
        mov [moveMenus], ax
        pushp sz_Settings
        pushp sz_BarHeight
        push 0
        pushp ini
        api KERNEL, GetPrivateProfileInt
        mov [barHset], ax
        pushp sz_Settings
        pushp sz_BarWidth
        push 0
        pushp ini
        api KERNEL, GetPrivateProfileInt
        mov [barWset], ax
        pushp sz_Settings
        pushp sz_KeepMenuFor
        pushp sz_empty
        pushp keepList
        push 128
        pushp ini
        api KERNEL, GetPrivateProfileString
        pop di
        pop si
        ret

; ------------------------------------- programs' menus on the bar --------
; FindMgd: AX = hwnd (0 = find a free slot) -> BX = table entry or 0
FindMgd:
        mov bx, mgd
        mov cx, MAXMGD
.l:     cmp [bx], ax
        je .r
        add bx, 8
        loop .l
        xor bx, bx
.r:     ret

; MenuOf: AX = hwnd -> AX = its menu bar (the one we hold, or its own)
MenuOf:
        push ax
        call FindMgd
        pop ax
        or bx, bx
        jz .g
        mov cx, [bx+2]
        jcxz .g
        mov ax, cx
        ret
.g:     push ax
        api USER, GetMenu
        ret

; InList: SI = comma list, nmbuf = name -> AX = 1 if the name is listed
InList:
        push si
.tok:   cmp byte [si], 0
        je .no
        mov bx, tokbuf
        mov cx, 31
.t:     lodsb
        or al, al
        jz .tz0
        cmp al, ','
        je .tz
        jcxz .t
        mov [bx], al
        inc bx
        dec cx
        jmp .t
.tz0:   dec si
.tz:    mov byte [bx], 0
        push si
        mov si, tokbuf
        call trim
        cmp byte [si], 0
        je .skip
        pushp nmbuf
        pushp si
        api USER, lstrcmpi
        or ax, ax
        jz .yes
.skip:  pop si
        jmp .tok
.yes:   pop si
        mov ax, 1
        pop si
        ret
.no:    xor ax, ax
        pop si
        ret

; IsKept: AX = hwnd -> AX = 1 if its program is listed in KeepMenuFor
IsKept:
        push si
        push di
        cmp byte [keepList], 0
        je .no
        push ax
        push GWW_HINSTANCE
        api USER, GetWindowWord
        push ax
        pushp modbuf
        push 80
        api KERNEL, GetModuleFileName
        mov si, modbuf                  ; base name without extension
        mov bx, si
.f:     mov al, [si]
        or al, al
        jz .fe
        inc si
        cmp al, '\'
        je .s
        cmp al, ':'
        jne .f
.s:     mov bx, si
        jmp .f
.fe:    mov si, bx
        mov di, nmbuf
        mov cx, 31
.c:     mov al, [si]
        or al, al
        jz .ce
        cmp al, '.'
        je .ce
        mov [di], al
        inc si
        inc di
        loop .c
.ce:    mov byte [di], 0
        mov si, keepList
        call InList
        jmp .r
.no:    xor ax, ax
.r:     pop di
        pop si
        ret

; ManageApp: take the active program's menu bar off its window
ManageApp:
        cmp word [moveMenus], 0
        je .r
        mov ax, [app]
        or ax, ax
        jz .r
        push ax
        api USER, GetMenu
        or ax, ax
        jz .r
        mov [tmpMenu], ax
        mov ax, [app]
        call IsKept
        or ax, ax
        jnz .r
        mov ax, [app]
        call Watch
        or bx, bx
        jz .r
        mov ax, [tmpMenu]
        mov [bx+2], ax
        push word [app]
        push 0
        api USER, SetMenu
.r:     ret

; Watch: AX = window -> BX = its table entry (subclassed now if new),
; 0 if the table is full
Watch:
        push si
        mov si, ax
        call FindMgd
        or bx, bx
        jnz .r
        mov ax, [lpApp]
        or ax, [lpApp+2]
        jz .r
        xor ax, ax
        call FindMgd                    ; free slot
        or bx, bx
        jz .r
        mov [bx], si
        mov word [bx+2], 0
        push bx
        push si
        push GWL_WNDPROC
        push word [lpApp+2]
        push word [lpApp]
        api USER, SetWindowLong
        pop bx
        mov [bx+4], ax
        mov [bx+6], dx
        push bx
        mov ax, si
        call AddSysItems
        pop bx
.r:     pop si
        ret

; SubclassAll: watch every visible top-level window that has a title bar,
; so a right-click on its title bar works
SubclassAll:
        push si
        api USER, GetDesktopWindow
        push ax
        push GW_CHILD
        api USER, GetWindow
        mov si, ax
.l:     or si, si
        jz .r
        mov ax, si
        call Ours
        or ax, ax
        jnz .n
        push si
        api USER, IsWindowVisible
        or ax, ax
        jz .n
        push si
        push GWL_STYLE
        api USER, GetWindowLong
        and dx, WS_CAPTION_HI
        cmp dx, WS_CAPTION_HI
        jne .n
        mov ax, si
        call Watch
.n:     push si
        push GW_HWNDNEXT
        api USER, GetWindow
        mov si, ax
        jmp .l
.r:     pop si
        ret

; AddSysItems: AX = window -> "Move to Desktop 1/2/3" in its control menu
AddSysItems:
        push si
        push di
        push ax
        push 0
        api USER, GetSystemMenu
        or ax, ax
        jz .r
        mov si, ax
        push si
        push MF_SEPARATOR
        push 0
        push 0
        push 0
        api USER, AppendMenu
        xor di, di
.l:     mov bx, di
        shl bx, 1
        mov ax, di
        shl ax, 4
        add ax, SC_DESK1
        push si
        push MF_STRING
        push ax
        pushp [mvNames+bx]
        api USER, AppendMenu
        inc di
        cmp di, 3
        jb .l
.r:     pop di
        pop si
        ret

; RemoveSysItems: AX = window -> take our items out of its control menu
RemoveSysItems:
        push si
        push di
        push ax
        push 0
        api USER, GetSystemMenu
        or ax, ax
        jz .r
        mov si, ax
        mov di, SC_DESK1
.l:     push si
        push di
        push 0                          ; MF_BYCOMMAND
        api USER, DeleteMenu
        add di, 10h
        cmp di, SC_DESK3
        jbe .l
        push si                         ; and the separator before them
        api USER, GetMenuItemCount
        dec ax
        js .r
        mov di, ax
        push si
        push di
        push MF_BYPOSITION
        api USER, GetMenuState
        test ax, MF_SEPARATOR
        jz .r
        push si
        push di
        push MF_BYPOSITION
        api USER, DeleteMenu
.r:     pop di
        pop si
        ret

; RestoreMenus: DeskPop exits - every window gets back its menu bar,
; its control menu and its own window procedure
RestoreMenus:
        push si
        push di
        mov si, mgd
        mov di, MAXMGD
.l:     mov ax, [si]
        or ax, ax
        jz .n
        push ax
        api USER, IsWindow
        or ax, ax
        jz .clr
        push word [si]
        api USER, GetMenu
        or ax, ax
        jnz .nomenu
        mov ax, [si+2]
        or ax, ax
        jz .nomenu
        push word [si]
        push word [si+2]
        api USER, SetMenu
.nomenu:
        mov ax, [si]
        call RemoveSysItems
        push word [si]
        push GWL_WNDPROC
        api USER, GetWindowLong
        cmp ax, [lpApp]
        jne .clr
        cmp dx, [lpApp+2]
        jne .clr
        push word [si]
        push GWL_WNDPROC
        push word [si+6]
        push word [si+4]
        api USER, SetWindowLong
.clr:   mov word [si], 0
        mov word [si+2], 0
.n:     add si, 8
        dec di
        jnz .l
        pop di
        pop si
        ret

; BuildTitles: titles for the bar from the active program's menu bar,
; or the INI's File/Edit/View/Tools when there is none.  Re-lays out and
; repaints the bar only when something changed.
BuildTitles:
        push si
        push di
        push ds
        pop es
        mov di, nblk
        mov cx, (tblk_end-tblk)/2
        xor ax, ax
        rep stosw
        mov ax, [app]
        or ax, ax
        jz .ini
        call MenuOf
        mov word [tmpOwn], 0
        or ax, ax
        jnz .gm
        push word [app]                 ; a dialog: show its owner's titles
        push GW_OWNER
        api USER, GetWindow
        or ax, ax
        jz .ini
        call MenuOf
        or ax, ax
        jz .ini
        mov word [tmpOwn], 1
.gm:    mov [nmenu], ax
        push ax
        api USER, GetMenuItemCount
        mov [nitems], ax
        xor si, si
.l:     cmp si, [nitems]
        jge .ld
        cmp word [ncount], MAXT
        jae .ld
        push word [nmenu]
        push si
        push MF_BYPOSITION
        api USER, GetMenuState
        cmp ax, -1
        je .nx
        test al, MF_BITMAP              ; MDI child's system-menu icon
        jnz .nx
        mov [tmpState], ax
        mov di, [ncount]
        shl di, 5
        add di, ntext
        push word [nmenu]
        push si
        pushp di
        push TLEN
        push MF_BYPOSITION
        api USER, GetMenuString
        or ax, ax
        jz .nx
        mov bx, [ncount]
        shl bx, 1
        mov [npos+bx], si
        test byte [tmpState], MF_GRAYED|MF_DISABLED
        jnz .g
        mov cx, [ncount]
        mov ax, 1
        shl ax, cl
        or [nenabled], ax
.g:     inc word [ncount]
.nx:    inc si
        jmp .l
.ld:    cmp word [ncount], 0
        je .ini
        mov word [nsrc], 1
        cmp word [tmpOwn], 0
        je .cmp
        mov word [nsrc], 2              ; greyed while its dialog is open
        mov word [nenabled], 0
        jmp .cmp
.ini:   push ds
        pop es
        mov di, nblk
        mov cx, (tblk_end-tblk)/2
        xor ax, ax
        rep stosw
        mov si, 1
.il:    mov di, si
        dec di
        shl di, 5
        add di, ntext
        mov bx, si
        shl bx, 1
        push si
        mov si, [names+bx]
        mov cx, TLEN
        call strcpyn
        pop si
        mov bx, si
        dec bx
        shl bx, 1
        mov [npos+bx], si
        mov cx, si
        mov ax, 1
        shl ax, cl
        test [secHas], ax
        jz .in
        mov cx, si
        dec cx
        mov ax, 1
        shl ax, cl
        or [nenabled], ax
.in:    inc si
        cmp si, 5
        jb .il
        mov word [ncount], 4
.cmp:   push ds
        pop es
        mov si, nblk
        mov di, tblk
        mov cx, tblk_end-tblk
        repe cmpsb
        je .r
        mov si, nblk
        mov di, tblk
        mov cx, tblk_end-tblk
        rep movsb
        call LayoutTitles
        push word [hwndBar]
        push 0
        push 0
        push 0
        api USER, InvalidateRect
.r:     pop di
        pop si
        ret

; LayoutTitles: place the titles after "Menu", as many as fit
LayoutTitles:
        push si
        push di
        push bp
        mov bp, sp
        sub sp, 2
        push word [hwndBar]
        api USER, GetDC
        mov [bp-2], ax
        push SYSTEM_FONT
        api GDI, GetStockObject
        push word [bp-2]
        push ax
        api GDI, SelectObject
        mov di, [rc+8*B_MENU+4]         ; x
        mov word [tshown], 0
        xor si, si
.l:     cmp si, [tcount]
        jae .clear
        mov bx, si                      ; title without '&' for measuring
        shl bx, 5
        add bx, ttext
        push si
        mov si, bx
        mov bx, tokbuf
.s:     lodsb
        cmp al, '&'
        je .s
        mov [bx], al
        inc bx
        or al, al
        jnz .s
        pop si
        pushp tokbuf
        api KERNEL, lstrlen
        push word [bp-2]
        pushp tokbuf
        push ax
        api GDI, GetTextExtent
        add ax, [pad2]
        mov cx, di
        add cx, ax
        mov dx, [rc+8*B_D1]
        sub dx, [pad]
        cmp cx, dx
        jg .clear
        push ax
        mov bx, si
        inc bx
        shl bx, 3
        add bx, rc
        pushp bx
        push di
        push 0
        push cx
        mov cx, [barH]
        dec cx
        push cx
        api USER, SetRect
        pop ax
        add di, ax
        inc word [tshown]
        inc si
        jmp .l
.clear: cmp si, MAXT                    ; titles that do not fit: no rect
        jae .done
        mov bx, si
        inc bx
        shl bx, 3
        add bx, rc
        mov word [bx], 0
        mov word [bx+2], 0
        mov word [bx+4], 0
        mov word [bx+6], 0
        inc si
        jmp .clear
.done:  push word [hwndBar]
        push word [bp-2]
        api USER, ReleaseDC
        mov sp, bp
        pop bp
        pop di
        pop si
        ret

; FindMnemonic: AL = key (0 = first menu) -> AX = title index or -1
FindMnemonic:
        push si
        xor ah, ah
        or al, al
        jnz .up
        xor si, si
.fe:    cmp si, [tshown]
        jae .none
        mov cx, si
        mov bx, 1
        shl bx, cl
        test [tenabled], bx
        jnz .found
        inc si
        jmp .fe
.up:    cmp al, 'a'
        jb .u2
        cmp al, 'z'
        ja .u2
        sub al, 32
.u2:    mov dl, al
        xor si, si
.l:     cmp si, [tshown]
        jae .none
        mov bx, si
        shl bx, 5
        add bx, ttext
.s:     mov al, [bx]
        or al, al
        jz .nx
        inc bx
        cmp al, '&'
        jne .s
        mov al, [bx]
        cmp al, 'a'
        jb .c
        cmp al, 'z'
        ja .c
        sub al, 32
.c:     cmp al, dl
        je .found
.nx:    inc si
        jmp .l
.found: mov ax, si
        pop si
        ret
.none:  mov ax, -1
        pop si
        ret

; UpdateApp: track the active program, hold its menu bar, refresh titles,
; and keep its title bar below the top bar
UpdateApp:
        push si
        push di
        api USER, GetActiveWindow
        mov si, ax
        api USER, GetDesktopWindow
        or si, si
        jz .null
        cmp si, ax
        je .null
        mov ax, si
        call Ours
        or ax, ax
        jnz .chk
        mov [app], si
        jmp .chk
.null:  mov word [app], 0
.chk:   mov ax, [app]
        or ax, ax
        jz .titles
        push ax
        api USER, IsWindow
        or ax, ax
        jz .clr
        push word [app]
        api USER, IsWindowVisible
        or ax, ax
        jnz .titles
.clr:   mov word [app], 0
.titles:
        call SubclassAll
        call ManageApp
        call BuildTitles
.fix:   cmp word [fixMax], 0        ; keep title bars below the top bar
        je .r
        mov ax, [app]
        or ax, ax
        jz .r
        push ax
        api USER, IsIconic
        or ax, ax
        jnz .r
        push word [app]
        push GWL_STYLE
        api USER, GetWindowLong
        mov di, dx                      ; style, high word
        mov ax, dx
        and ax, WS_CAPTION_HI
        cmp ax, WS_CAPTION_HI
        jne .r                          ; no title bar: leave it alone
        push word [app]
        pushp tmprc
        api USER, GetWindowRect
        push word [app]
        api USER, IsZoomed
        or ax, ax
        jz .normal
        mov ax, SM_CYBORDER             ; maximised: hide only its frame
        test di, WS_THICKFRAME_HI
        jz .b
        mov ax, SM_CYFRAME
.b:     push ax
        api USER, GetSystemMetrics
        mov si, [barH]
        sub si, ax                      ; wanted top
        cmp [tmprc+2], si
        jge .r
        push word [app]                 ; move down and shorten
        push 0
        push word [tmprc]
        push si
        mov ax, [tmprc+4]
        sub ax, [tmprc]
        push ax
        mov ax, [tmprc+6]
        sub ax, si
        push ax
        push SWP_NOZORDER|SWP_NOACTIVATE
        api USER, SetWindowPos
        jmp .r
.normal:
        mov si, [barH]                  ; normal window: move it down
        cmp [tmprc+2], si
        jge .r
        push word [app]
        push 0
        push word [tmprc]
        push si
        push 0
        push 0
        push SWP_NOZORDER|SWP_NOACTIVATE|SWP_NOSIZE
        api USER, SetWindowPos
.r:     pop di
        pop si
        ret

; ------------------------------------------- desktops / show desktop ------
; Skip: AX = hwnd -> AX = 1 if invisible, ours or always-on-top
Skip:
        push si
        mov si, ax
        push si
        api USER, IsWindowVisible
        or ax, ax
        jz .yes
        mov ax, si
        call Ours
        or ax, ax
        jnz .yes
        push si
        push GWL_EXSTYLE
        api USER, GetWindowLong
        test ax, WS_EX_TOPMOST
        jnz .yes
        xor ax, ax
        pop si
        ret
.yes:   mov ax, 1
        pop si
        ret

; ShowList: AX = desktop number -> show its remembered windows
ShowList:
        push si
        push di
        mov bx, ax
        shl bx, 1
        mov si, [deskN+bx]
        mov di, ax
        shl di, 7                       ; 64 words per desktop
.l:     dec si
        js .r
        mov bx, si
        shl bx, 1
        add bx, di
        push bx
        push word [desk+bx]
        api USER, IsWindow
        pop bx
        or ax, ax
        jz .l
        push bx
        push word [desk+bx]
        push GWW_HINSTANCE
        api USER, GetWindowWord
        pop bx
        cmp ax, [deskInst+bx]
        jne .l
        push word [desk+bx]
        push SW_SHOWNA
        api USER, ShowWindow
        jmp .l
.r:     pop di
        pop si
        ret

; SwitchDesk: AX = 0..2
SwitchDesk:
        cmp ax, [curDesk]
        jne .go
        ret
.go:    push si
        push di
        push bp
        mov bp, sp
        sub sp, 6
        mov [bp-2], ax                  ; target desktop
        mov word [bp-4], 0              ; windows collected
        mov word [bp-6], 0              ; window to activate
        api USER, GetDesktopWindow
        push ax
        push GW_CHILD
        api USER, GetWindow
        mov si, ax
        mov di, [curDesk]
        shl di, 7
.e:     or si, si
        jz .hide
        cmp word [bp-4], MAXWIN
        jae .hide
        mov ax, si
        call Skip
        or ax, ax
        jnz .nx
        mov bx, [bp-4]
        shl bx, 1
        add bx, di
        mov [desk+bx], si
        push bx
        push si
        push GWW_HINSTANCE
        api USER, GetWindowWord
        pop bx
        mov [deskInst+bx], ax
        inc word [bp-4]
.nx:    push si
        push GW_HWNDNEXT
        api USER, GetWindow
        mov si, ax
        jmp .e
.hide:  mov bx, [curDesk]
        shl bx, 1
        mov ax, [bp-4]
        mov [deskN+bx], ax
        xor si, si
.h:     cmp si, [bp-4]
        jae .show
        mov bx, si
        shl bx, 1
        add bx, di
        push word [desk+bx]
        push SW_HIDE
        api USER, ShowWindow
        inc si
        jmp .h
.show:  mov ax, [bp-2]
        mov [curDesk], ax
        call ShowList
        mov bx, [bp-2]
        shl bx, 1
        cmp word [deskN+bx], 0
        je .done
        mov di, [bp-2]
        shl di, 7
        mov si, [desk+di]
        push si
        api USER, IsWindow
        or ax, ax
        jz .done
        push si
        api USER, IsWindowVisible
        or ax, ax
        jz .done
        mov [bp-6], si
.done:  mov bx, [bp-2]
        shl bx, 1
        mov word [deskN+bx], 0
        mov ax, [bp-6]
        or ax, ax
        jz .nt
        push ax
        api USER, SetActiveWindow
.nt:    mov word [minN], 0
        mov word [app], 0
        push word [hwndBar]
        push 0
        push 0
        push 0
        api USER, InvalidateRect
        mov sp, bp
        pop bp
        pop di
        pop si
        ret

RestoreAll:
        push si
        xor si, si
.l:     cmp si, [curDesk]
        je .n
        mov ax, si
        call ShowList
        mov bx, si
        shl bx, 1
        mov word [deskN+bx], 0
.n:     inc si
        cmp si, 3
        jb .l
        pop si
        ret

; MinStill -> AX = how many windows minimised by us are still minimised
MinStill:
        push si
        push di
        xor di, di
        xor si, si
.l:     cmp si, [minN]
        jae .r
        mov bx, si
        shl bx, 1
        push word [minw+bx]
        api USER, IsWindow
        or ax, ax
        jz .n
        mov bx, si
        shl bx, 1
        push word [minw+bx]
        api USER, IsIconic
        or ax, ax
        jz .n
        inc di
.n:     inc si
        jmp .l
.r:     mov ax, di
        pop di
        pop si
        ret

ShowDesktop:
        push si
        push di
        call MinStill
        or ax, ax
        jz .min
        mov si, [minN]
.rl:    dec si
        js .rdone
        mov bx, si
        shl bx, 1
        mov di, [minw+bx]
        push di
        api USER, IsWindow
        or ax, ax
        jz .rl
        push di
        api USER, IsIconic
        or ax, ax
        jz .rl
        push di
        api USER, IsWindowVisible
        or ax, ax
        jz .rl
        push di
        push SW_RESTORE
        api USER, ShowWindow
        jmp .rl
.rdone: mov word [minN], 0
        jmp .inv
.min:   mov word [minN], 0
        api USER, GetDesktopWindow
        push ax
        push GW_CHILD
        api USER, GetWindow
        mov si, ax
.e:     or si, si
        jz .do
        cmp word [minN], MAXWIN
        jae .do
        mov ax, si
        call Skip
        or ax, ax
        jnz .nx
        push si
        api USER, IsIconic
        or ax, ax
        jnz .nx
        push si
        push GWL_STYLE
        api USER, GetWindowLong
        test dx, WS_MINIMIZEBOX_HI
        jz .nx
        mov bx, [minN]
        shl bx, 1
        mov [minw+bx], si
        inc word [minN]
.nx:    push si
        push GW_HWNDNEXT
        api USER, GetWindow
        mov si, ax
        jmp .e
.do:    xor si, si
.dl:    cmp si, [minN]
        jae .inv
        mov bx, si
        shl bx, 1
        push word [minw+bx]
        push SW_SHOWMINNOACTIVE
        api USER, ShowWindow
        inc si
        jmp .dl
.inv:   INVRC B_SHOW
        pop di
        pop si
        ret

; ----------------------------------------------- running commands --------
; Launch: SI = command line
Launch:
        push si
        push di
        push bp
        mov bp, sp
        sub sp, 320                     ; file[128] @-128, msgbuf[180] @-308
        pushp si
        push word [showCmd]
        api KERNEL, WinExec
        mov [bp-310], ax                ; result
        cmp ax, 32
        jae .ok
        lea di, [bp-128]
        mov cx, LINELEN
        call strcpyn
        mov bx, di
.f:     mov al, [bx]
        or al, al
        jz .na
        cmp al, ' '
        je .sp
        inc bx
        jmp .f
.sp:    mov byte [bx], 0
        inc bx
.na:    mov [bp-312], bx                ; arguments ("" if none)
        pushp sz_SHELLDLL
        api KERNEL, LoadLibrary
        cmp ax, 32
        jb .err
        mov [bp-314], ax
        push ax
        pushp sz_SHELLEXEC
        api KERNEL, GetProcAddress
        mov cx, ax
        or cx, dx
        jz .free
        mov [fptmp], ax
        mov [fptmp+2], dx
        push word [hwndBar]             ; ShellExecute(hwnd, NULL, file,
        push 0                          ;   args|NULL, NULL, SW_SHOWNORMAL)
        push 0
        lea ax, [bp-128]
        pushp ax
        mov bx, [bp-312]
        cmp byte [bx], 0
        je .noargs
        pushp bx
        jmp .a2
.noargs:
        push 0
        push 0
.a2:    push 0
        push 0
        push word [showCmd]
        call far [fptmp]
        mov [bp-310], ax
.free:  push word [bp-314]
        api KERNEL, FreeLibrary
.err:   cmp word [bp-310], 32
        jae .ok
        push word [bp-310]
        pushp si
        pushp fmt_cannot
        lea ax, [bp-308]
        pushp ax
        api USER, _wsprintf
        add sp, 14
        push word [hwndBar]
        lea ax, [bp-308]
        pushp ax
        pushp sz_class
        push MB_OK|MB_ICONEXCLAMATION
        api USER, MessageBox
.ok:    mov sp, bp
        pop bp
        pop di
        pop si
        ret

; Browse: AX = dialog, BX = edit control id.  Common "Open" dialog.
Browse:
        push si
        push di
        push bp
        mov bp, sp
        sub sp, 208                     ; ofn @-72, file[128] @-200
        mov [bp-202], ax
        mov [bp-204], bx
        pushp sz_COMMDLG
        api KERNEL, LoadLibrary
        cmp ax, 32
        jb .r0
        mov [bp-206], ax
        push ax
        pushp sz_GETOFN
        api KERNEL, GetProcAddress
        mov cx, ax
        or cx, dx
        jz .free
        mov [fptmp], ax
        mov [fptmp+2], dx
        push ds
        pop es
        cld
        lea di, [bp-72]
        mov cx, OFN_SIZE/2
        xor ax, ax
        rep stosw
        mov byte [bp-200], 0
        mov word [bp-72], OFN_SIZE      ; lStructSize
        mov ax, [bp-202]
        mov [bp-72+4], ax               ; hwndOwner
        mov word [bp-72+8], ofn_filter  ; lpstrFilter
        mov [bp-72+10], ds
        lea ax, [bp-200]
        mov [bp-72+24], ax              ; lpstrFile
        mov [bp-72+26], ds
        mov word [bp-72+28], LINELEN    ; nMaxFile
        mov word [bp-72+48], OFN_FILEMUSTEXIST|OFN_HIDEREADONLY
        lea ax, [bp-72]
        pushp ax
        call far [fptmp]
        or ax, ax
        jz .free
        push word [bp-202]
        push word [bp-204]
        lea ax, [bp-200]
        pushp ax
        api USER, SetDlgItemText
.free:  push word [bp-206]
        api KERNEL, FreeLibrary
.r0:    mov sp, bp
        pop bp
        pop di
        pop si
        ret

; DoDialog: BX = template name, AX = dialog proc -> AX = result
DoDialog:
        push si
        push di
        push bx
        push cs
        push ax
        push word [hInst]
        api KERNEL, MakeProcInstance
        mov si, ax
        mov di, dx
        pop bx
        push word [hInst]
        pushp bx
        push word [hwndBar]
        push di
        push si
        api USER, DialogBox
        push ax
        push di
        push si
        api KERNEL, FreeProcInstance
        pop ax
        pop di
        pop si
        ret

EditMenus:
        mov bx, sz_EDITMENU
        mov ax, EditDlgProc
        call DoDialog
        call LoadSettings
        call UpdateApp
        push word [hwndBar]
        push 0
        push 0
        push 0
        api USER, InvalidateRect
        ret

B_run:  mov bx, sz_RUNDLG
        mov ax, RunDlgProc
        call DoDialog
        cmp ax, 1
        jne .r
        mov si, line
        call Execute
.r:     ret

B_addfav:
        mov bx, sz_ADDFAV
        mov ax, FavDlgProc
        jmp DoDialog

B_barsize:
        mov bx, sz_BARSIZE
        mov ax, SizeDlgProc
        jmp DoDialog

; ApplySize: re-lay out the bar after BarHeight / BarWidth changed
ApplySize:
        call Layout
        call LayoutTitles
        push word [hwndBar]
        push 0
        push 0
        push 0
        push word [cx_]
        push word [barH]
        push SWP_NOZORDER|SWP_NOACTIVATE
        api USER, SetWindowPos
        push word [hwndBar]
        push 0
        push 0
        push 1
        api USER, InvalidateRect
        call UpdateApp                  ; windows move below a taller bar
        ret

; SaveInt: BX = key, AX = value -> [Settings] in DESKPOP.INI
SaveInt:
        push bx
        mov bx, keybuf
        call itoa
        pop bx
        pushp sz_Settings
        pushp bx
        pushp keybuf
        pushp ini
        api KERNEL, WritePrivateProfileString
        ret

B_import:
        push word [hwndBar]
        pushp sz_impAsk
        pushp sz_class
        push MB_YESNO|MB_ICONQUESTION
        api USER, MessageBox
        cmp ax, IDYES
        jne .r
        call ImportGroups
        push ax
        pushp fmt_imported
        pushp favLine
        api USER, _wsprintf
        add sp, 10
        push word [hwndBar]
        pushp favLine
        pushp sz_class
        push MB_OK|MB_ICONINFORMATION
        api USER, MessageBox
.r:     ret

B_editfav:
        mov word [edStart], sz_Favourites
        jmp EditMenus

B_arrange:
        api USER, GetDesktopWindow
        push ax
        api USER, ArrangeIconicWindows
        ret

B_desk1: xor ax, ax
        jmp SwitchDesk
B_desk2: mov ax, 1
        jmp SwitchDesk
B_desk3: mov ax, 2
        jmp SwitchDesk

B_tasklist:
        pushp sz_taskman
        push SW_SHOWNORMAL
        api KERNEL, WinExec
        ret

B_exit: push word [hwndBar]
        push WM_CLOSE
        push 0
        push 0
        push 0
        api USER, PostMessage
        ret

B_restart:
        pushd EW_RESTARTWINDOWS
        push 0
        api USER, ExitWindows
        ret

B_exitwin:
        push word [hwndBar]
        pushp sz_ExitWinMsg
        pushp sz_ExitWin
        push MB_OKCANCEL|MB_ICONINFORMATION
        api USER, MessageBox
        cmp ax, IDOK
        jne .r
        pushd 0
        push 0
        api USER, ExitWindows
.r:     ret

B_about:
        push word [hwndBar]
        pushp sz_AboutMsg
        pushp sz_AboutT
        push MB_OK|MB_ICONINFORMATION
        api USER, MessageBox
        ret

; DoBuiltin: SI = name after '!'
DoBuiltin:
        push di
        mov di, builtins
.l:     mov ax, [di]
        or ax, ax
        jz .beep
        pushp ax
        pushp si
        api USER, lstrcmpi
        or ax, ax
        jz .hit
        add di, 4
        jmp .l
.hit:   push si
        call [di+2]
        pop si
        pop di
        ret
.beep:  push 0
        api USER, MessageBeep
        pop di
        ret

; Execute: SI = command (program, document or !builtin)
Execute:
        push si
        call trim
        cmp byte [si], 0
        je .r
        cmp byte [si], '!'
        jne .l
        inc si
        call trim
        call DoBuiltin
        jmp .r
.l:     call Extras
        call Launch
        mov word [showCmd], SW_SHOWNORMAL
.r:     pop si
        ret

; Extras: SI = "command|directory|min" -> SI = command; changes to the
; directory and sets the window state if they are given
Extras:
        mov bx, si
.f:     mov al, [bx]
        or al, al
        jz .r
        cmp al, '|'
        je .p
        inc bx
        jmp .f
.p:     mov byte [bx], 0
        push si
        lea si, [bx+1]
        mov bx, si
.g:     mov al, [bx]
        or al, al
        jz .gd
        cmp al, '|'
        je .gp
        inc bx
        jmp .g
.gp:    mov byte [bx], 0
        mov al, [bx+1]
        and al, 0DFh
        cmp al, 'M'
        jne .gd
        mov word [showCmd], SW_SHOWMINNOACTIVE
.gd:    call ChDir
        pop si
        call trim
.r:     ret

; ChDir: SI = directory (may be empty) -> current drive and directory
ChDir:
        push si
        call trim
        cmp byte [si], 0
        je .r
        cmp byte [si+1], ':'
        jne .cd
        mov dl, [si]
        and dl, 0DFh
        sub dl, 'A'
        mov ah, 0Eh
        int 21h
.cd:    mov dx, si
        mov ah, 3Bh
        int 21h
.r:     pop si
        ret

; -------------------------------------------------- pop-up menus ---------
; BuildMenu: BX = section, AX = depth -> AX = HMENU or 0
; A section called !groups is Program Manager's groups.
BuildMenu:
        push si
        push di
        mov si, bx
        mov di, ax
        cmp byte [si], '!'
        jne .ini
        pushp si
        pushp sz_groups
        api USER, lstrcmpi
        or ax, ax
        jnz .fail
        call BuildGroups
        jmp .r
.ini:   api USER, CreatePopupMenu
        or ax, ax
        jz .fail
        push ax
        mov word [lastSep], 1           ; no separator at the top
        mov bx, si
        mov dx, ax
        mov ax, di
        call FillMenu
        pop si                          ; menu
        push si
        api USER, GetMenuItemCount
        or ax, ax
        jz .empty
        cmp word [lastSep], 0           ; nor at the bottom
        je .ok
        dec ax
        push si
        push ax
        push MF_BYPOSITION
        api USER, DeleteMenu
        push si
        api USER, GetMenuItemCount
        or ax, ax
        jnz .ok
.empty: push si
        api USER, DestroyMenu
.fail:  xor ax, ax
        jmp .r
.ok:    mov ax, si
.r:     pop di
        pop si
        ret

; FillMenu: DX = menu, BX = section, AX = depth.  Appends the section's
; items.  "*Section" puts that section's items here (e.g. Favourites).
FillMenu:
        push si
        push di
        push bp
        mov bp, sp
        sub sp, 140                     ; line @-128
        mov [bp-138], ax                ; depth
        mov [bp-136], dx                ; menu
        cmp ax, 4
        jg .r
        mov ax, [secN]
        cmp ax, MAXSEC
        jae .r
        mov [bp-130], ax                ; s
        inc word [secN]
        imul di, ax, SECLEN
        add di, secs
        mov si, bx
        mov cx, SECLEN
        call strcpyn
        mov word [bp-132], 1            ; i
.loop:  cmp word [bp-132], MAXITEM
        jg .r
        mov bx, [bp-130]
        imul bx, bx, SECLEN
        add bx, secs
        mov ax, [bp-132]
        lea di, [bp-128]
        mov cx, LINELEN
        call ReadItem
        or ax, ax
        jz .r
        lea si, [bp-128]
        cmp word [si], '-'
        jne .notsep
        cmp word [lastSep], 0           ; never two separators in a row
        jne .next
        push word [bp-136]
        push MF_SEPARATOR
        push 0
        push 0
        push 0
        api USER, AppendMenu
        mov word [lastSep], 1
        jmp .next
.notsep:
        cmp byte [si], '*'
        jne .item
        inc si
        call trim
        cmp byte [si], 0
        je .next
        mov bx, si
        mov dx, [bp-136]
        mov ax, [bp-138]
        inc ax
        call FillMenu
        jmp .next
.item:  call split
        or bx, bx
        jz .plain
        cmp byte [bx], '>'
        jne .plain
        mov byte [bx], 0
        lea si, [bx+1]
        call trim
        mov bx, si
        mov ax, [bp-138]
        inc ax
        call BuildMenu
        or ax, ax
        jz .graysub
        push word [bp-136]
        push MF_POPUP
        push ax
        lea ax, [bp-128]
        pushp ax
        api USER, AppendMenu
        jmp .added
.graysub:
        push word [bp-136]
        push MF_STRING|MF_GRAYED
        push 0
        lea ax, [bp-128]
        pushp ax
        api USER, AppendMenu
        jmp .added
.plain: mov dx, MF_STRING|MF_GRAYED
        or bx, bx
        jz .p2
        mov byte [bx], 0
        mov dx, MF_STRING
.p2:    mov ax, [bp-130]
        shl ax, 7
        add ax, [bp-132]
        add ax, IDBASE
        push word [bp-136]
        push dx
        push ax
        lea ax, [bp-128]
        pushp ax
        api USER, AppendMenu
.added: mov word [lastSep], 0
.next:  inc word [bp-132]
        jmp .loop
.r:     mov sp, bp
        pop bp
        pop di
        pop si
        ret

; ---------------------------------------- Program Manager groups ---------
; ReadAt: AX = offset in the group file [ghf], DI = buffer, CX = bytes
; -> AX = bytes read (0 on error)
ReadAt:
        push cx
        push word [ghf]
        push 0
        push ax
        push 0                          ; from the start of the file
        api KERNEL, _llseek
        pop cx
        push word [ghf]
        pushp di
        push cx
        api KERNEL, _lread
        cmp ax, HFILE_ERROR
        jne .r
        xor ax, ax
.r:     ret

; ReadStrAt: AX = offset, DI = buffer, CX = size -> zero-terminated string
ReadStrAt:
        mov byte [di], 0
        or ax, ax
        jz .r
        push cx
        dec cx
        call ReadAt
        pop cx
        mov bx, di
        add bx, ax
        mov byte [bx], 0
.r:     ret

; ItemOffset: AX = item number -> AX = where its data is (0 = none)
ItemOffset:
        shl ax, 1
        add ax, 34                      ; table of item offsets
        push di
        mov di, grpWord
        mov cx, 2
        call ReadAt
        pop di
        cmp ax, 2
        mov ax, 0
        jne .r
        mov ax, [grpWord]
.r:     ret

; OpenGroup: [gg] = group number -> AX = file handle, header in grpHdr
; (HFILE_ERROR if it cannot be read or is not a group file)
OpenGroup:
        mov ax, [gg]
        mov bx, GPLEN
        mul bx
        add ax, grpPath
        pushp ax
        pushp ofs
        push OF_READ
        api KERNEL, OpenFile
        cmp ax, HFILE_ERROR
        je .r
        mov [ghf], ax
        push di
        xor ax, ax
        mov di, grpHdr                  ; header up to the item count
        mov cx, 34
        call ReadAt
        pop di
        cmp ax, 34
        jne .bad
        cmp word [grpHdr], 'PM'
        jne .bad
        cmp word [grpHdr+2], 'CC'
        jne .bad
        mov ax, [ghf]
        ret
.bad:   push word [ghf]
        api KERNEL, _lclose
        mov ax, HFILE_ERROR
.r:     ret

; BuildGroup: AX = group number -> AX = its pop-up menu or 0; gname = name
BuildGroup:
        push si
        push di
        mov [gg], ax
        mov byte [gname], 0
        call OpenGroup
        cmp ax, HFILE_ERROR
        je .r0
        mov ax, [grpHdr+22]             ; group name
        mov di, gname
        mov cx, 40
        call ReadStrAt
        cmp byte [gname], 0
        jne .hn
        mov word [gname], '?'
.hn:    api USER, CreatePopupMenu
        or ax, ax
        jz .close0
        mov di, ax
        mov word [gcnt], 0
        xor si, si
.l:     cmp si, [grpHdr+32]             ; number of item slots
        jae .ld
        cmp si, 128
        jae .ld
        mov ax, si
        call ItemOffset
        or ax, ax
        jz .nx
        push di
        mov di, grpItem
        mov cx, 24
        call ReadAt
        pop di
        cmp ax, 24
        jne .nx
        mov ax, [grpItem+18]            ; item name
        push di
        mov di, line
        mov cx, 40
        call ReadStrAt
        pop di
        cmp byte [line], 0
        je .nx
        mov ax, [gg]
        shl ax, 7
        add ax, si
        add ax, GRPBASE
        push di
        push MF_STRING
        push ax
        pushp line
        api USER, AppendMenu
        inc word [gcnt]
.nx:    inc si
        jmp .l
.ld:    push word [ghf]
        api KERNEL, _lclose
        cmp word [gcnt], 0
        jne .ok
        push di
        api USER, DestroyMenu
        jmp .r0
.ok:    mov ax, di
        jmp .r
.close0:
        push word [ghf]
        api KERNEL, _lclose
.r0:    xor ax, ax
.r:     pop di
        pop si
        ret

; BuildGroups -> AX = pop-up with one submenu per Program Manager group
BuildGroups:
        push si
        push di
        api USER, CreatePopupMenu
        or ax, ax
        jz .r0
        mov di, ax
        mov word [grpN], 0
        pushp sz_GroupsSec              ; all keys of [Groups] in PROGMAN.INI
        push 0
        push 0
        pushp sz_empty
        pushp grpKeys
        push 512
        pushp sz_progini
        api KERNEL, GetPrivateProfileString
        mov si, grpKeys
.k:     cmp byte [si], 0
        je .done
        cmp word [grpN], MAXGRP
        jae .done
        mov ax, [grpN]
        mov bx, GPLEN
        mul bx
        add ax, grpPath
        mov [gpath], ax
        pushp sz_GroupsSec
        pushp si
        pushp sz_empty
        pushp [gpath]
        push GPLEN
        pushp sz_progini
        api KERNEL, GetPrivateProfileString
        or ax, ax
        jz .nk
        push di
        mov ax, [grpN]
        call BuildGroup
        pop di
        cmp byte [gname], 0
        je .nk                          ; not a readable group file
        or ax, ax
        jz .gray
        push di
        push MF_POPUP
        push ax
        pushp gname
        api USER, AppendMenu
        jmp .cnt
.gray:  push di
        push MF_STRING|MF_GRAYED
        push 0
        pushp gname
        api USER, AppendMenu
.cnt:   inc word [grpN]
.nk:    call skipstr
        jmp .k
.done:  push di
        api USER, GetMenuItemCount
        or ax, ax
        jnz .ok
        push di
        push MF_STRING|MF_GRAYED
        push 0
        pushp sz_nogroups
        api USER, AppendMenu
.ok:    mov ax, di
        jmp .r
.r0:    xor ax, ax
.r:     pop di
        pop si
        ret

; RunGroupItem: AX = menu id.  Runs the item the way Program Manager
; would: in its working directory, minimised if it is set to be.
RunGroupItem:
        push si
        push di
        mov byte [line], 0
        mov byte [gdir], 0
        mov word [gmin], 0
        sub ax, GRPBASE
        mov si, ax
        and si, 127                     ; item
        mov cl, 7
        shr ax, cl                      ; group
        cmp ax, [grpN]
        jae .r
        mov [gg], ax
        call OpenGroup
        cmp ax, HFILE_ERROR
        je .r
        mov ax, si
        call ItemOffset
        or ax, ax
        jz .close
        mov di, grpItem
        mov cx, 24
        call ReadAt
        cmp ax, 24
        jne .close
        mov ax, [grpItem+20]            ; command line
        mov di, line
        mov cx, LINELEN
        call ReadStrAt
        call ItemExtras
.close: push word [ghf]
        api KERNEL, _lclose
        cmp byte [line], 0
        je .r
        cmp word [gmin], 0
        je .nm
        mov word [showCmd], SW_SHOWMINNOACTIVE
.nm:    mov si, gdir
        call ChDir
        mov si, line
        call trim
        call Launch
.r:     mov word [showCmd], SW_SHOWNORMAL
        pop di
        pop si
        ret

; ItemExtras: SI = item number in the open group file -> gdir = its
; working directory, gmin = 1 if it runs minimised (the "tags" at the end
; of a .GRP file)
ItemExtras:
        mov byte [gdir], 0
        mov word [gmin], 0
        mov ax, [grpHdr+6]
        mov [gpos], ax
        mov word [gcnt], 0
.t:     inc word [gcnt]
        cmp word [gcnt], 1000
        ja .r
        mov ax, [gpos]
        push di
        mov di, gtag
        mov cx, 6
        call ReadAt
        pop di
        cmp ax, 6
        jne .r
        mov ax, [gtag]
        cmp ax, 0FFFFh
        je .r
        cmp [gtag+2], si
        jne .tn
        cmp ax, 8101h                   ; working directory
        jne .t2
        mov ax, [gpos]
        add ax, 6
        push di
        mov di, gdir
        mov cx, 80
        call ReadStrAt
        pop di
        jmp .tn
.t2:    cmp ax, 8103h                   ; run minimised
        jne .tn
        mov word [gmin], 1
.tn:    mov ax, [gtag+4]
        cmp ax, 6
        jb .r
        add [gpos], ax
        jc .r
        jmp .t
.r:     ret

; Clean: SI = text -> SI = the text without characters that mean something
; in a menu line ( , > * | [ ] ) and without spaces at either end
Clean:
        mov bx, si
.l:     mov al, [bx]
        or al, al
        jz .t
        cmp al, ','
        je .s
        cmp al, '>'
        je .s
        cmp al, '*'
        je .s
        cmp al, '|'
        je .s
        cmp al, '['
        je .s
        cmp al, ']'
        jne .n
.s:     mov byte [bx], ' '
.n:     inc bx
        jmp .l
.t:     call trim
        ret

; ImportGroups -> AX = number of groups.  Copies every Program Manager
; group into DESKPOP.INI: a [Group: name] section with its programs, and
; a line for it in [Groups].  Program Manager's files are only read.
ImportGroups:
        push si
        push di
        push bp
        mov bp, sp
        sub sp, 6                       ; groups @-2, items @-4, key @-6
        mov word [bp-2], 0
        pushp sz_GroupsSec              ; group keys in PROGMAN.INI
        push 0
        push 0
        pushp sz_empty
        pushp grpKeys
        push 512
        pushp sz_progini
        api KERNEL, GetPrivateProfileString
        pushp sz_GroupsSec              ; start [Groups] afresh
        push 0
        push 0
        push 0
        push 0
        pushp ini
        api KERNEL, WritePrivateProfileString
        mov si, grpKeys
.k:     cmp byte [si], 0
        je .done
        mov [bp-6], si
        pushp sz_GroupsSec
        pushp si
        pushp sz_empty
        pushp grpPath
        push GPLEN
        pushp sz_progini
        api KERNEL, GetPrivateProfileString
        or ax, ax
        jz .nk
        mov word [gg], 0
        call OpenGroup
        cmp ax, HFILE_ERROR
        je .nk
        mov ax, [grpHdr+22]             ; group name
        mov di, gname
        mov cx, 40
        call ReadStrAt
        mov si, gname
        call Clean
        cmp byte [si], 0
        jne .gn
        mov word [gname], '?'
        mov si, gname
.gn:    mov [gnp], si
        pushp si
        pushp fmt_gsec
        pushp gsec
        api USER, _wsprintf
        add sp, 12
        pushp gsec                      ; start its section afresh
        push 0
        push 0
        push 0
        push 0
        pushp ini
        api KERNEL, WritePrivateProfileString
        mov word [bp-4], 0
        xor di, di
.i:     cmp di, [grpHdr+32]
        jae .id
        cmp di, 128
        jae .id
        mov ax, di
        call ItemOffset
        or ax, ax
        jz .in
        push di
        mov di, grpItem
        mov cx, 24
        call ReadAt
        pop di
        cmp ax, 24
        jne .in
        mov ax, [grpItem+18]            ; name
        push di
        mov di, edTitle
        mov cx, 48
        call ReadStrAt
        pop di
        mov ax, [grpItem+20]            ; command line
        push di
        mov di, line
        mov cx, LINELEN
        call ReadStrAt
        pop di
        mov si, edTitle
        call Clean
        mov [edT], si
        cmp byte [si], 0
        je .in
        mov si, line
        call trim
        mov [edC], si
        cmp byte [si], 0
        je .in
        mov si, di
        call ItemExtras
        pushp [edC]                     ; "Name,command|directory|min"
        pushp [edT]
        pushp fmt_cmd
        pushp impLine
        api USER, _wsprintf
        add sp, 16
        mov si, gdir
        call trim
        mov [edC], si
        cmp byte [si], 0
        jne .x
        cmp word [gmin], 0
        je .w
.x:     pushp impLine
        pushp sz_bar1
        api KERNEL, lstrcat
        pushp impLine
        pushp [edC]
        api KERNEL, lstrcat
        cmp word [gmin], 0
        je .w
        pushp impLine
        pushp sz_barmin
        api KERNEL, lstrcat
.w:     inc word [bp-4]
        mov ax, [bp-4]
        mov bx, gsec
        mov si, impLine
        call WriteItem
.in:    inc di
        jmp .i
.id:    push word [ghf]
        api KERNEL, _lclose
        inc word [bp-2]                 ; "Name>Group: Name" in [Groups]
        pushp gsec
        pushp [gnp]
        pushp fmt_sub
        pushp impLine
        api USER, _wsprintf
        add sp, 16
        mov ax, [bp-2]
        mov bx, sz_GroupsSec
        mov si, impLine
        call WriteItem
.nk:    mov si, [bp-6]
        call skipstr
        jmp .k
.done:  mov ax, [bp-2]
        inc ax
        mov bx, sz_GroupsSec
        mov si, sz_dash
        call WriteItem
        mov ax, [bp-2]
        add ax, 2
        mov bx, sz_GroupsSec
        mov si, fv_imp
        call WriteItem
        mov ax, [bp-2]
        mov sp, bp
        pop bp
        pop di
        pop si
        ret

; Migrate4: Menu > Groups becomes DeskPop's own copy of the groups
Migrate4:
        push si
        push di
        mov di, 1
.l:     mov bx, sz_Menu
        mov ax, di
        push di
        mov di, insLine
        mov cx, LINELEN
        call ReadItem
        pop di
        or ax, ax
        jz .imp
        mov si, insLine
        call split
        or bx, bx
        jz .n
        cmp byte [bx], '>'
        jne .n
        lea si, [bx+1]
        call trim
        pushp si
        pushp sz_groups
        api USER, lstrcmpi
        or ax, ax
        jnz .n
        mov bx, sz_Menu                 ; "&Groups>!groups" -> "&Groups>Groups"
        mov ax, di
        mov si, mg_grp2
        call WriteItem
        jmp .imp
.n:     inc di
        cmp di, MAXITEM
        jbe .l
.imp:   call ImportGroups
        pushp sz_Settings
        pushp sz_Version
        pushp sz_four
        pushp ini
        api KERNEL, WritePrivateProfileString
        pop di
        pop si
        ret

; DeleteLine: BX = section, AX = item number.  Later items move up.
DeleteLine:
        push si
        push di
        push bp
        mov bp, sp
        sub sp, 6
        mov [bp-2], bx
        mov [bp-4], ax
        call CountItems
        mov [bp-6], ax
        mov di, [bp-4]
.l:     cmp di, [bp-6]
        jge .del
        mov bx, [bp-2]
        mov ax, di
        inc ax
        push di
        mov di, insLine
        mov cx, LINELEN
        call ReadItem
        pop di
        mov bx, [bp-2]
        mov ax, di
        mov si, insLine
        call WriteItem
        inc di
        jmp .l
.del:   mov ax, [bp-6]                  ; remove the last key
        or ax, ax
        jz .r
        mov bx, keybuf
        call itoa
        pushp [bp-2]
        pushp keybuf
        push 0
        push 0
        pushp ini
        api KERNEL, WritePrivateProfileString
.r:     mov sp, bp
        pop bp
        pop di
        pop si
        ret

; ---------------------------------------------------- favourites ---------
; CountItems: BX = section -> AX = number of items
CountItems:
        push si
        push di
        push bx
        mov si, 1
.l:     pop bx
        push bx
        mov ax, si
        mov di, insLine
        mov cx, LINELEN
        call ReadItem
        or ax, ax
        jz .d
        inc si
        cmp si, MAXITEM
        jbe .l
.d:     mov ax, si
        dec ax
        pop bx
        pop di
        pop si
        ret

; WriteItem: BX = section, AX = number, SI = text
WriteItem:
        push bx
        mov bx, keybuf
        call itoa
        pop bx
        pushp bx
        pushp keybuf
        pushp si
        pushp ini
        api KERNEL, WritePrivateProfileString
        ret

; InsertLine: BX = section, AX = position, SI = text.  Later items move down.
InsertLine:
        push si
        push di
        push bp
        mov bp, sp
        sub sp, 4
        mov [bp-2], bx
        mov [bp-4], ax
        call CountItems
        cmp ax, MAXITEM
        jae .r
        mov di, ax
.l:     cmp di, [bp-4]
        jl .w
        push si
        mov bx, [bp-2]
        mov ax, di
        push di
        mov di, insLine
        mov cx, LINELEN
        call ReadItem
        pop di
        mov bx, [bp-2]
        mov ax, di
        inc ax
        mov si, insLine
        call WriteItem
        pop si
        dec di
        jmp .l
.w:     mov bx, [bp-2]
        mov ax, [bp-4]
        call WriteItem
.r:     mov sp, bp
        pop bp
        pop di
        pop si
        ret

; Migrate: menus made by DeskPop 1.0 get Favourites and Groups
Migrate:
        push si
        mov bx, sz_Menu
        mov ax, 1
        mov si, mg_fav
        call InsertLine
        mov bx, sz_Menu
        mov ax, 2
        mov si, mg_grp
        call InsertLine
        mov bx, sz_Menu
        mov ax, 3
        mov si, sz_dash
        call InsertLine
        mov bx, sz_Desktop
        mov ax, 1
        mov si, mg_inc
        call InsertLine
        mov bx, sz_Desktop
        mov ax, 2
        mov si, sz_dash
        call InsertLine
        mov bx, sz_Favourites
        call CountItems
        or ax, ax
        jnz .v
        mov bx, sz_Favourites
        mov ax, 1
        mov si, fv_add
        call WriteItem
        mov bx, sz_Favourites
        mov ax, 2
        mov si, fv_org
        call WriteItem
.v:     pushp sz_Settings
        pushp sz_Version
        pushp sz_two
        pushp ini
        api KERNEL, WritePrivateProfileString
        pop si
        ret

; FindCmd: BX = section, SI = command -> AX = number of the item that
; runs it, 0 if none
FindCmd:
        push si
        push di
        push bp
        mov bp, sp
        sub sp, 2
        mov [bp-2], bx
        mov di, 1
.l:     mov bx, [bp-2]
        mov ax, di
        push di
        mov di, insLine
        mov cx, LINELEN
        call ReadItem
        pop di
        or ax, ax
        jz .no
        push si
        mov si, insLine
        call split
        pop si
        or bx, bx
        jz .n
        cmp byte [bx], ','
        jne .n
        push si
        lea ax, [bx+1]
        mov si, ax
        call trim
        mov ax, si
        pop si
        pushp ax
        pushp si
        api USER, lstrcmpi
        or ax, ax
        jz .yes
.n:     inc di
        cmp di, MAXITEM
        jbe .l
.no:    xor ax, ax
        jmp .r
.yes:   mov ax, di
.r:     mov sp, bp
        pop bp
        pop di
        pop si
        ret

; Migrate3: menus from before Bar Size get it, under Edit Menus
Migrate3:
        push si
        mov bx, sz_Menu
        mov si, sz_edit
        call FindCmd
        or ax, ax
        jnz .at
        mov bx, sz_Menu
        call CountItems
.at:    inc ax
        mov bx, sz_Menu
        mov si, mg_size
        call InsertLine
        pushp sz_Settings
        pushp sz_Version
        pushp sz_three
        pushp ini
        api KERNEL, WritePrivateProfileString
        pop si
        ret

; InsertFav: SI = "Title,command" -> added to Favourites, above the
; "Add to Favourites..." item (with a separator between)
InsertFav:
        push si
        push di
        mov di, 1
.f:     mov bx, sz_Favourites
        mov ax, di
        push di
        mov di, insLine
        mov cx, LINELEN
        call ReadItem
        pop di
        or ax, ax
        jz .append
        push si
        mov si, insLine
        call split
        pop si
        or bx, bx
        jz .nx
        cmp byte [bx], ','
        jne .nx
        push si
        lea si, [bx+1]
        call trim
        pushp si
        pushp sz_addfavcmd
        api USER, lstrcmpi
        pop si
        or ax, ax
        jz .found
.nx:    inc di
        cmp di, MAXITEM
        jbe .f
        jmp .r
.append:
        mov bx, sz_Favourites
        mov ax, di
        call WriteItem
        jmp .r
.found: cmp di, 1
        je .sep
        mov bx, sz_Favourites
        mov ax, di
        dec ax
        push di
        mov di, insLine
        mov cx, LINELEN
        call ReadItem
        pop di
        cmp word [insLine], '-'
        jne .sep
        dec di
        jmp .ins
.sep:   push si
        mov bx, sz_Favourites
        mov ax, di
        mov si, sz_dash
        call InsertLine
        pop si
.ins:   mov bx, sz_Favourites
        mov ax, di
        call InsertLine
.r:     pop di
        pop si
        ret

; AddFav: [edT] = title, [edC] = command -> new favourite
AddFav:
        push si
        mov bx, [edT]
.s:     mov al, [bx]
        or al, al
        jz .sd
        cmp al, ','
        je .sp
        cmp al, '>'
        je .sp
        cmp al, '*'
        jne .sn
.sp:    mov byte [bx], ' '
.sn:    inc bx
        jmp .s
.sd:    pushp [edC]
        pushp [edT]
        pushp fmt_cmd
        pushp favLine
        api USER, _wsprintf
        add sp, 16
        mov si, favLine
        call InsertFav
        pop si
        ret

; FavFromWindow: AX = window -> its program becomes a favourite
FavFromWindow:
        push si
        push di
        mov si, ax
        push si
        api USER, IsWindow
        or ax, ax
        jz .bad
        push si
        push GWW_HINSTANCE
        api USER, GetWindowWord
        push ax
        pushp edCmd
        push 88
        api KERNEL, GetModuleFileName
        cmp ax, 4
        jb .bad
        mov bx, edCmd                   ; a DOS window (WINOA386.MOD)
        add bx, ax
        cmp word [bx-4], '.M'
        jne .ok
        cmp word [bx-2], 'OD'
        je .bad
.ok:    push si
        pushp edTitle
        push 48
        api USER, GetWindowText
        mov bx, edTitle                 ; "Notepad - README.TXT" -> "Notepad"
.c:     mov al, [bx]
        or al, al
        jz .cd
        cmp word [bx], ' -'
        jne .cn
        cmp byte [bx+2], ' '
        jne .cn
        mov byte [bx], 0
        jmp .cd
.cn:    inc bx
        jmp .c
.cd:    mov si, edTitle
        call trim
        mov [edT], si
        cmp byte [si], 0
        jne .t
        mov bx, edCmd                   ; no title: use the file name
        mov si, bx
.b:     mov al, [bx]
        inc bx
        or al, al
        jz .bd
        cmp al, '\'
        jne .b
        mov si, bx
        jmp .b
.bd:    mov [edT], si
.t:     mov word [edC], edCmd
        call AddFav
        jmp .r
.bad:   push 0
        api USER, MessageBeep
.r:     pop di
        pop si
        ret

; RunItem: AX = menu id
RunItem:
        push si
        push di
        sub ax, IDBASE
        mov bx, ax
        shr bx, 7
        and ax, 127
        cmp bx, [secN]
        jae .r
        imul bx, bx, SECLEN
        add bx, secs
        mov di, line
        mov cx, LINELEN
        call ReadItem
        or ax, ax
        jz .r
        mov si, line
        call split
        or bx, bx
        jz .r
        cmp byte [bx], ','
        jne .r
        lea si, [bx+1]
        call Execute
.r:     pop di
        pop si
        ret

; OnCommand: AX = wParam, DX:CX = lParam
OnCommand:
        mov bx, [mirror]
        or bx, bx
        jz .own
        push bx
        push WM_COMMAND
        push ax
        push dx
        push cx
        api USER, PostMessage
        ret
.own:   cmp ax, WMBASE
        jb .r
        cmp ax, WMBASE+8
        jae .o2
        jmp WinCommand
.o2:    cmp ax, GRPBASE
        jb .o3
        cmp ax, GRPBASE+MAXGRP*128
        jae .o4
        jmp RunGroupItem
.o4:    cmp ax, IMBASE
        jb .r
        cmp ax, IMBASE+256
        jae .r
        jmp ItemCommand
.o3:    cmp ax, IDBASE
        jb .r
        cmp ax, IDBASE+MAXSEC*128
        jae .r
        call RunItem
.r:     ret

; WaitButtons: let go of the mouse first, so the menu then stays open
; until something is chosen or the user clicks elsewhere
WaitButtons:
.l:     push 1                          ; VK_LBUTTON
        api USER, GetAsyncKeyState
        test ah, 80h
        jnz .w
        push 2                          ; VK_RBUTTON
        api USER, GetAsyncKeyState
        test ah, 80h
        jnz .w
        push 4                          ; VK_MBUTTON
        api USER, GetAsyncKeyState
        test ah, 80h
        jz .f
.w:     api KERNEL, Yield
        jmp .l
.f:     pushp msg2                      ; drop the button-up messages
        push word [hwndBar]
        push WM_MOUSEFIRST
        push WM_MOUSELAST
        push PM_REMOVE
        api USER, PeekMessage
        or ax, ax
        jnz .f
        ret

; AddItem: SI = menu, AX = id, DX = flags, BX = text
AddItem:
        push si
        push dx
        push ax
        pushp bx
        api USER, AppendMenu
        ret

; WinMenu: AX = window, ts_x / ts_y = where.  Right-click on a title bar.
WinMenu:
        push si
        push di
        mov [winTarget], ax
        push ax
        api USER, IsWindow
        or ax, ax
        jz .r
        push word [winTarget]
        push GWL_STYLE
        api USER, GetWindowLong
        mov [winStyle], dx
        api USER, CreatePopupMenu
        or ax, ax
        jz .r
        mov si, ax
        xor di, di
.d:     mov dx, MF_STRING
        cmp di, [curDesk]
        jne .d2
        mov dx, MF_STRING|MF_CHECKED|MF_GRAYED
.d2:    mov bx, di
        shl bx, 1
        mov bx, [mvNames+bx]
        mov ax, WMBASE
        add ax, di
        call AddItem
        inc di
        cmp di, 3
        jb .d
        push si
        push MF_SEPARATOR
        push 0
        push 0
        push 0
        api USER, AppendMenu
        push word [winTarget]           ; Restore: only if min- or maximised
        api USER, IsIconic
        mov di, ax
        push word [winTarget]
        api USER, IsZoomed
        or ax, di
        mov dx, MF_STRING
        jnz .rs
        mov dx, MF_STRING|MF_GRAYED
.rs:    mov ax, WMBASE+5
        mov bx, sz_restore
        call AddItem
        mov dx, MF_STRING               ; Minimise
        or di, di
        jnz .mn0
        test word [winStyle], WS_MINIMIZEBOX_HI
        jnz .mn
.mn0:   mov dx, MF_STRING|MF_GRAYED
.mn:    mov ax, WMBASE+3
        mov bx, sz_minimize
        call AddItem
        push word [winTarget]           ; Maximise
        api USER, IsZoomed
        mov dx, MF_STRING|MF_GRAYED
        or ax, ax
        jnz .mx
        test word [winStyle], WS_MAXIMIZEBOX_HI
        jz .mx
        mov dx, MF_STRING
.mx:    mov ax, WMBASE+4
        mov bx, sz_maximize
        call AddItem
        push si
        push MF_SEPARATOR
        push 0
        push 0
        push 0
        api USER, AppendMenu
        mov dx, MF_STRING
        mov ax, WMBASE+7
        mov bx, sz_addtofav
        call AddItem
        push si
        push MF_SEPARATOR
        push 0
        push 0
        push 0
        api USER, AppendMenu
        mov dx, MF_STRING
        mov ax, WMBASE+6
        mov bx, sz_close
        call AddItem
        call WaitButtons
        push si
        push TPM_LEFTALIGN|TPM_RIGHTBUTTON
        push word [ts_x]
        push word [ts_y]
        push 0
        push word [hwndBar]
        push 0
        push 0
        api USER, TrackPopupMenu
        push si
        api USER, DestroyMenu
        call PeekPending
.r:     pop di
        pop si
        ret

; WinCommand: AX = id from the title-bar menu
WinCommand:
        sub ax, WMBASE
        cmp ax, 3
        jae .sc
        mov dx, ax
        mov ax, [winTarget]
        jmp MoveToDesk
.sc:    cmp ax, 7
        jne .sc2
        mov ax, [winTarget]
        jmp FavFromWindow
.sc2:   sub ax, 3
        mov bx, ax
        shl bx, 1
        push word [winTarget]
        push WM_SYSCOMMAND
        push word [scCodes+bx]
        push 0
        push 0
        api USER, PostMessage
        ret

; DeskAdd: AX = window, DX = desktop -> put it first in that desktop's
; list.  AX = 0 if the list is full.
DeskAdd:
        push si
        push di
        mov si, ax
        mov di, dx
        shl di, 1
        mov cx, [deskN+di]
        cmp cx, MAXWIN
        jae .full
        mov bx, di
        shl bx, 6                       ; desktop * 128 bytes
        mov di, cx                      ; shift the list down by one
.sh:    or di, di
        jz .put
        push bx
        add bx, di
        add bx, di
        mov ax, [desk+bx-2]
        mov [desk+bx], ax
        mov ax, [deskInst+bx-2]
        mov [deskInst+bx], ax
        pop bx
        dec di
        jmp .sh
.put:   mov [desk+bx], si
        push bx
        push si
        push GWW_HINSTANCE
        api USER, GetWindowWord
        pop bx
        mov [deskInst+bx], ax
        shr bx, 6
        inc word [deskN+bx]
        mov ax, 1
        jmp .r
.full:  xor ax, ax
.r:     pop di
        pop si
        ret

; MoveToDesk: AX = window, DX = desktop 0..2.  Hides it (and its owned
; windows, e.g. its dialogs) and puts it on that desktop.
MoveToDesk:
        cmp dx, [curDesk]
        je .q
        cmp dx, 2
        ja .q
        push si
        push di
        mov si, ax
        mov di, dx
        push si
        api USER, IsWindow
        or ax, ax
        jz .r
        mov ax, si
        mov dx, di
        call DeskAdd
        or ax, ax
        jz .r
        push si
        push SW_HIDE
        api USER, ShowWindow
        mov [winTarget], si
        api USER, GetDesktopWindow      ; its owned windows go with it
        push ax
        push GW_CHILD
        api USER, GetWindow
        mov si, ax
.o:     or si, si
        jz .act
        push si
        api USER, IsWindowVisible
        or ax, ax
        jz .on
        push si
        push GW_OWNER
        api USER, GetWindow
        cmp ax, [winTarget]
        jne .on
        mov ax, si
        mov dx, di
        call DeskAdd
        or ax, ax
        jz .on
        push si
        push SW_HIDE
        api USER, ShowWindow
.on:    push si
        push GW_HWNDNEXT
        api USER, GetWindow
        mov si, ax
        jmp .o
.act:   api USER, GetDesktopWindow      ; activate the next window here
        push ax
        push GW_CHILD
        api USER, GetWindow
        mov si, ax
.a:     or si, si
        jz .done
        mov ax, si
        call Skip
        or ax, ax
        jz .found
        push si
        push GW_HWNDNEXT
        api USER, GetWindow
        mov si, ax
        jmp .a
.found: push si
        api USER, SetActiveWindow
.done:  mov word [app], 0
        call UpdateApp
.r:     pop di
        pop si
.q:     ret

PeekPending:
.l:     pushp msg2
        push word [hwndBar]
        push WM_COMMAND
        push WM_COMMAND
        push PM_REMOVE
        api USER, PeekMessage
        or ax, ax
        jz .r
        mov ax, [msg2+MSG_WPARAM]
        mov cx, [msg2+MSG_LPARAM]
        mov dx, [msg2+MSG_LPARAM+2]
        call OnCommand
        jmp .l
.r:     ret

; AfterTrack: AX = bar item whose menu just closed.  If it closed because
; the mouse was pressed on that same title, remember it: that click must
; only close the menu, not open it again.
AfterTrack:
        mov word [swallow], -1
        or ax, ax
        js .r
        push ax
        push 1                          ; VK_LBUTTON
        api USER, GetAsyncKeyState
        pop bx
        test ah, 80h
        jz .r
        push bx
        pushp ptbuf
        api USER, GetCursorPos
        pop bx
        push bx
        shl bx, 3
        add bx, rc
        pushp bx
        push word [ptbuf+2]
        push word [ptbuf]
        api USER, PtInRect
        pop bx
        or ax, ax
        jz .r
        mov [swallow], bx
        api USER, GetTickCount
        mov [swTime], ax
.r:     ret

; SetHot: AX = item to highlight (-1 none)
SetHot:
        cmp ax, [hot]
        je .r
        push ax
        mov bx, [hot]
        or bx, bx
        js .n
        shl bx, 3
        add bx, rc
        push word [hwndBar]
        pushp bx
        push 0
        api USER, InvalidateRect
.n:     pop ax
        mov [hot], ax
        or ax, ax
        js .u
        mov bx, ax
        shl bx, 3
        add bx, rc
        push word [hwndBar]
        pushp bx
        push 0
        api USER, InvalidateRect
.u:     push word [hwndBar]
        api USER, UpdateWindow
.r:     ret

; TrackSection: BX = section; ts_x, ts_y, ts_flags, ts_hot set by caller
TrackSection:
        push si
        mov word [secN], 0
        xor ax, ax
        call BuildMenu
        or ax, ax
        jnz .ok
        push 0
        api USER, MessageBeep
        pop si
        ret
.ok:    mov si, ax
        mov ax, [ts_hot]
        call SetHot
        call WaitButtons
        mov word [selId], 0
        mov word [rcId], 0
        call HookOn                     ; watch for right-clicks on items
        push si
        push word [ts_flags]
        push word [ts_x]
        push word [ts_y]
        push 0
        push word [hwndBar]
        push 0
        push 0
        api USER, TrackPopupMenu
        call HookOff
        mov ax, [ts_hot]
        call AfterTrack
        push si
        api USER, DestroyMenu
        mov ax, -1
        call SetHot
        call PeekPending
        mov ax, [rcId]                  ; an item was right-clicked
        or ax, ax
        jz .n
        call ItemMenu
.n:     mov word [secN], 0
        pop si
        ret

; HookOn / HookOff: while a DeskPop menu is open, a message filter hook
; sees the mouse messages of the menu, so a right-click can be caught
HookOn:
        mov ax, [lpHook]
        or ax, [lpHook+2]
        jz .r
        api KERNEL, GetCurrentTask
        push WH_MSGFILTER
        push word [lpHook+2]
        push word [lpHook]
        push word [hInst]
        push ax
        api USER, SetWindowsHookEx
        mov [hook], ax
        mov [hook+2], dx
.r:     ret

HookOff:
        mov ax, [hook]
        or ax, [hook+2]
        jz .r
        push word [hook+2]
        push word [hook]
        api USER, UnhookWindowsHookEx
        mov word [hook], 0
        mov word [hook+2], 0
.r:     ret

; TrackSel: AX = item id, DX = flags from WM_MENUSELECT -> selId
TrackSel:
        mov word [selId], 0
        test dx, MF_POPUP|MF_SEPARATOR
        jnz .r
        cmp ax, IDBASE
        jb .r
        cmp ax, IDBASE+MAXSEC*128
        jae .r
        mov [selId], ax
.r:     ret

; AddSep: SI = menu -> a separator at the end
AddSep:
        push si
        push MF_SEPARATOR
        push 0
        push 0
        push 0
        api USER, AppendMenu
        ret

; AddSub: SI = menu, AX = submenu (0 = none: greyed), BX = text
AddSub:
        or ax, ax
        jz .g
        push si
        push MF_POPUP
        push ax
        pushp bx
        api USER, AppendMenu
        ret
.g:     push si
        push MF_STRING|MF_GRAYED
        push 0
        pushp bx
        api USER, AppendMenu
        ret

; BuildTargets: AX = first id -> AX = pop-up listing the groups in
; [Groups] (the item's own group greyed), 0 if there are none
BuildTargets:
        push si
        push di
        push bp
        mov bp, sp
        sub sp, 6                       ; base @-2, menu @-4, k @-6
        mov [bp-2], ax
        api USER, CreatePopupMenu
        or ax, ax
        jz .r0
        mov [bp-4], ax
        mov word [bp-6], 1
        xor di, di
.l:     cmp word [bp-6], MAXITEM
        jg .d
        mov bx, sz_GroupsSec
        mov ax, [bp-6]
        push di
        mov di, insLine
        mov cx, LINELEN
        call ReadItem
        pop di
        or ax, ax
        jz .d
        mov si, insLine
        call split
        or bx, bx
        jz .n
        cmp byte [bx], '>'
        jne .n
        mov byte [bx], 0
        lea si, [bx+1]
        call trim
        pushp si
        pushp imSec
        api USER, lstrcmpi
        mov dx, MF_STRING
        or ax, ax
        jnz .e
        mov dx, MF_STRING|MF_GRAYED
.e:     mov ax, [bp-2]
        add ax, [bp-6]
        push word [bp-4]
        push dx
        push ax
        pushp insLine
        api USER, AppendMenu
        inc di
.n:     inc word [bp-6]
        jmp .l
.d:     or di, di
        jnz .ok
        push word [bp-4]
        api USER, DestroyMenu
.r0:    xor ax, ax
        jmp .r
.ok:    mov ax, [bp-4]
.r:     mov sp, bp
        pop bp
        pop di
        pop si
        ret

; ItemMenu: AX = id of a right-clicked menu item -> Run, Add to Favourites,
; Copy to, Move to, Delete
ItemMenu:
        push si
        push di
        sub ax, IDBASE
        mov di, ax
        and di, 127
        mov cl, 7
        shr ax, cl
        cmp ax, [secN]
        jae .r
        mov [imItem], di
        imul si, ax, SECLEN
        add si, secs
        mov di, imSec
        mov cx, SECLEN
        call strcpyn
        mov bx, imSec
        mov ax, [imItem]
        mov di, imLine
        mov cx, LINELEN
        call ReadItem
        or ax, ax
        jz .r
        api USER, CreatePopupMenu
        or ax, ax
        jz .r
        mov si, ax
        mov dx, MF_STRING
        mov ax, IMBASE
        mov bx, sz_run
        call AddItem
        pushp imSec
        pushp sz_Favourites
        api USER, lstrcmpi
        mov dx, MF_STRING
        or ax, ax
        jnz .f
        mov dx, MF_STRING|MF_GRAYED     ; already a favourite
.f:     mov ax, IMBASE+1
        mov bx, sz_addtofav
        call AddItem
        call AddSep
        mov ax, IMBASE+16
        call BuildTargets
        mov bx, sz_copyto
        call AddSub
        mov ax, IMBASE+128
        call BuildTargets
        mov bx, sz_moveto
        call AddSub
        call AddSep
        mov dx, MF_STRING
        mov ax, IMBASE+2
        mov bx, sz_delete
        call AddItem
        call WaitButtons
        pushp ptbuf
        api USER, GetCursorPos
        push si
        push TPM_LEFTALIGN|TPM_RIGHTBUTTON
        push word [ptbuf]
        push word [ptbuf+2]
        push 0
        push word [hwndBar]
        push 0
        push 0
        api USER, TrackPopupMenu
        push si
        api USER, DestroyMenu
        call PeekPending
.r:     pop di
        pop si
        ret

; GetTarget: AX = item number in [Groups] -> tgtSec = that group's
; section, AX = 1 (0 if it is not a group)
GetTarget:
        push si
        push di
        mov bx, sz_GroupsSec
        mov di, insLine
        mov cx, LINELEN
        call ReadItem
        or ax, ax
        jz .no
        mov si, insLine
        call split
        or bx, bx
        jz .no
        cmp byte [bx], '>'
        jne .no
        lea si, [bx+1]
        call trim
        cmp byte [si], 0
        je .no
        mov di, tgtSec
        mov cx, 56
        call strcpyn
        mov ax, 1
        jmp .r
.no:    xor ax, ax
.r:     pop di
        pop si
        ret

; CopyToTarget: the right-clicked line goes to the end of tgtSec
CopyToTarget:
        push si
        mov bx, tgtSec
        call CountItems
        cmp ax, MAXITEM
        jae .r
        inc ax
        mov bx, tgtSec
        mov si, imLine
        call WriteItem
.r:     pop si
        ret

; ItemCommand: AX = id chosen in the item menu
ItemCommand:
        push si
        push di
        sub ax, IMBASE
        mov di, ax
        push di
        mov si, imLine
        mov di, edTmp
        mov cx, LINELEN
        call strcpyn
        pop di
        mov si, edTmp
        call split                      ; BX = the ',' or '>' (or 0)
        cmp di, 0
        jne .c1
        or bx, bx                       ; Run
        jz .r
        cmp byte [bx], ','
        jne .r
        lea si, [bx+1]
        call Execute
        jmp .r
.c1:    cmp di, 1
        jne .c2
        or bx, bx                       ; Add to Favourites
        jz .r
        cmp byte [bx], ','
        jne .r
        mov byte [bx], 0
        lea si, [bx+1]
        call trim
        mov [edC], si
        mov si, edTmp
        call trim
        mov [edT], si
        call AddFav
        jmp .r
.c2:    cmp di, 2
        jne .c3
        or bx, bx                       ; Delete, after asking
        jz .dq
        mov byte [bx], 0
.dq:    pushp edTmp
        pushp fmt_delask
        pushp favLine
        api USER, _wsprintf
        add sp, 12
        push word [hwndBar]
        pushp favLine
        pushp sz_class
        push MB_YESNO|MB_ICONQUESTION
        api USER, MessageBox
        cmp ax, IDYES
        jne .r
        mov bx, imSec
        mov ax, [imItem]
        call DeleteLine
        jmp .r
.c3:    cmp di, 16
        jb .r
        cmp di, 128
        jae .mv
        mov ax, di                      ; Copy to
        sub ax, 16
        call GetTarget
        or ax, ax
        jz .r
        call CopyToTarget
        jmp .r
.mv:    mov ax, di                      ; Move to
        sub ax, 128
        call GetTarget
        or ax, ax
        jz .r
        call CopyToTarget
        mov bx, imSec
        mov ax, [imItem]
        call DeleteLine
.r:     pop di
        pop si
        ret

; TrackMirror: AX = title index -> drop down that menu of the program
TrackMirror:
        push si
        push di
        mov di, ax
        mov si, [app]
        or si, si
        jz .r
        push si
        api USER, IsWindow
        or ax, ax
        jz .r
        mov bx, di
        shl bx, 1
        mov ax, [tpos+bx]
        mov [mirrorPos], ax
        push word [tmenu]
        push ax
        api USER, GetSubMenu
        or ax, ax
        jnz .popup
        push word [tmenu]               ; a plain command on the menu bar
        push word [mirrorPos]
        api USER, GetMenuItemID
        push si
        push WM_COMMAND
        push ax
        push 0
        push 0
        api USER, PostMessage
        jmp .r
.popup: mov [mirrorSub], ax
        mov [mirror], si
        push si
        push WM_INITMENU
        push word [tmenu]
        push 0
        push 0
        api USER, SendMessage
        mov ax, di
        inc ax
        call SetHot
        call WaitButtons
        mov bx, di
        inc bx
        shl bx, 3
        push word [mirrorSub]
        push TPM_LEFTALIGN
        push word [rc+bx]
        push word [barH]
        push 0
        push word [hwndBar]
        push 0
        push 0
        api USER, TrackPopupMenu
        mov ax, di
        inc ax
        call AfterTrack
        push si                         ; tell it the menu closed
        push WM_MENUSELECT
        push 0
        push 0
        push 0FFFFh
        api USER, SendMessage
        mov ax, -1
        call SetHot
        call PeekPending
        mov word [mirror], 0
        mov word [mirrorSub], 0
.r:     pop di
        pop si
        ret

; --------------------------------------------------------- the bar -------
; ClockText: BX = buffer -> "HH:MM" (or "DD/MM" while showing the date)
ClockText:
        push di
        mov di, bx
        cmp word [dateTicks], 0
        je .time
        mov ah, 2Ah
        int 21h                         ; DL = day, DH = month
        mov al, dl
        call put2
        mov byte [di], '/'
        inc di
        mov al, dh
        call put2
        jmp .z
.time:  mov ah, 2Ch
        int 21h                         ; CH = hour, CL = minute
        mov al, ch
        call put2
        mov byte [di], ':'
        inc di
        mov al, cl
        call put2
.z:     mov byte [di], 0
        pop di
        ret
put2:   aam
        add ax, 3030h
        mov [di], ah
        mov [di+1], al
        add di, 2
        ret

; SetRight: SI = item, AX = width, DI = right edge -> rect, DI -= width
SetRight:
        mov bx, si
        shl bx, 3
        add bx, rc
        pushp bx
        mov cx, di
        sub cx, ax
        push cx
        push 0
        push di
        mov cx, [barH]
        dec cx
        push cx
        sub di, ax
        api USER, SetRect
        ret

Layout:
        push si
        push di
        push bp
        mov bp, sp
        sub sp, 4                       ; hdc @-2, pad @-4
        push 0
        api USER, GetDC
        mov [bp-2], ax
        push SYSTEM_FONT
        api GDI, GetStockObject
        push word [bp-2]
        push ax
        api GDI, SelectObject
        push word [bp-2]
        pushp tm
        api GDI, GetTextMetrics
        push SM_CXSCREEN
        api USER, GetSystemMetrics
        mov [cx_], ax
        mov bx, [barWset]               ; BarWidth= (0 = whole screen)
        cmp bx, MINW
        jb .wa
        cmp bx, ax
        jae .wa
        mov [cx_], bx
.wa:    mov ax, [tm+TM_HEIGHT]
        add ax, 8
        mov bx, [barHset]               ; BarHeight= (0 = fit the text)
        cmp bx, MINH
        jb .ha
        cmp bx, MAXH
        ja .ha
        mov ax, bx
.ha:    mov [barH], ax
        mov bx, ax                      ; desk buttons: 1.5 x bar height
        shl ax, 1
        add ax, bx
        shr ax, 1
        mov [w15], ax
        mov ax, [tm+TM_AVECHARWIDTH]
        mov bx, ax
        shl ax, 1
        add ax, bx
        shr ax, 1
        mov [bp-4], ax                  ; padding
        mov [pad], ax
        shl ax, 1
        mov [pad2], ax
        pushp sz_Menu                   ; "Menu" at the far left
        api KERNEL, lstrlen
        push word [bp-2]
        pushp sz_Menu
        push ax
        api GDI, GetTextExtent
        add ax, [pad2]
        pushp rc+8*B_MENU
        push 0
        push 0
        push ax
        mov cx, [barH]
        dec cx
        push cx
        api USER, SetRect
        mov di, [cx_]
        mov si, B_SHOW
        mov ax, [w15]
        call SetRight
        push word [bp-2]
        pushp sz_0000
        push 5
        api GDI, GetTextExtent
        mov cx, [bp-4]
        shl cx, 1
        add ax, cx
        mov si, B_CLOCK
        call SetRight
        mov si, B_D3
.dl:    mov ax, [w15]
        call SetRight
        dec si
        cmp si, B_D1
        jae .dl
        push 0
        push word [bp-2]
        api USER, ReleaseDC
        mov sp, bp
        pop bp
        pop di
        pop si
        ret

; Bevel: CX = hdc, BX = rect, AX = top-left pen, DX = bottom-right pen
Bevel:
        push si
        push di
        mov si, cx
        mov di, dx
        mov cx, [bx]
        mov [bvl], cx
        mov cx, [bx+2]
        mov [bvt], cx
        mov cx, [bx+4]
        dec cx
        mov [bvr], cx
        mov cx, [bx+6]
        dec cx
        mov [bvb], cx
        push si
        push ax
        api GDI, SelectObject
        push si
        push word [bvl]
        push word [bvb]
        api GDI, MoveTo
        push si
        push word [bvl]
        push word [bvt]
        api GDI, LineTo
        push si
        push word [bvr]
        push word [bvt]
        api GDI, LineTo
        push si
        push di
        api GDI, SelectObject
        push si
        push word [bvr]
        push word [bvb]
        api GDI, LineTo
        push si
        push word [bvl]
        push word [bvb]
        api GDI, LineTo
        pop di
        pop si
        ret

; vertical separator line at x = DI (hdc at [bp-34])
%macro VLINE 0
        push word [bp-34]
        push di
        push 0
        api GDI, MoveTo
        push word [bp-34]
        push di
        mov ax, [barH]
        dec ax
        push ax
        api GDI, LineTo
%endmacro

; Paint: AX = hwnd
Paint:
        push si
        push di
        push bp
        mov bp, sp
        sub sp, 64
        ; ps @-32, hdc @-34, hbBg @-36, hbHi @-38, hbFace @-40,
        ; hpShadow @-42, hpWhite @-44, s[8] @-52, r @-60, hwnd @-64
        mov [bp-64], ax
        push ax
        lea bx, [bp-32]
        pushp bx
        api USER, BeginPaint
        mov [bp-34], ax
        push SYSTEM_FONT
        api GDI, GetStockObject
        push word [bp-34]
        push ax
        api GDI, SelectObject
        push word [bp-34]
        push TRANSPARENT
        api GDI, SetBkMode
        push COLOR_MENU
        api USER, GetSysColor
        push dx
        push ax
        api GDI, CreateSolidBrush
        mov [bp-36], ax
        push COLOR_HIGHLIGHT
        api USER, GetSysColor
        push dx
        push ax
        api GDI, CreateSolidBrush
        mov [bp-38], ax
        push COLOR_BTNFACE
        api USER, GetSysColor
        push dx
        push ax
        api GDI, CreateSolidBrush
        mov [bp-40], ax
        push COLOR_BTNSHADOW
        api USER, GetSysColor
        mov bx, ax
        mov cx, dx
        push PS_SOLID
        push 1
        push cx
        push bx
        api GDI, CreatePen
        mov [bp-42], ax
        push WHITE_PEN
        api GDI, GetStockObject
        mov [bp-44], ax

        lea bx, [bp-60]                 ; background
        pushp bx
        push 0
        push 0
        push word [cx_]
        mov ax, [barH]
        dec ax
        push ax
        api USER, SetRect
        push word [bp-34]
        lea bx, [bp-60]
        pushp bx
        push word [bp-36]
        api USER, FillRect
        push BLACK_PEN
        api GDI, GetStockObject
        push word [bp-34]
        push ax
        api GDI, SelectObject
        mov si, [barH]
        dec si
        push word [bp-34]
        push 0
        push si
        api GDI, MoveTo
        push word [bp-34]
        push word [cx_]
        push si
        api GDI, LineTo

        xor si, si                      ; items 0 .. B_CLOCK
.il:    cmp si, B_CLOCK
        ja .show
        cmp si, B_T0
        jb .vis
        cmp si, B_T0+MAXT
        jae .vis
        mov ax, si
        dec ax
        cmp ax, [tshown]
        jae .inx
.vis:   xor di, di
        cmp si, [hot]
        jne .h2
        inc di
.h2:    cmp si, B_D1
        jb .h3
        cmp si, B_D3
        ja .h3
        mov ax, si
        sub ax, B_D1
        cmp ax, [curDesk]
        jne .h3
        mov di, 1
.h3:    or di, di
        jz .col
        push word [bp-34]
        mov bx, si
        shl bx, 3
        add bx, rc
        pushp bx
        push word [bp-38]
        api USER, FillRect
        push COLOR_HIGHLIGHTTEXT
        jmp .gc
.col:   cmp si, B_T0
        jb .norm
        cmp si, B_T0+MAXT
        jae .norm
        mov cx, si
        dec cx
        mov ax, 1
        shl ax, cl
        test [tenabled], ax
        jnz .norm
        push COLOR_GRAYTEXT
        jmp .gc
.norm:  push COLOR_MENUTEXT
.gc:    api USER, GetSysColor
        push word [bp-34]
        push dx
        push ax
        api GDI, SetTextColor
        cmp si, B_T0
        jae .tt
        mov ax, sz_Menu
        jmp .td
.tt:    cmp si, B_D1
        jae .t2
        mov ax, si
        dec ax
        shl ax, 5
        add ax, ttext
        jmp .td
.t2:    cmp si, B_CLOCK
        je .t3
        mov ax, si
        sub ax, B_D1
        add al, '1'
        mov [bp-52], al
        mov byte [bp-51], 0
        lea ax, [bp-52]
        jmp .td
.t3:    lea bx, [bp-52]
        call ClockText
        lea ax, [bp-52]
.td:    mov bx, si
        shl bx, 3
        mov cx, [rc+bx]
        mov [bp-60], cx
        mov cx, [rc+bx+2]
        mov [bp-58], cx
        mov cx, [rc+bx+4]
        mov [bp-56], cx
        mov cx, [rc+bx+6]
        mov [bp-54], cx
        push word [bp-34]
        pushp ax
        push -1
        lea bx, [bp-60]
        pushp bx
        push DT_CENTER|DT_VCENTER|DT_SINGLELINE
        api USER, DrawText
        cmp si, B_D1
        jb .inx
        mov bx, si
        shl bx, 3
        mov di, [rc+bx]
        VLINE
.inx:   inc si
        jmp .il

.show:  mov di, [rc+8*B_SHOW]           ; show-desktop button
        VLINE
        lea bx, [bp-60]
        pushp bx
        mov ax, di
        inc ax
        push ax
        push 0
        push word [rc+8*B_SHOW+4]
        mov ax, [barH]
        dec ax
        push ax
        api USER, SetRect
        push word [bp-34]
        lea bx, [bp-60]
        pushp bx
        push word [bp-40]
        api USER, FillRect
        lea bx, [bp-60]
        pushp bx
        push -1
        push -1
        api USER, InflateRect
        mov ax, [bp-44]
        mov dx, [bp-42]
        cmp word [minN], 0
        je .bv
        xchg ax, dx                     ; sunken while windows are minimised
.bv:    lea bx, [bp-60]
        mov cx, [bp-34]
        call Bevel

        push BLACK_PEN
        api GDI, GetStockObject
        push word [bp-34]
        push ax
        api GDI, SelectObject
        push word [bp-42]
        api GDI, DeleteObject
        push word [bp-40]
        api GDI, DeleteObject
        push word [bp-38]
        api GDI, DeleteObject
        push word [bp-36]
        api GDI, DeleteObject
        push word [bp-64]
        lea bx, [bp-32]
        pushp bx
        api USER, EndPaint
        mov sp, bp
        pop bp
        pop di
        pop si
        ret

; OnClick: AX = x, DX = y
OnClick:
        push si
        mov [pt_x], ax
        mov [pt_y], dx
        xor si, si
.f:     cmp si, B_COUNT
        jae .r
        mov bx, si
        shl bx, 3
        add bx, rc
        pushp bx
        push word [pt_y]
        push word [pt_x]
        api USER, PtInRect
        or ax, ax
        jnz .hit
        inc si
        jmp .f
.hit:   mov ax, -1                      ; second click on an open menu's
        xchg ax, [swallow]              ; title only closes it
        cmp ax, si
        jne .open
        api USER, GetTickCount
        sub ax, [swTime]
        cmp ax, 1000
        jb .r
.open:  mov bx, si
        shl bx, 3
        mov ax, [rc+bx]
        mov [ts_x], ax
        mov ax, [barH]
        mov [ts_y], ax
        mov word [ts_flags], TPM_LEFTALIGN
        mov [ts_hot], si
        cmp si, B_MENU
        jne .c2
        call LoadSettings
        mov bx, sz_Menu
        call TrackSection
        jmp .r
.c2:    cmp si, B_T0+MAXT
        jae .c3
        mov ax, si
        dec ax                          ; title index
        cmp word [tsrc], 2
        je .r
        cmp word [tsrc], 0
        je .c2b
        call TrackMirror
        jmp .r
.c2b:   mov cx, ax                      ; INI section File/Edit/View/Tools
        mov bx, 1
        shl bx, cl
        test [tenabled], bx
        jz .r
        mov bx, ax
        inc bx
        shl bx, 1
        mov bx, [names+bx]
        call TrackSection
        jmp .r
.c3:    cmp si, B_D3
        ja .c4
        mov ax, si
        sub ax, B_D1
        call SwitchDesk
        jmp .r
.c4:    cmp si, B_CLOCK
        jne .c5
        mov word [dateTicks], 3
        INVRC B_CLOCK
        jmp .r
.c5:    cmp si, B_SHOW
        jne .r
        call ShowDesktop
.r:     pop si
        ret

OnTimer:
        mov ah, 2Ch
        int 21h
        mov al, ch
        mov ah, 60
        mul ah
        add al, cl
        adc ah, 0
        mov bx, ax                      ; minutes since midnight
        cmp word [dateTicks], 0
        je .m
        dec word [dateTicks]
        jnz .m
        mov word [lastMin], -1
.m:     cmp bx, [lastMin]
        je .mn
        mov [lastMin], bx
        INVRC B_CLOCK
.mn:    cmp word [minN], 0
        je .u
        call MinStill
        or ax, ax
        jnz .u
        mov word [minN], 0
        INVRC B_SHOW
.u:     call UpdateApp
        ret

Cleanup:
        push word [hwndBar]
        push TIMER_ID
        api USER, KillTimer
        mov ax, [oldDesk]
        or ax, [oldDesk+2]
        jz .n
        api USER, GetDesktopWindow
        push ax
        push GWL_WNDPROC
        push word [oldDesk+2]
        push word [oldDesk]
        api USER, SetWindowLong
        mov word [oldDesk], 0
        mov word [oldDesk+2], 0
.n:     mov ax, [lpDesk]
        or ax, [lpDesk+2]
        jz .m
        push word [lpDesk+2]
        push word [lpDesk]
        api KERNEL, FreeProcInstance
        mov word [lpDesk], 0
        mov word [lpDesk+2], 0
.m:     call RestoreMenus
        mov ax, [lpApp]
        or ax, [lpApp+2]
        jz .k
        push word [lpApp+2]
        push word [lpApp]
        api KERNEL, FreeProcInstance
        mov word [lpApp], 0
        mov word [lpApp+2], 0
.k:     call RestoreAll
        ret

; ------------------------------------------------------- callbacks -------
BarProc:
        CBENTRY
        mov ax, A_MSG
        cmp ax, WM_PAINT
        jne .1
        mov ax, A_HWND
        call Paint
        jmp .ret0
.1:     cmp ax, WM_MOUSEACTIVATE
        jne .2
        mov ax, MA_NOACTIVATE
        xor dx, dx
        jmp .ret
.2:     cmp ax, WM_LBUTTONDOWN
        jne .3
        push A_HWND
        api USER, IsWindowEnabled
        or ax, ax
        jz .ret0
        mov ax, A_LPLO
        mov dx, A_LPHI
        call OnClick
        jmp .ret0
.3:     cmp ax, WM_DESKMENU
        jne .4
        push A_HWND
        api USER, IsWindowEnabled
        or ax, ax
        jz .ret0
        mov ax, A_LPLO
        mov [ts_x], ax
        mov ax, A_LPHI
        mov [ts_y], ax
        mov word [ts_flags], TPM_LEFTALIGN|TPM_RIGHTBUTTON
        mov word [ts_hot], -1
        mov bx, sz_Desktop
        call TrackSection
        jmp .ret0
.4:     cmp ax, WM_KEYMENU             ; Alt, Alt+letter or F10 in a program
        jne .4b
        push A_HWND
        api USER, IsWindowEnabled
        or ax, ax
        jz .ret0
        call UpdateApp
        cmp word [tsrc], 1
        jne .ret0
        mov ax, A_LPLO
        call FindMnemonic
        or ax, ax
        js .ret0
        push ax
        push word [hwndBar]             ; take the keyboard while it is open
        api USER, SetActiveWindow
        pop ax
        call TrackMirror
        mov ax, [app]
        or ax, ax
        jz .ret0
        push ax
        api USER, SetActiveWindow
        jmp .ret0
.4b:    cmp ax, WM_WINMENU
        jne .4c
        push A_HWND
        api USER, IsWindowEnabled
        or ax, ax
        jz .ret0
        mov ax, A_LPLO
        mov [ts_x], ax
        mov ax, A_LPHI
        mov [ts_y], ax
        mov ax, A_WPARAM
        call WinMenu
        jmp .ret0
.4c:    cmp ax, WM_MOVEDESK
        jne .4d
        mov ax, A_WPARAM
        mov dx, A_LPLO
        call MoveToDesk
        jmp .ret0
.4d:    cmp ax, WM_COMMAND
        jne .5
        mov ax, A_WPARAM
        mov cx, A_LPLO
        mov dx, A_LPHI
        call OnCommand
        jmp .ret0
.5:     cmp ax, WM_INITMENU
        jne .6
        cmp word [mirror], 0
        jne .ret0
        jmp .def
.6:     cmp ax, WM_INITMENUPOPUP
        jne .7
        cmp word [mirror], 0
        je .def
        mov ax, A_WPARAM
        cmp ax, [mirrorSub]
        jne .fwd
        mov ax, [mirrorPos]             ; real position in its menu bar
        mov A_LPLO, ax
        jmp .fwd
.7:     cmp ax, WM_MENUSELECT
        je .m
        cmp ax, WM_MENUCHAR
        je .m
        cmp ax, WM_MEASUREITEM
        je .m
        cmp ax, WM_DRAWITEM
        jne .8
.m:     cmp word [mirror], 0
        jne .fwd
        cmp A_MSG, WM_MENUSELECT        ; our own menu: note the item
        jne .def                        ; under the mouse
        mov ax, A_WPARAM
        mov dx, A_LPLO
        call TrackSel
        jmp .def
.fwd:   push word [mirror]
        push A_MSG
        push A_WPARAM
        push A_LPHI
        push A_LPLO
        api USER, SendMessage
        jmp .ret
.8:     cmp ax, WM_TIMER
        jne .9
        call OnTimer
        jmp .ret0
.9:     cmp ax, WM_QUERYENDSESSION
        jne .10
        call RestoreAll
        mov ax, 1
        xor dx, dx
        jmp .ret
.10:    cmp ax, WM_DESTROY
        jne .def
        call Cleanup
        push 0
        api USER, PostQuitMessage
        jmp .ret0
.def:   push A_HWND
        push A_MSG
        push A_WPARAM
        push A_LPHI
        push A_LPLO
        api USER, DefWindowProc
        jmp .ret
.ret0:  xor ax, ax
        xor dx, dx
.ret:   CBEXIT 10

; Desktop window subclass.  May run on another task's stack: it only
; reads our globals and posts a message.
DeskProc:
        CBENTRY
        mov ax, A_MSG
        cmp ax, WM_RBUTTONUP
        je .r0
        cmp ax, WM_RBUTTONDOWN
        jne .chain
        push word [hwndBar]
        push WM_DESKMENU
        push 0
        push A_LPHI
        push A_LPLO
        api USER, PostMessage
.r0:    xor ax, ax
        xor dx, dx
        jmp .ret
.chain: push word [oldDesk+2]
        push word [oldDesk]
        push A_HWND
        push A_MSG
        push A_WPARAM
        push A_LPHI
        push A_LPLO
        api USER, CallWindowProc
.ret:   CBEXIT 10

; Subclass of a program's main window while we hold its menu bar.
; Runs on that program's stack: globals and registers only.
AppProc:
        CBENTRY
        mov ax, A_HWND
        call FindMgd
        or bx, bx
        jnz .found
        push A_HWND
        push A_MSG
        push A_WPARAM
        push A_LPHI
        push A_LPLO
        api USER, DefWindowProc
        jmp .ret
.found: mov si, bx
        cmp A_MSG, WM_NCRBUTTONUP
        jne .sys
        cmp A_WPARAM, HTCAPTION
        jne .chain
        push word [hwndBar]             ; right-click on the title bar
        push WM_WINMENU
        push A_HWND
        push A_LPHI
        push A_LPLO
        api USER, PostMessage
        jmp .r0
.sys:   cmp A_MSG, WM_SYSCOMMAND
        jne .chain
        mov ax, A_WPARAM
        and ax, 0FFF0h
        cmp ax, SC_DESK1                ; "Move to Desktop n" in its menu
        jb .km
        cmp ax, SC_DESK3
        ja .km
        sub ax, SC_DESK1
        mov cl, 4
        shr ax, cl
        push word [hwndBar]
        push WM_MOVEDESK
        push A_HWND
        push 0
        push ax
        api USER, PostMessage
        jmp .r0
.km:    cmp ax, SC_KEYMENU
        jne .chain
        cmp word [si+2], 0              ; Alt: only if we hold its menu bar
        je .chain
        mov ax, A_LPLO
        xor ah, ah
        cmp al, ' '                     ; Alt+Space: its system menu
        je .chain
        cmp al, '-'                     ; Alt+-: MDI child's system menu
        je .chain
        push word [hwndBar]
        push WM_KEYMENU
        push A_HWND
        push 0
        push ax
        api USER, PostMessage
.r0:    xor ax, ax
        xor dx, dx
        jmp .ret
.chain: push word [si+6]
        push word [si+4]
        push A_HWND
        push A_MSG
        push A_WPARAM
        push A_LPHI
        push A_LPLO
        api USER, CallWindowProc
        cmp A_MSG, WM_NCDESTROY         ; window gone: free its menu
        jne .ret
        push dx
        push ax
        mov ax, [si+2]
        or ax, ax
        jz .nm
        push ax
        api USER, IsMenu
        or ax, ax
        jz .nm
        push word [si+2]
        api USER, DestroyMenu
.nm:    mov word [si], 0
        mov word [si+2], 0
        pop ax
        pop dx
.ret:   CBEXIT 10

; Message filter hook, installed only while a DeskPop menu is open.
; A right-click on a menu item closes the menu and remembers the item;
; TrackSection then shows the item menu.
MsgFilterProc:
        CBENTRY
        cmp word [bp+12], MSGF_MENU     ; code
        jne .next
        cmp word [selId], 0
        je .next
        les bx, [bp+6]                  ; far pointer to the MSG
        mov ax, [es:bx+2]
        cmp ax, WM_RBUTTONDOWN
        je .eat
        cmp ax, WM_RBUTTONUP
        jne .next
        mov ax, [selId]
        mov [rcId], ax
        push word [hwndBar]             ; ends the menu
        push WM_CANCELMODE
        push 0
        push 0
        push 0
        api USER, SendMessage
.eat:   mov ax, 1
        xor dx, dx
        jmp .ret
.next:  push word [hook+2]
        push word [hook]
        push word [bp+12]
        push word [bp+10]
        push word [bp+8]
        push word [bp+6]
        api USER, CallNextHookEx
.ret:   CBEXIT 8

SizeDlgProc:
        CBENTRY
        mov ax, A_HWND
        mov [sizeDlg], ax
        mov ax, A_MSG
        cmp ax, WM_INITDIALOG
        jne .c
        push word [sizeDlg]
        push IDC_BHEIGHT
        push word [barHset]
        push 0
        api USER, SetDlgItemInt
        push word [sizeDlg]
        push IDC_BWIDTH
        push word [barWset]
        push 0
        api USER, SetDlgItemInt
        jmp .true
.c:     cmp ax, WM_COMMAND
        jne .f
        mov ax, A_WPARAM
        cmp ax, IDC_BAUTO
        jne .c1
        push word [sizeDlg]             ; Automatic: both 0
        push IDC_BHEIGHT
        push 0
        push 0
        api USER, SetDlgItemInt
        push word [sizeDlg]
        push IDC_BWIDTH
        push 0
        push 0
        api USER, SetDlgItemInt
        jmp .true
.c1:    cmp ax, IDCANCEL
        jne .c2
        push word [sizeDlg]
        push 0
        api USER, EndDialog
        jmp .true
.c2:    cmp ax, IDOK
        jne .true
        push word [sizeDlg]
        push IDC_BHEIGHT
        push 0
        push 0
        push 0
        api USER, GetDlgItemInt
        mov si, ax
        or ax, ax
        jz .h
        cmp ax, MINH
        jb .badh
        cmp ax, MAXH
        jbe .h
.badh:  mov ax, IDC_BHEIGHT
        jmp .bad
.h:     push word [sizeDlg]
        push IDC_BWIDTH
        push 0
        push 0
        push 0
        api USER, GetDlgItemInt
        mov di, ax
        or ax, ax
        jz .ok
        cmp ax, MINW
        jb .badw
        push SM_CXSCREEN
        api USER, GetSystemMetrics
        cmp di, ax
        jbe .ok
.badw:  mov ax, IDC_BWIDTH
.bad:   push word [sizeDlg]             ; out of range: beep, select it
        push ax
        api USER, GetDlgItem
        push ax
        push ax
        api USER, SetFocus
        pop ax
        push ax
        push EM_SETSEL
        push 0
        push 7FFFh                      ; select it all
        push 0
        api USER, SendMessage
        push 0
        api USER, MessageBeep
        jmp .true
.ok:    mov [barHset], si
        mov [barWset], di
        mov bx, sz_BarHeight
        mov ax, si
        call SaveInt
        mov bx, sz_BarWidth
        mov ax, di
        call SaveInt
        push word [sizeDlg]
        push 1
        api USER, EndDialog
        call ApplySize
.true:  mov ax, 1
        jmp .ret
.f:     xor ax, ax
.ret:   CBEXIT 10

FavDlgProc:
        CBENTRY
        mov ax, A_MSG
        cmp ax, WM_INITDIALOG
        jne .c
        push A_HWND
        push IDC_FTITLE
        push EM_LIMITTEXT
        push 40
        push 0
        push 0
        api USER, SendDlgItemMessage
        push A_HWND
        push IDC_FCMD
        push EM_LIMITTEXT
        push 80
        push 0
        push 0
        api USER, SendDlgItemMessage
        jmp .true
.c:     cmp ax, WM_COMMAND
        jne .f
        mov ax, A_WPARAM
        cmp ax, IDOK
        jne .c2
        push A_HWND
        push IDC_FTITLE
        pushp edTitle
        push 48
        api USER, GetDlgItemText
        push A_HWND
        push IDC_FCMD
        pushp edCmd
        push 88
        api USER, GetDlgItemText
        mov si, edTitle
        call trim
        mov [edT], si
        cmp byte [si], 0
        je .beep
        mov si, edCmd
        call trim
        mov [edC], si
        cmp byte [si], 0
        je .beep
        call AddFav
        push A_HWND
        push 1
        api USER, EndDialog
        jmp .true
.beep:  push 0
        api USER, MessageBeep
        jmp .true
.c2:    cmp ax, IDCANCEL
        jne .c3
        push A_HWND
        push 0
        api USER, EndDialog
        jmp .true
.c3:    cmp ax, IDC_FBROWSE
        jne .true
        mov ax, A_HWND
        mov bx, IDC_FCMD
        call Browse
.true:  mov ax, 1
        jmp .ret
.f:     xor ax, ax
.ret:   CBEXIT 10

RunDlgProc:
        CBENTRY
        mov ax, A_MSG
        cmp ax, WM_INITDIALOG
        jne .c
        push A_HWND
        push IDC_RUNCMD
        push EM_LIMITTEXT
        push LINELEN-1
        push 0
        push 0
        api USER, SendDlgItemMessage
        mov ax, 1
        jmp .ret
.c:     cmp ax, WM_COMMAND
        jne .f
        mov ax, A_WPARAM
        cmp ax, IDOK
        jne .c2
        push A_HWND
        push IDC_RUNCMD
        pushp line
        push LINELEN
        api USER, GetDlgItemText
        push A_HWND
        push 1
        api USER, EndDialog
        mov ax, 1
        jmp .ret
.c2:    cmp ax, IDCANCEL
        jne .c3
        push A_HWND
        push 0
        api USER, EndDialog
        mov ax, 1
        jmp .ret
.c3:    cmp ax, IDC_RUNBROWSE
        jne .f
        mov ax, A_HWND
        mov bx, IDC_RUNCMD
        call Browse
        mov ax, 1
        jmp .ret
.f:     xor ax, ax
.ret:   CBEXIT 10

; ---------------------------------------------------- menu editor --------
; EdHas: SI = section -> AX nonzero if already in the list
EdHas:
        DLGMSG IDC_SECTION, CB_FINDSTRINGEXACT, -1, ds, si
        inc ax
        ret

; EdAddCombo: SI = section name
EdAddCombo:
        cmp byte [si], 0
        je .r
        cmp byte [si], '!'              ; !groups is not an INI section
        je .r
        call EdHas
        or ax, ax
        jnz .r
        DLGMSG IDC_SECTION, CB_ADDSTRING, 0, ds, si
.r:     ret

; SubOf: SI = menu line -> SI = the section it opens or shows (0 if none)
SubOf:
        cmp byte [si], '*'
        jne .s
        inc si
        jmp .t
.s:     call split
        or bx, bx
        jz .no
        cmp byte [bx], '>'
        jne .no
        lea si, [bx+1]
.t:     call trim
        cmp byte [si], 0
        jne .r
.no:    xor si, si
.r:     ret

; EdScan: SI = section, AX = depth.  Adds it and all its submenus.
EdScan:
        push si
        push di
        push bp
        mov bp, sp
        sub sp, LINELEN+4               ; line @-128, depth @-130, i @-132
        mov [bp-130], ax
        call EdAddCombo
        cmp word [bp-130], 4
        jg .r
        mov word [bp-132], 1
.l:     cmp word [bp-132], MAXITEM
        jg .r
        mov bx, si
        mov ax, [bp-132]
        lea di, [bp-128]
        mov cx, LINELEN
        call ReadItem
        or ax, ax
        jz .r
        push si
        lea si, [bp-128]
        call SubOf
        or si, si
        jz .n
        cmp byte [si], '!'
        je .n
        call EdHas
        or ax, ax
        jnz .n
        mov ax, [bp-130]
        inc ax
        call EdScan
.n:     pop si
        inc word [bp-132]
        jmp .l
.r:     mov sp, bp
        pop bp
        pop di
        pop si
        ret

%macro SETTEXT 2
        push word [edDlg]
        push %1
        pushp %2
        api USER, SetDlgItemText
%endmacro

EdLoad:
        push si
        push di
        DLGMSG IDC_ITEMS, LB_RESETCONTENT, 0, 0, 0
        mov si, 1
.l:     cmp si, MAXITEM
        jg .d
        mov bx, edSec
        mov ax, si
        mov di, edLine
        mov cx, LINELEN
        call ReadItem
        or ax, ax
        jz .d
        DLGMSG IDC_ITEMS, LB_ADDSTRING, 0, ds, edLine
        inc si
        jmp .l
.d:     SETTEXT IDC_TITLE, sz_empty
        SETTEXT IDC_CMD, sz_empty
        mov word [edDirty], 0
        pop di
        pop si
        ret

EdSave:
        cmp word [edDirty], 0
        jne .go
        ret
.go:    push si
        push di
        pushp edSec                     ; delete the whole section
        push 0
        push 0
        push 0
        push 0
        pushp ini
        api KERNEL, WritePrivateProfileString
        DLGMSG IDC_ITEMS, LB_GETCOUNT, 0, 0, 0
        mov di, ax
        xor si, si
.l:     cmp si, di
        jge .d
        DLGMSG IDC_ITEMS, LB_GETTEXT, si, ds, edLine
        mov ax, si
        inc ax
        mov bx, keybuf
        call itoa
        pushp edSec
        pushp keybuf
        pushp edLine
        pushp ini
        api KERNEL, WritePrivateProfileString
        push si
        mov si, edLine
        call SubOf
        or si, si
        jz .n
        call EdAddCombo
.n:     pop si
        inc si
        jmp .l
.d:     mov word [edDirty], 0
        pop di
        pop si
        ret

; EdCompose: DI = output line -> AX = 1 ok
EdCompose:
        push si
        push word [edDlg]
        push IDC_TITLE
        pushp edTitle
        push 48
        api USER, GetDlgItemText
        push word [edDlg]
        push IDC_CMD
        pushp edCmd
        push 88
        api USER, GetDlgItemText
        mov si, edTitle
        call trim
        mov [edT], si
        mov si, edCmd
        call trim
        mov [edC], si
        cmp byte [si], '*'              ; *Section: no title needed
        jne .ti
        inc si
        call trim
        cmp byte [si], 0
        je .tb
        pushp si
        pushp fmt_star
        pushp di
        api USER, _wsprintf
        add sp, 12
        mov ax, 1
        pop si
        ret
.tb:    push 0
        api USER, MessageBeep
        xor ax, ax
        pop si
        ret
.ti:    mov si, [edT]
        cmp byte [si], 0
        jne .t1
        push 0
        api USER, MessageBeep
        push word [edDlg]
        push IDC_TITLE
        api USER, GetDlgItem
        push ax
        api USER, SetFocus
        xor ax, ax
        pop si
        ret
.t1:    cmp word [si], '-'
        jne .t2
        mov word [di], '-'
        mov ax, 1
        pop si
        ret
.t2:    mov bx, si                      ; no ',' or '>' in titles
.s:     mov al, [bx]
        or al, al
        jz .sd
        cmp al, ','
        je .sp
        cmp al, '>'
        jne .sn
.sp:    mov byte [bx], ' '
.sn:    inc bx
        jmp .s
.sd:    mov bx, [edC]
        cmp byte [bx], '>'
        jne .cmd
        lea si, [bx+1]
        call trim
        cmp byte [si], 0
        jne .sub
        push 0
        api USER, MessageBeep
        xor ax, ax
        pop si
        ret
.sub:   mov [edC], si
        mov ax, fmt_sub
        jmp .fmt
.cmd:   mov ax, fmt_cmd
.fmt:   pushp [edC]
        pushp [edT]
        pushp ax
        pushp di
        api USER, _wsprintf
        add sp, 16
        mov ax, 1
        pop si
        ret

EdShowSel:
        push si
        DLGMSG IDC_ITEMS, LB_GETCURSEL, 0, 0, 0
        or ax, ax
        js .r
        mov si, ax
        DLGMSG IDC_ITEMS, LB_GETTEXT, si, ds, edLine
        cmp byte [edLine], '*'
        jne .ns
        SETTEXT IDC_TITLE, sz_empty
        SETTEXT IDC_CMD, edLine
        jmp .r
.ns:    mov si, edLine
        call split
        or bx, bx
        jz .whole
        cmp word [edLine], '-'
        je .whole
        mov al, [bx]
        mov [edSep], al
        mov byte [bx], 0
        mov [edSepP], bx
        SETTEXT IDC_TITLE, edLine
        mov bx, [edSepP]
        mov al, [edSep]
        mov [bx], al
        cmp al, '>'
        je .s1
        inc bx
.s1:    SETTEXT IDC_CMD, bx
        jmp .r
.whole: SETTEXT IDC_TITLE, edLine
        SETTEXT IDC_CMD, sz_empty
.r:     pop si
        ret

; EdInsert: SI = line, AX = 1 to replace the selected item, 0 to add after
EdInsert:
        push di
        mov di, ax
        DLGMSG IDC_ITEMS, LB_GETCURSEL, 0, 0, 0
        mov [edSel], ax
        or di, di
        jz .add
        cmp word [edSel], 0
        jl .beep
        DLGMSG IDC_ITEMS, LB_DELETESTRING, word [edSel], 0, 0
        jmp .ins
.add:   DLGMSG IDC_ITEMS, LB_GETCOUNT, 0, 0, 0
        cmp ax, MAXITEM
        jge .beep
        mov ax, [edSel]
        or ax, ax
        js .ins
        inc ax
        mov [edSel], ax
.ins:   DLGMSG IDC_ITEMS, LB_INSERTSTRING, word [edSel], ds, si
        mov [edSel], ax
        DLGMSG IDC_ITEMS, LB_SETCURSEL, word [edSel], 0, 0
        mov word [edDirty], 1
        push si
        mov di, edTmp
        mov cx, LINELEN
        call strcpyn
        mov si, edTmp
        call SubOf
        or si, si
        jz .x
        call EdAddCombo
.x:     pop si
        pop di
        ret
.beep:  push 0
        api USER, MessageBeep
        pop di
        ret

; EdMove: AX = -1 up / +1 down
EdMove:
        push si
        push di
        mov di, ax
        DLGMSG IDC_ITEMS, LB_GETCURSEL, 0, 0, 0
        mov si, ax
        DLGMSG IDC_ITEMS, LB_GETCOUNT, 0, 0, 0
        mov [edN], ax
        or si, si
        js .beep
        mov ax, si
        add ax, di
        js .beep
        cmp ax, [edN]
        jge .beep
        DLGMSG IDC_ITEMS, LB_GETTEXT, si, ds, edLine
        DLGMSG IDC_ITEMS, LB_DELETESTRING, si, 0, 0
        add si, di
        DLGMSG IDC_ITEMS, LB_INSERTSTRING, si, ds, edLine
        DLGMSG IDC_ITEMS, LB_SETCURSEL, si, 0, 0
        mov word [edDirty], 1
        jmp .r
.beep:  push 0
        api USER, MessageBeep
.r:     pop di
        pop si
        ret

EdDelete:
        push si
        DLGMSG IDC_ITEMS, LB_GETCURSEL, 0, 0, 0
        mov si, ax
        or si, si
        jns .ok
        push 0
        api USER, MessageBeep
        pop si
        ret
.ok:    DLGMSG IDC_ITEMS, LB_DELETESTRING, si, 0, 0
        DLGMSG IDC_ITEMS, LB_GETCOUNT, 0, 0, 0
        or ax, ax
        jz .d
        cmp si, ax
        jl .s
        mov si, ax
        dec si
.s:     DLGMSG IDC_ITEMS, LB_SETCURSEL, si, 0, 0
.d:     mov word [edDirty], 1
        call EdShowSel
        pop si
        ret

EdEnd:  ; AX = result
        push word [edDlg]
        push ax
        api USER, EndDialog
        ret

EditDlgProc:
        CBENTRY
        mov ax, A_HWND
        mov [edDlg], ax
        mov ax, A_MSG
        cmp ax, WM_INITDIALOG
        je .init
        cmp ax, WM_COMMAND
        je .cmd
        xor ax, ax
        jmp .ret

.init:  mov si, sz_Menu
        call EdAddCombo
        mov si, sz_Desktop
        call EdAddCombo
        mov si, sz_Favourites
        call EdAddCombo
        mov di, 1
.a:     mov bx, di
        shl bx, 1
        mov si, [names+bx]
        call EdAddCombo
        inc di
        cmp di, 5
        jb .a
        mov si, sz_Menu
        xor ax, ax
        call EdScan
        mov si, sz_Desktop
        xor ax, ax
        call EdScan
        mov si, sz_Favourites
        xor ax, ax
        call EdScan
        mov di, 1
.b:     mov bx, di
        shl bx, 1
        mov si, [names+bx]
        xor ax, ax
        call EdScan
        inc di
        cmp di, 5
        jb .b
        DLGMSG IDC_TITLE, EM_LIMITTEXT, 40, 0, 0
        DLGMSG IDC_CMD, EM_LIMITTEXT, 80, 0, 0
        mov si, [edStart]               ; open at Menu, or at Favourites
        mov word [edStart], sz_Menu
        DLGMSG IDC_SECTION, CB_FINDSTRINGEXACT, -1, ds, si
        or ax, ax
        jns .sel
        xor ax, ax
        mov si, sz_Menu
.sel:   DLGMSG IDC_SECTION, CB_SETCURSEL, ax, 0, 0
        mov di, edSec
        mov cx, SECLEN
        call strcpyn
        call EdLoad
        jmp .true

.cmd:   mov ax, A_WPARAM
        cmp ax, IDC_SECTION
        jne .c1
        cmp A_LPHI, CBN_SELCHANGE
        jne .true
        call EdSave
        DLGMSG IDC_SECTION, CB_GETCURSEL, 0, 0, 0
        or ax, ax
        js .true
        DLGMSG IDC_SECTION, CB_GETLBTEXT, ax, ds, edLine
        mov di, edSec
        mov si, edLine
        mov cx, SECLEN
        call strcpyn
        call EdLoad
        jmp .true
.c1:    cmp ax, IDC_ITEMS
        jne .c2
        cmp A_LPHI, LBN_SELCHANGE
        jne .true
        call EdShowSel
        jmp .true
.c2:    cmp ax, IDC_ADD
        je .add
        cmp ax, IDC_REPLACE
        jne .c4
.add:   push ax
        mov di, edOut
        call EdCompose
        pop dx
        or ax, ax
        jz .true
        xor ax, ax
        cmp dx, IDC_REPLACE
        jne .add2
        inc ax
.add2:  mov si, edOut
        call EdInsert
        jmp .true
.c4:    cmp ax, IDC_SEP
        jne .c5
        mov si, sz_dash
        xor ax, ax
        call EdInsert
        jmp .true
.c5:    cmp ax, IDC_DELETE
        jne .c6
        call EdDelete
        jmp .true
.c6:    cmp ax, IDC_UP
        jne .c7
        mov ax, -1
        call EdMove
        jmp .true
.c7:    cmp ax, IDC_DOWN
        jne .c8
        mov ax, 1
        call EdMove
        jmp .true
.c8:    cmp ax, IDC_BROWSE
        jne .c9
        mov ax, [edDlg]
        mov bx, IDC_CMD
        call Browse
        jmp .true
.c9:    cmp ax, IDC_INIFILE
        jne .c10
        call EdSave
        pushp ini
        pushp fmt_notepad
        pushp edLine
        api USER, _wsprintf
        add sp, 12
        pushp edLine
        push SW_SHOWNORMAL
        api KERNEL, WinExec
        mov ax, 1
        call EdEnd
        jmp .true
.c10:   cmp ax, IDOK
        jne .c11
        call EdSave
        mov ax, 1
        call EdEnd
        jmp .true
.c11:   cmp ax, IDCANCEL
        jne .true
        xor ax, ax
        call EdEnd
.true:  mov ax, 1
.ret:   CBEXIT 10

; ------------------------------------------------------------ main ------
Main:
        cld
        cmp word [hPrev], 0             ; one copy only
        je .go
        push 0
        api USER, MessageBeep
        ret
.go:    push word [hInst]               ; DESKPOP.INI next to DESKPOP.EXE
        pushp ini
        push 76
        api KERNEL, GetModuleFileName
        mov bx, ini
        add bx, ax
        mov si, bx
.b:     cmp bx, ini
        jbe .chk
        mov al, [bx]
        cmp al, '.'
        je .chk
        cmp al, '\'
        je .chk
        dec bx
        jmp .b
.chk:   cmp byte [bx], '.'
        je .cp
        mov bx, si
.cp:    mov word [bx], '.I'
        mov word [bx+2], 'NI'
        mov byte [bx+4], 0

        call LoadSettings
        call Layout

        push ds
        pop es
        mov di, wc
        mov cx, WC_SIZE/2
        xor ax, ax
        rep stosw
        mov word [wc+2], BarProc        ; lpfnWndProc
        mov [wc+4], cs
        mov ax, [hInst]
        mov [wc+10], ax                 ; hInstance
        push ax
        pushp sz_DESKPOP
        api USER, LoadIcon
        mov [wc+12], ax
        push 0
        push 0
        push IDC_ARROW
        api USER, LoadCursor
        mov [wc+14], ax
        mov word [wc+22], sz_class      ; lpszClassName
        mov [wc+24], ds
        pushp wc
        api USER, RegisterClass
        or ax, ax
        jz .r

        pushd WS_EX_TOPMOST
        pushp sz_class
        pushp sz_class
        push word WS_POPUP_HI
        push 0
        push 0
        push 0
        push word [cx_]
        push word [barH]
        push 0
        push 0
        push word [hInst]
        push 0
        push 0
        api USER, CreateWindowEx
        or ax, ax
        jz .r
        mov [hwndBar], ax
        push ax
        push SW_SHOWNA
        api USER, ShowWindow
        push word [hwndBar]
        api USER, UpdateWindow

        push cs                         ; subclass the desktop window
        push DeskProc
        push word [hInst]
        api KERNEL, MakeProcInstance
        mov [lpDesk], ax
        mov [lpDesk+2], dx
        api USER, GetDesktopWindow
        push ax
        push GWL_WNDPROC
        push word [lpDesk+2]
        push word [lpDesk]
        api USER, SetWindowLong
        mov [oldDesk], ax
        mov [oldDesk+2], dx
        push cs                         ; thunk for programs' windows
        push AppProc
        push word [hInst]
        api KERNEL, MakeProcInstance
        mov [lpApp], ax
        mov [lpApp+2], dx
        push cs                         ; thunk for the menu hook
        push MsgFilterProc
        push word [hInst]
        api KERNEL, MakeProcInstance
        mov [lpHook], ax
        mov [lpHook+2], dx

        push word [hwndBar]
        push TIMER_ID
        push 1000
        push 0
        push 0
        api USER, SetTimer
        call UpdateApp

.loop:  pushp msg
        push 0
        push 0
        push 0
        api USER, GetMessage
        or ax, ax
        jz .r
        pushp msg
        api USER, TranslateMessage
        pushp msg
        api USER, DispatchMessage
        jmp .loop
.r:     ret
