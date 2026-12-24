# Tables and boards of notes

A note whose front matter has `view: table` or `view: board` shows the notes of a folder. Each note is a row or a card, and its front matter has what is in the cells.

```yaml
---
view: board
folder: Projects
group: status
columns: [To do, Doing, Done]
show: [due, tags]
sort: due desc
filter: status != Dropped
---
```

| | |
| :-- | :-- |
| `view` | `table` or `board` |
| `folder` | whose notes, with those in the folders inside it. Without it, the folder the note is in. `.` is all of them |
| `group` | the property that a board's columns are for, `status` without it |
| `columns` | the columns that are always there, in this order. Others come from the notes |
| `show` | the properties to show. Without it, those that most of the notes have |
| `sort` | a property, with `desc` after it to start from the last. Without it, by name |
| `filter` | `property = value` or `property != value` |

You can set all of it from the buttons over the notes, except `folder` and `columns`. ⌘2 shows the front matter to write in.

A property that is `true` or `false` is a box to tick. `[a, b]` is several values. Templates, and other notes with a `view`, are left out.
