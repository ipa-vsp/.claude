---
name: linkedin-post
description: >-
  Writes, edits, and scores LinkedIn posts, plus pinned and first comments. Use
  when drafting a LinkedIn post from an idea, notes, or a transcript,
  reformatting a draft for the feed, or when asked to review or score a
  LinkedIn post.
license: MIT
metadata:
  brand: How to AI by Ruben Hassid
  protocol: howtoai-v1
  source: charlie947/social-media-skills (post-writer, post-formatter, quote-post, pinned-comment, post-scorer) + coreyhaines31/marketingskills (social)
  source-sha: 94f72ea+7868cb9
  source-license: MIT
  upgraded: "2026-08"
  claude-ai-description: >-
    Write, edit, and score LinkedIn posts and their pinned comments — feed-ready
    formatting, named post formats, and a scoring rubric that says what to fix
    and why.
---

# LinkedIn Post

A LinkedIn post is one idea, told by a person, formatted for a phone. The feed
shows a stranger your first two lines and a "…more" link; everything else the
post earns. Write accordingly: the opener is the whole ad, the middle re-earns
every line, the ending gives a reader something to say.

## Voice first

If `howtoai/voice/voice.md` and `about-me.md` exist in the working directory
(in Claude Code: `${CLAUDE_PLUGIN_DATA}/voice/`), read them before writing and
obey them — especially the absence patterns (what this voice never does). They
beat every default in this skill. Creating or updating those files is the
voice-dna skill's job. No voice files: mirror the user's own phrasing from the
conversation, and ask for one or two past posts if the stakes justify it.

## What the feed rewards

Write to the mechanics, not around them:

| Mechanic | What it means for the writing |
|---|---|
| The fold: previews cut at roughly 200 characters on desktop, 140 on mobile | The first lines carry the whole post. Write them to work standalone; front-load the most specific word |
| Hard caps: 3,000 characters per post, 1,250 per comment. Emoji count 2+ characters each | Budget limits — check with `scripts/post_stats.py`, never by eye |
| Dwell time is a ranking signal; substantive comments and saves count far more than reactions | Pace the middle so each line buys the next; write something worth answering or keeping |
| The first hour of engagement seeds distribution, and author replies count | Post when you can stay 60–90 minutes and reply to every early comment |
| Outbound links suppress reach — the auto-generated preview card most of all | The post must deliver its value in full on-platform; a link is a footnote, never the point |

## Writing the post

- **One post, one idea.** The test: a reader can restate the point in one
  sentence. A draft arguing two things is two posts.
- **Open with the most specific true thing** — a number, a name, a confession,
  a before/after. Delete throat-clearing: any first sentence that could open
  someone else's post opens no one's.
- **Line two turns.** Contrast, consequence, or stakes — never a restatement
  of line one.
- **Rhythm:** mostly one-sentence lines with a blank line between beats, a few
  2–3 sentence paragraphs for texture. Read it at phone width before shipping.
- **Specific beats vague, always.** "$47,329" not "solid revenue"; "47 days"
  not "a few weeks"; a named tool, not "a tool I use".
- **Sound like one person on a good day.** At least one detail only the author
  could know. Adverbs, jargon, and filler are compression failures.
- **Land, then ask.** One line that locks the takeaway, then at most one ask —
  a question a reader can answer from their own experience, not "thoughts?"
- **Length:** most strong posts land between about 1,000 and 2,500 characters
  (roughly 150–350 words). Much shorter reads as a throwaway unless the one
  line is genuinely great; much longer sags — split it into two posts.
- **Deliver the final post in a plain code block**, line breaks exactly as
  they should publish, nothing else inside it.

## Formats

Applying a named framework (PAS, AIDA, BAB, STAR, SLAY, contrarian, list,
how-to), writing a quote post, or drafting a pinned/first comment? Read
`references/post-formats.md` — pick the format by the shape of the material,
not by preference. Default when nothing is specified: story-to-lesson in the
user's voice.

## Scoring a draft

Asked to score, review, rate, or predict a draft ("will this do well?")? Read
`references/scoring-rubric.md` and run `scripts/post_stats.py` on the draft
first for exact counts. The deliverable is a diagnosis — what to fix, why, and
the rewritten lines — never a bare number. If the user provides past posts,
calibrate against their own winners. Bulk analysis of a performance export
(CSV of impressions/engagement) is the content-analytics skill's job — offer
the handoff.

## Comments

The comment section is half the format:

- **Author's first or pinned comment**: carry the link, the receipts, the
  backstory, or the discussion-starter — patterns and templates are in
  `references/post-formats.md`.
- **Replies**: answer every early comment with substance — add something or
  ask something back. Author replies extend reach; "Thanks! 🙏" does not.
- **Commenting on others' posts**: 1–3 lines that add a specific experience or
  a sharpened take. A comment that could sit under any post is invisible.

## Gotchas

- **Question openers underperform** — measured at roughly a third less
  engagement. Folk advice says "ask questions to engage"; in practice a
  question invites a mental "no" and a scroll. Open with the claim, ask at the
  end.
- **"Comment YES", "Repost if this helped ♻️", tag-chains**: machine-detected
  engagement bait, actively suppressed. If the ask names the mechanic instead
  of the topic, cut it.
- **The fold counts characters, not lines** — and emoji count double or more,
  so an emoji-led opener burns preview budget twice as fast. A long first
  sentence can push line two out of the preview entirely.
- **Bridge posts die**: a post written as a teaser for a link ("full guide in
  comments 👇") is detected like a body link. Put the complete value in the
  post; hand the link to people who ask, in a comment or DM.
- **Edit, never delete-and-repost.** Editing text after publishing carries no
  confirmed penalty (attached media can't be swapped and polls can't be edited
  at all) — but deleting is permanent and takes every reaction and comment
  with it.
- **Readers are the AI detector.** AI-sounding posts earn about half the
  engagement of human-sounding ones. The tells they punish: em-dash chains,
  "It's not X. It's Y." scaffolding, three perfectly parallel clauses in every
  paragraph, tidy-bow endings. One unfakeable detail outperforms any style
  trick.
- **Hashtags are labels, not levers.** They no longer drive reach, and stacks
  of them correlate with less. Zero to three, at the end, only for
  findability.
- **Engagement pods are detected and neutralized** — reciprocal-like circles
  cost the account more than the borrowed reach ever returned.
- **Polls print cheap comments and the weakest reach of any format**, and they
  spend authority. Use one to gather data, not to grow.
