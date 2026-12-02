# Filen armv7 APK — spec index

Version: spec 23 · 2026-12-02T10:09Z

Read first each session: this file, then status.md.

The only copy is this `docs/` folder in koedx/filen-apk-armv7.

| File | Covers |
|---|---|
| environment.md | Target device, constraints, network, tooling |
| build-ci.md | Repo, workflow, dispatch, signing, ABI config, release assets, run history |
| crash-triage.md | Run 5 SIGSEGV (fixed in run 6, user-reported) — facts, root-cause candidate, ruled-out causes |
| status.md | UNVERIFIED claims, open questions, next steps (ordered) |
| decisions.md | Append-only decision log |

Rules: topic files state the current design only and are edited in place. Every decision is one dated entry appended to decisions.md (what, why, supersedes). UNVERIFIED claims are marked where stated and listed in status.md. Timestamps UTC with Z.
