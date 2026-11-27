# UI review brief

You are reviewing one or more versions of the same page, as a design owner would
before accepting it. Each version is a folder named by a letter, in no particular
order. They show the same made-up data.

## What you have

Everything you may use is in this folder, the one that contains this brief:

- `guidance.md`: the project's taste file (its rules and what the page is for).
- `principles/PRINCIPLES.md`: general UI principles, each with a question to ask, an example
  with pictures in `principles/img/` (look at them), and when it doesn't apply.
- `<version>/<state>.png`: screenshots of each state.
- `<version>/<state>.txt`: an inventory of what is visible in that screenshot, one
  element per line: id, kind, text, state (open, on, current, disabled, cut = text
  cut short), box `x,y,widthxheight` in CSS pixels, and type (size/weight colour).
- `<version>/capture-log.txt`: which states were captured and what each menu is.

The states are the same everywhere: `default`; `menu-N` (one toolbar popup open);
`opened` (the first event opened); `scrolled` (the list scrolled down 700px);
`filtered` (one action filter applied); `row-hover` (pointer on the first row);
`narrow` (900px wide). A missing state was unavailable or identical to `default`.

## Rules

- Read only files in this folder. Don't open other files, run git, search the
  computer or the web, or look at any source code. If you can't judge something from
  these files, say so instead of looking elsewhere.
- Judge what is visible. Don't guess at code, and don't report a state you can't see
  (motion, cursor shape, what happens on click).
- Write in plain language. Name the thing on screen, then what's wrong with it.

## Step 1: glance (do this first, before reading guidance.md or the principles)

For each version, open only `default.png` and write down your first reaction in one
line: is it fine, too busy, ugly, broken, or something else, where does the eye go
first, and what is the single worst thing about it. Don't revise these after Step 2.

## Step 2: review

Read `guidance.md` and `principles/PRINCIPLES.md`, and look at the example pictures. Then, for each version, look at every state image, using the
inventory for exact text and positions. Report the problems a careful design owner
would ask to have fixed. For each one give:

- `version`, `state` (where it is most visible) and `elements` (inventory ids, if any)
- `problem`: what is wrong, in one or two sentences
- `rule`: a few quoted words from guidance.md, or a principle id from PRINCIPLES.md
  (for example `say-once`), that it breaks; or `"no written rule"`
- `severity`: `blocks` (broken or misleading), `should-fix`, or `minor`
- `confidence`: `high`, `medium` or `low`

Up to 15 per version, most important first. Report a problem once per version, at
the state where it shows best. Fewer, well-founded findings beat a long list.

## Output

Write one JSON file next to this brief, named in your task, shaped like this:

```json
{
  "reviewer": "<your model>",
  "glance": { "P": "...", "Q": "...", "R": "...", "S": "..." },
  "findings": [
    { "version": "P", "state": "default", "elements": ["e12"], "problem": "...",
      "rule": "...", "severity": "should-fix", "confidence": "medium" }
  ],
  "notes": "anything that limited the review"
}
```

Then reply with one line saying the file is written.
