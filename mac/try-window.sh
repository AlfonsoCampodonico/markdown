#!/bin/sh
# Pictures of the app at work, in _build/pictures: sh mac/try-window.sh LIMEN-REPO
# Its window is worked by a script (dev/ui/drive.sh in Limen's repository),
# in light and in dark; then Limark.app itself is opened, as from Finder.
set -e
cd "$(dirname "$0")/.."
repo=$(cd "$1" && pwd)
pics=$PWD/_build/pictures
rm -rf "$pics" _build/notes
mkdir -p "$pics" _build/notes
notes=$PWD/_build/notes

# where a program that crashed was, from the report that macOS writes
fell() {
  sleep 8
  r=$(ls -t "$HOME"/Library/Logs/DiagnosticReports/program*.ips 2> /dev/null | head -1)
  [ "$r" ] || { echo "no crash report"; return 0; }
  python3 - "$r" <<'P'
import json, sys
r = json.loads(open(sys.argv[1]).read().split("\n", 1)[1])
print(r.get("exception"), r.get("termination"), r.get("asi"))
for f in [t for t in r["threads"] if t.get("triggered")][0]["frames"][:45]:
    print("  ", r["usedImages"][f["imageIndex"]].get("name"), f.get("symbol", hex(f["imageOffset"])), f.get("symbolLocation", ""))
P
}

# drive NAME STEPS: stopped after three minutes, since it compiles the app first,
# which takes a slow Mac most of one
drive() {
  UI_SHOT=$pics/$1 sh "$repo/dev/ui/drive.sh" "$repo/_build/limen" "$PWD/markdown.lmn" "$2" --grant "fs=$notes" &
  p=$!
  (sleep 180; kill $p 2> /dev/null) & k=$!
  s=0; wait $p || s=$?
  kill $k 2> /dev/null || true
  wait $k 2> /dev/null || true
  echo "$1: exit $s"
  [ $s = 0 ] || [ $s = 143 ] || fell
  return $s
}

mode=$(defaults read -g AppleInterfaceStyle 2> /dev/null || echo Light)
# the first note on its page; a new one, named in the sidebar; typing in it; the page
# alone; a folder; and the note in the trash, with Undo
drive work "1500 p;1600 mNew Note;2600 p;2700 yPlans;3500 te0 # typed é ;5000 p;5100 mReading;5900 p;6000 mPage;6500 mNew Folder;7300 yWork;8100 mNew Note;8900 yDeep;9700 p;9800 mDelete Note;10800 p;11800 q"
grep -q "typed é" "$notes/Plans.md"
[ -d "$notes/Work" ] && [ ! -e "$notes/Work/Deep.md" ] && [ ! -e "$notes/Deep.md" ]
if [ "$CI" ]; then
  defaults write -g AppleInterfaceStyle Dark
  drive dark "1500 p;1600 s2;2600 p;2700 q"
  [ "$mode" = Dark ] || defaults delete -g AppleInterfaceStyle

  # the app as Finder opens it: first asking for a folder, then with one
  kept="$HOME/Library/Application Support/Limark/state.json"
  old="$HOME/Library/Application Support/Markdown"
  rm -rf "$(dirname "$kept")" "$old"
  open dist/Limark.app
  sleep 6
  screencapture -x "$pics/app-asks.png" || true
  pgrep -fl -- --choose
  pkill -f -- --choose
  sleep 1
  # the folder that version 0.1.0 kept
  mkdir -p "$old"
  printf %s "$notes" > "$old/folder"
  open dist/Limark.app
  sleep 6
  screencapture -x "$pics/app-open.png" || true
  pgrep -fl limark-notes
  # what the window looked like is kept, and it opens a folder it was in
  # before when it is asked to
  grep -q '"open"' "$kept"
  other=$PWD/_build/other
  rm -rf "$other" && mkdir -p "$other"
  echo "# Another" > "$other/Another.md"
  python3 - "$kept" "$other" <<'P'
import json, sys
k = json.load(open(sys.argv[1]))
k["folders"].append(sys.argv[2])
json.dump(k, open(sys.argv[1], "w"))
P
  osascript -e 'tell application "Limark" to quit' || true
  sleep 2
  open dist/Limark.app; sleep 5
  osascript -e 'tell application "System Events" to tell process "Limark" to click menu item "other — _build" of menu 1 of menu item "Open Recent" of menu 1 of menu bar item "File" of menu bar 1' || echo "no leave to press the menu"
  sleep 6
  screencapture -x "$pics/app-other.png" || true
  pgrep -fl limark-notes
  "$PWD/dist/Limark.app/Contents/MacOS/Limark" --folders
  # it closes its window first, and says that it did not quit at once
  osascript -e 'tell application "Limark" to quit' || true
  sleep 2
  if pgrep -fl limark-notes; then
    echo "it did not quit" >&2
    exit 1
  fi
fi
find "$pics" -size 0 -delete
ls "$pics"
