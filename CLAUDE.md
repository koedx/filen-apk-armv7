# Session start (every session, including scheduled runs)

1. Before any command, script or paste-back snippet for the user: read `/preferences.md` with the memory tools (`memory_read`). It holds the user's global workflow, shell and output rules. If it can't be read, say so.
2. Read `docs/index.md`, then `docs/status.md`. `docs/` is the only spec.

Key rules from the preferences, in case step 1 is skipped:
- Anything the user should run goes in a fenced code block (fish syntax), one block per workflow, never inline in prose.
- When pasting output back would help, wrap the block in `tmark` … `tgrab`.
- Timestamps are UTC and flagged (`2026-12-08T06:10Z`).
