Limark gets what you may miss from Obsidian and Notion: an outline, folding, blocks you can drag, tabs, daily notes, templates, properties, tables and boards of notes, and a graph. Your notes stay plain Markdown files.

**New in 0.6.1**

- **No more three dots.** The bar over a note has a button for each way to see it, and for favorite, outline, graph, save a copy and delete.
- **Click the note's title** to rename or move it, give it an icon, or copy a link to it.
- **Point at a folder** in the sidebar for a **+** that adds a note. A right click on a folder or a note has the rest.

**New in 0.6.0**

- **Move a block**: point at a paragraph, a heading or a list item, and drag the grip beside it. **⌥⌘↑** and **⌥⌘↓** do the same.
- **Fold a section** with the arrow beside its heading, and see all headings in **View > Outline** (**⌥⌘O**).
- **Tabs**: **⌘T**, or **Open in New Tab** in a note's menu.
- **Daily notes**: **Today** in the sidebar (**⇧⌘D**).
- **Templates**: notes in a `Templates` folder. Start a note with one from **File > New from Template**, or type **/** and its name.
- **Properties**: **⇧⌘P** adds a status, a date, tags or anything else, and you write them at the top of the page.
- **Tables and boards of notes**: from a right click on a folder. Write in the cells, drag cards between columns, sort and filter.
- **Graph**: **⇧⌘G** shows your notes and their links.
- A **to-do** is now **⇧⌘T**, because **⌘T** is a new tab.

**New in 0.5.0**

- **Pictures show in the note**, on the formatted page and beside the Markdown. A picture is never wider than the text; a number after its words, as in `![A cat|300](cat.png)`, makes it smaller.
- **Paste a picture, drop it on the page**, type **/picture**, or use **Format > Picture…**. The file is kept in an `attachments` folder beside the note. For some files macOS doesn't let Limark read, it asks you first.
- **Click a picture** to select it, and click again to see its Markdown. Backspace removes it from the note; the file stays.
- **Move a note** to another folder and its pictures still show.

**New in 0.4.0**

- **⌘O** or **Add a folder** in the sidebar opens a folder in the same window. Your open note stays where it is, and nothing starts again.
- **Each folder is a section** that you can fold. A right click on it adds a note or a folder, shares it with assistants, or closes it. **File > Open Recent** brings a closed folder back as you left it.
- **Every note and folder has the same menu**, on a right click.
- Folders without notes, such as `node_modules`, no longer fill the sidebar.
- If you had 0.2.0 or older, Limark opens on one page. **⌘3** shows both sides.

**New since 0.2.0**

- **You write on the formatted page.** Headings, lists, to-do boxes, tables and formulas look finished as you type, and the signs of Markdown show only where you are writing. Your notes stay plain `.md` files. **⌘2** shows the Markdown.
- **Select some words** for a bar with headings, bold, italic, code, links and lists. Type **/** to add a heading, a table, a formula and more, and **[[** to pick a note to link to.
- **Assistants**: **File > Assistants** connects Claude Desktop, Claude Code or another app, and you choose which folders they reach.
- **A new sidebar**: favorites (**⌘D**) on top, a section for each folder, and an icon and color for a note, from the menu on its title.
- **⌘K** goes to a note.

Coming from 0.2.0: your folder, notes and settings stay as they are. Only the folder you had open stays shared with assistants.

## Install

You need a Mac with **Apple silicon** and **macOS 15** or later.

1. Download the zip below, open it, and move **Limark** to Applications.
2. Open it. macOS stops it, because it is not signed with an Apple developer account.
3. Go to **System Settings > Privacy & Security**, scroll down, and click **Open Anyway**.

The app asks for a folder of notes. A new or empty folder is good for a first try: it gets two notes that show what the app does.

Notes are plain `.md` files that the app saves as you type, so try it on a copy of notes you care about.

## Known limits

- Pictures from the web show as their description.
- Clicking a web link copies its address.
- With the app open, logging out may take a second try.

Tell us what breaks in [Issues](https://github.com/AlfonsoCampodonico/markdown/issues).
