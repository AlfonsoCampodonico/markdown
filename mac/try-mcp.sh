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
