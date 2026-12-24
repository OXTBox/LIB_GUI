# LIB_GUI

A window described in a small text file, one widget a line, and a library that builds it with real xTalk controls.

<!-- PICTURE SLOT: notes.gui as text beside the window it builds -->

**You need:** OXT-Beyond or another xTalk IDE, and LIB_THEME beside `LIB_GUI` (it is loaded for the colours).

**Start it:**
1. `start using stack "<path>/LIB_GUI/livecode/lib_gui.livecodescript"`
2. `put Gui.Load("<path>/LIB_GUI/gui/notes.gui") into tLayoutA`
3. `Gui.Build tLayoutA, "Notes"`, then `go stack "Notes"`

**Ask or report:** [Issues](https://github.com/OXTBox/LIB_GUI/issues) for bugs, [Discussions](https://github.com/orgs/OXTBox/discussions) for questions.

---

## More about this project

Monday, November 16, 2026. Plan: `PLAN.md`. Built so far (18 Nov): the `.gui` reader, the native face, panels, sliders, tabs, views, right-click menus (`popup`), resizing by `stick=`, and `Gui.FromStack` (a hand-laid window read out into a `.gui` file); see `NEXT.md`.

A window as a small text file (`.gui`: one widget a line), shown by any "face": real xTalk
controls here, raygui inside xt3d (LIB_RAYGUI), vector lines and Python later. Plus the GUI
Builder, the app that makes those files, so a tool window can be made, wired and run without
the old IDE. xTalk is the scripting language, from the HyperCard family.

```
gui	1
window	Notes	420,300	Notes
field	note	8,8,404,240	stick=left,top,right,bottom
button	save	8,260,100,28	Save
```

| It owns | It leaves to |
|---|---|
| the `.gui` format, the widget kinds, `Gui.*`, `guiDo`, the native face, the Builder | colours: LIB_THEME. Who and titles: LIB_USERS. raygui drawing: LIB_RAYGUI. The launcher: LIB_TOOLBAR |

## Licence

GPL-3.0 (see `LICENSE`), because the xTalk work here is built on the GPL-licensed LiveCode Community 9 engine. Copyright (c) 2026 xAction.
