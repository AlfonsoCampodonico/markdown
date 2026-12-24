# Limark

A native Markdown editor for macOS, written in [Limen](https://github.com/AlfonsoCampodonico/limen-lang).

![A note, written on its page](docs/mac-note.png)

It opens folders of plain `.md` files. You write right on the formatted page, and the signs of Markdown show only where you are writing.

- **Written as it reads**: headings, lists, to-do boxes, tables and formulas look finished while you type. Type `/` to add one, or select words for a bar that formats them. ⌘2 shows the plain Markdown, and ⌘3 both side by side.
- **Folders and notes** in the sidebar, with search over every note and **⌘K** to go to one. A new note or folder is named right there, and deleting one can be undone.
- **Any folder, or several**: ⌘O, or **Add a folder** at the end of the sidebar, puts one more in the same window, with a section of its own that folds. Point at its name for a **+** that adds a note; a right click has the rest, such as closing it. **File > Open Recent** has the ones you closed. Search and links go across all that are open. Each comes back as you left it.
- **Move and fold**: point at a paragraph, a heading or a list item for a grip to drag it by, or use ⌥⌘↑ and ⌥⌘↓. A heading folds what is under it, and moves with it while it is folded. **View > Outline** (⌥⌘O) lists the headings beside the page.
- **Tabs**: ⌘T opens one, and so does **Open in New Tab** in a note's menu. ⌥⌘← and ⌥⌘→ go between them.
- **Daily notes and templates**: **Today** in the sidebar (⇧⌘D) opens the note of the day, `Daily/2026-12-24.md`, and makes it when there is none. Every note in a `Templates` folder is a template: start a note with it from **File > New from Template**, or type `/` and its name to put it in one. `{{title}}`, `{{date}}`, `{{time}}`, `{{date:dddd D MMMM}}` and `{{cursor}}` are filled in. A template called Daily is what each day starts with.
- **Properties**: ⇧⌘P adds one, such as a status, a due date or tags. They are at the top of the page, and in the note's front matter.
- **Tables and boards of notes**: a right click on a folder makes a table or a board of its notes, by their properties. Sort and filter it, write in its cells, drag a card to another column, or add a note there. It is a note too, with its settings in the front matter ([how](docs/views.md)).
- **Graph**: ⇧⌘G shows your notes and the links between them. Click one to open it.
- **Favorites** (⌘D) stay at the top, and a note can have its own icon and color, from the menu on its title. They are kept in the note's front matter, as `icon:` and `color:`.
- **Links between notes**: type `[[` and pick one. `[[Note]]`, `[[Note#Heading]]` and `[[Note|shown text]]`. Each page ends with the notes that link to it, and renaming a note changes the links to it.
- **Pictures** show in the note: paste one, drop it on the page, or type `/picture`. The file is kept in an `attachments` folder beside the note. `![A cat|300](cat.png)` sets its width, `![[cat.png]]` works too, and a second click on a picture shows how it is written.
- **Markdown**: CommonMark's headings, lists, quotes, code, links and emphasis, with tables, to-do boxes you can click, callouts (`> [!tip]`), `==highlights==`, `~~strikethrough~~` and `#tags`.
- **LaTeX** between `$` or `$$`: fractions, roots, scripts, sums and integrals, matrices, cases, aligned lines, accents and Greek. A command it does not know shows as it is written.
- **Its own font**: notes and code are in Limen Mono, a monospaced font that comes with the app.
- **Files stay yours**: a note is saved half a second after you stop typing. When another program changes a note you are also changing, both texts are kept. Deleted notes go to `.trash` in the folder.

## Install

You need a Mac with Apple silicon and macOS 15 or later.

1. Download the zip from the latest [release](https://github.com/AlfonsoCampodonico/markdown/releases), open it, and move **Limark** to Applications.
2. Open it. macOS stops it, because it is not signed with an Apple developer account.
3. Go to **System Settings > Privacy & Security**, scroll down, and click **Open Anyway**.

Or do steps 2 and 3 in Terminal:

```sh
xattr -dr com.apple.quarantine /Applications/Limark.app
```

The app asks for a folder the first time. Version 0.1.0 was called Markdown: Limark opens the folder you had in it, and you can delete the old app. If an assistant uses it, give it the new path below.

To build it yourself, with Xcode's command line tools and a Limen built from its `main` branch:

```sh
sh mac/build.sh path/to/limen     # makes dist/Limark.app
```

## For assistants (MCP)

Limark is also a [Model Context Protocol](https://modelcontextprotocol.io) server for the folders you share. Assistants can read, search, create, edit and move notes. They can't delete them.

**File > Assistants** has a tick for each open folder: an assistant reaches only those you share, also when others are open. If you had version 0.2.0, the folder you had open stays shared. An assistant notices a change once it is opened again.

The same menu connects one. For Claude Desktop it shows what it will add to its settings, keeps the servers that are there, and adds it when you say so. For Claude Code and other apps it gives you what to paste:

```sh
claude mcp add -s user limark -- /Applications/Limark.app/Contents/MacOS/Limark mcp
```

```json
{ "mcpServers": { "limark": { "command": "/Applications/Limark.app/Contents/MacOS/Limark", "args": ["mcp"] } } }
```

The window shows an assistant's changes within a second or two.

## What it can't do yet

- Pictures from the web show as their description: the app doesn't use the network.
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

A Limen program holds only what it is granted: the window gets the folders you opened, its window, file dialogs and the clipboard, and the MCP server gets the shared folders alone. Neither can use the network. To open another folder, Limen's helper outside the sandbox shows the panel, and macOS lets the window have the folder you pick there and no other. The window may also reach the folders you opened last, so that **Open Recent** can bring them back.

```sh
sh mac/test.sh path/to/limen      # the tests
```

## Licenses

The app is under the [MIT license](LICENSE). Limen Mono is a modified [Iosevka](https://github.com/be5invis/Iosevka), under the [SIL Open Font License](fonts/OFL.md).
