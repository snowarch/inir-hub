@AGENTS.md

## In Claude Code

- The skill `hub-item` (`.claude/skills/hub-item/SKILL.md`) is the whole path for a new item or a change to one, from
  the template to the pull request. Use it for any item work.
- The rules in `.claude/rules/hub-*.md` load by themselves when you open the files they cover; read `hub-items.md`
  first anyway.
- Run `inir hub check` yourself after each round of edits and fix what it prints before showing the person anything.

## When the work is poor

Signs: the person rejects the result or asks again; `inir hub check` or CI fails after you said it passed; the item
ignores the family it is worn with (outlines or accent rings to mark "on", coloured headings, text scaled or blurred,
plain rectangles where the family has a control); you claim something you did not see running.

Then stop adding. Fix that defect everywhere in the item with the family's own parts. Remove what the work left
behind: unused files, code and keys, comments that repeat the code, debug output, test installs
(`inir hub remove <id>`). If a rule or the check should have caught it, name the rule (`.claude/rules/hub-*.md`) or
the check in the pull request so the maintainers add it. Never reshape code to slip past a check.
