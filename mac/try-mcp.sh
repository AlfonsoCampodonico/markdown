#!/bin/sh
# The app's MCP server, as an assistant starts it, on a folder of its own.
# It finds the folder where version 0.1.0, which was called Markdown, kept it.
set -e
cd "$(dirname "$0")/.."
home=$PWD/_build/home notes=$PWD/_build/mcp-notes
rm -rf "$home" "$notes"
mkdir -p "$home/Library/Application Support/Markdown" "$notes"
printf %s "$notes" > "$home/Library/Application Support/Markdown/folder"
printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18"}}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"create_note","arguments":{"path":"work/plan","text":"see [[Ana]]\n"}}}' \
  '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"edit_note","arguments":{"note":"plan","old":"see","new":"call"}}}' |
  CFFIXED_USER_HOME=$home dist/Limark.app/Contents/MacOS/Limark mcp | tee _build/mcp.out
[ "$(cat "$notes/work/plan.md")" = "call [[Ana]]" ]
[ "$(grep -c '"isError":false' _build/mcp.out)" = 2 ]

# with a second folder shared, and one open that is not
kept="$home/Library/Application Support/Limark/state.json" more=$PWD/_build/mcp-more
rm -rf "$more" && mkdir -p "$more" "$(dirname "$kept")"
echo "# Tea" > "$more/Tea.md"
python3 -c 'import json, sys; json.dump({"folders": [sys.argv[3]], "open": sys.argv[1:4], "shared": sys.argv[1:3]}, sys.stdout)' "$notes" "$more" "$home" > "$kept"
printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18"}}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"list_notes","arguments":{}}}' \
  '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"move_note","arguments":{"note":"Tea","to":"mcp-notes/work/Tea"}}}' |
  CFFIXED_USER_HOME=$home dist/Limark.app/Contents/MacOS/Limark mcp | tee _build/mcp.out
[ "$(grep -c '"isError":false' _build/mcp.out)" = 2 ]
grep -q 'mcp-more/Tea.md' _build/mcp.out
[ -e "$notes/work/Tea.md" ] && [ ! -e "$more/Tea.md" ]
[ "$(CFFIXED_USER_HOME=$home dist/Limark.app/Contents/MacOS/Limark --shared | wc -l)" -eq 2 ]
# and with none shared it says what to do
echo '{"folders": [], "open": [], "shared": []}' > "$kept"
if CFFIXED_USER_HOME=$home dist/Limark.app/Contents/MacOS/Limark mcp < /dev/null; then exit 1; fi

# what connecting Claude Desktop writes: all that was there, and the server
# once, with the place the app is in now
app=$PWD/dist/Limark.app/Contents/MacOS/Limark set=$PWD/_build/settings.json
printf '%s' '{"theme":"dark","mcpServers":{"files":{"command":"/bin/f","args":["a/b"]},"notes":{"command":"/old/Limark.app/Contents/MacOS/Limark","args":["mcp"],"env":{"A":"1"}}}}' > "$set"
"$app" --config "$set" > "$set.new"
python3 - "$set.new" "$app" <<'P'
import json, sys
d = json.load(open(sys.argv[1]))
assert d == {"theme": "dark", "mcpServers": {"files": {"command": "/bin/f", "args": ["a/b"]},
    "notes": {"command": sys.argv[2], "args": ["mcp"], "env": {"A": "1"}}}}, d
P
"$app" --config "$set.none" | grep -q '"limark"'
for bad in 'not json' '[]' '{"mcpServers":[]}'; do
  printf '%s' "$bad" > "$set"
  if "$app" --config "$set"; then echo "it took $bad" >&2; exit 1; fi
done
