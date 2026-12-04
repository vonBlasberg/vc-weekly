# VC weekly

A weekly overview of what happened in venture capital, researched with the [last30days](https://github.com/mvanhorn/last30days-skill) skill and published as an Atom feed.

**Subscribe:** https://vonblasberg.github.io/vc-weekly/feed.xml

## How it runs

- A Claude Code scheduled cloud task (routine) runs every Friday at 06:00 UTC: 07:00 in Madrid in winter, 08:00 in summer.
- It follows `CLAUDE.md`: setup, a deep last30days run on the past 7 days, saving the finished brief, then `tools/publish.sh`, which rebuilds the feed and pushes to `main`.
- GitHub Pages serves the `docs/` folder.
- API keys live only in the routine's cloud environment, never in this repository. Every commit passes a scan that blocks key values.

## Maintenance

- **Change topic, day or depth:** edit the request in `CLAUDE.md`, or the schedule at claude.ai/code/routines.
- **Update the skill:** replace `.claude/skills/last30days/` with the folder from a newer release of the last30days repository.
- **Rotate or add a key:** edit the routine's cloud environment variables at claude.ai/code.
- **A run failed:** open the run in claude.ai/code/routines; its log shows the failing step.

The skill copy in `.claude/skills/last30days/` is MIT licensed by its author; see its `LICENSE`.
