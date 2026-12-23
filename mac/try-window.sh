#!/bin/sh
# Pictures of the app at work, in _build/pictures: sh mac/try-window.sh LIMEN-REPO
# Its window is worked by a script (dev/ui/drive.sh in Limen's repository),
# in light and in dark; then Markdown.app itself is opened, as from Finder.
set -e
cd "$(dirname "$0")/.."
repo=$(cd "$1" && pwd)
pics=$PWD/_build/pictures
rm -rf "$pics" _build/notes
mkdir -p "$pics" _build/notes
notes=$PWD/_build/notes

# drive NAME STEPS: stopped after 60 seconds
drive() {
  UI_SHOT=$pics/$1 sh "$repo/dev/ui/drive.sh" "$repo/_build/limen" "$PWD/markdown.lmn" "$2" --grant "fs=$notes" &
  p=$!
  (sleep 60; kill $p 2> /dev/null) & k=$!
  s=0; wait $p || s=$?
  kill $k 2> /dev/null || true
  wait $k 2> /dev/null || true
  echo "$1: exit $s"
  return $s
}

mode=$(defaults read -g AppleInterfaceStyle 2> /dev/null || echo Light)
# the first note, the second, typing in it, the page alone, a new name
drive work "1500 p;1600 s0;2600 p;2700 te0 typed é ;4200 p;4300 m42;5000 p;5100 m41;5600 m1;6600 p1;6700 q1;7400 q"
grep -rq "typed é" "$notes"
if [ "$CI" ]; then
  defaults write -g AppleInterfaceStyle Dark
  drive dark "1500 p;1600 s0;2600 p;2700 q"
  [ "$mode" = Dark ] || defaults delete -g AppleInterfaceStyle

  # the app as Finder opens it: first asking for a folder, then with one
  kept="$HOME/Library/Application Support/Markdown"
  rm -rf "$kept"
  open dist/Markdown.app
  sleep 6
  screencapture -x "$pics/app-asks.png" || true
  pgrep -fl -- --choose
  pkill -f -- --choose
  sleep 1
  mkdir -p "$kept"
  printf %s "$notes" > "$kept/folder"
  open dist/Markdown.app
  sleep 6
  screencapture -x "$pics/app-open.png" || true
  pgrep -fl markdown-notes
  # it closes its window first, and says that it did not quit at once
  osascript -e 'tell application "Markdown" to quit' || true
  sleep 2
  if pgrep -fl markdown-notes; then
    echo "it did not quit" >&2
    exit 1
  fi
fi
find "$pics" -size 0 -delete
ls "$pics"
