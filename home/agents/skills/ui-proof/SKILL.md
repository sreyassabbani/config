---
name: ui-proof
description: Use before building or handing back any change to web UI or UX (including interactions that hit the backend), when asked to review, audit or check a page's UI, and when the owner corrects something in the UI. Renders the real page with busy data in its common states, runs exact checks, has a fresh model apply the project's taste file and the shared principles to the render, and reports only what's new. Turns an owner's UI correction into a rule.
---

# ui-proof

Prove a UI change on the rendered page before claiming it's done. Read these as needed:
- [SPEC.md](SPEC.md): how it works and what it costs.
- [principles/PRINCIPLES.md](principles/PRINCIPLES.md): 29 cards, each with a question,
  an example and when it doesn't apply.
- [ORIGINS.md](ORIGINS.md) and [BACKTEST.md](BACKTEST.md): why it exists and how it scored.

Experimental (v0).

## The rules

1. **Before building:** fill in the change card at the end of PRINCIPLES.md (job, next
   step, what you're leaving out, states touched, and each backend action's choice
   of act-first+undo or confirm). Put it in your plan.
2. **Before saying done or fixed:** look at a ui-proof render of the change. When the
   owner pointed at a spot, show that same crop before and after.

## Steps

**IA App** (`FCSIA/app`, adapter in `scripts/ui-proof/`; its README lists every command):

1. **Build** the change and `main`: `[SECTION=audit|users] ./rev.sh <commit> <name>`.
2. **Capture** each: `node states.cjs out/<name> <packet>/<letter> '<filter query>'`.
3. **Checks:** `shoot.cjs`, plus `probe.cjs` and `probe2.cjs` on the audit page. Only
   flags that are new compared with `main` matter.
4. **Glance and review:** copy [brief.md](brief.md), the project's taste file (as
   `guidance.md`) and `principles/` into the packet. Hand the packet to a fresh
   subagent that hasn't seen your change, and tell it to read only the packet. A
   second model is optional. It writes JSON.
5. **Verify and report:** `node scripts/verify.cjs <packet> <report dir> <review.json>...`
   drops findings citing evidence that isn't there, tags doubtful ones, and writes
   `report.md` with outlined crops.
6. **Act:** fix enforced check failures and high-confidence findings. List the rest
   for the owner, with crops. A finding tagged "touches stubbed data" needs the real
   app first.

**Other projects:**
- `scripts/site.cjs` checks a static build.
- `scripts/url-capture.mjs` captures a running app as each kind of viewer, with
  `views.mjs` and `contact.mjs`.
- `scripts/pair.cjs` makes before/after images.
- Run `npm install --prefix scripts` once first.
- Start a taste file from [TEMPLATE.md](TEMPLATE.md).

## When the owner corrects something

1. Add one rule line to the project's taste file, citing a principle id where one
   fits, with the before/after crops as its example and the stage set to `staged`.
2. If it's measurable, add a check: calibrate it on current `main`, then run it on
   history. It must flag before the fix and clear after.

## Limits

- **Screenshots can't show** cursor shape, motion or what a click does. Say what
  wasn't checked.
- **Stubbed data** can produce false findings about counts.
- **A model's finding is a lead, not a verdict.** The owner approves material visual
  changes.
- **Jain's example images** (`principles/img/`) and raw backtest evidence
  (`backtest/`) are kept only on this machine and stay out of the public repo.
