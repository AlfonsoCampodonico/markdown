#!/bin/sh
# A folder of notes to look at the app with: sh mac/demo.sh DIR
set -e
[ "$1" ] || { echo "usage: sh mac/demo.sh DIR" >&2; exit 2; }
mkdir -p "$1" && cd "$1"
mkdir -p Projects Daily Templates Recipes

project() { # NAME STATUS DUE TAGS SHIPPED TEXT
  printf -- '---\nstatus: %s\ndue: %s\ntags: [%s]\nshipped: %s\n---\n\n%s\n' "$2" "$3" "$4" "$5" "$6" > "Projects/$1.md"
}
project "New website" Doing 2027-01-18 "design, web" false "The plan is in [[Garden plan]], and the words in [[Notes on writing]]."
project "Move the servers" "To do" 2027-02-02 "infra" false "See [[Reading list]] first, then [[New website]]."
project "Winter newsletter" Done 2026-12-12 "writing" true "Sent. It came from [[Notes on writing]]."
project "Photo archive" "To do" 2027-03-01 "home" false "Every picture since 2009, as in [[Garden plan]]."
project "Bike repair" Doing 2026-12-30 "home" false "New chain and brake pads."
project "Talk for March" "To do" 2027-03-14 "writing, web" false "About [[New website]] and what we learned."
printf -- '---\nview: board\ngroup: status\ncolumns: [To do, Doing, Done]\n---\n' > "Projects/Board.md"
printf -- '---\nview: table\nsort: due\n---\n' > "Projects/All projects.md"

cat > "Garden plan.md" <<'E'
---
status: Doing
due: 2027-03-20
tags: [home, spring]
shared: true
---

# Garden plan

The beds along the wall get the most sun, so the tomatoes go there. See [[Reading list]] for the books.

## Before March

- [x] Draw the beds
- [ ] Order seeds
- [ ] Mend the fence
  - Two posts on the north side

## In spring

1. Dig in the compost
2. Sow the peas
3. Plant out the tomatoes

> [!tip] Water in the morning
> The leaves dry before night.

## Costs

| What | How much |
|------|---------:|
| Seeds | 24 |
| Wood | 60 |

The rest of the year is in [[Tomato soup]] and the [[New website]].
E
printf '# Notes on writing\n\nShort sentences. One idea each. More in [[Reading list]].\n' > "Notes on writing.md"
printf '# Reading list\n\n- The Well-Tempered Garden, for the [[Garden plan]]\n- On Writing Well, for [[Notes on writing]]\n' > "Reading list.md"
printf '# Tomato soup\n\nFrom the [[Garden plan]]. Goes with [[Bread]].\n' > "Recipes/Tomato soup.md"
printf '# Bread\n\nAn overnight dough. Good with [[Tomato soup]].\n' > "Recipes/Bread.md"
printf -- '# {{date:dddd, D MMMM}}\n\n## Today\n\n- [ ] {{cursor}}\n\n## Notes\n\n' > "Templates/Daily.md"
printf -- '---\ndate: {{date}}\npeople:\n---\n\n# {{title}}\n\n## What was said\n\n{{cursor}}\n\n## To do\n\n- [ ] \n' > "Templates/Meeting.md"
printf '# Wednesday, 23 December\n\n## Today\n\n- [x] Order the seeds for the [[Garden plan]]\n- [ ] Call about the [[Move the servers]] dates\n' > "Daily/2026-12-23.md"
