@AGENTS.md

# Claude Code only
- Follow the track (`docs/agents/standard/TRACK.md`); hooks print it and check the end of each turn. Load a skill with the `Skill` tool when the track or a hook names it.
- Mechanical fixes go to the sub-agent `fixer-lite`; after a push run `ci-watcher` in the background. Read their diff, not their summary.
- `action-guard` asks before risky commands; never work around it.
- Before the context fills, write the active state to the handoff; after `/compact` re-read it only if needed.
