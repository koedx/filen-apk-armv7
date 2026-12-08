# Status — 2026-12-08T10:14Z

## UNVERIFIED claims
- The full build path of the split workflow (secret check, artifact hand-off, publish after a build) has not run; only the re-sign path has (runs 7 and 8).
- Run 6 probably carries a random secure-store fallback key: the repo listed no secrets on 2026-12-01 before SECURE_STORE_UNSECURE_FALLBACK_ENCRYPTION_KEY was set. A later rebuild uses the new key, which may require signing in again.
- The ubrn RustBuffer size_t/u64 mismatch on armv7 causes the run-5 SIGSEGV (crash-triage.md). The mismatch itself is verified; the causal link is not (run 6 survives past the crash point after the patch, but also dropped x86_64).
- The mechanism by which a null future handle reaches rust_future_free_pointer (crash-triage.md).

## Open questions
- Run 9 (filen-mobile@4.0.21, apk-1247b33-run9, built 2026-12-08T05:42Z) is built and its APK sha256/cert/ABI checked, but not installed. Does it install over run 8 without an uninstall (same cert, expected yes), launch on the tablet, and survive past the run-5 crash point? Does it ask for sign-in again (new secure-store key, UNVERIFIED)? Do the major bumps (op-sqlite 19, react-native-blob-util 1.2, Expo 58.1, sdk-rs 0.5.43) work on armv7? All UNVERIFIED until tested.
- DECIDED 2026-12-08 (decisions.md): whole-APK patches as bsdiff with xz-compressed streams, published by CI and applied first by apkdelta, range delta as fallback. Not built yet; the build.yml edit needs confirmation before it is made.
- ANSWERED 2026-12-08 for 4.0.21: sdk-rs changed 0.5.34→0.5.43; ubrn (e0282ad) and uniffi (0.29.4) did not; see build-ci.md.

## Answered (2026-12-08, Claude workspace: patch tools, 2026-12-08T10:14Z)
- Termux (arm; main, root and x11 apt repos, and the TUR package tree): no bsdiff, bspatch, Zucchini or HDiffPatch package. Available: xdelta3 3.2.2, zstd 1.6.0, xz-utils 5.8.5, python 3.14 (lzma and bz2 modules), python-numpy 2.5.5. bsdiff4 on PyPI has no Android or armv7 wheel (source only). Applying bsdiff needs no package: a plain-Python applier adds bytes with big-int arithmetic (117 MiB in 0.40 s on x86-64; tablet speed UNVERIFIED).
- Zucchini (Chromium's executable-aware patcher; Mozilla's vendored copy built with plain clang++) on run 8 → run 9, whole APK, xz -9e, every patch rebuilt run 9 byte-exact: 14.86 MiB as vendored (DEX support off); still 14.86 with Chromium's DEX disassembler added, because Zucchini drops all DEX matches when an archive holds more than one; 11.56 MiB with that rule disabled and the 45 stored .dex/.so entries paired by name (`-impose`). Gen 286 s, 2.0 GB RSS; apply 5.2 s, 351 MB RSS (x86-64). bsdiff + xz on the same pair: 14.46 MiB.
- Mozilla's Zucchini rejects lld-linked ELFs with a `.relro_padding` (SHT_NOBITS) section; a one-line fix (no file range for NOBITS sections) was needed for Firefox's libxul.so. Not hit by this pair's libraries. Firefox numbers are in koedx/apkdelta docs/status.md.

## Answered (2026-12-08, Claude workspace: update transfer size run 8 → run 9)
- Both APKs fetched over REST, sha256 matched build-ci.md. Run 9 APK 150,880,475 B; 96% of entry bytes are STORED (137.5 MiB stored, 5.9 MiB deflated), so a binary diff of the whole signed APK needs no recompression step.
- Entry reuse (apkdelta's method, estimated from the central directories, not run): 1684 of 1776 entries identical but small; 20.0 MB reusable (13.3%), ≈ 124.8 MiB to fetch. Every dex, libfilen_sdk_rs.so, the Hermes bundle and resources.arsc changed.
- Whole-APK patches, all verified to rebuild run 9 byte-exact (sha256 9461b9d7…): bsdiff 18.59 MiB (create 179 s, 1.36 GB RSS; apply 2.5 s, 310 MB RSS on x86-64), xdelta3 -9 26.71 MiB (create 24 s), zstd -19 --long=28 --patch-from 28.61 MiB (create 90 s; apply 0.3 s, 302 MB RSS).
- Per-entry bsdiff of the 11 largest changed entries totals 13.99 MiB (libfilen_sdk_rs.so alone 4.07 MiB), so a file-by-file (Firefox apkpatch style) diff gains little over a whole-APK bsdiff here.
- Squeeze tests (same pair, Claude workspace): bsdiff raw streams (ctrl 3.95, diff 126.22, extra 17.67 MiB) recompressed with xz -9e: 14.46 MiB total (bz2 as in stock bsdiff 18.57, zstd -22 --long 16.17). The extra stream (new bytes) is 9.22 of it. No further gain from xz lc/lp/pb/dict tuning (±0.02 MiB), from zstd --patch-from=old on the extra stream (10.12), or from xz-style ARM/Thumb branch pre-filters on the .so entries (libfilen_sdk_rs.so 3.25 → 3.24 MiB). HDiffPatch could not be built here (third-party source build blocked by the session safety check); Zucchini (ARM32/DEX-aware) was not tried.
- UNVERIFIED: apply time and memory on the tablet (armv7), and patch sizes for smaller upstream steps (this pair spans sdk-rs 0.5.34→0.5.43 and an Expo minor bump).

## Answered (2026-12-02, user-reported)
- The first weekly scheduled check ("Filen upstream release check", run of 2026-11-30T23:34Z) found no upstream release newer than 4.0.19. The open question about changed sdk-rs, ubrn or uniffi pins stays open until one appears.
- The loopback adb connection survives until the tablet reboots (user-confirmed, 2026-12-02). The wording about restarting adb over TCP in the old claim was not separately tested.
- The `spec/` mirror in the claude.ai Project "filen: armv7 apk" is deleted; docs/ here is the only copy.

## Answered (2026-12-02, tablet)
- The release-signed run 8 installs as a first install: with io.filen.app uninstalled (its data wiped on purpose), `apkdelta filen apk-7153fce-run8` showed the signing certificate 8E:D4:E4:B3...D6:81:D3 before installing, installed it, and the package reports versionName 4.0.19, primaryCpuAbi=armeabi-v7a (09:26Z). The delta download from the installed run 6 fetched 0.3 MB, 0.5 MB over the network in 4 requests; pruning then removed the run 6 cache files after one prompt. A later cached reinstall over it took 24 s with the live elapsed counter (apkdelta 0.2.1, 09:44Z).
- Uploads and downloads work as expected in the app on the tablet (user-reported, 2026-12-02, run 8). This closes the open question of whether they work end to end; the app-level health that rested on "the process stays alive and draws" is now confirmed by use.

## Answered (2026-11-29, tablet, 06:14Z)
- `filen_delta --latest --dry-run` against the real GitHub API resolved apk-7153fce-run6 (3 releases with a sha256-verified asset); the offline cache path then verified the cached run-6 APK (154.3 MB) and skipped the network. The clone was moved to ~/dev/filen/repo/filen-apk-armv7 and pulled to spec 16; the new default script dir works.

## Answered (2026-11-29, upstream source and issues read; no CI run)
- The new Filen mobile app cannot upload a folder from its file picker. Drive upload calls `pickDocuments({type: "*/*", multiple: true})`, a file picker (expo-document-picker `getDocumentAsync`); no directory picker call exists in packages/filen-mobile at filen-ts 2053fce (2026-11-28). The transfer engine does have an `uploadDirectory` transfer type (transferCore.ts), so the missing piece looks like the picker, not the uploader (UNVERIFIED: whether anything passes a Directory to it today, and whether the pinned expo-file-system version can pick directories).
- Upstream issue FilenCloudDienste/filen-ts#101 "Add folder upload to Android app": open, label enhancement, filed 2026-07-28 by a user (not a maintainer), no comments, 3 reactions, no assignee. It says the old app had folder selection and the rebuilt one dropped it. No roadmap file found in the repo; the old app (filen-mobile v2.0.72) listed "folder uploads" as a feature.

## Answered (2026-11-26)
- Run 6 launches and the app loads and functions (user-reported). Logcat launch check, about 2026-11-26T06:06Z: process pid 31122 alive at every check from 3 s to 15 s and still present at ~18 s; no FATAL, AndroidRuntime (app), SIGSEGV or tombstone lines; MainActivity rendering (frame rate rises from ~3 to ~60 fps after the first seconds); normal GC. The run-5 crash at ~5 s is gone. The unstripped-lib symbolication path is not needed unless a crash returns.

## Answered (2026-11-25 first real installer run, 10:47Z)
- The delta rebuild of run 6 from the installed run-5 base.apk matched the release sha256 (so seed entries with matching CRC/sizes do have byte-identical regions) and used the real release redirect with single Range requests: 77.9 MB copied from the seed, 76.4 MB fetched, 76.5 MB over the network in 9 requests (about half of 154.3 MB).
- `adb -s emulator-5554 install -r` of run 6 over run 5 succeeded (`Success`); the package then reports primaryCpuAbi=armeabi-v7a, versionName 4.0.19.

## Answered (2026-11-25 latency benchmark, 10:03Z)
- adb per-call round trip ≈ 110 ms vs rish ≈ 1,000 ms on the tablet; adb is the default channel for device commands (decisions.md).

## Answered (2026-11-25 adb transport test, 09:55Z)
- adb `exec-out` is reliable for bulk data: three 20 MB slices hash-matched and the whole 269,401,212-byte seed streamed in 9 s with a matching sha256. The installed run-5 base.apk is byte-identical to the run-5 release asset (sha256 409ae6cb…).
- adb lists the tablet only as `emulator-5554`; the installer selects it automatically.

## Answered (2026-11-25 tablet transport test, 08:37Z)
- rish bulk stdout is unreliable: 20 MB reads arrive split across stdout/stderr with bytes lost, in all four variants tried; hashes never match. Text answers from rish land on stdout or stderr unpredictably. The delta installer's `tail|head` seed reads therefore cannot work as written.
- Staging through shared storage works: rish `dd` into /sdcard/Download, Termux reads ~/storage/downloads; 19,922,944 bytes, hash match, 5 s, probe removed.

## Answered (2026-11-25 tablet run)
- python3 (stdlib) is available in Termux and the fish wrapper parses and runs; REST release-metadata and free-space preflight work on the tablet (dry run at 2026-11-25T08:08Z).

## Answered (2026-11-24 source read)
- Who calls rust_future_free_pointer: ubrn's generic `uniffiRustCallAsync` helper, in its `finally` block, for every pointer-returning async call (14 call sites in src/generated/filen_sdk_rs.ts).
- Same uniffi version in both libs: yes, 0.29.4. Not the cause.
- 32-bit pointer-width assumption: yes, in ubrn's C++ RustBuffer (size_t). Not in uniffi's handle encoding.

## Next steps (ordered)
1. DONE: run 6 (id 45346897158) succeeded at 2026-11-24T08:36Z; assets in build-ci.md.
2. DONE: installer switched from rish to adb (seed reads and install). If adb is unavailable the installer falls back to a full download (no seed); rish cannot substitute because it shares adb's bootstrap.
3. DONE: run 6 delta-installed on the tablet (2026-11-25T10:47Z).
4. DONE: run 6 launches and works (user-reported; logcat check 2026-11-26T06:06Z: alive past 15 s, no crash lines); primaryCpuAbi=armeabi-v7a confirmed.
5. DONE: update tracking set up: `filen_delta --latest` and the weekly scheduled check (build-ci.md).
6. DONE: upload and download tested in the app, work as expected (user-reported, 2026-12-02).
7. DONE: clone moved to ~/dev/filen/repo/filen-apk-armv7 (2026-11-29T06:14Z).
8. DONE: tools/delta retired after apkdelta tablet tests 1-5 passed; build-ci.md applies updates with apkdelta (2026-12-01).
9. Only if a crash returns: download libfilen_sdk_rs-armv7-unstripped.so.gz (to the Claude workspace, not the tablet) and symbolicate the tombstone pcs. — Opus
10. DONE: signing secrets and secure-store secret set (2026-12-01).
11. DONE: apk-7153fce-run8 is run 6 re-signed; digest, certificate, alignment, layout and a delta rebuild from run 6 checked in the Claude workspace (2026-12-01). Do not install run 7 (its release and tag were deleted 2026-12-02T10:01Z).
12. DONE: `apkdelta filen apk-7153fce-run8 --no-install`, uninstall, install from the cache (2026-12-02T09:26Z).
13. DONE: run 7 release and its tag apk-7153fce-run7 deleted (2026-12-02T10:01Z).
14. DONE: `spec/` mirror in the claude.ai Project deleted (user-reported, 2026-12-02).
15. DONE: first weekly check read: no update found (user-reported, 2026-12-02).
16. DONE: weekly check found filen-mobile@4.0.21; pins reviewed free; run 9 built (2026-12-08).
17. On the tablet: `apkdelta filen --dry-run`, then `apkdelta filen`; launch check; report. — Sonnet
18. Whole-APK patches (decisions.md 2026-12-08T10:14Z): a plain-Python bsdiff+xz applier and patch-first mode in apkdelta, tested in the workspace and on the tablet (time, RAM) before build.yml gets its publish step (confirm that edit first). — Sonnet
19. Optional, after 18 runs on the tablet: Zucchini with DEX matching (≈20% smaller than bsdiff here); needs a patched armv7 binary. — Opus
