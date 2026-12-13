# filen-apk-armv7 — project instructions

## Session start (every session, including scheduled runs)
1. Before any command, script or paste-back snippet for the user: read `/preferences.md` with the memory tools (`memory_read`). It holds the user's global workflow, shell and output rules. If it can't be read, say so and read koedx/dotfiles `docs/workflow/` instead.
2. Read `docs/index.md`, then `docs/status.md`. `docs/` is the only spec.

Key rules from the preferences, in case step 1 is skipped:
- Anything the user should run goes in a fenced code block (fish syntax), one block per workflow, never inline in prose.
- When pasting output back would help, wrap the block in `tmark` … `tgrab`.
- Timestamps are UTC and flagged (`2026-12-08T06:10Z`).

## Global rules
The user's global workflow is canonical in koedx/dotfiles `docs/workflow/` and applies here. Claude's memory holds a condensed copy: `/preferences.md`, plus `/rules/apps.md` before app work. If that memory isn't visible in this session, read `docs/workflow/` from the dotfiles repo before starting. This file holds only filen-apk-armv7's own rules; never restate global ones here.
- Candidates for the global rules or reference files (a new preference, glossary, wordlist or proper-name entry): when the user agrees, attach koedx/dotfiles and commit one fragment, `docs/inbox/filen-apk-armv7-<UTC timestamp>.md`, to `main` (format in `docs/inbox/README.md`), editing nothing else.

## filen-apk-armv7
- Builds run only in GitHub Actions: a build is a ~2 hour CI run and needs a stated reason; never dispatch one unasked.
- Release signing uses the project's own key through GitHub secrets. Never commit keys or passwords.
- Install and update on the tablet with `apkdelta filen`.
