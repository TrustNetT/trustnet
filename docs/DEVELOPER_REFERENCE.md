# TrustNet Developer Reference

**Created:** 2026-12-31
**Status:** Current project and repository reference
**Primary context:** [Current context](../activity/status/current-context.md)

## Project Overview

TrustNet is a distributed identity and trust platform. The active codebase contains:

- Android identity application (TrustNetID)
- Functional TrustNet VM infrastructure for consensus and registry services
- TrustNetID website
- Infrastructure and network prototypes
- Private and public repository publishing workflows
- Android NFC and electronic passport/ID-card reading work
- Documentation, deployment, legal, and company material

The project is currently focused on a working OCR MVP, with NFC support planned for the next Android release.

## Component Status

| Component | Status | Location / Repository |
|-----------|--------|----------------------|
| Android app (TrustNetID) | OCR MVP 1.0.2, version code 5, working | Private `TrustNetT/android-app-wip`; public `TrustNetT/android-app` |
| Google Play listing | Internal testing, upload key reset complete | Package: `com.trustnetid.app` |
| TrustNetID website | Live | `trustnetid.app`, `trustnetid-app-web/` |
| TrustNet VM infrastructure | Implemented and functionally validated | Alpine ARM64 QEMU VMs, Tendermint and registry services |
| iOS app | Paused since June 2026 | `TrustNetT/ios-app` |
| REST/API and application modules | Planned or prototype stage | `core/`, `api/`, `modules/` |

## TrustNet VM Infrastructure

The TrustNet VM implementation is a separate, implemented system and must not be confused with the TrustNetID Android OCR MVP or the prototype API modules.

It provisions two Alpine Linux ARM64 virtual machines under QEMU:

| VM | Purpose | Resources | Address |
|----|---------|-----------|---------|
| `trustnet-node` | Tendermint/CometBFT consensus validator | 50 GB disk, 8 GB RAM, 4 CPUs | `fd10:1234::1` |
| `trustnet-registry` | Container image registry distribution service | 30 GB disk, 4 GB RAM, 2 CPUs | `fd10:1234::2` |

The infrastructure uses:

- Alpine Linux 3.22.2 ARM64
- QEMU/KVM virtualization with QCOW2 disks
- IPv6 Unique Local Address networking on `fd10:1234::/32`
- Tendermint/CometBFT on RPC port 26657 and P2P port 26656
- A Go registry service behind Caddy on HTTPS port 8053
- Let's Encrypt or valid HTTPS certificates for registry access
- Host-side installation scripts and VM startup scripts

Host storage is organized under `~/vms/`:

```text
~/vms/
├── trustnet-node/
│   ├── trustnet-node.qcow2
│   └── start-trustnet-node.sh
├── trustnet-registry/
│   ├── trustnet-registry.qcow2
│   └── start-trustnet-registry.sh
├── isos/
└── cache/
```

Primary VM access is direct IPv6 ULA:

```bash
ssh -6 warden@fd10:1234::1
ssh -6 keeper@fd10:1234::2
```

IPv4 localhost forwarding is retained for testing:

| Service | Host port |
|---------|-----------|
| Node SSH | 3222 |
| Registry SSH | 3223 |
| Registry HTTPS | 8053 |

Key implementation and operational documents:

- [Architecture](ARCHITECTURE.md)
- [Installation guide](../docs/INSTALLATION.md)
- [Troubleshooting guide](../docs/TROUBLESHOOTING.md)
- [VM lifecycle overview](../VM_LIFECYCLE_OVERVIEW.md)
- [Alpine validation](../ALPINE_VALIDATION_SUCCESS.md)
- [Core VM README](../core/README.md)

### VM Verification

Check VM processes, node status, and registry health:

```bash
ps aux | grep qemu | grep trustnet

curl -k https://[fd10:1234::1]:26657/status

curl -k https://[fd10:1234::2]:8053/health
```

The localhost fallbacks are also available:

```bash
ssh -p 3222 warden@127.0.0.1
ssh -p 3223 keeper@127.0.0.1
curl -k https://localhost:8053/health
```

VM lifecycle documentation describes heartbeat, offline, inactive, dead, cleanup, and re-registration behavior for transient nodes.

### Module Management

The dedicated Module Manager interface is:

- `https://modules.trustnet.local`

It is separate from the main node dashboard, RPC status interface, and REST API interface.

Modules should be published through a dedicated TrustNet Module Repository Node or a replicated set of repository/mirror nodes.

The repository supplies a signed catalog and immutable versioned package archives. A TrustNet node downloads only explicitly selected and locally approved packages. Repository availability does not control already installed modules.

TrustNet modules must be installable, activatable, deactivatable, updateable, and uninstallable through the TrustNet web UI. Normal users must not need SSH or terminal commands for module operations.

The first optional module should be the Identity module. It will add:

- Identity status and registration UI.
- App-to-VM QR/PIN pairing.
- Device public-key registration.
- Government-document verification.
- User creation.
- Module health and audit views.

The Module Manager specification includes the module catalog, package format, lifecycle states, REST APIs, Caddy route management, process supervision, storage isolation, and security model:

- [TrustNet Identity Module Specification](IDENTITY_MODULE_SPECIFICATION.md)

## Android Application

### Working Features

The MVP tag is `v1.0.2-vc5-ocr-mvp`.

- Passport (TD3) and ID-card (TD1, including Spanish DNI) document selection
- Camera capture with alignment overlay
- On-device ML Kit OCR of the MRZ
- MRZ confirmation screen
- Token generation from immutable identity fields
- 16 KB Android page-size compliance

Relevant dependencies:

- Android Gradle Plugin 8.7.3
- Gradle 8.9
- CameraX 1.4.1
- ML Kit 16.0.1

### Known Defects

Do not package these defects as completed fixes:

- `extractMRZLines` converts every `O` character to `0`, which can corrupt names such as "JULIO".
- TD3 OCR corrections are incorrectly applied to TD1 line 2, potentially changing Spanish nationality `ESP` to `E5P`.
- MRZ check digits are not validated.
- The ID-card success screen reads `DOCUMENT_NUMBER` but receives `ID_CARD_NUMBER`, leaving the number blank.
- The "built" timestamp uses runtime `Date()` instead of build-time information.
- PII and BAC keys can be written to logcat.

## NFC and Identity Reading

NFC is not currently enabled in the MVP.

The next Android goal is a working NFC release with version code 6 or higher. Existing NFC work is retained for recovery:

- `archive/origin-main-nfc-2026`
- `fix/country-code-pace`
- `backup/auth-working-baseline-aug3-2026`

Recommended NFC implementation direction:

- Start from private `main`, which represents the stable OCR MVP.
- Create a dedicated feature branch.
- Use JMRTD `doPACE` and `doBAC` instead of custom PACE code.
- Never mix TD3 and TD1 extraction implementations.
- Test the same change against both document types.

## Repository Architecture

The TrustNet project uses separate repositories for components.

| Repository | Visibility | Role |
|------------|------------|------|
| `TrustNetT/trustnet-wip` | Private | Main TrustNet development and documentation |
| `TrustNetT/android-app-wip` | Private | Android development, branches, tags, and backups |
| `TrustNetT/android-app` | Public | Published Android `main` only |

### Android Publishing

Work only in the Android private repository. The public repository is generated from private `main`:

```bash
cd ~/GitProjects/TrustNet/android-app
./tools/publish-android-app --no-push
./tools/publish-android-app --push
```

The publish script:

- Requires a clean, fully pushed WIP repository.
- Rejects secrets and denylisted personal data.
- Produces a public snapshot containing only `main`.
- Deletes stale public branches and tags where permitted.
- Must only publish a tested, working version.

Never use `git push public` directly. Never delete GitHub branches, tags, refs, or repositories.

## Google Play

- Package: `com.trustnetid.app`
- Release: `1.0.2`, version code `5`
- Tag: `v1.0.2-vc5-ocr-mvp`
- Managed publishing is enabled.
- Upload key: `trustnetid-upload.jks`
- Release artifact: `releases/trustnetid-1.0.2-vc5.aab`
- Store screenshots are in `store-screenshots/final/`.
- Raw screenshots containing personal data are excluded from git and must be deleted after final use.

The Google support case for a deletion request remains open and should be closed or cancelled if no longer needed.

## Website

The TrustNetID site source is `trustnetid-app-web/`.

Production deployment:

- Domain: `trustnetid.app`
- S3 bucket: `trustnetid-app`
- Region: `eu-west-2`
- CloudFront distribution: `E39CC040BRJKTQ`
- Route53 zone: `Z080905224443Q4KIMPHP`
- AWS account: `424858914547`

The website is deployed through S3 and CloudFront. AWS authentication must be performed and confirmed by the user; agents must not attempt login or access production infrastructure without explicit permission.

## Development Rules

### Repository and Files

- Work through `~/GitProjects/TrustNet/trustnet-wip/`.
- The Android app is a separate git repository at `~/GitProjects/TrustNet/android-app/`.
- Never work or edit directly in `~/wip/priv/` or `~/wip/pub/`.
- Commit repositories independently.
- Check git status before changes.
- Create a feature branch for implementation work.
- Document session state in `activity/status/`.
- Record meaningful completed work in `activity/sprints/`.

### MRZ and Document Extraction

TD3 passports and TD1 ID cards have different layouts and must remain in separate extractors:

- TD3 passports: [MRZParser.kt](../android-app/app/src/main/java) only
- TD1 ID cards: [IDCardOCRExtractor.kt](../android-app/app/src/main/java) only

Never unify these extractors or copy TD3 field positions into TD1 extraction. Test the modified document type and confirm the other type still works.

Do not add real identity data to source code, comments, logs, or documentation. Use ICAO 9303 specimen data for test examples.

### Safety and Secrets

- Never commit passwords, private keys, keystores, `.env` files, document images, or BAC keys.
- Store Android signing secrets outside public repositories.
- Do not modify production infrastructure or credentials without explicit authorization.
- Never modify working code without an explicit change request.
- Make one focused change, test it, and commit or revert before proceeding.

### Working Baselines

- Android `main` is the last stable OCR MVP.
- Historical NFC work is retained in named branches and must not be deleted.
- The TrustNet infrastructure safe baseline is documented in [AI agent instructions](../activity/vibe/ai-instructions.md).

## Immediate Priorities

1. Start NFC implementation on a feature branch from Android `main`.
2. Ensure every NFC build uses version code 6 or later.
3. Fix the known OCR defects one at a time with targeted tests.
4. Add MRZ check-digit validation.
5. Remove PII and BAC key output from logcat.
6. Confirm the Google Play store listing changes are published.
7. Close or cancel the Google Play deletion support case.
8. Remove raw store screenshots containing personal data once final screenshots are retained.

## Key Commands

```bash
# Main TrustNet repository
cd ~/GitProjects/TrustNet/trustnet-wip
git status
git branch --show-current
git log -5 --oneline

# Android private repository
cd ~/GitProjects/TrustNet/android-app
git status
git branch --show-current
git tag --list

# Android publish preview
./tools/publish-android-app --no-push

# Android publish
./tools/publish-android-app --push
```
