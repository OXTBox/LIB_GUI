#!/usr/bin/env python3
"""The kinds added for LIB_GENERICA (icon, radio, table, picture, progress, a slider with a lock), clicked in a hidden window of xtalk_py.

    XTALK_PY/.venv/bin/python -I tests/test_more_kinds.py [PICTURE.png]      (xvfb-run -a in front where there is no screen)

xtalk_py and LIB_THEME are looked for beside this folder; XTALK_PY names xtalk_py elsewhere. This does not run OXT or LiveCode.
"""
import os, re, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
XT = os.environ.get('XTALK_PY') or os.path.join(os.path.dirname(ROOT), 'xtalk_py')
sys.path[:0] = [XT, os.path.join(XT, 'tools')]
from run_example_xt import make_harvest                                    # noqa: E402
from xtalk.interp import Frame                                             # noqa: E402
from xtalk.parser import parse_expr                                        # noqa: E402
from xtalk.stack import StackRuntime                                       # noqa: E402
from xtalk.stack.runtime import ObjInterp                                  # noqa: E402
from xtalk.stack.view import View                                          # noqa: E402

HOST = '''script "GuiTest"
global gHeard
on openStack
   start using stack "%s/livecode/lib_gui.livecodescript"
   Gui.Glyph "plus", "50,15" & cr & "50,85" & cr & cr & "15,50" & cr & "85,50"
   Gui.Glyph "ship", "50,10" & cr & "80,85" & cr & "20,85" & cr & "50,10"
   Gui.Glyph "lock", "10,45" & cr & "90,45" & cr & "90,95" & cr & "10,95" & cr & "10,45" & cr & cr & "25,45" & cr & "25,15" & cr & "75,15" & cr & "75,45"
   if "OWN" is "-- own" then set the script of card 1 of me to "on mouseUp" & cr & "   pass mouseUp" & cr & "end mouseUp"
   Gui.Build Gui.Load("%s/gui/more_kinds.gui"), "GuiTest"
   Gui.SetTable "fleet", testRows(), "255,255,255" & cr & "255,200,0"
end openStack
function testRows
   local tOut, i
   repeat with i = 1 to 12
      put "0," & (i * 20) & ",200" & tab & "Row" && i & tab & (i * 8) & tab & i & "/2" & cr after tOut
   end repeat
   return tOut
end testRows
on guiDo pName, pValue
   put pName & "=" & pValue & cr after gHeard
end guiDo
on guiOpen pName, pRow
   put "open" && pName && pRow & cr after gHeard
end guiOpen
on guiHelp pName, pWords
   put "help" && pName && pWords & cr after gHeard
end guiHelp
on guiLocked pName
   put "locked" && pName & cr after gHeard
end guiLocked
on resizeStack pWide, pHigh
   Gui.Resize pWide, pHigh
end resizeStack
'''
bad, done = [], [0]
# xtalk_py takes this and OXT does not (error 77, "can't find object"): a line of a property needs brackets to be an object
for n, text in enumerate(open(os.path.join(ROOT, 'livecode', 'lib_gui.livecodescript'), encoding='utf-8'), 1):
    if re.search(r'^\s*set the \w+ of line [^"]* of the \w+ of ', text):
        bad.append('lib_gui line %d: brackets are missing round "line ... of the ..."' % n)


def check(what, got, want):
    done[0] += 1
    if str(got) != str(want):
        bad.append('%s: %r, not %r' % (what, got, want))


def drawn_buttons(own):
    """button, toggle, radio: drawn, one set of handlers in the card (or, when the card has its own, a script each)"""
    where = 'own card script: ' if own else ''
    with tempfile.TemporaryDirectory() as work:
        src, gui = os.path.join(work, 'GuiTest.livecodescript'), os.path.join(work, 'b.gui')
        open(gui, 'w').write('gui\t1\nwindow\tw\t300,200\tW\nbutton\tgo\t10,10,80,24\tGo\ntoggle\ton\t10,50,120,22\tOn or off\tvalue=true\nradio\ta\t10,80,80,22\tA\tgroup=g\tvalue=true\n'
                             'radio\tb\t100,80,80,22\tB\tgroup=g\nfield\ttyped\t10,120,100,22\tx\n')
        open(src, 'w').write((HOST.replace('"OWN"', '"-- own"' if own else '"no"') % (ROOT, ROOT)).replace(ROOT + '/gui/more_kinds.gui', gui))
        make_harvest(src, os.path.join(work, 'stack'))
        rt = StackRuntime(os.path.join(work, 'stack'), files_dir=os.path.join(work, 'files'), real_folders=True)
        rt.start_programs = False
        view = View(rt, hidden=True)
        rt.open()
        view.frame()
        ask = lambda e: str(ObjInterp(rt, rt.default_stack.current).ev(parse_expr(e), Frame([])))   # noqa: E731
        do = lambda t: rt.run_in(ObjInterp(rt, rt.default_stack.current), t)                       # noqa: E731

        def heard():
            t = str(rt.G.get('gheard', '')).strip()
            rt.G['gheard'] = ''
            return t
        heard()
        said = lambda what, want: check(where + what, heard(), want)       # noqa: E731
        rt.click('40,20'); said('a button', 'go=Go')
        rt.double_click('40,20'); said('two quick clicks are two', 'go=Go\ngo=Go')
        o = rt.mouse_down(40, 20); rt.mouse_move(200, 150); rt.mouse_up(200, 150, down_on=o); said('let go beside it: nothing', '')
        check(where + 'and it is out again', ask('the uGuiDown of control "go"'), 'false')
        rt.click('80,60'); said('a toggle, on its words', 'on=false'); check(where + 'its mark goes', ask('the visible of control "on_mark"'), 'false')
        rt.click('18,60'); said('on its box', 'on=true'); check(where + 'its mark is back', ask('the visible of control "on_mark"'), 'true')
        o = rt.mouse_down(18, 60); rt.mouse_move(90, 62); rt.mouse_up(90, 62, down_on=o); said('pressed on the box, let go on the words', 'on=false')
        rt.click('150,90'); said('a radio button', 'b=true'); check(where + 'the other goes out', ask('Gui.Get("a") && the visible of control "a_mark"'), 'false false')
        do('focus on field "typed"'); do('Gui.Enable "go", false'); rt.click('40,20'); said('switched off', '')
        do('Gui.Enable "go", true\nGui.Set "go", "Now"'); rt.click('40,20'); said('other words', 'go=Now')
        check(where + 'the keyboard is free after a click', ask('the focusedObject'), '')
        do('Gui.Show "a", false\nGui.Show "a", true'); check(where + 'shown again without a mark', ask('the visible of control "a_mark"'), 'false')
        check(where + 'scripts in the widgets', ask('the script of control "go" is empty'), 'false' if own else 'true')
        check(where + 'read back', 'toggle\ton\t10,50,120,22\tOn or off' in ask('Gui.FromStack("GuiTest")'), True)
        for e in list(rt.errors) + list(getattr(rt, 'load_errors', [])):
            bad.append('script error: ' + ' '.join(map(str, e))[:300])
        view.close()


for own in (False, True):
    drawn_buttons(own)
with tempfile.TemporaryDirectory() as work:
    src = os.path.join(work, 'GuiTest.livecodescript')
    open(src, 'w').write(HOST % (ROOT, ROOT))
    make_harvest(src, os.path.join(work, 'stack'))
    rt = StackRuntime(os.path.join(work, 'stack'), files_dir=os.path.join(work, 'files'), real_folders=True)
    rt.start_programs = False
    view = View(rt, hidden=True)
    rt.open()

    def ask(expr):
        f = Frame([])
        f.globals.update(rt.G.keys())
        return str(ObjInterp(rt, rt.default_stack.current).ev(parse_expr(expr), f))

    def do(text):
        rt.run_in(ObjInterp(rt, rt.default_stack.current), text)

    def heard():
        t = '\n'.join(x for x in ask('gHeard').split('\n') if not x.startswith('help')).strip()
        rt.G['gheard'] = ''
        return t

    def click(x, y):
        rt.click('%d,%d' % (x, y))

    def get(name):
        return ask('Gui.Get("%s")' % name)
    view.frame()
    check('problems', ask('Gui.Problems()'), '')
    heard()
    click(26, 46); check('a plain icon', heard(), 'plus=false'); check('stays out', get('plus'), 'false')
    click(60, 46); check('an icon that stays', heard(), 'ships=false')
    click(122, 42); check('one of a group', heard(), 'byB=true'); check('the other goes out', get('byA'), 'false')
    click(152, 44); check('inside the inset', heard(), 'late=false')
    click(138, 58); check('outside the inset', heard(), '')
    check('the inset part', ask('the rect of graphic "late"'), '144,36,160,52')
    click(290, 41); check('radio', heard(), 'large=true'); check('the other radio', get('small'), 'false')
    rt.drag((92, 81), (152, 81)); got = heard().split('\n')
    check('a drag fires on every step', len(got) > 2, True); check('and ends there', got[-1], 'growth=700')
    click(225, 81); check('the padlock', heard(), 'growthLock=true')
    click(40, 81); check('locked: stays', heard(), 'locked growth'); check('locked value', get('growth'), 700)
    click(40, 108); check('locked plain slider', (heard(), get('plain')), ('', '30'))
    do('Gui.Set "built", 80'); check('progress', get('built'), 80)
    check('its fill', ask('the width of graphic "built_fill"'), round(218 * 0.8))
    click(80, 150 + 16 * 2 + 4); check('a row', heard(), 'fleet=3')
    rt.double_click('80,190'); check('double click', heard().split('\n')[-1], 'open fleet 3')
    rt.wheel_at(80, 190, -1); click(80, 154); check('after the wheel', heard(), 'fleet=4')
    do('Gui.Set "fleet", 12'); click(80, 154); check('picked rows come into view', heard(), 'fleet=7')
    do('Gui.Enable "plus", false'); click(26, 46); check('switched off', heard(), '')
    do('Gui.Show "fleet", false'); check('hidden with its parts', ask('the visible of field "fleet_col1"'), 'false')
    do('Gui.Show "fleet", true')
    if len(sys.argv) > 1:
        view.frame(); view.snapshot(os.path.abspath(sys.argv[1]))
    do('set the width of this stack to 620\nset the height of this stack to 400'); view.frame()
    check('the table grows', ask('the rect of graphic "fleet"'), '12,150,372,316')
    check('its columns follow', ask('the right of field "fleet_col4"'), 372 - 6 if 12 * 16 > 166 else 372)
    check('the picture moves', ask('the rect of image "art"'), '400,150,600,246')
    do('set the width of this stack to 520\nset the height of this stack to 330'); view.frame()
    back = [l.split('\t') for l in ask('Gui.FromStack("GuiTest")').split('\n')]
    want = [l.rstrip('\n').split('\t') for l in open(os.path.join(ROOT, 'gui', 'more_kinds.gui')) if l[0] != '#']
    places = {r[1]: r[2] for r in back if len(r) > 2}
    for r in want[2:]:
        check('read back: ' + r[1], places.get(r[1]), r[2])
    for e in list(rt.errors) + list(getattr(rt, 'load_errors', [])):
        bad.append('script error: ' + ' '.join(map(str, e))[:300])
    view.close()
for b in bad:
    print('FAIL', b)
print('%d checks, %d wrong' % (done[0], len(bad)))
sys.exit(1 if bad else 0)
