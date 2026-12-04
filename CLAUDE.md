# VC weekly: instructions for the scheduled run

This repository runs one unattended job each Friday: a deep last30days brief on venture capital over the past 7 days, published as an Atom feed through GitHub Pages at https://vonblasberg.github.io/vc-weekly/feed.xml.

Nobody watches the run. Never ask a question and never wait for an answer. Where the skill offers a choice (browser cookies, Reddit login, ScrapeCreators signup, source tiers, a first topic), take the option that needs no answer and no login. Never print, log or write the value of any API key.

## Steps (do every step, in order)

1. **Setup.** Run `bash tools/cloud-setup.sh`. It installs the engine's helper tools, writes the unattended configuration, and lists which keys are present (names only). If it exits with an error, stop and end with a short failure summary.

2. **Research.** Use the last30days skill in `.claude/skills/last30days`: read its `SKILL.md` and follow it exactly, with this request:

   `venture capital --deep --days 7`

   The reader wants an overview of what happened in venture capital this week, worldwide: the largest funding rounds, new funds raised by investors, exits and IPOs, notable investor and firm news, and policy that affects startup funding. Use the interpreter path stored in `/tmp/l30-python` as `LAST30DAYS_PYTHON`, and start engine shells with `export PATH="$HOME/.local/bin:$PATH"` so the helper tools are found. Setup is already complete, so skip every onboarding offer.

   Reader's style rule, which overrides the skill's dash default: use no em dashes, no en dashes, and no spaced hyphen as a dash anywhere in the report. Where the skill puts ` - ` after a bold headline phrase, use a colon instead. Quoted source text keeps its own punctuation.

3. **Save.** Write your final report exactly as you will show it, from the line that starts with 🌐 through the fenced engine footer, to `/tmp/vc-brief.md`. Then run `"$(cat /tmp/l30-python)" tools/save_brief.py /tmp/vc-brief.md`. If it fails, stop: do not publish, and end with a short failure summary.

4. **Publish.** Run `bash tools/publish.sh`. It rebuilds the feed from `docs/`, makes its links absolute, scans the staged files for key values, commits only the published files, and pushes to `main`. Never commit or push any other way, and never edit files outside `docs/`.

5. **Finish.** End with the report, then a short status: the saved brief path, the number of feed entries, the commit hash, and any source that did not return results.

## Layout

- `.claude/skills/last30days/`: pinned copy of the last30days skill (MIT licence; version in its `SKILL.md`).
- `tools/`: setup, save, publish and secret-scan scripts for this job.
- `docs/`: what GitHub Pages serves: `feed.xml`, `index.html`, `briefs/`, the saved briefs in `finished/`, and the library id file that keeps feed entry ids stable.
- Raw research files stay in `/tmp/l30-raw` and are never committed.
