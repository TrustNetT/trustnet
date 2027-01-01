# TrustNet Repository Status

**Reviewed:** 2027-01-01
**Scope:** WIP repository and public distribution repository

## Summary

TrustNet uses the standard dual-repository workflow:

```text
Private WIP
  ~/GitProjects/TrustNet/trustnet-wip
  TrustNetT/trustnet-wip
        |
        | publish script
        v
Public distribution
  ~/GitProjects/TrustNet/TrustNet
  TrustNetT/trustnet
        |
        | public main
        v
Public installations
```

The public repository contains the version intended for public installation. It is not the private development repository.

The public repository is generated from selected public files in the WIP repository. It is also the repository used for installation testing.

## Preservation Rule

No branch, ref, tag, working file, Android component, VM disk, snapshot, backup, or activity document may be deleted or replaced during repository cleanup or VM migration.

The correct rollback mechanism is:

- Preserve the current working tree.
- Preserve all branches and remotes.
- Preserve all Android repositories and nested gitlinks.
- Preserve all VM disks and master copies.
- Create named copies before moving files.
- Use copy and restore operations, not destructive moves.
- Verify each copy before removing any legacy location.

Nothing in the repository or local filesystem should be deleted merely to simplify directory structure.

## Public Repository

Public repository location:

```text
~/GitProjects/TrustNet/TrustNet
```

Remote:

```text
TrustNetT/trustnet
```

Branch:

```text
main
```

The public repository is clean and synchronized with its `origin/main`.

Current public HEAD:

```text
b7a8f17
2026-09-20
Sync from trustnet-wip: 2026-09-20 10:57:24
```

The public branch currently contains only `main`; no public feature or release branches were found.

### Public Production Status

`main` is the only production branch.

It represents the distribution snapshot created by the publish workflow.

The public repository is suitable for:

- Public one-line installation.
- Public README and documentation.
- Public installer testing.
- Public VM deployment.

It must not contain:

- Private activity records.
- Session context files.
- Personal data.
- Secrets or credentials.
- Internal Android or development-only assets.
- Unpublished modules or development modules.

## WIP Repository

WIP repository location:

```text
~/GitProjects/TrustNet/trustnet-wip
```

Remote:

```text
TrustNetT/trustnet-wip
```

Current checked-out branch:

```text
feature/ocr-mvp
```

The current branch is synchronized with `origin/feature/ocr-mvp`.

Current HEAD:

```text
134ad7d
2026-12-29
Back up pending docs, keystore/Play reports and website assets
```

The WIP repository currently has uncommitted documentation files:

```text
docs/README.md
docs/DEVELOPER_REFERENCE.md
docs/IDENTITY_MODULE_SPECIFICATION.md
docs/REGISTRY_MODULE_REPOSITORY_INVESTIGATION.md
activity/sprints/2026-12-31-developer-reference.md
```

Those files must be reviewed and committed in the WIP repository before using the public publish script.

## WIP Branch Status

| Branch | Purpose / Status |
|--------|-------------------|
| `feature/ocr-mvp` | Current Android OCR MVP development branch |
| `main` | General WIP main line |
| `core` | Core VM infrastructure development |
| `core-dev` | Core development with fixes |
| `core-stable-2026-03-23` | Named core stability branch |
| `core-v1.0.0` | Core v1.0.0 line |
| `core-with-fixes` | Core fixes branch |
| `feature/modular-structure` | Modular architecture work |
| `feature/v1.1.0-deployment` | v1.1.0 deployment work |
| `feature/nfc-bac-0x6d00-diagnosis` | NFC/BAC diagnosis work |
| `feature/dg-file-reading` | DG file reading implementation |
| `working-baseline-2026-02-01` | Working rollback baseline |
| `temp-test` | Temporary test branch |

Backup and historical branches are retained.

No branch other than the public `main` should be treated as the public production distribution branch.

### Exact Branch Count

The WIP repository currently has:

- 15 local branches.
- 15 remote-tracking branches under `origin`.
- 15 remote branch names reported by the WIP Git remote.

Local branches include 12 named development/history branches plus 3 backup branches.

## Component Separation and Mixed Branch Findings

The current top-level WIP repository contains:

- TrustNet VM infrastructure.
- TrustNet public documentation.
- A nested Android app gitlink at `android-app`.
- Older top-level Android directories on some historical branches.

`feature/ocr-mvp` is not an Android-only branch:

- It is a top-level WIP branch.
- It contains the Android component paths.
- It also contains VM and core paths.
- The nested `android-app` repository is a separate git repository.
- Android branches must be managed in `TrustNet/android-app`, not by deleting or rewriting WIP branches.

The top-level WIP `feature/ocr-mvp` branch should not be removed or rewritten. It may contain both development context and a gitlink to Android work.

The Android repository has its own history and public/private remotes:

```text
Private origin:
  TrustNetT/android-app-wip

Public remote:
  TrustNetT/android-app

Production Android public main:
  TrustNetT/android-app/main
```

Android work must remain isolated from VM module work.

## WIP Branch Android Contamination Audit

All 15 local WIP branches contain legacy top-level `android/` source or activity files.

This means the historical repository structure mixed Android code with the TrustNet VM/WIP repository.

The nested Android gitlink is present on only four branches:

| Branch | Nested `android-app` Gitlink | Legacy top-level `android/` |
|--------|------------------------------|-----------------------------|
| `feature/ocr-mvp` | Yes | Yes |
| `feature/dg-file-reading` | Yes | Yes |
| `feature/nfc-bac-0x6d00-diagnosis` | Yes | Yes |
| `backup/feature-ocr-mvp-before-terraform-cleanup-2026-12-29` | Yes | Yes |

The following branches contain legacy top-level `android/` files but no nested `android-app` gitlink:

- `backup-9-commits-work`
- `copilot/vscode-mlarhppu-9eli`
- `core-dev`
- `core-stable-2026-03-23`
- `core-v1.0.0`
- `core-with-fixes`
- `feature/modular-structure`
- `feature/v1.1.0-deployment`
- `main`
- `temp-test`
- `working-baseline-2026-02-01`

The separate Android repository is:

```text
~/GitProjects/TrustNet/android-app
```

Its private origin is `TrustNetT/android-app-wip` and public remote is `TrustNetT/android-app`.

Android code must be edited and committed only in that repository.

Android NFC, MRZ, BAC, PACE, OCR, keystore, signing, and Play Store documentation must not be restored into the top-level TrustNet VM repository.

The top-level WIP repository should retain only Android integration or API documentation if explicitly relevant to the VM protocol.

## Android Code Location Findings

The Android code is **not only** in the separate `android-app` repository.

The current top-level WIP repository contains two Android implementation generations:

1. Separate repository:

   ```text
   ~/GitProjects/TrustNet/android-app
   ```

   This is an independent git repository with private origin
   `TrustNetT/android-app-wip` and public remote `TrustNetT/android-app`.

   It contains the current TrustNetID app implementation:

   - Java/Kotlin app source under `app/src/main/java/com/trustnetid/`.
   - Camera and OCR activities.
   - TD3 passport and TD1 ID-card extraction.
   - User token generation.
   - BAC/PACE/NFC implementation.
   - Android resources and layouts.
   - Android build and signing configuration.

   The current Android source tree contains 53 files under `app/src/main`.

2. Legacy top-level WIP implementation:

   ```text
   ~/GitProjects/TrustNet/trustnet-wip/android/
   ```

   This is tracked source in the top-level WIP repository.

   It contains an older Compose-style implementation:

   - `android/app/src/main/kotlin/com/trustnet/...`
   - Blockchain registration transactor.
   - Biometric hash and key generation prototypes.
   - Registration screens and view models.
   - Government ID reader prototype.
   - Android resources.

   The legacy source tree contains 40 files under `android/app/src/main`.

The two implementations are different code generations and should not be combined as one Android component.

The current top-level WIP gitlink `android-app` points to the independent Android repository only. It does not contain the source for the legacy top-level `android/` directory.

Therefore, cleanup must preserve:

- The independent Android repository and all of its branches.
- The historical top-level `android/` directory on every affected WIP branch.
- Any Android documentation and session records associated with historical work.

For new work:

- Edit the current TrustNetID app only in `~/GitProjects/TrustNet/android-app`.
- Do not edit or restore Android code under top-level WIP `android/`.
- Do not treat the top-level WIP `android/` directory as the current Android source of truth.

## Android Version Verdict

The correct current Android app is the independent repository:

```text
~/GitProjects/TrustNet/android-app
```

It is the production and development source for the TrustNetID app.

### Evidence

The separate Android repository contains:

- Package `com.trustnetid.app`.
- Version `1.0.2`.
- Version code `5`.
- Google Play upload key and release configuration.
- Public Android remote `TrustNetT/android-app`.
- Public tag `v1.0.2-vc5`.
- Public main commit `9cf01afa` containing the public Android 1.0.2 release.
- A release AAB and debug APK build artifacts.
- The implemented OCR MVP for TD3 passports and TD1 ID cards.

The repository has a frozen tag:

```text
v1.0.2-vc5-ocr-mvp
```

The `main` branch in the separate repository contains the publish workflow and the working OCR MVP code.

The legacy top-level WIP implementation:

```text
~/GitProjects/TrustNet/trustnet-wip/android/
```

has:

- Package `com.trustnet`.
- Version `1.0.0`.
- Version code `1`.
- Older Compose registration and UI code.
- No Google Play public remote or public Android release tag.
- Only a debug APK artifact in the legacy WIP tree.

It is historical development code, not the current TrustNetID app.

### Production Android State

The current Android production/public state is:

```text
Repository: TrustNetT/android-app
Branch: public/main
Commit: 9cf01afa
Version: 1.0.2
Version code: 5
Internal testing: active in Google Play
OCR MVP: working
NFC: not enabled in the published MVP
```

The private Android working source is:

```text
Repository: TrustNetT/android-app-wip
Branch: main
Commit: 40295cd
Tag: v1.0.2-vc5-ocr-mvp
NFC: not enabled in the published MVP
```

### NFC Baselines

Older NFC work must remain in named Android branches and must not replace the working OCR MVP:

- `archive/origin-main-nfc-2026`
- `fix/country-code-pace`
- `backup/auth-working-baseline-aug3-2026`
- `backup/ocr-extraction-working`

NFC implementation should start from private Android `main` and use a new feature branch.

It should not begin from the legacy top-level WIP `android/` directory.

### Android and VM Separation

The Android app and TrustNet VM are separate projects:

- Android app repository: scanner, OCR, NFC, token generation, Android keypair.
- WIP TrustNet VM repository: installer, VM node, registry, modules, blockchain services.

The future Identity module will communicate with the Android app.

It must not reintroduce Android source code into the top-level WIP repository.

## Why Public Main Cannot Match a WIP Branch

Public `main` is a generated installation snapshot.

It does not have to match one WIP branch commit exactly because the publish script:

- Selects only installer files.
- Selects only public tools.
- Selects only public documentation.
- Copies only core deployment versions.
- Excludes private activity and development files.
- Creates a separate public git history.
- Commits each distribution snapshot in the public repository.

Therefore, public `b7a8f17` should not be expected to be an ancestor or descendant of a WIP branch.

The correct rollback mapping is not "public commit equals WIP branch". It is:

```text
Public commit
  <- Snapshot of selected files
  <- WIP release commit at publish time
  <- Public publish timestamp
```

The publish script must record or expose the WIP source commit at creation time.

Without that source commit metadata, the public repository alone cannot prove exactly which WIP commit produced it.

## Production Version

The public repository has no separate production branch.

Production is identified by the public `main` branch and the installer files contained in that branch.

The public installer entry point is:

```text
install.sh
```

The public README and public scripts are generated or copied from WIP.

## Public Publish Workflow

The TrustNet publish scripts copy selected public artifacts from WIP to the public repository:

```text
1. Make and commit changes in trustnet-wip.
2. Run publish script in create mode.
3. Publish script copies public files into TrustNet.
4. Publish script commits the public distribution snapshot.
5. Push public main to GitHub.
6. Public installer and webhook workflows use the public main branch.
```

The WIP repository must be committed and clean before a protected publish script builds a distribution.

The public repository is then pushed separately.

## Production Version Provenance

The public commit `b7a8f17` was created on 2026-09-20 by the public publish workflow.

The WIP commit closest to that publish timestamp is:

```text
8e6759f
2026-09-20 10:57:10 +0100
Session: NFC APDU fix and testing updates
```

The public commit was created approximately 14 seconds later at 10:57:24.

This is the strongest local provenance match found, but it is not proof of an exact git ancestry:

- Public `main` has a separate generated git history.
- The publish script copies only selected files.
- The public commit is a snapshot commit, not a WIP commit.

The source commit and publish timestamp should be added to future public commit metadata or a published manifest.

Until the publish script records WIP provenance, the exact source commit cannot be certified solely from public `main`.

### Exact Installer Comparison

The public snapshot `b7a8f17` exactly matches WIP commit `8e6759f` for:

- `install.sh`
- `README.md`
- `LICENSE`
- `tools/setup-trustnet-node.sh`
- `tools/setup-vms.sh`
- `tools/setup-root-registry.sh`
- `core/versions/v1.1.0/MANIFEST.md`
- `core/versions/v1.1.0/DEPLOYMENT_GUIDE.md`

These exact matches identify `8e6759f` as the strongest current source-state match for the public installer snapshot.

Commit `8e6759f` itself changed Android documentation and the nested Android gitlink, but it did not change the public VM installer files. The installer files were therefore already identical to the public snapshot.

## Files Copied to Public

The primary publish script copies:

- `install.sh`
- `README.md`
- `LICENSE`
- `.gitignore`
- `tools/`
- `docs/`
- `core/versions/v1.1.0/`

The detailed publish script also:

- Copies `tools/setup-trustnet-node.sh`.
- Copies `tools/alpine-install.exp`.
- Copies public scripts in `tools/lib/`.
- Copies public core deployment versions.
- Synchronizes public documentation.
- Excludes private patterns.

The public repository should not be edited directly.

## Private File Protection

Publish scripts exclude or reject private paths such as:

```text
activity/
.ai-instructions/
dist/
*SESSION*
*CONTEXT*
*SUMMARY*
*report*
WEEK*
DRAFT*
```

Public output must be checked before pushing.

## Remote Naming

Some documentation and older scripts use `jcgarcia/TrustNet`, while the currently configured public git remote is:

```text
TrustNetT/trustnet
```

The remote should be the authoritative git identity for scripts and CI configuration.

Documentation should be updated later to remove stale public-repository names.

## Module and Registry Impact

The public main branch currently does not include the local Module Manager implementation.

That implementation must be:

1. Tested on the local `trustnet-dev` VM.
2. Added to the private WIP repository.
3. Reviewed for public secrets and private files.
4. Committed in WIP.
5. Copied by the publish script.
6. Tested in the public distribution repository.
7. Pushed to public `main`.

The registry/module repository changes must follow the same dual-repository workflow.

No public branch or commit should be deleted or replaced without the user's explicit approval.

## Existing Rollback Assets

The current public snapshot and private development state have existing rollback assets.

### Secure Local Backup

Full TrustNet backup:

```text
/home/jcgarcia/secure-backups/trustnet-full-backup-2026-11-06_102222/
```

It contains:

- Private WIP snapshot.
- Public distribution snapshot.
- Android nested repository.
- Activity and documentation snapshots.
- Public git history.
- Full WIP git history.

The public distribution snapshot states that it preserved public `main` as of September 20, 2026.

### VM Master Copy

The previous master VM copy is:

```text
/home/jcgarcia/vms/trustnet-master/trustnet.qcow2
```

The current development VM copy is:

```text
/home/jcgarcia/vms/trustnet-dev/trustnet.qcow2
```

These VM disks are separate from git repositories and must not be copied to or published in GitHub.

### Toshiba External Disk

Existing private/public backup folders were found on the mounted Toshiba disk:

```text
/media/jcgarcia/TOSHIBA4T/backup/wip-priv/trustnet-wip
/media/jcgarcia/TOSHIBA4T/backup/wip-pub/TrustNet
```

These are private/external backups. They must not be copied into the public repository.

The Toshiba folders are older than the current production snapshot and should be inspected only if restoring an earlier February/March state.

## Repository Cleanup Recommendation

Do not clean or remove any Android or VM files in-place.

Before cleanup:

1. Preserve every existing WIP branch.
2. Preserve every remote-tracking branch.
3. Preserve the nested Android repository and its git history.
4. Preserve the Android branch bundle and secure backups.
5. Preserve the public and WIP full-project backup.
6. Preserve all VM disks and master copies.
7. Create a dedicated external-disk or secure-local backup of the current repository state.

For a clean WIP structure, create a new branch from the production installer source only after the external backup is verified.

The clean branch should contain:

- `install.sh`
- `LICENSE`
- `README.md`
- `tools/`
- `core/versions/`
- `docs/` public VM/module documentation
- `modules/` module specifications and deployable modules
- `activity/` private development records

The clean branch should not contain:

- Top-level `android/`
- Android source code
- Android Gradle projects
- Android keystores
- Android signing data
- Android Play Store assets
- Android build outputs
- Android screenshots or release bundles

If a legacy top-level Android implementation is needed for historical reference, it should remain in a named historical branch and backup, not in the cleaned VM branch.

## Root Documentation Cleanup

The WIP repository has a structured `docs/` tree, but many historical documents remain at repository root.

Root files should not be deleted during cleanup.

The first safe cleanup step is to classify and copy or move files according to public/internal purpose.

Recommended public documentation destinations:

```text
docs/architecture/
docs/deployment/
docs/getting-started/
docs/technical/
docs/troubleshooting/
docs/operations/
docs/strategy/
docs/security/
docs/index/
docs/r&d-claim/
```

Recommended private activity destinations:

```text
activity/status/
activity/sprints/
activity/snapshots/
activity/vibe/
activity/planning/
```

Android-specific documents should remain in the Android repository unless they describe the VM/app communication protocol.

VM-specific root documents should be classified as:

- Architecture.
- Installation.
- Registry.
- Node lifecycle.
- Hybrid discovery.
- Deployment.
- Troubleshooting.
- Module API and distribution.
- Module implementation.

No root document should be removed until it has been:

1. Read and classified.
2. Copied to the destination.
3. Reviewed for secrets and personal data.
4. Linked from the relevant index.
5. Verified in a clean branch or snapshot.

After verified relocation, the original document may remain in the historical branch or be removed from the cleaned branch. It must not be deleted from the repository history or external backup.

## Root Scripts and Binary Cleanup

Root scripts were classified and moved as follows:

```text
DEPLOYMENT_COMMANDS.sh
  -> tools/deployment/DEPLOYMENT_COMMANDS.sh

live-test-v1.1.0-installation.sh
  -> tools/tests/live-test-v1.1.0-installation.sh

test-v1.1.0-installation.sh
  -> tools/tests/test-v1.1.0-installation.sh

verify-hybrid-discovery.sh
  -> tools/tests/verify-hybrid-discovery.sh

publish-TrustNet
  -> tools/publish-TrustNet
```

The root `trustnet` executable was identified as a Go/SQLite registry prototype built from `cmd/trustnet/main.go` and related internal registry packages.

It was preserved at:

```text
build/artifacts/trustnet
```

Its SHA-256 is:

```text
ede50b1fb4e4ee7476009fed4bbecad9220eedc346d9defcd8d3d07067c81ea
```

It was not executed.

The executable is a build artifact, not yet a verified production daemon. It should be rebuilt or provenance-verified before publication.

Signing and certificate files were left in place and are not treated as scripts or build artifacts.

## Signing and Keystore Findings

The following files remain at the top-level WIP repository:

- `trustnetid.keystore`
- `trustnetid-upload.jks`
- `upload_certificate.pem`

These files are ignored by Git and must not be committed.

They belong to the Android release/signing workflow, not to the TrustNet VM or registry.

The Android build is configured to resolve `trustnetid.keystore` outside or beside the Android repository:

```text
project.rootDir/../trustnetid.keystore
```

The current private Android repository has no `.keystore`, `.jks`, or upload certificate file tracked or present in its working tree.

The matching signing files are available outside Git:

```text
/home/jcgarcia/secure-backups/trustnetid-keystore-backup.keystore
/home/jcgarcia/secure-backups/trustnetid-upload-backup.jks
/home/jcgarcia/secure-backups/trustnetid-upload-key-2026-12-24/trustnetid-upload.jks
```

Recommended organization:

```text
~/secure-backups/android-signing/
├── trustnetid-keystore-backup.keystore
├── trustnetid-upload-backup.jks
└── upload_certificate.pem
```

The active Android project may use a separate private signing directory, but this directory must remain outside both public and WIP repositories.

Passwords must remain outside source code and repositories, such as in `~/.gradle/gradle.properties` or an existing secure backup document.

The upload key is the active Google Play upload key. The older `trustnetid.keystore` is not to be deleted while it is still needed for historical/recovery reference.

No keystore or certificate should be moved or deleted until the Android signing configuration is tested.

## Go Source Ownership

The remaining Go source belongs to TrustNet:

```text
go.mod
go.sum
cmd/trustnet/main.go
internal/config/config.go
internal/models/node.go
internal/registry/memory.go
internal/registry/registry.go
internal/registry/sqlite.go
```

The module declaration is:

```text
github.com/Ingasti/trustnet
```

No source reference identifies MailHub ownership.

Therefore, the Go files are not misplaced MailHub code. They are a prototype or early implementation of TrustNet node/registry behavior.

They should remain in the TrustNet WIP repository unless a later refactor moves them into a dedicated `core/` or `cmd/` package in a clean branch.

They must not be moved to the Android repository.

## Install Script Ownership

`install.sh` is the TrustNet VM public one-line installer.

It declares:

- Public repository: `TrustNetT/trustnet`
- Public branch: `main`
- VM username: `warden`
- VM hostname: `trustnet.local`
- SSH port: `2223`
- Persistent installation state under `~/.trustnet/`

It belongs at the TrustNet WIP repository root and should also remain at the public TrustNet repository root after publishing.

It must not be moved to `tools/` without updating public documentation and installer URLs.

## Go Registry Prototype Behavior

The Go code is a node-registry prototype, not a complete running TrustNet blockchain server.

### Entrypoint

[main.go](cmd/trustnet/main.go) does the following:

- Parses `-config`, defaulting to `config/development.yaml`.
- Loads YAML configuration.
- Selects memory storage or SQLite storage.
- Creates an initial set of three test nodes.
- Demonstrates add, state transition, heartbeat, and statistics operations.
- Logs that the registry is initialized.
- Claims port `8053` in logs.
- Blocks forever after the demonstration.

It does not currently create an HTTP server.

It does not currently create a heartbeat daemon.

It does not currently create a cleanup daemon.

It does not currently register real nodes or accept network requests.

### Configuration

[config.go](internal/config/config.go) supports:

- Development or production mode.
- Registry role and HTTP port.
- Memory or SQLite storage.
- IPv6 prefix and multicast settings.
- DNS and static peers.
- Node lifecycle timeout values.
- Heartbeat settings.
- Monitoring paths.
- Email and Telegram alert settings.

Defaults are populated for missing registry, network, lifecycle, and monitoring values.

The email and Telegram settings are configuration structures only. No alert implementation is present.

### Node Model

[node.go](internal/models/node.go) models:

- Node ID and IPv6 address.
- Online, offline, inactive, dead, and removed states.
- Last heartbeat and state-change timestamps.
- Previous state and consecutive errors.
- Registration and update timestamps.
- Health status.
- CPU, memory, storage, uptime, and peer count.
- Peer discovery method and topology.
- Registry endpoint.
- Marked-for-deletion and grace-period timestamps.

Lifecycle methods:

- Move stale online nodes to offline.
- Move stale offline nodes to inactive.
- Move stale inactive nodes to dead.
- Mark dead nodes for deletion after five minutes.
- Clear deletion state after a heartbeat.

The hardcoded timeout methods use fixed values rather than reading the YAML lifecycle configuration.

### Registry Interface

[registry.go](internal/registry/registry.go) defines operations for:

- Add, update, get, list, and delete nodes.
- Query nodes by lifecycle state.
- Update lifecycle states.
- Remove dead nodes after grace periods.
- Get registry statistics.
- Close storage.

### Memory Registry

[memory.go](internal/registry/memory.go) implements the interface with:

- An in-memory Go map.
- A read/write mutex.
- State filtering.
- Lifecycle transitions.
- Grace-period cleanup.
- Registry statistics.

Memory storage is development-only and disappears when the process exits.

### SQLite Registry

[sqlite.go](internal/registry/sqlite.go) implements persistent storage with:

- `nodes` table.
- `state_transitions` table.
- Node indexes.
- Add, update, get, list, and delete operations.
- Peer JSON serialization.
- State transitions.
- Dead-node cleanup.
- Registry statistics.

The SQLite implementation is more complete than the memory implementation but does not provide:

- HTTP handlers.
- Heartbeat endpoints.
- REST or RPC registration APIs.
- Authentication.
- Replication.
- Gossip or multicast discovery.
- DNS discovery.
- Alert execution.
- Cleanup background scheduling.
- Blockchain transaction integration.
- Identity or user registration.

### Current Status

The code is a functional in-process registry library and lifecycle test program.

It is not:

- A production registry HTTP service.
- A Tendermint validator.
- A Cosmos SDK blockchain application.
- A module server.
- A module repository.
- An Identity module.
- A complete node daemon.

The existing `trustnet` binary was built from this prototype. It should not be treated as the active production VM daemon until source provenance and a reproducible build are established.

## Mobile Folder Resolution

There are three Android-related locations, but only one is the current source of truth.

### 1. `~/GitProjects/TrustNet/android-app`

This is the correct current Android repository.

- It is an independent Git repository.
- Private origin: `TrustNetT/android-app-wip`
- Public remote: `TrustNetT/android-app`
- Active private branch: `main`
- Active public branch: `public/main`
- Package: `com.trustnetid.app`
- Version: `1.0.2`
- Version code: `5`
- Contains the working OCR MVP source.
- Contains the NFC/PACE recovery and implementation branches.

All future Android development must happen here.

### 2. `~/GitProjects/TrustNet/trustnet-wip/android-app`

This is the WIP repository's nested gitlink to the separate Android repository.

At the current WIP commit:

```text
160000 gitlink -> 40295cd
```

This folder should not be used as a second active working copy.

It exists historically inside the WIP repository because the WIP branch stores a gitlink to the Android repository.

The source of truth remains [android-app](/home/jcgarcia/GitProjects/TrustNet/android-app), outside the WIP repository.

The nested WIP gitlink should not be used for separate Android commits.

All Android commits must be made through the independent repository.

### 3. `~/GitProjects/TrustNet/trustnet-wip/android`

This is legacy top-level Android source tracked directly in the WIP repository.

- Package: `com.trustnet`
- Version: `1.0.0`
- Older Compose registration implementation.
- Separate from the current `com.trustnetid.app` application.
- Historical only.

It must not be used for new TrustNetID work.

It has been marked in the current worktree as:

```text
android-old-donotuse
```

It includes `README-DO-NOT-USE.md` at its root.

The rename must be preserved or repeated in a clean branch when one is created.

Historical branches and backups may retain the original `android/` name. They remain read-only legacy references.

It must not be merged into the separate Android repository.

## iOS and Web Folder Status

The `ios/` folder is legacy or in-development mobile work and does not affect the Android source-of-truth decision.

The website folders are separate component directories:

- `trustnet-ltd-web`
- `trustnet-services-web`
- `trustnet-technology-web`
- `trustnetid-app-web`

They are not duplicate Android folders and do not need to be removed.

## Cleanup Decision

Do not move or delete these folders now.

The safe cleanup sequence is:

1. Use [android-app](/home/jcgarcia/GitProjects/TrustNet/android-app) for all Android work.
2. Preserve the WIP nested `android-app` gitlink in historical branches.
3. Preserve the legacy WIP `android/` source in historical branches.
4. Preserve the iOS folder and web folders.
5. Create a clean VM-only WIP branch from public installer source.
6. Verify the clean branch.
7. Keep historical branches and external backup copies.
8. Do not delete any branch, ref, source folder, or backup.
