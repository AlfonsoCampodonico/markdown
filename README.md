# markdown

A native Markdown editor for macOS, written in [Limen](https://github.com/AlfonsoCampodonico/limen-lang).

![A note beside its page](docs/mac-note.png)

It opens a folder of plain `.md` files. The text is on the left and its page is on the right, drawn as you type.

- **Folders and notes** in the sidebar, with search over every note.
- **Links between notes**: `[[Note]]`, `[[Note#Heading]]` and `[[Note|shown text]]`. Each page ends with the notes that link to it, and renaming a note changes the links to it.
- **Markdown**: CommonMark's headings, lists, quotes, code, links and emphasis, with tables, to-do boxes you can click, callouts (`> [!tip]`), `==highlights==`, `~~strikethrough~~` and `#tags`.
- **LaTeX** between `$` or `$$`: fractions, roots, scripts, sums and integrals, matrices, cases, aligned lines, accents and Greek. A command it does not know shows as it is written.
- **Its own font**: notes and code are in Limen Mono, a monospaced font that comes with the app.
- **Files stay yours**: a note is saved half a second after you stop typing. When another program changes a note you are also changing, both texts are kept. Deleted notes go to `.trash` in the folder.

## Install

You need a Mac with Apple silicon and macOS 15 or later.

1. Download the zip from the latest [release](https://github.com/AlfonsoCampodonico/markdown/releases), open it, and move **Markdown** to Applications.
2. Open it. macOS stops it, because it is not signed with an Apple developer account.
3. Go to **System Settings > Privacy & Security**, scroll down, and click **Open Anyway**.

Or do steps 2 and 3 in Terminal:

```sh
xattr -dr com.apple.quarantine /Applications/Markdown.app
```

The app asks for a folder the first time. Hold **Option** while it opens to choose another.

To build it yourself, with Xcode's command line tools and a Limen built from its `main` branch:

```sh
sh mac/build.sh path/to/limen     # makes dist/Markdown.app
```

## For assistants (MCP)

The app is also a [Model Context Protocol](https://modelcontextprotocol.io) server for the folder it opens. Assistants can read, search, create, edit and move notes. They can't delete them.

```sh
claude mcp add notes -- /Applications/Markdown.app/Contents/MacOS/Markdown mcp
```

Or, in a client's JSON settings:

```json
{ "mcpServers": { "notes": { "command": "/Applications/Markdown.app/Contents/MacOS/Markdown", "args": ["mcp"] } } }
```

The window shows an assistant's changes within a second or two.

## What it can't do yet

- Pictures show as their description: Limen's drawings have no images.
- A web link copies its address when clicked: a Limen program can't open another program.

## How it is made

| | |
| :-- | :-- |
| `md/` | parses Markdown and LaTeX |
| `page/` | lays a note out, with the widths of the Mac's letters |
| `fonts/` | Limen Mono, the app's font |
| `app/` | the notes on disk, the window, and the MCP server |
| `bench.lmn` | times opening, typing and searching |
| `mac/` | the app bundle, its launcher, and what checks them |

A Limen program holds only what it is granted: the window gets your notes' folder, its window, file dialogs and the clipboard, and the MCP server gets the folder alone. Neither can use the network.

```sh
sh mac/test.sh path/to/limen      # the tests
```

## Licenses

The app is under the [MIT license](LICENSE). Limen Mono is a modified [Iosevka](https://github.com/be5invis/Iosevka), under the [SIL Open Font License](fonts/OFL.md).
