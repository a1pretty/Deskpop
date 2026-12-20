# DeskPop 1.3.4 for Windows 3.1

DeskPop is a small 16-bit desktop shell for Windows 3.1, written in assembly. It can run alongside Program Manager or replace it. It adds:

- a top bar with your menus, the active program's menus, three virtual desktops, a clock and Show Desktop;
- a bottom panel listing the running programs;
- desktop shortcuts and group windows;
- a right-click menu on the desktop.

All menus are kept in DESKPOP.INI and can be edited.

## What's in the zip

| File | What it is |
|---|---|
| `DESKPOP.EXE` | the program, ready to run (34 KB) |
| `DPSETUP.EXE` | the installer, ready to run (6 KB) |
| `DESKPOP.INI` | example menus, with the format explained |
| `DP_READ.TXT` | the full readme |
| `SOURCE\ASM` | the assembly source both EXEs are built from |

## Installing

1. Copy `DESKPOP.EXE`, `DPSETUP.EXE`, `DESKPOP.INI` and `DP_READ.TXT` into one folder. A floppy is fine.
2. In Windows, run `DPSETUP.EXE` (File › Run in Program Manager).

Setup does the following:

- **Copies DeskPop** to the folder you choose (default `C:\DESKPOP`). If that folder already has a `DESKPOP.INI`, Setup keeps it, so your menus survive an update.
- **Backs up `SYSTEM.INI`** as `SYSTEM.DPK` in the Windows folder. It does this the first time only, so the backup is always your original.
- **Sets up how DeskPop starts.** You choose one of:
  - *Replace Program Manager*: sets `shell=C:\DESKPOP\DESKPOP.EXE` in `SYSTEM.INI`.
  - *Run alongside Program Manager*: adds DeskPop to `load=` in `WIN.INI`.
- **Writes `RESTORE.BAT`** for emergencies and can restart Windows for you.

To uninstall, run `DPSETUP.EXE` again and press **Uninstall**. If Windows ever starts with no shell, type `C:\DESKPOP\RESTORE` at the DOS prompt.

## Using it

### Top bar

| Item | What it does |
|---|---|
| **Menu** | Your "start" menu: Favourites, Groups, programs, Run, Edit Menus, Bar Size, Bottom Panel, About, Exit. |
| **File Edit Search Help …** | Mac style: the active program's own menus, moved off its window onto the bar. Alt, Alt+letter and F10 open them too. With no program active, the bar shows File / Edit / View / Tools from DESKPOP.INI. |
| **1 2 3** | Three virtual desktops; the current one is highlighted. |
| **21:13** | 24-hour clock. Click it to see the date. |
| **[ ]** | Show Desktop: minimises every window on this desktop. Click again to bring them back. |

Menus stay open until you choose something or click elsewhere. Clicking the same title again, or pressing Esc, closes the menu.

### Bottom panel

The panel lists every program running on the current desktop, and the active one is shown in the selection colour.

- Click a program to bring it to the front or restore it. Click the active program to minimise it.
- Right-click a program for Move to Desktop 1/2/3, Restore, Minimize, Maximize, Add to Favourites and Close.
- The **=** button opens Panel Options: panel height (default 20), text size (default 12), and Remove Panel.
- Minimised programs live on the panel only, with no desktop icons. You can change this in Panel Options.

### Desktop

- **Right-click the desktop** for your menu: Favourites first, then New Shortcut…, Add Group to Desktop… and Align Icons to Grid.
- **Shortcuts** work like this:
  - click once to select, double-click to open, drag to move;
  - new shortcuts snap to a grid;
  - right-click one for Open, Rename…, Change Icon…, Properties… and Remove from Desktop.
- **Rename…** changes only the shortcut. A group keeps its name in Menu › Groups.
- **Change Icon…** picks an icon from any .ICO, .EXE or .DLL, for example `MORICONS.DLL`. For group shortcuts you can change only this one or all of them.
- **Group shortcuts** open a small window with the group's programs:
  - it is always wide enough for its title, with the icons on the left;
  - names that don't fit go onto two lines;
  - it closes once you start a program, or when you click anywhere outside it.

### Groups and Favourites

- **Menu › Groups** has every Program Manager group, with the same icons, working directories and "run minimised" settings. They are copied into DeskPop's own menus, and Program Manager's files are never touched. **Groups › Import from Program Manager…** copies them again.
- **Right-click any program in a menu** for Run, Add to Favourites, Add to Desktop, Copy to › group, Move to › group, and Delete.
- **Favourites** appear in Menu › Favourites and at the top of the desktop menu. To add one, right-click a program or a title bar, or use Add to Favourites…. Organise Favourites… renames and reorders them.

### Moving windows between desktops

You can move a window in two ways:

- right-click its title bar;
- open its control menu (the box at the left of the title bar, or Alt+Space).

Either way you get **Move to Desktop 1 / 2 / 3**, as well as Restore, Minimize, Maximize, Add to Favourites and Close.

## Editing the menus

**Menu › Edit Menus…** opens the menu editor. It can:

- add, replace and delete items, add separators, and move items up or down;
- browse for a program;
- make a submenu: a command such as `>Games` creates one.

You can also edit `DESKPOP.INI` by hand; changes apply on your next click.

```ini
[Menu]
1=&Favourites>Favourites      ; submenu from [Favourites]
2=-                           ; separator
3=&Notepad,notepad.exe        ; Title,command
4=&Write,write.exe|C:\DOCS    ; run in C:\DOCS (add |min to start minimised)
5=*Favourites                 ; that section's items, shown right here
```

Built-in commands:

```
!run !edit !about !showdesk !arrange !tasklist !desk1 !desk2 !desk3
!exit !exitwin !restart !addfav !editfav !barsize !importgroups !panel
!newshortcut !groupshortcut !aligngrid
```

Useful `[Settings]`:

| Setting | Meaning |
|---|---|
| `BarHeight=` / `BarWidth=` | size of the top bar (0 = automatic) |
| `ShowPanel=`, `PanelHeight=`, `PanelText=` | the bottom panel |
| `MinToPanel=` | 1 = minimised programs only on the panel |
| `MoveMenus=` | 1 = programs' menus move to the top bar |
| `KeepMenuFor=` | programs that keep their own menu bar, e.g. `WINWORD,EXCEL` |
| `FixMaximized=` | keep title bars out from under the top bar |
| `GroupIcon=` | icon for all group shortcuts |

## What's new in 1.3.4

- **Fixed:** in 1.3.3, desktop shortcuts could not be selected with one click or dragged.
- In a group window wider than its icons, the icons now sit on the left.

### Earlier 1.3.x releases

- **1.3.3:**
  - desktop shortcuts now appear after Windows restarts, and every change is written to DESKPOP.INI at once;
  - group windows close when you click outside them.
- **1.3.2:**
  - a group window closes after you start a program from it;
  - group windows are always wide enough for their title.
- **1.3.1:**
  - added Rename… and Change Icon… for shortcuts;
  - roomier group windows, with names on two lines;
  - programs use the same icons as in Program Manager.
- **1.3:**
  - desktop shortcuts and group shortcuts, the grid, Align Icons to Grid, and New Shortcut…;
  - Add to Desktop in every right-click menu.

The full history since 1.0 is in `DPCHANGE.TXT`.

## Good to know

- **Title bars under the top bar:** Windows 3.1 has no "work area", so windows can end up under the bar. With `FixMaximized=1` (the default), DeskPop moves them down. If a title bar is ever hidden, press Alt+Space, M, the arrow keys, then Enter.
- **Programs whose menus misbehave:** a program that changes its own menus while running may not show those changes on the top bar. Add it to `KeepMenuFor=`, or set `MoveMenus=0`. When DeskPop exits, every program gets its menu bar back.
- **Saving work when Windows exits:** windows on other desktops are shown again first, so programs can ask you to save.

## Building from source

You need NASM and Python 3:

```
sh SOURCE/ASM/BUILD.SH
```

`MKNE.PY` links the assembled code into Windows 3.1 (NE) executables. `ARGCHECK.PY` checks every Windows API call's stack arguments, and `NEDUMP.PY` validates the result.
