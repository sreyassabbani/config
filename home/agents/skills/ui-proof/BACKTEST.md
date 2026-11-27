# Backtest 1: does applying the written rules to the render catch real defects?

Run on 2026-11-26. The evidence is in `backtest/`, kept on this machine only (it predates the data clean-up): the brief, the guidance, the
answer key, the key to the letters, both reviewers' raw output, and the verified
report with crops.

## Setup

- **Versions.** Four versions of IA's admin audit log, shown to the reviewers under
  shuffled letters:

  | Letter | Build | When |
  |---|---|---|
  | R | `5d0e6607` | Nov 4 |
  | Q | `9d04f012` | Nov 23, 14:39 |
  | S | `e607cfc7` | Nov 23, 21:44 |
  | P | today's `main` | control |

- **Captures.** The same generic states at every version: 10 to 13 states each, 46
  screenshots in all, each with an inventory of what's on screen.
- **Guidance.** Only docs that existed before the owner's corrections:
  `design-context.md` verbatim, the quality guide's Avoid/Review lines, and a
  neutral description of the page. Nothing in it came from the defects being scored.
- **Answer key.** Written before either reviewer ran. It lists 14 defects visible
  in the captures: 9 that broke a rule already written down, and 5 that had none.
- **Reviewers.** Each got its own copy of the packet, under a read-only-this-folder
  rule. Both ran as subagents, so they were billed to the subscriptions, not the API.

## Results

| | Claude Opus 5.5 (xhigh) | GPT-6.2 Sol (low) |
|---|---|---|
| Time | ~8.5 min | ~1.5 min |
| Findings | 47 | 23 |
| Citing evidence that doesn't exist | 0 | 0 |
| **Known defects caught** | **7 of 14** | **3 of 14** |
| …that broke a written rule | 5 of 9 | 1 of 9 |
| …with no written rule | 2 of 5 | 2 of 5 |
| First look called the right versions busy or broken | 2 of 3 (called R "fine and dense") | 3 of 3 |

**Caught by Claude:**
- R: opened detail repeats the record, search and toolbar scroll away;
- Q: icons don't distinguish verbs, detail repeats the record, header disappears on scroll;
- S: Record column pushed off-screen, chat rows taller than the rest.

**Caught by Sol:**
- R: toolbar scrolls away;
- Q: header disappears on scroll;
- S: Record column off-screen.

**Missed by both:**
- 47: count wording too verbose;
- 29: detail text hierarchy;
- 35: pagination scrolls away;
- 54: "Person" should say it's the actor (missed at both S and P);
- 56: the November list being congested (only Sol's first look caught it).

These need the owner's taste written down before any reviewer can catch them.

**The two runs used unequal effort** (xhigh vs low), and 14 items is a small
sample. So this is evidence of direction, not a ranking of the models.

## Beyond the answer key

Both reviewers independently found things the key didn't list:

- **Record cells drop what changed** (role given, new status, failed sign-in count),
  at Q, R and S. That is the substance of the owner's Nov 25 "record column is
  mundane" correction, found on versions from Nov 4 and Nov 23.
- **Every filter has two entry points** (chips and header icons), on today's
  `main`. This is already an open item in the owner's notes.
- **On today's `main`, scrolling cuts the day heading in half at the list's top
  edge.** Confirmed in the pixels. Whether day headings should stay pinned is the
  owner's call.
- **The Action menu is cut at its bottom edge** at Q (Sol). That's defect 07, which
  the key missed.

Claude also raised several new items on today's `main` for the owner to judge:
- the Columns button's sliders icon reads as "filters";
- the search field shrinks 11px when "events" becomes "matches";
- the Record filter lists 13 storage-level types;
- the search help mixes UTC and local dates.

## Noise, and what fixes it

- **11 findings are about counts.** The harness's data stub doesn't filter its
  totals, and the verify step tags these for confirmation on the real app. Fix:
  make the stub's counts honest.
- **"The opened event shows only time and JSON"** (both reviewers) contradicts a
  decision the owner made. The reviewers couldn't know it. Fix: owner decisions go
  in the taste file as accepted.
- **The verify step's cut-text tag also fires on overlap wording** ("cuts through"),
  and my first code check for the day-heading issue tested the wrong mechanism.
  Fix: verify the visible symptom, not a guessed cause.

## What this says

1. **The thesis holds in part.** A strong reviewer applying only the old written
   rules to renders caught 5 of 9 defects that agents shipped despite those rules.
   That's half the written-rule failures, with no help from the owner.
2. **Written rules aren't enough on their own.** Defects with no written rule were
   caught only when they were mechanical (scrolling), which is the code checks' job
   anyway. Taste items (wording, labels, hierarchy) need the taste file.
3. **The first look is cheap and accurate.** Both reviewers' one-line verdicts
   matched the real state of each version. It is worth running on every change,
   probably with a cheaper model (untested).
4. **Reviewers find real issues beyond any answer key,** including one the owner
   raised two days later. Because of that, how often a reviewer is wrong can only be
   measured with the owner judging new findings.

## Second run: adding Jain's principle cards (2026-11-27)

The same packets and answer key, with the 29 cards and their example pictures added to
the guidance. The cards contain none of IA's defects.

| | Claude Opus 5.5 | GPT-6.2 Sol (low) |
|---|---|---|
| Known defects caught, old docs only | 7 of 14 | 3 of 14 |
| Known defects caught, old docs + cards | 5 of 14 | 5 of 14 |
| …that broke a written rule (with cards) | 4 of 9 | 3 of 9 |

- **The count didn't move in a way 14 items can show.** Claude dropped two it caught
  the first time (the header scrolling away, taller chat rows); Sol gained two (the
  opened detail repeating the row, at two versions).
- **The same reviewer finds different things from run to run,** so one run is a sample.
- **The cards changed what reviewers looked for.** About half their findings cited a card
  (Claude 22 of 43, Sol 10 of 23; most often `say-once` and `plain-words`). Claude with the cards proposed grouping
  rows by day and adding avatars, which the owner later chose. It flagged icon
  colours that carry no meaning and missing hover feedback on rows. Sol flagged
  "Stored JSON" as jargon for a non-technical admin.
- **To measure the cards properly,** use three or more runs per arm, or the forward
  test on new changes.

## Next

- **The forward test:** the owner triages the 16 findings on today's `main`
  (`backtest/report/report.md`, section P). That gives the first real false-alarm rate.
- **Rerun with matched effort** (both at high), and add the taste file as a third arm.
- **Make the stub's counts honest,** and add the owner's decisions to the taste file.
