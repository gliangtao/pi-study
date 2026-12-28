---
name: write_plan
description: Write plan.md for a study day folder (study/<NN>-<topic>/) by transcribing that day from plan/StudyPlan.pdf. Use when the user asks to create a day's plan, set up a new study day folder, or invokes /write_plan.
---

# write_plan

Create `study/<NN>-<topic-slug>/plan.md` for a given study day, transcribed faithfully from `plan/StudyPlan.pdf` ("Pi 4B BSP/Kernel Interview Guide: 4 Weeks"). The plan.md is a *transcription*, not a composition: it carries the PDF's day content into the repo, nothing more.

## Source document

`plan/StudyPlan.pdf` — 10 pages, 28 days in 4 weekly sections. Days are numbered table rows (`Day | Study | Practice | Done when`), not headings; the PDF has no per-day titles and no per-day hyperlinks:

| Section | Week theme | Days | PDF pages (read with margin) |
|---|---|---|---|
| Week 1 — Boot, build and image | 1 | 1–7 | 3–4 |
| Week 2 — Audio output driver bring-up | 2 | 8–14 | 4–5 |
| Week 3 — FOTA demo with A/B and rollback | 3 | 15–21 | 5–6 |
| Week 4 — Debugging, security and interview practice | 4 | 22–28 | 8 |

Days straddle page boundaries; always read a window covering the day's week range plus ±1 page and confirm the day's row appears in the output. **Pitfall:** some PDF text extractors (including the Read tool's) silently drop the Day 7 row — it is the first table row on page 4, before the Week 2 heading. When transcribing Week 1, verify Day 7 is present.

Week-level blocks follow their week's table rather than a day: the bring-up report outline (page 5, after Week 2's rows); the partition table (page 6, after Week 3's rows); the partition layout, autoboot.txt sample, update flow and test matrix (page 7). Not day content: pages 1–2 (goal, lab setup, "Corrections to learn first" table, audio-path sketch), page 9 (C-coding practice note, "Questions to rehearse", interview stories) and page 10 (references).

## Procedure

1. **Resolve the day.** Map the user's argument (day number and/or topic) to that day's numbered row in the week's table. If the number is missing or two days could match, ask — do not guess.
2. **Read the right pages.** Use the Read tool with `pages:` covering the day's week range from the table above (widen by ±1 page if the day's row is cut off). If the day's cell points at a week-level block ("(outline below)", "(layout below)", "the test matrix below"), read the page holding that block too.
3. **Create the folder** `study/<NN>-<topic-slug>/` if it does not exist: `<NN>` zero-padded to 2 digits; topic = a short lowercase snake_case phrase (2–4 words) derived from the day's Study cell (e.g., Day 1 → `01-pi_4_boot_chain`, Day 8 → `08-alsa_card_pcm`, Day 15 → `15-fota_requirements`). If a folder for that day already exists with a different slug, ask before renaming.
4. **Write `plan.md`** in the established format (see below). If a plan.md already exists, read it and confirm with the user before overwriting — it may contain hand edits.
5. **Report** the folder path and the day's topic transcribed. Do not write notes.md — that is the `write_notes` skill's job.

## plan.md format

The PDF's day rows carry three content columns — Study, Practice, Done when. Write:

```markdown
# Day <N> — <Topic>

## Study
<the day's Study cell, verbatim>

## Practice
<the day's Practice cell, verbatim>

## Done when
<the day's "Done when" cell, verbatim>
```

Once `study/` has day folders, match their plan.md files exactly — the format above is the starting point, not a license to drift.

Transcription rules:
- **Verbatim content.** Keep the PDF's wording, punctuation and column order. Where a cell enumerates items the PDF breaks across lines, render them as markdown bullets; otherwise keep flowing prose. Do not add links the PDF does not carry — the day cells contain none.
- **Week-level blocks belong to the week, not the day.** Append a block to a day's plan.md only when that day's cell references it (e.g., Day 14 → bring-up report outline; Day 15 → partition layout; Day 20 → test matrix), under a `## <Block name> (week-level)` heading. Never pull a week's blocks into another week's days.
- **Include only that day's content.** Do not pull in adjacent days, the week theme, or the global prose (corrections table, audio-path sketch, questions to rehearse, interview stories, references) unless the user asks for them.
- **No additions.** Do not append status, checklists, or commentary to plan.md; those belong in notes.md via `write_notes`.

## Rules

- The PDF is the single source of truth; never invent a day's content from memory or from other days.
- Preserve the zero-padded day numbering in folder names so `study/` sorts chronologically.
- Leave `notes.md` alone; if the day folder already has one, the user may want `write_notes` run next.