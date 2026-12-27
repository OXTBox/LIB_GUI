script "lib_gui"
######################################################################################
## lib_gui (LIB_GUI, 11 17 2026): a window as a small text file (.gui, one widget a line),
## shown by a "face". This file: the format (PLAN.md stage 1), the native face (stage 2: real
## xTalk controls, coloured by LIB_THEME) and stage 3's panel, slider, tabs, view and stick=.
##   start using stack ".../LIB_GUI/livecode/lib_gui.livecodescript"
##   put Gui.Load(tFolder & "/gui/notes.gui") into tLayoutA   read and check a .gui file
##   put Gui.Problems() into tWrong                 what the last read (and build) found wrong
##   put Gui.Text(tLayoutA) into tText               the layout as text again
##   Gui.Save tLayoutA, tFile                        ... into a file
##   Gui.Build tLayoutA, "Notes"                     the native face: a themed stack, its controls
##   go stack "Notes"                                show it
##   Gui.Set "note", "hello"  /  put Gui.Get("note") into tNote
##   Gui.Show "save", false   /  Gui.Enable "save", false
##   on guiDo pName, pValue  ... end guiDo            in the window's script: a widget was used
##   Gui.Resize 700, 500                             lays the window out again by each stick=
##                                                   (a built window does it on resizeStack itself)
##   put Gui.FromStack("MyStack") into tText         a stack's card read out as .gui text (the
##   Gui.FromStackToFile "MyStack", tFile.gui        owner's hand-laid windows); only reads it
## Stage 3 kinds (native face):
##   panel   a group with a face (a filled box); widgets with in=<panel> live in it, their places
##           counting from its top left. A label shows as a small title at its top
##   slider  a scale scrollbar from min= to max= (0 and 100 by default); whole numbers unless
##           min or max has a decimal point (then 1000 steps between them). Fires when let go
##   tabs    drawn tabs (LIB_THEME's tab rule, never the native tab control) on a page; picking a
##           tab shows the widgets with tab=<tabs>:<item> and hides the rest of its pages
##   view    an empty rectangle the app draws in (the 3D picture, a map): here a placeholder face,
##           a dark box with its label in the middle. Gui.Get gives its rect now; a click fires
##           with the point inside it (x,y)
##   popup   a right-click menu (18 Nov): popup <name> <items>, on=<widget> (a right-click on that
##           widget, or on anything in that panel, opens it; without on=, a right-click anywhere
##           on the window that no other popup claims). A hidden popup-menu button, menu-rule
##           colours. Picking an item fires guiDo name, item (or do=). Gui.Popup name shows it
##           from script; Gui.Get gives the last item picked; Gui.Set gives it new items.
##           end=true adds LIB_MENU's ending (Leave comment..., Explore here..., Minimize) when
##           LIB_MENU is in use; picking one of those goes to Menu.EndPick, never to guiDo.
##           The built card gets a mouseDown handler that calls Gui.PopupClick.
## Kinds added for LIB_GENERICA (27 Dec 2026; example: gui/more_kinds.gui, test: tests/test_more_kinds.py):
##   icon      a small button with a drawn picture: glyph=<name> (Gui.Glyph, Gui.LoadGlyphs). value=true or
##             toggles=true: stays in or out. group=<name>: one of the group is in. inset=x,y,w,h: the part of
##             the place that is drawn and takes clicks. Gui.Dim name, flag greys it, but it still answers
##   radio     one of a group=<name>. guiDo name, true
##   table     rows with cols=name:width[:right],...; width * takes what is left; row=<height>. A column named
##             dot shows an r,g,b colour, one named bar a damage bar (0 to 100). Gui.SetTable name, rows, colours,
##             styles. A click fires guiDo name, row; a double click sends guiOpen name, row
##   picture   an image: file=<path, or beside the .gui file>
##   progress  how much is done, min= to max=; Gui.Set moves it
##   slider    also face=bar (drawn; Gui.SetSlider name, value, now; fires while dragged) and lock=<icon>: while
##             that icon is in, the slider stays and the window hears guiLocked name
##   panel     also face=none: holds others, but shows nothing itself
## button, toggle, radio and icon are drawn (graphics) and have no scripts: Gui.Build gives the card one set of mouse
##   handlers, which call Gui.Mouse. So they never take the keyboard. A card that has mouse handlers of its own is left
##   alone, and each of these widgets then gets a script.
##   \n in a label is a new line. size= align= color= style= are for labels. help=<words> on any drawn kind:
##   the window hears guiHelp name, words when the mouse comes to it
## Native look (dark theme): menus and choices are dark with light text when closed and switch to
## dark text while their list is open (LIB_THEME's menu rule); a list's selected line is light
## text on the hilite colour; a field's hint= shows dimmed while it is empty (Gui.Get gives empty).
## The layout array:
##   tLayoutA["gui"]                     the format's number (1)
##   tLayoutA["order"]                   the widget names, one a line, in file order
##   tLayoutA["widget"][name]["kind"]    and ["place"] (x,y,w,h as written; a window: w,h),
##                                       ["label"], ["opt"][key], ["optkeys"] (one a line, in order)
##   tLayoutA["entries"], tLayoutA["entry"][n]["name" | "raw"]   every line of the file, so
##                                       comments and lines it could not read are written back as they were
## Widgets are kept under ["widget"] (not straight under the layout, as PLAN.md section 4
## sketched) so a widget may be called "order" or "gui".
######################################################################################

constant kKinds = "window panel label button toggle choice list field text slider tabs menu view line popup icon radio table picture progress"
constant kNativeKinds = "window panel label button toggle choice list field text slider tabs menu view line popup icon radio table picture progress"
constant kTabHeight = 24
constant kOptions = "do tip hint stick in tab value min max key may theme float glyph on end group inset toggles lock face cols row file help size align color style"
constant kDrawnKinds = "icon table picture progress slider"   -- kinds with parts of their own to draw again
constant kMenuBarHeight = 28
constant kPressKinds = "button toggle radio icon"      -- drawn, without a script: the card's handlers call Gui.Mouse

local sProblems   -- what the last read found wrong, one a line; the native face adds its own
local sStack      -- long id of the window Gui.Get / Set / Show / Enable act on
local sFace       -- the face in use: "native" (the only one in this file)
local sLastFired  -- the last use a face reported: name & tab & value & tab & message
local sInGroup    -- while building: the short id of the panel (group) new controls go in
local sGlyphs     -- [name] = the lines of an icon's picture, in a box of 100 by 100 (Gui.Glyph)
local sFolder     -- the folder of the last .gui file read: a picture's file= is looked for there
local sPlainPanel -- the panel being made has no face (face=none)
local sSliding    -- the drawn slider the mouse is dragging
local sOwnClicks  -- the card being built has mouse handlers of its own: see guiCardScript
local sLastPopup  -- the last popup Gui.Popup was asked to show: name & tab & what came of it

## ---------------------------------------------------------------------------------
## The format
## ---------------------------------------------------------------------------------

function Gui.Load pFile
   local tText, tLayoutA
   if there is not a file pFile then
      put "file not found:" && pFile into sProblems
      return tLayoutA
   end if
   put textDecode(url ("binfile:" & pFile), "UTF-8") into tText
   set the itemDelimiter to "/"
   put item 1 to -2 of pFile into sFolder
   return Gui.Parse(tText)
end Gui.Load

function Gui.Problems
   return sProblems
end Gui.Problems

function Gui.Parse pText
   local tLayoutA, tLine, tN, tE, tSeenGui, tFields, tName, tWidgetA, tWhy, tKind, tIn
   put empty into sProblems
   put 1 into tLayoutA["gui"]
   put empty into tLayoutA["order"]
   put 0 into tE
   put false into tSeenGui
   replace (numToChar(13) & numToChar(10)) with numToChar(10) in pText
   replace numToChar(13) with numToChar(10) in pText
   put 0 into tN
   repeat for each line tLine in pText
      add 1 to tN
      add 1 to tE
      put tLine into tLayoutA["entry"][tE]["raw"]
      if word 1 to -1 of tLine is empty or char 1 of word 1 of tLine is "#" then next repeat
      put guiSplit(tLine) into tFields
      put line 1 of tFields into tKind
      if not tSeenGui then
         put true into tSeenGui
         if tKind is "gui" then
            if line 2 of tFields is a number then
               put line 2 of tFields into tLayoutA["gui"]
               if line 2 of tFields > 1 then
                  guiProblem tN, "format" && line 2 of tFields && "is newer than this reader (1): read as well as it can"
               end if
            else
               guiProblem tN, "the gui line has no number"
            end if
            next repeat
         else
            guiProblem tN, "the file does not start with" && quote & "gui 1" & quote & ": read as format 1"
         end if
      else if tKind is "gui" then
         guiProblem tN, "a second gui line: kept as it is"
         next repeat
      end if
      put guiWidget(tFields) into tWidgetA
      put tWidgetA["why"] into tWhy
      if tWhy is not empty then
         guiProblem tN, tWhy & ": line kept as it is, not loaded"
         next repeat
      end if
      put tWidgetA["name"] into tName
      if tName is among the lines of tLayoutA["order"] then
         guiProblem tN, "two widgets named" && quote & tName & quote & ": line kept as it is, not loaded"
         next repeat
      end if
      delete variable tWidgetA["why"]
      delete variable tWidgetA["name"]
      delete variable tWidgetA["seen"]
      put tWidgetA into tLayoutA["widget"][tName]
      if tLayoutA["order"] is empty then
         put tName into tLayoutA["order"]
      else
         put return & tName after tLayoutA["order"]
      end if
      put tName into tLayoutA["entry"][tE]["name"]
      put empty into tLayoutA["entry"][tE]["raw"]
      put tN into tLayoutA["widget"][tName]["line"]
      guiNotes tN, tName, tLayoutA["widget"][tName]
   end repeat
   put tE into tLayoutA["entries"]
   -- in= must name a panel of this file
   repeat for each line tName in tLayoutA["order"]
      put tLayoutA["widget"][tName]["opt"]["in"] into tIn
      if tIn is empty then next repeat
      if tLayoutA["widget"][tIn]["kind"] is not "panel" then
         guiProblem tLayoutA["widget"][tName]["line"], quote & tName & quote && "is in=" & tIn & ", which is not a panel of this file: placed on the window"
      end if
   end repeat
   -- tab= must name tabs of this file and one of their items
   repeat for each line tName in tLayoutA["order"]
      put tLayoutA["widget"][tName]["opt"]["tab"] into tIn
      if tIn is empty then next repeat
      put guiTabCheck(tIn, tLayoutA) into tWhy
      if tWhy is not empty then
         guiProblem tLayoutA["widget"][tName]["line"], quote & tName & quote && "is tab=" & tIn & ":" && tWhy & ": always shown"
      end if
   end repeat
   -- lock= (a slider's padlock) must name an icon or a toggle of this file
   repeat for each line tName in tLayoutA["order"]
      put tLayoutA["widget"][tName]["opt"]["lock"] into tIn
      if tIn is empty then next repeat
      if tLayoutA["widget"][tIn]["kind"] is not among the words of "icon toggle" then
         guiProblem tLayoutA["widget"][tName]["line"], quote & tName & quote && "has lock=" & tIn & ", which is not an icon or toggle of this file: it never locks"
      end if
   end repeat
   -- on= (a popup's widget) must name a widget of this file
   repeat for each line tName in tLayoutA["order"]
      put tLayoutA["widget"][tName]["opt"]["on"] into tIn
      if tIn is empty then next repeat
      if tLayoutA["widget"][tIn]["kind"] is empty or tLayoutA["widget"][tIn]["kind"] is "window" then
         guiProblem tLayoutA["widget"][tName]["line"], quote & tName & quote && "is on=" & tIn & ", which is not a widget of this file: a right-click anywhere opens it"
      end if
   end repeat
   return tLayoutA
end Gui.Parse

-- what is wrong with a tab=<tabs>:<item> (empty when nothing)
private function guiTabCheck pTab, pLayoutA
   local tStrip, tItem
   if ":" is not in pTab then return "it needs <tabs>:<item>"
   put char 1 to offset(":", pTab) - 1 of pTab into tStrip
   put char offset(":", pTab) + 1 to -1 of pTab into tItem
   if pLayoutA["widget"][tStrip]["kind"] is not "tabs" then return tStrip && "is not tabs of this file"
   if tItem is not among the lines of guiItems(pLayoutA["widget"][tStrip]["label"]) then return tItem && "is not one of its tabs"
   return empty
end guiTabCheck

-- one line's fields (tabs between them, empty ones skipped), one a line
private function guiSplit pLine
   local tField, tOut
   set the itemDelimiter to tab
   repeat for each item tField in pLine
      put word 1 to -1 of tField into tField
      if tField is empty then next repeat
      put tField & return after tOut
   end repeat
   delete the last char of tOut
   return tOut
end guiSplit

-- the fields of one line as a widget; ["why"] says what makes it unreadable
private function guiWidget pFields
   local tW, tField, tKey, tPlace, tN, tWant
   put line 1 of pFields into tW["kind"]
   put line 2 of pFields into tW["name"]
   if tW["name"] is empty or guiIsPlace(tW["name"]) or "=" is in tW["name"] then
      put tW["kind"] && "has no name" into tW["why"]
      return tW
   end if
   put empty into tW["optkeys"]
   put 2 into tN
   repeat for each line tField in line 3 to -1 of pFields
      if "=" is in tField then
         put char 1 to offset("=", tField) - 1 of tField into tKey
         if tKey is empty or the number of words of tKey is not 1 then
            put "an option with no name (" & tField & ")" into tW["why"]
            return tW
         end if
         if tKey is among the lines of tW["optkeys"] then
            put "option" && tKey && "given twice" into tW["why"]
            return tW
         end if
         put char offset("=", tField) + 1 to -1 of tField into tW["opt"][tKey]
         put tKey & return after tW["optkeys"]
      else if guiIsNumberList(tField) then
         if tW["place"] is not empty then
            put "two places (" & tW["place"] & " and " & tField & ")" into tW["why"]
            return tW
         end if
         put 4 into tWant
         if tW["kind"] is "window" then put 2 into tWant
         set the itemDelimiter to comma
         if the number of items of tField is not tWant then
            put "a place needs" && tWant && "numbers (" & tField & ")" into tW["why"]
            return tW
         end if
         put tField into tW["place"]
      else
         if tW["seen"] is true then
            put "two labels (" & tW["label"] & " and " & tField & ")" into tW["why"]
            return tW
         end if
         put tField into tW["label"]
         put true into tW["seen"]
      end if
   end repeat
   if tW["optkeys"] is not empty then delete the last char of tW["optkeys"]
   return tW
end guiWidget

-- notes that do not stop a widget loading
private command guiNotes pLine, pName, pWidgetA
   local tKey
   if pWidgetA["kind"] is not among the words of kKinds then
      guiProblem pLine, "unknown kind" && quote & pWidgetA["kind"] & quote && "(" & pName & "): kept, faces skip it"
   else if pWidgetA["place"] is empty and pWidgetA["kind"] is not among the words of "window menu popup" then
      guiProblem pLine, quote & pName & quote && "has no place: faces put it at the top left"
   end if
   repeat for each line tKey in pWidgetA["optkeys"]
      if tKey is among the words of kOptions then next repeat
      if tKey begins with "x-" then next repeat
      guiProblem pLine, "unknown option" && quote & tKey & quote && "(" & pName & "): kept, faces ignore it"
   end repeat
end guiNotes

private command guiProblem pLine, pWhat
   if sProblems is not empty then put return after sProblems
   if pLine is 0 or pLine is empty then
      put pWhat after sProblems
   else
      put "line" && pLine & ":" && pWhat after sProblems
   end if
end guiProblem

-- two or more whole numbers with commas between: a place, or a place written wrong
private function guiIsNumberList pField
   replace space with empty in pField
   return matchText(pField, "^-?[0-9]+(,-?[0-9]+)+$")
end guiIsNumberList

private function guiIsPlace pField
   return guiIsNumberList(pField)
end guiIsPlace

-- the layout as text: the kind, the name, the place, the label, then the options in their order;
-- comments, blank lines and lines it could not read come back as they were
function Gui.Text pLayoutA
   local tOut, tE, tName, tDone, tHasGui, tFields
   put false into tHasGui
   repeat with tE = 1 to pLayoutA["entries"]
      put pLayoutA["entry"][tE]["name"] into tName
      if tName is empty then
         put pLayoutA["entry"][tE]["raw"] & return after tOut
         put guiSplit(pLayoutA["entry"][tE]["raw"]) into tFields
         if line 1 of tFields is "gui" then
            put true into tHasGui
         end if
      else if pLayoutA["widget"][tName]["kind"] is not empty then
         put guiLine(tName, pLayoutA["widget"][tName]) & return after tOut
         put tName & return after tDone
      end if
   end repeat
   -- widgets added since the file was read
   repeat for each line tName in pLayoutA["order"]
      if tName is among the lines of tDone then next repeat
      if pLayoutA["widget"][tName]["kind"] is empty then next repeat
      put guiLine(tName, pLayoutA["widget"][tName]) & return after tOut
   end repeat
   if not tHasGui then
      if pLayoutA["gui"] is empty then
         put "gui" & tab & 1 & return before tOut
      else
         put "gui" & tab & pLayoutA["gui"] & return before tOut
      end if
   end if
   if char -1 of tOut is return then delete char -1 of tOut
   return tOut
end Gui.Text

private function guiLine pName, pWidgetA
   local tOut, tKey
   put pWidgetA["kind"] & tab & pName into tOut
   if pWidgetA["place"] is not empty then put tab & pWidgetA["place"] after tOut
   if pWidgetA["label"] is not empty then put tab & pWidgetA["label"] after tOut
   repeat for each line tKey in pWidgetA["optkeys"]
      put tab & tKey & "=" & pWidgetA["opt"][tKey] after tOut
   end repeat
   return tOut
end guiLine

command Gui.Save pLayoutA, pFile
   put textEncode(Gui.Text(pLayoutA) & return, "UTF-8") into url ("binfile:" & pFile)
   return the result
end Gui.Save

## ---------------------------------------------------------------------------------
## Faces
## ---------------------------------------------------------------------------------

function Gui.Face
   if sFace is empty then return "native"
   return sFace
end Gui.Face

command Gui.UseFace pName
   if pName is not "native" then
      guiProblem 0, "face" && quote & pName & quote && "is not in this library yet: the native face is used"
      put "native" into pName
   end if
   put pName into sFace
end Gui.UseFace

## ---------------------------------------------------------------------------------
## The native face: a stack and real xTalk controls, coloured by LIB_THEME
## ---------------------------------------------------------------------------------

-- builds pStack from the layout (makes the stack when there is none; a stack that exists keeps
-- its script). pScript, when given, becomes the new stack's script (its guiDo and do= handlers);
-- the house closeStackRequest is added to it when missing. The stack is not shown: go to it.
command Gui.Build pLayoutA, pStack, pScript
   local tWin, tW, tH, tTheme, tName, tWidgetA, tCard, tMenuX, tObj, tKind, tTitle, tAbsA, tIn, n
   put empty into tWin
   repeat for each line tName in pLayoutA["order"]
      if pLayoutA["widget"][tName]["kind"] is "window" then
         put tName into tWin
         exit repeat
      end if
   end repeat
   if pStack is empty then put tWin into pStack
   if pStack is empty then put "GuiWindow" into pStack
   put 400 into tW
   put 300 into tH
   if tWin is not empty and pLayoutA["widget"][tWin]["place"] is not empty then
      set the itemDelimiter to comma
      put item 1 of pLayoutA["widget"][tWin]["place"] into tW
      put item 2 of pLayoutA["widget"][tWin]["place"] into tH
   end if
   put pLayoutA["widget"][tWin]["opt"]["theme"] into tTheme
   if tTheme is empty then put "dark" into tTheme
   guiUseTheme tTheme

   lock screen
   lock messages
   Theme.Begin
   if there is not a stack pStack then
      create stack pStack
      put pScript into tObj
      if tObj is empty then put "-- built by lib_gui from a .gui file" into tObj
      if not (tObj contains "on closeStackRequest") then
         put return & "on closeStackRequest" & return & "   set the destroyStack of this stack to true" & return \
               & "   close stack (the mainStack of this stack)" & return & "end closeStackRequest" after tObj
      end if
      -- stick=: an app with its own resizeStack calls Gui.Resize in it
      if not (tObj contains "on resizeStack") then
         put return & "on resizeStack pNewWidth, pNewHeight" & return & "   Gui.Window the short name of me" & return \
               & "   Gui.Resize pNewWidth, pNewHeight" & return & "   pass resizeStack" & return & "end resizeStack" after tObj
      end if
      set the script of stack pStack to tObj
      if the result is not empty then guiProblem 0, "native: the window script does not compile:" && the result
   end if
   set the destroyStack of stack pStack to true
   set the width of stack pStack to tW
   set the height of stack pStack to tH
   set the resizable of stack pStack to true
   set the uGuiSize of stack pStack to tW & comma & tH
   put the label of stack pStack into tTitle
   if tWin is not empty then
      put guiTitle(pLayoutA["widget"][tWin]["label"], tWin) into tTitle
      set the label of stack pStack to tTitle
      guiWindowOptions pStack, pLayoutA["widget"][tWin]
   end if
   put the long id of stack pStack into sStack
   set the defaultStack to pStack
   put the long id of card 1 of stack pStack into tCard
   guiCardScript tCard
   put 0 into tMenuX
   put guiAbsRects(pLayoutA) into tAbsA
   repeat for each line tName in guiBuildOrder(pLayoutA)
      put pLayoutA["widget"][tName] into tWidgetA
      put tWidgetA["kind"] into tKind
      if tKind is "window" then next repeat
      if tKind is not among the words of kNativeKinds then
         guiProblem tWidgetA["line"], "native: does not draw" && tKind && "yet (" & tName & "): skipped"
         next repeat
      end if
      if there is a control tName of tCard then delete control tName of tCard
      put empty into sInGroup
      put tWidgetA["opt"]["in"] into tIn
      if tIn is not empty and tKind is among the words of "menu tabs" then
         guiProblem tWidgetA["line"], "native:" && tKind && "in a panel not done yet (" & tName & "): placed on the window"
      else if tIn is not empty and there is a group tIn of tCard then
         put the short id of group tIn of tCard into sInGroup
      end if
      if tKind is "menu" then
         if tMenuX is 0 then
            Theme.MenuBar pStack, 0, 0, tW, kMenuBarHeight
            put the result into tObj
            set the uGuiPart of tObj to "bar"
            set the uGuiStick of tObj to "left,top,right"
            put 4 into tMenuX
         end if
         guiMakeMenu tName, tWidgetA, tMenuX
         add the result + 2 to tMenuX
      else
         put tAbsA[tName] into tWidgetA["abs"]
         guiMake tName, tWidgetA
      end if
   end repeat
   put empty into sInGroup
   guiPopupCard tCard, pLayoutA
   guiKeepRects tCard
   Theme.ApplyStack pStack
   guiAfterTheme tCard
   -- each tabs shows its first page (or its value=)
   repeat with n = 1 to the number of controls of tCard
      put the long id of control n of tCard into tObj
      if the uGuiKind of tObj is "tabs" then
         guiTabShow tObj, the uGuiValue of tObj
      end if
   end repeat
   Theme.End
   unlock messages
   unlock screen
   return sStack
end Gui.Build

-- every widget's place on the window (left,top,right,bottom): one in=<panel> counts from the panel
private function guiAbsRects pLayoutA
   local tName, tOutA, tRect, tIn, tPlace, n
   repeat for each line tName in pLayoutA["order"]
      put guiRect(pLayoutA["widget"][tName]["place"], pLayoutA["widget"][tName]["kind"]) into tRect
      put pLayoutA["widget"][tName]["opt"]["in"] into tIn
      put 0 into n
      repeat while tIn is not empty and n < 10
         if pLayoutA["widget"][tIn]["kind"] is not "panel" then exit repeat
         put guiRect(pLayoutA["widget"][tIn]["place"], "panel") into tPlace
         put guiShift(tRect, item 1 of tPlace, item 2 of tPlace) into tRect
         put pLayoutA["widget"][tIn]["opt"]["in"] into tIn
         add 1 to n
      end repeat
      put tRect into tOutA[tName]
   end repeat
   return tOutA
end guiAbsRects

-- a rect moved by pDX, pDY
private function guiShift pRect, pDX, pDY
   set the itemDelimiter to comma
   return (item 1 of pRect + pDX) & comma & (item 2 of pRect + pDY) & comma & (item 3 of pRect + pDX) & comma & (item 4 of pRect + pDY)
end guiShift

-- the order controls are made in: tabs (their page lies under what is put on it), then panels,
-- a panel before the panels in it, then the rest as the file has them
private function guiBuildOrder pLayoutA
   local tName, tOut, tDepthA, tIn, n, tDepth, tMax, tRest
   put 0 into tMax
   repeat for each line tName in pLayoutA["order"]
      switch pLayoutA["widget"][tName]["kind"]
         case "tabs"
            put tName & return after tOut
            break
         case "panel"
            put 0 into n
            put pLayoutA["widget"][tName]["opt"]["in"] into tIn
            repeat while tIn is not empty and n < 10
               if pLayoutA["widget"][tIn]["kind"] is not "panel" then exit repeat
               add 1 to n
               put pLayoutA["widget"][tIn]["opt"]["in"] into tIn
            end repeat
            put tName & return after tDepthA[n]
            put max(tMax, n) into tMax
            break
         default
            put tName & return after tRest
      end switch
   end repeat
   repeat with tDepth = 0 to tMax
      put tDepthA[tDepth] after tOut
   end repeat
   return tOut & tRest
end guiBuildOrder

-- each control's place when built (a line: its two points), kept for Gui.Resize
private command guiKeepRects pCard
   local n, tObj
   repeat with n = 1 to the number of controls of pCard
      put the long id of control n of pCard into tObj
      if the uGuiKind of tObj is empty and the uGuiPart of tObj is empty then next repeat
      if the uGuiPart of tObj is "drawn" then next repeat      -- follows its widget (guiRedraw)
      if the uGuiRect of tObj is not empty then next repeat
      if the uGuiKind of tObj is "line" then
         set the uGuiRect of tObj to guiPointsRect(the points of tObj)
      else
         set the uGuiRect of tObj to the rect of tObj
      end if
   end repeat
end guiKeepRects

private function guiPointsRect pPoints
   return line 1 of pPoints & comma & line 2 of pPoints
end guiPointsRect

-- loads LIB_THEME (next to LIB_GUI) when it is not in use yet, and the window's theme
private command guiUseTheme pTheme
   local tPath
   if "lib_theme" is not among the lines of the stacksInUse then
      put guiFolder() into tPath
      set the itemDelimiter to "/"
      put item 1 to -2 of tPath & "/LIB_THEME/livecode/lib_theme.livecodescript" into tPath
      start using stack tPath
   end if
   Theme.Use pTheme
   if the result is not empty then
      guiProblem 0, "native:" && the result & ": dark used"
      Theme.Use "dark"
   end if
end guiUseTheme

-- the LIB_GUI folder (this script is in its livecode/ folder)
private function guiFolder
   local tPath
   put the effective filename of stack "lib_gui" into tPath
   set the itemDelimiter to "/"
   return item 1 to -3 of tPath
end guiFolder

-- the window's title comes from LIB_USERS when it is in use (never built by hand)
private function guiTitle pLabel, pName
   local tWhat
   put pLabel into tWhat
   if tWhat is empty then put pName into tWhat
   if "LIB_USERS" is among the lines of the stacksInUse then
      return Users.Title(tWhat)
   end if
   return "FOR OWNER |" && tWhat
end guiTitle

private command guiWindowOptions pStack, pWidgetA
   local tMin
   put pWidgetA["opt"]["min"] into tMin
   set the itemDelimiter to comma
   if the number of items of tMin is 2 then
      if item 1 of tMin is an integer and item 2 of tMin is an integer then
         set the minWidth of stack pStack to item 1 of tMin
         set the minHeight of stack pStack to item 2 of tMin
      end if
   end if
   set the uGuiKind of stack pStack to "window"
   set the uGuiOptions of stack pStack to guiOptsLine(pWidgetA)
   if pWidgetA["opt"]["float"] is not empty then
      guiProblem pWidgetA["line"], "native: float=" & pWidgetA["opt"]["float"] && "not done yet"
   end if
end guiWindowOptions

-- x,y,w,h -> left,top,right,bottom (no place: top left, a usual size)
private function guiRect pPlace, pKind
   local tX, tY, tW, tH
   set the itemDelimiter to comma
   if pPlace is empty then
      put 8 into tX
      put 8 into tY
      put 100 into tW
      put 24 into tH
   else
      put item 1 of pPlace into tX
      put item 2 of pPlace into tY
      put item 3 of pPlace into tW
      put item 4 of pPlace into tH
   end if
   if pKind is not "line" then
      put max(tW, 1) into tW
      put max(tH, 1) into tH
   end if
   return tX & comma & tY & comma & (tX + tW) & comma & (tY + tH)
end guiRect

-- a label's items: "|" between them
private function guiItems pLabel
   replace "|" with return in pLabel
   return pLabel
end guiItems

private command guiMakeMenu pName, pWidgetA, pX
   local tB, tW
   reset the templateButton
   create button pName
   put it into tB
   set the style of tB to "menu"
   set the menuMode of tB to "pulldown"
   set the label of tB to pName
   set the text of tB to guiItems(pWidgetA["label"])
   put max(48, 9 * the number of chars of pName + 20) into tW
   set the rect of tB to pX, 2, pX + tW, kMenuBarHeight - 2
   set the script of tB to guiMenuScript()
   guiTag tB, "menu", pName, pWidgetA
   return tW
end guiMakeMenu

-- a new control of pType on the current card, or in the panel being built (sInGroup)
private function guiNew pType, pName
   local tGid
   put sInGroup into tGid
   switch pType
      case "button"
         if tGid is empty then
            create button pName
         else
            create button pName in group id tGid
         end if
         break
      case "field"
         if tGid is empty then
            create field pName
         else
            create field pName in group id tGid
         end if
         break
      case "graphic"
         if tGid is empty then
            create graphic pName
         else
            create graphic pName in group id tGid
         end if
         break
      case "scrollbar"
         if tGid is empty then
            create scrollbar pName
         else
            create scrollbar pName in group id tGid
         end if
         break
      case "image"
         if tGid is empty then
            create image pName
         else
            create image pName in group id tGid
         end if
         break
      case "group"
         if tGid is empty then
            create group pName
         else
            create group pName in group id tGid
         end if
         break
   end switch
   return it
end guiNew

private command guiMake pName, pWidgetA
   local tKind, tObj, tRect, tValue, tScript, tLabel, tPart
   put pWidgetA["kind"] into tKind
   put pWidgetA["abs"] into tRect
   if tRect is empty then put guiRect(pWidgetA["place"], tKind) into tRect
   put guiInset(tRect, pWidgetA["opt"]["inset"]) into tRect
   put pWidgetA["opt"]["value"] into tValue
   put pWidgetA["label"] into tLabel
   reset the templateButton
   reset the templateField
   reset the templateGraphic
   switch tKind
      case "label"
         put guiNew("field", pName) into tObj
         set the rect of tObj to tRect
         set the lockText of tObj to true
         set the traversalOn of tObj to false
         set the dontWrap of tObj to true
         replace "\n" with return in tLabel
         set the text of tObj to tLabel
         break
      case "button"
         put guiBase(pName, tRect) into tObj
         set the lineSize of tObj to 0
         set the label of tObj to tLabel
         set the showName of tObj to true
         break
      case "toggle"
         put guiMakeTick(pName, tRect, tLabel, tKind) into tObj
         set the uGuiValue of tObj to (tValue is true)
         break
      case "choice"
         put guiNew("button", pName) into tObj
         set the style of tObj to "menu"
         set the menuMode of tObj to "option"
         set the rect of tObj to tRect
         set the text of tObj to guiItems(tLabel)
         if tValue is not empty and tValue is among the lines of guiItems(tLabel) then
            set the menuHistory of tObj to lineOffset(tValue, guiItems(tLabel))
         else
            set the menuHistory of tObj to 1
         end if
         put guiMenuScript() into tScript
         break
      case "list"
         put guiNew("field", pName) into tObj
         set the rect of tObj to tRect
         set the listBehavior of tObj to true
         set the lockText of tObj to true
         set the dontWrap of tObj to true
         set the vScrollbar of tObj to true
         set the text of tObj to guiItems(tLabel)
         if tValue is not empty and tValue is among the lines of the text of tObj then
            set the hilitedLines of tObj to lineOffset(tValue, the text of tObj)
         end if
         put "on mouseUp" & return & "   Gui.ListMark the long id of me" & return & "   Gui.Fire the long id of me" & return & "end mouseUp" & return \
               & "on selectionChanged" & return & "   Gui.ListMark the long id of me" & return & "end selectionChanged" into tScript
         break
      case "field"
         put guiNew("field", pName) into tObj
         set the rect of tObj to tRect
         set the dontWrap of tObj to true
         set the autoTab of tObj to true
         if tValue is not empty then
            set the text of tObj to tValue
         else
            set the text of tObj to tLabel
         end if
         guiHintStart tObj, pWidgetA["opt"]["hint"]
         put "on returnInField" & return & "   Gui.Fire the long id of me" & return & "end returnInField" & return \
               & guiFieldScript() into tScript
         break
      case "text"
         put guiNew("field", pName) into tObj
         set the rect of tObj to tRect
         set the vScrollbar of tObj to true
         if tValue is not empty then
            set the text of tObj to tValue
         else
            set the text of tObj to tLabel
         end if
         guiHintStart tObj, pWidgetA["opt"]["hint"]
         put guiFieldScript() into tScript
         break
      case "line"
         put guiNew("graphic", pName) into tObj
         set the style of tObj to "line"
         set the itemDelimiter to comma
         set the points of tObj to (item 1 to 2 of tRect) & return & (item 3 to 4 of tRect)
         set the foregroundColor of tObj to Theme.Get("dim")
         set the uThemeSkip of tObj to true
         break
      case "panel"
         put (pWidgetA["opt"]["face"] is "none") into sPlainPanel
         put guiMakePanel(pName, tRect, tLabel) into tObj
         break
      case "slider"
         if pWidgetA["opt"]["face"] is "bar" then
            put guiMakeBar(pName, tRect, pWidgetA) into tObj
            put guiBarScript() into tScript
            break
         end if
         put guiNew("scrollbar", pName) into tObj
         guiSliderStart tObj, tRect, pWidgetA
         put "on mouseUp" & return & "   Gui.Fire the long id of me" & return & "end mouseUp" & return \
               & "on mouseRelease" & return & "   Gui.Fire the long id of me" & return & "end mouseRelease" into tScript
         break
      case "tabs"
         put guiMakeTabs(pName, tRect, tLabel, tValue) into tObj
         break
      case "view"
         put guiNew("graphic", pName) into tObj
         set the style of tObj to "rectangle"
         set the rect of tObj to tRect
         set the filled of tObj to true
         set the opaque of tObj to true
         set the lineSize of tObj to 1
         set the backgroundColor of tObj to Theme.Get("bg")
         set the foregroundColor of tObj to Theme.Get("dim")
         if tLabel is empty then put "view" into tLabel
         set the label of tObj to tLabel
         set the showName of tObj to true
         set the uThemeSkip of tObj to true
         put "on mouseUp" & return & "   Gui.ViewClick the long id of me" & return & "end mouseUp" into tScript
         break
      case "popup"
         put guiNew("button", pName) into tObj
         set the style of tObj to "menu"
         set the menuMode of tObj to "popup"
         set the rect of tObj to tRect
         set the visible of tObj to false
         set the uGuiOn of tObj to pWidgetA["opt"]["on"]
         set the uGuiEnd of tObj to (pWidgetA["opt"]["end"] is true)
         set the uGuiValue of tObj to empty
         guiPopupItems tObj, tLabel
         if pWidgetA["opt"]["end"] is true and not guiHasMenuLib() then
            guiProblem pWidgetA["line"], "native: end=true needs LIB_MENU in use: no ending (" & pName & ")"
         end if
         put "on menuPick pItem" & return & "   Gui.PopupPick the long id of me, pItem" & return & "end menuPick" into tScript
         break
      case "icon"
         put guiMakeIcon(pName, tRect, pWidgetA) into tObj
         break
      case "radio"
         put guiMakeTick(pName, tRect, tLabel, tKind) into tObj
         set the uGuiValue of tObj to (tValue is true)
         break
      case "table"
         put guiMakeTable(pName, tRect, pWidgetA) into tObj
         put guiTableScript() into tScript
         break
      case "picture"
         put guiNew("image", pName) into tObj
         set the lockLoc of tObj to true
         set the rect of tObj to tRect
         guiPictureFile tObj, pWidgetA["opt"]["file"]
         put "on mouseUp" & return & "   Gui.Fire the long id of me" & return & "end mouseUp" into tScript
         break
      case "progress"
         put guiMakeProgress(pName, tRect, pWidgetA) into tObj
         break
   end switch
   if tKind is among the words of kPressKinds then
      if sOwnClicks is true then                       -- the card has handlers of its own: this widget then needs a script
         put guiMouseScript("me") into tScript
         repeat for each line tPart in the uGuiParts of tObj
            set the script of tPart to tScript
         end repeat
      end if
   else if pWidgetA["opt"]["help"] is not empty and tKind is not among the words of "panel tabs popup" then
      put return & guiHelpScript() after tScript
   end if
   if tScript is not empty then set the script of tObj to tScript
   guiTag tObj, tKind, pName, pWidgetA
   guiWords tObj, tKind, pWidgetA
   guiRedraw tObj
   if pWidgetA["opt"]["in"] is not empty and sInGroup is not empty then
      set the uGuiAnchor of tObj to pWidgetA["opt"]["in"]
   end if
end guiMake

-- a panel: a group holding a face (a filled box) and, when it has a label, a small title
private function guiMakePanel pName, pRect, pLabel
   local tG, tObj, tOld
   put guiNew("group", pName) into tG
   set the lockLoc of tG to true
   set the rect of tG to pRect
   set the showBorder of tG to false
   put sInGroup into tOld
   put the short id of tG into sInGroup
   put guiNew("graphic", pName & "_face") into tObj
   set the style of tObj to "rectangle"
   set the rect of tObj to pRect
   set the filled of tObj to true
   set the opaque of tObj to true
   set the lineSize of tObj to 1
   set the backgroundColor of tObj to Theme.Get("panel")
   set the foregroundColor of tObj to Theme.Get("border")
   if sPlainPanel is true then
      set the filled of tObj to false
      set the opaque of tObj to false
      set the lineSize of tObj to 0
   end if
   guiPart tObj, "face", pName, "left,top,right,bottom"
   if pLabel is not empty then
      set the itemDelimiter to comma
      put guiNew("field", pName & "_title") into tObj
      set the rect of tObj to (item 1 of pRect + 6), (item 2 of pRect + 2), max(item 1 of pRect + 7, item 3 of pRect - 6), (item 2 of pRect + 22)
      set the lockText of tObj to true
      set the traversalOn of tObj to false
      set the dontWrap of tObj to true
      set the opaque of tObj to false
      set the showBorder of tObj to false
      set the textStyle of tObj to "bold"
      set the foregroundColor of tObj to Theme.Get("dim")
      set the text of tObj to pLabel
      guiPart tObj, "title", pName, "left,top,right"
   end if
   put tOld into sInGroup
   set the uGuiLabel of tG to pLabel
   return tG
end guiMakePanel

-- a control that is part of a widget (not one itself): coloured here, laid out with its widget
private command guiPart pObj, pPart, pAnchor, pStick
   set the uThemeSkip of pObj to true
   set the uGuiPart of pObj to pPart
   set the uGuiAnchor of pObj to pAnchor
   set the uGuiStick of pObj to pStick
end guiPart

-- a slider: a scale from min= to max=, at value= (else min=)
private command guiSliderStart pObj, pRect, pWidgetA
   local tMin, tMax, tValue
   put pWidgetA["opt"]["min"] into tMin
   put pWidgetA["opt"]["max"] into tMax
   if tMin is not a number then put 0 into tMin
   if tMax is not a number then put 100 into tMax
   if tMax < tMin then put tMin into tMax
   set the style of pObj to "scale"
   set the rect of pObj to pRect
   set the showValue of pObj to false
   set the uGuiMin of pObj to tMin
   set the uGuiMax of pObj to tMax
   -- a scrollbar holds whole numbers: a slider with fractions runs 0..1000 inside
   set the uGuiWhole of pObj to not ("." is in tMin or "." is in tMax)
   if the uGuiWhole of pObj is true then
      set the startValue of pObj to tMin
      set the endValue of pObj to tMax
   else
      set the startValue of pObj to 0
      set the endValue of pObj to 1000
   end if
   put pWidgetA["opt"]["value"] into tValue
   if tValue is not a number then put tMin into tValue
   guiSliderSet pObj, tValue
end guiSliderStart

private command guiSliderSet pObj, pValue
   local tMin, tMax
   put the uGuiMin of pObj into tMin
   put the uGuiMax of pObj into tMax
   put max(tMin, min(tMax, pValue)) into pValue
   if the uGuiWhole of pObj is true then put round(pValue) into pValue
   set the uGuiValue of pObj to pValue
   if the uGuiFace of pObj is "bar" then
      guiRedraw pObj
      exit guiSliderSet
   end if
   if the uGuiWhole of pObj is true then
      set the thumbPosition of pObj to round(pValue)
   else if tMax > tMin then
      set the thumbPosition of pObj to round(1000 * (pValue - tMin) / (tMax - tMin))
   else
      set the thumbPosition of pObj to 0
   end if
end guiSliderSet

private function guiSliderGet pObj
   local tMin, tMax
   if the uGuiFace of pObj is "bar" then return the uGuiValue of pObj
   if the uGuiWhole of pObj is true then return round(the thumbPosition of pObj)
   put the uGuiMin of pObj into tMin
   put the uGuiMax of pObj into tMax
   return tMin + (tMax - tMin) * (the thumbPosition of pObj) / 1000
end guiSliderGet

-- tabs: a page (a filled box, named as the widget) with LIB_THEME's drawn tabs along its top
private function guiMakeTabs pName, pRect, pLabel, pValue
   local tPage, tItems, tTabW, tItem, tMost, n, tF, tL, tT, tR, tB
   set the itemDelimiter to comma
   put item 1 of pRect into tL
   put item 2 of pRect into tT
   put item 3 of pRect into tR
   put item 4 of pRect into tB
   put guiItems(pLabel) into tItems
   if tItems is empty then put "1" into tItems
   put guiNew("graphic", pName) into tPage
   set the style of tPage to "rectangle"
   set the rect of tPage to tL, (tT + kTabHeight - 1), tR, max(tT + kTabHeight, tB)
   set the filled of tPage to true
   set the opaque of tPage to true
   set the lineSize of tPage to 1
   set the backgroundColor of tPage to Theme.Get("panel")
   set the foregroundColor of tPage to Theme.Get("border")
   set the uThemeSkip of tPage to true
   put 0 into tMost
   repeat for each line tItem in tItems
      put max(tMost, the number of chars of tItem) into tMost
   end repeat
   put min(8 * tMost + 28, max(40, (tR - tL) div the number of lines of tItems)) into tTabW
   put 1 into n
   repeat while there is a field ("tab_" & pName & "_" & n)
      delete field ("tab_" & pName & "_" & n)
      add 1 to n
   end repeat
   Theme.TabStrip pName, tItems, tL, tT, tTabW, kTabHeight
   put 1 into n
   repeat while there is a field ("tab_" & pName & "_" & n)
      put the long id of field ("tab_" & pName & "_" & n) into tF
      set the script of tF to "on mouseDown pButton" & return & "   if pButton is 3 then pass mouseDown" & return & "   Gui.TabPick the long id of me" & return & "end mouseDown"
      guiPart tF, "tab", pName, "left,top"
      add 1 to n
   end repeat
   set the uGuiItems of tPage to tItems
   if pValue is not among the lines of tItems then put line 1 of tItems into pValue
   set the uGuiValue of tPage to pValue
   return tPage
end guiMakeTabs

-- what every control carries, so the layout can be read back out of the built stack
private command guiTag pObj, pKind, pName, pWidgetA
   set the uGuiKind of pObj to pKind
   set the uGuiName of pObj to pName
   set the uGuiDo of pObj to pWidgetA["opt"]["do"]
   set the uGuiSent of pObj to empty
   set the uGuiStick of pObj to pWidgetA["opt"]["stick"]
   set the uGuiTab of pObj to pWidgetA["opt"]["tab"]
   set the uGuiGroup of pObj to pWidgetA["opt"]["group"]
   set the uGuiLock of pObj to pWidgetA["opt"]["lock"]
   set the uGuiHelp of pObj to pWidgetA["opt"]["help"]
   if pWidgetA["opt"]["inset"] is not empty then
      set the itemDelimiter to comma
      set the uGuiPlace of pObj to item 3 to 4 of pWidgetA["place"]
   end if
   set the uGuiOptions of pObj to guiOptsLine(pWidgetA)
   if pWidgetA["opt"]["tip"] is not empty then
      set the tooltip of pObj to pWidgetA["opt"]["tip"]
   else if pWidgetA["opt"]["hint"] is not empty then
      set the tooltip of pObj to pWidgetA["opt"]["hint"]
   end if
   if pWidgetA["opt"]["key"] is not empty then
      guiProblem pWidgetA["line"], "native: key=" & pWidgetA["opt"]["key"] && "not done yet (" & pName & ")"
   end if
   if pWidgetA["opt"]["may"] is not empty then
      guiProblem pWidgetA["line"], "native: may=" & pWidgetA["opt"]["may"] && "not checked yet, shown to all (" & pName & ")"
   end if
end guiTag

-- a widget's options as they are kept on its control: key=value, tabs between, in file order
private function guiOptsLine pWidgetA
   local tKey, tOpts
   repeat for each line tKey in pWidgetA["optkeys"]
      put tab & tKey & "=" & pWidgetA["opt"][tKey] after tOpts
   end repeat
   return char 2 to -1 of tOpts
end guiOptsLine

-- after Theme.ApplyStack: labels are words on the page, not boxes; menus and choices dark when
-- closed (LIB_THEME's menu rule still holds for their open list: see Gui.MenuOpen); lists show
-- their selected line in light text; a field's hint is dimmed; the menu strip is a dark bar
private command guiAfterTheme pCard
   local n, tObj, tKind
   repeat with n = 1 to the number of controls of pCard
      put the long id of control n of pCard into tObj
      put the uGuiKind of tObj into tKind
      if tKind is "label" then
         set the opaque of tObj to false
         set the showBorder of tObj to false
         if the uGuiColor of tObj is not empty then
            set the foregroundColor of tObj to the uGuiColor of tObj
         end if
      else if tKind is among the words of "list field text" then
         set the opaque of tObj to true
         set the uGuiFaceText of tObj to Theme.Get("text")
         set the uGuiHintColor of tObj to Theme.Get("dim")
         if tKind is "list" then
            set the uGuiListText of tObj to guiHiliteText()
            Gui.ListMark tObj
         else if the uGuiHintOn of tObj is true then
            set the foregroundColor of tObj to Theme.Get("dim")
         end if
      else if tKind is among the words of "menu choice" then
         -- the menu rule: the open list is drawn on a light background in the button's text
         -- colour, so the button is dark text only while its list is open
         set the uGuiListText of tObj to Theme.Get("menuText")
         set the uGuiFaceText of tObj to Theme.Get("text")
         set the foregroundColor of tObj to Theme.Get("text")
         set the backgroundColor of tObj to Theme.Get("panel")
         if tKind is "menu" then
            set the showBorder of tObj to false
         end if
      else if tKind is "popup" then
         -- only ever seen open: always the menu rule, dark text on the light list
         set the uGuiListText of tObj to Theme.Get("menuText")
         set the foregroundColor of tObj to Theme.Get("menuText")
         set the backgroundColor of tObj to Theme.Get("menuFace")
      end if
   end repeat
   if there is a graphic "Theme.MenuBar" of pCard then
      set the backgroundColor of graphic "Theme.MenuBar" of pCard to Theme.Get("panel")
      set the foregroundColor of graphic "Theme.MenuBar" of pCard to Theme.Get("panel")
   end if
end guiAfterTheme

-- the text colour of a list's selected line: the theme's hiliteText, else white
private function guiHiliteText
   if Theme.Get("hiliteText") is not empty then return Theme.Get("hiliteText")
   return "255,255,255"
end guiHiliteText

private function guiMenuScript
   return "on mouseDown" & return & "   Gui.MenuOpen the long id of me" & return & "   pass mouseDown" & return & "end mouseDown" & return \
         & "on menuPick pItem" & return & "   Gui.MenuRest the long id of me" & return & "   Gui.Fire the long id of me, pItem" & return & "end menuPick" & return \
         & "on mouseUp" & return & "   Gui.MenuRest the long id of me" & return & "end mouseUp" & return \
         & "on mouseRelease" & return & "   Gui.MenuRest the long id of me" & return & "end mouseRelease"
end guiMenuScript

private function guiFieldScript
   return "on openField" & return & "   Gui.HintOff the long id of me" & return & "end openField" & return \
         & "on closeField" & return & "   Gui.Fire the long id of me" & return & "   Gui.HintOn the long id of me" & return & "end closeField" & return \
         & "on exitField" & return & "   Gui.HintOn the long id of me" & return & "end exitField"
end guiFieldScript

-- a menu or choice is about to open its list: dark text for the light list (the menu rule)
command Gui.MenuOpen pObj
   if the uGuiListText of pObj is not empty then
      set the foregroundColor of pObj to the uGuiListText of pObj
   end if
end Gui.MenuOpen

-- its list closed: the theme's text colour again
command Gui.MenuRest pObj
   if the uGuiFaceText of pObj is not empty then
      set the foregroundColor of pObj to the uGuiFaceText of pObj
   end if
end Gui.MenuRest

-- a list's selected lines in light text (the field's hiliteColor is behind them)
command Gui.ListMark pObj
   local tLine, tColor
   put the uGuiListText of pObj into tColor
   if tColor is empty then exit Gui.ListMark
   lock screen
   set the foregroundColor of char 1 to -1 of pObj to empty
   set the itemDelimiter to comma
   repeat for each item tLine in the hilitedLines of pObj
      if tLine is an integer then
         set the foregroundColor of line tLine of pObj to tColor
      end if
   end repeat
   unlock screen
end Gui.ListMark

-- a field's hint: shown (dimmed) while the field is empty and not being typed in
private command guiHintStart pObj, pHint
   set the uGuiHint of pObj to pHint
   set the uGuiHintOn of pObj to false
   if pHint is not empty and the text of pObj is empty then
      set the text of pObj to pHint
      set the uGuiHintOn of pObj to true
   end if
end guiHintStart

-- typing starts (the field is entered): the hint goes
command Gui.HintOff pObj
   if the uGuiHintOn of pObj is not true then exit Gui.HintOff
   set the text of pObj to empty
   set the uGuiHintOn of pObj to false
   if the uGuiFaceText of pObj is not empty then
      set the foregroundColor of pObj to the uGuiFaceText of pObj
   end if
end Gui.HintOff

-- the field is left (or set) empty: the hint comes back
command Gui.HintOn pObj
   if the uGuiHint of pObj is empty then exit Gui.HintOn
   if the uGuiHintOn of pObj is true then exit Gui.HintOn
   if the text of pObj is not empty then exit Gui.HintOn
   set the text of pObj to the uGuiHint of pObj
   set the uGuiHintOn of pObj to true
   if the uGuiHintColor of pObj is not empty then
      set the foregroundColor of pObj to the uGuiHintColor of pObj
   end if
end Gui.HintOn

-- the stack a control is on
private function guiStackOf pObj
   local tObj
   put pObj into tObj
   repeat 20 times
      if word 1 of tObj is "stack" then return tObj
      put the long id of the owner of tObj into tObj
   end repeat
   return empty
end guiStackOf

-- a control was used: send guiDo pName, pValue (or the do= message with the value) to its window.
-- pValue is given by menus (the item picked); otherwise it is read from the control.
-- A field sends once for one text: return then leaving the field does not send twice.
command Gui.Fire pObj, pValue
   local tName, tKind, tDo, tStack
   put the uGuiName of pObj into tName
   put the uGuiKind of pObj into tKind
   put the uGuiDo of pObj into tDo
   -- a clicked button keeps the keyboard, and then Space presses it again with every key repeat (OXT-Beyond, 27 Dec 2026)
   if tKind is among the words of "button toggle radio choice menu slider" then focus on nothing
   if tKind is not among the words of "menu choice view popup" then put guiValueOf(pObj) into pValue
   if tKind is "slider" and the uGuiFace of pObj is not "bar" then
      if guiIsLocked(pObj) then
         guiSliderSet pObj, the uGuiValue of pObj              -- the padlock is on: back to where it was
         exit Gui.Fire
      end if
      set the uGuiValue of pObj to pValue
   end if
   if tKind is among the words of "field text" then
      if ("s" & the uGuiSent of pObj) is ("s" & pValue) then exit Gui.Fire
      set the uGuiSent of pObj to pValue
   end if
   put guiStackOf(pObj) into tStack
   put tStack into sStack
   if tDo is not empty then
      put tName & tab & pValue & tab & tDo into sLastFired
      dispatch tDo to tStack with pValue
   else
      put tName & tab & pValue & tab & "guiDo" into sLastFired
      dispatch "guiDo" to tStack with tName, pValue
   end if
end Gui.Fire

-- the last use a face reported: name, value, message (tabs between): for tests and the Builder's log
function Gui.LastFired
   return sLastFired
end Gui.LastFired

-- Gui.Get / Set / Show / Enable act on this window (Gui.Build and every use of a widget set it)
command Gui.Window pStack
   if there is a stack pStack then put the long id of stack pStack into sStack
end Gui.Window

private function guiControl pName
   local tCard, tErr
   if sStack is empty then return empty
   try
      put the long id of card 1 of sStack into tCard
   catch tErr
      return empty
   end try
   if there is not a control pName of tCard then return empty
   return the long id of control pName of tCard
end guiControl

private function guiValueOf pObj
   local tLines
   switch the uGuiKind of pObj
      case "toggle"
      case "radio"
      case "icon"
      case "progress"
         return the uGuiValue of pObj
      case "picture"
         return the uGuiFile of pObj
      case "table"
         return the uGuiPick of pObj
      case "choice"
         return the label of pObj
      case "list"
         put the hilitedLines of pObj into tLines
         if tLines is empty then return empty
         return line (item 1 of tLines) of the text of pObj
      case "field"
      case "text"
         if the uGuiHintOn of pObj is true then return empty
         return the text of pObj
      case "label"
         return the text of pObj
      case "button"
         return the label of pObj
      case "menu"
         return the text of pObj
      case "panel"
         return the uGuiLabel of pObj
      case "slider"
         return guiSliderGet(pObj)
      case "tabs"
         return the uGuiValue of pObj
      case "view"
         return the rect of pObj
      case "popup"
         return the uGuiValue of pObj
   end switch
   return empty
end guiValueOf

function Gui.Get pName
   local tObj
   put guiControl(pName) into tObj
   if tObj is empty then return empty
   return guiValueOf(tObj)
end Gui.Get

-- a list: one line that is in it selects that line; anything else becomes its lines.
-- a choice: picks the item (no menuPick is sent). menu: its items, "|" or a line between them.
command Gui.Set pName, pValue
   local tObj, tItems
   put guiControl(pName) into tObj
   if tObj is empty then return "no widget" && quote & pName & quote
   lock messages
   switch the uGuiKind of tObj
      case "toggle"
         set the uGuiValue of tObj to (pValue is true)
         guiRedraw tObj
         break
      case "radio"
      case "icon"
         if pValue is true and the uGuiGroup of tObj is not empty then
            guiOnlyOne tObj
         else
            set the uGuiValue of tObj to (pValue is true)
            guiRedraw tObj
         end if
         break
      case "progress"
         if pValue is a number then
            set the uGuiValue of tObj to pValue
            guiRedraw tObj
         end if
         break
      case "picture"
         guiPictureFile tObj, pValue
         break
      case "table"
         if pValue is an integer then
            guiTablePick tObj, pValue
         else
            Gui.SetTable pName, pValue
         end if
         break
      case "choice"
         put the text of tObj into tItems
         if pValue is among the lines of tItems then
            set the menuHistory of tObj to lineOffset(pValue, tItems)
         end if
         break
      case "list"
         if the number of lines of pValue is 1 and pValue is among the lines of the text of tObj then
            set the hilitedLines of tObj to lineOffset(pValue, the text of tObj)
         else
            set the text of tObj to pValue
         end if
         Gui.ListMark tObj
         break
      case "field"
      case "text"
         if pValue is empty then
            set the text of tObj to empty
            set the uGuiHintOn of tObj to false
            Gui.HintOn tObj
         else
            Gui.HintOff tObj
            set the text of tObj to pValue
         end if
         break
      case "label"
         set the text of tObj to pValue
         break
      case "button"
         set the label of tObj to pValue
         break
      case "menu"
         set the text of tObj to guiItems(pValue)
         break
      case "panel"
         set the uGuiLabel of tObj to pValue
         if there is a field (pName & "_title") of tObj then
            set the text of field (pName & "_title") of tObj to pValue
         end if
         break
      case "slider"
         if pValue is a number then
            guiSliderSet tObj, pValue
         end if
         break
      case "tabs"
         if pValue is among the lines of the uGuiItems of tObj then
            guiTabShow tObj, pValue
         end if
         break
      case "view"
         set the label of tObj to pValue
         break
      case "popup"
         replace return with "|" in pValue
         guiPopupItems tObj, pValue
         break
   end switch
   unlock messages
   return empty
end Gui.Set

command Gui.Show pName, pFlag
   local tObj
   put guiControl(pName) into tObj
   if tObj is empty then return "no widget" && quote & pName & quote
   if the uGuiKind of tObj is "popup" then
      -- a popup's button is never shown: hiding it stops it opening
      set the enabled of tObj to (pFlag is not false)
      return empty
   end if
   set the visible of tObj to (pFlag is not false)
   guiPartsProp tObj, "visible", (pFlag is not false)
   if the uGuiKind of tObj is among the words of "table toggle radio" and pFlag is not false then guiRedraw tObj
   if the uGuiKind of tObj is "tabs" then
      guiTabParts tObj, "visible", (pFlag is not false)
      guiTabShow tObj, the uGuiValue of tObj
   end if
end Gui.Show

command Gui.Enable pName, pFlag
   local tObj
   put guiControl(pName) into tObj
   if tObj is empty then return "no widget" && quote & pName & quote
   set the enabled of tObj to (pFlag is not false)
   guiPartsProp tObj, "enabled", (pFlag is not false)
   guiRedraw tObj
   if the uGuiKind of tObj is "tabs" then
      guiTabParts tObj, "enabled", (pFlag is not false)
   end if
end Gui.Enable

## ---------------------------------------------------------------------------------
## Popups: right-click menus
## ---------------------------------------------------------------------------------

-- the built card answers a right-click: its mouseDown (guiCardScript) calls Gui.PopupClick. A card script with its own
-- mouseDown is left alone (and noted): call Gui.PopupClick pButton, the long id of the target in it
private command guiPopupCard pCard, pLayoutA
   local tName, tHas, tScript
   put false into tHas
   repeat for each line tName in pLayoutA["order"]
      if pLayoutA["widget"][tName]["kind"] is "popup" then put true into tHas
   end repeat
   if not tHas then exit guiPopupCard
   put the script of pCard into tScript
   if tScript contains "Gui.PopupClick" then exit guiPopupCard
   if tScript contains "on mouseDown" then
      guiProblem 0, "native: the card has its own mouseDown: call Gui.PopupClick pButton, the long id of the target in it for right-click menus"
      exit guiPopupCard
   end if
   if tScript is not empty then put return after tScript
   put "on mouseDown pButton" & return & "   Gui.PopupClick pButton, the long id of the target" & return \
         & "   pass mouseDown" & return & "end mouseDown" after tScript
   set the script of pCard to tScript
end guiPopupCard

private function guiHasMenuLib
   return "LIB_MENU" is among the lines of the stacksInUse
end guiHasMenuLib

-- a popup's items ("|" between them); with end=true and LIB_MENU in use, its ending after them
private command guiPopupItems pObj, pItems
   local tText
   set the uGuiItems of pObj to pItems
   put guiItems(pItems) into tText
   if the uGuiEnd of pObj is true and guiHasMenuLib() then
      put Menu.WithEnd(tText) into tText
   end if
   set the text of pObj to tText
end guiPopupItems

-- a popup menu's text: white in OXT-Beyond, black in LiveCode (owner, 12 Dec 2026; its background is not ours).
-- Asked just before every popup command, so a built app gets the colour of the engine it runs in.
private function guiMenuInk
   local tErr
   try
      if the version contains "Beyond" then return "255,255,255"
   catch tErr
      -- the Python window has no "the version"
   end try
   return "0,0,0"
end guiMenuInk

-- shows a popup at the mouse (from script, or a right-click). Returns empty, or why not
command Gui.Popup pName
   local tObj, tErr
   put guiControl(pName) into tObj
   if tObj is empty then return "no widget" && quote & pName & quote
   if the uGuiKind of tObj is not "popup" then return quote & pName & quote && "is not a popup"
   if the enabled of tObj is false then
      put pName & tab & "off" into sLastPopup
      return quote & pName & quote && "is off (Gui.Show or Gui.Enable false)"
   end if
   put pName & tab & "shown" into sLastPopup
   Gui.MenuOpen tObj
   try
      set the foregroundColor of tObj to guiMenuInk()
      popup tObj
   catch tErr
      -- no screen (a headless test run): nothing to show it on
      put pName & tab & "not shown:" && item 1 of line 1 of tErr into sLastPopup
      return "could not show" && quote & pName & quote && "(no screen?)"
   end try
   return empty
end Gui.Popup

-- the last popup asked for: name, then (a tab between) shown / off / not shown: for tests
function Gui.LastPopup
   return sLastPopup
end Gui.LastPopup

-- a mouse down on the built card: a right-click (pButton 3) on a widget opens the popup whose
-- on= names it, or names a panel it is in, or else the popup with no on=. Returns its name
command Gui.PopupClick pButton, pTarget
   local tCard, tObj, tWant, tName, n, tGot, tAny
   if pButton is not 3 then return empty
   if pTarget is empty or not exists(pTarget) then return empty
   put pTarget into tObj
   repeat 20 times
      if word 1 of tObj is "card" or word 1 of tObj is "stack" then exit repeat
      if the uGuiPart of tObj is not empty then
         put the uGuiAnchor of tObj & return after tWant
      else if the uGuiName of tObj is not empty then
         put the uGuiName of tObj & return after tWant
      end if
      put the long id of the owner of tObj into tObj
   end repeat
   if word 1 of tObj is "stack" then return empty
   put tObj into tCard
   put guiStackOf(tCard) into sStack
   repeat for each line tName in tWant
      repeat with n = 1 to the number of buttons of tCard
         if the uGuiKind of button n of tCard is "popup" and the uGuiOn of button n of tCard is tName then
            put the uGuiName of button n of tCard into tGot
            exit repeat
         end if
      end repeat
      if tGot is not empty then exit repeat
   end repeat
   if tGot is empty then
      repeat with n = 1 to the number of buttons of tCard
         if the uGuiKind of button n of tCard is "popup" and the uGuiOn of button n of tCard is empty then
            put the uGuiName of button n of tCard into tAny
            exit repeat
         end if
      end repeat
      put tAny into tGot
   end if
   if tGot is empty then return empty
   Gui.Popup tGot
   return tGot
end Gui.PopupClick

-- an item was picked: LIB_MENU's ending goes to Menu.EndPick (with the on= widget as the
-- target); anything else is the popup's value and fires guiDo name, item (or do=)
command Gui.PopupPick pObj, pItem
   local tOn, tTarget
   Gui.MenuRest pObj
   if the uGuiEnd of pObj is true and guiHasMenuLib() then
      if Menu.IsEnd(pItem) then
         put the uGuiOn of pObj into tOn
         put the long id of the owner of pObj into tTarget
         repeat while word 1 of tTarget is "group"
            put the long id of the owner of tTarget into tTarget
         end repeat
         if tOn is not empty and there is a control tOn of tTarget then
            put the long id of control tOn of tTarget into tTarget
         end if
         Menu.EndPick pItem, tTarget, pObj
         exit Gui.PopupPick
      end if
   end if
   set the uGuiValue of pObj to pItem
   Gui.Fire pObj, pItem
end Gui.PopupPick

## ---------------------------------------------------------------------------------
## Tabs and views
## ---------------------------------------------------------------------------------

-- a tab was clicked: show its page, then fire (once a click)
command Gui.TabPick pTab
   local tCard, tPage
   put the long id of the owner of pTab into tCard
   if there is not a graphic (the uTabStrip of pTab) of tCard then exit Gui.TabPick
   put the long id of graphic (the uTabStrip of pTab) of tCard into tPage
   if the enabled of tPage is false then exit Gui.TabPick
   guiTabShow tPage, the uTabName of pTab
   Gui.Fire tPage
end Gui.TabPick

-- the tab pItem looks selected; widgets with tab=<these tabs>:<item> show only on their page
private command guiTabShow pPage, pItem
   local tCard, tName, n, tF, tObj, tTab, tOn
   put the uGuiName of pPage into tName
   put the long id of the owner of pPage into tCard
   if pItem is not among the lines of the uGuiItems of pPage then put line 1 of the uGuiItems of pPage into pItem
   set the uGuiValue of pPage to pItem
   lock screen
   put 1 into n
   repeat while there is a field ("tab_" & tName & "_" & n) of tCard
      put the long id of field ("tab_" & tName & "_" & n) of tCard into tF
      if the uTabName of tF is pItem then
         set the backgroundColor of tF to the uOnBack of tF
         set the foregroundColor of tF to the uOnText of tF
         set the textStyle of tF to "bold"
      else
         set the backgroundColor of tF to the uOffBack of tF
         set the foregroundColor of tF to the uOffText of tF
         set the textStyle of tF to "plain"
      end if
      add 1 to n
   end repeat
   repeat with n = 1 to the number of controls of tCard
      put the long id of control n of tCard into tObj
      put the uGuiTab of tObj into tTab
      if tTab is empty or ":" is not in tTab then next repeat
      if the uGuiKind of tObj is "popup" then next repeat
      if char 1 to offset(":", tTab) - 1 of tTab is not tName then next repeat
      put char offset(":", tTab) + 1 to -1 of tTab into tTab
      put (tTab is pItem) into tOn
      set the visible of tObj to (tOn and the visible of pPage)
      guiPartsProp tObj, "visible", (tOn and the visible of pPage)
      if the uGuiKind of tObj is among the words of "toggle radio" then guiRedraw tObj      -- its mark shows only when it is on
   end repeat
   unlock screen
end guiTabShow

-- the tabs' own fields follow the page when it is hidden, shown, greyed
private command guiTabParts pPage, pProp, pFlag
   local tCard, tName, n
   put the uGuiName of pPage into tName
   put the long id of the owner of pPage into tCard
   put 1 into n
   repeat while there is a field ("tab_" & tName & "_" & n) of tCard
      if pProp is "visible" then
         set the visible of field ("tab_" & tName & "_" & n) of tCard to pFlag
      else
         set the enabled of field ("tab_" & tName & "_" & n) of tCard to pFlag
      end if
      add 1 to n
   end repeat
end guiTabParts

-- a view was clicked: fire with the point inside it (x,y from its top left)
command Gui.ViewClick pObj
   local tX, tY, tClick
   put the clickLoc into tClick
   put (item 1 of tClick) - (the left of pObj) into tX
   put (item 2 of tClick) - (the top of pObj) into tY
   Gui.Fire pObj, tX & comma & tY
end Gui.ViewClick

## ---------------------------------------------------------------------------------
## Drawn widgets: icon, radio, table, picture, progress, and the slider with face=bar.
## A drawn widget is one control that carries the name, plus parts (graphics and fields) that
## guiRedraw puts in place after every change. The parts send their clicks to the widget.
## ---------------------------------------------------------------------------------

-- a picture for icons: lines in a box of 100 by 100, an empty line between strokes
command Gui.Glyph pName, pPoints
   put pPoints into sGlyphs[pName]
end Gui.Glyph

-- many at once from a text file: name, a tab, then points "x,y x,y" with " / " between strokes
command Gui.LoadGlyphs pFile
   local tLine, tPoints
   if there is not a file pFile then return "no such file:" && pFile
   repeat for each line tLine in textDecode(url ("binfile:" & pFile), "UTF-8")
      if tLine is empty or char 1 of tLine is "#" then next repeat
      set the itemDelimiter to tab
      put item 2 of tLine into tPoints
      replace " / " with return & return in tPoints
      replace space with return in tPoints
      Gui.Glyph item 1 of tLine, tPoints
   end repeat
   return empty
end Gui.LoadGlyphs

-- the part of a place (pInset: x,y,w,h inside it) that is drawn and takes clicks
private function guiInset pRect, pInset
   local tL, tT
   if pInset is empty then return pRect
   set the itemDelimiter to comma
   put item 1 of pRect + item 1 of pInset into tL
   put item 2 of pRect + item 2 of pInset into tT
   return tL & comma & tT & comma & (tL + item 3 of pInset) & comma & (tT + item 4 of pInset)
end guiInset

-- a graphic or field that belongs to pOwner; its clicks go there
private function guiAddPart pType, pName, pSuffix
   local tObj
   if there is a control (pName & pSuffix) of card 1 of the defaultStack then delete control (pName & pSuffix) of card 1 of the defaultStack
   put guiNew(pType, pName & pSuffix) into tObj
   if pType is "graphic" then
      set the style of tObj to "rectangle"
      set the filled of tObj to true
      set the lineSize of tObj to 0
   end if
   guiPart tObj, "drawn", pName, empty
   return tObj
end guiAddPart

private command guiOwn pObj, pParts, pScript
   local tPart
   set the uGuiParts of pObj to pParts
   repeat for each line tPart in pParts
      set the uGuiOwner of tPart to pObj
      set the script of tPart to replaceText(pScript, "the long id of me", "the uGuiOwner of me")
   end repeat
end guiOwn

private function guiBase pName, pRect
   local tObj
   put guiNew("graphic", pName) into tObj
   set the style of tObj to "rectangle"
   set the filled of tObj to true
   set the lineSize of tObj to 1
   set the rect of tObj to pRect
   set the backgroundColor of tObj to Theme.Get("bg")
   set the foregroundColor of tObj to Theme.Get("border")
   set the uThemeSkip of tObj to true
   return tObj
end guiBase

private command guiPartsProp pObj, pProp, pFlag
   local tPart
   repeat for each line tPart in the uGuiParts of pObj
      if pProp is "visible" then
         set the visible of tPart to pFlag
      else
         set the enabled of tPart to pFlag
      end if
   end repeat
end guiPartsProp

private function guiHelpScript
   return "on mouseEnter" & return & "   Gui.Help the long id of me" & return & "   pass mouseEnter" & return & "end mouseEnter"
end guiHelpScript

-- the mouse came to a widget with help=: the window hears guiHelp name, words
command Gui.Help pObj
   dispatch "guiHelp" to guiStackOf(pObj) with the uGuiName of pObj, the uGuiHelp of pObj
end Gui.Help

-- size= align= color= style= : how a widget's words look
private command guiWords pObj, pKind, pWidgetA
   local tSize, tRoom
   if pKind is not among the words of "label button toggle radio choice field text list" then exit guiWords
   put pWidgetA["opt"]["size"] into tSize
   if tSize is an integer then
      set the textSize of pObj to tSize
      if pKind is "label" then
         -- a small label: no room lost round the words, one line in the middle of its height
         put 0 into tRoom
         if the height of pObj < 2 * tSize + 6 then put max(0, trunc((the height of pObj - tSize * 1.35) / 2)) into tRoom
         set the margins of pObj to 0, tRoom + 4, 0, 4        -- the engine takes 4 off the top and bottom margins
         set the dontWrap of pObj to (the height of pObj < 2 * tSize + 6)
      end if
   end if
   if pWidgetA["opt"]["align"] is not empty then set the textAlign of pObj to pWidgetA["opt"]["align"]
   if pWidgetA["opt"]["style"] is not empty then set the textStyle of pObj to pWidgetA["opt"]["style"]
   set the uGuiColor of pObj to pWidgetA["opt"]["color"]
end guiWords

-- draws a widget's parts again: after a change, a resize, being switched on or off
private command guiRedraw pObj
   if the uGuiParts of pObj is empty and the uGuiKind of pObj is not "button" then exit guiRedraw
   switch the uGuiKind of pObj
      case "icon"
         guiDrawIcon pObj
         break
      case "button"
         guiDrawButton pObj
         break
      case "toggle"
      case "radio"
         guiDrawTick pObj
         break
      case "table"
         guiDrawTable pObj
         break
      case "progress"
         guiDrawProgress pObj
         break
      case "slider"
         guiDrawBar pObj
         break
   end switch
end guiRedraw

private function guiMix pColor, pPart
   set the itemDelimiter to comma
   return min(255, trunc(item 1 of pColor * pPart)) & comma & min(255, trunc(item 2 of pColor * pPart)) & comma & min(255, trunc(item 3 of pColor * pPart))
end guiMix

-- ---- icon: a small button with a drawn picture. value= or toggles=true: it stays in or out.
-- group=<word>: of all icons with that word one is in, as with radio buttons.
private function guiMakeIcon pName, pRect, pWidgetA
   local tObj, tGlyph
   put guiBase(pName, pRect) into tObj
   put guiAddPart("graphic", pName, "_glyph") into tGlyph
   set the style of tGlyph to "polygon"
   set the filled of tGlyph to false
   set the lineSize of tGlyph to 1
   set the uGuiGlyph of tObj to pWidgetA["opt"]["glyph"]
   set the uGuiToggles of tObj to (pWidgetA["opt"]["toggles"] is true or pWidgetA["opt"]["value"] is not empty or pWidgetA["opt"]["group"] is not empty)
   set the uGuiValue of tObj to (pWidgetA["opt"]["value"] is true)
   guiOwn tObj, tGlyph, empty
   if sGlyphs[pWidgetA["opt"]["glyph"]] is empty then
      guiProblem pWidgetA["line"], "native: no picture named" && quote & pWidgetA["opt"]["glyph"] & quote && "(" & pName & "): a plain box"
   end if
   return tObj
end guiMakeIcon

-- ---- the mouse on buttons, toggles, radio buttons and icons. They have no scripts: one set of handlers in the card
-- calls Gui.Mouse with the target. (The target, not the mouseControl: a click sent by a program counts too.)
private command guiCardScript pCard
   local tScript, tWord
   put false into sOwnClicks
   put the script of pCard into tScript
   if tScript contains "Gui.Mouse(" then exit guiCardScript
   repeat for each word tWord in "mouseDown mouseUp mouseRelease mouseDoubleDown mouseDoubleUp mouseEnter"
      if tScript contains "on" && tWord then put true into sOwnClicks
   end repeat
   if sOwnClicks then
      guiProblem 0, "native: the card has mouse handlers of its own: its buttons get a script each"
      exit guiCardScript
   end if
   if tScript is not empty then put return after tScript
   set the script of pCard to tScript & guiMouseScript("the target")
end guiCardScript

-- a quick second click comes as mouseDoubleDown and mouseDoubleUp: for these widgets it is one more click
private function guiMouseScript pWho
   local tOut, tWord
   put "-- buttons, toggles, radio buttons and icons (lib_gui)" & return into tOut
   repeat for each word tWord in "mouseDown mouseUp mouseRelease mouseDoubleDown mouseDoubleUp"
      put "on" && tWord && "pButton" & return & "   if Gui.Mouse(" & quote & tWord & quote & ", the long id of" && pWho & ", pButton) then exit" && tWord & return after tOut
      if tWord is "mouseDown" and pWho is not "me" then put "   Gui.PopupClick pButton, the long id of the target" & return after tOut
      put "   pass" && tWord & return & "end" && tWord & return after tOut
   end repeat
   return tOut & "on mouseEnter" & return & "   get Gui.Mouse(" & quote & "mouseEnter" & quote & ", the long id of" && pWho & ", 0)" & return & "   pass mouseEnter" & return & "end mouseEnter"
end guiMouseScript

-- returns whether it was for one of these widgets; the message then stops here
function Gui.Mouse pMessage, pTarget, pButton
   local tObj
   put pTarget into tObj
   if the uGuiPart of tObj is "drawn" and the uGuiOwner of tObj is not empty then put the uGuiOwner of tObj into tObj
   if the uGuiKind of tObj is not among the words of kPressKinds or the uGuiKind of tObj is empty then return false
   if pMessage is "mouseEnter" then
      if the uGuiHelp of tObj is not empty then Gui.Help tObj
      return true
   end if
   if pButton is not 1 then return false
   switch pMessage
      case "mouseDown"
      case "mouseDoubleDown"
         Gui.IconPress tObj, true
         break
      case "mouseUp"
      case "mouseDoubleUp"
         Gui.IconClick tObj
         break
      case "mouseRelease"
         -- let go on another part of the same widget (its words instead of its box) is a click all the same
         if the uGuiParts of tObj is not empty and the uGuiDown of tObj is true and the mouseLoc is within the rect of tObj then
            Gui.IconClick tObj
         else
            Gui.IconPress tObj, false
         end if
         break
   end switch
   return true
end Gui.Mouse

command Gui.IconPress pObj, pDown
   if the enabled of pObj is false then put false into pDown
   set the uGuiDown of pObj to (pDown is true)
   guiRedraw pObj
end Gui.IconPress

-- a click on a button, toggle, radio button or icon
command Gui.IconClick pObj
   set the uGuiDown of pObj to false
   if the enabled of pObj is false then
      guiRedraw pObj
      exit Gui.IconClick
   end if
   if the uGuiKind of pObj is "radio" or the uGuiGroup of pObj is not empty then
      guiOnlyOne pObj
   else if the uGuiKind of pObj is "toggle" or the uGuiToggles of pObj is true then
      set the uGuiValue of pObj to not (the uGuiValue of pObj)
   end if
   guiRedraw pObj
   Gui.Fire pObj
end Gui.IconClick

-- ---- button: a filled box with its words, a little lighter than a panel, darker while it is pressed
private command guiDrawButton pObj
   local tFace
   put Theme.Get("panel") into tFace
   set the itemDelimiter to comma
   if item 1 of tFace + item 2 of tFace + item 3 of tFace < 384 then
      put guiMix(tFace, 1.6) into tFace
   else
      put guiMix(tFace, 0.88) into tFace                -- a light theme
   end if
   if the uGuiDown of pObj is true then put Theme.Get("bg") into tFace
   set the backgroundColor of pObj to tFace
   if the enabled of pObj is false then
      set the foregroundColor of pObj to guiMix(Theme.Get("text"), 0.45)
   else
      set the foregroundColor of pObj to Theme.Get("text")
   end if
end guiDrawButton

-- ---- toggle and radio: a small box or circle, a mark in it, and the words beside it. The widget itself shows nothing
private function guiMakeTick pName, pRect, pLabel, pKind
   local tObj, tWords, tBox, tMark
   put guiBase(pName, pRect) into tObj
   set the filled of tObj to false
   set the lineSize of tObj to 0
   set the label of tObj to pLabel
   set the showName of tObj to false
   put guiAddPart("field", pName, "_words") into tWords
   set the lockText of tWords to true
   set the traversalOn of tWords to false
   set the dontWrap of tWords to true
   set the opaque of tWords to false
   set the showBorder of tWords to false
   put guiAddPart("graphic", pName, "_box") into tBox
   set the lineSize of tBox to 1
   put guiAddPart("graphic", pName, "_mark") into tMark
   if pKind is "radio" then
      set the style of tBox to "oval"
      set the style of tMark to "oval"
   else
      set the style of tMark to "polygon"
      set the filled of tMark to false
      set the lineSize of tMark to 2
   end if
   guiOwn tObj, tWords & return & tBox & return & tMark, empty
   return tObj
end guiMakeTick

private command guiDrawTick pObj
   local tWords, tBox, tMark, tInk, tL, tT, tR, tB, tSize
   put line 1 of the uGuiParts of pObj into tWords
   put line 2 of the uGuiParts of pObj into tBox
   put line 3 of the uGuiParts of pObj into tMark
   put Theme.Get("text") into tInk
   if the enabled of pObj is false then put guiMix(tInk, 0.45) into tInk
   put the left of pObj into tL
   put the top of pObj into tT
   put the right of pObj into tR
   put the bottom of pObj into tB
   put the textSize of pObj into tSize
   if tSize is a number and tSize > 0 then
      set the textSize of tWords to tSize
   else
      put the effective textSize of tWords into tSize
   end if
   if the textStyle of pObj is not empty then set the textStyle of tWords to the textStyle of pObj
   set the rect of tWords to tL, tT, tR, tB
   set the margins of tWords to 20, max(0, trunc((tB - tT - tSize * 1.35) / 2)) + 4, 0, 4        -- as guiWords does for a small label
   set the foregroundColor of tWords to tInk
   if the text of tWords is not the label of pObj then set the text of tWords to the label of pObj
   put tT + trunc((tB - tT - 13) / 2) into tT
   add 2 to tL
   set the rect of tBox to tL, tT, tL + 13, tT + 13
   set the foregroundColor of tBox to tInk
   if the uGuiDown of pObj is true then
      set the backgroundColor of tBox to Theme.Get("border")
   else
      set the backgroundColor of tBox to Theme.Get("bg")
   end if
   set the foregroundColor of tMark to Theme.Get("accent")
   set the backgroundColor of tMark to Theme.Get("accent")
   if the enabled of pObj is false then
      set the foregroundColor of tMark to tInk
      set the backgroundColor of tMark to tInk
   end if
   if the uGuiKind of pObj is "radio" then
      set the rect of tMark to tL + 4, tT + 4, tL + 9, tT + 9
   else
      set the points of tMark to (tL + 3) & comma & (tT + 6) & return & (tL + 5) & comma & (tT + 9) & return & (tL + 10) & comma & (tT + 3)
   end if
   set the visible of tMark to (the uGuiValue of pObj is true and the visible of pObj)
end guiDrawTick

private command guiDrawIcon pObj
   local tGlyph, tIn, tL, tT, tW, tH, tLine, tOut, tInk
   put line 1 of the uGuiParts of pObj into tGlyph
   put (the uGuiValue of pObj is true or the uGuiDown of pObj is true) into tIn
   put Theme.Get("text") into tInk
   if tIn then put Theme.Get("accent") into tInk
   if the enabled of pObj is false then put guiMix(Theme.Get("text"), 0.45) into tInk     -- grey, but still to be seen (the theme's "off" is not)
   if tIn then
      set the backgroundColor of pObj to Theme.Get("bg")
   else
      set the backgroundColor of pObj to Theme.Get("panel")
   end if
   set the foregroundColor of tGlyph to tInk
   put the left of pObj into tL
   put the top of pObj into tT
   put the width of pObj - 1 into tW
   put the height of pObj - 1 into tH
   set the itemDelimiter to comma
   repeat for each line tLine in sGlyphs[the uGuiGlyph of pObj]
      if tLine is empty then
         put return after tOut
      else
         put round(tL + tW * item 1 of tLine / 100) & comma & round(tT + tH * item 2 of tLine / 100) & return after tOut
      end if
   end repeat
   set the points of tGlyph to tOut
end guiDrawIcon

-- ---- one of a group: the others go out
private command guiOnlyOne pObj
   local tCard, tObj, n, tKey
   put the long id of the owner of pObj into tCard
   repeat while word 1 of tCard is "group"
      put the long id of the owner of tCard into tCard
   end repeat
   put the uGuiKind of pObj & "/" & the uGuiGroup of pObj into tKey
   repeat with n = 1 to the number of controls of tCard
      put the long id of control n of tCard into tObj
      if the uGuiKind of tObj & "/" & the uGuiGroup of tObj is not tKey then next repeat
      if (the uGuiValue of tObj is true) is not (tObj is pObj) then
         set the uGuiValue of tObj to (tObj is pObj)
         guiRedraw tObj
      end if
   end repeat
end guiOnlyOne

-- ---- picture: an image file. file= is a full path, or one beside the .gui file
private command guiPictureFile pObj, pFile
   if pFile is not empty and there is not a file pFile and there is a file (sFolder & "/" & pFile) then put sFolder & "/" & pFile into pFile
   if pFile is not empty and there is not a file pFile then
      guiProblem 0, "native: no picture file" && pFile
      put empty into pFile
   end if
   set the uGuiFile of pObj to pFile
   set the filename of pObj to pFile
end guiPictureFile

-- ---- progress: how much is done, from min= to max=
private function guiMakeProgress pName, pRect, pWidgetA
   local tObj
   put guiBase(pName, pRect) into tObj
   guiNumbers tObj, pWidgetA
   guiOwn tObj, guiAddPart("graphic", pName, "_fill"), empty
   return tObj
end guiMakeProgress

-- min= max= value= of a drawn progress or slider
private command guiNumbers pObj, pWidgetA
   local tMin, tMax, tValue
   put pWidgetA["opt"]["min"] into tMin
   put pWidgetA["opt"]["max"] into tMax
   put pWidgetA["opt"]["value"] into tValue
   if tMin is not a number then put 0 into tMin
   if tMax is not a number then put 100 into tMax
   if tMax < tMin then put tMin into tMax
   if tValue is not a number then put tMin into tValue
   set the uGuiMin of pObj to tMin
   set the uGuiMax of pObj to tMax
   set the uGuiWhole of pObj to not ("." is in tMin or "." is in tMax)
   set the uGuiValue of pObj to max(tMin, min(tMax, tValue))
end guiNumbers

-- how far along a value is: 0 to 1
private function guiShare pObj, pValue
   if the uGuiMax of pObj <= the uGuiMin of pObj then return 0
   return max(0, min(1, (pValue - the uGuiMin of pObj) / (the uGuiMax of pObj - the uGuiMin of pObj)))
end guiShare

private command guiDrawProgress pObj
   local tFill, tWide
   put line 1 of the uGuiParts of pObj into tFill
   put round((the width of pObj - 2) * guiShare(pObj, the uGuiValue of pObj)) into tWide
   set the backgroundColor of tFill to Theme.Get("accent")
   set the rect of tFill to the left of pObj + 1, the top of pObj + 1, the left of pObj + 1 + max(1, tWide), the bottom of pObj - 1
   set the visible of tFill to (tWide > 0 and the visible of pObj)
end guiDrawProgress

-- ---- slider face=bar: a drawn bar. The fill shows where things are now (Gui.SetSlider name, value, now), the
-- upright mark is the setting. It fires on every step of a drag. lock=<icon>: while that icon is in, it stays.
private function guiMakeBar pName, pRect, pWidgetA
   local tObj, tFill, tMark
   put guiBase(pName, pRect) into tObj
   guiNumbers tObj, pWidgetA
   set the uGuiFace of tObj to "bar"
   set the uGuiNow of tObj to the uGuiValue of tObj
   put guiAddPart("graphic", pName, "_fill") into tFill
   put guiAddPart("graphic", pName, "_mark") into tMark
   guiOwn tObj, tFill & return & tMark, guiBarScript() & return & guiHelpScript()
   return tObj
end guiMakeBar

private function guiBarScript
   return "on mouseDown pButton" & return & "   Gui.SlideStart the long id of me" & return & "   Gui.SlideTo item 1 of the mouseLoc" & return & "end mouseDown" & return \
         & "on mouseMove pX, pY" & return & "   Gui.SlideTo pX" & return & "end mouseMove" & return \
         & "on mouseUp" & return & "   Gui.SlideEnd" & return & "end mouseUp" & return \
         & "on mouseRelease" & return & "   Gui.SlideEnd" & return & "end mouseRelease"
end guiBarScript

command Gui.SlideStart pObj
   if the enabled of pObj is false then exit Gui.SlideStart
   put pObj into sSliding
end Gui.SlideStart

command Gui.SlideTo pX
   local tShare, tValue
   if sSliding is empty then exit Gui.SlideTo
   if guiIsLocked(sSliding) then
      -- the window may say so
      dispatch "guiLocked" to guiStackOf(sSliding) with the uGuiName of sSliding
      put empty into sSliding
      exit Gui.SlideTo
   end if
   put max(0, min(1, (pX - the left of sSliding) / max(1, the width of sSliding))) into tShare
   put the uGuiMin of sSliding + tShare * (the uGuiMax of sSliding - the uGuiMin of sSliding) into tValue
   if the uGuiWhole of sSliding is true then put round(tValue) into tValue
   if tValue is the uGuiValue of sSliding then exit Gui.SlideTo
   guiSliderSet sSliding, tValue
   Gui.Fire sSliding
end Gui.SlideTo

command Gui.SlideEnd
   put empty into sSliding
end Gui.SlideEnd

private function guiIsLocked pObj
   local tLock
   if the uGuiLock of pObj is empty then return false
   put guiStackOf(pObj) into sStack
   put guiControl(the uGuiLock of pObj) into tLock
   if tLock is empty then return false
   return guiValueOf(tLock) is true
end guiIsLocked

command Gui.SetSlider pName, pValue, pNow
   local tObj
   put guiControl(pName) into tObj
   if tObj is empty then return "no widget" && quote & pName & quote
   set the uGuiNow of tObj to pNow
   guiSliderSet tObj, pValue
end Gui.SetSlider

private command guiDrawBar pObj
   local tFill, tMark, tAt, tWide
   put line 1 of the uGuiParts of pObj into tFill
   put line 2 of the uGuiParts of pObj into tMark
   if the uGuiNow of pObj is not a number then set the uGuiNow of pObj to the uGuiValue of pObj
   put round((the width of pObj - 2) * guiShare(pObj, the uGuiNow of pObj)) into tWide
   put the left of pObj + round((the width of pObj - 2) * guiShare(pObj, the uGuiValue of pObj)) into tAt
   if the enabled of pObj then
      set the backgroundColor of tFill to Theme.Get("hilite")
      set the backgroundColor of tMark to Theme.Get("accent")
   else
      set the backgroundColor of tFill to Theme.Get("off")
      set the backgroundColor of tMark to Theme.Get("dim")
   end if
   set the rect of tFill to the left of pObj + 1, the top of pObj + 4, the left of pObj + 1 + max(1, tWide), the bottom of pObj - 4
   set the visible of tFill to (tWide > 0 and the visible of pObj)
   set the rect of tMark to tAt, the top of pObj, tAt + 3, the bottom of pObj
end guiDrawBar

-- ---- table: rows with columns. cols=name:width:align,... (width * : what is left). Two columns are drawn:
-- "dot" (the cell is a colour, r,g,b) and "bar" (the cell is a number 0 to 100: that much of it is red).
-- row= is a row's height. A click picks a row and fires its number; a double click sends guiOpen name, row.
private function guiMakeTable pName, pRect, pWidgetA
   local tObj, tParts, tCol, n, tPart, tCols
   put guiBase(pName, pRect) into tObj
   put pWidgetA["opt"]["cols"] into tCols
   if tCols is empty then put "name:*" into tCols
   set the uGuiCols of tObj to tCols
   set the uGuiRow of tObj to 16
   if pWidgetA["opt"]["row"] is an integer then set the uGuiRow of tObj to pWidgetA["opt"]["row"]
   set the uGuiTextSize of tObj to 11
   if pWidgetA["opt"]["size"] is an integer then set the uGuiTextSize of tObj to pWidgetA["opt"]["size"]
   set the uGuiPick of tObj to 0
   set the uGuiTop of tObj to 0
   put 0 into n
   set the itemDelimiter to comma
   repeat for each item tCol in tCols
      add 1 to n
      put guiAddPart("field", pName, "_col" & n) into tPart
      set the lockText of tPart to true
      set the traversalOn of tPart to false
      set the dontWrap of tPart to true
      set the opaque of tPart to false
      set the showBorder of tPart to false
      set the threeD of tPart to false
      set the margins of tPart to 2,4,2,4                      -- the engine takes 4 off the top and bottom margins
      set the fixedLineHeight of tPart to true
      set the textSize of tPart to the uGuiTextSize of tObj
      set the textHeight of tPart to the uGuiRow of tObj
      set the foregroundColor of tPart to Theme.Get("text")
      put tPart & return after tParts
   end repeat
   repeat for each word tCol in "good bad"
      put guiAddPart("graphic", pName, "_" & tCol) into tPart
      set the style of tPart to "polygon"
      set the filled of tPart to false
      set the lineSize of tPart to 2
      set the foregroundColor of tPart to "0,200,0"
      if tCol is "bad" then set the foregroundColor of tPart to "230,0,0"
      put tPart & return after tParts
   end repeat
   put guiAddPart("graphic", pName, "_pick") into tPart
   set the filled of tPart to false
   set the lineSize of tPart to 1
   set the foregroundColor of tPart to Theme.Get("accent")
   put tPart & return after tParts
   put guiAddPart("graphic", pName, "_thumb") into tPart
   set the backgroundColor of tPart to Theme.Get("dim")
   put tPart after tParts
   guiOwn tObj, tParts, guiTableScript() & return & guiHelpScript()
   return tObj
end guiMakeTable

private function guiTableScript
   return "on mouseDown pButton" & return & "   if pButton is 1 then Gui.TableClick the long id of me, the mouseLoc" & return & "   if pButton is not 1 then pass mouseDown" & return & "end mouseDown" & return \
         & "on mouseDoubleUp" & return & "   Gui.TableOpen the long id of me" & return & "end mouseDoubleUp" & return \
         & "on rawKeyDown pKey" & return & "   if pKey is 65308 then" & return & "      Gui.TableScroll the long id of me, 3" & return \
         & "   else if pKey is 65309 then" & return & "      Gui.TableScroll the long id of me, -3" & return & "   else" & return & "      pass rawKeyDown" & return & "   end if" & return & "end rawKeyDown"
end guiTableScript

-- pRows: one row a line, tabs between the cells. pColors and pStyles, if given: one line for each row
command Gui.SetTable pName, pRows, pColors, pStyles
   local tObj, tCount
   put guiControl(pName) into tObj
   if tObj is empty then return "no widget" && quote & pName & quote
   if the uGuiKind of tObj is not "table" then return quote & pName & quote && "is not a table"
   set the uGuiRows of tObj to pRows
   set the uGuiColors of tObj to pColors
   set the uGuiStyles of tObj to pStyles
   put the number of lines of pRows into tCount
   if the uGuiPick of tObj > tCount then set the uGuiPick of tObj to 0
   guiRedraw tObj
end Gui.SetTable

private function guiTableSees pObj
   return max(1, (the height of pObj) div (the uGuiRow of pObj))
end guiTableSees

private command guiTablePick pObj, pRow
   local tSees
   if pRow < 1 or pRow > the number of lines of the uGuiRows of pObj then put 0 into pRow
   set the uGuiPick of pObj to pRow
   put guiTableSees(pObj) into tSees
   if pRow > 0 then
      if pRow <= the uGuiTop of pObj then set the uGuiTop of pObj to pRow - 1
      if pRow > the uGuiTop of pObj + tSees then set the uGuiTop of pObj to pRow - tSees
   end if
   guiRedraw pObj
end guiTablePick

command Gui.TableScroll pObj, pRows
   set the uGuiTop of pObj to the uGuiTop of pObj + pRows
   guiRedraw pObj
end Gui.TableScroll

command Gui.TableClick pObj, pAt
   local tCount, tSees, tShare
   if the enabled of pObj is false then exit Gui.TableClick
   set the itemDelimiter to comma
   put the number of lines of the uGuiRows of pObj into tCount
   put guiTableSees(pObj) into tSees
   if tCount > tSees and item 1 of pAt >= the right of pObj - 6 then
      put (item 2 of pAt - the top of pObj) / the height of pObj into tShare
      set the uGuiTop of pObj to round(tShare * tCount - tSees / 2)
      guiRedraw pObj
      exit Gui.TableClick
   end if
   guiTablePick pObj, the uGuiTop of pObj + 1 + (item 2 of pAt - the top of pObj) div the uGuiRow of pObj
   Gui.Fire pObj
end Gui.TableClick

command Gui.TableOpen pObj
   if the uGuiPick of pObj < 1 or the enabled of pObj is false then exit Gui.TableOpen
   dispatch "guiOpen" to guiStackOf(pObj) with the uGuiName of pObj, the uGuiPick of pObj
end Gui.TableOpen

private command guiDrawTable pObj
   local tRow, tCount, tSees, tTop, tCols, tCol, n, i, tPart, tX, tWide, tFree, tRows, tCells, tLines, tCell
   local tGood, tBad, tColors, tStyles, tColorLines, tL, tT, tR, tB, tY, tSplit, tAt, tName
   put the uGuiRow of pObj into tRow
   put the uGuiRows of pObj into tRows
   put the number of lines of tRows into tCount
   put guiTableSees(pObj) into tSees
   put max(0, min(the uGuiTop of pObj, tCount - tSees)) into tTop
   set the uGuiTop of pObj to tTop
   put line tTop + 1 to tTop + tSees of tRows into tRows
   put line tTop + 1 to tTop + tSees of the uGuiColors of pObj into tColors
   put line tTop + 1 to tTop + tSees of the uGuiStyles of pObj into tStyles
   put the left of pObj into tL
   put the top of pObj into tT
   put the right of pObj into tR
   put the bottom of pObj into tB
   if tCount > tSees then subtract 6 from tR
   put the uGuiCols of pObj into tCols
   -- what is left for the * column
   put tR - tL into tFree
   set the itemDelimiter to ":"
   repeat for each line tCol in replaceText(tCols, comma, return)
      if item 2 of tCol is a number then subtract item 2 of tCol from tFree
   end repeat
   put tL into tX
   put 0 into n
   repeat for each line tCol in replaceText(tCols, comma, return)
      add 1 to n
      put line n of the uGuiParts of pObj into tPart
      set the itemDelimiter to ":"
      put item 1 of tCol into tName
      put item 2 of tCol into tWide
      if tWide is not a number then put max(1, tFree) into tWide
      set the rect of tPart to tX, tT, tX + tWide, tB
      if item 3 of tCol is not empty then set the textAlign of tPart to item 3 of tCol
      set the itemDelimiter to tab
      put empty into tCells
      put empty into tColorLines
      put 0 into i
      repeat for each line tLines in tRows
         put item n of tLines into tCell
         if tName is "dot" then
            put tCell & return after tColorLines
            if tCell is empty then
               put space & return after tCells
            else
               put numToCodepoint(8226) & return after tCells
            end if
         else if tName is "bar" then
            put space & return after tCells
            if tCell is a number then
               put tT + i * tRow + tRow div 2 into tY
               put tX + 2 + round((tWide - 4) * (100 - tCell) / 100) into tSplit
               if tCell < 100 then put (tX + 2) & comma & tY & return & tSplit & comma & tY & return & return after tGood
               if tCell > 0 then put tSplit & comma & tY & return & (tX + tWide - 2) & comma & tY & return & return after tBad
            end if
         else
            put tCell & return after tCells
         end if
         add 1 to i
      end repeat
      set the text of tPart to char 1 to -2 of tCells
      if tName is not "dot" then put tColors into tColorLines
      repeat with i = 1 to the number of lines of tRows
         if line i of tCells is empty then next repeat
         if line i of tColorLines is not empty then set the foregroundColor of line i of tPart to line i of tColorLines
         if line i of tStyles is not empty then set the textStyle of line i of tPart to line i of tStyles
      end repeat
      add tWide to tX
   end repeat
   set the points of (line n + 1 of the uGuiParts of pObj) to tGood     -- OXT needs the brackets
   set the points of (line n + 2 of the uGuiParts of pObj) to tBad
   -- the row that is picked, and where in a long table we are
   put line n + 3 of the uGuiParts of pObj into tPart
   put the uGuiPick of pObj - tTop into tAt
   if tAt >= 1 and tAt <= tSees then
      set the rect of tPart to tL, tT + (tAt - 1) * tRow, tR, min(tB, tT + tAt * tRow)
      if the uGuiDim of pObj is true then
         set the foregroundColor of tPart to guiMix(Theme.Get("accent"), 0.5)
      else
         set the foregroundColor of tPart to Theme.Get("accent")
      end if
      set the visible of tPart to the visible of pObj
   else
      set the visible of tPart to false
   end if
   put line n + 4 of the uGuiParts of pObj into tPart
   if tCount > tSees then
      put tT + round((tB - tT) * tTop / tCount) into tY
      set the rect of tPart to tR + 1, tY, tR + 6, tY + max(4, round((tB - tT) * tSees / tCount))
      set the visible of tPart to the visible of pObj
   else
      set the visible of tPart to false
   end if
end guiDrawTable

-- of two tables, the one the buttons do not work on: its mark is darker
command Gui.Dim pName, pFlag
   local tObj
   put guiControl(pName) into tObj
   if tObj is empty then return "no widget" && quote & pName & quote
   set the uGuiDim of tObj to (pFlag is true)
   guiRedraw tObj
end Gui.Dim

## ---------------------------------------------------------------------------------
## Resizing by stick=
## ---------------------------------------------------------------------------------

-- lays the window out again for pWidth x pHeight: each widget keeps its distance from the edges
-- its stick= names (left,top by default) of the window, or of its panel when it is in= one.
-- Places are worked out from the built size each time, so many resizes never drift.
command Gui.Resize pWidth, pHeight
   local tCard, tSize, tOldA, tNewA, tTodo, tLeft, tObj, tAnchor, tPass, tRect, tName, n
   if sStack is empty then return "no window"
   put the long id of card 1 of sStack into tCard
   put the uGuiSize of sStack into tSize
   if tSize is empty then return "not built by lib_gui"
   if pWidth is not a number or pHeight is not a number then
      put the width of sStack into pWidth
      put the height of sStack into pHeight
   end if
   set the itemDelimiter to comma
   put "0,0," & tSize into tOldA["w"]
   put "0,0," & pWidth & comma & pHeight into tNewA["w"]
   repeat with n = 1 to the number of controls of tCard
      put the long id of control n of tCard into tObj
      if the uGuiRect of tObj is not empty then put tObj & return after tTodo
   end repeat
   lock screen
   repeat with tPass = 1 to 12
      if tTodo is empty then exit repeat
      put empty into tLeft
      repeat for each line tObj in tTodo
         put "w" & the uGuiAnchor of tObj into tAnchor
         if tNewA[tAnchor] is empty then
            put tObj & return after tLeft
            next repeat
         end if
         put guiStickRect(the uGuiRect of tObj, tOldA[tAnchor], tNewA[tAnchor], the uGuiStick of tObj, the uGuiKind of tObj) into tRect
         if the uGuiKind of tObj is "line" then
            set the points of tObj to (item 1 to 2 of tRect) & return & (item 3 to 4 of tRect)
         else
            set the rect of tObj to tRect
         end if
         put the uGuiName of tObj into tName
         if tName is not empty and the uGuiPart of tObj is empty then
            put the uGuiRect of tObj into tOldA["w" & tName]
            put tRect into tNewA["w" & tName]
         end if
      end repeat
      put tLeft into tTodo
   end repeat
   repeat with n = 1 to the number of controls of tCard
      put the long id of control n of tCard into tObj
      if the uGuiParts of tObj is not empty then guiRedraw tObj
   end repeat
   unlock screen
   return empty
end Gui.Resize

-- a place (pRect, as built) laid out again: it moves with its anchor's top left, and grows or
-- moves with the anchor's size by the edges pStick names
private function guiStickRect pRect, pOld, pNew, pStick, pKind
   local tL, tT, tR, tB, tDW, tDH
   set the itemDelimiter to comma
   if pStick is empty then put "left,top" into pStick
   put item 1 of pRect + item 1 of pNew - item 1 of pOld into tL
   put item 2 of pRect + item 2 of pNew - item 2 of pOld into tT
   put item 3 of pRect + item 1 of pNew - item 1 of pOld into tR
   put item 4 of pRect + item 2 of pNew - item 2 of pOld into tB
   put (item 3 of pNew - item 1 of pNew) - (item 3 of pOld - item 1 of pOld) into tDW
   put (item 4 of pNew - item 2 of pNew) - (item 4 of pOld - item 2 of pOld) into tDH
   if "right" is among the items of pStick then
      add tDW to tR
      if "left" is not among the items of pStick then add tDW to tL
   end if
   if "bottom" is among the items of pStick then
      add tDH to tB
      if "top" is not among the items of pStick then add tDH to tT
   end if
   if pKind is not "line" then
      put max(tR, tL + 1) into tR
      put max(tB, tT + 1) into tB
   end if
   return tL & comma & tT & comma & tR & comma & tB
end guiStickRect

## ---------------------------------------------------------------------------------
## Reading a window out of a stack: Gui.FromStack (PLAN.md section 2: the owner lays windows
## out by hand in the IDE, and the build reads his layout and never writes to his file)
## ---------------------------------------------------------------------------------

-- the .gui text of a stack's card: the owner's hand-laid window, or one Gui.Build made.
-- pStack: a stack's name or file path; pCard: a card's number or name (the stack's current card
-- when empty). Each control becomes one widget line; one it cannot map becomes a "# unknown:"
-- comment line (and a line in Gui.Problems()), never dropped. It only reads: nothing is set on
-- the stack, and messages are locked while it reads (no openStack or other script runs).
function Gui.FromStack pStack, pCard
   local tWasLocked, tStack, tCard, tNamesA, tUsedA, tTabsA, tObj, tName, tWidgetA, tOut, tBody, n
   local tMapped, tUnknown, tNoted, tScripts, tWinA, tBar
   put empty into sProblems
   if pStack is empty or there is not a stack pStack then
      guiProblem 0, "no stack" && quote & pStack & quote
      return empty
   end if
   put the lockMessages into tWasLocked
   set the lockMessages to true
   put the long id of stack pStack into tStack
   if pCard is empty then
      put the long id of this card of stack pStack into tCard
   else if there is a card pCard of stack pStack then
      put the long id of card pCard of stack pStack into tCard
   else
      set the lockMessages to tWasLocked
      guiProblem 0, "no card" && quote & pCard & quote && "in" && pStack
      return empty
   end if
   put the menubar of stack pStack into tBar
   -- the window
   put guiReadWindow(tStack) into tWinA
   put true into tUsedA[tWinA["name"]]
   -- names first (unique, usable in a .gui line), so in= can name a panel read later
   repeat with n = 1 to the number of controls of tCard
      put the long id of control n of tCard into tObj
      if the uGuiPart of tObj is not empty then next repeat
      put guiReadName(tObj, tUsedA) into tName
      put tName into tNamesA[tObj]
      put true into tUsedA[tName]
   end repeat
   -- a tab pattern: a tabbed button whose items name groups (each group is that tab's page)
   repeat with n = 1 to the number of controls of tCard
      put the long id of control n of tCard into tObj
      if word 1 of tObj is not "button" or the uGuiKind of tObj is not empty then next repeat
      if the style of tObj is not "menu" or the menuMode of tObj is not "tabbed" then next repeat
      repeat for each line tName in the text of tObj
         if tName is not empty then put tNamesA[tObj] & ":" & tName into tTabsA[tName]
      end repeat
   end repeat
   put 0 into tMapped
   put 0 into tUnknown
   put 0 into tNoted
   put 0 into tScripts
   repeat with n = 1 to the number of controls of tCard
      put the long id of control n of tCard into tObj
      if the uGuiPart of tObj is not empty then next repeat
      if the script of tObj is not empty then add 1 to tScripts
      if word 1 of tObj is "group" and tBar is not empty and the short name of tObj is tBar then next repeat
      put guiReadOne(tObj, tNamesA, tTabsA, tBar) into tWidgetA
      if tWidgetA["note"] is not empty then
         put "# note:" && tWidgetA["note"] & return after tBody
         guiProblem 0, "note:" && tWidgetA["note"]
         add 1 to tNoted
      end if
      if tWidgetA["unknown"] is not empty then
         put "# unknown:" && tWidgetA["unknown"] & return after tBody
         guiProblem 0, "unknown:" && tWidgetA["unknown"]
         add 1 to tUnknown
      else
         put guiLine(tNamesA[tObj], tWidgetA) & return after tBody
         add 1 to tMapped
      end if
   end repeat
   put "# read out of stack" && quote & the short name of tStack & quote && "by Gui.FromStack:" && tMapped && "widgets," && tUnknown && "unknown," && tNoted && "notes" & return into tOut
   if tScripts > 0 or the script of tCard is not empty or the script of tStack is not empty then
      put "# not carried: scripts (" & tScripts && "controls" after tOut
      if the script of tCard is not empty then put ", the card" after tOut
      if the script of tStack is not empty then put ", the stack:" && the number of lines of the script of tStack && "lines" after tOut
      put ")" & return after tOut
   end if
   put "gui" & tab & "1" & return & guiLine(tWinA["name"], tWinA) & return & tBody after tOut
   set the lockMessages to tWasLocked
   delete the last char of tOut
   return tOut
end Gui.FromStack

-- writes Gui.FromStack's text to pPath, which must end in .gui (it never writes a stack file)
command Gui.FromStackToFile pStack, pPath, pCard
   local tText
   if not (pPath ends with ".gui") then return "Gui.FromStackToFile writes .gui files only:" && pPath
   put Gui.FromStack(pStack, pCard) into tText
   if tText is empty then return Gui.Problems()
   put textEncode(tText & return, "UTF-8") into url ("binfile:" & pPath)
   return the result
end Gui.FromStackToFile

-- the window line: its name, its size, its title (a "FOR OWNER | " kind of start taken off)
private function guiReadWindow pStack
   local tW, tTitle
   put guiReadClean(the short name of pStack) into tW["name"]
   if tW["name"] is empty or guiIsPlace(tW["name"]) then put "Window" into tW["name"]
   put "window" into tW["kind"]
   put the width of pStack & comma & the height of pStack into tW["place"]
   put the label of pStack into tTitle
   -- the title is made again by whoever shows it ("FOR OWNER | ..."), so only the words are kept
   if " | " is in tTitle then
      set the itemDelimiter to "|"
      put word 1 to -1 of the last item of tTitle into tTitle
   else if word 1 of tTitle is "FOR" and the number of words of tTitle > 2 then
      put word 3 to -1 of tTitle into tTitle
   end if
   put guiReadClean(tTitle) into tW["label"]
   if the uGuiKind of pStack is "window" then
      guiReadOpts tW, the uGuiOptions of pStack
   else
      if the minWidth of pStack > 32 or the minHeight of pStack > 32 then
         guiOptPut tW, "min", the minWidth of pStack & comma & the minHeight of pStack
      end if
      if the resizable of pStack is false then guiOptPut tW, "x-resizable", "false"
   end if
   return tW
end guiReadWindow

-- a name a .gui line can carry: one line, no tabs, no "=", not a place, not a comment, unique
private function guiReadName pObj, @xUsedA
   local tName, tBase, n
   put the uGuiName of pObj into tName
   if tName is empty then put the short name of pObj into tName
   put guiReadClean(tName) into tName
   replace "=" with "_" in tName
   if tName is empty then put word 1 of pObj into tName
   if guiIsPlace(tName) or char 1 of tName is "#" then put word 1 of pObj & "_" & tName into tName
   put tName into tBase
   put 1 into n
   repeat while xUsedA[tName] is true
      add 1 to n
      put tBase & "_" & n into tName
   end repeat
   return tName
end guiReadName

-- words a .gui field can carry: no tabs, no line ends
private function guiReadClean pText
   replace tab with space in pText
   replace return with space in pText
   replace numToChar(13) with space in pText
   return word 1 to -1 of pText
end guiReadClean

-- lines as items ("|" between them)
private function guiReadItems pText
   replace tab with space in pText
   replace numToChar(13) with empty in pText
   if char -1 of pText is return then delete char -1 of pText
   replace return with "|" in pText
   return pText
end guiReadItems

-- options kept on a control (key=value, tabs between) into a widget
private command guiReadOpts @xW, pOpts
   local tField, tKey
   set the itemDelimiter to tab
   repeat for each item tField in pOpts
      if "=" is not in tField then next repeat
      put char 1 to offset("=", tField) - 1 of tField into tKey
      guiOptPut xW, tKey, char offset("=", tField) + 1 to -1 of tField
   end repeat
end guiReadOpts

-- sets (or, with an empty value, takes away) one option, keeping the options' order
private command guiOptPut @xW, pKey, pValue
   local tKey, tKeys
   -- not "is empty": on this engine 0 is empty when compared, and value=0 must be kept
   if the number of chars of pValue is 0 then
      repeat for each line tKey in xW["optkeys"]
         if tKey is not pKey then put tKey & return after tKeys
      end repeat
      delete the last char of tKeys
      put tKeys into xW["optkeys"]
      delete variable xW["opt"][pKey]
      exit guiOptPut
   end if
   if pKey is not among the lines of xW["optkeys"] then
      if xW["optkeys"] is empty then
         put pKey into xW["optkeys"]
      else
         put return & pKey after xW["optkeys"]
      end if
   end if
   put guiReadClean(pValue) into xW["opt"][pKey]
end guiOptPut

-- one control as a widget (["kind"], ["place"], ["label"], ["opt"], ["optkeys"]); ["unknown"]
-- says what it is when it has no kind; ["note"] says what of it is not carried
private function guiReadOne pObj, pNamesA, pTabsA, pBar
   local tW, tType, tOwner, tIn, tBaseX, tBaseY, tPoints, tName
   put word 1 of pObj into tType
   put pNamesA[pObj] into tName
   put the long id of the owner of pObj into tOwner
   put 0 into tBaseX
   put 0 into tBaseY
   if word 1 of tOwner is "group" then
      if pBar is not empty and the short name of tOwner is pBar then
         put "menubar" into tIn
      else
         put pNamesA[tOwner] into tIn
         put the left of tOwner into tBaseX
         put the top of tOwner into tBaseY
      end if
   end if
   if the uGuiKind of pObj is not empty then
      put guiReadBuilt(pObj) into tW
   else
      put guiReadHand(pObj, tIn) into tW
   end if
   -- its place, counted from its panel
   set the itemDelimiter to comma
   if tW["kind"] is "line" then
      put the points of pObj into tPoints
      put guiShift(line 1 of tPoints & comma & line -1 of tPoints, 0 - tBaseX, 0 - tBaseY) into tPoints
      put item 1 of tPoints & comma & item 2 of tPoints & comma & (item 3 of tPoints - item 1 of tPoints) & comma & (item 4 of tPoints - item 2 of tPoints) into tW["place"]
   else if tW["kind"] is not among the words of "menu popup" then
      -- (a popup opens at the mouse: where its hidden button sits is not carried)
      put guiReadPlace(the rect of pObj, tBaseX, tBaseY) into tW["place"]
      if tW["opt"]["inset"] is not empty and the uGuiPlace of pObj is not empty then
         -- the control is only the drawn part of the place
         put (item 1 of tW["place"] - item 1 of tW["opt"]["inset"]) & comma & (item 2 of tW["place"] - item 2 of tW["opt"]["inset"]) & comma & the uGuiPlace of pObj into tW["place"]
      end if
      if tW["kind"] is "tabs" and the uGuiKind of pObj is "tabs" then
         -- a built tabs widget's control is its page, which starts under the tab strip
         put item 1 of tW["place"] & comma & (item 2 of tW["place"] - kTabHeight + 1) & comma & item 3 of tW["place"] & comma & (item 4 of tW["place"] + kTabHeight - 1) into tW["place"]
      end if
   end if
   if tW["unknown"] is not empty then
      put tType && quote & tName & quote && tW["place"] && tW["unknown"] into tW["unknown"]
      if tIn is not empty and tIn is not "menubar" then put " (in=" & tIn & ")" after tW["unknown"]
      return tW
   end if
   if tIn is not "menubar" then guiOptPut tW, "in", tIn
   if the uGuiKind of pObj is not empty then
      guiOptPut tW, "tab", the uGuiTab of pObj
   else if word 1 of pObj is "group" and pTabsA[the short name of pObj] is not empty then
      guiOptPut tW, "tab", pTabsA[the short name of pObj]
   else
      if the tooltip of pObj is not empty then guiOptPut tW, "tip", the tooltip of pObj
      if the visible of pObj is false and tW["kind"] is not "popup" then guiOptPut tW, "x-visible", "false"
      if the enabled of pObj is false then guiOptPut tW, "x-enabled", "false"
   end if
   return tW
end guiReadOne

-- left,top,right,bottom -> x,y,w,h counted from pX,pY
private function guiReadPlace pRect, pX, pY
   set the itemDelimiter to comma
   return (item 1 of pRect - pX) & comma & (item 2 of pRect - pY) & comma & (item 3 of pRect - item 1 of pRect) & comma & (item 4 of pRect - item 2 of pRect)
end guiReadPlace

-- a control Gui.Build made: its kind and options are on it; its label and value are read now
private function guiReadBuilt pObj
   local tW, tKind, tValue
   put the uGuiKind of pObj into tKind
   put tKind into tW["kind"]
   put empty into tW["optkeys"]
   guiReadOpts tW, the uGuiOptions of pObj
   put empty into tValue
   switch tKind
      case "label"
         put guiReadClean(replaceText(the text of pObj, return, "\n")) into tW["label"]
         break
      case "button"
      case "toggle"
      case "radio"
         put guiReadClean(the label of pObj) into tW["label"]
         if tKind is not "button" and the uGuiValue of pObj is true then put "true" into tValue
         break
      case "icon"
         if the uGuiToggles of pObj is true then put the uGuiValue of pObj into tValue
         break
      case "progress"
         put the uGuiValue of pObj into tValue
         break
      case "choice"
         put guiReadItems(the text of pObj) into tW["label"]
         put the label of pObj into tValue
         break
      case "list"
         put guiReadItems(the text of pObj) into tW["label"]
         put guiValueOf(pObj) into tValue
         break
      case "field"
      case "text"
         put guiValueOf(pObj) into tValue
         if the number of lines of tValue > 1 then
            put the number of lines of tValue && "lines of text in" && quote & the uGuiName of pObj & quote && "not carried (a .gui line holds one)" into tW["note"]
            put empty into tValue
         end if
         break
      case "menu"
         put guiReadItems(the text of pObj) into tW["label"]
         break
      case "panel"
         put guiReadClean(the uGuiLabel of pObj) into tW["label"]
         break
      case "slider"
         put guiSliderGet(pObj) into tValue
         break
      case "tabs"
         put guiReadItems(the uGuiItems of pObj) into tW["label"]
         put the uGuiValue of pObj into tValue
         break
      case "view"
         put guiReadClean(the label of pObj) into tW["label"]
         break
      case "popup"
         -- its own items (not LIB_MENU's ending); the last item picked is not carried
         put guiReadClean(the uGuiItems of pObj) into tW["label"]
         break
   end switch
   if tKind is among the words of "toggle radio icon progress choice list field text slider tabs" then
      guiOptPut tW, "value", tValue
   end if
   return tW
end guiReadBuilt

-- a control laid out by hand: its kind from its type and style
private function guiReadHand pObj, pIn
   local tW, tType, tStyle, tText, tLabel
   put word 1 of pObj into tType
   put empty into tW["optkeys"]
   switch tType
      case "button"
         put the style of pObj into tStyle
         put the label of pObj into tLabel
         if tLabel is empty then put the short name of pObj into tLabel
         put guiReadClean(tLabel) into tLabel
         if tStyle is "checkbox" or tStyle is "radioButton" then
            put "toggle" into tW["kind"]
            put tLabel into tW["label"]
            if the hilite of pObj then guiOptPut tW, "value", "true"
            if tStyle is "radioButton" then
               guiOptPut tW, "x-style", "radio"
            end if
         else if tStyle is "menu" then
            guiReadMenu pObj, pIn, tW
         else
            put "button" into tW["kind"]
            put tLabel into tW["label"]
         end if
         break
      case "field"
         guiReadField pObj, tW
         break
      case "scrollbar"
         if the style of pObj is "scale" then
            put "slider" into tW["kind"]
            guiOptPut tW, "min", guiReadNumber(the startValue of pObj)
            guiOptPut tW, "max", guiReadNumber(the endValue of pObj)
            guiOptPut tW, "value", guiReadNumber(the thumbPosition of pObj)
         else
            put the style of pObj && "scrollbar (only a scale scrollbar is a slider)" into tW["unknown"]
         end if
         break
      case "graphic"
         put the style of pObj into tStyle
         if tStyle is "line" and the number of lines of the points of pObj is 2 then
            put "line" into tW["kind"]
         else if tStyle is among the words of "rectangle roundRect" and the showName of pObj then
            put "view" into tW["kind"]
            put the label of pObj into tLabel
            if tLabel is empty then put the short name of pObj into tLabel
            put guiReadClean(tLabel) into tW["label"]
         else
            put tStyle && "graphic (a drawing: no kind for it)" into tW["unknown"]
         end if
         break
      case "group"
         put "panel" into tW["kind"]
         if the showName of pObj then put guiReadClean(the label of pObj) into tW["label"]
         break
      default
         put tType && "(no kind for it)" into tW["unknown"]
   end switch
   return tW
end guiReadHand

-- a scrollbar's number (this engine reads a startValue of 0 as empty)
private function guiReadNumber pValue
   if the number of chars of pValue is 0 then return 0
   return pValue
end guiReadNumber

-- a menu button: an option menu is a choice, a tabbed one tabs, a pulldown in the menu bar a menu,
-- a popup a popup (with no on=: the handler that pops it up is a script, not carried)
private command guiReadMenu pObj, pIn, @xW
   local tMode, tItems
   put the menuMode of pObj into tMode
   put guiReadItems(the text of pObj) into tItems
   switch tMode
      case "option"
      case "comboBox"
         put "choice" into xW["kind"]
         put tItems into xW["label"]
         guiOptPut xW, "value", the label of pObj
         if tMode is "comboBox" then guiOptPut xW, "x-style", "combo"
         break
      case "tabbed"
         put "tabs" into xW["kind"]
         put tItems into xW["label"]
         if the menuHistory of pObj is an integer then
            guiOptPut xW, "value", line (the menuHistory of pObj) of the text of pObj
         end if
         break
      case "pulldown"
         if pIn is "menubar" then
            put "menu" into xW["kind"]
            put tItems into xW["label"]
         else
            put "pulldown menu outside the menu bar:" && tItems into xW["unknown"]
         end if
         break
      case "popup"
         put "popup" into xW["kind"]
         put tItems into xW["label"]
         break
      default
         put tMode && "menu:" && tItems into xW["unknown"]
   end switch
end guiReadMenu

-- a field: a list, words (a label), one line to type (field) or many (text)
private command guiReadField pObj, @xW
   local tText, tLines
   put the text of pObj into tText
   if char -1 of tText is return then delete char -1 of tText
   put the number of lines of tText into tLines
   if the listBehavior of pObj then
      put "list" into xW["kind"]
      put guiReadItems(tText) into xW["label"]
      if the hilitedLines of pObj is not empty then
         guiOptPut xW, "value", line (item 1 of the hilitedLines of pObj) of tText
      end if
      exit guiReadField
   end if
   if the lockText of pObj and tLines <= 1 and not the vScrollbar of pObj then
      put "label" into xW["kind"]
      put guiReadClean(tText) into xW["label"]
      exit guiReadField
   end if
   if the vScrollbar of pObj or the height of pObj > 40 or tLines > 1 then
      put "text" into xW["kind"]
   else
      put "field" into xW["kind"]
   end if
   if the lockText of pObj then guiOptPut xW, "x-readonly", "true"
   if tLines > 1 then
      put tLines && "lines of text in" && quote & the short name of pObj & quote && "not carried (a .gui line holds one)" into xW["note"]
   else
      guiOptPut xW, "value", tText
   end if
end guiReadField
