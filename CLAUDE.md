# Weekly briefs: instructions for the scheduled runs

Each scheduled run (routine) researches one topic with the last30days skill and publishes it as that topic's Atom feed through GitHub Pages. The routine's prompt names the topic by its slug, for example `venture-capital`. The topic's settings are in `topics/<slug>.json`:

- `request`: the exact last30days request, including its flags.
- `scope`: what the reader wants covered.
- `feed_title`: the feed's title.

The feed for a topic is at `<base_url><slug>/feed.xml`, with `base_url` from `site.json`.

Nobody watches the run. Never ask a question and never wait for an answer. Where the skill offers a choice (browser cookies, Reddit login, ScrapeCreators signup, source tiers, a first topic), take the option that needs no answer and no login. Never print, log or write the value of any API key.

## Steps (do every step, in order)

1. **Setup.** Run `bash tools/cloud-setup.sh`. It installs the engine's helper tools, writes the unattended configuration, and lists which keys are present (names only). If it exits with an error, stop and end with a short failure summary.

2. **Research.** Read `topics/<slug>.json`. Use the last30days skill in `.claude/skills/last30days`: read its `SKILL.md` and follow it exactly, with the topic's `request` as the user's request and its `scope` as what the reader wants covered. Use the interpreter path stored in `/tmp/l30-python` as `LAST30DAYS_PYTHON`, and start engine shells with `export PATH="$HOME/.local/bin:$PATH"` so the helper tools are found. Setup is already complete, so skip every onboarding offer.

   Reader's style rule, which overrides the skill's dash default: use no em dashes, no en dashes, and no spaced hyphen as a dash anywhere in the report. Where the skill puts ` - ` after a bold headline phrase, use a colon instead. Quoted source text keeps its own punctuation.

3. **Save.** Write your final report exactly as you will show it, from the line that starts with 🌐 through the fenced engine footer, to `/tmp/brief.md`. Then run `"$(cat /tmp/l30-python)" tools/save_brief.py <slug> /tmp/brief.md`.

   If step 2 or step 3 fails, run `bash tools/rollback_skill.sh` (it only acts when the skill was updated automatically and nothing has been published with that version yet), then stop without publishing and end with a short failure summary.

4. **Publish.** Run `bash tools/publish.sh <slug>`. It rebuilds the topic's feed, makes its links absolute, scans the staged files for key values, commits only the published files, and pushes to `main`, retrying if another run pushed first.

5. **Update check.** Run `bash tools/update_skill.sh`. If a newer last30days release exists, it tests that release offline and adopts it for future runs only if the test passes. A failed update leaves the current version in place; report it, but it does not make the run a failure.

6. **Finish.** End with the report, then a short status: the topic, the saved brief path, the number of feed entries, the commit hash, any source that did not return results, and the update check result.

Only `tools/publish.sh` commits briefs and feeds, and only `tools/update_skill.sh` and `tools/rollback_skill.sh` change `.claude/skills/last30days/`. Never commit or push any other way, and never edit other files.

## Layout

- `.claude/skills/last30days/`: the last30days skill (MIT licence; version in its `SKILL.md`), updated automatically by `tools/update_skill.sh`.
- `topics/`: one settings file per topic.
- `tools/`: setup, save, publish, secret scan, skill update and rollback scripts.
- `docs/<slug>/`: what GitHub Pages serves for each topic: `feed.xml`, `index.html`, `briefs/`, the saved briefs in `finished/`, and the library id file that keeps feed entry ids stable.
- Raw research files stay in `/tmp/l30-raw` and are never committed.
