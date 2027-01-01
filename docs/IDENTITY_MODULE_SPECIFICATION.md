# TrustNet Identity Module Specification

**Created:** 2026-12-31
**Status:** Specification and implementation plan
**Implementation status:** Not implemented
**Scope:** App-to-VM identity registration and first Identity module

## Purpose

The TrustNet VM cannot operate as a useful node without a valid registered user.

TrustNetID validates a government-issued document and creates a privacy-preserving identity commitment. The TrustNet VM receives that commitment and creates a local or blockchain-backed TrustNet user.

Raw government document data must not be sent to or stored by the VM.

## Canonical Public README Starting Point

The public TrustNet README is the starting specification for VM installation:

- TrustNet is a distributed blockchain infrastructure project using Tendermint/CometBFT.
- The public installer creates a `trustnet-node` VM and a `trustnet-registry` VM.
- The node is the Tendermint consensus validator.
- The registry stores and distributes container images and, later, TrustNet modules.
- The architecture uses IPv6 ULA networking on `fd10:1234::/32`.
- The node user is `warden`.
- The registry user is `keeper`.
- The node provides Tendermint RPC and P2P ports.
- The registry provides HTTPS and health endpoints.
- Both VMs use Alpine Linux and QEMU/QCOW2.

The README also defines the installation baseline:

```text
~/vms/trustnet-node/
~/vms/trustnet-registry/
```

The public README is the target architecture. It is not evidence that the current public installer has already implemented every described component.

Before module work begins, the public installer must make the README promises reproducible:

1. Create both VMs.
2. Start the node blockchain service.
3. Start the registry service.
4. Expose working node RPC and P2P endpoints.
5. Expose working registry HTTPS and `/health`.
6. Provide node and registry startup scripts.
7. Preserve the ISO and package caches.
8. Provide working localhost and IPv6 access.
9. Report verification status accurately.

The README's container-registry role must be expanded to include module catalog and package distribution.

## TrustNet Node Architecture

TrustNet nodes are blockchain nodes, not only general-purpose web servers.

The node consists of:

- Tendermint/CometBFT consensus.
- A Cosmos SDK or compatible blockchain state machine.
- Caddy HTTPS routing.
- REST and RPC interfaces.
- A local Module Manager control plane.
- Optional feature modules.
- Persistent blockchain and module data.

The Module Manager is local node administration. It must not replace consensus or become the authority for blockchain state.

Module installation state may be local to a node, but identity registration and public TrustNet user state must eventually be part of blockchain consensus.

The first local implementation may use SQLite or local JSON state for module lifecycle testing. Identity registration must move to a consensus-backed module before it is considered production-ready.

## Web3 Module Boundaries

Module actions have two different scopes:

### Local Node Actions

- Install package.
- Activate service.
- Deactivate service.
- Update package.
- Configure module.
- View health and logs.
- Remove local module files.

These actions are owned by the local node operator and stored locally.

### Blockchain Actions

- Register a user.
- Store the public key.
- Store the identity commitment.
- Prevent duplicate identities.
- Register or revoke a module's blockchain authority.
- Record registration or reputation state.
- Reach consensus among nodes.

These actions are owned by the blockchain module and validated by consensus.

The Module Manager must not pretend that a local-only identity registration is authoritative across the TrustNet network.

## Goals

The first implementation must:

- Connect TrustNetID to a TrustNet VM.
- Establish a short-lived, authenticated pairing session.
- Verify that the app is connecting to the intended VM.
- Generate and store a hardware-backed Android device keypair.
- Validate passport or ID-card data from NFC.
- Create a stable identity commitment.
- Sign registration requests with the Android private key.
- Create a TrustNet UserID.
- Detect duplicate identity commitments.
- Produce an audit record for registration attempts.

The implementation must not:

- Send names or raw MRZ data to the VM.
- Send document numbers or date of birth to the VM.
- Send BAC or PACE keys to the VM.
- Send NFC DG files or raw NFC chip files to the VM.
- Store private keys outside Android Keystore or an equivalent hardware-backed store.
- Accept a registration based only on an app-generated SHA-256 hash.
- Approve a registration without a valid pairing and signature.

## Existing Implementation

The Android app already contains OCR workflows and generated token logic:

- `UserTokenGenerator.generateToken()` for passport data.
- `UserTokenGenerator.generateIDCardToken()` for ID-card data.
- Separate TD3 and TD1 extraction paths.
- A success screen that displays a generated token.
- Native and JMRTD NFC/PACE source code.

The current token is not sufficient for VM registration:

- It lacks a cryptographic proof that the document was verified.
- It can differ after passport renewal.
- It does not bind the identity to a device keypair.
- It does not include replay protection or registration challenges.
- It is not presently associated with an authenticated VM session.

The existing VM also contains first-setup QR and PIN prototypes:

- `/api/setup/qr-code`
- `/api/setup/verify-pin`
- `first-setup.html`
- Node ID, endpoint, PIN, and certificate fingerprint concepts

Those prototypes are the starting point for app discovery but must be separated from:

- QR key backup
- Mobile login
- Identity verification
- User registration
- Blockchain transaction submission

## Module Management Model

Every TrustNet node should expose module management through the existing web interfaces:

- Main node UI at `https://trustnet.local`
- RPC status UI at `https://rpc.trustnet.local`
- REST API UI at `https://api.trustnet.local`

The node UI should provide a Module Manager page rather than requiring SSH or shell commands.

The user should be able to:

- Browse available modules.
- View installed, available, active, inactive, and failed modules.
- View module name, version, description, publisher, permissions, and status.
- Install a module.
- Activate an installed module.
- Deactivate an active module.
- Update a module.
- Uninstall a module.
- Confirm that a module is healthy.
- View module logs and configuration.
- Roll back a failed update.

The default node UI should remain usable even when no optional modules are installed.

The module manager must not expose or require terminal commands to a normal node operator.

### Module Catalog

The VM should receive a signed module catalog from a configured TrustNet repository or registry.

Each catalog entry should contain:

```text
module_id
name
description
publisher
version
download_url
sha256
signature
license
required_permissions
required_trustnet_version
required_services
configuration_schema
release_notes
```

The MVP catalog should be simple, but the format must support future signed verification and multiple module sources.

### Module Package

An installable module should be a versioned package containing:

```text
module.json
frontend/
api/
migrations/
config/
assets/
README.md
checksum.txt
signature
```

The module manifest should declare:

```json
{
  "id": "trustnet.identity",
  "name": "Identity",
  "version": "1.0.0",
  "publisher": "TrustNet",
  "entrypoint": "api/identity-service",
  "type": "local-module",
  "routes": [
    "/identity",
    "/api/v1/identity"
  ],
  "permissions": [
    "sqlite",
    "node-status",
    "registration-storage"
  ],
  "healthcheck": "/api/v1/identity/health",
  "dependencies": []
}
```

Before installing, the VM must verify:

- Package checksum.
- Publisher signature.
- Module ID.
- Requested version.
- Compatibility with VM and blockchain versions.
- Required dependencies.
- Route conflicts.
- Permission declarations.
- Upgrade and migration compatibility.

The initial implementation can use a signed archive package. An OCI-style distribution format is a later-compatible option.

## Module Lifecycle

Module lifecycle states:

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

The web UI should show the current state and the last result.

Install means copy and validate the package, run migrations, and register routes, but it does not activate user-facing functionality.

Activate means start the module service, enable its Caddy routes, and mark it healthy.

Deactivate means stop accepting module traffic and leave the module package and data installed.

Uninstall means remove the executable module and routes. Data removal must require an explicit second confirmation.

An update should preserve module data and include migration and rollback information.

## Module Manager APIs

The VM can expose the module manager through the existing REST interface:

```text
GET    /api/v1/modules
GET    /api/v1/modules/{module_id}
GET    /api/v1/modules/catalog
POST   /api/v1/modules/{module_id}/install
POST   /api/v1/modules/{module_id}/activate
POST   /api/v1/modules/{module_id}/deactivate
POST   /api/v1/modules/{module_id}/update
POST   /api/v1/modules/{module_id}/uninstall
GET    /api/v1/modules/{module_id}/health
GET    /api/v1/modules/{module_id}/logs
POST   /api/v1/modules/{module_id}/config
```

All management actions must require local administrative authorization.

Remote access must not bypass the user confirmation and session protection used by the VM owner.

No normal module installation action should execute arbitrary shell commands supplied by a package.

The module runtime should allow only declared executable entrypoints and approved package operations.

## Caddy and Route Management

The base VM should use Caddy as the HTTPS and routing layer.

The Module Manager should change Caddy route configuration through a protected controller, not through arbitrary text edits by an untrusted module.

Example route ownership:

```text
Main node UI:
  https://trustnet.local/

Identity module UI:
  https://trustnet.local/identity/

Identity module API:
  https://trustnet.local/api/v1/identity/

RPC UI:
  https://rpc.trustnet.local/

REST UI:
  https://api.trustnet.local/
```

Each module manifest declares:

- Frontend route.
- API route.
- Health endpoint.
- Required service name.
- Required upstream port.

The controller must:

- Reject route conflicts.
- Keep base VM routes unchanged.
- Activate routes only after the service passes its health check.
- Remove routes immediately when a module is deactivated or uninstalled.
- Reload Caddy or restart only the affected module service.

## Module Runtime

The initial implementation can run each module as a separate Alpine service.

Recommended lifecycle:

```text
Module Manager
  ├─ Validate package
  ├─ Extract into a module-specific directory
  ├─ Apply module migrations
  ├─ Start a supervised module process
  ├─ Wait for health check
  ├─ Activate Caddy routes
  └─ Record module status
```

Process supervision should provide:

- Automatic restart limits.
- Health checks.
- Logs.
- Resource limits.
- Stop and start operations.
- Graceful shutdown.
- Uninstall cleanup.

The MVP may run modules as separate Go binaries or services. Docker is not required inside the VM.

## Module Storage and Isolation

Each module should have dedicated storage:

```text
/opt/trustnet/modules/{module_id}/
/var/lib/trustnet/modules/{module_id}/
/var/log/trustnet/modules/{module_id}/
/etc/trustnet/modules/{module_id}/
```

The module must not write outside its assigned directories unless declared as a shared permission.

The Identity module should store only its own pairing, user, duplicate-prevention, and audit data.

The module manager should be able to back up module data before updates or uninstall operations.

## Module Security

- Module installation must require approval on the local node UI.
- Catalog downloads must use HTTPS.
- Packages must have a checksum.
- Official modules must be signature-verified.
- Third-party modules must be clearly marked and receive limited permissions.
- Module updates must not silently change the publisher or module ID.
- A module must not read another module's private data.
- A module must not replace base VM binaries.
- A module must not alter Caddy routes directly.
- A module must not modify firewall or SSH configuration.
- A module must not access host credentials.
- Deactivation should revoke module API routes.
- Uninstall data removal should require explicit confirmation.

## Initial Identity Module UX

The Identity module should appear in the node Module Manager as an installable module.

Before activation, the UI should show:

- Identity module description.
- Required node version.
- Data storage details.
- Required pairing and NFC permissions.
- Install and activate controls.

After activation, the Identity module should add:

- An Identity status card to the main node UI.
- An Identity registration page.
- The QR/PIN registration workflow.
- Registration health status.
- Active user count.
- Recent registration audit status.
- Activate, deactivate, update, and uninstall controls.

The Identity module UI should use the same visual style and responsive layout as the existing TrustNet Node, RPC Status, and REST API interfaces.

## Main Dashboard Module UX

The existing dashboard buttons must no longer display JavaScript placeholder alerts. Each button represents a module capability and must route to a real module state.

The main dashboard should provide:

- **Register Identity**: open the Identity module registration page.
- **View Transactions**: open Transactions if installed, or show an available-module card if not installed.
- **Manage Keys**: open Keys if installed, or show an available-module card if not installed.
- **Modules**: open the module catalog and lifecycle manager.

If a module is not installed, the UI should state that the module is available and provide a direct install action. It must not show a generic "coming soon" alert.

Each module status card should show:

```text
Module name
Publisher
Version
Status
Health
Description
Install action or lifecycle action
```

Module states displayed by the UI must remain synchronized with module manager API state.

## Distribution Model

The public one-line installer should create a node that includes the Module Manager and the base dashboard. Optional modules should not be copied into every VM manually.

Official modules should be distributed through a TrustNet module catalog and versioned signed packages. GitHub Releases or a TrustNet registry can host package archives; the public installer must not receive access to private repositories or credentials.

The first public catalog should contain the Identity module. Later catalog entries should include Transactions and Keys modules.

The catalog and package workflow should:

1. Start from a public signed module catalog.
2. Download a module package over HTTPS.
3. Verify the package checksum.
4. Verify the official publisher signature.
5. Check TrustNet and node compatibility.
6. Ask for local owner approval.
7. Install the module without rebuilding the VM.
8. Activate the module only after migration and health checks pass.
9. Add the module routes to Caddy.
10. Display the module in the dashboard.

The Identity module package must be capable of installation on every VM produced by the public installer.

## Module Repository Node

A dedicated repository node is appropriate for distributing modules.

It should act as a TrustNet Module Registry, not as the authority for blockchain state or node identity.

The repository node can initially reuse the existing TrustNet registry VM pattern. It can later run as an independent VM or as a distributed set of mirror nodes.

### Registry Investigation Findings

The public project defines two VM roles:

- `trustnet-node`: Tendermint/CometBFT blockchain node.
- `trustnet-registry`: container image registry and distribution VM.

The existing registry configuration uses:

- 30 GB QCOW2 disk.
- 4 GB memory.
- 2 CPUs.
- IPv6 ULA address `fd10:1234::2`.
- SSH port 2223 on the host for local testing.
- Direct registry service port 8053.
- `registry.trustnet.local` for localhost testing.
- User `keeper` for registry operations.
- Caddy as the HTTPS frontend.

The current local registry disk was a 193 KB placeholder image before boot. Its startup script used `-nographic` together with `-daemonize`, which QEMU rejects. The registry VM was stopped after inspection.

The registry should not execute module packages. It should expose read-only module catalog and package resources after modules are published by an authenticated process.

### Recommended Registry Extension

Reuse the existing registry VM for module distribution instead of creating a third VM.

Recommended registry surfaces:

```text
https://registry.trustnet.local:8053/health
https://registry.trustnet.local:8053/modules/catalog.json
https://registry.trustnet.local:8053/modules/packages/
https://registry.trustnet.local:8053/modules/publish/
https://registry.trustnet.local:8053/modules/admin/
```

For public deployments, the exact public hostname and certificate can be selected later. It may remain the existing registry endpoint or become a separate DNS name.

The registry should store:

```text
/var/lib/trustnet-registry/modules/catalog/catalog.json
/var/lib/trustnet-registry/modules/catalog/catalog.sig
/var/lib/trustnet-registry/modules/packages/{module_id}/{version}/{archive}
/var/lib/trustnet-registry/modules/packages/{module_id}/{version}/{archive}.sha256
/var/lib/trustnet-registry/modules/packages/{module_id}/{version}/{archive}.sig
/var/lib/trustnet-registry/modules/packages/{module_id}/{version}/manifest.json
```

Container registry data and module registry data should remain separate even if they share the same VM.

### Recommended Publishing Flow

```text
Developer
  -> Builds and signs module package
  -> Uploads through authenticated repository publishing API

Registry
  -> Verifies publisher signature
  -> Checks manifest and package checksum
  -> Stores immutable package files
  -> Updates the signed catalog
  -> Returns published version

TrustNet Node
  -> Fetches catalog
  -> Displays modules in modules.trustnet.local
  -> Downloads the selected package
  -> Verifies checksum and signatures
  -> Sends install confirmation to local owner
  -> Installs and activates locally
```

Publishing must be authenticated and separate from public package downloads. Public nodes must not be allowed to upload or replace packages.

Official modules can initially be published by TrustNet. Third-party publishers should register a public signing key and receive an explicit publisher status.

### Repository Responsibilities

The Module Repository Node should:

- Publish approved module catalog entries.
- Host immutable module package archives.
- Host package checksums and signatures.
- Publish module documentation and release notes.
- Publish compatibility metadata.
- Return available module versions.
- Support signed catalog updates.
- Preserve old package versions.
- Replicate catalog and packages to optional mirror nodes.
- Provide health, version, and audit endpoints.

The repository node must not:

- Execute downloaded module code.
- Approve an identity by itself.
- Store TrustNet user identities.
- Alter node blockchain state.
- Receive module private configuration.
- Receive user data from installed modules.

### Recommended Architecture

```text
Developer
  -> Build module package
  -> Sign package and manifest
  -> Submit package and metadata

TrustNet Module Repository
  -> Verify publisher and package
  -> Review official modules
  -> Publish immutable package
  -> Update signed catalog

TrustNet Node
  -> Fetch signed catalog
  -> Verify signatures
  -> Download selected package
  -> Verify checksum
  -> Ask node operator to confirm
  -> Install and activate locally
```

The repository should have two separate surfaces:

```text
Catalog API
  https://modules.trustnet.services/catalog

Package download
  https://modules.trustnet.services/packages/{module_id}/{version}/{archive}
```

The exact public domain should be decided separately. The local test can continue using `modules.trustnet.local` as the control plane, while public catalog and package domains require publicly reachable infrastructure.

### Catalog API

The catalog should provide a signed JSON document:

```json
{
  "catalog_version": 1,
  "generated_at": "2026-12-31T00:00:00Z",
  "signature": "<catalog-signature>",
  "modules": [
    {
      "id": "trustnet.identity",
      "name": "Identity",
      "publisher": "TrustNet",
      "version": "1.0.0",
      "minimum_node_version": "1.0.0",
      "download_url": "https://modules.example/packages/trustnet.identity/1.0.0/trustnet.identity-1.0.0.tnmodule",
      "sha256": "<package-sha256>",
      "signature": "<package-signature>",
      "permissions": ["sqlite", "pairing", "node-status"],
      "health_endpoint": "/api/v1/identity/health",
      "release_notes": "Initial Identity module"
    }
  ]
}
```

The node should verify catalog freshness and signature against a configured trust root. It should reject:

- An unsigned catalog.
- An unknown publisher.
- An expired or replayed catalog.
- A package URL outside an approved repository or mirror.
- A checksum mismatch.
- A package signature mismatch.
- A module ID mismatch between catalog and manifest.
- A module version mismatch between catalog and manifest.

The catalog should be immutable at a versioned URL and may also provide a mutable "latest" document. Node installation should prefer an exact version and never silently replace a package using only a mutable latest field.

### Package Format

The package should use a signed archive format:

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

The package format should be deterministic and verifiable. The installer should extract it into a dedicated module directory after verification.

The package must not contain:

- Absolute paths.
- Shell installers.
- Arbitrary post-install scripts.
- Relative paths that escape the package root.
- Credential files.
- Personal data.
- Executable code outside declared entrypoints.

For a future implementation, OCI artifacts are an acceptable package backend. The local module semantics and manifest format should remain independent from the storage format.

### Developer Publishing

Developers should be able to submit third-party modules through a publisher workflow.

For the MVP:

1. Developer creates a module package and manifest.
2. Developer signs the package with a publisher key.
3. Developer submits the package to the repository.
4. Repository validates structure and compatibility.
5. Automated checks run package validation and security inspection.
6. The module receives available or official status.
7. The repository publishes a signed catalog entry.

Official TrustNet modules should be distinguishable from community modules.

Suggested statuses:

```text
official
verified-community
community
deprecated
rejected
```

Only official modules should be installed by default in official public distributions.

Community modules should require explicit user confirmation and stronger permission warnings.

### Trust Model

Repository trust should use two layers:

1. **Catalog trust**: the repository signature verifies that a catalog is authentic and not mutated.
2. **Publisher trust**: the developer signature verifies package ownership and provenance.

Node clients should use a pinned TrustNet catalog trust root. The trust root can be updated through a separate signed trust-management process.

Community modules may use an explicit developer key but should remain isolated and clearly marked.

The repository should not become a permanent blind trust anchor for executable code. Package signature verification proves origin and integrity, not safety.

### Repository Redundancy

The main Module Repository Node can provide:

- Signed catalog.
- Primary package storage.
- Package health and audit endpoints.

Mirror nodes can provide read-only package copies.

The node should support:

```text
catalog_url
mirror_urls[]
package_sha256
package_signature
maximum_package_size
download_timeout
download_retry_count
```

A primary repository outage should not break already installed modules.

After catalog download failure, the node should:

- Keep the last valid catalog.
- Mark repository status unavailable.
- Continue using installed modules.
- Retry configured mirrors.
- Never silently replace a module without a valid signed catalog.

### Blockchain Relationship

The Module Repository is not a blockchain authority.

It may be discovered through DNS or registered node metadata, but module package state should not be submitted as identity or reputation state unless a future protocol explicitly requires it.

Future blockchain integration can record:

- Approved module publisher keys.
- Module catalog commitment.
- Module version hashes.
- Community module approvals.
- Revocation status.

It must not record package binaries or module configuration.

## Repository Publication and Node Discovery

Each TrustNet node should have a repository configuration:

```json
{
  "catalog_url": "https://modules.trustnet.services/catalog.json",
  "catalog_public_key": "<trusted-root-key>",
  "mirrors": [],
  "allowed_publishers": ["TrustNet"],
  "allow_community_modules": false
}
```

The public installer should install the official TrustNet catalog configuration.

The local test interface should initially use a local catalog document and should not query external services.

## Dedicated Module Management Interface

Module installation and lifecycle operations should use a separate web interface:

```text
https://modules.trustnet.local
```

This interface should be the TrustNet module control plane. It should not be merged into the base node dashboard or the RPC/REST status pages.

The interface should remain available through the public one-line installer after it becomes stable.

## Post-Installation Interface Requirements

After a successful public one-line installation, the node installation should provide the same core web interfaces shown in the trustnet-dev test environment:

```text
https://trustnet.local
https://rpc.trustnet.local
https://api.trustnet.local
https://modules.trustnet.local
```

These interfaces serve different TrustNet components and must not be confused with each other.

### Node-Generated Interfaces

The TrustNet node installation itself must provide:

- `trustnet.local`: node status and direct links to active components.
- `rpc.trustnet.local`: Tendermint RPC status and JSON-RPC access.
- `api.trustnet.local`: Cosmos REST API status and REST access.

The RPC and REST interfaces must be active for a completed node installation. A Caddy web page alone is not sufficient.

The node must start its blockchain or report a precise failed-service status.

### Registry-Generated Module Interfaces

The registry must provide the module catalog and module package repository.

The Module Manager interface can be hosted by the node or by a shared registry web service, but module content must originate from the registry.

For the MVP:

- The node queries the registry catalog.
- The registry serves signed catalog and package resources.
- The node downloads selected packages.
- The node verifies package checksum and signature.
- The node requests local-owner confirmation.
- The node installs and activates the module.
- Caddy routes the module after health validation.

The node must not pretend that hardcoded module cards are registry modules.

### Required Screens After Installation

The default installation should produce:

1. TrustNet Node dashboard.
2. TrustNet RPC Status page.
3. TrustNet REST API page.
4. TrustNet Module Manager page.

The Module Manager should initially list modules returned by the registry catalog:

- Identity
- Transactions
- Keys

Modules may initially be unavailable, but they must be real catalog entries with package metadata and status.

The module buttons must perform real package operations once the registry/package protocol is implemented.

### Existing and New Interfaces

| Interface | Responsibility |
|-----------|----------------|
| `https://trustnet.local` | Main TrustNet node status and direct module entry points |
| `https://rpc.trustnet.local` | Tendermint RPC status and JSON-RPC access |
| `https://api.trustnet.local` | REST API status and Cosmos REST access |
| `https://modules.trustnet.local` | Module catalog, installation, activation, configuration, health, logs, update, and uninstall |

The Module Manager interface can initially be an internal local test interface. It should later be packaged into the public repository and included in the public one-line installer.

### Interface Responsibilities

The dedicated Module Manager interface is responsible for:

- Listing available and installed modules.
- Showing module versions and health.
- Starting installation and activation.
- Updating and rolling back modules.
- Deactivating or uninstalling modules.
- Showing module logs.
- Changing supported module configuration.
- Confirming destructive operations.
- Enabling the Identity module registration page.

The interface must not expose arbitrary shell commands.

### Base Node Responsibilities

The base node dashboard should remain a stable entry point.

It should:

- Show node, blockchain, and Caddy status.
- Link to the Module Manager.
- Link to RPC and REST interfaces.
- Show installed module summary cards.
- Open active module frontend routes.
- Link directly to the Identity module registration page when active.

The base dashboard should not contain module installation logic itself.

### Caddy Routing

Caddy should add the Module Manager hostname to the local test deployment:

```text
modules.trustnet.local
```

The hostname should resolve locally on the host through `/etc/hosts` and use the existing HTTPS forwarding configuration.

Initial route ownership:

```text
modules.trustnet.local:
  Frontend:
    / -> Module Manager frontend

  API:
    /api/v1/modules -> Module Manager API
```

The same route configuration should be included in a public node template later.

The Module Manager API must authenticate local administration actions. An unauthenticated browser must not be able to install or uninstall modules.

### Local Development

For internal testing:

1. Start the existing TrustNet VM.
2. Add `modules.trustnet.local` to the host `/etc/hosts` entry.
3. Deploy the Module Manager frontend and API only to the local VM.
4. Use the existing master copy for rollback.
5. Test module list, install, activate, deactivate, update, and uninstall flows.
6. Package the interface and module runtime only after local testing succeeds.
7. Add it to the public repository and public installer.

The working local VM should remain the integration environment. The `trustnet-master` copy should remain unchanged until the testing cycle is complete.

### Public Distribution

Before the public installer receives the new interface:

- The Module Manager must be tested on the local VM.
- Module package verification must be implemented.
- Module lifecycle APIs must pass local tests.
- Caddy route activation and rollback must pass tests.
- The Identity module must start and expose its registration UI.
- The public installer must deploy all dependencies and routes.
- The public README and access status script must list `modules.trustnet.local`.

This approach provides a clear internal-first release path:

```text
Working local VM
  -> Local modules.trustnet.local interface
  -> Module lifecycle testing
  -> Identity module testing
  -> Stable public Module Manager
  -> Update public one-line installer
  -> Public node deployments
```

## Registration Page UX

When activated, the Identity module should provide a single registration page with an explicit local, no-SSH workflow:

```text
Identity status
  No registered user

Step 1
  Generate a registration session

Step 2
  Scan the displayed QR code with TrustNetID

Step 3
  Confirm the PIN shown by both devices

Step 4
  Validate the government document

Step 5
  Create the TrustNet identity
```

The page should include:

- QR image.
- Registration PIN.
- Session expiry countdown.
- Refresh/cancel controls.
- App connection status.
- Device public-key status.
- Document verification status.
- Registration result.
- Retry and error guidance.

The QR and PIN must be tied to the displayed active node and must expire automatically.

## System Overview

```text
Government document
        │
        ▼
Android OCR and NFC validation
        │
        ▼
Identity commitment + device public key
        │
        ▼
Signed HTTPS registration request
        │
        ▼
TrustNet Identity module
        │
        ├─ Validate pairing session
        ├─ Validate challenge and signature
        ├─ Check duplicate commitment
        ├─ Generate TrustNet UserID
        └─ Store local registration
        │
        ▼
Android receives UserID
```

## VM-Generated Pairing QR Code

Yes, the VM should display a QR code. The QR code should bootstrap one short-lived pairing session; it should not transfer the identity token or authorize registration by itself.

The VM should display:

- A registration QR code.
- A six-digit or longer confirmation PIN.
- Session expiry.
- A clear success/error status.

The QR should contain only discovery and session data:

```text
trustnet://identity/register
  node_id
  endpoint
  session_id
  challenge
  certificate_fingerprint
  protocol_version
  expiration
```

The QR must not contain:

- Names
- Document numbers
- Dates of birth
- Identity commitments
- BAC or PACE keys
- NFC chip data
- Private keys
- Permanent account credentials

If a QR image or screenshot is later shared, it must not be sufficient to create or approve a registration.

## Pairing Flow

```text
1. VM starts the Identity module.
2. VM creates a registration session with a random session ID.
3. VM creates a server challenge and stores the session expiry.
4. VM displays the QR code and confirmation PIN.
5. User opens TrustNetID.
6. Android scans the QR code.
7. Android validates the node endpoint and certificate fingerprint.
8. Android displays the PIN supplied by the QR.
9. User confirms that the PIN matches the VM screen.
10. Android creates or selects a hardware-backed device keypair.
11. Android requests the server challenge.
12. Android signs the challenge and pairing information.
13. VM verifies the signature and records the device public key.
14. The VM shows that the device is paired for registration.
15. The app proceeds with government-document verification.
16. The app creates the identity commitment.
17. The app signs the registration request.
18. The VM validates the request and creates or finds the user.
19. The VM returns the TrustNet UserID.
20. Android stores the UserID with the private/public keypair.
```

The PIN is essential because the QR code can be copied or observed. The PIN creates human confirmation that the app and VM are intentionally connected.

## Identity Commitment

The existing app-generated token must not be sent directly as the proof of government identity.

An identity commitment can be created after NFC verification:

```text
Identity Commitment =
SHA-256(
  protocol_version
  | issuing_country
  | document_verification_result
  | immutable document-derived identifier
  | random identity salt
)
```

The specification is intentionally transportable and privacy-preserving:

- It should not reveal raw document fields.
- It should be stable across renewals where the underlying identity is unchanged.
- It should include the verified document type.
- It should include verification evidence or a verification attestation.
- It should not be reusable across different registration sessions.

The exact canonical fields must be fixed and unit-tested before implementation. Passport and ID-card commitments must not be generated by a shared implementation that can mix TD3 and TD1 field positions.

### Passport TD3

The passport commitment must be generated only after a successful government-document verification flow.

Before implementation, the specification must define whether the stable identifier is:

- NFC-derived immutable data.
- MRZ-derived data with verification evidence.
- An issuer-specific document identifier.
- A combination of NFC and MRZ verification results.

Passport expiry must not be part of the permanent identity commitment unless it is retained only as an audit attribute.

### ID Card TD1

The existing ID-card token uses DOB, ID-card number, and nationality. Those fields should remain implementation inputs, but the implementation must include:

- Separate TD1 parsing.
- TD1-specific verification evidence.
- A stable identity commitment.
- Duplicate detection.
- No use of TD3 field positions.

## Device Identity

Every Android installation should create a hardware-backed keypair:

- Private key in Android Keystore or equivalent hardware-backed storage.
- Private key never transferred or exported.
- Public key registered with the VM.
- Ed25519 or ECDSA used for challenge and registration signatures.
- Registration request signed by the private key.
- Subsequent requests signed by the same key.

The TrustNet UserID should be issued by the VM/blockchain, not only calculated in Android.

## Registration Request

The app should send a minimum registration payload:

```text
protocol_version
node_id
pairing_session_id
device_public_key
identity_commitment
document_type
issuing_country
verification_status
challenge
timestamp
signature
```

The VM must not receive:

- MRZ line 1
- MRZ line 2
- MRZ line 3
- Government document images
- Full NFC data groups
- BAC password
- PACE secrets
- Private device key

The VM must verify:

- The pairing session exists and has not expired.
- The node ID matches the intended VM.
- The timestamp is within an allowed window.
- The challenge has not been reused.
- The signature matches the registered public key.
- The verification status is accepted.
- The identity commitment is canonical.
- The document type is TD1 or TD3.
- The commitment is not already registered to another key.

## Identity Module Structure

The first module should follow the existing module convention:

```text
modules/identity/
├── frontend/
│   ├── registration.html
│   ├── registration.js
│   └── registration.css
├── api/
│   ├── service.go
│   ├── handlers.go
│   └── registration.go
├── storage/
│   └── migrations/
├── module.json
└── README.md
```

The module should be hot-swappable and deployable without rebuilding the base VM.

MVP endpoints:

```text
POST /api/v1/identity/pairing/start
GET  /api/v1/identity/pairing/{session_id}
POST /api/v1/identity/pairing/confirm
POST /api/v1/identity/registrations
GET  /api/v1/identity/users/{user_id}
GET  /api/v1/identity/health
```

## Module Responsibilities

The Identity module is responsible for:

- Creating and expiring pairing sessions.
- Binding sessions to one VM and one device.
- Issuing and validating server challenges.
- Validating registration signatures.
- Detecting duplicate identity commitments.
- Generating or assigning the TrustNet UserID.
- Storing device public keys.
- Persisting registration and revocation state.
- Recording audit events.
- Returning public user status.
- Later publishing registrations to Tendermint.

The Identity module should not implement or access:

- MRZ parsing.
- OCR parsing.
- BAC or PACE authentication.
- NFC chip reading.
- Android private-key storage.
- Government document image storage.

Those concerns belong to the app or a controlled verification service.

## Storage

The initial implementation may use SQLite.

Proposed minimum tables:

```text
identity_pairing_sessions
  session_id
  node_id
  challenge
  device_public_key
  status
  created_at
  expires_at
  confirmed_at

identity_users
  user_id
  identity_commitment
  document_type
  issuing_country
  verification_status
  device_public_key
  registration_status
  created_at
  updated_at

identity_audit
  audit_id
  session_id
  event_type
  result
  device_public_key
  timestamp
```

SQLite is authoritative only for the first local implementation. The eventual blockchain registration module must become the source of truth.

## NFC Verification Boundary

NFC verification should occur after pairing and device identity are established:

```text
1. Android validates MRZ and document structure.
2. Android performs PACE or BAC with the government document.
3. Android reads and validates the security object or available DG files.
4. Android creates the canonical identity commitment.
5. Android signs the registration challenge.
6. VM validates the pairing and signature.
7. VM creates or rejects the registration.
```

The VM must receive a valid government-document verification result, not only an app-generated hash.

TD3 passport and TD1 ID-card paths must remain separate throughout the pairing and registration process.

## Duplicate Registration

The VM must reject or merge duplicate identity commitments according to a documented policy.

MVP behavior should:

- Return an existing user if the same commitment and public key are registered.
- Reject a second public key for the same commitment.
- Never expose document-derived fields in duplicate responses.
- Record every duplicate attempt in the audit log.
- Provide a recovery mechanism later without weakening anti-duplicate guarantees.

## Security Requirements

- TLS certificate validation must be enforced.
- Certificate fingerprints from the QR must be pinned for the session.
- Pairing sessions must expire in five to ten minutes.
- Challenges must be cryptographically random.
- Registration signatures must include the session ID, challenge, and timestamp.
- Replay attempts must be rejected.
- Identity endpoints must be rate-limited.
- Audit events must not contain raw document data.
- QR and PIN logs must not persist the PIN.
- The module must reject malformed or unexpected document types.
- Public responses must minimize sensitive information.

## Blockchain Boundary

The first local Identity module should not be considered the final authority.

Later changes must add:

- Tendermint registration transaction.
- Consensus-validated identity commitment state.
- Public-key registry.
- Registration and revocation events.
- Duplicate prevention on-chain.
- Query and proof APIs.
- Internal and external API boundaries.

The blockchain should store:

- TrustNet UserID.
- Public key.
- Identity commitment.
- Verification status.
- Registration timestamp.
- Revocation status.

The blockchain must not store:

- Raw MRZ data.
- NFC chip data.
- BAC/PACE secrets.
- Government document images.
- Android private keys.

## Implementation Phases

### Phase 1: VM Pairing

- Implement the web-based Module Manager.
- Replace dashboard placeholder alerts with real module states.
- Implement module catalog, package validation, and lifecycle APIs.
- Activate Caddy routes only after module health checks.
- Implement pairing session creation.
- Add QR and PIN generation.
- Add Android QR scanner.
- Establish HTTPS communication.
- Validate the VM certificate.
- Confirm that the app and VM display matching sessions.

### Phase 2: Device Identity

- Generate a hardware-backed Android keypair.
- Store the private key in Android Keystore.
- Store the public key in the VM pairing record.
- Implement challenge signing.
- Add replay protection and timestamp validation.

### Phase 3: Identity Module

- Implement a Go Identity module service.
- Add SQLite persistence.
- Implement pairing and registration endpoints.
- Implement duplicate commitment detection.
- Return and persist the TrustNet UserID.
- Add health and audit endpoints.

### Phase 4: NFC Verification

- Complete PACE/BAC for passports.
- Complete PACE/BAC for ID cards.
- Validate ICAO chip data and available security objects.
- Replace OCR-only registration behavior.
- Generate canonical TD3 and TD1 identity commitments.
- Register only after successful verification.

### Phase 5: Blockchain

- Create consensus registration transactions.
- Add on-chain duplicate prevention.
- Add revocation and recovery behavior.
- Add public-key retrieval.
- Remove local SQLite as the sole authority.

## Recommended Initial Scope

The first working implementation should use:

- One TrustNet VM.
- One Android app.
- One local HTTPS endpoint.
- QR plus PIN pairing.
- A hardware-backed Android keypair.
- TD3 NFC-first passport support.
- TD1 support after TD3 verification is stable.
- Local SQLite Identity module state.
- No raw biometric database.
- No public iAPI/eAPI split.
- No public/private key migration until the protocol is stable.

NFC implementation should not begin until the app can establish and authenticate a registration session with the VM.

## Acceptance Criteria

The specification is considered ready for implementation when:

- The VM displays a unique QR and PIN.
- A phone can scan and authenticate the VM.
- The pairing session expires and rejects replay.
- Android creates a hardware-backed keypair.
- The Android app signs a challenge.
- The VM verifies the signature.
- A verified TD3 or TD1 commitment is accepted.
- A valid user is created with a TrustNet UserID.
- Android receives and stores the UserID.
- A duplicate commitment is detected.
- No raw identity or NFC data is transmitted.
- No private key is transmitted or persisted outside Android secure storage.
- TD3 and TD1 registration flows remain independent.

## Open Decisions

Before implementation, decide:

1. Should the first release use TD3 passport NFC only?
2. Which fields constitute the immutable passport commitment?
3. Will TD1 NFC verification be included in the first release or immediately afterward?
4. Should the UserID be local during MVP or blockchain-generated from the start?
5. Which SQLite schema owns identity state before blockchain integration?
6. Is Ed25519 or ECDSA preferred for Android attested device signatures?
7. What exact verification evidence is required from NFC?
8. How are duplicate keys or lost devices recovered?
9. How is an identity revoked?
10. How long should pairing sessions remain valid?

## Related Documents

- [TrustNet Developer Reference](DEVELOPER_REFERENCE.md)
- [Registration Implementation Plan](../activity/status/REGISTRATION_IMPLEMENTATION_PLAN.md)
- [API Architecture](../activity/status/API_ARCHITECTURE_iAPI_eAPI.md)
- [Identity Module](../modules/identity/README.md)
- [Identity Verification Options](../activity/status/IDENTITY_VERIFICATION_OPTIONS.md)
- [VM Architecture](ARCHITECTURE.md)
