# Where ui-proof came from

## The question

Kole Jain's videos argue that AI-made interfaces copy how things look without the
reason they exist. The owner asked whether UI review could be cheap and automatic
instead of the owner pointing at pixels.

## What failed first

Cheap models reviewing screenshots, Nov 9 (`~/config/docs/ui-review-comparison-2026-11-09.md`):
Luna missed the known defect in 15 of 15 trials; Haiku found it in 2 of 3, but only
with a prompt written after seeing it. Generic "find UI issues" review doesn't work.

## What worked

Render the real page from any commit with busy, production-like data, then run one
cheap, exact check per kind of defect. All six audit-log defects tested were
flagged before their fix and clear after it. Pointed at the Users table, the same
checks found problems nobody had reported.

## What the owner was paying

Audit log only, Nov 4–25. This is a lower bound: October's audit had 122 more findings.

| | |
|---|---|
| Corrections | 72, covering 58 distinct defects |
| Defects raised more than once | 8 |
| Screenshots attached | 47 images, 1 video |
| Words written in corrections | 6,537 |

## The finding that set the direction

IA had about 530 lines of design guidance across four files:

| File | Lines | Written |
|---|---|---|
| `design-context.md` | 74 | Nov 6 |
| `ui-quality-guide.md` | 270 | Nov 3 |
| `WEB_UI_WORKFLOW.md` | 130 | Aug 8, updated Nov 6 |
| `design-principles.md` | 59 | April (partly out of date) |

`AGENTS.md` tells agents to read them before every UI change. Even so, 29 of the 57
product defects broke a rule that was already written down, 12 of them almost word
for word. For example:

- "pointer and hover belong to the control that responds";
- "no fixed columns that waste space or squeeze long content";
- "a mixed feed needs distinctions between records".

The other 28 had no written rule; they were the owner's unwritten taste.

**More context isn't the fix.** Agents read prose before coding, and nothing applies
it to what they built. (Mapping: `research_notes/Cheap UI audits/audit-log-stats/defect-rules.csv`.)

## So the direction is

1. **Apply the rules to the render, not the intention.** Check what was built, in
   the states people actually see.
2. **Code checks first, models second.** Exact checks are free and don't argue. A
   model is used only for meaning, which a script can't judge.
3. **Verdict before details.** The owner's first reaction to a busy page was "way too
   much, and ugly"; an itemized review missed it.
4. **Corrections become rules once.** Each correction adds a one-line rule with a
   before/after example. It starts as a warning and becomes a gate once it stays
   quiet on approved pages, the same staged-then-enforced path as the audit schema.
5. **Measure the owner's minutes, not tokens.**

## Corrections to the record

- The icon check clears at `65ec687c` (the inline-detail rework), not at `e81a411a`.
  `e81a411a` only added the classifier, so the page didn't change.
- "52 corrections on migration day" was wrong. The table migration was Nov 10; Nov
  23 was simply the day the owner reviewed.
