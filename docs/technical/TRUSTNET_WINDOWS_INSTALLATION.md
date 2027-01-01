# TrustNet Windows Installation Plan

Date: 2027-01-01

## Goal

A non-technical Windows user should be able to install and run a TrustNet node by downloading one application, following a short setup wizard, and clicking **Start TrustNet**.

The first Windows release should not require the user to:

- Open a terminal
- Install WSL manually
- Install QEMU manually
- Edit configuration files
- Understand virtual machines or networking
- Configure certificates or SSH keys

## Recommended Product

Provide a signed **TrustNet Desktop** application for Windows 10 and Windows 11.

The application is a desktop installer and service manager. It manages a hidden QEMU virtual machine while presenting simple controls:

- Start
- Stop
- Restart
- Open Node
- Open Module Manager
- Check status
- Update
- Repair
- Uninstall

Use an Electron or Tauri desktop shell. Electron is faster to produce and can share web technologies with the existing interfaces. Tauri has a smaller installer and lower runtime footprint.

## Installation Methods

### Primary: Signed Installer

Distribute:

- `TrustNet-Setup.exe`
- SHA-256 checksum
- Optional winget manifest

The installer should bundle or install:

- TrustNet Desktop
- QEMU for Windows
- TrustNet VM templates
- Required system tools
- A Windows service or scheduled task

The installer must request elevation only for:

- Virtualization setup
- Windows service registration
- Firewall rules
- Certificate installation

### Alternative: Microsoft Store Package

MSIX/MSIXBUNDLE may improve update and uninstall behavior, but it may restrict QEMU and local system access. It should be evaluated after the installer version works.

### Not Recommended

- Requiring users to enable WSL manually
- Requiring users to run `curl | bash`
- Requiring Docker Desktop
- Requiring Hyper-V configuration through the Control Panel
- Replacing TrustNet with a Windows-native blockchain process

WSL may be used internally later, but it should not become a visible prerequisite.

## First-Run Wizard

Use a four-step wizard:

1. **System Check**
   - Windows version
   - Architecture
   - Virtualization support
   - Available RAM and disk space
   - Firewall or antivirus conflicts

2. **Choose Installation**
   - Basic: local TrustNet node
   - Advanced: optional node and registry roles

3. **Install**
   - Download only missing components
   - Reuse the existing TrustNet cache
   - Verify downloaded files with checksums
   - Create the core/node/registry structure
   - Configure certificates and local names

4. **Ready**
   - Show service status
   - Open the Node or Module Manager interface
   - Explain that the virtual machine starts automatically

## VM Layout

Preserve the existing Linux layout:

```text
%USERPROFILE%\TrustNet\
├── cache\
├── core\
├── node\
└── reg\
```

Internally, translate this to the project layout:

```text
~/vms/trustnet/core
~/vms/trustnet/node
~/vms/trustnet/reg
```

For a desktop application, disks should preferably remain under the user's profile or an explicitly selected large disk. Do not silently write to `C:\`.

## Virtualization

Support Windows x64 and ARM64 when separate binaries are available.

Priority:

1. Use Hyper-V acceleration where available.
2. Use WHPX through QEMU.
3. Fall back to software TCG only when acceleration is unavailable.

The application must detect virtualization support and display a plain-language result:

- Ready
- Restart required
- Virtualization disabled in firmware
- Windows feature unavailable

Do not expose QEMU command errors to the main UI. Write technical details to a diagnostic log.

## Core, Node, and Registry

The Windows installer must follow the core-first architecture:

1. Install and boot the Core VM.
2. Clone or derive the Node from Core.
3. Clone or derive the Registry from Core.
4. Start Node and Registry.
5. Verify HTTP/HTTPS, SSH, RPC, and service status.

Core must not contain a standalone node or registry service as a side effect.

## Updates

The desktop application should update TrustNet without reinstalling Windows tools unless a component changed.

Update stages:

1. Stop TrustNet safely.
2. Preserve user disks and keys.
3. Back up the VM configuration.
4. Download verified new components.
5. Update the desktop application and role scripts.
6. Restart and verify services.

Before applying an update, show a plain-language explanation of what is changing and whether a restart is required.

## Cache

Reuse the existing cache mechanism rather than downloading Alpine, VM disks, and binaries repeatedly.

The Windows package may extend the cache with Windows-specific components:

- QEMU executables
- Windows runtime dependencies
- Alpine ISO
- VM templates
- Core/node/registry base disks

Cache entries must be checksum-verified and repairable. Cache corruption must trigger redownload of only the affected component.

## Security

- Sign the installer and desktop executable.
- Verify every downloaded ISO, archive, executable, and VM template.
- Store private keys outside public distribution repositories.
- Use Windows Certificate Store for TrustNet local certificates.
- Run the desktop UI as the normal user.
- Use only the minimum elevated operations needed for service setup.
- Do not expose SSH or management ports to the public internet.

## User Interface

The desktop app should show:

```text
TrustNet
Status: Running

[ Open Node ] [ Open Module Manager ] [ Open Registry ]
[ Stop ] [ Restart ] [ Repair ]

Storage: 12 GB used
Updates: Installed
```

Status language should be plain:

- Running
- Starting
- Needs attention
- Updating
- Stopped

Avoid exposing:

- QEMU flags
- Raw HTTP status codes
- Disk container terminology
- Internal addresses
- Blockchain implementation details

## Diagnostics

Provide a **Save Diagnostic Report** button that:

- Collects software versions
- Collects service status
- Collects installer and application logs
- Redacts private keys and credentials
- Produces a support archive

The application should offer a **Repair** action before asking the user to uninstall.

## Suggested Implementation Stages

1. Build a PowerShell/MSI installer prototype.
2. Port the core-first VM orchestration to a Windows-compatible QEMU wrapper.
3. Add checksum and cache verification.
4. Add a tray/status application.
5. Bundle signing and a system requirements wizard.
6. Add automatic updates.
7. Create MSIX or Microsoft Store packaging.

## Acceptance Criteria

The Windows installation is successful when a new user can:

1. Download one signed installer.
2. Install TrustNet with a few clicks.
3. Wait for an automatic core/node/registry setup.
4. Click **Open Node** and reach the TrustNet interface.
5. Stop and restart TrustNet without using a terminal.
6. Update, repair, and uninstall TrustNet without losing data or keys.
