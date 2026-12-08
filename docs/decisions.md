# Decision log (append-only — never edit past entries)

Dates for entries up to 2026-11-24T06:20Z come from commit and run timestamps or from the session that made the decision. Where only a window is known, the entry is stamped with the latest possible time and says so.

## 2026-11-19T10:11Z — Build only on GitHub CI; lower minSdk to 29 (commit dba731f)
What: All compilation runs on GitHub Actions (koedx/filen-apk-armv7, workflow_dispatch); the workflow patches upstream minSdk 31 → 29 and adds armeabi-v7a.
Why: Tablet is 32-bit, API 29, ~1.9 GB RAM, storage- and bandwidth-limited; upstream ships no 32-bit build and requires API 31.
Supersedes: —

## 2026-11-19T10:44Z — Use the runner's default NDK r27 (commit 8d6aec4)
What: Stop forcing NDK 30.
Why: NDK 30 broke the heif-decoder bindgen step (run 1 failure).
Supersedes: forced NDK 30.

## 2026-11-19T11:15Z — Install the wild linker in CI (commit 38d206c)
What: Install wild-linker explicitly.
Why: filen-rs host-side builds link with it (run 2 failure).
Supersedes: —

## 2026-11-23T06:48Z — Build the armv7 SDK lib from the matching filen-rs tag (commit 32a68da)
What: CI builds libfilen_sdk_rs.so for armeabi-v7a from filen-rs tag `filen-js@<npm version>` and adds armeabi-v7a to the sdk-rs abiFilters.
Why: Run 3 crashed with UnsatisfiedLinkError; the npm package ships only 64-bit libs. The submodule pin lags the npm bindings, so building from it would mismatch.
Supersedes: relying on the npm package's prebuilt libs.

## 2026-11-24T06:01Z — Delta installer via single-range requests; zsync rejected (decided between 2026-11-23T07:17Z and this time)
What: Rebuild new APKs from the installed base.apk plus single Range fetches; stream install through rish.
Why: CDN rejects multi-range (501), which rules out zsync; ~59% of bytes are reusable between runs; /sdcard installs fail under SELinux; rish verified binary-clean both ways.
Supersedes: full APK download per run; zsync.

## 2026-11-24T06:01Z — Use GitHub REST, not GraphQL (observed no later than this time)
What: Dispatch and query via `gh api` REST endpoints.
Why: GraphQL is blocked in Claude sessions.
Supersedes: `gh workflow run` (GraphQL-backed).

## 2026-11-24T06:20Z — Ship armeabi-v7a only (commit ac73f55)
What: ANDROID_ABIS = ["armeabi-v7a"], sdk-rs abiFilters "armeabi-v7a".
Why: Target is armv7 only; x86_64 libs added ~73 MB of APK/flash. No delta-bandwidth gain (those libs were unchanged between runs).
Supersedes: dual x86_64 + armeabi-v7a builds (runs 1–5).

## 2026-11-24T06:23Z — Do not dispatch ac73f55 alone
What: Hold the ABI-only build until a crash fix or diagnostic change is ready.
Why: A ~2 h run would reproduce the same run-5 crash.
Supersedes: —

## 2026-11-24T06:55Z — Spec lives in repo docs/, mirrored to the Project
What: Canonical spec in koedx/filen-apk-armv7 docs/; claude.ai Project "filen: armv7 apk" keeps a mirror under spec/, updated in the same session.
Why: Versioned next to the code; the Project copy loads automatically at session start.
Supersedes: handover-card-only state.

## 2026-11-24T07:20Z — Patch ubrn RustBuffer to uint64_t in CI (commit bdfb115)
What: After `pnpm install`, rewrite `size_t capacity/len` to `uint64_t` in ubrn's cpp/includes/RustBuffer.h, guarded by `static_assert(sizeof == 24 && alignof == 8)`.
Why: The pinned ubrn (Enduriel fork e0282ad) lays out RustBuffer as 12 bytes on armv7, against uniffi 0.29.4's 24, which corrupts every RustBuffer crossing on 32-bit only. Upstream ubrn d3e421a makes the same change to fix a 32-bit ARM crash. Patching the header is smaller and safer than bumping the ubrn pin, because the generated bindings in @filen/sdk-rs@0.5.34 were made with the pinned generator.
Supersedes: building with the unpatched pinned ubrn.

## 2026-11-24T07:20Z — Line-tables-only SDK lib, unstripped copy as a release asset (commit bdfb115)
What: Build libfilen_sdk_rs.so with CARGO_PROFILE_RELEASE_DEBUG=line-tables-only and publish the unstripped lib gzipped with each release.
Why: Insurance. If run 6 still crashes, its pcs can be symbolicated without another ~2 h run. Line tables are enough for addr2line and much smaller than full debug info.
Supersedes: the planned CARGO_PROFILE_RELEASE_DEBUG=1 diagnostic run (status.md next step 2, spec 2).

## 2026-11-24T07:20Z — Dispatch run 6 with filen-ts pinned to the run-5 upstream commit
What: Dispatch main (bdfb115 plus docs) with input ref=7153fce23f434bd1619cd47dc2d70d5d0cf0c491.
Why: The condition for dispatching ac73f55 (a crash fix ready) is met. Pinning upstream to the run-5 commit keeps the RustBuffer fix and the ABI change the only variables, and maximizes delta-installer reuse against the installed run-5 APK.
Supersedes: "Do not dispatch ac73f55 alone" (2026-11-24T06:23Z), whose condition is now met.

## 2026-11-25T06:48Z — Write the delta installer as stdlib Python plus a fish wrapper (tools/delta/)
What: filen_delta.py builds the release APK from the installed base.apk plus single-range fetches, verifies sha256 against the release digest, and falls back to a full resumable download; filen_delta.fish prompts, then streams the install through rish. A verified APK cached on disk skips the network entirely.
Why: Implements the 2026-11-24T06:01Z delta-installer decision. Stdlib-only Python keeps the tablet install to two files; the offline-first cache path honours the intermittent-internet constraint; the final sha256 check plus automatic full-download fallback makes unverified assumptions about local-header byte equality safe.
Supersedes: "design (not yet written)" state of delta-installer.md. Does not supersede any earlier decision.

## 2026-11-25T07:09Z — Tablet layout mirrors the repo; APK cache outside the working tree
What: The tablet holds a clone at ~/dev/filen-apk-armv7 (installer at tools/delta/, spec in docs/, updated with git pull --ff-only). Cached APKs live in ~/dev/filen-apks, outside the clone.
Why: One clone gives the installer and the spec and stays current by pulling. Keeping expensive-to-reacquire APKs out of the working tree means a pull, checkout or git clean cannot delete them.
Supersedes: the install location ~/dev/filen-delta (apks in ~/dev/filen-delta/apks) stated in delta-installer.md at spec 4.

## 2026-11-25T07:14Z — Group tablet folders under a per-project root ~/dev/filen/
What: The clone lives at ~/dev/filen/filen-apk-armv7 and the APK cache at ~/dev/filen/apks. Folders directly under ~/dev group per project; related repos (e.g. filen-cli-armv7) can join ~/dev/filen/.
Why: Keeps ~/dev uncluttered; the cache stays outside the clone so pull/git clean cannot touch it.
Supersedes: the paths ~/dev/filen-apk-armv7 and ~/dev/filen-apks from the 2026-11-25T07:09Z entry (its reasoning about keeping the cache outside the clone stands).

## 2026-11-25T08:10Z — Read rish text output from stdout, falling back to stderr
What: filen_delta.py parses text answers (pm path, stat) from rish stdout and falls back to stderr when stdout is empty; non-zero rish exit codes and stderr are always reported.
Why: On the tablet, `pm path io.filen.app` returned exit 0 with the answer on stderr and stdout empty, so the stdout-only parser wrongly reported the package as not installed.
Supersedes: the implicit assumption that rish text output arrives on stdout (delta-installer.md design step 4).

## 2026-11-25T09:57Z — Use adb exec-out instead of rish for seed reads and install
What: filen_delta.py reads the installed base.apk with `adb -s <serial> exec-out "tail|head"` and filen_delta.fish installs with `adb -s <serial> install -r`. The serial is a `...:5555` entry if listed, else the only online device (emulator-5554 on the tablet). Any seed-reading failure falls back to the full download. Staging the seed through /sdcard/Download remains a verified, unimplemented fallback.
Why: Tablet tests on 2026-11-25 showed rish bulk stdout loses bytes and splits data across stdout and stderr (all four variants failed), while adb exec-out matched hashes for three 20 MB slices and the whole 269 MB seed in 9 s. adb is already installed and shares Shizuku's bootstrap, so it adds no setup, no temp copy and no extra disk.
Supersedes: rish as the seed-read and install transport (delta-installer.md steps 4 and 7 as of spec 8), and the 2026-11-24T06:01Z entry's assumption that rish streams binary cleanly both ways.

## 2026-11-25T10:03Z — adb is the default channel for device shell commands handed to the user
What: Commands for the tablet that need shell-level access are framed as `adb` invocations (`adb shell ...`, `adb exec-out ...`, `adb install`), using `-s <serial>` or ANDROID_SERIAL when more than one device is listed. rish is kept only as a fallback when adb is not connected.
Why: Tablet benchmark on 2026-11-25: about 110 ms per call for adb against about 1,000 ms for rish, and adb passed every bulk-transfer test that rish failed. The user asked to switch if adb dominated.
Supersedes: the earlier convention of framing device commands as rish invocations.

## 2026-11-25T10:08Z — rish is not a fallback for adb
What: adb is the only channel for device shell commands and for the installer's seed reads and install. rish is not offered as a fallback; the shared-storage staging path (which used rish) is dropped as a fallback too. If adb is unavailable the installer downloads the full APK.
Why: Per the user, Shizuku and loopback adb need the identical bootstrap, so a failure that takes one down takes both down; a rish fallback adds no resilience.
Supersedes: the "rish is kept only as a fallback" clause of the 2026-11-25T10:03Z entry, and the "staging remains a verified fallback" clause of the 2026-11-25T09:57Z entry.

## 2026-11-25T10:50Z — Installer shows visible download progress
What: filen_delta.py draws a progress bar (percent, MB done/total, speed, ETA) during assembly and full download; on a terminal it redraws in place, otherwise it prints one line per 10%.
Why: Standing user preference: any download shows visible progress (speed, ETA, bar), never a silent fetch. The installer previously logged only per-segment lines.
Supersedes: the progress-less assembly and download output of the 2026-11-25T06:48Z installer. Does not supersede any decision.

## 2026-11-26T06:03Z — Installer gains --latest
What: `filen_delta --latest` (in place of TAG) resolves the newest release through the REST API: highest run number among non-draft releases whose Filen-armv7.apk carries a sha256 digest. It needs the network; installing an already cached APK offline still uses the TAG form.
Why: With updates arriving as new release tags, the user would otherwise have to look up the tag by hand. Run number, not date, decides recency so a re-published older release cannot win.
Supersedes: the TAG-only usage in delta-installer.md. Does not supersede any decision.

## 2026-11-26T06:03Z — Weekly read-only upstream release check
What: A scheduled task ("Filen upstream release check", Mondays 17:34 America/Chicago) compares the newest upstream `filen-mobile@x.y.z` tag with the installed versionName in build-ci.md and sends a notification only when a newer version exists. It never dispatches a build, pushes or edits; the baseline is the versionName under "Installed build" in build-ci.md (4.0.19).
Why: Tracking upstream is free, while each build is a ~2 h CI run that needs a stated hypothesis, so only the cheap check is automated; the build stays a manual decision after an upstream diff review (sdk-rs, ubrn and uniffi pins).
Supersedes: the absence of any update tracking. Does not supersede any decision.

## 2026-11-29T06:02Z — Tablet clone moves under repo/: ~/dev/filen/repo/filen-apk-armv7
What: The clone lives at ~/dev/filen/repo/filen-apk-armv7; filen_delta's default script dir and the docs point there. The APK cache stays at ~/dev/filen/apks.
Why: The user's standing project layout is one root per project with the GitHub repo in a `repo/` subfolder (several repos each under `repo/<name>/`) and non-repo files in named sibling folders.
Supersedes: the clone path ~/dev/filen/filen-apk-armv7 of the 2026-11-25T07:14Z entry; its cache path ~/dev/filen/apks and its reasoning stand.

## 2026-12-01T10:30Z — Retire tools/delta in favor of koedx/apkdelta
What: tools/delta/ (filen_delta.py, filen_delta.fish) and docs/delta-installer.md are removed. Updates are applied with `apkdelta filen`.
Why: apkdelta, generalized from this installer, passed tablet tests 1-5 (its docs/status.md); one maintained installer replaces two. Its first-install and pruning paths are still unverified there.
Supersedes: the tools/delta installer decisions (2026-11-25T06:48Z, 2026-11-25T09:57Z, 2026-11-25T10:50Z, the `--latest` entry of 2026-11-26T06:03Z) and the script paths of 2026-11-29T06:02Z. The adb-first and no-rish-fallback decisions and the per-project folder layout stand.

## 2026-12-01T10:43Z — Sign releases with the project key in a separate publish job; re-sign run 6
What: build.yml is split into `build` (no signing key, read-only token) and `publish`, which signs with scripts/sign-apk.sh from the secrets FILEN_KEYSTORE_BASE64 and FILEN_KEYSTORE_PASSWORD and pins the certificate fingerprint. A `resign_tag` input skips the build and re-signs an existing release. Missing secrets fail the run before the build; nothing debug-signed is published any more.
Why: The debug key used so far is a shared template key, so others could sign an update the tablet would accept. Signing on its own runner keeps third-party build code away from the key. Re-signing run 6 avoids a ~2 h rebuild; in the local test a delta from run 6 needed about 0.3 MB.
Supersedes: debug signing of releases.

## 2026-12-01T10:54Z — Preserve zip alignment when signing
What: sign-apk.sh passes `--alignment-preserved true` and fails if any entry's local header changed. apk-7153fce-run8 replaces run 7.
Why: Run 7 was signed with the runner's newer apksigner, which re-padded entries; a delta from run 6 then needed 76.2 MB. The 0.3 MB figure in the previous entry came from an older local apksigner; run 8 measures 0.27 MB.
Supersedes: the signing options of the previous entry.

## 2026-12-01T10:54Z — Retire the Project spec mirror
What: docs/ in this repo is the only copy of the spec; the `spec/` mirror in the claude.ai Project "filen: armv7 apk" is to be deleted and no longer updated.
Why: The user asked for the stale mirror to be deleted; a second copy goes stale when a session cannot write it.
Supersedes: the mirror rule in index.md.

## 2026-12-02T10:03Z — Delete the run 7 release
What: The release apk-7153fce-run7 and its git tag are deleted. Runs 8 (current), 6, 5 and apk-09b67ce-run3 stay.
Why: Run 7 was the mis-aligned re-sign superseded by run 8 (2026-12-01T10:54Z); keeping it risked installing it by mistake. The user ran the deletion on the tablet.
Supersedes: nothing.

## 2026-12-08T03:45Z — Build filen-mobile@4.0.21 (run 9)
What: Dispatched build.yml with ref=filen-mobile@4.0.21 (filen-ts 1247b33); run 9, id 47981343118, succeeded 05:42Z.
Why: Upstream released 4.0.20 and 4.0.21 after the installed 4.0.19 build. The free review came first: sdk-rs 0.5.34→0.5.43 changed, ubrn pin e0282ad and uniffi 0.29.4 did not, the CI RustBuffer patch still applies, and every sed target in the workflow still matches. The user told this session to go ahead. No workflow, ABI or build-config change.
Supersedes: nothing.


## 2026-12-08T06:40Z — Add CLAUDE.md with a session-start rule
What: CLAUDE.md at the repo root tells every session to read the user's /preferences.md from memory and then docs/index.md and docs/status.md, and repeats the code-block and tmark/tgrab rules.
Why: On 2026-12-08 a session gave install commands inline in prose without tmark/tgrab because it never read the account-memory preferences; the Project instructions only referred to them passively. Claude Code loads CLAUDE.md automatically, so the step no longer depends on recall.
Supersedes: nothing.

## 2026-12-08T10:14Z — Build location: only APK builds are CI-only
What: environment.md now says APK builds run on GitHub CI because the tablet cannot run the Android/Gradle toolchain; other tools may be built on the tablet or in CI, whichever fits. The Project instructions were reworded the same way by the user.
Why: The user clarified (2026-12-08) that compiling on the tablet is allowed when it makes sense (CLI tools from source, make, Python or Rust packages); the blanket "never compile on device" was broader than intended.
Supersedes: "Never compile on device" in environment.md and the "All compilation runs on GitHub Actions" scope of the first decision, for anything other than the APK.

## 2026-12-08T10:14Z — Whole-APK update patches: bsdiff with xz-compressed streams
What: CI will publish, per release, a bsdiff patch from each of the last 2-3 releases, with the control, diff and extra streams each compressed by xz. apkdelta applies a matching patch first (installed base.apk SHA-256 = patch source, target SHA-256 verified) and falls back to the range delta. The applier is plain Python, so the tablet needs no new package. The zstd --patch-from step proposed in the 2026-12-08 handover is dropped.
Why: Run 8 → run 9 measured 14.46 MiB with bsdiff + xz, 28.61 MiB with zstd --patch-from, ≈124.8 MiB with today's range delta. This is the usual practice for update patches (binary diff of uncompressed content, then strong compression: Android OTA, Mozilla partial updates). Zucchini with DEX matching reached 11.56 MiB but needs a patched native applier; it stays a later option. User approved 2026-12-08 ("lgtm").
Supersedes: the zstd --patch-from proposal (handover of 2026-12-08T07:40Z; never recorded as a decision).
