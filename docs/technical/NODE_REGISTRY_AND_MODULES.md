# TrustNet Node, Registry, and Module Architecture

**Created:** 2027-01-01
**Status:** Architecture specification
**Scope:** TrustNet VM roles and module distribution

## Purpose

TrustNet consists of two primary VM roles:

- **Node VM**: runs blockchain consensus and serves node/user interfaces.
- **Registry VM**: discovers nodes, tracks registry state, and distributes modules.

The Registry VM is not a blockchain validator.

## TrustNet Node VM

The node VM is the participant that runs TrustNet blockchain functionality.

Its responsibilities are:

- Run Tendermint/CometBFT consensus.
- Participate in block validation.
- Maintain blockchain state.
- Provide RPC access.
- Provide REST API access.
- Provide P2P consensus access.
- Register and identify the node operator.
- Send heartbeats.
- Discover peers.
- Host the main TrustNet node web interface.
- Host the RPC web interface.
- Host the REST web interface.
- Host the Module Manager interface.
- Download module packages from the Registry.
- Verify module signatures and checksums.
- Install and activate modules locally.
- Manage local module state.

Default VM identity:

```text
VM name: trustnet-node
Host directory: ~/vms/trustnet/node
User: warden
IPv6 ULA: fd10:1234::1
Disk: 50 GB
Memory: 8 GB
CPUs: 4
```

Primary node services:

| Service | Port | Interface |
|---------|------|-----------|
| SSH | 22 or local 3222 forwarding | `ssh trustnet` |
| Tendermint RPC | 26657 | `https://rpc.trustnet.local` |
| Tendermint P2P | 26656 | `https://p2p.trustnet.local` |
| REST API | 1317 | `https://api.trustnet.local` |
| Web UI | 443 | `https://trustnet.local` |
| Module Manager | 443 | `https://modules.trustnet.local` |

The node should remain usable even if optional modules are not installed.

The Module Manager does not belong to the blockchain consensus process itself. It is a local node control interface for module lifecycle operations.

## TrustNet Registry VM

The registry VM provides network discovery and distribution services.

Its responsibilities are:

- Register TrustNet nodes.
- Store node status.
- Track node heartbeats.
- Mark nodes offline, inactive, dead, or removed.
- Maintain reputation and audit changes.
- Provide peer discovery data.
- Host module package repositories.
- Host the signed module catalog.
- Provide immutable package versions.
- Publish package checksums.
- Verify publisher signatures.
- Host module documentation and release metadata.
- Provide read-only package downloads.
- Provide registry health status.
- Provide authenticated module publishing operations.

The registry can also serve container images, but container registry data and module repository data should remain separate.

Default VM identity:

```text
VM name: trustnet-registry
Host directory: ~/vms/trustnet/reg
User: keeper
IPv6 ULA: fd10:1234::2
Disk: 30 GB
Memory: 4 GB
CPUs: 2
HTTPS port: 8053
```

Primary registry surfaces:

```text
https://registry.trustnet.local:8053/health
https://registry.trustnet.local:8053/modules/catalog.json
https://registry.trustnet.local:8053/modules/catalog.json.sig
https://registry.trustnet.local:8053/modules/packages/
https://registry.trustnet.local:8053/modules/publish/
```

Localhost testing:

```text
localhost:3223 -> registry SSH
localhost:8053 -> registry HTTPS
```

The registry does not create TrustNet users.

The registry does not validate government documents.

The registry does not store Android private keys or NFC data.

## Node and Registry Relationship

```text
TrustNet Node
  ├─ Runs consensus
  ├─ Hosts RPC, REST, web UI, and Module Manager
  ├─ Registers through the network
  ├─ Sends heartbeats
  └─ Downloads modules from the Registry

TrustNet Registry
  ├─ Tracks registered nodes
  ├─ Tracks node health and reputation
  ├─ Provides peer discovery
  ├─ Serves module catalog
  └─ Serves signed module packages
```

The Registry is a support service, not a replacement for the Node.

The Node remains the blockchain participant and authoritative local service for optional modules.

## Outbound Connectivity and Registry Updates

TrustNet nodes and registries do not need to accept public Internet connections
to participate in future network updates.

An outbound connection model can work as follows:

1. A Node opens an HTTPS or P2P connection to a known Registry, relay, seed, or
   trusted peer.
2. The Node sends its identity, status, heartbeats, and available information.
3. The Registry stores or federates that information.
4. The Node repeats the update periodically or maintains an open connection.
5. The Registry or the local Node API provides the latest state to the user
   interface.

If nodes and registries are used only on one computer or local network, a public
gateway is not required. Cross-computer or Internet updates require a reachable
relay or Registry endpoint that the nodes can access.

The current implementation must not be described as live federation. The current
Registry API contains fixed local component records, and heartbeat, synchronization,
and relay behavior are not yet implemented end to end.

## Module Repository Functionality

The Registry VM should implement a module repository module.

Its responsibilities are:

1. Accept authenticated developer publishing.
2. Validate package structure.
3. Verify publisher signatures.
4. Verify package checksums.
5. Store immutable versioned packages.
6. Generate or update the signed module catalog.
7. Serve the catalog over HTTPS.
8. Serve package downloads over HTTPS.
9. Preserve old module versions.
10. List official and community modules.
11. Deprecate modules.
12. Revoke compromised module versions.
13. Provide package health and audit endpoints.

The Registry should not execute downloaded modules.

The Registry should not accept untrusted package installation commands.

The Registry should not receive private module configuration or user data from nodes.

## Module Package Catalog

The Registry should publish a signed catalog document:

```json
{
  "catalog_version": 1,
  "generated_at": "2027-01-01T00:00:00Z",
  "modules": [
    {
      "id": "trustnet.identity",
      "name": "Identity",
      "publisher": "TrustNet",
      "version": "1.0.0",
      "status": "official",
      "minimum_node_version": "1.0.0",
      "download_url": "https://registry.trustnet.local:8053/modules/packages/trustnet.identity/1.0.0/trustnet.identity-1.0.0.tnmodule",
      "sha256": "<package-sha256>",
      "signature": "<package-signature>",
      "health_endpoint": "/api/v1/identity/health",
      "permissions": ["sqlite", "pairing", "node-status"]
    }
  ]
}
```

The catalog should be signed separately:

```text
catalog.json
catalog.json.sig
```

Nodes must verify:

- Catalog signature.
- Catalog freshness.
- Publisher trust.
- Package checksum.
- Package signature.
- Module ID.
- Module version.
- Node compatibility.
- Required permissions.
- Route conflicts.

## Module Package Format

```text
trustnet.identity-1.0.0.tnmodule
├── manifest.json
├── frontend/
├── api/
├── migrations/
├── config/
├── assets/
├── README.md
├── LICENSE
├── checksum.txt
└── signature
```

Recommended manifest fields:

```json
{
  "id": "trustnet.identity",
  "name": "Identity",
  "publisher": "TrustNet",
  "version": "1.0.0",
  "minimum_node_version": "1.0.0",
  "entrypoint": "api/identity-service",
  "routes": [
    "/identity",
    "/api/v1/identity"
  ],
  "permissions": [
    "sqlite",
    "pairing",
    "node-status"
  ],
  "health_endpoint": "/api/v1/identity/health"
}
```

Packages must not contain:

- Absolute paths.
- Shell installers.
- Arbitrary post-install scripts.
- Relative paths that escape the package.
- Credentials.
- Personal data.
- Undeclared network services.
- Undeclared Caddy routes.

## Registry Publishing API

Suggested endpoints:

```text
POST /modules/publish
GET  /modules/catalog
GET  /modules/catalog/signature
GET  /modules/packages/{module_id}/{version}/{archive}
GET  /modules/{module_id}/{version}/manifest
POST /modules/{module_id}/{version}/deprecate
POST /modules/{module_id}/{version}/revoke
GET  /modules/health
```

Publishing routes must require authentication.

Package download routes should remain read-only and public or registry-controlled according to the deployment model.

## Node Module Lifecycle

The node receives module catalog entries from the Registry.

The user sees modules in `modules.trustnet.local`.

The lifecycle is:

```text
AVAILABLE
INSTALLING
INSTALLED
ACTIVATING
ACTIVE
DEACTIVATING
INACTIVE
UPDATING
FAILED
UNINSTALLING
UNINSTALLED
```

Install means:

- Download from registry.
- Verify checksum.
- Verify signature.
- Check compatibility.
- Ask owner approval.
- Extract package.
- Apply migrations.
- Register module metadata.

Activate means:

- Start module service.
- Wait for health endpoint.
- Add Caddy routes.
- Mark module active.

Deactivate means:

- Stop module traffic.
- Remove Caddy routes.
- Stop module service.
- Preserve module data.

Uninstall means:

- Stop module service.
- Remove routes.
- Remove executable package.
- Require confirmation before removing module data.

## Initial Registry Modules

The first modules should include:

### Identity

- App-to-node QR/PIN pairing.
- Device public-key registration.
- NFC identity commitment.
- Local or blockchain user registration.
- Duplicate identity detection.
- Identity audit information.

### Transactions

- Transaction listing.
- Transaction detail.
- Node transaction search.
- Blockchain transaction verification.

### Keys

- Public-key viewing.
- Key backup/export instructions.
- Key rotation.
- Hardware-backed key integration.

Additional modules may be published as signed community or official packages.

## Official and Community Modules

Module statuses:

```text
official
verified-community
community
deprecated
rejected
revoked
```

Official modules are maintained by TrustNet.

Community modules require:

- Publisher registration.
- Publisher signature.
- Explicit permission review.
- User confirmation.
- Compatibility verification.
- Clear security and maintenance status.

## Registry Availability and Mirroring

An unavailable Registry should not stop already installed modules.

The node should:

- Keep the last valid catalog.
- Continue using installed modules.
- Retry configured mirrors.
- Mark the registry unavailable.
- Never silently install or update modules.

Mirrors may serve:

- Catalog replicas.
- Package replicas.
- Read-only package downloads.

The primary Registry remains the publishing authority.

## Blockchain Boundary

Later blockchain integration may store:

- Registered publisher keys.
- Approved module catalog commitments.
- Module version hashes.
- Module status/revocation records.

It must not store module binaries or package configuration.

Module package distribution remains a Registry responsibility.

## Implementation Sequence

1. Complete the Node VM installer.
2. Create the Registry VM.
3. Implement Registry health and catalog endpoints.
4. Implement package storage and download.
5. Add signed publishing and catalog updates.
6. Deploy Module Manager on the Node.
7. Connect Module Manager to the Registry catalog.
8. Implement real module package download and verification.
9. Package and publish Identity.
10. Package Transactions and Keys.
11. Add blockchain-backed node and module authority.

## Canonical VM Provisioning Model

The recommended implementation is a master/core Alpine VM plus role-specific VM copies.

```text
~/vms/trustnet/core/
  ← minimal or reusable TrustNet VM base

~/vms/trustnet/node/
  ← core copy + node configuration/services

~/vms/trustnet/reg/
  ← core copy + registry/module configuration/services
```

This avoids duplicating the operating-system and VM provisioning work.

It does not mean node and registry must share the same running disk or mutable state.

After configuration, node and registry are independent VMs with separate disks.

## Installer Cache Mechanism

The installer uses persistent caches to avoid repeating downloads and installation work.

### ISO Cache

Alpine ISO files are cached at:

```text
~/.trustnet/cache/alpine/
```

The installer checks for a valid cached ISO, validates that it is at least 50 MB, and copies it into the target VM's `isos/` directory. An ISO is downloaded again only if no valid cache file exists.

Cached ISO files observed:

```text
alpine-virt-3.22.3-x86_64.iso
alpine-virt-3.22.8-x86_64.iso
```

### VM Cache Disk

Role cache disks are stored below the role directory:

```text
~/vms/trustnet/node/node-cache.qcow2
~/vms/trustnet/reg/reg-cache.qcow2
```

The cache disk preserves packages and build artifacts inside the VM.

It must not contain identity secrets or role-specific private keys.

### Tool Cache

TrustNet does not require the FactoryVM tool-cache entries.

Terraform, kubectl, Helm, AWS CLI, Jenkins images, and Jenkins plugins are not TrustNet installation components.

For TrustNet, the cache mechanism is limited to:

- Alpine ISO files.
- VM cache disks.
- TrustNet build/package artifacts that are explicitly added later.

### Cache Reuse Rules

- Keep caches outside mutable role disk directories.
- Never delete the cache just because the target VM directory changes.
- Validate cached files before reuse.
- Preserve cache disks across fresh role installations.
- Remove cache entries only after explicit corruption or version decisions.
- Never store signing keys or secrets in cache files.

## Master/Core VM Responsibilities

The core VM should contain only shared infrastructure:

- Alpine Linux.
- QEMU/QCOW2 compatibility.
- SSH provisioning.
- Warden and keeper role support.
- Caddy installation.
- Base certificate handling.
- DNS and `/etc/hosts` support.
- Network forwarding.
- Shared cache layout.
- Shared logging layout.
- Shared system update process.
- Shared backup/restore utilities.
- Shared health-check utilities.
- Shared QEMU start/stop/status scripts.

The core VM should not contain:

- A running Tendermint validator.
- A running Registry database.
- Node-only web pages.
- Registry-only module catalog data.
- Node identity state.
- Registry reputation state.
- Module package files.
- Personal or signing keys.

## Node Configuration

The node copy is derived from core and receives:

- Node hostname.
- Warden service user.
- Tendermint/CometBFT binary.
- Node RPC/P2P/REST services.
- Node web UI.
- RPC and REST web pages.
- Module Manager.
- Node cache and data disks.
- Node identity configuration.
- Node-specific Caddy routes.
- Node health status.

## Registry Configuration

The registry copy is derived from core and receives:

- Registry hostname.
- Keeper service user.
- Registry database.
- Registry API.
- Registry web UI.
- Module catalog storage.
- Package storage.
- Publisher signing keys.
- Registry-only Caddy routes.
- Federation configuration.
- Registry cache and data disks.
- Registry backup/restore configuration.

The registry copy must not receive node identity or validator configuration by default.

## Recommended Provisioning Flow

```text
1. Create core VM.
2. Install shared Alpine/Caddy/SSH infrastructure.
3. Verify core VM boots and restarts.
4. Copy or clone core as node.
5. Configure node role.
6. Verify node services.
7. Copy or clone core as registry.
8. Configure registry role.
9. Verify registry services.
10. Start/stop both VMs independently.
```

The clones should use independent QCOW2 disks and independent PID files.

They should not share mutable data disks.

## Copy or Rebuild

For the MVP, copying a verified core disk is acceptable.

Long-term, the system may use two mechanisms:

### Disk Clone

Advantages:

- Fast.
- Reproducible.
- Preserves the exact tested base.
- Easier local testing.

Disadvantages:

- Disk bloat.
- SSH host-key copies must be regenerated.
- Machine identity must be regenerated.
- Secrets must not be copied.
- Updates require rebuilding or updating both roles.

### Scripted Role Configuration

Advantages:

- Smaller storage usage.
- Better auditability.
- Easier upgrades.
- Clear role differences.
- Better public installer reproducibility.

Disadvantages:

- More implementation effort.
- Role scripts can diverge.

The recommended production model is:

```text
Core disk image
  + role script
  + role manifest
  + role-specific data disk
  + role-specific secrets
```

This is a disk clone plus role configuration, not an accidental full copy of running state.

## Core and Role Separation

The core disk should contain no project secrets.

Role-specific secrets should be generated or injected after cloning:

- Node signing keys.
- Registry signing keys.
- TLS certificates.
- SSH keys.
- Federation keys.
- Module publisher keys.

The core should not contain a hardcoded node identity or registry identity.

## VM Layout

Recommended layout:

```text
~/vms/trustnet/
├── core/
│   ├── core.qcow2
│   ├── core-cache.qcow2
│   ├── core-data.qcow2
│   ├── start-core.sh
│   ├── stop-core.sh
│   └── status-core.sh
├── node/
│   ├── node.qcow2
│   ├── node-cache.qcow2
│   ├── node-data.qcow2
│   ├── start-node.sh
│   ├── stop-node.sh
│   └── status-node.sh
└── reg/
    ├── reg.qcow2
    ├── reg-cache.qcow2
    ├── reg-data.qcow2
    ├── start-reg.sh
    ├── stop-reg.sh
    └── status-reg.sh
```

The `core/` VM can remain stopped after node and registry copies are created.

It can be restarted later to regenerate or upgrade role copies.

## Master Snapshot and Role Upgrade

A trusted core snapshot is useful for:

- Creating node copies.
- Creating registry copies.
- Restoring base infrastructure.
- Testing installer upgrades.
- Recreating a corrupt role VM.
- Applying shared OS updates.

It must not replace the node and registry data disks.

Role upgrades should:

- Start from a verified core update.
- Rebuild or clone the role disk.
- Preserve role data.
- Regenerate role secrets.
- Verify role health.
- Preserve the previous role disk as rollback.

## Network Layout

The core network configuration should assign role addresses:

```text
trustnet-node:
  IPv6 ULA: fd10:1234::1
  SSH forwarding: 3222

trustnet-registry:
  IPv6 ULA: fd10:1234::2
  SSH forwarding: 3223
```

The core VM itself should not reserve a role address.

## Registry Module Storage

The Registry VM receives module data only after role configuration:

```text
/var/lib/trustnet-registry/modules/catalog/
/var/lib/trustnet-registry/modules/packages/
/var/lib/trustnet-registry/modules/publish/
```

The node receives no Registry package storage.

The node receives only locally installed module state.

## Implementation Sequence

1. Create and verify the core VM.
2. Add shared Caddy and certificate support.
3. Create node from core.
4. Configure and verify the node.
5. Create registry from core.
6. Configure and verify the registry.
7. Add cross-VM discovery.
8. Add registry module catalog.
9. Add node Module Manager.
10. Test node-module download from registry.
11. Add a public installer for core/node/reg.

## Registry Web Interface

The Registry VM should expose:

```text
https://reg.trustnet.local
```

The Registry UI should use the shared TrustNet visual system and top navigation:

```text
TrustNet
Node
RPC
REST
Registry
Modules
```

The Registry interface should contain at least two primary sections:

1. Nodes and Registries
2. Module Catalog

It may also contain:

- Registry status.
- Federation status.
- Package publishing.
- Audit logs.
- Security and trust settings.
- Backup and restore status.

## Nodes and Registries Section

The discovery view should list every discovered TrustNet endpoint and classify it clearly:

```text
NODE
REGISTRY
UNKNOWN
OFFLINE
UNTRUSTED
```

Each record should show:

- Component type.
- Node or registry ID.
- IPv4 or IPv6 address.
- Endpoint hostname.
- First discovered timestamp.
- Last heartbeat.
- Current state.
- Health status.
- Reputation score.
- Trust status.
- Software/version.
- Module count.
- Consensus participation.
- Registry endpoint availability.
- Action history.

### Discovery Sources

Registry records may come from:

- Local network multicast.
- DNS discovery.
- Static peer configuration.
- Node registration.
- Registry federation.
- Peer announcements.
- Manual operator addition.

The UI must show the discovery source for every record.

Duplicate endpoint records must be merged by stable component ID rather than displayed as separate components.

### Node Actions

Authorized registry operators should be able to:

- View node details.
- Verify node status.
- Mark a node active or inactive.
- Reduce reputation.
- Increase reputation for verified recovery.
- Quarantine a node.
- Ban a node.
- Schedule reactivation.
- Revoke a node registration.
- Export node audit history.
- Request a heartbeat.
- Copy endpoint details.

No action should silently alter reputation or ban a node.

Every action should require:

- Operator identity.
- Reason.
- Timestamp.
- Audit record.
- Optional legal or governance reference.

### Registry Actions

Registry operators should be able to:

- Add a trusted registry.
- Remove a registry.
- Set registry priority.
- Mark a registry official or community.
- Pause registry federation.
- Force catalog synchronization.
- View registry package inventory.
- Compare registry catalog versions.
- Request package verification.
- Quarantine a registry.

No registry should become automatically authoritative solely by network discovery.

## Reputation and Safety

Reputation state should include:

```text
score
status
last_change
change_reason
changed_by
ban_status
quarantine_status
recovery_status
```

Suggested statuses:

```text
trusted
provisional
under-review
quarantined
banned
offline
```

Reputation changes must be:

- Auditable.
- Signed by an authorized operator or governance action.
- Separate from online/offline status.
- Visible before and after the change.
- Reversible according to governance policy.

Automatic reputation rules may include:

- Missed heartbeat threshold.
- Persistent RPC failure.
- Invalid package signatures.
- Catalog divergence.
- Malicious registration attempts.
- Repeated state-transition abuse.
- Repeated unauthorized publishing attempts.

Automatic penalties must not immediately ban a node. They should first place it under review or quarantine.

## Module Catalog Section

The Module Catalog section should show modules available in:

- This Registry.
- Other trusted Registries.
- This Node.
- Deprecated or revoked inventory.

The default view should show:

```text
Module name
Publisher
Version
Status
Source Registry
Checksum
Signature status
Compatibility
Health
Download status
Local availability
```

Suggested module states:

```text
available
installed-local
update-available
deprecated
faulty
quarantined
revoked
missing-dependency
incompatible
```

The UI should support filters:

- Official or community.
- Node-compatible or incompatible.
- Active or inactive.
- Trusted or untrusted source.
- Installed locally or available only remotely.
- Latest or previous versions.
- Vulnerable or revoked.

## Module Actions

Registry operators should be able to:

- Publish a module.
- View module details.
- Download a package.
- Verify checksum.
- Verify publisher signature.
- Activate local catalog inclusion.
- Deprecate a module version.
- Quarantine a module version.
- Revoke a module version.
- Delete or archive obsolete packages.
- Send a module to another Registry.
- Import a module from another Registry.
- Synchronize module catalogs.
- Compare package versions.
- View module dependencies.
- View module route and permission declarations.
- Review module audit logs.
- Roll back catalog publication.

No module package should be sent or activated without:

- Source verification.
- Checksum verification.
- Signature verification.
- Compatibility validation.
- Explicit operator approval.

## Registry Federation

The Registry should support federation:

```text
Registry A
  -> Catalog sync
  -> Package discovery
  -> Node discovery
  -> Reputation exchange

Registry B
  -> Catalog sync
  -> Package discovery
  -> Node discovery
  -> Reputation exchange
```

Federation data should include:

- Registry identity.
- Registry public key.
- Catalog version.
- Node inventory.
- Module inventory.
- Reputation snapshots.
- Last sync time.
- Sync status.
- Trust relationship.

The UI should show whether data came from:

- This Registry.
- A peer Registry.
- A node announcement.
- A manual operator entry.

## Module Transfer

When sending a module to another Registry:

```text
1. Select source package.
2. Select destination Registry.
3. Verify destination Registry identity.
4. Transfer package and manifest.
5. Verify package checksum at destination.
6. Verify publisher signature.
7. Add transfer record to audit log.
8. Update catalog on destination if approved.
```

When importing a module from another Registry:

```text
1. Discover catalog entry.
2. Fetch package metadata.
3. Verify source Registry.
4. Verify package checksum.
5. Verify publisher signature.
6. Quarantine or approve package.
7. Add to local catalog.
8. Update module inventory status.
```

The transfer UI should show success, partial success, retry, and rollback states.

## Obsolete and Faulty Module Handling

Registry operators should be able to mark modules:

- `obsolete`
- `superseded`
- `faulty`
- `security-risk`
- `revoked`
- `archived`

Obsolete module handling should:

- Preserve the package until migration and rollback needs are resolved.
- Show the replacement module.
- Warn nodes with installed copies.
- Prevent new installations.
- Allow existing active modules to remain only under explicit policy.
- Record every affected node.

Faulty or revoked module handling should:

- Stop catalog advertisement.
- Quarantine package.
- Notify nodes that consume or mirror it.
- Optionally deactivate it on connected nodes.
- Preserve audit and recovery records.

## Publishing and Signing

The Registry should support two trust levels:

1. **TrustNet official modules**
   - Published with the TrustNet signing key.
   - Shown as official.
   - Preferred for public installations.

2. **Community modules**
   - Published with a registered developer key.
   - Clearly marked.
   - Limited until verified.

Publisher onboarding should store:

- Publisher ID.
- Public signing key.
- Publisher status.
- Verification state.
- Published modules.
- Audit history.
- Revocation status.

## Registry API

Suggested Registry UI APIs:

```text
GET  /api/v1/registry/health
GET  /api/v1/registry/components
GET  /api/v1/registry/components/{id}
POST /api/v1/registry/components/{id}/heartbeat
POST /api/v1/registry/components/{id}/trust
POST /api/v1/registry/components/{id}/quarantine
POST /api/v1/registry/components/{id}/ban

GET  /api/v1/modules/catalog
GET  /api/v1/modules/{module_id}
POST /api/v1/modules/publish
POST /api/v1/modules/{module_id}/{version}/deprecate
POST /api/v1/modules/{module_id}/{version}/quarantine
POST /api/v1/modules/{module_id}/{version}/revoke
POST /api/v1/modules/{module_id}/{version}/sync
POST /api/v1/modules/{module_id}/{version}/transfer

GET  /api/v1/federation/registries
POST /api/v1/federation/registries
POST /api/v1/federation/sync
GET  /api/v1/audit
```

## Registry Dashboard Sections

Recommended primary navigation:

```text
Overview
Nodes and Registries
Module Catalog
Publishing
Federation
Audit
Settings
```

### Overview

- Registry health.
- Connected node count.
- Connected registry count.
- Module count.
- Package download count.
- Pending reviews.
- Quarantined components.
- Revoked modules.
- Last federation sync.

### Nodes and Registries

- Component table.
- Discovery source.
- State and reputation.
- Node/Registry type markers.
- Operator actions.

### Module Catalog

- Local package inventory.
- Remote Registry package inventory.
- Deprecated and faulty modules.
- Package verification.
- Sync, transfer, import, and publish actions.

### Publishing

- Package upload.
- Manifest review.
- Publisher verification.
- Checksum and signature review.
- Catalog update preview.

### Federation

- Peer Registry list.
- Sync status.
- Trust status.
- Catalog and package comparison.

### Audit

- Node reputation changes.
- Registry trust changes.
- Module publication.
- Package revocation.
- Transfers and imports.
- Operator actions.

### Settings

- Registry identity.
- Default reputation policy.
- Federation policy.
- Package signing keys.
- Retention policy.
- Backup and restore.
- Network discovery settings.
