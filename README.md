# Weekly briefs

Weekly overviews researched with the [last30days](https://github.com/mvanhorn/last30days-skill) skill and published as Atom feeds, one feed per topic.

| Topic | Feed |
|---|---|
| Venture capital | https://vonblasberg.github.io/vc-weekly/venture-capital/feed.xml |

## How it runs

- One Claude Code scheduled cloud task (routine) per topic. The venture capital routine runs every Friday at 06:00 UTC: 07:00 in Madrid in winter, 08:00 in summer.
- Each run follows `CLAUDE.md`: setup, a deep last30days run, saving the finished brief, `tools/publish.sh`, then the skill update check.
- GitHub Pages serves `docs/`, with one folder per topic.
- API keys live only in the cloud environment `last30days`, never in this repository. Every commit passes a scan that blocks key values.

## Maintenance

- **Add a topic:** add `topics/<slug>.json` (copy the venture capital one) and create a routine whose prompt names the slug. All topics share the same environment and settings.
- **Change a topic's request or scope:** edit its file in `topics/`. Change the day or model at claude.ai/code/routines.
- **Skill updates:** automatic. After each run, `tools/update_skill.sh` tests the newest last30days release offline and adopts it for later runs only if the test passes. If a run fails right after an update, `tools/rollback_skill.sh` restores the previous version and puts the new one on `tools/skill-skip-versions.txt`.
- **Rotate or add a key:** edit the `last30days` cloud environment at claude.ai/code.
- **A run failed:** open the run at claude.ai/code/routines; its log shows the failing step.

The skill copy in `.claude/skills/last30days/` is MIT licensed by its author; see its `LICENSE`.
