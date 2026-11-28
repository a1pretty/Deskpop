; SETUP.ASM - DeskPop Setup for Windows 3.1, hand-written 16-bit assembly.
; Same behaviour as SETUP.C: copies DeskPop, backs up SYSTEM.INI, sets
; [boot] shell= (or WIN.INI load=), writes RESTORE.BAT, can uninstall.

[map all SETUP.MAP]
%include "WIN16.INC"

IDC_DIR         equ 201
IDC_SHELL       equ 202
IDC_LOAD        equ 203
IDC_RESTART     equ 204
IDC_STATUS      equ 205
IDC_UNINSTALL   equ 206
BUFSIZE         equ 2048

; ============================================================== data ======
        section .data
        times 16 db 0                   ; reserved for Windows (instance data)

files:  dw f_exe, f_ini, f_txt, 0
STR f_exe,          "DESKPOP.EXE"
STR f_ini,          "DESKPOP.INI"
STR f_txt,          "README.TXT"
STR sz_DESKPOP,     "DESKPOP"
STR sz_SETUPDLG,    "SETUPDLG"
STR sz_title,       "DeskPop Setup"
STR sz_boot,        "boot"
STR sz_shell,       "shell"
STR sz_progman,     "progman.exe"
STR sz_sysini,      "system.ini"
STR sz_windows,     "windows"
STR sz_load,        "load"
STR sz_DeskPopSec,  "DeskPop"
STR sz_OldShell,    "OldShell"
STR sz_InstallDir,  "InstallDir"
STR sz_empty,       ""
STR sz_space,       " "
STR sz_inload,      10, "DeskPop is in WIN.INI load="
STR fmt_status,     "Current shell: %s%s"
STR fmt_path,       "%s\%s"
STR fmt_exe,        "%s\DESKPOP.EXE"
STR fmt_sysini,     "%s\SYSTEM.INI"
STR fmt_sysdpk,     "%s\SYSTEM.DPK"
STR fmt_restbat,    "%s\RESTORE.BAT"
STR fmt_defdir,     "%c:\DESKPOP"
STR fmt_bat,        "@echo off", 13, 10, "rem Undo DeskPop from DOS: puts SYSTEM.INI back as it was before", 13, 10, "rem DeskPop Setup was first run. Later changes to SYSTEM.INI are lost.", 13, 10, "copy %s\SYSTEM.DPK %s\SYSTEM.INI", 13, 10, "echo SYSTEM.INI restored. Type WIN to start Windows.", 13, 10
STR fmt_restart,    "%s", 10, 10, "Windows will now restart."
STR fmt_later,      "%s", 10, 10, "The change takes effect next time Windows starts."
STR sz_refused,     "A program refused to close. Restart Windows yourself to finish."
STR sz_baddir,      "Please enter a full folder name, e.g. C:\DESKPOP"
STR sz_noexe,       "DESKPOP.EXE was not found next to SETUP.EXE."
STR sz_noexe2,      "DESKPOP.EXE was not found in that folder."
STR fmt_nocopy,     "Could not copy %s to %s.", 10, 10, "If DeskPop is running, exit it first (Menu > Exit DeskPop)."
STR sz_nobackup,    "Could not back up SYSTEM.INI. Nothing was changed."
STR fmt_okshell,    "DeskPop is installed in %s and replaces Program Manager.", 10, "SYSTEM.INI was backed up as SYSTEM.DPK."
STR fmt_okload,     "DeskPop is installed in %s and will start together with Program Manager."
STR sz_askun,       "Remove DeskPop from Windows startup?"
STR fmt_unok,       "DeskPop was removed from startup; the shell is %s again.", 10, "Its files are still in %s - delete them after restarting if you no longer want them."

; =============================================================== bss ======
        section .bss
hInst:      resw 1
hPrev:      resw 1
dlg:        resw 1
asShell:    resw 1
fileIdx:    resw 1
src:        resb 80
dir:        resb 80
win:        resb 80
exe:        resb 96
p1:         resb 96
p2:         resb 96
shell:      resb 96
old:        resb 96
defdir:     resb 80
msgbuf:     resb 300
rsbuf:      resb 400
cib1:       resb 256
cib2:       resb 32
elCur:      resb 256
elOut:      resb 256
elTok:      resb 80
elAdd:      resw 1
elExe:      resw 1
ldbuf:      resb 256
mdbuf:      resb 80
ofs:        resb OFS_SIZE
buf:        resb BUFSIZE

; ============================================================== code ======
        section .text
        WINSTART Main

%include "COMMON.INC"
        section .text

%macro MSGBOX 2         ; text, flags
        push word [dlg]
        pushp %1
        pushp sz_title
        push %2
        api USER, MessageBox
%endmacro

; StripSlash: SI = path, removes one trailing '\'
StripSlash:
        pushp si
        api KERNEL, lstrlen
        or ax, ax
        jz .r
        mov bx, si
        add bx, ax
        cmp byte [bx-1], '\'
        jne .r
        mov byte [bx-1], 0
.r:     ret

; DirOf: SI = full file name -> its folder, no trailing '\'
DirOf:
        pushp si
        api KERNEL, lstrlen
        mov bx, si
        add bx, ax
.l:     cmp bx, si
        jbe .z
        mov al, [bx-1]
        cmp al, '\'
        je .z
        cmp al, ':'
        je .z
        dec bx
        jmp .l
.z:     mov byte [bx], 0
        call StripSlash
        ret

; ContainsI: SI = text, DI = word -> AX = 1 if found (any case)
ContainsI:
        push si
        push di
        push di
        mov di, cib1
        mov cx, 256
        call strcpyn
        pop si
        mov di, cib2
        mov cx, 32
        call strcpyn
        pushp cib1
        api USER, AnsiUpper
        pushp cib2
        api USER, AnsiUpper
        mov si, cib1
.o:     cmp byte [si], 0
        je .no
        xor bx, bx
.i:     mov al, [cib2+bx]
        or al, al
        jz .yes
        cmp al, [si+bx]
        jne .nx
        inc bx
        jmp .i
.nx:    inc si
        jmp .o
.yes:   mov ax, 1
        jmp .r
.no:    xor ax, ax
.r:     pop di
        pop si
        ret

; Exists: SI = path -> AX = 1 if the file exists
Exists:
        pushp si
        pushp ofs
        push OF_EXIST
        api KERNEL, OpenFile
        cmp ax, HFILE_ERROR
        mov ax, 0
        je .r
        inc ax
.r:     ret

; CopyOne: SI = source, DI = destination -> AX = 1 ok
CopyOne:
        push bp
        mov bp, sp
        sub sp, 8               ; hs @-2, hd @-4, ok @-6, n @-8
        pushp si
        push OF_READ
        api KERNEL, _lopen
        cmp ax, HFILE_ERROR
        je .fail
        mov [bp-2], ax
        pushp di
        push 0
        api KERNEL, _lcreat
        cmp ax, HFILE_ERROR
        jne .c
        push word [bp-2]
        api KERNEL, _lclose
        jmp .fail
.c:     mov [bp-4], ax
        mov word [bp-6], 1
.l:     push word [bp-2]
        pushp buf
        push BUFSIZE
        api KERNEL, _lread
        or ax, ax
        jz .done
        cmp ax, HFILE_ERROR
        je .bad
        mov [bp-8], ax
        push word [bp-4]
        pushp buf
        push ax
        api KERNEL, _lwrite
        cmp ax, [bp-8]
        je .l
.bad:   mov word [bp-6], 0
.done:  push word [bp-4]
        api KERNEL, _lclose
        push word [bp-2]
        api KERNEL, _lclose
        mov ax, [bp-6]
        jmp .r
.fail:  xor ax, ax
.r:     mov sp, bp
        pop bp
        ret

; MakeDirs: SI = folder, creates every level (errors ignored)
MakeDirs:
        push si
        push di
        mov di, mdbuf
        mov cx, 80
        call strcpyn
        mov bx, mdbuf+3                 ; past "C:\"
.l:     mov al, [bx]
        or al, al
        jz .last
        cmp al, '\'
        jne .n
        mov byte [bx], 0
        push bx
        mov dx, mdbuf
        mov ah, 39h
        int 21h
        pop bx
        mov byte [bx], '\'
.n:     inc bx
        jmp .l
.last:  mov dx, mdbuf
        mov ah, 39h
        int 21h
        pop di
        pop si
        ret

; AppendTok: SI = word to add to elOut (space separated, if it fits)
AppendTok:
        pushp elOut
        api KERNEL, lstrlen
        push ax
        pushp si
        api KERNEL, lstrlen
        pop bx
        add ax, bx
        add ax, 2
        cmp ax, 256
        jae .r
        cmp byte [elOut], 0
        je .a
        pushp elOut
        pushp sz_space
        api KERNEL, lstrcat
.a:     pushp elOut
        pushp si
        api KERNEL, lstrcat
.r:     ret

; EditLoad: SI = exe path, AX = 1 to add it.  Removes any DeskPop entry
; from WIN.INI load= and optionally adds SI.
EditLoad:
        push si
        push di
        mov [elAdd], ax
        mov [elExe], si
        pushp sz_windows
        pushp sz_load
        pushp sz_empty
        pushp elCur
        push 256
        api KERNEL, GetProfileString
        mov byte [elOut], 0
        mov si, elCur
.tok:   mov al, [si]
        cmp al, ' '
        je .sk
        cmp al, ','
        jne .cp
.sk:    inc si
        jmp .tok
.cp:    mov bx, elTok
        xor cx, cx
.c:     mov al, [si]
        or al, al
        jz .ce
        cmp al, ' '
        je .ce
        cmp al, ','
        je .ce
        inc si
        cmp cx, 79
        jae .c
        mov [bx], al
        inc bx
        inc cx
        jmp .c
.ce:    mov byte [bx], 0
        jcxz .end
        push si
        mov si, elTok
        mov di, sz_DESKPOP
        call ContainsI
        or ax, ax
        jnz .drop
        call AppendTok
.drop:  pop si
        jmp .tok
.end:   cmp word [elAdd], 0
        je .w
        mov si, [elExe]
        call AppendTok
.w:     pushp sz_windows
        pushp sz_load
        pushp elOut
        api KERNEL, WriteProfileString
        pop di
        pop si
        ret

Flush:
        push 0
        push 0
        push 0
        push 0
        push 0
        push 0
        pushp sz_sysini
        api KERNEL, WritePrivateProfileString
        push 0
        push 0
        push 0
        push 0
        push 0
        push 0
        api KERNEL, WriteProfileString
        ret

ShowStatus:
        push si
        push di
        pushp sz_boot
        pushp sz_shell
        pushp sz_progman
        pushp shell
        push 96
        pushp sz_sysini
        api KERNEL, GetPrivateProfileString
        pushp sz_windows
        pushp sz_load
        pushp sz_empty
        pushp ldbuf
        push 256
        api KERNEL, GetProfileString
        mov si, ldbuf
        mov di, sz_DESKPOP
        call ContainsI
        push ax                         ; DeskPop in load=
        mov bx, sz_empty
        or ax, ax
        jz .f
        mov bx, sz_inload
.f:     pushp bx
        pushp shell
        pushp fmt_status
        pushp msgbuf
        api USER, _wsprintf
        add sp, 16
        push word [dlg]
        push IDC_STATUS
        pushp msgbuf
        api USER, SetDlgItemText
        mov si, shell
        mov di, sz_DESKPOP
        call ContainsI
        pop bx
        or ax, bx                       ; installed either way?
        push ax
        push word [dlg]
        push IDC_UNINSTALL
        api USER, GetDlgItem
        pop bx
        push ax
        push bx
        api USER, EnableWindow
        pop di
        pop si
        ret

WriteRestoreBat:
        push si
        pushp dir
        pushp fmt_restbat
        pushp p1
        api USER, _wsprintf
        add sp, 12
        pushp p1
        push 0
        api KERNEL, _lcreat
        cmp ax, HFILE_ERROR
        je .r
        mov si, ax
        pushp win
        pushp win
        pushp fmt_bat
        pushp buf
        api USER, _wsprintf
        add sp, 16
        pushp buf
        api KERNEL, lstrlen
        push si
        pushp buf
        push ax
        api KERNEL, _lwrite
        push si
        api KERNEL, _lclose
.r:     pop si
        ret

; Restart: SI = message.  Shows it, then restarts Windows if ticked.
Restart:
        push word [dlg]
        push IDC_RESTART
        api USER, IsDlgButtonChecked
        or ax, ax
        jz .later
        pushp si
        pushp fmt_restart
        pushp rsbuf
        api USER, _wsprintf
        add sp, 12
        MSGBOX rsbuf, MB_OK|MB_ICONINFORMATION
        pushd EW_RESTARTWINDOWS
        push 0
        api USER, ExitWindows
        MSGBOX sz_refused, MB_OK|MB_ICONEXCLAMATION
        ret
.later: pushp si
        pushp fmt_later
        pushp rsbuf
        api USER, _wsprintf
        add sp, 12
        MSGBOX rsbuf, MB_OK|MB_ICONINFORMATION
        ret

; sprintf2 helper: p = fmt with two string args
%macro SPRINTF2 4       ; out, fmt, a, b
        pushp %4
        pushp %3
        pushp %2
        pushp %1
        api USER, _wsprintf
        add sp, 16
%endmacro
%macro SPRINTF1 3       ; out, fmt, a
        pushp %3
        pushp %2
        pushp %1
        api USER, _wsprintf
        add sp, 12
%endmacro

; DoInstall -> AX = 1 done
DoInstall:
        push si
        push di
        push word [dlg]
        push IDC_DIR
        pushp dir
        push 80
        api USER, GetDlgItemText
        pushp dir
        api USER, AnsiUpper
        mov si, dir
        call StripSlash
        pushp dir
        api KERNEL, lstrlen
        cmp ax, 2
        jb .baddir
        cmp byte [dir+1], ':'
        je .dirok
.baddir:
        MSGBOX sz_baddir, MB_OK|MB_ICONEXCLAMATION
        jmp .fail
.dirok: push word [dlg]
        push IDC_SHELL
        api USER, IsDlgButtonChecked
        mov [asShell], ax
        SPRINTF1 exe, fmt_exe, dir

        pushp src                       ; 1. copy the files
        pushp dir
        api USER, lstrcmpi
        or ax, ax
        jnz .copy
        mov si, exe
        call Exists
        or ax, ax
        jnz .backup
        MSGBOX sz_noexe2, MB_OK|MB_ICONSTOP
        jmp .fail
.copy:  mov si, dir
        call MakeDirs
        mov word [fileIdx], 0
.fl:    mov bx, [fileIdx]
        shl bx, 1
        mov di, [files+bx]
        or di, di
        jz .backup
        SPRINTF2 p1, fmt_path, src, di
        SPRINTF2 p2, fmt_path, dir, di
        mov si, p1
        call Exists
        or ax, ax
        jnz .have
        cmp word [fileIdx], 0
        jne .next
        MSGBOX sz_noexe, MB_OK|MB_ICONSTOP
        jmp .fail
.have:  cmp word [fileIdx], 1           ; keep the user's DESKPOP.INI
        jne .cp
        mov si, p2
        call Exists
        or ax, ax
        jnz .next
.cp:    mov si, p1
        mov di, p2
        call CopyOne
        or ax, ax
        jnz .next
        mov bx, [fileIdx]
        shl bx, 1
        mov di, [files+bx]
        SPRINTF2 msgbuf, fmt_nocopy, di, dir
        MSGBOX msgbuf, MB_OK|MB_ICONSTOP
        jmp .fail
.next:  inc word [fileIdx]
        jmp .fl

.backup:                                ; 2. back up SYSTEM.INI once
        call Flush
        SPRINTF1 p1, fmt_sysini, win
        SPRINTF1 p2, fmt_sysdpk, win
        mov si, p2
        call Exists
        or ax, ax
        jnz .ini
        mov si, p1
        mov di, p2
        call CopyOne
        or ax, ax
        jnz .ini
        MSGBOX sz_nobackup, MB_OK|MB_ICONSTOP
        jmp .fail

.ini:   pushp sz_boot                   ; 3. remember old shell, change it
        pushp sz_shell
        pushp sz_progman
        pushp shell
        push 96
        pushp sz_sysini
        api KERNEL, GetPrivateProfileString
        mov si, shell
        mov di, sz_DESKPOP
        call ContainsI
        or ax, ax
        jnz .inst
        pushp sz_DeskPopSec
        pushp sz_OldShell
        pushp shell
        api KERNEL, WriteProfileString
.inst:  pushp sz_DeskPopSec
        pushp sz_InstallDir
        pushp dir
        api KERNEL, WriteProfileString
        cmp word [asShell], 0
        je .alongside
        pushp sz_boot
        pushp sz_shell
        pushp exe
        pushp sz_sysini
        api KERNEL, WritePrivateProfileString
        mov si, exe
        xor ax, ax
        call EditLoad
        jmp .done
.alongside:
        mov si, shell
        mov di, sz_DESKPOP
        call ContainsI
        or ax, ax
        jz .al2
        call RestoreShell
.al2:   mov si, exe
        mov ax, 1
        call EditLoad
.done:  call Flush
        call WriteRestoreBat
        call ShowStatus
        mov ax, fmt_okshell
        cmp word [asShell], 0
        jne .m
        mov ax, fmt_okload
.m:     SPRINTF1 msgbuf, ax, dir
        mov si, msgbuf
        call Restart
        mov ax, 1
        jmp .r
.fail:  xor ax, ax
.r:     pop di
        pop si
        ret

; RestoreShell: put WIN.INI [DeskPop] OldShell= back into shell=
RestoreShell:
        pushp sz_DeskPopSec
        pushp sz_OldShell
        pushp sz_progman
        pushp old
        push 96
        api KERNEL, GetProfileString
        pushp sz_boot
        pushp sz_shell
        pushp old
        pushp sz_sysini
        api KERNEL, WritePrivateProfileString
        ret

DoUninstall:
        push si
        push di
        MSGBOX sz_askun, MB_YESNO|MB_ICONQUESTION
        cmp ax, IDYES
        jne .no
        pushp sz_DeskPopSec
        pushp sz_OldShell
        pushp sz_progman
        pushp old
        push 96
        api KERNEL, GetProfileString
        pushp sz_boot
        pushp sz_shell
        pushp sz_progman
        pushp shell
        push 96
        pushp sz_sysini
        api KERNEL, GetPrivateProfileString
        mov si, shell
        mov di, sz_DESKPOP
        call ContainsI
        or ax, ax
        jz .ld
        call RestoreShell
.ld:    mov si, sz_empty
        xor ax, ax
        call EditLoad
        push word [dlg]
        push IDC_DIR
        pushp dir
        push 80
        api USER, GetDlgItemText
        pushp sz_DeskPopSec             ; remove [DeskPop] from WIN.INI
        push 0
        push 0
        push 0
        push 0
        api KERNEL, WriteProfileString
        call Flush
        call ShowStatus
        SPRINTF2 msgbuf, fmt_unok, old, dir
        mov si, msgbuf
        call Restart
        mov ax, 1
        jmp .r
.no:    xor ax, ax
.r:     pop di
        pop si
        ret

SetupDlgProc:
        CBENTRY
        mov ax, A_HWND
        mov [dlg], ax
        mov ax, A_MSG
        cmp ax, WM_INITDIALOG
        je .init
        cmp ax, WM_COMMAND
        je .cmd
        xor ax, ax
        jmp .ret
.init:  mov al, [win]                   ; default folder on the Windows drive
        xor ah, ah
        push ax
        pushp fmt_defdir
        pushp defdir
        api USER, _wsprintf
        add sp, 10
        pushp sz_DeskPopSec
        pushp sz_InstallDir
        pushp defdir
        pushp dir
        push 80
        api KERNEL, GetProfileString
        push word [dlg]
        push IDC_DIR
        pushp dir
        api USER, SetDlgItemText
        push word [dlg]
        push IDC_DIR
        push EM_LIMITTEXT
        push 66
        push 0
        push 0
        api USER, SendDlgItemMessage
        pushp sz_windows
        pushp sz_load
        pushp sz_empty
        pushp ldbuf
        push 256
        api KERNEL, GetProfileString
        mov si, ldbuf
        mov di, sz_DESKPOP
        call ContainsI
        mov bx, IDC_SHELL
        or ax, ax
        jz .rb
        mov bx, IDC_LOAD
.rb:    push word [dlg]
        push IDC_SHELL
        push IDC_LOAD
        push bx
        api USER, CheckRadioButton
        push word [dlg]
        push IDC_RESTART
        push 1
        api USER, CheckDlgButton
        call ShowStatus
        jmp .true
.cmd:   mov ax, A_WPARAM
        cmp ax, IDOK
        jne .c2
        call DoInstall
        jmp .end
.c2:    cmp ax, IDC_UNINSTALL
        jne .c3
        call DoUninstall
        jmp .end
.c3:    cmp ax, IDCANCEL
        jne .true
        xor ax, ax
        push word [dlg]
        push ax
        api USER, EndDialog
        jmp .true
.end:   or ax, ax
        jz .true
        push word [dlg]
        push 1
        api USER, EndDialog
.true:  mov ax, 1
.ret:   CBEXIT 10

Main:
        cld
        push word [hInst]
        pushp src
        push 80
        api KERNEL, GetModuleFileName
        mov si, src
        call DirOf
        pushp win
        push 80
        api KERNEL, GetWindowsDirectory
        mov si, win
        call StripSlash
        push cs
        push SetupDlgProc
        push word [hInst]
        api KERNEL, MakeProcInstance
        mov si, ax
        mov di, dx
        push word [hInst]
        pushp sz_SETUPDLG
        push 0
        push di
        push si
        api USER, DialogBox
        push di
        push si
        api KERNEL, FreeProcInstance
        ret
