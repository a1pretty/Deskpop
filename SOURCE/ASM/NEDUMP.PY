#!/usr/bin/env python3
"""NEDUMP.PY - read back a Windows 3.x NE executable and check it."""
import struct
import sys

KNOWN = {   # API name -> module, for a sanity check of every import
    "KERNEL": """INITTASK WAITEVENT GETPRIVATEPROFILESTRING WRITEPRIVATEPROFILESTRING
      GETPRIVATEPROFILEINT GETPROFILESTRING WRITEPROFILESTRING GETMODULEFILENAME
      LSTRLEN LSTRCAT LOADLIBRARY FREELIBRARY GETPROCADDRESS MAKEPROCINSTANCE
      FREEPROCINSTANCE WINEXEC GETWINDOWSDIRECTORY OPENFILE _LOPEN _LCREAT
      _LREAD _LWRITE _LCLOSE YIELD _LLSEEK GETCURRENTTASK""".split(),
    "USER": """INITAPP GETWINDOWWORD GETWINDOWLONG SETWINDOWLONG LSTRCMPI ANSIUPPER
      _WSPRINTF GETMENU GETMENUITEMCOUNT GETMENUSTATE GETMENUSTRING GETSUBMENU
      ISWINDOW ISWINDOWVISIBLE ISWINDOWENABLED ISZOOMED ISICONIC GETACTIVEWINDOW
      SETACTIVEWINDOW GETDESKTOPWINDOW SETRECT INVALIDATERECT GETSYSTEMMETRICS
      GETWINDOWRECT SETWINDOWPOS GETWINDOW SHOWWINDOW MESSAGEBOX MESSAGEBEEP
      SETDLGITEMTEXT GETDLGITEMTEXT GETDLGITEM SETFOCUS DIALOGBOX ENDDIALOG
      ARRANGEICONICWINDOWS POSTMESSAGE SENDMESSAGE SENDDLGITEMMESSAGE
      EXITWINDOWS CREATEPOPUPMENU APPENDMENU DESTROYMENU TRACKPOPUPMENU
      PEEKMESSAGE UPDATEWINDOW GETDC RELEASEDC BEGINPAINT ENDPAINT GETSYSCOLOR
      FILLRECT DRAWTEXT INFLATERECT PTINRECT KILLTIMER SETTIMER POSTQUITMESSAGE
      DEFWINDOWPROC CALLWINDOWPROC LOADICON LOADCURSOR REGISTERCLASS
      CREATEWINDOWEX GETMESSAGE TRANSLATEMESSAGE DISPATCHMESSAGE ENABLEWINDOW
      ISDLGBUTTONCHECKED CHECKRADIOBUTTON CHECKDLGBUTTON SETMENU ISMENU GETMENUITEMID GETASYNCKEYSTATE GETSYSTEMMENU DELETEMENU GETWINDOWTEXT SETDLGITEMINT GETDLGITEMINT GETCURSORPOS GETTICKCOUNT SETWINDOWSHOOKEX UNHOOKWINDOWSHOOKEX CALLNEXTHOOKEX""".split(),
    "GDI": """SELECTOBJECT GETSTOCKOBJECT GETTEXTMETRICS GETTEXTEXTENT MOVETO
      LINETO SETBKMODE SETTEXTCOLOR CREATESOLIDBRUSH CREATEPEN
      DELETEOBJECT""".split(),
}
RT = {3: "ICON", 5: "DIALOG", 14: "GROUP_ICON"}


def pstr(b, o):
    n = b[o]
    return b[o + 1:o + 1 + n].decode("latin-1"), o + 1 + n


def dump(path):
    b = open(path, "rb").read()
    assert b[:2] == b"MZ"
    assert struct.unpack_from("<H", b, 0x18)[0] >= 0x40, "e_lfarlc"
    ne = struct.unpack_from("<I", b, 0x3C)[0]
    assert b[ne:ne + 2] == b"NE"
    (ent_off, ent_len, flags, auto, heap, stack, ip, cs, sp, ss, nseg, nmod,
     nonres_len, o_seg, o_res, o_resn, o_mod, o_imp, o_nonres, nmov, shift,
     nres, exetyp, expver) = (
        struct.unpack_from("<H", b, ne + 4)[0],
        struct.unpack_from("<H", b, ne + 6)[0],
        *struct.unpack_from("<HHHHHHHHHHH", b, ne + 0x0C),
        *struct.unpack_from("<HHHHH", b, ne + 0x22),
        struct.unpack_from("<I", b, ne + 0x2C)[0],
        *struct.unpack_from("<HHH", b, ne + 0x30),
        b[ne + 0x36], struct.unpack_from("<H", b, ne + 0x3E)[0])
    print(f"== {path}: {len(b)} bytes, NE at {ne:#x}")
    print(f"flags {flags:#06x} autodata {auto} heap {heap} stack {stack} "
          f"CS:IP {cs}:{ip:#x} SS:SP {ss}:{sp:#x} os {exetyp} "
          f"winver {expver >> 8}.{expver & 255:02d} align {shift}")
    errors = 0

    segs = []
    for i in range(nseg):
        sec, ln, fl, mn = struct.unpack_from("<HHHH", b, ne + o_seg + 8 * i)
        segs.append((sec << shift, ln, fl, mn))
        print(f"seg {i + 1}: file {sec << shift:#x} len {ln} flags {fl:#06x} "
              f"minalloc {mn} {'DATA' if fl & 1 else 'CODE'}"
              f"{' RELOC' if fl & 0x100 else ''}")
        assert (sec << shift) + ln <= len(b)

    mods = []
    for i in range(nmod):
        o = struct.unpack_from("<H", b, ne + o_mod + 2 * i)[0]
        mods.append(pstr(b, ne + o_imp + o)[0])
    print("modules:", mods)

    # relocations
    imports = {}
    for i, (fo, ln, fl, mn) in enumerate(segs):
        if not fl & 0x100:
            continue
        r = fo + ln
        n = struct.unpack_from("<H", b, r)[0]
        for k in range(n):
            st, rf, off, m, x = struct.unpack_from("<BBHHH", b, r + 2 + 8 * k)
            assert st == 3 and rf == 2, (st, rf)
            name = pstr(b, ne + o_imp + x)[0]
            mod = mods[m - 1]
            assert b[fo + off:fo + off + 4] == b"\xff\xff\0\0"
            imports[name] = mod
            if name not in KNOWN.get(mod, []):
                print("  !! unexpected import", mod, name)
                errors += 1
        print(f"seg {i + 1}: {n} import relocations")
    print("imports:", " ".join(sorted(f"{m}.{n}" for n, m in imports.items())))

    # entry table
    o = ne + ent_off
    ords = {}
    ordinal = 1
    while b[o]:
        cnt, ind = b[o], b[o + 1]
        o += 2
        for _ in range(cnt):
            assert ind == 0xFF
            fl, int3f, sg, off = struct.unpack_from("<BHBH", b, o)
            assert int3f == 0x3FCD
            ords[ordinal] = (fl, sg, off)
            ordinal += 1
            o += 6
    o = ne + o_resn
    first = True
    while b[o]:
        s, o = pstr(b, o)
        n = struct.unpack_from("<H", b, o)[0]
        o += 2
        if first:
            print("module name:", s)
            first = False
        else:
            fl, sg, off = ords[n]
            print(f"export {s} @{n} -> seg {sg}:{off:#x} flags {fl:#x}")
    print("description:", pstr(b, o_nonres)[0])

    # resources
    o = ne + o_res
    rshift = struct.unpack_from("<H", b, o)[0]
    o += 2
    while True:
        ty = struct.unpack_from("<H", b, o)[0]
        if not ty:
            break
        cnt = struct.unpack_from("<H", b, o + 2)[0]
        o += 8
        for _ in range(cnt):
            off, ln, fl, rid = struct.unpack_from("<HHHH", b, o)
            o += 12
            rname = (str(rid & 0x7FFF) if rid & 0x8000
                     else pstr(b, ne + o_res + rid)[0])
            data = b[off << rshift:(off << rshift) + (ln << rshift)]
            info = ""
            if ty == 0x8005:
                style, nitems = struct.unpack_from("<LB", data, 0)
                cap = data[13 + 2:].split(b"\0")[0]
                info = f"{nitems} controls, caption {cap!r}"
            print(f"resource {RT.get(ty & 0x7FFF, ty)} {rname}: "
                  f"{ln << rshift} bytes {info}")
    print("RESULT:", "OK" if not errors else f"{errors} problems")
    return errors


if __name__ == "__main__":
    sys.exit(sum(dump(p) for p in sys.argv[1:]))
