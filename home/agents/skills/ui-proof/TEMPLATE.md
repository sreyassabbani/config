# <Project> taste file

The input ui-proof reads for this project. Keep it short enough for a reviewing
model to read in full on every run. Every line must be checkable; cut anything that
isn't. Start small, and let corrections grow it.

## People

Who uses the product, when, and on what devices. The quality bar, in a few words.
At most five lines.

## Screens

One card per screen ui-proof reviews, five lines at most:

**<Screen>** (`<route>`). Who opens it. Why. What they decide. What they do next.
What to leave out.

## Rules

| id | Rule | Checked by | Stage | From |
|---|---|---|---|---|
| <kebab-id> | One line, stated so a reviewer can point at a violation | `check:<name>`, `question` or `eye` | `staged` or `enforced` | the correction or doc it came from |

- `check:` is a script on the render (exact and free). Use one whenever the rule is
  measurable.
- `question` is asked of the reviewing model with the screenshots, for meaning.
- `eye` means only the owner can judge it today. Each `eye` rule is a candidate for
  a check or a question.
- New rules start `staged`, and become `enforced` once they stay quiet on approved
  pages.
- Attach a before/after image pair from the project's own history when one exists.

## Accepted exceptions

Places where a rule is knowingly broken, with the commit that approved each one.

## References

Products or screens the owner points to as good, and what exactly was valued in each.

## Render recipe

- Adapter: `harness`, `static` or `url`.
- Pages and the data that makes them busy.
- The filter query for the filtered state.
- Widths and theme.
