#!/usr/bin/env python3
"""MKNE.PY - link NASM output into a Windows 3.1 (NE) executable.

Usage:  python3 MKNE.PY DESKPOP     (expects DESKPOP.BIN + DESKPOP.MAP)
        python3 MKNE.PY DPSETUP

The NASM source has three sections: .text (one moveable code segment),
.data (the automatic data segment) and .bss (zero-filled tail of DGROUP).
Every Windows API is called through a far-pointer slot ..@imp_MODULE_Name
in .data; each slot becomes an NE "import by name" relocation.
Resources (icon + dialogs) are described below and built here.
"""
import re
import struct
import sys

# ------------------------------------------------------------------ styles
WS_POPUP, WS_CHILD, WS_VISIBLE = 0x80000000, 0x40000000, 0x10000000
WS_CAPTION, WS_BORDER, WS_SYSMENU = 0x00C00000, 0x00800000, 0x00080000
WS_VSCROLL, WS_GROUP, WS_TABSTOP = 0x00200000, 0x00020000, 0x00010000
DS_MODALFRAME, DS_SETFONT = 0x80, 0x40
ES_AUTOHSCROLL = 0x80
BS_PUSHBUTTON, BS_DEFPUSHBUTTON = 0, 1
BS_AUTOCHECKBOX, BS_AUTORADIOBUTTON = 3, 9
LBS_NOTIFY, CBS_DROPDOWNLIST = 1, 3
C_BUTTON, C_EDIT, C_STATIC, C_LISTBOX, C_COMBO = 0x80, 0x81, 0x82, 0x83, 0x85
CHILD = WS_CHILD | WS_VISIBLE


def ltext(t, i, x, y, w, h):
    return (C_STATIC, t, i, x, y, w, h, CHILD | WS_GROUP)


def edit(i, x, y, w, h):
    return (C_EDIT, "", i, x, y, w, h,
            CHILD | ES_AUTOHSCROLL | WS_BORDER | WS_TABSTOP)


def button(t, i, x, y, w, h, default=False, extra=0):
    return (C_BUTTON, t, i, x, y, w, h,
            CHILD | WS_TABSTOP | extra |
            (BS_DEFPUSHBUTTON if default else BS_PUSHBUTTON))


def dialog(x, y, w, h, caption, items):
    style = DS_MODALFRAME | WS_POPUP | WS_VISIBLE | WS_CAPTION | WS_SYSMENU \
        | DS_SETFONT
    b = struct.pack("<LBHHHH", style, len(items), x, y, w, h)
    b += b"\0" + b"\0" + caption.encode("latin-1") + b"\0"
    b += struct.pack("<H", 8) + b"MS Sans Serif\0"
    for cls, text, cid, ix, iy, iw, ih, st in items:
        b += struct.pack("<HHHHHL", ix, iy, iw, ih, cid & 0xFFFF, st)
        b += bytes([cls]) + text.encode("latin-1") + b"\0" + b"\0"
    return b


# ------------------------------------------------------- the two programs
RUNDLG = dialog(30, 30, 220, 60, "Run", [
    ltext("&Command line:", -1, 8, 8, 120, 8),
    edit(120, 8, 19, 204, 12),
    button("OK", 1, 54, 39, 50, 14, default=True),
    button("Cancel", 2, 108, 39, 50, 14),
    button("&Browse...", 121, 162, 39, 50, 14),
])

EDITMENU = dialog(20, 12, 276, 208, "DeskPop - Edit Menus", [
    ltext("&Menu:", -1, 8, 9, 26, 8),
    (C_COMBO, "", 101, 36, 7, 140, 100,
     CHILD | CBS_DROPDOWNLIST | WS_VSCROLL | WS_TABSTOP),
    (C_LISTBOX, "", 102, 8, 24, 168, 96,
     CHILD | LBS_NOTIFY | WS_BORDER | WS_VSCROLL | WS_TABSTOP),
    button("Move &Up", 109, 184, 24, 84, 14),
    button("Move Do&wn", 110, 184, 42, 84, 14),
    button("&Delete", 107, 184, 64, 84, 14),
    button("Add &Separator", 108, 184, 82, 84, 14),
    button("Edit &INI File...", 112, 184, 104, 84, 14),
    ltext("&Title:", -1, 8, 129, 34, 8),
    edit(103, 44, 127, 132, 12),
    ltext("&Command:", -1, 8, 145, 34, 8),
    edit(104, 44, 143, 132, 12),
    button("&Add", 105, 184, 126, 40, 14, default=True),
    button("&Replace", 106, 228, 126, 40, 14),
    button("&Browse...", 111, 184, 142, 84, 14),
    ltext("Command: a program or file, >Name for a submenu, or !run !edit "
          "!showdesk !arrange !desk1 !desk2 !desk3 !tasklist !about !exit "
          "!exitwin !restart. Title - is a separator; && marks the hot key.",
          -1, 8, 160, 260, 24),
    button("OK", 1, 162, 188, 50, 14),
    button("Cancel", 2, 218, 188, 50, 14),
])

ADDFAV = dialog(36, 36, 232, 84, "Add to Favourites", [
    ltext("&Title:", -1, 8, 10, 40, 8),
    edit(130, 52, 8, 172, 12),
    ltext("&Command:", -1, 8, 28, 40, 8),
    edit(131, 52, 26, 172, 12),
    ltext("A program, a document, or a command such as !run", -1,
          8, 44, 216, 8),
    button("OK", 1, 60, 62, 50, 14, default=True),
    button("Cancel", 2, 116, 62, 50, 14),
    button("&Browse...", 132, 172, 62, 52, 14),
])

BARSIZE = dialog(40, 40, 200, 92, "Bar Size", [
    ltext("Bar &height (pixels):", -1, 8, 10, 90, 8),
    edit(140, 100, 8, 40, 12),
    ltext("Bar &width (pixels):", -1, 8, 28, 90, 8),
    edit(141, 100, 26, 40, 12),
    ltext("0 = automatic: height to fit the text, width of the screen. "
          "Height 12-120.", -1, 8, 44, 184, 18),
    button("OK", 1, 8, 70, 56, 14, default=True),
    button("&Automatic", 142, 72, 70, 56, 14),
    button("Cancel", 2, 136, 70, 56, 14),
])

SETUPDLG = dialog(40, 40, 232, 140, "DeskPop Setup", [
    ltext("Install DeskPop in this &folder:", -1, 8, 8, 160, 8),
    edit(201, 8, 19, 216, 12),
    (C_BUTTON, "&Replace Program Manager (SYSTEM.INI shell=)", 202,
     8, 38, 216, 10, CHILD | BS_AUTORADIOBUTTON | WS_GROUP | WS_TABSTOP),
    (C_BUTTON, "Run &alongside Program Manager (WIN.INI load=)", 203,
     8, 50, 216, 10, CHILD | BS_AUTORADIOBUTTON),
    (C_BUTTON, "Restart &Windows when done", 204,
     8, 66, 216, 10, CHILD | BS_AUTOCHECKBOX | WS_GROUP | WS_TABSTOP),
    ltext("", 205, 8, 82, 216, 26),
    button("&Install", 1, 8, 118, 64, 14, default=True, extra=WS_GROUP),
    button("&Uninstall", 206, 84, 118, 64, 14),
    button("Cancel", 2, 160, 118, 64, 14),
])

PROGRAMS = {
    "DESKPOP": dict(
        desc="DeskPop 1.0 - desktop menu and top bar for Windows 3.1",
        exports=["BarProc", "DeskProc", "AppProc", "RunDlgProc",
                 "EditDlgProc", "FavDlgProc", "SizeDlgProc",
                 "MsgFilterProc"],
        icon="DESKPOP", dialogs={"RUNDLG": RUNDLG, "EDITMENU": EDITMENU,
                                 "ADDFAV": ADDFAV, "BARSIZE": BARSIZE},
        heap=1024, stack=8192),
    "DPSETUP": dict(
        desc="DeskPop Setup",
        exports=["SetupDlgProc"],
        icon="SETUP", dialogs={"SETUPDLG": SETUPDLG},
        heap=1024, stack=8192),
}

RT_ICON, RT_DIALOG, RT_GROUP_ICON = 3, 5, 14


# ------------------------------------------------------------- map file
def parse_map(path):
    lines = open(path).read().splitlines()
    secs, syms, cur = {}, {}, None
    in_summary = False
    for ln in lines:
        if ln.startswith("Vstart"):
            in_summary = True
            continue
        if in_summary:
            m = re.match(r"\s*([0-9A-F]+)\s+([0-9A-F]+)\s+([0-9A-F]+)\s+"
                         r"([0-9A-F]+)\s+(\w+)\s+(\S+)", ln)
            if m:
                secs[m.group(6)] = dict(vstart=int(m.group(1), 16),
                                        start=int(m.group(2), 16),
                                        length=int(m.group(4), 16),
                                        cls=m.group(5))
                continue
            in_summary = False
        m = re.match(r"---- Section (\S+)", ln)
        if m:
            cur = m.group(1)
            continue
        if ln.startswith("---- No Section"):
            cur = None
            continue
        if cur:
            m = re.match(r"\s*([0-9A-F]+)\s+([0-9A-F]+)\s+(\S+)$", ln)
            if m:
                syms[m.group(3)] = (cur, int(m.group(2), 16))
    return secs, syms


def icon_resources(ico_path):
    ico = open(ico_path, "rb").read()
    _, _, count = struct.unpack_from("<HHH", ico, 0)
    assert count == 1
    w, h, colors, _, planes, bits, size, off = struct.unpack_from(
        "<BBBBHHII", ico, 6)
    image = ico[off:off + size]
    group = struct.pack("<HHH", 0, 1, 1) + struct.pack(
        "<BBBBHHIH", w, h, colors, 0, planes, bits, size, 1)
    return image, group


def align(buf, n=16):
    if len(buf) % n:
        buf += b"\0" * (n - len(buf) % n)
    return buf


def pstr(s):
    s = s.encode("latin-1")
    return bytes([len(s)]) + s


# --------------------------------------------------------------- linker
def link(name):
    cfg = PROGRAMS[name]
    binf = open(name + ".BIN", "rb").read()
    secs, syms = parse_map(name + ".MAP")
    t, d, s = secs[".text"], secs[".data"], secs[".bss"]
    code = binf[t["start"]:t["start"] + t["length"]].rstrip(b"\0") or b"\0"
    data = binf[d["start"]:d["start"] + d["length"]]
    dgroup = s["vstart"] + s["length"]          # data + bss
    assert d["vstart"] == 0 and t["vstart"] == 0
    assert dgroup < 0x10000 - cfg["heap"] - cfg["stack"]

    # imports
    imports = []
    for sym, (sec, val) in syms.items():
        m = re.match(r"\.\.@imp_([A-Z]+)_(\w+)$", sym)
        if m:
            assert sec == ".data"
            assert data[val:val + 4] == b"\xff\xff\0\0", sym
            imports.append((val, m.group(1), m.group(2).upper()))
    imports.sort()
    modules = []
    for _, mod, _ in imports:
        if mod not in modules:
            modules.append(mod)
    impnames = b"\0"
    modoff, fnoff = {}, {}
    for mod in modules:
        modoff[mod] = len(impnames)
        impnames += pstr(mod)
    for _, _, fn in imports:
        if fn not in fnoff:
            fnoff[fn] = len(impnames)
            impnames += pstr(fn)
    relocs = struct.pack("<H", len(imports))
    for off, mod, fn in imports:
        relocs += struct.pack("<BBHHH", 3, 2, off,
                              modules.index(mod) + 1, fnoff[fn])

    # exports
    exports = [(e, syms[e][1]) for e in cfg["exports"]]
    for e, _ in exports:
        assert syms[e][0] == ".text"
    entry = struct.pack("<BB", len(exports), 0xFF)
    for _, off in exports:
        entry += struct.pack("<BHBH", 0x03, 0x3FCD, 1, off)
    entry += b"\0"
    resnames = pstr(name) + struct.pack("<H", 0)
    for i, (e, _) in enumerate(exports, 1):
        resnames += pstr(e.upper()) + struct.pack("<H", i)
    resnames += b"\0"
    nonres = pstr(cfg["desc"]) + struct.pack("<H", 0) + b"\0"
    modref = b"".join(struct.pack("<H", modoff[m]) for m in modules)

    # resources: (type, id-or-name, bytes)
    icon_img, icon_grp = icon_resources("DESKPOP.ICO")
    res = [(RT_ICON, 1, icon_img), (RT_GROUP_ICON, cfg["icon"], icon_grp)]
    for dn, db in cfg["dialogs"].items():
        res.append((RT_DIALOG, dn, db))
    types = []
    for r in res:
        if r[0] not in types:
            types.append(r[0])

    def build_restable(offsets):
        tab = struct.pack("<H", 4)
        hdr_len = 2 + sum(8 + 12 * sum(1 for r in res if r[0] == ty)
                          for ty in types) + 2
        strs, stroff = b"", {}
        for r in res:
            if isinstance(r[1], str) and r[1] not in stroff:
                stroff[r[1]] = hdr_len + len(strs)
                strs += pstr(r[1].upper())
        for ty in types:
            items = [(i, r) for i, r in enumerate(res) if r[0] == ty]
            tab += struct.pack("<HHI", 0x8000 | ty, len(items), 0)
            for i, r in items:
                rid = stroff[r[1]] if isinstance(r[1], str) else 0x8000 | r[1]
                tab += struct.pack("<HHHHI", offsets[i] >> 4,
                                   (len(r[2]) + 15) >> 4, 0x1030, rid, 0)
        tab += struct.pack("<H", 0) + strs + b"\0"
        assert len(tab) >= hdr_len
        return tab

    # layout of the header area
    NE_OFF = 0x80
    seg_tab_len = 2 * 8
    restab_len = len(build_restable([0] * len(res)))
    o_seg = 0x40
    o_res = o_seg + seg_tab_len
    o_resn = o_res + restab_len
    o_mod = o_resn + len(resnames)
    o_imp = o_mod + len(modref)
    o_ent = o_imp + len(impnames)
    o_nonres = NE_OFF + o_ent + len(entry)
    pos = o_nonres + len(nonres)
    pos = (pos + 15) & ~15
    code_pos = pos
    pos = (pos + len(code) + 15) & ~15
    data_pos = pos
    pos = (pos + len(data) + len(relocs) + 15) & ~15
    res_pos = []
    for r in res:
        res_pos.append(pos)
        pos = (pos + len(r[2]) + 15) & ~15

    restab = build_restable(res_pos)
    assert len(restab) == restab_len
    segtab = struct.pack("<HHHH", code_pos >> 4, len(code), 0x1070,
                         len(code))
    segtab += struct.pack("<HHHH", data_pos >> 4, len(data), 0x0151, dgroup)

    hdr = struct.pack(
        "<2sBBHHI" + "H" * 16 + "IHHHBBHHHH",
        b"NE", 5, 1, o_ent, len(entry), 0,
        0x0302,                     # WINAPI app, multiple (instance) data
        2,                          # automatic data segment
        cfg["heap"], cfg["stack"],
        syms["start"][1], 1,        # IP, CS   (entry: start, segment 1)
        0, 2,                       # SP, SS   (SP 0 = loader decides)
        2, len(modules), len(nonres),
        o_seg, o_res, o_resn, o_mod, o_imp, o_nonres,
        len(exports), 4, 0, 2, 0, 0, 0, 0, 0x030A)
    assert len(hdr) == 0x40, len(hdr)

    stub_code = bytes([0x0E, 0x1F, 0xBA, 0x0E, 0x00, 0xB4, 0x09, 0xCD, 0x21,
                       0xB8, 0x01, 0x4C, 0xCD, 0x21]) + \
        b"This program requires Microsoft Windows.\r\n$"
    mz = bytearray(0x40)
    struct.pack_into("<2sHHHHHHHHHHHHH", mz, 0, b"MZ", NE_OFF, 1, 0, 4,
                     0x10, 0xFFFF, 0, 0xB8, 0, 0, 0, 0x40, 0)
    struct.pack_into("<I", mz, 0x3C, NE_OFF)
    out = bytes(mz) + stub_code
    assert len(out) <= NE_OFF
    out = out.ljust(NE_OFF, b"\0")
    out += hdr + segtab + restab + resnames + modref + impnames + entry
    assert len(out) == o_nonres
    out += nonres
    out = out.ljust(code_pos, b"\0") + code
    out = out.ljust(data_pos, b"\0") + data + relocs
    for p, r in zip(res_pos, res):
        out = out.ljust(p, b"\0") + r[2]
    out = align(out)
    open(name + ".EXE", "wb").write(out)
    print("%s.EXE: %d bytes, code %d, data %d (+bss %d = DGROUP %d), "
          "%d imports from %s, %d resources"
          % (name, len(out), len(code), len(data), s["length"], dgroup,
             len(imports), "/".join(modules), len(res)))


if __name__ == "__main__":
    for n in sys.argv[1:]:
        link(n)
