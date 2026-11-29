#!/usr/bin/env python3
"""ARGCHECK.PY - after macro expansion, count bytes pushed before every
Windows API call and compare with the function's PASCAL parameter size.
A mismatch would corrupt the stack, so this is checked for every call."""
import re
import subprocess
import sys

ARGS = dict(
    # KERNEL
    INITTASK=0, WAITEVENT=2, GETPRIVATEPROFILESTRING=22,
    WRITEPRIVATEPROFILESTRING=16, GETPRIVATEPROFILEINT=14,
    GETPROFILESTRING=18, WRITEPROFILESTRING=12, GETMODULEFILENAME=8,
    LSTRLEN=4, LSTRCAT=8, LOADLIBRARY=4, FREELIBRARY=2, GETPROCADDRESS=6,
    MAKEPROCINSTANCE=6, FREEPROCINSTANCE=4, WINEXEC=6, GETWINDOWSDIRECTORY=6,
    OPENFILE=10, _LOPEN=6, _LCREAT=6, _LREAD=8, _LWRITE=8, _LCLOSE=2,
    # USER
    INITAPP=2, GETWINDOWWORD=4, GETWINDOWLONG=4, SETWINDOWLONG=8,
    LSTRCMPI=8, ANSIUPPER=4, GETMENU=2, GETMENUITEMCOUNT=2, GETMENUSTATE=6,
    GETMENUSTRING=12, GETSUBMENU=4, ISWINDOW=2, ISWINDOWVISIBLE=2,
    ISWINDOWENABLED=2, ISZOOMED=2, ISICONIC=2, GETACTIVEWINDOW=0,
    SETACTIVEWINDOW=2, GETDESKTOPWINDOW=0, SETRECT=12, INVALIDATERECT=8,
    GETSYSTEMMETRICS=2, GETWINDOWRECT=6, SETWINDOWPOS=14, GETWINDOW=4,
    SHOWWINDOW=4, MESSAGEBOX=12, MESSAGEBEEP=2, SETDLGITEMTEXT=8,
    GETDLGITEMTEXT=10, GETDLGITEM=4, SETFOCUS=2, DIALOGBOX=12, ENDDIALOG=4,
    ARRANGEICONICWINDOWS=2, POSTMESSAGE=10, SENDMESSAGE=10,
    SENDDLGITEMMESSAGE=12, EXITWINDOWS=6, CREATEPOPUPMENU=0, APPENDMENU=10,
    DESTROYMENU=2, TRACKPOPUPMENU=16, PEEKMESSAGE=12, UPDATEWINDOW=2, GETDC=2,
    RELEASEDC=4, BEGINPAINT=6, ENDPAINT=6, GETSYSCOLOR=2, FILLRECT=8,
    DRAWTEXT=14, INFLATERECT=8, PTINRECT=8, KILLTIMER=4, SETTIMER=10,
    POSTQUITMESSAGE=2, DEFWINDOWPROC=10, CALLWINDOWPROC=14, LOADICON=6,
    LOADCURSOR=6, REGISTERCLASS=4, CREATEWINDOWEX=34, GETMESSAGE=10,
    TRANSLATEMESSAGE=4, DISPATCHMESSAGE=4, ENABLEWINDOW=4,
    ISDLGBUTTONCHECKED=4, CHECKRADIOBUTTON=8, CHECKDLGBUTTON=6,
    GETASYNCKEYSTATE=2, YIELD=0, GETSYSTEMMENU=4, DELETEMENU=6,
    _LLSEEK=8, GETWINDOWTEXT=8,
    SETDLGITEMINT=8, GETDLGITEMINT=10,
    GETCURSORPOS=4, GETTICKCOUNT=0,
    SETWINDOWSHOOKEX=10, UNHOOKWINDOWSHOOKEX=4, CALLNEXTHOOKEX=12,
    GETCURRENTTASK=0,
    SETMENU=4, ISMENU=2, GETMENUITEMID=4,
    # GDI
    SELECTOBJECT=4, GETSTOCKOBJECT=2, GETTEXTMETRICS=6, GETTEXTEXTENT=8,
    MOVETO=6, LINETO=6, SETBKMODE=4, SETTEXTCOLOR=6, CREATESOLIDBRUSH=4,
    CREATEPEN=8, DELETEOBJECT=2,
)


def instrs(src):
    out = subprocess.run(["nasm", "-E", src], capture_output=True,
                         text=True, check=True).stdout.splitlines()
    res = []
    for raw in out:
        ln = raw.split(";")[0].strip()
        if not ln or ln.startswith("%line") or ln.startswith("[") \
                or ln.startswith("__SECT__"):
            continue
        m = re.match(r"^([\w.@]+):\s*(.*)$", ln)
        if m and m.group(1).startswith("..@imp_"):
            continue                    # import slot emitted into .data
        if m:
            res.append(("label", m.group(1)))
            ln = m.group(2).strip()
            if not ln:
                continue
        res.append(("ins", ln))
    return res


SAVE_REGS = {"si", "di", "bp", "bx", "cx", "ax", "dx"}


def check(src):
    code = instrs(src)
    problems = calls = 0
    for i, (kind, ln) in enumerate(code):
        if kind != "ins" or not ln.lower().startswith("call far"):
            continue
        m = re.search(r"\.\.@imp_[A-Z]+_(\w+)\]", ln)
        if not m:
            continue
        name = m.group(1).upper()
        calls += 1
        if name == "_WSPRINTF":
            continue
        need, got, j, why = ARGS[name], 0, i - 1, ""
        while got < need:
            if j < 0:
                why = "start of file"
                break
            k, t = code[j]
            if k == "label":
                why = "label " + t
                break
            op = t.split()[0].lower()
            if op == "push":
                got += 2
            elif op in ("pop", "call", "ret", "retf", "jmp") or \
                    op.startswith("j") or "sp" in t.split(",")[0]:
                why = "instruction '" + t + "'"
                break
            j -= 1
        if got != need:
            print(f"{src}: {name}: found {got} of {need} bytes ({why})")
            problems += 1
            continue
        # one more push right before the arguments that is not a register
        # save would mean too many arguments
        while j >= 0 and code[j][0] == "ins" and \
                code[j][1].split()[0].lower() in ("mov", "lea", "xor", "add",
                                                  "sub", "shl", "inc", "dec"):
            j -= 1
        if j >= 0 and code[j][0] == "ins":
            t = code[j][1].lower().split()
            if t[0] == "push" and t[-1] not in SAVE_REGS:
                print(f"{src}: {name}: extra push '{code[j][1]}' before args?")
                problems += 1
    print(f"{src}: {calls} API calls checked, {problems} to review")
    return problems


if __name__ == "__main__":
    sys.exit(1 if sum(check(s) for s in sys.argv[1:]) else 0)
