DeskPop 1.1 - pop-up desktop menu and top bar for Windows 3.1
==============================================================

DeskPop is a small 16-bit Windows 3.1 program that keeps your programs
one click away.  It can run alongside Program Manager or replace it.

WHAT IT DOES
------------
 Right-click the desktop   A pop-up menu appears where you clicked
                           ([Desktop] section of DESKPOP.INI).

 Top bar, left to right:
   Menu      Your "start" menu, Mac OS 7.5 style ([Menu] section).
   File Edit Search Help ...
             Mac style: the menus of the program you are using.  DeskPop
             takes the menu bar off the program's window and shows all
             of its titles here; choosing a command sends it to the
             program.  Alt, Alt+letter and F10 in the program open these
             menus too.  While one of its dialogs is open they are grey.
             With no program active (e.g. on the desktop) the bar shows
             File/Edit/View/Tools from DESKPOP.INI (grey when empty).
   1 2 3     Three virtual desktops, like KDE Plasma.  The current one is
             highlighted.  Windows that are "Always on Top" (e.g. Clock)
             stay on every desktop.
   21:13     24-hour clock.  Click it to see the date for 3 seconds.
   [  ]      Minimise every window on this desktop.  Click again to bring
             them back.

BAR SIZE
--------
Menu > Bar Size... sets the bar's height and width in pixels.  0 means
automatic: tall enough for the text, as wide as the screen.  Height can
be 12 to 120; a narrower bar starts at the left of the screen.  The
change shows at once and is kept in DESKPOP.INI (BarHeight=, BarWidth=).

GROUPS
------
Menu > Groups has a submenu for every Program Manager group, with all
of its programs.  DeskPop copies them into DESKPOP.INI the first time it
starts (one [Group: name] section per group, listed in [Groups]), so they
are DeskPop's own menus: you can change them freely and Program Manager's
files are never touched.  Programs keep their working directory and
"run minimised" setting.

Groups > Import from Program Manager... copies the groups again, as they
are now in Program Manager.  This replaces the Groups menus, so changes
you made to them are lost (DeskPop asks first).

RIGHT-CLICK A PROGRAM IN A MENU
-------------------------------
Right-click any program in a DeskPop menu (Groups, Favourites, Menu, the
desktop menu) for:
   Run
   Add to Favourites
   Copy to  > a group      (adds it to that group too)
   Move to  > a group      (moves it there)
   Delete                  (asks first)
Copy and Move list the groups in Menu > Groups; the program's own group
is greyed.

FAVOURITES
----------
Your favourites are in Menu > Favourites and at the top of the desktop
right-click menu.  To add one:
 - right-click a program in any menu (e.g. in Groups) > Add to Favourites,
 - right-click a running program's title bar > Add to Favourites, or
 - Favourites > Add to Favourites... and type a title and a command (or
   Browse... for the program).
Favourites > Organise Favourites... opens the menu editor on them, to
rename, reorder or delete.

MOVING A WINDOW TO ANOTHER DESKTOP
----------------------------------
Right-click the window's title bar (or a minimised program's icon):
   Move to Desktop 1 / 2 / 3   (the current desktop is ticked)
   Restore, Minimize, Maximize
   Add to Favourites
   Close
The same "Move to Desktop" items are added to every window's control
menu (the box at the left of the title bar, or Alt+Space), so it works
from the keyboard too.  The window's own dialogs go with it.  Click the
desktop's number on the bar to go there; the moved window is in front.

MENUS
-----
Click a menu (or right-click the desktop) and let go: the menu stays
open until you choose something or click somewhere else.  Esc closes it,
and so does clicking the same title on the bar again.

EDITING THE MENUS
-----------------
Menu > Edit Menus... opens the editor:
 - choose the menu in the "Menu" list (Menu, Desktop, File, Edit, View,
   Tools and every submenu you have made);
 - type a Title and a Command, then Add (after the selected item) or
   Replace (the selected item);
 - Move Up / Move Down / Delete / Add Separator;
 - Browse... picks a program;
 - a Command of  >Games  makes a submenu called Games; choose "Games" in
   the Menu list to fill it.
Changes are saved when you press OK or switch to another menu.

You can also edit DESKPOP.INI by hand (Edit INI File... in the editor).
Changes apply on your next click.  The format is explained at the top of
DESKPOP.INI.  Built-in commands:
   !run  !edit  !about  !showdesk  !arrange  !tasklist
   !desk1  !desk2  !desk3  !exit  !exitwin  !restart

WHAT IS IN THE ZIP
------------------
 DESKPOP.EXE   the program, ready to run (12 KB)
 DPSETUP.EXE   the installer, ready to run (6 KB)
 DESKPOP.INI   example menus, with the format explained
 README.TXT    this file
 SOURCE\ASM    the assembly source the two EXEs are built from

The EXEs are written in 16-bit assembly and linked into Windows 3.1
(NE) executables by SOURCE\ASM\MKNE.PY.  To rebuild them you only need
NASM and Python 3:  sh SOURCE/ASM/BUILD.SH

INSTALLING
----------
Copy DESKPOP.EXE, DPSETUP.EXE, DESKPOP.INI and README.TXT to one folder (a
floppy is fine) and run DPSETUP.EXE from Windows (File > Run in Program
Manager).  Setup:
 - copies DeskPop to the folder you choose (default C:\DESKPOP); an
   existing DESKPOP.INI there is kept, so your menus survive an update;
 - backs up SYSTEM.INI as SYSTEM.DPK in the Windows folder (first time
   only, so it is always your original);
 - "Replace Program Manager": sets  [boot] shell=C:\DESKPOP\DESKPOP.EXE
   in SYSTEM.INI.  Quitting DeskPop then ends Windows, as with Progman.
   "Run alongside Program Manager": adds DeskPop to  load=  in WIN.INI
   and leaves shell= alone;
 - remembers your old shell= (WIN.INI, [DeskPop] OldShell=);
 - writes RESTORE.BAT in the DeskPop folder;
 - restarts Windows if the box is ticked.

Run DPSETUP.EXE again and press Uninstall to put the old shell= back and
take DeskPop out of load=.  Program Manager is still on your Menu, so
you can start Setup from there.

If Windows ever starts with no shell, at the DOS prompt type
    C:\DESKPOP\RESTORE
to copy SYSTEM.DPK back over SYSTEM.INI.  This undoes every SYSTEM.INI
change made since Setup was first run, not just DeskPop's.

MEMORY
------
DESKPOP.EXE: 7 KB of code (discardable) and a 4 KB data segment, plus a
1 KB local heap and an 8 KB stack (Windows' own dialogs run on it).
Menus are read from DESKPOP.INI and built only while they are open, then
destroyed, so nothing is held in memory between clicks.  The only resident
state is the bar itself and a list of up to 64 windows per desktop.

GOOD TO KNOW
------------
 - Windows 3.1 has no "work area", so windows could end up under the
   bar.  With FixMaximized=1 (default) DeskPop moves the active window
   down within a second so its title bar is always visible (maximised
   windows are shortened to fit).  Set it to 0 to turn this off.
   If a title bar is ever hidden: Alt+Space, M, arrow keys, Enter.

 - Menu bars on the top bar: a program that changes its own menus while
   running (recent-file lists, some MDI programs) may not show those
   changes, and a few programs may grey or tick items wrongly.  Put such
   a program in KeepMenuFor= in DESKPOP.INI, or set MoveMenus=0.  When
   DeskPop exits, every program gets its menu bar back.
 - A program that shows its own hidden window while you are on another
   desktop will appear on the current one.
 - Before Windows exits, windows on other desktops are shown again so
   programs can ask to save your work.
