# Build and CI

## Repos
- koedx/filen-apk-armv7 — Android APK build (this project).
- koedx/filen-cli-armv7 — Filen CLI for armv7. DONE.

## Workflow
- .github/workflows/build.yml, trigger workflow_dispatch only (pushes do not start builds). Runs take ~2 h.
- Inputs: `ref` (filen-ts branch/tag/commit, default main), `min_sdk` (default 29; upstream is 31), `resign_tag` (default empty; see Signing).
- Jobs: `build` (read-only token, uploads the unsigned outputs as artifact `unsigned`, kept 7 days) then `publish` (signs and creates the release).
- Dispatch (REST; GraphQL is blocked in Claude sessions):
  `gh api -X POST repos/koedx/filen-apk-armv7/actions/workflows/build.yml/dispatches -f ref=main`
- Wait ~10 s after a push before dispatching.
- Toolchain as of run 5: runner default NDK r27, wild-linker 0.9.0, Rust nightly-2026-02-20.
- Validate YAML after every edit: `python3 -I -c "import yaml; yaml.safe_load(open('.github/workflows/build.yml'))"`.

## Signing
- Release key: PKCS12, alias `filen`, `CN=filen-armv7`; on the tablet at ~/dev/filen/keys/filen-release.p12. Certificate SHA-256 `8E:D4:E4:B3:09:0D:10:25:E9:51:51:5F:1B:CA:EE:3F:E3:18:50:19:8C:0A:73:2F:14:B3:54:C2:AA:D6:81:D3`.
- Repo secrets: `FILEN_KEYSTORE_BASE64` (the .p12, base64) and `FILEN_KEYSTORE_PASSWORD` (store and key password). GitHub therefore holds a copy of the key.
- scripts/sign-apk.sh runs in the `publish` job, on a runner that never executes upstream build code. It signs with apksigner `--alignment-preserved true` (build-tools 35+), then refuses to publish unless the certificate matches the fingerprint above, `zipalign -c -p 4` passes and no entry's local zip header changed (scripts/check-layout.py), because re-padded entries defeat delta updates. The decoded keystore is removed on exit.
- Re-sign without rebuilding: dispatch with `resign_tag=<tag>`. The `build` job is skipped; the release APK is downloaded, checked against its digest and signed. The new release is `apk-<sha>-run<N>` with this run's number, so apkdelta treats it as the newest. It carries the APK and the diff; crash symbols stay on the source release.
  `gh api -X POST repos/koedx/filen-apk-armv7/actions/workflows/build.yml/dispatches -f ref=main -f 'inputs[resign_tag]=apk-7153fce-run6'`
- Android refuses an update signed with a different certificate, so moving from a debug-signed build (runs 3-6) to a release-signed one needs an uninstall, which wipes the app's data. Download first (`apkdelta filen <tag> --no-install`, delta against the installed app), then uninstall, then install from the cache.

## SDK native library
- CI builds libfilen_sdk_rs.so for armeabi-v7a from the filen-rs tag matching the installed npm version (`filen-js@<ver>`, currently 0.5.34), with features uniffi, heif-decoder, http-provider, cache, sync-engine, and copies it into the @filen/sdk-rs package jniLibs.
- Built with `CARGO_PROFILE_RELEASE_DEBUG=line-tables-only`. The unstripped lib is published gzipped as release asset `libfilen_sdk_rs-armv7-unstripped.so.gz`, for symbolication only. The APK copy is stripped at packaging. The step logs both build ids.

## ubrn RustBuffer patch
- Step "Patch ubrn RustBuffer fields to uint64_t", right after `pnpm install`: rewrites `size_t capacity;` and `size_t len;` to `uint64_t` in every `node_modules/.pnpm/**/uniffi-bindgen-react-native/cpp/includes/RustBuffer.h`, the same change as upstream ubrn d3e421a.
- Inserts `static_assert(sizeof(RustBuffer) == 24 && alignof(RustBuffer) == 8, ...)` after the struct, so the C++ build fails if the layout drifts from uniffi 0.29.
- Fails the run early if the header is missing or the patch did not apply. Appends the header diff to armv7-android10.diff.
- Drop this step once filen-ts pins a ubrn commit that contains d3e421a.

## ABI configuration (current, commit ac73f55 on main)
- ANDROID_ABIS = ["armeabi-v7a"]; sdk-rs abiFilters "armeabi-v7a"; release notes say "armeabi-v7a only".
- rustup target x86_64-linux-android still installed in the workflow (harmless, unused).
- First built in run 6, together with the RustBuffer patch.

## Upstream versions
- @filen/sdk-rs@0.5.34 (npm), built from filen-rs tag filen-js@0.5.34.
- Pins uniffi-bindgen-react-native github:Enduriel/uniffi-bindgen-react-native#e0282ad3eb972eaea74225dcc06247b7a67204dd (2025-11-06). It lacks upstream fix d3e421a, so CI patches it.
- filen-rs filen-js@0.5.34 locks uniffi 0.29.4.
- Run 9 (filen-mobile@4.0.21, filen-ts 1247b33): @filen/sdk-rs 0.5.43 (filen-rs tag filen-js@0.5.43, uniffi 0.29.4, rust-toolchain nightly-2026-02-20, same feature set), ubrn pin e0282ad unchanged, all workflow sed targets matched upstream. Upstream deps also moved (Expo 58.1.0, op-sqlite 19, react-native-blob-util 1.2); armv7 behavior of those is UNVERIFIED.
- Run-5 upstream: filen-ts 7153fce (2026-11-23). As of 2026-11-24 filen-ts main (79bc8d5) still pins the same sdk-rs and ubrn versions.

## Run history
| Run | Dispatched | Commit | Result |
|---|---|---|---|
| 1 | 2026-11-19T10:11Z | dba731f | failure (forced NDK 30 broke heif-decoder bindgen) |
| 2 | 2026-11-19T10:44Z | 8d6aec4 | failure (wild linker missing) |
| 3 | 2026-11-19T11:16Z | 38d206c | success — crashes on device (UnsatisfiedLinkError) |
| 4 | 2026-11-23T06:48Z | 32a68da | failure (sdk-rs package path lookup) |
| 5 | 2026-11-23T07:17Z | e59aceb | success — installed; SIGSEGV ~5 s after launch |
| 6 | 2026-11-24T07:17Z | c077b57 (filen-ts 7153fce) | success (completed 2026-11-24T08:36Z) — RustBuffer patch + armv7-only + unstripped lib; run id 45346897158; delta-installed 2026-11-25T10:47Z; the user reports the app loads and works |
| 7 | 2026-12-01T10:51Z | 4da0587 | re-sign of run 6, success; superseded: entries re-padded, delta from run 6 needs 76.2 MB; release and tag deleted 2026-12-02 |
| 8 | 2026-12-01T10:53Z | 748e011 | re-sign of run 6, success; layout identical to run 6, delta needs 0.27 MB; installed on the tablet 2026-12-02T09:26Z, uploads and downloads work (user-reported) |
| 9 | 2026-12-08T03:45Z | filen-ts 1247b33 (tag filen-mobile@4.0.21) | success (completed 2026-12-08T05:42Z), id 47981343118; release-signed, armv7-only; not yet installed or launch-tested |

## Release assets
| Run | Tag | Asset | Bytes | sha256 |
|---|---|---|---|---|
| 8 (release-signed, installed) | apk-7153fce-run8 | Filen-armv7.apk | 154419416 | 6398cfdf9f12c2605edfc16496f664dcc22bf27e5c6c652e17aa4ee73291528c |
| 6 | apk-7153fce-run6 | Filen-armv7.apk | 154285259 | e09a125a46868e3a5d6164b4e14c972a001878d3affe5cc72dad794f1fde57d3 |
| 6 | apk-7153fce-run6 | libfilen_sdk_rs-armv7-unstripped.so.gz | 63619793 | b665ee483505e2fc885ed0affb42d3c3ac454b13d0bd0daa1fadef33848112a9 |
| 5 | apk-7153fce-run5 | Filen-armv7.apk | 269401212 | 409ae6cbc0f077f140cbe65c4610b77c171070123581e18c6e7ff1a313338a17 |
| 3 | apk-09b67ce-run3 | Filen-armv7.apk | 238425656 | 2b3184c461a5f0cc3b8686c7d9d63b2dc984eb00ef343d5e67a415845ae31ccb |

- Run 9 (release-signed, NOT yet installed): tag apk-1247b33-run9, Filen-armv7.apk 150880475 bytes, sha256 9461b9d7d3c97140ea705ffd57af14e53d4bbdcd88c700f596fcf8016ddb8436; libfilen_sdk_rs-armv7-unstripped.so.gz 57711883 bytes, sha256 66423c2b9d24bed25dab72ef612a61a0142d43edaba91478c1ef419a4a7ce0bc. Checked in the Claude workspace (2026-12-08): size and sha256 match the API digest, signing certificate matches the pinned fingerprint, lib/ holds armeabi-v7a only (39 entries).
- Digests are exposed by the API:
  `gh api repos/koedx/filen-apk-armv7/releases/tags/<tag> --jq '.assets[].digest'`

## Installed build
- io.filen.app, versionName 4.0.19, primaryCpuAbi=armeabi-v7a: run 6 (tag apk-7153fce-run6), delta-installed over run 5 on 2026-11-25T10:47Z. The versionName matches the upstream tag filen-mobile@4.0.19 (7f83a21); whether the built commit 7153fce equals that tag's tree is UNVERIFIED.

## Tracking and applying updates
- Track (free): compare the newest upstream tag `filen-mobile@x.y.z` in FilenCloudDienste/filen-ts with the versionName above (`git ls-remote --tags https://github.com/FilenCloudDienste/filen-ts 'refs/tags/filen-mobile@*'`). A weekly scheduled task ("Filen upstream release check", Mondays 17:34 America/Chicago, read-only) does this and notifies only when a newer release exists; it never dispatches a build.
- Review (free): before any dispatch, diff upstream against the pinned commit and check whether the @filen/sdk-rs, ubrn or uniffi pins changed (the CI patch and SDK lib build depend on them).
- Build (~2 h): dispatch with `ref` = the new release tag or commit, only with a stated reason.
- Apply on the tablet: `apkdelta filen` (newest release) or `apkdelta filen <tag>`; `--dry-run` shows the transfer plan. The installer is [koedx/apkdelta](https://github.com/koedx/apkdelta) (app config `apps/filen.toml`; behavior in its docs/design.md, untested paths in its docs/status.md).
