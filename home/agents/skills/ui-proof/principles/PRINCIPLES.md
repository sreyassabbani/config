# Principles

Cross-project cards distilled from Kole Jain's 26 videos. The archive and raw notes
are in `ia-app/.local/kole-jain/` on this machine. The example images (his frames,
in `img/`) are kept on this machine only, out of the public repo. Each card gives:

- **Ask:** the question to put to the rendered screen.
- **Example:** Jain's own case. Pictures matter, because a stated rule often doesn't
  come through.
- **Flip:** when the card doesn't apply. It stops a rule being applied blindly.
- **Seen by:** how ui-proof notices it: `check` (code), `question` (model looking at
  renders), `state` (needs a captured state), `card` (decided before building) or `eye`
  (the owner).

A project's taste file points to cards by id and adds its own decisions. These
cards never contain a project's own defects, so they can be used in blind tests.

Tags say where a card applies: `list` (lists and tables), `menu`, `form`,
`detail` (opened item), `dash`, `mobile`, `flow`, `chart` and `any`.

## Purpose

**1 · purpose** `any` · Ask: why is this element here, for this person, on this
screen? Copied parts keep their look and lose their reason.
Example: a generic account popover puts your email at the top; you know your email.
![](img/purpose-generic.jpg) Rebuilt for a task tracker: away status, pause
notifications, switch workspace. ![](img/purpose-tracker.jpg)
Flip: in Notion the email is right, because it says which of several accounts you're
in. ![](img/purpose-notion.jpg) A down chevron on a menu that opens upward is fine:
its meaning has become "menu here". Seen by: question.

**2 · opinion** `flow` · Ask, before building: why would someone open this, how do
they use it, what do they want next, and what are you leaving out? Without an
opinion, AI gives you the average. Seen by: card (the change card, below).

**3 · say-once** `any` · Ask: is any fact, control or number shown twice in one view?
Example: the same four KPIs on three pages of a small app ![](img/kpi-repeat.jpg);
two search bars that do the same thing. Flip: two controls with the same label are
right when they truly go to the same place, because matching labels build that
expectation. Seen by: question.

**4 · domain-truth** `any` · Ask: does every element still make sense when you zoom
in and know the domain? Example: a credit card with "Receive" and "Direct deposit"
![](img/domain-before.jpg) becomes lock card, minimum payment and due date.
![](img/domain-after.jpg) A pretty but meaningless diagram
![](img/vague-module.jpg) becomes a fraud alert with amount, date and place.
![](img/real-alert.jpg) Seen by: question.

**5 · data-drives-form** `list` `dash` · Ask: does the data decide the shape?
- Fixed sets become chips; numbers are right-aligned; long text is cut so other
  columns breathe; inactive rows are shaded.
- Time-ordered data becomes a timeline; people get avatars; data over time gets a chart.

Example: ![](img/data-before.jpg) → ![](img/data-after.jpg). Seen by: question, and
`check` for alignment and cuts.

**6 · tesler** `form` `flow` · Ask: who carries the complexity, the system or the
user? It can only be moved, not removed. Example: three dropdowns make you count
days to "this Friday" ![](img/tesler-dropdowns.jpg); a calendar plus typing carries it
for you. ![](img/tesler-calendar.jpg) Flip: for a birthday decades ago, paging month
by month through a calendar is worse. Seen by: question.

## Structure

**7 · differentiate** `list` · Ask: is the problem too much content, or too much
content that all looks alike? Group it (by due date, by status) and use avatars where
people appear, rather than adding white space. Example: ![](img/differentiate-before.jpg)
→ ![](img/differentiate-after.jpg). Seen by: question.

**8 · show-dont-explain** `any` · Ask: is the screen explaining harder (labels,
tooltips, comparisons) where a recognizable visual would read instantly? Example: an
expense report in text ![](img/show-text.jpg) vs. bars. ![](img/show-bars.jpg) Flip:
icons that really are ambiguous need a tooltip; don't make people guess. Seen by:
question.

**9 · emphasis-is-difference** `any` · Ask: does the thing that matters differ from
its neighbours, or is everything equally loud? Emphasis is the difference, not the
element. Example: making the non-default chip louder is tempting
![](img/emphasis-tempting.jpg); the fix is to grey the defaults so it stands out.
![](img/emphasis-fix.jpg) Seen by: question.

**10 · edges** `any` · Ask: does each element sit on two or more edges? When there's
space to fill, make a new edge; don't stuff space or hide things in a menu. Keep
rules inside the content column. Example: ![](img/edges-overlay.jpg); the rejected
fix hides actions in a menu. ![](img/edges-rejected.jpg) Seen by: question.

**11 · no-box-in-box** `any` · Ask: are there borders on borders, or stacked radii?
One line can dissolve cards into the layout. Example: three nested radii
![](img/cards-radii.jpg) → no cards. ![](img/cards-dissolved.jpg) Seen by: check
(nesting, box-in-box).

**12 · one-job** `dash` `mobile` · Ask: does this screen do one thing well, with that
thing first (highest and leftmost)? Example: "someone emptied a drawer onto the
screen". ![](img/drawer-dashboard.jpg) Mobile: one screen, one job; a new thing gets
a new page or a sheet. Seen by: question; `check` (first-screen density).

**13 · real-viewport** `any` · Ask: was this judged at the real size? A browser
shows about 1920×1000. Mobile type gets bigger, not smaller (iOS 17px vs macOS
13px). ![](img/mobile-scale.jpg) Seen by: check (render at real widths).

**14 · consistency** `any` · Ask: do identical parts look identical? That means one
radius family, one icon set and a few type roles (a dashboard rarely goes above
24px). Example: mixed icon styles. ![](img/icons-mixed.jpg) Flip: different icon
families are fine in clearly separate areas. Seen by: check (fonts, radii, type
styles).

## Getting around

**15 · link-the-nouns** `detail` `list` · Ask: can every person, project and record
named on screen be opened from where it's named, or do you go back to the sidebar?
Example: the task page needs four clicks to see who's on its project
![](img/preview-before.jpg); a linked project with a hover preview answers in place.
![](img/preview-after.jpg) Seen by: question.

**16 · contextual-preview** `detail` · Ask: does a preview show what this context
needs, not everything about the thing? From a task, show the project's assignees,
status and team. Seen by: question.

**17 · disclosure** `any` · Ask: is visibility matched to frequency and importance?
Explicitness runs from an always-visible label, to an icon, to hover-only. Primary
jobs stay visible, and things people need shouldn't sit behind a button. Example:
share lives in a popover, search first inside it, remove on hover. Seen by: question.

**18 · surface-by-job** `menu` `form` `detail` · Ask: does the surface fit the job?
- **Popover:** simple and non-blocking.
- **Modal:** complex, tied to this page, and confirmed with a toast.
- **Sheet:** keeps the user's context (mobile).
- **Page:** large or permanent, and needs a way back.

A sparse flyout should be a modal; a new feature rarely needs a new page. Seen by:
question.

**19 · flow** `flow` · Ask: how did the user get here, what do they need next, and is
there a way out? Examples: creating a team space prompts adding members, with skip;
an allergy screen needs search and "none"; sign-up links to log-in. Onboarding builds
the first real thing rather than explaining. ![](img/onboarding-modal.jpg) →
![](img/onboarding-setup.jpg) Seen by: card, question.

## Feedback and state (including the backend)

**20 · every-action-responds** `any` · Ask: does every action visibly respond?
- **Buttons:** hover, pressed, disabled and loading states.
- **Inputs:** focus, and error with a message.
- **Results:** success confirmed in place, e.g. "Copied" on the copy button.
- **Slow responses:** a slow next screen shows pressed or loading at once.

Seen by: state (pressed, a slowed backend), question.

**21 · act-first-undo** `any` · Ask: if the action can be undone, does it happen at
once with a way back (an undo toast, "recently deleted", Gmail's send delay)? Is a
confirmation kept only for new, irreversible actions? Optimistic UI: the item goes
now, and returns with an error if the server fails. Flip: emailing 10,000 people or
sending money keeps the confirm, or a slide-to-confirm. Seen by: state (slow and
failing mutation), question.

**22 · invisible-ui** `any` · Ask: are the states nobody screenshots designed?
- **First use:** points at the main action.
- **No results:** says so, suggests fixes, and offers a way out.
- **Loading** keeps the layout; **errors** stay visible.
- Tooltips, comment marks, copy-on-hover, and every tab.

Example: all the UI around one table. ![](img/invisible-ui.jpg) Seen by: state
(empty, loading, error), question.

**23 · one-target-one-action** `list` · Ask: does one target have competing actions?
A click that opens and a double-click that edits forces a wait. Either accept the
delay on purpose, or move one action elsewhere. Flip: if the first click is right
either way (select, then edit), no wait is needed. Seen by: question, eye.

**24 · commit-on-release** `any` · Ask: do buttons act on release (a built-in
cancel), and do menu triggers open on press (press, drag, release)? Do gestures show
how close you are to committing, and can you back out? Example: ![](img/release-buttons.jpg)
Seen by: eye; recording.

**25 · infer-intent** `menu` · Ask: does the interface read intent without making
people wait?
- A fast diagonal move toward a submenu keeps it open.
- Once one tooltip has shown, its neighbours show at once.
- Dragging near an edge shows where the item will land, and scrolls faster the
  closer you get.

Seen by: eye; recording.

**26 · motion-explains** `any` · Ask: does motion explain something? It eases (never
linear), follows the gesture, places things (up means temporary, sideways means
progress), and keeps continuity between states. Reduced motion is respected. Seen
by: eye; recording.

## Colour, charts, words

**27 · colour-means** `any` · Ask: does every colour mean something?
- Status, the active item, danger: destructive is always red, even off-brand.
- Icons stay uncoloured unless they show status.
- Defaults are grey; a few accents at most.
- Dark mode: raised surfaces are lighter, the gaps between neutrals are about twice
  light mode's, text is grey rather than white.

Example: five competing card colours. ![](img/color-noise.jpg) Seen by: check
(contrast), question.

**28 · honest-charts** `chart` · Ask: can you read the values? It needs axes with
numbers and grid lines, straight lines (not curves), no faded latest data, no
rounded bar tops, units that match the bars, a summary and a range. Example:
![](img/chart-bad.jpg) → ![](img/chart-good.jpg) Seen by: question.

**29 · plain-words** `any` · Ask: is the copy short and plain, saying what it does
(labels are nouns, actions are verbs), with no jargon and nothing explaining the
obvious? Example: "we sweat the details", not "we take pride in our attention to
detail". Seen by: question.

## The change card (gate before building)

An agent fills this in before touching UI. ui-proof then checks the render against it.

```
Screen / job:     <screen> — who opens it, and why (purpose, opinion)
Next / way out:   what they do next; how they back out (flow)
Leaving out:      what this deliberately doesn't show (purpose)
States touched:   empty · loading · error · pressed · open · narrow (invisible-ui)
Backend actions:  each mutation — act-first+undo or confirm? pending? failure? (act-first-undo)
Cards at risk:    ids from this file the change could break
```
