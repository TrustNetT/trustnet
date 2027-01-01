# Registry Module Repository Investigation

**Created:** 2027-01-01
**Status:** Investigation complete - implementation not started
**VM role:** Existing TrustNet registry VM

## Summary

The existing TrustNet registry VM is the preferred host for module distribution. It does not need to be replaced by a third VM type.

The registry should provide:

- A signed module catalog.
- Immutable versioned module packages.
- SHA-256 package checksums.
- Publisher signatures.
- Authenticated package publishing.
- Read-only package downloads.
- Health and catalog status endpoints.

Container image registry storage and module repository storage must remain separate.

## Public Project Configuration

The public TrustNet README documents two VM types:

| VM | Purpose | Resources |
|----|---------|-----------|
| `trustnet-node` | Tendermint/CometBFT consensus validator | 50 GB disk, 8 GB RAM, 4 CPUs |
| `trustnet-registry` | Container image and artifact registry | 30 GB disk, 4 GB RAM, 2 CPUs |

The registry uses port 8053 for HTTPS access and `/health` as a health check.

Local testing names:

```text
Registry: registry.trustnet.local:8053
Registry SSH: localhost:3223
Registry IPv6: fd10:1234::2
Registry IPv6 SSH port: 22
```

## Local Registry Investigation

The local registry disk was found at:

```text
~/vms/trustnet-registry/trustnet-registry.qcow2
```

It was approximately 193 KB and a valid 30 GB QCOW2 v3 disk image.

The startup script is:

```text
~/vms/trustnet-registry/start-trustnet-registry.sh
```

The script configured:

- VM name: `trustnet-registry`
- Memory: 4 GB
- CPUs: 2
- Architecture: ARM64
- Host SSH forwarding: `127.0.0.1:2223`
- Disk format: QCOW2

The first startup attempt failed because the script used incompatible QEMU options:

```text
-nographic
-daemonize
```

QEMU reports that `-nographic` cannot be used with `-daemonize`.

A daemon-compatible launch used `-display none` instead and produced a running QEMU process. The registry disk did not expose SSH within the test window, so guest configuration could not be inspected remotely.

The registry process was stopped after investigation.

## Registry as Module Repository

The registry VM should not execute module code.

It should act as a read-only publication and distribution service for TrustNet nodes.

Suggested public endpoints:

```text
https://registry.trustnet.local:8053/health
https://registry.trustnet.local:8053/modules/catalog.json
https://registry.trustnet.local:8053/modules/catalog.json.sig
https://registry.trustnet.local:8053/modules/packages/
https://registry.trustnet.local:8053/modules/publish/
```

The public DNS name can remain the registry domain or use a dedicated module hostname later.

## Registry Storage Layout

Container registry storage should remain separate from module repository storage.

Recommended layout:

```text
/var/lib/trustnet-registry/containers/
/var/lib/trustnet-registry/modules/catalog/
/var/lib/trustnet-registry/modules/packages/
/var/lib/trustnet-registry/modules/publish/
/var/lib/trustnet-registry/modules/logs/
```

Catalog structure:

```text
/var/lib/trustnet-registry/modules/catalog/catalog.json
/var/lib/trustnet-registry/modules/catalog/catalog.json.sig
```

Package structure:

```text
/var/lib/trustnet-registry/modules/packages/
  {module_id}/
    {version}/
      manifest.json
      package.tnmodule
      package.tnmodule.sha256
      package.tnmodule.sig
```

Files should be immutable after publication.

## Caddy Configuration

The registry VM should use Caddy for HTTPS.

The module catalog and package areas should be read-only.

Publishing routes should require authentication and should not be exposed as public static routes.

Example route ownership:

```text
registry.trustnet.local:8053 {
    handle /health {
        # existing registry health endpoint
    }

    handle /modules/catalog.json {
        # signed catalog file
    }

    handle /modules/catalog.json.sig {
        # catalog signature
    }

    handle /modules/packages/* {
        # package file server, read-only
    }

    handle /modules/publish/* {
        # authenticated publishing API
    }
}
```

Publishing and package download can use the same Caddy process but must use separate route handlers and authentication policies.

## Publishing Flow

```text
Developer
  -> Builds module package
  -> Creates package manifest
  -> Signs package with publisher key
  -> Authenticates with registry publishing API
  -> Uploads package and metadata

Registry
  -> Validates publisher
  -> Validates manifest
  -> Verifies package checksum
  -> Verifies package signature
  -> Stores immutable package files
  -> Updates signed module catalog
  -> Returns published version

TrustNet Node
  -> Downloads catalog
  -> Verifies catalog signature
  -> Lists available modules
  -> Downloads selected package
  -> Verifies package checksum and signature
  -> Requests node-owner confirmation
  -> Installs and activates the module
```

## Catalog Format

Minimum catalog fields:

```json
{
  "catalog_version": 1,
  "generated_at": "2027-01-01T00:00:00Z",
  "signature": "<catalog-signature>",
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

Nodes must reject:

- Missing catalog signature.
- Unknown catalog trust root.
- Expired or replayed catalog.
- Package checksum mismatch.
- Package signature mismatch.
- Module ID mismatch.
- Module version mismatch.
- Unsupported node version.
- Route conflicts.
- Packages outside approved repositories or mirrors.

## Package Format

Recommended package:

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

Packages must not contain:

- Absolute paths.
- Shell install scripts.
- Arbitrary post-install executables.
- Relative paths that escape the package root.
- Personal data.
- Credentials.
- Undeclared network services.
- Undeclared Caddy routes.

## Node Configuration

The public one-line installer should create a node catalog configuration:

```json
{
  "catalog_url": "https://registry.trustnet.local:8053/modules/catalog.json",
  "catalog_public_key": "<TrustNet catalog trust root>",
  "allow_community_modules": false,
  "allowed_publishers": ["TrustNet"],
  "mirrors": []
}
```

The local development VM can use a local catalog document and `modules.trustnet.local` for testing.

## Registry Startup Correction

The registry startup script should be updated later in the TrustNet repository so public installs are reliable.

Required startup corrections:

- Remove `-nographic` when using `-daemonize`.
- Use `-display none` for daemon mode.
- Preserve `-pidfile`.
- Use the same acceleration detection as the node VM.
- Verify the SSH port before reporting success.
- Verify Caddy HTTPS and `/health` before reporting readiness.
- Use one corrected startup script for registry and module service changes.

This correction belongs in the public TrustNet repository and must be published through the normal WIP-to-public workflow after the local environment is stable.

## TrustNet-dev Folder

The host folder is now named:

```text
~/vms/trustnet-dev
```

The VM guest and SSH configuration remain:

```text
VM name: trustnet
SSH alias: trustnet
Host SSH port: 2223
Web: https://trustnet.local
RPC: https://rpc.trustnet.local
REST: https://api.trustnet.local
Modules: https://modules.trustnet.local
```

The scripts in `trustnet-dev` still need their internal directory paths updated before they are used as a self-contained development VM folder.

They currently reference `~/vms/trustnet` in at least the startup, status, and PID handling paths. This was not corrected during registry investigation because repository changes were not requested.

## Implementation Decision

Use the existing registry VM as the module repository.

Do not create a third repository VM.

Begin implementation in this order:

1. Fix registry VM startup.
2. Boot the registry in a stable development environment.
3. Confirm Caddy and `/health`.
4. Add module catalog static routes.
5. Add read-only package routes.
6. Add authenticated publishing.
7. Connect `modules.trustnet.local` in `trustnet-dev` to the registry catalog.
8. Implement real package download and verification.
9. Install and activate the Identity module locally.
10. Publish the tested implementation through the TrustNet WIP/public workflow.

## Proposed VM Directory Structure

The host-level VM layout should be consolidated under one TrustNet root:

```text
~/vms/trustnet/
├── node/
├── registry/
├── master/
├── cache/
└── isos/
```

Recommended component paths:

```text
~/vms/trustnet/node/
~/vms/trustnet/registry/
```

This is preferable to current and former layouts such as:

```text
~/vms/trustnet-dev/
~/vms/trustnet-node/
~/vms/trustnet-registry/
~/vms/trustnet-master/
```

A single TrustNet root provides:

- One location for every TrustNet VM.
- Clear separation between node and registry components.
- A consistent place for master backups.
- A consistent place for shared cache and ISO storage.
- Easier future addition of test, mirror, or module repository VMs.
- Cleaner scripts and documentation.
- Cleaner cleanup and backup automation.

The VM guest names and SSH aliases should not be changed for this proposal.

The guest VM may remain named `trustnet`, and SSH access may remain `ssh trustnet`. Directory renaming is host-only organization.

### Recommended Script Behavior

New public scripts should derive paths from the canonical layout:

```bash
TRUSTNET_HOME="${HOME}/vms/trustnet"
NODE_DIR="${TRUSTNET_HOME}/node"
REGISTRY_DIR="${TRUSTNET_HOME}/registry"
CACHE_DIR="${TRUSTNET_HOME}/cache"
ISO_DIR="${TRUSTNET_HOME}/isos"
MASTER_DIR="${TRUSTNET_HOME}/master"
```

Scripts should use these variables rather than hardcoded legacy paths.

### Migration Considerations

Moving the directory layout requires a controlled migration:

1. Stop both VMs.
2. Verify that all disks, PID files, startup scripts, SSL files, credentials, and cache files are included.
3. Create `~/vms/trustnet/{node,registry,cache,isos,master}`.
4. Copy or move existing disks.
5. Update startup scripts to use the new paths.
6. Update status and stop scripts.
7. Update `/etc/hosts` aliases if necessary.
8. Start and verify the node.
9. Start and verify the registry.
10. Verify Caddy, RPC, REST, SSH, and module routes.
11. Retain the old layout as rollback until verification succeeds.

The master copy should be a separate snapshot rather than a live VM directory.

Example master layout:

```text
~/vms/trustnet/master/
├── node/
└── registry/
```

The user may prefer the old layout for active disk locations and then migrate after public publishing. The public installer can adopt the new layout once the existing VM behavior is fully validated.

### Public Installer Recommendation

The public one-line installer should create the canonical layout directly:

```text
~/vms/trustnet/node
~/vms/trustnet/registry
~/vms/trustnet/cache
~/vms/trustnet/isos
```

It should not create separate top-level directories such as `~/vms/trustnet-node` or `~/vms/trustnet-registry`.

Existing installations should be migrated by a documented upgrade script, not silently moved during an unrelated module update.

### Compatibility Recommendation

For the MVP, support both layouts during migration:

```text
Preferred: ~/vms/trustnet/node
Legacy: ~/vms/trustnet-node
Legacy: ~/vms/trustnet-dev
```

The script should detect the active layout and report the resolved paths.

It should not silently modify an existing running VM.

## Related Documents

- [Identity Module Specification](IDENTITY_MODULE_SPECIFICATION.md)
- [Developer Reference](DEVELOPER_REFERENCE.md)
- [Registry Operations Manual](REGISTRY_OPERATIONS_MANUAL.md)
- [Registry Service Architecture](technical/REGISTRY_SERVICE_ARCHITECTURE.md)
