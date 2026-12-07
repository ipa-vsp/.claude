# Scoring a LinkedIn Draft

Five criteria, 1–10 each, 50 total. The score is the headline; the diagnosis
is the product. Every fix names what to change, why (a feed mechanic or the
writer's own data), and shows the rewritten line.

## Contents

- Inputs
- Calibration against the writer's own posts
- The five criteria with anchors
- Scorecard output format
- Honesty rules

## Inputs

- **The draft** (required). Run `scripts/post_stats.py` on it before scoring —
  character counts, fold previews, and line lengths come from the script, not
  from eyeballing.
- **Calibration set** (optional, changes everything): 3–10 of the writer's
  past posts, pasted or as files, ideally with reaction and comment counts.
- **Voice files** (`howtoai/voice/voice.md`, `about-me.md`) if present.

Boundary: a bulk performance export (CSV of hundreds of posts with
impressions) is the content-analytics skill's job — offer the handoff and
score the single draft meanwhile.

## Calibration against the writer's own posts

When past posts include counts:

1. Engagement score per post = `reactions + 3 × comments` (comments cost the
   reader effort and are weighted heavily by both the platform and people —
   treat them as worth several reactions).
2. Rank. Take the top third and bottom third.
3. Extract per group: opener style (number-led, claim, story, question),
   length band, format, ask style, topics, line rhythm.
4. Score the draft against the writer's own winners, not generic taste, and
   cite the pattern inside the fix: *"Your top posts open with a number; this
   opens with a question."*

Without counts, calibrate on voice only: does the draft sound like the same
person who wrote the samples?

## The five criteria

### 1. Opener (read only the first ~140–210 characters, then stop)

| Score | Looks like |
|---|---|
| 2–3 | Could open anyone's post. A topic, not a claim. A question. Warm-up sentence ("I've been thinking a lot lately...") |
| 5–6 | A real claim, but the most specific word arrives after the fold |
| 8+ | Specific, charged, self-sufficient — would still work if the post ended there |

Score 8+ only if the opener matches the writer's own top-opener pattern (when
calibrated) or survives being read by a stranger with zero context.

### 2. One idea & payoff

| Score | Looks like |
|---|---|
| 2–3 | Two or more ideas, or none — the reader can't restate the point |
| 5–6 | One idea, generic payoff ("consistency matters") |
| 8+ | One idea and a takeaway specific enough to save, steal, or try today |

### 3. Human signal

| Score | Looks like |
|---|---|
| 2–3 | AI tells cluster: em-dash chains, "It's not X. It's Y.", parallel triples, tidy-bow ending. Violates voice.md absence patterns. Nothing only-the-author-could-know |
| 5–6 | Clean but anonymous — any competent writer could have produced it |
| 8+ | At least one unfakeable detail; rhythm matches the voice files or calibration set |

### 4. Structure & pace

| Score | Looks like |
|---|---|
| 2–3 | Wall paragraphs; lines that wrap into blobs; mid-post detours or questions; far outside the ~1,000–2,500 character band for no reason |
| 5–6 | Scannable but metronomic — every line the same length, no landing |
| 8+ | Fold-aware opener, varied rhythm, a clean landing line before the ask |

### 5. Distribution readiness

| Score | Looks like |
|---|---|
| 2–3 | Preview-card link in the body, bait CTA ("Comment YES"), hashtag stack, teaser-for-the-comments construction |
| 5–6 | Technically clean, but the ask is weak ("thoughts?") or missing |
| 8+ | Stands alone at full value, one ask answerable from experience, link handled per the rules, format suits the material |

## Scorecard output format

Keep it compact — it should fit one screen:

```
LINKEDIN POST SCORE        [chars: N | words: N | fold-safe: yes/no]

Opener                  X/10  [one-line reason]
One idea & payoff       X/10  [one-line reason]
Human signal            X/10  [one-line reason]
Structure & pace        X/10  [one-line reason]
Distribution readiness  X/10  [one-line reason]
------------------------------------------------
TOTAL                  XX/50  [one-sentence verdict]

KEEP: [the strongest thing in the draft — name it so it survives revision]

FIXES (ranked by impact)
1. [What + why, citing the mechanic or the writer's own pattern]
   → rewrite: "[the replacement line(s), ready to paste]"
2. ...
3. ...
```

Every fix ships its rewrite. "Improve the hook" is not a fix; the replacement
opener is. Cap at the 3–4 fixes that move the score most.

## Honesty rules

- A competent, publishable draft is a 5–6, not an 8. Totals above 40 should be
  rare and earned.
- Never score a criterion 8+ without naming the evidence (the pattern matched,
  the unfakeable detail, the fold-safe opener as measured).
- Always fill the KEEP line — a scorer that only criticizes teaches the writer
  to delete their best material along with their worst.
- If it's good, say "ship it." Extra polish costs the posting window and
  rarely moves the outcome.
- A generous scorer is useless; the writer finds out the truth in the feed
  anyway.
