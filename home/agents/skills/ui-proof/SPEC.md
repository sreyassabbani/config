# ui-proof: spec (v0)

Status: experimental. What exists, what was measured, and what is still a hypothesis
are marked. Why it exists: [ORIGINS.md](ORIGINS.md).

## What it does

Before a UI change reaches the owner, ui-proof renders the changed pages the way
people see them: real components, busy production-like data, the common states, at
two widths. It then runs four kinds of judgment over that render, cheapest first,
and hands the owner one short report of what is new compared with `main`. When the
owner corrects something anyway, the correction becomes a rule, so the same thing
never needs saying twice.

## What it fixes

| Owner's cost today (audit log, Nov 4–25) | What ui-proof changes |
|---|---|
| Agents never saw the page with busy data: tall rows, sideways scroll, cut text | It renders busy data in every state before the agent may say "done" |
| 29 of 57 defects broke rules already written down | Rules are applied to the render, not read before coding |
| 8 defects came back after a "fix" | Checks run against `main` on every change; a regression shows as new |
| 15 times the owner pointed at exact pixels | Every finding comes with a crop; an owner's crop becomes the test |
| 28 defects had no written rule | Each correction becomes a one-line rule with a before/after example |
| "Way too much, and ugly" was missed by itemized review | A first-look verdict comes before any list |

## How it works

```
change ──► 1 capture ──► 2 checks ──► 3 glance ──► 4 review ──► 5 verify ──► 6 report ──► owner
           (code)        (code)       (model,      (model,      (code)        (code)        │
                                       image)       image+text)                              ▼
                                                                               7 learn ◄── correction
```

| Stage | Who judges | Input | Output | Status |
|---|---|---|---|---|
| 1 Capture | code (headless browser) | the commit, a render recipe | PNG + inventory per state | built for IA (`states.cjs`) |
| 2 Checks | code | the render | pass/fail with numbers, new vs `main` | 12 checks built, backtested |
| 3 Glance | multimodal model, no rules | the default screenshot only | one-line verdict | built into the review brief |
| 4 Review | multimodal model | screenshots, inventories, taste file, principle cards | findings, each tied to a rule | built; one blind backtest ([BACKTEST.md](BACKTEST.md)) |
| 5 Verify | code | findings, inventories | drops made-up evidence, tags doubtful ones | built (`verify.cjs`) |
| 6 Report | code | verified findings, check results | verdict first, crops, only what's new | built (`verify.cjs`); no `main` diff yet |
| 7 Learn | strong model + owner | a correction (text and/or crop) | a rule line, an example pair, maybe a check | procedure only |

**Why this split.** Anything that is a measurement (overflow, cut text, a seam,
whether a header stays put) goes to code: it is exact, free, and never argues.
Models handle only what code can't judge, which is meaning: does this element earn
its place, does a label say what it means, is this too much. The glance is the fast,
intuitive "System 1" look: one image, no rules, one line. The review is the slow,
deliberate "System 2": the rules applied one by one, with evidence. (The note
mentioned "jev"; that wasn't found anywhere, so the glance is read as this System 1
step.) The owner stays the judge of taste that isn't written down yet.

### 1 Capture

- **Adapters** (how to get a page): `harness` (IA: the real page bundled with
  esbuild, data and auth stubbed, any commit, no worktree; `scripts/ui-proof/` in
  the IA repo); `static` (a built site
  folder, `scripts/site.cjs`); `url` (a running app, logged in as each kind of viewer, e.g. student and
  staff: `scripts/url-capture.mjs`, with `views.mjs` and `contact.mjs` to group
  identical views and lay them out for review).
- **States**, generic and the same at every commit, so the capture never points at
  a known defect: `default`, each toolbar popup open (up to 7), the first item
  opened, scrolled 700px, one filter applied, first row hovered, and 900px wide.
  Identical states are dropped.
- **Per state:** a PNG at device scale 1 (about 2,100 image tokens at 1550×1034),
  and an inventory listing each visible control and text element (id, kind, text,
  state, `cut` flag, box, type size and colour). The app's own navigation is left out,
  since it is visible in the screenshot.
- **Data** must be busy and realistic: IA's harness has about 2,250 events in the
  production mix and about 600 users (invented names).

### 2 Checks

- **Generic** (any page): sideways overflow, cut text by column, row heights,
  contrast, small tap targets, fonts loaded, decoration over text, first-screen
  density.
- **Page-specific** (written from corrections):
  - icon reuse, menu scroll, popover overflow, filter seam, nested surfaces;
  - pointer on triggers, sticky header and toolbar, column density.
- **Stages:** each check is `staged` (reports only) or `enforced` (blocks "done").
  A new check starts staged and is promoted after it stays quiet on pages the owner
  has approved.

### 3–4 Glance and review

One sealed brief per page (`brief.md` in the packet):
1. **Glance first:** the default screenshot only, before reading any guidance; one
   line on whether it's fine, busy, ugly or broken, where the eye goes, and the single
   worst thing.
2. **Then review:** read the taste file, look at every state, and report up to 15
   findings. Each one gives the version, state, inventory ids, problem, the rule it
   breaks (quoted) or "no written rule", severity and confidence.

The reviewer may read only the packet. In the IA backtest it was a fresh subagent; as
an API call it is one request with the images and text inline.

### 5 Verify

Code checks every finding against the inventory:
- **Dropped:** findings citing a state or element that doesn't exist.
- **Cut-text claims:** tagged confirmed or unconfirmed.
- **Counts and totals:** tagged "touches stubbed data, confirm on the real app",
  because the harness stubs queries.

### 6 Report

For each page, in this order:
1. the first-look verdict(s);
2. findings ordered by severity, each with an outlined crop;
3. dropped findings, listed separately.

Not built yet: comparing against `main` to show only new findings.

### 7 Learn

When the owner corrects something:
1. a strong model writes one rule line and attaches the before/after crops;
2. if the problem is measurable, it also writes a check and runs it on history (it
   must flag before the fix and clear after);
3. the rule enters the taste file as `staged`.

## Inputs a project provides

- **Taste file** (`taste.md`): the project's people and jobs, one short card per
  screen, rules (one line each, with how each is seen: `check:<name>`, `question`, or
  `eye`; a stage; a before/after example), references, and accepted exceptions.
  Every line must be checkable; anything else is cut.
- **Render recipe:** adapter, pages, filter query for the filtered state, widths, theme.

## Examples (real, from IA's history)

**The filter seam** (`check:seam`, Nov 23, owner-reported): the notch at the top edge
between "report" and ✕ is gone after `8ae0d29d`.

![seam](examples/seam.png)

**One icon for many verbs** (`check:iconShare`, 3.25 actions per icon before, 1.44
after `65ec687c`). The fix also squeezed the column until labels wrapped onto two
lines, a new defect the next run would catch.

![icons](examples/icons.png)

**Sideways scroll and tall chat rows** (the generic overflow and row-height checks,
Nov 25 prod report): before, the Record column sits off-screen and chat rows are
taller; after, every row is one line and the table fits.

![columns](examples/columns.png)

**Badges cut to "S." and "SUPPO…"** (the generic cut-text check on the Users table,
found by the harness and not reported by anyone): fixed with `meta.shrink: false`.

![roles](examples/roles.png)

## Cost

Measured packet for one page, the IA audit log at 12 states: about 25,600 image
tokens, 26,000 inventory tokens and 4,000 brief and guidance tokens, so about 55,000
input tokens. Output, including thinking, is estimated at 8,000 tokens. Prices are
standard per-million rates without caching¹.

| Per page, per run | Input | Output | Approx. cost |
|---|---|---|---|
| Capture + checks (local) | — | — | $0, about 1–2 min |
| Glance, Claude Haiku 5.5 | ~2.5K | ~0.1K | ~$0.0003 |
| Review, Claude Opus 5.5 ($4 / $20 per M) | ~55K | ~8K | ~$0.38 |
| Review, Claude Sonnet 5.5 ($2 / $10) | ~55K | ~8K | ~$0.19 |
| Review, GPT-6.2 Sol ($2 / $10)² | ~55K | ~8K | ~$0.19 |
| Review, Claude Haiku 5.5 ($0.10 / $0.50)³ | ~70K | ~8K | ~$0.01 |

So a change touching 2 pages costs about $0.75 with one Opus review per page, or
$1.15 with Opus and Sol both. `main`'s results are stored, so only the changed
version is reviewed. The backtest here (4 versions, both reviewers) is about $2.30 at
API prices; it actually ran on subscriptions as subagents.

¹ **Caching barely matters here.** Only the stable prefix can be cached: brief, taste
file and screen card, about 4–6K tokens. The images and inventories change every run.
On Opus 5.5, a cache read is $0.20/M instead of $4/M, saving about $0.02 per call
after the first (about 5%). A 5-minute write costs 1.25× ($5/M), about $0.005 extra
on the first call. The 5-minute TTL fits a builder rerunning within minutes. The
1-hour TTL writes at 2× and only pays off with 3 or more reads an hour. The bigger
levers are sending inventories only for states that need them (they are half the
input) and lower effort.

² GPT-6.2 Sol prices are from aggregators, not OpenAI's own page; cached input is
listed at $0.10/M, and one report says prompts placed in instructions were not cached.

³ Haiku 5.5's tokenizer counts about 30% more tokens. It is untested as a reviewer;
the November benchmark found cheap models weak at specific defects.

Image tokens are estimated as width × height ÷ 750, capped at about 4,784 at 2,576px
on current Claude models. No API key is on this machine, so the counts are estimates,
not `count_tokens` measurements.

## Validation

See [the backtest results](BACKTEST.md).
